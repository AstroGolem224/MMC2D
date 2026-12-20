## Music Manager — Spielt Arena-Musik, wechselt zu Boss-Track, Menu-Musik.
## Autoload oder als Child von ArenaMain.
## Crossfade zwischen Tracks.

extends Node

enum MusicState { MENU, ARENA, BOSS, VICTORY, SILENCE }

signal track_changed(track_name: String)

const CROSSFADE_DURATION: float = 1.5

var _arena_player: AudioStreamPlayer
var _boss_player: AudioStreamPlayer
var _current_state: MusicState = MusicState.SILENCE
var _fade_tween_arena: Tween
var _fade_tween_boss: Tween
# Duck-Tween als Member (kill() vor Neuanlage — kein Tween-Stacking bei schnellen
# Folge-Ducks) + gemerkte Soll-Lautstärken je Player (Boss -3.0, Menü -8.0, Arena -5.0).
var _duck_tween: Tween
var _duck_restore_arena: float = -5.0
var _duck_restore_boss: float = -3.0

## Tracks — werden von arena_main gesetzt oder hier preloaded
var arena_tracks: Array[AudioStream] = []
var boss_tracks: Array[AudioStream] = []
var menu_track: AudioStream

## Explizite Pfade — DirAccess-Listing für res:// in Godot-4-Release-Builds unzuverlässig.
const _GLOBAL_ARENA_PATHS: Array[String] = [
	"res://assets/music/global/clawmachinegames_mmc_ost_track_3_chrome_blood_protocol.ogg",
	"res://assets/music/global/clawmachinegames_mmc_ost_track_4_chrome_blood_protocol_2.ogg",
	"res://assets/music/global/clawmachinegames_mmc_ost_track_7_chrome_cathedral.ogg",
	"res://assets/music/global/clawmachinegames_mmc_ost_track_8_chrome_cathedral.ogg",
	"res://assets/music/global/edm1.ogg",
	"res://assets/music/global/kpop1.ogg",
	"res://assets/music/global/mmc_ost_carpet_floor2.ogg",
	"res://assets/music/global/mmc_ost_industrial.ogg",
	"res://assets/music/global/mmc_ost_industrial_1.ogg",
	"res://assets/music/global/mmc_ost_metal.ogg",
	"res://assets/music/global/mmc_ost_metal_1.ogg",
	"res://assets/music/global/mmc_ost_straaaaange.ogg",
	"res://assets/music/global/mmc_ost_techno.ogg",
	"res://assets/music/global/mmc_ost_techno_1.ogg",
	"res://assets/music/global/mmc_ost_track_1_neon_faultline.ogg",
	"res://assets/music/global/mmc_ost_track_2_neon_faultline_2.ogg",
	"res://assets/music/global/mmc_ost_unsetteling.ogg",
	"res://assets/music/global/mmc_ost_unsetteling_1.ogg",
	"res://assets/music/global/mmc_ost_unsettleing.ogg",
]
const _GLOBAL_BOSS_PATHS: Array[String] = [
	"res://assets/music/bosses/clawmachinegames_mmc_ost_track_6_neon_boss_protocol_2.ogg",
	"res://assets/music/bosses/clawmachinegames_mmc_ost_track_8_boss_process_access_denied.ogg",
	"res://assets/music/bosses/mmc_ost_boss_fight_3.ogg",
	"res://assets/music/bosses/mmc_ost_long_boss_fight.ogg",
]


## Lädt AudioStreams aus einer Liste expliziter Pfade.
func _load_streams_from_paths(paths: Array[String]) -> Array[AudioStream]:
	var out: Array[AudioStream] = []
	for path: String in paths:
		var s := load(path) as AudioStream
		if s:
			out.append(s)
	return out


## Befüllt arena_tracks aus assets/music/global/ und boss_tracks aus assets/music/bosses/.
## Wird von Arenas/Menüs aufgerufen wenn keine biom-spezifischen Tracks gesetzt sind.
func use_global_fallback() -> void:
	if arena_tracks.is_empty():
		arena_tracks = _load_streams_from_paths(_GLOBAL_ARENA_PATHS)
	if boss_tracks.is_empty():
		boss_tracks = _load_streams_from_paths(_GLOBAL_BOSS_PATHS)

