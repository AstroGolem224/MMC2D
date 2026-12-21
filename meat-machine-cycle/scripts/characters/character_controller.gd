class_name CharacterController
extends CharacterBody2D
## Top-Down Player Controller mit State Machine, Dash, I-Frames.
## Stats-Delegation an CharacterStats, Waffen über WeaponManager.
##
## Abhängigkeiten: StateMachine (Children: States), HealthComponent, Hurtbox, WeaponManager,
## CharacterStats, EventBus, DamageCalculator.
## Verwendung: Als Player-Szene-Wurzel; aim_node für Waffenrichtung.

@export var aim_node: Node2D

const _HEAL_VFX := preload("res://scripts/vfx/heal_vfx.gd")

var stats: CharacterStats
var _aim_direction: Vector2 = Vector2.RIGHT
var knockback_velocity: Vector2 = Vector2.ZERO
var external_pull_velocity: Vector2 = Vector2.ZERO
const MAX_EXTERNAL_PULL_SPEED: float = 450.0

## BUG-28: Rutschiger Untergrund (Kantine, grüne Tiles). 0.0 = normaler instant-Movement,
## 1.0 = maximal glatt (Velocity läuft der Eingabe nach, Restschwung beim Loslassen).
## Wird extern pro Frame gesetzt (KantineFloor). Default 0 → keine Verhaltensänderung in
## allen anderen Arenen. Run/Idle-State lesen es aus.
var slip_factor: float = 0.0
## Persistente Bewegungs-Velocity OHNE Knockback — Grundlage für die Trägheit beim Gleiten.
var move_velocity: Vector2 = Vector2.ZERO

## I-Frame Tracking
var invincible: bool = false
var _invincibility_timer: float = 0.0
var _flash_timer: float = 0.0
var _flash_count: int = 0

## Passive
var _passive: PassiveEffectBase
var dash_disabled: bool = false
## Passive-Multiplier für Dash-Distanz (1.0 = normal, 0.5 = halbe Strecke).
## Wirkt auf DASH_DURATION; DASH_SPEED bleibt konstant → identisches Dash-Feel,
## nur kürzere Strecke. I-Frames + Cooldown bleiben unberührt.
var dash_distance_mult: float = 1.0

## PERF-15: pre-allocated pool — avoids Label.new() per dodge event.
const _DODGE_POOL_SIZE: int = 4
var _dodge_label_pool: Array[Label] = []

## Dash
const DASH_SPEED: float = 600.0
const DASH_DURATION: float = 0.15
const DASH_COOLDOWN: float = 0.8
const DASH_IFRAMES: float = 0.3
var can_dash: bool = true
var _dash_cooldown_timer: float = 0.0
var _dash_ghost_remaining: int = 0
var _dash_ghost_accum: float = 0.0
var _dash_ghost_interval: float = 0.045

## Referenzen
@onready var sprite: Node = get_node_or_null("Sprite")
@onready var health_component: HealthComponent = get_node_or_null("HealthComponent")
@onready var hurtbox: Hurtbox = get_node_or_null("Hurtbox")
@onready var _state_machine: StateMachine = get_node_or_null("StateMachine")
var _pixel_shadow: PixelShadow = null
var _heal_vfx_tween: Tween = null


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	if is_finite(global_position.x) and is_finite(global_position.y):
		_last_finite_position = global_position
	add_to_group("player")
	_coop_setup()
	z_as_relative = false
	set_notify_transform(true)
	if not stats:
		stats = CharacterStats.new()
	if health_component:
		health_component.set_max_hp(stats.max_hp, true)
		health_component.died.connect(_on_died)
		health_component.damage_taken.connect(_on_damage_taken)
		# M5 Koop: Spieler-HP host→client replizieren (korrekte HP-Balken, auch beim Sterben sichtbar).
		if CoopManager.is_coop():
			health_component.health_changed.connect(_on_player_health_changed)
	if hurtbox:
		hurtbox.hit_received.connect(_on_hit_received)
	if EventBus:
		call_deferred("_emit_initial_stats")
		## Bug #19: Hören auf stats_recalculated statt upgrade_collected,
		## damit der HP-Sync NACH allen UpgradeManager-Modifikationen läuft.
		EventBus.stats_recalculated.connect(_on_stats_recalculated)
	_spawn_passive()
	_init_dodge_label_pool()
	_pixel_shadow = PixelShadow.attach_to_actor(self, sprite as Sprite2D)


## Synchronisiert HealthComponent.max_hp nach CharacterData-Init (10/13 Charaktere haben max_health != 100).
func sync_health_from_stats(fill_hp: bool = true) -> void:
	if not stats or not health_component:
		return
	var target_max: float = maxf(1.0, stats.max_hp) if is_finite(stats.max_hp) else 100.0
	health_component.set_max_hp(target_max, fill_hp)
	stats.max_hp = health_component.max_hp
	stats.current_hp = health_component.current_hp


## Input-basierte Host-Authority (M1): ALLE Player gehören dem Host (Default-Authority
## gespawnter MultiplayerSpawner-Nodes = Server/Peer 1). Der Host simuliert jeden Spieler;
## Clients senden nur ihren Input per RPC und rendern die host→client replizierten
## Positionen. Daher KEINE per-Peer-Authority — wir merken uns nur die eigene peer_id aus
## dem Namen (für Kamera-Wahl + Input-Routing). Hintergrund: client-authoritative
## MultiplayerSynchronizer replizieren client→server über change_scene NICHT zuverlässig
## (empirisch isoliert); host→client (dieses Modell) ist robust.
var _coop_peer_id: int = 0
var _net_input: Vector2 = Vector2.ZERO

func _enter_tree() -> void:
	if not CoopManager.is_coop():
		return
	_coop_peer_id = _peer_id_from_name()
	# Input-basiert: ALLE Player gehören dem Host (Server/Peer 1). recursive=true erfasst
	# den MultiplayerSynchronizer → er repliziert host→client (die robuste Richtung).
	set_multiplayer_authority(1)


## True, wenn dieser Player dem lokalen Peer gehört (Kamera + Input-Senden).
func _is_my_coop_player() -> bool:
	return _coop_peer_id != 0 and _coop_peer_id == CoopManager.local_peer_id()


## Emittiert player_stats_changed (Quelle des HUD-HP-Balkens). Koop: NUR der lokale Spieler
## aktualisiert den globalen HUD — sonst überschreiben Mitspieler-Stats die Anzeige.
func _emit_player_stats() -> void:
	if not EventBus:
		return
	if CoopManager.is_coop() and not _is_my_coop_player():
		return
	var d := _stats_dict()
	EventBus.player_stats_changed.emit(d)


## M5 Koop: Host (simuliert alle Spieler) broadcastet jede HP-Änderung an die Clients.
func _on_player_health_changed(_old: float, new_val: float, max_hp: float) -> void:
	if CoopManager.is_host():
		rpc("_rpc_sync_player_hp", new_val, max_hp)


## M5 Koop: Client setzt die host-autoritative Spieler-HP auf seinem Replikat + aktualisiert den
## HUD (nur für den lokalen Spieler via _emit_player_stats). Direkt-Set (kein take_damage) →
## kein erneutes health_changed/Rebroadcast.
@rpc("authority", "call_remote", "reliable")
func _rpc_sync_player_hp(new_hp: float, max_hp: float) -> void:
	if health_component == null:
		return
	if not is_finite(new_hp) or not is_finite(max_hp):
		return
	var safe_max: float = maxf(1.0, max_hp)
	var safe_hp: float = clampf(new_hp, 0.0, safe_max)
	health_component.max_hp = safe_max
	health_component.current_hp = safe_hp
	health_component.is_dead = (safe_hp <= 0.0)
	if stats:
		stats.max_hp = safe_max
		stats.current_hp = safe_hp
	if safe_hp <= 0.0:
		if is_instance_valid(sprite) and sprite is CanvasItem:
			(sprite as CanvasItem).modulate = Color(0.3, 0.3, 0.3, 0.7)
		var wm := get_node_or_null("WeaponManager") as WeaponManager
		if wm:
			wm.set_all_auto_fire(false)
			wm.locked = true
	_emit_player_stats()


