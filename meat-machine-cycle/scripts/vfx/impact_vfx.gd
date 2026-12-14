class_name ImpactVFX
extends Node2D
## Impact-Treffer-VFX: Sprite-Fade + Partikel-Burst pro Treffer.
##
## PERF-205 Pooling: Statt instantiate()/queue_free() pro Treffer werden Impact-VFX in einem
## statischen Pool wiederverwendet (analog XPGem/Projectile). acquire() liefert ein frisches/
## recyceltes VFX, release_to_pool() parkt es statt es zu freen. Sprite + CPUParticles2D werden
## EINMAL pro Node-Lifetime gebaut; bei Reuse wird der Partikel-Burst per restart() neu gezündet
## und der Fade-Tween frisch aufgesetzt. Reduziert Node-Alloc/Tree-Insert/GC-Druck pro Treffer.

## Werte werden von projectile.gd VOR acquire-Setup gesetzt (über configure()).
var _override_color: Color = Color(1.0, 0.55, 0.1)
var _override_alpha: float = 1.0
## Gegner-Kategorie für kontextuelle Sprite-Auswahl (0=HUMAN, 1=ROBOT, 2=MIX, -1=unbekannt)
var _enemy_category: int = -1

const _CAT_TEXTURES: Dictionary = {
	0: "res://assets/sfx/vfx_hit_blood.png",
	1: "res://assets/sfx/vfx_bzzt.png",
	2: "res://assets/sfx/vfx_hit_slime.png",
}
const _DEFAULT_TEXTURE := "res://assets/sfx/vfx_explosion.png"
const _TARGET_VFX_SIZE := 72.0
const _LIFETIME := 0.5

## Pool-Limit: hält max. so viele freie Impact-VFX cross-scene. Über Limit hinaus wird normal
## freigegeben (queue_free), kein unbegrenztes Wachstum.
const _POOL_MAX_SIZE: int = 128
## Statischer Pool — klassenweit, überlebt Szenenwechsel (Nodes sitzen parentlos im Pool).
static var _pool: Array = []

## R5-VFX-01: Textur-Cache pro enemy_category (Key: int aus _CAT_TEXTURES, -1 == Default),
## analog projectile.gd _get_puff_texture(). Spart Dictionary-Lookup+Pfad-Vergleich+
## ResourceLoader.exists()-Check bei jedem Treffer — Textur pro Kategorie ist konstant.
static var _tex_cache: Dictionary = {}

var _sprite: Sprite2D = null
var _particles: CPUParticles2D = null
var _fade_tween: Tween = null
var _built: bool = false
## Generations-Token gegen Stale-Await: jeder acquire/release erhöht den Zähler. Eine pending
## Lifetime-Coroutine vergleicht ihr eingefrorenes Token gegen den aktuellen Wert und parkt
## NUR wenn beide gleich sind — so kann ein altes await ein zwischenzeitlich re-acquiretes
## (und neu gestartetes) VFX nicht vorzeitig parken/flackern lassen.
var _generation: int = 0
## Aktiv-Flag: true zwischen acquire und release. Doppelschutz neben dem Token.
var _active: bool = false


## ─── Pool-API ─────────────────────────────────────────────────────────────

## Öffentlicher Spawn-Pfad: liefert ein frisches oder recyceltes Impact-VFX.
## Caller hängt den Node selbst in den Tree und ruft configure() davor/danach.
static func acquire(scene: PackedScene) -> ImpactVFX:
	var vfx: ImpactVFX = null
	while vfx == null and not _pool.is_empty():
		var candidate: Object = _pool.pop_back()
		if candidate is ImpactVFX and is_instance_valid(candidate):
			vfx = candidate as ImpactVFX
	if vfx == null:
		vfx = scene.instantiate() as ImpactVFX
	return vfx


## Setzt die treffer-spezifischen Felder. Vom Caller VOR add_child aufgerufen.
func configure(color: Color, alpha: float, enemy_category: int) -> void:
	_override_color = color
	_override_alpha = alpha
	_enemy_category = enemy_category


## Rückgabe-Pfad: parkt das VFX statt queue_free. Token wird erhöht, damit eine evtl. noch
## pendende Lifetime-Coroutine ihren Park-Versuch verwirft.
func release_to_pool() -> void:
	_generation += 1
	_active = false
	_kill_fade_tween()
	if _particles:
		_particles.emitting = false
	visible = false
	if get_parent():
		get_parent().remove_child(self)
	if _pool.size() < _POOL_MAX_SIZE:
		_pool.append(self)
	else:
		## Pool voll — normal freigeben (verhindert dauerhaft wachsenden Pool bei Edge-Cases).
		queue_free()


