## Steam, Store & Publishing

### SteamPipe Upload — Meat Machine Cycle

<details><summary>Sources</summary>

- `meat-machine-cycle/steam/README.md`

</details>

#### Prerequisites

1. [SteamCMD](https://developer.valvesoftware.com/wiki/SteamCMD) installed
2. Steam App ID from Steamworks (fill in `XXXXXXX` in `app_build.vdf`)
3. Two depot IDs from Steamworks (Windows: `YYYYYYY`, Linux: `ZZZZZZZ`)
4. Godot builds in `../builds/windows/` and `../builds/linux/`

#### Manual Upload

```bash
steamcmd +login YOUR_STEAM_USERNAME +run_app_build steam/app_build.vdf +quit
```

#### CI/CD Upload (GitHub Actions)

Set these GitHub Secrets/Variables:
- `STEAM_USERNAME` — your Steamworks account
- `STEAM_CONFIG_VDF` — base64-encoded `~/.steam/steam/config/config.vdf` (for 2FA bypass)
- `STEAM_APP_ID` (GitHub Variable, not secret) — your app ID

#### Depot Structure

| Depot      | Platform | Content                        |
|------------|----------|--------------------------------|
| YYYYYYY    | Windows  | `MeatMachineCycle.exe` + `.pck` |
| ZZZZZZZ    | Linux    | `MeatMachineCycle.x86_64` + `.pck` |

#### Release Branches

- `staging` — for internal testing (default CI target)
- `default` — for public release (promote manually in Steamworks)

### Meat Machine Cycle — Steam Store Copy

<details><summary>Sources</summary>

- `meat-machine-cycle/steam/store-copy.md`

</details>

> Generated: 2026-03-20 | Status: Draft — needs user review before upload

---

#### Short Description (max 150 chars)

```
Satirischer Cyberpunk-Roguelite. Upgrade. Die. Repeat. Mostly die. Kämpfe durch dystopische Büro-Dungeons mit absurden Waffen aus Haushaltsgeräten.
```

**Englisch (für internationale Listings):**
```
Satirical cyberpunk roguelite. Upgrade. Die. Repeat. Mostly die. Fight through dystopian office dungeons armed with weaponized household appliances.
```

---

#### Long Description

##### Deutsch

**Du bist eine Meat Machine. Halb Mensch. Halb Billig-Implantat. Vollständig im Besitz von MeatCorp™.**

Meat Machine Cycle ist ein satirischer Cyberpunk-Roguelite mit Top-Down-Perspektive und 32×32 Pixel Art. Du kämpfst dich durch prozedural generierte Büro-Dungeons, stirbst, wirst auf Firmenkredit reanimiert — und machst es nochmal. Bis du die Wahrheit hinter dem Zyklus kennst. Oder bis dein Budget aufgebraucht ist.

---

**UPGRADE. DIE. REPEAT.**

Sammle absurde Waffen aus modifizierten Bürogeräten und kombiniere bis zu 3 davon pro Run. Jede Waffe hat einzigartige Mechaniken, Synergien und Upgrade-Pfade. Finde die perfekte Kombo — oder sterbe beim Versuch.

**8 spielbare Charaktere mit einzigartigen Passiv-Fähigkeiten:**

- **Klaus** — Der Ex-Buchhalter. Startet mit zufälligem Upgrade. Manchmal ignorieren ihn Gegner einfach.
- **Roxy** — Chaos-Spezialistin. Mehr Upgrades, mehr Risiko, mehr Wahnsinn.
- **Unit-404** — Der verbotene Laborprototyp. Höchster Schaden. Null Survivability.
- **Dr. Fleisch** — Panzer-Doktor. Heilt sich durch Kills. Langsam aber kaum aufzuhalten.
- **Ingrid** — Drohnen-Managerin. Koordiniert autonome Kampf-Drohnen.
- **Kosta** — Zahlen-Guru. Orbiting spreadsheets deal bonus damage. No, seriously.
- **Sabine** — Debuff-Spezialistin. Der Locher als Schwarzes Loch ist ihr täglich Brot.
- **Carmen** — Assassinin. Tödlich von hinten. Zerbrechlich von vorne.

---

**WAFFEN — ABSURD, ABER EFFEKTIV**

- Toaster-Arm — Nahkampf-Flammenwerfer
- Büro-Tacker — Homing-Projektile aus Heftklammern
- Kettensägen-Regenschirm — Melee + Damage-Block
- Biohazard-Spitter — Giftzonen und Status-Explosionen
- Schwebende Tabellenkalkulation — Orbit-Angriff mit Formeln
- Der Wischmopp — Buff-Strip-Kegel
- Retro-Pager / Pager-Bombe — AOE-Explosion + Slow-Zone
- + viele mehr

---

**TIEFSTES UPGRADE-SYSTEM**

5 Tag-Kategorien: FLESH · CHROME · NERVE · VOLT · GLITCH

Sammle 3 Tags einer Kategorie für Set-Boni. Stack bis zum Exzess. Oder mische wild und entdecke unerwartete Synergien. Das Upgrade-System belohnt Kreativität — und bestraft Gier auf die leckerste Art.

---

**BIOME & BOSSE**

- Büro-Arena — Endlose Cubicle-Reihen, dein erster Schritt ins Fleisch
- Server-Katakomben — Horizontales Level mit harten Wänden und härteren Gegnern
- CEO Penthouse — Prozedurales Mosaikboden-System, Boss: Der CEO-Mech

**Bosse:**
- CEO-Mech — Phase 1: Schild-Drone. Phase 2: Laser-Sweep.
- HR-Tribunal — Triple-Boss. Besiege alle drei oder reanimiere dein Gehalt.
- Fleischwolf-KI — Schnell. Hämmert. Hat kein Konzept von "Gnade".

---

**META-PROGRESSION**

Verdiene MeatCoins durch Runs. Schalte neue Charaktere und permanente Artefakte frei:

- *Redundanz-Protokoll* — +1 Upgrade-Auswahl pro Level-Up
- *Schwarzmarkt-Chip* — Erste Shop-Option kostenlos
- *Adrenalin-Implantat* — +15% Bewegungsgeschwindigkeit dauerhaft
- *Backup-Cortex* — Starte jeden Run mit einem zufälligen Common-Upgrade

---

**FEATURES**

✓ 8 spielbare Charaktere mit einzigartigen Passiv-Systemen
✓ Mehr als 20 Waffen mit tiefen Mechaniksystemen
✓ 5 Upgrade-Kategorien mit Set-Boni und Synergien
✓ Prozedural generierte Dungeons mit Event-Räumen und Verzweigungen
✓ Branching Run-Map mit Wahl zwischen Biom-Räumen, Elite-Räumen und Events
✓ Meta-Progression: UnlockShop mit Charakteren und Artefakten
✓ Vollständige Lokalisierung: Deutsch und Englisch
✓ 26 Steam-Achievements
✓ Gamepad-Support
✓ Kurze Runs: 25–35 Minuten für einen Full Clear

---

*"Alle Beschädigungen sind von der Firma gedeckt. Bis zur vertraglichen Grenze von 0€."*
*— MeatCorp™ Mitarbeiterhandbuch, Paragraph 47b*

---

##### English (Short Version)

**You are a Meat Machine. Half human. Half cheap implant. Fully owned by MeatCorp™.**

Meat Machine Cycle is a satirical cyberpunk roguelite. Fight through procedurally generated office dungeons using weaponized household appliances. Die. Get reanimated on company credit. Do it again.

8 playable characters, 20+ weapons, 5 upgrade tag categories with set bonuses, branching run maps, meta-progression unlocks, and 26 Steam achievements.

*"Upgrade. Die. Repeat. Mostly die."*

---

#### Steam Tags (max 20)

```
Roguelite
Bullet Hell
Top-Down Shooter
Pixel Art
Cyberpunk
Dark Humor
Indie
Action Roguelike
Twin Stick Shooter
Procedural Generation
Meta-progression
Single-player
Singleplayer
2D
Satire
```

---

#### System Requirements

| | Minimum | Recommended |
|---|---|---|
| OS | Windows 10 64-bit | Windows 11 64-bit |
| CPU | Intel Core i3-6100 / AMD Ryzen 3 1200 | Intel Core i5-8400 / AMD Ryzen 5 2600 |
| RAM | 4 GB | 8 GB |
| GPU | Intel HD 620 / AMD Vega 8 (iGPU) | NVIDIA GTX 1050 / AMD RX 570 |
| Storage | 500 MB | 500 MB |
| DirectX | Version 11 | Version 12 |

---

#### Short Description (Alternative Options)

A: `Cyberpunk roguelite mit absurden Büro-Waffen. Upgrade. Die. Repeat. 8 Charaktere, 20+ Waffen, tiefstes Synergiesystem. (148 Zeichen)`

B: `Satirischer Roguelite: Büro-Dungeon, Haushaltswaffen, Firmensatire. Upgrade. Die. Repeat. Mostly die.`

C (EN): `Satirical cyberpunk roguelite. Office dungeons. Household appliances as weapons. 8 characters, 20+ weapons, deep upgrade synergies. Upgrade. Die. Repeat.`

---

#### Capsule Image Specs (for artist)

- **Header Capsule**: 460×215px — Zeigt Klaus + Roxy + Unit-404 im Kampf, MeatCorp™-Logo rechts oben
- **Small Capsule**: 231×87px — Nur Logo + Tagline "Upgrade. Die. Repeat."
- **Main Capsule**: 616×353px — Vollbild-Artwork, alle 3 Biome angedeutet im Hintergrund
- **Library Header**: 3840×1240px (optional, für Steam Deck)

### Steam Build Pipeline — Setup Guide

<details><summary>Sources</summary>

- `meat-machine-cycle/steam/SETUP.md`

</details>

#### Voraussetzungen

1. **Godot 4.6** installiert und im PATH (`godot` Kommando)
2. **SteamCMD** installiert — [Download](https://developer.valvesoftware.com/wiki/SteamCMD)
3. Steam App ID aus dem Steamworks Dashboard
4. Zwei Depot IDs aus Steamworks (App ID +1 für Windows, App ID +2 für Linux)

---

#### Schritt 1 — app_build.vdf anpassen

In `steam/app_build.vdf` die Platzhalter ersetzen:

```
XXXXXXX  → deine Steam App ID
YYYYYYY  → Windows Depot ID (App ID + 1)
ZZZZZZZ  → Linux  Depot ID (App ID + 2)
```

---

#### Schritt 2 — Lokaler Build + Upload

```bash
### Nur exportieren (kein Steam)
./steam/build_local.sh

### Exportieren + Upload zu Steam (staging branch)
STEAM_USERNAME=deinSteamName ./steam/build_local.sh --upload

### Exportieren + Upload zu öffentlichem Branch (default)
STEAM_USERNAME=deinSteamName ./steam/build_local.sh --upload --live
```

Erster Login: SteamCMD fragt nach Steam Guard Code. Danach wird der Login-State gecacht.

---

#### Schritt 3 — GitHub Actions einrichten

GitHub Secrets setzen (Repository → Settings → Secrets and variables → Actions):

| Name | Typ | Inhalt |
|------|-----|--------|
| `STEAM_USERNAME` | Secret | Steamworks-Account Name |
| `STEAM_CONFIG_VDF` | Secret | Base64-encoded `~/.steam/steam/config/config.vdf` |
| `STEAM_APP_ID` | Variable (nicht Secret) | deine Steam App ID |

##### config.vdf base64-encodieren (2FA bypass):

```bash
### Nach einmaligem SteamCMD-Login:
cat ~/.steam/steam/config/config.vdf | base64 -w 0
### Diesen Output als STEAM_CONFIG_VDF Secret eintragen
```

---

#### Schritt 4 — Test Upload (staging)

##### Via GitHub Actions (empfohlen):
1. Actions → "MMC Build & Export" → Run workflow
2. `upload_to_steam: true`, `steam_branch: staging`

##### Via lokalem Script:
```bash
STEAM_USERNAME=deinName ./steam/build_local.sh --upload
```

---

#### Depot-Struktur

| Depot | Plattform | Inhalt |
|-------|-----------|--------|
| AppID+1 | Windows | `MeatMachineCycle.exe` |
| AppID+2 | Linux   | `MeatMachineCycle.x86_64` |

---

#### Steam Branches

| Branch | Verwendung |
|--------|-----------|
| `staging` | Interne Tests (Standard-Deploy-Ziel) |
| `default` | Öffentliche Release-Version (nur manuell promoten) |

Staging → Default promoten: Steamworks Dashboard → Builds → Branch-Wechsel.

---

#### Checklist vor Public Release

- [ ] `app_build.vdf` hat echte App/Depot IDs
- [ ] `staging` Branch erfolgreich getestet (3+ Runs)
- [ ] task-210 QA abgeschlossen
- [ ] Steam Store Assets hochgeladen (Screenshots, Trailer, Capsule)
- [ ] USK-Einstufung vorhanden (task entspr. in Backlog)
