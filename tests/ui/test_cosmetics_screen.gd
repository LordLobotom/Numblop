extends NumblopTestCase

const SceneTestHelpers = preload("res://tests/ui/scene_test_helpers.gd")


func test_cosmetics_screen_has_previewing_shop_purchase_and_navigation_contracts() -> void:
    var packed: PackedScene = load("res://scenes/screens/CosmeticsScreen.tscn")
    check(packed != null, "Cosmetics scene must load")
    if packed == null:
        return
    var scene := packed.instantiate()
    check(scene.has_method("refresh_from_state"), "Cosmetics reads app presentation state")
    check(scene.has_method("set_presentation_state"), "Cosmetics supports deterministic previews")
    check(scene.has_method("preview_item"), "Cosmetics previews a tapped item")

    var preview_blob := scene.get_node_or_null("%PreviewBlob") as BlobCharacter
    check(preview_blob != null, "Fixed dock previews the tapped item on Numblop")
    check(
        preview_blob != null and preview_blob.preview_mode,
        "Dock preview is not pettable"
    )
    check(
        preview_blob != null and preview_blob.custom_minimum_size.y <= 160.0,
        "Dock preview stays compact beside the item details"
    )

    var scroll: ScrollContainer = scene.get_node("%Scroll")
    check(scene.get_node("%Dock") is PanelContainer, "Fixed preview dock")
    check(not scroll.is_ancestor_of(scene.get_node("%Dock")), "Dock never scrolls away")
    check(
        not scroll.is_ancestor_of(scene.get_node("%PurchaseButton")),
        "Buy action stays reachable without scrolling"
    )
    check(
        not scroll.is_ancestor_of(scene.get_node("%CoinsLabel")),
        "Coin balance stays pinned in the header"
    )
    check(scene.get_node("%ItemNameLabel") is Label, "Dock names the selected item")
    check(scene.get_node("%PriceLabel") is Label, "Dock prices the selected item")

    for tab_name in [
        "ColorTab", "HatsTab", "GlassesTab", "NecklacesTab", "FootwearTab",
        "BackgroundsTab", "MusicTab",
    ]:
        var tab: BaseButton = scene.get_node("%%%s" % tab_name)
        check(tab.custom_minimum_size.x >= 48.0, "%s touch width" % tab_name)
        check(tab.custom_minimum_size.y >= 48.0, "%s touch target" % tab_name)
        check(tab.toggle_mode, "%s behaves as a category tab" % tab_name)
    equal(scene.get_node("%ColorTab").get_parent().get_child_count(), 4, "Four tabs in first row")
    equal(scene.get_node("%MusicTab").get_parent().get_child_count(), 3, "Three tabs in second row")
    check(scene.get_node("%ColorPage").visible, "Body color opens first")
    for hidden_page in [
        "HatsPage", "GlassesPage", "NecklacesPage", "FootwearPage",
        "BackgroundsPage", "MusicPage",
    ]:
        check(
            not scene.get_node("%%%s" % hidden_page).visible,
            "%s starts hidden behind its tab" % hidden_page
        )

    check(scene.get_node("%ColorGrid") is GridContainer, "Body-color swatch grid")
    # Body and belly are the same kind of choice, so they wrap on the same grid: same
    # column count, same separations, both centered.
    equal(scene.get_node("%ColorGrid").columns, 4, "Body colors wrap like the belly row")
    equal(
        scene.get_node("%ColorGrid").get_theme_constant("h_separation"),
        scene.get_node("%BellyGrid").get_theme_constant("h_separation"),
        "Both color grids space their swatches alike"
    )
    equal(
        scene.get_node("%ColorGrid").size_flags_horizontal,
        scene.get_node("%BellyGrid").size_flags_horizontal,
        "Both color grids align alike"
    )
    check(scene.get_node("%BellyGrid") is GridContainer, "Belly-color swatch grid")
    # Seven 48 px swatches in one row are 348 wide, which is wider than the readable
    # column. A hidden page costs nothing, but while the color page was open that pushed
    # the header, tab bar, dock and footer out past both display edges.
    equal(scene.get_node("%BellyGrid").columns, 4, "Belly shades wrap inside the column")
    check(scene.get_node("%BellyLabel") is Label, "Belly row is labeled")
    check(scene.get_node("%HatsGrid") is GridContainer, "Hat shop grid")
    equal(scene.get_node("%HatsGrid").columns, 3, "Hats use three identifiable cards per row")
    check(scene.get_node("%GlassesGrid") is GridContainer, "Glasses shop grid")
    check(scene.get_node("%NecklacesGrid") is GridContainer, "Necklace shop grid")
    equal(
        scene.get_node("%NecklacesGrid").columns,
        3,
        "Necklaces use three identifiable cards per row"
    )
    for grid_name in [
        "ColorGrid", "BellyGrid", "HatsGrid", "GlassesGrid", "NecklacesGrid", "FootwearGrid",
        "BackgroundsGrid", "MusicGrid",
    ]:
        var grid: GridContainer = scene.get_node("%%%s" % grid_name)
        check(
            grid.size_flags_horizontal == Control.SIZE_SHRINK_CENTER,
            "%s stays centered in wide layouts" % grid_name
        )
    check(scene.get_node("%PurchaseButton").custom_minimum_size.y >= 48.0, "Buy touch target")
    for button_name in ["OutfitButton", "MapButton", "HomeButton", "TrophyButton", "SettingsButton"]:
        var button := SceneTestHelpers.nav_button(scene, button_name)
        check(button.custom_minimum_size.y >= 48.0, "%s touch target" % button_name)
    scene.free()


