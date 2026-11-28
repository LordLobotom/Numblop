class_name CosmeticCatalog
extends RefCounted

const CATEGORY_BODY_COLOR := "body_color"
const CATEGORY_BELLY_COLOR := "belly_color"
const CATEGORY_HAT := "hat"
const CATEGORY_GLASSES := "glasses"
const CATEGORY_NECKLACE := "necklace"
const CATEGORY_FOOTWEAR := "footwear"
const CATEGORY_BACKGROUND := "background"
const CATEGORY_MUSIC := "music"

## Every category, in shop tab order. The canonical list for anything that has to walk the whole
## catalog, such as totalling what a profile has spent.
const CATEGORIES: Array[String] = [
    CATEGORY_BODY_COLOR,
    CATEGORY_BELLY_COLOR,
    CATEGORY_HAT,
    CATEGORY_GLASSES,
    CATEGORY_NECKLACE,
    CATEGORY_FOOTWEAR,
    CATEGORY_BACKGROUND,
    CATEGORY_MUSIC,
]

const DEFAULT_BODY_COLOR_ID := "green"
const DEFAULT_BELLY_COLOR_ID := "cream"
const DEFAULT_HAT_ID := "hat_none"
const DEFAULT_GLASSES_ID := "glasses_none"
const DEFAULT_NECKLACE_ID := "necklace_none"
const DEFAULT_FOOTWEAR_ID := "footwear_none"
const DEFAULT_BACKGROUND_ID := "background_classic"
const DEFAULT_MUSIC_ID := "music_classic"
const BODY_COLOR_PRICE := 100
const ACCESSORY_PRICE := 100
const THEME_PRICE := 100
const THEMES: Array[String] = ["classic", "forest", "sea", "space", "winter"]
const BACKGROUND_DIRECTORY := "res://assets/backgrounds/unlockable/"
const MUSIC_DIRECTORY := "res://audio/music/unlockable/"
const CLASSIC_MUSIC_PATH := "res://audio/music/backround_music.ogg"


static func body_colors() -> Array[Dictionary]:
    return [
        _body_color(DEFAULT_BODY_COLOR_ID, "COSMETICS_GREEN", Color("c8eb3b"), 0),
        _body_color("blue", "COSMETICS_BLUE", Color("45bde9"), BODY_COLOR_PRICE),
        _body_color("pink", "COSMETICS_PINK", Color("f47fb2"), BODY_COLOR_PRICE),
        _body_color("purple", "COSMETICS_PURPLE", Color("9b78e8"), BODY_COLOR_PRICE),
        _body_color("orange", "COSMETICS_ORANGE", Color("f6a83b"), BODY_COLOR_PRICE),
        _body_color("yellow", "COSMETICS_YELLOW", Color("f5d547"), BODY_COLOR_PRICE),
    ]


static func body_color(color_id: String) -> Dictionary:
    for item in body_colors():
        if String(item["id"]) == color_id:
            return item
    return {}


static func has_body_color(color_id: String) -> bool:
    return not body_color(color_id).is_empty()


static func belly_colors() -> Array[Dictionary]:
    return [
        _body_color(DEFAULT_BELLY_COLOR_ID, "COSMETICS_CREAM", Color("f6f2dc"), 0),
        _body_color("green", "COSMETICS_GREEN", Color("e4f6ae"), BODY_COLOR_PRICE),
        _body_color("blue", "COSMETICS_BLUE", Color("c9ecf9"), BODY_COLOR_PRICE),
        _body_color("pink", "COSMETICS_PINK", Color("fcd9e9"), BODY_COLOR_PRICE),
        _body_color("purple", "COSMETICS_PURPLE", Color("e2d8f8"), BODY_COLOR_PRICE),
        _body_color("orange", "COSMETICS_ORANGE", Color("fce3bd"), BODY_COLOR_PRICE),
        _body_color("yellow", "COSMETICS_YELLOW", Color("fbf2c0"), BODY_COLOR_PRICE),
    ]


