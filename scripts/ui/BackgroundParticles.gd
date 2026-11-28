class_name BackgroundParticles
extends Control

## A small, clipped scenery layer with an optional foreground canvas for touch particles.
const AMBIENT_LIMIT := 3
const TOUCH_LIMIT := 7
const TAP_COUNT := 3
const TAP_COOLDOWN := 0.30
const HOLD_START := 0.35
const HOLD_INTERVAL := 0.20
const HOLD_WAVE_COUNT := 2
const DRAG_SLOP := 12.0
const NO_POINTER := -2
const MOUSE_POINTER := -1

const PROFILES := {
    "background_classic": {
        "primary": preload("res://assets/vfx/background_particles/particle_dandelion_seed.png"),
        "accent": preload("res://assets/vfx/background_particles/particles_petal.png"),
        "drift": Vector2(14, -10), "sway": 5.0, "spin": 0.35,
    },
    "background_forest": {
        "primary": preload("res://assets/vfx/background_particles/particle_leaf.png"),
        "accent": preload("res://assets/vfx/background_particles/particle_spark.png"),
        "drift": Vector2(7, 14), "sway": 7.0, "spin": 0.72,
    },
    "background_sea": {
        "primary": preload("res://assets/vfx/background_particles/particles_bubble.png"),
        "accent": preload("res://assets/vfx/background_particles/particles_bubble.png"),
        "drift": Vector2(0, -21), "sway": 5.0, "spin": 0.06,
    },
    "background_space": {
        "primary": preload("res://assets/vfx/background_particles/particle_spark_white.png"),
        "accent": preload("res://assets/vfx/background_particles/particle_spark_violet.png"),
        "rare": preload("res://assets/vfx/background_particles/particle_star.png"),
        "drift": Vector2(1, -2), "sway": 1.0, "spin": 0.09,
    },
    "background_winter": {
        "primary": preload("res://assets/vfx/background_particles/particle_snowflake.png"),
        "accent": preload("res://assets/vfx/background_particles/particle_snowflake.png"),
        "drift": Vector2(4, 15), "sway": 5.5, "spin": 0.3,
    },
}


class Particle:
    var texture: Texture2D
    var origin: Vector2
    var velocity: Vector2
    var phase: float
    var spin: float
    var width: float
    var lifetime: float
    var age := 0.0
    var is_touch: bool


@export var touch_overlay: Control

var background_id := CosmeticCatalog.DEFAULT_BACKGROUND_ID
var _profile: Dictionary = PROFILES[CosmeticCatalog.DEFAULT_BACKGROUND_ID]
var _rng := RandomNumberGenerator.new()
var _particles: Array[Particle] = []
var _ambient_count := 0
var _touch_count := 0
var _ambient_delay := 0.65
var _tap_cooldown := 0.0
var _pointer := NO_POINTER
var _press_position := Vector2.ZERO
var _pointer_position := Vector2.ZERO
var _tap_eligible := false
var _hold_elapsed := 0.0
var _next_wave := HOLD_START


func _ready() -> void:
    if touch_overlay != null:
        touch_overlay.draw.connect(_draw_particles.bind(touch_overlay))
    visibility_changed.connect(_on_visibility_changed)
    _on_visibility_changed()


func set_background(id: String) -> void:
    var next_id := id if PROFILES.has(id) else CosmeticCatalog.DEFAULT_BACKGROUND_ID
    if background_id == next_id:
        return
    background_id = next_id
    _profile = PROFILES[next_id]
    _reset_effect()


func _notification(what: int) -> void:
    if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
        cancel_hold()


func _gui_input(event: InputEvent) -> void:
    if handle_pointer_input(event, self):
        accept_event()


## Forward local pointer positions from another control without changing its input behavior.
func handle_pointer_input(event: InputEvent, source: Control) -> bool:
    var to_layer := get_global_transform().affine_inverse() * source.get_global_transform()
    if event is InputEventScreenTouch:
        _handle_press(to_layer * event.position, event.index, event.pressed, event.canceled, source)
    elif event is InputEventScreenDrag:
        _handle_drag(to_layer * event.position, event.index)
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.device != InputEvent.DEVICE_ID_EMULATION:
            _handle_press(
                to_layer * event.position, MOUSE_POINTER, event.pressed, event.canceled, source
            )
    elif event is InputEventMouseMotion:
        if event.device != InputEvent.DEVICE_ID_EMULATION:
            _handle_drag(to_layer * event.position, MOUSE_POINTER)
    else:
        return false
    return true


func cancel_hold() -> void:
    _pointer = NO_POINTER


func _handle_press(
    position: Vector2, pointer: int, pressed: bool, canceled: bool, source: Control
) -> void:
    if pressed:
        if _pointer != NO_POINTER or canceled or not _is_inside(position):
            return
        _pointer = pointer
        _press_position = position
        _pointer_position = position
        _tap_eligible = source == self
        _hold_elapsed = 0.0
        _next_wave = HOLD_START
        return
    if _pointer != pointer:
        return
    cancel_hold()
    if (
        not canceled and _tap_eligible and _hold_elapsed < HOLD_START and _tap_cooldown <= 0.0
        and _press_position.distance_to(position) < DRAG_SLOP and _is_inside(position)
    ):
        _emit_touch(position, TAP_COUNT)
        _tap_cooldown = TAP_COOLDOWN


