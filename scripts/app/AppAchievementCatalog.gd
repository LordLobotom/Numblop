class_name AppAchievementCatalog
extends RefCounted

## Projects earned grants onto current progress from the deterministic achievement catalog.


static func definitions() -> Array[Dictionary]:
    return AchievementCatalog.definitions()


static func evaluate(
    profile: LearningProfile,
    statistics: Dictionary,
    previously_granted: Array[String] = []
) -> Array[Dictionary]:
    var entries := AchievementCatalog.evaluate(profile, statistics)
    for entry in entries:
        var granted := previously_granted.has(String(entry["id"]))
        entry["granted"] = granted
        if granted:
            entry["completed"] = true
            entry["progress"] = entry["target"]
    return entries


static func reward_coins(achievement_id: String) -> int:
    return AchievementCatalog.reward_coins(achievement_id)


static func statistics(
    progress: LocalProgress, streak: LocalStreak, cosmetics: LocalCosmetics
) -> Dictionary:
    var owned: Dictionary = {}
    for category in CosmeticCatalog.CATEGORIES:
        var count := 0
        for item in CosmeticCatalog.items(category):
            if int(item["price"]) > 0 and cosmetics.owns_item(category, String(item["id"])):
                count += 1
        owned[category] = count
    return {
        "completed_sessions": progress.completed_sessions,
        "best_streak": streak.best_count(),
        "experience": progress.experience,
        "owned_cosmetics": owned,
    }
