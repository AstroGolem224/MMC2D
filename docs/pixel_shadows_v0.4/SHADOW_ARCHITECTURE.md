# MMC2D v0.4 — Hi-Bit Pixelart-Schattensystem (`PixelShadow`)

Architektur-, Recherche- und Art-Direction-Dokumentation für das vereinheitlichte Bodenschatten-System aller **Spieler (13 Charaktere)**, **Gegner (125+ Szenen)**, **Bosse (22+ inkl. Multi-Node-Bosse)** und **Alliierten-Summons** in `MMC2D_v0.4`.

---

## 1. Bestandsaufnahme: Probleme des alten Shadow-Systems

Vor dem Redesign erzeugten sieben separate Sprite-Skripte (`player_sprite.gd`, `enemy_sprite.gd`, `walk_loop_sprite.gd`, `hover_loop_sprite.gd`, `hover_bob_sprite.gd`, `office_drone_sprite.gd`, `patch_tuesday_sprite.gd`) jeweils ein dupliziertes `Sprite2D`-Kind direkt unter `Sprite` mit `assets/shaders/shadow_blur.gdshader`:

1. **Kein Pixelart-Look (unscharfer Ganzkörper-Halo):** Das stehende Vollkörper-Sprite wurde auf `scale = Vector2(1.28, 1.03)` aufgeblasen, nach oben versetzt (`-frame_h * 0.05`) und über einen 9-Tap-Gauß-Blur (`TEXTURE_FILTER_LINEAR` beim Spieler — direkt gegen `SWARM-UX-14`) weichgezeichnet. Ergebnis: ein matschiger schwarzer „Photoshop-Drop-Shadow“ hinter Kopf und Schultern statt Bodenkontakt unter den Füßen.
2. **Große Abdeckungslücke bei Bossen & Biom-8-Gegnern:** 33 Szenen ohne eigenes Sprite-Skript — darunter fast alle Kampagnen-Bosse (`abteilungsleiter_boss`, `printer_jam_boss`, `ceo_mech`, `board_member_construct_boss`, `merger_megalith_boss`, `reorg_committee_boss`, `pl_aktenvernichter_boss`, `pl_schrottgolem_boss`, `chef_biologin_boss`, `inkubator_boss`, `rnd_prototyp_boss`, `gewichtheber_boss`, `fleischwolf_ki`) sowie alle Biom-8-Gym-Gegner (`gy_*`) — hatten **gar keinen Schatten**.
3. **Hit-Flash- & I-Frame-Artefakte:** Da `_shadow` Kind von `Sprite` war, blitzte der Schatten bei `EnemyBase._flash_white()` (`sprite.modulate = Color(3, 3, 3)`) hell mit auf und verschwand beim Spieler-I-Frame-Blinken (`sprite.visible = false`).
4. **Falsches Z-Sortieren & hohe Kosten:** `show_behind_parent = true` ließ den Schatten eines tiefer stehenden Gegners über den Kopf des dahinter stehenden Gegners zeichnen; `player_sprite.gd` extrahierte beim Spawn 25–36 separate `ImageTexture`-Kopien auf der CPU, und 100+ Gegner führten pro Frame 9-Tap-Fragment-Blur-Samples aus.

---

## 2. Recherche & Design-Entscheidung (Pixelart-Best-Practices)

In Top-Down-Pixelart-Actionspielen konkurrieren zwei Paradigmen:

| Kriterium | **Grounded Pixel Contact Shadow** (*Enter the Gungeon*, *Eastward*, *Children of Morta*, *CrossCode*) | **Projected Skewed Silhouette** (*Hyper Light Drifter*) |
| :--- | :--- | :--- |
| **Lesbarkeit bei 50–150+ Gegnern** | Maximal — präziser Standpunkt unter jedem Fuß, kein Silhouette-Gewirr | Starkes Überlappungs-Rauschen in dichten Wellen |
| **Pixel-Grid-Sauberkeit** | Kein Sub-Pixel-Shimmer, konsistente Texelgröße | Verzerrung/Aliasing beim Scheren & Spiegeln rotierter/gemischter Sheets |
| **Gemischte Perspektiven & Hover-Bots** | Funktioniert sauber für 4-Wege-, Seitenansichts-, Schweb- & Multi-Node-Bosse | Erzeugt abgehobene Geister-Silhouetten bei Schweb-Gegnern |
| **GPU-Aufwand** | 1 Textur-Quad (`NEAREST`), 0 Fragment-Shader, 1 Batch | Shader-/Matrix-Overhead pro Instanz |

**Entscheidung für MMC2D v0.4:** **3-Tier Hi-Bit Grounded Pixel Contact Shadows** (`PixelShadow`) — gestufte, integer-gerasterte Pixel-Ellipsen in kühlem Mitternachts-Schiefer (`#040712` / `#070C1C` / `#091024`), exakt an der vermessenen realen Fuß-Ebene verankert.

---

## 3. Architektur von `PixelShadow`

- **Komponente:** `scripts/components/pixel_shadow.gd` (`class_name PixelShadow extends Sprite2D`)
- **Asset-Generator:** `tools/generate_pixel_shadows.py`
- **3 auflösungsangepasste `NEAREST`-Texturen (`assets/vfx/shadows/`):**
  - `pixel_shadow_sm.png` (`24 × 10 px`) — Spieler & kleine/mittlere Gegner (`target_w <= 68 px`)
  - `pixel_shadow_md.png` (`44 × 16 px`) — breite Gegner, Elites & Mini-Bosse (`68 < target_w <= 140 px`)
  - `pixel_shadow_lg.png` (`80 × 28 px`) — große Kampagnen-Bosse (`target_w > 140 px`)
  - *Zweck der 3 Tiers:* Sowohl ein 35-px-Spieler als auch ein 260-px-Boss behalten exakt dieselbe Hi-Bit-Texeldichte (~2–3 Bildschirm-Pixel pro Schatten-Texel), ohne aufgeblasene Riesenblöcke bei Bossen.