var _current_arena_index: int = 0
var _global_music_override: bool = false
var _global_streams_cache: Array[AudioStream] = []


func _get_active_tracks() -> Array[AudioStream]:
	if _global_music_override:
		_ensure_global_streams()
		return _global_streams_cache
	return arena_tracks


func _ensure_global_streams() -> void:
	if not _global_streams_cache.is_empty():
		return
	_global_streams_cache = _load_streams_from_paths(_GLOBAL_ARENA_PATHS)


func get_global_track_display_names() -> Array[String]:
	var names: Array[String] = []
	for path: String in _GLOBAL_ARENA_PATHS:
		names.append(path.get_file().get_basename())
	return names


func _stream_display_name(s: AudioStream) -> String:
	if s == null:
		return ""
	if not s.resource_path.is_empty():
		return s.resource_path.get_file().get_basename()
	if not s.resource_name.is_empty():
		return s.resource_name
	return "Track"


## Liefert den Anzeigenamen des aktuell laufenden Tracks (Boss, Arena/Biom, Global oder Menü).
func get_current_track_name() -> String:
	if _current_state == MusicState.SILENCE:
		return ""
	if _current_state == MusicState.BOSS and is_instance_valid(_boss_player) and _boss_player.stream != null:
		return _stream_display_name(_boss_player.stream)
	if is_instance_valid(_arena_player) and _arena_player.stream != null \
			and (_arena_player.playing or _current_state == MusicState.ARENA or _current_state == MusicState.MENU):
		return _stream_display_name(_arena_player.stream)
	if _current_state == MusicState.MENU and menu_track != null:
		return _stream_display_name(menu_track)
	if _current_state == MusicState.ARENA:
		var tracks := _get_active_tracks()
		if not tracks.is_empty():
			return _stream_display_name(tracks[clampi(_current_arena_index, 0, tracks.size() - 1)])
	return ""


## Liefert den Index des aktuellen Tracks in der aktiven Arena-/Global-Liste (oder -1 bei Menü/Boss/Stille).
func get_current_track_index() -> int:
	if _current_state != MusicState.ARENA:
		return -1
	var tracks := _get_active_tracks()
	if tracks.is_empty():
		return -1
	if is_instance_valid(_arena_player) and _arena_player.stream != null:
		var stream_idx := tracks.find(_arena_player.stream)
		if stream_idx >= 0:
			return stream_idx
	return clampi(_current_arena_index, 0, tracks.size() - 1)


func _emit_track_changed() -> void:
	track_changed.emit(get_current_track_name())


func _kill_duck_tween() -> void:
	if _duck_tween and _duck_tween.is_valid():
		_duck_tween.kill()
	_duck_tween = null


func _kill_all_tweens() -> void:
	if _fade_tween_arena and _fade_tween_arena.is_valid():
		_fade_tween_arena.kill()
	_fade_tween_arena = null
	if _fade_tween_boss and _fade_tween_boss.is_valid():
		_fade_tween_boss.kill()
	_fade_tween_boss = null
	_kill_duck_tween()


func set_global_override(enabled: bool, start_index: int) -> void:
	_global_music_override = enabled
	if enabled:
		_ensure_global_streams()
		_current_arena_index = clampi(start_index, 0, max(0, _global_streams_cache.size() - 1))
		if _current_state == MusicState.ARENA and not _global_streams_cache.is_empty() and is_instance_valid(_arena_player) and is_instance_valid(_boss_player):
			_kill_all_tweens()
			_boss_player.stop()
			_arena_player.stream = _global_streams_cache[_current_arena_index]
			_arena_player.volume_db = -5.0
			_arena_player.play()
	else:
		if not arena_tracks.is_empty():
			_current_arena_index = randi() % arena_tracks.size()
			if _current_state == MusicState.ARENA and is_instance_valid(_arena_player) and is_instance_valid(_boss_player):
				_kill_all_tweens()
				_boss_player.stop()
				_arena_player.stream = arena_tracks[_current_arena_index]
				_arena_player.volume_db = -5.0
				_arena_player.play()
	_emit_track_changed()


