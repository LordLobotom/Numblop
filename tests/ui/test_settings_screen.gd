extends NumblopTestCase

const SceneTestHelpers = preload("res://tests/ui/scene_test_helpers.gd")


class FakeCloudSignInClient:
    extends Node

    signal user_authenticated(is_authenticated: bool)

    var sign_in_calls := 0

    func is_authenticated() -> void:
        pass

    func sign_in() -> void:
        sign_in_calls += 1


## A Google account switch that cannot work is worse than no switch: a guardian would flip it and
## nothing would happen. So the row hides itself unless a usable plugin is actually present, which
## is never the case on Windows, on the Web, or in this test run without a stand-in.
func test_the_play_games_row_stays_hidden_until_a_plugin_can_serve_it() -> void:
    var scene: SettingsScreen = (
        load("res://scenes/screens/SettingsScreen.tscn") as PackedScene
    ).instantiate()
    var tree := Engine.get_main_loop() as SceneTree
    tree.root.add_child(scene)

    var tile: Control = scene.get_node("%CloudItem")
    check(not tile.visible, "No plugin means the row keeps its original two tiles")

    var fake_plugin := Node.new()
    var fake_client := Node.new()
    PlayGames._set_plugin_for_test(fake_plugin, fake_client)
    scene.refresh_play_games()
    check(tile.visible, "A usable plugin reveals the third tile")

    PlayGames._set_plugin_for_test(null)
    scene.refresh_play_games()
    check(not tile.visible, "Losing the plugin hides it again")

    fake_plugin.free()
    fake_client.free()
    tree.root.remove_child(scene)
    scene.free()


func test_a_wrapping_cloud_caption_leaves_the_three_tiles_on_one_line() -> void:
    # The reported bug, reproduced: with the tiles centred, the two-line caption that Czech,
    # Norwegian, Finnish and Swedish all produce for "Backup on" made its own item taller than its
    # siblings, which pushed Sound and Vibration *down* while the cloud button stayed at the top.
    # This is the one case the responsive captures cannot show, because the tile hides itself on a
    # build without the plugin -- so it is asserted against a real layout pass instead.
    var scene: SettingsScreen = (
        load("res://scenes/screens/SettingsScreen.tscn") as PackedScene
    ).instantiate()
    var tree := Engine.get_main_loop() as SceneTree
    tree.root.add_child(scene)
    scene.size = Vector2(390, 844)
    var fake_plugin := Node.new()
    var fake_client := Node.new()
    PlayGames._set_plugin_for_test(fake_plugin, fake_client)
    scene.refresh_play_games()

    var caption: Label = scene.get_node("%CloudCaption")
    # Deliberately longer than the two lines the captions reserve. Two lines alone would not prove
    # anything -- the reserved height already makes the three items equally tall in that case, so
    # centred items would still line up. Overflowing it is what isolates the alignment.
    caption.text = "Sikkerhetskopien trenger tilsyn"
    await tree.process_frame
    await tree.process_frame
    await tree.process_frame

    check(caption.get_line_count() >= 3, "The caption really does outgrow its reserved height")
    var tops: Array[float] = []
    for toggle_name in ["MuteButton", "HapticsButton", "CloudButton"]:
        tops.append((scene.get_node("%%%s" % toggle_name) as Control).global_position.y)
    equal(
        snappedf(tops.max() - tops.min(), 0.5),
        0.0,
        "All three tiles start at the same height, whatever the caption below them does"
    )

    PlayGames._set_plugin_for_test(null)
    fake_plugin.free()
    fake_client.free()
    tree.root.remove_child(scene)
    scene.free()


