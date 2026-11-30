extends Node

## The iOS achievement mirror runs independently of practice and the local save.
signal state_changed

const BRIDGE_NAME := "NumblopGameKit"
const POLL_SECONDS := 0.25
const REPORT_DELAY := 1.0
const REPORT_TIMEOUT := 30.0
const MAX_RETRY_DELAY := 60.0

var _bridge: Object
var _enabled := false
var _player := ""
var _practice_active := false
var _foreground := true
var _dirty := true
var _poll_delay := 0.0
var _report_delay := 0.0
var _retry_delay := 5.0
var _timeout_left := 0.0
var _request_id := 0
var _sent := {}
var _pending := {}
var _read_save := Callable()


func _ready() -> void:
    set_process(false)
    if OS.get_name() != "iOS" or not Engine.has_singleton(BRIDGE_NAME):
        return
    _bridge = Engine.get_singleton(BRIDGE_NAME)
    _read_save = Callable(SaveManager, "load_state")
    EventBus.profile_saved.connect(_queue_report)
    EventBus.profile_reloaded.connect(_queue_report)
    EventBus.session_started.connect(_on_session_started)
    EventBus.session_ended.connect(_on_session_ended)
    EventBus.application_paused.connect(_on_paused)
    EventBus.application_resumed.connect(_on_resumed)
    _enabled = SettingsManager.game_center_enabled
    if _enabled:
        set_process(true)
        _bridge.call_deferred("authenticate", false)


func available() -> bool:
    return _bridge != null


func enabled() -> bool:
    return _enabled


func signed_in() -> bool:
    return not _player.is_empty()


func set_enabled(value: bool) -> void:
    if not available() or value == _enabled:
        return
    if value:
        if SettingsManager.set_game_center(true, "") != OK:
            return
        _enabled = true
        set_process(true)
        sign_in()
        state_changed.emit()
        return
    _disable()


func sign_in() -> void:
    if _enabled and _foreground and not signed_in():
        _bridge.authenticate(true)


func _disable() -> void:
    _enabled = false
    set_process(false)
    _bridge.stop_authentication()
    _player = ""
    _clear_report_state()
    SettingsManager.set_game_center(false, "")
    state_changed.emit()


func _queue_report() -> void:
    _dirty = true
    _report_delay = maxf(_report_delay, REPORT_DELAY)


func _on_session_started(_question_count: int) -> void:
    _practice_active = true


func _on_session_ended() -> void:
    _practice_active = false
    _queue_report()


func _on_paused() -> void:
    _foreground = false
    set_process(false)


func _on_resumed() -> void:
    _foreground = true
    if _enabled:
        _bridge.authenticate(false)
        _queue_report()
        set_process(true)


func _process(delta: float) -> void:
    _report_delay = maxf(0.0, _report_delay - delta)
    _poll_delay -= delta
    if _poll_delay <= 0.0:
        _poll_delay = POLL_SECONDS
        var status: Dictionary = _bridge.poll()
        _update_player(String(status.get("player", "")))
        if not _enabled:
            return
        for result: Dictionary in status.get("reports", []):
            _handle_report(int(result["request"]), bool(result["ok"]))
    if not _pending.is_empty():
        _timeout_left -= delta
        if _timeout_left <= 0.0:
            _handle_report(_request_id, false)
    _publish_if_ready()


func _update_player(player: String) -> void:
    if player == _player:
        return
    if not player.is_empty():
        var fingerprint := player.sha256_text()
        var previous := SettingsManager.game_center_player_hash
        if not previous.is_empty() and fingerprint != previous:
            # Require a new opt-in before sending this device's trophies to another account.
            _disable()
            return
        if previous.is_empty() and SettingsManager.set_game_center(true, fingerprint) != OK:
            _disable()
            return
    _player = player
    _clear_report_state()
    state_changed.emit()


func _clear_report_state() -> void:
    _sent.clear()
    _pending.clear()
    _report_delay = 0.0
    _retry_delay = 5.0
    _dirty = true


func _publish_if_ready() -> void:
    if not _enabled or _practice_active or not signed_in() or not _dirty:
        return
    if _report_delay > 0.0 or not _pending.is_empty():
        return
    _dirty = false
    var save: Dictionary = _read_save.call()
    var percentages := GameCenterCatalog.saved_percentages(save)
    for id: String in percentages:
        var percent := int(percentages[id])
        if percent > int(_sent.get(id, 0)):
            _pending[id] = percent
    if _pending.is_empty():
        return
    _request_id += 1
    _timeout_left = REPORT_TIMEOUT
    _bridge.report_progress(_player, _pending.duplicate(), _request_id)


func _handle_report(request: int, succeeded: bool) -> void:
    if request != _request_id or _pending.is_empty():
        return
    if succeeded:
        _sent.merge(_pending, true)
        _retry_delay = 5.0
    else:
        _dirty = true
        _report_delay = _retry_delay
        _retry_delay = minf(_retry_delay * 2.0, MAX_RETRY_DELAY)
    _pending.clear()