func _handle_drag(position: Vector2, pointer: int) -> void:
    if _pointer != pointer:
        return
    _pointer_position = position
    if _press_position.distance_to(position) >= DRAG_SLOP or not _is_inside(position):
        _tap_eligible = false


func _is_inside(position: Vector2) -> bool:
    return Rect2(Vector2.ZERO, size).has_point(position)


func _process(delta: float) -> void:
    var had_particles := not _particles.is_empty()
    for index in range(_particles.size() - 1, -1, -1):
        var particle := _particles[index]
        particle.age += delta
        if particle.age >= particle.lifetime:
            if particle.is_touch:
                _touch_count -= 1
            else:
                _ambient_count -= 1
            _particles.remove_at(index)
    _ambient_delay -= delta
    if _ambient_delay <= 0.0:
        _ambient_delay = _rng.randf_range(2.0, 2.7)
        if _ambient_count < AMBIENT_LIMIT and size.x > 0.0 and size.y > 0.0:
            _emit_ambient()
    _tap_cooldown = maxf(0.0, _tap_cooldown - delta)
    if _pointer != NO_POINTER:
        _hold_elapsed += delta
        if _hold_elapsed >= _next_wave:
            _next_wave = _hold_elapsed + HOLD_INTERVAL
            if _is_inside(_pointer_position):
                _emit_touch(_pointer_position, HOLD_WAVE_COUNT)
    if had_particles or not _particles.is_empty():
        _redraw_layers()


func _emit_ambient() -> void:
    var x := _rng.randf_range(0.06, 0.23)
    if _rng.randf() < 0.5:
        x = 1.0 - x
    var drift: Vector2 = _profile["drift"]
    var y := _rng.randf_range(0.14, 0.86)
    var particle := _make_particle(Vector2(x, y) * size, false)
    particle.velocity = drift * _rng.randf_range(0.65, 1.12)
    _ambient_count += 1


func _emit_touch(position: Vector2, requested: int) -> void:
    var count := mini(requested, TOUCH_LIMIT - _touch_count)
    var drift: Vector2 = _profile["drift"]
    var angle := _rng.randf_range(0.0, TAU)
    for index in count:
        var spread := Vector2.from_angle(angle + TAU * float(index) / float(count))
        var particle := _make_particle(position + spread * 4.0, true)
        particle.velocity = drift * 1.6 + spread * _rng.randf_range(20.0, 43.0)
        _touch_count += 1


func _make_particle(origin: Vector2, is_touch: bool) -> Particle:
    var particle := Particle.new()
    var variant_pick := _rng.randf()
    if variant_pick < 0.10 and _profile.has("rare"):
        particle.texture = _profile["rare"]
    elif variant_pick < (0.45 if background_id == "background_space" else 0.20):
        particle.texture = _profile["accent"]
    else:
        particle.texture = _profile["primary"]
    particle.origin = origin
    particle.phase = _rng.randf_range(0.0, TAU)
    particle.spin = float(_profile["spin"]) * _rng.randf_range(-1.0, 1.0)
    particle.is_touch = is_touch
    particle.width = _rng.randf_range(16.0, 25.0) if is_touch else _rng.randf_range(13.0, 20.0)
    particle.lifetime = _rng.randf_range(0.68, 0.88) if is_touch else _rng.randf_range(5.0, 7.0)
    _particles.append(particle)
    return particle


func _draw() -> void:
    _draw_particles(self)


func _draw_particles(canvas: Control) -> void:
    var sway := float(_profile["sway"])
    for particle in _particles:
        var layer := touch_overlay if particle.is_touch and touch_overlay != null else self
        if layer != canvas:
            continue
        var age := particle.age
        var waver := (sin(age * 2.4 + particle.phase) - sin(particle.phase)) * sway
        var position := particle.origin + particle.velocity * age + Vector2(waver, 0.0)
        var fade_in := 0.07 if particle.is_touch else 0.8
        var fade_out := 0.25 if particle.is_touch else 1.1
        var fade := minf(age / fade_in, (particle.lifetime - age) / fade_out)
        var alpha := clampf(fade, 0.0, 1.0) * (0.90 if particle.is_touch else 0.56)
        var dimensions := Vector2.ONE * particle.width
        canvas.draw_set_transform(position, particle.spin * age)
        canvas.draw_texture_rect(
            particle.texture, Rect2(-dimensions / 2.0, dimensions),
            false, Color(1.0, 1.0, 1.0, alpha)
        )
    canvas.draw_set_transform(Vector2.ZERO)


func _redraw_layers() -> void:
    queue_redraw()
    if touch_overlay != null:
        touch_overlay.queue_redraw()


func _on_visibility_changed() -> void:
    set_process(is_visible_in_tree())
    _reset_effect()


func _reset_effect() -> void:
    _particles.clear()
    _ambient_count = 0
    _touch_count = 0
    _ambient_delay = 0.65
    _tap_cooldown = 0.0
    cancel_hold()
    _redraw_layers()
