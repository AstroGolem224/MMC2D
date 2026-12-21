## enemy_base.gd
## Basis für alle Gegner. Nutzt HealthComponent + Hurtbox.
## Spezifisches Verhalten über State Machine oder AI-Behavior-Nodes.
##
## Abhängigkeiten: HealthComponent (optional), Hurtbox (optional), Sprite (optional), EnemyData (export).
## Wird als Root-Node für Gegner-Szenen verwendet; erwartet Kind-Nodes mit den genannten Namen.
## In Gruppe "enemy" für globale Abfragen; nutzt EventBus.enemy_killed/scrap_gained.

class_name EnemyBase
extends CharacterBody2D

enum EnemyCategory { HUMAN, ROBOT, MIX }

const _DEATH_VFX          := preload("res://scenes/vfx/death_explosion.tscn")
const _SPLATTER_MEAT      := preload("res://scenes/vfx/death_splatter_meat.tscn")
const _SPLATTER_MACHINE   := preload("res://scenes/vfx/death_splatter_machine.tscn")
const _SPLATTER_MIX       := preload("res://scenes/vfx/death_splatter_mix.tscn")
const _DEATH_SOUND_FALLBACK := preload("res://assets/sfx/enemies/enemy_death.wav")

@export var enemy_data: EnemyData
@export var enemy_category: EnemyCategory = EnemyCategory.HUMAN

## Tod-Sounds pro Kategorie. Werden im Inspector oder per EnemyData zugewiesen.
## Bleibt leer bis Audio-Assets vorliegen — kein Sound wenn null.
@export var death_sound_human: AudioStream
@export var death_sound_robot: AudioStream
@export var death_sound_mix: AudioStream

var target: Node2D
## Exklusiver Slot des Status-Systems (WEAKENED/MARKED etc.) — Bosse schreiben
## hier NICHT mehr rein (SWARM-BUG-05), sonst zerstört ein Status-Expiry die
## Boss-Invulnerabilität/DR (Clamp auf 1.0) und umgekehrt.
var incoming_damage_multiplier: float = 1.0
## SWARM-BUG-05: Eigener Slot für Boss-Specials (Phasen-Invuln = 0.0, DR < 1.0).
## Stackt multiplikativ mit incoming_damage_multiplier und aura_damage_multiplier.
var special_damage_multiplier: float = 1.0
## Separater DR-Faktor für externe Auren (z.B. Server-Boss Verbund-Aura). Stackt
## multiplikativ mit incoming_damage_multiplier (das Specials für Invuln auf 0 setzen).
var aura_damage_multiplier: float = 1.0
var move_speed_multiplier: float = 1.0
## SWARM-BUG-05: Phasen-Speed der Bosse — eigener Slot, damit ein SLOW-Expiry
## (clampt move_speed_multiplier auf max 1.0) den Phasen-Boost nicht löscht.
## Wird in den Movement-States multiplikativ mit move_speed_multiplier verrechnet.
var phase_speed_multiplier: float = 1.0
## Bosse durchlaufen Decorations (kein Hard-Block → kein Einklemmen zwischen Objekten),
## werden dabei aber auf 50% gebremst. Eigener Slot, damit weder das Status-SLOW-System
## (move_speed_multiplier) noch der Phasen-Boost (phase_speed_multiplier) ihn ueberschreiben.
## Wird in den Movement-States/Custom-Boss-Movement multiplikativ mit verrechnet.
var decoration_speed_multiplier: float = 1.0
## Globales Balance-Tuning (Matthias, 2026-07-07): ALLE Gegner-Schadensquellen +10%.
## Greift ueber den outgoing_damage_multiplier-Seed in _ready — Projektile, Specials,
## Charge-/Leap-Hitbox-States UND (seit Playtest 20.07.26) der normale Kontaktschaden
## multiplizieren alle damit.
## Bekannte Luecke (wie beim Time-Scaling dokumentiert): hartkodierte take_damage-
## Aufrufe ohne outgoing_damage_multiplier.
const GLOBAL_DAMAGE_TUNING: float = 1.1
## Kontakt-Hitboxen muessen GROESSER sein als die Body-Collision. Sonst haelt die
## Physik den Spieler ausserhalb der Hitbox und der Gegner macht NIE Kontaktschaden.
## Playtest 20.07.26: Abteilungsleiter hatte Body r44 gegen Hitbox r22 — bei einer
## Spieler-Hurtbox von 22x30 (halbe Breite 11) war die Hitbox voellig unerreichbar,
## einzige Treffer kamen durch Charge-Penetration. Das Muster steckte in 12 Boss-Scripts.
## Margin = halbe Spieler-Hurtbox (11) + Slack.
const CONTACT_HITBOX_MARGIN: float = 16.0
var outgoing_damage_multiplier: float = 1.0
## Zeit-Scaling: aktuell auf HP/Kontaktschaden angewandter Faktor. apply_time_scale()
## korrigiert relativ hierzu (idempotent + race-sicher gegen Spawn-Stempel vs. Minuten-Tick).
var _applied_time_scale: float = 1.0
var can_attack: bool = true
var armor: float = 0.0
var _difficulty_mult: float = 1.0
var _status_component: StatusEffectComponent = null
var knockback_velocity: Vector2 = Vector2.ZERO
## Letzte finite Position für den zentralen NaN-Guard in _notification (Bug #42).
var _last_valid_pos: Vector2 = Vector2.ZERO

var _hp_bar_bg: ColorRect
var _hp_bar_fill: ColorRect
var _hp_bar_visible: bool = false
var _hp_bar_ratio: float = 1.0
var _hp_bar_color: Color = Color(0.85, 0.15, 0.1, 0.9)
var _hp_bar_registered: bool = false
var _pixel_shadow: PixelShadow = null
var _flash_tween: Tween
var _last_hit_source: Node = null
var last_hit_was_crit: bool = false
var _stun_timer: Timer = null
# Größen so gewählt, dass sie über dem Sprite schweben ohne zu stören
const HP_BAR_WIDTH: float = 24.0
const HP_BAR_HEIGHT: float = 3.0
const HP_BAR_OFFSET_Y: float = -18.0
## Scrap-Drop Bereich (min, max) — Balance: 1-3 pro Standard-Gegner
const SCRAP_DROP_MIN: int = 1
const SCRAP_DROP_MAX: int = 3
## XP-Gem Schwellwerte nach Gegner-MaxHP
const GEM_THRESHOLD_BOSS: float = 200.0
const GEM_THRESHOLD_TANKY: float = 50.0

@onready var health_component: HealthComponent = get_node_or_null("HealthComponent")
@onready var hurtbox: Hurtbox = get_node_or_null("Hurtbox")
@onready var sprite: Node = get_node_or_null("Sprite") if get_node_or_null("Sprite") != null else get_node_or_null("Sprite2D")


func _enter_tree() -> void:
	# Koop: Gegner sind host-authoritativ (Server/Peer 1) — der Host simuliert die AI,
	# Clients rendern die host→client replizierte Position. recursive=true (Default) erfasst
	# den MultiplayerSynchronizer. Im SP (is_coop()==false) komplett übersprungen → SP-sicher.
	if CoopManager.is_coop():
		set_multiplayer_authority(1)