func test_no_cosmetics_page_pushes_the_screen_past_the_display_edge() -> void:
    # A hidden page contributes no minimum width, so one over-wide row stays invisible
    # until its tab is opened -- and then stretches the header, tab bar, dock and footer
    # off both edges of a 390 px display at once.
    var packed: PackedScene = load("res://scenes/screens/CosmeticsScreen.tscn")
    check(packed != null, "Cosmetics scene must load")
    if packed == null:
        return
    var scene: CosmeticsScreen = packed.instantiate()
    var scene_tree := Engine.get_main_loop() as SceneTree
    scene_tree.root.add_child(scene)
    for category in [
        CosmeticCatalog.CATEGORY_BODY_COLOR,
        CosmeticCatalog.CATEGORY_HAT,
        CosmeticCatalog.CATEGORY_GLASSES,
        CosmeticCatalog.CATEGORY_NECKLACE,
        CosmeticCatalog.CATEGORY_FOOTWEAR,
        CosmeticCatalog.CATEGORY_BACKGROUND,
        CosmeticCatalog.CATEGORY_MUSIC,
    ]:
        scene._show_category(category)
        check(
            scene.get_combined_minimum_size().x <= 390.0,
            "%s page fits the narrowest display: %s" % [
                category, scene.get_combined_minimum_size().x
            ]
        )
    SceneTestHelpers.release_audio_streams(scene)
    scene_tree.root.remove_child(scene)
    scene.free()


