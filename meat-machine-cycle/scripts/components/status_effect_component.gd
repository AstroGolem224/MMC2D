## Verwaltet aktive Status-Effekte auf einem Gegner.
## Lazy-init via EnemyBase.apply_status(). queue_free() wenn alle Effekte abgelaufen.
## DoT-Ticks und Debuff-Multiplikatoren werden direkt auf den EnemyBase angewendet.
class_name StatusEffectComponent
extends Node

## Tint-Farben pro Status-Typ
const TINT_COLORS: Dictionary = {
	StatusEffectData.StatusType.TOXIC:       Color(0.3,  1.0,  0.3,  1.0),
	StatusEffectData.StatusType.BURNING:     Color(1.0,  0.5,  0.1,  1.0),
	StatusEffectData.StatusType.FROZEN:      Color(0.3,  0.6,  1.0,  1.0),
	StatusEffectData.StatusType.OVERCLOCKED: Color(1.0,  1.0,  0.2,  1.0),
	StatusEffectData.StatusType.CORRUPTED:   Color(0.8,  0.2,  1.0,  1.0),
	StatusEffectData.StatusType.SLOWED:      Color(0.5,  0.8,  1.0,  1.0),
	StatusEffectData.StatusType.WEAKENED:    Color(1.0,  0.85, 0.2,  1.0),
	StatusEffectData.StatusType.SILENCED:    Color(0.4,  0.1,  0.6,  1.0),
	StatusEffectData.StatusType.MARKED:      Color(1.0,  0.2,  0.2,  1.0),
	StatusEffectData.StatusType.BLEED:       Color(0.9,  0.05, 0.05, 1.0),
	StatusEffectData.StatusType.CONFUSED:    Color(1.0,  0.08, 0.85, 1.0),
	StatusEffectData.StatusType.SHOCK:       Color(0.55, 0.95, 1.0,  1.0),
}
## Pulsierfrequenz in Hz (0 = einmaliger Flash)
const TINT_FREQ: Dictionary = {
	StatusEffectData.StatusType.TOXIC:       2.0,
	StatusEffectData.StatusType.BURNING:     6.0,
	StatusEffectData.StatusType.FROZEN:      0.5,
	StatusEffectData.StatusType.OVERCLOCKED: 0.0,
	StatusEffectData.StatusType.CORRUPTED:   4.0,
	StatusEffectData.StatusType.SLOWED:      1.0,
	StatusEffectData.StatusType.WEAKENED:    1.5,
	StatusEffectData.StatusType.SILENCED:    0.0,
	StatusEffectData.StatusType.MARKED:      0.0,
	StatusEffectData.StatusType.BLEED:       3.0,
	StatusEffectData.StatusType.CONFUSED:    4.0,
	StatusEffectData.StatusType.SHOCK:       8.0,
}
## Prioritaet fuer Tint (hoeherer Index = hoehere Prioritaet)
const TINT_PRIORITY: Array = [
	StatusEffectData.StatusType.TOXIC,
	StatusEffectData.StatusType.CORRUPTED,
	StatusEffectData.StatusType.FROZEN,
	StatusEffectData.StatusType.OVERCLOCKED,
	StatusEffectData.StatusType.BURNING,
	StatusEffectData.StatusType.SLOWED,
	StatusEffectData.StatusType.WEAKENED,
	StatusEffectData.StatusType.SILENCED,
	StatusEffectData.StatusType.MARKED,
	StatusEffectData.StatusType.BLEED,
	StatusEffectData.StatusType.CONFUSED,
	StatusEffectData.StatusType.SHOCK,
]

## Groups added to enemy while status is active. Only types queried by Unique effects.
const STATUS_GROUPS: Dictionary = {
	StatusEffectData.StatusType.BURNING:     &"enemy_burning",
	StatusEffectData.StatusType.SLOWED:      &"enemy_slowed",
	StatusEffectData.StatusType.FROZEN:      &"enemy_frozen",
	StatusEffectData.StatusType.TOXIC:       &"enemy_poisoned",
	StatusEffectData.StatusType.MARKED:      &"enemy_marked",
	StatusEffectData.StatusType.OVERCLOCKED: &"enemy_overclocked",
	StatusEffectData.StatusType.SHOCK:       &"enemy_shocked",
	StatusEffectData.StatusType.CORRUPTED:   &"enemy_corrupted",
}

