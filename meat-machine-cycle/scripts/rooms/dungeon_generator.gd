## Generiert deterministische Raum-Sequenzen pro Biom (GDD Sektion 11).
## RefCounted — keine Node-Abhängigkeit. Aufruf von main.gd bei _start_room und _on_biome_complete.
## Reihenfolge: Basis-Kombat → garantierte Specials platzieren → Adjazenz-Korrektur.
class_name DungeonGenerator
extends RefCounted

enum RoomType { COMBAT, ELITE, SHOP, EVENT, REST, BOSS, SECRET }

# GD-REV P3.3: Raumzahl/Secret-Chance/Spawn-Tuning liegen in DungeonConfig (einzige Quelle).


static func generate_biome(biome_index: int) -> Array[RoomType]:
	var cfg := DungeonConfig.get_config()
	var size := cfg.biome_1_size if biome_index == 0 else cfg.default_biome_size
	var rooms: Array[RoomType] = []
	rooms.resize(size)
	for i in range(size):
		rooms[i] = RoomType.COMBAT

	rooms[size - 1] = RoomType.BOSS

	# Shop: Räume 2 bis size-3 (nie direkt vor Boss)
	_place_guaranteed(rooms, RoomType.SHOP, range(2, size - 2))
	# Ruhe: mittleres Drittel
	_place_guaranteed(rooms, RoomType.REST, range(3, size - 2))
	# Event: Räume 1 bis size-2
	_place_guaranteed(rooms, RoomType.EVENT, range(1, size - 2))
	# Elite: nur in der zweiten Hälfte (Räume 4+), nie in Biom 1 für MVP
	if biome_index > 0:
		_place_guaranteed(rooms, RoomType.ELITE, range(4, size - 1))

	_validate_no_adjacent_specials(rooms)

	# SECRET: Chance aus DungeonConfig, einmal pro Biom. Nur mittlere Räume (nicht Start/Boss).
	if randf() < cfg.secret_chance:
		_place_guaranteed(rooms, RoomType.SECRET, range(2, size - 2))

	return rooms


static func _place_guaranteed(rooms: Array[RoomType], type: RoomType, valid_indices: Array) -> void:
	var candidates: Array[int] = []
	for i: int in valid_indices:
		if i >= 0 and i < rooms.size() and rooms[i] == RoomType.COMBAT:
			candidates.append(i)
	if candidates.is_empty():
		return
	var idx := candidates[randi() % candidates.size()]
	rooms[idx] = type


static func _validate_no_adjacent_specials(rooms: Array[RoomType]) -> void:
	for i in range(1, rooms.size() - 1):
		if rooms[i] != RoomType.COMBAT and rooms[i] != RoomType.BOSS:
			if rooms[i - 1] != RoomType.COMBAT and rooms[i - 1] != RoomType.BOSS:
				rooms[i] = RoomType.COMBAT


static func get_room_type_name(type: RoomType) -> String:
	match type:
		RoomType.COMBAT: return "Kampf"
		RoomType.ELITE: return "Elite"
		RoomType.SHOP: return "Shop"
		RoomType.EVENT: return "Event"
		RoomType.REST: return "Ruhe"
		RoomType.BOSS: return "Boss"
		RoomType.SECRET: return "Geheim"
		_: return "Unknown"


## Enemy-Spawn-Konfiguration pro Raum-Position (GDD Sektion 9)
static func get_enemy_config(room_index: int, biome_index: int) -> Dictionary:
	var cfg := DungeonConfig.get_config()
	var base_count := cfg.enemy_count_base + room_index * cfg.enemy_count_per_room
	base_count = clampi(base_count, cfg.enemy_count_min, cfg.enemy_count_max)

	var types: Array[String] = []
	match biome_index:
		4:  # FleshTek
			types.assign(["ft_umstrukturierung_klein", "ft_umstrukturierung_mittel"])
			if room_index >= 2:
				types.append("ft_debugger")
			if room_index >= 4:
				types.append("ft_umstrukturierung_gross")
				types.append("ft_biomasse_blob")
			if room_index >= 6:
				types.append("ft_projektmanager")
				types.append("ft_revisions_loop")
		5:  # recycling
			types.assign(["pl_ausgestossener"])
			if room_index >= 2:
				types.append("pl_schrottsammler")
			if room_index >= 4:
				types.append("pl_flickmacher")
		6:  # Der Server
			types.assign(["ds_datenpaket", "ds_korrumpiert"])
			if room_index >= 2:
				types.append("ds_integritaet")
			if room_index >= 5:
				types.append("ds_integritaet")
		_:  # Bürohoelle + Fallback
			types.assign(["cubicle_drone", "office_drone"])
			if room_index >= 2:
				types.append("spam_bot")
			if room_index >= 4:
				types.append("patch_tuesday")

	var room_scale := 1.0 + (room_index * cfg.room_hp_scale_per_room)
	var biome_hp_mult: Array = cfg.biome_hp_mult
	var hp_mult: float = biome_hp_mult[clampi(biome_index, 0, biome_hp_mult.size() - 1)] * room_scale

	return {
		"count": base_count,
		"types": types,
		"hp_mult": hp_mult,
	}
