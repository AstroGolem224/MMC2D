extends RefCounted
## Tests: XP-Gem 4-Tier-System (SMALL/MEDIUM/LARGE/HUGE) mit Einzel-PNG-Texturen.
## Sichert: korrekte Enum-Werte, XP-Werte, HUGE = Summe der anderen 3, Texturen vorhanden.

const XPGemScript = preload("res://scripts/pickups/xp_gem.gd")

func run() -> Dictionary:
	var failures: Array[String] = []
	var passed := 0

	# --- 1. Enum hat genau 4 Werte: SMALL=0, MEDIUM=1, LARGE=2, HUGE=3 ---
	var expected_sizes := {
		"SMALL":  XPGemScript.GemSize.SMALL,
		"MEDIUM": XPGemScript.GemSize.MEDIUM,
		"LARGE":  XPGemScript.GemSize.LARGE,
		"HUGE":   XPGemScript.GemSize.HUGE,
	}
	if expected_sizes.size() == 4 \
			and expected_sizes["SMALL"]  == 0 \
			and expected_sizes["MEDIUM"] == 1 \
			and expected_sizes["LARGE"]  == 2 \
			and expected_sizes["HUGE"]   == 3:
		passed += 1
	else:
		failures.append("GemSize enum values unexpected: %s" % str(expected_sizes))

	# --- 2. XP_VALUES korrekt ---
	var xv: Dictionary = XPGemScript.XP_VALUES
	var xp_ok: bool = (
		xv.get(XPGemScript.GemSize.SMALL,  -1) == 2  and
		xv.get(XPGemScript.GemSize.MEDIUM, -1) == 4  and
		xv.get(XPGemScript.GemSize.LARGE,  -1) == 13 and
		xv.get(XPGemScript.GemSize.HUGE,   -1) == 19
	)
	if xp_ok:
		passed += 1
	else:
		failures.append("XP_VALUES wrong: SMALL=%d MEDIUM=%d LARGE=%d HUGE=%d" % [
			xv.get(XPGemScript.GemSize.SMALL, -1),
			xv.get(XPGemScript.GemSize.MEDIUM, -1),
			xv.get(XPGemScript.GemSize.LARGE, -1),
			xv.get(XPGemScript.GemSize.HUGE, -1),
		])

	# --- 3. HUGE == SMALL + MEDIUM + LARGE ---
	var sum_three: int = (
		xv.get(XPGemScript.GemSize.SMALL,  0) +
		xv.get(XPGemScript.GemSize.MEDIUM, 0) +
		xv.get(XPGemScript.GemSize.LARGE,  0)
	)
	var huge_val: int = xv.get(XPGemScript.GemSize.HUGE, -1)
	if huge_val == sum_three:
		passed += 1
	else:
		failures.append("HUGE (%d) != SMALL+MEDIUM+LARGE (%d)" % [huge_val, sum_three])

	# --- 4. GEM_TEX hat für jeden der 4 Tiers eine Texture2D ---
	var gem_tex: Dictionary = XPGemScript.GEM_TEX
	var tiers := [
		XPGemScript.GemSize.SMALL,
		XPGemScript.GemSize.MEDIUM,
		XPGemScript.GemSize.LARGE,
		XPGemScript.GemSize.HUGE,
	]
	var tex_ok := true
	var tex_failures: Array[String] = []
	for tier in tiers:
		var tex = gem_tex.get(tier, null)
		if not (tex is Texture2D):
			tex_ok = false
			tex_failures.append("tier %d has no Texture2D (got: %s)" % [tier, str(tex)])
	if tex_ok:
		passed += 1
	else:
		for f in tex_failures:
			failures.append(f)

	return {"passed": passed, "failed": failures.size(), "failures": failures}
