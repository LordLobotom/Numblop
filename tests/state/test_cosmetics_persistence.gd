extends NumblopTestCase

const TEST_PATH := "user://numblop_cosmetics_test.json"


func test_themes_have_free_classic_defaults_and_imported_offline_assets() -> void:
    var legacy := LocalCosmetics.new({"selected_body_color": "blue"})
    equal(legacy.unlocked_backgrounds, ["background_classic"], "Classic background is free")
    equal(legacy.unlocked_music, ["music_classic"], "Classic music is free")
    equal(legacy.selected_background, "background_classic", "Legacy background selection")
    equal(legacy.selected_music, "music_classic", "Legacy music selection")
    var classic := CosmeticCatalog.item(CosmeticCatalog.CATEGORY_MUSIC, legacy.selected_music)
    equal(classic["stream_path"], "res://audio/music/backround_music.ogg", "Original default track")
    for category: String in [CosmeticCatalog.CATEGORY_BACKGROUND, CosmeticCatalog.CATEGORY_MUSIC]:
        var items := CosmeticCatalog.items(category)
        equal(items.size(), 5, "Classic and four paid choices in " + category)
        for index in items.size():
            var item := items[index]
            equal(item["price"], 0 if index == 0 else 100, "Theme price")
            if category == CosmeticCatalog.CATEGORY_MUSIC:
                check(ResourceLoader.exists(String(item["stream_path"]), "AudioStream"), "Track")
            else:
                check(ResourceLoader.exists(String(item["texture_path"]), "Texture2D"), "Theme art")
    var invalid := LocalCosmetics.new({
        "unlocked_backgrounds": ["invalid", "background_forest"],
        "selected_background": "background_winter",
        "unlocked_music": {"music_winter": true},
        "selected_music": "music_winter",
    })
    equal(invalid.unlocked_backgrounds, ["background_classic", "background_forest"], "Valid IDs")
    equal(invalid.selected_background, "background_classic", "Unowned art falls back")
    equal(invalid.selected_music, "music_classic", "Corrupt music inventory falls back")


func test_theme_purchases_and_selections_survive_the_profile_round_trip() -> void:
    var inventory := LocalCosmetics.new()
    var background := CosmeticCatalog.CATEGORY_BACKGROUND
    var music := CosmeticCatalog.CATEGORY_MUSIC
    check(not inventory.equip_item(background, "background_sea"), "Locked art cannot equip")
    equal(inventory.purchase_and_equip_item(music, "music_winter", 99), -1, "Insufficient coins")
    equal(inventory.purchase_and_equip_item(background, "background_sea", 100), 100, "Buy art")
    equal(inventory.purchase_and_equip_item(music, "music_winter", 100), 100, "Buy music")
    equal(inventory.purchase_and_equip_item(music, "music_winter", 0), 0, "Owned music is free")
    equal(CoinLedger.spent_coins(inventory), 200, "Both categories count toward spending")

    _remove_test_file()
    equal(SaveManager.save_game_state(
        LearningProfile.new(), 0, 0, TEST_PATH, inventory.to_dictionary()
    ), OK, "Save themes")
    var loaded := LocalCosmetics.new(SaveManager.load_cosmetics(TEST_PATH))
    equal(loaded.selected_background, "background_sea", "Background persists")
    equal(loaded.selected_music, "music_winter", "Music persists independently")
    check(loaded.equip_item(music, "music_classic"), "Return to classic at any time")
    check(loaded.owns_item(music, "music_winter"), "Switching keeps the purchased track")
    _remove_test_file()


func test_body_color_catalog_has_one_free_and_five_paid_colors() -> void:
    var colors := CosmeticCatalog.body_colors()
    equal(colors.size(), 6, "Body-color choices include yellow")
    equal(colors[0]["id"], CosmeticCatalog.DEFAULT_BODY_COLOR_ID, "Default green")
    equal(colors[0]["price"], 0, "Default color is free")
    for index in range(1, colors.size()):
        equal(colors[index]["price"], 100, "Paid body color price")
    equal(colors[5]["id"], "yellow", "Yellow joins the body-color catalog")
    equal(colors[5]["name_key"], "COSMETICS_YELLOW", "Yellow is localized")


func test_belly_color_catalog_has_one_free_cream_and_six_paid_pastels() -> void:
    var belly_colors := CosmeticCatalog.belly_colors()
    equal(belly_colors.size(), 7, "Cream plus six pastel belly shades")
    equal(belly_colors[0]["id"], CosmeticCatalog.DEFAULT_BELLY_COLOR_ID, "Default cream belly")
    equal(belly_colors[0]["price"], 0, "Original belly is free")
    for index in range(1, belly_colors.size()):
        equal(belly_colors[index]["price"], 100, "Paid belly shade price")


