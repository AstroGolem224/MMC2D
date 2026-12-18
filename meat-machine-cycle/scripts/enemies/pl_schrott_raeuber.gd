## pl_schrott_raeuber.gd
## Looter. Sammelt XP-Gems ein. Beim Tod: Jackpot — scrap_gained-Burst +
## Yellow-Ring + Hit-Freeze. Singleton: max 1 aktiv pro Arena (Anti-Cheese).
##
## Death-Override: ruft EnemyBase._on_died NICHT auf (wuerde sonst _drop_scrap
## doppelt feuern). Stattdessen Standard-Pipeline (EventBus + VFX + Sound)
## manuell repliziert, plus Jackpot-Logik.

class_name PlSchrottRaeuber
extends EnemyBase

static var _active_count: int = 0

const JACKPOT_MULT: int = 3
const JACKPOT_FLOOR: int = 5
const RING_RADIUS: float = 80.0
const RING_COLOR := Color(1.0, 0.85, 0.2, 1.0)
const HIT_FREEZE_MS: int = 50

var stolen_scrap_value: int = 0
## Nur Instanzen, die den Counter inkrementiert haben, dekrementieren ihn wieder —
## sonst drückt jeder abgelehnte Spawn (queue_free in _ready) den Counter auf 0.
var _counted: bool = false


func _ready() -> void:
	if _active_count >= 1:
		queue_free()
		return
	_active_count += 1
	_counted = true
	super._ready()
	if sprite and sprite is Node2D:
		EnemyIdleAnim.start_bob(sprite as Node2D, 1.2, 1.0)


func _exit_tree() -> void:
	super._exit_tree()
	if _counted:
		_active_count = maxi(0, _active_count - 1)


func _on_died() -> void:
	if CoopManager.is_coop() and CoopManager.is_host():
		rpc("_rpc_die")
	if EventBus:
		var prev_ep := EventBus.active_event_player
		EventBus.active_event_player = EventBus.resolve_player_from_source(_last_hit_source)
		EventBus.enemy_killed.emit(self, global_position)
		if is_instance_valid(_last_hit_source) and _last_hit_source.is_in_group("ally"):
			EventBus.ally_enemy_killed.emit()
		EventBus.active_event_player = prev_ep
	if not CoopManager.is_coop() or CoopManager.is_host():
		var bonus := maxi(JACKPOT_FLOOR, stolen_scrap_value * JACKPOT_MULT)
		if EventBus:
			EventBus.scrap_gained.emit(bonus)
		## Standard-Drops ausser _drop_scrap (Jackpot ersetzt nur den Scrap-Teil) —
		## Reihenfolge wie enemy_base._on_died.
		_drop_xp_gems()
		_drop_meatcoins()
		if get_parent():
			var luck: float = 0.0
			var ctrl := target as CharacterController if is_instance_valid(target) and target is CharacterController else null
			if ctrl and ctrl.stats:
				luck = ctrl.stats.luck
			HealthPickup.try_drop(get_parent(), global_position, luck)
			MagnetPickup.try_drop(get_parent(), global_position)
	if ScreenShakeSystem:
		ScreenShakeSystem.hit_freeze(HIT_FREEZE_MS)
	_spawn_jackpot_ring()
	_spawn_death_vfx()
	_play_death_sound()
	queue_free()


func _spawn_jackpot_ring() -> void:
	if not is_inside_tree():
		return
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	var tree := get_tree()
	var scene_root := tree.current_scene if tree else null
	if not scene_root:
		return
	var vfx_a: float = SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	var rm: bool = SettingsManager != null and SettingsManager.get_reduced_motion()
	var ring := Node2D.new()
	scene_root.add_child(ring)
	ring.global_position = global_position
	var line := Line2D.new()
	line.default_color = Color(RING_COLOR.r, RING_COLOR.g, RING_COLOR.b, RING_COLOR.a * vfx_a)
	line.width = 4.0
	line.closed = true
	var points: PackedVector2Array = []
	var segments := 24
	for i in segments:
		var a := TAU * float(i) / float(segments)
		points.append(Vector2(cos(a), sin(a)) * RING_RADIUS)
	line.points = points
	ring.add_child(line)
	var tw := ring.create_tween()
	if rm:
		tw.tween_interval(0.35)
	else:
		tw.tween_property(ring, "scale", Vector2(1.6, 1.6), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(line, "modulate:a", 0.0, 0.35)
	tw.tween_callback(ring.queue_free)
