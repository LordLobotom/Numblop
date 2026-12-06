# Release Workflow

## Identity and orientation

- Android package: `cz.gutcloud.numblop` — permanent; do not change after publishing.
- Android: portrait-only.
- Windows: x86-64 centered portrait window.
- Web: adaptive static canvas; phone view fits the available viewport and 900×900 is the wide
  desktop QA reference.
- The public version comes from `application/config/version` (currently `0.5.4`) and stays
  aligned with the Android version name and the Windows product version. All three are pinned by
  `tests/smoke/test_project_contract.gd`; bump them together. There is a fourth place the contract
  also checks — `application/file_version` in the Windows preset — so a bump touches
  `project.godot`, both Android presets, and both Windows version fields.
- The Play version code (currently `26`) is pinned by the same test but moves on its own: every
  upload needs a higher code, including a re-upload of an unchanged version name.
- Android SDK levels: Min SDK `24`, Target SDK `36`, pinned in the Android Release preset and by
  the same contract test.
- Privacy policy URL for Play Console, the store listing, and Settings:
  `https://numblop.gutcloud.cz/en/privacy/` and `https://numblop.gutcloud.cz/cs/privacy/`, published
  from the `numblop-landing` repository. `docs/privacy/index.md` is the bilingual source text that
  the site content is kept in step with; it is not itself served anywhere. Both public pages must
  return HTTP 200 before release.

## iOS TestFlight through GitHub Actions

