#!/usr/bin/env bash
set -euo pipefail

readonly root="$(cd "$(dirname "$0")/../.." && pwd)"
readonly work="$(mktemp -d "${RUNNER_TEMP:-${TMPDIR:-/tmp}}/numblop-gamekit.XXXXXX")"
readonly bindings="$work/godot-cpp"
plugin="${1:-gamekit}"
case "$plugin" in
    gamekit) name=NumblopGameKit; frameworks=(-framework GameKit -framework UIKit) ;;
    cloud) name=NumblopCloud; frameworks=(-weak_framework GameSave -framework Foundation) ;;
    *) exit 2 ;;
esac
readonly output="$root/ios/plugins/numblop_$plugin"
# The 4.5 extension ABI is supported by the project's Godot 4.6.2 templates.
readonly bindings_commit=e83fd0904c13356ed1d4c3d09f8bb9132bdc6b77

readonly bindings_url="https://codeload.github.com/godotengine/godot-cpp/tar.gz/$bindings_commit"
curl -fsSL --retry 3 -o "$work/godot-cpp.tar.gz" "$bindings_url"
mkdir -p "$bindings" "$output"
tar -xzf "$work/godot-cpp.tar.gz" --strip-components=1 -C "$bindings"
python3 -m venv "$work/venv"
"$work/venv/bin/python" -m pip install 'scons==4.9.1'
# godot-cpp's own print_string.cpp uses OS even though the bridge does not.
printf '%s\n' '{"enabled_classes":["Engine","OS","RefCounted"]}' > "$work/classes.json"
sdk="$(xcrun --sdk iphoneos --show-sdk-path)"
toolchain="$(xcode-select -p)/Toolchains/XcodeDefault.xctoolchain"
"$work/venv/bin/scons" -C "$bindings" platform=ios arch=arm64 target=template_release \
    ios_min_version="${IOS_MIN_VERSION:-15.0}" build_profile="$work/classes.json" generate_bindings=yes \
    IOS_SDK_PATH="$sdk" IOS_TOOLCHAIN_PATH="$toolchain" \
    -j "$(sysctl -n hw.logicalcpu)"

xcrun --sdk iphoneos clang++ -dynamiclib -arch arm64 -isysroot "$sdk" \
    -miphoneos-version-min="${IOS_MIN_VERSION:-15.0}" -std=c++17 -fobjc-arc -fvisibility=hidden \
    -O2 -DNDEBUG -I"$bindings/include" -I"$bindings/gen/include" -I"$bindings/gdextension" \
    -install_name "@rpath/$name.framework/$name" \
    "${frameworks[@]}" \
    "$root/tools/ios/$name.mm" "$bindings/bin/libgodot-cpp.ios.template_release.arm64.a" \
    -o "$output/$name.dylib"
xcrun nm -gU "$output/$name.dylib" | grep -E " _numblop_${plugin}_init$"

cat > "$output/$name.gdextension" <<CONFIG
[configuration]
entry_symbol = "numblop_${plugin}_init"
compatibility_minimum = "4.5"

[libraries]
ios.arm64 = "res://ios/plugins/numblop_$plugin/$name.dylib"
CONFIG
