class_name SfxManager
extends Node
## Globaler SFX Manager — spielt Sound-Effekte über AudioStreamPlayer ab.
## Autoload: SFX

## Explizite Pfade — DirAccess-Listing für res:// in Godot-4-Release-Builds unzuverlässig.
## Key = filename basename (ohne Extension), Subfolder wird ignoriert.
## Bei neuen SFX-Dateien hier ergänzen.
const _SFX_PATHS: Array[String] = [
	"res://assets/sfx/bosses/01_office/boss_tribunal_down.mp3",
	"res://assets/sfx/bosses/01_office/boss_tribunal_revive.mp3",
	"res://assets/sfx/bosses/01_office/boss_tribunal_shield.mp3",
	"res://assets/sfx/bosses/02_server_room/boss_server_phase2.mp3",
	"res://assets/sfx/bosses/02_server_room/boss_server_phase3.mp3",
	"res://assets/sfx/bosses/02_server_room/boss_server_reboot.mp3",
	"res://assets/sfx/bosses/02_server_room/boss_server_ring.mp3",
	"res://assets/sfx/bosses/02_server_room/boss_server_salvo.mp3",
	"res://assets/sfx/bosses/02_server_room/boss_server_spawn.mp3",
	"res://assets/sfx/bosses/02_server_room/boss_server_teleport.mp3",
	"res://assets/sfx/bosses/02_server_room/boss_server_ueberlast.mp3",
	"res://assets/sfx/bosses/03_ceo/boss_ceo_drones.mp3",
	"res://assets/sfx/bosses/03_ceo/boss_ceo_laser.mp3",
	"res://assets/sfx/bosses/03_ceo/boss_ceo_phase2.mp3",
	"res://assets/sfx/bosses/03_ceo/boss_ceo_phase3.mp3",
	"res://assets/sfx/bosses/03_ceo/boss_ceo_salvo.mp3",
	"res://assets/sfx/bosses/03_ceo/boss_ceo_slam.mp3",
	"res://assets/sfx/bosses/03_ceo/boss_ceo_spawn.mp3",
	"res://assets/sfx/bosses/05_fleshtek_lab/boss_fleisch_phase2.mp3",
	"res://assets/sfx/bosses/05_fleshtek_lab/boss_fleisch_phase3.mp3",
	"res://assets/sfx/bosses/05_fleshtek_lab/boss_fleisch_ring.mp3",
	"res://assets/sfx/bosses/05_fleshtek_lab/boss_fleisch_salve.mp3",
	"res://assets/sfx/bosses/05_fleshtek_lab/boss_fleisch_spawn_enemy.mp3",
	"res://assets/sfx/bosses/05_fleshtek_lab/boss_fleisch_spawn.mp3",
	"res://assets/sfx/bosses/05_fleshtek_lab/boss_fleisch_ueberlast.mp3",
	"res://assets/sfx/bosses/05_fleshtek_lab/boss_fleshtek_phase2.mp3",
	"res://assets/sfx/bosses/05_fleshtek_lab/boss_fleshtek_phase3.mp3",
	"res://assets/sfx/bosses/05_fleshtek_lab/boss_fleshtek_spawn.mp3",
	"res://assets/sfx/bosses/08_gym/boss_gym_phase2.mp3",
	"res://assets/sfx/bosses/08_gym/boss_gym_phase3.mp3",
	"res://assets/sfx/bosses/08_gym/boss_gym_spawn.mp3",
	"res://assets/sfx/enemies/enemy_charge.mp3",
	"res://assets/sfx/enemies/enemy_death.wav",
	"res://assets/sfx/enemies/enemy_slam.mp3",
	"res://assets/sfx/enemies/enemy_teleport.mp3",
	"res://assets/sfx/enemies/explosion1.wav",
	"res://assets/sfx/enemies/explosion.wav",
	"res://assets/sfx/enemies/hit_enemy.wav",
	"res://assets/sfx/enemies/hit_player_carmen.mp3",
	"res://assets/sfx/enemies/hit_player_dr_fleisch.mp3",
	"res://assets/sfx/enemies/hit_player_ingrid.mp3",
	"res://assets/sfx/enemies/hit_player_jurgen.mp3",
	"res://assets/sfx/enemies/hit_player_klaus.mp3",
	"res://assets/sfx/enemies/hit_player_kosta.mp3",
	"res://assets/sfx/enemies/hit_player_null.mp3",
	"res://assets/sfx/enemies/hit_player_roxy.mp3",
	"res://assets/sfx/enemies/hit_player_sabine.mp3",
	"res://assets/sfx/enemies/hit_player_unit_404.mp3",
	"res://assets/sfx/enemies/hit_player.wav",
	"res://assets/sfx/enemies/levelup.wav",
	"res://assets/sfx/enemies/microwave_sound.mp3",
	"res://assets/sfx/enemies/powerful_explosion.mp3",
	"res://assets/sfx/enemies/sci_fi_laser_pew.mp3",
	"res://assets/sfx/enemies/sfx_1772789134662.mp3",
	"res://assets/sfx/enemies/shoot_aktenkoffer.mp3",
	"res://assets/sfx/enemies/shoot_biohazard.mp3",
	"res://assets/sfx/enemies/shoot_co2_feuerloescher.mp3",
	"res://assets/sfx/enemies/shoot_flammenwerfer.mp3",
	"res://assets/sfx/enemies/shoot_gas9.mp3",
	"res://assets/sfx/enemies/shoot_heftklammer.mp3",
	"res://assets/sfx/enemies/shoot_kabelpeitsche.mp3",
	"res://assets/sfx/enemies/shoot_kettensaege.mp3",
	"res://assets/sfx/enemies/shoot_locher.mp3",
	"res://assets/sfx/enemies/shoot_meeting_protokoll.mp3",
	"res://assets/sfx/enemies/shoot_megaphon.mp3",
	"res://assets/sfx/enemies/shoot_mikrowelle.mp3",
	"res://assets/sfx/enemies/shoot_pager_bombe.wav",
	"res://assets/sfx/enemies/shoot_papier_shuriken.mp3",
	"res://assets/sfx/enemies/shoot_ping.mp3",
	"res://assets/sfx/enemies/shoot_powerpoint.mp3",
	"res://assets/sfx/enemies/shoot_pp_burst.mp3",
	"res://assets/sfx/enemies/shoot_pp_click.mp3",
	"res://assets/sfx/enemies/shoot_pp_glitch.mp3",
	"res://assets/sfx/enemies/shoot_pp_pierce.mp3",
	"res://assets/sfx/enemies/shoot_pp_wumm.mp3",
	"res://assets/sfx/enemies/shoot_redacted.mp3",
	"res://assets/sfx/enemies/shoot_schluessel.mp3",
	"res://assets/sfx/enemies/shoot_staubsauger.mp3",
	"res://assets/sfx/enemies/shoot_tabelle.mp3",
	"res://assets/sfx/enemies/shoot_taschenmesser.mp3",
	"res://assets/sfx/enemies/shoot_toaster_2.wav",
	"res://assets/sfx/enemies/shoot_toaster_arm.mp3",
	"res://assets/sfx/enemies/shoot_toaster.wav",
	"res://assets/sfx/enemies/shoot_usb_granate.mp3",
	"res://assets/sfx/enemies/shoot_violation.mp3",
	"res://assets/sfx/enemies/shoot_wischmopp.mp3",
	"res://assets/sfx/enemies/staubsauger_3000_sound.mp3",
	"res://assets/sfx/enemies/toast.wav",
	"res://assets/sfx/pickups/crystal3.mp3",
	"res://assets/sfx/pickups/crystal_collection.mp3",
	"res://assets/sfx/pickups/crystal_drop.mp3",
	"res://assets/sfx/pickups/crystal_not_so_subtle.mp3",
	"res://assets/sfx/pickups/crystal_subtle.mp3",
	"res://assets/sfx/pickups/pickup_health.mp3",
	"res://assets/sfx/pickups/pickup_seed_1337_high_quality_item_pickup_sound_effect_rewarding_20260310t175111z_1337.wav",
	"res://assets/sfx/pickups/pickup_xp.wav",
	"res://assets/sfx/player/dash.wav",
	"res://assets/sfx/player/player_death.wav",
	"res://assets/sfx/ui/click_1.mp3",
	"res://assets/sfx/ui/click_2.mp3",
	"res://assets/sfx/ui/menu_confirm.wav",
	"res://assets/sfx/ui/menu_select.wav",
	"res://assets/sfx/ui/ui_seed_1263622614_glasses_clinking_20260310t171901z_1263622614.wav",
	"res://assets/sfx/ui/ui_seed_1717306579_high_quality_user_interface_sound_effect_clean_t_20260309t160802z_1717306579.wav",
	"res://assets/sfx/weapons/biohazard_gun_sound.mp3",
	"res://assets/sfx/weapons/sci_fi_laser_shot1.mp3",
]