## STAB-103-analog: geparkte VFX sind parentlos und werden bei Quit/Reset NICHT zuverlässig
## vom Tree mitgefreet → Orphans/Leak über Run-Grenzen. clear_pool() gibt alle geparkten Nodes
## frei und leert den Pool. free() (sofort) ist korrekt, da parentlos.
## Aufgerufen aus RunManager (persistentes Autoload) bei end_run/force_reset_run/_exit_tree.
static func clear_pool() -> void:
	for candidate: Object in _pool:
		if candidate is Node and is_instance_valid(candidate):
			(candidate as Node).free()
	_pool.clear()


## ─── Lifecycle ────────────────────────────────────────────────────────────

func _ready() -> void:
	if not _built:
		_build()
		_built = true
	_activate()


## Pool-Reuse-Path: _ready rennt nur einmal pro Node-Lifetime. Bei Reuse feuert _enter_tree
## erneut — hier den Burst neu zünden, damit recycelte VFX identisch zu frischen aussehen.
func _enter_tree() -> void:
	if _built:
		_activate()


## Baut Sprite-Konfig + Partikel EINMAL (Node-Lifetime). Sprite-Child stammt aus der Scene,
## CPUParticles2D wird hier als Kind angelegt.
func _build() -> void:
	_sprite = get_node_or_null("Sprite") as Sprite2D
	_particles = CPUParticles2D.new()
	_particles.one_shot = true
	_particles.emitting = false
	_particles.explosiveness = 0.92
	_particles.amount = 10
	_particles.lifetime = 0.35
	_particles.speed_scale = 1.0
	_particles.direction = Vector2(0.0, -1.0)
	_particles.spread = 180.0
	_particles.initial_velocity_min = 50.0
	_particles.initial_velocity_max = 160.0
	_particles.gravity = Vector2(0.0, 350.0)
	_particles.scale_amount_min = 2.5
	_particles.scale_amount_max = 5.5
	add_child(_particles)


## Reaktiviert das VFX für einen neuen Treffer: Sprite-Textur/-Fade frisch, Partikel-Burst
## neu zünden, Lifetime-Coroutine mit aktuellem Token starten.
func _activate() -> void:
	_active = true
	visible = true
	## Token einfrieren: nur DIESE Coroutine darf später mit genau diesem Wert parken.
	var token := _generation
	if _sprite:
		var tex: Texture2D = _get_cached_texture(_enemy_category)
		if tex:
			_sprite.texture = tex
			var max_dim := maxf(float(tex.get_width()), float(tex.get_height()))
			_sprite.scale = Vector2.ONE * (_TARGET_VFX_SIZE / max_dim)
		_sprite.modulate = Color(1.0, 1.0, 1.0, _override_alpha)
		## Alten Fade-Tween killen, bevor ein neuer das modulate mutiert (sonst Fight).
		_kill_fade_tween()
		_fade_tween = create_tween()
		_fade_tween.tween_property(_sprite, "modulate:a", 0.0, 0.15)
	if _particles:
		_particles.color = Color(_override_color.r, _override_color.g, _override_color.b, _override_alpha)
		## restart() zündet den one_shot-Burst neu (emitting=true intern).
		_particles.restart()
	_run_lifetime(token)


## Lifetime-Coroutine: nach _LIFETIME parken — aber NUR wenn das eingefrorene Token noch dem
## aktuellen entspricht UND das VFX noch aktiv ist. Sonst wurde zwischenzeitlich re-acquiret/
## geparkt → dieser stale Park-Versuch wird verworfen (kein Flicker/vorzeitiges Parken).
func _run_lifetime(token: int) -> void:
	await get_tree().create_timer(_LIFETIME).timeout
	if not is_instance_valid(self):
		return
	if not _active or token != _generation:
		return
	release_to_pool()


## ─── Textur-Cache ─────────────────────────────────────────────────────────

## R5-VFX-01: liefert die Impact-Textur für eine enemy_category aus dem statischen Cache.
## ResourceLoader.exists()-Check + load() laufen nur beim ersten Miss pro Kategorie; danach
## reiner Dictionary-Read. Cache-Key = enemy_category (-1 für "kein Eintrag" == Default-Pfad).
static func _get_cached_texture(enemy_category: int) -> Texture2D:
	if _tex_cache.has(enemy_category):
		return _tex_cache[enemy_category]
	var path: String = _CAT_TEXTURES.get(enemy_category, _DEFAULT_TEXTURE)
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path)
	_tex_cache[enemy_category] = tex
	return tex


## ─── Tween-Helfer ────────────────────────────────────────────────────────

func _kill_fade_tween() -> void:
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = null
