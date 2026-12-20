## XP-Gem Pickup — dropped by enemies, collected by player on contact or magnet pull.
## Fliegt zum Player wenn in Magnet-Radius, sonst liegt es auf dem Boden.
## Gibt XP über EventBus.xp_gem_collected.
## Visual: Einzel-PNG-Texturen pro Tier (xp_chip_a–d).
##
## Pooling: Statt queue_free() werden Gems nach dem Einsammeln in einen statischen Pool
## gelegt und bei nächstem Spawn reaktiviert. Reduziert Allocation/GC-Druck drastisch
## bei späten Room-Spawns mit 100+ Gems (siehe acquire() / release_to_pool()).

class_name XPGem
extends Area2D

enum GemSize { SMALL, MEDIUM, LARGE, HUGE }

@export var gem_size: GemSize = GemSize.SMALL

## XP-Werte pro Größe
const XP_VALUES: Dictionary = {
	GemSize.SMALL:  2,
	GemSize.MEDIUM: 4,
	GemSize.LARGE:  13,
	GemSize.HUGE:   19,
}

## Einzel-Textur pro Tier (4 AtlasTexture-Regionen auf 1 geteiltem GPU-Atlas -> 1 Draw-Call fuer alle Gems)
const GEM_TEX: Dictionary = {
	GemSize.SMALL:  preload("res://assets/pickups/xp_chip/xp_chip_a_atlas.tres"),
	GemSize.MEDIUM: preload("res://assets/pickups/xp_chip/xp_chip_b_atlas.tres"),
	GemSize.LARGE:  preload("res://assets/pickups/xp_chip/xp_chip_c_atlas.tres"),
	GemSize.HUGE:   preload("res://assets/pickups/xp_chip/xp_chip_d_atlas.tres"),
}

## Render-Größe in Pixel (scale = target / texture.get_width())
const GEM_SIZES: Dictionary = {
	GemSize.SMALL:  18.0,
	GemSize.MEDIUM: 24.0,
	GemSize.LARGE:  34.0,
	GemSize.HUGE:   44.0,
}

const MAGNET_SPEED: float = 400.0
const COLLECT_DISTANCE: float = 20.0
const DROP_SPREAD: float = 30.0
const GROUND_Z_INDEX: int = -4090  # Direkt ueber PixelShadow (-4091), unter Actors -> 100+ Gems in 1 Batch

const _PULSE_MAT := preload("res://shaders/xp_gem_pulse.tres")

## Pool-Limits: hält maximal 200 freie Gems cross-scene. Über Limit hinaus werden Gems
## normal freigegeben, damit idle-leaks nicht für hunderte Nodes sorgen.
const _POOL_MAX_SIZE: int = 200

const _MAX_ACTIVE: int = 80
const _MERGE_DIST_SQ: float = 48.0 * 48.0
const _MERGE_CROWD_THRESHOLD: int = 40
const _MERGE_CROWD_DIST_SQ: float = 128.0 * 128.0

## Statischer Pool — klassenweit, überlebt Szenenwechsel (Nodes sitzen ohne Parent im Pool).
static var _pool: Array = []
static var _active: Array[XPGem] = []

var _xp_value: int = 1
var _being_magnetized: bool = false
var _being_collected: bool = false
var _target: Node2D = null
## Initialized once; _build_visuals/_build_collision laufen beim ersten Einsatz.
var _visuals_built: bool = false
## Body-Signal einmal verbunden — wird beim Pool-Reuse nicht erneut connected.
var _signal_connected: bool = false
## R3: true solange das Gem (parentlos) im statischen Pool liegt — verhindert Doppel-Einreihung.
var _pooled: bool = false
var _pending_pos: Vector2 = Vector2.ZERO
var _queued_attach: bool = false
var _sprite: Sprite2D = null
var _collision_shape: CollisionShape2D = null
var _spawn_tween: Tween = null
var _glow_tween: Tween = null
var _collect_tween: Tween = null
var _anim_mode: int = 0   # 0=idle, 1=spawn pop (0.2s), 2=collect shrink (0.1s)
var _anim_t: float = 0.0


## ─── Pool-API ─────────────────────────────────────────────────────────────