const _SFX_ALIASES: Dictionary = {
	"slot_machine_win": "levelup",
	"error_bzzzt": "shoot_pp_glitch",
	"server_rumble": "boss_server_ueberlast",
	"boss_spawn": "boss_ceo_spawn",
}

# LOAD-402: Lazy-Load statt 105 sync load() im Boot-Pfad.
# _path_map: key -> res://-Pfad (nur Strings, billig, im _ready() befüllt).
# _sounds:   key -> AudioStream (Lazy-Cache, beim ersten play(key) befüllt).
var _path_map: Dictionary = {}
var _sounds: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _death_players: Array[AudioStreamPlayer] = []
var _last_play_ms: Dictionary = {}
var _steal_index: int = 0
const MAX_PLAYERS := 12       # max simultaneous general SFX
const MAX_DEATH_PLAYERS := 5  # dedicated pooled slots for enemy death SFX
const _MIN_RETRIGGER_MS := 28 # prevents identical SFX stacking/clipping in the same tick

## Häufige/frühe SFX, die wir warm halten, damit ihr Erst-Play keinen Load-Hitch hat.
## Bewusst kleine, explizite Allowlist — deckt Menü + erste Sekunden im Gefecht ab.
const _EAGER_KEYS: Array[String] = [
	"click_1",
	"click_2",
	"menu_select",
	"menu_confirm",
	"hit_enemy",
	"hit_player",
	"enemy_death",
	"pickup_xp",
	"pickup_health",
	"dash",
	"levelup",
	"crystal_collection",
]

