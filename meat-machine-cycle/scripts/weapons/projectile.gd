class_name Projectile
extends Area2D
## Projektil: bewegt sich, trifft Gegner über Hurtbox-System oder Group-Fallback.
## Unterstützt Pierce (mehrere Gegner) und Split (teilt sich auf).
##
## PERF-204 Pooling: Statt instantiate()/queue_free() pro Schuss werden Projektile in einem
## statischen, nach Scene-Pfad gekeyten Pool wiederverwendet (analog XPGem). acquire(scene)
## liefert ein frisches/recyceltes Projektil, _despawn() parkt es statt es zu freen.
## Voller Flugzustand wird in launch()/_reset_for_reuse() zurückgesetzt, sonst trägt ein
## recyceltes Projektil Stale-State (z.B. "hat schon alles getroffen", unsichtbar, falsche Skalierung).
## Alles hinter USE_PROJECTILE_POOL — Flag auf false => altes instantiate/queue_free-Verhalten.

@export var speed: float = 400.0
@export var max_distance: float = 800.0
@export var damage: float = 10.0
@export var knockback_force: float = 80.0
@export var is_player_projectile: bool = true
@export var spawn_on_impact: PackedScene = null
## Sprite-Rotation pro Sekunde (Grad). 0 = keine Rotation. Wirkt nur auf den Sprite, nicht auf die Flugrichtung.
@export var sprite_spin_rate_deg: float = 0.0
## Maximale seitliche Auslenkung des Sprites in Pixeln (sinusförmig, quer zur Flugrichtung).
@export var sprite_wobble_px: float = 0.0

## ─── Kinetik-VFX (NUR Quality.HIGH) ───────────────────────────────────────
## Optionale, rein kosmetische Projektil-VFX: ein nachziehender Line2D-Trail (additiv,
## "brennt auf der Netzhaut"), ein additiver Glow-Halo, oder ein GPUParticles-Rauchtrail.
## ALLES gated auf Quality.HIGH (bei <HIGH wird gar nichts gespawnt — spart echte Last).
## Pro Szene per Inspector/.tscn konfiguriert; die Base-Klasse baut die Nodes lazy + pool-sicher.
## Globaler Cap (MAX_CONCURRENT_TRAILS) verhindert Screen-Clutter in Bullet-Hell-Peaks.
enum TrailMode { NONE, KINETIC, SMOKE }
## NONE = kein Trail. KINETIC = additiver Line2D-Schweif (Plasma/Glut). SMOKE = GPUParticles-Rauch.
@export var trail_mode: TrailMode = TrailMode.NONE
## Grundfarbe des Trails. KINETIC: Kopf wird Richtung Weiß aufgehellt, Schwanz fadet auf Alpha 0.
## SMOKE: Tönung der Rauchpartikel (z.B. dunkelgrau fürs Redacted File).
@export var trail_color: Color = Color(1.0, 0.6, 0.2, 1.0)
## Kopf-Breite des Line2D in Pixeln (KINETIC). width_curve tapert zum Schwanz hin aus.
@export var trail_width: float = 12.0
## Trail-Lebensdauer in Sekunden → bestimmt Punktanzahl (lifetime × 60 fps). 0.21 ≈ Sweet Spot.
@export var trail_lifetime: float = 0.21
## KINETIC: Additiver Blend (leuchtet über dunklem Untergrund auf). Für Glut/Plasma true,
## für neutrale/helle Trails ggf. false. SMOKE ignoriert das (Rauch ist nie additiv).
@export var trail_additive: bool = true
## Dünne, warm-glühende Outline um den Sprite (Alpha-Kanten-Shader). HIGH-only, NICHT gecapt.
@export var glow_enabled: bool = false
## Farbe/Alpha der Outline.
@export var glow_color: Color = Color(1.0, 0.65, 0.3, 1.0)
## Outline-Dicke: Aufmaß der Silhouetten-Kopie (Rand-Faktor = 1 + width×0.05; 2.0 ≈ 10% → dünn).
@export var glow_outline_width: float = 2.0
## Funken-Burst hinter dem Projektil (additive GPUParticles, z.B. brennender Toast). HIGH-only.
@export var sparks_enabled: bool = false
## Tönung der Funken (heiß: gelb-orange).
@export var sparks_color: Color = Color(1.0, 0.75, 0.25, 1.0)

## Globaler Cap gleichzeitig aktiver Kinetik-/Rauch-Trails (Anti-Clutter in Bullet-Hell).
## Über dem Cap gefeuerte Projektile fliegen ohne Trail (Glow bleibt davon unberührt).
const MAX_CONCURRENT_TRAILS: int = 24

const _IMPACT_VFX := preload("res://scenes/vfx/impact_vfx.tscn")
const _ADDITIVE_MAT := preload("res://assets/shaders/additive_canvas_mat.tres")
const _TRAIL_WIDTH_CURVE := preload("res://assets/shaders/trail_width_curve.tres")

## ─── PERF-204: Pooling-Konfiguration ──────────────────────────────────────
## Rollback-Flag: false => Projektile werden wie früher per instantiate()/queue_free()
## gehandhabt (kein Pool). true => statischer Pool-Pfad (acquire/_despawn/release_to_pool).
const USE_PROJECTILE_POOL: bool = true
## Pool-Limit PRO Scene-Pfad: hält max. so viele freie Projektile je Scene-Typ cross-scene.
## Über Limit hinaus wird normal freigegeben (queue_free), kein unbegrenztes Wachstum.
const _POOL_MAX_SIZE: int = 256
## Statischer Pool — gekeyt nach Scene-Pfad (verschiedene Waffen nutzen verschiedene Scenes/Skripte).
## scene_path:String -> Array[Projectile]. Klassenweit, überlebt Szenenwechsel.
static var _pool: Dictionary = {}

