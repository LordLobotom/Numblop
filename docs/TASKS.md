# Numblop Tasks

Status values: `TODO`, `WIP(@agent)`, `BLOCKED(reason)`, `DONE`.

- `D36 DONE` Prepared ten English 1179 × 2556 screenshots and two 886 × 1920 iPhone
  app previews in `store/app-store/iphone-6.1/en/`. The gameplay preview runs for 21 seconds
  and the map walkthrough runs for 19.5 seconds.

## Open work

Everything below this section is kept as a historical ledger of what each track built and which
files it owned. These release and M5 items remain open:

- `D34 WIP` Sign and upload the offline iPhone beta through GitHub Actions. The unsigned build
  has run on GitHub. The workflow can verify signing independently of TestFlight upload and checks
  app metadata, the Godot pack, and the privacy manifest. Verify the signed IPA, App Store Connect
  processing, and installation on a tester’s iPhone. Owns: iOS workflow, signing script, and the iOS
  sections of the release docs.
- `D35 DONE` Synchronize Game Center achievement drafts from the Numblop catalog on Windows.
  App Store Connect confirmed 27 drafts, 567 localizations, and 567 processed badges. Owns:
  achievement export, standalone App Store Connect importer, and release instructions.
- `C29 WIP` Mirror committed iOS achievement progress to Game Center on opt-in. The bridge,
  Settings, GitHub Actions build option, and Windows regression tests are in place. The build profile
  includes the OS binding required by godot-cpp. Verify the signed framework, opt-in, offline
  backfill, and account changes on an iPhone before release.
  Owns: Game Center runtime, iOS bridge and export, Settings, and state tests.
- `C30 TODO` Add opt-in GameSave backup and restore under the existing iCloud container. Verify
  reinstall restore, offline merges, account switching, and local reset on two Apple devices.
  Owns: Apple cloud transport, local merge coordination, Settings, and state tests.
- `A11 DONE` Separate deterministic free-practice generator for 10/20/30/40/50 questions, balanced
  explicit tables, mastery-driven smart review, permanent completed-table eligibility, and core
  tests. Progression slot plans are unchanged. Owns: `scripts/core/`, `tests/core/`.
- `B37 DONE` Free-practice setup with rounded checkmarked cards, active empty-selection smart review,
  no initial table preselection, Home action replacement, completed-table detail entry, standard
  secondary-page header/footer shell with no false active tab, ten-language text, and UI tests.
  Owns: `scenes/`, `scripts/ui/`,
  `localization/`, `tests/ui/`.
- `C27 DONE` Free-practice AppState/session boundary plus save v11 final-table completion migration
  and OR cloud merge, plus device-only remembered question length, with no new mistake or analytics
  history. Owns: `scripts/app/`, `scripts/autoload/`, `tests/state/`.
- `D29 DONE` Responsive captures for the free-practice setup and a completed table detail with its
  Practice action, in both review locales and all three viewport sizes. Owns: capture harness and
  smoke tests.
- `D30 DONE` Bump the complete Hungarian build to public version `0.5.3` / Play code `25`, produce
  the signed release AAB, and verify its signature, manifest, ABIs, permissions, and packaged
  Hungarian resources. Owns: version/export configuration, release documentation, and artifact
  verification.
- `B38 DONE` Add Brazilian and European Portuguese, Italian, Danish, Dutch, Japanese, Korean,
  Turkish, Vietnamese, and Indonesian to both language pickers, with complete translations,
  region-aware system locale resolution, supplied flags, offline CJK fonts, and catalog tests.
  Owns: language catalog, settings locale resolution, UI presentation, localization, fonts,
  project translation registration, release-localization export, tests, and localization docs.
- `B39 DONE` Add Hungarian to both language pickers using the supplied flag, with a complete
  Hungarian interface translation, device-locale resolution, Play achievement export mapping,
  catalog tests, and current language-count documentation. Owns: language catalog, localization,
  project translation registration and bootstrap import, locale/export tests, and localization docs.
- `B40 DONE` Add the supplied Halloween hat, glasses, necklace, and footwear to the 100-coin
  cosmetic store, with clean preview framing, all-language names, updated collection-achievement
  targets, and catalog tests. Owns: cosmetic catalog, localization, achievement targets, and state
  tests.
- `B41 DONE` Add the supplied Grumpy hat, glasses, necklace, and footwear to the 100-coin cosmetic
  store, with clean preview framing, all-language names, updated collection-achievement targets,
  and catalog tests. Owns: cosmetic catalog, localization, achievement targets, and state tests.