## R4-CPU-02: Dirty-Check + Keepalive für den Input-RPC. Senden nur bei geändertem
## Vektor ODER spätestens alle NET_INPUT_KEEPALIVE_TICKS (~200ms @60Hz). Der Keepalive
## ist PFLICHT: bei unreliable_ordered kann ausgerechnet das Stop-Paket verloren gehen —
## ohne periodisches Re-Send bliebe der Host dauerhaft auf altem Bewegungsvektor.
const NET_INPUT_KEEPALIVE_TICKS: int = 12
## Vector2.INF ≠ jeder echte Input → erster Tick sendet garantiert.
var _last_sent_input: Vector2 = Vector2.INF
var _ticks_since_last_send: int = 0

## Client → Host: eigenen Bewegungs-Input senden (Dirty-Check + Keepalive, s.o.).
func _send_net_input() -> void:
	var blocked: bool = (health_component != null and health_component.is_dead) \
		or (GameManager != null and (GameManager.is_paused or GameManager.has_blocking_modal() or GameManager.current_state == GameManager.GameState.DEAD))
	var mv := Vector2.ZERO if blocked else Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if _net_input_send_due(mv):
		rpc_id(1, "_rpc_set_input", mv)


## R4-CPU-02: true, wenn der Input-RPC diesen Tick raus muss (Wert geändert ODER
## Keepalive fällig); aktualisiert den Sende-State. Separat von _send_net_input(),
## damit der Keepalive-Logik-Test ohne Multiplayer-Peer laufen kann.
func _net_input_send_due(mv: Vector2) -> bool:
	_ticks_since_last_send += 1
	if mv == _last_sent_input and _ticks_since_last_send < NET_INPUT_KEEPALIVE_TICKS:
		return false
	_last_sent_input = mv
	_ticks_since_last_send = 0
	return true


## Läuft auf dem Host: speichert den Input eines Client-Spielers für die Simulation.
@rpc("any_peer", "unreliable_ordered")
func _rpc_set_input(mv: Vector2) -> void:
	if CoopManager and CoopManager.is_coop() and not CoopManager.is_host():
		return
	var sender := multiplayer.get_remote_sender_id()
	if sender != 0 and _coop_peer_id > 0 and sender != _coop_peer_id:
		return
	if not is_finite(mv.x) or not is_finite(mv.y):
		_net_input = Vector2.ZERO
		return
	_net_input = mv.limit_length(1.0)


## M4: Im Koop trägt jeder Spieler seinen EIGENEN XPManager (attributed). XP kommt per
## gain_xp() (Gem-Attribution, M4-A.2). Im SP nie erstellt → SP-XP läuft global wie bisher.
var _coop_xp: XPManager = null

func _ensure_coop_xp() -> void:
	if not CoopManager.is_coop() or _coop_xp != null:
		return
	_coop_xp = XPManager.new()
	_coop_xp.name = "CoopXPManager"
	_coop_xp.setup_attributed()
	add_child(_coop_xp)
	## Fix 1 — Level-Up-Race: Connect SYNCHRON hier, nicht erst im deferred Setup.
	## So koennen Level-Ups, die im selben Frame nach _ensure_coop_xp feuern, nicht
	## verloren gehen. Guard verhindert Doppel-Connect falls _ensure_coop_xp erneut
	## aufgerufen wird (idempotent via _coop_xp != null-Check oben sicher, aber defensiv).
	if CoopManager.is_host():
		if not _coop_xp.leveled_up.is_connected(_on_coop_leveled_up):
			_coop_xp.leveled_up.connect(_on_coop_leveled_up)

## Fix 2 — XP-Booster-No-op: Multiplikator aus Stats vor jedem add_xp spiegeln.
## Der attributed XPManager haengt nicht an xp_multiplier_changed → Feld bleibt 1.0
## ohne diesen Sync. stats.xp_multiplier wird von _apply_upgrade pro Spieler korrekt gesetzt.
func gain_xp(value: int) -> void:
	if _coop_xp:
		if stats:
			_coop_xp.xp_multiplier = stats.xp_multiplier
		_coop_xp.add_xp(value)

## Lesezugriff für Tests/HUD (per-Spieler-XP-Stand).
func get_coop_xp_manager() -> XPManager:
	return _coop_xp


## M4-C: Im Koop trägt jeder Spieler (host-seitig) seinen EIGENEN UpgradeManager (attributed),
## gebunden an die eigenen Stats → gewählte Upgrades wirken auf den richtigen Spieler. Der Host
## simuliert alle Bodies; daher nur auf dem Host. Im SP nie erstellt (SP nutzt den globalen UM).
var _coop_upgrades: UpgradeManager = null

func _ensure_coop_upgrades() -> void:
	if not CoopManager.is_coop() or not CoopManager.is_host() or _coop_upgrades != null:
		return
	if stats == null:
		return
	_coop_upgrades = UpgradeManager.new()
	_coop_upgrades.name = "CoopUpgradeManager"
	_coop_upgrades.setup_attributed()
	# PT-04: gleiche Biom-Tiefe wie im SP-Pfad, sonst haetten Koop-Spieler dauerhaft
	# die Rarity-Verteilung von Biom 1.
	_coop_upgrades.set_biome_depth(ArenaBootstrap.current_biome_depth())
	add_child(_coop_upgrades)
	_coop_upgrades.setup(stats, self, stats.source_character_data)

func get_coop_upgrade_manager() -> UpgradeManager:
	return _coop_upgrades


## Phase 3.1 Multi-Arena: Host snapshottet den Carry-Over-State dieses Spielers vor dem
## Biom-Wechsel (HP-Fraktion / Waffen-IDs / XP / Upgrade-IDs). Wird in CoopManager._player_carry
## abgelegt und im nächsten Biom via coop_carry_restore() wiederhergestellt.
func coop_carry_snapshot() -> Dictionary:
	var d: Dictionary = {}
	var hc := get_node_or_null("HealthComponent") as HealthComponent
	d["hp_fraction"] = hc.get_hp_percent() if hc else 1.0
	var wm := get_node_or_null("WeaponManager") as WeaponManager
	var wids: Array = []
	if wm:
		for wid: StringName in wm.get_weapon_ids():
			wids.append(str(wid))
	d["weapon_ids"] = wids
	if _coop_xp:
		d["xp_level"] = _coop_xp.current_level
		d["xp_current"] = _coop_xp.current_xp
	if _coop_upgrades:
		var uids: Array = []
		for uid: StringName in _coop_upgrades.get_applied_upgrade_ids():
			uids.append(str(uid))
		d["upgrade_ids"] = uids
	return d