## Impact-Farbe nach Gegner-Kategorie (0=HUMAN, 1=ROBOT, 2=MIX, -1=unbekannt)
const _IMPACT_COLORS: Dictionary = {
	0: Color(0.9, 0.1, 0.1),   # HUMAN — rot/Blut
	1: Color(1.0, 0.55, 0.1),  # ROBOT — orange/Funken (default)
	2: Color(0.3, 0.9, 0.35),  # MIX   — gruen/Biohazard
}

## Chance dass ein Treffer Split-Projektile spawnt (0.0–1.0)
const SPLIT_TRIGGER_CHANCE: float = 0.5

signal hit_enemy(pos: Vector2)

var _direction: Vector2 = Vector2.RIGHT
var _traveled: float = 0.0
var _hit: bool = false

## Pierce/Split
var pierce_remaining: int = 0
var split_count: int = 0
## PERF-10: Dictionary (RID→bool) for O(1) pierce-hit deduplication (was Array + linear scan).
var _hit_rids: Dictionary = {}
var _projectile_scene: PackedScene = null
var _status_effect: StatusEffectData = null
var _status_chance: float = 0.0
var _size_scale: float = 1.0
var _aoe_size_scale: float = 1.0
var _wobble_time: float = 0.0
var armor_pierce: float = 0.0
var _is_crit: bool = false
var _owner_player: Node = null
## STAB-101: vfx_alpha_changed nur EINMAL pro Node-Lifetime verbinden (PERF-204-Pooling-ready).
## SettingsManager (Autoload) ueberlebt das Projektil — ohne Guard wuerde bei Pool-Reuse
## mehrfach verbunden und beim Free nie getrennt → Connection-Leak + Stale-Instance-Call.
var _vfx_alpha_connected: bool = false
## PERF-204: Scene-Pfad, aus dem dieses Projektil stammt — Pool-Key beim Parken.
var _pool_scene_path: String = ""
## PERF-204: einmalig erfasste Baseline für apply_size_scale (Pool-Reuse-Idempotenz).
## apply_size_scale skaliert Sprite/Collision MULTIPLIKATIV; ohne Baseline-Restore würde
## ein recyceltes Projektil bei erneutem apply_size_scale die Skalierung aufmultiplizieren.
var _scale_baseline_captured: bool = false
var _baseline_collision_radius: float = -1.0
var _baseline_sprite_scale: Vector2 = Vector2.ONE
## PERF-206 (LOWEND-6): Sprite-Child einmalig in _ready() cachen statt pro Physics-Frame
## per get_node_or_null aufzulösen. Der "Sprite"-Node ist ein Scene-Child und überlebt das
## Pool-Reuse (Node wird beim Parken nicht freigegeben/neu erzeugt) → ein _ready()-Cache reicht.
var _sprite: Sprite2D = null
var _color_rect: ColorRect = null
var _baseline_color_rect_captured: bool = false
var _baseline_color_rect_color: Color = Color.WHITE

## ─── Kinetik-VFX Laufzeit-State ───────────────────────────────────────────
## Lazy gebaute VFX-Nodes (überleben Pool-Reuse, werden nur einmal erzeugt).
var _trail_line: Line2D = null
var _smoke: GPUParticles2D = null
var _sparks: GPUParticles2D = null
## Outline-Glow: leicht vergrößerte, additiv getönte Silhouetten-Kopie des Haupt-Sprites,
## dahinter gezeichnet → dünner glühender Rand. Scale-/Padding-unabhängig (kein Shader nötig).
var _glow: Sprite2D = null
## True solange dieses Projektil einen aktiven Trail/Smoke hält (zählt gegen den globalen Cap).
var _trail_active: bool = false
var _sparks_active: bool = false
var _glow_active: bool = false
## Zeitakkumulator für den Glow-Puls (sanftes Atmen der Halo-Skalierung).
var _glow_t: float = 0.0
var _glow_accum: float = 0.0
## Globaler Zähler aktiver Trails/Smokes (Anti-Clutter-Cap, klassenweit).
static var _active_vfx_count: int = 0
## Separate caps for HIGH-quality sparks & glow (never affect _active_vfx_count).
const MAX_CONCURRENT_SPARKS: int = 16
const MAX_CONCURRENT_GLOWS: int = 32
static var _active_sparks_count: int = 0
static var _active_glow_count: int = 0
static var _smoke_mat_cache: Dictionary = {}
static var _sparks_mat_cache: Dictionary = {}
## Test-Seam: 0 = SettingsManager fragen, 1 = HIGH erzwingen, -1 = aus erzwingen.
## Hält den Headless-Test hermetisch (kein Autoload-/Rendering-Abhängigkeit).
static var _force_high_for_test: int = 0
## Prozedurale, weiche Radial-Textur (Glow-Halo + Rauchpartikel) — einmal klassenweit gebaut.
static var _puff_tex: GradientTexture2D = null


## ─── PERF-204: Pool-API ───────────────────────────────────────────────────

## Öffentlicher Spawn-Pfad: liefert ein frisches oder recyceltes Projektil für scene.
## Caller hängt den Node selbst in den Tree und setzt global_position vor launch().
static func acquire(scene: PackedScene) -> Projectile:
	if not USE_PROJECTILE_POOL:
		return scene.instantiate() as Projectile
	var path := scene.resource_path
	var proj: Projectile = null
	var bucket: Array = _pool.get(path, [])
	while proj == null and not bucket.is_empty():
		var candidate: Variant = bucket.pop_back()
		if is_instance_valid(candidate) and (candidate is Projectile):
			proj = candidate as Projectile
	if proj == null:
		proj = scene.instantiate() as Projectile
	proj._pool_scene_path = path
	proj._reset_for_reuse()
	return proj