- `B42 DONE` Add independent Backgrounds and Music tabs with free Classic defaults, eight
  100-coin unlocks, offline previews, and persisted ownership and selection. Owns: theme assets,
  shop and runtime presentation, localization, profile fields and merge, and export verification.
- `B43 DONE` Give Cosmetics matching category pictograms, themed record cards with a preview
  toggle, and an artwork-only background preview. Owns: Cosmetics presentation and UI tests.
- `B44 DONE` Use the supplied artwork for all seven shop pictograms and five music discs.
  Verified responsive previews and packaged textures. Owns: shop artwork, presentation, and UI tests.
- `B45 DONE` Add themed ambient particles and bounded scenery tap and hold gestures to Home and
  the Backgrounds preview. Verified input routing, rendered effects, and bundled sprites.
  Owns: background effect assets, scenes, UI, and gesture tests.
- `B46 DONE` Derive all eight local collection goals from the shop, preserve earned trophies,
  and localize count-free descriptions. A12 supersedes the dynamic goals.
  Owns: achievement catalog, achievement presentation contracts, localization, and tests.
- `B47 DONE` Replace all 27 achievement icons with the supplied artwork, including Backgrounds
  and Music. Generate transparent 192 px app textures and 512 px Play Console PNGs.
  Owns: achievement artwork, resize tool, Trophy Screen asset tests, and release asset documentation.
- `C28 DONE` Map the Backgrounds and Music collections to their supplied Play Games IDs and verify
  sign-in backfill and the 27-achievement Console archive. Owns: Play Games catalog, backfill test,
  Console metadata, and release asset documentation.
- `A12 DONE` Restore the original fixed collection counts and localize the required quantities.
  Match the existing Console types, including standard unlocks for Backgrounds and Music.
  Owns: achievement targets and types, localized descriptions, tests, and Console export metadata.
- `D31 DONE` Bump the Halloween-cosmetics build to public version `0.5.4` / Play code `26`,
  produce the signed release AAB, and verify its signature, manifest, ABIs, permissions, and
  packaged resources. Owns: version/export configuration, release documentation, and artifact
  verification.
- `B48 DONE` Follow held mouse and touch input with repeating themed bursts on scenery and over
  Numblop. Owns: background effect, Home scene and input routing, and gesture tests.
- `D32 DONE` Audit Android package size and verify fresh builds. Ship static Noto fallback fonts
  and smaller runtime settings and wordmark textures, keep font licenses in builds, and repair
  clean-checkout import, Android template setup, and unsigned bundle export. Fix recovery writes
  that could replace a readable backup with a corrupt primary, reduce repeated achievement catalog
  construction, and make the opening animation safe to interrupt. See `docs/RELEASES.md` for
  measured APK, AAB, and estimated Play download sizes.
- `B49 DONE` Split the main scene UI tests by screen, shared layout, and theme, preserving all
  48 checks. Owns: `tests/ui/` and the corresponding test references in the architecture and
  decision docs.
- `D33 DONE` Document the player-facing changes since the Halloween build in `CHANGELOG.md`
  and link to it from `README.md`. Owns: changelog and README release references.

- `B32 DONE` Ship dedicated achievement artwork at 192 px in `TrophyScreen` and 512 px RGBA8 for
  Play Console, with the 1254 px originals kept out of git and out of every export. Adds 1.76 MB to
  the build instead of the ~41 MB the originals would have cost. Owns:
  `scripts/ui/TrophyScreen.gd`, `ui/achievements/`, `store/achievements/`,
  `tools/resize-achievement-icons.ps1`, `tests/ui/test_trophy_screen.gd`.
- `C26 DONE` P3 — push achievement unlocks and absolute step counts to Play Games, with a sign-in
  backfill of everything earned offline. Unlocks are immediate; steps refresh at round end. All of
  it stays inside the one autoload and a failed call costs a player nothing. Owns:
  `scripts/autoload/PlayGamesCatalog.gd`, `scripts/autoload/PlayGames.gd`,
  `tests/state/test_play_games.gd`, `tests/state/test_play_games_catalog.gd`.
  Remaining: verify on hardware that the achievements unlock in the Play Games app.
- `D27 DONE` Generate the Play Console bulk-achievement import (three CSVs plus icons) from the
  catalog and the ten-language string table, with the Play point budget checked in the suite. The
  ZIP is built on demand into git-ignored `artifacts/`. Owns:
  `tools/export-play-achievements.ps1`, `tests/smoke/export_play_achievements.gd`,
  `tests/smoke/ExportPlayAchievements.tscn`, `tests/smoke/test_play_achievements_export.gd`.