const SLOW_DELTA: float = 0.25
const WEAKEN_DELTA: float = 0.15
## Untergrenze für move_speed_multiplier — verhindert dass SLOW den Gegner unter 15% Speed bringt
const MIN_SPEED_MULTIPLIER: float = 0.15

## Status-Icon-Row: kleine farbige Dots ueber dem HP-Balken
const ICON_SIZE: float = 4.0
const ICON_GAP: float = 1.0
const ICON_ROW_OFFSET_Y: float = -25.0
## Pool-Größe = maximale Anzahl gleichzeitiger Status-Icons (alle StatusTypes)
const MAX_STATUS_ICONS: int = 8

var _enemy: EnemyBase
## Verursacher der zuletzt angewendeten Status-Effekte (für DoT-Kill-Attribution).
## Nur durch nicht-null gesetzt; an health_component.take_damage() durchgereicht.
var _dot_source: Node = null
## Fallback-Owner-Player der Status-Quelle (bleibt gueltig auch wenn ein Projektil nach
## dem Auftragen freigegeben wird, damit DoT-Kills im Co-op/Ally-Pfad korrekt attribuiert werden).
var _dot_player: Node = null
## Dictionary[int, Dictionary] — StatusType → {data, timer, tick_timer, stacks}
var _active: Dictionary = {}
var _tint_elapsed: float = 0.0
## Loopende Flammen-VFX während BURNING aktiv ist (Kind des Gegners, separat freigeben).
var _burn_vfx: Node = null
## True wenn mindestens ein aktiver Effekt freq > 0 hat — nur dann muss _update_tint() jeden Frame laufen
var _has_animated_tint: bool = false
var _tint_accum: float = 0.0
const _TINT_UPDATE_INTERVAL: float = 0.05
var _icon_count: int = 0
var _icon_colors: PackedColorArray = PackedColorArray()
var _icon_registered: bool = false
var _pqc_cached: Node = null
var _pqc_checked: bool = false


func setup(enemy: EnemyBase) -> void:
	_enemy = enemy


var _cached_dur_src_id: int = 0
var _cached_dur_mult: float = 1.0
var _cached_dur_ms: int = -10000


func _resolve_status_duration_mult(source: Node) -> float:
	var src_id := source.get_instance_id() if source != null and is_instance_valid(source) else 0
	var now_ms := Time.get_ticks_msec()
	if src_id != 0 and src_id == _cached_dur_src_id and (now_ms - _cached_dur_ms) < 500:
		return _cached_dur_mult
	var player_node := _resolve_player_from_source(source)
	var mult := 1.0
	if player_node != null:
		if player_node is CharacterController:
			var cc_st := (player_node as CharacterController).stats
			if cc_st != null and is_finite(cc_st.status_duration_multiplier):
				mult = clampf(cc_st.status_duration_multiplier, 0.1, 10.0)
		else:
			var st = player_node.get("stats")
			if st != null and "status_duration_multiplier" in st:
				var m := float(st.status_duration_multiplier)
				if is_finite(m):
					mult = clampf(m, 0.1, 10.0)
	if src_id != 0:
		_cached_dur_src_id = src_id
		_cached_dur_mult = mult
		_cached_dur_ms = now_ms
	return mult


func _resolve_player_from_source(source: Node) -> Node:
	if source != null and is_instance_valid(source):
		if EventBus:
			var resolved := EventBus.resolve_player_from_source(source)
			if is_instance_valid(resolved):
				return resolved
		if source.is_in_group("player"):
			return source
		var owner_body = source.get("_owner_body")
		if is_instance_valid(owner_body) and owner_body is Node and (owner_body as Node).is_in_group("player"):
			return owner_body as Node
		var owner_player = source.get("_owner_player")
		if is_instance_valid(owner_player) and owner_player is Node and (owner_player as Node).is_in_group("player"):
			return owner_player as Node
		if source.is_in_group("enemy") or source.is_in_group("boss"):
			return null
	if EventBus and is_instance_valid(EventBus.active_event_player) and EventBus.active_event_player is Node:
		return EventBus.active_event_player as Node
	# Fallback fuer spielerseitige Effekte ohne direkten Spieler-Verweis (nur Singleplayer —
	# im Koop darf P1s Status-Dauer-Multiplikator nicht P2-Effekte verfaelschen).
	if CoopManager and CoopManager.is_coop():
		return null
	if _enemy != null and is_instance_valid(_enemy) and is_inside_tree():
		if not _pqc_checked:
			_pqc_checked = true
			_pqc_cached = get_node_or_null("/root/PlayerQueryCache")
		if is_instance_valid(_pqc_cached) and _pqc_cached.has_method("get_player"):
			var raw_p: Variant = _pqc_cached.get_player()
			if is_instance_valid(raw_p) and raw_p is Node:
				return raw_p as Node
			return null
		var fallback_p := get_tree().get_first_node_in_group("player")
		return fallback_p if is_instance_valid(fallback_p) else null
	return null


