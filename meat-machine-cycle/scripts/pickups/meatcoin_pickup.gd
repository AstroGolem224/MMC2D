## MeatcoinPickup — gedroppte Münze (Boss-Piñata oder Elite-Drop).
## Magnetisierbar via MagnetArea (start_magnetize), einsammelbar per Body-Kontakt.
## Bucht face-value direkt über MetaProgression.add_dropped_meat_coins(1).
##
## Pooling (R5-ALLOC-04): Statt queue_free() werden Coins nach dem Einsammeln in einen
## statischen Pool gelegt und bei nächstem Spawn reaktiviert — analog zu XPGem.acquire()/
## release_to_pool(). Menge ist klein (max 5 Coins pro Boss-Pinata), daher reicht ein
## kleiner Pool-Cap.

class_name MeatcoinPickup
extends Area2D

const MAGNET_SPEED: float = 400.0
const COLLECT_DISTANCE: float = 20.0
const COIN_VALUE: int = 1
const RENDER_PX: float = 34.0

const _COIN_TEX := preload("res://assets/pickups/coin/coin_01.png")

## Pool-Limit: max 5 Coins/Boss-Pinata — kleiner Pool reicht völlig aus.
const _POOL_MAX_SIZE: int = 16

## Statischer Pool — klassenweit, überlebt Szenenwechsel (Nodes sitzen ohne Parent im Pool).
static var _pool: Array = []

var _being_magnetized: bool = false
var _being_collected: bool = false
var _target: Node2D = null
var _sprite: Sprite2D = null
var _collision_shape: CollisionShape2D = null
var _collect_tween: Tween = null
var _burst_tween: Tween = null
## Einmalig gebaute Visuals/Collision + Signal-Connect — beim Pool-Reuse nicht erneut nötig.
var _built: bool = false
var _signal_connected: bool = false
## true solange die Münze (parentlos) im statischen Pool liegt — verhindert Doppel-Einreihung.
var _pooled: bool = false


## ─── Pool-API ─────────────────────────────────────────────────────────────

## Öffentlicher Spawn-Pfad: liefert eine frische oder recycelte Münze.
## Caller muss den Node selber in den Tree hängen und global_position setzen.
static func acquire(scene: PackedScene) -> MeatcoinPickup:
	var coin: MeatcoinPickup = null
	while coin == null and not _pool.is_empty():
		var candidate: Variant = _pool.pop_back()
		if is_instance_valid(candidate) and (candidate is MeatcoinPickup):
			coin = candidate as MeatcoinPickup
	if coin == null:
		coin = scene.instantiate() as MeatcoinPickup
	coin._reset_for_reuse()
	return coin


## Rückgabe-Pfad: nach dem Einsammeln wird die Münze hier geparkt statt queue_free.
func release_to_pool() -> void:
	## Doppel-Release verhindern — eine bereits geparkte (parentlose) Münze darf NICHT
	## erneut in den Pool, sonst entsteht ein Duplikat, das nach späterem free() als freed
	## instance im Pool liegt und acquire() crasht.
	if _pooled:
		return
	_kill_tween(_collect_tween)
	_kill_tween(_burst_tween)
	_being_magnetized = false
	_being_collected = false
	_target = null
	monitoring = false
	monitorable = false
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


## Run-Reset/Quit-Sicherheit (analog XPGem/STAB-103): geparkte Coins sind parentlos und
## werden bei Quit/Reset NICHT zuverlässig vom Tree mitgefreet → Orphans/Leak über Run-Grenzen.
## Aufgerufen aus RunManager (persistentes Autoload) bei end_run/force_reset_run/_exit_tree.
static func clear_pool() -> void:
	## Pool ZUERST leeren, dann aus Snapshot freigeben. free() löst NOTIFICATION_PREDELETE
	## → _notification ruft _pool.erase(self) — würde sonst mitten in dieser Iteration laufen.
	var snapshot: Array = _pool.duplicate()
	_pool.clear()
	for candidate: Variant in snapshot:
		if is_instance_valid(candidate) and (candidate is Node):
			(candidate as Node).free()


func _reset_for_reuse() -> void:
	_pooled = false
	_being_magnetized = false
	_being_collected = false
	_target = null
	monitoring = true
	monitorable = true
	set_physics_process(false)
	visible = true
	scale = Vector2.ONE
	if _sprite:
		_sprite.modulate = Color.WHITE


