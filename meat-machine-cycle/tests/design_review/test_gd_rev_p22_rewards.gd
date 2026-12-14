extends RefCounted
## GD-REV-2026-06-01 Phase 2 — P2.2: RunRewardResolver (pure) + idempotente Verbuchung.
## Resolver wird gegen die P0.2-Baseline-Fixture rewards.json geprüft (Verhalten unverändert).
## Booking-Idempotenz auf frischer MetaProgression-Instanz (persist=false → kein Save-IO).
## Lauf: bash tests/run_all.sh

const FIXTURE := "res://tests/fixtures/design_review_2026_06_01/rewards.json"

var _passed := 0
var _failures: Array[String] = []

func _ok(cond: bool, msg: String) -> void:
	if cond: _passed += 1
	else: _failures.append(msg)


func run() -> Dictionary:
	_test_resolver_matches_fixture()
	_test_resolver_immutable()
	_test_booking_idempotent()
	_test_booking_delta_multi_biome()
	_test_screens_have_no_reward_mutation()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


func _load_fixture() -> Dictionary:
	var raw := FileAccess.get_file_as_string(FIXTURE)
	var d: Variant = JSON.parse_string(raw)
	return d if typeof(d) == TYPE_DICTIONARY else {}


# ── Resolver == Baseline-Fixture ─────────────────────────────────────────────
func _test_resolver_matches_fixture() -> void:
	var fx := _load_fixture()
	# victory_midrun
	_check_victory(fx, "victory_midrun")
	_check_victory(fx, "victory_final")
	_check_death(fx, "death_normal")
	_check_death(fx, "death_golden_parachute")


func _check_victory(fx: Dictionary, key: String) -> void:
	if not fx.has(key):
		_failures.append("Fixture-Key %s fehlt" % key); return
	var inp: Dictionary = fx[key]["input"]
	var exp: Dictionary = fx[key]["expected"]
	var bd: Dictionary = RunRewardResolver.resolve({
		"outcome": "victory",
		"is_final": bool(inp["is_final"]),
		"rooms": int(inp["rooms"]), "kills": int(inp["kills"]),
		"bosses": int(inp["bosses"]), "biomes": int(inp["biomes"]),
		"time_s": float(inp["time_s"]), "streak": int(inp["streak"]),
		"arena_index": int(inp["arena_index"]),
	})
	_ok(int(bd.get("raw_meatcoins", -1)) == int(exp["raw_meatcoins"]),
		"%s raw_meatcoins: %s != %s" % [key, bd.get("raw_meatcoins"), exp["raw_meatcoins"]])
	_ok(int(bd.get("final_ncpfs", -1)) == int(exp["granted_after_coin_mult"]),
		"%s final_ncpfs: %s != %s" % [key, bd.get("final_ncpfs"), exp["granted_after_coin_mult"]])
	_ok(int(bd.get("time_bonus", -1)) == int(exp["time_bonus"]),
		"%s time_bonus falsch" % key)
	_ok(int(bd.get("streak_bonus", -1)) == int(exp["streak_bonus"]),
		"%s streak_bonus falsch" % key)
	_ok(is_equal_approx(float(bd.get("arena_coin_mult", -1.0)), float(exp["arena_coin_mult"])),
		"%s arena_coin_mult falsch" % key)


func _check_death(fx: Dictionary, key: String) -> void:
	if not fx.has(key):
		_failures.append("Fixture-Key %s fehlt" % key); return
	var inp: Dictionary = fx[key]["input"]
	var exp: Dictionary = fx[key]["expected"]
	var bd: Dictionary = RunRewardResolver.resolve({
		"outcome": "death",
		"kills": int(inp["kills"]),
		"golden_parachute": bool(inp["golden_parachute"]),
		"scrap": int(inp["scrap"]),
	})
	_ok(int(bd.get("ncpfs_base", -1)) == int(exp["ncpfs_base"]),
		"%s ncpfs_base: %s != %s" % [key, bd.get("ncpfs_base"), exp["ncpfs_base"]])
	_ok(int(bd.get("final_ncpfs", -1)) == int(exp["granted_after_coin_mult"]),
		"%s final_ncpfs: %s != %s" % [key, bd.get("final_ncpfs"), exp["granted_after_coin_mult"]])


# ── Resolver liefert reine Daten (keine Mutation von ctx) ────────────────────
func _test_resolver_immutable() -> void:
	var ctx := {"outcome": "death", "kills": 100, "golden_parachute": false, "scrap": 0}
	var before := ctx.duplicate(true)
	RunRewardResolver.resolve(ctx)
	_ok(ctx == before, "resolve() hat den Eingabe-Context mutiert")


