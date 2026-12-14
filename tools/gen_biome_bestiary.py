#!/usr/bin/env python3
"""Biom-Bestiarium-Generator (Template) + Deckblatt.

Erzeugt pro Biom eine self-contained HTML-Übersicht der Gegner — Trash, Elite und
Boss — mit Stats aus data/enemies.csv & data/bosses.csv und base64-eingebetteten
Sprite-Icons (erste Textur der jeweiligen .tscn-Scene). Dazu ein Deckblatt
(docs/index.html), das alle Biome verlinkt.

WICHTIG: Die Kategorisierung pro Biom basiert auf dem LIVE-Arena-Script (was
tatsächlich spawnt), nicht auf der CSV-`zone`-Spalte — die enthält teils tote
Daten, Cross-Zone-Spawns und verwaiste Einträge. Diskrepanzen werden je Seite
als Fußnoten ausgewiesen.

Nutzung:
    python3 tools/gen_biome_bestiary.py --all          # alle Biome + Deckblatt
    python3 tools/gen_biome_bestiary.py <biome_key>     # ein Biom
    python3 tools/gen_biome_bestiary.py --cover         # nur Deckblatt
    python3 tools/gen_biome_bestiary.py --auto <zone>   # rohes CSV-Listing
    python3 tools/gen_biome_bestiary.py --list
"""
import base64
import csv
import html
import re
import sys
from pathlib import Path

try:
    from io import BytesIO
    from PIL import Image
    _HAVE_PIL = True
except Exception:
    _HAVE_PIL = False

# Pfade relativ zum Repo-Root (Datei liegt in <repo>/tools/) — worktree-agnostisch.
REPO = Path(__file__).resolve().parent.parent
ROOT = REPO / "meat-machine-cycle"
ENEMIES_CSV = REPO / "data/enemies.csv"
BOSSES_CSV = REPO / "data/bosses.csv"
OUT_DIR = REPO / "docs"

BEHAVIOR = {
    "PATROL_CHASE": ("Melee / Chase", "tg-melee"),
    "RANGED_BURST": ("Ranged Burst", "tg-ranged"),
    "TANK_SHIELD":  ("Tank / Shield", "tg-tank"),
    "SUPPORT":      ("Support", "tg-support"),
    "SUICIDE":      ("Suicide / AoE", "tg-suicide"),
}
SECTION_STYLE = {
    "trash": {"label": "Trash-Mobs", "color": "var(--trash)"},
    "elite": {"label": "Elite", "color": "var(--elite)"},
    "boss":  {"label": "Bosse", "color": "var(--boss)"},
}

