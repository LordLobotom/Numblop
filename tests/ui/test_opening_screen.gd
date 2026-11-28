extends NumblopTestCase


func test_opening_screen_uses_wordmark_and_touch_ready_language_choices() -> void:
    var packed: PackedScene = load("res://scenes/screens/OpeningScreen.tscn")
    check(packed != null, "Opening scene must load")
    if packed == null:
        return
    var scene := packed.instantiate()
    var tree := Engine.get_main_loop() as SceneTree
    tree.root.add_child(scene)
    scene.set_anchors_preset(Control.PRESET_TOP_LEFT)
    scene.size = Vector2(390.0, 844.0)
    await tree.process_frame
    var logo: TextureRect = scene.get_node("%Logo")
    equal(scene.OPENING_LOCALE, "en", "Opening screen language")
    check(logo.texture != null, "Opening screen must show the Numblop wordmark")
    if logo.texture != null:
        equal(
            logo.texture.resource_path,
            "res://ui/branding/numblop_wordmark.png",
            "Opening wordmark path"
        )
        check(
            maxi(logo.texture.get_width(), logo.texture.get_height()) <= 1024,
            "Opening wordmark uses a 1024 px or smaller runtime texture"
        )
    # The fixed five-column grid avoids an HFlowContainer retaining a transient one-item-per-row
    # minimum height after the selected-language label changes.
    var buttons: GridContainer = scene.get_node("%LanguageButtons")
    equal(
        buttons.get_child_count(),
        LanguageCatalog.LANGUAGES.size(),
        "Every shipped language is offered on first launch"
    )
    equal(buttons.columns, 5, "The opening picker keeps five flags in every row")
    for language in LanguageCatalog.LANGUAGES:
        var locale := String(language["locale"])
        var flag_button: TextureButton = scene.language_button(locale)
        check(flag_button != null, "%s has a flag button" % locale)
        if flag_button == null:
            continue
        check(flag_button.custom_minimum_size.y >= 48.0, "%s touch target" % locale)
        var flag: TextureRect = flag_button.get_node("Flag")
        equal(
            flag.texture.resource_path,
            LanguageCatalog.flag_path(locale),
            "%s flag path" % locale
        )
        check(
            flag.custom_minimum_size.y < flag_button.custom_minimum_size.y,
            "The flag is smaller than the touch target it sits in"
        )
        check(flag_button.get_node("Check") is CheckmarkIcon, "%s drawn checkmark" % locale)
        check(flag_button.disabled, "%s waits for the panel to be revealed" % locale)
    # Five touch targets plus their gaps must stay inside the narrow content column.
    var flags_per_row := 5
    var separation := float(buttons.get_theme_constant("h_separation"))
    var flag_width: float = (scene.FLAG_SIZE as Vector2).x
    var row_width := float(flags_per_row) * (flag_width + separation) - separation
    var narrowest_column := 390.0 - 2.0 * 16.0
    check(
        row_width <= narrowest_column,
        "Five flags fit one row at the narrowest width (needs %d of %d)" % [
            int(row_width), int(narrowest_column)
        ]
    )
    # Choosing a language is two steps: mark a flag, then confirm. Nothing may commit on the first
    # tap, so Continue stays inert and the name line stays empty until something is picked.
    var continue_button: Button = scene.get_node("%ContinueButton")
    var selected_label: Label = scene.get_node("%SelectedLanguageLabel")
    check(continue_button.disabled, "Continue waits for a language")
    check(continue_button.custom_minimum_size.y >= 48.0, "Continue touch target")
    check(selected_label.text.is_empty(), "No language name before a choice is made")
    var panel: VBoxContainer = scene.get_node("%LanguagePanel")
    equal(
        [
            panel.get_child(1).name,
            panel.get_child(2).name,
            panel.get_child(3).name,
        ],
        [&"LanguageButtons", &"SelectedLanguageLabel", &"ContinueButton"],
        "Panel reads flags, then the chosen name, then Continue"
    )
    # Selecting no longer writes a save file, so the round trip is safe to exercise here.
    scene.reveal_language_choices_now()
    scene._on_language_selected("cs")
    await tree.process_frame
    await tree.process_frame
    check(scene.language_button("cs").get_node("Check").visible, "Chosen flag is marked")
    check(not scene.language_button("de").get_node("Check").visible, "Other flags are unmarked")
    check(not continue_button.disabled, "Continue wakes up once a language is chosen")
    equal(selected_label.text, "Čeština", "The chosen language names itself")
    equal(continue_button.text, "Pokračovat", "Continue speaks the chosen language")
    check(logo.global_position.y >= 0.0, "Selecting a language keeps the logo on screen")
    check(scene.get_node("%LanguagePrompt").global_position.y >= 0.0, "Prompt stays on screen")
    check(
        continue_button.get_global_rect().end.y <= scene.size.y,
        "Selecting a language keeps Continue on screen"
    )
    TranslationServer.set_locale("en")
    tree.root.remove_child(scene)
    scene.free()


