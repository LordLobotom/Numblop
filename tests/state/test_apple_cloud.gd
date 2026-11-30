extends NumblopTestCase

const Sync := preload("res://scripts/autoload/AppleCloud.gd")


class MemoryCloud extends RefCounted:
    var versions: Array = []
    var writes := 0

    func commit(text: String) -> bool:
        versions = [text]
        writes += 1
        return true


func test_restore_and_repeat_sync_keep_the_saved_progress() -> void:
    var sync := Sync.new()
    var cloud := MemoryCloud.new()
    var first := "user://test_icloud_first.json"
    var restored := "user://test_icloud_restore.json"
    for path: String in [first, restored]:
        for suffix: String in ["", ".bak", ".premerge", ".premerge.bak"]:
            DirAccess.remove_absolute(path + suffix)
    var profile := LearningProfile.new()
    profile.set_mastery(2, 3, 70)
    equal(SaveManager.save_profile(profile, first), OK, "First device saved offline")
    sync._bridge = cloud
    sync._profile_path = first
    check(sync._reconcile([]), "First device makes backup")
    sync._profile_path = restored
    check(sync._reconcile(cloud.versions), "Fresh device restores")
    equal(SaveManager.load_profile(restored).get_mastery(2, 3), 70, "Restored mastery")
    var counter := SaveManager.load_save_counter(restored)
    var writes := cloud.writes
    check(sync._reconcile(cloud.versions), "Repeat sync succeeds")
    equal(cloud.writes, writes, "Identical save avoids another upload")
    equal(SaveManager.load_save_counter(restored), counter, "Repeat sync avoids a local write")
    check(not sync._reconcile(["{}"]), "Damaged remote snapshot stays untouched")
    for path: String in [first, restored]:
        for suffix: String in ["", ".bak", ".premerge", ".premerge.bak"]:
            DirAccess.remove_absolute(path + suffix)
    sync.free()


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
