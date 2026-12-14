extends RefCounted
## Bug #28: Rutschige grüne Kantinen-Tiles.
## Kernzusicherung: is_slippery_world_pos() ist GENAU dann true, wenn _pick_tile() für
## dieselbe Zelle eines der beiden Slip-Tiles (_TIER3[0]/[1]) liefert — sonst würde der
## Spieler an Stellen rutschen, wo gar keine grünen Tiles gezeichnet sind (und umgekehrt).

const KantineFloorScript = preload("res://scripts/rooms/kantine_floor.gd")

func run() -> Dictionary:
	var failures: Array[String] = []
	var passed := 0

	var floor_node = KantineFloorScript.new()
	var ds: float = floor_node._draw_size
	var slip_a = floor_node._TIER3[0]
	var slip_b = floor_node._TIER3[1]

	var checked := 0
	var slippery := 0
	var mismatches := 0
	for tx in range(-80, 80):
		for ty in range(-40, 40):
			# Zellmitte → floor() trifft sicher tx/ty (keine FP-Kantenfehler).
			var world := Vector2((float(tx) + 0.5) * ds, (float(ty) + 0.5) * ds)
			var is_slip: bool = floor_node.is_slippery_world_pos(world)
			var tex = floor_node._pick_tile(tx, ty)
			var should_slip: bool = (tex == slip_a or tex == slip_b)
			checked += 1
			if is_slip:
				slippery += 1
			if is_slip != should_slip:
				mismatches += 1

	if mismatches == 0:
		passed += 1
	else:
		failures.append("is_slippery_world_pos mismatch vs _pick_tile in %d/%d cells" % [mismatches, checked])

	# Sanity: rutschige Tiles existieren (TIER3 ~3%, davon 2 von 3 PNGs), aber sind selten.
	if slippery > 0:
		passed += 1
	else:
		failures.append("no slippery cells in sample — detection likely broken")
	if slippery < checked / 3:
		passed += 1
	else:
		failures.append("too many slippery cells (%d/%d) — should be rare" % [slippery, checked])

	floor_node.free()
	return {"passed": passed, "failed": failures.size(), "failures": failures}