- `D28 TODO` Quests eligibility needs four achievements reliably reachable within an hour of play.
  Today only First Steps, Streak 10 and Streak 20 qualify; 500 XP is roughly fifty rounds and the
  first island needs every `2×` fact at mastery 100. Baseline achievement compliance is already met
  (25 > the required 10), so this only gates Quests. Adding an easy fourth means a new catalog entry
  and its coin reward, which is a learning-and-economy decision, not a packaging one.
- `B31 DONE` Stop the guided tutorial replaying on a restored profile, and shorten its shop detour
  to one Buy-button step that requires no purchase. The overlay now re-reads onboarding state on
  `EventBus.profile_reloaded` and holds the finger while `EventBus.external_restore_pending` is
  raised; the hats-tab and first-hat steps and the now-dead `CosmeticsScreen` accessors are gone.
  Owns: `scripts/ui/OnboardingTutorial.gd`, `scripts/ui/CosmeticsScreen.gd`,
  `scripts/autoload/EventBus.gd`, `scripts/autoload/PlayGames.gd`,
  `tests/ui/test_onboarding_tutorial.gd`, `tests/state/test_play_games.gd`.
- `D26 DONE` Replace/link the PGS Android OAuth credential for
  `cz.gutcloud.numblop` using the Play App Signing SHA-1
  `ED:48:7F:8E:CE:13:07:05:A1:6D:3E:45:70:F9:4A:B3:4F:BF:C1:B7`. After Console propagation, hardware
  code 16 signed in and issued live snapshot load/save calls. Reinstall recovery remains part of the
  physical-device checklist. Owns: authenticated Play/Cloud Console configuration and that evidence.
- `C25 DONE` Keep every cloud write and runtime reload outside active practice. Per-answer saves
  coalesce until the round settles, and a snapshot response already in flight is retried without
  touching the local profile. Owns: `scripts/autoload/AppState.gd`, `EventBus.gd`, `PlayGames.gd`,
  `tests/state/test_play_games.gd`.
- `C24 DONE` Request Google Play Games sign-in automatically once per Android launch while
  cloud backup is enabled; failure remains silent and offline play remains unchanged. Owns:
  `scripts/autoload/PlayGames.gd`, `tests/state/test_play_games.gd`.
- `D25 DONE` Produce and verify the automatic-sign-in Android build (`0.4.4`, code `16`).
  Owns: version/export configuration, release documentation, and artifact verification.
- `C23 DONE` Provide an explicit, user-initiated Play Games sign-in path after the
  automatic session check returns signed out, without prompting during startup. Owns:
  `scripts/autoload/PlayGames.gd`, `tests/state/test_play_games.gd`.
- `B36 DONE` Make the cloud tile's signed-out state visible and reuse the settings dialog
  to offer Sign in or Turn off backup without increasing the settings card height. Owns:
  `scripts/ui/SettingsScreen.gd`, `localization/strings.csv`, `tests/ui/test_main_scene.gd`.
- `D24 DONE` Produce and verify the signed Android fix build (`0.4.3`, code `15`). Owns:
  version/export configuration, release documentation, and artifact verification.
- `D2 BLOCKED(no authorized physical Android device connected)` Physical Android install/run/log
  smoke command and checklist. Depends: C3. Owns: `tools/`, `docs/RELEASES.md`, smoke tests.
- `D18 TODO` Release execution, remaining item: complete the physical-device checklist (unblocks
  D2). The public privacy site, keystore, signing, AAB verification, and a first internal-track
  upload (`0.4.0` / code `12`) are all done. Depends: D2, D14–D17.
  Owns: release workflow (manual steps).
- `C22 BLOCKED(upstream snapshot API has no conflict-resolution call)` Finish P2 cloud convergence
  when a release of https://github.com/godot-sdk-integrations/godot-play-game-services exposes a
  supported `resolveConflict` bridge, then replace the addon wholesale per `VENDORED.txt` and
  complete the physical two-device matrix. The implemented path preserves and merges both
  candidates locally, reports that backup needs attention, and blocks upload for that launch.
  Owns: `scripts/autoload/PlayGames.gd`, vendor replacement as a whole, and `tests/state/`.
- `D23 TODO` Data safety is configured, the Families policy commitment is enabled, and the public
  Czech/English privacy URLs return HTTP 200. Re-check target-audience and content-rating answers,
  and reconcile the live policy's analytics wording with the recorded declaration before any
  networking build reaches a track.

