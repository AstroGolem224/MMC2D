# Koop-Multiplayer-Architektur — Meat Machine Cycle (MMC)

Diese Dokumentation beschreibt die vollständige Koop-Multiplayer-Architektur des MMC-Projekts
(Godot 4 / GDScript). Sie basiert auf dem Code-Stand der Dateien in `scripts/coop/`, den
Koop-Pfaden in `scripts/characters/character_controller.gd`, `scripts/rooms/wave_arena_main.gd`,
`scripts/enemies/enemy_base.gd`, `scripts/components/health_component.gd` sowie der Tests in
`tests/coop/`.

Sprache: Deutsch mit englischen Code-Bezeichnungen. Alle Dateiangaben relativ zum
`meat-machine-cycle/`-Godot-Projekt-Root.

---

## 1. Architektur-Überblick (WebRTC + Signaling Layer)

MMC-Koop ist ein **host-autoritatives** P2P-Modell auf Basis von Godots High-Level-Multiplayer
API. Es existieren zwei austauschbare Transport-Backends, die beide denselben
`MultiplayerPeer`-Kontrakt erfüllen — das Gameplay (RPC/Replikation) bleibt transport-agnostisch:

- **ENet / LAN** — `ENetMultiplayerPeer` (`host_game`, `join_game`). Klassische UDP-LAN-/IP-Verbindung.
- **Koop-Internet** — `WebRTCMultiplayerPeer` + Supabase-Signaling (`host_game_internet`,
  `join_game_internet`). Stern-Topologie: Host = Peer 1, alle Clients verbinden sich P2P zum Host.

Die drei Dateien in `scripts/coop/`:

| Datei | Rolle | Zeilen |
|---|---|---|
| `coop_manager.gd` | Autoload `CoopManager`. Session-Lifecycle, Lobby, Roster, Run-State-Cache, Down-State, RPCs. | ~600 |
| `signaling_client.gd` | `class_name SignalingClient`. REST-Polling gegen Supabase `signals`-Tabelle (nur Handshake). | ~120 |
| `webrtc_transport.gd` | `class_name WebRTCTransport`. Baut `WebRTCMultiplayerPeer`, verdrahtet Offer/Answer/ICE. | ~100 |

**Authority-Modell.** *Alle* Player- und Gegner-Nodes gehören host-autoritativ (Peer 1,
`set_multiplayer_authority(1)`). Der Host simuliert AI, Bewegung, Schaden, Tod für jeden Spieler;
Clients rendern nur die host→client replizierten `MultiplayerSynchronizer`-Properties und senden
ihren Bewegungs-Input per `unreliable_ordered`-RPC an den Host. Diese Wahl fiel bewusst, weil
client-authoritative `MultiplayerSynchronizer` über `change_scene` empirisch nicht zuverlässig
replizieren (Kommentar in `character_controller.gd:84-90`).

**Singleplayer-Schutz.** Ohne aktive Session sind `is_coop()==false` und
`should_simulate()==true`, `player_count()==1`, `hp_scale_factor()==1.0` — jeder Aufrufer verhält
sich exakt wie im SP. Alle Koop-Pfade sind durch `if CoopManager.is_coop():`-Gates geschützt.

```
┌──────────────────────────────────────────────────────────────────┐
│ CoopManager (Autoload, PROCESS_MODE_ALWAYS)                      │
│  Session / Lobby / Roster / Down-State / Run-State-Cache          │
│  ├─ SignalingClient   (Supabase REST, nur Internet-Modus)         │
│  └─ WebRTCTransport   (WebRTCMultiplayerPeer, nur Internet-Modus)  │
└──────┬───────────────────────────────────┬──────────────────────┘
       │ ENetMultiplayerPeer (LAN)          │ WebRTCMultiplayerPeer
       ▼                                   ▼
   Godot High-Level-Multiplayer (RPC / MultiplayerSynchronizer)
       │
       ├─ WaveArenaMain (Base)        — _spawn_enemy_coop, _coop_spawn_boss,
       │                                _coop_spawn_split_boss, _coop_spawn_projectile,
       │                                _coop_spawn_effect[_class], _coop_boss_vfx, Lobby-Gate
       ├─ CharacterController        — Input-RPC, per-Spieler XP/UpgradeManager (attributed),
       │                                HP-Sync, Spectator-Kamera, Carry-Snapshot/Restore
       ├─ EnemyBase                  — Authority=1, _rpc_sync_hp / _rpc_die / _rpc_set_scale
       ├─ HealthComponent            — Client-Take-Damage-Gate (host-only)
       └─ RunManager                 — per-Instanz (nicht repliziert) → via CoopManager._run_state
```

---

## 2. CoopManager — Zustände, Signale, API

`CoopManager` (`scripts/coop/coop_manager.gd`) ist ein **Autoload** (`project.godot:49`,
`CoopManager="*res://scripts/coop/coop_manager.gd"`). `extends Node`, bewusst schlank gehalten.

### 2.1 Konstanten

- `DEFAULT_PORT = 9080`, `MAX_PLAYERS = 4`
- `PROTOCOL_VERSION = "mmc-coop-1"` — Mismatch → Peer wird abgewiesen (kein Desync).
- `PER_PLAYER_HP_BONUS = 1.0` — +100 % Gegner-HP je zusätzlichem Spieler
  (`compute_hp_scale_factor(n) = 1.0 + (n-1) * 1.0`).
- `ARENA_READY_TIMEOUT_S = 20.0` — Host-Fallback: ein nie ackender Peer wird nach 20 s als
  arena-ready behandelt (verhindert ewiges Stallen bei Lade-Crash/verlorenem RPC).
- `internet_connect_timeout_s = 25.0` (var, in Tests überschreibbar) — Client-Join-Watchdog.
- `INTERNET_ICE_GRACE_S = 5.0` — Grace-Period nach Connect, bevor das Signaling-Polling
  gestoppt wird (fängt trailing ICE-Candidates ab).
- `ROOM_CODE_ALPHABET = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"` (kein 0/O/1/I/L),
  `ROOM_CODE_LEN = 6` — gut tippbarer Lobby-Code (`generate_room_code()`).