func test_the_cloud_tile_is_lit_by_the_setting_and_names_the_session_separately() -> void:
    # The tile follows the switch, like the two beside it -- a light that ignored the tap would
    # not be a switch. Whether Google actually let the device in is carried by the accessible
    # name, which is the only place on this screen that can say it.
    var scene: SettingsScreen = (
        load("res://scenes/screens/SettingsScreen.tscn") as PackedScene
    ).instantiate()
    var tree := Engine.get_main_loop() as SceneTree
    tree.root.add_child(scene)
    # The screen has a debounce timer that saves preferences, and it saves to the real settings
    # file. Bracketing the whole case is the only reliable guard.
    var restore_settings: Variant = preserve_settings_file()

    SettingsManager.play_games_enabled = true
    scene.refresh_from_settings()
    var tile: IconToggle = scene.get_node("%CloudButton")
    var caption: Label = scene.get_node("%CloudCaption")
    check(tile.button_pressed, "Cloud save is on by default")
    equal(tile.icon, tile.icon_on, "On shows the cloud")
    equal(caption.text, tr("SETTINGS_CLOUD_SIGN_IN"), "Signed out is visible without a tooltip")
    equal(
        tile.tooltip_text,
        tr("SETTINGS_CLOUD_WAITING_ACCESSIBLE"),
        "On but not signed in is a state of its own, not silence"
    )

    SettingsManager.play_games_enabled = false
    scene.refresh_from_settings()
    check(not tile.button_pressed, "A deliberate opt-out darkens the tile")
    equal(tile.icon, tile.icon_off, "Off shows the struck-through cloud")
    equal(caption.text, tr("SETTINGS_CLOUD_OFF"), "The caption also names the opt-out")
    equal(tile.tooltip_text, tr("SETTINGS_CLOUD_OFF_ACCESSIBLE"), "And says so")

    SettingsManager.play_games_enabled = true
    scene.refresh_from_settings()
    PlayGames._set_cloud_state(&"conflict_saved_locally")
    equal(caption.text, tr("SETTINGS_CLOUD_ATTENTION"), "A blocked backup is visible")
    equal(
        tile.tooltip_text,
        tr("SETTINGS_CLOUD_ATTENTION_ACCESSIBLE"),
        "A fail-closed conflict is spoken instead of looking healthy forever"
    )
    PlayGames._set_cloud_state(&"signed_out")

    tree.root.remove_child(scene)
    scene.free()
    restore_settings_file(restore_settings)


func test_signed_out_cloud_tile_offers_sign_in_or_a_real_opt_out() -> void:
    var restore_settings: Variant = preserve_settings_file()
    SettingsManager.play_games_enabled = true
    var fake_plugin := Node.new()
    var fake_client := FakeCloudSignInClient.new()
    PlayGames._set_plugin_for_test(fake_plugin, fake_client)

    var scene: SettingsScreen = (
        load("res://scenes/screens/SettingsScreen.tscn") as PackedScene
    ).instantiate()
    var tree := Engine.get_main_loop() as SceneTree
    tree.root.add_child(scene)

    scene._on_cloud_toggled(false)
    check(scene.get_node("%ExitDialog").visible, "The signed-out tile explains both choices")
    check(scene.get_node("%CloudButton").button_pressed, "Opening the choice does not opt out")
    equal(
        scene.get_node("%ConfirmExitButton").text,
        tr("SETTINGS_CLOUD_DIALOG_SIGN_IN"),
        "The primary action signs in"
    )
    scene._confirm_exit()
    equal(fake_client.sign_in_calls, 1, "The explicit action reaches Google sign-in")
    check(SettingsManager.play_games_enabled, "Attempting sign-in keeps backup enabled")

    scene._on_cloud_toggled(false)
    scene._on_cancel_dialog()
    check(not SettingsManager.play_games_enabled, "The alternative remains a genuine opt-out")
    check(not scene.get_node("%CloudButton").button_pressed, "The tile reflects the opt-out")

    tree.root.remove_child(scene)
    scene.free()
    PlayGames._set_plugin_for_test(null)
    fake_plugin.free()
    fake_client.free()
    restore_settings_file(restore_settings)


func test_the_sound_tile_is_lit_when_sound_is_audible() -> void:
    # The tile says "Sound" but the stored setting is a mute, so the two are inverses. Get
    # that backwards and the screen confidently reports the opposite of the truth.
    var scene: SettingsScreen = (
        load("res://scenes/screens/SettingsScreen.tscn") as PackedScene
    ).instantiate()
    var tree := Engine.get_main_loop() as SceneTree
    tree.root.add_child(scene)
    var restore_settings: Variant = preserve_settings_file()

    # Set the autoload fields directly: saving here would write a real settings file.
    SettingsManager.audio_muted = false
    SettingsManager.haptics_enabled = true
    scene.refresh_from_settings()
    var sound: IconToggle = scene.get_node("%MuteButton")
    var haptics: IconToggle = scene.get_node("%HapticsButton")
    check(sound.button_pressed, "Audible sound lights the tile")
    equal(sound.icon, sound.icon_on, "Audible sound shows the on icon")
    check(haptics.button_pressed, "Enabled vibration lights the tile")

    SettingsManager.audio_muted = true
    SettingsManager.haptics_enabled = false
    scene.refresh_from_settings()
    check(not sound.button_pressed, "Muted sound darkens the tile")
    equal(sound.icon, sound.icon_off, "Muted sound shows the off icon")
    equal(haptics.icon, haptics.icon_off, "Disabled vibration shows the off icon")

    tree.root.remove_child(scene)
    scene.free()
    restore_settings_file(restore_settings)