The active milestone is M5, Google Play Games Services, specified in
[`GOOGLE_PLAY_GAMES.md`](GOOGLE_PLAY_GAMES.md). Its offline prerequisites, sign-in code, and normal
cloud path are implemented; `C22`, `D2`, `D18`, and `D23` are the remaining gates.

**Reading this file:** it records what was built and by which track, not what the game does today.
For current behavior use [`GAME_DESIGN.md`](GAME_DESIGN.md), [`ARCHITECTURE.md`](ARCHITECTURE.md),
and [`SAVE_SYSTEM.md`](SAVE_SYSTEM.md); several entries below describe a save version or a catalog
that has since been superseded.

## Foundation

- `A0 DONE` Learning rules, 80-fact profile, deterministic session generator, core tests.
  Owns: `scripts/core/`, `tests/core/`.
- `B0 DONE` Portrait home scene, theme, localization catalog, UI contract test.
  Owns: `scenes/`, `scripts/ui/`, `ui/`, `localization/`, `tests/ui/`.
- `C0 DONE` Local settings, save manager, app state, persistence test.
  Owns: `scripts/autoload/`, `tests/state/`.
- `D0 DONE` Project configuration, runner, environment/export tools, presets, smoke test.
  Owns: `project.godot`, `export_presets.cfg`, `tools/`, `tests/run_tests.gd`,
  `tests/test_case.gd`, `tests/smoke/`.

## M1 tasks

- `A1 DONE` Session runtime/result model and per-answer audit records. Depends: A0.
  Owns: `scripts/core/SessionResult.gd`, `tests/core/test_session_result.gd`.
- `A2 DONE` Distractor-quality rules and edge-case tests for ×0, ×1, and repeated products.
  Depends: A0. Owns: `scripts/core/SessionGenerator.gd`, `tests/core/test_distractors.gd`.
- `A3 DONE` Prefer unique facts within each 10-question series and repeat only after a required
  adaptive pool is exhausted. Depends: A0. Owns: session generator and generator tests.
- `A4 DONE` Replace the table gate with the confirmed 9-of-10 facts at 80 mastery rule, including
  boundary and permanent-unlock tests. Depends: A0. Owns: learning rules/profile and core tests.
- `B1 DONE` Opening/logo scene, remembered language choice, bundled UI font, and license.
  Depends: B0. Owns: opening scene/script, `ui/fonts/`, localization keys, UI tests.
- `B2 DONE` Interactive blob home, idle/petting reactions, hearts, and coin/XP/level display.
  Depends: B1. Owns: home/blob scenes and scripts, UI tests.
- `B3 DONE` Practice screen for four- and six-choice modes. Depends: A0, B1.
  Owns: `scenes/screens/PracticeScreen.tscn`, `scripts/ui/PracticeScreen.gd`, UI tests.
- `B4 DONE` Custom numeric keypad and calm answer feedback, including the complete equation after
  a wrong answer. Depends: B3.
  Owns: keypad scene/script and UI tests.
- `B5 DONE` Single-tap chest, shake/open sequence, reward count-up, and automatic return-home flow.
  Depends: A1, B2, B4, C2. Owns: reward scenes/scripts, translation keys, UI tests.
- `B6 DONE` Home crest navigation, stage map, bold Play label, and audible music/SFX.
  Depends: B5, C4. Owns: home/map scenes and scripts, main UI flow, audio presentation,
  translation keys, and UI tests.
- `B7 DONE` Settings screen, four-crest navigation, and expanded interaction sound palette.
  Depends: B6, C5. Owns: settings scene/script, home/map navigation changes, audio-player
  presentation, localization keys, audio provenance, and UI tests.
- `B8 DONE` Continuous mastery progress on the map and bilingual next-island reveal flow.
  Depends: B6, C6. Owns: map/main presentation, localization keys, UI tests, responsive captures.
- `B9 DONE` Compact Cosmetics shop, body-color shader, supplied hat/glasses cards and aligned
  character layers, lock/check/coin treatment, purchase UI, and hanger navigation. Depends: B8,
  C7. Owns: cosmetic UI, shader, localization, and UI tests.
- `B10 DONE` Shared four-value home stats bar and bilingual Trophy milestone list. Depends: B9,
  C8. Owns: home/trophy/main UI, localization, and UI tests.
- `B11 DONE` Centered responsive stage trail and tappable bilingual ten-fact island detail.
  Depends: B8, C9. Owns: map scene/script, main back flow, localization, and UI tests.