### 2.2 Signale

| Signal | Bedeutung |
|---|---|
| `peer_joined(peer_id)` | Neuer Peer verbunden (Host). |
| `peer_left(peer_id)` | Peer getrennt (Host/Client). |
| `lobby_changed()` | Peer-Liste / Ready / Charakter hat sich geändert. |
| `session_started()` | Host hat `host_start_session` aufgerufen (vor Szenen-Load). |
| `session_ended(reason)` | Host weg / Session beendet (`_on_server_disconnected`). |
| `connection_succeeded()` | Client erfolgreich verbunden. |
| `connection_failed(reason)` | Verbindungsversuch fehlgeschlagen (inkl. Internet-Timeout). |
| `all_players_down()` | Host: alle Roster-Spieler down → Arena löst Run-Ende aus. |
| `player_down_changed(peer_id, is_down)` | Down-Status eines Peers geändert (für Spectator/HUD). |

### 2.3 Zustandsvariablen

- `_active: bool`, `_is_host: bool` — Session-Flags.
- `_peers: Dictionary` — `peer_id → {name, ready, character_id}`. **Nur Host-seitig befüllt**
  (außer `_rpc_sync_peer_list` spiegelt die ganze Liste an Clients).
- `local_player_name`, `local_character_id` — lokal gewählte Lobby-Daten (Default `"Spieler"` /
  `"klaus"`).
- `_roster: Array[int]` — geordnete Peer-Liste (Spawn-Slots). Vom Host gebaut, reliable an alle
  gebroadcastet, liegt auf allen Peers vor dem Szenen-`_ready` vor.
- `_run_state: Dictionary` — gecachter Host-Run-State (RunManager ist per-Instanz, nicht
  repliziert). Clients lesen hieraus statt aus dem lokalen RunManager.
- `_arena_ready_peers: Dictionary` (`peer_id → true`), `_arena_ready_deadline_ms: int` —
  Arena-Ready-Gate (M4-D-Review FIX 2).
- `_player_carry: Dictionary` — per-Peer-Carry-Over-State über den Biom-Wechsel (Host-seitig):
  `{hp_fraction, weapon_ids, xp_level, xp_current, upgrade_ids}`. Überlebt `host_start_session`
  bewusst (neues Biom restauriert daraus).
- `_peer_meta: Dictionary` — per-Peer-Meta-Boni-Snapshot (M5). Client sendet beim Connect;
  Host wendet ihn auf den jeweiligen Spieler an.
- `_acquired_mods: PackedStringArray` — Acquired-Mod-IDs des lokalen Peers (HUD-Anzeige in
  Biom 2+). Host sendet sie jedem Peer vor dem Szenen-Load.
- `_down_peers: Dictionary` (`peer_id → true`) — Down-State pro Peer (Phase 3.2).
- `_signaling: SignalingClient`, `_webrtc: WebRTCTransport`, `_net_room: String`,
  `_awaiting_internet_connect: bool` — nur im Internet-Modus belegt.

### 2.4 Öffentliche API (Auswahl)

| Methode | Beschreibung |
|---|---|
| `is_coop() -> bool` | Aktive Session? |
| `is_host() -> bool` | Aktive Session und Host? |
| `should_simulate() -> bool` | `true` im SP oder wenn Host. Gate für autoritative Simulation. |
| `player_count() -> int` | 1 im SP, sonst `_roster.size()` (Fallback `_peers.size()`). |
| `hp_scale_factor() -> float` | `compute_hp_scale_factor(player_count())`. |
| `run_state_value(key, default)` / `has_run_state()` | Lesezugriff auf gecachten Host-Run-State. |
| `local_peer_id() -> int` | `1` im SP, sonst `multiplayer.get_unique_id()`. |
| `get_roster()` / `roster_index(peer_id)` / `build_roster(peer_ids)` (static) | Deterministische Spawn-Slot-Logik. |
| `get_peer_character(peer_id)` | Lobby-Charakter-ID eines Peers. |
| `get_peer_meta(peer_id)` | Meta-Boni-Snapshot eines Peers (Host). |
| `get_acquired_mods()` | Acquired-Mod-IDs des lokalen Peers (HUD). |
| `notify_arena_ready()` | Jeder Peer in `WaveArenaMain._ready()`. Host: sich selbst eintragen; Client: RPC an Host. |
| `all_peers_arena_ready() -> bool` | Host-Gate (mit Timeout-Fallback). |
| `notify_player_down(peer_id)` / `is_peer_down(peer_id)` / `are_all_players_down()` / `living_peers()` | Down-State (Phase 3.2). |
| `store_player_carry(peer_id, data)` / `get_player_carry(peer_id)` / `clear_player_carry()` | Carry-Over-State. |
| `set_local_character(id)` / `set_local_ready(ready)` | Lobby-Aktionen. |
| `host_game(port)` / `join_game(ip, port)` | LAN/ENet. |
| `host_game_internet(room_code)` / `join_game_internet(room_code)` | WebRTC + Supabase. |
| `host_start_session(scene_path)` | Host-gesteuerter Szenenwechsel (siehe §5). |
| `host_broadcast_run_state()` | Host re-broadcastet aktuellen RunManager-State. |
| `leave()` | Sauberes Trennen + SP-Zustand. |

### 2.5 Statische Pure-Funktionen (headless testbar)

- `compute_hp_scale_factor(count) -> float`
- `is_version_compatible(remote_version) -> bool`
- `generate_room_code() -> String`
- `build_roster(peer_ids) -> Array[int]` (sortiert, int-konvertiert → Host immer Slot 0).

---

## 3. Verbindungsaufbau (Signaling, ICE, WebRTC)

### 3.1 LAN / ENet

Klassischer Pfad über `ENetMultiplayerPeer.create_server` / `create_client` (`host_game`,
`join_game`). Nach `create_*` folgt `_begin_host(peer)` bzw. `_begin_client(peer)`, die
`multiplayer.multiplayer_peer` setzen und `_active`/`_is_host` initialisieren. Die
Godot-Signale (`peer_connected`, `peer_disconnected`, `connected_to_server`,
`connection_failed`, `server_disconnected`) werden in `_ready()` verbunden.

