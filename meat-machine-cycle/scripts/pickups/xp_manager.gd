## XP Manager — Tracks player XP, handles leveling, triggers upgrades.
## Attach to ArenaMain or as Autoload.
## XP curve: each level needs more XP (base * 1.2^level).

class_name XPManager
extends Node

# GD-REV P3.2: XP-Kurve liegt in BalanceConfig (einzige Quelle). Formel bleibt hier.
var _balance: BalanceConfig = BalanceConfig.get_config()

var current_xp: int = 0
var current_level: int = 1
var xp_to_next_level: int = 1   # in _ready aus BalanceConfig gesetzt
var xp_multiplier: float = 1.0

## Per-Spieler-Signale (attributed mode, M4). Im Default-Modus bleiben die globalen
## EventBus-Signale die Quelle (SP unverändert).
signal leveled_up(level: int)
signal xp_changed_local(current_xp: int, to_next: int, level: int)

## M4: aktiviert den per-Spieler-Modus VOR add_child/_ready. Dann hängt der Manager NICHT
## am globalen EventBus.xp_gem_collected (sonst bekäme jeder Spieler jedes Gem), sondern
## wird per add_xp() direkt gefüttert und emittiert per-Instanz-Signale.
var _attributed: bool = false

func setup_attributed() -> void:
	_attributed = true


func _ready() -> void:
	if not _attributed and EventBus:
		EventBus.xp_gem_collected.connect(_on_xp_collected)
		EventBus.xp_multiplier_changed.connect(_on_xp_multiplier_changed)
	_recalc_xp_needed()
	_emit_xp_changed()


## STAB-101: EventBus (Autoload) ueberlebt diesen szenengebundenen Manager — Connections
## beim Szenenwechsel trennen, sonst feuern XP-Events auf eine freigegebene Instanz.
func _exit_tree() -> void:
	if EventBus:
		if EventBus.xp_gem_collected.is_connected(_on_xp_collected):
			EventBus.xp_gem_collected.disconnect(_on_xp_collected)
		if EventBus.xp_multiplier_changed.is_connected(_on_xp_multiplier_changed):
			EventBus.xp_multiplier_changed.disconnect(_on_xp_multiplier_changed)


const MAX_XP_NEEDED: int = 1_000_000_000


func _on_xp_multiplier_changed(multiplier: float) -> void:
	if not is_finite(multiplier):
		return
	xp_multiplier = clampf(multiplier, 0.0, 100.0)


func _on_xp_collected(value: int) -> void:
	add_xp(value)