func apply_effect(data: StatusEffectData, source: Node = null) -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	if data == null or not is_instance_valid(_enemy):
		return
	# Bosse sind 100% confuse-immun: CONFUSED wuerde sie auf andere Gegner umlenken
	# (und via absorbiertem/gekilltem Ziel einfrieren) -> Boss-Arena stallt.
	if data.status_type == StatusEffectData.StatusType.CONFUSED \
			and _enemy and is_instance_valid(_enemy) and _enemy.is_in_group("boss"):
		return
	if source != null and is_instance_valid(source) and (source != _dot_source or not is_instance_valid(_dot_player)):
		_dot_source = source
		if EventBus:
			var resolved_p := EventBus.resolve_player_from_source(source)
			if is_instance_valid(resolved_p):
				_dot_player = resolved_p
	var base_dur: float = maxf(0.05, data.duration) if is_finite(data.duration) else 1.0
	var eff_duration: float = base_dur * _resolve_status_duration_mult(source)
	var stype: int = data.status_type
	if stype in _active:
		var state: Dictionary = _active[stype]
		# Dauer refresh, Stack hinzufuegen wenn moeglich
		state["timer"] = 0.0
		state["duration"] = maxf(float(state.get("duration", data.duration)), eff_duration)
		var old_stacks: int = state["stacks"]
		state["stacks"] = mini(old_stacks + 1, data.max_stacks)
		# Differenz-Bonus anwenden wenn neuer Stack (OVERCLOCKED ausgenommen, s.u.)
		if state["stacks"] > old_stacks and data.damage_bonus > 0.0 \
				and stype != StatusEffectData.StatusType.OVERCLOCKED:
			_enemy.incoming_damage_multiplier += data.damage_bonus
			state["dmg_bonus_applied"] = float(state.get("dmg_bonus_applied", 0.0)) + data.damage_bonus
		if stype == StatusEffectData.StatusType.SLOWED and state["stacks"] > old_stacks:
			var prev_spd := _enemy.move_speed_multiplier
			var next_spd := maxf(MIN_SPEED_MULTIPLIER, prev_spd - SLOW_DELTA)
			_enemy.move_speed_multiplier = next_spd
			state["slow_applied"] = float(state.get("slow_applied", 0.0)) + (prev_spd - next_spd)
	else:
		_active[stype] = {
			"data": data,
			"duration": eff_duration,
			"timer": 0.0,
			"tick_timer": 0.0,
			"stacks": 1,
			"dmg_bonus_applied": 0.0,
			"slow_applied": 0.0,
		}
		var new_state: Dictionary = _active[stype]
		# Einmaligen Bonus sofort anwenden (Frozen, Corrupted Stack 1).
		# OVERCLOCKED ausgenommen: dessen damage_bonus wird ausschliesslich beim
		# Konsum in enemy_base.take_damage() verrechnet — ein Apply hier wuerde den
		# konsumierenden Treffer doppelt zaehlen und nach consume_overclocked()
		# (erase ohne Revert) als permanenter +25%-Leak zurueckbleiben.
		if data.damage_bonus > 0.0 and stype != StatusEffectData.StatusType.OVERCLOCKED:
			_enemy.incoming_damage_multiplier += data.damage_bonus
			new_state["dmg_bonus_applied"] = data.damage_bonus
		# OVERCLOCKED: kurzer visueller Flash, kein Dauer-Tint
		if stype == StatusEffectData.StatusType.OVERCLOCKED:
			_flash_overclocked()
		if stype == StatusEffectData.StatusType.SLOWED:
			var prev_spd := _enemy.move_speed_multiplier
			var next_spd := maxf(MIN_SPEED_MULTIPLIER, prev_spd - SLOW_DELTA)
			_enemy.move_speed_multiplier = next_spd
			new_state["slow_applied"] = prev_spd - next_spd
		# WEAKENED: incoming damage vulnerability via damage_bonus field (see apply_effect)
		if stype == StatusEffectData.StatusType.SILENCED:
			_enemy.can_attack = false
		if stype == StatusEffectData.StatusType.CONFUSED:
			_apply_confusion(new_state)
		if stype == StatusEffectData.StatusType.BURNING:
			_spawn_burn_vfx()
		if STATUS_GROUPS.has(stype) and _enemy and is_instance_valid(_enemy):
			_enemy.add_to_group(STATUS_GROUPS[stype])
		_rebuild_icons()


