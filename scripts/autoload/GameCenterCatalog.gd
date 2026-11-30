class_name GameCenterCatalog
extends RefCounted

## Game Center identifiers are permanent once created in App Store Connect.
const ID_PREFIX := "numblop_"


static func achievement_id(local_id: String) -> String:
    return ID_PREFIX + local_id if AchievementCatalog.has_achievement(local_id) else ""


## Only a durable local grant can complete an achievement in Game Center.
static func saved_percentages(save: Dictionary) -> Dictionary:
    if save.is_empty() or SaveMigration.is_from_newer_build(save):
        return {}
    var grants := LocalAchievements.new(_section(save, "achievements"))
    var statistics := AppAchievementCatalog.statistics(
        LocalProgress.new(save),
        LocalStreak.new(_section(save, "streak")),
        LocalCosmetics.new(_section(save, "cosmetics"))
    )
    var percentages := {}
    for entry in AppAchievementCatalog.evaluate(
        LearningProfile.from_dictionary(save), statistics, grants.granted
    ):
        var percent := 100 if entry["granted"] else mini(
            99, floori(100.0 * int(entry["progress"]) / int(entry["target"]))
        )
        if percent > 0:
            percentages[achievement_id(String(entry["id"]))] = percent
    return percentages


static func _section(save: Dictionary, key: String) -> Dictionary:
    var value: Variant = save.get(key)
    return value if value is Dictionary else {}