func _on_global_music_changed(enabled: bool, track_index: int) -> void:
	set_global_override(enabled, track_index)


func _ready() -> void:
	## PROCESS_MODE_ALWAYS: Music-Skip-Keys (music_prev/music_next) sollen auch im
	## Pause-Menu funktionieren — sonst wirkt es inkonsistent, wenn man Pause öffnet
	## um "gerade aus zu machen" und die Tasten plötzlich nichts tun.
	process_mode = Node.PROCESS_MODE_ALWAYS

	_arena_player = AudioStreamPlayer.new()
	_arena_player.bus = &"Music"
	_arena_player.volume_db = -5.0
	_arena_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_arena_player)
	_arena_player.finished.connect(_on_arena_track_finished)

	_boss_player = AudioStreamPlayer.new()
	_boss_player.bus = &"Music"
	_boss_player.volume_db = -5.0
	_boss_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_boss_player)
	_boss_player.finished.connect(_on_boss_track_finished)

	if SettingsManager:
		_global_music_override = SettingsManager.get_global_music_enabled()
		if _global_music_override:
			_current_arena_index = SettingsManager.get_global_music_track_index()
		SettingsManager.global_music_changed.connect(_on_global_music_changed)


func play_arena() -> void:
	if not is_instance_valid(_arena_player) or not is_instance_valid(_boss_player):
		return
	var tracks := _get_active_tracks()
	if _current_state == MusicState.ARENA and _arena_player.playing \
			and _arena_player.stream in tracks:
		return
	_current_state = MusicState.ARENA
	# Kill pending fade/duck tweens to avoid race condition
	_kill_all_tweens()
	_boss_player.stop()
	if tracks.is_empty():
		_emit_track_changed()
		return
	if not _global_music_override:
		_current_arena_index = randi() % tracks.size()
	else:
		_current_arena_index = clampi(_current_arena_index, 0, tracks.size() - 1)
	_arena_player.stream = tracks[_current_arena_index]
	_arena_player.volume_db = -5.0
	_arena_player.play()
	_emit_track_changed()


func play_boss() -> void:
	if not is_instance_valid(_arena_player) or not is_instance_valid(_boss_player):
		return
	if _current_state == MusicState.BOSS:
		return
	if boss_tracks.is_empty():
		return
	_current_state = MusicState.BOSS
	_kill_duck_tween()
	var track := boss_tracks[randi() % boss_tracks.size()]
	# Fade out arena — store tween so play_arena() can kill it
	if _fade_tween_arena and _fade_tween_arena.is_valid():
		_fade_tween_arena.kill()
	_fade_tween_arena = create_tween()
	_fade_tween_arena.tween_property(_arena_player, "volume_db", -40.0, CROSSFADE_DURATION)
	_fade_tween_arena.tween_callback(_arena_player.stop)
	# Fade in boss
	if _fade_tween_boss and _fade_tween_boss.is_valid():
		_fade_tween_boss.kill()
	_boss_player.stream = track
	_boss_player.volume_db = -40.0
	_boss_player.play()
	_fade_tween_boss = create_tween()
	_fade_tween_boss.tween_property(_boss_player, "volume_db", -3.0, CROSSFADE_DURATION)
	_emit_track_changed()

