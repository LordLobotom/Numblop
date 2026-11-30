extends NumblopTestCase

const Sync := preload("res://scripts/autoload/AppleCloud.gd")


func test_apple_snapshot_round_trip_and_privacy() -> void:
    var path := "user://test_icloud_payload.json"
    equal(SaveManager.save_profile(LearningProfile.new(), path), OK, "Save fixture")
    var local := SaveManager.load_state(path)
    local.nickname = "Private"
    local["future_local_field"] = "Private"
    var cloud := Sync.payload(local)
    for key in ["nickname", "profile_id", "cloud", "future_local_field"]:
        check(not cloud.has(key), "Device field omitted: %s" % key)
    var envelope := {"format": 1, "progress": cloud}
    check(not Sync.decode(JSON.stringify(envelope)).is_empty(), "Current profile restores")
    cloud.version += 1
    check(Sync.decode(JSON.stringify(envelope)).is_empty(), "Future schema preserved")
    cloud.version -= 1
    cloud.mastery["2_x_3"] = []
    check(Sync.decode(JSON.stringify(envelope)).is_empty(), "Malformed fact blocked")
    DirAccess.remove_absolute(path)


func test_apple_conflicts_preserve_both_offline_facts() -> void:
    var first := LearningProfile.new().to_dictionary()
    var second := first.duplicate(true)
    first.mastery["2_x_3"] = 100
    second.mastery["4_x_4"] = 80
    var merged := Sync.merge_progress(first, second)
    equal(merged.mastery["2_x_3"], 100, "First device fact survives")
    equal(merged.mastery["4_x_4"], 80, "Second device fact survives")
    equal(merged, Sync.merge_progress(second, first), "Conflict order independent")