func test_belly_color_purchase_equip_and_reload_follow_the_color_contract() -> void:
    _remove_test_file()
    var cosmetics := LocalCosmetics.new()
    equal(cosmetics.selected_belly_color, "cream", "Cream starts selected")
    equal(
        cosmetics.purchase_and_equip_item(
            CosmeticCatalog.CATEGORY_BELLY_COLOR, "pink", 99
        ),
        -1,
        "Insufficient coins for a belly shade"
    )
    equal(
        cosmetics.purchase_and_equip_item(
            CosmeticCatalog.CATEGORY_BELLY_COLOR, "pink", 100
        ),
        100,
        "Belly shade purchase price"
    )
    equal(cosmetics.selected_belly_color, "pink", "Purchased belly shade equipped")

    equal(
        SaveManager.save_game_state(
            LearningProfile.new(), 5, 9, TEST_PATH, cosmetics.to_dictionary()
        ),
        OK,
        "Belly save"
    )
    var loaded := LocalCosmetics.new(SaveManager.load_cosmetics(TEST_PATH))
    equal(loaded.selected_belly_color, "pink", "Equipped belly shade survives reload")
    check(
        loaded.owns_item(CosmeticCatalog.CATEGORY_BELLY_COLOR, "pink"),
        "Belly ownership survives reload"
    )
    _remove_test_file()


func test_legacy_save_defaults_to_the_cream_belly() -> void:
    var loaded := LocalCosmetics.new({"selected_body_color": "green"})
    equal(loaded.selected_belly_color, "cream", "Legacy profile keeps the original belly")
    check(
        loaded.owns_item(CosmeticCatalog.CATEGORY_BELLY_COLOR, "cream"),
        "Cream belly is always owned"
    )
    check(
        not loaded.owns_item(CosmeticCatalog.CATEGORY_BELLY_COLOR, "pink"),
        "Paid belly shades stay locked in legacy saves"
    )


func test_supplied_accessory_catalog_has_free_empty_slots_and_seasonal_items() -> void:
    var hats := CosmeticCatalog.hats()
    var glasses := CosmeticCatalog.glasses()
    var necklaces := CosmeticCatalog.necklaces()
    equal(hats.size(), 9, "Empty slot plus eight hats")
    equal(glasses.size(), 8, "Empty slot plus seven glasses")
    equal(necklaces.size(), 8, "Empty slot plus seven necklaces")
    equal(hats[0]["price"], 0, "No-hat slot is free")
    equal(glasses[0]["price"], 0, "No-glasses slot is free")
    equal(necklaces[0]["price"], 0, "No-necklace slot is free")
    for item in hats.slice(1) + glasses.slice(1) + necklaces.slice(1):
        equal(item["price"], 100, "Supplied accessory price")
        check(ResourceLoader.exists(String(item["texture_path"])), "Accessory asset exists")
    equal(hats[4]["id"], "hat_duck", "Duck cap joins the hat catalog")
    equal(hats[5]["id"], "hat_dino", "Dino hat joins the hat catalog")
    equal(hats[6]["id"], "hat_pirat", "Pirate hat joins the hat catalog")
    equal(hats[7]["id"], "hat_halloween", "Halloween hat joins the hat catalog")
    equal(hats[8]["id"], "hat_grumpy", "Grumpy hat joins the hat catalog")
    equal(glasses[4]["id"], "glasses_pirat", "Pirate eye patch joins the glasses catalog")
    equal(glasses[5]["id"], "glasses_star", "Star glasses join the glasses catalog")
    equal(
        glasses[6]["id"],
        "glasses_halloween",
        "Halloween glasses join the glasses catalog"
    )
    equal(glasses[7]["id"], "glasses_grumpy", "Grumpy glasses join the glasses catalog")
    equal(necklaces[4]["id"], "necklace_bow_tie", "Bow tie joins the necklace catalog")
    equal(necklaces[5]["id"], "necklace_skarf", "Scarf joins the necklace catalog")
    equal(
        necklaces[6]["id"],
        "necklace_halloween",
        "Halloween necklace joins the necklace catalog"
    )
    equal(
        necklaces[7]["id"],
        "necklace_grumpy",
        "Grumpy necklace joins the necklace catalog"
    )
    var footwear := CosmeticCatalog.footwear()
    equal(footwear.size(), 8, "Empty slot plus seven footwear")
    equal(footwear[0]["price"], 0, "Bare feet stay free")
    for item in footwear.slice(1):
        equal(item["price"], 100, "Supplied footwear price")
        check(ResourceLoader.exists(String(item["texture_path"])), "Footwear asset exists")
    equal(
        footwear[6]["id"],
        "footwear_halloween",
        "Halloween footwear joins the footwear catalog"
    )
    equal(
        footwear[6]["display_region"],
        Rect2(208.0, 557.0, 354.0, 112.0),
        "Halloween footwear preview follows the resized artwork"
    )
    equal(
        footwear[7]["id"],
        "footwear_grumpy",
        "Grumpy footwear joins the footwear catalog"
    )
    equal(
        footwear[7]["display_region"],
        Rect2(197.0, 550.0, 372.0, 121.0),
        "Grumpy footwear preview frames the supplied artwork"
    )
    equal(
        necklaces[2]["display_region"],
        Rect2(227.0, 404.0, 320.0, 136.0),
        "Duck necklace preview ignores stray source pixels"
    )