func play_menu() -> void:
	if not is_instance_valid(_arena_player) or not is_instance_valid(_boss_player):
		return
	if _current_state == MusicState.MENU and _arena_player.playing and _arena_player.stream == menu_track:
		return
	_current_state = MusicState.MENU
	_kill_duck_tween()
	if _fade_tween_arena and _fade_tween_arena.is_valid():
		_fade_tween_arena.kill()
	_fade_tween_arena = null
	if _boss_player.playing:
		if _fade_tween_boss and _fade_tween_boss.is_valid():
			_fade_tween_boss.kill()
		_fade_tween_boss = create_tween()
		_fade_tween_boss.tween_property(_boss_player, "volume_db", -40.0, 0.5)
		_fade_tween_boss.tween_callback(_boss_player.stop)
	if not menu_track:
		_arena_player.stop()
		_emit_track_changed()
		return
	_arena_player.stream = menu_track
	_arena_player.volume_db = -8.0
	_arena_player.play()
	_emit_track_changed()


func stop_all() -> void:
	_current_state = MusicState.SILENCE
	_stop_all_fade()
	_emit_track_changed()


func _stop_all_fade() -> void:
	_kill_duck_tween()
	if is_instance_valid(_arena_player) and _arena_player.playing:
		if _fade_tween_arena and _fade_tween_arena.is_valid():
			_fade_tween_arena.kill()
		_fade_tween_arena = create_tween()
		_fade_tween_arena.tween_property(_arena_player, "volume_db", -40.0, 0.5)
		_fade_tween_arena.tween_callback(_arena_player.stop)
	if is_instance_valid(_boss_player) and _boss_player.playing:
		if _fade_tween_boss and _fade_tween_boss.is_valid():
			_fade_tween_boss.kill()
		_fade_tween_boss = create_tween()
		_fade_tween_boss.tween_property(_boss_player, "volume_db", -40.0, 0.5)
		_fade_tween_boss.tween_callback(_boss_player.stop)


func _on_arena_track_finished() -> void:
	if not is_instance_valid(_arena_player):
		return
	if _current_state == MusicState.ARENA:
		var tracks := _get_active_tracks()
		if tracks.is_empty():
			return
		if tracks.size() > 1:
			# Tracklisten können beim Biomwechsel ersetzt werden, während der alte
			# Player noch ausklingt. Ein alter Index darf den Shuffle nicht kippen.
			_current_arena_index = clampi(_current_arena_index, 0, tracks.size() - 1)
			var new_index := randi() % (tracks.size() - 1)
			if new_index >= _current_arena_index:
				new_index += 1
			_current_arena_index = new_index
		else:
			_current_arena_index = 0
		_arena_player.stream = tracks[_current_arena_index]
		_arena_player.play()
		_emit_track_changed()
	elif _current_state == MusicState.MENU and menu_track:
		_arena_player.stream = menu_track
		_arena_player.play()
		_emit_track_changed()


func get_track_names() -> Array[String]:
	var names: Array[String] = []
	for t: AudioStream in arena_tracks:
		var display := _stream_display_name(t)
		names.append(display if not display.is_empty() else "Track")
	return names


func play_specific_track(index: int) -> void:
	if not is_instance_valid(_arena_player) or not is_instance_valid(_boss_player):
		return
	if arena_tracks.is_empty() or index < 0 or index >= arena_tracks.size():
		return
	_kill_all_tweens()
	_boss_player.stop()
	_current_state = MusicState.ARENA
	_current_arena_index = index
	_arena_player.stream = arena_tracks[_current_arena_index]
	_arena_player.volume_db = -5.0
	_arena_player.play()
	_emit_track_changed()


## Duckt die Musik kurz (z.B. für einen großen Explosion-Impact).
func duck(duration: float = 0.4) -> void:
	if not is_instance_valid(_arena_player) or not is_instance_valid(_boss_player):
		return
	var safe_dur: float = clampf(duration, 0.05, 5.0) if is_finite(duration) else 0.4
	# Kein Duck während eines laufenden Crossfades — zwei Tweens würden sonst um
	# dieselben volume_db-Properties kämpfen (Fade-Out könnte "zurückgezogen" werden).
	if (_fade_tween_arena and _fade_tween_arena.is_valid()) \
			or (_fade_tween_boss and _fade_tween_boss.is_valid()):
		return
	if _duck_tween and _duck_tween.is_valid():
		_duck_tween.kill()
	else:
		# Nur merken wenn gerade KEIN Duck läuft — sonst wäre -32.0 das "Soll".
		_duck_restore_arena = _arena_player.volume_db
		_duck_restore_boss = _boss_player.volume_db
	_arena_player.volume_db = -32.0
	_boss_player.volume_db  = -32.0
	_duck_tween = create_tween()
	_duck_tween.tween_interval(0.12)
	_duck_tween.tween_property(_arena_player, "volume_db", _duck_restore_arena, safe_dur)
	_duck_tween.parallel().tween_property(_boss_player, "volume_db", _duck_restore_boss, safe_dur)


