@tool
## Data-Driven Waffendefinition (GDD). Neue Waffe = neues .tres im Editor.
## Verwendet von CharacterController/Weapon-Logik. Keine Laufzeit-Instanzen nötig.
class_name WeaponData
extends Resource

enum AttackType { PROJECTILE, AOE, MINION, MELEE }

@export var weapon_id: StringName = &""
@export var weapon_name: String = ""
@export var flavor_text: String = ""
@export var icon: Texture2D
@export var damage: float = 10.0
@export var fire_rate: float = 1.0
@export var range_distance: float = 300.0
@export var projectile_speed: float = 400.0
@export var projectile_scene: PackedScene
@export var fire_sound: AudioStream
@export var weapon_type: WeaponType = WeaponType.RANGED
@export var status_effect: StatusEffectData
@export var status_chance: float = 0.0
@export var armor_pierce: float = 0.0
@export var attack_type: AttackType = AttackType.PROJECTILE

func attack_type_label() -> String:
	match attack_type:
		AttackType.PROJECTILE: return "Projektil"
		AttackType.AOE:        return "AOE"
		AttackType.MINION:     return "Minion"
		AttackType.MELEE:      return "Nahkampf"
	return "Projektil"

enum WeaponType {
	RANGED,
	RANGED_BURST,
	MELEE,
	MELEE_RANGE,
	AOE,
	UTILITY
}