- **3-Stufen-Pixel-Palette (kühles Mitternachts-Indigo, kein steriles Reinschwarz, kein Blur):**
  1. **Kontakt-Kern (`~60 %`):** `RGBA(4, 7, 18, 178)` (~70 % Alpha), minimal nach oben links verschoben (passend zur MEAT-CORP Deckenbeleuchtung).
  2. **Mittlere Penumbra (`~84 %`):** `RGBA(7, 12, 28, 114)` (~45 % Alpha) — gestufte Pixel-Treppe.
  3. **Äußere 1-Texel-Kontur (`100 %`):** `RGBA(9, 16, 36, 54)` (~21 % Alpha) — weicher Gesamteindruck ohne Dither-Flimmern bei diagonalem Scrolling.
- **Automatische Fuß-Vermessung mit statischem Cache (`_metrics_cache`):**
  - Scannt Frame 0 jeder einzigartigen `(texture, hframes, vframes)`-Kombination exakt **einmal** (`O(1)` für alle weiteren Instanzen).
  - Bestimmt den realen opaken Bodenpunkt `foot_frac_y` (ignoriert leeres Transparent-Padding wie die 20 % bei `chef_biologin_boss`), die volle Körperbreite sowie Breite & Schwerpunkt des unteren 25-%-Fußbands.
  - Rundet die Endposition auf ganze Pixel (`roundf()`), schiebt die Kontaktlinie `1..5 px` leicht unter die Sohlenkante und wendet einen dezenten Richtungs-Offset `Vector2(1, 2)` an.
- **Dynamisches Gameplay-Feedback (Zero-Overhead im Ruhezustand):**
  - **Hit-Flash- & Blink-Isolation:** `PixelShadow` hängt direkt am Actor-Root (`CharacterController` / `EnemyBase`), nicht am `Sprite`.
  - **Elite-Scaling (`1.6×`):** Skaliert als Root-Kind automatisch proportional mit.
  - **Hover-Höhenkompression (`set_hover_height()`):** Schwebende Gegner (`hover_bob_sprite.gd`) lassen den Schatten fest auf dem Boden, während er sich beim Aufsteigen dezent zusammenzieht (`-12 %` Scale, `-16 %` Alpha).
  - **Dash-Streckung (`set_dash_state()`):** Leichte horizontale Streckung (`1.12×` Breite, `0.86×` Höhe, `0.82` Alpha) beim Spieler-Dash (`SettingsManager.get_reduced_motion()` wird respektiert).
  - **Zero-CPU-Idle:** Standard-Gegner mit symmetrischem Schwerpunkt deaktivieren `_process` komplett (`set_process(false)`).

---

## 4. Z-Ebenen-Hierarchie (Wrap-Maps & Legacy-Arenen)

| Schicht | `z_index` (`z_as_relative = false`) | Inhalt |
| :--- | :---: | :--- |
| Arena-Boden | `-4096` | `WrapMapRenderer` + `WrapMapAnimator` (relativ `0`) |
| Boden-AoE-Zonen | `-4095` | `BiohazardZone`, `Gas9Cloud`, `MikrowelleZone`, `PagerSlowZone`, Pfützen |
| Boden-Rauch | `-4093` | `GroundSmoke` |
| Map-Quest-Zonenring | `-4092` | `ZoneCapturePoi` |
| **Actor-Kontaktschatten** | **`-4091`** | **`PixelShadow` (alle Spieler, Gegner, Bosse, Summons — 1 GPU-Batch)** |
| Actors, Pickups & Props | `0 .. +4095` | Y-sortiert (`int(global_position.y * 0.25)`) |
| Projektile | `+4096` | `Projectile` (stets sichtbar über Actors) |

Durch die dedizierte Ebene `-4091` liegt kein Gegner-Schatten mehr über benachbarten Figuren, während Schatten auf hellen Gift-Pfützen und Zonen-Ringen sauber geerdet bleiben.

---

## 5. Verdrahtung & Abgrenzung

- **Aktiv angebunden:**
  - `scripts/characters/character_controller.gd` (alle 13 spielbaren Charaktere + Dash-Hook)
  - `scripts/enemies/enemy_base.gd` (`PixelShadow.attach_all_for_enemy(self)` — alle 125+ Gegner, Elites, Bosse inkl. `Sprite`, `Sprite2D`, `WalkSprite` & Multi-Bike `GymSpinningKlasse`)
  - `scripts/enemies/der_chefkoch_boss.gd` (`Kessel`), `scripts/enemies/die_ago_boss.gd` (`Tisch`), `scripts/enemies/ally_drone.gd`, `scripts/enemies/akten_daemon_ally.gd`
  - `scripts/enemies/hover_bob_sprite.gd` (Hover-Höhenkompression)
- **Altlast entfernt aus:** `player_sprite.gd`, `enemy_sprite.gd`, `walk_loop_sprite.gd`, `hover_loop_sprite.gd`, `hover_bob_sprite.gd`, `office_drone_sprite.gd`, `patch_tuesday_sprite.gd`.
- **Bewusst unverändert:** Dekorations-/Prop-Schatten (`destructible_decoration.gd`, `arena_room_decorator.gd`, `shadow_blur.gdshader` — schützt u. a. `R5-VFX-03`) und Ziel-Markierungsschatten geworfener Objekte (`thrown_office_object.gd`).
- **Automatisierte Verifikation:** `tests/vfx/test_pixel_shadows.tscn` + Live-Vulkan-Screenshots in `docs/pixel_shadows_v0.4/`.