## OVERCLOCKED: einmalig bei naechstem Treffer konsumieren.
## Gibt den Bonus-Multiplikator zurueck (0.25), oder 0.0 wenn nicht aktiv.
func consume_overclocked() -> float:
	var stype := StatusEffectData.StatusType.OVERCLOCKED
	if not (stype in _active):
		return 0.0
	var bonus: float = _active[stype]["data"].damage_bonus
	_active.erase(stype)
	# Deferred statt synchron, damit UniqueSystemMalfunction bei letalem Konsum-Treffer
	# "enemy_overclocked" noch sieht; prueft aber vor Entfernen gegen Same-Frame-Reapply.
	_deferred_clear_overclocked_group.call_deferred()
	_rebuild_icons()
	return bonus


func _deferred_clear_overclocked_group() -> void:
	if StatusEffectData.StatusType.OVERCLOCKED in _active:
		return
	if _enemy and is_instance_valid(_enemy):
		_enemy.remove_from_group(STATUS_GROUPS[StatusEffectData.StatusType.OVERCLOCKED])


var _to_remove_cache: Array = []
var _overclock_flash_t: float = 0.0
const _OVERCLOCK_FLASH_DUR: float = 0.25
var _glitch_accum: float = 0.0
const _GLITCH_INTERVAL: float = 0.07
var _step_accum: float = 0.0
const _STEP_INTERVAL: float = 0.05