func test_footwear_is_owned_equipped_and_saved_like_any_other_slot() -> void:
    var cosmetics := LocalCosmetics.new()
    equal(
        cosmetics.selected_footwear,
        CosmeticCatalog.DEFAULT_FOOTWEAR_ID,
        "A new blob starts barefoot"
    )
    check(
        not cosmetics.owns_item(CosmeticCatalog.CATEGORY_FOOTWEAR, "footwear_sneakers"),
        "Sneakers are not free"
    )
    equal(
        cosmetics.purchase_and_equip_item(
            CosmeticCatalog.CATEGORY_FOOTWEAR,
            "footwear_sneakers",
            50
        ),
        -1,
        "Fifty coins cannot buy a hundred-coin pair"
    )
    equal(
        cosmetics.purchase_and_equip_item(
            CosmeticCatalog.CATEGORY_FOOTWEAR,
            "footwear_sneakers",
            100
        ),
        100,
        "Sneakers cost their catalog price"
    )
    equal(cosmetics.selected_footwear, "footwear_sneakers", "Purchase equips the pair")

    var reloaded := LocalCosmetics.new(cosmetics.to_dictionary())
    equal(reloaded.selected_footwear, "footwear_sneakers", "Equipped footwear survives reload")
    check(
        reloaded.owns_item(CosmeticCatalog.CATEGORY_FOOTWEAR, "footwear_sneakers"),
        "Owned footwear survives reload"
    )

    # A save written before footwear existed must still load, barefoot.
    var legacy := cosmetics.to_dictionary()
    legacy.erase("unlocked_footwear")
    legacy.erase("selected_footwear")
    var migrated := LocalCosmetics.new(legacy)
    equal(
        migrated.selected_footwear,
        CosmeticCatalog.DEFAULT_FOOTWEAR_ID,
        "Older saves open barefoot instead of failing"
    )


func test_locked_color_requires_coins_then_unlocks_and_equips() -> void:
    var cosmetics := LocalCosmetics.new()
    equal(cosmetics.selected_body_color, "green", "Green starts selected")
    equal(cosmetics.purchase_and_equip_body_color("blue", 99), -1, "Insufficient coins")
    check(not cosmetics.owns_body_color("blue"), "Failed purchase stays locked")

    equal(cosmetics.purchase_and_equip_body_color("blue", 100), 100, "Blue purchase price")
    check(cosmetics.owns_body_color("blue"), "Purchased color is owned")
    equal(cosmetics.selected_body_color, "blue", "Purchased color is equipped")
    equal(cosmetics.purchase_and_equip_body_color("blue", 0), 0, "Owned color is free to equip")


func test_supplied_hats_glasses_and_necklaces_use_the_same_purchase_contract() -> void:
    var cosmetics := LocalCosmetics.new()
    equal(cosmetics.selected_hat, CosmeticCatalog.DEFAULT_HAT_ID, "No hat by default")
    equal(
        cosmetics.purchase_and_equip_item(
            CosmeticCatalog.CATEGORY_HAT,
            "hat_duck",
            99
        ),
        -1,
        "Locked hat needs enough coins"
    )
    equal(
        cosmetics.purchase_and_equip_item(
            CosmeticCatalog.CATEGORY_HAT,
            "hat_duck",
            100
        ),
        100,
        "Hat price"
    )
    check(cosmetics.owns_item(CosmeticCatalog.CATEGORY_HAT, "hat_duck"), "Duck hat owned")
    equal(cosmetics.selected_hat, "hat_duck", "Purchased duck hat equipped")
    check(
        cosmetics.equip_item(
            CosmeticCatalog.CATEGORY_HAT,
            CosmeticCatalog.DEFAULT_HAT_ID
        ),
        "Free empty slot removes the hat"
    )
    equal(cosmetics.selected_hat, CosmeticCatalog.DEFAULT_HAT_ID, "Hat removed")

    equal(
        cosmetics.purchase_and_equip_item(
            CosmeticCatalog.CATEGORY_GLASSES,
            "glasses_green",
            100
        ),
        100,
        "Glasses price"
    )
    equal(cosmetics.selected_glasses, "glasses_green", "Purchased glasses equipped")

    equal(
        cosmetics.purchase_and_equip_item(
            CosmeticCatalog.CATEGORY_NECKLACE,
            "necklace_duck",
            100
        ),
        100,
        "Necklace price"
    )
    equal(cosmetics.selected_necklace, "necklace_duck", "Purchased necklace equipped")
    check(
        cosmetics.equip_item(
            CosmeticCatalog.CATEGORY_NECKLACE,
            CosmeticCatalog.DEFAULT_NECKLACE_ID
        ),
        "Free empty slot removes the necklace"
    )
    equal(
        cosmetics.selected_necklace,
        CosmeticCatalog.DEFAULT_NECKLACE_ID,
        "Empty necklace slot stays equipped"
    )