## Spawns a gem or merges its exact XP value into a nearby idle uncollected gem (upgrades visual tier).
## Returns the newly acquired gem if caller needs to attach it, or null if merged into an existing gem.
static func spawn_or_merge(spawn_pos: Vector2, size: GemSize, scene: PackedScene) -> XPGem:
	var add_xp: int = int(XP_VALUES.get(size, 1))
	var merge_d2: float = _MERGE_CROWD_DIST_SQ if _active.size() >= _MERGE_CROWD_THRESHOLD else _MERGE_DIST_SQ
	var at_cap: bool = _active.size() >= _MAX_ACTIVE
	var nearest_gem: XPGem = null
	var nearest_d2: float = INF
	var i := _active.size() - 1
	while i >= 0:
		var g: XPGem = _active[i]
		if not is_instance_valid(g) or g.is_queued_for_deletion() or (not g._queued_attach and not g.is_inside_tree()):
			_active.remove_at(i)
			i -= 1
			continue
		if not g._being_magnetized and not g._being_collected and not g._pooled:
			var gpos := g._pending_pos if g._queued_attach else g.global_position
			var d2 := gpos.distance_squared_to(spawn_pos)
			if d2 <= merge_d2:
				g._add_xp_value(add_xp)
				return null
			if at_cap and d2 < nearest_d2:
				nearest_d2 = d2
				nearest_gem = g
		i -= 1
	if at_cap and nearest_gem != null:
		nearest_gem._add_xp_value(add_xp)
		return null
	var gem := acquire(size, scene)
	if gem != null:
		gem.global_position = spawn_pos
		gem._pending_pos = spawn_pos
		gem._queued_attach = true
		_active.append(gem)
	return gem


func _add_xp_value(amount: int) -> void:
	_xp_value += amount
	var target_size: GemSize = gem_size
	if _xp_value >= int(XP_VALUES[GemSize.HUGE]):
		target_size = GemSize.HUGE
	elif _xp_value >= int(XP_VALUES[GemSize.LARGE]):
		target_size = GemSize.LARGE
	elif _xp_value >= int(XP_VALUES[GemSize.MEDIUM]):
		target_size = GemSize.MEDIUM
	if target_size != gem_size:
		gem_size = target_size
		if _sprite:
			var tex: Texture2D = GEM_TEX.get(gem_size, GEM_TEX[GemSize.SMALL])
			_sprite.texture = tex
			_sprite.scale = _scale_for(gem_size, tex)
		if _collision_shape and _collision_shape.shape is CircleShape2D:
			(_collision_shape.shape as CircleShape2D).radius = GEM_SIZES.get(gem_size, 18.0) * 0.6 + 6.0


## Öffentlicher Spawn-Pfad: liefert ein frisches oder recyceltes Gem.
## Caller muss den Node selber in den Tree hängen und global_position setzen.
static func acquire(size: GemSize, scene: PackedScene) -> XPGem:
	var gem: XPGem = null
	while gem == null and not _pool.is_empty():
		var candidate: Variant = _pool.pop_back()
		if is_instance_valid(candidate) and candidate is XPGem:
			gem = candidate as XPGem
	if gem == null:
		gem = scene.instantiate() as XPGem
	gem._reset_for_reuse(size)
	return gem


## Rückgabe-Pfad: nach dem Einsammeln wird das Gem hier geparkt statt queue_free.
func release_to_pool() -> void:
	## R3: Doppel-Release verhindern — ein bereits geparktes (parentloses) Gem darf NICHT
	## erneut in den Pool, sonst entsteht ein Duplikat, das nach späterem free() als freed
	## instance im Pool liegt und acquire() crasht.
	if _pooled:
		return
	_queued_attach = false
	_active.erase(self)
	## Tweens killen, Aktiv-Flags zurücksetzen.
	_kill_tweens()
	_being_magnetized = false
	_being_collected = false
	_target = null
	_anim_mode = 0
	_anim_t = 0.0
	monitoring = false
	monitorable = false
	set_process(false)
	set_physics_process(false)
	visible = false
	if get_parent():
		get_parent().remove_child(self)
	if _pool.size() < _POOL_MAX_SIZE:
		_pool.append(self)
		_pooled = true
	else:
		## Pool voll — normal freigeben (verhindert dauerhaft wachsenden Pool bei Edge-Cases).
		queue_free()


## Run-Reset/Quit-Sicherheit (STAB-103): geparkte Gems sind parentlos und werden bei
## Quit/Reset NICHT zuverlässig vom Tree mitgefreet → Orphans/Leak über Run-Grenzen.
## Daher explizit alle geparkten Nodes freigeben und Pool leeren. free() (sofort) ist hier
## korrekt, da die Nodes parentlos sind und nicht im Tree hängen.
## Aufgerufen aus RunManager (persistentes Autoload) bei end_run/force_reset_run/_exit_tree —
## kein instanzgebundenes Signal, das beim Parken/Freigeben des Nodes mit-stirbt.
static func clear_pool() -> void:
	_active.clear()
	## R3: Pool ZUERST leeren, dann aus Snapshot freigeben. free() löst NOTIFICATION_PREDELETE
	## → _notification ruft _pool.erase(self) — würde sonst mitten in dieser Iteration laufen
	## und Einträge überspringen.
	var snapshot: Array = _pool.duplicate()
	_pool.clear()
	for candidate: Variant in snapshot:
		if is_instance_valid(candidate) and candidate is Node:
			(candidate as Node).free()


