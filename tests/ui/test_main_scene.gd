extends NumblopTestCase

const SceneTestHelpers = preload("res://tests/ui/scene_test_helpers.gd")


func test_main_scene_has_touch_ready_portrait_controls() -> void:
    var packed: PackedScene = load("res://scenes/Main.tscn")
    check(packed != null, "Main scene must load")
    var scene := packed.instantiate()
    var home: HomeScreen = scene.get_node("HomeScreen")
    var play_button: PlayButton = home.get_node("%PlayButton")
    check(play_button.custom_minimum_size.y >= 48.0, "Play touch target")
    for button_name in ["OutfitButton", "MapButton", "HomeButton", "TrophyButton", "SettingsButton"]:
        var crest_button := SceneTestHelpers.nav_button(home, button_name)
        check(crest_button.custom_minimum_size.y >= 48.0, "%s touch target" % button_name)
    check(home.get_node_or_null("%LanguageSelect") == null, "No language picker on home")
    check(scene.has_node("HomeScreen"), "Main scene must contain the blob home")
    check(scene.has_node("MapScreen"), "Main scene must contain the stage map")
    check(scene.has_node("SettingsScreen"), "Main scene must contain settings")
    check(scene.has_node("CosmeticsScreen"), "Main scene must contain cosmetics")
    check(scene.has_node("TrophyScreen"), "Main scene must contain streak records")
    check(scene.has_node("PracticeSetupScreen"), "Main scene must contain free-practice setup")
    check(scene.has_node("OpeningScreen"), "Main scene must start with the opening overlay")
    scene.free()


func test_main_scene_bundles_audible_music_and_confirm_sfx() -> void:
    var packed: PackedScene = load("res://scenes/Main.tscn")
    check(packed != null, "Main scene must load")
    if packed == null:
        return
    var scene := packed.instantiate()
    var music: AudioStreamPlayer = scene.get_node("%MusicPlayer")
    var sfx: AudioStreamPlayer = scene.get_node("%UiSfxPlayer")
    check(not music.autoplay, "Web-safe music waits for a user gesture")
    equal(music.stream.resource_path, "res://audio/music/backround_music.ogg", "Music asset")
    equal(sfx.stream.resource_path, "res://audio/sfx/button.mp3", "Button SFX asset")
    equal(music.bus, "Music", "Music uses its volume bus")
    equal(sfx.bus, "SFX", "UI sounds use their volume bus")
    equal(
        scene.get_node("%AnswerSfxPlayer").stream.resource_path,
        "res://audio/sfx/Menu_Select_00.wav",
        "Answer selection sound"
    )
    equal(
        scene.get_node("%PageSfxPlayer").stream.resource_path,
        "res://audio/sfx/turn_page.wav",
        "Screen transition sound"
    )
    equal(
        scene.get_node("%MilestoneSfxPlayer").stream.resource_path,
        "res://audio/sfx/level_up_chime.mp3",
        "Mastery milestone level-up sound"
    )
    equal(
        scene.get_node("%CoinSfxPlayer").stream.resource_path,
        "res://audio/sfx/coin2.wav",
        "Mastery milestone coin sound"
    )
    check(music.volume_db > -20.0, "Music is not effectively silent")
    scene.free()


func test_the_cheer_picks_a_different_clip_each_time() -> void:
    var packed: PackedScene = load("res://scenes/Main.tscn")
    check(packed != null, "Main scene must load")
    if packed == null:
        return
    var scene := packed.instantiate()
    var cheer: AudioStreamPlayer = scene.get_node("%CheerSfxPlayer")
    var randomizer := cheer.stream as AudioStreamRandomizer
    check(randomizer != null, "The cheer draws from a pool, not a single clip")
    if randomizer == null:
        scene.free()
        return
    equal(randomizer.streams_count, 4, "All four cheer takes are in the pool")
    equal(
        randomizer.playback_mode,
        AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS,
        "The same cheer never lands twice in a row"
    )
    var clips: Array[String] = []
    for index in randomizer.streams_count:
        clips.append(randomizer.get_stream(index).resource_path)
    clips.sort()
    equal(
        clips,
        [
            "res://audio/sfx/cheers_wee_1.mp3",
            "res://audio/sfx/cheers_wee_2.mp3",
            "res://audio/sfx/cheers_yeah.mp3",
            "res://audio/sfx/cheers_yoho.mp3",
        ],
        "Cheer pool contents"
    )
    equal(cheer.bus, "SFX", "The cheer follows the sound-effects volume")
    scene.free()


