class_name ImpactVFX
extends Node2D
## Impact-Treffer-VFX: Sprite-Fade + Partikel-Burst pro Treffer.
## Optimized: hard active cap (32) + CPUParticles2D active cap (18) + offscreen cull +
## z_index=4096 sprite batching + static pool + texture cache.

var _override_color: Color = Color(1.0, 0.55, 0.1)
var _override_alpha: float = 1.0
var _enemy_category: int = -1

const _CAT_TEXTURES: Dictionary = {
	0: "res://assets/sfx/vfx_hit_blood.png",
	1: "res://assets/sfx/vfx_bzzt.png",
	2: "res://assets/sfx/vfx_hit_slime.png",
}
const _DEFAULT_TEXTURE := "res://assets/sfx/vfx_explosion.png"
const _TARGET_VFX_SIZE := 72.0
const _LIFETIME := 0.42
const _SPRITE_FADE_DUR: float = 0.15

const _POOL_MAX_SIZE: int = 48
const _MAX_ACTIVE: int = 32
const _MAX_PARTICLE_ACTIVE: int = 18

static var _pool: Array = []
static var _active_count: int = 0
static var _particle_active_count: int = 0
static var _tex_cache: Dictionary = {}

var _sprite: Sprite2D = null
var _particles: CPUParticles2D = null
var _built: bool = false
var _generation: int = 0
var _active: bool = false
var _counted_active: bool = false
var _counted_particle: bool = false
var _life_elapsed: float = 0.0


static func can_spawn() -> bool:
	if SettingsManager and SettingsManager.vfx_disabled():
		return false
	return _active_count < _MAX_ACTIVE


static func acquire(scene: PackedScene) -> ImpactVFX:
	var vfx: ImpactVFX = null
	while vfx == null and not _pool.is_empty():
		var candidate: Variant = _pool.pop_back()
		if is_instance_valid(candidate) and candidate is ImpactVFX:
			vfx = candidate as ImpactVFX
	if vfx == null:
		vfx = scene.instantiate() as ImpactVFX
	return vfx


func configure(color: Color, alpha: float, enemy_category: int) -> void:
	_override_color = color
	_override_alpha = alpha
	_enemy_category = enemy_category


func _release_counters() -> void:
	if _counted_active:
		_counted_active = false
		_active_count = maxi(0, _active_count - 1)
	if _counted_particle:
		_counted_particle = false
		_particle_active_count = maxi(0, _particle_active_count - 1)


func release_to_pool() -> void:
	_generation += 1
	_active = false
	_release_counters()
	set_process(false)
	if _particles:
		_particles.emitting = false
	visible = false
	if get_parent():
		get_parent().remove_child(self)
	if _pool.size() < _POOL_MAX_SIZE:
		_pool.append(self)
	else:
		queue_free()


static func clear_pool() -> void:
	_active_count = 0
	_particle_active_count = 0
	for candidate: Variant in _pool:
		if is_instance_valid(candidate) and candidate is Node:
			(candidate as Node).free()
	_pool.clear()


func _ready() -> void:
	z_as_relative = false
	z_index = 4092
	if not _built:
		_build()
		_built = true
	_activate()


func _enter_tree() -> void:
	if _built:
		_activate()


func _exit_tree() -> void:
	_release_counters()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_release_counters()


func _build() -> void:
	_sprite = get_node_or_null("Sprite") as Sprite2D
	if _sprite:
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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


func _activate() -> void:
	if (SettingsManager and SettingsManager.vfx_disabled()) or _override_alpha <= 0.001 or _active_count >= _MAX_ACTIVE:
		_active = false
		_release_counters()
		visible = false
		if _particles:
			_particles.emitting = false
		set_process(false)
		call_deferred("release_to_pool")
		return
	_active = true
	if not _counted_active:
		_counted_active = true
		_active_count += 1
	_life_elapsed = 0.0
	visible = true
	if _sprite:
		var tex: Texture2D = _get_cached_texture(_enemy_category)
		if tex:
			_sprite.texture = tex
			var max_dim := maxf(1.0, maxf(float(tex.get_width()), float(tex.get_height())))
			_sprite.scale = Vector2.ONE * (_TARGET_VFX_SIZE / max_dim)
		_sprite.modulate = Color(1.0, 1.0, 1.0, _override_alpha)
		_sprite.visible = true
	if _particles:
		if _particle_active_count < _MAX_PARTICLE_ACTIVE:
			if not _counted_particle:
				_counted_particle = true
				_particle_active_count += 1
			_particles.visible = true
			_particles.color = Color(_override_color.r, _override_color.g, _override_color.b, _override_alpha)
			_particles.restart()
		else:
			_particles.emitting = false
			_particles.visible = false
	set_process(true)


func _process(delta: float) -> void:
	if not _active:
		set_process(false)
		return
	_life_elapsed += delta
	if _sprite and _sprite.visible:
		if _life_elapsed >= _SPRITE_FADE_DUR:
			_sprite.modulate.a = 0.0
			_sprite.visible = false
			if not _counted_particle:
				release_to_pool()
				return
		else:
			_sprite.modulate.a = _override_alpha * (1.0 - _life_elapsed / _SPRITE_FADE_DUR)
	if _life_elapsed >= _LIFETIME:
		release_to_pool()


static func _get_cached_texture(enemy_category: int) -> Texture2D:
	if _tex_cache.has(enemy_category):
		return _tex_cache[enemy_category]
	var path: String = _CAT_TEXTURES.get(enemy_category, _DEFAULT_TEXTURE)
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path)
	_tex_cache[enemy_category] = tex
	return tex
