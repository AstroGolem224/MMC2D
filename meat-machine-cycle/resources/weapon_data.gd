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
	var key := "WPN_TYPE_PROJECTILE"
	var fallback := "Projektil"
	match attack_type:
		AttackType.PROJECTILE:
			key = "WPN_TYPE_PROJECTILE"
			fallback = "Projektil"
		AttackType.AOE:
			key = "WPN_TYPE_AOE"
			fallback = "AOE"
		AttackType.MINION:
			key = "WPN_TYPE_MINION"
			fallback = "Minion"
		AttackType.MELEE:
			key = "WPN_TYPE_MELEE"
			fallback = "Nahkampf"
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		var loc := (loop as SceneTree).root.get_node_or_null("Loc")
		if loc != null and loc.has_method("t"):
			var translated := String(loc.call("t", key))
			if translated != key:
				return translated
	return fallback

enum WeaponType {
	RANGED,
	RANGED_BURST,
	MELEE,
	MELEE_RANGE,
	AOE,
	UTILITY
}