func test_selected_opening_layout_stays_inside_a_phone_subviewport() -> void:
    var viewport := SubViewport.new()
    viewport.size = Vector2i(390, 844)
    var tree := Engine.get_main_loop() as SceneTree
    tree.root.add_child(viewport)
    var scene: OpeningScreen = (
        load("res://scenes/screens/OpeningScreen.tscn") as PackedScene
    ).instantiate()
    scene.theme = load("res://ui/theme.tres")
    viewport.add_child(scene)
    scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    await tree.process_frame
    scene.reveal_language_choices_now()
    scene.language_button("en").pressed.emit()
    for frame in 5:
        await tree.process_frame
    RenderingServer.force_draw()
    await tree.process_frame
    var logo: TextureRect = scene.get_node("%Logo")
    var prompt: Label = scene.get_node("%LanguagePrompt")
    var continue_button: Button = scene.get_node("%ContinueButton")
    check(
        logo.get_global_rect().position.y >= 0.0,
        "Selected opening logo stays visible: %s" % logo.get_global_rect()
    )
    check(
        prompt.get_global_rect().position.y >= 0.0,
        "Selected opening prompt stays visible: %s" % prompt.get_global_rect()
    )
    check(
        continue_button.get_global_rect().end.y <= viewport.size.y,
        "Selected opening action stays visible: %s" % continue_button.get_global_rect()
    )
    viewport.queue_free()
    await tree.process_frame
    TranslationServer.set_locale("en")


func test_opening_finishes_the_intro_for_first_launch_and_returning_players() -> void:
    var packed: PackedScene = load("res://scenes/screens/OpeningScreen.tscn")
    var tree := Engine.get_main_loop() as SceneTree
    var previous_preference := SettingsManager.locale_preference
    var previous_locale := TranslationServer.get_locale()

    SettingsManager.locale_preference = OpeningScreen.FIRST_LAUNCH_LOCALE
    var first_launch: OpeningScreen = packed.instantiate()
    tree.root.add_child(first_launch)
    await tree.process_frame
    first_launch._intro_tween.custom_step(1.0)
    check(first_launch.language_panel.visible, "First launch opens the language chooser")
    first_launch.free()

    SettingsManager.locale_preference = "cs"
    var returning_launch: OpeningScreen = packed.instantiate()
    tree.root.add_child(returning_launch)
    await tree.process_frame
    returning_launch._intro_tween.custom_step(1.0)
    check(not returning_launch.language_panel.visible, "Returning players skip the chooser")
    returning_launch._intro_tween.custom_step(0.6)
    await tree.create_timer(0.4).timeout
    check(not is_instance_valid(returning_launch), "Returning players exit the opening screen")

    SettingsManager.locale_preference = previous_preference
    TranslationServer.set_locale(previous_locale)


func test_every_shipped_language_has_a_flag_and_a_registered_catalog() -> void:
    # A language is only real when all three line up: a row in the catalog, a flag on disk, and
    # a compiled .translation the project actually loads. Missing any one fails silently at
    # runtime -- an untranslated screen shows raw keys like MAP_TITLE.
    var registered := PackedStringArray(
        ProjectSettings.get_setting("internationalization/locale/translations")
    )
    for language in LanguageCatalog.LANGUAGES:
        var locale := String(language["locale"])
        check(
            ResourceLoader.exists(LanguageCatalog.flag_path(locale)),
            "%s flag exists: %s" % [locale, LanguageCatalog.flag_path(locale)]
        )
        check(
            not LanguageCatalog.name_key(locale).is_empty(),
            "%s names itself through the catalog" % locale
        )
        var translation_path := "res://localization/strings.%s.translation" % locale
        check(
            registered.has(translation_path),
            "%s is registered in project.godot" % locale
        )
