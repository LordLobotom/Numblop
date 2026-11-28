class_name CosmeticItemCard
extends Button

const LOCK_TEXTURE: Texture2D = preload("res://ui/icon/icon_lock.png")
const DEFAULT_CARD_SIZE := 58.0
const LOCKED_ART_MODULATE := Color(1.0, 1.0, 1.0, 0.62)
const PREVIEW_RING_COLOR := Color(0.31, 0.77, 0.12, 1.0)
const RECORD_TEXTURES := {
    "music_classic": preload("res://ui/cosmetics/music/music_classic.png"),
    "music_forest": preload("res://ui/cosmetics/music/music_forest.png"),
    "music_sea": preload("res://ui/cosmetics/music/music_sea.png"),
    "music_space": preload("res://ui/cosmetics/music/music_space.png"),
    "music_winter": preload("res://ui/cosmetics/music/music_winter.png"),
}

var card_size := DEFAULT_CARD_SIZE
var caption := ""
var item_id := ""
var item_texture: Texture2D
var display_region := Rect2()
var locked := false
var selected := false
var previewed := false
var auditioning := false
var _is_music := false


func _ready() -> void:
    flat = true
    focus_mode = Control.FOCUS_ALL
    mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    custom_minimum_size = Vector2(card_size, card_size)
    if not caption.is_empty():
        var label := Label.new()
        label.text = caption
        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
        label.mouse_filter = Control.MOUSE_FILTER_IGNORE
        label.add_theme_font_size_override("font_size", 14)
        label.add_theme_color_override("font_color", Color(0.19, 0.34, 0.24))
        add_child(label)
        label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
        label.offset_left = 6
        label.offset_right = -6
        label.offset_top = -25
        label.offset_bottom = -3


func configure(item: Dictionary, is_locked: bool, is_selected: bool) -> void:
    item_id = String(item["id"])
    _is_music = item.has("stream_path")
    if _is_music:
        item_texture = RECORD_TEXTURES.get(item_id, RECORD_TEXTURES["music_classic"])
        display_region = Rect2(Vector2.ZERO, item_texture.get_size())
    else:
        var texture_path := String(item.get("texture_path", ""))
        item_texture = load(texture_path) as Texture2D if not texture_path.is_empty() else null
        display_region = item.get("display_region", Rect2()) as Rect2
    locked = is_locked
    selected = is_selected
    queue_redraw()


func set_previewed(is_previewed: bool) -> void:
    if previewed == is_previewed:
        return
    previewed = is_previewed
    queue_redraw()


func set_auditioning(is_auditioning: bool) -> void:
    if auditioning != is_auditioning:
        auditioning = is_auditioning
        queue_redraw()


func _draw() -> void:
    var card_rect := Rect2(Vector2(2.0, 2.0), size - Vector2(4.0, 4.0))
    var corner_radius := int(maxf(12.0, card_rect.size.x * 0.16))
    var card_style := StyleBoxFlat.new()
    card_style.bg_color = Color(0.94, 0.98, 0.92, 0.96)
    card_style.corner_radius_top_left = corner_radius
    card_style.corner_radius_top_right = corner_radius
    card_style.corner_radius_bottom_left = corner_radius
    card_style.corner_radius_bottom_right = corner_radius
    draw_style_box(card_style, card_rect)

    if item_texture != null and display_region.size.length_squared() > 0.0:
        var art_inset := card_rect.size.x * 0.09
        var art_bounds := card_rect.grow(-art_inset)
        if not caption.is_empty():
            art_bounds.size.y -= 17.0
        var content_rect := _fit_region(display_region.size, art_bounds)
        draw_texture_rect_region(
            item_texture,
            content_rect,
            display_region,
            LOCKED_ART_MODULATE if locked and not _is_music else Color.WHITE
        )
    else:
        _draw_none_mark(card_rect.get_center())

    if _is_music and not selected:
        _draw_transport(card_rect.position + Vector2(card_rect.size.x * 0.75, 58.0))
    if previewed:
        _draw_preview_ring(card_rect, corner_radius)

    var badge_inset := maxf(13.0, card_rect.size.x * 0.15)
    if selected:
        var check_center := card_rect.end - Vector2(badge_inset, badge_inset)
        if not caption.is_empty():
            check_center.y = card_rect.position.y + badge_inset
        _draw_check(check_center)
    elif locked:
        _draw_lock_badge(Vector2(
            card_rect.end.x - badge_inset,
            card_rect.position.y + badge_inset
        ))


func _draw_transport(center: Vector2) -> void:
    draw_circle(center, 10.0, Color.WHITE, true, -1.0, true)
    draw_circle(center, 8.4, Color("#234837"), true, -1.0, true)
    if auditioning:
        draw_rect(Rect2(center - Vector2(3.0, 3.0), Vector2(6.0, 6.0)), Color.WHITE)
    else:
        draw_colored_polygon(PackedVector2Array([
            center + Vector2(-2.5, -4.0),
            center + Vector2(4.0, 0.0),
            center + Vector2(-2.5, 4.0),
        ]), Color.WHITE)


func _fit_region(source_size: Vector2, bounds: Rect2) -> Rect2:
    var scale_factor := minf(
        bounds.size.x / source_size.x,
        bounds.size.y / source_size.y
    )
    var fitted_size := source_size * scale_factor
    return Rect2(bounds.get_center() - fitted_size / 2.0, fitted_size)


func _draw_none_mark(center: Vector2) -> void:
    var mark_color := Color(0.42, 0.52, 0.45, 0.72)
    draw_line(center + Vector2(-10.0, -10.0), center + Vector2(10.0, 10.0), mark_color, 3.0, true)
    draw_line(center + Vector2(10.0, -10.0), center + Vector2(-10.0, 10.0), mark_color, 3.0, true)


func _draw_lock_badge(center: Vector2) -> void:
    var badge_radius := maxf(10.0, card_size * 0.125)
    var icon_size := Vector2.ONE * badge_radius * 1.25
    draw_circle(center, badge_radius, Color(0.22, 0.28, 0.24, 0.88))
    draw_texture_rect(
        LOCK_TEXTURE,
        Rect2(center - icon_size / 2.0, icon_size),
        false,
        Color(1.0, 1.0, 1.0, 0.95)
    )


func _draw_preview_ring(card_rect: Rect2, corner_radius: int) -> void:
    var ring_style := StyleBoxFlat.new()
    ring_style.draw_center = false
    ring_style.border_color = PREVIEW_RING_COLOR
    ring_style.set_border_width_all(3)
    ring_style.corner_radius_top_left = corner_radius
    ring_style.corner_radius_top_right = corner_radius
    ring_style.corner_radius_bottom_left = corner_radius
    ring_style.corner_radius_bottom_right = corner_radius
    draw_style_box(ring_style, card_rect)


func _draw_check(center: Vector2) -> void:
    draw_polyline(
        CheckmarkIcon.check_points(center),
        CheckmarkIcon.DEFAULT_COLOR,
        3.5,
        true
    )
