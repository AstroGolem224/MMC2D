## Minimale Koop-Spielwiese (M1, input-basierte Host-Authority): jeder Peer instanziiert
## deterministisch aus dem CoopManager-Roster Player_<peer_id> (gleiche Namen/Pfade auf
## allen Peers → die MultiplayerSynchronizer verbinden sich per Knotenpfad). Alle Player
## gehören dem Host (character_controller setzt Authority=1); der Host simuliert sie,
## Clients senden nur Input und rendern die host→client replizierten Positionen.
## RunManager-frei. Im SP wird ein einzelner lokaler Player gespawnt.
extends Node2D

const PLAYER_SCENE := preload("res://scenes/characters/player.tscn")
const ENEMY_SCENE := preload("res://scenes/enemies/01_office/cubicle_drone.tscn")
## M2: ein einzelner Gegner zum Verifizieren des Gegner-Syncs. Weit genug von den
## Spawn-Markern, damit eine sichtbare Verfolgungs-Bewegung entsteht (Idle bewegt
## den Gegner immer Richtung Player → garantierte > 30px-Bewegung im Smoke).
const ENEMY_SPAWN := Vector2(0, -220)

@onready var _players: Node2D = $Players
@onready var _spawns: Node2D = $SpawnPoints

func _ready() -> void:
	if not CoopManager.is_coop():
		_spawn_player("Player", _spawn_pos(0))
	else:
		var roster := CoopManager.get_roster()
		if roster.is_empty():
			# Fallback nur bei WIRKLICH leerem Roster. Snapshot bei Session-Start; spätere
			# Disconnects werden in M1 NICHT bereinigt (Roster-Rebroadcast ist M3).
			roster = [CoopManager.local_peer_id()]
		for i in roster.size():
			_spawn_player("Player_%d" % roster[i], _spawn_pos(i))
	# M2: Gegner deterministisch auf JEDEM Peer instanziieren (gleicher Name/Pfad
	# Players/Enemy_0). Im Koop host-authoritativ (enemy_base setzt Authority=1) → Host
	# simuliert, Client rendert. Im SP läuft die AI lokal (kein Synchronizer).
	_spawn_enemy("Enemy_0", ENEMY_SPAWN)

func _spawn_enemy(node_name: String, pos: Vector2) -> void:
	var e := ENEMY_SCENE.instantiate()
	e.name = node_name
	if CoopManager.is_coop():
		# Synchronizer PROGRAMMATISCH anhängen statt cubicle_drone.tscn zu modifizieren
		# (der ist ein aktiv gepflegter Biom-01-Gegner → keine Szenen-Kollision). Repliziert
		# position/velocity host→client; enemy_base._enter_tree set_multiplayer_authority(1)
		# erfasst den Synchronizer rekursiv. Auf jedem Peer identisch gebaut → Pfade matchen.
		e.add_child(_make_enemy_sync())
	_players.add_child(e)  # gleicher Container wie Player → deterministischer Pfad
	e.global_position = pos

## Baut einen MultiplayerSynchronizer, der position/velocity host→client repliziert
## (sync=true, spawn=false — der Gegner wird deterministisch lokal instanziiert).
func _make_enemy_sync() -> MultiplayerSynchronizer:
	var sync := MultiplayerSynchronizer.new()
	sync.name = "MultiplayerSynchronizer"
	var cfg := SceneReplicationConfig.new()
	for prop in [NodePath(".:position"), NodePath(".:velocity")]:
		cfg.add_property(prop)
		cfg.property_set_sync(prop, true)
		cfg.property_set_spawn(prop, false)
	sync.replication_config = cfg
	return sync

func _spawn_player(node_name: String, pos: Vector2) -> void:
	var p := PLAYER_SCENE.instantiate()
	p.name = node_name
	_players.add_child(p)
	p.global_position = pos
	## M4-A.3: Magnet-Area an jeden Spielwiesen-Spieler hängen (analog ArenaBootstrap.setup_magnet),
	## damit Spieler XP-Gems im Radius einsammeln können — ohne RunManager/ArenaBootstrap.
	## Gilt auch für den lokalen SP-Spielwiesen-Spieler (harmlos, reine Testumgebung). Das echte
	## SP-Spiel läuft NIE über coop_playground (nutzt die Arena-Szenen), also kein SP-Effekt.
	var magnet := MagnetArea.new()
	magnet.magnet_radius = 100.0
	p.add_child(magnet)

## Spawn-Position für Slot i (verteilt um den Ursprung; bis zu 4 Marker genutzt).
func _spawn_pos(i: int) -> Vector2:
	var count := _spawns.get_child_count()
	if count > 0:
		if i >= count:
			push_warning("[CoopPlayground] Spawn-Slot %d >= Marker-Anzahl %d → Spieler überlappen (wrap)" % [i, count])
		var marker := _spawns.get_child(i % count) as Node2D
		if marker:
			return marker.global_position
	return Vector2(i * 80, 0)
