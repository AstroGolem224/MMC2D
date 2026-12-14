# 02_server_room — Entity Overhaul

**Stand:** 2026-05-11 — **ABGESCHLOSSEN**

---

## Ergebnis

**9 Trash-Enemies + 3 Bosse** im Server-Schlauch-Biom. Alle Diskrepanzen behoben.

### Trash-Enemies (9 aktiv in enemies.csv)

sr_bit_siphon, sr_bus_pirate, sr_data_wraith, sr_garbage_collector,
sr_io_warden, sr_kernel_crasher, sr_logic_bomb, sr_packet_sniffer, sr_stack_overflow

### Bosse (3 = "Mainframe Cluster", Zone 02_server_room in bosses.csv)

Die drei spawnen gemeinsam am Ende und sind kollektiv der "Mainframe Cluster"-Fight.

| Boss | entity_id | HP | Phasen | Enrage |
|---|---|---|---|---|
| Das Kühlaggregat | server_kuehl_boss | 7200 | 2 | 50% |
| Der Redundanzserver | server_redundanz_boss | 8400 | 2 | 40% |
| Das Hochspannungsrelais | server_relais_boss | 9000 | 2 | 40% |

**Server-Trinity-Mechanik**: Alle drei in Gruppe `"server_trinity"`.
`ServerRedundanzBoss` setzt `revive_shield = true` auf einem Verbündeten (verhindert einmalig den Tod).

---

## Durchgeführte Änderungen

| Datei | Aktion |
|---|---|
| `data/enemies.csv` | 4 Boss-Einträge entfernt: mainframe_cluster, server_kuehl, server_redundanz, server_relais |
| `data/enemies.csv` | 3 Rack-Einträge entfernt: sr_rack_kuehlsystem, sr_rack_prozessor, sr_rack_speicher |
| `data/bosses.csv` | 4 neue Zeilen: mainframe_cluster_boss, server_kuehl_boss, server_redundanz_boss, server_relais_boss (Zone 02_server_room) |
| `resources/bosses/02_server_room/` | Neu angelegt — 4 BossData-.tres generiert via import_entity_data.py |
| `server_kuehl_boss.tscn` ext_resource | `resources/enemies/.../server_kuehl_data.tres` → `resources/bosses/02_server_room/server_kuehl_boss_data.tres` |
| `server_redundanz_boss.tscn` ext_resource | `resources/enemies/.../server_redundanz_data.tres` → `resources/bosses/02_server_room/server_redundanz_boss_data.tres` |
| `server_relais_boss.tscn` ext_resource | `resources/enemies/.../server_relais_data.tres` → `resources/bosses/02_server_room/server_relais_boss_data.tres` |
| `resources/enemies/02_server_room/` | 7 Orphan-.tres gelöscht: mainframe_cluster, server_kuehl, server_redundanz, server_relais, sr_rack_kuehlsystem, sr_rack_prozessor, sr_rack_speicher |
| `docs/entities.html` | Regeneriert — Bosses-Tab: 18 Einträge, 02_server_room-Sektion (3) |

## Tests

38/38 grün (`python -m pytest tools/tests/ -v`)

---

## Offene Punkte (Future Work)

- **Trinity-Arena-Integration**: server_biome_arena_main.gd spawnt aktuell noch den alten `mainframe_cluster_boss` (Einzelentität). Muss auf gleichzeitiges Spawnen der drei Trinity-Bosse umgebaut werden.
- **Trinity-Sprites**: kuehl/redundanz/relais nutzen noch Trash-Sprites (enemies1_grid_0X.png mit modulate). Eigene Boss-Assets fehlen.
- **Mainframe-Varianten**: Assets für citadel/cryo/volt vorhanden (`assets/biomes/02_server_room/enemies/bosses/mainframe_cluster/`), aber kein Script-Support für Sprite-Switching. Nur mainframe_boss1.png aktiv genutzt.
