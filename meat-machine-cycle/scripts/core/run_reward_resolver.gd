class_name RunRewardResolver
extends RefCounted
## GD-REV P2.2 / GD-003 — Zentrale, REINE Berechnung der Run-End-Rewards.
##
## resolve(ctx) liefert ein unveränderliches Breakdown-Dictionary (Basis, Kills, Räume, Bosse,
## Biome, Zeit, Streak, Multiplikator, finale NCPFs). KEINE Mutation, KEIN Save, KEINE Coins —
## das übernimmt MetaProgression.book_run_reward() im Delta-Modell (zahlt pro run_id
## nur den Zuwachs der kumulativen final_ncpfs; Re-Booking desselben Standes = 0).
## Screens rendern nur das Breakdown; Telemetrie kann dasselbe Dict als Payload nutzen.
##
## Formeln sind 1:1 aus victory_screen_controller / death_screen_controller übernommen
## (Baseline: tests/fixtures/design_review_2026_06_01/rewards.json).

## Spiegelt MetaProgression.COIN_GAIN_MULTIPLIER (1.5). Bei Änderung dort hier nachziehen.
const COIN_MULTIPLIER: float = 1.5
const TIME_BONUS_THRESHOLD_S: float = 1800.0


## ctx.outcome: "victory" | "death". Liefert {} bei unbekanntem Outcome.
static func resolve(ctx: Dictionary) -> Dictionary:
	match String(ctx.get("outcome", "")):
		"victory":
			return _resolve_victory(ctx)
		"death":
			return _resolve_death(ctx)
	return {}


static func _time_bonus(time_s: float) -> int:
	if not is_finite(time_s) or time_s <= TIME_BONUS_THRESHOLD_S:
		return 30
	@warning_ignore("integer_division")
	return maxi(0, 30 - int(time_s - TIME_BONUS_THRESHOLD_S) / 60)


## Delta-Booking-Annahme: final_ncpfs wächst über die Biome eines Runs monoton
## (kumulative Stats + steigende acm dominieren den abklingenden time_bonus).
## Emergente Eigenschaft, kein erzwungener Invariant — bei Formeländerungen prüfen.
static func _resolve_victory(ctx: Dictionary) -> Dictionary:
	var rooms: int = maxi(0, int(ctx.get("rooms", 0)))
	var kills: int = maxi(0, int(ctx.get("kills", 0)))
	var bosses: int = maxi(0, int(ctx.get("bosses", 0)))
	var biomes: int = maxi(0, int(ctx.get("biomes", 0)))
	var raw_time: float = float(ctx.get("time_s", 0.0))
	var time_s: float = maxf(0.0, raw_time) if is_finite(raw_time) else 0.0
	var streak: int = maxi(0, int(ctx.get("streak", 0)))
	var arena_index: int = maxi(0, int(ctx.get("arena_index", 0)))
	var is_final: bool = bool(ctx.get("is_final", false))

	var tb := _time_bonus(time_s)
	var sb := mini(streak * 5, 20)
	var acm := 1.0 + arena_index * 0.25
	var boss_pts := bosses * (15 if is_final else 10)
	var biome_pts := (biomes * 25) if is_final else 0
	var rooms_pts := rooms * 2
	var kills_pts := kills * 0.3
	var raw := maxi(0, int((rooms_pts + kills_pts + boss_pts + biome_pts + tb + sb) * acm))
	var final_ncpfs := maxi(0, int(raw * COIN_MULTIPLIER))

	return {
		"outcome": "victory", "is_final": is_final,
		"rooms_pts": rooms_pts, "kills_pts": kills_pts,
		"bosses_pts": boss_pts, "biomes_pts": biome_pts,
		"time_bonus": tb, "streak_bonus": sb, "arena_coin_mult": acm,
		"raw_meatcoins": raw, "coin_multiplier": COIN_MULTIPLIER,
		"final_ncpfs": final_ncpfs,
		"advance_streak": is_final,   # Final-Victory erhöht boss_kill_streak (in der Verbuchung)
	}


static func _resolve_death(ctx: Dictionary) -> Dictionary:
	var kills: int = maxi(0, int(ctx.get("kills", 0)))
	var golden_parachute: bool = bool(ctx.get("golden_parachute", false))
	var scrap: int = maxi(0, int(ctx.get("scrap", 0)))

	var base := scrap if golden_parachute else int(50 + kills * 0.1)
	var final_ncpfs := maxi(0, int(base * COIN_MULTIPLIER))

	return {
		"outcome": "death", "golden_parachute": golden_parachute,
		"ncpfs_base": base, "coin_multiplier": COIN_MULTIPLIER,
		"final_ncpfs": final_ncpfs,
		"advance_streak": false,
	}