func _process(delta: float) -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	_step_accum += delta
	if _step_accum < _STEP_INTERVAL:
		return
	delta = _step_accum
	_step_accum = 0.0
	_tint_elapsed += delta
	_to_remove_cache.clear()
	var to_remove: Array = _to_remove_cache

	for stype: int in _active:
		var state: Dictionary = _active[stype]
		var data: StatusEffectData = state["data"]
		state["timer"] += delta

		# D: CONFUSED-Ziel verloren (gekillt/absorbiert) -> neues Ziel waehlen statt
		# reglos einzufrieren (Freeze-Klasse projektweit).
		if stype == StatusEffectData.StatusType.CONFUSED \
				and _enemy and is_instance_valid(_enemy) and not is_instance_valid(_enemy.target):
			_reconfuse_retarget(state)

		# DoT Tick
		if data.tick_rate > 0.0 and data.dps > 0.0:
			state["tick_timer"] += delta
			if state["tick_timer"] >= data.tick_rate:
				state["tick_timer"] -= data.tick_rate
				_apply_dot(data, state["stacks"])

		# Ablauf pruefen
		var eff_dur: float = float(state.get("duration", data.duration))
		if state["timer"] >= eff_dur:
			to_remove.append(stype)
			if _enemy and is_instance_valid(_enemy):
				# OVERCLOCKED ausgenommen: Bonus wurde nie auf incoming angewandt (siehe apply_effect)
				if data.damage_bonus > 0.0 and stype != StatusEffectData.StatusType.OVERCLOCKED:
					var total_bonus: float = float(state.get("dmg_bonus_applied", data.damage_bonus * state["stacks"]))
					_enemy.incoming_damage_multiplier = maxf(0.1,
						_enemy.incoming_damage_multiplier - total_bonus)
				if stype == StatusEffectData.StatusType.SLOWED:
					var slow_rev: float = float(state.get("slow_applied", SLOW_DELTA * state["stacks"]))
					_enemy.move_speed_multiplier += slow_rev
				# WEAKENED expiry: incoming_damage_multiplier already handled by damage_bonus block above
				if stype == StatusEffectData.StatusType.SILENCED:
					_enemy.can_attack = true
				if stype == StatusEffectData.StatusType.CONFUSED:
					_clear_confusion(state)

	# Second pass: remove group memberships and erase from _active (after stat-reverting side-effects above)
	for stype: int in to_remove:
		if STATUS_GROUPS.has(stype) and _enemy and is_instance_valid(_enemy):
			_enemy.remove_from_group(STATUS_GROUPS[stype])
		if stype == StatusEffectData.StatusType.BURNING:
			_clear_burn_vfx()
		_active.erase(stype)

	if not to_remove.is_empty():
		_rebuild_icons()

	if _active.is_empty():
		_overclock_flash_t = 0.0
		_reset_tint()
		queue_free()
		return

	var hit_flashing := _enemy != null and is_instance_valid(_enemy) and _enemy.is_hit_flashing()

	# Inline CONFUSED glitch tick (zero looping Tween allocations).
	if StatusEffectData.StatusType.CONFUSED in _active:
		if _overclock_flash_t > 0.0:
			_overclock_flash_t = maxf(0.0, _overclock_flash_t - delta)
		_glitch_accum += delta
		if _glitch_accum >= _GLITCH_INTERVAL:
			_glitch_accum -= _GLITCH_INTERVAL
			_tick_confusion_glitch(_active[StatusEffectData.StatusType.CONFUSED], hit_flashing)
		return

	# Inline OVERCLOCKED flash fade (zero Tween allocations).
	if _overclock_flash_t > 0.0:
		_overclock_flash_t = maxf(0.0, _overclock_flash_t - delta)
		if not hit_flashing and _enemy and is_instance_valid(_enemy) and is_instance_valid(_enemy.sprite):
			var base_col := get_current_tint()
			if _overclock_flash_t <= 0.0:
				_enemy.sprite.modulate = base_col
			else:
				var u := _overclock_flash_t / _OVERCLOCK_FLASH_DUR
				var oc: Color = TINT_COLORS[StatusEffectData.StatusType.OVERCLOCKED]
				_enemy.sprite.modulate = base_col.lerp(oc, u * u)
		return

	if _has_animated_tint and not hit_flashing:
		_tint_accum += delta
		if _tint_accum >= _TINT_UPDATE_INTERVAL:
			_tint_accum = 0.0
			if not is_instance_valid(_enemy) or _enemy.is_on_screen_cached():
				_update_tint()
	# Static tints are applied once in _rebuild_icons() — no per-frame work needed


func _apply_dot(data: StatusEffectData, stacks: int) -> void:
	if not _enemy or not is_instance_valid(_enemy):
		return
	var dmg := data.dps * data.tick_rate * stacks
	if not is_finite(dmg) or dmg <= 0.0:
		return
	if _enemy.health_component and is_instance_valid(_enemy.health_component):
		# DoT tickt weiter, nachdem die Quelle (Projektil/Waffe) freed wurde — dann ist
		# _dot_source ein totes Objekt und der typisierte take_damage-Param crasht
		# ("previously freed ... not a subclass"). Vor Gebrauch validieren und ggf.
		# auf den beim Apply aufgeloesten Owner-Player zurueckfallen.
		var src: Node = _dot_source if is_instance_valid(_dot_source) else (_dot_player if is_instance_valid(_dot_player) else null)
		if src != null:
			_enemy._last_hit_source = src
		var dealt: float = _enemy.health_component.take_damage(dmg, src)
		if dealt > 0.0 and is_instance_valid(_enemy) and _enemy.is_inside_tree() and _enemy.is_on_screen_cached():
			var tree := _enemy.get_tree()
			if tree and tree.current_scene:
				DamageNumber.spawn(
					tree.current_scene,
					_enemy.global_position + Vector2(randf_range(-8, 8), -10),
					dealt, false)


## Berechnet den aktuellen Ziel-Status-Tint ohne ihn direkt zu schreiben (fuer Hit-Flash-Harmonie).
func get_current_tint() -> Color:
	var reduced := SettingsManager != null and SettingsManager.get_reduced_motion()
	for stype: int in TINT_PRIORITY:
		if stype in _active:
			var color: Color = TINT_COLORS[stype]
			if reduced:
				return Color.WHITE.lerp(color, 0.6)
			var freq: float  = TINT_FREQ[stype]
			var t: float = absf(sin(_tint_elapsed * freq)) if freq > 0.0 else 1.0
			return Color.WHITE.lerp(color, lerpf(0.4, 0.85, t))
	return Color.WHITE