## Rückgabe-Pfad: parkt das Projektil statt queue_free. Deferred, da der Aufruf mitten
## in einem Physics-Callback (gerade Treffer erkannt) erfolgen kann — Tree-Mutation +
## Disable mid-callback ist unsicher. Mirror von XPGem._collect → release_to_pool (deferred).
func release_to_pool() -> void:
	if not USE_PROJECTILE_POOL:
		queue_free()
		return
	## Sofort deaktivieren (monitoring deferred, da evtl. mitten im area_entered).
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	visible = false
	set_physics_process(false)
	set_process(false)
	_park_deferred.call_deferred()


## Eigentliches Parken — läuft NACH dem aktuellen Physics-Step (call_deferred).
func _park_deferred() -> void:
	if not is_instance_valid(self):
		return
	if get_parent():
		get_parent().remove_child(self)
	var path := _pool_scene_path
	if path.is_empty():
		queue_free()
		return
	var bucket: Array = _pool.get(path, [])
	if bucket.size() < _POOL_MAX_SIZE:
		bucket.append(self)
		_pool[path] = bucket
	else:
		## Pool (für diesen Scene-Typ) voll — normal freigeben.
		queue_free()


## Despawn-Weiche: im Pool-Modus parken, sonst klassisch freen. Alle Despawn-Sites
## (Timeout, Treffer-ohne-Pierce, Body-Hits) rufen das statt queue_free().
func _despawn() -> void:
	if USE_PROJECTILE_POOL:
		release_to_pool()
	else:
		queue_free()


## STAB-103-analog: geparkte Projektile sind parentlos und werden bei Quit/Reset NICHT
## zuverlässig vom Tree mitgefreet → Orphans/Leak über Run-Grenzen. clear_pool() gibt alle
## geparkten Nodes frei und leert den Pool. free() (sofort) ist korrekt, da parentlos.
## Aufgerufen aus RunManager (persistentes Autoload) bei end_run/force_reset_run/_exit_tree.
static func clear_pool() -> void:
	for path: Variant in _pool:
		var bucket: Array = _pool[path]
		for candidate: Object in bucket:
			if candidate is Node and is_instance_valid(candidate):
				(candidate as Node).free()
	_pool.clear()
	## Run-Boundary: globalen Kinetik-VFX-Cap-Zähler hart zurücksetzen (alle Projektile sind
	## an diesem Punkt geparkt/gefreet → kein aktiver Trail mehr; defensiv gegen Drift).
	_active_vfx_count = 0
	_active_sparks_count = 0
	_active_glow_count = 0


## Reset des vollen Flugzustands für Pool-Reuse. launch() setzt zusätzlich richtungs-/
## schadensbezogene Felder; hier alles was zwischen Flügen akkumuliert. Subklassen
## ergänzen über _reset_flight_state().
func _reset_for_reuse() -> void:
	## Kinetik-VFX defensiv freigeben (gibt Cap-Slot zurück, leert Trail-Punkte).
	## Normalerweise lief das schon via _exit_tree beim Parken; idempotent, daher sicher.
	_deactivate_trail()
	_glow_t = 0.0
	_glow_accum = 0.0
	## R5-PROJ-01: Per-Schuss hit_enemy-Connections trennen (powerpoint/kabel_peitsche
	## connecten pro Schuss frische Lambda-/bind-Callables) — ohne Disconnect stauen sich
	## Connections auf recycelten Projektilen auf → Hit-Callbacks feuern mehrfach.
	for conn: Dictionary in hit_enemy.get_connections():
		hit_enemy.disconnect(conn["callable"])
	_hit = false
	_traveled = 0.0
	_owner_player = null
	if is_in_group("ally"):
		remove_from_group("ally")
	_hit_rids.clear()
	_wobble_time = 0.0
	pierce_remaining = 0
	split_count = 0
	_projectile_scene = null
	_is_crit = false
	armor_pierce = 0.0
	## Defensiv (wie armor_pierce): weapon_base ruft set_status nur wenn weapon_data.status_effect
	## gesetzt ist — ohne Reset überlebt sonst ein Status-Effekt den Reuse, falls je eine Scene
	## zwischen Waffen geteilt wird oder eine Waffe ihren Status toggelt.
	_status_effect = null
	_status_chance = 0.0
	## Skalierung auf Baseline zurück (apply_size_scale wird ggf. erneut aufgerufen).
	_restore_scale_baseline()
	_size_scale = 1.0
	_aoe_size_scale = 1.0
	## Sprite-Eigenzustand (Spin/Wobble/Offset) zurücksetzen, falls ein Sprite-Child existiert.
	## PERF-206: gecachte Referenz nutzen; beim ALLERERSTEN acquire() läuft _reset_for_reuse
	## evtl. vor _ready() → dann ist _sprite noch null, Fallback auf get_node_or_null.
	if _sprite == null and _color_rect == null:
		var spr_node := get_node_or_null("Sprite")
		if spr_node == null:
			spr_node = get_node_or_null("Sprite2D")
		if spr_node is Sprite2D:
			_sprite = spr_node as Sprite2D
		elif spr_node is ColorRect:
			_color_rect = spr_node as ColorRect
			if not _baseline_color_rect_captured:
				_baseline_color_rect_captured = true
				_baseline_color_rect_color = _color_rect.color
	if _sprite:
		_sprite.position = Vector2.ZERO
		_sprite.rotation = 0.0
	if _color_rect and _baseline_color_rect_captured:
		_color_rect.color = _baseline_color_rect_color
	## Re-aktivieren (Gegenstück zu release_to_pool's Disable).
	monitoring = true
	monitorable = true
	visible = true
	set_physics_process(true)
	set_process(true)
	## VFX-Alpha frisch anwenden (modulate könnte vom letzten Leben verändert sein).
	_apply_vfx_alpha(SettingsManager.get_vfx_alpha() if SettingsManager else 1.0)
	## Subklassen-spezifischen Flugzustand zurücksetzen (z.B. _hit_entities, Timer).
	_reset_flight_state()


