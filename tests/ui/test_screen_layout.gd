extends NumblopTestCase

const SceneTestHelpers = preload("res://tests/ui/scene_test_helpers.gd")


func test_bottom_navigation_spreads_five_items_evenly_at_wider_sizes() -> void:
    for scene_path in [
        "res://scenes/screens/HomeScreen.tscn",
        "res://scenes/screens/MapScreen.tscn",
        "res://scenes/screens/SettingsScreen.tscn",
        "res://scenes/screens/CosmeticsScreen.tscn",
        "res://scenes/screens/TrophyScreen.tscn",
        "res://scenes/screens/PracticeSetupScreen.tscn",
    ]:
        var packed: PackedScene = load(scene_path)
        check(packed != null, "Navigation scene loads: %s" % scene_path)
        if packed == null:
            continue
        var scene := packed.instantiate()
        var row := scene.get_node("SafeArea/Content/Navigation/NavigationRow")
        equal(row.get_child_count(), 5, "Five navigation items")
        for item in row.get_children():
            equal(
                item.size_flags_horizontal,
                Control.SIZE_EXPAND_FILL,
                "%s expands equally" % item.name
            )
        scene.free()


func test_every_screen_highlights_its_own_navigation_item() -> void:
    # Each screen used to hand-encode the active item twice, by sizing one crest larger
    # and bolding its label, with nothing tying the two together or checking the screen
    # highlighted itself. The component derives both from one property.
    var expected_active := {
        "res://scenes/screens/HomeScreen.tscn": NavBar.Item.HOME,
        "res://scenes/screens/MapScreen.tscn": NavBar.Item.MAP,
        "res://scenes/screens/CosmeticsScreen.tscn": NavBar.Item.OUTFIT,
        "res://scenes/screens/TrophyScreen.tscn": NavBar.Item.TROPHY,
        "res://scenes/screens/SettingsScreen.tscn": NavBar.Item.SETTINGS,
    }
    var button_for_item := {
        NavBar.Item.OUTFIT: "OutfitButton",
        NavBar.Item.MAP: "MapButton",
        NavBar.Item.HOME: "HomeButton",
        NavBar.Item.TROPHY: "TrophyButton",
        NavBar.Item.SETTINGS: "SettingsButton",
    }
    for scene_path in expected_active:
        var packed: PackedScene = load(scene_path)
        check(packed != null, "Screen loads: %s" % scene_path)
        if packed == null:
            continue
        var scene := packed.instantiate()
        var navigation := scene.get_node("SafeArea/Content/Navigation") as NavBar
        check(navigation != null, "%s uses the shared footer" % scene_path.get_file())
        if navigation == null:
            scene.free()
            continue
        var active: NavBar.Item = expected_active[scene_path]
        equal(navigation.active_item, active, "%s highlights itself" % scene_path.get_file())
        for item in button_for_item:
            var button := SceneTestHelpers.nav_button(scene, button_for_item[item])
            check(
                button.custom_minimum_size.y >= 48.0,
                "%s stays a touch target" % button_for_item[item]
            )
        scene.free()


func test_title_headers_share_one_stylebox() -> void:
    # The four headers had drifted to two background alphas and two vertical paddings.
    # Their contents still differ -- a coin pill here, a crest there -- so the shared pieces
    # are the card style here and the title scale in the test below, not a header component.
    for scene_path in [
        "res://scenes/screens/MapScreen.tscn",
        "res://scenes/screens/CosmeticsScreen.tscn",
        "res://scenes/screens/TrophyScreen.tscn",
        "res://scenes/screens/SettingsScreen.tscn",
        "res://scenes/screens/PracticeSetupScreen.tscn",
    ]:
        var packed: PackedScene = load(scene_path)
        check(packed != null, "Screen loads: %s" % scene_path)
        if packed == null:
            continue
        var scene := packed.instantiate()
        var header: PanelContainer = scene.get_node("SafeArea/Content/Header")
        var style := header.get_theme_stylebox("panel")
        equal(
            style.resource_path,
            "res://ui/styles/header_panel.tres",
            "%s uses the shared header card" % scene_path.get_file()
        )
        scene.free()


