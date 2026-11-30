extends NumblopTestCase

const Runtime := preload("res://scripts/autoload/GameCenter.gd")
const FIRST_STEPS := "numblop_first_steps"


class FakeGameKit:
    extends RefCounted

    var reports: Array[Dictionary] = []
    var stopped := false

    func report_progress(player: String, progress: Dictionary, request: int) -> void:
        reports.append({"player": player, "progress": progress, "request": request})

    func stop_authentication() -> void:
        stopped = true


func test_all_game_center_ids_are_stable_and_unique() -> void:
    var mapped := {}
    for entry in AppAchievementCatalog.definitions():
        var id := String(entry["id"])
        var apple_id := GameCenterCatalog.achievement_id(id)
        equal(apple_id, "numblop_" + id)
        check(not mapped.has(apple_id))
        mapped[apple_id] = true
    equal(mapped.size(), 27)
    equal(GameCenterCatalog.achievement_id("unknown"), "")


func test_saved_progress_requires_a_grant_to_report_completion() -> void:
    var save := {"completed_sessions": 1, "experience": 250}
    var percentages := GameCenterCatalog.saved_percentages(save)
    equal(percentages[FIRST_STEPS], 99)
    equal(percentages["numblop_experience_500"], 50)
    save["achievements"] = {"granted": ["first_steps"]}
    equal(GameCenterCatalog.saved_percentages(save)[FIRST_STEPS], 100)
    equal(GameCenterCatalog.saved_percentages({}), {})


func test_offline_backfill_is_batched_after_practice_and_unchanged_progress_is_skipped() -> void:
    var fake := FakeGameKit.new()
    var runtime := _runtime(fake)
    runtime._on_session_started(10)
    runtime._publish_if_ready()
    equal(fake.reports.size(), 0, "Signed out")
    runtime._player = "apple-player"
    runtime._publish_if_ready()
    equal(fake.reports.size(), 0, "In practice")
    runtime._on_session_ended()
    runtime._report_delay = 0.0
    runtime._publish_if_ready()
    equal(fake.reports.size(), 1)
    equal(fake.reports[0]["progress"][FIRST_STEPS], 100)
    equal(fake.reports[0]["progress"]["numblop_experience_500"], 50)
    runtime._handle_report(runtime._request_id, true)
    runtime._dirty = true
    runtime._publish_if_ready()
    equal(fake.reports.size(), 1, "Acknowledged percentages need only be sent once")
    runtime.free()


func test_failed_report_retries_and_a_stale_reply_cannot_acknowledge_the_retry() -> void:
    var fake := FakeGameKit.new()
    var runtime := _runtime(fake)
    runtime._player = "apple-player"
    runtime._publish_if_ready()
    var first_request: int = runtime._request_id
    runtime._handle_report(first_request, false)
    check(runtime._report_delay > 0.0)
    runtime._publish_if_ready()
    equal(fake.reports.size(), 1, "Backoff")
    runtime._report_delay = 0.0
    runtime._publish_if_ready()
    equal(fake.reports.size(), 2)
    equal(fake.reports[1]["progress"], fake.reports[0]["progress"])
    runtime._handle_report(first_request, true)
    check(runtime._sent.is_empty())
    check(not runtime._pending.is_empty())
    runtime._handle_report(runtime._request_id, true)
    equal(runtime._sent[FIRST_STEPS], 100)
    runtime.free()


func test_a_new_apple_account_requires_another_opt_in() -> void:
    var settings: Variant = preserve_settings_file()
    var fake := FakeGameKit.new()
    var runtime := _runtime(fake)
    equal(SettingsManager.set_game_center(true, "first-player".sha256_text()), OK)
    runtime._player = "first-player"
    runtime._update_player("")
    check(runtime.enabled(), "Signing out preserves the preference")
    runtime._update_player("different-player")
    check(fake.stopped)
    check(not runtime.enabled())
    check(not SettingsManager.game_center_enabled)
    runtime._publish_if_ready()
    equal(fake.reports.size(), 0)
    runtime.free()
    restore_settings_file(settings)


func _runtime(fake: FakeGameKit) -> Runtime:
    var runtime := Runtime.new()
    runtime._bridge = fake
    runtime._enabled = true
    runtime._read_save = func() -> Dictionary:
        return {
            "completed_sessions": 1,
            "experience": 250,
            "achievements": {"granted": ["first_steps"]}
        }
    return runtime
