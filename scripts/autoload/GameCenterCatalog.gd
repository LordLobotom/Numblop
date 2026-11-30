class_name GameCenterCatalog
extends RefCounted

## Game Center identifiers are permanent once created in App Store Connect.
const ID_PREFIX := "numblop_"


static func achievement_id(local_id: String) -> String:
    return ID_PREFIX + local_id if AchievementCatalog.has_achievement(local_id) else ""
