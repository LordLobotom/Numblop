extends NumblopTestCase

const TEST_PATH := "user://numblop_achievements_test.json"


func test_a_reward_is_only_ever_granted_once() -> void:
    var achievements := LocalAchievements.new()
    equal(achievements.grant("streak_10"), 10, "First grant pays the reward")
    equal(achievements.grant("streak_10"), 0, "Second grant pays nothing")
    check(achievements.has_granted("streak_10"), "Grant is recorded")
    equal(achievements.granted.size(), 1, "No duplicate entries")


func test_unknown_and_corrupt_entries_are_dropped_on_load() -> void:
    var achievements := LocalAchievements.new({
        "granted": ["streak_10", "streak_10", "not_an_achievement", 7],
    })
    equal(achievements.granted, ["streak_10"], "Only known unique ids survive")
    equal(LocalAchievements.new({"granted": "broken"}).granted, [], "Corrupt list falls back")
    equal(achievements.grant("not_an_achievement"), 0, "Unknown achievement pays nothing")


func test_granted_achievements_survive_a_save_and_reload() -> void:
    _remove_test_file()
    var achievements := LocalAchievements.new()
    achievements.grant(AchievementCatalog.FIRST_STEPS_ID)
    achievements.grant("island_2")
    equal(
        SaveManager.save_game_state(
            LearningProfile.new(),
            300,
            120,
            TEST_PATH,
            {},
            {},
            null,
            achievements.to_dictionary(),
            6
        ),
        OK,
        "Achievement save"
    )

    var loaded := LocalAchievements.new(SaveManager.load_achievements(TEST_PATH))
    check(loaded.has_granted(AchievementCatalog.FIRST_STEPS_ID), "First steps stays granted")
    check(loaded.has_granted("island_2"), "Island stays granted")
    equal(loaded.grant("island_2"), 0, "Reloaded grants cannot be claimed again")
    equal(int(SaveManager.load_progress(TEST_PATH)["completed_sessions"]), 6, "Session counter")
    _remove_test_file()


func test_a_mastery_only_save_preserves_granted_achievements() -> void:
    _remove_test_file()
    var achievements := LocalAchievements.new()
    achievements.grant("streak_20")
    SaveManager.save_game_state(
        LearningProfile.new(),
        10,
        10,
        TEST_PATH,
        {},
        {},
        null,
        achievements.to_dictionary(),
        3
    )

    var profile := LearningProfile.new()
    profile.set_mastery(2, 3, 40)
    equal(SaveManager.save_profile(profile, TEST_PATH), OK, "Mastery-only save")

    var reloaded := LocalAchievements.new(SaveManager.load_achievements(TEST_PATH))
    check(reloaded.has_granted("streak_20"), "Streak 20 survives a profile save")
    equal(int(SaveManager.load_progress(TEST_PATH)["completed_sessions"]), 3, "Counter survives")
    _remove_test_file()


func test_legacy_save_infers_a_finished_round_from_earned_experience() -> void:
    _remove_test_file()
    var legacy := LearningProfile.new().to_dictionary()
    legacy["coins"] = 42
    legacy["experience"] = 42
    var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
    file.store_string(JSON.stringify(legacy))
    file = null

    var progress := LocalProgress.new(SaveManager.load_progress(TEST_PATH))
    equal(progress.completed_sessions, 1, "Experience proves a finished round")
    equal(
        LocalAchievements.new(SaveManager.load_achievements(TEST_PATH)).granted,
        [],
        "Legacy save has granted nothing yet"
    )

    var evaluated := AchievementCatalog.evaluate(LearningProfile.new(), {
        "completed_sessions": progress.completed_sessions,
        "best_streak": 0,
    })
    for entry in evaluated:
        if String(entry["id"]) == AchievementCatalog.FIRST_STEPS_ID:
            check(bool(entry["completed"]), "First steps is earned retroactively")
    _remove_test_file()


func test_a_fresh_save_reports_no_finished_rounds() -> void:
    _remove_test_file()
    var progress := LocalProgress.new(SaveManager.load_progress(TEST_PATH))
    equal(progress.completed_sessions, 0, "No rounds without a save")
    equal(progress.coins, 0, "No coins without a save")
    _remove_test_file()


func test_fixed_collection_targets_are_reachable_from_paid_shop_items() -> void:
    var entries := _achievement_entries()
    for category in CosmeticCatalog.CATEGORIES:
        var paid_count := 0
        for item in CosmeticCatalog.items(category):
            if int(item["price"]) > 0:
                paid_count += 1
        var achievement_id := AchievementCatalog.collection_id(category)
        check(entries.has(achievement_id), "%s has a collection" % category)
        var entry: Dictionary = entries.get(achievement_id, {})
        var target := int(entry.get("target", 0))
        check(target > 0 and target <= paid_count, "%s has enough paid items to earn it" % category)
        equal(entry.get("progress"), 0, "%s starts empty" % category)
        var state := _achievement_entries([], {category: target})
        check(state[achievement_id]["completed"], "%s completes at its fixed goal" % category)


func test_granted_achievements_stay_earned_when_live_progress_is_lower() -> void:
    var earned := LocalAchievements.new({"granted": ["collection_hat", "island_2"]})
    var entries := _achievement_entries(earned.granted, {"hat": 1})
    for id in earned.granted:
        var entry: Dictionary = entries[id]
        check(entry["completed"], "%s stays earned even with lower live progress" % id)
        equal(entry["progress"], entry["target"], "%s has a full trophy bar" % id)
        equal(earned.grant(id), 0, "%s still pays only once" % id)


func test_new_theme_collection_rewards_round_trip_and_count_in_the_ledger() -> void:
    _remove_test_file()
    var achievements := LocalAchievements.new()
    for id in ["collection_background", "collection_music"]:
        equal(achievements.grant(id), 50, "A theme collection pays the usual reward")
    equal(SaveManager.save_game_state(
        LearningProfile.new(), 100, 0, TEST_PATH, {}, {}, null, achievements.to_dictionary()
    ), OK, "Theme achievement save")
    var loaded := LocalAchievements.new(SaveManager.load_achievements(TEST_PATH))
    equal(loaded.granted, achievements.granted, "Theme collection grants round-trip")
    equal(CoinLedger.achievement_coins(loaded.granted), 100, "Both rewards survive a merge ledger")
    _remove_test_file()


func _achievement_entries(
    earned: Array[String] = [],
    owned: Dictionary = {}
) -> Dictionary:
    var by_id: Dictionary = {}
    for entry in AppAchievementCatalog.evaluate(
        LearningProfile.new(), {"owned_cosmetics": owned}, earned
    ):
        by_id[entry["id"]] = entry
    return by_id


func _remove_test_file() -> void:
    # Clears the backup too: without it, one case could recover another case's save through the
    # backup fallback and the suite would start depending on its own order.
    SaveManager.delete_profile(TEST_PATH)
