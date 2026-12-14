@tool
## Data-Driven Upgrade/Passive (GDD Sektion 7). Tags für Synergien.
## Als Resource gespeichert; UpgradeManager liest Stats und wendet sie an.
class_name UpgradeData
extends Resource

enum Rarity { COMMON, UNCOMMON, RARE, EPIC, LEGENDARY, CURSED, UNIQUE }
enum Tag { FLESH, CHROME, NERVE, VOLT, GLITCH }

@export var upgrade_id: StringName = &""
@export var upgrade_name: String = ""
@export_multiline var description: String = ""
@export_multiline var flavor_text: String = ""
@export var icon: Texture2D
@export var rarity: Rarity = Rarity.COMMON
@export var primary_tag: Tag = Tag.FLESH
## Mehrfaches Stapeln desselben Upgrades möglich, bis max_stacks
@export var max_stacks: int = 5
@export var is_cursed: bool = false

@export_group("Stat Modifiers")
@export var bonus_max_hp: int = 0
@export var bonus_speed_percent: float = 0.0
@export var bonus_armor_percent: float = 0.0
@export var bonus_damage_percent: float = 0.0
@export var bonus_crit_chance: float = 0.0
@export var bonus_crit_damage_percent: float = 0.0
@export var bonus_attack_speed_percent: float = 0.0
@export var bonus_luck: float = 0.0
@export var bonus_xp_percent: float = 0.0
@export var bonus_magnet_percent: float = 0.0
@export var bonus_aoe_size_percent: float = 0.0

@export_group("Special Effects")
@export var effect_script: Script