## Überschreibbarer Hook: Subklassen setzen hier ihren eigenen Flug-Zustand zurück
## (eigene Hit-Arrays, Timer, Pulse-Radien). Basis braucht nichts.
func _reset_flight_state() -> void:
	pass


var _col_shape: CollisionShape2D = null
var _scale_dirty: bool = false
var _shape_duplicated: bool = false

## apply_size_scale-Baseline einmalig erfassen (vor der ERSTEN Skalierung, Identity-Zustand).
func _capture_scale_baseline() -> void:
	if _scale_baseline_captured:
		return
	_scale_baseline_captured = true
	for child in get_children():
		if child is CollisionShape2D:
			var col := child as CollisionShape2D
			_col_shape = col
			if col.shape is CircleShape2D:
				_baseline_collision_radius = (col.shape as CircleShape2D).radius
		elif child is Sprite2D:
			if _sprite == null:
				_sprite = child as Sprite2D
			_baseline_sprite_scale = (child as Sprite2D).scale


## Skalierung auf erfasste Baseline zurücksetzen (Idempotenz für Pool-Reuse).
func _restore_scale_baseline() -> void:
	if not _scale_baseline_captured or not _scale_dirty:
		return
	_scale_dirty = false
	if is_instance_valid(_col_shape) and _col_shape.shape is CircleShape2D and _baseline_collision_radius >= 0.0:
		if not _shape_duplicated:
			_col_shape.shape = _col_shape.shape.duplicate()
			_shape_duplicated = true
		(_col_shape.shape as CircleShape2D).radius = _baseline_collision_radius
	if is_instance_valid(_sprite):
		_sprite.scale = _baseline_sprite_scale


func _spawn_impact(enemy_category: int = -1) -> void:
	if not is_inside_tree():
		return
	var root := get_tree().current_scene
	if root == null:
		return
	if ImpactVFX.can_spawn():
		var vfx := ImpactVFX.acquire(_IMPACT_VFX)
		vfx.global_position = global_position
		vfx.configure(
			_IMPACT_COLORS.get(enemy_category, _IMPACT_COLORS[1]),
			SettingsManager.get_vfx_alpha() if SettingsManager else 1.0,
			enemy_category
		)
		ImpactVFX.get_layer(root, enemy_category).add_child(vfx)
	if spawn_on_impact:
		_spawn_impact_zone(root)


func _spawn_impact_zone(root: Node) -> void:
	var zone := spawn_on_impact.instantiate()
	if "_owner_player" in zone:
		zone.set("_owner_player", _owner_player if is_instance_valid(_owner_player) else null)
	if zone.has_method("setup") and _status_effect:
		zone.setup(_status_effect)
	if zone.has_method("apply_size_scale"):
		zone.apply_size_scale(_aoe_size_scale)
	SceneHelper.add_child_deferred_safe(root, zone, global_position)


func _ready() -> void:
	if is_player_projectile:
		collision_layer = 0  # Nothing scans Layer 6; keep monitorable=true for Godot 4.8 map_wall detection
		collision_mask = (1 << 4) | 1  # Layer 5: Enemy Hurtbox + Layer 1: Walls/Decorations
		z_index = 4094
	else:
		collision_layer = 0  # Nothing scans Layer 7; keep monitorable=true for Godot 4.8 map_wall detection
		collision_mask = (1 << 3) | 1  # Layer 4: Player Hurtbox + Layer 1: Map Walls
		z_index = 4095
	## Projektile rendern ueber allen y-sortierten Actors (max 4092 effektiv) und unter Overlays (4096).
	z_as_relative = false
	## PERF-206: Sprite-Child einmalig auflösen (persistiert über Pool-Reuse hinweg).
	var spr_node := get_node_or_null("Sprite")
	if spr_node == null:
		spr_node = get_node_or_null("Sprite2D")
	if spr_node is Sprite2D:
		_sprite = spr_node as Sprite2D
	elif spr_node is ColorRect:
		_color_rect = spr_node as ColorRect
		if not _baseline_color_rect_captured:
			_baseline_color_rect_captured = true
			_baseline_color_rect_color = _color_rect.color
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	_apply_vfx_alpha(SettingsManager.get_vfx_alpha() if SettingsManager else 1.0)


## PERF-204: vfx_alpha-Connect in _enter_tree (NICHT _ready) — _ready läuft nur EINMAL pro
## Node-Lifetime, _enter_tree feuert bei jedem (Re-)Einhängen. Beim Pool-Reuse (remove+add)
## würde sonst der in _exit_tree getrennte Connect nie wiederhergestellt. Mirror XPGem.
## Guard _vfx_alpha_connected verhindert Doppel-Connect (z.B. falls je in einem Frame).
func _enter_tree() -> void:
	if SettingsManager and not _vfx_alpha_connected:
		SettingsManager.vfx_alpha_changed.connect(_apply_vfx_alpha)
		_vfx_alpha_connected = true


## STAB-101: SettingsManager (Autoload) ueberlebt das Projektil — Connection beim
## Freigeben/Parken trennen, sonst feuert vfx_alpha_changed auf eine inaktive Instanz.
func _exit_tree() -> void:
	if SettingsManager and _vfx_alpha_connected:
		if SettingsManager.vfx_alpha_changed.is_connected(_apply_vfx_alpha):
			SettingsManager.vfx_alpha_changed.disconnect(_apply_vfx_alpha)
		_vfx_alpha_connected = false
	## Kinetik-VFX-Slot freigeben, sobald das Projektil den Tree verlässt (Park ODER Free).
	## Verhindert ein Leck im globalen Cap-Zähler bei Szenenwechsel/Quit mitten im Flug.
	_deactivate_trail()