## Akkumuliert XP (mit Multiplikatoren), löst Level-Ups aus. Public, damit der attributed-
## Modus direkt gefüttert werden kann (Gem → einsammelnder Spieler, M4-A.2).
func add_xp(value: int) -> void:
	if value <= 0:
		return
	var global_xp: float = RunManager.BALANCE_XP_FROM_GEMS_MULT if RunManager else 1.1
	## Per-Biom-XP-Faktor. Enthält seit PT-04 zwei Anteile:
	##   1. die Biom-Tiefe (1.0 + arena_index * 0.25), gesetzt im _ready der Arena — vorher
	##      lief das über EventBus.xp_multiplier_changed und war wirkungslos, weil dieser
	##      Manager zum Emit-Zeitpunkt noch gar nicht existierte;
	##   2. per-Biom-Normalisierung für Biome mit vielen schwachen Low-HP-Gegnern
	##      (Cloud multipliziert 1.5 drauf), ohne sie tankiger zu machen.
	## Koop: der lokale RunManager der Clients ist nicht repliziert und trägt nur Defaults —
	## deshalb den host-gebroadcasteten run_state lesen (identisch zu enemy_base).
	var biome_xp: float = 1.0
	if CoopManager and CoopManager.is_coop():
		biome_xp = CoopManager.run_state_value("biome_xp_multiplier", 1.0)
	elif RunManager:
		biome_xp = RunManager.biome_xp_multiplier
	var safe_xp_mult: float = xp_multiplier if is_finite(xp_multiplier) else 1.0
	var safe_global: float = global_xp if is_finite(global_xp) else 1.1
	var safe_biome: float = biome_xp if is_finite(biome_xp) else 1.0
	var debug_xp: float = BalanceDebugOverlay.get_xp_mult() if BalanceDebugOverlay else 1.0
	var safe_debug_xp: float = debug_xp if is_finite(debug_xp) else 1.0
	var buff_xp: float = 1.0
	var owner_p: Node = get_parent() if _attributed else (PlayerQueryCache.get_local_player() if PlayerQueryCache else null)
	if is_instance_valid(owner_p) and "stats" in owner_p and owner_p.stats != null:
		var raw_buff_xp := float(owner_p.stats.temp_xp_mult)
		if is_finite(raw_buff_xp):
			buff_xp = clampf(raw_buff_xp, 0.1, 5.0)
	var raw_gain: float = float(value) * maxf(0.0, safe_xp_mult) * maxf(0.0, safe_global) * maxf(0.0, safe_biome) * maxf(0.0, safe_debug_xp) * buff_xp
	if not is_finite(raw_gain) or raw_gain <= 0.0:
		return
	var gain: int = mini(MAX_XP_NEEDED, int(ceilf(minf(float(MAX_XP_NEEDED), raw_gain))))
	current_xp = mini(MAX_XP_NEEDED, current_xp + gain)
	while current_xp >= xp_to_next_level:
		current_xp -= xp_to_next_level
		current_level += 1
		_recalc_xp_needed()
		if not _attributed and RunManager:
			RunManager.xp_level = current_level
			RunManager.xp_current = current_xp
		if _attributed:
			leveled_up.emit(current_level)
		elif EventBus:
			EventBus.player_leveled_up.emit(current_level)
	if not _attributed and RunManager:
		RunManager.xp_level = current_level
		RunManager.xp_current = current_xp
	_emit_xp_changed()


## Setzt Level und XP zu Beginn eines neuen Bioms auf Level 1 (0 XP) zurück,
## sodass der Charakter wieder normal levelt während bestehende Power-Ups erhalten bleiben.
func reset_level_for_biome() -> void:
	current_level = 1
	current_xp = 0
	_recalc_xp_needed()
	if not _attributed and RunManager:
		RunManager.xp_level = current_level
		RunManager.xp_current = current_xp
	_emit_xp_changed()


func _get_current_arena_index() -> int:
	if CoopManager and CoopManager.is_coop():
		return maxi(0, int(CoopManager.run_state_value("arena_index", 0)))
	if RunManager:
		return maxi(0, RunManager.arena_index)
	return 0


func _recalc_xp_needed() -> void:
	# Cap exponent & float result before int() cast so extreme Endless levels never overflow int64 to negative -> 1.
	var exp_pow: float = minf(float(maxi(0, current_level - 1)), 200.0)
	var arena_idx: int = _get_current_arena_index()
	var needed_f: float
	if arena_idx <= 0:
		# Biom 1: schneller Build-Aufbau (16 * 1.2^(level-1))
		needed_f = float(_balance.xp_base_to_level) * pow(_balance.xp_scaling, exp_pow)
	else:
		# Ab Biom 2 (nach Biom 1): Ziel-Pacing ~1 Power-Up/Minute ohne Level-1-Startburst.
		# Skaliert mit arena_scale (= 1 + arena_index * 0.25), sodass die Biom-Tiefen-XP
		# (biome_xp_multiplier) ausgeglichen wird, waehrend Biomspezifische Normalisierungen
		# (z. B. Cloud *= 1.5 fuer Low-HP-Mobs) wirksam bleiben.
		var arena_scale: float = 1.0 + float(arena_idx) * 0.25
		needed_f = float(_balance.xp_post_biome1_base) * arena_scale * pow(_balance.xp_post_biome1_scaling, exp_pow)
	if not is_finite(needed_f) or needed_f > float(MAX_XP_NEEDED):
		xp_to_next_level = MAX_XP_NEEDED
	else:
		xp_to_next_level = maxi(1, int(needed_f))


func _emit_xp_changed() -> void:
	if _attributed:
		xp_changed_local.emit(current_xp, xp_to_next_level, current_level)
	elif EventBus:
		EventBus.xp_changed.emit(current_xp, xp_to_next_level, current_level)
