## ceo_mech_test.gd — Dev-Testszene fuer den CEO-Mech-Boss.
## Hotkeys:
##   F1  → Boss respawnen
##   F2  → Boss auf 50% HP (Phase 2)
##   F3  → Boss auf 20% HP (Phase 3)
##   F4  → Boss instant kill
##   F5  → Player vollheilen
##   F6  → Boss zum Player teleportieren
extends Node2D

const _BOSS_SCENE := preload("res://scenes/enemies/01_office/ceo_mech.tscn")

@onready var _player: Node2D = $Player
@onready var _spawn_marker: Marker2D = $BossSpawn
@onready var _hud_label: Label = $UI/InfoPanel/InfoLabel
@onready var _stats_label: Label = $UI/StatsPanel/StatsLabel

var _boss: Node = null


func _ready() -> void:
	_spawn_boss()
	_hud_label.text = (
		"CEO-MECH TESTSZENE\n"
		+ "[F1] Respawn   [F2] Phase 2   [F3] Phase 3\n"
		+ "[F4] Kill   [F5] Heal Player   [F6] Boss → Player"
	)


func _process(_delta: float) -> void:
	_update_stats()


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match (event as InputEventKey).keycode:
		KEY_F1: _spawn_boss()
		KEY_F2: _set_boss_hp_fraction(0.49)
		KEY_F3: _set_boss_hp_fraction(0.19)
		KEY_F4: _set_boss_hp_fraction(0.0)
		KEY_F5: _heal_player()
		KEY_F6: _teleport_boss_to_player()


func _spawn_boss() -> void:
	if is_instance_valid(_boss):
		_boss.queue_free()
	_boss = _BOSS_SCENE.instantiate()
	add_child(_boss)
	(_boss as Node2D).global_position = _spawn_marker.global_position


func _set_boss_hp_fraction(frac: float) -> void:
	if not is_instance_valid(_boss):
		return
	var hc := _boss.get_node_or_null("HealthComponent")
	if hc and hc.has_method("set_hp_from_fraction"):
		hc.set_hp_from_fraction(frac)


func _heal_player() -> void:
	if not is_instance_valid(_player):
		return
	var hc := _player.get_node_or_null("HealthComponent")
	if hc:
		hc.current_hp = hc.max_hp
		hc.health_changed.emit(0.0, hc.current_hp, hc.max_hp)


func _teleport_boss_to_player() -> void:
	if not is_instance_valid(_boss) or not is_instance_valid(_player):
		return
	(_boss as Node2D).global_position = (_player as Node2D).global_position + Vector2(0, -180)


func _update_stats() -> void:
	if not is_instance_valid(_boss):
		_stats_label.text = "Boss: -"
		return
	var phase: int = _boss.get("current_phase") if "current_phase" in _boss else 0
	var hc := _boss.get_node_or_null("HealthComponent")
	var hp_txt := "?"
	if hc:
		hp_txt = "%d / %d" % [int(hc.current_hp), int(hc.max_hp)]
	_stats_label.text = "Phase: %d\nHP: %s" % [phase, hp_txt]
