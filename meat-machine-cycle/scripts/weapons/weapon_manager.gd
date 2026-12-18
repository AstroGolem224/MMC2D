class_name WeaponManager
extends Node2D
## Hält Waffen des Spielers. Feuern wird vom Player Attack-State getriggert.
## GDD: Max 2 Waffen gleichzeitig. Zweite Waffe wird alle 5 Level angeboten (wenn < 2).
## Slot 0 = Startwaffe: der Spieler tauscht nur Slot 1 (MapQuestSpawner / WeaponSwapPanel).

const MAX_WEAPONS: int = 2

@export var character: CharacterBody2D
@export var locked: bool = false
var _weapons: Array[WeaponBase] = []
var _primary_weapon: WeaponBase


func _ready() -> void:
	if not character:
		character = get_parent() as CharacterBody2D
	for c: Node in get_children():
		if c is WeaponBase:
			_weapons.append(c)
			if not _primary_weapon:
				_primary_weapon = c
	_setup_weapons()


func _setup_weapons() -> void:
	var aim_callable := _get_aim_callable()
	for w in _weapons:
		w.setup(character, aim_callable)
		_hide_weapon_sprites(w)


func _hide_weapon_sprites(w: WeaponBase) -> void:
	for child in w.get_children():
		if child is Sprite2D:
			child.visible = false


# Callable statt direkter Aufruf – Waffen haben keine Referenz auf Character, nur auf Zielrichtung
func _get_aim_callable() -> Callable:
	if character and character.has_method("get_aim_direction"):
		return character.get_aim_direction
	return func() -> Vector2: return Vector2.RIGHT


# add_weapon() mit neuem aim_callable – wichtig falls character erst später gesetzt
func add_weapon(weapon: WeaponBase, ignore_limit: bool = false) -> bool:
	if weapon == null or not is_instance_valid(weapon):
		return false
	if locked:
		weapon.queue_free()
		return false
	if not ignore_limit and _weapons.size() >= MAX_WEAPONS:
		weapon.queue_free()
		return false
	add_child(weapon)
	weapon.setup(character, _get_aim_callable())
	_hide_weapon_sprites(weapon)
	_weapons.append(weapon)
	if not is_instance_valid(_primary_weapon):
		_primary_weapon = weapon
	if EventBus and weapon.weapon_data:
		EventBus.weapon_acquired.emit(weapon.weapon_data)
	return true


func get_weapon_count() -> int:
	return _weapons.size()


## Entfernt alle Waffen (für Debug-Override: Starter-Waffe ersetzen).
func clear_weapons() -> void:
	if locked:
		return
	for w: WeaponBase in _weapons:
		if is_instance_valid(w):
			if w.get_parent() == self:
				remove_child(w)
			w.queue_free()
	_weapons.clear()
	_primary_weapon = null


func _input(event: InputEvent) -> void:
	if locked:
		return
	if GameManager and (GameManager.is_paused or GameManager.has_blocking_modal() or GameManager.current_state == GameManager.GameState.DEAD):
		return
	if CoopManager and CoopManager.is_coop() and is_instance_valid(character):
		if character.has_method("_is_my_coop_player") and not character._is_my_coop_player():
			return
	# Manuelles Feuern bleibt als Fallback (z.B. für nicht-auto Waffen)
	if event.is_action_pressed(&"primary_fire") and is_instance_valid(_primary_weapon):
		if not _primary_weapon.auto_fire:
			_primary_weapon.try_fire()


## Alle Waffen auf Auto-Fire setzen (VS-Modus)
func set_all_auto_fire(enabled: bool) -> void:
	for w in _weapons:
		if is_instance_valid(w):
			w.auto_fire = enabled


## Alle Waffen auf Auto-Aim setzen
func set_all_auto_aim(enabled: bool) -> void:
	for w in _weapons:
		if is_instance_valid(w):
			w.auto_aim = enabled


func get_primary_weapon() -> WeaponBase:
	return _primary_weapon if is_instance_valid(_primary_weapon) else null


func fire_primary() -> void:
	if is_instance_valid(_primary_weapon):
		_primary_weapon.try_fire()


## Bug #11 (2026-05-28): zusätzlicher Fallback auf direkte `weapon_id` Property.
## Manche WeaponBase-Subklassen halten ihre ID auch direkt (nicht nur via
## weapon_data). Ohne diesen Fallback fehlte die Waffe im `owned`-Filter und
## konnte beim Level-Up nochmal angeboten werden.
func get_weapon_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for w in _weapons:
		if not is_instance_valid(w):
			continue
		if w.weapon_data:
			ids.append(w.weapon_data.weapon_id)
		elif "weapon_id" in w and w.weapon_id != &"":
			ids.append(w.weapon_id)
	return ids


## Detach synchronously so a replacement cannot fire beside the removed weapon.
func remove_weapon(index: int) -> void:
	if locked:
		return
	if index < 0 or index >= _weapons.size():
		return
	var weapon := _weapons[index]
	_weapons.remove_at(index)
	if weapon == _primary_weapon:
		_primary_weapon = _weapons[0] if not _weapons.is_empty() else null
	if is_instance_valid(weapon):
		if weapon.get_parent() == self:
			remove_child(weapon)
		weapon.queue_free()


## Carry-over and authoritative snapshots replace scene starters atomically.
## Repeated snapshots preserve live cooldowns when the slot list already matches.
func restore_weapon_ids(ids: Array) -> void:
	if locked:
		return
	var requested: Array[StringName] = []
	for id in ids:
		requested.append(StringName(str(id)))
	if requested == get_weapon_ids() and requested.size() == _weapons.size() and _weapons.size() <= MAX_WEAPONS:
		return
	var replacements: Array[WeaponBase] = []
	for id in requested:
		if replacements.size() >= MAX_WEAPONS:
			break
		if not String(id).is_valid_identifier():
			continue
		var path := "res://scenes/weapons/%s.tscn" % id
		if not ResourceLoader.exists(path, "PackedScene"):
			continue
		var scene := load(path) as PackedScene
		if scene == null:
			continue
		var instance := scene.instantiate()
		if not (instance is WeaponBase):
			instance.free()
			continue
		replacements.append(instance as WeaponBase)
	# Never disarm the player if a non-empty snapshot contained only unknown/invalid IDs.
	if not requested.is_empty() and replacements.is_empty():
		return
	while not _weapons.is_empty():
		remove_weapon(_weapons.size() - 1)
	for weapon in replacements:
		add_weapon(weapon)