func _reset_for_reuse(size: GemSize) -> void:
	gem_size = size
	_pooled = false  ## R3: verlässt den Pool → wieder doppel-release-fähig nach dem nächsten Einsammeln
	_queued_attach = false
	_xp_value = XP_VALUES.get(size, 1)
	_being_magnetized = false
	_being_collected = false
	_target = null
	_anim_mode = 0
	_anim_t = 0.0
	## Textur + Collision-Größe an size anpassen (kann zwischen Reuses variieren).
	if _sprite:
		var tex: Texture2D = GEM_TEX.get(size, GEM_TEX[GemSize.SMALL])
		_sprite.texture = tex
		_sprite.scale = _scale_for(size, tex)
		_sprite.modulate = Color.WHITE
	if _collision_shape and _collision_shape.shape is CircleShape2D:
		(_collision_shape.shape as CircleShape2D).radius = GEM_SIZES.get(size, 18.0) * 0.6 + 6.0
	monitoring = true
	monitorable = true
	## LOAD-404: Idle-Gem braucht KEIN _process/_physics_process — die Magnet-Bewegung läuft
	## erst nach start_magnetize(). Pickup-by-contact läuft über body_entered (monitoring),
	## nicht über _physics_process. Physics wird in start_magnetize() reaktiviert.
	set_process(false)
	set_physics_process(false)
	visible = true
	scale = Vector2.ONE


## ─── Lifecycle ────────────────────────────────────────────────────────────

func _ready() -> void:
	_queued_attach = false
	collision_layer = 1 << 7  # Layer 8: Pickup layer (shared with all pickups for magnet detection)
	collision_mask = 2  # Player layer
	add_to_group("xp_gem")
	add_to_group("pickup")
	## Fester Ground-Layer direkt ueber PixelShadow (-4091) und unter allen Actors:
	## Chips liegen sauber am Boden UND alle 100+ Gems batchen in 1 GPU-Draw-Call.
	z_as_relative = false
	z_index = GROUND_Z_INDEX
	if _xp_value <= 1:
		_xp_value = XP_VALUES.get(gem_size, 1)
	if not _visuals_built:
		_create_visual()
		_create_collision()
		_visuals_built = true
	if not _signal_connected:
		body_entered.connect(_on_body_entered)
		_signal_connected = true
	if not _active.has(self):
		_active.append(self)
	## LOAD-404: Frisches Gem startet idle — _physics_process erst bei start_magnetize().
	set_process(false)
	set_physics_process(false)
	## First-spawn: spread + effects (enter_tree skippt das beim ersten Mal weil _visuals_built false).
	_apply_spawn_spread()
	_start_spawn_effects()


## Pool-Reuse-Path: _ready rennt nur einmal pro Node-Lifetime. Bei Reuse feuert _enter_tree
## erneut — hier Entry-Effekte triggern, damit recycelte Gems identisch zu frischen aussehen.
func _enter_tree() -> void:
	_queued_attach = false
	if _visuals_built and _signal_connected:
		if not _active.has(self):
			_active.append(self)
		_apply_spawn_spread()
		_start_spawn_effects()


func _exit_tree() -> void:
	_active.erase(self)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_active.erase(self)
		## R3 Root-Cause-Fix: Wird ein Gem freigegeben (Szenen-Teardown / queue_free / clear_pool),
		## MÜSSEN alle Referenzen aus dem statischen Pool raus. Sonst poppt acquire() später eine
		## freed instance → "Trying to assign invalid previously freed instance" bzw. acquire liefert
		## null und _spawn_gems schreibt global_position auf Nil.
		while _pool.has(self):
			_pool.erase(self)


func _apply_spawn_spread() -> void:
	position += Vector2(randf_range(-DROP_SPREAD, DROP_SPREAD), randf_range(-DROP_SPREAD, DROP_SPREAD))


func _start_spawn_effects() -> void:
	_kill_tween(_spawn_tween)
	scale = Vector2(0.5, 0.5)
	_anim_mode = 1
	_anim_t = 0.0
	set_process(true)