func _ready() -> void:
	# UI-SFX (Pause, Options, Upgrade-Selection) müssen auch bei pausiertem Tree laufen.
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Create general SFX pool
	for i in MAX_PLAYERS:
		var player := AudioStreamPlayer.new()
		player.bus = "SFX"
		add_child(player)
		_players.append(player)
	# Dedicated death-SFX pool (replaces per-kill AudioStreamPlayer.new()/queue_free())
	for i in MAX_DEATH_PLAYERS:
		var dp := AudioStreamPlayer.new()
		dp.bus = "SFX"
		add_child(dp)
		_death_players.append(dp)

	_build_path_map()
	_warm_eager_keys()
	print("[SFX] Registered %d sounds (lazy), %d preloaded" % [_path_map.size(), _sounds.size()])


func _exit_tree() -> void:
	for player in _players:
		if is_instance_valid(player):
			player.stop()
			player.stream = null
	for dp in _death_players:
		if is_instance_valid(dp):
			dp.stop()
			dp.stream = null
	_players.clear()
	_death_players.clear()
	_sounds.clear()
	_last_play_ms.clear()


## Baut key -> Pfad. Lädt NICHTS — nur String-Mapping (Boot bleibt billig).
func _build_path_map() -> void:
	for path: String in _SFX_PATHS:
		var key := path.get_file().get_basename()
		if key in _path_map:
			push_warning("[SFX] Duplicate basename ignored: %s (existing path wins)" % path.get_file())
		else:
			_path_map[key] = path


## Lädt die kleine Eager-Allowlist vorab, damit ihr Erst-Play hitch-frei ist.
func _warm_eager_keys() -> void:
	for key: String in _EAGER_KEYS:
		_ensure_loaded(key)


