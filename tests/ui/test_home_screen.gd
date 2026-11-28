extends NumblopTestCase

const SceneTestHelpers = preload("res://tests/ui/scene_test_helpers.gd")


func test_home_crest_navigation_uses_requested_artwork_and_bold_play_font() -> void:
    var packed: PackedScene = load("res://scenes/screens/HomeScreen.tscn")
    check(packed != null, "Home scene must load")
    if packed == null:
        return
    var scene := packed.instantiate()
    var expected_paths := {
        "OutfitButton": "res://ui/crests/crest_outfit.png",
        "MapButton": "res://ui/crests/crest_map.png",
        "HomeButton": "res://ui/crests/crest_home.png",
        "TrophyButton": "res://ui/crests/crest_trophy.png",
        "SettingsButton": "res://ui/crests/crest_settings.png",
    }
    for button_name in expected_paths:
        var button := SceneTestHelpers.nav_button(scene, button_name)
        equal(button.texture_normal.resource_path, expected_paths[button_name], button_name)
    var navigation_row := scene.get_node("SafeArea/Content/Navigation/NavigationRow")
    var navigation_order: Array[String] = []
    for item in navigation_row.get_children():
        navigation_order.append(str(item.name))
    equal(
        navigation_order,
        ["OutfitItem", "MapItem", "HomeItem", "TrophyItem", "SettingsItem"],
        "Home remains the middle footer item"
    )
    var play_label: Label = scene.get_node("%PlayLabel")
    equal(
        play_label.get_theme_font("font").resource_path,
        "res://ui/fonts/Baloo2Bold.tres",
        "Play uses the bold font"
    )
    # The label is a full-rect child of the 340x104 %PlayButton, so these offsets exist only
    # to place it on the lit face rather than on the button box. The face is now drawn by
    # PlayButton rather than measured off a PNG, so the numbers come from its constants:
    #   body   = 340x104 inset by OUTLINE_WIDTH 5  -> y 5..99
    #   face   = body minus LIP_HEIGHT 8 at the foot -> y 5..91, centre 48
    #   glyph  = 30% of the face height, its tip GLYPH_RIGHT_MARGIN 24 from the body's
    #            right edge -> it occupies roughly x 289..311
    # "Hrát" at font size 36 is about 110 px wide, so a centred label spans 114..224 and
    # clears the glyph comfortably.
    equal(play_label.offset_left, 20.0, "Play label sits right of the pill's left edge")
    equal(play_label.offset_right, -22.0, "Play label still clears the triangle glyph")
    equal(
        (play_label.offset_left + 340.0 + play_label.offset_right) / 2.0,
        169.0,
        "Play text centres 169 px across the button"
    )
    equal(play_label.offset_bottom, -8.0, "Play label sits on the lit pill face")
    equal(
        (play_label.offset_top + 104.0 + play_label.offset_bottom) / 2.0,
        48.0,
        "Play text centres on the drawn face, 48 px down the button"
    )
    scene.free()


func test_home_uses_one_stats_bar_with_the_flame_streak() -> void:
    var packed: PackedScene = load("res://scenes/screens/HomeScreen.tscn")
    check(packed != null, "Home scene must load")
    if packed == null:
        return
    var scene := packed.instantiate()
    check(scene.get_node("%StatsBar") is PanelContainer, "One shared stats background")
    check(scene.get_node_or_null("SafeArea/Content/Stats/CoinsPanel") == null, "No coin card")
    check(scene.get_node_or_null("SafeArea/Content/Stats/XpPanel") == null, "No XP card")
    check(scene.get_node("%StreakLabel") is Label, "Visible streak count")
    equal(
        scene.get_node("%FlameIcon").texture.resource_path,
        "res://ui/crests/crest_flame.png",
        "Streak flame artwork"
    )
    check(scene.has_method("set_streak"), "Home accepts streak presentation state")
    scene.free()


func test_home_nickname_button_and_dialog_have_touch_ready_contracts() -> void:
    var packed: PackedScene = load("res://scenes/screens/HomeScreen.tscn")
    check(packed != null, "Home scene must load")
    if packed == null:
        return
    var scene := packed.instantiate()
    var nickname_button: Button = scene.get_node("%NameButton")
    check(nickname_button is Button, "Nickname button exists")
    check(nickname_button.custom_minimum_size.y >= 48.0, "Nickname button touch target")
    var dialog: Control = scene.get_node("%NameDialog")
    check(dialog is Control, "Name dialog overlay exists")
    check(not dialog.visible, "Name dialog starts hidden")
    var name_input: LineEdit = scene.get_node("%NameInput")
    check(name_input is LineEdit, "Name input is a virtual-keyboard LineEdit")
    equal(name_input.max_length, 16, "Nickname length matches LocalNickname.MAX_LENGTH")
    check(
        scene.get_node("%NameSaveButton").custom_minimum_size.y >= 48.0,
        "Save touch target"
    )
    check(
        scene.get_node("%NameCancelButton").custom_minimum_size.y >= 48.0,
        "Cancel touch target"
    )
    check(scene.has_method("show_name_dialog"), "Home can open the name dialog")
    check(scene.has_method("close_name_dialog_if_open"), "Android Back can close the dialog")
    var scene_tree := Engine.get_main_loop() as SceneTree
    scene_tree.root.add_child(scene)
    check(not scene.close_name_dialog_if_open(), "Closed dialog does not consume Back")
    dialog.visible = true
    check(scene.close_name_dialog_if_open(), "Open dialog consumes Back")
    check(not dialog.visible, "Back hides only the name dialog")
    scene.free()