func launch(direction: Vector2, dmg: float, spd: float = -1.0, pierce: int = 0, split: int = 0, proj_scene: PackedScene = null, is_crit: bool = false) -> void:
	_direction = direction.normalized()
	damage = dmg
	if spd > 0.0:
		speed = spd
	rotation = _direction.angle()
	pierce_remaining = pierce
	split_count = split
	_projectile_scene = proj_scene
	_is_crit = is_crit
	## PERF-204: launch ist auch der Reset-Einstieg für den Pool-Pfad — Felder die NICHT
	## per Parameter gesetzt werden hier defensiv neutralisieren (falls acquire mal umgangen
	## wird oder ein Caller launch direkt mehrfach aufruft).
	_hit = false
	_traveled = 0.0
	_hit_rids.clear()
	_wobble_time = 0.0
	## Kinetik-VFX für diesen Flug aktivieren (HIGH-gated, Cap-gebunden).
	_activate_vfx()
	# M5 Koop: ZENTRALE Projektil-Sichtbarkeit. Der Host feuert ALLE Waffen (Spieler + Gegner)
	# host-autoritativ → Clients sähen sonst keine Projektile. Hier (gemeinsamer Einstieg jedes
	# Schusses) repliziert der Host eine visuelle Kopie an die Clients. Die Client-Kopie ruft
	# launch() mit is_host()==false → repliziert NICHT weiter (kein Recursion). Unreliable.
	if CoopManager.is_coop() and CoopManager.is_host() and not scene_file_path.is_empty():
		var _arena := get_tree().get_first_node_in_group("wave_arena") if get_tree() else null
		if _arena and _arena.has_method("_coop_spawn_projectile"):
			_arena.call("_coop_spawn_projectile", scene_file_path, global_position, _direction, speed, _size_scale)


func set_status(effect: StatusEffectData, chance: float) -> void:
	_status_effect = effect
	_status_chance = chance


func set_aoe_scale(sc: float) -> void:
	_aoe_size_scale = sc


func apply_size_scale(sc: float) -> void:
	_size_scale = sc
	## PERF-204: Baseline VOR der ersten Skalierung sichern, damit Pool-Reuse die
	## Multiplikation nicht aufaddiert. Bei sc==1.0 ist Baseline = aktueller Zustand.
	_capture_scale_baseline()
	if is_equal_approx(sc, 1.0):
		return
	_scale_dirty = true
	if is_instance_valid(_col_shape) and _col_shape.shape is CircleShape2D:
		if not _shape_duplicated:
			_col_shape.shape = _col_shape.shape.duplicate()
			_shape_duplicated = true
		(_col_shape.shape as CircleShape2D).radius *= sc
	if is_instance_valid(_sprite):
		_sprite.scale *= sc
	if is_instance_valid(_color_rect):
		_color_rect.offset_left   *= sc
		_color_rect.offset_top    *= sc
		_color_rect.offset_right  *= sc
		_color_rect.offset_bottom *= sc


func _apply_vfx_alpha(alpha: float) -> void:
	modulate.a = clampf(alpha, 0.05, 1.0)


## ─── Kinetik-VFX ──────────────────────────────────────────────────────────

## True nur wenn Quality.HIGH aktiv UND VFX nicht per Alpha abgeschaltet sind.
## Test-Seam (_force_high_for_test) übersteuert für hermetische Headless-Tests.
static func _vfx_high() -> bool:
	if _force_high_for_test != 0:
		return _force_high_for_test > 0
	if SettingsManager == null:
		return false
	if SettingsManager.vfx_disabled():
		return false
	return SettingsManager.get_quality_preset() == SettingsManager.Quality.HIGH


## Weiche 64px-Radial-Textur (weiß→transparent) für Glow-Halo + Rauchpartikel.
## Prozedural, damit kein Asset nötig ist; einmal klassenweit gecacht.
static func _get_puff_texture() -> GradientTexture2D:
	if _puff_tex != null:
		return _puff_tex
	var g := Gradient.new()
	g.set_offset(0, 0.0)
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_offset(1, 1.0)
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	_puff_tex = t
	return t


## Trail-Punktzahl aus Lebensdauer (×60 fps), min. 2.
func _trail_max_points() -> int:
	return maxi(2, int(round(trail_lifetime * 60.0)))


## Gradient für den Kinetik-Trail: Schwanz (offset 0) transparent, Mitte Grundfarbe,
## Kopf (offset 1) Richtung Weiß aufgehellt — "glühender" Eindruck.
func _make_trail_gradient() -> Gradient:
	var g := Gradient.new()
	var head := trail_color.lerp(Color(1, 1, 1, 1), 0.5)
	g.set_offset(0, 0.0)
	g.set_color(0, Color(trail_color.r, trail_color.g, trail_color.b, 0.0))
	g.set_offset(1, 1.0)
	g.set_color(1, head)
	g.add_point(0.55, trail_color)
	return g