## Phase 3.1: Host stellt den Carry-Over-State auf dem frisch gespawnten Spieler wieder her.
## Reihenfolge: Upgrades (beeinflussen max_hp) → HP-Fraktion → Waffen → XP.
func coop_carry_restore(data: Dictionary) -> void:
	if data.is_empty():
		return
	if data.has("upgrade_ids") and not (data["upgrade_ids"] as Array).is_empty():
		_ensure_coop_upgrades()
		if _coop_upgrades:
			var uids: Array[StringName] = []
			for s: String in data["upgrade_ids"]:
				uids.append(StringName(s))
			_coop_upgrades.restore_upgrades(uids)
	var hc := get_node_or_null("HealthComponent") as HealthComponent
	if hc:
		if stats and hc.max_hp != stats.max_hp:
			hc.set_max_hp(stats.max_hp, false)
		if data.has("hp_fraction"):
			# Down-Spieler (hp_fraction <= 0) reviven im nächsten Biom mit 50 % HP statt 0 HP.
			var frac: float = float(data["hp_fraction"])
			if frac <= 0.0:
				frac = 0.5
			hc.set_hp_from_fraction(frac)
		if stats:
			stats.current_hp = hc.current_hp
	var wm := get_node_or_null("WeaponManager") as WeaponManager
	if wm and data.has("weapon_ids"):
		var carried_wids: Array = data["weapon_ids"]
		if not carried_wids.is_empty():
			var loaded_weapons: Array[WeaponBase] = []
			var loaded_ids: Array[String] = []
			for raw_s in carried_wids:
				var s := str(raw_s)
				if s.is_empty() or s.contains("/") or s.contains("\\") or s.contains(".."):
					continue
				var spath := "res://scenes/weapons/%s.tscn" % s
				if not ResourceLoader.exists(spath):
					continue
				var scene := load(spath) as PackedScene
				if scene:
					var w := scene.instantiate() as WeaponBase
					if w:
						loaded_weapons.append(w)
						loaded_ids.append(s)
			if not loaded_weapons.is_empty():
				# Vorherige Startwaffe entfernen — verhindert 2x/3x/4x Waffen-Duplikation je Biom-Wechsel.
				wm.clear_weapons()
				var should_rpc: bool = CoopManager.is_coop() and CoopManager.is_host() and multiplayer.has_multiplayer_peer() and not multiplayer.get_peers().is_empty()
				if should_rpc:
					rpc("_rpc_sync_clear_weapons")
				for i in loaded_weapons.size():
					wm.add_weapon(loaded_weapons[i], true)
					if should_rpc:
						rpc("_rpc_sync_add_weapon", loaded_ids[i], true)
	if data.has("xp_level") or _coop_xp != null:
		_ensure_coop_xp()
		if _coop_xp:
			_coop_xp.reset_level_for_biome()


## M4-C.2: Emittiert auf dem Client/Host des betroffenen Spielers, wenn ihm Upgrades angeboten
## werden. Die Overlay-UI (und der Smoke-Test) haengen sich hier an. Traegt die upgrade_ids.
signal coop_upgrade_offered(upgrade_ids: PackedStringArray)
signal coop_weapon_offered(weapon_ids: PackedStringArray)

## Fix 4 — Offer-Queue: bei Mehrfach-Level-Up (N leveled_up in einer Schleife) wuerden ohne
## Queue N Angebote sofort feuern und N-1 Wahlen verloren gehen. Stattdessen: immer nur EIN
## Angebot offen, das naechste wird erst nach erfolgreichem Pick abgeschickt.
var _coop_pending_levels: int = 0
var _coop_pending_offer_levels: Array[int] = []
var _coop_offer_active: bool = false


## M4-C.2: Host-seitig aufgerufen, wenn der XPManager dieses Spielers einen Level-Up emittiert.
## Fix 1: _ensure_coop_upgrades() lazy aufrufen → _coop_upgrades garantiert existiert.
## Fix 4: Angebote sequenziell per Queue — nie zwei gleichzeitig offen.
func _on_coop_leveled_up(new_level: int) -> void:
	if _passive != null and _passive.has_method("_on_level_up"):
		var prev_ep := EventBus.active_event_player if EventBus else null
		if EventBus:
			EventBus.active_event_player = self
		_passive._on_level_up(new_level)
		if EventBus:
			EventBus.active_event_player = prev_ep
	_ensure_coop_upgrades()  ## Fix 1: lazy/idempotent
	if not _coop_upgrades:
		return
	_coop_pending_offer_levels.append(new_level)
	_coop_pending_levels = _coop_pending_offer_levels.size()
	if not _coop_offer_active:
		_send_next_coop_offer()


func _generate_coop_weapon_offer_ids(wm: WeaponManager) -> PackedStringArray:
	var owned: Array[StringName] = wm.get_weapon_ids() if wm else []
	var eligible: Array[WeaponData] = []
	for wd: WeaponData in ArenaBootstrap.ALL_WEAPON_DATA:
		if wd == null or wd.weapon_id in owned:
			continue
		if MetaProgression and not MetaProgression.has_weapon_unlocked(wd.weapon_id):
			continue
		eligible.append(wd)
	eligible.shuffle()
	var ids := PackedStringArray()
	for i in range(mini(3, eligible.size())):
		ids.append(String(eligible[i].weapon_id))
	return ids


## Fix 4: Naechstes Angebot aus der Queue absenden. Nur EIN Angebot gleichzeitig offen.
func _send_next_coop_offer() -> void:
	if _coop_pending_offer_levels.is_empty() or not _coop_upgrades:
		_coop_pending_levels = 0
		return
	var lvl: int = _coop_pending_offer_levels.pop_front()
	_coop_pending_levels = _coop_pending_offer_levels.size()
	_coop_offer_active = true

	var wm := get_node_or_null("WeaponManager") as WeaponManager
	var w_count: int = wm.get_weapon_count() if wm else 0
	var want_weapon: bool = RunManager.should_offer_weapon(lvl, w_count) if RunManager else (lvl > 0 and lvl % 5 == 0 and w_count < WeaponManager.MAX_WEAPONS)
	if want_weapon:
		var w_ids := _generate_coop_weapon_offer_ids(wm)
		if not w_ids.is_empty():
			if _coop_peer_id == CoopManager.local_peer_id():
				_rpc_offer_weapon(w_ids)
			else:
				rpc_id(_coop_peer_id, "_rpc_offer_weapon", w_ids)
			return

	var choices: Array[UpgradeData] = _coop_upgrades.generate_choices()
	var ids := PackedStringArray()
	for c in choices:
		if c is UpgradeData:
			ids.append(String(c.upgrade_id))
	if ids.is_empty():
		## Nichts anzubieten (Pool leer / alle max-gestackt) → Level "auflösen", weiter.
		_coop_offer_active = false
		_send_next_coop_offer()
		return
	if _coop_peer_id == CoopManager.local_peer_id():
		_rpc_offer_upgrade(ids)
	else:
		rpc_id(_coop_peer_id, "_rpc_offer_upgrade", ids)


## Host → Client: Upgrade-Angebot fuer den besitzenden Peer.
## Auf dem Host-eigenen Player wird diese Methode DIREKT aufgerufen (kein RPC).
@rpc("authority", "call_remote", "reliable")
func _rpc_offer_upgrade(upgrade_ids: PackedStringArray) -> void:
	coop_upgrade_offered.emit(upgrade_ids)


## Host → Client: Waffen-Angebot (Level %5) fuer den besitzenden Peer.
@rpc("authority", "call_remote", "reliable")
func _rpc_offer_weapon(weapon_ids: PackedStringArray) -> void:
	coop_weapon_offered.emit(weapon_ids)


## M4-C.2: Vom Overlay/Test aufgerufen, wenn der lokale Spieler ein Upgrade gewaehlt hat.
## Sendet die Wahl per RPC an den Host (oder wendet sie direkt an, wenn Host-eigener Player).
func coop_pick_upgrade(upgrade_id: String) -> void:
	if _coop_peer_id == CoopManager.local_peer_id() and CoopManager.is_host():
		_rpc_pick_upgrade(upgrade_id)
	else:
		rpc_id(1, "_rpc_pick_upgrade", upgrade_id)


## Vom Overlay aufgerufen, wenn der lokale Koop-Spieler eine Waffe gewaehlt (oder "" = recycelt) hat.
func coop_pick_weapon(weapon_id: String) -> void:
	if _coop_peer_id == CoopManager.local_peer_id() and CoopManager.is_host():
		_rpc_pick_weapon(weapon_id)
	else:
		rpc_id(1, "_rpc_pick_weapon", weapon_id)