func skip_track() -> void:
	if not is_instance_valid(_arena_player) or not is_instance_valid(_boss_player):
		return
	if _current_state != MusicState.ARENA:
		return
	var tracks := _get_active_tracks()
	if tracks.is_empty():
		return
	_kill_all_tweens()
	_boss_player.stop()
	if tracks.size() > 1:
		_current_arena_index = clampi(_current_arena_index, 0, tracks.size() - 1)
		var new_index := randi() % (tracks.size() - 1)
		if new_index >= _current_arena_index:
			new_index += 1
		_current_arena_index = new_index
	else:
		_current_arena_index = 0
	_arena_player.stream = tracks[_current_arena_index]
	_arena_player.volume_db = -5.0
	_arena_player.play()
	_emit_track_changed()


## Nächster Track in der Arena-Liste (deterministisch, wraparound).
func next_track() -> void:
	_step_track(1)


## Vorheriger Track in der Arena-Liste (deterministisch, wraparound).
func previous_track() -> void:
	_step_track(-1)


func _step_track(direction: int) -> void:
	if not is_instance_valid(_arena_player) or not is_instance_valid(_boss_player):
		return
	var tracks := _get_active_tracks()
	if tracks.is_empty():
		return
	## Erlaubt Track-Wechsel auch in MENU/BOSS-States — User will selber wählen können.
	_current_arena_index = posmod(_current_arena_index + direction, tracks.size())
	_current_state = MusicState.ARENA
	_kill_all_tweens()
	_boss_player.stop()
	_arena_player.stream = tracks[_current_arena_index]
	_arena_player.volume_db = -5.0
	_arena_player.play()
	_emit_track_changed()


## Global Input-Hook: reagiert auf music_prev/music_next in allen Scenes (Menu, Arena, Pause).
func _unhandled_input(event: InputEvent) -> void:
	if not (event.is_action_pressed(&"music_next") or event.is_action_pressed(&"music_prev")):
		return
	var vp := get_viewport()
	if vp:
		var focus_owner := vp.gui_get_focus_owner()
		if focus_owner is LineEdit or focus_owner is TextEdit:
			return
	if OptionsMenu and OptionsMenu.visible and str(OptionsMenu.get("listening_key")) != "":
		return
	if event.is_action_pressed(&"music_next"):
		next_track()
		if vp:
			vp.set_input_as_handled()
	elif event.is_action_pressed(&"music_prev"):
		previous_track()
		if vp:
			vp.set_input_as_handled()

func _on_boss_track_finished() -> void:
	if _current_state == MusicState.BOSS and is_instance_valid(_boss_player):
		_boss_player.play()


func _exit_tree() -> void:
	if _fade_tween_arena and _fade_tween_arena.is_valid():
		_fade_tween_arena.kill()
	if _fade_tween_boss and _fade_tween_boss.is_valid():
		_fade_tween_boss.kill()
	if _duck_tween and _duck_tween.is_valid():
		_duck_tween.kill()
	if is_instance_valid(_arena_player):
		_arena_player.stop()
		_arena_player.stream = null
	if is_instance_valid(_boss_player):
		_boss_player.stop()
		_boss_player.stream = null
	arena_tracks.clear()
	boss_tracks.clear()
	_global_streams_cache.clear()
	menu_track = null
	if SettingsManager and SettingsManager.global_music_changed.is_connected(_on_global_music_changed):
		SettingsManager.global_music_changed.disconnect(_on_global_music_changed)