- `B12 DONE` Add the supplied duck cap and three-necklace Cosmetics row with aligned 768px home
  rendering and artifact clipping. Depends: B9, C10. Owns: catalog/UI presentation, character
  layer, localization, shader, and UI tests.
- `B13 DONE` Apply red/yellow/gold/green fact-detail colors and replace the native exit prompt with
  a compact responsive themed overlay. Depends: B11. Owns: map/settings/main UI and UI tests.
- `B14 DONE` Center Cosmetics item grids within the wider Web layout while preserving the compact
  phone presentation. Depends: B9. Owns: Cosmetics scene and responsive artifacts.
- `B15 DONE` Center the Cosmetics, Trophy, and Settings content in a 540 px column on wide
  displays while preserving the existing phone margins. Owns: shared responsive UI margin,
  affected scenes, and UI tests.
- `B16 DONE` Clear retained answer focus, suppress sticky hover only on touch devices, and restart
  Web music inside the first user gesture for mobile-browser audio policies. Owns: practice/main
  UI and UI tests.
- `B17 DONE` Apply the shared centered 540 px wide-display layout to Home and Map so their top
  content, main content, and bottom navigation align with every other navigation screen. Owns:
  Home/Map scenes and responsive UI tests.
- `B18 DONE` Rename Czech mastery bands, use the red/purple/orange/green presentation, and show
  localized fact-milestone feedback with level-up and coin SFX. Owns: localization, practice/map
  UI, audio scene wiring, and UI tests.
- `B19 DONE` Keep mastery-milestone feedback visible for 3.6 seconds while allowing an early
  full-overlay tap to continue. Owns: practice feedback scene/script, localization, and UI tests.
- `B20 DONE` Show the localized public application version in the Settings header. Owns:
  settings scene/script, localization, and UI tests.
- `B21 DONE` Restructure fact-milestone feedback into a success title, prominent bold fact,
  standalone mastery-band name, and coin reward. Owns: practice scene/script, localization, and
  UI tests.
- `B22 DONE` Replace Web-fragile checkmark and legend-dot glyphs with drawn shapes, and present a
  sixth yellow body-color swatch in the compact Cosmetics row. Owns: UI scenes/scripts,
  localization, and UI tests.
- `C1 DONE` Session controller, per-answer mastery saves, and discard-on-interruption behavior.
  Depends: A1. Owns: `scripts/app/SessionController.gd`, autoload changes, state tests.
- `C2 DONE` Local coin/XP/level persistence and atomic application of the accuracy-linked M1
  reward. Depends: A1, C1. Owns: app state/save changes and state tests.
- `C3 DONE` Android pause/resume/back lifecycle handling. Depends: C1.
  Owns: app controller/autoload changes and state tests.
- `C4 DONE` Read-only map stage presentation state for the UI. Depends: C1.
  Owns: `scripts/autoload/AppState.gd` map-state contract and state tests.
- `C5 DONE` Persistent music/SFX volume and mute preferences with audio-bus application.
  Depends: C0. Owns: `SettingsManager`, audio settings signal/bus contract, and state tests.
- `C6 DONE` Didactic table-unlock event and continuous read-only map progress contract.
  Depends: A0, C1, C4. Owns: session/app coordination, domain signals, and state tests.
- `C7 DONE` Versioned local cosmetic inventory with atomic 100-coin body-color, hat, and glasses
  purchase/equip persistence. Depends: C2. Owns: catalog/state, save/app coordination, state tests.
- `C8 DONE` Persistent cross-series correct-answer streak and timestamped increasing-record history,
  saved atomically per answer. Depends: C1. Owns: streak model, save/app coordination, state tests.
- `C9 DONE` Read-only per-fact mastery-band projection for map island details, including a 99%
  pre-unlock display cap. Depends: C6. Owns: app-state map contract and state tests.
- `C10 DONE` Backward-compatible necklace ownership and equipped-state persistence in save version
  6. Depends: C7. Owns: local cosmetics, save/app projection, and state tests.
- `C11 DONE` Project the 9-of-10 gate into map completion state while retaining the tenth fact's
  real mastery value. Depends: A4, C9. Owns: app-state map projection and state tests.
- `C12 DONE` Detect upward 60/80/90 fact-band crossings in app state and atomically grant a
  separate 5-coin mastery milestone bonus before each answer save. Owns: local progress, app-state
  coordination, persistence tests, and the shared UI presentation dictionary.
