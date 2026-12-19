## HoverNameProbe — pollt die Maus, findet das Objekt darunter (Physics Point Query)
## und treibt das HUD-Cursor-Label. Hält außerdem den Inspect-Freeze-State (Taste P).
## Läuft auch bei get_tree().paused (PROCESS_MODE_ALWAYS).
extends Node2D

const Resolver := preload("res://scripts/systems/hover_name_resolver.gd")

const _RELEVANT_GROUPS := ["player", "boss", "enemy", "pickup", "projectile", "decoration"]
const _DECO_FALLBACK_RADIUS := 48.0
const _MAX_CLIMB_DEPTH := 8

var _hud: MMCHud
var _inspect_active: bool = false

# CPU-04: Point-Query nicht jeden Frame. Wiederverwendete Query-Params + Treffer-Array
# (pick_best iteriert nur, speichert keine Referenz → Reuse sicher). Drossel: nur bei
# Mausbewegung neu auflösen. Steht der Cursor still, bleibt Ziel/Name/Position identisch.
var _point_params: PhysicsPointQueryParameters2D
var _query_entities: Array = []
var _last_query_world_pos: Vector2 = Vector2.INF
var _has_query_cache: bool = false
var _cached_target: Node = null
var _hud_showing: bool = false


func setup(hud: MMCHud) -> void:
	_hud = hud
	if hud == null:
		push_warning("HoverNameProbe.setup() erhielt null-HUD — Hover-Namen werden nicht angezeigt.")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if SettingsManager and SettingsManager.has_signal("show_asset_names_on_hover_changed"):
		if not SettingsManager.show_asset_names_on_hover_changed.is_connected(_on_hover_setting_changed):
			SettingsManager.show_asset_names_on_hover_changed.connect(_on_hover_setting_changed)
	_sync_process_state()


func _exit_tree() -> void:
	if SettingsManager and SettingsManager.has_signal("show_asset_names_on_hover_changed"):
		if SettingsManager.show_asset_names_on_hover_changed.is_connected(_on_hover_setting_changed):
			SettingsManager.show_asset_names_on_hover_changed.disconnect(_on_hover_setting_changed)
	if _inspect_active:
		_inspect_active = false
		var tree := get_tree()
		if tree and not (GameManager and (GameManager.is_paused or GameManager.has_blocking_modal())):
			tree.paused = false
	_cached_target = null
	_hud = null


func _on_hover_setting_changed(_enabled: bool) -> void:
	_sync_process_state()


func _sync_process_state() -> void:
	var should_run := _inspect_active or (SettingsManager != null and SettingsManager.get_show_asset_names_on_hover())
	set_process(should_run)
	if not should_run:
		_has_query_cache = false
		_cached_target = null
		_hide_hud_once()


## Inspect-Freeze MUSS hier (Probe, PROCESS_MODE_ALWAYS) gehandhabt werden, nicht in
## arena_main: bei get_tree().paused stoppt arena_main und empfängt kein Input mehr,
## sonst ließe sich der Freeze mit P nicht wieder aufheben.
func _unhandled_input(event: InputEvent) -> void:
	if OptionsMenu and OptionsMenu.visible:
		return
	var menu_open: bool = GameManager and GameManager.is_paused
	if event.is_action_pressed(&"inspect_freeze"):
		# Bei offenem Menü oder fremdem Modal (UpgradeSelection/WeaponSwapPanel) besitzt
		# das Modal den Pausen-Zustand → P ignorieren (kein Pause-Desync).
		if menu_open:
			return
		if not _inspect_active and CoopManager and CoopManager.is_coop():
			return
		if not _inspect_active and (get_tree().paused or (GameManager and GameManager.has_blocking_modal())):
			return
		toggle_inspect()
		var vp := get_viewport()
		if vp:
			vp.set_input_as_handled()
	elif _inspect_active and not menu_open and event.is_action_pressed(&"pause"):
		# ESC im Inspect: Pausenmenü ÖFFNEN (statt Freeze zu beenden). Das Bild bleibt
		# eingefroren und der Hover-Name latcht (siehe _process) — so zeigt der
		# Bugreport-Screenshot Objekt + Name. Resume entpaust → Self-Heal beendet Inspect.
		if GameManager and not GameManager.has_blocking_modal():
			GameManager.pause_game()
		var vp := get_viewport()
		if vp:
			vp.set_input_as_handled()


func _hide_hud_once() -> void:
	if _hud_showing and is_instance_valid(_hud):
		_hud.hide_hover_name()
		_hud_showing = false