# ─────────────────────────── Biom-Registry ───────────────────────────
# Quelle: Live-Arena-Scripts (siehe live_arena), abgeglichen gegen die CSVs.
BIOMES = {
    "01_office": {
        "order": 1, "zone": "01_office", "title": "Das Büro",
        "subtitle": "Biom 01 · Office-Dystopie · 3 Boss-Wellen (180/360/540s)",
        "accent": "#4a90d9", "live_arena": "scripts/arena_main.gd",
        "sections": [
            {"kind": "trash", "label": "Trash-Mobs",
             "desc": "Progressives Spawn-Pool (zeitgestaffelt)",
             "ids": ["cubicle_drone", "office_drone", "spam_bot", "corpo_drone",
                     "corpo_agent", "patch_tuesday", "firewall", "clipboard_karen"]},
            {"kind": "elite", "label": "Elite / HR-Tribunal (Spät-/Endless-Spawn)",
             "desc": "Abteilungsleiter + Printer ab ~4:30; HR-Tribunal (hr_manager/compliance_officer/performance_reviewer) nur Endless-Mode",
             "ids": ["abteilungsleiter", "printer_elite", "hr_manager", "compliance_officer", "performance_reviewer"],
             "notes": {
                 "hr_manager": "Endless-Only — HR-Tribunal (multi-member); per-Member Down-State, 2. Todesstoß finalisiert.",
                 "compliance_officer": "Endless-Only — HR-Tribunal-Mitglied.",
                 "performance_reviewer": "Endless-Only — HR-Tribunal-Mitglied.",
             }},
            {"kind": "boss", "label": "Boss-Wellen (Sequenz)",
             "desc": "printer_jam_boss @180s → abteilungsleiter_boss @360s → 2× ceo_mech @540s",
             "ids": ["printer_jam_boss", "abteilungsleiter_boss", "ceo_mech_boss"],
             "notes": {"printer_jam_boss": "Ranged, 2 Phasen — Projektil-Bombardement.",
                       "abteilungsleiter_boss": "Melee-Chase, 2 Phasen — HR-Terror.",
                       "ceo_mech_boss": "Tank-Chase — Executive Power-Suit, bei Welle 3 doppelt gespawnt."}},
        ],
        "footnotes": [
            "HR-Tribunal (hr_manager/compliance_officer/performance_reviewer) seit 2026-06-15 in ENDLESS_ELITE_TYPES (arena_main.gd); zuvor ungenutzt.",
            "Cross-zone-Anomalie: hopper_zecke (Biom 05) wird im Office-Script referenziert (vermutl. Copy-Paste).",
        ],
    },
    "02_server_room": {
        "order": 2, "zone": "02_server_room", "title": "Server-Catacombs",
        "subtitle": "Biom 02 · Server-Schlauch / Datenströme · Boss @240s",
        "accent": "#2dd4bf", "live_arena": "scripts/rooms/server_room_main.gd",
        "sections": [
            {"kind": "trash", "label": "Trash-Mobs",
             "desc": "9 Gegner · reguläres Spawn-Pool",
             "ids": ["sr_bit_siphon", "sr_bus_pirate", "sr_data_wraith",
                     "sr_garbage_collector", "sr_io_warden", "sr_kernel_crasher",
                     "sr_logic_bomb", "sr_packet_sniffer", "sr_stack_overflow"],
             "notes": {
                 "sr_bit_siphon": "Fernkämpfer, feuert Projektile.",
                 "sr_bus_pirate": "Schneller Melee-Rusher.",
                 "sr_data_wraith": "Glass-Cannon-Melee, hoher Schaden.",
                 "sr_garbage_collector": "Buff-/Heil-Aura für Verbündete.",
                 "sr_io_warden": "Tank mit Schild.",
                 "sr_kernel_crasher": "Schwerer Tank, brutaler Schaden.",
                 "sr_logic_bomb": "Selbstzerstörung, AoE-Explosion.",
                 "sr_packet_sniffer": "Fernkämpfer, Projektil-Salven.",
                 "sr_stack_overflow": "Tank-Variante, hohe HP."}},
            {"kind": "boss", "label": "Boss — Mainframe-Cluster (Rack-Triplex)",
             "desc": "3 Racks bei 240s · Sieg erst wenn alle 3 zerstört · Tod eines Racks enragt die übrigen",
             "ids": ["sr_rack_speicher", "sr_rack_prozessor", "sr_rack_kuehlsystem"],
             "notes": {
                 "sr_rack_speicher": "DATENSPEICHER — 8-Spread + Datensicherung (Ring + Unverwundbarkeit).",
                 "sr_rack_prozessor": "PROZESSOR — Triple-Burst + Übertaktung (3× 5er-Salve).",
                 "sr_rack_kuehlsystem": "KÜHLSYSTEM — 8-Ring + Kühlausfall (Minion-Spawn) + Escape-Teleport <40% HP."}},
        ],
        "footnotes": [
            "Bereinigt 2026-06-06: Duplikat-Arena + Trinity (Kühl/Redundanz/Relais) + Standalone-Mainframe nach _archive/ verschoben.",
        ],
    },
    "03_ceo": {
        "order": 3, "zone": "03_ceo", "title": "CEO-Penthouse",
        "subtitle": "Biom 03 · Vorstandsetage · 3 Boss-Wellen (180/360/540s)",
        "accent": "#d4af37", "live_arena": "scripts/rooms/ceo_arena_main.gd",
        "sections": [
            {"kind": "trash", "label": "Trash-Mobs",
             "desc": "9 Gegner · progressives 360°-Spawn-Pool (eingeführt bis ~200s)",
             "ids": ["ceo_exec_assistant", "ceo_luxury_drone", "ceo_shareholder",
                     "ceo_lobbyist", "ceo_hr_inquisitor", "ceo_corporate_espion",
                     "ceo_portfolio", "ceo_boardroom_bouncer", "ceo_profit_prophet"]},
            {"kind": "elite", "label": "Elite (Spät-Spawn)",
             "desc": "3 Gegner · ab ~280s gegated · Spreizung langsam-fern / aggressiv-nah / flink-ausweichend",
             "ids": ["ceo_kapitalblock", "ceo_bodyguard", "ceo_tax_evader"],
             "notes": {"ceo_kapitalblock": "Der Kapitalblock — 384 HP, lange Range; Slow-Artillerie.",
                       "ceo_bodyguard": "Enforcer-Tank — 300 HP, schnell (120), DMG 40; jagt aggressiv.",
                       "ceo_tax_evader": "Flinker Melee-Enforcer — 260 HP, spd 155; schwer fassbar."}},
            {"kind": "boss", "label": "Boss-Wellen (Sequenz)",
             "desc": "merger_megalith @180s → board_member_construct @360s → reorg_committee @540s",
             "ids": ["merger_megalith_boss", "board_member_construct_boss", "reorg_committee_boss"],
             "notes": {
                 "merger_megalith_boss": "18000 HP — stärkster Boss, Enrage @30%.",
                 "board_member_construct_boss": "Mid-Boss, 4800 HP.",
                 "reorg_committee_boss": "Finale, 5400 HP."}},
        ],
        "footnotes": [
            "Roster-Rebalance 2026-06-06: Spawn-Pool von 18→9 Trash gestrafft, Elite 1→3.",
            "bodyguard + tax_evader (HP 78→260) zu Elite hochgestuft.",
            "Aus dem Pool entfernt (noch in CSV, nicht mehr gespawnt): board_member, merger_megalith (Boss-Namen-Doppler), acquisition_ace, golden_handshake, pr_proton, legal_droid, quarterly_reviewer.",
        ],
    },
    "04_cafeteria": {
        "order": 4, "zone": "04_cafeteria", "title": "Die Kantine",
        "subtitle": "Biom 04 · Cafeteria · Boss @240s",
        "accent": "#e8743b", "live_arena": "scripts/rooms/kantine_arena_main.gd",
        "sections": [
            {"kind": "trash", "label": "Trash-Mobs",
             "desc": "9 Gegner · reguläres Spawn-Pool",
             "ids": ["kt_meat_grinder", "kt_butcher", "kt_dish_washer", "kt_slicer_drone",
                     "kt_pest_bot", "kt_spoon_striker", "kt_microwave_mimic",
                     "kantine_bewertungs_bot", "kantine_tablett_traeger"]},
            {"kind": "elite", "label": "Elite (ab 90s, 15% Chance)",
             "desc": "Ersetzen ab 1:30 vereinzelt Trash",
             "ids": ["kt_chef_automaton", "kantine_koch", "kantine_reinigungskraft"]},
            {"kind": "boss", "label": "Boss — Das Suppentopf-Ungetüm",
             "desc": "Single-Boss @240s · 3 Phasen (Tagesmenü-Mechanik)",
             "ids": ["kantine_suppentopf_boss"],
             "notes": {"kantine_suppentopf_boss": "3 Phasen, Enrage @60% HP — kocht über, wenn die Schlacht zu lange dauert."}},
        ],
        "footnotes": [
            "Verwaist: der_chefkoch_boss (in bosses.csv, aber die Arena spawnt nur das Suppentopf-Ungetüm).",
            "kantine_pfuetze ist ein Add der Reinigungskraft, kein eigener CSV-Gegner.",
        ],
    },
    "05_fleshtek_lab": {
        "order": 5, "zone": "05_fleshtek_lab", "title": "FleshTek-Labor",
        "subtitle": "Biom 05 · Biomasse-Labor · 3 Boss-Wellen (ab 180s)",
        "accent": "#4ade80", "live_arena": "scripts/rooms/fleshtek_arena_main.gd",
        "sections": [
            {"kind": "trash", "label": "Trash-Mobs",
             "desc": "9 Gegner · progressives Spawn-Pool",
             "ids": ["ft_debugger", "ft_biomasse_blob", "ft_autonomer_arm",
                     "ft_projektmanager", "ft_revisions_loop", "hopper_zecke",
                     "ft_umstrukturierung_klein", "ft_umstrukturierung_mittel",
                     "ft_umstrukturierung_gross"]},
            {"kind": "boss", "label": "Boss-Wellen (Sequenz)",
             "desc": "der_betriebsrat @180s → chief_wellbeing_officer → agile_transformation (je +120s Cooldown)",
             "ids": ["der_betriebsrat_boss", "chief_wellbeing_officer_boss", "agile_transformation_boss"],
             "notes": {
                 "der_betriebsrat_boss": "Einzel-Boss mit Phase 2 @50% HP (Ring + Spread).",
                 "chief_wellbeing_officer_boss": "Predigt Heilprotokolle.",
                 "agile_transformation_boss": "Sprint-Forcierung."}},
        ],
        "footnotes": [
            "der_betriebsrat_boss ist ein Einzel-Boss — die CSV-Beschreibung (5-Mann-Encounter mit Revive/Fusion) ist veraltet/nicht im Code.",
        ],
    },
    "06_recycling": {
        "order": 6, "zone": "06_recycling", "title": "Recycling",
        "subtitle": "Biom 06 · Schrottpresse · 3 Boss-Wellen (120/240/360s)",
        "accent": "#d98a2b", "live_arena": "scripts/rooms/recycling_arena_main.gd",
        "sections": [
            {"kind": "trash", "label": "Trash-Mobs",
             "desc": "9 Gegner (ft_umstrukturierung-Spillover am 2026-06-12 entfernt)",
             "ids": ["pl_ausgestossener", "pl_akten_zombie", "pl_toner_anomalie",
                     "pl_schrottsammler", "pl_festplatten_spucker", "pl_mahnschreiben",
                     "pl_flickmacher", "pl_ergonomie_reiter", "pl_schrott_raeuber"]},
            {"kind": "elite", "label": "Elite der Papierlosen (Spät-Spawn)",
             "desc": "Spawn-Pool ab 100s / 140s / 170s",
             "ids": ["pl_altlast_manager", "pl_schrottpresse", "pl_daten_maertyrer"],
             "notes": {
                 "pl_altlast_manager": "Support/Tank — Scrap-Armor-Aura (Mechanik offen), ab 100s.",
                 "pl_schrottpresse": "Chaser — Pull & Crush (Mechanik offen), ab 140s.",
                 "pl_daten_maertyrer": "Heavy/AoE — Rack-Slam-Schockwellen (Mechanik offen), ab 170s."}},
            {"kind": "boss", "label": "Boss-Wellen (Sequenz)",
             "desc": "fleischwolf_ki @120s → pl_schrottgolem @240s → pl_aktenvernichter @360s",
             "ids": ["fleischwolf_ki_boss", "pl_schrottgolem_boss", "pl_aktenvernichter_boss"],
             "notes": {
                 "fleischwolf_ki_boss": "Shared Endboss — kopiert Spieler-Upgrades; bei 5% HP: 'Kündigen oder Übernehmen'.",
                 "pl_schrottgolem_boss": "Zieht Loot per Magnetismus (heilt sich), spawnt bei Tod 3 Schrottsammler.",
                 "pl_aktenvernichter_boss": "Shred-Burst; Phase 2 @50%: Konfetti-Sturm + Flickmacher-Adds."}},
        ],
        "footnotes": [
            "Verwaiste '(Neu)'-Phantome (in CSV, keine Arena-Anbindung): pl_kuendigungs_konfetti, pl_magnet_kran, pl_rost_ritter.",
            "Elite-Roster 2026-06-12 ersetzt: pl_gewerkschafts_verraeter/insolvenz_verwalter/schrottpresse_3000 → _archive/biome06_old_elites; neue Elites seit 2026-06-12 mit Scene + Arena-Spawn (Mechaniken offen).",
        ],
    },
    "07_fleshtek_outpost": {
        "order": 7, "zone": "07_fleshtek_outpost", "title": "FleshTek-Außenposten",
        "subtitle": "Biom 07 · Außenposten · 3 Boss-Wellen (ab 150s)",
        "accent": "#a3e635", "live_arena": "scripts/rooms/fleshtek_outpost_arena_main.gd",
        "sections": [
            {"kind": "trash", "label": "Trash-Mobs",
             "desc": "6 native Gegner · progressives Spawn-Pool",
             "ids": ["ft_o_bohr_laeufer", "ft_o_synapse_spinne", "ft_o_drohne",
                     "ft_o_forscher", "ft_o_kortex_glob", "ft_o_testsubjekt"]},
            {"kind": "boss", "label": "Boss-Wellen (Sequenz)",
             "desc": "rnd_prototyp @150s → chef_biologin → inkubator (je +120s Cooldown)",
             "ids": ["rnd_prototyp_boss", "chef_biologin_boss", "inkubator_boss"],
             "notes": {
                 "rnd_prototyp_boss": "Schneller R&D-Prototyp, 7500 HP.",
                 "chef_biologin_boss": "9750 HP.",
                 "inkubator_boss": "Stationär, 12000 HP — Finale."}},
        ],
        "footnotes": [
            "Fix 2026-06-06: Die Arena spawnt jetzt die nativen ft_o_*-Gegner (vorher wurde irrtümlich Lab-Trash aus Biom 05 geladen).",
        ],
    },
    "08_gym": {
        "order": 8, "zone": "08_gym", "title": "Das Fitnessstudio",
        "subtitle": "Biom 08 · Gym · 3 Boss-Wellen (ab 180s)",
        "accent": "#f43f5e", "live_arena": "scripts/rooms/gym_arena_main.gd",
        "sections": [
            {"kind": "trash", "label": "Trash-Mobs (Live-Spawn-Pool)",
             "desc": "6 Gegner · progressiv freigeschaltet (Stand 2026-06-14)",
             "ids": ["gy_treadmill_victim", "gy_mirror_clone", "gy_dumbbell_tosser",
                     "gy_sauna_ghost", "gy_lockerroom_brute", "gy_supplement_seller"]},
            {"kind": "elite", "label": "Elite (12% Chance ab 90s)",
             "desc": "Kantine-Pattern probabilistischer Spawn",
             "ids": ["gym_kpi_monster", "gym_personal_trainer", "gym_betriebspruefer"],
             "notes": {
                 "gym_kpi_monster": "Quartals-Eskalation (Q1–Q4): HP/Speed/Schaden steigen pro Phase.",
                 "gym_personal_trainer": "Aura-Buff (+Speed für Verbündete), Rage bei niedriger HP.",
                 "gym_betriebspruefer": "Scrap-Drain + Aktenkofferschlag (Melee 24, 0.6s Stun)."}},
            {"kind": "boss", "label": "Boss-Wellen (Sequenz)",
             "desc": "der_fitnessinstruktor @180s → gewichtheber → die_ago (nächster erst nach Tod des vorigen)",
             "ids": ["der_fitnessinstruktor_boss", "gewichtheber_boss", "die_ago_boss"],
             "notes": {
                 "der_fitnessinstruktor_boss": "Phase-Shifter (Cardio/Morph/Strength/Maximalpuls).",
                 "gewichtheber_boss": "Kettlebell-Wurf + 3-Phasen-Speed-Eskalation.",
                 "die_ago_boss": "Die A.G.O. — 4 Aktionär-Reiter-Formation."}},
        ],
        "footnotes": [
            "Balance-Pass 2026-06-14: Trash-HP −50%, Elite-HP −25%, alle Speeds ×0.7; Schaden-Fixes (lockerroom 36→20, betriebspruefer 40→24/Stun 1.5→0.6s, fitnessinstruktor Morph 2.0→1.4, gewichtheber Kontakt 35→28).",
            "Verwaiste 08_gym-CSV-Einträge (NICHT im Live-Pool): gy_cardio_zombie, gy_crossfit_fanatic, gy_reception_drone, gy_towel_whipper, gy_weight_lifter, gy_yoga_weirdo, gym_protein_shaker, gym_spinning_klasse.",
            "gym_fitnessinstruktor / gym_aktionaer sind die CSV-Daten der Bosse der_fitnessinstruktor_boss / die_ago_boss (kein eigener Trash-Spawn).",
        ],
    },
    "09_cloud": {
        "order": 9, "zone": "09_cloud", "title": "Die Cloud",
        "subtitle": "Biom 09 · Cloud / Datenwolke · Final Level · 3 Bosse (240s / +120s / +120s)",
        "accent": "#38bdf8", "live_arena": "scripts/rooms/cloud_arena_main.gd",
        "sections": [
            {"kind": "trash", "label": "Trash-Mobs (Live-Spawn-Pool)",
             "desc": "9 Gegner · ds_* von Anfang, cl_*-Eskalation ab 120s, DDoS-Kaskaden in Pause-Phasen",
             "ids": ["ds_datenpaket", "ds_korrumpiert", "ds_integritaet",
                     "cl_krypto_miner", "cl_trojaner_huelle", "cl_bandbreiten_vampir",
                     "cl_ping_anomalie", "cl_ransomware_waechter", "cl_ddos_kaskade"],
             "notes": {
                 "ds_datenpaket":          "RANGED — Spawn-Teleport nah am Spieler; 3er-Burst (0.25s) dann 2.5s Pause.",
                 "ds_korrumpiert":         "Melee-Berserker — ≤35% HP: Speed ×2.5, Schaden ×1.5.",
                 "ds_integritaet":         "Support — Puls alle 2s: Verbündete in 220px −30% eingehender Schaden. Ab 30s.",
                 "cl_krypto_miner":        "Area-Denial-Tank — legt alle 5s Slow-Zone (150px, 40% Speed, 3.5s Dash-Block). Ab 120s.",
                 "cl_trojaner_huelle":     "Trojan-Tarnung — beim Tod: 3× cl_ddos_kaskade als Fragmente. Ab 150s.",
                 "cl_bandbreiten_vampir":  "RANGED Leech — heilt sich pro Treffer 2 HP, draint Spieler-Angriffsgeschwindigkeit −10%. Ab 170s.",
                 "cl_ping_anomalie":       "Stealth-Assassin — unsichtbar bis Spieler auf 80px herankommt, dann Glitch-Flash + Angriff. Ab 200s.",
                 "cl_ransomware_waechter": "Melee-Debuffer — bei Kontakt: Angriffsgeschwindigkeit −30% für 4s. Ab 210s.",
                 "cl_ddos_kaskade":        "Ultra-Speed-Rusher (Spd 210) — nur in Pause-Phasen zwischen Bosskämpfen. Auch Trojaner-Todesfragment."}},
            {"kind": "boss", "label": "Boss-Sequenz (3 Kämpfe)",
             "desc": "@240s → Die Korruption · +120s → Das Void-Protokoll · +120s → Der Server",
             "ids": ["server_cloud_boss_p1", "server_cloud_boss_p3", "der_server_boss"],
             "notes": {
                 "server_cloud_boss_p1": "15000 HP — Datenstrom (16 Projektile), Firewall-Beams, Korruptionsbombe, Minion-Summon (ds_*).",
                 "server_cloud_boss_p3": "22500 HP — Void-Cascade, Void-Beam, Blackout, Minions, Collapse; interne Phase 2 @50% HP.",
                 "der_server_boss":      "8000 HP · 3 Phasen (60%/25%): Datenstrom-Salvo + Glitch-Teleport → +Ring + Minions + Käfig → +Daten-Sturm + Überlast-Flash (1.8s Invuln). Shared-Asset (DerServerBoss-Klasse)."}},
        ],
        "footnotes": [
            "Spawn-Timing: cl_krypto_miner >120s, cl_trojaner_huelle >150s, cl_bandbreiten_vampir >170s, cl_ping_anomalie >200s, cl_ransomware_waechter >210s, cl_ddos_kaskade nur in Stage.PAUSE1/PAUSE2.",
            "Final Level: Tod von Der Server → Victory-Screen. bosses.csv: P1=15000, P3=22500, DerServer=8000 HP.",
        ],
    },
}


