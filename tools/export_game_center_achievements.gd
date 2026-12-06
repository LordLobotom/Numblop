extends SceneTree

const STRINGS_PATH := "res://localization/strings.csv"
const ICON_DIRECTORY := "store/achievements"
const TITLE_OVERRIDES_PATH := "res://tools/game-center-title-overrides.json"
const ACHIEVEMENT_POINTS := 10
const MAX_TITLE_LENGTH := 30
const APPLE_LOCALE_OVERRIDES := {
    "en": "en-US", "de": "de-DE", "es": "es-ES", "fr": "fr-FR", "nb": "no", "nl": "nl-NL",
}


func _initialize() -> void:
    var arguments := OS.get_cmdline_user_args()
    if arguments.size() != 1:
        _fail("Pass the output JSON path after --.")
        return
    var csv := FileAccess.open(STRINGS_PATH, FileAccess.READ)
    if csv == null:
        _fail("Could not open %s." % STRINGS_PATH)
        return
    var columns := csv.get_csv_line()
    var strings: Dictionary[String, PackedStringArray] = {}
    while csv.get_position() < csv.get_length():
        var row := csv.get_csv_line()
        if not row.is_empty():
            strings[row[0]] = row
    csv.close()

    var title_overrides: Variant = JSON.parse_string(FileAccess.get_file_as_string(TITLE_OVERRIDES_PATH))
    if title_overrides is not Dictionary:
        _fail("Could not read the Game Center title overrides.")
        return

    var locales := LanguageCatalog.locales()
    var achievements: Array[Dictionary] = []
    for definition in AchievementCatalog.definitions():
        var local_id := String(definition["id"])
        var apple_id := GameCenterCatalog.achievement_id(local_id)
        var overrides: Dictionary = title_overrides.get(apple_id, {})
        var icon := "%s/%s.png" % [ICON_DIRECTORY, local_id]
        if not FileAccess.file_exists("res://" + icon):
            _fail("Missing artwork for %s." % local_id)
            return

        var translations: Array[Dictionary] = []
        for locale in locales:
            var column := columns.find(locale)
            var apple_locale: String = APPLE_LOCALE_OVERRIDES.get(locale, locale.replace("_", "-"))
            var title := _translated_cell(strings, definition["title_key"], column, definition)
            var description := _translated_cell(
                strings, definition["description_key"], column, definition
            )
            if title.is_empty() or description.is_empty():
                _fail("Missing Game Center translation for %s in %s." % [local_id, locale])
                return
            title = String(overrides.get(apple_locale, title))
            if title.length() > MAX_TITLE_LENGTH:
                _fail("Game Center title for %s in %s exceeds %d characters." % [
                    apple_id, apple_locale, MAX_TITLE_LENGTH,
                ])
                return
            translations.append({
                "locale": apple_locale,
                "name": title,
                "beforeEarnedDescription": description,
                "afterEarnedDescription": description,
            })
        achievements.append({
            "id": apple_id,
            "referenceName": translations[0]["name"],
            "points": ACHIEVEMENT_POINTS,
            "icon": icon,
            "localizations": translations,
        })

    var output := FileAccess.open(arguments[0], FileAccess.WRITE)
    if output == null:
        _fail("Could not open the output file %s." % arguments[0])
        return
    output.store_string(JSON.stringify(achievements, "  ") + "\n")
    output.close()
    print("Exported %d Game Center achievements in %d languages." % [
        achievements.size(), locales.size(),
    ])
    print("NUMBLOP_GAME_CENTER_ACHIEVEMENTS_OK")
    quit()


func _translated_cell(
    strings: Dictionary[String, PackedStringArray],
    key: String,
    column: int,
    definition: Dictionary
) -> String:
    var row: PackedStringArray = strings.get(key, PackedStringArray())
    if column < 1 or column >= row.size():
        return ""
    return row[column].format(definition["format_args"]).strip_edges()


func _fail(message: String) -> void:
    printerr(message)
    quit(1)