func test_cosmetics_round_trip_and_profile_save_preserve_inventory() -> void:
    _remove_test_file()
    var profile := LearningProfile.new()
    var cosmetics := LocalCosmetics.new()
    cosmetics.purchase_and_equip_body_color("yellow", 100)
    cosmetics.purchase_and_equip_item(
        CosmeticCatalog.CATEGORY_HAT,
        "hat_winter",
        100
    )
    cosmetics.purchase_and_equip_item(
        CosmeticCatalog.CATEGORY_GLASSES,
        "glasses_fashion",
        100
    )
    cosmetics.purchase_and_equip_item(
        CosmeticCatalog.CATEGORY_NECKLACE,
        "necklace_moon",
        100
    )
    equal(
        SaveManager.save_game_state(
            profile,
            25,
            40,
            TEST_PATH,
            cosmetics.to_dictionary()
        ),
        OK,
        "Cosmetic state save"
    )
    var loaded := LocalCosmetics.new(SaveManager.load_cosmetics(TEST_PATH))
    check(loaded.owns_body_color("yellow"), "Purchased yellow survives reload")
    equal(loaded.selected_body_color, "yellow", "Equipped yellow survives reload")
    equal(loaded.selected_hat, "hat_winter", "Equipped hat survives reload")
    equal(loaded.selected_glasses, "glasses_fashion", "Equipped glasses survive reload")
    equal(loaded.selected_necklace, "necklace_moon", "Equipped necklace survives reload")

    profile.set_mastery(2, 4, 25)
    equal(SaveManager.save_profile(profile, TEST_PATH), OK, "Mastery-only save")
    loaded = LocalCosmetics.new(SaveManager.load_cosmetics(TEST_PATH))
    check(loaded.owns_body_color("yellow"), "Per-answer save preserves yellow")
    equal(loaded.selected_body_color, "yellow", "Per-answer save preserves yellow selection")
    equal(loaded.selected_hat, "hat_winter", "Per-answer save preserves hat")
    equal(loaded.selected_glasses, "glasses_fashion", "Per-answer save preserves glasses")
    equal(loaded.selected_necklace, "necklace_moon", "Per-answer save preserves necklace")

    equal(SaveManager.save_game_state(profile, 30, 50, TEST_PATH), OK, "Progress-only save")
    loaded = LocalCosmetics.new(SaveManager.load_cosmetics(TEST_PATH))
    check(loaded.owns_body_color("yellow"), "Progress save preserves yellow")
    equal(loaded.selected_body_color, "yellow", "Progress save preserves yellow selection")
    equal(loaded.selected_hat, "hat_winter", "Progress save preserves hat")
    equal(loaded.selected_glasses, "glasses_fashion", "Progress save preserves glasses")
    equal(loaded.selected_necklace, "necklace_moon", "Progress save preserves necklace")
    _remove_test_file()


func test_legacy_save_receives_safe_default_cosmetics() -> void:
    _remove_test_file()
    var profile := LearningProfile.new()
    var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
    file.store_string(JSON.stringify(profile.to_dictionary()))
    file = null

    var loaded := LocalCosmetics.new(SaveManager.load_cosmetics(TEST_PATH))
    equal(loaded.unlocked_body_colors, ["green"], "Legacy profile receives free green")
    equal(loaded.selected_body_color, "green", "Legacy profile equips green")
    equal(loaded.selected_hat, CosmeticCatalog.DEFAULT_HAT_ID, "Legacy profile has no hat")
    equal(
        loaded.selected_glasses,
        CosmeticCatalog.DEFAULT_GLASSES_ID,
        "Legacy profile has no glasses"
    )
    equal(
        loaded.selected_necklace,
        CosmeticCatalog.DEFAULT_NECKLACE_ID,
        "Legacy profile has no necklace"
    )
    _remove_test_file()


func _remove_test_file() -> void:
    SaveManager.delete_profile(TEST_PATH)