# ─────────────────────────── Daten laden ───────────────────────────
def load_csv(path):
    with path.open(encoding="utf-8") as f:
        return {row["enemy_id"]: row for row in csv.DictReader(f)}


def fnum(s):
    s = (s or "").strip()
    if s == "":
        return "–"
    try:
        f = float(s)
        return str(int(f)) if f.is_integer() else str(f)
    except ValueError:
        return s


def res_to_fs(res_path):
    return ROOT / res_path.replace("res://", "")


_SPRITE_CACHE = {}


def _frame_info(text, png):
    """(hframes, vframes, col, row) des angezeigten Sprite-Frames; (1,1,0,0) = ganzes Bild.

    Liest den Sprite2D/AnimatedSprite2D-Node, der die gewählte Textur nutzt, und
    wertet hframes/vframes + frame / frame_coords aus, um den korrekten Grid-Frame
    (z.B. ft_umstrukturierung_* teilen sich ein Sheet mit unterschiedlichem frame) zu treffen.
    """
    idm = re.search(r'\[ext_resource[^\]]*path="[^"]*' + re.escape(png.name) + r'"[^\]]*id="([^"]+)"', text)
    if not idm:
        return (1, 1, 0, 0)
    rid = idm.group(1)
    for blk in re.split(r'(?=\[node )', text):
        if f'ExtResource("{rid}")' not in blk:
            continue
        if 'type="Sprite2D"' not in blk and 'type="AnimatedSprite2D"' not in blk:
            continue
        hf = re.search(r'\bhframes = (\d+)', blk)
        vf = re.search(r'\bvframes = (\d+)', blk)
        hf = int(hf.group(1)) if hf else 1
        vf = int(vf.group(1)) if vf else 1
        if hf <= 1 and vf <= 1:
            return (1, 1, 0, 0)
        fc = re.search(r'\bframe_coords = Vector2i\(\s*(\d+)\s*,\s*(\d+)\s*\)', blk)
        if fc:
            return (hf, vf, int(fc.group(1)), int(fc.group(2)))
        fr = re.search(r'\bframe = (\d+)', blk)
        k = int(fr.group(1)) if fr else 0
        return (hf, vf, k % hf, k // hf)
    return (1, 1, 0, 0)


def resolve_sprite_b64(row, zone):
    """Liefert (data-URI, png-name). Bei Grid-Sheets wird IN-MEMORY auf den Frame
    gecroppt — die PNG-Datei auf Disk bleibt unverändert."""
    eid = row["enemy_id"]
    scene = (row.get("scene_path") or "").strip()
    candidates = []
    if scene:
        candidates.append(res_to_fs(scene))
    rzone = (row.get("zone") or "").strip()
    if rzone and rzone != "shared":
        candidates.append(ROOT / f"scenes/enemies/{rzone}/{eid}.tscn")
    candidates.append(ROOT / f"scenes/enemies/{zone}/{eid}.tscn")
    for tscn in candidates:
        if not tscn.exists():
            continue
        text = tscn.read_text(encoding="utf-8", errors="ignore")
        m = re.search(r'path="(res://[^"]+\.png)"', text)
        if not m:
            continue
        png = res_to_fs(m.group(1))
        if not png.exists():
            continue
        hf, vf, col, row_idx = _frame_info(text, png)
        ckey = (str(png), hf, vf, col, row_idx)
        if ckey not in _SPRITE_CACHE:
            if _HAVE_PIL and (hf > 1 or vf > 1):
                im = Image.open(png).convert("RGBA")
                w, h = im.size
                cw, ch = w // hf, h // vf
                x, y = col * cw, row_idx * ch
                im = im.crop((x, y, x + cw, y + ch))
                buf = BytesIO()
                im.save(buf, "PNG")
                data = base64.b64encode(buf.getvalue()).decode("ascii")
            else:
                data = base64.b64encode(png.read_bytes()).decode("ascii")
            _SPRITE_CACHE[ckey] = f"data:image/png;base64,{data}"
        return _SPRITE_CACHE[ckey], png.name
    return None, None


# ─────────────────────────── Rendering ───────────────────────────
def esc(s):
    return html.escape(str(s))


def behavior_tag(bt):
    label, cls = BEHAVIOR.get(bt, (bt or "?", "tg-tank"))
    return f'<span class="tag {cls}">{esc(label)}</span>'


def stat_grid(rows):
    cells = "".join(
        f'<div class="stat"><span class="sv">{esc(v)}</span><span class="sl">{esc(l)}</span></div>'
        for l, v in rows)
    return f'<div class="stats">{cells}</div>'


def stats_for(row, is_boss):
    rows = [
        ("HP", fnum(row.get("max_health"))),
        ("Schaden", fnum(row.get("damage_on_contact"))),
        ("Speed", fnum(row.get("move_speed"))),
        ("Reichweite", fnum(row.get("attack_range"))),
        ("Cooldown", (fnum(row.get("attack_cooldown")) + "s") if fnum(row.get("attack_cooldown")) != "–" else "–"),
        ("XP", fnum(row.get("experience_value"))),
    ]
    if (row.get("burst_count") or "").strip():
        rows.append(("Burst", fnum(row.get("burst_count"))))
    if (row.get("shield_hp") or "").strip():
        rows.append(("Schild", fnum(row.get("shield_hp"))))
    if (row.get("suicide_damage") or "").strip():
        rows.append(("AoE-Dmg", fnum(row.get("suicide_damage"))))
    if is_boss and (row.get("phase_count") or "").strip() not in ("", "0"):
        rows.append(("Phasen", fnum(row.get("phase_count"))))
    if is_boss and (row.get("enrage_hp_threshold") or "").strip():
        try:
            rows.append(("Enrage", f"{int(float(row['enrage_hp_threshold'])*100)}%"))
        except ValueError:
            pass
    return rows


def short_desc(text, limit=170):
    text = (text or "").strip()
    if len(text) <= limit:
        return text
    cut = text[:limit].rsplit(" ", 1)[0]
    return cut + " …"


def card(row, kind, note, zone):
    eid = row["enemy_id"]
    name = row.get("display_name", eid)
    bt = row.get("behavior_type", "")
    is_boss = kind in ("boss", "elite")
    sprite_uri, _ = resolve_sprite_b64(row, zone)
    thumb_img = (f'<img src="{sprite_uri}" alt="{esc(name)}" loading="lazy">'
                 if sprite_uri else '<span class="noimg">kein Sprite</span>')

    if not note:
        note = short_desc(row.get("description"))
    note_html = f'<p class="note">{esc(note)}</p>' if note else ""

    extra = ""
    if is_boss and (row.get("enrage_hp_threshold") or "").strip():
        try:
            ehp = int(float(row["enrage_hp_threshold"]) * 100)
            extra = (f'<p class="enr">Enrage bei {ehp}% HP &rarr; Speed &times;'
                     f'{fnum(row.get("enrage_speed_mult"))}, Schaden &times;{fnum(row.get("enrage_damage_mult"))}</p>')
        except ValueError:
            pass

    head_extra = ""
    if is_boss and (row.get("phase_count") or "").strip() not in ("", "0", "1"):
        head_extra = f'<span class="phases">{fnum(row["phase_count"])} Phasen</span>'

    thumb_cls = "thumb boss-thumb" if is_boss else "thumb"
    card_cls = f"card {kind}" if kind != "trash" else "card"
    return f"""
    <article class="{card_cls}">
      <div class="{thumb_cls}">{thumb_img}</div>
      <div class="body">
        <div class="head"><h3>{esc(name)}</h3>{behavior_tag(bt)}{head_extra}</div>
        <code class="id">{esc(eid)}</code>
        {note_html}{extra}
        {stat_grid(stats_for(row, is_boss))}
      </div>
    </article>"""


def render_section(sec, enemies, bosses, zone):
    kind = sec["kind"]
    color = SECTION_STYLE[kind]["color"]
    cards = []
    for eid in sec["ids"]:
        row = bosses.get(eid) or enemies.get(eid)
        if not row:
            sys.stderr.write(f"  ! WARN: {eid} nicht in CSV\n")
            continue
        cards.append(card(row, kind, sec.get("notes", {}).get(eid, ""), zone))
    warn = f'<div class="warn">⚠ {esc(sec["warn"])}</div>' if sec.get("warn") else ""
    grid_cls = "grid boss-grid" if kind in ("boss", "elite") else "grid"
    return f"""
  <section>
    <div class="sec-head">
      <h2 style="color:{color}">{esc(sec['label'])}</h2>
      <span class="count">{esc(sec.get('desc',''))}</span>
      <span class="bar" style="background:{color}"></span>
    </div>{warn}
    <div class="{grid_cls}">{''.join(cards)}
    </div>
  </section>"""


PAGE_CSS = """
  :root {
    --bg:#0a0e14; --panel:#121823; --panel2:#0e141d; --line:#1f2a3a;
    --txt:#cdd9e5; --dim:#7e8ba0; --acc:__ACCENT__; --acc2:#38bdf8;
    --trash:#5b9bd5; --elite:#c084fc; --boss:#f97316;
    --melee:#ef6461; --ranged:#38bdf8; --tank:#a3a3a3; --support:#4ade80; --suicide:#fbbf24;
  }
  * { box-sizing:border-box; }
  body { margin:0; background:
      radial-gradient(1200px 600px at 80% -10%, #10202b 0%, transparent 60%),
      radial-gradient(900px 500px at -10% 10%, #161226 0%, transparent 55%), var(--bg);
    color:var(--txt); font:15px/1.5 "Segoe UI", system-ui, sans-serif; padding:40px 24px 80px; }
  .wrap { max-width:1180px; margin:0 auto; }
  a.back { color:var(--acc); text-decoration:none; font-size:13px; }
  a.back:hover { text-decoration:underline; }
  header.page { border-bottom:1px solid var(--line); padding-bottom:22px; margin-bottom:8px; }
  .kicker { letter-spacing:3px; text-transform:uppercase; font-size:12px; color:var(--acc); font-weight:700; }
  h1 { font-size:38px; margin:6px 0 4px; font-weight:800;
       background:linear-gradient(90deg,#e2e8f0,var(--acc)); -webkit-background-clip:text; background-clip:text; color:transparent; }
  .sub { color:var(--dim); font-size:14px; max-width:760px; }
  .legend { display:flex; flex-wrap:wrap; gap:14px; margin-top:16px; font-size:12.5px; color:var(--dim); }
  .legend span { display:inline-flex; align-items:center; gap:6px; }
  .dot { width:9px; height:9px; border-radius:50%; display:inline-block; }
  section { margin-top:46px; }
  .sec-head { display:flex; align-items:baseline; gap:14px; margin-bottom:14px; }
  .sec-head h2 { font-size:24px; margin:0; }
  .sec-head .count { color:var(--dim); font-size:13px; }
  .bar { height:3px; border-radius:2px; flex:1; opacity:.5; }
  .warn { background:rgba(251,191,36,.10); border:1px solid #5c421c; color:#fbbf24;
          border-radius:9px; padding:10px 14px; margin-bottom:16px; font-size:13px; }
  .grid { display:grid; grid-template-columns:repeat(auto-fill,minmax(300px,1fr)); gap:16px; }
  .grid.boss-grid { grid-template-columns:repeat(auto-fill,minmax(360px,1fr)); }
  .card { background:linear-gradient(180deg,var(--panel),var(--panel2)); border:1px solid var(--line);
          border-radius:14px; overflow:hidden; display:flex; flex-direction:column;
          transition:transform .12s, border-color .12s, box-shadow .12s; }
  .card:hover { transform:translateY(-3px); border-color:#33486a; box-shadow:0 10px 30px -12px #000; }
  .card.elite { border-color:#3b2d52; } .card.elite:hover { border-color:var(--elite); }
  .card.boss { border-color:#42301b; } .card.boss:hover { border-color:var(--boss); }
  .thumb { height:150px; display:flex; align-items:center; justify-content:center;
           background:repeating-linear-gradient(45deg,#0c121b 0 10px,#0a0f17 10px 20px);
           border-bottom:1px solid var(--line); position:relative; }
  .boss-thumb { height:200px; }
  .thumb img { max-height:84%; max-width:80%; filter:drop-shadow(0 6px 14px rgba(0,0,0,.6)); }
  .noimg { color:#41506a; font-size:12px; }
  .body { padding:14px 16px 16px; display:flex; flex-direction:column; gap:8px; flex:1; }
  .head { display:flex; align-items:center; gap:8px; flex-wrap:wrap; }
  .head h3 { margin:0; font-size:17px; }
  .id { font-size:11px; color:var(--dim); background:#0c1119; padding:2px 7px; border-radius:5px; align-self:flex-start; }
  .note { margin:0; font-size:13px; color:var(--dim); }
  .enr { margin:0; font-size:12px; color:#fca15c; } .card.elite .enr { color:#c9a4f5; }
  .tag { font-size:11px; font-weight:700; padding:2px 9px; border-radius:20px; }
  .tg-melee { background:rgba(239,100,97,.16); color:var(--melee); }
  .tg-ranged { background:rgba(56,189,248,.16); color:var(--ranged); }
  .tg-tank { background:rgba(163,163,163,.18); color:#c9c9c9; }
  .tg-support { background:rgba(74,222,128,.16); color:var(--support); }
  .tg-suicide { background:rgba(251,191,36,.16); color:var(--suicide); }
  .phases { font-size:11px; font-weight:700; padding:2px 9px; border-radius:20px;
            background:rgba(249,115,22,.16); color:var(--boss); }
  .stats { display:grid; grid-template-columns:repeat(3,1fr); gap:1px; background:var(--line);
           border:1px solid var(--line); border-radius:9px; overflow:hidden; margin-top:4px; }
  .stat { background:var(--panel2); padding:8px 6px; text-align:center; display:flex; flex-direction:column; gap:1px; }
  .sv { font-size:16px; font-weight:700; color:#e8eef5; font-variant-numeric:tabular-nums; }
  .sl { font-size:10px; text-transform:uppercase; letter-spacing:.6px; color:var(--dim); }
  footer { margin-top:54px; padding-top:20px; border-top:1px solid var(--line);
           color:var(--dim); font-size:12.5px; line-height:1.7; }
  footer code { color:var(--acc2); }
  footer .fn { color:#fbbf24; }
"""


def build_page(key, cfg):
    enemies = load_csv(ENEMIES_CSV)
    bosses = load_csv(BOSSES_CSV)
    zone = cfg["zone"]
    sections_html = "\n".join(render_section(s, enemies, bosses, zone) for s in cfg["sections"])

    legend = []
    for s in cfg["sections"]:
        color = SECTION_STYLE[s["kind"]]["color"]
        legend.append(f'<span><i class="dot" style="background:{color}"></i>'
                      f'{esc(s["label"].split(" — ")[0].split(" (")[0])} · {len(s["ids"])}</span>')
    legend_html = "".join(legend)

    arena = cfg.get("live_arena", "")
    fns = "".join(f'<br>&bull; <span class="fn">{esc(f)}</span>' for f in cfg.get("footnotes", []))
    css = PAGE_CSS.replace("__ACCENT__", cfg.get("accent", "#2dd4bf"))
    return f"""<!DOCTYPE html>
<html lang="de"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{esc(cfg['title'])} — Bestiarium</title><style>{css}</style></head>
<body><div class="wrap">
  <header class="page">
    <a class="back" href="index.html">&larr; Deckblatt</a>
    <div class="kicker">{esc(cfg.get('subtitle','').split('·')[0].strip())} &middot; Meat Machine Cycle</div>
    <h1>{esc(cfg['title'])} — Bestiarium</h1>
    <p class="sub">Gegner der Zone <code>{esc(zone)}</code> — Kategorisierung nach dem Live-Arena-Script
    (was tatsächlich spawnt). Stats aus <code>data/enemies.csv</code> &amp; <code>data/bosses.csv</code>;
    Icons aus den <code>.tscn</code>-Scenes.</p>
    <div class="legend">{legend_html}
      <span style="margin-left:auto">Werte = Basis (vor Difficulty-Skalierung)</span>
    </div>
  </header>
{sections_html}
  <footer>
    <strong>Datenherkunft &amp; Diskrepanzen:</strong><br>
    &bull; Live-Arena: <code>{esc(arena)}</code> — definiert das tatsächliche Spawn-Verhalten.<br>
    &bull; HP/Schaden sind Basiswerte; im Spiel wird mit einem Difficulty-Multiplikator skaliert.{fns}<br>
    &bull; Generiert von <code>tools/gen_biome_bestiary.py</code>.
  </footer>
</div></body></html>"""


# ─────────────────────────── Deckblatt ───────────────────────────
def build_cover():
    enemies = load_csv(ENEMIES_CSV)
    bosses = load_csv(BOSSES_CSV)
    items = sorted(BIOMES.items(), key=lambda kv: kv[1].get("order", 99))
    cards = []
    for key, cfg in items:
        counts = {s["kind"]: len(s["ids"]) for s in cfg["sections"]}
        # Repräsentatives Sprite: erster Boss, sonst erster Trash
        boss_sec = next((s for s in cfg["sections"] if s["kind"] == "boss"), None)
        repr_ids = (boss_sec["ids"] if boss_sec else cfg["sections"][0]["ids"])
        repr_uri = None
        for rid in repr_ids:
            row = bosses.get(rid) or enemies.get(rid)
            if row:
                repr_uri, _ = resolve_sprite_b64(row, cfg["zone"])
                if repr_uri:
                    break
        thumb = (f'<img src="{repr_uri}" alt="">' if repr_uri else '<span class="noimg">—</span>')
        nflags = len(cfg.get("footnotes", []))
        # Bug-Badge nur bei "echten" Problemen (Heuristik: Wort BUG/verwaist/tot)
        sev = sum(1 for f in cfg.get("footnotes", [])
                  if re.search(r"BUG|verwaist|Phantom|tot|veraltet|Cross-zone", f, re.I))
        badge = f'<span class="flag">{sev} Hinweis{"e" if sev != 1 else ""}</span>' if sev else '<span class="ok">sauber</span>'
        chips = []
        for kind in ("trash", "elite", "boss"):
            if kind in counts:
                col = SECTION_STYLE[kind]["color"]
                lab = {"trash": "Trash", "elite": "Elite", "boss": "Boss"}[kind]
                chips.append(f'<span class="chip" style="--c:{col}">{counts[kind]} {lab}</span>')
        chips_html = "".join(chips)
        cards.append(f"""
    <a class="bcard" href="{key}_enemies.html" style="--acc:{cfg['accent']}">
      <div class="bthumb">{thumb}</div>
      <div class="bbody">
        <div class="bnum">Biom {cfg['order']:02d}</div>
        <h3>{esc(cfg['title'])}</h3>
        <p class="bsub">{esc(cfg.get('subtitle','').split('·',1)[-1].strip())}</p>
        <div class="chips">{chips_html}</div>
        <div class="bfoot">{badge}</div>
      </div>
    </a>""")
    cards_html = "\n".join(cards)
    total_trash = sum(len(s["ids"]) for c in BIOMES.values() for s in c["sections"] if s["kind"] == "trash")
    total_elite = sum(len(s["ids"]) for c in BIOMES.values() for s in c["sections"] if s["kind"] == "elite")
    total_boss = sum(len(s["ids"]) for c in BIOMES.values() for s in c["sections"] if s["kind"] == "boss")

    css = """
  * { box-sizing:border-box; }
  body { margin:0; background:
      radial-gradient(1400px 700px at 70% -10%, #122130 0%, transparent 60%),
      radial-gradient(1000px 600px at -10% 0%, #1a1430 0%, transparent 55%), #0a0e14;
    color:#cdd9e5; font:15px/1.5 "Segoe UI", system-ui, sans-serif; padding:48px 24px 90px; }
  .wrap { max-width:1180px; margin:0 auto; }
  .kicker { letter-spacing:4px; text-transform:uppercase; font-size:12px; color:#2dd4bf; font-weight:700; }
  h1 { font-size:46px; margin:8px 0 6px; font-weight:800;
       background:linear-gradient(90deg,#e2e8f0,#7dd3fc,#c084fc); -webkit-background-clip:text; background-clip:text; color:transparent; }
  .sub { color:#7e8ba0; max-width:720px; }
  .totals { display:flex; gap:26px; margin:22px 0 6px; flex-wrap:wrap; }
  .totals div { display:flex; flex-direction:column; }
  .totals .n { font-size:26px; font-weight:800; color:#e8eef5; }
  .totals .l { font-size:11px; text-transform:uppercase; letter-spacing:.7px; color:#7e8ba0; }
  .bgrid { display:grid; grid-template-columns:repeat(auto-fill,minmax(330px,1fr)); gap:18px; margin-top:30px; }
  .bcard { display:flex; gap:14px; text-decoration:none; color:inherit;
           background:linear-gradient(180deg,#121823,#0e141d); border:1px solid #1f2a3a;
           border-left:4px solid var(--acc); border-radius:14px; overflow:hidden; padding:14px;
           transition:transform .12s, border-color .12s, box-shadow .12s; }
  .bcard:hover { transform:translateY(-3px); box-shadow:0 14px 34px -14px #000; border-color:var(--acc); border-left-color:var(--acc); }
  .bthumb { flex:0 0 96px; height:96px; border-radius:10px; display:flex; align-items:center; justify-content:center;
            background:repeating-linear-gradient(45deg,#0c121b 0 10px,#0a0f17 10px 20px); border:1px solid #1f2a3a; }
  .bthumb img { max-height:84%; max-width:84%; filter:drop-shadow(0 5px 12px rgba(0,0,0,.6)); }
  .noimg { color:#41506a; }
  .bbody { display:flex; flex-direction:column; gap:5px; min-width:0; }
  .bnum { font-size:11px; letter-spacing:2px; text-transform:uppercase; color:var(--acc); font-weight:700; }
  .bbody h3 { margin:0; font-size:20px; }
  .bsub { margin:0; font-size:12px; color:#7e8ba0; }
  .chips { display:flex; gap:6px; flex-wrap:wrap; margin-top:4px; }
  .chip { font-size:11px; font-weight:700; padding:2px 8px; border-radius:20px;
          color:var(--c); background:color-mix(in srgb, var(--c) 16%, transparent); border:1px solid color-mix(in srgb, var(--c) 35%, transparent); }
  .bfoot { margin-top:5px; }
  .flag { font-size:11px; color:#fbbf24; background:rgba(251,191,36,.12); border:1px solid #5c421c; padding:2px 8px; border-radius:6px; }
  .ok { font-size:11px; color:#4ade80; background:rgba(74,222,128,.12); border:1px solid #2c5b38; padding:2px 8px; border-radius:6px; }
  footer { margin-top:50px; padding-top:20px; border-top:1px solid #1f2a3a; color:#7e8ba0; font-size:12.5px; line-height:1.7; }
  footer code { color:#38bdf8; }
"""
    return f"""<!DOCTYPE html>
<html lang="de"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Meat Machine Cycle — Bestiarium</title><style>{css}</style></head>
<body><div class="wrap">
  <div class="kicker">Bestiarium &middot; 9 Biome</div>
  <h1>Meat Machine Cycle</h1>
  <p class="sub">Gegner-Übersicht aller Biome — Trash, Elite und Bosse. Kategorisierung nach dem
  jeweiligen Live-Arena-Script (was wirklich spawnt), nicht nach der CSV-Zone. Klick auf ein Biom.</p>
  <div class="totals">
    <div><span class="n">9</span><span class="l">Biome</span></div>
    <div><span class="n">{total_trash}</span><span class="l">Trash</span></div>
    <div><span class="n">{total_elite}</span><span class="l">Elite</span></div>
    <div><span class="n">{total_boss}</span><span class="l">Bosse</span></div>
  </div>
  <div class="bgrid">{cards_html}
  </div>
  <footer>
    &bull; "Hinweise"-Badge = dokumentierte Diskrepanzen (verwaiste CSV-Einträge, Cross-Zone-Spawns, Arena-Bugs) — Details je Biom-Seite.<br>
    &bull; Generiert von <code>tools/gen_biome_bestiary.py --all</code> · Quelle: <code>data/enemies.csv</code>, <code>data/bosses.csv</code>, Live-Arena-Scripts.
  </footer>
</div></body></html>"""


# ─────────────────── Standalone-Bundle (eine Datei) ───────────────────
BUNDLE_CSS = """
  .topnav { position:sticky; top:0; z-index:50; backdrop-filter:blur(8px);
            background:rgba(10,14,20,.86); border-bottom:1px solid var(--line);
            display:flex; align-items:center; gap:12px; flex-wrap:wrap;
            padding:10px 18px; margin:-40px -24px 0; }
  .topnav .brand { font-weight:800; color:#e8eef5; letter-spacing:.5px; }
  .topnav nav { display:flex; gap:6px; flex-wrap:wrap; }
  .navchip { font-size:11px; font-weight:700; text-decoration:none; padding:3px 9px; border-radius:20px;
             color:var(--c); background:color-mix(in srgb, var(--c) 14%, transparent);
             border:1px solid color-mix(in srgb, var(--c) 32%, transparent); }
  .navchip:hover { background:color-mix(in srgb, var(--c) 26%, transparent); }
  #top { margin-top:30px; }
  .totals { display:flex; gap:26px; margin:18px 0 4px; flex-wrap:wrap; }
  .totals div { display:flex; flex-direction:column; }
  .totals .n { font-size:26px; font-weight:800; color:#e8eef5; }
  .totals .l { font-size:11px; text-transform:uppercase; letter-spacing:.7px; color:var(--dim); }
  .index { display:grid; grid-template-columns:repeat(auto-fill,minmax(330px,1fr)); gap:8px; margin-top:18px; }
  .irow { display:flex; align-items:center; gap:9px; text-decoration:none; color:var(--txt);
          background:linear-gradient(180deg,var(--panel),var(--panel2)); border:1px solid var(--line);
          border-radius:10px; padding:9px 12px; font-size:14px; }
  .irow:hover { border-color:#33486a; }
  .irow .idot { width:9px; height:9px; border-radius:50%; flex:0 0 auto; }
  .irow .imeta { margin-left:auto; color:var(--dim); font-size:12px; }
  .biome { scroll-margin-top:64px; margin-top:54px; padding-top:8px; border-top:1px dashed var(--line); }
  .biome-head { display:flex; align-items:baseline; gap:12px; flex-wrap:wrap; border-left:4px solid var(--acc);
                padding:6px 0 6px 14px; margin:18px 0 4px; }
  .biome-head .bn { font-size:11px; letter-spacing:2px; text-transform:uppercase; color:var(--acc); font-weight:700; }
  .biome-head h2 { margin:0; font-size:28px; }
  .biome-head .bsub { color:var(--dim); font-size:12.5px; }
  .biome-head .totop { margin-left:auto; font-size:12px; color:var(--acc); text-decoration:none; }
  .biome .fn { margin:14px 0 0; padding-left:18px; color:#fbbf24; font-size:12.5px; line-height:1.6; }
  .biome section { margin-top:26px; }
"""


def build_bundle():
    enemies = load_csv(ENEMIES_CSV)
    bosses = load_csv(BOSSES_CSV)
    items = sorted(BIOMES.items(), key=lambda kv: kv[1].get("order", 99))

    nav = "".join(
        f'<a class="navchip" href="#b{c["order"]:02d}" style="--c:{c["accent"]}">'
        f'{c["order"]:02d} {esc(c["title"])}</a>' for _, c in items)

    idx_rows = []
    for _, c in items:
        counts = {s["kind"]: len(s["ids"]) for s in c["sections"]}
        chips = " · ".join(f'{counts[k]} {lbl}' for k, lbl in
                           (("trash", "Trash"), ("elite", "Elite"), ("boss", "Boss")) if k in counts)
        idx_rows.append(
            f'<a class="irow" href="#b{c["order"]:02d}"><span class="idot" style="background:{c["accent"]}"></span>'
            f'<b>Biom {c["order"]:02d}</b>&nbsp;{esc(c["title"])}<span class="imeta">{chips}</span></a>')
    idx_html = "".join(idx_rows)

    blocks = []
    for _, c in items:
        secs = "\n".join(render_section(s, enemies, bosses, c["zone"]) for s in c["sections"])
        fn = "".join(f"<li>{esc(f)}</li>" for f in c.get("footnotes", []))
        fn_html = f'<ul class="fn">{fn}</ul>' if fn else ""
        blocks.append(f"""
  <section id="b{c['order']:02d}" class="biome" style="--acc:{c['accent']}">
    <div class="biome-head">
      <span class="bn">Biom {c['order']:02d}</span>
      <h2>{esc(c['title'])}</h2>
      <span class="bsub">{esc(c.get('subtitle',''))}</span>
      <a class="totop" href="#top">&uarr; Übersicht</a>
    </div>
    {secs}
    {fn_html}
  </section>""")

    t_trash = sum(len(s["ids"]) for c in BIOMES.values() for s in c["sections"] if s["kind"] == "trash")
    t_elite = sum(len(s["ids"]) for c in BIOMES.values() for s in c["sections"] if s["kind"] == "elite")
    t_boss = sum(len(s["ids"]) for c in BIOMES.values() for s in c["sections"] if s["kind"] == "boss")
    css = PAGE_CSS.replace("__ACCENT__", "#2dd4bf") + BUNDLE_CSS
    return f"""<!DOCTYPE html>
<html lang="de"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Meat Machine Cycle — Bestiarium</title><style>{css}</style></head>
<body><div class="wrap">
  <div class="topnav">
    <span class="brand">MMC · Bestiarium</span>
    <nav><a class="navchip" href="#top" style="--c:#7e8ba0">Übersicht</a>{nav}</nav>
  </div>

  <section id="top">
    <div class="kicker">Bestiarium &middot; 9 Biome &middot; eine Datei</div>
    <h1>Meat Machine Cycle</h1>
    <p class="sub">Gegner-Übersicht aller Biome — Trash, Elite und Bosse. Kategorisierung nach dem
    jeweiligen Live-Arena-Script (was wirklich spawnt). Alles in dieser einen Datei, offline nutzbar.</p>
    <div class="totals">
      <div><span class="n">9</span><span class="l">Biome</span></div>
      <div><span class="n">{t_trash}</span><span class="l">Trash</span></div>
      <div><span class="n">{t_elite}</span><span class="l">Elite</span></div>
      <div><span class="n">{t_boss}</span><span class="l">Bosse</span></div>
    </div>
    <div class="index">{idx_html}</div>
  </section>
{''.join(blocks)}
  <footer>
    &bull; Stats aus <code>data/enemies.csv</code> &amp; <code>data/bosses.csv</code>; Sprites aus den
    <code>.tscn</code>-Scenes (Grid-Sheets auf den jeweiligen Frame gecroppt). &bull; Gelbe Fußnoten =
    dokumentierte Diskrepanzen (verwaiste Einträge / Cross-Zone / Bugs). &bull; Generiert von
    <code>tools/gen_biome_bestiary.py --bundle</code>.
  </footer>
</div></body></html>"""


# ─────────────────────────── Auto / CLI ───────────────────────────
def auto_config(zone, title=None):
    enemies = load_csv(ENEMIES_CSV)
    bosses = load_csv(BOSSES_CSV)
    trash_ids = [e for e, r in enemies.items() if r.get("zone") == zone]
    boss_ids = [e for e, r in bosses.items() if r.get("zone") == zone]
    secs = []
    if trash_ids:
        secs.append({"kind": "trash", "label": "Trash-Mobs",
                     "desc": f"{len(trash_ids)} (Auto-Listing — UNGEPRÜFT gg. Live-Arena)", "ids": trash_ids})
    if boss_ids:
        secs.append({"kind": "boss", "label": "Bosse",
                     "desc": f"{len(boss_ids)} (Auto-Listing — UNGEPRÜFT)", "ids": boss_ids})
    return {"order": 0, "zone": zone, "title": title or zone, "subtitle": f"Auto-Listing · {zone}",
            "accent": "#2dd4bf", "sections": secs,
            "footnotes": ["Auto-Modus: rohes CSV-Listing nach zone-Spalte — NICHT gegen das Live-Arena-Script geprüft."]}


def write_page(key, cfg):
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    out = OUT_DIR / f"{key}_enemies.html"
    out.write_text(build_page(key, cfg), encoding="utf-8")
    total = sum(len(s["ids"]) for s in cfg["sections"])
    print(f"  {out.name:32} {out.stat().st_size/1024:6.0f} KB  {total:3d} Gegner")


def write_cover():
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    out = OUT_DIR / "index.html"
    out.write_text(build_cover(), encoding="utf-8")
    print(f"  {out.name:32} {out.stat().st_size/1024:6.0f} KB  (Deckblatt)")


def write_bundle():
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    out = OUT_DIR / "MMC_Bestiarium.html"
    out.write_text(build_bundle(), encoding="utf-8")
    print(f"  {out.name:32} {out.stat().st_size/1024:6.0f} KB  (Standalone — 1 Datei)")


def main(argv):
    if len(argv) < 2 or argv[1] == "--list":
        print("Biome:")
        for k, c in sorted(BIOMES.items(), key=lambda kv: kv[1].get("order", 99)):
            print(f"  {c.get('order',0):02d}  {k:22} {c['title']}")
        print("\n--all | --cover | --auto <zone> [Titel]")
        return 0
    if argv[1] == "--all":
        print("Generiere alle Biome + Deckblatt + Standalone-Bundle:")
        for k, c in sorted(BIOMES.items(), key=lambda kv: kv[1].get("order", 99)):
            write_page(k, c)
        write_cover()
        write_bundle()
        return 0
    if argv[1] == "--cover":
        write_cover()
        return 0
    if argv[1] == "--bundle":
        write_bundle()
        return 0
    if argv[1] == "--auto":
        if len(argv) < 3:
            sys.stderr.write("Zone fehlt.\n")
            return 2
        write_page(argv[2], auto_config(argv[2], argv[3] if len(argv) > 3 else None))
        return 0
    key = argv[1]
    if key not in BIOMES:
        sys.stderr.write(f"Unbekanntes Biom '{key}'. --list zeigt verfügbare.\n")
        return 2
    write_page(key, BIOMES[key])
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
