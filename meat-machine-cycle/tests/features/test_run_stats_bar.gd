extends RefCounted
## PUSS-Stats-Bar: Zeitformatierung MM:SS.
const Bar = preload("res://scripts/ui/run_stats_bar.gd")

func run() -> Dictionary:
	var f: Array[String] = []
	var p := 0
	var want := {0.0: "00:00", 59.9: "00:59", 60.0: "01:00", 754.0: "12:34", 3600.0: "60:00", -5.0: "00:00"}
	for secs: float in want:
		var got: String = Bar.format_time(secs)
		if got == want[secs]: p += 1
		else: f.append("format_time(%s)=%s, want %s" % [secs, got, want[secs]])
	return {"passed": p, "failed": f.size(), "failures": f}