## R2-STAB-02: Sicheres Einhängen in die aktive Szene. Während threaded Szenenwechseln ist
## current_scene kurz null → add_child würde crashen. Liefert false (und gibt child frei),
## wenn kein Ziel da ist; der Aufrufer bricht dann NUR diesen einen Spawn/Attack-Tick ab —
## NICHT die AI/State-Machine.
static func spawn_into_scene(tree: SceneTree, child: Node) -> bool:
	# R3-STAB-01: delegiert an den generischen SceneHelper (gleiche Null-Guard-Logik,
	# jetzt zentral fuer Waffen/Zonen/Passives/Gegner).
	return SceneHelper.spawn_into_scene(tree, child)


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	# Guard against enemy scenes leaving default collision_layer = 1 (World), which causes
	# double-hits on piercing projectiles and solid enemy-vs-enemy wall collisions.
	if collision_layer == 1:
		collision_layer = 1 << 2
	if is_finite(global_position.x) and is_finite(global_position.y):
		_last_valid_pos = global_position
		_last_finite_position = global_position
		z_index = clampi(int(global_position.y * 0.25), -4095, 4096)
	add_to_group("enemy")
	z_as_relative = false
	set_notify_transform(true)
	# R5-PHYS-01: Separation-Steering muss NACH dem State-Machine-Kind laufen (das setzt
	# velocity frisch und ruft move_and_slide() noch im selben Physics-Tick auf) — sonst
	# ueberschreibt der State die Positions-Korrektur sofort wieder. process_physics_priority
	# ist global ueber den gesamten Baum sortiert (nicht nur Geschwister): hoehere Zahl =
	# spaeter im selben Tick, unabhaengig von Parent/Child. StateMachine bleibt auf Default 0.
	set_physics_process_priority(1)
	# PERF-207 (MEM-5): HP-Bar (2 ColorRects) wird NICHT mehr am Spawn erzeugt,
	# sondern lazy beim ersten Schaden via _ensure_hp_bar() — verteilt Alloc-Spike
	# beim Wave-Spawn (MAX_ENEMIES gleichzeitig).
	if SettingsManager:
		_difficulty_mult = SettingsManager.get_difficulty_mult()
	if CoopManager.is_coop():
		# M4-D.1: Im Koop gecachten Host-Run-State nutzen (RunManager ist per-Instanz,
		# auf Clients nicht repliziert → lokaler RunManager hat nur Default-Werte).
		outgoing_damage_multiplier = CoopManager.run_state_value("enemy_damage_multiplier", 1.0)
		var _bonus: float = CoopManager.run_state_value("biome_damage_bonus", 0.0)
		if _bonus > 0.0:
			var _base: float = enemy_data.damage_on_contact if enemy_data and enemy_data.damage_on_contact > 0.0 else 8.0
			outgoing_damage_multiplier *= (_base + _bonus) / _base
	elif RunManager:
		outgoing_damage_multiplier = RunManager.enemy_damage_multiplier
		var _bonus: float = RunManager.biome_damage_bonus
		if _bonus > 0.0:
			var _base: float = enemy_data.damage_on_contact if enemy_data and enemy_data.damage_on_contact > 0.0 else 8.0
			outgoing_damage_multiplier *= (_base + _bonus) / _base
	outgoing_damage_multiplier *= GLOBAL_DAMAGE_TUNING
	if health_component:
		# GD-REV P1.2 / ADR-2: Difficulty steckt bereits zentral in RunManager.enemy_hp_multiplier.
		# _difficulty_mult NICHT erneut auf HP anwenden (sonst diff_mult quadratisch).
		# M4-D.1: Im Koop gecachten Host-Run-State nutzen (Host+Client identische Gegner-HP).
		var arena_hp_mult: float
		if CoopManager.is_coop():
			arena_hp_mult = CoopManager.run_state_value("enemy_hp_multiplier", 1.0)
		else:
			arena_hp_mult = RunManager.enemy_hp_multiplier if RunManager else 1.0
		var coop_hp_mult: float = CoopManager.hp_scale_factor() if CoopManager.is_coop() else 1.0
		if enemy_data:
			health_component.set_max_hp(enemy_data.max_health * arena_hp_mult * coop_hp_mult, true)
		health_component.died.connect(_on_died)
		health_component.health_changed.connect(_on_health_changed)
	if hurtbox:
		hurtbox.hit_received.connect(_on_hit_received)
	_sync_contact_hitbox()
	_find_player()
	var _shadows := PixelShadow.attach_all_for_enemy(self)
	if _shadows.size() == 1:
		_pixel_shadow = _shadows[0]
	_sep_phase = get_instance_id() % _SEPARATION_STAGGER_TICKS
	# Zeit-Scaling: aktuellen Time-Pressure-Faktor nach dem vollständigen _ready-Chain
	# anwenden. call_deferred läuft NACH etwaigen Boss-HP-Overrides (set_max_hp nach
	# super._ready()) → erfasst Normal-Gegner UND Bosse uniform, ohne Boss-Script-Edits.
	call_deferred("_apply_spawn_time_scale")
	call_deferred("_sync_perf_flags")
	# PERF-207 (MEM-5): StatusEffectComponent wird NICHT mehr am Spawn erzeugt,
	# sondern lazy beim ersten apply_status() via _ensure_status_component().
	# Alle Reader prüfen bereits auf null (short-circuit / is_instance_valid).


## Bitmask of lifecycle methods overridden by subclasses strictly above EnemyBase:
## bit 1 = _process, bit 2 = _physics_process, bit 4 = _notification.
static var _script_override_cache: Dictionary = {}


static func _get_script_override_mask(scr: Script) -> int:
	if scr == null:
		return 7
	var cached = _script_override_cache.get(scr, -1)
	if cached != -1:
		return int(cached)
	var mask: int = 0
	var cur: Script = scr
	while cur != null and cur.get_base_script() != null:
		var src: String = cur.source_code
		if src.is_empty():
			# Stripped bytecode export fallback: assume overrides exist to stay 100% safe.
			mask = 7
			break
		for raw_line in src.split("\n"):
			if not raw_line.begins_with("func "):
				continue
			var fn_sig: String = raw_line.substr(5)
			if fn_sig.begins_with("_process("):
				mask |= 1
			elif fn_sig.begins_with("_physics_process("):
				mask |= 2
			elif fn_sig.begins_with("_notification("):
				mask |= 4
		cur = cur.get_base_script()
	_script_override_cache[scr] = mask
	return mask


func _sync_perf_flags() -> void:
	if not is_inside_tree():
		return
	_deco_passthrough_cached = _wants_decoration_passthrough()
	_wants_sep_cached = _wants_separation_steering()
	_auto_flip_sprite = sprite != null and ("flip_h" in sprite) and not ("default_flip_h" in sprite)
	_perf_flags_synced = true
	# Introspect overrides once per subclass script so ALL non-overriding non-boss subclasses
	# (not only direct EnemyBase instances) benefit from _process disable + child consolidation.
	var mask: int = _get_script_override_mask(get_script())
	var overrides_proc: bool = (mask & 1) != 0
	var overrides_phys: bool = (mask & 2) != 0
	var overrides_notif: bool = (mask & 4) != 0
	if not overrides_proc and not overrides_phys and not _deco_passthrough_cached:
		set_process(false)
	if not overrides_phys:
		if not overrides_notif:
			_inline_z_sort = true
			set_notify_transform(false)
		var sm := get_node_or_null("StateMachine") as StateMachine
		if sm != null and sm.is_physics_processing():
			sm.external_physics_driver = true
			sm.set_physics_process(false)
			_driven_sm = sm
			if not sm.tree_exiting.is_connected(_on_driven_sm_exiting):
				sm.tree_exiting.connect(_on_driven_sm_exiting, CONNECT_ONE_SHOT)
		if sprite != null and sprite.has_method(&"step_anim") and sprite.is_physics_processing():
			sprite.set_physics_process(false)
			_driven_sprite = sprite
			if not sprite.tree_exiting.is_connected(_on_driven_sprite_exiting):
				sprite.tree_exiting.connect(_on_driven_sprite_exiting, CONNECT_ONE_SHOT)


var _super_phys_perf_promoted: bool = false


func _promote_super_phys_perf_flags() -> void:
	_super_phys_perf_promoted = true
	var mask: int = _get_script_override_mask(get_script())
	if (mask & 1) == 0 and not _deco_passthrough_cached:
		set_process(false)
	if (mask & 4) == 0 and not _inline_z_sort:
		_inline_z_sort = true
		set_notify_transform(false)
	if _driven_sprite == null and sprite != null and sprite.has_method(&"step_anim") and sprite.is_physics_processing():
		sprite.set_physics_process(false)
		_driven_sprite = sprite
		if not sprite.tree_exiting.is_connected(_on_driven_sprite_exiting):
			sprite.tree_exiting.connect(_on_driven_sprite_exiting, CONNECT_ONE_SHOT)


func _on_driven_sm_exiting() -> void:
	_driven_sm = null


func _on_driven_sprite_exiting() -> void:
	_driven_sprite = null


## Kontakt-Hitbox-Schaden zentral aus enemy_data (= CSV) speisen, statt ihn pro
## Szene hartzucodieren. So ist die CSV die EINE Balancing-Stellschraube; die
## Szenen-Werte sind nur noch Fallback (werden hier überschrieben). Charge-/
## Spezial-States, die _hitbox.damage dynamisch setzen, überschreiben das später.
func _sync_contact_hitbox() -> void:
	if not enemy_data or enemy_data.damage_on_contact <= 0.0:
		return
	var hb := get_node_or_null("Hitbox")
	if hb and "damage" in hb:
		# Playtest 20.07.26: Der Kontakt-Pfad nutzte frueher NUR GLOBAL_DAMAGE_TUNING.
		# Damit wirkten RunManager.enemy_damage_multiplier und biome_damage_bonus auf
		# Kontaktschaden ueberhaupt nicht — spaetere Biome fuehlten sich schwaecher an
		# als das Startbiom. outgoing_damage_multiplier enthaelt das Tuning bereits
		# (Seed in _ready), also kein Double-Dip.
		hb.damage = enemy_data.damage_on_contact * outgoing_damage_multiplier


## Boss-Kontakt-Hitbox zur Laufzeit erzeugen. Boss-Szenen haben keinen Hitbox-Node,
## deshalb bauten 12 Boss-Scripts ihre eigene — jedes mit hartkodierter, zu kleiner
## Groesse (siehe CONTACT_HITBOX_MARGIN). Zentral hier, damit Groesse, Offset, Naming
## und Schaden an EINER Stelle stimmen.
##
## Die Form wird aus der Body-Collision abgeleitet und um CONTACT_HITBOX_MARGIN
## aufgeblasen — inkl. deren `position`, damit Bosse mit versetztem Zentrum
## (Printer-Jam: Body sitzt 101px unter dem Origin) automatisch passen.
##
## Der Node heisst "Hitbox", damit apply_time_scale() ihn findet: vorher skalierte
## Time-Pressure den Boss-Kontaktschaden nicht mit (dokumentierte Limitation).
func _add_boss_hitbox(fallback_damage: float = 15.0, knockback: float = 200.0) -> void:
	var hb := Hitbox.new()
	hb.name = "Hitbox"
	var base_dmg: float = fallback_damage
	if enemy_data and enemy_data.damage_on_contact > 0.0:
		base_dmg = enemy_data.damage_on_contact
	# outgoing_damage_multiplier enthaelt GLOBAL_DAMAGE_TUNING + Run-/Biom-Multiplikatoren.
	hb.damage = base_dmg * outgoing_damage_multiplier
	hb.knockback_force = knockback
	hb.source_is_player = false
	var col := CollisionShape2D.new()
	var body := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if body and body.shape:
		col.shape = _grow_shape(body.shape, CONTACT_HITBOX_MARGIN)
		col.position = body.position
	else:
		# Ohne Body-Collision keine Ableitung moeglich — konservativer Default.
		var fallback := CircleShape2D.new()
		fallback.radius = 40.0
		col.shape = fallback
	hb.add_child(col)
	add_child(hb)