- `C13 DONE` Add yellow to the persistent body-color catalog under the existing 100-coin contract.
  Owns: cosmetic catalog and state tests.
- `D1 DONE` Responsive screenshot smoke harness at 390×844 and 450×900. Depends: B3.
  Owns: QA scripts, smoke scenes/tests, `artifacts/` output contract.
- `D2 BLOCKED(no authorized physical Android device connected)` Physical Android install/run/log
  smoke command and checklist. Depends: C3.
  Owns: `tools/`, `docs/RELEASES.md`, smoke tests.
- `D3 DONE` Add the stage map to responsive portrait capture coverage. Depends: B6.
  Owns: responsive capture script, command, and harness test.
- `D4 DONE` Add Settings to responsive portrait capture coverage. Depends: B7.
  Owns: responsive capture script, command, and harness test.
- `D5 DONE` Add compact Cosmetics states and an equipped 768px accessory-alignment home state to
  bilingual responsive captures. Depends: B9. Owns: capture harness and artifact verification.
- `D6 DONE` Add the shared streak bar and populated Trophy history to bilingual responsive capture
  coverage. Depends: B10, C8. Owns: capture harness and artifact verification.
- `D7 DONE` Use the supplied Numblop branding icon for the project, Windows executable, and both
  Android launcher export presets. Owns: project/export icon configuration and smoke contract.
- `D8 DONE` Add the populated island fact detail to bilingual responsive captures at both portrait
  sizes. Depends: B11, C9. Owns: capture harness and artifact verification.
- `D9 DONE` Add a supplied duck-cap plus duck-necklace home alignment state and expanded Cosmetics
  catalog to bilingual responsive captures. Depends: B12, C10. Owns: capture harness and artifacts.
- `D10 DONE` Add the responsive custom exit confirmation to bilingual captures at both portrait
  sizes. Depends: B13. Owns: capture harness and artifacts.
- `D11 DONE` Refresh the root README with the current M1 loop, learning gate, local progression,
  QA/export commands, repository map, and documentation entry points. Owns: `README.md`.
- `D12 DONE` Add a threadless adaptive Web export, targeted template installer, static HTTP/MIME
  smoke server, and 390×844/900×900 responsive QA coverage. Owns: Web preset, `tools/`, smoke
  tests, release documentation, and responsive harness.
- `D13 DONE` Define the public application version in project configuration and verify that the
  Windows and Android export versions stay aligned. Owns: project configuration and smoke tests.

## M4 tasks

- `B23 DONE` Optional local nickname UI: home name pill, kid-friendly top-anchored name dialog
  with LineEdit and 48px+ actions, Android Back integration, localization, and the `home_name`
  responsive capture state. Depends: C14. Owns: home scene/script, main back flow, localization,
  UI tests, capture harness.
- `B24 DONE` Switch the primary typeface from Fredoka to Baloo 2 (variable + Noto Sans fallback,
  OFL bundled), keeping the bold 0.8-embolden variant and Czech glyph coverage. Owns: `ui/fonts/`,
  theme, scene font references, UI tests, docs.
- `B25 DONE` Add the supplied pirate eye patch to the glasses catalog under the 100-coin contract.
  Owns: cosmetic catalog, localization, and state tests.
- `B26 DONE` Belly-color row in the Cosmetics color tab: labeled body/belly swatch rows, shared
  swatch preview/purchase flow, and shader belly mask on the blob. Depends: C15. Owns: cosmetics
  scene/script, blob character, shader, localization, UI tests, capture harness.
- `C14 DONE` Save version 7: optional sanitized nickname (`LocalNickname`, max 16 chars) and a
  stable random `profile_id`, preserved across every save path and cleared on profile reset.
  Owns: save manager, app state, event bus, and state tests.
- `C15 DONE` Belly-color catalog (free cream + six 100-coin pastels) with backward-compatible
  cosmetics persistence in save v7. Owns: cosmetic catalog, local cosmetics, app state, state
  tests.
- `D14 DONE` Adaptive Android launcher icons (foreground/background/monochrome 432px), proper
  192px legacy icon, and branded boot splash. Owns: `ui/branding/android/`, project/export
  configuration, and smoke contract.
- `D15 DONE` Release manifest fixes: VIBRATE permission for the chest haptic, Android device
  backup enabled, and the 0.2.1 / version-code-2 bump across all presets. Owns: export presets,
  project configuration, smoke contract, `docs/RELEASES.md`.
