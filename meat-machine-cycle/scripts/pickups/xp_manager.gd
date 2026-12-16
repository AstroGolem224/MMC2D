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


func _on_xp_multiplier_changed(multiplier: float) -> void:
	xp_multiplier = maxf(0.0, multiplier)


func _on_xp_collected(value: int) -> void:
	add_xp(value)


## Akkumuliert XP (mit Multiplikatoren), löst Level-Ups aus. Public, damit der attributed-
## Modus direkt gefüttert werden kann (Gem → einsammelnder Spieler, M4-A.2).
func add_xp(value: int) -> void:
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
	current_xp += int(ceilf(float(value) * xp_multiplier * global_xp * biome_xp))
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


func _recalc_xp_needed() -> void:
	# maxi(1,...) guards against int overflow at extreme levels turning to 0
	xp_to_next_level = maxi(1, int(_balance.xp_base_to_level * pow(_balance.xp_scaling, current_level - 1)))


func _emit_xp_changed() -> void:
	if _attributed:
		xp_changed_local.emit(current_xp, xp_to_next_level, current_level)
	elif EventBus:
		EventBus.xp_changed.emit(current_xp, xp_to_next_level, current_level)
