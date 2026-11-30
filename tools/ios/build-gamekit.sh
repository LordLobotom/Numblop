#!/usr/bin/env bash
set -euo pipefail

readonly root="$(cd "$(dirname "$0")/../.." && pwd)"
readonly work="$(mktemp -d "${RUNNER_TEMP:-${TMPDIR:-/tmp}}/numblop-gamekit.XXXXXX")"
readonly bindings="$work/godot-cpp"
readonly output="$root/ios/plugins/numblop_gamekit"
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
    ios_min_version=15.0 build_profile="$work/classes.json" generate_bindings=yes \
    IOS_SDK_PATH="$sdk" IOS_TOOLCHAIN_PATH="$toolchain" \
    -j "$(sysctl -n hw.logicalcpu)"

xcrun --sdk iphoneos clang++ -dynamiclib -arch arm64 -isysroot "$sdk" \
    -miphoneos-version-min=15.0 -std=c++17 -fobjc-arc -fvisibility=hidden \
    -O2 -DNDEBUG -I"$bindings/include" -I"$bindings/gen/include" -I"$bindings/gdextension" \
    -install_name '@rpath/NumblopGameKit.framework/NumblopGameKit' \
    -framework GameKit -framework UIKit \
    "$root/tools/ios/NumblopGameKit.mm" "$bindings/bin/libgodot-cpp.ios.template_release.arm64.a" \
    -o "$output/NumblopGameKit.dylib"
xcrun nm -gU "$output/NumblopGameKit.dylib" | grep -E ' _numblop_gamekit_init$'

cat > "$output/NumblopGameKit.gdextension" <<'CONFIG'
[configuration]
entry_symbol = "numblop_gamekit_init"
compatibility_minimum = "4.5"

[libraries]
ios.arm64 = "res://ios/plugins/numblop_gamekit/NumblopGameKit.dylib"
CONFIG
