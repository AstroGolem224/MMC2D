extends Node
## Headless WebRTC-Watchdog-Test: join_game_internet auf einen Raum OHNE Host muss nach
## dem Connect-Timeout sauber connection_failed feuern (statt still zu hängen) — Review-Fix #1.
## Keine Supabase-Config → SKIP. Exit 0 = PASS/SKIP, 1 = FAIL (kein Timeout).

func _ready() -> void:
	if SignalingClient.load_config().is_empty():
		print("WEBRTC_WD_SKIP no_config")
		get_tree().quit(0)
		return
	CoopManager.internet_connect_timeout_s = 2.0
	var got := {"failed": false}
	CoopManager.connection_failed.connect(func(reason: String) -> void:
		print("WEBRTC_WD_FAILED reason=%s" % reason)
		got["failed"] = true)
	var room := "wd_%d" % Time.get_ticks_usec()
	CoopManager.join_game_internet(room)
	# Timeout 2s + Puffer.
	await get_tree().create_timer(8.0).timeout
	if got["failed"] and not CoopManager.is_coop():
		print("WEBRTC_WD_PASS watchdog fired + session left")
		get_tree().quit(0)
	else:
		print("WEBRTC_WD_FAIL failed=%s is_coop=%s" % [str(got["failed"]), str(CoopManager.is_coop())])
		get_tree().quit(1)