## Lädt den Stream für key bei Bedarf einmalig und cached ihn.
## Gibt den AudioStream zurück oder null (unbekannter Key / Load-Fehler).
func _ensure_loaded(key: String) -> AudioStream:
	if key in _sounds:
		return _sounds[key]
	if key not in _path_map:
		return null
	var stream: AudioStream = load(_path_map[key])
	if stream == null:
		return null
	_sounds[key] = stream
	return stream


## Play a sound by name (without extension)
func play(sound_name: String, volume_db: float = -6.0, pitch_scale: float = 1.0) -> void:
	if _players.is_empty():
		return
	var safe_vol: float = clampf(volume_db, -80.0, 24.0) if is_finite(volume_db) else -6.0
	var safe_pitch: float = clampf(pitch_scale, 0.05, 4.0) if is_finite(pitch_scale) else 1.0
	var resolved_name := _resolve_sound_name(sound_name)
	var now_ms := Time.get_ticks_msec()
	var prev_ms: int = int(_last_play_ms.get(resolved_name, -9999))
	if now_ms - prev_ms < _MIN_RETRIGGER_MS:
		return
	var stream := _ensure_loaded(resolved_name)
	if stream == null:
		push_warning("[SFX] Sound not found: " + sound_name)
		return
	_last_play_ms[resolved_name] = now_ms

	# Find free player
	for player in _players:
		if not player.playing:
			player.stream = stream
			player.volume_db = safe_vol
			player.pitch_scale = safe_pitch
			player.play()
			return

	# All busy — steal round-robin to avoid always interrupting the same channel
	_steal_index = (_steal_index + 1) % _players.size()
	_players[_steal_index].stop()
	_players[_steal_index].stream = stream
	_players[_steal_index].volume_db = safe_vol
	_players[_steal_index].pitch_scale = safe_pitch
	_players[_steal_index].play()


## Pooled playback for direct AudioStream resources (e.g. enemy death sounds) — zero per-kill node allocations.
func play_stream(stream: AudioStream, volume_db: float = -3.0, pitch_scale: float = 1.0, max_concurrent: int = MAX_DEATH_PLAYERS) -> void:
	if stream == null or _death_players.is_empty():
		return
	var safe_vol: float = clampf(volume_db, -80.0, 24.0) if is_finite(volume_db) else -3.0
	var safe_pitch: float = clampf(pitch_scale, 0.05, 4.0) if is_finite(pitch_scale) else 1.0
	# Retrigger-Throttle verhindert phasengleiches Clipping bei AoE-Multikills.
	var stream_key: String = stream.resource_path if not stream.resource_path.is_empty() else str(stream.get_instance_id())
	var now_ms := Time.get_ticks_msec()
	var prev_ms: int = int(_last_play_ms.get(stream_key, -9999))
	if now_ms - prev_ms < _MIN_RETRIGGER_MS:
		return
	var limit := mini(max_concurrent, _death_players.size())
	var free_player: AudioStreamPlayer = null
	var active := 0
	for i in limit:
		var dp := _death_players[i]
		if dp.playing:
			active += 1
		elif free_player == null:
			free_player = dp
	if free_player == null or active >= limit:
		return
	_last_play_ms[stream_key] = now_ms
	free_player.stream = stream
	free_player.volume_db = safe_vol
	free_player.pitch_scale = safe_pitch
	free_player.play()


## Play with random pitch variation (retro feel).
## base_pitch verschiebt das Zentrum der Variation (SWARM-UX-01: Crit-Hits höher).
func play_varied(sound_name: String, volume_db: float = -6.0, variation: float = 0.1, base_pitch: float = 1.0) -> void:
	var safe_var: float = clampf(variation, 0.0, 0.95) if is_finite(variation) else 0.1
	var safe_base: float = clampf(base_pitch, 0.05, 4.0) if is_finite(base_pitch) else 1.0
	var pitch := safe_base * randf_range(1.0 - safe_var, 1.0 + safe_var)
	play(sound_name, volume_db, pitch)


## Check if a sound key exists (for optional character-specific sounds)
func has_sound(sound_name: String) -> bool:
	return _resolve_sound_name(sound_name) in _path_map


func _resolve_sound_name(sound_name: String) -> String:
	return String(_SFX_ALIASES.get(sound_name, sound_name))