## Kopiert eine Collision-Form und vergroessert sie um `margin` nach allen Seiten.
## Kopie statt In-Place, damit die geteilte Body-Shape-Resource unangetastet bleibt.
func _grow_shape(src: Shape2D, margin: float) -> Shape2D:
	if src is CircleShape2D:
		var c := CircleShape2D.new()
		c.radius = (src as CircleShape2D).radius + margin
		return c
	if src is RectangleShape2D:
		var r := RectangleShape2D.new()
		r.size = (src as RectangleShape2D).size + Vector2(margin, margin) * 2.0
		return r
	if src is CapsuleShape2D:
		var cap := CapsuleShape2D.new()
		cap.radius = (src as CapsuleShape2D).radius + margin
		cap.height = (src as CapsuleShape2D).height + margin * 2.0
		return cap
	# Unbekannte Form: Duplikat ohne Margin ist besser als gar keine Hitbox.
	return src.duplicate() as Shape2D


## Zeit-Scaling (Time Pressure): bringt HP (max+current) und Kontaktschaden auf das
## Ziel-Niveau `target_mult` (= RunManager.enemy_time_scale_mult). Idempotent: korrigiert
## relativ zum bereits angewandten Faktor → race-sicher gegen gleichzeitigen
## Spawn-Stempel + Minuten-Tick, und mehrfacher Aufruf mit gleichem Ziel ist No-op.
func apply_time_scale(target_mult: float) -> void:
	if target_mult <= 0.0 or _applied_time_scale <= 0.0 or is_equal_approx(target_mult, _applied_time_scale):
		return
	var correction: float = target_mult / _applied_time_scale
	_applied_time_scale = target_mult
	if is_instance_valid(health_component):
		health_component.max_hp *= correction
		health_component.current_hp *= correction
		if is_in_group("boss") and EventBus:
			EventBus.boss_hp_changed.emit(health_component.current_hp, health_component.max_hp)
	var hb := get_node_or_null("Hitbox")
	if hb and "damage" in hb:
		hb.damage *= correction


## Deferred am Spawn: liest den aktuellen Time-Pressure-Faktor (SP: RunManager;
## Koop: gecachter Host-run_state, identisch auf allen Peers) und stempelt diesen
## Gegner darauf. Bei Faktor 1.0 (Biom-Start) ein No-op.
func _apply_spawn_time_scale() -> void:
	if not is_inside_tree():
		return
	var t: float
	if CoopManager.is_coop():
		t = CoopManager.run_state_value("enemy_time_scale_mult", 1.0)
	elif RunManager:
		t = RunManager.enemy_time_scale_mult
	else:
		t = 1.0
	apply_time_scale(t)


## Für Split/Klon-Bosse, die ihre eigene HP NEU auf einen NATUR-Wert (un-skaliert) setzen:
## Baseline auf 1.0 zurücksetzen und den aktuellen Time-Pressure-Faktor frisch anwenden,
## damit die überlebende Hälfte nicht mit veraltetem _applied_time_scale unter-skaliert.
func resync_time_scale_from_natural() -> void:
	_applied_time_scale = 1.0
	_apply_spawn_time_scale()


func _exit_tree() -> void:
	if _hp_bar_registered:
		EnemyHealthBarOverlay.unregister_enemy(self)
	if health_component:
		if health_component.died.is_connected(_on_died):
			health_component.died.disconnect(_on_died)
		if health_component.health_changed.is_connected(_on_health_changed):
			health_component.health_changed.disconnect(_on_health_changed)
	if hurtbox and hurtbox.hit_received.is_connected(_on_hit_received):
		hurtbox.hit_received.disconnect(_on_hit_received)


## Bug #22: NaN-Recovery — Boss/Gegner mit korrupter Position (z.B. .normalized()
## auf Null-Vektor) wiederherstellen, bevor move_and_slide sie unsichtbar macht.
var _last_finite_position: Vector2 = Vector2.ZERO
var _sep_phase: int = 0
var _wants_sep_cached: bool = true
var _auto_flip_sprite: bool = false
var _deco_passthrough_cached: bool = false
var _perf_flags_synced: bool = false
var _inline_z_sort: bool = false
var _driven_sm: StateMachine = null
var _driven_sprite: Node = null
var _stealth_probe_target_id: int = 0
var _stealth_probe_stats: CharacterStats = null
var _hit_flash_end_ms: int = 0
var _hit_flash_color: Color = Color(3.0, 3.0, 3.0, 1.0)
const _HIT_FLASH_MS: int = 120
var _micro_stun_end_ms: int = 0
var _impact_squash_end_ms: int = 0
var _impact_base_scale: Vector2 = Vector2.ONE
const _IMPACT_SQUASH_MS: int = 90
const _IMPACT_MAX_KNOCKBACK: float = 160.0
const _IMPACT_BOSS_KB_SCALE: float = 0.2


func is_hit_flashing() -> bool:
	return _hit_flash_end_ms > 0


## Zero-slowdown local impact replacement for global Engine.time_scale hit-stop:
## pauses only this non-boss enemy briefly (no Timer node), triggers a crisp flash,
## applies a zero-tween squash-and-stretch punch, and nudges it with capped knockback.
func apply_impact_punch(stun_ms: int = 45, kb_dir: Vector2 = Vector2.ZERO, kb_force: float = 0.0, is_crit_flash: bool = false) -> void:
	var now_ms := Time.get_ticks_msec()
	var is_boss := is_in_group("boss")
	if stun_ms > 0 and not is_boss:
		_micro_stun_end_ms = maxi(_micro_stun_end_ms, now_ms + stun_ms)
	if kb_force > 0.0 and kb_dir.length_squared() > 0.0001:
		var dir_n := kb_dir.normalized()
		if is_finite(dir_n.x) and is_finite(dir_n.y):
			var max_kb := _IMPACT_MAX_KNOCKBACK * (_IMPACT_BOSS_KB_SCALE if is_boss else 1.0)
			var applied_kb := minf(kb_force, max_kb)
			var next_vel := dir_n * applied_kb
			if next_vel.length_squared() > knockback_velocity.length_squared():
				knockback_velocity = next_vel
	if is_instance_valid(sprite):
		_hit_flash_color = Color(3.4, 2.8, 1.4, 1.0) if is_crit_flash else Color(3.0, 3.0, 3.0, 1.0)
		sprite.modulate = _hit_flash_color
		_hit_flash_end_ms = maxi(_hit_flash_end_ms, now_ms + _HIT_FLASH_MS)
		if not is_boss and sprite is Node2D and not (SettingsManager and SettingsManager.get_reduced_motion()):
			var sp2d := sprite as Node2D
			if _impact_squash_end_ms == 0:
				var sc := sp2d.scale
				if is_finite(sc.x) and is_finite(sc.y) and absf(sc.x) > 0.001 and absf(sc.y) > 0.001:
					_impact_base_scale = sc
				else:
					return
			_impact_squash_end_ms = maxi(_impact_squash_end_ms, now_ms + _IMPACT_SQUASH_MS)
			sp2d.scale = Vector2(_impact_base_scale.x * 1.22, _impact_base_scale.y * 0.80)


func _tick_impact_squash() -> void:
	if _impact_squash_end_ms == 0:
		return
	if not is_instance_valid(sprite) or not (sprite is Node2D):
		_impact_squash_end_ms = 0
		return
	var sp2d := sprite as Node2D
	var now_ms := Time.get_ticks_msec()
	if now_ms >= _impact_squash_end_ms:
		_impact_squash_end_ms = 0
		sp2d.scale = _impact_base_scale
		return
	var rem := clampf(float(_impact_squash_end_ms - now_ms) / float(_IMPACT_SQUASH_MS), 0.0, 1.0)
	var t := rem * rem
	sp2d.scale = Vector2(
		_impact_base_scale.x * (1.0 + 0.22 * t),
		_impact_base_scale.y * (1.0 - 0.20 * t)
	)


func _tick_hit_flash() -> void:
	if _hit_flash_end_ms == 0:
		return
	if not is_instance_valid(sprite):
		_hit_flash_end_ms = 0
		return
	var now_ms := Time.get_ticks_msec()
	var base_col := _status_component.get_current_tint() \
		if is_instance_valid(_status_component) else Color.WHITE
	if now_ms >= _hit_flash_end_ms:
		_hit_flash_end_ms = 0
		sprite.modulate = base_col
		return
	var rem := clampf(float(_hit_flash_end_ms - now_ms) / float(_HIT_FLASH_MS), 0.0, 1.0)
	sprite.modulate = base_col.lerp(_hit_flash_color, rem * rem)