## Client → Host: Upgrade-Wahl. Laeuft auf dem HOST. Validierung: der RPC-Sender muss der
## besitzende Peer sein (fremde Peers koennen nicht fuer diesen Spieler waehlen).
## Fix 4: Nach apply_chosen aktives Angebot schliessen + naechstes aus Queue absenden.
@rpc("any_peer", "call_remote", "reliable")
func _rpc_pick_upgrade(upgrade_id: String) -> void:
	if CoopManager.is_coop() and not CoopManager.is_host():
		return
	if not _coop_offer_active:
		return
	var sender := multiplayer.get_remote_sender_id()
	if sender != 0 and sender != _coop_peer_id:
		return
	if not _coop_upgrades:
		return
	if not upgrade_id.is_empty():
		var ud: UpgradeData = _coop_upgrades.get_upgrade_by_id(upgrade_id)
		if ud:
			_coop_upgrades.apply_chosen(ud)
	## Fix 4: Angebot geschlossen → naechstes aus der Queue (falls Mehrfach-Level-Up).
	_coop_offer_active = false
	_send_next_coop_offer()


## Client → Host: Waffen-Wahl (oder leerer String = Recycle → sofortiges Upgrade-Angebot).
@rpc("any_peer", "call_remote", "reliable")
func _rpc_pick_weapon(weapon_id: String) -> void:
	if CoopManager.is_coop() and not CoopManager.is_host():
		return
	if not _coop_offer_active:
		return
	var sender := multiplayer.get_remote_sender_id()
	if sender != 0 and sender != _coop_peer_id:
		return
	if weapon_id.is_empty():
		_coop_offer_active = false
		_coop_pending_offer_levels.push_front(0)  # 0 => normales Upgrade-Angebot
		_coop_pending_levels = _coop_pending_offer_levels.size()
		_send_next_coop_offer()
		return
	var wm := get_node_or_null("WeaponManager") as WeaponManager
	if wm and not weapon_id.contains("/") and not weapon_id.contains("\\") and not weapon_id.contains(".."):
		var wid := StringName(weapon_id)
		var scene_path := "res://scenes/weapons/%s.tscn" % weapon_id
		if not (wid in wm.get_weapon_ids()) and ResourceLoader.exists(scene_path):
			var scene := load(scene_path) as PackedScene
			if scene:
				var w := scene.instantiate() as WeaponBase
				if w:
					wm.add_weapon(w)
					if CoopManager.is_coop() and CoopManager.is_host() and multiplayer.has_multiplayer_peer() and not multiplayer.get_peers().is_empty():
						rpc("_rpc_sync_add_weapon", weapon_id, false)
	_coop_offer_active = false
	_send_next_coop_offer()


## Host → Clients: leert Startwaffen vor einem Multi-Arena-Carry-Over-Restore.
@rpc("authority", "call_remote", "reliable")
func _rpc_sync_clear_weapons() -> void:
	if not is_inside_tree():
		return
	var wm := get_node_or_null("WeaponManager") as WeaponManager
	if wm:
		wm.clear_weapons()


## Host → Clients: spiegelt eine neu gewaehlte Koop-Waffe in den lokalen WeaponManager (HUD/Visuals).
@rpc("authority", "call_remote", "reliable")
func _rpc_sync_add_weapon(weapon_id: String, ignore_limit: bool = false) -> void:
	if not is_inside_tree() or weapon_id.is_empty() or weapon_id.contains("/") or weapon_id.contains("\\") or weapon_id.contains(".."):
		return
	var wm := get_node_or_null("WeaponManager") as WeaponManager
	if not wm or StringName(weapon_id) in wm.get_weapon_ids():
		return
	var scene_path := "res://scenes/weapons/%s.tscn" % weapon_id
	if not ResourceLoader.exists(scene_path):
		return
	var scene := load(scene_path) as PackedScene
	if scene:
		var w := scene.instantiate() as WeaponBase
		if w:
			wm.add_weapon(w, ignore_limit)


## Koop-Kamera-Setup: nur die Kamera des EIGENEN Spielers ist aktiv. Im SP übersprungen.
func _coop_setup() -> void:
	if not CoopManager.is_coop():
		return
	var cam := get_node_or_null("Camera2D") as Camera2D
	if cam:
		if _is_my_coop_player():
			cam.make_current()
		else:
			cam.enabled = false
	_ensure_coop_xp()
	## M4-C.2: UpgradeManager + Level-Up-Hook deferred aufrufen, damit stats in _ready()
	## sicher gesetzt ist (stats = CharacterStats.new() laeuft nach _coop_setup()).
	call_deferred("_coop_setup_upgrades")


## M4-C.2: deferred Koop-Upgrade-Setup — laeuft NACH dem Ende von _ready(), wenn stats
## sicher gesetzt ist. Erstellt _coop_upgrades (eager, damit der Smoke get_coop_upgrade_manager
## != null pollen kann). Der leveled_up-Connect lebt jetzt SYNCHRON in _ensure_coop_xp (Fix 1).
func _coop_setup_upgrades() -> void:
	_ensure_coop_upgrades()


## Liest die peer_id aus einem Namen "Player_<id>"; 0 wenn kein Suffix (SP-Name "Player").
func _peer_id_from_name() -> int:
	var s := String(name)
	var us := s.rfind("_")
	if us < 0:
		return 0
	var tail := s.substr(us + 1)
	return int(tail) if tail.is_valid_int() else 0


## Bug #22 (2026-05-28): NaN-Position-Recovery. Sollte trotz aller Guards
## global_position auf NaN landen (z.B. durch externe Tween-Effekte / Mods),
## resetten wir die Position bevor Camera2D einen Blackscreen produziert.
## Recovery-Position: letztes bekanntes finite Frame.
var _last_finite_position: Vector2 = Vector2.ZERO
var _overclock_active: bool = false
var _overclock_end_ms: int = 0
var _overclock_emit_acc: float = 0.0
var _overclock_aura: Node2D = null
var _overclock_aura_t: float = 0.0


func apply_overclock_buff(duration_s: float = 12.0, atk_mult: float = 1.30, spd_mult: float = 1.25, xp_mult: float = 1.25) -> void:
	if stats == null or not is_finite(duration_s) or duration_s <= 0.0:
		return
	var now_ms := Time.get_ticks_msec()
	_overclock_end_ms = maxi(_overclock_end_ms, now_ms + int(duration_s * 1000.0))
	_overclock_active = true
	_overclock_emit_acc = 0.0
	stats.temp_attack_speed_mult = clampf(atk_mult, 1.0, 3.0) if is_finite(atk_mult) else 1.30
	stats.temp_move_speed_mult = clampf(spd_mult, 1.0, 3.0) if is_finite(spd_mult) else 1.25
	stats.temp_xp_mult = clampf(xp_mult, 1.0, 3.0) if is_finite(xp_mult) else 1.25
	_ensure_overclock_aura()
	if is_instance_valid(_overclock_aura):
		_overclock_aura.visible = true
		_overclock_aura.queue_redraw()
	if EventBus and (not CoopManager.is_coop() or _is_my_coop_player()):
		EventBus.overclock_updated.emit(maxf(0.0, float(_overclock_end_ms - now_ms) * 0.001))


func _ensure_overclock_aura() -> void:
	if is_instance_valid(_overclock_aura):
		return
	_overclock_aura = Node2D.new()
	_overclock_aura.name = "OverclockAura"
	_overclock_aura.z_as_relative = true
	_overclock_aura.z_index = -1
	_overclock_aura.visible = false
	_overclock_aura.draw.connect(_draw_overclock_aura)
	add_child(_overclock_aura)