func _update_tint() -> void:
	if not is_instance_valid(_enemy) or not is_instance_valid(_enemy.sprite):
		return
	if _enemy.is_hit_flashing():
		return
	_enemy.sprite.modulate = get_current_tint()


## Loopendes Flammen-VFX am Gegner anhängen, solange BURNING aktiv ist.
func _spawn_burn_vfx() -> void:
	if _burn_vfx and is_instance_valid(_burn_vfx):
		return
	if not _enemy or not is_instance_valid(_enemy):
		return
	if not BurnFlames.can_spawn():
		return
	var vfx := BurnFlames.new()
	_enemy.add_child(vfx)
	vfx.setup(14.0)
	_burn_vfx = vfx


func _clear_burn_vfx() -> void:
	if _burn_vfx and is_instance_valid(_burn_vfx):
		_burn_vfx.queue_free()
	_burn_vfx = null


func _refresh_animated_tint_flag() -> void:
	_has_animated_tint = false
	for stype: int in TINT_PRIORITY:
		if stype in _active and TINT_FREQ[stype] > 0.0:
			_has_animated_tint = true
			return
	# No animated tint — apply current static tint once
	_update_tint()


func _flash_overclocked() -> void:
	if not is_instance_valid(_enemy) or not is_instance_valid(_enemy.sprite):
		return
	_overclock_flash_t = _OVERCLOCK_FLASH_DUR
	if not _enemy.is_hit_flashing():
		_enemy.sprite.modulate = TINT_COLORS[StatusEffectData.StatusType.OVERCLOCKED]


func _reset_tint() -> void:
	if is_instance_valid(_enemy) and is_instance_valid(_enemy.sprite) and not _enemy.is_hit_flashing():
		_enemy.sprite.modulate = Color.WHITE


## Aktualisiert das Icon-Array fuer den zentralen Single-Draw-Call StatusIconOverlay
## (ersetzt 1 Node2D + 8 ColorRect-Nodes pro betroffenem Gegner).
func _rebuild_icons() -> void:
	if not _enemy or not is_instance_valid(_enemy):
		return
	if _icon_colors.size() < MAX_STATUS_ICONS:
		_icon_colors.resize(MAX_STATUS_ICONS)
	var n := 0
	for stype: int in TINT_PRIORITY:
		if stype in _active and n < MAX_STATUS_ICONS:
			_icon_colors[n] = TINT_COLORS[stype]
			n += 1
	_icon_count = n
	if n > 0:
		if not _icon_registered:
			_icon_registered = true
			StatusIconOverlay.register_enemy(_enemy)
	elif _icon_registered:
		_icon_registered = false
		StatusIconOverlay.unregister_enemy(_enemy)
	_refresh_animated_tint_flag()


## CONFUSED: naechsten anderen Gegner als neues Ziel setzen, Original merken.
func _apply_confusion(state: Dictionary) -> void:
	if not _enemy or not is_instance_valid(_enemy):
		return
	state["original_target"] = _enemy.target
	var nearest := _nearest_other_enemy()
	if nearest:
		_enemy.target = nearest
	_start_glitch(state)


## Naechsten anderen Gegner finden (squared distance — Hot-Loop-freundlich).
func _nearest_other_enemy() -> Node2D:
	if not _enemy or not is_instance_valid(_enemy):
		return null
	var nearest: Node2D = null
	var nearest_dist: float = INF
	for node_raw: Variant in EnemyQueryCache.get_enemies():
		if not is_instance_valid(node_raw) or node_raw == _enemy or not (node_raw is Node2D):
			continue
		var node := node_raw as Node2D
		var d := _enemy.global_position.distance_squared_to(node.global_position)
		if d < nearest_dist:
			nearest_dist = d
			nearest = node
	return nearest


## D: Verwirrtes Ziel verloren -> neues nahes Ziel; sonst zurueck auf den Spieler,
## damit der Gegner nicht reglos einfriert.
func _reconfuse_retarget(_state: Dictionary) -> void:
	if not _enemy or not is_instance_valid(_enemy):
		return
	var nearest := _nearest_other_enemy()
	if nearest:
		_enemy.target = nearest
	else:
		_enemy._find_player()