func _physics_process(delta: float) -> void:
	if not _super_phys_perf_promoted and _perf_flags_synced:
		_promote_super_phys_perf_flags()
	var gpos := global_position
	if not is_finite(gpos.x) or not is_finite(gpos.y):
		push_warning("EnemyBase: NaN position detected on %s, restoring to %s" % [name, _last_finite_position])
		global_position = _last_finite_position
		gpos = _last_finite_position
		velocity = Vector2.ZERO
		knockback_velocity = Vector2.ZERO
	else:
		_last_finite_position = gpos
	if _hit_flash_end_ms > 0:
		_tick_hit_flash()
	if _impact_squash_end_ms > 0:
		_tick_impact_squash()
	# Koop-Remote: keine lokale Simulation (Knockback/Bewegung). Position/velocity kommen
	# vom Synchronizer (host→client). Auf dem Host (is_multiplayer_authority==true) läuft alles.
	# Der NaN-Guard oben + On-Screen-Visuals laufen immer (harmlos). Im SP greift dieser Guard nie.
	var is_remote_client := CoopManager._active and not is_multiplayer_authority()
	if not is_remote_client:
		var micro_stunned := false
		if _micro_stun_end_ms > 0:
			if Time.get_ticks_msec() >= _micro_stun_end_ms:
				_micro_stun_end_ms = 0
			else:
				micro_stunned = true
		if micro_stunned:
			if knockback_velocity != Vector2.ZERO:
				move_with_fast_path(knockback_velocity, delta, false)
				_apply_knockback(delta)
			else:
				velocity = Vector2.ZERO
		else:
			# Consolidated StateMachine step runs BEFORE knockback decay & separation steering
			# (identical order to StateMachine priority 0 -> EnemyBase priority 1, minus 1 VM dispatch/tick).
			if _driven_sm != null:
				_driven_sm.step_physics(delta)
			if knockback_velocity != Vector2.ZERO:
				_apply_knockback(delta)
			# R5-PHYS-01: Separation-Steering LAEUFT NACH move_and_slide() dieses Tick (siehe
			# process_physics_priority in _ready) — direkte Positions-Korrektur statt zweitem
			# move_and_slide()-Aufruf (kein doppelter Broadphase-Pass). Naechster Tick reagiert
			# normal auf Waende/Decorations via des Gegners eigenem move_and_slide().
			_apply_separation_steering(delta)
	var on_screen := is_on_screen_cached()
	if on_screen:
		if _inline_z_sort:
			var cur_y := global_position.y
			var new_z := clampi(int(cur_y * 0.25), -4095, 4096)
			if new_z != z_index:
				z_index = new_z
		if _driven_sprite != null:
			if (int(Engine.get_physics_frames()) & 1) == (_sep_phase & 1):
				_driven_sprite.step_anim(delta * 2.0)
		elif not is_remote_client:
			# R5-PHYS-01 bump von set_physics_process_priority(1) laesst dieses _physics_process
			# jetzt NACH Sprite-Kindern mit eigenem default_flip_h-Flip laufen (hover_loop_sprite.gd
			# etc.) statt davor — ohne "default_flip_h" in sprite wuerde dieser pauschale Fallback
			# deren praezisere Berechnung jeden Tick ueberschreiben (Bug: Bit-Siphon flog rueckwaerts).
			if _perf_flags_synced:
				if _auto_flip_sprite and absf(velocity.x) > 10.0:
					var next_flip := velocity.x < 0.0
					if sprite.flip_h != next_flip:
						sprite.flip_h = next_flip
						if _pixel_shadow != null and is_instance_valid(_pixel_shadow):
							_pixel_shadow.sync_flip(next_flip)
			elif sprite and "flip_h" in sprite and not ("default_flip_h" in sprite) and absf(velocity.x) > 10.0:
				var next_flip := velocity.x < 0.0
				if sprite.flip_h != next_flip:
					sprite.flip_h = next_flip
					if _pixel_shadow != null and is_instance_valid(_pixel_shadow):
						_pixel_shadow.sync_flip(next_flip)


## Decoration-Passthrough wird aus _process (Render-Frame) getrieben, NICHT aus
## _physics_process: (1) laeuft auch wenn ein Boss komplett festklemmt (velocity
## blockiert → kein Physics-Move, aber Render-Frames laufen weiter → Pass-through-
## Exception wird trotzdem gesetzt und loest die Klemme), (2) ueberlebt
## _physics_process-Overrides der Boss-Subklassen (die rufen selten super()) → ALLE
## Bosse sind abgedeckt, auch kuenftige, ohne Per-Boss-Edit. Frueher haengten 10
## bewegliche Bosse mit eigenem _physics_process ohne den Call → klemmten weiter.
func _process(delta: float) -> void:
	if _hit_flash_end_ms > 0:
		_tick_hit_flash()
	if _impact_squash_end_ms > 0:
		_tick_impact_squash()
	if CoopManager._active and not is_multiplayer_authority():
		return
	_update_boss_decoration_interaction(delta)


## Y-Sort: z_index bei jeder Position-Änderung updaten — funktioniert auch wenn
## Subklassen _physics_process/_process überschreiben ohne super() aufzurufen.
## Hier sitzt auch der zentrale NaN-Guard (Bug #42, Merger Megalith): degenerierte
## Knockback-/Richtungs-Mathematik macht die Position non-finite → Gegner rendert
## hinter den Tiles und der Fight stallt. Der Guard saß zuvor nur im Megalith-
## Script und wurde dort von einem Refactor überschrieben — zentral in der
## Notification überlebt er Subklassen-Umbauten und schützt ALLE Gegner.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		if not (is_finite(global_position.x) and is_finite(global_position.y)):
			global_position = _last_valid_pos   ## feuert erneut, dann mit finiter Position
			velocity = Vector2.ZERO
			knockback_velocity = Vector2.ZERO
			return
		_last_valid_pos = global_position
		var new_z := clampi(int(global_position.y * 0.25), -4095, 4096)
		if new_z != z_index:
			z_index = new_z


# ── R5-PHYS-01: Trash-Separation-Steering ──────────────────────────────────────
## Leichter Repulsionsvektor gegen die 2-3 naechsten Gegner, angewandt als Positions-
## Nudge NACH move_and_slide() (siehe process_physics_priority in _ready). Ersetzt die
## physische Enemy-Enemy-Kollision (collision_mask jetzt nur noch World fuer Trash,
## siehe .tscn-Aenderungen) — ohne dieses Steering wuerden Trash-Gegner sich ungebremst
## uebereinander stapeln.
##
## Kosten-Deckelung: EnemyQueryCache.get_enemy_nodes_2d() ist NICHT räumlich sortiert
## (Spawn-Reihenfolge), daher wuerde ein frueher Abbruch nach 3 gefundenen Nachbarn im
## Worst-Case (Gegner-Klumpen direkt am Spieler, s. bench_entity_density) trotzdem fast
## das komplette Array pro Gegner scannen = O(N^2)-artig, genau das Problem das dieser
## Fix beheben soll. Zwei Deckel dagegen: (1) _SEPARATION_MAX_SCAN begrenzt die Anzahl
## GEPRUEFTER Kandidaten pro Aufruf hart (nicht nur gefundene Nachbarn), (2) Round-Robin-
## Throttle via Engine.get_physics_frames() — jeder Gegner steuert nur an jedem
## _SEPARATION_STAGGER_TICKS.ten Tick, ueber get_instance_id() phasenversetzt verteilt,
## damit nicht alle Gegner im selben Frame rechnen. Ergebnis: O(N * scan_cap / stagger)
## amortisiert statt O(N^2) pro Tick.
const _SEPARATION_RADIUS: float = 52.0
const _SEPARATION_RADIUS_SQ: float = _SEPARATION_RADIUS * _SEPARATION_RADIUS
const _SEPARATION_MAX_NEIGHBORS: int = 3
const _SEPARATION_MAX_SCAN: int = 24        ## harte Obergrenze gepruefter Kandidaten/Aufruf
const _SEPARATION_STAGGER_TICKS: int = 4    ## nur jeder 4. Physics-Tick pro Gegner
const _SEPARATION_STRENGTH: float = 70.0    ## px/s Basis-Schubkraft (kompensiert Stagger-Luecke)
const _CAM_CULL_MARGIN: float = 160.0

static var _cam_cull_frame: int = -1
static var _cam_cull_valid: bool = false
static var _cam_min_x: float = -INF
static var _cam_max_x: float = INF
static var _cam_min_y: float = -INF
static var _cam_max_y: float = INF

static var _frame_player_tick: int = -1
static var _frame_player: Node2D = null
static var _frame_player_pos: Vector2 = Vector2.ZERO
static var _frame_player_stats: CharacterStats = null
static var _frame_player_hc: HealthComponent = null
static var _frame_player_alive: bool = false

var _on_screen_tick: int = -1
var _on_screen_val: bool = true


static func clear_frame_caches() -> void:
	_cam_cull_frame = -1
	_cam_cull_valid = false
	_frame_player_tick = -1
	_frame_player = null
	_frame_player_pos = Vector2.ZERO
	_frame_player_stats = null
	_frame_player_hc = null
	_frame_player_alive = false


static func _refresh_frame_player_cache(pf: int) -> void:
	if pf == _frame_player_tick:
		return
	_frame_player_tick = pf
	var p: Node2D = PlayerQueryCache.get_player() if PlayerQueryCache else null
	if p != null and is_instance_valid(p) and not p.is_queued_for_deletion():
		_frame_player = p
		_frame_player_pos = p.global_position
		if p is CharacterController:
			var cc := p as CharacterController
			_frame_player_stats = cc.stats
			_frame_player_hc = cc.health_component if is_instance_valid(cc.health_component) else null
			_frame_player_alive = (_frame_player_hc == null or not _frame_player_hc.is_dead)
		else:
			var raw_st = p.get("stats")
			_frame_player_stats = raw_st as CharacterStats if raw_st is CharacterStats else null
			var raw_hc: Variant = p.get("health_component")
			if is_instance_valid(raw_hc) and raw_hc is HealthComponent:
				_frame_player_hc = raw_hc as HealthComponent
				_frame_player_alive = not _frame_player_hc.is_dead
			else:
				_frame_player_hc = null
				_frame_player_alive = not (is_instance_valid(raw_hc) and bool(raw_hc.get("is_dead")))
	else:
		_frame_player = null
		_frame_player_pos = Vector2.ZERO
		_frame_player_stats = null
		_frame_player_hc = null
		_frame_player_alive = false


func _get_target_pos_fast(t: Node2D) -> Vector2:
	var pf := int(Engine.get_physics_frames())
	if pf != _frame_player_tick:
		_refresh_frame_player_cache(pf)
	if t == _frame_player:
		return _frame_player_pos
	return t.global_position