func _draw_overclock_aura() -> void:
	if not is_instance_valid(_overclock_aura):
		return
	var reduced: bool = SettingsManager != null and SettingsManager.get_reduced_motion()
	var pulse := 0.5 if reduced else (0.5 + 0.5 * sin(_overclock_aura_t * 5.0))
	var r := 32.0 + pulse * 3.0
	_overclock_aura.draw_circle(Vector2.ZERO, r, Color(0.878, 0.345, 1.0, 0.10 + pulse * 0.06))
	_overclock_aura.draw_arc(Vector2.ZERO, r, _overclock_aura_t * 2.1, _overclock_aura_t * 2.1 + PI * 0.72, 20, Color("e058ff"), 2.4, true)
	_overclock_aura.draw_arc(Vector2.ZERO, r, _overclock_aura_t * 2.1 + PI, _overclock_aura_t * 2.1 + PI * 1.72, 20, Color("58dfeb"), 2.4, true)
	_overclock_aura.draw_arc(Vector2.ZERO, r - 6.0, -_overclock_aura_t * 1.6, -_overclock_aura_t * 1.6 + TAU, 28, Color(0.345, 0.875, 0.922, 0.32 + pulse * 0.18), 1.4, true)


func _update_overclock(delta: float) -> void:
	if not _overclock_active:
		return
	var now_ms := Time.get_ticks_msec()
	if now_ms >= _overclock_end_ms:
		_clear_overclock(true)
		return
	if is_instance_valid(_overclock_aura) and _overclock_aura.visible:
		if not (SettingsManager != null and SettingsManager.get_reduced_motion()):
			_overclock_aura_t += delta
			_overclock_aura.queue_redraw()
	_overclock_emit_acc += delta
	if _overclock_emit_acc >= 0.2:
		_overclock_emit_acc = 0.0
		if EventBus and (not CoopManager.is_coop() or _is_my_coop_player()):
			EventBus.overclock_updated.emit(float(_overclock_end_ms - now_ms) * 0.001)


func _clear_overclock(emit_signal: bool = false) -> void:
	if not _overclock_active:
		return
	_overclock_active = false
	_overclock_end_ms = 0
	_overclock_emit_acc = 0.0
	if is_instance_valid(_overclock_aura):
		_overclock_aura.visible = false
	if stats != null:
		stats.temp_attack_speed_mult = 1.0
		stats.temp_move_speed_mult = 1.0
		stats.temp_xp_mult = 1.0
	if emit_signal and EventBus and (not CoopManager.is_coop() or _is_my_coop_player()):
		EventBus.overclock_updated.emit(0.0)


func _physics_process(delta: float) -> void:
	# Bug #22: NaN-Trap. Falls Position korrumpiert → letzte gültige Position zurück.
	if not is_finite(global_position.x) or not is_finite(global_position.y):
		push_warning("CharacterController: NaN position detected, restoring to %s" % _last_finite_position)
		global_position = _last_finite_position
		knockback_velocity = Vector2.ZERO
		external_pull_velocity = Vector2.ZERO
		move_velocity = Vector2.ZERO
		velocity = Vector2.ZERO
	else:
		_last_finite_position = global_position
	# Input-basierte Host-Authority: Clients simulieren NICHTS. Der eigene Spieler sendet
	# nur seinen Input an den Host (der ihn simuliert); fremde Spieler kommen rein vom
	# Synchronizer (host→client). Auf dem Host (is_multiplayer_authority==true für ALLE
	# Player) läuft die volle Simulation. Der NaN-Guard oben läuft immer (harmlos).
	if CoopManager.is_coop() and not is_multiplayer_authority():
		if _is_my_coop_player():
			_send_net_input()
		return
	_update_aim()
	_update_invincibility(delta)
	_update_dash_cooldown(delta)
	_update_dash_ghosts(delta)
	_update_overclock(delta)
	_apply_knockback(delta)
	if _passive:
		_passive.process(delta)


## Y-Sort: z_index nur updaten wenn sich der gerundete Wert tatsächlich geändert hat.
var _last_z_index: int = 0
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		var new_z := clampi(int(global_position.y * 0.25), -4095, 4096)
		if new_z != _last_z_index:
			_last_z_index = new_z
			z_index = new_z


func _emit_initial_stats() -> void:
	if EventBus and is_inside_tree():
		_emit_player_stats()


func _exit_tree() -> void:
	_clear_overclock(true)
	if _heal_vfx_tween and _heal_vfx_tween.is_valid():
		_heal_vfx_tween.kill()
	_heal_vfx_tween = null
	if _passive:
		_passive.cleanup()
	if EventBus and EventBus.stats_recalculated.is_connected(_on_stats_recalculated):
		EventBus.stats_recalculated.disconnect(_on_stats_recalculated)
	if health_component:
		if health_component.died.is_connected(_on_died):
			health_component.died.disconnect(_on_died)
		if health_component.damage_taken.is_connected(_on_damage_taken):
			health_component.damage_taken.disconnect(_on_damage_taken)
		if health_component.health_changed.is_connected(_on_player_health_changed):
			health_component.health_changed.disconnect(_on_player_health_changed)
	if is_instance_valid(_coop_xp) and _coop_xp.leveled_up.is_connected(_on_coop_leveled_up):
		_coop_xp.leveled_up.disconnect(_on_coop_leveled_up)
	if hurtbox and hurtbox.hit_received.is_connected(_on_hit_received):
		hurtbox.hit_received.disconnect(_on_hit_received)


func _update_aim() -> void:
	if CoopManager.is_coop() and not _is_my_coop_player():
		# Remote-Peer auf Host: nie lokale Maus/Gamepad lesen; nach Netz-Bewegung ausrichten.
		if _net_input.length_squared() > 0.01:
			_aim_direction = _net_input.normalized()
		if aim_node:
			aim_node.rotation = _aim_direction.angle()
		return
	if GameManager and (GameManager.is_paused or GameManager.has_blocking_modal() or GameManager.current_state == GameManager.GameState.DEAD):
		return
	# Gamepad: rechter Stick steuert Zielrichtung (bereits deadzone-skaliert in GamepadManager)
	if GamepadManager and GamepadManager.using_gamepad():
		var stick := GamepadManager.get_aim_vector()
		if stick.length_squared() > 0.0001:
			_aim_direction = stick.normalized()
		# Fallback: linker Stick als Zielrichtung wenn rechter Stick neutral
		elif get_movement_input().length() > 0.1:
			_aim_direction = get_movement_input().normalized()
	else:
		var global_mouse := get_global_mouse_position()
		if is_finite(global_mouse.x) and is_finite(global_mouse.y):
			var delta_mouse := global_mouse - global_position
			if delta_mouse.length_squared() > 0.0001:
				_aim_direction = delta_mouse.normalized()
	if aim_node:
		aim_node.rotation = _aim_direction.angle()


func get_aim_direction() -> Vector2:
	return _aim_direction


func get_movement_input() -> Vector2:
	if not CoopManager.is_coop():
		if GameManager and (GameManager.is_paused or GameManager.has_blocking_modal() or GameManager.current_state == GameManager.GameState.DEAD):
			return Vector2.ZERO
		return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	# Koop: die Simulation (StateMachine/_physics_process) läuft nur auf dem Host. Der
	# Host-eigene Spieler (peer 1) liest lokalen Input; Client-Spieler nutzen ihren per
	# RPC empfangenen Netz-Input.
	if _coop_peer_id == 1:
		if GameManager and (GameManager.is_paused or GameManager.has_blocking_modal() or GameManager.current_state == GameManager.GameState.DEAD):
			return Vector2.ZERO
		return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	return _net_input