func test_home_screen_displays_progress_without_calculating_it() -> void:
    var packed: PackedScene = load("res://scenes/screens/HomeScreen.tscn")
    check(packed != null, "Home scene must load")
    if packed == null:
        return
    var scene := packed.instantiate()
    check(scene.has_method("set_progress_totals"), "Home accepts progression state")
    check(scene.get_node("%CoinsLabel") is Label, "Coin total")
    check(scene.get_node("%XpLabel") is Label, "Experience total")
    check(scene.get_node("%LevelLabel") is Label, "Level total")
    equal(scene.get_node("%CoinsLabel").text, "0", "Initial coins")
    equal(scene.get_node("%XpLabel").text, "0", "Initial experience")
    equal(scene.get_node("%LevelLabel").text, "HOME_LEVEL", "Localized level key")
    scene.free()


func test_blob_home_has_idle_pet_and_heart_reactions() -> void:
    var packed: PackedScene = load("res://scenes/components/BlobCharacter.tscn")
    check(packed != null, "Blob scene must load")
    if packed == null:
        return
    var blob := packed.instantiate()
    check(blob.custom_minimum_size.x >= 48.0, "Blob pet target width")
    check(blob.custom_minimum_size.y >= 48.0, "Blob pet target height")
    check(blob.has_signal("petted"), "Blob pet signal")
    check(blob.has_method("react_to_pet"), "Blob pet reaction")
    check(blob.get_node("%IdleTimer").autostart, "Blob idle timer")
    check(blob.has_node("HeartLayer"), "Heart reaction layer")
    # Petting is now a stroke a child repeats, so one clip on a loop would wear out fast.
    var pet_voice := blob.get_node("%PetVoicePlayer").stream as AudioStreamRandomizer
    check(pet_voice != null, "Petting draws from a pool, not a single clip")
    if pet_voice != null:
        equal(
            pet_voice.playback_mode,
            AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS,
            "The same pet sound never lands twice in a row"
        )
        var pet_clips: Array[String] = []
        for index in pet_voice.streams_count:
            pet_clips.append(pet_voice.get_stream(index).resource_path)
        pet_clips.sort()
        equal(
            pet_clips,
            [
                "res://audio/sfx/cheers_wee_1.mp3",
                "res://audio/sfx/cheers_wee_2.mp3",
                "res://audio/sfx/giggle.mp3",
            ],
            "Numblop giggles or cheers when stroked"
        )
    equal(blob.get_node("%PetVoicePlayer").bus, "SFX", "Pet sounds follow the SFX volume")
    equal(
        blob.get_node("%Body").texture.resource_path,
        "res://assets/characters/numblop/body/body.png",
        "Blob body asset"
    )
    check(blob.has_method("set_body_color"), "Blob accepts shader-based body colors")
    check(blob.has_method("set_belly_color"), "Blob accepts shader-based belly colors")
    check(blob.has_method("set_hat"), "Blob accepts 768 px hat overlays")
    check(blob.has_method("set_glasses"), "Blob accepts 768 px glasses overlays")
    check(blob.has_method("set_necklace"), "Blob accepts 768 px necklace overlays")
    equal(blob.get_node("%HatAccessory").anchor_left, -0.25, "Hat canvas x offset")
    equal(blob.get_node("%HatAccessory").anchor_right, 1.25, "Hat canvas width")
    check(
        is_equal_approx(blob.get_node("%HatAccessory").anchor_top, -175.0 / 512.0),
        "Hat canvas uses the tuned 175 px vertical offset"
    )
    check(
        is_equal_approx(blob.get_node("%GlassesAccessory").anchor_top, -175.0 / 512.0),
        "Glasses canvas uses the tuned 175 px vertical offset"
    )
    check(
        is_equal_approx(blob.get_node("%GlassesAccessory").anchor_bottom, 593.0 / 512.0),
        "Glasses canvas keeps its 768 px height"
    )
    check(
        is_equal_approx(blob.get_node("%NecklaceAccessory").anchor_top, -175.0 / 512.0),
        "Necklace shares the tuned accessory offset"
    )
    check(
        is_equal_approx(blob.get_node("%NecklaceAccessory").anchor_bottom, 593.0 / 512.0),
        "Necklace canvas keeps its 768 px height"
    )
    var necklace_material := blob.get_node("%NecklaceAccessory").material as ShaderMaterial
    check(necklace_material != null, "Necklace artifact-clipping material")
    if necklace_material != null:
        equal(
            necklace_material.shader.resource_path,
            "res://ui/shaders/necklace_artifact_clip.gdshader",
            "Necklace source artifacts are clipped"
        )
    check(load("res://ui/shaders/numblop_body_color.gdshader") is Shader, "Body-color shader")
    equal(blob.HEART_TEXTURE.resource_path, "res://assets/vfx/hearh.png", "Heart asset")
    blob.free()
