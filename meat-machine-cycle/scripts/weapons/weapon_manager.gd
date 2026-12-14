class_name WeaponManager
extends Node2D
## Hält Waffen des Spielers. Feuern wird vom Player Attack-State getriggert.
## GDD: Max 2 Waffen gleichzeitig. Zweite Waffe wird alle 5 Level angeboten (wenn < 2).

const MAX_WEAPONS: int = 2

@export var character: CharacterBody2D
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
	if not ignore_limit and _weapons.size() >= MAX_WEAPONS:
		weapon.queue_free()
		return false
	add_child(weapon)
	weapon.setup(character, _get_aim_callable())
	_hide_weapon_sprites(weapon)
	_weapons.append(weapon)
	if not _primary_weapon:
		_primary_weapon = weapon
	if EventBus and weapon.weapon_data:
		EventBus.weapon_acquired.emit(weapon.weapon_data)
	return true


func get_weapon_count() -> int:
	return _weapons.size()


## Entfernt alle Waffen (für Debug-Override: Starter-Waffe ersetzen).
func clear_weapons() -> void:
	for w: WeaponBase in _weapons:
		w.queue_free()
	_weapons.clear()
	_primary_weapon = null


func _input(event: InputEvent) -> void:
	# Manuelles Feuern bleibt als Fallback (z.B. für nicht-auto Waffen)
	if event.is_action_pressed(&"primary_fire") and _primary_weapon:
		if not _primary_weapon.auto_fire:
			_primary_weapon.try_fire()


## Alle Waffen auf Auto-Fire setzen (VS-Modus)
func set_all_auto_fire(enabled: bool) -> void:
	for w in _weapons:
		w.auto_fire = enabled


## Alle Waffen auf Auto-Aim setzen
func set_all_auto_aim(enabled: bool) -> void:
	for w in _weapons:
		w.auto_aim = enabled


func fire_primary() -> void:
	if _primary_weapon:
		_primary_weapon.try_fire()


## Bug #11 (2026-05-28): zusätzlicher Fallback auf direkte `weapon_id` Property.
## Manche WeaponBase-Subklassen halten ihre ID auch direkt (nicht nur via
## weapon_data). Ohne diesen Fallback fehlte die Waffe im `owned`-Filter und
## konnte beim Level-Up nochmal angeboten werden.
func get_weapon_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for w in _weapons:
		if w == null:
			continue
		if w.weapon_data:
			ids.append(w.weapon_data.weapon_id)
		elif "weapon_id" in w and w.weapon_id != &"":
			ids.append(w.weapon_id)
	return ids