## Dash
func start_dash() -> void:
	if not can_dash or dash_disabled:
		return
	can_dash = false
	_dash_cooldown_timer = DASH_COOLDOWN
	start_invincibility(DASH_IFRAMES)
	if _heal_vfx_tween and _heal_vfx_tween.is_valid():
		_heal_vfx_tween.kill()
		_heal_vfx_tween = null
	if sprite:
		sprite.modulate.a = 0.5
	var reduced_motion: bool = SettingsManager != null and SettingsManager.get_reduced_motion()
	if not reduced_motion and sprite is Sprite2D:
		_dash_ghost_interval = clampf((DASH_DURATION * maxf(0.25, dash_distance_mult)) / 3.0, 0.025, 0.05)
		_dash_ghost_remaining = 2
		_dash_ghost_accum = 0.0
		_spawn_dash_ghost()
	if _pixel_shadow:
		_pixel_shadow.set_dash_state(true)
	if GamepadManager and (not CoopManager.is_coop() or _is_my_coop_player()):
		GamepadManager.rumble(0.15, 0.0, 0.1)
	if EventBus:
		var prev_ep := EventBus.active_event_player
		EventBus.active_event_player = self
		EventBus.condition_met_for_unique.emit(&"dash_performed")
		EventBus.active_event_player = prev_ep


func end_dash() -> void:
	_dash_ghost_remaining = 0
	if sprite and not (health_component and health_component.is_dead):
		sprite.modulate.a = 1.0
	if _pixel_shadow:
		_pixel_shadow.set_dash_state(false)


func get_dash_cooldown_ratio() -> float:
	if DASH_COOLDOWN <= 0.0:
		return 0.0
	return clampf(_dash_cooldown_timer / DASH_COOLDOWN, 0.0, 1.0)


func _update_dash_ghosts(delta: float) -> void:
	if _dash_ghost_remaining <= 0:
		return
	if (health_component != null and health_component.is_dead) or (SettingsManager != null and SettingsManager.get_reduced_motion()):
		_dash_ghost_remaining = 0
		return
	_dash_ghost_accum += delta
	if _dash_ghost_accum >= _dash_ghost_interval:
		_dash_ghost_accum -= _dash_ghost_interval
		_dash_ghost_remaining -= 1
		_spawn_dash_ghost()


func _spawn_dash_ghost() -> void:
	if not is_inside_tree() or not (sprite is Sprite2D):
		return
	var spr := sprite as Sprite2D
	if spr.texture == null:
		return
	var parent := get_parent()
	if parent == null:
		return
	var ghost := Sprite2D.new()
	ghost.name = "DashGhost"
	ghost.texture = spr.texture
	ghost.centered = spr.centered
	ghost.offset = spr.offset
	ghost.flip_h = spr.flip_h
	ghost.flip_v = spr.flip_v
	ghost.region_enabled = spr.region_enabled
	ghost.region_rect = spr.region_rect
	ghost.hframes = spr.hframes
	ghost.vframes = spr.vframes
	ghost.frame = spr.frame
	ghost.texture_filter = spr.texture_filter
	ghost.global_position = spr.global_position
	ghost.global_rotation = spr.global_rotation
	ghost.global_scale = spr.global_scale
	ghost.z_as_relative = false
	ghost.z_index = clampi(z_index - 1, -4096, 4096)
	ghost.modulate = Color(0.22, 0.92, 1.0, 0.52)
	parent.add_child(ghost)
	var tw := ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(ghost.queue_free)


func _update_dash_cooldown(delta: float) -> void:
	if dash_disabled:
		can_dash = false
		return
	if _dash_cooldown_timer > 0.0:
		_dash_cooldown_timer -= delta
		if _dash_cooldown_timer <= 0.0:
			_dash_cooldown_timer = 0.0
			can_dash = true
	elif not can_dash:
		# Defensive recovery: timer is 0 but can_dash is false (e.g. after dash_disabled toggled off)
		can_dash = true


## I-Frames
func start_invincibility(duration: float) -> void:
	if not is_finite(duration) or duration <= 0.0:
		return
	invincible = true
	_invincibility_timer = maxf(_invincibility_timer, duration)
	_flash_count = 0
	_flash_timer = 0.0
	if health_component:
		health_component.invincible = true
	if hurtbox:
		hurtbox.invincible = true


func _update_invincibility(delta: float) -> void:
	if not invincible:
		return
	_invincibility_timer -= delta
	var reduced_motion: bool = SettingsManager != null and SettingsManager.get_reduced_motion()
	if reduced_motion:
		# ADR-3 Reduced Motion: statische Transparenz statt 12.5-Hz-Strobe.
		if is_instance_valid(sprite) and not (health_component and health_component.is_dead):
			sprite.visible = true
			if sprite is CanvasItem:
				(sprite as CanvasItem).modulate.a = 0.65
	else:
		_flash_timer += delta
		# Blink-Rhythmus: sichtbar/unsichtbar alle ~80ms für visuelles I-Frame-Feedback
		if _flash_timer >= 0.08:
			_flash_timer = 0.0
			_flash_count += 1
			if is_instance_valid(sprite):
				sprite.visible = _flash_count % 2 == 0
	if _invincibility_timer <= 0.0:
		invincible = false
		if health_component:
			health_component.invincible = false
		if hurtbox and not (health_component and health_component.is_dead):
			hurtbox.invincible = false
		if is_instance_valid(sprite):
			sprite.visible = true
			if not (health_component and health_component.is_dead):
				sprite.modulate.a = 1.0


## Knockback
## Bug #22 (2026-05-28): Defensive Guards gegen NaN.
## Wenn `direction == Vector2.ZERO` ist, liefert `direction.normalized()` NaN —
## NaN wandert in knockback_velocity, dann via move_and_slide in global_position
## und schließlich in die Camera2D, was einen Blackscreen erzeugt. Trace aus
## Bug-Report #22: Player-Position `(nan, nan)` exakt dieses Symptom.
func apply_knockback(force: float, direction: Vector2) -> void:
	if force <= 0.0 or direction.length_squared() <= 0.0001:
		return
	if not is_finite(direction.x) or not is_finite(direction.y) or not is_finite(force):
		return
	knockback_velocity = direction.normalized() * force


func _apply_knockback(delta: float) -> void:
	# Bug #22: NaN-Recovery. Falls knockback_velocity korrumpiert wurde (z.B.
	# von externem Caller), nicht durch ein lerp weiter propagieren — hart auf
	# Null setzen.
	if not is_finite(knockback_velocity.x) or not is_finite(knockback_velocity.y):
		knockback_velocity = Vector2.ZERO
		return
	# Sanftes Ausblenden statt harter Stopp; unter 5.0 als 0 behandeln
	if knockback_velocity.length() > 5.0:
		knockback_velocity = knockback_velocity.lerp(Vector2.ZERO, 10.0 * delta)
	else:
		knockback_velocity = Vector2.ZERO


## Kontinuierliche externe Zugkraft (Boss-Sog, Schwarzes Loch) — wird additiv in Idle/Run
## auf velocity angewandt und nach einem Physics-Step geleert (respektiert Waende/Chasms).
func add_external_pull(pull_vel: Vector2) -> void:
	if not is_finite(pull_vel.x) or not is_finite(pull_vel.y):
		return
	external_pull_velocity += pull_vel
	if external_pull_velocity.length_squared() > MAX_EXTERNAL_PULL_SPEED * MAX_EXTERNAL_PULL_SPEED:
		external_pull_velocity = external_pull_velocity.normalized() * MAX_EXTERNAL_PULL_SPEED


func consume_external_pull() -> Vector2:
	var pull := external_pull_velocity
	external_pull_velocity = Vector2.ZERO
	if not is_finite(pull.x) or not is_finite(pull.y):
		return Vector2.ZERO
	return pull


