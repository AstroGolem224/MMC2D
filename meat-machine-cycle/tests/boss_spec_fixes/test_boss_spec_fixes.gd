extends RefCounted
## Boss-Spec-Fixes — statische Source-Assertions (2026-06-14).
## Autoload/scene-abhaengiger Boss-Code wird headless NICHT instanziiert (Boot haengt,
## siehe reference_mmc_headless_tests) — daher Source-Contains-Assertions wie tests/ceo_boss.

const ENEMY_BASE := "res://scripts/enemies/enemy_base.gd"
const ENEMY_CHASE := "res://scripts/enemies/states/enemy_chase.gd"
const BOSS_ATTACK := "res://scripts/enemies/states/boss_attack.gd"
const ABTEILUNG := "res://scripts/enemies/abteilungsleiter_boss.gd"
const CEO_MECH := "res://scripts/enemies/ceo_mech.gd"
const TRIBUNAL_MEMBER := "res://scripts/enemies/tribunal_member.gd"
const TRIBUNAL_BOSS := "res://scripts/enemies/hr_tribunal_boss.gd"
const PRINTER := "res://scripts/enemies/printer_jam_boss.gd"
const SCREEN_FX := "res://scripts/systems/screen_fx.gd"
const INVERT_SHADER := "res://assets/shaders/screen_invert.gdshader"
const HR_MANAGER := "res://scripts/enemies/hr_manager.gd"
const COMPLIANCE := "res://scripts/enemies/compliance_officer.gd"
const REVIEWER_ATTACK := "res://scripts/enemies/states/performance_reviewer_attack.gd"

var _passed := 0
var _failures: Array[String] = []


func _ok(cond: bool, msg: String) -> void:
	if cond: _passed += 1
	else: _failures.append(msg)