func test_theme_previews_are_temporary_and_equipped_themes_apply_game_wide() -> void:
    var packed: PackedScene = load("res://scenes/Main.tscn")
    var scene := packed.instantiate()
    var scene_tree := Engine.get_main_loop() as SceneTree
    scene_tree.root.add_child(scene)
    var shop: CosmeticsScreen = scene.get_node("CosmeticsScreen")
    var home: HomeScreen = scene.get_node("HomeScreen")
    var player: AudioStreamPlayer = scene.get_node("%MusicPlayer")
    var home_background: TextureRect = scene.get_node("HomeScreen/Background")
    var practice_background: TextureRect = scene.get_node("PracticeScreen/Background")

    var state := AppState.cosmetics_state()
    state["selected_background"] = "background_space"
    state["selected_music"] = "music_sea"
    scene._apply_theme_choices(state)
    shop.set_presentation_state(state)
    shop.show()
    equal(home_background.texture.resource_path.get_file(), "background_space.webp", "Home theme")
    equal(
        home.background_particles.background_id,
        "background_space",
        "Home particles follow the equipped background"
    )
    equal(practice_background.texture, home_background.texture, "Practice uses the same theme")
    shop.preview_item(CosmeticCatalog.CATEGORY_BACKGROUND, "background_forest")
    equal(shop.background.texture.resource_path.get_file(), "background_forest.webp", "Live art")
    equal(home_background.texture.resource_path.get_file(), "background_space.webp", "Preview stays in shop")
    check(not shop.preview_blob.visible, "Artwork has the dock to itself")
    equal(shop.preview_backdrop.texture, shop.background.texture, "Dock shows the chosen artwork")
    shop.preview_item(CosmeticCatalog.CATEGORY_MUSIC, "music_winter")
    var winter: CosmeticItemCard = shop.music_grid.get_child(4)
    for child in shop.music_grid.get_children():
        var card := child as CosmeticItemCard
        equal(
            card.item_texture.resource_path,
            "res://ui/cosmetics/music/%s.png" % card.item_id,
            "Track uses its supplied disc: " + card.item_id
        )
    check(winter.auditioning, "Record shows the stop control while auditioning")
    for category: String in shop._tab_buttons:
        var tab: Button = shop._tab_buttons[category]
        equal(
            tab.icon.resource_path, CosmeticsScreen.TAB_ICONS[category].resource_path,
            "Tab uses its supplied pictogram: " + category
        )
    equal(shop.category_label.text, shop.tr("COSMETICS_TAB_MUSIC"), "Localized active category")
    equal(player.stream.resource_path.get_file(), "music_winter.ogg", "Audition track")
    equal(shop.background.texture, home_background.texture, "Leaving art restores selected backdrop")
    check(shop.preview_blob.visible, "Blob returns in other categories")
    winter.pressed.emit()
    check(not winter.auditioning, "Tapping again stops auditioning")
    equal(player.stream.resource_path.get_file(), "music_sea.ogg", "Stopping restores saved track")
    winter.pressed.emit()
    shop.hide()
    equal(player.stream.resource_path.get_file(), "music_sea.ogg", "Leaving shop restores saved track")

    SceneTestHelpers.release_audio_streams(scene)
    scene_tree.root.remove_child(scene)
    scene.free()


func test_cosmetics_buy_button_prices_items_with_a_number_and_a_coin() -> void:
    # A price is a number and a coin, not a sentence: "Koupit za 250" overflows a
    # 52 px button far sooner than "250" does.
    var packed: PackedScene = load("res://scenes/screens/CosmeticsScreen.tscn")
    check(packed != null, "Cosmetics scene must load")
    if packed == null:
        return
    var scene := packed.instantiate()
    var purchase_button: Button = scene.get_node("%PurchaseButton")
    var buy_content: HBoxContainer = scene.get_node("%BuyContent")
    var buy_price_label: Label = scene.get_node("%BuyPriceLabel")
    var buy_coin_icon: TextureRect = scene.get_node("%BuyCoinIcon")
    check(
        purchase_button.is_ancestor_of(buy_content),
        "Price overlay lives inside the action button"
    )
    check(
        buy_content.mouse_filter == Control.MOUSE_FILTER_IGNORE,
        "Price overlay never eats the button press"
    )
    equal(buy_content.alignment, BoxContainer.ALIGNMENT_CENTER, "Price sits centered")
    var order: Array[String] = []
    for child in buy_content.get_children():
        order.append(str(child.name))
    equal(order, ["BuyPriceLabel", "BuyCoinIcon"], "Number reads before the coin")
    equal(
        buy_coin_icon.texture.resource_path,
        "res://ui/crests/crest_coin.png",
        "Buy button uses the shared coin crest"
    )
    check(buy_price_label is Label, "Price is a plain number label")
    scene.free()


func test_cosmetics_catalog_no_longer_ships_sentence_priced_buy_strings() -> void:
    var file := FileAccess.open("res://localization/strings.csv", FileAccess.READ)
    check(file != null, "Localization catalog must open")
    if file == null:
        return
    var catalog := file.get_as_text()
    check(not catalog.contains("COSMETICS_BUY,"), "Sentence buy string is retired")
    check(not catalog.contains("COSMETICS_NEED_COINS,"), "Sentence afford string is retired")