## ─── Lifecycle ────────────────────────────────────────────────────────────

func _ready() -> void:
	collision_layer = 1 << 7  # Layer 8: Pickup layer (geteilt mit allen Pickups)
	collision_mask = 2        # Player layer
	add_to_group("pickup")
	add_to_group("meatcoin")
	z_as_relative = false
	set_notify_transform(true)
	if not _built:
		_create_visual()
		_create_collision()
		_built = true
	if not _signal_connected:
		body_entered.connect(_on_body_entered)
		_signal_connected = true
	set_physics_process(false)


## Y-Sort: z_index folgt global_position.y — identisch zu xp_gem und enemy_base.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		if is_finite(global_position.y):
			var new_z := clampi(int(global_position.y * 0.25), -4095, 4096)
			if new_z != z_index:
				z_index = new_z
	elif what == NOTIFICATION_PREDELETE:
		## Analog XPGem R3 Root-Cause-Fix: alle Referenzen aus dem statischen Pool raus,
		## sonst poppt acquire() später eine freed instance.
		while _pool.has(self):
			_pool.erase(self)


## ─── Piñata-Burst (Boss-Drop) ─────────────────────────────────────────────

## Setzt Position auf from_pos und schleudert die Münze in eine zufällige Richtung.
## Danach liegt die Münze still und wartet auf Magnet oder Body-Kontakt.
func burst(from_pos: Vector2) -> void:
	global_position = from_pos
	var angle := randf_range(0.0, TAU)
	var dist := randf_range(40.0, 90.0)
	var offset := Vector2(cos(angle), sin(angle)) * dist
	_kill_tween(_burst_tween)
	_burst_tween = create_tween()
	_burst_tween.tween_property(self, "global_position", offset, 0.35).as_relative()\
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


## ─── Magnet & Bewegung ────────────────────────────────────────────────────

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
		_collect()
		return
	var speed := MAGNET_SPEED * (1.0 + (100.0 / maxf(dist, 10.0)))
	var step := minf(dist, maxf(0.0, speed * delta))
	global_position += (diff / dist) * step
	if dist - step <= COLLECT_DISTANCE:
		_collect()


## Vom Player-Magnet-System aufgerufen (MagnetArea.area_entered).
func start_magnetize(player: Node2D) -> void:
	if _being_collected or not _is_live_player(player):
		return
	if CoopManager and not CoopManager.should_simulate():
		return
	if _being_magnetized and _is_live_player(_target):
		return
	_kill_tween(_burst_tween)
	_being_magnetized = true
	_target = player
	set_physics_process(true)


## ─── Collect ──────────────────────────────────────────────────────────────

func _on_body_entered(body: Node2D) -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	if _is_live_player(body):
		_collect()


func _collect() -> void:
	if _being_collected:
		return
	if CoopManager and not CoopManager.should_simulate():
		return
	_being_collected = true
	set_physics_process(false)
	## Burst-Tween killen, falls die Münze mitten im Piñata-Wurf (0–0.35s) eingesammelt wird —
	## sonst kämpfen Burst (position) und Shrink (scale) um die Transform und die Position springt.
	_kill_tween(_burst_tween)
	if MetaProgression:
		MetaProgression.add_dropped_meat_coins(COIN_VALUE)
	if CoopManager and CoopManager.is_coop() and CoopManager.is_host():
		CoopManager.broadcast_dropped_meat_coins(COIN_VALUE)
	set_deferred("monitoring", false)
	_kill_tween(_collect_tween)
	_collect_tween = create_tween()
	_collect_tween.tween_property(self, "scale", Vector2(0.1, 0.1), 0.1)
	_collect_tween.tween_callback(release_to_pool)


## ─── Visuals & Collision ──────────────────────────────────────────────────

func _create_visual() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = _COIN_TEX
	var tex_w: float = float(_COIN_TEX.get_width()) if _COIN_TEX else 100.0
	var sc := RENDER_PX / tex_w
	_sprite.scale = Vector2(sc, sc)
	add_child(_sprite)


func _create_collision() -> void:
	var shape := CircleShape2D.new()
	shape.radius = RENDER_PX * 0.6 + 6.0
	_collision_shape = CollisionShape2D.new()
	_collision_shape.shape = shape
	add_child(_collision_shape)


## ─── Tween-Helfer ─────────────────────────────────────────────────────────

func _kill_tween(tw: Tween) -> void:
	if tw and tw.is_valid():
		tw.kill()
