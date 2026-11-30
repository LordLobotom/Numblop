# Numblop iOS Release Plan

**Status** Draft for owner review

Numblop can ship on the App Store with its existing local save. Apple offers iCloud for
progress recovery and Game Center for features such as achievements and leaderboards.
The proposed sequence is an offline TestFlight build, followed by optional iCloud sync
and then Game Center achievements if desired. The first public release can include
iCloud if it passes the two-device and privacy checks below.
[Apple Developer Program](https://developer.apple.com/programs/),
[GameSave](https://developer.apple.com/documentation/gamesave),
[Game Center overview](https://developer.apple.com/help/app-store-connect/configure-game-center/overview-of-game-center)

## What the owner needs to provide

| When | What we need |
| --- | --- |
| First signed TestFlight build | An active Apple Developer Program membership, the Apple **Team ID** from Membership details, and the registered explicit **bundle ID**. `cz.gutcloud.numblop` is the proposed iOS bundle ID if available on the intended Apple team. Confirm the intended seller before registering it. |
| First signed TestFlight build | Access to a Mac that can run a supported Xcode version and one physical iPhone. Use Xcode automatic signing on the Mac with authorized team access. The owner or a teammate with the appropriate role creates the App Store Connect app record with the matching bundle ID, a primary language, and an internal SKU such as `numblop-ios`. |
| iCloud testing | Enable **iCloud Documents** for the App ID and attach a container, proposed as `iCloud.cz.gutcloud.numblop`. Use two Apple devices with the same test iCloud account and access to another test account for isolation checks. |
| Store submission | Confirm whether to use Apple’s Kids Category and its age band, and whether to target iPad at launch. Confirm the support URL, App Review contact, release territories, and App Store Connect compliance answers, including trader status. |
| Game Center, if selected | Enable the Game Center capability and create achievement IDs in App Store Connect. Derive the IDs from Numblop’s existing achievement catalog. |

The Team ID, bundle ID, container ID, and achievement IDs are configuration values and can be
shared. A manual Xcode and TestFlight workflow needs no App Store Connect API key, OAuth client
secret, or player credentials. The account owner signs in to Xcode directly. If a later automation
needs an API key, keep its `.p8` file in the CI secret store. Keep passwords, verification codes,
and signing private keys out of chat and source control.
[Apple Developer enrollment](https://developer.apple.com/help/account/membership/program-enrollment/),
[Register an App ID](https://developer.apple.com/help/account/identifiers/register-an-app-id/),
[Create the app record](https://developer.apple.com/help/app-store-connect/create-an-app-record/add-a-new-app/),
[App Store Connect build uploads](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds/),
[EU trader status](https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements/)

## 1. Export an offline iOS build

- The current presets cover Windows, Android debug, Android release, and Web. Add an iOS preset
  with portrait orientation, the intended device families, the existing icon source, and iOS
  build numbering. Export with Godot 4.6.2 and matching templates on macOS, then archive and upload
  using Xcode. Apple currently requires Xcode 26 or later with the iOS 26 SDK or later for uploads.
  Set the minimum installable iOS version based on Godot support and physical-device testing.
  [Current presets](../export_presets.cfg),
  [Godot 4.6 iOS export](https://docs.godotengine.org/en/4.6/tutorials/export/exporting_for_ios.html),
  [Apple upload requirements](https://developer.apple.com/news/upcoming-requirements/)
- Install on a real iPhone and validate cold launch in airplane mode and while signed out, the
  complete practice loop, save and restore after relaunch, interruption and backgrounding, audio,
  portrait safe areas, and touch targets. If targeting iPad, validate layout and prepare iPad
  screenshots. Check the signed archive and privacy manifest, then deliver it to internal TestFlight.
  [Godot iOS export options](https://docs.godotengine.org/en/4.6/classes/class_editorexportplatformios.html)

## 2. Add iCloud progress sync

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

## 3. Add Game Center achievements if desired

Expose optional Game Center access from Settings. Keep achievements unlockable locally and report
earned achievements after successful Game Center authentication. Reuse the existing catalog, map
stable IDs, and submit the localized titles, descriptions, and artwork for review. Review Apple’s
child and communication restrictions before adding any leaderboard or other social features.
[Numblop achievement catalog](../scripts/app/AppAchievementCatalog.gd),
[Apple Game Center authentication](https://developer.apple.com/documentation/gamekit/authenticating-a-player),
[App Store Connect achievement setup](https://developer.apple.com/help/app-store-connect/configure-game-center/manage-achievements/)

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
