extends Node
## Repro: kompletter Boss-Wellen-Durchlauf in arena_main wie in der echten Session —
## Welle 0 (printer) toeten, Welle 1 (abteilungsleiter) toeten, dann CEO-Welle (2x),
## ersten Mech toeten und _bosses_alive/Mech B beobachten.
## godot --headless --path . res://tests/manual/repro_ceo_arena.tscn

var _phase := 0
var _arena: Node = null
var _mech_b: Node = null
var _watch_frames := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_parent().remove_child.call_deferred(self)
	get_tree().root.add_child.call_deferred(self)
	await get_tree().process_frame
	await get_tree().process_frame
	if GameManager:
		GameManager.game_mode = "campaign"
	get_tree().change_scene_to_file("res://scenes/arenas/arena_main.tscn")


func _bosses() -> Array:
	return get_tree().get_nodes_in_group("boss").filter(
		func(n: Node) -> bool: return is_instance_valid(n))


func _kill(n: Node) -> void:
	(n.get_node("HealthComponent") as HealthComponent).take_damage(9999999.0)


func _alive() -> Variant:
	return _arena.get("_bosses_alive") if is_instance_valid(_arena) else "?"


func _process(_delta: float) -> void:
	if get_tree().paused:
		get_tree().paused = false
	var cs := get_tree().current_scene
	match _phase:
		0:
			if cs and cs.get("_arena_timer") != null:
				_arena = cs
				_arena.set("_arena_timer", 178.0)
				print("[repro] Arena gefunden -> Welle 0 (t=178)")
				_phase = 1
		1:
			var b := _bosses()
			if b.size() >= 1:
				print("[repro] Welle-0-Boss: %s, alive=%s -> kill" % [b[0].name, _alive()])
				_kill(b[0])
				_phase = 2
		2:
			if _bosses().is_empty():
				print("[repro] Welle 0 tot, alive=%s -> Welle 1 (t=358)" % [_alive()])
				_arena.set("_arena_timer", 358.0)
				_phase = 3
		3:
			var b := _bosses()
			if b.size() >= 1:
				print("[repro] Welle-1-Boss: %s, alive=%s -> kill" % [b[0].name, _alive()])
				_kill(b[0])
				_phase = 4
		4:
			if _bosses().is_empty():
				print("[repro] Welle 1 tot, alive=%s -> CEO-Welle (t=538)" % [_alive()])
				_arena.set("_arena_timer", 538.0)
				_phase = 5
		5:
			var b := _bosses()
			if b.size() >= 2:
				print("[repro] CEO-Welle: %s, alive=%s -> beide auf Phase 3 druecken" % [b.map(func(n: Node) -> String: return n.name), _alive()])
				_mech_b = b[1]
				for m in b:
					var hc: HealthComponent = m.get_node("HealthComponent")
					hc.take_damage(hc.current_hp * 0.85)  # ~15% Rest -> Phase 3
				_watch_frames = 0
				_phase = 50
		50:
			# 20s Phase-3-Kampf simulieren (Aerial-Loop, Bomben, Untouchable-Zyklen)
			_watch_frames += 1
			if _watch_frames % 120 == 0:
				var b := _bosses()
				print("[repro] Phase3-Kampf t+%ds: bosse=%d alive=%s phasen=%s" % [
					_watch_frames / 60, b.size(), _alive(),
					b.map(func(n: Node) -> Variant: return n.get("current_phase"))])
			if _watch_frames >= 1200:
				var b := _bosses()
				if b.size() < 2:
					print("[repro] SCHON VOR DEM KILL despawnt! bosse=%d alive=%s" % [b.size(), _alive()])
					get_tree().quit(1)
					return
				print("[repro] -> kill Mech A (%s)" % (b[0] as Node).name)
				_mech_b = b[1] if b[0] != _mech_b else b[0]
				_kill(b[0] if b[1] == _mech_b else b[1])
				_watch_frames = 0
				_phase = 6
		6:
			_watch_frames += 1
			if _watch_frames == 60 and is_instance_valid(_mech_b):
				print("[repro] simuliere Despawn: queue_free(Mech B) OHNE Tod, alive=%s" % [_alive()])
				_mech_b.queue_free()
			if _watch_frames % 60 == 0:
				print("[repro] t+%ds: alive=%s transitioning=%s scene=%s" % [
					_watch_frames / 60, _alive(),
					_arena.get("_transitioning") if is_instance_valid(_arena) else "?",
					get_tree().current_scene.scene_file_path.get_file() if get_tree().current_scene else "?"])
			var arena_gone := not is_instance_valid(_arena) or get_tree().current_scene != _arena
			var transitioning: bool = is_instance_valid(_arena) and bool(_arena.get("_transitioning"))
			if arena_gone or transitioning:
				print("[repro] WATCHDOG GREIFT: Arena schliesst ab (frame %d) — FIX OK" % _watch_frames)
				get_tree().quit(0)
				return
			if _watch_frames >= 900:
				print("[repro] FIX VERSAGT: nach 15s keine Victory-Transition, alive=%s" % [_alive()])
				get_tree().quit(1)