## ParticleProcessMaterial für den Rauchtrail (SMOKE): leichtes Aufsteigen, Dämpfung,
## Skalierung, Tönung aus trail_color, Alpha-Fade über die Lebensdauer.
func _make_smoke_material() -> ParticleProcessMaterial:
	var key := trail_color.to_rgba32()
	if _smoke_mat_cache.has(key):
		return _smoke_mat_cache[key] as ParticleProcessMaterial
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_POINT
	pm.direction = Vector3(0, -1, 0)
	pm.spread = 25.0
	pm.gravity = Vector3(0, -10, 0)
	pm.initial_velocity_min = 8.0
	pm.initial_velocity_max = 22.0
	pm.damping_min = 8.0
	pm.damping_max = 16.0
	pm.scale_min = 0.25
	pm.scale_max = 0.6
	pm.color = trail_color
	var ag := Gradient.new()
	ag.set_color(0, Color(trail_color.r, trail_color.g, trail_color.b, 0.6))
	ag.set_color(1, Color(trail_color.r, trail_color.g, trail_color.b, 0.0))
	var agt := GradientTexture1D.new()
	agt.gradient = ag
	pm.color_ramp = agt
	_smoke_mat_cache[key] = pm
	return pm


## Baut die für trail_mode nötigen Nodes lazy (einmalig, überlebt Pool-Reuse).
func _ensure_trail_nodes() -> void:
	if trail_mode == TrailMode.KINETIC:
		if _trail_line != null:
			return
		var line := Line2D.new()
		# top_level: Punkte liegen im Weltraum → der Schweif bleibt stehen, während das
		# Projektil weiterfliegt (statt starr mitzudrehen).
		line.top_level = true
		line.width = trail_width
		line.joint_mode = Line2D.LINE_JOINT_ROUND
		line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		line.end_cap_mode = Line2D.LINE_CAP_ROUND
		line.z_as_relative = false
		line.z_index = 4091  # batch trails below sparks/glow/projectiles
		line.gradient = _make_trail_gradient()
		line.width_curve = _TRAIL_WIDTH_CURVE
		if trail_additive:
			line.material = _ADDITIVE_MAT
		line.visible = false
		_trail_line = line
		add_child(line)
	elif trail_mode == TrailMode.SMOKE:
		if _smoke != null:
			return
		var ps := GPUParticles2D.new()
		ps.texture = _get_puff_texture()
		# local_coords=false: Partikel bleiben im Weltraum stehen → echter Schweif.
		ps.local_coords = false
		ps.lifetime = maxf(0.25, trail_lifetime * 2.5)
		ps.amount = 16
		ps.randomness = 0.4
		ps.process_material = _make_smoke_material()
		ps.z_as_relative = false
		ps.z_index = 4089
		ps.visible = false
		ps.emitting = false
		_smoke = ps
		add_child(ps)


## Glow-Halo lazy bauen (additives weiches Sprite hinter dem Projektil-Sprite).
## Haupt-Sprite robust finden (Node heißt mal "Sprite", mal "Sprite2D"): erst Cache, sonst
## erstes Sprite2D-Child. Für Outline-Glow-Material nötig.
func _get_main_sprite() -> CanvasItem:
	if _sprite and is_instance_valid(_sprite):
		return _sprite
	for child in get_children():
		if child is Sprite2D:
			return child as Sprite2D
	return null


## Outline-Glow lazy bauen: vergrößerte, additiv getönte Silhouetten-Kopie des Haupt-Sprites,
## dahinter (z=4095) → dünner glühender Rand. Übernimmt flip/rotation/offset des Originals.
func _ensure_glow() -> void:
	if _glow != null:
		return
	var src := _get_main_sprite() as Sprite2D
	if src == null or src.texture == null:
		return
	var s := Sprite2D.new()
	s.texture = src.texture
	s.hframes = src.hframes
	s.vframes = src.vframes
	s.frame = src.frame
	s.flip_h = src.flip_h
	s.flip_v = src.flip_v
	s.rotation = src.rotation
	s.position = src.position
	s.offset = src.offset
	s.scale = src.scale * (1.0 + glow_outline_width * 0.05)
	s.self_modulate = glow_color
	s.z_as_relative = false
	s.z_index = 4093  # batch glow halos together on their own z-layer
	s.material = _ADDITIVE_MAT
	s.visible = false
	_glow = s
	add_child(s)
	move_child(s, 0)  # hinter den Haupt-Sprite


## Funken-Emitter (additive GPUParticles) lazy bauen.
func _ensure_sparks() -> void:
	if _sparks != null:
		return
	var ps := GPUParticles2D.new()
	ps.texture = _get_puff_texture()
	ps.local_coords = false
	ps.lifetime = 0.45
	ps.amount = 14
	ps.randomness = 0.6
	ps.z_as_relative = false
	ps.z_index = 4090
	ps.material = _ADDITIVE_MAT
	var key := sparks_color.to_rgba32()
	var pm: ParticleProcessMaterial
	if _sparks_mat_cache.has(key):
		pm = _sparks_mat_cache[key] as ParticleProcessMaterial
	else:
		pm = ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_POINT
		pm.direction = Vector3(0, 1, 0)
		pm.spread = 70.0
		pm.gravity = Vector3(0, 90, 0)
		pm.initial_velocity_min = 30.0
		pm.initial_velocity_max = 80.0
		pm.damping_min = 10.0
		pm.damping_max = 30.0
		pm.scale_min = 0.06
		pm.scale_max = 0.16
		pm.color = sparks_color
		var ag := Gradient.new()
		ag.set_color(0, Color(sparks_color.r, sparks_color.g, sparks_color.b, 1.0))
		ag.set_color(1, Color(sparks_color.r, sparks_color.g, sparks_color.b, 0.0))
		var agt := GradientTexture1D.new()
		agt.gradient = ag
		pm.color_ramp = agt
		_sparks_mat_cache[key] = pm
	ps.process_material = pm
	ps.visible = false
	ps.emitting = false
	_sparks = ps
	add_child(ps)


