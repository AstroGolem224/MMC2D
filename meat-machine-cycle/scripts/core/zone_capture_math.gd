class_name ZoneCaptureMath
extends RefCounted
## Progress is normalized; only leaving the zone causes half-speed decay.

const FILL_TIME: float = 13.5
const DECAY_RATE_MULT: float = 0.5


static func advance(progress: float, delta: float, occupied: bool) -> float:
	var rate := 1.0 if occupied else -DECAY_RATE_MULT
	return clampf(progress + maxf(delta, 0.0) * rate / FILL_TIME, 0.0, 1.0)