## Damage
func _on_hit_received(damage: float, knockback_force: float, direction: Vector2, source: Node) -> void:
	# Koop: Spieler-Schaden ist host-autoritativ (wie Gegner-Schaden). Clients verarbeiten
	# KEINEN lokalen Spieler-Schaden (Revive-Write/I-Frames/Dodge-RNG würden sonst vom Host
	# divergieren). Im SP/auf dem Host läuft alles normal. (Spieler-HP-REPLIKATION host→client
	# = späterer Meilenstein M5; bis dahin bleibt die Client-Spieler-HP-Anzeige eingefroren.)
	if CoopManager.is_coop() and not CoopManager.is_host():
		return
	if not is_finite(damage) or damage <= 0.0:
		return
	if health_component and health_component.is_dead:
		return
	if invincible:
		return
	if _try_dodge():
		return

	var result := DamageCalculator.calculate(
		damage, 1.0, 1.0, stats.get_effective_armor() if stats else 0.0,
		0.0, 1.0, 0.0
	)
	## SWARM-BUG-10: Debuff-Slot (z.B. Aktionaers-Projektion) wirkt nach Armor.
	var inc_mult: float = stats.incoming_damage_multiplier if stats and is_finite(stats.incoming_damage_multiplier) else 1.0
	var final_damage: float = float(result["damage"]) * maxf(0.0, inc_mult)
	if not is_finite(final_damage) or final_damage <= 0.0:
		return

	if _try_revive_on_lethal(final_damage, knockback_force, direction):
		return

	var is_local_peer: bool = not CoopManager.is_coop() or _is_my_coop_player()
	if RunManager and is_local_peer:
		RunManager.record_damage_source(source)
	if health_component:
		health_component.take_damage(final_damage, source)
	var died_from_hit: bool = health_component != null and health_component.is_dead
	if not died_from_hit:
		apply_knockback(knockback_force, direction)
		start_invincibility(0.5)
		if _state_machine:
			_state_machine.transition_to("Hurt", {})

	if GamepadManager and is_local_peer:
		GamepadManager.rumble(0.5, 0.2, 0.2)
	if EventBus:
		var prev_ep := EventBus.active_event_player
		EventBus.active_event_player = self
		EventBus.player_damaged.emit(final_damage, source)
		EventBus.active_event_player = prev_ep
		_emit_player_stats()


func _try_dodge() -> bool:
	var chance: float = stats.get_effective_dodge_chance() if stats else 0.0
	if randf() < chance:
		_spawn_dodge_text()
		return true
	return false


func _init_dodge_label_pool() -> void:
	add_to_group(&"wrap_shift_listener")
	for i in _DODGE_POOL_SIZE:
		var lbl := Label.new()
		lbl.text = "DODGE!"
		lbl.add_theme_font_size_override("font_size", 18)
		lbl.add_theme_color_override("font_color", Color(0.3, 0.8, 1.0))
		lbl.add_theme_constant_override("outline_size", 2)
		lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		lbl.top_level = true  # world-space: ignores parent transform
		lbl.visible = false
		add_child(lbl)
		_dodge_label_pool.append(lbl)


func on_wrap_world_shift(shift: Vector2) -> void:
	for lbl in _dodge_label_pool:
		if is_instance_valid(lbl) and lbl.visible:
			lbl.global_position += shift


func _spawn_dodge_text() -> void:
	# PERF-15: reuse a pooled Label instead of Label.new() per dodge event.
	var lbl: Label = null
	for candidate in _dodge_label_pool:
		if not candidate.visible:
			lbl = candidate
			break
	if lbl == null:
		return  # all 4 slots busy — extremely rare, silently skip
	lbl.modulate.a = 1.0
	lbl.global_position = global_position + Vector2(randf_range(-15.0, 15.0), -30.0)
	lbl.visible = true
	var tw := lbl.create_tween()
	if not (SettingsManager and SettingsManager.get_reduced_motion()):
		tw.tween_property(lbl, "global_position:y", lbl.global_position.y - 40.0, 0.6)
		tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.6).set_delay(0.2)
	else:
		tw.tween_property(lbl, "modulate:a", 0.0, 0.5).set_delay(0.2)
	tw.tween_callback(lbl.hide)


func _try_revive_on_lethal(final_damage: float, knockback_force: float, direction: Vector2) -> bool:
	if not is_finite(final_damage):
		return false
	if not (stats and stats.revive_on_lethal and health_component):
		return false
	if final_damage < health_component.current_hp:
		return false
		
	stats.revive_on_lethal = false
	var old_hp := health_component.current_hp
	health_component.current_hp = health_component.max_hp * 0.5
	stats.current_hp = health_component.current_hp
	health_component.health_changed.emit(old_hp, health_component.current_hp, health_component.max_hp)
	apply_knockback(knockback_force, direction)
	start_invincibility(2.0)
	if EventBus:
		var prev_ep := EventBus.active_event_player
		EventBus.active_event_player = self
		EventBus.condition_met_for_unique.emit(&"kaffeefass_exzess_revived")
		EventBus.active_event_player = prev_ep
		_emit_player_stats()
	return true


func _on_damage_taken(_amount: float, _source: Node) -> void:
	if health_component and stats:
		stats.current_hp = health_component.current_hp


func _on_died() -> void:
	## SWARM-BUG-56: In den Dead-State wechseln, sonst bleibt der Spieler im
	## 1.5s-Fenster bis zum Death-Screen voll steuerbar (laufen/dashen/feuern).
	if _state_machine:
		_state_machine.transition_to("Dead", {})
	# Phase 3.2 Koop: Der erste Tod beendet NICHT mehr den Run. Stattdessen wird der Peer
	# host-autoritativ als „down" gemeldet; der Run endet erst, wenn ALLE Spieler down sind
	# (CoopManager.all_players_down → Arena-Run-Ende). Im SP unverändert (globaler player_died).
	if CoopManager.is_coop():
		if CoopManager.is_host():
			CoopManager.notify_player_down(_coop_peer_id)
		return
	if EventBus:
		EventBus.player_died.emit()
		EventBus.player_killed_by.emit(health_component.get_killer() if health_component else null)


func heal(amount: float) -> void:
	if CoopManager and CoopManager.is_coop() and not CoopManager.is_host():
		return
	if not is_finite(amount) or amount <= 0.0:
		return
	if health_component and health_component.is_dead:
		return
	# YOLO Protocol & Co.: zentraler Heil-Multiplikator. Muss HIER greifen, weil
	# health_component.heal() kein eigenes Gating kennt — sonst umginge die echte HP
	# jede Reduktion. Max-HP-Aufstockungen laufen über _on_stats_recalculated und
	# bleiben davon bewusst unberührt.
	var mult: float = stats.healing_multiplier if stats and is_finite(stats.healing_multiplier) else 1.0
	var effective: float = amount * mult
	if not is_finite(effective) or effective <= 0.0:
		return
	# Beide Quellen aktualisieren: HealthComponent für Logik, Stats für UI/Sync (ADR-4)
	if health_component:
		health_component.heal(effective)
		if stats:
			stats.current_hp = health_component.current_hp
	elif stats:
		stats.heal(effective)
	if EventBus:
		var prev_ep := EventBus.active_event_player
		EventBus.active_event_player = self
		EventBus.player_healed.emit(effective)
		EventBus.active_event_player = prev_ep
		_emit_player_stats()
	_show_heal_vfx()


var _heal_vfx_last_ms: int = -1000
const _HEAL_VFX_COOLDOWN_MS: int = 300