func test_screen_titles_share_one_size_and_face() -> void:
    # Extracting a HeaderBar component would have moved %TitleLabel into a sub-scene, where
    # its unique name no longer resolves from the screen root. The headers stayed four scenes,
    # and this is what pays for that choice: the titles must not drift apart again.
    var bold: Font = load("res://ui/fonts/Baloo2Bold.tres")
    for scene_path in [
        "res://scenes/screens/MapScreen.tscn",
        "res://scenes/screens/CosmeticsScreen.tscn",
        "res://scenes/screens/TrophyScreen.tscn",
        "res://scenes/screens/SettingsScreen.tscn",
        "res://scenes/screens/PracticeSetupScreen.tscn",
    ]:
        var packed: PackedScene = load(scene_path)
        check(packed != null, "Screen loads: %s" % scene_path)
        if packed == null:
            continue
        var scene := packed.instantiate()
        var title: Label = scene.get_node("%TitleLabel")
        equal(
            title.get_theme_font_size("font_size"),
            22,
            "%s title uses the heading step" % scene_path.get_file()
        )
        equal(
            title.get_theme_font("font"),
            bold,
            "%s title uses the bold face" % scene_path.get_file()
        )
        check(
            scene.get_node("SafeArea/Content/Header").is_ancestor_of(title),
            "%s title lives in the shared header card" % scene_path.get_file()
        )
        scene.free()


func test_nav_bar_grows_and_bolds_only_the_active_item() -> void:
    # Exercised through the component's real lifecycle: the highlight is applied in
    # _ready, so a scene that never enters the tree still carries the authored sizes.
    var packed: PackedScene = load("res://scenes/components/NavBar.tscn")
    check(packed != null, "NavBar component must load")
    if packed == null:
        return
    var button_for_item := {
        NavBar.Item.OUTFIT: "OutfitButton",
        NavBar.Item.MAP: "MapButton",
        NavBar.Item.HOME: "HomeButton",
        NavBar.Item.TROPHY: "TrophyButton",
        NavBar.Item.SETTINGS: "SettingsButton",
    }
    var label_for_item := {
        NavBar.Item.OUTFIT: "OutfitLabel",
        NavBar.Item.MAP: "MapLabel",
        NavBar.Item.HOME: "HomeLabel",
        NavBar.Item.TROPHY: "TrophyLabel",
        NavBar.Item.SETTINGS: "SettingsLabel",
    }
    var scene_tree := Engine.get_main_loop() as SceneTree
    for active in button_for_item:
        var navigation: NavBar = packed.instantiate()
        navigation.active_item = active
        scene_tree.root.add_child(navigation)
        for item in button_for_item:
            var button: BaseButton = navigation.get_node("%%%s" % button_for_item[item])
            var label: Label = navigation.get_node("%%%s" % label_for_item[item])
            var is_active: bool = item == active
            equal(
                button.custom_minimum_size,
                NavBar.ACTIVE_CREST_SIZE if is_active else NavBar.IDLE_CREST_SIZE,
                "%s crest size when %s is active" % [button_for_item[item], active]
            )
            check(button.custom_minimum_size.y >= 48.0, "Crest stays a touch target")
            equal(
                label.get_theme_font("font") == NavBar.BOLD_FONT,
                is_active,
                "%s bold only when active" % label_for_item[item]
            )
        scene_tree.root.remove_child(navigation)
        navigation.free()


func test_navigation_screens_center_a_540_pixel_column_on_wide_displays() -> void:
    for scene_path in [
        "res://scenes/screens/HomeScreen.tscn",
        "res://scenes/screens/MapScreen.tscn",
        "res://scenes/screens/CosmeticsScreen.tscn",
        "res://scenes/screens/TrophyScreen.tscn",
        "res://scenes/screens/SettingsScreen.tscn",
        "res://scenes/screens/PracticeSetupScreen.tscn",
    ]:
        var packed: PackedScene = load(scene_path)
        check(packed != null, "Responsive scene loads: %s" % scene_path)
        if packed == null:
            continue
        var scene := packed.instantiate()
        var safe_area := scene.get_node("SafeArea") as CenteredContentMargin
        check(safe_area != null, "Screen uses the centered content margin")
        if safe_area == null:
            scene.free()
            continue

        safe_area.set_anchors_preset(Control.PRESET_TOP_LEFT)
        safe_area.size = Vector2(390.0, 844.0)
        safe_area._update_margins()
        equal(safe_area.get_theme_constant("margin_left"), 16, "Phone left margin")
        equal(safe_area.get_theme_constant("margin_right"), 16, "Phone right margin")
        # Vertical insets are the authored base off-device; a notch or gesture bar is
        # added on top of these only when running on a handset.
        equal(safe_area.get_theme_constant("margin_top"), 20, "Phone top margin")
        equal(safe_area.get_theme_constant("margin_bottom"), 16, "Phone bottom margin")

        safe_area.size = Vector2(900.0, 900.0)
        safe_area._update_margins()
        equal(safe_area.get_theme_constant("margin_left"), 180, "Wide left margin")
        equal(safe_area.get_theme_constant("margin_right"), 180, "Wide right margin")
        equal(
            safe_area.size.x
                - safe_area.get_theme_constant("margin_left")
                - safe_area.get_theme_constant("margin_right"),
            540.0,
            "Wide content uses sixty percent of the responsive viewport"
        )
        scene.free()


