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