## Shared O(1) camera frustum check refreshed once per physics tick across all enemies.
## Adapts automatically to any viewport aspect ratio (incl. 32:9 ultrawide) and Camera2D zoom;
## returns true when no Camera2D is active (e.g. headless unit tests).
func is_on_screen_cached() -> bool:
	var f := int(Engine.get_physics_frames())
	if f == _on_screen_tick:
		return _on_screen_val
	_on_screen_tick = f
	if f != _cam_cull_frame:
		_cam_cull_frame = f
		_cam_cull_valid = false
		var vp := get_viewport()
		if vp != null:
			var cam := vp.get_camera_2d()
			if cam != null:
				var vp_sz := vp.get_visible_rect().size
				var hw := (vp_sz.x * 0.5) / maxf(0.1, cam.zoom.x) + _CAM_CULL_MARGIN
				var hh := (vp_sz.y * 0.5) / maxf(0.1, cam.zoom.y) + _CAM_CULL_MARGIN
				var c := cam.get_screen_center_position()
				_cam_min_x = c.x - hw
				_cam_max_x = c.x + hw
				_cam_min_y = c.y - hh
				_cam_max_y = c.y + hh
				_cam_cull_valid = true
	if not _cam_cull_valid:
		_on_screen_val = true
		return true
	var p := global_position
	_on_screen_val = p.x >= _cam_min_x and p.x <= _cam_max_x and p.y >= _cam_min_y and p.y <= _cam_max_y
	return _on_screen_val


## Nur normale Trash-Gegner separieren — Bosse/Elites behalten ihr bisheriges
## (fehlendes) Steering, ihre Kollisions-Situation ist unveraendert (mask=5 bleibt).
func _wants_separation_steering() -> bool:
	if is_in_group("boss"):
		return false
	if enemy_data and enemy_data.is_elite:
		return false
	return true


func _apply_separation_steering(_delta: float) -> void:
	if _perf_flags_synced:
		if not _wants_sep_cached:
			return
	elif not _wants_separation_steering():
		return
	# Round-Robin-Stagger: jeder Gegner rechnet nur an "seinem" Tick — verteilt die
	# O(N)-Scankosten ueber _SEPARATION_STAGGER_TICKS Physics-Frames statt alle auf einmal.
	var cur_frame := int(Engine.get_physics_frames())
	if (cur_frame & (_SEPARATION_STAGGER_TICKS - 1)) != _sep_phase:
		return
	if not is_on_screen_cached():
		return
	if not EnemyQueryCache:
		return
	var positions := EnemyQueryCache.get_enemy_positions()
	var enemies := EnemyQueryCache._cache_2d
	var total := positions.size()
	if total <= 1:
		return
	var my_pos := global_position
	var my_x := my_pos.x
	var my_y := my_pos.y
	var push_x := 0.0
	var push_y := 0.0
	var neighbors_used := 0
	var limit := mini(total, _SEPARATION_MAX_SCAN)
	# Rotierender Start-Offset: stellt sicher, dass alle Gegner (nicht nur Indices 0..23)
	# Nachbarn aus dem gesamten Schwarm finden — bei identisch O(_SEPARATION_MAX_SCAN).
	var idx := (get_instance_id() + cur_frame) % total
	for _s in limit:
		var opos := positions[idx]
		var dx := my_x - opos.x
		if dx <= _SEPARATION_RADIUS and dx >= -_SEPARATION_RADIUS:
			var dy := my_y - opos.y
			if dy <= _SEPARATION_RADIUS and dy >= -_SEPARATION_RADIUS:
				var dsq := dx * dx + dy * dy
				if dsq <= _SEPARATION_RADIUS_SQ:
					if idx < enemies.size() and enemies[idx] == self:
						idx += 1
						if idx >= total:
							idx = 0
						continue
					neighbors_used += 1
					if dsq < 0.0001:
						# Division-durch-0-Guard (Bug #42-Familie): identische Positionen liefern
						# keine sinnvolle Richtung — deterministischer Ausweich-Vektor statt NaN.
						var ang := float(get_instance_id() % 360)
						dx = cos(ang)
						dy = sin(ang)
						dsq = 1.0
					var dist := sqrt(dsq)
					var sep_scale := (1.0 - (dist / _SEPARATION_RADIUS)) / dist
					push_x += dx * sep_scale
					push_y += dy * sep_scale
					if neighbors_used >= _SEPARATION_MAX_NEIGHBORS:
						break
		idx += 1
		if idx >= total:
			idx = 0
	if neighbors_used == 0:
		return
	# _delta ist der Tick-delta, aber dieser Tick vertritt _SEPARATION_STAGGER_TICKS
	# uebersprungene Ticks — mit deren Gesamtzeit multiplizieren statt nur _delta,
	# sonst wirkt der Schub durchs Throttling zu schwach.
	var factor := _SEPARATION_STRENGTH * _delta * float(_SEPARATION_STAGGER_TICKS)
	var offset := Vector2(push_x * factor, push_y * factor)
	if is_finite(offset.x) and is_finite(offset.y):
		if _driven_sm != null and not _used_slide_last_tick:
			# Fold into next move_with_fast_path() tick to avoid a second global_position/BVH update.
			_sep_pending = offset
		else:
			var deco_pass := _deco_passthrough_cached if _perf_flags_synced else _wants_decoration_passthrough()
			if WrapFlowField.active == null or WrapFlowField.active.is_pos_clear(my_pos + offset, deco_pass):
				global_position = my_pos + offset


func _find_player() -> void:
	var nearest := get_nearest_live_player()
	if nearest != null:
		target = nearest
		return
	var player := PlayerQueryCache.get_player()
	target = player if is_live_player(player) else null


## Returns the nearest live player to this enemy (Co-op-aware, skips downed/dead corpses).
## Includes current target as fallback if alive (e.g. isolated unit tests without player group).
func get_nearest_live_player() -> Node2D:
	var live := EnemyBase.get_live_players(target)
	if live.is_empty():
		return null
	var best: Node2D = live[0]
	var best_d2 := global_position.distance_squared_to(best.global_position)
	for i in range(1, live.size()):
		var cand := live[i]
		var d2 := global_position.distance_squared_to(cand.global_position)
		if d2 < best_d2:
			best_d2 = d2
			best = cand
	return best


## Returns true when the current player target has active stealth (Carmen/Kosta passives).
## Per-physics-frame cached primary player CharacterStats fast-path (live within tick).
func is_target_stealthed() -> bool:
	var t := _get_target()
	if t == null:
		return false
	var pf := int(Engine.get_physics_frames())
	if pf != _frame_player_tick:
		_refresh_frame_player_cache(pf)
	if t == _frame_player:
		return _frame_player_stats != null and _frame_player_stats.is_stealthed
	if t is CharacterController:
		var st := (t as CharacterController).stats
		return st != null and st.is_stealthed
	var tid := t.get_instance_id()
	if tid != _stealth_probe_target_id:
		_stealth_probe_target_id = tid
		var raw_st = t.get("stats")
		_stealth_probe_stats = raw_st as CharacterStats if raw_st is CharacterStats else null
	return _stealth_probe_stats != null and _stealth_probe_stats.is_stealthed


# ── Boss ↔ Decoration: Pass-through + 50% Slow ─────────────────────────────────
## Featureupdate 2026-06-14: Bosse sollen nicht mehr von Decorations geblockt werden
## (Spieler konnten sie sonst zwischen Objekten einklemmen), sondern hindurchlaufen —
## nur auf 50% Speed gebremst. Pass-through via Collision-Exceptions (Waende bleiben
## solide, da NICHT in Gruppe "decoration"); Slow via decoration_speed_multiplier, den
## die Movement-States/Custom-Boss-Movement einrechnen.
const _DECORATION_SLOW_FACTOR: float = 0.5
const _DECORATION_CHECK_INTERVAL: float = 0.1       ## Throttle: Exception-Refresh + Overlap-Test
const _DECORATION_BOSS_RADIUS: float = 26.0         ## grobe Boss-Body-Naeherung fuer den Overlap-Test
const _DECORATION_OVERLAP_DIST_SQ: float = 200.0 * 200.0  ## Vorfilter fuer den Overlap-Test
const _DECORATION_EXCEPTION_DIST_SQ: float = 400.0 * 400.0 ## Reichweite fuer Pass-through-Exceptions
var _decoration_accum: float = 0.0


## Bosse (und Boss-Teile wie Tribunal-Mitglieder, die nicht in Gruppe "boss" sind,
## um Boss-Loot-Inflation zu vermeiden) laufen durch Decorations. Subklassen ueberschreiben.
func _wants_decoration_passthrough() -> bool:
	return is_in_group("boss")


