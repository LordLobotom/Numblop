extends Node

signal changed

const FIELDS := ["version", "mastery", "last_practiced", "highest_unlocked_index",
    "final_table_completed", "coins", "experience", "completed_sessions", "earned_rounds",
    "earned_milestones", "cosmetics", "streak", "achievements", "onboarding",
    "save_counter", "updated_at_unix"]
const RETRY_SECONDS := 60.0
var _profile_path := SaveManager.PROFILE_PATH
var _reload := Callable()
var _bridge: Object
var _delay := 0.0
var _waiting := 0.0
var attention := false


func _ready() -> void:
    set_process(false)
    if OS.get_name() != "iOS" or not Engine.has_singleton("NumblopCloud"):
        return
    _bridge = Engine.get_singleton("NumblopCloud")
    if not available():
        return
    _reload = AppState.reload_profile_from_disk
    EventBus.local_profile_reset.connect(set_enabled.bind(false))
    EventBus.profile_saved.connect(_schedule)
    EventBus.application_resumed.connect(_schedule)
    EventBus.application_paused.connect(_close)
    EventBus.session_started.connect(func(_count: int) -> void: _close())
    EventBus.session_ended.connect(_schedule)
    set_process(enabled())


func available() -> bool:
    return _bridge != null and _bridge.supported()


func enabled() -> bool:
    return available() and _bridge.enabled()


func set_enabled(value: bool) -> void:
    if not available():
        return
    var active: bool = _bridge.enable(value)
    attention = value and not active
    _schedule()
    set_process(active)
    changed.emit()


func _schedule() -> void:
    _delay = 1.0


func _close() -> void:
    _bridge.close()
    _waiting = 0.0
    _delay = RETRY_SECONDS


func _process(delta: float) -> void:
    if AppState.active_session_result != null:
        return
    _delay -= delta
    if _delay > 0.0:
        return
    var snapshot: Dictionary = _bridge.snapshot()
    if snapshot.has("pending") and _waiting < RETRY_SECONDS:
        _waiting += 1.0
        _delay = 1.0
        return
    attention = not (snapshot.has("versions") and _reconcile(snapshot.versions))
    _close()
    set_process(enabled())
    changed.emit()


static func payload(state: Dictionary) -> Dictionary:
    var result := {}
    for key: String in FIELDS:
        if state.has(key):
            result[key] = state[key]
    return result


static func decode(text: String) -> Dictionary:
    var envelope: Variant = JSON.parse_string(text)
    if not envelope is Dictionary or envelope.get("format") != 1:
        return {}
    var data: Variant = envelope.get("progress")
    if not data is Dictionary or data.size() != FIELDS.size():
        return {}
    for key: String in FIELDS:
        var value: Variant = data.get(key)
        match key:
            "mastery", "last_practiced", "cosmetics", "streak", "achievements", "onboarding":
                if not value is Dictionary:
                    return {}
            "final_table_completed":
                if not value is bool:
                    return {}
            _:
                if not (value is int or value is float) or value < 0 or value != floor(value):
                    return {}
    for field: String in ["mastery", "last_practiced"]:
        for number: Variant in data[field].values():
            if not (number is int or number is float) or number < 0 or number != floor(number):
                return {}
    if SaveMigration.loaded_version(data) != SaveMigration.CURRENT_VERSION:
        return {}
    var shapes := {
        "cosmetics": LocalCosmetics.new().to_dictionary(),
        "onboarding": LocalOnboarding.new().to_dictionary(),
        "achievements": {"granted": [""]},
        "streak": {"current_count": 0, "all_time_high": 0, "milestones": [
            {"count": 0, "ended_at_unix": 0, "utc_offset_minutes": 0}
        ]}
    }
    for key: String in shapes:
        if not _matches_shape(data[key], shapes[key]):
            return {}
    return data


static func _matches_shape(value: Variant, example: Variant) -> bool:
    match typeof(example):
        TYPE_DICTIONARY:
            if not value is Dictionary or value.size() != example.size():
                return false
            for key: String in example:
                if not _matches_shape(value.get(key), example[key]):
                    return false
        TYPE_ARRAY:
            if not value is Array:
                return false
            # Empty cosmetic inventory defaults are arrays of catalog identifiers.
            var element: Variant = "" if example.is_empty() else example[0]
            for item: Variant in value:
                if not _matches_shape(item, element):
                    return false
        TYPE_INT:
            return (value is int or value is float) and value == floor(value)
        _:
            return typeof(value) == typeof(example)
    return true


static func merge_progress(left: Dictionary, right: Dictionary) -> Dictionary:
    # A content-based tie breaker contains no persistent player or device identifier.
    var a := left.duplicate()
    var b := right.duplicate()
    a["profile_id"] = JSON.stringify(left).sha256_text()
    b["profile_id"] = JSON.stringify(right).sha256_text()
    return payload(CloudSaveMerge.merge(a, b))


static func _gameplay(data: Dictionary) -> String:
    var copy := data.duplicate()
    copy.erase("save_counter")
    copy.erase("updated_at_unix")
    return JSON.stringify(JSON.parse_string(JSON.stringify(copy)))


func _reconcile(versions: Array) -> bool:
    var local := SaveManager.load_state(_profile_path)
    if SaveMigration.is_from_newer_build(local):
        return false
    var original := payload(local)
    var combined := original
    versions.sort()
    for text: String in versions:
        var remote := decode(text)
        if remote.is_empty():
            return false
        if combined.is_empty():
            combined = remote
        elif JSON.stringify(combined) != JSON.stringify(remote):
            combined = merge_progress(combined, remote)
    if combined.is_empty():
        return true
    if _gameplay(original) != _gameplay(combined):
        if not local.is_empty() and SaveManager.write_premerge_copy(local, _profile_path) != OK:
            return false
        combined["nickname"] = local.get("nickname", "")
        if SaveManager.save_merged_state(combined, local.get("cloud", {}), _profile_path) != OK:
            return false
        if _reload.is_valid():
            _reload.call()
    var outgoing := payload(SaveManager.load_state(_profile_path))
    var encoded := JSON.stringify({"format": 1, "progress": outgoing})
    if decode(encoded).is_empty():
        return false
    if versions.size() == 1 and _gameplay(decode(versions[0])) == _gameplay(outgoing):
        return true
    return _bridge.commit(encoded)
