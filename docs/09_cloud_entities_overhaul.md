# 09_cloud — Entity Data Overhaul

## Status: ✅ Abgeschlossen

## Biom-Struktur
- Asset-Pfad: `assets/biomes/09_cloud/enemies/`
- Zone-Name in CSV: `09_cloud`
- Scenes: `scenes/enemies/09_cloud/`
- Resources: `resources/enemies/09_cloud/`, `resources/bosses/09_cloud/`

---

## Bosse (2)

| ID | Name | HP | Scene |
|----|------|----|-------|
| `server_cloud_boss_p1` | Der Server (Phase 1) | 15000 | `scenes/enemies/09_cloud/server_cloud_boss_p1.tscn` |
| `server_cloud_boss_p3` | Der Server (Phase 3) | 22500 | `scenes/enemies/09_cloud/server_cloud_boss_p3.tscn` |

HP-Korrektur: Beide Bosse hatten in bosses.csv falsche Werte (p1: 5000→15000, p3: 7500→22500). Szenen waren autoritativ.

---

## Trash-Mobs (9)

### Canon Protocols (Row 1)

| ID | Name | Typ | HP | Speed | DMG | Mechanik |
|----|------|-----|-----|-------|-----|---------|
| `ds_datenpaket` | Datenpaket | RANGED_BURST | 22 | 175 | 9 | Teleportiert beim Spawn nah an den Spieler; Burst-Feuer |
| `ds_korrumpiert` | Korrumpiertes Protokoll | PATROL_CHASE | 55 | 100 | 14 | Berserker ≤35% HP: Speed ×2.5, DMG ×1.5 |
| `ds_integritaet` | System-Integrität | PATROL_CHASE | 70 | 65 | 5 | Puls alle 2s: Verbündete in 220px bekommen 30% Schadensreduktion |

### Heavy Malware (Row 2)

| ID | Name | Typ | HP | Speed | DMG | Mechanik |
|----|------|-----|-----|-------|-----|---------|
| `cl_ransomware_waechter` | Ransomware-Wächter | PATROL_CHASE | 65 | 90 | 12 | Melee-Hit → Spieler-Angriffsgeschwindigkeit -30% für 4s |
| `cl_krypto_miner` | Krypto-Miner | PATROL_CHASE | 110 | 40 | 8 | Alle 5s: Slow-Zone (150px, 3.5s) — Spieler 40% Speed, kein Dash |
| `cl_trojaner_huelle` | Trojaner-Hülle | PATROL_CHASE | 85 | 75 | 10 | Tod → spawnt 3× cl_ddos_kaskade |

### Anomalies & Swarms (Row 3)

| ID | Name | Typ | HP | Speed | DMG | Mechanik |
|----|------|-----|-----|-------|-----|---------|
| `cl_ddos_kaskade` | DDoS-Kaskade | PATROL_CHASE | 15 | 210 | 18 | Extrem schneller Rusher; spawnt in Gruppen via Arena-Spawner |
| `cl_ping_anomalie` | Ping-Anomalie | PATROL_CHASE | 30 | 160 | 22 | Unsichtbar bis Spieler auf 80px herankommt |
| `cl_bandbreiten_vampir` | Bandbreiten-Vampir | RANGED_BURST | 45 | 110 | 5 | Treffer: +2 HP Selfheal, Spieler-Angriffsgeschwindigkeit -10% für 3s |

---

## Vorgenommene Änderungen

### Sprite-Slicing
- Quelle: `assets/biomes/09_cloud/enemies/trash/ChatGPT Image 11. Mai 2026, 16_11_33.png` (1254×1254)
- Grid: unregelmäßig — Alpha-Kanal-Analyse für exakte Gap-Grenzen verwendet
- Cut-Linien: Rows [0, 404, 779, 1254], Cols [0, 425, 826, 1254]
- 9 PNG-Crops in `assets/biomes/09_cloud/enemies/trash/`

### enemies.csv
- `ds_datenpaket`, `ds_integritaet`, `ds_korrumpiert`: scene_paths gesetzt
- 6 neue Einträge: `cl_ransomware_waechter`, `cl_krypto_miner`, `cl_trojaner_huelle`, `cl_ddos_kaskade`, `cl_ping_anomalie`, `cl_bandbreiten_vampir`

### bosses.csv
- `server_cloud_boss_p1`: HP 5000→15000, scene_path gesetzt
- `server_cloud_boss_p3`: HP 7500→22500, scene_path gesetzt

### Bestehende Szenen (Sprite-Update)
- `ds_datenpaket.tscn`: Placeholder (01_office spambot) → eigene Textur, `enemy_sprite_static.gd`
- `ds_integritaet.tscn`: Placeholder (01_office healbot_mkii) → eigene Textur, `enemy_sprite_static.gd`
- `ds_korrumpiert.tscn`: Placeholder (01_office cubicle_drone) → eigene Textur, `enemy_sprite_static.gd`

### Neue Szenen
- `cl_ransomware_waechter.tscn`, `cl_krypto_miner.tscn`, `cl_trojaner_huelle.tscn`
- `cl_ddos_kaskade.tscn`, `cl_ping_anomalie.tscn`, `cl_bandbreiten_vampir.tscn`
- `cl_krypto_miner_zone.tscn` — Slow-Zone (Area2D, spawnt vom Miner)

### Neue Scripts
- `cl_ransomware_waechter.gd` — `attack_speed_multiplier -= 0.30` bei Melee-Treffer
- `cl_krypto_miner.gd` — Zone-Spawn alle 5s
- `cl_krypto_miner_zone.gd` — Slow-Zone mit Player-Physik-Debuff
- `cl_trojaner_huelle.gd` — Spawn-on-Death (3× cl_ddos_kaskade)
- `cl_ddos_kaskade.gd` — minimales Script, erbt alles von EnemyBase
- `cl_ping_anomalie.gd` — Sprite alpha=0 bis Spieler auf 80px, dann Flash-Reveal
- `cl_bandbreiten_vampir.gd` — Heal-on-Projectile-Hit + Attack-Speed-Drain

### Generierte .tres
- `resources/enemies/09_cloud/` — alle 9 Enemy-.tres
- `resources/bosses/09_cloud/` — 2 Boss-.tres

---

## Offene Punkte

- **server_cloud_boss_p2**: Kein Szenen- oder CSV-Eintrag — Phase 2 wird vermutlich in-code behandelt
- **cl_krypto_miner_zone**: `move_speed_multiplier` auf CharacterStats — verifizieren ob der Spieler dieses Property nutzt (könnte im `character_controller.gd` anders gehandhabt sein)
- **cl_bandbreiten_vampir**: `on_projectile_hit_player` muss im Projektil-System aufgerufen werden; aktuell stub-artig
- **Sprite-Skalierung**: Alle Sprites in-Engine verifizieren (Größen basieren auf Richtwerten)