func test_every_screen_keeps_its_content_off_the_display_edge() -> void:
    # Practice, Reward and Opening used to hardcode their own insets, so they neither
    # centered on wide displays nor knew about a notch or gesture bar.
    var expected_bases := {
        "res://scenes/screens/HomeScreen.tscn": Vector2i(20, 16),
        "res://scenes/screens/MapScreen.tscn": Vector2i(20, 16),
        "res://scenes/screens/CosmeticsScreen.tscn": Vector2i(20, 16),
        "res://scenes/screens/TrophyScreen.tscn": Vector2i(20, 16),
        "res://scenes/screens/SettingsScreen.tscn": Vector2i(20, 16),
        "res://scenes/screens/PracticeSetupScreen.tscn": Vector2i(20, 16),
        "res://scenes/screens/PracticeScreen.tscn": Vector2i(24, 24),
        "res://scenes/screens/RewardScreen.tscn": Vector2i(34, 28),
        "res://scenes/screens/OpeningScreen.tscn": Vector2i(36, 36),
    }
    for scene_path in expected_bases:
        var packed: PackedScene = load(scene_path)
        check(packed != null, "Screen loads: %s" % scene_path)
        if packed == null:
            continue
        var scene := packed.instantiate()
        # Opening still calls its container SafeMargin.
        var safe_area := scene.get_node_or_null("SafeArea") as CenteredContentMargin
        if safe_area == null:
            safe_area = scene.get_node_or_null("SafeMargin") as CenteredContentMargin
        check(safe_area != null, "%s manages its own edge insets" % scene_path.get_file())
        if safe_area != null:
            var expected: Vector2i = expected_bases[scene_path]
            equal(safe_area.base_top_margin, expected.x, "%s top base" % scene_path.get_file())
            equal(
                safe_area.base_bottom_margin,
                expected.y,
                "%s bottom base" % scene_path.get_file()
            )
            equal(safe_area.compact_side_margin, 16, "%s side base" % scene_path.get_file())
        SceneTestHelpers.release_audio_streams(scene)
        scene.free()


func test_scroll_panels_stay_clear_of_the_scrollbar_at_the_narrowest_width() -> void:
    # At 390 wide the side insets leave 358 units, and a vertical scrollbar eats into
    # that. Panels sized to the old 350 readable column overflowed by a few pixels.
    var narrowest_content := 390.0 - 2.0 * 16.0
    for entry in [
        ["res://scenes/screens/MapScreen.tscn", "%MapCanvas"],
        ["res://scenes/screens/CosmeticsScreen.tscn", "SafeArea/Content/CosmeticsPanel"],
        ["res://scenes/screens/SettingsScreen.tscn", "SafeArea/Content/SettingsPanel"],
    ]:
        var packed: PackedScene = load(entry[0])
        check(packed != null, "Screen loads: %s" % entry[0])
        if packed == null:
            continue
        var scene := packed.instantiate()
        var panel: Control = scene.get_node(entry[1])
        check(
            panel.custom_minimum_size.x <= narrowest_content - 16.0,
            "%s leaves room for the scrollbar" % entry[1]
        )
        scene.free()


func test_nav_screens_leave_room_for_the_device_safe_area() -> void:
    # The nav bar is the last child of a VBoxContainer, so it only sits at the bottom while
    # something above it can still shrink. Home was built entirely from fixed minimums and
    # its column already overflowed 844 with no insets at all, which is why its bar landed a
    # pixel off on devices with a cutout while every other screen looked right.
    var design_height := 844.0
    var authored_insets := 20.0 + 16.0
    # Comfortably past a tall cutout plus a gesture bar, in viewport units.
    var inset_budget := 80.0
    for scene_path in [
        "res://scenes/screens/HomeScreen.tscn",
        "res://scenes/screens/MapScreen.tscn",
        "res://scenes/screens/TrophyScreen.tscn",
        "res://scenes/screens/CosmeticsScreen.tscn",
        "res://scenes/screens/SettingsScreen.tscn",
        "res://scenes/screens/PracticeSetupScreen.tscn",
    ]:
        var scene := (load(scene_path) as PackedScene).instantiate()
        var tree := Engine.get_main_loop() as SceneTree
        tree.root.add_child(scene)
        # Full-rect anchors fight an assigned size, and the width matters here: PetHint
        # autowraps, so its minimum height depends on how wide the column actually is.
        (scene as Control).set_anchors_preset(Control.PRESET_TOP_LEFT)
        (scene as Control).size = Vector2(390.0, design_height)
        var content: Control = scene.get_node("SafeArea/Content")
        var required := content.get_combined_minimum_size().y + authored_insets
        check(
            required + inset_budget <= design_height,
            "%s absorbs a device safe area (needs %d of %d)" % [
                scene_path.get_file(), int(required), int(design_height)
            ]
        )
        tree.root.remove_child(scene)
        scene.free()