## Aktiviert die konfigurierten VFX für diesen Flug. Aus launch() gerufen.
## Glow/Sparks: HIGH-gated mit eigenen Caps (zählen NICHT gegen Trail-Cap).
func _activate_vfx() -> void:
	var high := _vfx_high()
	if glow_enabled:
		if high:
			if not _glow_active and _active_glow_count < MAX_CONCURRENT_GLOWS:
				_ensure_glow()
				if _glow:
					_glow.visible = true
					_glow_active = true
					_active_glow_count += 1
		elif _glow:
			_glow.visible = false
			if _glow_active:
				_glow_active = false
				_active_glow_count = maxi(0, _active_glow_count - 1)
	if sparks_enabled:
		if high:
			if not _sparks_active and _active_sparks_count < MAX_CONCURRENT_SPARKS:
				_ensure_sparks()
				if _sparks:
					_sparks.visible = true
					_sparks.restart()
					_sparks.emitting = true
					_sparks_active = true
					_active_sparks_count += 1
		elif _sparks:
			_sparks.emitting = false
			_sparks.visible = false
			if _sparks_active:
				_sparks_active = false
				_active_sparks_count = maxi(0, _active_sparks_count - 1)
	if trail_mode == TrailMode.NONE or not high:
		return
	if _trail_active:
		return
	if _active_vfx_count >= MAX_CONCURRENT_TRAILS:
		return  # Cap erreicht — dieser Schuss fliegt ohne Trail (kein Clutter)
	_ensure_trail_nodes()
	_trail_active = true
	_active_vfx_count += 1
	if trail_mode == TrailMode.KINETIC and _trail_line:
		_trail_line.clear_points()
		_trail_line.visible = true
		add_to_group(&"wrap_shift_listener")
	elif trail_mode == TrailMode.SMOKE and _smoke:
		_smoke.visible = true
		_smoke.restart()
		_smoke.emitting = true


func on_wrap_world_shift(shift: Vector2) -> void:
	if _trail_line != null and _trail_active:
		var pts := _trail_line.points
		for i in pts.size():
			pts[i] += shift
		_trail_line.points = pts


## Deaktiviert Trail/Smoke/Sparks/Glow und gibt Cap-Slots frei. Idempotent.
func _deactivate_trail() -> void:
	if _sparks:
		_sparks.emitting = false
		_sparks.visible = false
	if _sparks_active:
		_sparks_active = false
		_active_sparks_count = maxi(0, _active_sparks_count - 1)
	if _glow:
		_glow.visible = false
	if _glow_active:
		_glow_active = false
		_active_glow_count = maxi(0, _active_glow_count - 1)
	if is_in_group(&"wrap_shift_listener"):
		remove_from_group(&"wrap_shift_listener")
	if not _trail_active:
		return
	_trail_active = false
	_active_vfx_count = maxi(0, _active_vfx_count - 1)
	if _trail_line:
		_trail_line.clear_points()
		_trail_line.visible = false
	if _smoke:
		_smoke.emitting = false


## Hängt die aktuelle Weltposition an den Kinetik-Trail und trimmt auf Lebensdauer-Länge.
## Mini-Distanz-Guard verhindert Null-Längen-Segmente bei langsamen/stehenden Projektilen.
func _append_trail_point() -> void:
	if _trail_line == null:
		return
	var p := global_position
	var n := _trail_line.get_point_count()
	if n > 0 and _trail_line.get_point_position(n - 1).distance_squared_to(p) < 2.25:
		return
	_trail_line.add_point(p)
	var max_pts := _trail_max_points()
	var count := n + 1
	while count > max_pts:
		_trail_line.remove_point(0)
		count -= 1


func _physics_process(delta: float) -> void:
	var step_dist := speed * delta
	global_position += _direction * step_dist
	_traveled += absf(step_dist)
	## PERF-206: gecachte Sprite-Referenz (kein get_node_or_null pro Frame).
	if _sprite:
		if sprite_spin_rate_deg != 0.0:
			_sprite.rotate(deg_to_rad(sprite_spin_rate_deg) * delta)
		if sprite_wobble_px != 0.0:
			_wobble_time += delta
			_sprite.position.y = sin(_wobble_time * TAU * 2.5) * sprite_wobble_px
			_sprite.rotation = -rotation
	## Kinetik-Trail nachziehen (nur wenn aktiv; SMOKE braucht keinen Per-Frame-Push).
	if _trail_active and trail_mode == TrailMode.KINETIC:
		_append_trail_point()
	## Glow-Puls: 20 Hz statt 60 Hz (vermeidet Per-Tick Color-Update).
	if _glow != null and _glow.visible:
		_glow_t += delta
		_glow_accum += delta
		if _glow_accum >= 0.05:
			_glow_accum = 0.0
			var k := 1.0 + 0.25 * sin(_glow_t * 9.0)
			_glow.self_modulate = Color(glow_color.r * k, glow_color.g * k, glow_color.b * k, glow_color.a)
	if _traveled >= max_distance:
		_despawn()


func _on_area_entered(area: Area2D) -> void:
	if _hit:
		return
	if area is Hurtbox:
		if not is_instance_valid(area):
			return
		# O(1) duplicate check — avoids per-hit Array allocation + linear scan (PERF-10)
		var iid := area.get_instance_id()
		if iid in _hit_rids:
			return
		_hit_rids[iid] = true
		var hurtbox := area as Hurtbox
		var dir := (hurtbox.global_position - global_position).normalized()
		hurtbox.receive_hit(damage, knockback_force, dir, self, _is_crit)
		_try_apply_status(hurtbox)
		var _enemy_node := hurtbox.get_parent()
		var _enemy_cat: int = -1
		if _enemy_node:
			var _c = _enemy_node.get("enemy_category")
			if _c != null:
				_enemy_cat = _c
		_spawn_impact(_enemy_cat)
		hit_enemy.emit(global_position)
		if split_count > 0 and randf() < SPLIT_TRIGGER_CHANCE:
			_spawn_splits(hurtbox)
		if pierce_remaining <= 0:
			_hit = true
			_despawn()
		else:
			pierce_remaining -= 1