func _update_boss_decoration_interaction(delta: float) -> void:
	if not _wants_decoration_passthrough():
		return
	_decoration_accum += delta
	if _decoration_accum < _DECORATION_CHECK_INTERVAL:
		return
	_decoration_accum = 0.0
	if not DecorationQueryCache:
		return
	var decos := DecorationQueryCache.get_decorations()
	var my_pos := global_position
	var overlapping := false
	for d in decos:
		if not is_instance_valid(d):
			continue
		# Tile-spanning WrapMapRenderer LowProps_<ox>_<oy> bodies sit at tile origin (0,0/±W)
		# while their collision shapes span the entire 3072x3072 tile. Always exempt bosses so
		# they never get hard-blocked by low props far from the tile origin (void_chasm lives on
		# a separate VoidChasms_* body outside "low_prop"/"decoration" and stays solid!).
		if d.is_in_group("low_prop"):
			if d is PhysicsBody2D:
				add_collision_exception_with(d)
			continue
		var dsq := my_pos.distance_squared_to(d.global_position)
		if dsq > _DECORATION_EXCEPTION_DIST_SQ:
			continue
		## Pass-through: Decoration nie als Hard-Block. add_collision_exception_with ist
		## idempotent (interne Menge) und bleibt bestehen — Boss laeuft dauerhaft durch.
		if d is PhysicsBody2D:
			add_collision_exception_with(d)
		if not overlapping and dsq <= _DECORATION_OVERLAP_DIST_SQ and _overlaps_decoration_shape(my_pos, d):
			overlapping = true
	if not overlapping and WrapFlowField.active != null:
		if not WrapFlowField.active.is_pos_clear(my_pos, false) and WrapFlowField.active.is_pos_clear(my_pos, true):
			overlapping = true
	decoration_speed_multiplier = _DECORATION_SLOW_FACTOR if overlapping else 1.0


## True wenn der Boss-Body in die Kollisions-Flaeche der Decoration ragt (= dort, wo er
## frueher hart geblockt worden waere). Naeherung ueber Shape-Radius + Boss-Radius.
func _overlaps_decoration_shape(my_pos: Vector2, deco: Node2D) -> bool:
	var col := _first_collision_shape(deco)
	if col == null:
		return false
	var r := 0.0
	if col.shape is RectangleShape2D:
		var sz := (col.shape as RectangleShape2D).size
		r = maxf(sz.x, sz.y) * 0.5
	elif col.shape is CircleShape2D:
		r = (col.shape as CircleShape2D).radius
	else:
		return false
	return my_pos.distance_to(col.global_position) <= r + _DECORATION_BOSS_RADIUS


func _first_collision_shape(node: Node) -> CollisionShape2D:
	for c in node.get_children():
		if c is CollisionShape2D and not (c as CollisionShape2D).disabled:
			return c as CollisionShape2D
	return null


func has_status(stype: int) -> bool:
	return is_instance_valid(_status_component) and _status_component._active.has(stype)


func apply_status(effect_data: StatusEffectData, source: Node = null) -> void:
	_ensure_status_component()
	_status_component.apply_effect(effect_data, source)


## PERF-207: Lazy-Erzeugung der StatusEffectComponent. Wird erst beim ersten
## tatsächlich angewendeten Status-Effekt instanziert (statt am Spawn).
func _ensure_status_component() -> void:
	if is_instance_valid(_status_component):
		return
	_status_component = StatusEffectComponent.new()
	_status_component.setup(self)
	add_child(_status_component)


func _on_hit_received(damage: float, knockback_force: float, direction: Vector2, _source: Node) -> void:
	_last_hit_source = _source
	last_hit_was_crit = hurtbox.last_is_crit if hurtbox else false
	var pierce: float = 0.0
	if is_instance_valid(_source):
		if _source is Projectile:
			pierce = (_source as Projectile).armor_pierce
		else:
			var raw_ap: Variant = _source.get("armor_pierce")
			if raw_ap is float or raw_ap is int:
				pierce = float(raw_ap)
	var effective_armor := maxf(0.0, armor - pierce)
	## SWARM-BUG-05: special_damage_multiplier (Boss-Invuln/DR) eigener Faktor neben
	## dem Status-Slot — Status-Expiry kann Boss-DR nicht mehr überschreiben.
	var effective_dmg := maxf(1.0, damage - effective_armor) * incoming_damage_multiplier * special_damage_multiplier * aura_damage_multiplier
	if is_instance_valid(_status_component):
		var overclock_bonus := _status_component.consume_overclocked()
		if overclock_bonus > 0.0:
			effective_dmg *= (1.0 + overclock_bonus)
	var damage_context := {
		"damage": effective_dmg,
		"position": global_position,
		"source": _source,
		"enemy": self,
		"suppress_default_damage_number": false,
	}
	if EventBus and _is_player_damage_source(_source):
		EventBus.player_enemy_damage_context.emit(self, damage_context)
	effective_dmg = float(damage_context.get("damage", effective_dmg))
	effective_dmg = maxf(0.0, effective_dmg)
	var suppress_default_damage_number := bool(damage_context.get("suppress_default_damage_number", false))
	if health_component and effective_dmg > 0.0:
		health_component.take_damage(effective_dmg, _source)
	if effective_dmg > 0.0:
		if knockback_force > 0.0:
			var kb_dir := direction.normalized()
			## NaN-Quelle abdichten (Bug #42): degenerierte Richtung (z.B. 0/0 aus
			## exakt überlappenden Positionen beim Aufrufer) nicht übernehmen.
			if is_finite(kb_dir.x) and is_finite(kb_dir.y):
				knockback_velocity = kb_dir * knockback_force
		_flash_white()
		if not suppress_default_damage_number:
			DamageNumber.spawn(get_tree().current_scene, global_position, effective_dmg, last_hit_was_crit)
	if EventBus:
		var prev_event_player := EventBus.active_event_player
		EventBus.active_event_player = EventBus.resolve_player_from_source(_source)
		if effective_dmg > 0.0:
			EventBus.enemy_damaged.emit(self, effective_dmg)
		if effective_dmg > 0.0 and _is_player_damage_source(_source):
			EventBus.damage_dealt.emit(effective_dmg, global_position, last_hit_was_crit)
		EventBus.active_event_player = prev_event_player


func _is_player_damage_source(source: Node) -> bool:
	if not is_instance_valid(source):
		return false
	if source.is_in_group("player") or source.is_in_group("ally"):
		return true
	var is_player_projectile = source.get("is_player_projectile")
	if is_player_projectile is bool and bool(is_player_projectile):
		return true
	var owner_body = source.get("_owner_body")
	if is_instance_valid(owner_body) and owner_body is Node and (owner_body as Node).is_in_group("player"):
		return true
	var owner_player = source.get("_owner_player")
	return is_instance_valid(owner_player) and owner_player is Node and (owner_player as Node).is_in_group("player")


## Friert den Gegner fuer [duration] Sekunden ein (State Machine pausiert).
## Re-Stun mit laengerer Duration verlaengert den bestehenden Timer (kein Desync).
func stun(duration: float) -> void:
	var sm := get_node_or_null("StateMachine")
	if not sm:
		return
	if sm is StateMachine and (sm as StateMachine).external_physics_driver:
		(sm as StateMachine).physics_paused = true
	else:
		sm.set_physics_process(false)
	sm.set_process(false)
	velocity = Vector2.ZERO
	if not _stun_timer:
		_stun_timer = Timer.new()
		_stun_timer.one_shot = true
		_stun_timer.timeout.connect(func() -> void:
			if not is_instance_valid(sm):
				return
			if sm is StateMachine:
				var sm_typed := sm as StateMachine
				if sm_typed.external_physics_driver:
					sm_typed.physics_paused = false
				else:
					sm_typed.set_physics_process(true)
				sm_typed.set_process(sm_typed._needs_process)
			else:
				sm.set_physics_process(true)
				sm.set_process(true)
		)
		add_child(_stun_timer)
	if _stun_timer.is_stopped() or _stun_timer.time_left < duration:
		_stun_timer.start(duration)


## PERF-207 / A4: Registriert den Gegner beim zentralen EnemyHealthBarOverlay
## (1 Draw-Call fuer alle beschaedigten Gegner statt 2 ColorRects pro Gegner).
func _ensure_hp_bar() -> void:
	if not _hp_bar_registered:
		EnemyHealthBarOverlay.register_enemy(self)


func _on_health_changed(_old: float, new_val: float, max_hp: float) -> void:
	# Lazy beim ersten Health-Change (= erster Schaden) beim zentralen Overlay registrieren.
	_ensure_hp_bar()
	_hp_bar_visible = true
	# Division durch 0 vermeiden falls max_hp nicht gesetzt
	var ratio := clampf(new_val / max_hp, 0.0, 1.0) if max_hp > 0.0 else 0.0
	_hp_bar_ratio = ratio
	# Farbcodierung für Spieler-Feedback: kritisch (rot) → mittel (orange) → normal
	if ratio <= 0.3:
		_hp_bar_color = Color(1.0, 0.2, 0.05, 0.95)
	elif ratio <= 0.6:
		_hp_bar_color = Color(0.95, 0.5, 0.1, 0.9)
	else:
		_hp_bar_color = Color(0.85, 0.15, 0.1, 0.9)
	# Koop-Host: HP an Clients replizieren (für deren HP-Bar). call_remote → der Host selbst
	# führt den RPC-Body NICHT aus (kein Re-Entry); nur Clients aktualisieren ihre Bar.
	if CoopManager.is_coop() and CoopManager.is_host():
		rpc("_rpc_sync_hp", new_val, max_hp)


@rpc("authority", "call_remote", "reliable")
func _rpc_sync_hp(new_val: float, max_hp: float) -> void:
	# M4-D.3: Guard gegen Race bei dynamischem Wellen-Spawn (RPC kommt an bevor Node da / schon free'd).
	if not is_inside_tree() or health_component == null:
		return
	if not is_finite(new_val) or not is_finite(max_hp):
		return
	var safe_max: float = maxf(1.0, max_hp)
	var safe_hp: float = clampf(new_val, 0.0, safe_max)
	# Client: HP in die lokale Komponente spiegeln + Bar updaten (take_damage ist auf
	# Clients gegated, daher kommt der einzige HP-Update-Pfad hierher).
	var old_hp: float = health_component.current_hp if health_component else safe_hp
	if health_component:
		health_component.max_hp = safe_max
		health_component.current_hp = safe_hp
	_on_health_changed(old_hp, safe_hp, safe_max)