func _show_heal_vfx() -> void:
	# BUG-10: guard before allocating — vfx Node leaks if scene is null and add_child never called.
	if not is_inside_tree():
		return
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	var now_ms := Time.get_ticks_msec()
	if now_ms - _heal_vfx_last_ms < _HEAL_VFX_COOLDOWN_MS:
		return
	var scene := get_tree().current_scene
	if not is_instance_valid(scene):
		return
	_heal_vfx_last_ms = now_ms
	# Ring-VFX in Welt-Koordinaten
	var vfx := _HEAL_VFX.new()
	vfx.global_position = global_position
	scene.add_child(vfx)
	# Sprite-Flash: halbtransparentes grünes Overlay (ADR-3 Reduced Motion / Dash / Dead schonen)
	if SettingsManager and SettingsManager.get_reduced_motion():
		return
	if health_component and health_component.is_dead:
		return
	if _state_machine and _state_machine.state and _state_machine.state.name == &"Dash":
		return
	if is_instance_valid(sprite) and sprite is CanvasItem:
		if _heal_vfx_tween and _heal_vfx_tween.is_valid():
			_heal_vfx_tween.kill()
		var vfx_a: float = SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
		var flash_col := Color.WHITE.lerp(Color(0.3, 2.0, 0.5, 0.65), vfx_a)
		_heal_vfx_tween = create_tween()
		_heal_vfx_tween.tween_property(sprite, "modulate", flash_col, 0.05)
		_heal_vfx_tween.tween_property(sprite, "modulate", Color.WHITE, 0.40)


## Bug #19: ehemals `_on_upgrade_applied` mit Listener auf `upgrade_collected`.
## Listener-Order war fragil — controller lief vor upgrade_manager. Jetzt hört
## der Sync auf `stats_recalculated`, das upgrade_manager am Ende seines kompletten
## Apply emittiert (inkl. effect_script-Modifikationen wie Glass Cannon Chip).
func _on_stats_recalculated() -> void:
	if EventBus and not EventBus.is_event_for_player(self):
		return
	if health_component and stats:
		if health_component.max_hp != stats.max_hp:
			var hp_diff := stats.max_hp - health_component.max_hp
			health_component.set_max_hp(stats.max_hp, false)
			if hp_diff > 0.0:
				health_component.heal(hp_diff)
			stats.current_hp = health_component.current_hp
			# set_max_hp(false) emittiert kein health_changed → bei max_hp-Reduktion (z.B. GlassCannonChip)
			# oder totem Spieler explizit an Co-op Clients syncen, sonst haengt deren HP-Bar auf altem Wert.
			if (hp_diff <= 0.0 or health_component.is_dead) and CoopManager and CoopManager.is_coop() and CoopManager.is_host():
				if multiplayer != null and multiplayer.has_multiplayer_peer() and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
					rpc("_rpc_sync_player_hp", health_component.current_hp, health_component.max_hp)
		if EventBus:
			_emit_player_stats()


## SWARM-BUG-04: kanonische Defensiv-Pipeline auch für Direktschaden (Boss-AoE,
## Melee-Helfer, DoT-Zonen). Vorher umging dieser Pfad I-Frames, Armor, Dodge und
## Revive-on-Lethal komplett (die lebten nur in _on_hit_received).
## is_dot=true für tickende Zonen (Pools/Toner): kein I-Frame-Fenster, kein
## Hurt-State — sonst blockieren 0.4s-Ticks dauerhaft die I-Frames echter Treffer.
func take_damage(amount: float, source: Node = null, is_dot: bool = false) -> void:
	# Koop: Spieler-Schaden ist host-autoritativ (wie Gegner-Schaden). Clients verarbeiten
	# KEINEN lokalen Spieler-Schaden (Revive-Write/I-Frames/Dodge-RNG würden sonst vom Host
	# divergieren). Im SP/auf dem Host läuft alles normal. (Spieler-HP-REPLIKATION host→client
	# = späterer Meilenstein M5; bis dahin bleibt die Client-Spieler-HP-Anzeige eingefroren.)
	if CoopManager.is_coop() and not CoopManager.is_host():
		return
	if not is_finite(amount) or amount <= 0.0:
		return
	if health_component and health_component.is_dead:
		return
	if invincible:
		return
	if _try_dodge():
		return

	var result := DamageCalculator.calculate(
		amount, 1.0, 1.0, stats.get_effective_armor() if stats else 0.0,
		0.0, 1.0, 0.0
	)
	## SWARM-BUG-10: Debuff-Slot (z.B. Aktionaers-Projektion) wirkt nach Armor.
	var inc_mult: float = stats.incoming_damage_multiplier if stats and is_finite(stats.incoming_damage_multiplier) else 1.0
	var final_damage: float = float(result["damage"]) * maxf(0.0, inc_mult)
	if not is_finite(final_damage) or final_damage <= 0.0:
		return

	if _try_revive_on_lethal(final_damage, 0.0, Vector2.ZERO):
		return

	if RunManager and (not CoopManager.is_coop() or _is_my_coop_player()):
		RunManager.record_damage_source(source)
	if health_component:
		health_component.take_damage(final_damage, source)
	var died_from_hit: bool = health_component != null and health_component.is_dead
	if not is_dot and not died_from_hit:
		start_invincibility(0.5)
		if _state_machine:
			_state_machine.transition_to("Hurt", {})
	if EventBus:
		var prev_ep := EventBus.active_event_player
		EventBus.active_event_player = self
		EventBus.player_damaged.emit(final_damage, source)
		EventBus.active_event_player = prev_ep
		_emit_player_stats()


var PASSIVE_MAP := {
	"beamten_mentalitaet": PassiveBeamten,
	"diy_implantate": PassiveDIYImplantate,
	"404_error": Passive404Error,
	"organisch": PassiveOrganisch,
	"regulatorisch": PassiveRegulatiorisch,
	"classified_intel": PassiveClassifiedIntel,
	"gebaeudemanagement": PassiveGebaeudemanagement,
	"datenexfiltration": PassiveDatenexfiltration,
	"delegation": PassiveDelegation,
	"praktikanten_glueck": PassivePraktikantenGlueck,
	"unterlassungserklaerung": PassiveUnterlassungserklaerung,
	"notfall_bremse": PassiveNotfallBremse,
	"blutrote_buerokratie": PassiveBlutrotesBuerokratie,
}


## Instanziiert das Charakter-Passive aus stats.passive_ability_id.
## Idempotent (zweiter Aufruf no-op) — wird sowohl in _ready() (da ist die ID noch
## leer → early-return) als auch NACH init_from_character_data() aufgerufen (Arena-
## Bootstrap), weil _ready() vor der Stats-Initialisierung feuert.
## Koop: nur Host/SP spawnen — sonst würden die EventBus-Signal-Handler des Passives
## auch client-seitig feuern (Doppel-Spawns, Authority-Bruch). Der Host simuliert
## ohnehin alle Spieler und repliziert die Effekte.
func _spawn_passive() -> void:
	if _passive != null:
		return
	if not CoopManager.should_simulate():
		return
	if not stats or stats.passive_ability_id.is_empty():
		return

	var passive_class = PASSIVE_MAP.get(stats.passive_ability_id)
	if passive_class:
		_passive = passive_class.new()
		_passive.setup_passive(self)


## Liefert den Anzeigenamen des Spielers für das Hover-Name-Feature.
func get_display_name() -> String:
	if stats and stats.source_character_data:
		var own_name := str(stats.source_character_data.character_name)
		if own_name != "":
			return own_name
	if GameManager and GameManager.selected_character:
		var n := str(GameManager.selected_character.character_name)
		if n != "":
			return n
	return "Player"


func _stats_dict() -> Dictionary:
	return {
		"current_hp": health_component.current_hp if health_component else stats.current_hp,
		"max_hp": health_component.max_hp if health_component else stats.max_hp,
		"hp_percent": health_component.get_hp_percent() if health_component else stats.get_hp_percent(),
		"armor": stats.armor if stats else 0.0,
		"temp_armor": stats.temp_armor if stats else 0.0,
	}
