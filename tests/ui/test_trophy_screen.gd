extends NumblopTestCase

## Dedicated artwork uses the one size the trophy tile needs.
##
## The same shape of contract as "every string in all shipped languages": the catalog is the source of
## truth, and art that is missing or oversized is a failure here rather than a surprise on a phone.

const SceneTestHelpers = preload("res://tests/ui/scene_test_helpers.gd")
const ICON_DIRECTORY := "res://ui/achievements"
## The tile is 64 px, so 192 covers a 3x display exactly.
const ICON_SIZE := Vector2i(192, 192)


func test_every_achievement_in_the_catalog_has_its_own_icon() -> void:
    for entry in AppAchievementCatalog.definitions():
        var achievement_id := String(entry["id"])
        var icon_path := "%s/%s.png" % [ICON_DIRECTORY, achievement_id]
        check(
            ResourceLoader.exists(icon_path),
            "%s has artwork at %s" % [achievement_id, icon_path]
        )


func test_achievement_icons_are_drawn_at_the_size_the_tile_needs() -> void:
    for entry in AppAchievementCatalog.definitions():
        var achievement_id := String(entry["id"])
        var icon_path := "%s/%s.png" % [ICON_DIRECTORY, achievement_id]
        if not ResourceLoader.exists(icon_path):
            continue
        var texture: Texture2D = load(icon_path)
        check(texture != null, "%s icon loads as a texture" % achievement_id)
        if texture != null:
            equal(texture.get_size(), Vector2(ICON_SIZE), "%s icon size" % achievement_id)


func test_the_trophy_screen_resolves_one_icon_per_achievement() -> void:
    var packed: PackedScene = load("res://scenes/screens/TrophyScreen.tscn")
    check(packed != null, "Trophy scene must load")
    if packed == null:
        return
    var scene: TrophyScreen = packed.instantiate()
    var scene_tree := Engine.get_main_loop() as SceneTree
    scene_tree.root.add_child(scene)

    for entry in AppAchievementCatalog.definitions():
        var achievement_id := String(entry["id"])
        var icon := scene.achievement_icon(achievement_id)
        check(icon != null, "%s resolves an icon" % achievement_id)
        if icon != null:
            equal(
                icon.resource_path,
                "%s/%s.png" % [ICON_DIRECTORY, achievement_id],
                "%s resolves its own artwork" % achievement_id
            )

    # A catalog entry can be added before its art is drawn; that row must still render.
    equal(
        scene.achievement_icon("not_drawn_yet"),
        TrophyScreen.TROPHY_TEXTURE,
        "An achievement without artwork falls back to the trophy crest"
    )

    scene_tree.root.remove_child(scene)
    scene.free()


func test_trophy_screen_lists_achievements_under_the_best_streak() -> void:
    var packed: PackedScene = load("res://scenes/screens/TrophyScreen.tscn")
    check(packed != null, "Trophy scene must load")
    if packed == null:
        return
    var scene := packed.instantiate()
    check(scene.has_method("refresh_from_state"), "Trophies read persisted achievement state")
    check(scene.has_method("set_presentation_state"), "Trophies support deterministic captures")
    check(scene.get_node("%AchievementList") is VBoxContainer, "Achievement card list")
    check(scene.get_node("%BestLabel") is Label, "Best streak summary")
    check(not scene.has_node("%MilestoneList"), "Milestone history is replaced by achievements")
    for button_name in ["OutfitButton", "MapButton", "HomeButton", "TrophyButton", "SettingsButton"]:
        var button := SceneTestHelpers.nav_button(scene, button_name)
        check(button.custom_minimum_size.y >= 48.0, "%s touch target" % button_name)
    scene.free()


func test_trophy_screen_builds_one_card_per_catalog_achievement() -> void:
    var packed: PackedScene = load("res://scenes/screens/TrophyScreen.tscn")
    check(packed != null, "Trophy scene must load")
    if packed == null:
        return
    var scene: TrophyScreen = packed.instantiate()
    var tree := Engine.get_main_loop() as SceneTree
    tree.root.add_child(scene)
    var entries: Array[Dictionary] = AppAchievementCatalog.evaluate(LearningProfile.new(), {
        "completed_sessions": 1,
        "best_streak": 12,
    })
    scene.set_presentation_state({"best_streak": 12, "achievements": entries})
    var list: VBoxContainer = scene.get_node("%AchievementList")
    equal(list.get_child_count(), entries.size(), "One card per achievement")
    tree.root.remove_child(scene)
    scene.free()