## ─── M5-Politur: Scale-Sync (Mitose-Original-Schrumpf) ───
## Der Host setzt seine eigene Scale lokal und ruft dies via self.rpc auf den Client-Replikaten auf
## (geroutet über den deterministischen Enemy_<seq>-NodePath, exakt wie _rpc_sync_hp). Visual-only.
@rpc("authority", "call_remote", "reliable")
func _rpc_set_scale(s: float) -> void:
	if not is_inside_tree() or not is_finite(s) or s <= 0.0:
		return
	var safe_s: float = clampf(s, 0.1, 10.0)
	scale = Vector2(safe_s, safe_s)


# Hit-Flash: weiß (oder gold-weiß bei Crit) aufblitzen → weich zurück zum aktuellen Basis-/Status-Tint.
# Zero-Tween: kein SceneTreeTween pro Treffer, Status-Tint bleibt erhalten.
func _flash_white() -> void:
	if not sprite:
		return
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
		_flash_tween = null
	_hit_flash_color = Color(3.4, 2.8, 1.4, 1.0) if last_hit_was_crit else Color(3.0, 3.0, 3.0, 1.0)
	sprite.modulate = _hit_flash_color
	_hit_flash_end_ms = Time.get_ticks_msec() + _HIT_FLASH_MS


# Restknockback unter Schwellwert wird direkt auf 0 gesetzt (kein endloses Driften)
func _apply_knockback(delta: float) -> void:
	if knockback_velocity.length_squared() > 25.0:
		knockback_velocity = knockback_velocity.lerp(Vector2.ZERO, 10.0 * delta)
	else:
		knockback_velocity = Vector2.ZERO


func _on_died() -> void:
	# Koop-Host: Gegner-Tod an alle Clients broadcasten, BEVOR der Host-Node queue_free't.
	# Zwingend nötig: keine MultiplayerSpawner → Host-queue_free entfernt die Client-Kopie nicht.
	if CoopManager.is_coop() and CoopManager.is_host():
		rpc("_rpc_die")
	if EventBus:
		var prev_event_player := EventBus.active_event_player
		var kill_src: Node = _last_hit_source if is_instance_valid(_last_hit_source) else (health_component.get_killer() if is_instance_valid(health_component) else null)
		EventBus.active_event_player = EventBus.resolve_player_from_source(kill_src)
		EventBus.enemy_killed.emit(self, global_position)
		if is_instance_valid(kill_src) and kill_src.is_in_group("ally"):
			EventBus.ally_enemy_killed.emit()
		EventBus.active_event_player = prev_event_player
	# Loot nur einmal vom Host (kein Doppel-Loot im Koop). VFX/Sound bleiben lokal (MP-5).
	if not CoopManager.is_coop() or CoopManager.is_host():
		_drop_scrap()
		_drop_xp_gems()
		_drop_meatcoins()
		if get_parent():
			var luck: float = 0.0
			var ctrl := target as CharacterController if is_instance_valid(target) and target is CharacterController else null
			if ctrl and ctrl.stats:
				luck = ctrl.stats.luck
			HealthPickup.try_drop(get_parent(), global_position, luck)
			MagnetPickup.try_drop(get_parent(), global_position)
	_spawn_death_vfx()
	_play_death_sound()
	set_physics_process(false)
	set_process(false)
	queue_free()


@rpc("authority", "call_remote", "reliable")
func _rpc_die() -> void:
	# M4-D.3: Guard gegen Race bei dynamischem Wellen-Spawn (RPC kommt an wenn Node schon free'd).
	if not is_inside_tree():
		return
	# Client: Gegner synchron entfernen (+ lokales Death-VFX/Sound für Parität).
	_spawn_death_vfx()
	_play_death_sound()
	set_physics_process(false)
	set_process(false)
	queue_free()


const _DEATH_VFX_GROUP := &"death_vfx"
const _MAX_DEATH_VFX: int = 12

func _spawn_death_vfx() -> void:
	if not is_inside_tree():
		return
	var scene_root := get_tree().current_scene
	if not scene_root:
		return
	var gore := SettingsManager.get_gore_mode() if SettingsManager else 0
	# Bosse bekommen immer Splatter, skaliert auf ihre Groesse
	var is_boss := is_in_group("boss")
	if gore == 2 and not is_boss:
		return  # Aus: kein VFX (ausser Bosse)
	# R5-ALLOC-02: Population-Cap gegen Alloc-Bursts bei Wellen-Wipes (Bosse immer erlaubt).
	if not is_boss and get_tree().get_node_count_in_group(_DEATH_VFX_GROUP) >= _MAX_DEATH_VFX:
		return
	var vfx_scene: PackedScene
	if gore == 0 or is_boss:
		match enemy_category:
			EnemyCategory.ROBOT: vfx_scene = _SPLATTER_MACHINE
			EnemyCategory.MIX:   vfx_scene = _SPLATTER_MIX
			_:                   vfx_scene = _SPLATTER_MEAT
	else:
		vfx_scene = _DEATH_VFX  # gore == 1: Klassisch
	var vfx := vfx_scene.instantiate()
	vfx.add_to_group(_DEATH_VFX_GROUP)
	vfx.global_position = global_position
	if is_boss and vfx.has_method("set_boss_scale"):
		vfx.set_boss_scale(2.5)
	if gore == 0 or is_boss:
		var layer_name := "DeathSplatterLayer_%d" % int(enemy_category)
		var layer := scene_root.get_node_or_null(layer_name) as Node2D
		if not is_instance_valid(layer):
			layer = Node2D.new()
			layer.name = layer_name
			layer.z_as_relative = false
			layer.z_index = -4092
			scene_root.add_child(layer)
		layer.add_child(vfx)
	else:
		scene_root.add_child(vfx)


const _DEATH_SOUND_GROUP := &"death_sound_player"
const _MAX_DEATH_SOUND_PLAYERS: int = 5

func _play_death_sound() -> void:
	if not is_inside_tree():
		return
	var sound: AudioStream
	match enemy_category:
		EnemyCategory.ROBOT: sound = death_sound_robot
		EnemyCategory.MIX:   sound = death_sound_mix
		_:                   sound = death_sound_human
	if not sound:
		sound = _DEATH_SOUND_FALLBACK
	if SFX and SFX.has_method("play_stream"):
		SFX.play_stream(sound, -3.0, randf_range(0.9, 1.1), _MAX_DEATH_SOUND_PLAYERS)
		return
	if get_tree().get_node_count_in_group(_DEATH_SOUND_GROUP) >= _MAX_DEATH_SOUND_PLAYERS:
		return
	var scene_root := get_tree().current_scene
	if not scene_root:
		return
	var player := AudioStreamPlayer.new()
	player.stream = sound
	player.bus = "SFX"
	player.volume_db = -3.0
	player.pitch_scale = randf_range(0.9, 1.1)
	player.add_to_group(_DEATH_SOUND_GROUP)
	scene_root.add_child(player)
	player.play()
	player.finished.connect(player.queue_free)


func _drop_scrap() -> void:
	var scrap := randi_range(SCRAP_DROP_MIN, SCRAP_DROP_MAX)
	if EventBus:
		EventBus.scrap_gained.emit(scrap)


## XP-Gems droppen — Anzahl und Größe basierend auf Gegner-HP.
func _drop_xp_gems() -> void:
	var gem_scene: PackedScene = preload("res://scenes/pickups/xp_gem.tscn")
	if not gem_scene:
		return
	var max_hp: float = enemy_data.max_health if enemy_data else 10.0

	# Kleine Gegner: 1-2 Small Gems
	# Mittlere: 2-3 Small + 1 Medium + 25% 1 Large
	# Boss: 5 Small + 3 Medium + 1 Large + 1 Huge
	if max_hp >= GEM_THRESHOLD_BOSS:
		# Boss-Level
		_spawn_gems(gem_scene, XPGem.GemSize.SMALL, 5)
		_spawn_gems(gem_scene, XPGem.GemSize.MEDIUM, 3)
		_spawn_gems(gem_scene, XPGem.GemSize.LARGE, 1)
		_spawn_gems(gem_scene, XPGem.GemSize.HUGE, 1)
	elif max_hp >= GEM_THRESHOLD_TANKY:
		# Tanky Gegner
		_spawn_gems(gem_scene, XPGem.GemSize.SMALL, randi_range(2, 3))
		_spawn_gems(gem_scene, XPGem.GemSize.MEDIUM, 1)
		if randi() % 4 == 0:
			_spawn_gems(gem_scene, XPGem.GemSize.LARGE, 1)
	else:
		# Standard
		_spawn_gems(gem_scene, XPGem.GemSize.SMALL, randi_range(1, 2))


func _spawn_gems(scene: PackedScene, size: XPGem.GemSize, count: int) -> void:
	# Gem count is independent of difficulty — harder should not give more XP.
	var parent: Node = get_parent() if get_parent() else get_tree().current_scene
	if not parent:
		return
	var gems: Array[XPGem] = []
	var spawn_pos := global_position
	for i in range(count):
		var gem: XPGem = XPGem.spawn_or_merge(spawn_pos, size, scene)
		if is_instance_valid(gem):
			gems.append(gem)
	if not gems.is_empty():
		_deferred_add_gems.call_deferred(parent, gems)


static func _deferred_add_gems(parent: Variant, gems: Array[XPGem]) -> void:
	var valid_parent: bool = is_instance_valid(parent) and parent is Node and (parent as Node).is_inside_tree()
	for g: XPGem in gems:
		if not is_instance_valid(g):
			continue
		if valid_parent:
			(parent as Node).add_child(g)
		else:
			g.release_to_pool()