func test_settings_toggles_keep_their_colour_under_a_parked_touch_pointer() -> void:
    # The lit tile sits in `hover_pressed` for as long as Android's emulated pointer stays on
    # it, which is forever. Letting the theme own that slot painted the tile dark green and it
    # stayed that way after the tap -- the setting looked stuck rather than switched.
    var toggle := IconToggle.new()
    var tree := Engine.get_main_loop() as SceneTree
    tree.root.add_child(toggle)
    toggle.button_pressed = true
    toggle.refresh()
    var normal := toggle.get_theme_stylebox("normal") as StyleBoxFlat
    check(normal != null, "A lit tile draws its own resting box")
    for state in ["hover", "pressed", "hover_pressed", "focus", "disabled"]:
        var style := toggle.get_theme_stylebox(state) as StyleBoxFlat
        check(
            normal != null and style != null and style.bg_color == normal.bg_color,
            "Lit tile keeps its colour while %s" % state
        )
    tree.root.remove_child(toggle)
    toggle.free()


func test_settings_screen_has_language_audio_mute_and_safe_exit_controls() -> void:
    var packed: PackedScene = load("res://scenes/screens/SettingsScreen.tscn")
    check(packed != null, "Settings scene must load")
    if packed == null:
        return
    var scene := packed.instantiate()
    check(scene.has_method("refresh_from_settings"), "Settings can refresh persisted state")
    check(scene.has_signal("home_requested"), "Settings footer can return home")
    check(scene.has_signal("exit_requested"), "Settings exposes confirmed exit")
    check(scene.get_node_or_null("%BackButton") == null, "Settings has no top back arrow")
    check(
        scene.get_node_or_null("%EnglishLabel") == null
        and scene.get_node_or_null("%CzechLabel") == null,
        "Language names are tooltips, not printed captions"
    )
    for slider_name in ["MusicSlider", "SfxSlider"]:
        var slider: HSlider = scene.get_node("%%%s" % slider_name)
        check(slider.custom_minimum_size.y >= 48.0, "Audio slider touch target")
        equal(slider.max_value, 100.0, "Audio percent range")
    # Both settings are icon tiles rather than switches: at 390 wide a CheckButton stretched
    # into a full-width green bar that read as another action, with its state in a small knob.
    for toggle_name in ["MuteButton", "HapticsButton"]:
        var toggle: IconToggle = scene.get_node("%%%s" % toggle_name)
        check(toggle.toggle_mode, "%s holds a state" % toggle_name)
        check(toggle.custom_minimum_size.y >= 48.0, "%s touch target" % toggle_name)
        check(toggle.icon_on != null and toggle.icon_off != null, "%s has both faces" % toggle_name)
        check(toggle.icon_on != toggle.icon_off, "%s looks different when off" % toggle_name)
        for texture in [toggle.icon_on, toggle.icon_off]:
            if texture != null:
                check(
                    maxi(texture.get_width(), texture.get_height()) <= 256,
                    "%s uses a 256 px or smaller runtime icon" % toggle_name
                )
    check(scene.get_node("%SoundCaption") is Label, "Sound tile is captioned")
    check(scene.get_node("%HapticsCaption") is Label, "Vibration tile is captioned")
    # The three tiles are one row of equals, and the tallest caption decides the row height. Centred
    # items would float the two short captions downwards and leave the cloud tile visibly higher
    # than its siblings the moment a language wraps "Backup on" onto two lines -- which Czech,
    # Norwegian and Finnish all do. Top alignment plus a reserved second line keeps the icons on one
    # line, and keeps `Close game` from moving as the cloud caption changes state.
    var toggle_row: HBoxContainer = (
        scene.get_node("%SoundCaption").get_parent().get_parent() as HBoxContainer
    )
    for item in toggle_row.get_children():
        equal(
            (item as VBoxContainer).alignment,
            BoxContainer.ALIGNMENT_BEGIN,
            "%s tops its tile out with the others" % item.name
        )
    for caption_name in ["SoundCaption", "HapticsCaption", "CloudCaption"]:
        var caption: Label = scene.get_node("%%%s" % caption_name)
        equal(caption.custom_minimum_size.y, 40.0, "%s reserves a second line" % caption_name)
        equal(caption.autowrap_mode, TextServer.AUTOWRAP_WORD, "%s wraps" % caption_name)
    check(scene.get_node("%PrivacyButton").custom_minimum_size.y >= 48.0, "Privacy touch target")
    equal(
        SettingsScreen.privacy_policy_url("cs"),
        "https://numblop.gutcloud.cz/cs/privacy/",
        "Settings opens the published policy URL"
    )
    equal(
        SettingsScreen.privacy_policy_url("en_US"),
        "https://numblop.gutcloud.cz/en/privacy/",
        "A regional locale still resolves to its published policy page"
    )
    equal(
        SettingsScreen.privacy_policy_url("de"),
        "https://numblop.gutcloud.cz/en/privacy/",
        "An unpublished language falls back to the English policy"
    )
    check(scene.get_node("%ExitButton").custom_minimum_size.y >= 48.0, "Exit touch target")
    check(scene.get_node("%ExitDialog") is Control, "Custom exit confirmation overlay")
    check(scene.has_method("show_exit_confirmation"), "Settings can open the exit confirmation")
    check(
        scene.has_method("close_exit_confirmation_if_open"),
        "Back can close the exit confirmation first"
    )
    check(scene.get_node("%DialogPanel") is PanelContainer, "Modern rounded dialog panel")
    check(scene.get_node("%DialogButtons") is BoxContainer, "Responsive dialog button layout")
    check(
        scene.get_node("%CancelExitButton").custom_minimum_size.y >= 48.0,
        "Cancel exit touch target"
    )
    check(
        scene.get_node("%ConfirmExitButton").custom_minimum_size.y >= 48.0,
        "Confirm exit touch target"
    )
    var scene_tree := Engine.get_main_loop() as SceneTree
    scene_tree.root.add_child(scene)
    equal(
        scene.get_node("%PrivacyButton").text,
        tr("SETTINGS_PRIVACY"),
        "The privacy policy is reachable in the current language"
    )
    # The flags are generated from LanguageCatalog once the screen enters the tree, so there is
    # nothing to inspect before this point. They are the only label the language row has, so the
    # picture is drawn at 38 px inside a 48 px button: the finger still gets its touch target.
    for language in LanguageCatalog.LANGUAGES:
        var locale := String(language["locale"])
        var language_button: TextureButton = scene.language_button(locale)
        check(language_button != null, "%s has a flag button" % locale)
        if language_button == null:
            continue
        check(language_button.custom_minimum_size.y >= 48.0, "%s touch target" % locale)
        var flag: TextureRect = language_button.get_node("Flag")
        equal(
            flag.texture.resource_path,
            LanguageCatalog.flag_path(locale),
            "%s shows its own flag" % locale
        )
        equal(flag.custom_minimum_size, Vector2(38.0, 38.0), "Flag picture size")
        check(
            flag.custom_minimum_size.y < language_button.custom_minimum_size.y,
            "The flag is smaller than the touch target it sits in"
        )
        check(language_button.get_node("Check") is CheckmarkIcon, "%s drawn checkmark" % locale)
    var version_label: Label = scene.get_node("%VersionLabel")
    var app_version := str(ProjectSettings.get_setting("application/config/version"))
    check(version_label.text.contains(app_version), "Settings shows the configured app version")
    check(
        not scene.get_node("SafeArea/Content/Header").is_ancestor_of(version_label),
        "Version sits in its own card below the settings list"
    )
    check(scene.get_node_or_null("%SubtitleLabel") == null, "Settings header carries only its title")
    scene.set_anchors_preset(Control.PRESET_TOP_LEFT)
    scene.size = Vector2(390.0, 844.0)
    scene._update_exit_dialog_layout()
    check(scene.get_node("%DialogButtons").vertical, "Small dialog stacks its actions")
    check(
        scene.get_node("%DialogPanel").custom_minimum_size.x <= 350.0,
        "Small dialog keeps safe side margins"
    )
    scene.size = Vector2(450.0, 900.0)
    scene._update_exit_dialog_layout()
    check(not scene.get_node("%DialogButtons").vertical, "Wide dialog uses one action row")
    check(not scene.close_exit_confirmation_if_open(), "Closed dialog does not consume Back")
    scene.get_node("%ExitDialog").visible = true
    check(scene.close_exit_confirmation_if_open(), "Open dialog consumes Back")
    check(not scene.get_node("%ExitDialog").visible, "Back hides only the exit dialog")
    equal(
        SceneTestHelpers.nav_button(scene, "SettingsButton").texture_normal.resource_path,
        "res://ui/crests/crest_settings.png",
        "Settings crest"
    )
    equal(
        SceneTestHelpers.nav_button(scene, "HomeButton").texture_normal.resource_path,
        "res://ui/crests/crest_home.png",
        "Home crest"
    )
    scene.free()
