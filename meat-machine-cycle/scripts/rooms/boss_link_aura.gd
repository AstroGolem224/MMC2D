class_name BossLinkAura
extends Node2D
## Verbund-Aura der 3 Server-Rack-Bosse: solange >=2 Racks leben, bekommen alle
## lebenden 15% Schadensreduktion (aura_damage_multiplier=0.85). Visualisiert durch
## cyan Line2D-Verbindungen (Dreieck) zwischen den lebenden Bossen; bei Treffer auf
## einen buffed Boss blitzt seine Linie grellweiss auf.
##
## Wird von server_room_main beim Triplex-Spawn erzeugt: add_child + setup(_rack_refs).
## Bei Tod eines Racks ruft server_room_main notify_death() auf.

const AURA_DR: float = 0.85
const LINE_COLOR := Color(0.3, 0.9, 1.0, 0.55)
const FLASH_COLOR := Color(1.0, 1.0, 1.0, 0.95)
const LINE_WIDTH: float = 3.0
## M5-Politur: Hit-Flash-Broadcast pro Rack drosseln (Treffer kommen sehr häufig; der Flash-Tween
## dauert 0.22s, öfter senden ist verschwendet). Nur host-seitig relevant.
const FLASH_THROTTLE_MS: int = 150
var _last_flash_ms: Dictionary = {}  ## boss.instance_id -> letzter Broadcast-Tick

var _bosses: Array = []          # alle Racks (auch tote -> via _alive gefiltert)
## M5-Politur: true für die Koop-Client-Aura — zeichnet nur die Verbund-Linien, schreibt KEINE
## aura_damage_multiplier (DR ist host-autoritativ) und verkabelt keine Hurtbox-Signale.
var visual_only: bool = false
var _lines: Array[Line2D] = []
## Endpunkte pro Linie als typisierte Parallel-Arrays (Index == _lines-Index) —
## erspart get_meta-Variant-Lookups im Per-Frame-Pfad.
var _line_a: Array[Node2D] = []
var _line_b: Array[Node2D] = []


func setup(bosses: Array) -> void:
	_bosses = bosses.duplicate()
	z_as_relative = false
	z_index = -4000          # ueber Floor/Zonen, unter den Bossen (Y-Sort > -4000)
	# Client-Aura (visual_only): keine Hurtbox-Hit-Flash-Verkabelung (Treffer feuern dort nicht).
	if not visual_only:
		for b in _bosses:
			if is_instance_valid(b) and b is Node and (b as Node).has_node("Hurtbox"):
				var hb := (b as Node).get_node("Hurtbox")
				if hb.has_signal("hit_received"):
					hb.hit_received.connect(_on_boss_hit.bind(b))
	_refresh()


## Von server_room_main._on_rack_died gerufen (nach _racks_alive -= 1).
func notify_death() -> void:
	_refresh()


func _alive() -> Array:
	return _bosses.filter(func(b): return is_instance_valid(b) and b is Node and not (b as Node).is_queued_for_deletion())