func _try_apply_status(hurtbox: Hurtbox) -> void:
	if not _status_effect or _status_chance <= 0.0:
		return
	if randf() > _status_chance:
		return
	var enemy := hurtbox.get_parent()
	if enemy and enemy.has_method("apply_status"):
		enemy.apply_status(_status_effect, self)


## PERF-06: named helper — avoids one anonymous Callable allocation per split projectile.
## PERF-204: nutzt acquire() statt instantiate(), damit auch Split-Projektile den Pool nutzen.
func _do_spawn_split(scene: Node, sp: Node2D, spawn_pos: Vector2, dir: Vector2, eff_dmg: float, eff_spd: float, is_c: bool) -> void:
	if not is_instance_valid(sp):
		return
	if not is_instance_valid(scene):
		## Split-Projektil wieder freigeben/parken statt zu leaken.
		if sp.has_method("release_to_pool"):
			sp.call("release_to_pool")
		else:
			sp.queue_free()
		return
	scene.add_child(sp)
	sp.global_position = spawn_pos
	if sp is Projectile:
		(sp as Projectile)._owner_player = _owner_player
	elif "_owner_player" in sp:
		sp.set("_owner_player", _owner_player)
	if is_in_group("ally") and not sp.is_in_group("ally"):
		sp.add_to_group("ally")
	if sp.has_method("launch"):
		sp.launch(dir, eff_dmg, eff_spd, 0, 0, null, is_c)


## PERF-06: 400 px radius pre-filter. PERF-206: O(n·k) partielle Selection (k = split_count, typ. 1–3) statt sort_custom.
const _SPLIT_SEARCH_RADIUS_SQ: float = 400.0 * 400.0

## PERF-206 (CPU-6): Wiederverwendeter Member-Puffer für die Split-Kandidaten. Spart pro Treffer
## eine frische Array-Allokation. Wird zu Beginn jedes _spawn_splits() geleert; die Kandidaten
## werden synchron innerhalb des Calls ausgelesen (die deferred Spawns kopieren tgt/dir), daher
## ist die Wiederverwendung über Aufrufe hinweg sicher.
var _split_candidates: Array[Node2D] = []

func _spawn_splits(hit_target: Node) -> void:
	if not _projectile_scene or not is_inside_tree():
		return
	var scene := get_tree().current_scene
	if not scene:
		return
	var enemies := EnemyQueryCache.get_enemies()
	var hit_parent := hit_target.get_parent() if hit_target else null
	var spawn_pos := global_position

	# Pre-filter: only enemies within 400 px and valid (O(n), single pass).
	## PERF-206: Member-Puffer wiederverwenden statt pro Treffer neu zu allokieren.
	var candidates := _split_candidates
	candidates.clear()
	for e in enemies:
		if e == hit_parent or not is_instance_valid(e) or not e is Node2D:
			continue
		if spawn_pos.distance_squared_to((e as Node2D).global_position) <= _SPLIT_SEARCH_RADIUS_SQ:
			candidates.append(e as Node2D)

	if candidates.is_empty():
		return

	var eff_dmg := damage * 0.7
	## PERF-206 (CPU-6): split_count ist typ. 1–3. Statt die GESAMTE Kandidatenliste per
	## sort_custom (O(n log n) + anonyme Callable-Allokation pro Treffer) zu sortieren, die
	## k nächsten per partieller Selection (O(n·k)) ziehen. Ergebnis ist identisch: die k
	## nächsten Gegner in Nächster-zuerst-Reihenfolge (gleiches Tie-Breaking-Verhalten, da
	## der erste Min-Fund bei Gleichstand gewinnt — wie ein stabiler Distanz-Sort). Kein
	## sort_custom mehr → keine capturing Lambda, keine Sortier-Allokation.
	var n := mini(split_count, candidates.size())
	var count := candidates.size()
	for i in range(n):
		var best := i
		var best_d := spawn_pos.distance_squared_to(candidates[i].global_position)
		for j in range(i + 1, count):
			var d := spawn_pos.distance_squared_to(candidates[j].global_position)
			if d < best_d:
				best_d = d
				best = j
		if best != i:
			var tmp := candidates[i]
			candidates[i] = candidates[best]
			candidates[best] = tmp
		var tgt := candidates[i]
		var dir := spawn_pos.direction_to(tgt.global_position)
		## PERF-204: Split-Projektil aus dem Pool holen (acquire) — split=0 verhindert Rekursion.
		var sp := Projectile.acquire(_projectile_scene) as Node2D
		_do_spawn_split.call_deferred(scene, sp, spawn_pos, dir, eff_dmg, speed, _is_crit)


func _on_body_entered(body: Node2D) -> void:
	if _hit:
		return
	if body.is_in_group("map_wall"):
		_hit = true
		_spawn_impact()
		_despawn()
	elif is_player_projectile and body is DestructibleDecoration:
		_hit = true
		body._on_hit(damage, knockback_force, -_direction, self)
		_spawn_impact()
		_despawn()
	elif is_player_projectile and body.is_in_group("enemy"):
		_hit = true
		if body.has_method("take_damage"):
			body.take_damage(damage, self)
		_spawn_impact()
		_despawn()
	elif not is_player_projectile and _is_live_player_body(body):
		_hit = true
		if body.has_method("take_damage"):
			body.take_damage(damage, self)
		_spawn_impact()
		_despawn()


static func _is_live_player_body(body: Node) -> bool:
	if not is_instance_valid(body) or body.is_queued_for_deletion() or not body.is_in_group("player"):
		return false
	var hc: Variant = body.get("health_component")
	if is_instance_valid(hc) and bool(hc.get("is_dead")):
		return false
	return true