# ── Delta-Verbuchung: Re-Booking desselben Standes zahlt 0 ──────────────────
func _test_booking_idempotent() -> void:
	var mp = load("res://scripts/core/meta_progression.gd").new()
	if mp == null:
		_failures.append("MetaProgression-Instanz nicht erstellbar"); return
	mp.meat_coins = 0
	mp.ncpf_earned_total = 0
	var bd := RunRewardResolver.resolve({
		"outcome": "death", "kills": 300, "golden_parachute": false, "scrap": 0,
	})
	var final: int = int(bd["final_ncpfs"])

	var first: int = mp.book_run_reward(bd, 42, false)
	_ok(first == final, "Erste Verbuchung zahlte %d statt %d" % [first, final])
	_ok(mp.meat_coins == final, "Verbuchung schrieb %d statt %d" % [mp.meat_coins, final])
	_ok(mp.ncpf_earned_total == final, "ncpf_earned_total falsch nach Verbuchung")

	# Gleicher Stand, gleiche run_id erneut (Screen-Reopen): Delta 0.
	var second: int = mp.book_run_reward(bd, 42, false)
	_ok(second == 0, "Re-Booking desselben Standes zahlte %d statt 0" % second)
	_ok(mp.meat_coins == final, "Doppelverbuchung hat erneut ausgezahlt (%d)" % mp.meat_coins)
	_ok(mp.ncpf_earned_total == final, "Doppelverbuchung hat ncpf_earned_total erhöht")

	# Andere run_id: zahlt wieder voll.
	var third: int = mp.book_run_reward(bd, 43, false)
	_ok(third == final, "Neue run_id zahlte %d statt %d" % [third, final])
	_ok(mp.meat_coins == final * 2, "Zweite run_id zahlte nicht erneut aus")

	if mp is Node:
		(mp as Node).free()


# ── Delta-Verbuchung über mehrere Biome eines Runs ───────────────────────────
func _test_booking_delta_multi_biome() -> void:
	var mp = load("res://scripts/core/meta_progression.gd").new()
	if mp == null:
		_failures.append("MetaProgression-Instanz nicht erstellbar"); return
	mp.meat_coins = 0
	mp.ncpf_earned_total = 0
	mp.boss_kill_streak = 0
	const RID := 77

	# Biom 1: kumulativ 100 → zahlt 100.
	var d1: int = mp.book_run_reward({"final_ncpfs": 100, "advance_streak": false}, RID, false)
	_ok(d1 == 100, "Biom 1 zahlte %d statt 100" % d1)

	# Biom 2: kumulativ 250 → zahlt nur das Delta 150.
	var d2: int = mp.book_run_reward({"final_ncpfs": 250, "advance_streak": false}, RID, false)
	_ok(d2 == 150, "Biom 2 zahlte %d statt 150 (Delta)" % d2)
	_ok(mp.meat_coins == 250, "Kumulativ %d statt 250 nach Biom 2" % mp.meat_coins)

	# Tod danach: Death-Formel (57) unter bereits Gezahltem → Delta 0, kein Abzug.
	var d3: int = mp.book_run_reward({"final_ncpfs": 57, "advance_streak": false}, RID, false)
	_ok(d3 == 0, "Death unter bereits Gezahltem zahlte %d statt 0" % d3)
	_ok(mp.meat_coins == 250, "Death-Booking hat Kontostand verändert (%d)" % mp.meat_coins)

	# Final-Victory: kumulativ 400 → Delta 150, Streak GENAU einmal.
	var d4: int = mp.book_run_reward({"final_ncpfs": 400, "advance_streak": true}, RID, false)
	_ok(d4 == 150, "Final zahlte %d statt 150 (Delta)" % d4)
	_ok(mp.boss_kill_streak == 1, "Streak nach Final %d statt 1" % mp.boss_kill_streak)

	# Final-Reopen: Delta 0 UND Streak bleibt bei 1.
	var d5: int = mp.book_run_reward({"final_ncpfs": 400, "advance_streak": true}, RID, false)
	_ok(d5 == 0, "Final-Reopen zahlte %d statt 0" % d5)
	_ok(mp.boss_kill_streak == 1, "Final-Reopen erhöhte Streak erneut (%d)" % mp.boss_kill_streak)
	_ok(mp.ncpf_earned_total == 400, "ncpf_earned_total %d statt 400" % mp.ncpf_earned_total)

	# Subtilster Branch: Erst-Booking mit Delta 0, aber advance_streak=true
	# (z.B. Final-Formel unter bereits Gezahltem) → Streak MUSS trotzdem +1.
	const RID2 := 78
	mp.book_run_reward({"final_ncpfs": 100, "advance_streak": false}, RID2, false)
	var d6: int = mp.book_run_reward({"final_ncpfs": 100, "advance_streak": true}, RID2, false)
	_ok(d6 == 0, "0-Delta-Final zahlte %d statt 0" % d6)
	_ok(mp.boss_kill_streak == 2, "0-Delta-Final erhöhte Streak nicht (%d statt 2)" % mp.boss_kill_streak)

	if mp is Node:
		(mp as Node).free()


# ── Screens enthalten keine persistente Reward-Mutation mehr ─────────────────
func _test_screens_have_no_reward_mutation() -> void:
	for path in ["res://scripts/ui/victory_screen_controller.gd", "res://scripts/ui/death_screen_controller.gd"]:
		var src := FileAccess.get_file_as_string(path)
		_ok(not src.contains("add_coins("),
			"%s mutiert Coins noch direkt (add_coins)" % path.get_file())
		_ok(not src.contains("ncpf_earned_total +="),
			"%s mutiert ncpf_earned_total noch direkt" % path.get_file())
		_ok(not src.contains("boss_kill_streak +="),
			"%s mutiert boss_kill_streak noch direkt" % path.get_file())
		_ok(src.contains("RunRewardResolver"),
			"%s nutzt den RunRewardResolver nicht" % path.get_file())
		_ok(src.contains("book_run_reward"),
			"%s verbucht nicht über book_run_reward" % path.get_file())