func _process(delta: float) -> void:
	if _anim_mode == 1:
		_anim_t += delta
		var u := minf(_anim_t / 0.2, 1.0)
		var um := u - 1.0
		var eased := 1.0 + 2.70158 * um * um * um + 1.70158 * um * um
		var sc := 0.5 + 0.5 * eased
		scale = Vector2(sc, sc)
		if u >= 1.0:
			scale = Vector2.ONE
			_anim_mode = 0
			set_process(false)
	elif _anim_mode == 2:
		_anim_t += delta
		var u := minf(_anim_t / 0.1, 1.0)
		var sc := lerpf(1.0, 0.1, u)
		scale = Vector2(sc, sc)
		if u >= 1.0:
			_anim_mode = 0
			set_process(false)
			release_to_pool()
	else:
		set_process(false)


func _start_glow_loop() -> void:
	## Glow-Puls laeuft jetzt ueber das geteilte GPU-ShaderMaterial (_PULSE_MAT) — 0 CPU-Tweens.
	pass


## Berechnet den einheitlichen Scale-Vektor für ein Gem (target_px / tex.width).
func _scale_for(size: GemSize, tex: Texture2D) -> Vector2:
	var target_size: float = GEM_SIZES.get(size, 18.0)
	var tex_w: float = float(tex.get_width()) if tex else 100.0
	var sc := target_size / tex_w
	return Vector2(sc, sc)


## Visual: Atlas-Region pro Tier auf gemeinsamem 4-Chip-GPU-Atlas
func _create_visual() -> void:
	var tex: Texture2D = GEM_TEX.get(gem_size, GEM_TEX[GemSize.SMALL])

	_sprite = Sprite2D.new()
	_sprite.texture = tex
	_sprite.scale = _scale_for(gem_size, tex)
	_sprite.material = _PULSE_MAT
	add_child(_sprite)


func _create_collision() -> void:
	var shape := CircleShape2D.new()
	shape.radius = GEM_SIZES.get(gem_size, 18.0) * 0.6 + 6.0
	_collision_shape = CollisionShape2D.new()
	_collision_shape.shape = shape
	add_child(_collision_shape)


func _is_live_player(node: Node) -> bool:
	if not is_instance_valid(node) or not node.is_in_group("player"):
		return false
	var hc: Variant = node.get("health_component")
	if is_instance_valid(hc) and bool(hc.get("is_dead")):
		return false
	return true


func _physics_process(delta: float) -> void:
	if _being_collected or not _being_magnetized:
		set_physics_process(false)
		return
	if not _is_live_player(_target):
		_target = null
		_being_magnetized = false
		set_physics_process(false)
		return
	var diff := _target.global_position - global_position
	if not is_finite(diff.x) or not is_finite(diff.y):
		return
	var dist := diff.length()
	if dist <= COLLECT_DISTANCE:
		_collect(_target)
		return
	var speed := MAGNET_SPEED * (1.0 + (100.0 / maxf(dist, 10.0)))
	var step := minf(dist, maxf(0.0, speed * delta))
	global_position += (diff / dist) * step
	if dist - step <= COLLECT_DISTANCE:
		_collect(_target)


## Vom Player-Magnet-System aufgerufen
func start_magnetize(player: Node2D) -> void:
	if _being_collected or not _is_live_player(player):
		return
	if CoopManager and not CoopManager.should_simulate():
		return
	if _being_magnetized and _is_live_player(_target):
		return
	_being_magnetized = true
	_target = player
	## LOAD-404: Bewegung beginnt jetzt — _physics_process reaktivieren (idle→active).
	set_physics_process(true)


func _on_body_entered(body: Node2D) -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	if _is_live_player(body):
		_collect(body)


func _collect(collector: Node = null) -> void:
	if _being_collected:
		return
	if CoopManager and not CoopManager.should_simulate():
		return
	_being_collected = true
	set_physics_process(false)
	## M4: Im Koop dem EINSAMMELNDEN Spieler direkt gutschreiben (per-Spieler-XP). Im SP
	## (und falls kein Collector bekannt) globaler EventBus wie bisher — byte-identisch.
	var player := collector if collector != null else _target
	if CoopManager.is_coop() and player != null and player.has_method("gain_xp"):
		player.gain_xp(_xp_value)
	else:
		if EventBus:
			EventBus.xp_gem_collected.emit(_xp_value)
	set_deferred("monitoring", false)
	_kill_tween(_collect_tween)
	_anim_mode = 2
	_anim_t = 0.0
	set_process(true)


## ─── Tween-Helfer ────────────────────────────────────────────────────────

func _kill_tween(tw: Tween) -> void:
	if tw and tw.is_valid():
		tw.kill()


func _kill_tweens() -> void:
	_kill_tween(_spawn_tween)
	_kill_tween(_glow_tween)
	_kill_tween(_collect_tween)
	_spawn_tween = null
	_glow_tween = null
	_collect_tween = null