### 3.2 Koop-Internet: WebRTC + Supabase-Signaling

**Zwei Schichten:**

1. **Signaling (`SignalingClient`)** — tauscht Offer/Answer/ICE zwischen Peers via der
   Supabase-`signals`-Tabelle aus. **NUR Handshake, KEIN Game-Traffic.** Latenz-unkritisch
   (One-Shot-Connect), daher **REST-Polling** statt Realtime-WebSocket (Kommentar:
   „ponytail: REST-Poll statt Phoenix-Realtime — Upgrade nur falls Handshake je zu langsam").
   - Config (URL + anon-Key) aus gitignored `res://coop_net_config.cfg` via `load_config()`.
     Leeres Dict = nicht konfiguriert → `connection_failed`.
   - `post_signal(room, from_id, to_id, kind, payload)` — schreibt eine Zeile
     (`hello`/`offer`/`answer`/`ice`). Einweg-`HTTPRequest` pro Post.
   - `start_polling(room, my_id, interval=0.5)` — pollt `signals?room=eq.<r>&to_id=eq.<id>
     &id=gt.<last>&order=id.asc`. `_last_id` ist der Poll-Cursor. Pro neuer Zeile:
     `signal_received.emit(from_id, kind, payload)`.
   - `clear_room(room)` — löscht alle Signaling-Zeilen nach erfolgreichem Connect.
   - `stop_polling()` — stoppt den Timer (wird von CoopManager nach Grace-Period gerufen).

2. **WebRTC-Transport (`WebRTCTransport`)** — baut die P2P-Verbindung, verdrahtet den
   Offer/Answer/ICE-Handshake über den `SignalingClient`, liefert einen
   `WebRTCMultiplayerPeer` zurück, den `CoopManager` als `multiplayer.multiplayer_peer` setzt.
   - `ICE_CONFIG = {"iceServers": [{"urls": ["stun:stun.l.google.com:19302"]}]}` — Google-STUN,
     gratis. TURN-Relay später per zusätzlichem `iceServers`-Eintrag nachrüstbar („KEIN Code-Umbau,
     nur Config — Steam-Release-Härte").
   - `host(sig, room)` — `create_server()`, `_my_id=1`, startet Polling.
   - `join(sig, room)` — `create_client(_my_id)` mit zufälliger `_my_id` aus
     `randi_range(2, 2147483646)` („ponytail: zufällig — Kollision erst relevant bei vielen
     gleichzeitigen Joins"). Client ist **Offerer** (Anti-Glare-Konvention), legt Verbindung zum
     Host (Peer 1) an und erzeugt das Offer.
   - `_make_conn(remote_id)` — `WebRTCPeerConnection.new()`, `initialize(ICE_CONFIG)`,
     verbindet `session_description_created → _on_session`, `ice_candidate_created → _on_ice`,
     `_mp.add_peer(conn, remote_id)`.
   - `_on_session(type, sdp, remote_id)` — `set_local_description` + `post_signal(kind=type,
     {sdp})`.
   - `_on_ice(media, index, sdp_name, remote_id)` — `post_signal(kind="ice", {media, index,
     name})`.
   - `_on_signal(from_id, kind, payload)` — Match: `offer` (Host: Answerer-Verbindung anlegen,
     `set_remote_description("offer")` erzeugt automatisch die Answer), `answer`
     (`set_remote_description("answer")`), `ice` (`add_ice_candidate`).
   - Reihenfolge-Garantie: Polling sortiert nach `id.asc`; der Offerer postet sein Offer strikt
     vor seinen ICE-Zeilen (ICE-Gathering startet erst nach `set_local_description`). Poll-Cursor
     läuft erst nach dem Offer weiter → beim ICE-Eintreffen ist die `conn` schon angelegt +
     remote-description gesetzt. `add_ice_candidate` vor remote-desc puffert libdatachannel ohnehin.

**Watchdog.** `join_game_internet` setzt `_awaiting_internet_connect=true` und scharft
`_arm_internet_connect_timeout()` (Timer `internet_connect_timeout_s`). Bei Timeout:
`leave()` + `connection_failed("Internet-Verbindung fehlgeschlagen (Timeout — Code falsch, Host
offline oder NAT blockiert)")`. Entschärft wird er in `_on_connected_to_server`.

**Grace-Period.** Nach erfolgreichem Connect stoppt der Client das Signaling-Polling nicht
sofort, sondern nach `INTERNET_ICE_GRACE_S = 5.0` (`_stop_signaling_after_grace`) — fängt
trailing ICE-Candidates auf langsamen Netzen ab. Beim `host_start_session` (Run-Start) stoppt
der Host das Polling zusätzlich und räumt die Handshake-Zeilen via `clear_room(_net_room)`
auf (spart Supabase-Requests; niemand joint mehr mitten im Run).

---

## 4. Lobby-System (Charakterwahl, Ready-Check)

Die Lobby wird in `scripts/ui/coop_lobby_controller.gd` umgesetzt. Host wählt
`host_game[_internet]`, Clients `join_game[_internet]`. Danach:

### 4.1 Per-Peer-Charakter (Phase 3.3)

- `set_local_character(character_id)` — Host: trägt sich selbst ein + broadcastet; Client: sendet
  `_rpc_register_peer(name, character_id)` an Host.
- `_rpc_register_peer(peer_name, character_id)` (`any_peer`, reliable) — Host empfängt
  Namen+Charakter eines Clients, legt `_peers[sender]` an oder aktualisiert es, ruft
  `_broadcast_peer_list()`.
- `_broadcast_peer_list()` — Host: `rpc("_rpc_sync_peer_list", _peers)` + lokal `lobby_changed`.
- `_rpc_sync_peer_list(peers)` (`authority`, reliable) — Clients ersetzen ihr `_peers` komplett.
- `get_peer_character(peer_id)` — liefert die Charakter-ID eines Peers (Default `""`). Verwendet
  in `WaveArenaMain._coop_character_for(peer_id)` → instanziiert die zur Charakter-ID passende
  Szene (`ArenaBootstrap.ALL_CHARACTER_DATA`).

### 4.2 Ready-Check

- `set_local_ready(ready)` — nur Client; Host gilt immer als ready.
- `_rpc_set_peer_ready(ready)` (`any_peer`, reliable) — Host setzt `_peers[sender].ready` +
  broadcastet.
- `all_peers_ready() -> bool` — Start-Gate der Lobby (`coop_lobby_controller.gd:157`:
  `_start_btn.disabled = host and not CoopManager.all_peers_ready()`). Leeres `_peers` → false.

### 4.3 Meta-Boni-Snapshot (M5)

Beim Connect (`_on_connected_to_server`) sendet der Client zusätzlich seinen Meta-Boni-Snapshot
per `_rpc_set_peer_meta(snap)` (`any_peer`, reliable). Host cacht ihn in `_peer_meta[sender]`.
`_setup_koop_players` wendet ihn host-seitig auf den jeweiligen Spieler an
(`MetaProgression.apply_meta_bonuses(player, snap)`), so dass jeder Spieler seine eigenen
Meta-Fortschritte trägt — nicht die Host-Meta.

### 4.4 Start

Der Host ruft `CoopManager.host_start_session(first_arena_scene)` auf, sobald `all_peers_ready()`
wahr ist (siehe §5).

---

## 5. In-Game-Replikation (HP, Positionen, Upgrades, Szenen-Transitions, Spawn-Flags)

### 5.1 Host-gesteuerter Szenenwechsel (`host_start_session`)

`host_start_session(scene_path)` (nur Host) ist der zentrale Einstiegspunkt für jeden
Biom-Wechsel / Szenen-Load im Koop. Reihenfolge (kommentiert im Code):

1. **Internet-Cleanup**: Lobby geschlossen → `_signaling.stop_polling()` und (wenn `_net_room`)
   `_signaling.clear_room(_net_room)`.
2. **Arena-Ready-Gate zurücksetzen** (`_arena_ready_peers.clear()`) — vor dem Roster-Build,
   damit Roster-Build und Gate-Reset atomar aus Host-Sicht passieren.
3. **Ready-Gate-Deadline setzen**: `_arena_ready_deadline_ms = Time.get_ticks_msec() +
   ARENA_READY_TIMEOUT_S*1000` (jedes Biom neu).
4. **Down-State pro Arena zurücksetzen** (`_down_peers.clear()`) — beim nächsten Biom reviven
   alle Spieler.
5. **Roster bauen + broadcasten**: `_roster = build_roster(_peers.keys())`, `rpc("_rpc_set_roster",
   _roster)` (authority, call_local, reliable).
6. **Peer-Liste spiegeln**: `_broadcast_peer_list()` — damit `apply_character_data` in
   `_setup_koop_players` die richtige Wahl vorliegen hat.
7. **Run-State broadcasten**: `rpc("_rpc_sync_run_state", _build_run_state())` (vor Szenen-Load,
   damit Clients im Arena-`_ready` korrekte `enemy_hp_multiplier` etc. haben).
8. **Per-Peer Carry-Acquired-Mod-IDs schicken** (M5-Politur): für jeden Roster-Peer via
   `rpc_id(pid, "_rpc_set_acquired_mods", ids)` (eigener Peer direkt zugewiesen). Reliable + vor
   `_rpc_load_scene` → liegt vor dem HUD-`_ready` vor.
9. `emit_signal("session_started")`.
10. `rpc("_rpc_load_scene", scene_path)` (authority, call_local, reliable) — alle Peers (inkl.
    Host) laden dieselbe Szene via `get_tree().change_scene_to_file`.

`_rpc_set_roster`, `_rpc_sync_run_state`, `_rpc_load_scene` sind `call_local` → Host führt sie
selbst aus. Da `CoopManager` Autoload ist, überlebt er den Szenenwechsel; die Werte liegen vor
dem Arena-`_ready` vor.

**Run-State-Cache.** `_build_run_state()` snapshottet: `run_id`, `arena_index`,
`enemy_hp_multiplier`, `enemy_damage_multiplier`, `biome_xp_multiplier`, `biome_damage_bonus`,
`enemy_time_scale_mult`, `selected_biome_scene`, `applied_upgrade_ids` (duplicate).
`_rpc_sync_run_state` cacht ihn auf allen Peers in `_run_state` und wendet rückwirkend
Zeit-Scaling auf gespiegelte Gegner an (`EnemyTimeScaler.apply_target`), falls `t > 1.0`.
`host_broadcast_run_state()` re-broadcastet nach z.B. `enemy_hp_multiplier`-Berechnung in der
Arena.

### 5.2 Spawn-Flags / Spawn-Gates

Mehrere Gates steuern, wer wann simuliert/spawnt:

- **`should_simulate()`** — zentrales Autoritäts-Gate. SP/Host → `true`; Client → `false`.
  Wave-/Boss-Spawner und AI laufen nur, wenn `should_simulate()` wahr ist.
- **`_coop_sim` in `WaveArenaMain._process`** (`wave_arena_main.gd:366` / `arena_main.gd`):
  `not is_coop() or (is_host() and all_peers_arena_ready())` — Wellen/Bosse spawnen erst, wenn
  alle Peers ihre Arena geladen haben (Host-Gate). Clients erhalten die Spawn-Timings via
  `_coop_boss_next_t`-Sync (`_rpc_sync_boss_countdown`, `unreliable_ordered`).
- **Arena-Ready-Gate** (`notify_arena_ready` / `all_peers_arena_ready`): Jeder Peer (inkl. Host)
  ruft `notify_arena_ready()` in `WaveArenaMain._ready()` auf. Client: RPC `_rpc_arena_ready`
  (any_peer, reliable) an Host; Host: trägt sich selbst ein. `all_peers_arena_ready()` prüft, ob
  alle Roster-Peers + Host eingetragen sind. **Timeout-Fallback (M5-Politur)**: Nach
  `ARENA_READY_TIMEOUT_S` behandelt der Host fehlende Peers als ready (einmalig, Deadline → 0),
  damit ein nie-ackender Peer (Lade-Crash / verlorenes RPC) den Run nicht ewig blockiert.
- **Loot-Gate** (`enemy_base._on_died`): Loot (Scrap/XP-Gems/Meatcoins/HealthPickup) nur einmal
  vom Host (`if not is_coop() or is_host()`). VFX/Sound bleiben lokal.

### 5.3 Player-Spawn / Multi-Arena-Carry (`_setup_koop_players`)

`WaveArenaMain._setup_koop_players()` (Phase 3.3 / M4-D.2):

- Entfernt den festen `$Room/Player` (nur SP-Platzhalter).
- Baut je Roster-Eintrag einen `Player_<peer_id>`-Node mit deterministischem Namen (gleiche Pfade
  auf allen Peers → `MultiplayerSynchronizer` matcht).
- Instanziiert die per-Peer gewählte Charakter-Szene (`_coop_character_for(peer_id)`, Fallback
  `_PLAYER_SCENE`/Klaus), initialisiert Stats via `stats.init_from_character_data` und spawnt
  Passives (Host-only via `should_simulate`-Gate in `_spawn_passive`).
- Per-Spieler-Meta-Boni (M5, Host): eigener Spieler via lokale Meta, Client-Spieler via
  `CoopManager.get_peer_meta(peer_id)`-Snapshot (leer → keine Meta, nicht die Host-Meta).
- MagnetArea analog `coop_playground._spawn_player`.
- `self.player` = lokaler Spieler (für Kamera/Arena-Logik). Fallback auf ersten Roster-Spieler,
  falls der lokale Peer nicht im Roster ist (Null-Deref-Schutz).
- **Carry-Over-Restore**: Host stellt via `p.call_deferred("coop_carry_restore", carry)` den
  pro-Peer-State aus dem vorherigen Biom wieder her (HP-Fraktion / Waffen-IDs / XP / Upgrade-IDs).

Vor dem Biom-Wechsel snapshottet `_snapshot_coop_players()` (Host) jeden Roster-Spieler via
`p.coop_carry_snapshot()` und legt ihn in `CoopManager._player_carry` ab.
`_coop_advance_to_next_biome()` ruft `_snapshot_coop_players()` → `RunManager.advance_arena()`
→ `CoopManager.host_start_session(next_scene)`. Sieg in nicht-finalem Biom → direkt das nächste
Biom (statt Victory-Screen), host-getrieben mit per-Peer-Carry-Over.

### 5.4 HP-Replikation

- **Gegner** (`enemy_base.gd`): Host `health_changed` → `rpc("_rpc_sync_hp", new, max)`
  (authority, reliable). Client `_rpc_sync_hp` setzt `max_hp` + `current_hp` direkt (kein
  `take_damage` → kein Re-Entry/Rebroadcast). Host-only `take_damage`-Gate in
  `health_component.take_damage` (`if is_coop() and not is_host(): return 0.0`). Tod: Host
  `rpc("_rpc_die")` vor `queue_free` (kein `MultiplayerSpawner` → Host-`queue_free` entfernt die
  Client-Kopie nicht automatisch).
- **Spieler** (M5): `CharacterController._on_player_health_changed` → Host `rpc("_rpc_sync_player_hp",
  new, max)`. Client `_rpc_sync_player_hp` setzt `health_component` + `stats` direkt und emittiert
  `_emit_player_stats` (nur für den lokalen Spieler → HUD).

### 5.5 Positionen / Input-Replikation

- **Player**: Host simuliert alle Bodies; `MultiplayerSynchronizer` repliziert host→client
  (robuste Richtung). Clients senden ihren Input per `_rpc_set_input(mv)` (`any_peer`,
  `unreliable_ordered`) an Host. `get_movement_input()` liefert auf dem Host-eigenen Player
  (peer 1) lokalen Input, sonst den per RPC empfangenen `_net_input`. NaN-Trap
  (`_last_finite_position`) läuft immer.
- **Gegner**: `_make_enemy_sync()` erzeugt programmatisch einen `MultiplayerSynchronizer` mit
  `SceneReplicationConfig` für `.:position` und `.:velocity` (spawn=false). Wird VOR `add_child`
  angehängt, damit `enemy_base._enter_tree` Authority=1 recursive setzt und den Synchronizer
  erfasst. Deterministischer Pfad `Room/Enemy_<seq>` auf allen Peers → M2/M3-Sync greift
  unverändert.

### 5.6 Upgrades (pro Spieler) — siehe §6.

### 5.7 Projektile, Effekte, VFX (M5-Politur)

Rein visuelle Replikationen, alle **visual-only** (Kollision genullt, Schaden bleibt
host-autoritativ über Spieler-HP-Sync):

- `_coop_spawn_projectile` / `_rpc_spawn_projectile` (`unreliable` — verlorenes Projektil ist
  rein kosmetisch). Es existiert kein in-flight-Homing (jedes Projektil fliegt strikt geradeaus);
  Sekundär-Effekte sind kollisionsgetriggert und werden auf dem Client durch genullte Kollision
  unterdrückt → keine Doppel-Zonen/Doppel-Splits.
- `_coop_spawn_effect` / `_rpc_spawn_effect` (reliable — Hazards langlebig + selten, ein
  verlorener = unsichtbare Schadenszone).
- `_coop_spawn_effect_class` / `_rpc_spawn_effect_class` — für `.new()`-gebaute Hazards ohne
  eigene `.tscn` (`CoolingFluidZone`, `BossHazardVisual`).
- `_coop_boss_vfx` / `_rpc_boss_vfx` — node-adressierte Boss-VFX (Enrage-Tint, Reboot-Blitz) über
  deterministischen Node-Namen; Ziel-Node führt `apply_coop_vfx(vfx_id, params)` aus
  (`has_method`-geschützt).
- `_coop_spawn_enemy_scene` / `_rpc_spawn_enemy_scene` — generischer Boss-Minion-Spawn für
  beliebige Szenen (Kühlausfall/Patch-Tuesday), damit Clients sie sehen statt Phantom-Schaden zu
  kassieren.

---

## 6. Per-Spieler-UpgradeManager (attributed)

Im Koop trägt **jeder Spieler host-seitig seinen eigenen** `UpgradeManager` und `XPManager`
(attributed), gebunden an die eigenen `CharacterStats` — gewählte Upgrades wirken auf den
richtigen Spieler. Im SP werden sie nie erstellt (SP nutzt den globalen UM/XPM).

### 6.1 XPManager (M4-A)

`scripts/pickups/xp_manager.gd` (`class_name XPManager`) hat einen `_attributed: bool`-Modus
(`setup_attributed()`): im attributed-Modus emittiert er **per-Instanz**-Signale (`leveled_up`,
`xp_changed_local`) statt der globalen `EventBus`-Signale. XP kommt per `add_xp()` direkt
(Gem-Attribution, M4-A.2: `xp_gem.gd:284` → `player.gain_xp(_xp_value)`).

In `CharacterController`:
- `_ensure_coop_xp()` — erstellt `_coop_xp = XPManager.new()` (Name `CoopXPManager`),
  `setup_attributed()`, als Child. Connect von `leveled_up` **SYNCHRON** hier (Fix 1 —
  Level-Up-Race: sonst gingen Level-Ups im selben Frame nach `_ensure_coop_xp` verloren).
- `gain_xp(value)` — spiegelt vor jedem `add_xp` den `stats.xp_multiplier` (Fix 2 —
  XP-Booster-No-op: der attributed XPManager hängt nicht an `xp_multiplier_changed`).
- `_ensure_coop_xp` wird in `_coop_setup()` (aus `_ready`) gerufen.

### 6.2 UpgradeManager (M4-C)

In `CharacterController`:
- `_ensure_coop_upgrades()` (nur Host, lazy/idempotent) — erstellt `_coop_upgrades =
  UpgradeManager.new()` (Name `CoopUpgradeManager`), `setup_attributed()`, als Child,
  `_coop_upgrades.setup(stats, self, null)`. Wird deferred aus `_coop_setup` aufgerufen
  (`call_deferred("_coop_setup_upgrades")`), damit `stats` sicher gesetzt ist, und eager via
  `_on_coop_leveled_up` (Fix 1).
- `get_coop_upgrade_manager()` — Lesezugriff für Tests/HUD.

### 6.3 Upgrade-Angebote / Picks (M4-C.2, mit Fixes)

- `_on_coop_leveled_up(_level)` — Host-seitig (XPManager-Level-Up): `_ensure_coop_upgrades()`
  (lazy), inkrementiert `_coop_pending_levels`, startet bei freier Queue
  `_send_next_coop_offer()`.
- **Fix 4 — Offer-Queue**: bei Mehrfach-Level-Up würden ohne Queue N Angebote sofort feuern und
  N-1 Wahlen verloren gehen. Stattdessen: immer nur EIN Angebot offen, das nächste erst nach
  erfolgreichem Pick.
- `_send_next_coop_offer()` — generiert `choices` via `_coop_upgrades.generate_choices()`. Bei
  Host-eigenem Player: direkter `_rpc_offer_upgrade(ids)`-Aufruf; sonst `rpc_id(_coop_peer_id,
  "_rpc_offer_upgrade", ids)`. Leerer Pool → Level „auflösen", weiter.
- `_rpc_offer_upgrade(upgrade_ids)` (authority, reliable) → `coop_upgrade_offered.emit(ids)`
  (Overlay/UI/Test).
- `coop_pick_upgrade(upgrade_id)` — Overlay/Test: Host-eigener Player → direkt
  `_rpc_pick_upgrade`; sonst `rpc_id(1, "_rpc_pick_upgrade", id)`.
- `_rpc_pick_upgrade(upgrade_id)` (any_peer, reliable, Host): **Validierung** — der RPC-Sender
  muss der besitzende Peer sein (`sender != 0 and sender != _coop_peer_id → return`), fremde Peers
  können nicht für diesen Spieler wählen. `_coop_upgrades.apply_chosen(ud)`. Danach
  `_coop_offer_active = false` + `_send_next_coop_offer()` (Fix 4).

### 6.4 Carry-Snapshot/Restore (Phase 3.1)

- `coop_carry_snapshot() -> Dictionary` — `{hp_fraction, weapon_ids (Array[str]),
  xp_level, xp_current, upgrade_ids (Array[str])}`.
- `coop_carry_restore(data)` — Reihenfolge: Upgrades (beeinflussen max_hp) → HP-Fraktion → Waffen
  → XP. Deferred aus `_setup_koop_players` gerufen, damit der frische Player seine `_ready`-Kette
  (Stats/HC/WM) abschließt.

---

## 7. Down-State / Spectator / Disconnect-Behandlung

### 7.1 Down-State (Phase 3.2)

Der erste Tod beendet **nicht** mehr den Run. Stattdessen wird der Peer host-autoritativ als
„down" gemeldet; der Run endet erst, wenn **alle** Roster-Spieler down sind.

- `CharacterController._on_died()` — `Dead`-State (SWARM-BUG-56: sonst steuerbar im 1.5s-Fenster),
  dann im Koop `CoopManager.notify_player_down(_coop_peer_id)` (Host) und `return` (kein
  globaler `player_died`). Im SP unverändert.
- `CoopManager.notify_player_down(peer_id)` (Host): trägt `_down_peers[peer_id] = true` ein,
  emittiert `player_down_changed(peer_id, true)`, `rpc("_rpc_set_player_down", peer_id)`. Wenn
  `are_all_players_down()`: `all_players_down`-Signal.
- `_rpc_set_player_down(peer_id)` (authority, reliable) — Clients setzen den Down-State lokal +
  `player_down_changed`.
- `are_all_players_down()` — leerer Roster/keine Session → false; sonst prüft alle Roster-Peers.
- `living_peers() -> Array[int]` — nicht-down Roster-Peers (für Spectator-Kamera-Ziel).
- `WaveArenaMain._on_player_died` — an `CoopManager.all_players_down` gebunden (nur Host
  entscheidet den Tod-Übergang; Client ignoriert lokalen `player_died`).
- Pro Arena reset (`_down_peers.clear()` in `host_start_session`) → Spieler reviven beim
  nächsten Biom.

### 7.2 Spectator-Kamera

`WaveArenaMain._update_spectator_camera()` (jeden Frame, `_process`): ist der lokale Spieler
down, folgt die aktive Kamera (`get_camera_2d()`) einem lebenden Teamkollegen
(`CoopManager.living_peers()[0]` → `Player_<id>`, `cam.global_position = target.global_position`).
Im SP / solange der lokale Spieler lebt: No-op.

### 7.3 Disconnect-Behandlung (M5)

`_on_peer_disconnected(id)` (Host, mitten im Spiel):
- Entfernt den Peer aus `_peers`.
- Markiert ihn als `arena-ready` (blockiert das Spawn-Gate nicht mehr) **und** als `down`
  (`notify_player_down(id)`) → der Run läuft mit den verbleibenden Spielern weiter, der
  Geister-Spieler ist inert (zählt nicht mehr als lebend für `are_all_players_down`/Spectator).
- `peer_left` + `lobby_changed`.

`_on_server_disconnected` (Client): Host weg → `leave()` + `session_ended("Host hat die Sitzung
beendet")`. **Keine Host-Migration im MVP.**

---

## 8. Split-Klon-Replikation (Boss-Split-Adds)

Boss-Mitose/Split-Klon-Replikation (Phase 3.4) für Bosse, die sich teilen oder Adds spawnen
(`reorg_committee_boss`, `board_member_construct_boss`, `cl_trojaner_huelle`,
`ft_umstrukturierung`, `ft_o_synapse_spinne`).

`WaveArenaMain._coop_spawn_split_boss(scene_path, pos, init_props) -> Node` (Host):

1. `_coop_enemy_seq += 1`, `seq` merken.
2. `_instantiate_split_boss(scene_path, pos, seq, init_props)` — instanziiert den Klon, setzt
   `init_props` **VOR `add_child`** (der Boss liest sie im `_ready`), Name `Enemy_<seq>`,
   `_make_enemy_sync()` anhängen, an `$Room` hängen, Position setzen.
3. `rpc("_rpc_spawn_split_boss", scene_path, pos, seq, init_props)` (authority, reliable) —
   Clients bauen den Klon identisch (`_instantiate_split_boss`), aber **ohne**
   `register_extra_boss` (nur Host trackt Victory).
4. Host-seitige Victory-Registrierung: `if has_method("register_extra_boss"): call("register_extra_boss",
   clone)` (nur falls die Subklasse das hat — Outpost-Arena hat es nicht → Adds zählen nicht als
   Boss).

Die Aufrufer (Boss-Scripts) übergeben die **host-berechnete Position**, damit die Klon-Pos auf
allen Peers identisch ist. Klon-State (`init_props`, z.B. `clone_id`, `is_clone`, `split_health`)
wird host-seitig gesetzt und via RPC übertragen. Die HP/Tod-Replikation läuft über die normalen
`EnemyBase`-M3-RPCs (`_rpc_sync_hp`/`_rpc_die`), Scale-Sync über `_rpc_set_scale`
(M5-Politur: Mitose-Original-Schrumpf).

---

## 9. Bekannte Limitationen / TODOs aus Code-Kommentaren

Explizite `TODO`/`FIXME`-Marker sind rar; Limitationen sind in ausführlichen Kommentaren
versteckt:

- **Keine Host-Migration im MVP** (`coop_manager.gd:485`): Host weg → Session endet für Clients.
  `_on_server_disconnected` → `leave()` + `session_ended`.
- **Kein TURN-Relay** (`webrtc_transport.gd:15-16`): Nur Google-STUN. TURN-Relay „später per
  zusätzlichem `iceServers`-Eintrag nachrüstbar — KEIN Code-Umbau, nur Config (Steam-Release-Härte)".
  NAT-Blockaden (symmetrische NATs) werden derzeit nicht durchdrungen.
- **Peer-ID-Kollision** (`webrtc_transport.gd:42-43`): Client wählt `_my_id` zufällig aus
  `randi_range(2, 2147483646)`. „ponytail: zufällig — Kollision erst relevant bei vielen
  gleichzeitigen Joins; für 2-4 Freunde vernachlässigbar, sonst Host-vergebene IDs nachrüsten."
- **Client-IDs sind nicht host-vergeben** — dasselbe „ponytail": aktuell akzeptabel für 2-4 Freunde.
- **Signaling = REST-Poll** (`signaling_client.gd:6`): „ponytail: REST-Poll statt Phoenix-Realtime
  — Upgrade nur falls Handshake je zu langsam (tut er nicht)." Kein Realtime-WebSocket-Upgrade
  vorgesehen, solange der Handshake schnell bleibt.
- **Arena-Ready-Timeout-Fallback** (`coop_manager.gd:425-436`): ein nie-ackender Peer wird nach
  20 s vom Host als ready erzwungen. Kommentiert als bewusste M5-Politur gegen ewiges Stallen;
  `push_warning` beim Forced-Ready. Ein spät eintreffendes `_rpc_arena_ready` ist idempotent.
- **Tod-Übergang im Koop ist Host-only** (`wave_arena_main.gd:877-881`): „MVP-Vereinfachung: der
  erste Player-Died-Event den der Host sieht löst den Run-End aus." Volle „alle Spieler tot"-
  Logik (per-Spieler-Down-State, Spectator) ist als M5 markiert und implementiert
  (`all_players_down`), aber der Übergang zum Death-Screen bleibt Host-gegated.
- **Kurvende Projektile nicht unterstützt** (`wave_arena_main.gd`, Projektil-Kommentar): „Sollte je
  ein kurvendes Projektil dazukommen: Ziel-Node-Namen mitschicken + client-seitig homen." Aktuell
  wird davon ausgegangen, dass jedes Projektil strikt geradeaus fliegt.
- **Office-Arena (`scripts/arena_main.gd`)** überschreibt `_ready`/`_process` KOMPLETT (ruft kein
  `super`) — die besprochenen Koop-Helfer (`_spawn_enemy_coop`, `_coop_or_local_change_scene` …)
  werden „erst in der Koop-Phase verdrahtet" (Kommentar `arena_main.gd:8`); das bespoke
  Office-Gameplay bleibt davon unberührt. Die Office-Boss-Welle nutzt aber bereits
  `_coop_spawn_boss` (`arena_main.gd:611`).
- **Disconnect-Down-Markierung ist grob** (`coop_manager.gd:451-456`): ein disconnecteter Peer wird
  pauschal als `down` markiert, damit `are_all_players_down`/Spectator ihn nicht mehr als lebend
  zählen. Kein Reconnect, kein Wiedereintritt in laufenden Run.
- **Signaling-Config ist gitignored** (`coop_net_config.cfg`): ohne Config schlägt
  `host_game_internet`/`join_game_internet` mit `connection_failed` fehl. Kein Fallback.

---

## 10. Test-Abdeckung

Die Koop-Tests leben in `tests/coop/` und bestehen aus zwei Schichten:

### 10.1 Unit-Tests (headless, pure Logik)

`tests/coop/run_tests.gd` + `run_tests.tscn` — Test-Runner, bootet als Szene
(`godot --headless --path . res://tests/coop/run_tests.tscn`), Exit 0 = grün. Suites:

- **`test_coop_manager.gd`** — HP-Skalierungsformel (`compute_hp_scale_factor` für 1/2/3/4 Spieler
  und 0/negativ), Versions-Kompatibilität (`is_version_compatible`),
  **Singleplayer-Schutz-Invariante** (frischer Autoload: `is_coop()==false`,
  `should_simulate()==true`, `player_count()==1`, `hp_scale_factor()==1.0`), Roster-basierte
  `player_count()`/`hp_scale_factor()` (direktes Setzen von `_active`/`_roster` ohne
  Netz-Infrastruktur).
- **`test_coop_roster.gd`** — deterministische Roster-Logik (`build_roster` sortiert +
  int-konvertiert, Host immer Slot 0, leerer Input → leerer Roster, SP-Schutz: leerer Roster +
  `local_peer_id()==1`).

### 10.2 Integration-Smokes (Headless, zwei Godot-Prozesse)

`tests/coop/integration/` — 28 Smoke-Skripte (`run_*_smoke.sh`), die jeweils einen Host- und
einen Client-Harness (`.tscn`/`.gd`) starten, per `mktemp`-Logs auswerten und Exit-Codes prüfen.
Jeder Smoke nutzt einen eigenen Port (9089–9096) zur Konfliktfreiheit. Coverage-Matrix:

| Smoke | Verifiziert |
|---|---|
| `enet` | ENet-Verbindung + Host-Peer-Registrierung (`player_count==2`). |
| `webrtc` | WebRTC + Supabase-Signaling (realer Handshake). |
| `signaling` | Signaling-Roundtrip (Supabase `signals`-Tabelle). |
| `webrtc_timeout` | Internet-Connect-Watchdog (Timeout bei NAT/Code-Fehler). |
| `player_sync` | host→client Player-Position via Synchronizer. |
| `enemy_sync` | host→client Gegner-Position via Synchronizer. |
| `enemy_combat` | HP-Replikation (current_hp sinkt) + Tod-Replikation (Enemy_0 despawnt). |
| `player_hp` | Spieler-HP-Replikation host→client. |
| `arena_load` | Arena-Ready-Gate + Szenen-Load. |
| `arena_enemy` | Gegner-Spawn in echter Arena. |
| `arena_overlay` | Upgrade-Overlay im Koop. |
| `arena_transition` | Biom-Wechsel (Carry-Over). |
| `multiarena` | Multi-Arena-Carry über mehrere Biome. |
| `character_select` | Per-Peer-Charakterwahl (Host `dr_fleisch`, Client `null`), distinkte `scene_file_path`. |
| `downstate` | Down-State: Peer 1 down → Run läuft weiter; Peer 2 down → alle down → Death-Screen. |
| `disconnect` | Mid-Run-Disconnect: Geister-Spieler inert, Run läuft weiter. |
| `mitosis` | Reorg-Boss-Split: Client sieht den replizierten Klon (≥2 Reorg-Bosse). |
| `office_boss` / `fleshtek_boss` / `ceo_boss` | Boss-Pfade auf strukturell divergenten Biomen. |
| `effect` / `effect_class` | Boss-Hazard/Effekt-Replikation (visual-only). |
| `projectile` | Projektil-Replikation (visual-only, unreliable). |
| `passive_repl` | Passiven-Replikation (Gebäudemanagement-Trap, FloatingCombatText). |
| `runstate_sync` | Run-State-Cache-Sync (`enemy_hp_multiplier` etc.). |
| `progression_xp` / `progression_levelup` | Per-Spieler-XP + Level-Up → Upgrade-Angebot. |
| `meta` | Per-Peer-Meta-Boni-Snapshot. |

### 10.3 Bemerkungen zur Test-Strategie

- **Host-Client-Trennung**: Jeder Integration-Smoke startet zwei separate `godot --headless`
  Prozesse (Host- und Client-Harness), die sich über ENet/WebRTC verbinden. Die Harnesses prüfen
  asynchron über `_process`-Observer (`_obs`-Flag) mit individuellen Timeouts (meist 45–70 s).
- **Port-Isolation**: Jeder Smoke nutzt einen dedizierten Port (9089–9096), um parallele Ausführung
  zu erlauben.
- **Tötung bypass Revive/Gates**: Die Down-State-Smokes töten host-seitig via
  `HealthComponent.take_damage(max_hp*100)` (bypassed Revive/Gates), um deterministische
  Testbedingungen zu schaffen.
- **Direkter Zustandszugriff in Unit-Tests**: `test_coop_manager.gd` setzt `CoopManager._active`/
  `_roster` direkt (GDScript-„private"-Konvention, kommentiert als sauberster Weg ohne
  Netz-Infrastruktur).
- **Keine automatisierte CI-Ausführung der Integration-Smokes** erkennbar — sie sind als
  Shell-Skripte ausgeführt, aber nicht in einen Test-Runner integriert. Die Unit-Tests laufen
  über `run_tests.tscn`.

---

*Stand: basierend auf dem Code-Stand von `scripts/coop/` (3 Dateien, ~824 Zeilen) und den
verwandten Pfaden in `scripts/characters/`, `scripts/rooms/`, `scripts/enemies/`,
`scripts/components/`, `scripts/core/` sowie `tests/coop/`.*