func _refresh() -> void:
	var alive := _alive()
	var dr := AURA_DR if alive.size() >= 2 else 1.0
	# DR ist host-autoritativ — die Client-Aura (visual_only) zeichnet nur, schreibt nichts.
	if not visual_only:
		for b in alive:
			b.aura_damage_multiplier = dr
	## Selektiv: nur Linien entfernen, deren Endpunkt gestorben ist (statt Full-Rebuild).
	var keep_lines: Array[Line2D] = []
	var keep_a: Array[Node2D] = []
	var keep_b: Array[Node2D] = []
	for i in _lines.size():
		var l := _lines[i]
		var a := _line_a[i]
		var b := _line_b[i]
		if is_instance_valid(l) and is_instance_valid(a) and alive.has(a) and is_instance_valid(b) and alive.has(b):
			keep_lines.append(l)
			keep_a.append(a)
			keep_b.append(b)
		elif is_instance_valid(l):
			l.queue_free()
	_lines = keep_lines
	_line_a = keep_a
	_line_b = keep_b
	if alive.size() >= 2:
		for i in alive.size():
			for j in range(i + 1, alive.size()):
				var bi := alive[i] as Node2D
				var bj := alive[j] as Node2D
				var already := false
				for k in _lines.size():
					if (_line_a[k] == bi and _line_b[k] == bj) or (_line_a[k] == bj and _line_b[k] == bi):
						already = true
						break
				if already:
					continue
				var l := Line2D.new()
				l.width = LINE_WIDTH
				l.default_color = LINE_COLOR
				## Punkte einmalig anlegen — _process setzt sie danach in-place
				## (set_point_position), keine PackedVector2Array-Allokation pro Frame.
				l.points = PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
				add_child(l)
				_lines.append(l)
				_line_a.append(bi)
				_line_b.append(bj)
	## Ohne Linien (<2 Racks) keinen Per-Frame-Call mehr verbrennen.
	set_process(not _lines.is_empty())


func _process(_delta: float) -> void:
	var reduced_motion: bool = SettingsManager != null and SettingsManager.get_reduced_motion()
	var t := Time.get_ticks_msec() * 0.005
	var active_map := WrapMapData.active_map_data
	var max_dx := active_map.width * 0.55 if active_map != null else INF
	var max_dy := active_map.height * 0.55 if (active_map != null and active_map.wrap_y) else INF
	for i in _lines.size():
		var l := _lines[i]
		if not is_instance_valid(l):
			continue
		var a := _line_a[i]
		var b := _line_b[i]
		if is_instance_valid(a) and is_instance_valid(b):
			var delta_pos := a.global_position - b.global_position
			if absf(delta_pos.x) > max_dx or absf(delta_pos.y) > max_dy:
				l.visible = false
				continue
			l.visible = true
			l.set_point_position(0, to_local(a.global_position))
			l.set_point_position(1, to_local(b.global_position))
			l.width = LINE_WIDTH if reduced_motion else LINE_WIDTH * (1.0 + 0.15 * sin(t))


func _on_boss_hit(_dmg: float, _kb: float, _dir: Vector2, _src: Node, boss: Node) -> void:
	flash_for(boss)
	# M5-Politur: Hit-Flash an Clients broadcasten (throttled pro Rack). Nur host-seitig — die
	# visual_only-Client-Aura verkabelt hit_received nicht, daher feuert das dort nie selbst.
	if CoopManager.is_coop() and CoopManager.is_host() and is_instance_valid(boss) and is_inside_tree():
		var now := Time.get_ticks_msec()
		var key := boss.get_instance_id()
		if now - int(_last_flash_ms.get(key, -100000)) >= FLASH_THROTTLE_MS:
			_last_flash_ms[key] = now
			var tree := get_tree()
			if tree == null:
				return
			var arena := tree.get_first_node_in_group("wave_arena")
			if arena and arena.has_method("coop_broadcast_aura_flash"):
				arena.call("coop_broadcast_aura_flash", String(boss.name))


## Lässt die Verbund-Linien, die `boss` berühren, kurz grellweiss aufblitzen. Host-lokal aus
## _on_boss_hit, client-seitig aus dem _rpc_aura_flash-Broadcast (über server_room_main).
func flash_for(boss: Node) -> void:
	if SettingsManager and SettingsManager.get_reduced_motion():
		return
	for i in _lines.size():
		var l := _lines[i]
		if not is_instance_valid(l):
			continue
		if _line_a[i] == boss or _line_b[i] == boss:
			l.default_color = FLASH_COLOR
			l.width = LINE_WIDTH * 2.2
			# Tween an Line2D binden, damit queue_free() bei Rack-Tod den Tween sofort stoppt.
			var tw := l.create_tween()
			tw.tween_property(l, "default_color", LINE_COLOR, 0.22)
			tw.parallel().tween_property(l, "width", LINE_WIDTH, 0.22)