const _GLITCH_PINK := Color(1.0,  0.08, 0.85, 1.0)
const _GLITCH_CYAN := Color(0.05, 0.95, 1.0,  1.0)

func _start_glitch(state: Dictionary) -> void:
	if not is_instance_valid(_enemy) or not is_instance_valid(_enemy.sprite):
		return
	if not state.has("orig_pos"):
		state["orig_pos"] = (_enemy.sprite as Node2D).position
	_glitch_accum = _GLITCH_INTERVAL


func _tick_confusion_glitch(state: Dictionary, hit_flashing: bool) -> void:
	if not is_instance_valid(_enemy) or not is_instance_valid(_enemy.sprite):
		return
	var sprite: Node2D = _enemy.sprite
	var orig_pos: Vector2 = state.get("orig_pos", Vector2.ZERO)
	# ADR-3 Reduced Motion: statischer CONFUSED-Tint ohne 14-Hz-Strobe oder Positions-Jitter.
	if SettingsManager and SettingsManager.get_reduced_motion():
		sprite.position = orig_pos
		if not hit_flashing:
			sprite.modulate = TINT_COLORS[StatusEffectData.StatusType.CONFUSED]
		return
	if not hit_flashing:
		sprite.modulate = _GLITCH_PINK if randf() < 0.5 else _GLITCH_CYAN
	if randf() < 0.35:
		sprite.position = orig_pos + Vector2(randf_range(-4.0, 4.0), randf_range(-2.0, 2.0))
	else:
		sprite.position = orig_pos


## CONFUSED abgelaufen: Original-Target wiederherstellen.
func _clear_confusion(state: Dictionary) -> void:
	if not _enemy or not is_instance_valid(_enemy):
		return
	if _enemy.sprite and is_instance_valid(_enemy.sprite):
		_enemy.sprite.position = state.get("orig_pos", Vector2.ZERO)
	var original_raw: Variant = state.get("original_target", null)
	if original_raw != null and is_instance_valid(original_raw) and original_raw is Node2D:
		_enemy.target = original_raw as Node2D
	elif _enemy.is_inside_tree():
		_enemy._find_player()
	else:
		_enemy.target = null


func _exit_tree() -> void:
	# Alle Boni sauber zuruecksetzen wenn Komponente entfernt wird (idempotent).
	_clear_burn_vfx()
	_icon_count = 0
	if not is_instance_valid(_enemy):
		_active.clear()
		_icon_registered = false
		return
	if _icon_registered:
		_icon_registered = false
		StatusIconOverlay.unregister_enemy(_enemy)
	if _enemy._status_component == self:
		_enemy._status_component = null
	if StatusEffectData.StatusType.CONFUSED in _active and is_instance_valid(_enemy.sprite):
		var cstate: Dictionary = _active[StatusEffectData.StatusType.CONFUSED]
		_enemy.sprite.position = cstate.get("orig_pos", Vector2.ZERO)
	for stype: int in _active:
		if STATUS_GROUPS.has(stype):
			_enemy.remove_from_group(STATUS_GROUPS[stype])
	for stype: int in _active:
		var state: Dictionary = _active[stype]
		var data: StatusEffectData = state["data"]
		# OVERCLOCKED ausgenommen: Bonus wurde nie auf incoming angewandt (siehe apply_effect)
		if data.damage_bonus > 0.0 and stype != StatusEffectData.StatusType.OVERCLOCKED:
			var total_bonus: float = float(state.get("dmg_bonus_applied", data.damage_bonus * state["stacks"]))
			_enemy.incoming_damage_multiplier = maxf(0.1,
				_enemy.incoming_damage_multiplier - total_bonus)
		if stype == StatusEffectData.StatusType.SLOWED:
			var slow_rev: float = float(state.get("slow_applied", SLOW_DELTA * state["stacks"]))
			_enemy.move_speed_multiplier += slow_rev
		if stype == StatusEffectData.StatusType.SILENCED:
			_enemy.can_attack = true
		if stype == StatusEffectData.StatusType.CONFUSED:
			_clear_confusion(state)
	_active.clear()
	_reset_tint()
