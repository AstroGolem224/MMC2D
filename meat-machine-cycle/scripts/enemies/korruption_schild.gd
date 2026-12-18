class_name KorruptionSchild
extends EnemyBase
## Schutz-Sphaere der Korruption (Biom 09, P1). Orbitiert den Boss; solange >=1 Schild
## lebt, ist der Boss stark schadensreduziert (Boss setzt special_damage_multiplier).
## Bei Treffern blitzt das Schild ueber shield_hit_flash.gdshader fuer exakt 2 Frames
## (0.03s) in reinem, dithered Weiss auf — sofortiger Schadens-Impact.
##
## Erbt von EnemyBase fuer die Schadens-Pipeline (Hurtbox->HealthComponent, Crit,
## DamageNumber, HP-Bar). Stirbt OHNE Loot/XP (kein echter Kill) — _on_died ohne super().

signal shield_destroyed

const _HIT_FLASH_SHADER := preload("res://assets/shaders/shield_hit_flash.gdshader")
## 2 Frames @ 60 fps = exakt 0.03s reines Weiss.
const FLASH_FRAMES_SECONDS: float = 0.03

var boss_ref: Node2D = null
var orbit_angle: float = 0.0
var orbit_radius: float = 95.0
var orbit_speed: float = 1.4  # rad/s
var _flash_mat: ShaderMaterial = null
var _destroyed: bool = false


func _ready() -> void:
	super._ready()
	add_to_group("boss_shield")
	## enemy_data ist null → EnemyBase skaliert die Schild-HP nicht mit der Difficulty/Koop.
	## Hier konsistent nachziehen (sonst bleiben Schilde 220 HP, während alles andere skaliert).
	if health_component:
		var hp_mult: float = RunManager.enemy_hp_multiplier if RunManager else 1.0
		if CoopManager and CoopManager.is_coop():
			hp_mult = float(CoopManager.run_state_value("enemy_hp_multiplier", hp_mult)) * CoopManager.hp_scale_factor()
		if not is_equal_approx(hp_mult, 1.0):
			health_component.set_max_hp(health_component.max_hp * hp_mult, true)
	if sprite and sprite is CanvasItem:
		_flash_mat = ShaderMaterial.new()
		_flash_mat.shader = _HIT_FLASH_SHADER
		(sprite as CanvasItem).material = _flash_mat


func setup(p_boss: Node2D, p_angle: float, p_radius: float = 95.0, p_speed: float = 1.4) -> void:
	boss_ref = p_boss
	orbit_angle = p_angle
	orbit_radius = p_radius
	orbit_speed = p_speed


## Orbit ersetzt das EnemyBase-Movement vollstaendig (KEIN super() — Knockback/Chase
## wuerden den deterministischen Kreis stoeren). y-Sort/NaN-Guard sitzt in _notification.
func _physics_process(delta: float) -> void:
	if CoopManager._active and not is_multiplayer_authority():
		return
	if not is_instance_valid(boss_ref):
		if CoopManager.is_coop() and CoopManager.is_host() and is_inside_tree():
			rpc("_rpc_die")
		queue_free()
		return
	orbit_angle += orbit_speed * delta
	global_position = boss_ref.global_position + Vector2(cos(orbit_angle), sin(orbit_angle)) * orbit_radius


## I-Frame-Blink: reines, dithered Weiss fuer exakt 2 Frames (0.03s) statt des
## 0.12s-Modulate-Flashs aus EnemyBase.
func _flash_white() -> void:
	if not _flash_mat or not is_inside_tree():
		return
	if SettingsManager and SettingsManager.get_reduced_motion():
		return
	var tree := get_tree()
	if not tree:
		return
	_flash_mat.set_shader_parameter("flash", 1.0)
	var t := tree.create_timer(FLASH_FRAMES_SECONDS)
	t.timeout.connect(func() -> void:
		if is_instance_valid(self) and _flash_mat:
			_flash_mat.set_shader_parameter("flash", 0.0)
	)


## Kein Aufruf der Basis-Sterbelogik: ein Schild ist kein Kill — kein Scrap/XP/Meatcoin/VFX.
func _on_died() -> void:
	if _destroyed:
		return
	_destroyed = true
	if CoopManager.is_coop() and CoopManager.is_host() and is_inside_tree():
		rpc("_rpc_die")
	shield_destroyed.emit()
	queue_free()