func test_celebration_sounds_never_start_on_the_same_frame() -> void:
    # A milestone fires four sounds. They are meant to overlap at the tails and read as
    # one celebration, but starting together just sounds like a single noisy blast.
    var main: GDScript = load("res://scripts/ui/Main.gd")
    var offsets: Array[float] = [
        0.0,  # the answer click, played the instant an answer is submitted
        main.MILESTONE_CHIME_DELAY_SECONDS,
        main.MILESTONE_CHEER_DELAY_SECONDS,
        main.MILESTONE_COIN_DELAY_SECONDS,
    ]
    for index in range(1, offsets.size()):
        check(
            offsets[index] - offsets[index - 1] >= 0.1,
            "Milestone sound %d starts clear of the one before it" % index
        )
    check(
        main.CORRECT_SFX_DELAY_SECONDS >= 0.1,
        "An ordinary correct answer does not stack two sounds on one frame"
    )
    var reward: GDScript = load("res://scripts/ui/RewardScreen.gd")
    check(
        reward.PAYOUT_SFX_DELAY_SECONDS >= 0.1,
        "The coin payout starts clear of the experience sound"
    )


func test_main_scene_defers_streamed_music_until_web_audio_is_unlocked() -> void:
    var packed: PackedScene = load("res://scenes/Main.tscn")
    check(packed != null, "Main scene must load")
    if packed == null:
        return
    var scene := packed.instantiate()
    var music_player: AudioStreamPlayer = scene.get_node("%MusicPlayer")
    var ui_sfx_player: AudioStreamPlayer = scene.get_node("%UiSfxPlayer")
    check(not music_player.autoplay, "Music does not autoplay before a web gesture")
    equal(
        music_player.playback_type,
        AudioServer.PLAYBACK_TYPE_STREAM,
        "Long background music uses streamed web playback"
    )
    equal(
        ui_sfx_player.playback_type,
        AudioServer.PLAYBACK_TYPE_DEFAULT,
        "Short UI feedback keeps the default low-latency web playback"
    )

    var touch_down := InputEventScreenTouch.new()
    touch_down.pressed = true
    var touch_up := InputEventScreenTouch.new()
    touch_up.pressed = false
    check(not scene._is_audio_unlock_event(touch_down), "Touch start does not unlock web audio")
    check(scene._is_audio_unlock_event(touch_up), "Completed tap can unlock web audio")
    scene.free()


func test_main_scene_drops_pointer_highlights_on_touchscreens() -> void:
    # Android emulates a mouse from touch and leaves that pointer parked where the finger
    # lifted, so whatever was tapped keeps drawing its hover face -- and the theme draws focus
    # with the hover box too. On a touchscreen those states have to look like the resting one.
    var packed: PackedScene = load("res://scenes/Main.tscn")
    check(packed != null, "Main scene must load")
    if packed == null:
        return
    var scene := packed.instantiate()
    var shared_theme: Theme = load("res://ui/theme.tres")
    var desktop_hover: StyleBox = scene.theme.get_stylebox("hover", "Button")
    var desktop_focus: StyleBox = scene.theme.get_stylebox("focus", "Button")
    scene._neutralize_pointer_states(false)
    check(
        scene.theme.get_stylebox("hover", "Button") == desktop_hover
        and scene.theme.get_stylebox("focus", "Button") == desktop_focus,
        "A real pointer keeps its hover and focus highlights"
    )

    scene._neutralize_pointer_states(true)
    var normal: StyleBox = scene.theme.get_stylebox("normal", "Button")
    equal(scene.theme.get_stylebox("hover", "Button"), normal, "Touch hover rests like normal")
    equal(scene.theme.get_stylebox("focus", "Button"), normal, "Touch focus rests like normal")
    equal(
        scene.theme.get_stylebox("hover_pressed", "Button"),
        scene.theme.get_stylebox("pressed", "Button"),
        "A held-looking touch button is not also hover-lit"
    )
    check(
        shared_theme.get_stylebox("hover", "Button") == desktop_hover,
        "The touch look is a copy, so the shared theme resource is left alone"
    )
    scene.free()
