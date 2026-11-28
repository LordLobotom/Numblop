extends NumblopTestCase


func test_scene_typography_and_radii_stay_on_the_shared_scale() -> void:
    # The UI had accumulated 23 font sizes and 9 corner radii, with steps like 22-vs-23
    # carrying no meaning. Anything outside these sets is drift, not a decision.
    # 42, 50 and 58 are the numeric-hero tier: the equation, the keypad readout and the
    # milestone fact, which are read as figures rather than as text. The title step is
    # 28 rather than 27 so the milestone fact stays exactly 1.5x it.
    var allowed_font_sizes := [12, 15, 18, 22, 28, 36, 42, 50, 58]
    var allowed_radii := [8, 16, 22, 28]
    for scene_path in _all_scene_paths():
        var file := FileAccess.open(scene_path, FileAccess.READ)
        if file == null:
            continue
        var line_number := 0
        while file.get_position() < file.get_length():
            var line := file.get_line().strip_edges()
            line_number += 1
            var value := line.get_slice(" = ", 1)
            if line.contains("font_sizes/font_size = "):
                check(
                    allowed_font_sizes.has(int(value)),
                    "%s:%d font size %s is off the scale" % [
                        scene_path.get_file(), line_number, value
                    ]
                )
            elif line.begins_with("corner_radius_"):
                check(
                    allowed_radii.has(int(value)),
                    "%s:%d corner radius %s is off the scale" % [
                        scene_path.get_file(), line_number, value
                    ]
                )


func test_theme_publishes_the_font_scale_as_reusable_variations() -> void:
    var theme: Theme = load("res://ui/theme.tres")
    check(theme != null, "Theme must load")
    if theme == null:
        return
    var expected := {"Caption": 12, "Tag": 15, "Body": 18, "Heading": 22, "Title": 28, "Display": 36}
    for variation in expected:
        equal(
            theme.get_type_variation_base(variation),
            &"Label",
            "%s varies Label" % variation
        )
        equal(
            theme.get_font_size("font_size", variation),
            expected[variation],
            "%s font size" % variation
        )
    equal(theme.default_font_size, 18, "Theme default is the body step")


func _all_scene_paths() -> Array[String]:
    var paths: Array[String] = []
    for directory in ["res://scenes/screens", "res://scenes/components", "res://scenes"]:
        var access := DirAccess.open(directory)
        if access == null:
            continue
        access.list_dir_begin()
        var file_name := access.get_next()
        while not file_name.is_empty():
            if not access.current_is_dir() and file_name.ends_with(".tscn"):
                paths.append("%s/%s" % [directory, file_name])
            file_name = access.get_next()
        access.list_dir_end()
    return paths


func test_theme_bundles_baloo2_with_czech_glyphs() -> void:
    var theme: Theme = load("res://ui/theme.tres")
    check(theme != null, "Theme must load")
    if theme == null:
        return
    check(theme.default_font != null, "Baloo 2 must be the default font")
    if theme.default_font == null:
        return
    # Every letter the shipped Latin-script languages need beyond plain ASCII. Baloo 2 does not carry
    # them all on its own -- Baloo2WithCzechFallback puts Noto Sans behind it for the rest.
    var required_glyphs := {
        "Czech": "áčďéěíňóřšťúůýž",
        "Slovak": "áäčďéíĺľňóôŕšťúýž",
        "German": "äöüß",
        "Spanish": "áéíñóúü¡¿",
        "Finnish": "äöå",
        "French": "àâçèéêëîïôùûüœ",
        "Norwegian": "æøå",
        "Polish": "ąćęłńóśźż",
        "Swedish": "åäö",
        "Portuguese": "áâãàçéêíóôõú",
        "Italian": "àèéìòù",
        "Danish": "æøå",
        "Dutch": "ëï",
        "Turkish": "çğıİöşü",
        "Vietnamese": "ăâđêôơưáàảãạấầẩẫậắằẳẵặéèẻẽẹếềểễệíìỉĩịóòỏõọốồổỗộớờởỡợúùủũụứừửữựýỳỷỹỵ",
        "Indonesian": "é",
    }
    for language in required_glyphs:
        var glyphs := String(required_glyphs[language])
        for index in glyphs.length():
            var codepoint := glyphs.unicode_at(index)
            check(
                theme.default_font.has_char(codepoint),
                "Font is missing a %s glyph: %s" % [language, char(codepoint)]
            )


func test_theme_font_covers_every_character_in_the_localization_catalog() -> void:
    var theme: Theme = load("res://ui/theme.tres")
    check(theme != null and theme.default_font != null, "Localization font must load")
    if theme == null or theme.default_font == null:
        return
    var file := FileAccess.open("res://localization/strings.csv", FileAccess.READ)
    check(file != null, "Localization catalog must open for its glyph audit")
    if file == null:
        return
    var header := file.get_csv_line()
    var required: Dictionary = {}
    while file.get_position() < file.get_length():
        var row := file.get_csv_line()
        if row.size() != header.size():
            continue
        for column in range(1, row.size()):
            var text := String(row[column])
            for index in text.length():
                var codepoint := text.unicode_at(index)
                if codepoint > 32 and not required.has(codepoint):
                    required[codepoint] = "%s [%s]" % [row[0], header[column]]
    for codepoint in required:
        check(
            theme.default_font.has_char(int(codepoint)),
            "Font is missing '%s' used by %s" % [char(int(codepoint)), required[codepoint]]
        )


func test_cjk_fallbacks_use_explicit_bold_rendering() -> void:
    var font := load("res://ui/fonts/Baloo2WithCzechFallback.tres") as FontVariation
    check(font != null, "Shared localization font must load")
    if font == null:
        return
    equal(font.fallbacks.size(), 3, "Latin, Japanese, and Korean fallbacks are bundled")
    if font.fallbacks.size() != 3:
        return
    for index in [1, 2]:
        var cjk_font := font.fallbacks[index] as FontVariation
        check(cjk_font != null, "CJK fallback %d uses a font variation for emboldening" % index)
        if cjk_font != null:
            check(
                is_equal_approx(cjk_font.variation_embolden, 0.8),
                "CJK fallback %d is emboldened" % index
            )
