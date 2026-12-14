# Archiviert: totes Server-Biom-Boss-Cluster (2026-06-07)

Diese Dateien wurden aus dem Spiel genommen, weil sie zu einer **zweiten, toten
Arena-Implementierung** von Biom 02 (Server) gehörten, die im echten Run **nie geladen
wurde**.

## Was war live, was nicht

Das Routing lädt Biom 02 über `biome_select_controller.gd` →
`scenes/arenas/main_server_room.tscn` → `scripts/rooms/server_room_main.gd`.
Diese **lebende** Arena spawnt die 9 `sr_*`-Trash und bei 240s den **3-Rack-Triplex**
(`server_rack_*`) als „Mainframe-Cluster".

Die hier archivierte Alt-Arena (`main_server_biome.tscn` /
`server_biome_arena_main.gd`) war an keine Route gebunden, spawnte fälschlich
**09_cloud-Trash** statt Server-Gegner und nutzte als „Bosse" eine **Trinity**
(Kühlaggregat / Redundanzserver / Hochspannungsrelais) mit Trash-Grid-Platzhalter-Sprites.
`mainframe_cluster_boss` war ein Standalone-Boss, der von nichts instanziiert wurde.

## Inhalt

- `scenes/arenas/main_server_biome.tscn` + `scripts/rooms/server_biome_arena_main.gd` — tote Alt-Arena
- `server_kuehl_boss`, `server_redundanz_boss`, `server_relais_boss`, `mainframe_cluster_boss`
  — je `.tscn` + `.gd` + `_data.tres` + biome_dashboard-`.tres`
- `removed_from_bosses.csv` — die aus `data/bosses.csv` entfernten 4 Zeilen

## Wichtig: `.gdignore`

Die `.gdignore` in diesem Ordner sorgt dafür, dass Godot den kompletten Teilbaum
**nicht** scannt — sonst würden die `preload`-Pfade im Alt-Arena-Script (auf die hier
mitverschobenen Scenes) als Compile-Fehler hochgehen.

## Wiederherstellen

Dateien zurück an ihre `res://`-Originalpfade verschieben, die 4 Zeilen aus
`removed_from_bosses.csv` zurück in `data/bosses.csv` einfügen und
`server_biome.tres` → `arena_main_script` ggf. zurückbiegen.