- `D16 DONE` AAB verification tool (`tools/verify-aab.ps1`): structure, both ABIs, jarsigner
  signature, and optional bundletool manifest assertions. Owns: `tools/`, release documentation.
- `D17 DONE` Store submission kit: bilingual privacy policy for GitHub Pages (`docs/privacy/`),
  512px store icon, 1024×500 feature graphic, 9:16 store screenshot harness
  (`tools/capture-store.ps1` → versioned `store/screenshots/`), bilingual listing texts, and the
  repository LICENSE. Owns: `store/`, `docs/index.md`, `docs/privacy/`, capture harness, LICENSE.
- `D18 TODO` Release execution originally covered keystore generation, AAB signing/verification,
  GitHub Pages, physical-device validation, and the first internal upload. The keystore, signing,
  verification, and `0.4.0` / code `12` upload are done; Pages and device validation remain.
  Depends: D2, D14–D17. Owns: release workflow (manual steps).
- `A9 DONE` Achievement catalog (first round, four streak tiers, one full-mastery island per
  table) and per-fact session mastery gains, both pure and deterministic. Owns: achievement
  catalog, session result, core tests.
- `B27 DONE` Steam-style Trophy tab: best-streak header and achievement cards with icon, title,
  description, progress, and coin reward. Depends: A9, C16. Owns: trophy UI, localization,
  UI tests.
- `B28 DONE` Unified end-of-round page around the single treasure chest: mastery gains above,
  chest in the middle, itemized coin rewards (round, mastery bonus, achievements, total) below,
  all revealed step by step, then held until the auto-return or a tap anywhere. Depends: B27.
  Owns: reward UI, localization, UI tests.
- `C16 DONE` Achievement persistence in save v8: once-only reward grants, the completed-session
  counter, and retroactive evaluation of existing saves on load. Depends: A9. Owns: local
  achievements, local progress, save manager, app state, state tests.
- `D19 DONE` Responsive captures for the island achievement list and the fully revealed
  end-of-round page. Depends: B28. Owns: capture harness, capture command, smoke tests.
- `A10 DONE` Deterministic dot-visualization decomposition and layout solver for the wrong-answer
  correction, with an exhaustive fit test across all 80 facts. Owns: `scripts/core/`, core tests.
- `B29 DONE` Domino dot correction moment on the wrong-answer feedback panel: drawn control,
  staggered reveal, continue withheld until the picture completes, bilingual hints. Depends: A10.
  Owns: practice scene/script, `scripts/ui/DotFactVisual.gd`, localization, UI tests.
- `D20 DONE` Responsive captures for the correction moment (typical 7×4 and the 9×9 worst case).
  Depends: B29. Owns: capture harness, capture command, smoke tests.

## M2 tasks

- `C17 DONE` Save v9 onboarding state (`completed` plus the resumed step), pre-v9 saves adopted
  as onboarded, and profile reset replaying the tutorial. Owns: local onboarding, save manager,
  app state, state tests.
- `B30 DONE` One-time guided finger tutorial over the whole loop, plus the target accessors the
  screens expose for it. Depends: C17. Owns: `scenes/Main.tscn`, `scripts/ui/OnboardingTutorial.gd`,
  practice/cosmetics/map target accessors, UI tests.
- `B31 DONE` Cosmetics color page fits the readable column (wrapped belly row, inset color-tab
  icon) and the Play caption sits on the pill face. Owns: cosmetics scene/script, home scene,
  UI tests.
- `B32 DONE` Drag-anywhere touch scrolling on every scrolling screen, with the child's press
  canceled once the gesture is taken over, plus hidden scrollbars. Owns: `scripts/ui/TouchScrollContainer.gd`,
  scrolling scenes, UI tests.
- `D21 DONE` Test runner awaits each test so gestures can be exercised across real frames.
  Owns: `tests/run_tests.gd`.
- `B33 DONE` Petting is a stroke across the avatar; a tap does nothing. Bilingual hint updated,
  and the reaction draws its voice from a three-clip no-repeat pool.
  Owns: `scripts/ui/BlobCharacter.gd`, blob scene audio, localization, UI tests.

## M5 tasks — Google Play Games Services

Phase P0 only. Everything from P1 onwards waits on `D18` and a decision entry; see
[`GOOGLE_PLAY_GAMES.md`](GOOGLE_PLAY_GAMES.md) §10 for the phase order.