func test_body_panels_sit_outside_their_scroll_container() -> void:
    # A ScrollContainer clips to its own rect, so a panel nested inside one loses the
    # drop shadow that rounds its corners. Trophy always nested Panel -> Scroll and looked
    # right; Cosmetics and Settings nested the other way and looked clipped.
    for entry in [
        ["res://scenes/screens/TrophyScreen.tscn", "SafeArea/Content/AchievementsPanel"],
        ["res://scenes/screens/CosmeticsScreen.tscn", "SafeArea/Content/CosmeticsPanel"],
        ["res://scenes/screens/SettingsScreen.tscn", "SafeArea/Content/SettingsPanel"],
        ["res://scenes/screens/PracticeSetupScreen.tscn", "SafeArea/Content/BodyPanel"],
    ]:
        var packed: PackedScene = load(entry[0])
        check(packed != null, "Screen loads: %s" % entry[0])
        if packed == null:
            continue
        var scene := packed.instantiate()
        var panel: PanelContainer = scene.get_node(entry[1])
        var scrolls := _find_scroll_containers(scene)
        for scroll in scrolls:
            check(
                not scroll.is_ancestor_of(panel),
                "%s draws its shadow outside the scroll clip" % entry[1]
            )
        check(
            not scrolls.is_empty() and panel.is_ancestor_of(scrolls[0]),
            "%s wraps its own scroll" % entry[1]
        )
        scene.free()


func test_body_panels_share_one_container_style() -> void:
    # Three drifted copies of this style is how the shadows stopped matching.
    var shared: StyleBox = load("res://ui/styles/container_panel.tres")
    check(shared != null, "Shared container style exists")
    for entry in [
        ["res://scenes/screens/TrophyScreen.tscn", "SafeArea/Content/AchievementsPanel"],
        ["res://scenes/screens/CosmeticsScreen.tscn", "SafeArea/Content/CosmeticsPanel"],
        ["res://scenes/screens/SettingsScreen.tscn", "SafeArea/Content/SettingsPanel"],
        ["res://scenes/screens/PracticeSetupScreen.tscn", "SafeArea/Content/BodyPanel"],
    ]:
        var scene := (load(entry[0]) as PackedScene).instantiate()
        var panel: PanelContainer = scene.get_node(entry[1])
        check(
            panel.get_theme_stylebox("panel") == shared,
            "%s uses the shared container style" % entry[1]
        )
        scene.free()


func test_scrollable_screens_can_steal_a_touch_drag_from_their_children() -> void:
    # Every scrollable screen is packed with controls that consume input (map islands,
    # trophy cards, settings sliders, cosmetic swatches). With a zero deadzone the child
    # keeps the gesture and the screen refuses to scroll under a finger on Android.
    var expected_deadzone := int(
        ProjectSettings.get_setting("gui/common/default_scroll_deadzone")
    )
    check(expected_deadzone > 0, "Touch drags must be claimable by ScrollContainers")
    for scene_path in [
        "res://scenes/screens/MapScreen.tscn",
        "res://scenes/screens/TrophyScreen.tscn",
        "res://scenes/screens/PracticeSetupScreen.tscn",
        "res://scenes/screens/SettingsScreen.tscn",
        "res://scenes/screens/CosmeticsScreen.tscn",
        "res://scenes/screens/RewardScreen.tscn",
    ]:
        var packed: PackedScene = load(scene_path)
        check(packed != null, "Scrollable scene loads: %s" % scene_path)
        if packed == null:
            continue
        var scene := packed.instantiate()
        var scrolls := _find_scroll_containers(scene)
        check(not scrolls.is_empty(), "%s has a ScrollContainer" % scene_path)
        for scroll in scrolls:
            equal(
                scroll.scroll_deadzone,
                expected_deadzone,
                "%s :: %s inherits the touch deadzone" % [scene_path.get_file(), scroll.name]
            )
        scene.free()


func _find_scroll_containers(node: Node) -> Array[ScrollContainer]:
    var found: Array[ScrollContainer] = []
    if node is ScrollContainer:
        found.append(node)
    for child in node.get_children():
        found.append_array(_find_scroll_containers(child))
    return found
