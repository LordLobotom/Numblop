class_name AppAchievementCatalog
extends RefCounted

## Supplies shop data and earned state to the deterministic achievement catalog.


static func collection_targets() -> Dictionary:
    var targets: Dictionary = {}
    for category in CosmeticCatalog.CATEGORIES:
        var count := 0
        for item in CosmeticCatalog.items(category):
            if int(item["price"]) > 0:
                count += 1
        targets[category] = count
    return targets


static func definitions() -> Array[Dictionary]:
    return AchievementCatalog.definitions(collection_targets())


static func evaluate(
    profile: LearningProfile,
    statistics: Dictionary,
    previously_granted: Array[String] = []
) -> Array[Dictionary]:
    var entries := AchievementCatalog.evaluate(profile, statistics, collection_targets())
    for entry in entries:
        var granted := previously_granted.has(String(entry["id"]))
        entry["granted"] = granted
        if granted:
            entry["completed"] = true
            entry["progress"] = entry["target"]
    return entries


static func reward_coins(achievement_id: String) -> int:
    if achievement_id.begins_with(AchievementCatalog.COLLECTION_ID_PREFIX):
        for category in CosmeticCatalog.CATEGORIES:
            if achievement_id == AchievementCatalog.collection_id(category):
                return AchievementCatalog.COLLECTION_REWARD_COINS
        return 0
    return AchievementCatalog.reward_coins(achievement_id)