static func hats() -> Array[Dictionary]:
    return [
        _accessory(DEFAULT_HAT_ID, "COSMETICS_NONE", "", Rect2(), 0),
        _accessory(
            "hat_crown",
            "COSMETICS_HAT_CROWN",
            "res://assets/cosmetics/hats/hat_crown.png",
            Rect2(214.0, 99.0, 348.0, 221.0),
            ACCESSORY_PRICE
        ),
        _accessory(
            "hat_santa",
            "COSMETICS_HAT_SANTA",
            "res://assets/cosmetics/hats/hat_santa.png",
            Rect2(227.0, 92.0, 425.0, 259.0),
            ACCESSORY_PRICE
        ),
        _accessory(
            "hat_winter",
            "COSMETICS_HAT_WINTER",
            "res://assets/cosmetics/hats/hat_winter.png",
            Rect2(246.0, 63.0, 320.0, 285.0),
            ACCESSORY_PRICE
        ),
        _accessory(
            "hat_duck",
            "COSMETICS_HAT_DUCK",
            "res://assets/cosmetics/hats/hat_duck.png",
            Rect2(200.0, 139.0, 353.0, 239.0),
            ACCESSORY_PRICE
        ),
        _accessory(
            "hat_dino",
            "COSMETICS_HAT_DINO",
            "res://assets/cosmetics/hats/hat_dino.png",
            Rect2(261.0, 112.0, 357.0, 387.0),
            ACCESSORY_PRICE
        ),
        _accessory(
            "hat_pirat",
            "COSMETICS_HAT_PIRATE",
            "res://assets/cosmetics/hats/hat_pirat.png",
            Rect2(193.0, 88.0, 433.0, 312.0),
            ACCESSORY_PRICE
        ),
        _accessory(
            "hat_halloween",
            "COSMETICS_HAT_HALLOWEEN",
            "res://assets/cosmetics/hats/hat_halloween.png",
            Rect2(161.0, 49.0, 463.0, 304.0),
            ACCESSORY_PRICE
        ),
        _accessory(
            "hat_grumpy",
            "COSMETICS_HAT_GRUMPY",
            "res://assets/cosmetics/hats/hat_grumpy.png",
            Rect2(198.0, 110.0, 432.0, 207.0),
            ACCESSORY_PRICE
        ),
    ]


static func glasses() -> Array[Dictionary]:
    return [
        _accessory(DEFAULT_GLASSES_ID, "COSMETICS_NONE", "", Rect2(), 0),
        _accessory(
            "glasses_fashion",
            "COSMETICS_GLASSES_FASHION",
            "res://assets/cosmetics/glasses/glasses_fashion.png",
            Rect2(197.0, 279.0, 377.0, 166.0),
            ACCESSORY_PRICE
        ),
        _accessory(
            "glasses_green",
            "COSMETICS_GLASSES_GREEN",
            "res://assets/cosmetics/glasses/glasses_green.png",
            Rect2(214.0, 301.0, 346.0, 143.0),
            ACCESSORY_PRICE
        ),
        _accessory(
            "glasses_moon",
            "COSMETICS_GLASSES_MOON",
            "res://assets/cosmetics/glasses/glasses_moon.png",
            Rect2(202.0, 288.0, 368.0, 148.0),
            ACCESSORY_PRICE
        ),
        _accessory(
            "glasses_pirat",
            "COSMETICS_GLASSES_PIRATE",
            "res://assets/cosmetics/glasses/glasses_pirat.png",
            Rect2(262.0, 280.0, 274.0, 139.0),
            ACCESSORY_PRICE
        ),
        _accessory(
            "glasses_star",
            "COSMETICS_GLASSES_STAR",
            "res://assets/cosmetics/glasses/glasses_star.png",
            Rect2(236.0, 296.0, 304.0, 123.0),
            ACCESSORY_PRICE
        ),
        _accessory(
            "glasses_halloween",
            "COSMETICS_GLASSES_HALLOWEEN",
            "res://assets/cosmetics/glasses/glasses_halloween.png",
            Rect2(188.0, 282.0, 402.0, 146.0),
            ACCESSORY_PRICE
        ),
        _accessory(
            "glasses_grumpy",
            "COSMETICS_GLASSES_GRUMPY",
            "res://assets/cosmetics/glasses/glasses_grumpy.png",
            Rect2(236.0, 302.0, 303.0, 119.0),
            ACCESSORY_PRICE
        ),
    ]


static func necklaces() -> Array[Dictionary]:
    return [
        _accessory(DEFAULT_NECKLACE_ID, "COSMETICS_NONE", "", Rect2(), 0),
        _accessory(
            "necklace_crown",
            "COSMETICS_NECKLACE_CROWN",
            "res://assets/cosmetics/necklaces/necklace_crown.png",
            Rect2(233.0, 397.0, 309.0, 130.0),
            ACCESSORY_PRICE
        ),
        _accessory(
            "necklace_duck",
            "COSMETICS_NECKLACE_DUCK",
            "res://assets/cosmetics/necklaces/necklace_duck.png",
            Rect2(227.0, 404.0, 320.0, 136.0),
            ACCESSORY_PRICE
        ),
        _accessory(
            "necklace_moon",
            "COSMETICS_NECKLACE_MOON",
            "res://assets/cosmetics/necklaces/necklace_moon.png",
            Rect2(234.0, 396.0, 303.0, 148.0),
            ACCESSORY_PRICE
        ),
        _accessory(
            "necklace_bow_tie",
            "COSMETICS_NECKLACE_BOW_TIE",
            "res://assets/cosmetics/necklaces/necklace_bow_tie.png",
            Rect2(280.0, 431.0, 212.0, 103.0),
            ACCESSORY_PRICE
        ),
        _accessory(
            "necklace_skarf",
            "COSMETICS_NECKLACE_SCARF",
            "res://assets/cosmetics/necklaces/necklace_skarf.png",
            Rect2(240.0, 391.0, 293.0, 195.0),
            ACCESSORY_PRICE
        ),
        _accessory(
            "necklace_halloween",
            "COSMETICS_NECKLACE_HALLOWEEN",
            "res://assets/cosmetics/necklaces/necklace_halloween.png",
            Rect2(215.0, 394.0, 337.0, 171.0),
            ACCESSORY_PRICE
        ),
        _accessory(
            "necklace_grumpy",
            "COSMETICS_NECKLACE_GRUMPY",
            "res://assets/cosmetics/necklaces/necklace_grumpy.png",
            Rect2(203.0, 400.0, 365.0, 149.0),
            ACCESSORY_PRICE
        ),
    ]


