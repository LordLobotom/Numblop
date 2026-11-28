extends NumblopTestCase

const SCENERY_POINT := Vector2(10, 200)


func test_background_taps_have_a_cooldown_and_holds_respect_both_caps() -> void:
    var viewport := _make_viewport()
    var layer := BackgroundParticles.new()
    viewport.add_child(layer)
    layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.set_process(false)
    await _settle()

    _mouse_press(viewport, SCENERY_POINT, true)
    _mouse_press(viewport, SCENERY_POINT, false)
    equal(layer._touch_count, 3, "Mouse tap creates one small burst")
    _touch(viewport, SCENERY_POINT, true)
    _touch(viewport, SCENERY_POINT, false)
    equal(layer._touch_count, 3, "Immediate second tap is cooled down")

    # Start a hold while the tap cooldown is still active.
    _touch(viewport, SCENERY_POINT, true)
    layer._process(0.34)
    equal(layer._hold_emitted, 0, "Touch can settle before the first wave")
    layer._process(0.02)
    equal(layer._hold_emitted, 2, "The first hold wave is a pair")
    var peak := layer._touch_count
    for step in 30:
        layer._process(0.1)
        peak = maxi(peak, layer._touch_count)
    equal(layer._hold_emitted, 10, "A long hold emits ten particles in total")
    check(peak <= 7, "At most seven touch particles can be visible together")
    check(layer._ambient_count <= 3, "Ambient particles have a separate budget")
    _touch(viewport, SCENERY_POINT, false)
    equal(layer._touch_count, 0, "Releasing a completed hold adds no tap burst")
    viewport.free()


func test_drag_cancel_and_hiding_cancel_a_background_gesture() -> void:
    var viewport := _make_viewport()
    var layer := BackgroundParticles.new()
    viewport.add_child(layer)
    layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.set_process(false)
    await _settle()

    _touch(viewport, SCENERY_POINT, true)
    var drag := InputEventScreenDrag.new()
    drag.position = SCENERY_POINT + Vector2(25, 0)
    viewport.push_input(drag, true)
    layer._process(0.5)
    _touch(viewport, drag.position, false)
    equal(layer._touch_count, 0, "A drag never becomes a tap or hold")

    _touch(viewport, SCENERY_POINT, true)
    layer._process(0.36)
    equal(layer._hold_emitted, 2, "Holding starts a pair")
    _touch(viewport, SCENERY_POINT, false)
    layer._process(0.25)
    equal(layer._hold_emitted, 2, "Releasing mid-hold stops emission immediately")
    equal(layer._touch_count, 2, "The particles already emitted can finish fading")
    layer._process(0.9)

    _touch(viewport, SCENERY_POINT, true)
    layer._process(0.36)
    equal(layer._touch_count, 2, "Hold emits before switching screens")
    layer.hide()
    check(not layer.is_processing(), "Hidden scenery stops processing")
    equal(layer._touch_count, 0, "Switching screens clears visible touch effects")
    layer.show()
    layer.set_process(false)
    layer._process(0.8)
    equal(layer._touch_count, 0, "Showing scenery never resumes an old hold")
    viewport.free()


func test_exposed_home_scenery_receives_taps_below_the_avatar_and_buttons() -> void:
    var viewport := _make_viewport()
    var home: HomeScreen = load("res://scenes/screens/HomeScreen.tscn").instantiate()
    viewport.add_child(home)
    var layer := home.background_particles
    layer.set_process(false)
    var play := [0]
    home.play_requested.connect(func() -> void: play[0] += 1)
    await _settle()

    var play_point := home.play_button.get_global_rect().get_center()
    _mouse_press(viewport, play_point, true)
    _mouse_press(viewport, play_point, false)
    equal(play[0], 1, "Play still receives the click")
    equal(layer._touch_count, 0, "Play creates no background effect")
    var blob_point := home.blob.get_global_rect().get_center()
    _touch(viewport, blob_point, true)
    layer._process(0.55)
    _touch(viewport, blob_point, false)
    equal(layer._touch_count, 0, "Holding Numblop creates no background effect")
    _touch(viewport, SCENERY_POINT, true)
    _touch(viewport, SCENERY_POINT, false)
    equal(layer._touch_count, 3, "Exposed Home scenery is still reachable")
    viewport.free()


func test_shop_effect_tracks_the_preview_and_never_steals_the_catalog() -> void:
    var viewport := _make_viewport()
    var shop: CosmeticsScreen = load("res://scenes/screens/CosmeticsScreen.tscn").instantiate()
    viewport.add_child(shop)
    var layer := shop.background_particles
    check(not layer.visible, "Outfit tabs have a still background")
    shop.preview_item(CosmeticCatalog.CATEGORY_BACKGROUND, "background_sea")
    layer.set_process(false)
    await _settle()

    equal(layer.background_id, "background_sea", "Preview gets the matching motion profile")
    check(layer.visible, "Full-screen backdrop has the effect layer")
    check(layer.get_parent() == shop, "Particles stay outside the preview dock")
    var panel_point := shop.scroll.get_global_rect().get_center()
    _touch(viewport, panel_point, true)
    layer._process(0.6)
    _touch(viewport, panel_point, false)
    equal(layer._touch_count, 0, "Presses inside the scroll panel stay with the shop")
    _touch(viewport, SCENERY_POINT, true)
    _touch(viewport, SCENERY_POINT, false)
    equal(layer._touch_count, 3, "Tap on the exposed backdrop creates the burst")
    for particle in layer._particles:
        check(
            particle.texture.resource_path.ends_with("particles_bubble.png"),
            "The Sea effect uses bubbles"
        )
    shop.preview_item(CosmeticCatalog.CATEGORY_BACKGROUND, "background_winter")
    equal(layer.background_id, "background_winter", "Changing the preview swaps the profile")
    equal(layer._touch_count, 0, "Old preview particles are cleared")
    shop.preview_item(CosmeticCatalog.CATEGORY_HAT, CosmeticCatalog.DEFAULT_HAT_ID)
    check(not layer.visible, "Leaving the Backgrounds tab hides its particles")
    viewport.free()


func _make_viewport() -> SubViewport:
    var viewport := SubViewport.new()
    viewport.size = Vector2i(390, 844)
    (Engine.get_main_loop() as SceneTree).root.add_child(viewport)
    return viewport


func _settle() -> void:
    var tree := Engine.get_main_loop() as SceneTree
    await tree.process_frame
    await tree.process_frame


func _touch(viewport: Viewport, position: Vector2, pressed: bool) -> void:
    var event := InputEventScreenTouch.new()
    event.position = position
    event.pressed = pressed
    viewport.push_input(event, true)


func _mouse_press(viewport: Viewport, position: Vector2, pressed: bool) -> void:
    var event := InputEventMouseButton.new()
    event.button_index = MOUSE_BUTTON_LEFT
    event.position = position
    event.global_position = position
    event.pressed = pressed
    viewport.push_input(event, true)