func _process(_dt: float) -> void:
	# Self-Heal: wurde der Baum von außen (Menü/State-Wechsel) entpaust, Inspect beenden.
	if _inspect_active and not get_tree().paused:
		_inspect_active = false
		if is_instance_valid(_hud):
			_hud.set_inspect_active(false)
		_sync_process_state()
		if not is_processing():
			return

	# Menü über aktivem Inspect offen (ESC gedrückt): Hover-Name EINFRIEREN — nicht
	# aktualisieren/ausblenden, auch wenn der Cursor zum Menü wandert. So zeigt der
	# Bugreport-Screenshot weiter Objekt + Name an der letzten Hover-Position.
	if _inspect_active and GameManager and GameManager.is_paused:
		return

	var menu_paused := GameManager and GameManager.is_paused
	var enabled := _inspect_active or (not menu_paused and SettingsManager and SettingsManager.get_show_asset_names_on_hover())
	if not enabled:
		_has_query_cache = false
		_cached_target = null
		_hide_hud_once()
		return

	var world_pos := get_global_mouse_position()
	if not is_finite(world_pos.x) or not is_finite(world_pos.y):
		_hide_hud_once()
		return
	# Drossel: nur bei Mausbewegung neu auflösen. Cache-Invalidierung auch, wenn das
	# zuletzt aufgelöste Ziel inzwischen freigegeben wurde (Entity zerstört, Cursor still).
	# Godot 4.8: freed_obj != null ist false, aber typeof == TYPE_OBJECT && !is_instance_valid!
	var moved := not _has_query_cache or world_pos != _last_query_world_pos
	var stale := typeof(_cached_target) == TYPE_OBJECT and not is_instance_valid(_cached_target)
	if moved or stale:
		var target := _entity_under_cursor(world_pos)
		if target == null:
			target = _nearest_decoration(world_pos)
		_cached_target = target
		_last_query_world_pos = world_pos
		_has_query_cache = true

	if not is_instance_valid(_cached_target):
		_cached_target = null
		_hide_hud_once()
		return

	var name_text := Resolver.resolve_display_name(_cached_target)
	if name_text == "" or not is_instance_valid(_hud):
		_hide_hud_once()
		return
	var vp := get_viewport()
	if not vp:
		return
	_hud.show_hover_name(name_text, vp.get_mouse_position())
	_hud_showing = true


## Point Query an der Mausposition; liefert den höchstpriorisierten Entity-Root.
func _entity_under_cursor(world_pos: Vector2) -> Node:
	var w2d := get_world_2d()
	if w2d == null or w2d.direct_space_state == null:
		return null
	var space := w2d.direct_space_state
	if _point_params == null:
		_point_params = PhysicsPointQueryParameters2D.new()
		_point_params.collide_with_areas = true
		_point_params.collide_with_bodies = true
		_point_params.collision_mask = 0xFFFFFFFF
	_point_params.position = world_pos
	var hits := space.intersect_point(_point_params, 32)
	_query_entities.clear()
	for h in hits:
		var c: Variant = h.get("collider")
		if is_instance_valid(c) and c is Node:
			_query_entities.append(_entity_root(c as Node))
	return Resolver.pick_best(_query_entities)


## Klettert von einem Collider zum sinnvollen Entity-Root (Gruppe/enemy_data/meta).
func _entity_root(c: Node) -> Node:
	var n: Node = c
	var depth := 0
	while n != null and depth < _MAX_CLIMB_DEPTH:
		if n.has_method("get_display_name") or n.get("enemy_data") != null or n.has_meta("display_name"):
			return n
		for g in _RELEVANT_GROUPS:
			if n.is_in_group(g):
				return n
		n = n.get_parent()
		depth += 1
	return c


## Fallback für rein visuelle Deko ohne Collision.
func _nearest_decoration(world_pos: Vector2) -> Node:
	if not DecorationQueryCache:
		return null
	var best: Node2D = null
	var best_d_sq := _DECO_FALLBACK_RADIUS * _DECO_FALLBACK_RADIUS
	for d in DecorationQueryCache.get_decorations():
		if not is_instance_valid(d):
			continue
		var d_sq := d.global_position.distance_squared_to(world_pos)
		if d_sq < best_d_sq:
			best_d_sq = d_sq
			best = d
	return best


# ── Inspect-Freeze API (von arena_main aufgerufen) ─────────────────
func toggle_inspect() -> void:
	if not _inspect_active:
		if CoopManager and CoopManager.is_coop():
			return                      # kein lokaler Tree-Freeze im Koop (ENet-Desync)
		if GameManager and (GameManager.is_paused or GameManager.has_blocking_modal()):
			return                      # nicht starten, wenn Menü oder Modal aktiv ist
		if get_tree().paused:
			return                      # anderes System besitzt die Pause
		_inspect_active = true
		get_tree().paused = true
		_sync_process_state()
	else:
		exit_inspect()
		return
	if is_instance_valid(_hud):
		_hud.set_inspect_active(true)


func exit_inspect() -> void:
	if not _inspect_active:
		return
	_inspect_active = false
	var tree := get_tree()
	if tree and not (GameManager and (GameManager.is_paused or GameManager.has_blocking_modal())):
		tree.paused = false
	if is_instance_valid(_hud):
		_hud.set_inspect_active(false)
	_sync_process_state()


func is_inspect_active() -> bool:
	return _inspect_active
