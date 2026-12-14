class_name EliteScaling
extends RefCounted

const HP_MULT: float = 6.0
const DMG_MULT: float = 2.0
const VISUAL_SCALE: float = 1.6


static func scaled_max_hp(base_max_hp: float) -> float:
	return base_max_hp * HP_MULT


static func scaled_contact_damage(base_damage: float) -> float:
	return base_damage * DMG_MULT
