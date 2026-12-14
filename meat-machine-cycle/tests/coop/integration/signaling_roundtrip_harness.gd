extends Node
## Integration-Smoke: SignalingClient-Roundtrip über LIVE Supabase.
## Client→Host 'hello' und Host→Client 'offer' müssen per Poll bei der Gegenseite ankommen.
## Creds aus gitignored res://coop_net_config.cfg. Keine Creds → SKIP (kein Fail).
## Boot: godot --headless --path . res://tests/coop/integration/signaling_roundtrip_harness.tscn
## Exit 0 = PASS/SKIP, 1 = FAIL.

const TIMEOUT := 20.0
var _room := ""

func _ready() -> void:
	var cfg := SignalingClient.load_config()
	if cfg.is_empty():
		print("SIGNALING_SKIP no_config (res://coop_net_config.cfg fehlt)")
		get_tree().quit(0)
		return

	_room = "test_%d" % Time.get_ticks_usec()

	var host := SignalingClient.new()
	add_child(host)
	host.configure(cfg["url"], cfg["key"])
	var client := SignalingClient.new()
	add_child(client)
	client.configure(cfg["url"], cfg["key"])

	var host_got: Array = []
	var client_got: Array = []
	host.signal_received.connect(func(from_id: int, kind: String, payload: Dictionary) -> void:
		host_got.append({"from": from_id, "kind": kind, "payload": payload}))
	client.signal_received.connect(func(from_id: int, kind: String, payload: Dictionary) -> void:
		client_got.append({"from": from_id, "kind": kind, "payload": payload}))

	host.start_polling(_room, 1, 0.3)
	client.start_polling(_room, 2, 0.3)

	client.post_signal(_room, 2, 1, "hello", {"v": "x"})
	host.post_signal(_room, 1, 2, "offer", {"sdp": "dummy"})

	var ok := false
	var t := 0.0
	while t < TIMEOUT:
		await get_tree().create_timer(0.3).timeout
		t += 0.3
		var host_has_hello := false
		for e in host_got:
			if e["kind"] == "hello" and e["from"] == 2 and e["payload"].get("v", "") == "x":
				host_has_hello = true
		var client_has_offer := false
		for e in client_got:
			if e["kind"] == "offer" and e["from"] == 1 and e["payload"].get("sdp", "") == "dummy":
				client_has_offer = true
		if host_has_hello and client_has_offer:
			ok = true
			break

	host.stop_polling()
	client.stop_polling()
	await host.clear_room(_room)

	if ok:
		print("SIGNALING_PASS roundtrip host_got=%d client_got=%d" % [host_got.size(), client_got.size()])
		get_tree().quit(0)
	else:
		print("SIGNALING_FAIL host_got=%s client_got=%s" % [str(host_got), str(client_got)])
		get_tree().quit(1)
