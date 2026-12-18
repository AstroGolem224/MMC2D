## GameManager — Globale Spielzustände, Szenenwechsel, Pause
## Zweck: Zentrale Instanz für den Grobzustand des Spiels und Pause-Logik.
## Abhängigkeiten: EventBus (Autoload).
## Autoload: Als Singleton oder über Main-Szene-Baum erreichbar.
## Invariante: current_state und is_paused sollten konsistent gehalten werden.

extends Node

enum GameState {
	MAIN_MENU,
	RUN_ACTIVE,
	UPGRADE_SELECTION,
	SHOP,
	BOSS_INTRO,
	DEAD,
	VICTORY,
	EVENT_ROOM,
	BETWEEN_ARENAS,
}

var current_state: GameState = GameState.MAIN_MENU
var is_paused: bool = false
var game_mode: String = ""  # "campaign" or "arena"

## NEW: Selected character for current run
var selected_character: CharacterData

# ── Threaded Szenenwechsel (LOAD-401) ───────────────────────────────────────────
## Schwere Szenenwechsel (Biome/Arena) laufen über ResourceLoader.load_threaded_request,
## während ein Loading-Overlay den Blackscreen/Freeze auf HDD überdeckt.
## Leichte UI-Menüs wechseln weiterhin synchron via get_tree().change_scene_to_file.
const _LOAD_POLL_INTERVAL: float = 0.05   # 50ms — flüssiges Progress-Polling
const _LOAD_TIMEOUT: float = 30.0          # Sicherheitsabbruch, nie ewig im Loading hängen

var _transition_active: bool = false       # Re-Entrancy-Guard
var _loading_overlay: CanvasLayer = null   # lebt auf dem Autoload, überlebt Szenenwechsel
var _loading_label: Label = null
var _loading_bar: ProgressBar = null

const _BLOCKING_MODAL_NAMES: Array[String] = ["UpgradeSelection", "WeaponSwapPanel", "FirstRunOverlay"]

func _ready() -> void:
	# Immer laufen lassen, damit Pause-Menü und Spielzustand auch bei get_tree().paused=true reagieren
	process_mode = Node.PROCESS_MODE_ALWAYS
	if EventBus:
		EventBus.player_died.connect(_on_player_died)

func _exit_tree() -> void:
	if EventBus and EventBus.player_died.is_connected(_on_player_died):
		EventBus.player_died.disconnect(_on_player_died)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_handle_focus_lost()

func _handle_focus_lost(allow_headless: bool = false) -> void:
	if not allow_headless and DisplayServer.get_name() == "headless":
		return
	if CoopManager and CoopManager.is_coop():
		return
	if current_state != GameState.RUN_ACTIVE:
		return
	if is_paused or _transition_active:
		return
	var tree := get_tree()
	if tree == null or tree.paused:
		return
	if has_blocking_modal():
		return
	if tree.get_first_node_in_group("player") == null:
		return
	pause_game()

func has_blocking_modal() -> bool:
	if OptionsMenu and OptionsMenu.visible:
		return true
	if current_state in [GameState.UPGRADE_SELECTION, GameState.SHOP, GameState.DEAD, GameState.VICTORY]:
		return true
	var tree := get_tree()
	var scene := tree.current_scene if tree else null
	if scene != null and is_instance_valid(scene):
		for modal_name: String in _BLOCKING_MODAL_NAMES:
			var modal := scene.find_child(modal_name, true, false)
			if modal is CanvasItem and (modal as CanvasItem).is_visible_in_tree():
				return true
			if modal is CanvasLayer and (modal as CanvasLayer).visible and not bool(modal.get("_dismissed")):
				return true
	return false

func _on_player_died() -> void:
	current_state = GameState.DEAD

func set_state(new_state: GameState) -> void:
	current_state = new_state
	# Pause des Baumes abhängig vom Zustand: Upgrade/Shop blockieren Gameplay, Run nicht
	match new_state:
		GameState.RUN_ACTIVE:
			get_tree().paused = false
		GameState.UPGRADE_SELECTION, GameState.SHOP:
			get_tree().paused = true
		GameState.DEAD:
			get_tree().paused = false
		_:
			pass