The `Numblop iOS Build` workflow uses the default Xcode on GitHub’s `xcode-27` runner for all iOS
variants. It requires the iOS 27 SDK or later and checks the SDK recorded in the packaged app.
The minimum supported iOS version is 15.0. Numblop’s
repository is public, so standard runner compute is free. TestFlight is included with the active
Apple Developer Program membership. A tester with an iPhone can install the beta through TestFlight.
[GitHub Actions billing](https://docs.github.com/en/actions/concepts/billing-and-usage),
[Apple TestFlight](https://developer.apple.com/testflight/)

### Create the signing credentials from Windows

1. Create the Numblop app record in App Store Connect for the existing explicit bundle ID
   `cz.gutcloud.numblop` on team `Q2WWRT8A3M`. Choose a primary language and an internal SKU
   such as `numblop-ios`. [Create the app record](https://developer.apple.com/help/app-store-connect/create-an-app-record/add-a-new-app/)
2. Use an existing Apple Distribution `.p12` with its private key if you have one. To create a
   new identity, use OpenSSL from a private folder outside the repository. Git for Windows ships
   OpenSSL under `usr/bin`. Create an encrypted private key and a certificate signing request.

   ```powershell
   $numblopOpenSsl = 'C:\Program Files\Git\usr\bin\openssl.exe'
   & $numblopOpenSsl req -new -newkey rsa:2048 -keyout numblop-distribution.key `
     -out numblop-distribution.certSigningRequest -subj '/CN=Numblop iOS Distribution'
   ```

   In Apple Developer **Certificates**, create an **Apple Distribution** certificate and upload
   `numblop-distribution.certSigningRequest`. Save the downloaded certificate in the same private
   folder as `distribution.cer`. Convert it and export the identity. OpenSSL prompts for the
   existing key password and a new `.p12` password.

   ```powershell
   & $numblopOpenSsl x509 -inform DER -in distribution.cer -out distribution.pem
   & $numblopOpenSsl pkcs12 -export -inkey numblop-distribution.key -in distribution.pem `
     -out ios_distribution.p12 -keypbe PBE-SHA1-3DES -certpbe PBE-SHA1-3DES -macalg sha1
   ```

   [Apple certificate overview](https://developer.apple.com/help/account/certificates/certificates-overview/),
   [Apple code-signing certificate format](https://developer.apple.com/documentation/technotes/tn3161-inside-code-signing-certificates)
3. In Apple Developer **Profiles**, create an **App Store Connect** distribution profile for
   `cz.gutcloud.numblop`. Select the same Apple Distribution certificate and download the
   `.mobileprovision` file. [Apple provisioning setup](https://developer.apple.com/help/account/provisioning-profiles/create-an-app-store-provisioning-profile)
4. In App Store Connect, open **Users and Access → Integrations → App Store Connect API**. The
   Account Holder requests API access if needed. Create a team key with the **Developer** role
   for build uploads. Save the `.p8` file when Apple offers it and note its Key ID and the team
   Issuer ID. [API key setup](https://developer.apple.com/help/app-store-connect/get-started/app-store-connect-api/),
   [Build upload roles](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds/)

### Configure and run the upload

In GitHub, add these repository secrets under **Settings → Secrets and variables → Actions**.

| Secret | Value |
| --- | --- |
| `APPLE_TEAM_ID` | `Q2WWRT8A3M` |
| `APPLE_CERTIFICATE_BASE64` | Base64 of `ios_distribution.p12` |
| `APPLE_CERTIFICATE_PASSWORD` | The `.p12` export password |
| `APPLE_PROVISIONING_PROFILE_BASE64` | Base64 of `ios.mobileprovision` |
| `ASC_KEY_ID` | App Store Connect API Key ID |
| `ASC_ISSUER_ID` | App Store Connect Issuer ID |
| `ASC_PRIVATE_KEY` | Contents of the `.p8` file, including the first and last lines |

The workflow also accepts `IOS_CERTIFICATE_BASE64`, `IOS_CERTIFICATE_PASSWORD`,
`IOS_PROVISIONING_PROFILE_BASE64`, `APP_STORE_CONNECT_KEY_ID`,
`APP_STORE_CONNECT_ISSUER_ID`, and `APP_STORE_CONNECT_API_KEY` as aliases.

On Windows, copy each Base64 value straight to the clipboard with PowerShell and paste it into
its GitHub secret. For the `.p8` secret, copy the full file with `Get-Content -Raw` piped to
`Set-Clipboard`. Keep the private files and password outside the repository.
[Signing on a GitHub runner](https://docs.github.com/en/actions/how-tos/deploy/deploy-to-third-party-platforms/sign-xcode-applications)

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes((Resolve-Path 'ios_distribution.p12').Path)) | Set-Clipboard
[Convert]::ToBase64String([IO.File]::ReadAllBytes((Resolve-Path 'ios.mobileprovision').Path)) | Set-Clipboard
```

In **Actions → Numblop iOS Build → Run workflow**, select **Sign and upload to TestFlight**.
The job checks for the signing and upload secrets before building, checks the provisioning profile,
signs and verifies the exported IPA, and uploads it to App Store Connect. Leave both signing
options clear to produce the unsigned IPA artifact, or select **Sign and verify an IPA without
uploading to TestFlight** to check the real signing credentials and IPA on the runner. Signing
verification uses the Apple team, certificate, password, and profile secrets. It keeps the signed
IPA on the runner. If both signing options are selected, the workflow uploads to TestFlight.
The signed beta targets iPhone and carries forward the iOS 15 deployment target. After Apple
processes the build, complete any export compliance questions in TestFlight, then add the tester
to a group. A tester outside the App Store Connect team uses an external group, and the first
external build goes through Beta App Review. Ask the tester to check portrait layout, first launch
in airplane mode, a practice session, and progress after relaunch.
[Build processing](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds/),
[External TestFlight testing](https://developer.apple.com/help/app-store-connect/test-a-beta-version/invite-external-testers/)

The iOS app version is `1.0`, matching the current App Store Connect draft. Update
`IOS_MARKETING_VERSION` in the iOS workflow when preparing a later store version.

To build the Game Center beta, also select **Include optional Game Center achievements**.
For unsigned build validation on the integration branch, run:

```powershell
gh workflow run ios-build.yml --ref ios-integration -f game_center=true -f upload_testflight=false
```

To verify signing without uploading, run:

```powershell
gh workflow run ios-build.yml --ref ios-integration -f game_center=true -f verify_signing=true
```

For a signed Game Center build, verify that the profile in GitHub has
`com.apple.developer.game-center` set to `true` and enable Game Center for the iOS app version.
The workflow checks the embedded GameKit bridge and entitlement. Follow the
[First Steps test](IOS_RELEASE_PLAN.md#3-add-game-center-achievements) on an iPhone before adding
external testers, and publish the updated privacy policy before distribution.
[Apple Game Center entitlement for manual signing](https://developer.apple.com/help/account/reference/capability-entitlement-updates)

### Game Center achievement drafts

Run this tool separately from the iOS build. The PowerShell exporter reads the Godot achievement
catalog and all 21 translation columns to generate `artifacts/game-center-achievements.json`.
It only runs Godot headlessly to read the catalog. The Python importer works directly from that
JSON and the original badge files and requires only Python when the catalog is already exported.
Apple limits localized display names to 30 characters. The Game Center title overrides cover
the French body and belly collections and the Spanish belly collection.

From the repository root in PowerShell, use Python 3.11 or later.

```powershell
powershell -ExecutionPolicy Bypass -File tools/export-game-center-achievements.ps1
python -m venv build/game-center-venv
$numblopPython = 'build/game-center-venv/Scripts/python.exe'
& $numblopPython -m pip install -r tools/game-center-requirements.txt

$env:ASC_API_KEY_PATH = 'C:\path\outside\the\repository\AuthKey_YOUR_KEY_ID.p8'
$env:ASC_KEY_ID = 'YOUR_KEY_ID'
$env:ASC_ISSUER_ID = 'YOUR_ISSUER_ID'

& $numblopPython -B tools/sync-game-center-achievements.py --dry-run
& $numblopPython -B tools/sync-game-center-achievements.py --apply --only numblop_first_steps
& $numblopPython -B tools/sync-game-center-achievements.py --apply
& $numblopPython -B tools/sync-game-center-achievements.py --dry-run
```

The importer finds `cz.gutcloud.numblop` by bundle ID, signs ES256 requests using the external
`.p8`, and validates the projected achievement and point totals before writing. Its default is a
read-only comparison. `--apply` creates missing achievements, updates editable metadata, and may
open a new draft for a live achievement whose localization needs an update. Apple permanently
assigns achievement IDs and locks points after release. The tool keeps archived or in-review
achievements, existing extra locales, and matching badge uploads. It replaces changed or failed
images only in editable drafts. In a new reservation, it uploads an sRGB 1024 × 1024 PNG at 72 DPI
in the ranges supplied by Apple, then commits the upload for processing.

Use `--jobs 1` to apply one achievement at a time if the API is throttling concurrent requests.
Rerun the tool after a timeout or when Apple is still processing assets. After writes, use a
dry run to check for pending work. A 401 warrants checking the key, key ID, and issuer. A 403
warrants checking whether the team API key can manage Game Center. Review submission stays in
App Store Connect, and the tool has no operation that deletes an achievement.
[App Store Connect authentication](https://developer.apple.com/documentation/appstoreconnectapi/generating-tokens-for-api-requests),
[Manage achievements](https://developer.apple.com/help/app-store-connect/configure-game-center/manage-achievements/),
[Apple image specifications](https://developer.apple.com/help/app-store-connect/reference/game-center/achievements/),
[Asset upload protocol](https://developer.apple.com/documentation/appstoreconnectapi/uploading-assets-to-app-store-connect)

## App icons

Every launcher and application icon derives from one source set:

- `ui/branding/numblop_mascot_full_512.png` — the complete opaque 512×512 icon.
- `ui/branding/numblop_mascot_512.png` — the transparent 512×512 adaptive foreground.
- `ui/branding/numblop_mascot_bg_512.png` — the plate artwork behind it.

All three are inputs only. Regenerate everything after changing any of them:

```powershell
powershell -ExecutionPolicy Bypass -File tools/generate-app-icons.ps1
```

The tool overwrites `ui/branding/numblop_ico.png` (Windows executable, editor, project icon), the
four `ui/branding/android/icon_*.png` layers and `store/icon_512.png` (the Play Console listing
icon) in place, so paths, UIDs and `.import` files stay valid and neither `export_presets.cfg` nor
the contract test changes.

The adaptive foreground is fitted **radially**, not by bounding box: the mascot is scaled so no
drawn pixel sits further than 132 px from the centre of the 432 px canvas, which is Android's 66/108
safe zone. A launcher mask cuts by distance from the centre, so the pixel at risk is a head or foot
tip rather than a bbox corner — bounding the box alone would let a circular mask clip the mascot.
The themed monochrome glyph is cut from that same fitted foreground, so it always tracks the icon;
its light areas (belly, eye whites) are knocked out of the alpha because Android keeps only alpha
and would otherwise render one featureless blob. The Windows icon, Android legacy icon, and Play
listing icon derive directly from the supplied full composition; Windows bakes rounded corners
into its copy, since desktop applies no mask of its own, while the listing stays square and opaque
as the Console requires.

Review the regenerated PNGs before committing.

## Development artifacts

```powershell
powershell -ExecutionPolicy Bypass -File tools/export.ps1 -Target windows
powershell -ExecutionPolicy Bypass -File tools/export.ps1 -Target android-debug
powershell -ExecutionPolicy Bypass -File tools/export.ps1 -Target web
```

Outputs are `build/Numblop.exe` (+ PCK), `build/Numblop-debug.apk`, and `build/web/`. Build products
are ignored. The debug APK uses Godot's local debug keystore and must never be uploaded as a store
release.

The Windows and Web commands import resources normally and export with Godot's recovery mode.
This keeps the Android editor plugin from writing Gradle files during desktop and Web exports.

### Android package size

The November 2026 audit built the same version (`0.5.4`, code `26`) before and after the asset
changes. Sizes below use decimal MB. The baseline was commit `cc08699`.

| Artifact | Before | After |
| --- | ---: | ---: |
| ARM64 debug APK | 123.5 MB | 112.0 MB |
| Unsigned release AAB with both ARM ABIs | 95.3 MB | 83.8 MB |
| Estimated Play download for an ARM64 device | 69.6 MB | 58.2 MB |

The download estimate comes from `bundletool get-size total` for an ARM64 device on SDK 36 with
420 dpi and English. The fonts retain their full character coverage, and the import limits preserve
the original settings and wordmark artwork in the repository. Both reductions apply to every
platform. All five music tracks ship in the package for offline playback.

The Godot native libraries still account for 76.2 MB of the standalone debug APK. Measure any
further engine savings with a custom Android release template for the 2D game, keeping the advanced
text server for localization and both release ABIs for split delivery. Compare estimated download
and installed size separately. Compressed native libraries shrink the APK file but need extraction
to disk on installation. [Godot build size guide](https://docs.godotengine.org/en/4.6/engine_details/development/compiling/optimizing_for_size.html),
[Android native library packaging](https://developer.android.com/guide/practices/page-sizes),
[Android bundletool](https://developer.android.com/tools/bundletool).

## Web export and smoke test

Install the two threadless Godot 4.6.2 Web templates if they are not already present, export, and
verify the static file set and MIME types:

```powershell
powershell -ExecutionPolicy Bypass -File tools/install-web-templates.ps1
powershell -ExecutionPolicy Bypass -File tools/export.ps1 -Target web
powershell -ExecutionPolicy Bypass -File tools/web-smoke.ps1 -SkipExport
```

For a manual browser check, double-click `tools/start-web.cmd`, or run
`tools/serve-web.ps1 -Open`. Keep its terminal open while playing and press Ctrl+C to stop. Never
open `build/web/index.html` through `file://`: browsers will block the required `.wasm` and `.pck`
fetches. Check at 390×844 and 900×900. The canvas must fill the available mobile viewport; on
desktop the navigation and full-width panels may expand, while the map trail, practice controls,
dialogs, and item grids remain centered and readable.

Deploy the complete `build/web/` directory through HTTPS with `.wasm` served as
`application/wasm` and `.pck` as `application/octet-stream`. The threadless preset avoids requiring
cross-origin isolation headers. PWA support is intentionally disabled. The game has no backend or
remote gameplay dependency; browser save data remains local to the site's origin, so changing the
hostname or clearing site data creates a fresh local profile.

## Physical Android smoke test

Connect one unlocked Android phone with USB debugging authorized, then run:

```powershell
powershell -ExecutionPolicy Bypass -File tools/android-smoke.ps1
```

The command exports the debug APK, installs it with update-compatible flags, force-stops any old
process, launches `cz.gutcloud.numblop`, verifies the activity and process, and writes PID-filtered
logs to ignored `artifacts/android-smoke/`. Pass `-DeviceSerial <serial>` when several devices are
connected, or `-SkipExport -ApkPath <path>` to validate an existing debug APK.

Complete this checklist on the phone while it remains disconnected from Wi-Fi and mobile data:

1. Confirm the opening and home remain portrait, fill the safe area, and show no clipped text.
2. Select English, relaunch, then select Czech and relaunch; each remembered choice must persist.
   Spot-check German and Finnish for the longest strings overflowing a button.
3. On a fresh install, follow the guided finger tutorial end to end; then kill the app mid-tutorial
   and confirm it resumes on the step it stopped at, and never replays once completed. Leave the
   shop **without buying anything** at least once and confirm the finger moves on to Home.
4. Stroke the blob and confirm the happy face, heart, and animation respond without requiring sound.
   A plain tap must do nothing.
5. Open Settings; switch languages, adjust both volume bars, verify mute, toggle haptics off and
   confirm the chest no longer buzzes, cancel one Close game confirmation, then confirm it.
6. Complete one full series, including four choices, six choices, and the numeric keypad.
7. Make one intentional mistake; confirm the full correct equation and the domino dot picture appear,
   that Continue is withheld until the picture completes, and that it then waits for a tap.
8. Tap the chest once; confirm one shake with a real haptic buzz, one opening, the mastery summary,
   the itemised reward breakdown, the coin/XP count-up, and the return to updated home totals.
9. Drag-scroll the Cosmetics, Trophies, Settings, and Map screens starting the drag on top of a
   button or slider; the page must scroll and the control must not activate.
10. Start another series, answer at least once, switch apps, and return; the unfinished series must
    be gone while the processed mastery remains saved and no reward is added.
11. Force-stop and relaunch; mastery, language, audio and haptics preferences, coins, experience,
    level, streak, achievements, and owned/equipped cosmetics must remain intact.

## Release AAB signing

Target SDK 36 needs the matching platform in the local Android SDK. Install it once:

```powershell
& "$env:LOCALAPPDATA\Android\Sdk\cmdline-tools\latest\bin\sdkmanager.bat" "platforms;android-36"
```

Godot 4.6.2 ships a Gradle build template pinned to compile SDK 35 and Android Gradle Plugin
8.6.1, so a target of 36 would fail the build. `tools/patch-android-template.ps1` raises
`compileSdk`/`targetSdk`/`minSdk` in `android/build/config.gradle` and sets
`android.suppressUnsupportedCompileSdk` in `android/build/gradle.properties`. It is idempotent
and `tools/export.ps1` runs it automatically on every Android export, because
`android/` is ignored and Godot overwrites it whenever the template is reinstalled. Build tools
`35.0.1` stay as shipped; AGP 8.6.1 builds compile SDK 36 with them.

Generate the production keystore once, outside the repository, and back it up securely. Losing
it can prevent updates to the published application. Do not commit its path, alias, or password.

There are two ways to produce the signed bundle. Both end at `build/Numblop.aab`.

### What the tools discover for themselves

Only one thing genuinely has to be configured — **where the keystore is**:

```powershell
setx GODOT_ANDROID_KEYSTORE_RELEASE_PATH "C:\path\to\numblop-upload.jks"
```

It holds no secret, and `setx` only reaches processes started afterwards, so open a new shell.
From there both scripts fill in the rest:

- **The password file** is looked for at `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD_FILE`, then
  beside the keystore under the same base name — `numblop-upload.jks` → `numblop-upload.pwd`.
  Finding nothing is not an error; `sign-aab.ps1` falls back to prompting exactly as before.
- **The alias** comes from `GODOT_ANDROID_KEYSTORE_RELEASE_USER`, or is read out of the keystore
  itself with `keytool`, which needs no configuration because a keystore knows its own alias. Only
  when the keystore holds exactly one key — otherwise picking one is not the script's decision, and
  it asks.

So the routine case is argument-free:

```powershell
powershell -ExecutionPolicy Bypass -File tools/export.ps1 -Target android-release
```

Every explicit parameter still wins over what would have been discovered.

### Export unsigned, then sign interactively (preferred)

The password is never placed in an environment variable, a file, or the shell history —
`jarsigner` prompts for it and does not echo it.

```powershell
powershell -ExecutionPolicy Bypass -File tools/export.ps1 -Target android-release-unsigned
powershell -ExecutionPolicy Bypass -File tools/sign-aab.ps1 `
    -KeystorePath "C:\path\to\numblop-upload.jks" -Alias "<alias>"
```

`sign-aab.ps1` signs in place and then runs `verify-aab.ps1` itself, so a successful run ends
with `NUMBLOP_AAB_VERIFY_OK` followed by `NUMBLOP_AAB_SIGN_OK`. jarsigner prints
`The signer's certificate is self-signed` and a missing-timestamp warning on every run: a Play
upload key is required to be self-signed and Play does not need a timestamp, so both are expected.
`verify-aab.ps1` treats exactly those two `-strict` findings as normal and still fails on any
other, such as an unsigned entry or a mismatched alias.

To skip the prompt, store the password once, encrypted with Windows DPAPI, **outside the
repository**:

```powershell
powershell -ExecutionPolicy Bypass -File tools/save-keystore-password.ps1 `
    -PasswordFile "C:\path\to\numblop-upload.pwd"
```

The ciphertext only decrypts under the Windows account and machine that wrote it, so a copied
file is worthless. `save-keystore-password.ps1` refuses to write anywhere inside the repository.
Then pass `-PasswordFile` to the signing step:

```powershell
powershell -ExecutionPolicy Bypass -File tools/sign-aab.ps1 `
    -KeystorePath "C:\path\to\numblop-upload.jks" -Alias "<alias>" `
    -PasswordFile "C:\path\to\numblop-upload.pwd"
```

The password is handed to jarsigner through `-storepass:env` with a process-scoped variable that
is cleared in a `finally` block, so it never appears on a command line or in a process listing.
It is still only a convenience: the encrypted file does not survive a Windows reinstall, so keep
the password itself in a password manager. It refuses to sign a bundle that
already carries a signature — re-export instead, because stacked signature blocks are rejected by
Play. `-KeystorePath` and `-Alias` fall back to `GODOT_ANDROID_KEYSTORE_RELEASE_PATH` and
`GODOT_ANDROID_KEYSTORE_RELEASE_USER` when omitted; neither holds a secret.

The unsigned export needs `package/signed=false`, which Godot cannot override from the command
line. `export.ps1` therefore rewrites only that one line in the Android Release options block for
the duration of the build and restores `export_presets.cfg` verbatim afterwards, so the committed
preset never drifts.

### Export and sign in one step

Godot signs during the export when it finds the keystore environment variables. With the
encrypted password file above, one command produces the finished bundle:

```powershell
powershell -ExecutionPolicy Bypass -File tools/export.ps1 -Target android-release `
    -KeystorePath "C:\path\to\numblop-upload.jks" -Alias "<alias>" `
    -PasswordFile "C:\path\to\numblop-upload.pwd"
```

The three parameters only populate process-scoped environment variables and the password one is
cleared in a `finally` block, so nothing persists in the calling shell. They apply to
`android-release` only; passing them to another target fails immediately. Verify afterwards with
`tools/verify-aab.ps1` — the export does not run it.

Without the parameters the variables must already be set, in the release shell or a secure CI
secret store:

```powershell
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = "C:\secure\numblop-release.keystore"
$env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = "numblop"
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = "<secret>"
powershell -ExecutionPolicy Bypass -File tools/export.ps1 -Target android-release
```

The output is `build/Numblop.aab`. `tools/export.ps1` installs the project-local Gradle build
template from the matching Godot export template ZIP when needed. Generated `android/build/`
content is ignored. For scripted release exports, the helper disables
Gradle's background daemon to avoid a Windows redirected-output handle deadlock; interactive
Godot and Gradle settings are not changed.

## Verify the AAB

After a release export, verify the bundle before uploading:

```powershell
powershell -ExecutionPolicy Bypass -File tools/verify-aab.ps1
```

The tool checks the bundle structure (manifest, dex, both ABIs' native libraries), verifies the
upload signature with `jarsigner`, and — when `NUMBLOP_BUNDLETOOL_JAR` points at a
`bundletool-all-<version>.jar` downloaded once from `github.com/google/bundletool/releases` —
asserts the merged manifest: package id, version code/name, `VIBRATE`, `INTERNET`, and
`ACCESS_NETWORK_STATE` present, `allowBackup="true"`, and no advertising-id, location, camera,
microphone, or contacts permission. Success prints `NUMBLOP_AAB_VERIFY_OK`.

## Release checklist

1. Full tests pass; every language column and the version values are reviewed.
2. Windows, Web, and debug APK export without script/export errors; Web HTTP smoke passes.
3. `tools/android-smoke.ps1` passes and the physical checklist above passes with networking disabled.
   With networking restored, a listed Play Games tester also signs in successfully and switching
   cloud save off returns the app to purely local behavior. On that signed-in device, finishing a
   round unlocks First Steps in the Play Games app, and a profile with offline progress shows its
   earned achievements after the first sign-in rather than starting from zero.
4. Save survives pause, force-stop, relaunch, and application update.
5. Signed AAB passes `tools/verify-aab.ps1` and is uploaded to an internal Play test track.
6. Store listing, screenshots, content rating, data-safety answers, Families/target-audience answers,
   and privacy text match the Play Games build. The policy and declarations are updated before the
   first networking build reaches any Play track.
7. Check that the Play Console assets in `store/` are current, including `icon_512.png`,
   `feature_graphic_1024x500.png`, `screenshots/`, `listing/`, and `achievements/`. The achievement
   folder contains 512 px icons for all 27 trophies in the Play Console archive. Every export
   preset excludes `store/`. Run
   `tools/resize-achievement-icons.ps1` to regenerate the Play Console and app sizes after an art update.
