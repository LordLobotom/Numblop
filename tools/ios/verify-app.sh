#!/usr/bin/env bash
set -euo pipefail

readonly app="${1:?Pass the built Numblop.app path}"
readonly plist="$app/Info.plist"

check_plist_value() {
    local key="$1" expected="$2" actual
    actual=$(/usr/libexec/PlistBuddy -c "Print :$key" "$plist")
    if [[ "$actual" != "$expected" ]]; then
        echo "Unexpected $key in Numblop.app: expected $expected, found $actual." >&2
        exit 1
    fi
}

check_plist_value CFBundleIdentifier "${IOS_BUNDLE_ID:?}"
check_plist_value CFBundleVersion "${IOS_BUILD_NUMBER:?}"
check_plist_value CFBundleShortVersionString "${IOS_MARKETING_VERSION:?}"
check_plist_value MinimumOSVersion "${IOS_MIN_VERSION:-15.0}"
check_plist_value DTSDKName "iphoneos$(xcrun --sdk iphoneos --show-sdk-version)"
check_plist_value UIDeviceFamily:0 1
if /usr/libexec/PlistBuddy -c 'Print :UIDeviceFamily:1' "$plist" >/dev/null 2>&1; then
    echo "Expected an iPhone-only device family in Numblop.app." >&2
    exit 1
fi

xcrun lipo "$app/Numblop" -verify_arch arm64
test -s "$app/Numblop.pck"
plutil -lint "$app/PrivacyInfo.xcprivacy"

verify_bridge_target() {
    local binary="$1" declared linked
    declared=$(/usr/libexec/PlistBuddy -c 'Print :MinimumOSVersion' "$(dirname "$binary")/Info.plist")
    linked=$(xcrun vtool -arch arm64 -show-build "$binary" | awk '$1 == "minos" {print $2}')
    if [[ "$linked" != "$declared" || "$linked" != "${IOS_MIN_VERSION:-15.0}" ]]; then
        echo "$binary has arm64 minimum '$linked' and Info.plist minimum '$declared'; expected ${IOS_MIN_VERSION:-15.0}." >&2
        exit 1
    fi
}

if [[ "${IOS_ICLOUD:-false}" == true ]]; then
    cloud="$app/Frameworks/NumblopCloud.framework/NumblopCloud"
    verify_bridge_target "$cloud"
    xcrun lipo "$cloud" -verify_arch arm64
    xcrun nm -gU "$cloud" | grep -E ' _numblop_cloud_init$'
    xcrun otool -L "$cloud" | grep '/GameSave.framework/GameSave'
fi

readonly bridge_dir="$app/Frameworks/NumblopGameKit.framework"
if [[ "${IOS_GAME_CENTER:-false}" == true ]]; then
    bridge="$bridge_dir/NumblopGameKit"
    verify_bridge_target "$bridge"
    xcrun lipo "$bridge" -verify_arch arm64
    xcrun nm -gU "$bridge" | grep -E ' _numblop_gamekit_init$'
    xcrun otool -L "$bridge" | grep '/GameKit.framework/GameKit'
elif [[ -e "$bridge_dir" ]]; then
    echo "The offline build unexpectedly embeds the GameKit bridge." >&2
    exit 1
fi