func pause_game() -> void:
	if has_blocking_modal():
		return
	is_paused = true
	get_tree().paused = true
	if EventBus:
		EventBus.pause_toggled.emit(true)

func resume_game() -> void:
	is_paused = false
	get_tree().paused = false
	if EventBus:
		EventBus.pause_toggled.emit(false)

func quit_to_main_menu() -> void:
	if OptionsMenu and OptionsMenu.has_method("close_immediate") and (OptionsMenu.visible or bool(OptionsMenu.get("_is_closing"))):
		OptionsMenu.close_immediate(false)
	current_state = GameState.MAIN_MENU
	is_paused = false
	get_tree().paused = false
	if CoopManager and CoopManager.is_coop():
		CoopManager.leave()
	if RunManager:
		RunManager.force_reset_run()
	if MusicManager:
		MusicManager.stop_all()
	# Leichte Menü-Szene → synchron (kein Loading-Overlay nötig).
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


# ── Geteilte Transition-API (LOAD-401) ──────────────────────────────────────────

## Wechselt threaded zu einer (schweren) Szene: load_threaded_request → Polling →
## change_scene_to_packed. Ein Loading-Overlay überdeckt den Ladevorgang.
## Bei FAILED/INVALID_RESOURCE bzw. Timeout: synchroner Fallback (change_scene_to_file),
## damit der Spieler nie dauerhaft im Loading-Screen festhängt.
## Re-Entrancy: ein laufender Wechsel blockiert weitere Aufrufe.
##
## WICHTIG zur Reihenfolge: Caller müssen Run-/RunManager-Setup VOR diesem Aufruf
## erledigen (start_run, prepare_retry, …) — die alte Szene lebt bis change_scene_to_packed
## noch, danach übernimmt die _ready() der neuen Szene den restlichen Setup.
func transition_to_scene(path: String) -> void:
	if path.is_empty():
		push_error("[GameManager] transition_to_scene: leerer Pfad")
		return
	if _transition_active:
		push_warning("[GameManager] transition_to_scene: Wechsel läuft bereits, ignoriere '%s'" % path)
		return
	_transition_active = true
	_run_threaded_transition(path)


## Asynchrone Coroutine: lädt threaded, pollt Status, blendet Overlay ein/aus.
func _run_threaded_transition(path: String) -> void:
	_show_loading_overlay()
	# Mindestens einen Frame warten, damit das Overlay garantiert gezeichnet wird,
	# bevor der (potenziell blockierende) erste Loader-Zugriff passiert.
	await get_tree().process_frame
	if not is_instance_valid(self) or not is_inside_tree():
		_transition_active = false
		return

	var err := ResourceLoader.load_threaded_request(path)
	if err != OK:
		push_warning("[GameManager] load_threaded_request fehlgeschlagen (%d) für '%s' → synchroner Fallback" % [err, path])
		_finish_transition_fallback(path)
		return

	var elapsed: float = 0.0
	var progress: Array = []
	while true:
		var status := ResourceLoader.load_threaded_get_status(path, progress)
		match status:
			ResourceLoader.THREAD_LOAD_LOADED:
				var packed := ResourceLoader.load_threaded_get(path) as PackedScene
				if packed == null:
					push_warning("[GameManager] threaded result kein PackedScene für '%s' → Fallback" % path)
					_finish_transition_fallback(path)
					return
				_finish_transition_packed(packed)
				return
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				_update_loading_progress(progress[0] if progress.size() > 0 else 0.0)
			ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				push_warning("[GameManager] threaded load Status=%d für '%s' → synchroner Fallback" % [status, path])
				_finish_transition_fallback(path)
				return
			_:
				pass

		elapsed += _LOAD_POLL_INTERVAL
		if elapsed >= _LOAD_TIMEOUT:
			push_warning("[GameManager] threaded load Timeout für '%s' → synchroner Fallback" % path)
			_finish_transition_fallback(path)
			return
		# ignore_time_scale=true: Lade-Polling darf bei Death-Slow/Hit-Freeze nicht einfrieren.
		await get_tree().create_timer(_LOAD_POLL_INTERVAL, true, false, true).timeout
		if not is_instance_valid(self) or not is_inside_tree():
			_transition_active = false
			return


