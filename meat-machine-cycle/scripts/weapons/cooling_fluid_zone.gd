## cooling_fluid_zone.gd
## Kühlfluid-Slow-Zone des Kühlaggregat-Bosses (KUEHLSYSTEM-Rack). Verlangsamt den
## Spieler solange er drinsteht um 35% (move_speed_multiplier 0.65). frozenground-
## Textur auf Tile-Ebene (z=-4095, 30% transparent). Hält DURATION s, dann Fade + free.
## Selbst-enthaltend: per CoolingFluidZone.new() instanziierbar (keine .tscn nötig).
class_name CoolingFluidZone
extends Area2D

const DURATION: float = 6.0
const SLOW_FACTOR: float = 0.65
const RADIUS: float = 200.0
const _TEX := preload("res://assets/weapons/frozenground.png")

var _slowed_players: Array = []
var _timer: float = DURATION
## M5-Politur: true für die Koop-Client-Replik — rein visuell, keine Kollision/kein Slow
## (Slow läuft host-autoritativ über die echte Zone). SP/Host: false → unverändertes Verhalten.
var visual_only: bool = false


func _ready() -> void:
	z_as_relative = false
	z_index = -4095          # direkt über Floor-Tiles, unter Entities/Bossen
	collision_layer = 0
	collision_mask = 0 if visual_only else 2  # Player-Body-Layer (wie andere Hazard-Zonen)
	var shape := CircleShape2D.new()
	shape.radius = RADIUS
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	var spr := Sprite2D.new()
	spr.texture = _TEX
	var vfx_scale := maxf(0.25, SettingsManager.get_vfx_alpha()) if SettingsManager else 1.0
	spr.modulate.a = 0.7 * vfx_scale     # 30% transparent, skaliert mit VFX-Deckkraft (Floor 0.25)
	spr.scale = Vector2.ONE * (RADIUS * 2.0 / float(_TEX.get_width()))
	add_child(spr)
	if not visual_only:
		body_entered.connect(_on_body_entered)
		body_exited.connect(_on_body_exited)
	_start_fade_out()


func _exit_tree() -> void:
	_release_all_players()


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_release_all_players()
		queue_free()


func _on_body_entered(body: Node) -> void:
	if visual_only or not CoopManager.should_simulate():
		return
	if is_instance_valid(body) and body.is_in_group("player") and EnemyBase.is_live_player(body) and not _slowed_players.has(body):
		var st: CharacterStats = body.get("stats") as CharacterStats
		if st:
			_slowed_players.append(body)
			# SWARM-BUG-52: multiplikativ statt Absolut-Snapshot — überlappende
			# Zonen und Stat-Änderungen während des Aufenthalts bleiben konsistent.
			st.move_speed *= SLOW_FACTOR


func _on_body_exited(body: Node) -> void:
	_release_player(body)


func _release_player(body_raw: Variant) -> void:
	if not _slowed_players.has(body_raw):
		return
	_slowed_players.erase(body_raw)
	if not is_instance_valid(body_raw):
		return
	var st: CharacterStats = body_raw.get("stats") as CharacterStats
	if st:
		# SWARM-BUG-52: genau den eigenen Faktor zurückrechnen statt Absolutwert.
		st.move_speed /= SLOW_FACTOR


func _release_all_players() -> void:
	for p_raw: Variant in _slowed_players.duplicate():
		_release_player(p_raw)
	_slowed_players.clear()


func _start_fade_out() -> void:
	var tween := create_tween()
	tween.tween_interval(DURATION * 0.7)
	tween.tween_property(self, "modulate:a", 0.0, DURATION * 0.3)