static func footwear() -> Array[Dictionary]:
    return [
        _accessory(DEFAULT_FOOTWEAR_ID, "COSMETICS_NONE", "", Rect2(), 0),
        _accessory(
            "footwear_sneakers",
            "COSMETICS_FOOTWEAR_SNEAKERS",
            "res://assets/cosmetics/footwear/footwear_sneakers.png",
            Rect2(203.0, 538.0, 367.0, 148.0),
            ACCESSORY_PRICE
        ),
        _accessory(
            "footwear_roller",
            "COSMETICS_FOOTWEAR_ROLLER",
            "res://assets/cosmetics/footwear/footwear_roller.png",
            Rect2(212.0, 538.0, 348.0, 163.0),
            ACCESSORY_PRICE
        ),
        _accessory(
            "footwear_rabbit",
            "COSMETICS_FOOTWEAR_RABBIT",
            "res://assets/cosmetics/footwear/footwear_rabbit.png",
            Rect2(221.0, 521.0, 337.0, 146.0),
            ACCESSORY_PRICE
        ),
        _accessory(
            "footwear_duck",
            "COSMETICS_FOOTWEAR_DUCK",
            "res://assets/cosmetics/footwear/footwear_duck.png",
            Rect2(214.0, 559.0, 348.0, 116.0),
            ACCESSORY_PRICE
        ),
        # Two stray specks sit near the top of the source canvas. Framing the boots
        # rather than the whole opaque bounds keeps the shop card centred.
        _accessory(
            "footwear_star",
            "COSMETICS_FOOTWEAR_STAR",
            "res://assets/cosmetics/footwear/footwear_star.png",
            Rect2(219.0, 533.0, 338.0, 124.0),
            ACCESSORY_PRICE
        ),
        _accessory(
            "footwear_halloween",
            "COSMETICS_FOOTWEAR_HALLOWEEN",
            "res://assets/cosmetics/footwear/footwear_halloween.png",
            Rect2(208.0, 557.0, 354.0, 112.0),
            ACCESSORY_PRICE
        ),
        _accessory(
            "footwear_grumpy",
            "COSMETICS_FOOTWEAR_GRUMPY",
            "res://assets/cosmetics/footwear/foot_grumpy.png",
            Rect2(197.0, 550.0, 372.0, 121.0),
            ACCESSORY_PRICE
        ),
    ]


static func items(category: String) -> Array[Dictionary]:
    match category:
        CATEGORY_BODY_COLOR:
            return body_colors()
        CATEGORY_BELLY_COLOR:
            return belly_colors()
        CATEGORY_HAT:
            return hats()
        CATEGORY_GLASSES:
            return glasses()
        CATEGORY_NECKLACE:
            return necklaces()
        CATEGORY_FOOTWEAR:
            return footwear()
        CATEGORY_BACKGROUND, CATEGORY_MUSIC:
            return _theme_items(category)
    return []


static func _theme_items(category: String) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for theme_name in THEMES:
        var is_classic := theme_name == "classic"
        var entry := {
            "id": "%s_%s" % [category, theme_name],
            "name_key": "COSMETICS_THEME_%s" % theme_name.to_upper(),
            "price": 0 if is_classic else THEME_PRICE,
        }
        if category == CATEGORY_MUSIC:
            entry["stream_path"] = (
                CLASSIC_MUSIC_PATH if is_classic
                else MUSIC_DIRECTORY + "music_%s.ogg" % theme_name
            )
        else:
            entry["texture_path"] = BACKGROUND_DIRECTORY + "background_%s.webp" % theme_name
            entry["display_region"] = Rect2(0, 0, 941, 1672)
        result.append(entry)
    return result


static func item(category: String, item_id: String) -> Dictionary:
    for catalog_item in items(category):
        if String(catalog_item["id"]) == item_id:
            return catalog_item
    return {}


static func has_item(category: String, item_id: String) -> bool:
    return not item(category, item_id).is_empty()


static func _body_color(
    color_id: String,
    name_key: String,
    color: Color,
    price: int
) -> Dictionary:
    return {
        "id": color_id,
        "name_key": name_key,
        "color": color,
        "price": price,
    }


static func _accessory(
    item_id: String,
    name_key: String,
    texture_path: String,
    display_region: Rect2,
    price: int
) -> Dictionary:
    return {
        "id": item_id,
        "name_key": name_key,
        "texture_path": texture_path,
        "display_region": display_region,
        "price": price,
    }