## Wechselt zur fertig geladenen PackedScene und räumt den Transition-State auf.
func _finish_transition_packed(packed: PackedScene) -> void:
	if OptionsMenu and OptionsMenu.has_method("close_immediate") and (OptionsMenu.visible or bool(OptionsMenu.get("_is_closing"))):
		OptionsMenu.close_immediate(false)
	var tree := get_tree()
	if tree:
		tree.paused = false
		var err := tree.change_scene_to_packed(packed)
		if err != OK:
			push_error("[GameManager] change_scene_to_packed fehlgeschlagen (%d)" % err)
	_end_transition()


## Synchroner Fallback wenn das threaded Laden scheitert — niemals im Loading hängen bleiben.
func _finish_transition_fallback(path: String) -> void:
	if OptionsMenu and OptionsMenu.has_method("close_immediate") and (OptionsMenu.visible or bool(OptionsMenu.get("_is_closing"))):
		OptionsMenu.close_immediate(false)
	var tree := get_tree()
	if tree:
		tree.paused = false
		tree.change_scene_to_file(path)
	_end_transition()


## Overlay ausblenden + Guard zurücksetzen. Overlay erst nach einem Frame freigeben,
## damit es den Scene-Swap noch überdeckt (kein kurzer Blackscreen-Flash).
func _end_transition() -> void:
	if is_inside_tree():
		await get_tree().process_frame
	if not is_instance_valid(self):
		return
	# R2-REN-03: Nach dem Scene-Swap den hdr_2d-Viewport-State re-synchronisieren.
	# Einmal pro Transition (nicht pro Node/tree_changed!) — beide Pfade
	# (packed + Fallback) laufen durch _end_transition, daher der einzige,
	# nicht-spammende Chokepoint. Der Root-Viewport steht hier garantiert
	# (process_frame nach change_scene_*), Setting und Viewport sind wieder konsistent.
	if SettingsManager and SettingsManager.has_method("reapply_hdr_2d"):
		SettingsManager.reapply_hdr_2d()
	_hide_loading_overlay()
	_transition_active = false


# ── Loading-Overlay (programmatisch, minimal, on-brand dunkel) ───────────────────

func _show_loading_overlay() -> void:
	if _loading_overlay and is_instance_valid(_loading_overlay):
		if _loading_label and is_instance_valid(_loading_label):
			_loading_label.text = Loc.t("UI_LOADING") if Loc else "LOADING…"
		if _loading_bar and is_instance_valid(_loading_bar):
			_loading_bar.value = 0.0
		_loading_overlay.show()
		return

	var layer := CanvasLayer.new()
	layer.layer = 128  # über allem
	layer.process_mode = Node.PROCESS_MODE_ALWAYS

	var bg := ColorRect.new()
	bg.name = "ColorRect"
	bg.color = UITheme.BG_VOID if UITheme else Color(0.031, 0.051, 0.075, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP  # Klicks schlucken während Load
	layer.add_child(bg)

	var center := CenterContainer.new()
	center.name = "CenterContainer"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.name = "VBoxContainer"
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	center.add_child(vbox)

	var lbl := Label.new()
	lbl.name = "LoadingLabel"
	lbl.text = Loc.t("UI_LOADING") if Loc else "LOADING…"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 28)
	lbl.add_theme_color_override("font_color", UITheme.ACCENT_CYAN if UITheme else Color(0.051, 0.910, 0.961, 1.0))
	vbox.add_child(lbl)

	var bar := ProgressBar.new()
	bar.name = "LoadingBar"
	bar.custom_minimum_size = Vector2(280, 6)
	bar.min_value = 0.0
	bar.max_value = 1.0
	bar.value = 0.0
	bar.show_percentage = false
	vbox.add_child(bar)

	add_child(layer)
	_loading_overlay = layer
	_loading_label = lbl
	_loading_bar = bar


func _update_loading_progress(p: float) -> void:
	if not _loading_overlay or not is_instance_valid(_loading_overlay):
		return
	if not is_finite(p):
		return
	if _loading_bar and is_instance_valid(_loading_bar):
		_loading_bar.value = clampf(p, 0.0, 1.0)


func _hide_loading_overlay() -> void:
	if _loading_overlay and is_instance_valid(_loading_overlay):
		_loading_overlay.hide()