## Meatcoin-Drops: Boss → 5er-Piñata (auseinanderspritzend), Elite → 1, Trash → 0.
func _drop_meatcoins() -> void:
	var coin_scene: PackedScene = preload("res://scenes/pickups/meatcoin_pickup.tscn")
	if not coin_scene:
		return
	var parent: Node = get_parent() if get_parent() else get_tree().current_scene
	if not parent:
		return
	var count := 0
	var is_pinata := false
	if is_in_group("boss"):
		count = 5
		is_pinata = true
	elif enemy_data and enemy_data.is_elite:
		count = 1
	if count <= 0:
		return
	var spawn_pos := global_position
	var coins: Array[MeatcoinPickup] = []
	for i in count:
		## Pooling (R5-ALLOC-04): acquire() gibt entweder eine recycelte Münze aus dem Pool
		## zurück oder instanziert frisch — analog zu XPGem.acquire() in _spawn_gems().
		var coin: MeatcoinPickup = MeatcoinPickup.acquire(coin_scene)
		if is_instance_valid(coin):
			coins.append(coin)
	_deferred_add_coins.call_deferred(parent, coins, is_pinata, spawn_pos)


static func _deferred_add_coins(parent: Variant, coins: Array[MeatcoinPickup], is_pinata: bool, spawn_pos: Vector2) -> void:
	var valid_parent: bool = is_instance_valid(parent) and parent is Node and (parent as Node).is_inside_tree()
	for c: MeatcoinPickup in coins:
		if not is_instance_valid(c):
			continue
		if valid_parent:
			(parent as Node).add_child(c)
			if is_pinata and c.has_method("burst"):
				c.burst(spawn_pos)
			else:
				## Elite-Coin leicht streuen (konsistent mit xp_gem DROP_SPREAD~30),
				## damit er nicht exakt auf der Leiche klebt.
				c.global_position = spawn_pos + Vector2(randf_range(-20.0, 20.0), randf_range(-20.0, 20.0))
		else:
			c.release_to_pool()


func _get_target() -> Node2D:
	var pf := int(Engine.get_physics_frames())
	if pf != _frame_player_tick:
		_refresh_frame_player_cache(pf)
	if _frame_player_alive and target != null and target == _frame_player and is_instance_valid(target) and (_frame_player_hc == null or not _frame_player_hc.is_dead):
		return target
	if not is_live_player(target):
		_find_player()
	return target


func get_distance_to_player() -> float:
	var t := _get_target()
	if t:
		return global_position.distance_to(t.global_position)
	return INF


func get_distance_squared_to_player() -> float:
	var t := _get_target()
	if t == null:
		return INF
	var tpos := _get_target_pos_fast(t)
	return global_position.distance_squared_to(tpos)


var _nav_slide_sign: float = 0.0
var _nav_slide_until_ms: int = 0
var _nav_cached_dir: Vector2 = Vector2.ZERO
var _nav_cache_next_tick: int = -1
var _nav_cache_gen: int = -1
var _used_slide_last_tick: bool = true
var _sep_pending: Vector2 = Vector2.ZERO

const _NAV_CACHE_TICKS: int = 6
const _NAV_CACHE_TICKS_OFFSCREEN: int = 12
const _NAV_CLOSE_RANGE_SQ: float = 110.0 * 110.0
const _NAV_GEN_IMMEDIATE_SQ: float = 360.0 * 360.0


## Bypasses GodotPhysics2D move_and_slide() BVH broadphase scans for mask=1 non-boss trash enemies
## moving in open floor space verified clear by WrapFlowField's 4-corner grid + active destructibles.
## Falls back seamlessly to move_and_slide() near walls, static props, destructibles, or knockback.
func move_with_fast_path(vel: Vector2, delta: float, is_boss: bool = false) -> void:
	velocity = vel
	var sep := _sep_pending
	_sep_pending = Vector2.ZERO
	var ff := WrapFlowField.active
	if not is_boss and collision_mask == 1 and not _deco_passthrough_cached \
			and knockback_velocity == Vector2.ZERO and ff != null and is_instance_valid(ff):
		var next_pos := global_position + vel * delta + sep
		if is_finite(next_pos.x) and is_finite(next_pos.y) \
				and ff.is_radius_clear(next_pos, 12.0) \
				and not DestructibleDecoration.is_near_any(next_pos, 56.0):
			global_position = next_pos
			_used_slide_last_tick = false
			return
	_used_slide_last_tick = true
	move_and_slide()
	if sep != Vector2.ZERO and ff != null and is_instance_valid(ff):
		var deco_pass := _deco_passthrough_cached if _perf_flags_synced else _wants_decoration_passthrough()
		if ff.is_pos_clear(global_position + sep, deco_pass):
			global_position += sep


func get_direction_to_player() -> Vector2:
	var t := _get_target()
	if t:
		## direction_to liefert Vector2.ZERO bei identischer Position — kein NaN wie bei .normalized().
		return global_position.direction_to(_get_target_pos_fast(t))
	return Vector2.ZERO


## Walkable obstacle-avoiding pursuit direction (routes around walls, low props & Cloud chasms
## via WrapFlowField, plus local tangent slip around dynamic destructibles like water coolers).
## Keep get_direction_to_player() for direct projectile aim and locked line charges.
func get_navigation_direction_to_player(known_dist_sq: float = -1.0) -> Vector2:
	var t := _get_target()
	if not t:
		return Vector2.ZERO
	var tpos := _get_target_pos_fast(t)
	var dir: Vector2
	var ff := WrapFlowField.active
	var wall_hit := _used_slide_last_tick and is_on_wall() and get_slide_collision_count() > 0
	if ff != null and is_instance_valid(ff):
		var cur_tick := int(Engine.get_physics_frames())
		var my_pos := global_position
		var dsq := known_dist_sq if known_dist_sq >= 0.0 else my_pos.distance_squared_to(tpos)
		var gen_stale := _nav_cache_gen != ff.flow_gen and dsq <= _NAV_GEN_IMMEDIATE_SQ and (cur_tick & 3) == _sep_phase
		if wall_hit or cur_tick >= _nav_cache_next_tick or gen_stale:
			var deco_pass := _deco_passthrough_cached if _perf_flags_synced else _wants_decoration_passthrough()
			dir = ff.sample_direction(my_pos, tpos, deco_pass)
			_nav_cached_dir = dir
			_nav_cache_gen = ff.flow_gen
			var cadence := 3 if dsq <= _NAV_CLOSE_RANGE_SQ else (4 if deco_pass else (_NAV_CACHE_TICKS if is_on_screen_cached() else _NAV_CACHE_TICKS_OFFSCREEN))
			if _nav_cache_next_tick < 0:
				_nav_cache_next_tick = cur_tick + 1 + (get_instance_id() % cadence)
			else:
				_nav_cache_next_tick = cur_tick + cadence
		else:
			dir = _nav_cached_dir
	else:
		dir = global_position.direction_to(tpos)

	if dir.length_squared() < 0.0001:
		return Vector2.ZERO

	# Local slip assist: if a dynamic destructible (water cooler / vending machine) or doorway corner
	# still blocks head-on despite flow-field guidance, slip cleanly along the better tangent.
	if wall_hit:
		var n := get_slide_collision(0).get_normal()
		if dir.dot(n) < -0.35:
			var t1 := Vector2(-n.y, n.x)
			var now := Time.get_ticks_msec()
			if now >= _nav_slide_until_ms or _nav_slide_sign == 0.0:
				var proj := dir.dot(t1)
				if absf(proj) > 0.10:
					_nav_slide_sign = 1.0 if proj > 0.0 else -1.0
				else:
					_nav_slide_sign = 1.0 if ((get_instance_id() & 1) == 0) else -1.0
				_nav_slide_until_ms = now + 350
			var tangent := t1 * _nav_slide_sign
			dir = (dir * 0.25 + tangent * 0.95).normalized()

	return dir


## True when no solid architectural wall blocks direct sight to the target player.
## Low props (plants, desks) do NOT block sight so ranged enemies still fire over cover.
func has_line_of_sight_to_player() -> bool:
	var t := _get_target()
	if not t:
		return false
	if is_instance_valid(WrapFlowField.active):
		return WrapFlowField.active.has_wall_los(global_position, _get_target_pos_fast(t))
	return true


## True when node is a valid, non-queued, living Node2D player (excludes downed/dead Co-op corpses).
static func is_live_player(node: Variant) -> bool:
	if not is_instance_valid(node) or not (node is Node2D):
		return false
	var n := node as Node2D
	if n.is_queued_for_deletion():
		return false
	if n is CharacterController:
		var hc := (n as CharacterController).health_component
		return not (is_instance_valid(hc) and hc.is_dead)
	var raw_hc: Variant = n.get("health_component")
	if is_instance_valid(raw_hc):
		if raw_hc is HealthComponent:
			return not (raw_hc as HealthComponent).is_dead
		if bool(raw_hc.get("is_dead")):
			return false
	return true


## Returns all live players in the arena (for Co-op AoE/hazard checks), including fallback_target
## when set (for isolated tests where target may not be in the "player" group).
static func get_live_players(fallback_target: Variant = null) -> Array[Node2D]:
	var result: Array[Node2D] = []
	if PlayerQueryCache:
		for p: Variant in PlayerQueryCache.get_players():
			if is_live_player(p):
				result.append(p as Node2D)
		if result.is_empty():
			var single: Variant = PlayerQueryCache.get_player()
			if is_live_player(single):
				result.append(single as Node2D)
	if fallback_target != null and is_live_player(fallback_target):
		var fb := fallback_target as Node2D
		if not (fb in result):
			result.append(fb)
	return result
