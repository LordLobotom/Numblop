#!/usr/bin/env bash
set -euo pipefail

readonly project_path="${1:?Pass the exported Numblop Xcode project path}"
readonly upload_testflight="${IOS_UPLOAD_TESTFLIGHT:-true}"
readonly script_dir="$(cd "$(dirname "$0")" && pwd)"

signing_variables=(APPLE_TEAM_ID APPLE_CERTIFICATE_BASE64 APPLE_CERTIFICATE_PASSWORD APPLE_PROVISIONING_PROFILE_BASE64)
if [[ "$upload_testflight" == true ]]; then
    signing_variables+=(ASC_KEY_ID ASC_ISSUER_ID ASC_PRIVATE_KEY)
fi
for name in "${signing_variables[@]}"; do
    if [[ -z "${!name:-}" ]]; then
        echo "Missing GitHub Actions secret $name." >&2
        exit 1
    fi
done

umask 077
signing_dir=$(mktemp -d "${RUNNER_TEMP:?}/numblop-signing.XXXXXX")
readonly keychain="$signing_dir/signing.keychain-db"
keychain_password=$(openssl rand -hex 32)
readonly certificate="$signing_dir/distribution.p12"
readonly profile="$signing_dir/distribution.mobileprovision"
readonly profile_plist="$signing_dir/provisioning.plist"
readonly archive="$signing_dir/Numblop.xcarchive"
readonly export_options="$signing_dir/export-options.plist"
readonly export_dir="$signing_dir/export"
readonly extracted_app="$signing_dir/ipa/Payload/Numblop.app"

printf '%s' "$APPLE_CERTIFICATE_BASE64" | base64 --decode > "$certificate"
printf '%s' "$APPLE_PROVISIONING_PROFILE_BASE64" | base64 --decode > "$profile"
security cms -D -i "$profile" > "$profile_plist"

profile_uuid=$(/usr/libexec/PlistBuddy -c 'Print :UUID' "$profile_plist")
profile_team=$(/usr/libexec/PlistBuddy -c 'Print :TeamIdentifier:0' "$profile_plist")
profile_app=$(/usr/libexec/PlistBuddy -c 'Print :Entitlements:application-identifier' "$profile_plist")
profile_prefix=$(/usr/libexec/PlistBuddy -c 'Print :ApplicationIdentifierPrefix:0' "$profile_plist")
profile_testflight=$(/usr/libexec/PlistBuddy -c 'Print :Entitlements:beta-reports-active' "$profile_plist" 2>/dev/null || true)
if [[ "$profile_team" != "$APPLE_TEAM_ID" || "$profile_app" != "$profile_prefix.$IOS_BUNDLE_ID" || "$profile_testflight" != true ]]; then
    echo "Use an App Store Connect provisioning profile for $IOS_BUNDLE_ID on the configured Apple team." >&2
    exit 1
fi
if [[ "${IOS_GAME_CENTER:-false}" == true ]]; then
    game_center=$(/usr/libexec/PlistBuddy -c 'Print :Entitlements:com.apple.developer.game-center' "$profile_plist" 2>/dev/null || true)
    if [[ "$game_center" != true ]]; then
        echo "Enable Game Center for $IOS_BUNDLE_ID and regenerate the App Store Connect provisioning profile." >&2
        exit 1
    fi
fi

security create-keychain -p "$keychain_password" "$keychain"
security set-keychain-settings -lut 3600 "$keychain"
security unlock-keychain -p "$keychain_password" "$keychain"
security import "$certificate" -f pkcs12 -P "$APPLE_CERTIFICATE_PASSWORD" \
    -k "$keychain" -T /usr/bin/codesign
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$keychain_password" "$keychain"
if ! security find-identity -v -p codesigning "$keychain" | grep 'Apple Distribution' >/dev/null; then
    echo "The .p12 must contain a valid Apple Distribution certificate and its private key." >&2
    exit 1
fi
security list-keychains -d user -s "$keychain"

readonly profile_dir="$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"
mkdir -p "$profile_dir"
cp "$profile" "$profile_dir/$profile_uuid.mobileprovision"

xcodebuild -project "$project_path" -scheme Numblop -configuration Release \
    -destination 'generic/platform=iOS' -archivePath "$archive" \
    CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM="$APPLE_TEAM_ID" \
    CODE_SIGN_IDENTITY='Apple Distribution' PROVISIONING_PROFILE_SPECIFIER="$profile_uuid" \
    archive

python3 - "$export_options" "$APPLE_TEAM_ID" "$IOS_BUNDLE_ID" "$profile_uuid" <<'PY'
import plistlib
import sys

path, team, bundle, profile = sys.argv[1:]
with open(path, "wb") as file:
    plistlib.dump({
        "method": "app-store-connect",
        "teamID": team,
        "signingStyle": "manual",
        "signingCertificate": "Apple Distribution",
        "provisioningProfiles": {bundle: profile},
        "manageAppVersionAndBuildNumber": False,
    }, file)
PY

xcodebuild -exportArchive -archivePath "$archive" -exportPath "$export_dir" \
    -exportOptionsPlist "$export_options"

readonly ipa="$export_dir/Numblop.ipa"
ditto -x -k "$ipa" "$signing_dir/ipa"
codesign --verify --deep --strict "$extracted_app"
bash "$script_dir/ios/verify-app.sh" "$extracted_app"
if [[ "${IOS_ICLOUD:-false}" == true ]]; then
    codesign -d --entitlements - --xml "$extracted_app" > "$signing_dir/cloud-entitlements.plist"
    python3 - "$signing_dir/cloud-entitlements.plist" <<'PY'
import plistlib, sys
with open(sys.argv[1], "rb") as file:
    entitlements = plistlib.load(file)
for key in ("icloud-container-identifiers", "ubiquity-container-identifiers"):
    assert "iCloud.cz.gutcloud.numblop" in entitlements["com.apple.developer." + key]
assert "CloudDocuments" in entitlements["com.apple.developer.icloud-services"]
PY
fi
if [[ "${IOS_GAME_CENTER:-false}" == true ]]; then
    codesign -d --entitlements - --xml "$extracted_app" > "$signing_dir/app-entitlements.plist"
    test "$(/usr/libexec/PlistBuddy -c 'Print :com.apple.developer.game-center' "$signing_dir/app-entitlements.plist")" = true
fi

if [[ "$upload_testflight" == true ]]; then
    printf '%s\n' "$ASC_PRIVATE_KEY" > "$signing_dir/AuthKey_$ASC_KEY_ID.p8"
    API_PRIVATE_KEYS_DIR="$signing_dir" xcrun altool --upload-app --type ios -f "$ipa" \
        --apiKey "$ASC_KEY_ID" --apiIssuer "$ASC_ISSUER_ID"
else
    echo "Signed IPA verified."
fi