- `C18 DONE` Save version 10 and the durability work cloud synchronisation needs, all offline:
  atomic write through a temporary file with the previous save kept as a recoverable backup,
  fall-through loading, `SaveManager.delete_profile`, an explicit `SaveMigration` step, a monotonic
  `save_counter` with an injectable clock, unknown-field preservation, the inert `cloud` block, and
  the `CoinLedger` buckets with a back-fill that reproduces every existing balance exactly. Owns:
  `scripts/autoload/SaveManager.gd`, `scripts/app/CoinLedger.gd`, `scripts/app/SaveMigration.gd`,
  `scripts/app/LocalCloudSync.gd`, `scripts/app/LocalProgress.gd`, `CosmeticCatalog.CATEGORIES`,
  app-state save wiring, and `tests/state/`.
- `C19 DONE` `scripts/app/CloudSaveMerge.gd`: the pure two-save merge from
  [`GOOGLE_PLAY_GAMES.md`](GOOGLE_PLAY_GAMES.md) §7 — commutative except for this device's own
  identity, monotonic on mastery and unlocks, unioning items, achievements and streak records, and
  recomputing the balance through `CoinLedger`. No networking. Owns: `scripts/app/CloudSaveMerge.gd`
  and `tests/state/test_cloud_save_merge.gd`. Depends: C18.
- `D22 DONE` Network permissions and Gradle builds on both Android presets, the contract-test
  rewrite that replaces the `permissions/internet=false` pin with permission assertions of its own,
  and `tools/install-play-games-plugin.ps1` wired into `tools/export.ps1`. Owns: `export_presets.cfg`,
  `tools/`, `tests/smoke/test_project_contract.gd`. Depends: C19.
- `C21 DONE` `scripts/autoload/PlayGames.gd`: isolated sign-in wrapper that is a no-op on every
  non-Android build, plus the `play_games/enabled` setting and the test that no gameplay system may
  reference the autoload. It initially gated startup behind opt-in; the later P1 decision made cloud
  default-on and left Google/Family Link as the account gate. Owns: `scripts/autoload/PlayGames.gd`,
  `SettingsManager`, `project.godot` autoload list, `tests/state/test_play_games.gd`.
- `D23 DONE` Plugin spike: `godot-sdk-integrations/godot-play-game-services` v3.4.0 vendored
  unmodified at `addons/GodotPlayGameServices/`, the game id set as an export option on both Android
  presets, and `tools/install-play-games-plugin.ps1` deleted as redundant and conflicting. Owns:
  `addons/`, `export_presets.cfg`, `tools/export.ps1`. Depends: D22.
- `B34 DONE` Cloud-save tile in Settings — a third icon tile beside Sound and Vibration with a drawn
  cloud, hidden unless a usable plugin is present, on by default, three accessible states. Owns:
  `scenes/screens/SettingsScreen.tscn`, `scripts/ui/SettingsScreen.gd`, `ui/icon/icon_cloud_*.svg`,
  `localization/strings.csv`, `tests/ui/test_main_scene.gd`, the `settings_cloud` capture state.
  Depends: C21.
- `B35 DROPPED` Parent gate in front of the cloud-save switch. Google and Family Link already own
  the account decision for supervised children; a second, weaker gate would be theatre and would
  cost honest players their backup. See the 2026-08-13 decision entry.
- `C20 DONE` Seeded cloud-merge writes above both parent counters; added the fixed-name snapshot
  payload, normal load/merge/upload path, first-sign-in handling, pause/save triggers, newer-schema
  refusal, account binding, `.premerge` recovery, runtime reload, and exact read-back acknowledgement.
  A plugin-level conflict is merged durably on-device and upload is blocked because v3.4.0 exposes
  no conflict-resolution call. Upload verification is capped after three consecutive mismatches,
  and Settings exposes every fail-closed block as a fourth accessible state. Depends: C19, D22.
- Compliance gate: the bilingual privacy policy and exact Console worksheet are updated; applying
  the Data safety, Families/target-audience, and content-rating answers remains `D23` and must happen
  before any networking build reaches a track.

- iOS iCloud progress sync implemented behind the export option. Signed provisioning and
  two-device restore, conflict and account-switch validation remain open.
- Fixed the iOS bridge metadata mismatch reported by App Store Connect as 90208 for build
  17.1. The upload workflow checks the arm64 deployment target against the packaged framework
  plist before upload. App Store Connect validation awaits the next signed build.

- Updated the iOS release workflow for the iOS 27 SDK after the ITMS-90725 warning on build 18.1.
  Signed artifact verification is pending the next manually dispatched build.

Claim the lowest-numbered unblocked task in your track. Only the stated owner changes the task's
owned files; coordinate contract changes through the owning track.
