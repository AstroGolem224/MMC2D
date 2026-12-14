# Server Trinity Spawn Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `server_biome_arena_main.gd` spawnt alle 3 Trinity-Bosse gleichzeitig statt dem veralteten Einzelboss.

**Architecture:** Einzige geänderte Datei ist die Arena-Klasse. Die 3 Boss-Scripts und .tscn-Dateien bleiben unberührt. Spawn in einem Dreieck (120°-Abstände, 280px Radius) um den Spieler; revive_shield-Mechanik per Property-Zuweisung post-spawn verdrahten.

**Tech Stack:** GDScript 4, Godot 4

---

### Task 1: Trinity-Spawn in `server_biome_arena_main.gd`

**Files:**
- Modify: `meat-machine-cycle/scripts/rooms/server_biome_arena_main.gd:19` (preload-Konstanten)
- Modify: `meat-machine-cycle/scripts/rooms/server_biome_arena_main.gd:116` (_process-Aufruf)
- Modify: `meat-machine-cycle/scripts/rooms/server_biome_arena_main.gd:119-134` (_spawn_mainframe_cluster → _spawn_trinity)

- [ ] **Step 1: `_MAINFRAME_SCENE` durch 3 Preloads ersetzen**

Zeile 19 ersetzen:
```gdscript
const _KUEHL_SCENE     := preload("res://scenes/enemies/02_server_room/server_kuehl_boss.tscn")
const _REDUNDANZ_SCENE := preload("res://scenes/enemies/02_server_room/server_redundanz_boss.tscn")
const _RELAIS_SCENE    := preload("res://scenes/enemies/02_server_room/server_relais_boss.tscn")
```

- [ ] **Step 2: `_process()` auf `_spawn_trinity()` umstellen**

Zeile 116, `_spawn_mainframe_cluster()` → `_spawn_trinity()`.

- [ ] **Step 3: `_spawn_mainframe_cluster()` umbenennen und alle 3 Bosse spawnen**

Komplette Funktion ersetzen:
```gdscript
func _spawn_trinity() -> void:
	_boss_spawned = true
	_bosses_alive = 3
	MusicManager.play_boss()

	var center: Vector2 = player.global_position if player else Vector2.ZERO
	const TRINITY_DIST := 280.0
	var scenes := [_KUEHL_SCENE, _REDUNDANZ_SCENE, _RELAIS_SCENE]
	var bosses: Array[Node] = []

	for i in 3:
		var angle := (TAU / 3.0) * float(i)
		var boss: Node = scenes[i].instantiate()
		room.add_child(boss)
		boss.global_position = center + Vector2(cos(angle), sin(angle)) * TRINITY_DIST
		if boss.has_node("HealthComponent"):
			var hc := boss.get_node("HealthComponent") as HealthComponent
			if hc:
				hc.died.connect(_on_single_boss_died)
		bosses.append(boss)

	## bosses[0]=Kuehl, bosses[1]=Redundanz, bosses[2]=Relais
	## Relais bekommt den Revive-Shield; Redundanz kennt sein Ziel
	if bosses[2] is ServerRelaisBoss:
		(bosses[2] as ServerRelaisBoss).revive_shield = true
	if bosses[1] is ServerRedundanzBoss:
		(bosses[1] as ServerRedundanzBoss).revive_target = bosses[2]

	_show_boss_label("MAINFRAME-CLUSTER — ONLINE")
```

- [ ] **Step 4: Tests laufen lassen**

```bash
cd /home/itiger013/Dokumente/Github/MMC
python -m pytest tools/tests/ -q
```

Erwartetes Ergebnis: alle 38 Tests grün, kein Fehler.

- [ ] **Step 5: Commit**

```bash
git add meat-machine-cycle/scripts/rooms/server_biome_arena_main.gd
git commit -m "feat(arena): Server-Trinity statt Einzelboss in server_biome_arena_main"
```