func _read(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	return f.get_as_text()


## Schneidet den Quelltext einer Funktion bis zur naechsten top-level `func `.
func _func_body(src: String, signature: String) -> String:
	var start := src.find(signature)
	if start < 0:
		return ""
	var rest := src.substr(start + signature.length())
	var next_func := rest.find("\nfunc ")
	return rest if next_func < 0 else rest.substr(0, next_func)


func run() -> Dictionary:
	_test_decoration_enemy_base()
	_test_decoration_movement_states()
	_test_decoration_abteilungsleiter()
	_test_decoration_custom_movement_bosses()
	_test_ceo_salvo_radial8()
	_test_ceo_drone_respawn()
	_test_abteilungsleiter_stretch()
	_test_tribunal_member_revive()
	_test_tribunal_boss_revive()
	_test_cosmetic_toner()
	_test_cosmetic_invert_flash()
	_test_cosmetic_hr_glitch()
	_test_cosmetic_compliance_dome()
	_test_cosmetic_reviewer_telegraph()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


# ── A: Decoration Pass-through + Slow ──────────────────────────────────────────

func _test_decoration_enemy_base() -> void:
	var src := _read(ENEMY_BASE)
	_ok(src != "", "enemy_base nicht lesbar")
	_ok(src.contains("var decoration_speed_multiplier"),
		"enemy_base braucht decoration_speed_multiplier-Slot")
	var fn := _func_body(src, "func _update_boss_decoration_interaction(")
	_ok(fn != "", "_update_boss_decoration_interaction fehlt")
	_ok(fn.contains("_wants_decoration_passthrough"),
		"_update_boss_decoration_interaction muss ueber _wants_decoration_passthrough gaten")
	_ok(src.contains("is_in_group(\"boss\")"),
		"Default-Gate _wants_decoration_passthrough muss auf Gruppe boss pruefen")
	_ok(fn.contains("DecorationQueryCache"),
		"_update_boss_decoration_interaction muss DecorationQueryCache nutzen")
	_ok(fn.contains("add_collision_exception_with"),
		"Bosse muessen Collision-Exceptions auf Decorations setzen (Pass-through)")
	_ok(fn.contains("decoration_speed_multiplier"),
		"_update_boss_decoration_interaction muss decoration_speed_multiplier setzen")
	# Treiber sitzt in _process (Render-Frame): laeuft auch wenn ein Boss festklemmt
	# (kein Physics-Move) und ueberlebt _physics_process-Overrides der Boss-Subklassen.
	var proc := _func_body(src, "func _process(")
	_ok(proc.contains("_update_boss_decoration_interaction"),
		"_process muss _update_boss_decoration_interaction treiben (zentral, ueberlebt Subklassen-Overrides)")


func _test_decoration_movement_states() -> void:
	var chase := _read(ENEMY_CHASE)
	_ok(chase.contains("decoration_speed_multiplier"),
		"enemy_chase muss decoration_speed_multiplier in den Speed einrechnen")
	var atk := _read(BOSS_ATTACK)
	_ok(atk.contains("decoration_speed_multiplier"),
		"boss_attack muss decoration_speed_multiplier in den Speed einrechnen")


func _test_decoration_abteilungsleiter() -> void:
	var src := _read(ABTEILUNG)
	# Anti-Wedge laeuft zentral aus EnemyBase._process — der Boss braucht keinen eigenen Call mehr.
	_ok(src.contains("decoration_speed_multiplier"),
		"abteilungsleiter chase/charge muss decoration_speed_multiplier einrechnen (50%-Slow)")


## Regression: bewegliche Bosse mit eigenem _physics_process (ohne super()) muessen den
## 50%-Slow in ihre Lokomotions-velocity einrechnen. Anti-Wedge (Pass-through) deckt
## EnemyBase._process zentral ab; der Slow MUSS aber pro Custom-Movement-Boss eingerechnet
## werden, sonst phasen sie mit voller Geschwindigkeit durch Decorations.
func _test_decoration_custom_movement_bosses() -> void:
	var bosses := [
		"agile_transformation_boss", "gewichtheber_boss", "merger_megalith_boss",
		"pl_schrottgolem_boss", "der_betriebsrat_boss", "chief_wellbeing_officer_boss",
		"pl_aktenvernichter_boss", "board_member_construct_boss", "kantine_suppentopf_boss",
		"reorg_committee_boss",
	]
	for b in bosses:
		var src := _read("res://scripts/enemies/%s.gd" % b)
		_ok(src.contains("decoration_speed_multiplier"),
			"%s muss decoration_speed_multiplier in seine velocity einrechnen (50%%-Slow)" % b)


# ── B: CEO-Mech ────────────────────────────────────────────────────────────────

func _test_ceo_salvo_radial8() -> void:
	var src := _read(CEO_MECH)
	var fn := _func_body(src, "func _fire_spread_salvo(")
	_ok(fn != "", "_fire_spread_salvo fehlt")
	_ok(src.contains("SALVO_COUNT"), "CEO braucht SALVO_COUNT-Konstante (radiale Salve)")
	_ok(fn.contains("TAU"), "_fire_spread_salvo muss radial (TAU) feuern, nicht gezielte 4")
	# Die alten gezielten Grad-Offsets duerfen nicht mehr drin sein.
	_ok(not fn.contains("-30.0"), "_fire_spread_salvo darf nicht mehr die 4 gezielten Grad-Offsets nutzen")


func _test_ceo_drone_respawn() -> void:
	var src := _read(CEO_MECH)
	_ok(src.contains("DRONE_RESPAWN_INTERVAL"), "CEO braucht DRONE_RESPAWN_INTERVAL")
	_ok(src.contains("_drone_respawn_timer"), "CEO braucht _drone_respawn_timer (regelmaessiges Nachspawnen)")


# ── C: Abteilungsleiter Stretch-VFX ────────────────────────────────────────────

func _test_abteilungsleiter_stretch() -> void:
	var src := _read(ABTEILUNG)
	_ok(src.contains("func _play_charge_stretch("),
		"abteilungsleiter braucht _play_charge_stretch (kinetischer Stretch-VFX)")
	var charge := _func_body(src, "func _start_charge(")
	_ok(charge.contains("_play_charge_stretch"),
		"_start_charge muss _play_charge_stretch ausloesen")


# ── D: HR-Tribunal Revive (woertlich) ──────────────────────────────────────────

func _test_tribunal_member_revive() -> void:
	var src := _read(TRIBUNAL_MEMBER)
	_ok(src.contains("_permanently_dead"), "TribunalMember braucht _permanently_dead-Flag")
	_ok(src.contains("var _revive_timer"), "TribunalMember braucht eigenen _revive_timer (per Member)")
	_ok(src.contains("REVIVE_WINDOW"), "TribunalMember braucht REVIVE_WINDOW (10s)")
	_ok(src.contains("REVIVE_HP_PCT"), "TribunalMember braucht REVIVE_HP_PCT (30%)")
	var enter := _func_body(src, "func _enter_dead_state(")
	_ok(enter.contains("monitoring = true"),
		"Down-State muss Hurtbox AN lassen (zweiter Todesstoss moeglich)")
	_ok(enter.contains("set_hp_from_fraction") or enter.contains("DOWN_STATE_HP"),
		"Down-State braucht kleinen HP-Pool fuer den zweiten Todesstoss")
	_ok(src.contains("func _finalize_death("),
		"TribunalMember braucht _finalize_death (permanenter Ausschluss)")
	var died := _func_body(src, "func _on_died(")
	_ok(died.contains("_in_dead_state") and died.contains("_finalize_death"),
		"_on_died: zweiter Todesstoss im Down-State muss finalisieren")
	var phys := _func_body(src, "func _physics_process(")
	_ok(phys.contains("_revive_timer") and phys.contains("revive("),
		"_physics_process muss _revive_timer runterzaehlen und revive() ausloesen")
	_ok(src.contains("_wants_decoration_passthrough"),
		"TribunalMember muss _wants_decoration_passthrough ueberschreiben (Decoration-Pass-through)")


func _test_tribunal_boss_revive() -> void:
	var src := _read(TRIBUNAL_BOSS)
	_ok(src.contains("func on_member_permanently_died("),
		"Boss braucht on_member_permanently_died (Member meldet permanenten Tod)")
	_ok(src.contains("boss_died.emit"),
		"Boss muss boss_died.emit aufrufen wenn alle permanent tot")
	_ok(src.contains("is_compliance_alive"),
		"Compliance-DR-Logik (is_compliance_alive) muss erhalten bleiben")


# ── E: Kosmetik ────────────────────────────────────────────────────────────────

func _test_cosmetic_toner() -> void:
	var src := _read(PRINTER)
	_ok(src.contains("_TONER_COLOR"),
		"Printer braucht _TONER_COLOR-Konstante (neongruener Toner)")
	# Gruen-Kanal muss dominieren (neongruen).
	_ok(src.contains("_TonerVisual") and src.contains("_TONER_COLOR"),
		"_TonerVisual muss _TONER_COLOR verwenden")


func _test_cosmetic_invert_flash() -> void:
	var sfx := _read(SCREEN_FX)
	_ok(sfx.contains("func invert_flash("), "ScreenFX braucht invert_flash()")
	_ok(FileAccess.file_exists(INVERT_SHADER), "screen_invert.gdshader muss existieren")
	var ceo := _read(CEO_MECH)
	_ok(ceo.contains("invert_flash"), "CEO Phase-3 muss invert_flash ausloesen")


func _test_cosmetic_hr_glitch() -> void:
	var src := _read(HR_MANAGER)
	_ok(src.contains("1.4"), "HR-Manager muss Sprite um 1.4x skalieren")
	_ok(src.contains("ShaderMaterial") or src.contains("glitch"),
		"HR-Manager braucht Glitch-Shader")


func _test_cosmetic_compliance_dome() -> void:
	var src := _read(COMPLIANCE)
	_ok(src.contains("_ready") and (src.contains("Line2D") or src.contains("_dome") or src.contains("draw_arc")),
		"Compliance Officer braucht dunkelblaue Schutzkuppel")


func _test_cosmetic_reviewer_telegraph() -> void:
	var src := _read(REVIEWER_ATTACK)
	_ok(src.contains("telegraph") or src.contains("_telegraph"),
		"Performance Reviewer braucht Ziel-Laserlinien-Telegraph vor dem Burst")
	_ok(src.contains("Line2D"),
		"Reviewer-Telegraph muss Linien (Line2D) zeichnen")
