# Numblop iOS Release Plan

**Status** Game Center runtime implemented; iPhone validation pending

Numblop can ship on the App Store with its existing local save. Apple offers iCloud for
progress recovery and Game Center for features such as achievements and leaderboards.
The release sequence starts with the local save and optional Game Center achievements on
TestFlight. The optional iCloud implementation awaits signed two-device acceptance checks.
[Apple Developer Program](https://developer.apple.com/programs/),
[GameSave](https://developer.apple.com/documentation/gamesave),
[Game Center overview](https://developer.apple.com/help/app-store-connect/configure-game-center/overview-of-game-center)

## What the owner needs to provide

| When | What we need |
| --- | --- |
| First signed TestFlight build | Use team `Q2WWRT8A3M` and the registered explicit bundle ID `cz.gutcloud.numblop`. The owner or a teammate with the appropriate role creates the App Store Connect app record with the matching bundle ID, a primary language, and an internal SKU such as `numblop-ios`. |
| First signed TestFlight build | Use the GitHub-hosted macOS runner for the build and an invited tester’s physical iPhone for validation. Add the Apple Distribution identity, distribution profile, and App Store Connect API key to GitHub Actions secrets. See the [Windows setup and TestFlight workflow](RELEASES.md#ios-testflight-through-github-actions). |
| iCloud testing | Enable **iCloud Documents** for the App ID and attach `iCloud.cz.gutcloud.numblop`. Use two Apple devices with the same test iCloud account and access to another test account for isolation checks. |
| Store submission | Confirm whether to use Apple’s Kids Category and its age band, and whether to target iPad at launch. Confirm the support URL, App Review contact, release territories, and App Store Connect compliance answers, including trader status. |
| Game Center TestFlight build | Use the distribution profile with the Game Center entitlement. In App Store Connect, enable Game Center for the iOS version and include the imported achievement drafts in testing. |

The Team ID, bundle ID, container ID, and achievement IDs are configuration values and can be
shared. The GitHub Actions upload uses a team App Store Connect API key. Keep the `.p8` file,
distribution key, and password in the CI secret store and the owner’s secure storage.
[Apple Developer enrollment](https://developer.apple.com/help/account/membership/program-enrollment/),
[Register an App ID](https://developer.apple.com/help/account/identifiers/register-an-app-id/),
[Create the app record](https://developer.apple.com/help/app-store-connect/create-an-app-record/add-a-new-app/),
[App Store Connect build uploads](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds/),
[EU trader status](https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements/)

## 1. Export an offline iOS build

- The GitHub Actions workflow generates an iPhone TestFlight preset and exports with Godot 4.6.2
  and matching templates. It uses the project’s portrait orientation, the existing store icon,
  and the workflow run and attempt numbers for the iOS build number. Xcode on the runner archives
  and signs the app for upload. The workflow uses Xcode 27 to meet Apple’s April 2027 requirement
  for the iOS 27 SDK or later. The beta’s iOS 15 deployment target carries forward the unsigned build’s
  setting and needs physical-device validation.
  [iOS workflow](../.github/workflows/ios-build.yml),
  [Godot 4.6 iOS export](https://docs.godotengine.org/en/4.6/tutorials/export/exporting_for_ios.html),
  [Apple upload requirements](https://developer.apple.com/news/upcoming-requirements/)
- Install on a real iPhone and validate cold launch in airplane mode and while signed out, the
  complete practice loop, save and restore after relaunch, interruption and backgrounding, audio,
  portrait safe areas, and touch targets. If targeting iPad, validate layout and prepare iPad
  screenshots. Check the signed archive and privacy manifest, then deliver it to internal TestFlight.
  [Godot iOS export options](https://docs.godotengine.org/en/4.6/classes/class_editorexportplatformios.html)

## 2. Validate iCloud progress sync

Select **Include optional iCloud progress sync** when dispatching the iOS workflow.
The iOS 26+ Settings backup tile opts this installation into GameSave. A local reset disables
sync and retains the cloud copy. Re-enabling backup for the original account restores or merges
it. If the device changes iCloud accounts, the existing installation refuses to export its
previous owner's progress. A fresh installation can bind to the new account.
The following design and acceptance criteria govern device validation.

Use Apple’s **GameSave** framework on iOS and iPadOS 26 or later. It uses the player’s iCloud Drive
account independently of Game Center. Keep the local game available on every supported OS version.
If sync on older OS versions is a launch requirement, evaluate an iCloud Documents implementation
before choosing a transport. GameKit’s `GKSavedGame` uses an authenticated Game Center player.
Apple and Google cloud saves use separate accounts and storage, so this plan syncs progress
between Apple devices on the same iCloud account.
[Apple’s GameSave introduction](https://developer.apple.com/videos/play/wwdc2025/209/),
[GameSave directory API](https://developer.apple.com/documentation/gamesave/gssynceddirectory),
[GameKit saved games](https://developer.apple.com/documentation/gamekit/saving-the-player-s-game-data-to-an-icloud-account)

1. Record the Apple networking scope in the repository decisions. Build a small first-party native
   Godot plugin and an iOS-only autoload. Generate the iCloud Documents entitlements on each export,
   verify them in the signed archive, and weak-link the framework and check its availability at
   runtime when the deployment target predates iOS 26. Verify the GameSave directory lifecycle
   and pending uploads on a device before wiring the plugin into the game.
   [Godot iOS plugin format](https://docs.godotengine.org/en/stable/tutorials/platform/ios/ios_plugin.html),
   [Apple iCloud capabilities](https://developer.apple.com/documentation/xcode/configuring-icloud-services)
2. Keep `user://profile.json` as the source for play. Build a versioned Apple payload with an
   explicit field allowlist for learning progress, achievements, streaks, and cosmetics, including
   counters required for merging. Keep the optional nickname, device settings, and Google account
   bookkeeping local. Define and test a stable merge tie-breaker for this payload because the
   existing merge uses the local `profile_id` as its last tie-breaker. Validate remote input before
   merging and preserve device-local fields when writing the result.
   [Save system](SAVE_SYSTEM.md), [Save manager](../scripts/autoload/SaveManager.gd),
   [Merge rules](../scripts/app/CloudSaveMerge.gd)
3. Read and write the cloud copy asynchronously outside active practice. Keep sync outside the
   learning core and expose it in Settings with translations across all 21 shipped languages.
   Reuse the existing atomic save, pre-merge backup, and progress merge. For GameSave conflicts,
   merge the valid versions and commit the resolved cloud copy only after the merged local write
   succeeds. Leave practice available while pending, signed out, or unavailable. Decide the iOS
   default for sync and define what turning it off, switching iCloud accounts, resetting local
   progress, and deleting a cloud copy do. An account change needs a guard against uploading the
   previous user’s local data, and a reset needs a guard against resurrecting the old cloud copy.
   [Apple’s custom conflict resolution](https://developer.apple.com/documentation/gamesave/gamesavesynceddirectory/resolveconflicts%28with%3A%29),
   [Existing Android integration](GOOGLE_PLAY_GAMES.md)
4. Add tests for failure, retry, malformed payloads, lifecycle interruptions, and callbacks during
   active practice. On two physical devices prove first backup, reinstall restore, independent
   offline progress converging after reconnect, and no merge across different accounts. Check the
   network-free first run, the cloud toggle, and local reset with real devices. Run the full Godot
   test suite and boot smoke, and inspect a signed TestFlight build before public release.

## 3. Add Game Center achievements

The iOS integration starts with the App Store Connect catalog. The Windows Python tool previews
or synchronizes achievement drafts directly with Apple. Use `numblop_` followed
by the existing local ID for Apple’s permanent achievement identifier. Each achievement is visible
before earning, awards 10 Game Center points, and can be earned once. The importer reuses Numblop’s
localized goal as the description before and after earning and uploads the existing badge art.
The exporter applies storefront title overrides only where Apple’s 30-character limit requires them.
Use `--only numblop_first_steps` to provision a single draft before importing the rest.
[Game Center import instructions](RELEASES.md#game-center-achievement-drafts),
[Apple’s achievement creation endpoint](https://developer.apple.com/documentation/appstoreconnectapi/post-v2-gamecenterachievements)

Build with **Include optional Game Center achievements** in GitHub Actions for the Settings toggle
to appear. Sharing starts off. After opt-in and Apple sign-in, the app reads its last committed save
and sends a batch of achievement IDs and percentages. A trophy reaches 100% only when its local
grant and coin reward are saved. Failed reports are retried, and the next sign-in catches up on
offline play. The app pauses new reports during practice and on account changes. A new Apple account
requires a fresh opt-in. The local save drives practice, trophies, and rewards.

On a signed TestFlight build, play and earn **First Steps** while offline with Game Center off,
then reconnect, enable Game Center, and sign into a test account. Check the achievement in Apple's
Games app, verify that Numblop awarded the coins once, relaunch offline, then repeat with another
Apple account to verify opt-in. Apple lets prerelease testers use its live Game Center service,
so use dedicated test accounts. Submit the metadata for review once device validation is complete.
[Numblop achievement catalog](../scripts/app/AppAchievementCatalog.gd),
[Apple Game Center authentication](https://developer.apple.com/documentation/gamekit/authenticating-a-player),
[Game Center testing](https://developer.apple.com/help/app-store-connect/configure-game-center/overview-of-testing-game-center/),
[Enable Game Center for an app version](https://developer.apple.com/help/app-store-connect/configure-game-center/manage-an-app-version-for-game-center/)

## Store review and privacy

Confirm Kids Category and the age rating before finalizing store copy. Settings currently opens
the privacy policy in an external browser. For a Kids Category submission, make the policy easily
accessible in-app and put any external navigation behind an appropriate parental gate. If the
build includes sync or Game Center, update the bilingual policy source and both public policy
pages, then complete App Privacy based on the actual data sent and who can access it. Document
cloud retention and deletion separately from the local reset. Include reviewer steps for playing
offline and testing any optional Apple service.
[Settings implementation](../scripts/ui/SettingsScreen.gd), [Privacy policy source](privacy/index.md),
[Release workflow](RELEASES.md), [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/),
[App Privacy details](https://developer.apple.com/app-store/app-privacy-details/)
