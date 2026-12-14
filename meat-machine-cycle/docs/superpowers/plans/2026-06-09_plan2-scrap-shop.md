# Scrap-Shop Implementation Plan (Plan 2 von 2)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Am Biom-Ende kauft der Spieler gefundene Powerups mit der Run-Währung **Scrap** (Preis nach Rarity) statt sie gratis über Slot-Kapazität zu behalten; Scrap-Kontostand im Shop + In-Game-HUD sichtbar.

**Architecture:** Umbau von `post_biome_selection_controller.gd` (Slot-System → Scrap-Kauf). Zentrale Rarity→Preis-Map in neuer `ScrapShopCatalog`. Scrap = `RunManager.scrap` (existiert, persistiert über Arenen, Reset bei Tod). HUD-Chip in `hud/MMCHud.gd`.

**Tech Stack:** Godot 4.6 / GDScript. Branch `feat/run-economy-drops` (Fortsetzung von Plan 1).

**Voraussetzung-Kontext (verifiziert):**
- `post_biome_selection_controller.gd` (522 Z.): `enum SlotType`, `SLOT_CAPACITY`, `_selection`, `_build_pool()` (dedup aus `RunManager.biome_drops`), `_toggle_card(ud)` (Slot-gated), `_build_pool_section()` (rendert je `ud` einen Button mit Rarity-Farbe `_rarity_color(ud.rarity)`, Name, und `_slot_type_name`-Label), `_on_weiter_pressed()` (behält `_selection`, löscht nicht-behaltene aus `RunManager.applied_upgrade_ids`, `biome_drops.clear()`, Szene→event_room). Rarity-Farben: `C_COMMON/C_RARE/C_EPIC/C_SPECIAL`. `_rarity_name(rarity)`.
- `UpgradeData.Rarity { COMMON,UNCOMMON,RARE,EPIC,LEGENDARY,CURSED,UNIQUE }`.
- `RunManager.scrap` (int), `EventBus.scrap_gained(amount)`.
- `hud/MMCHud.gd`: Stats-Chips unter `Root/StatsRow/`, `_style_stats_chips()`.

---

## Preis-Map (entschieden)
`COMMON=5 · UNCOMMON=10 · RARE=15 · EPIC=30 · LEGENDARY=50 · CURSED=33 · UNIQUE=50`

---

## Task 1: ScrapShopCatalog (Rarity→Preis)

**Files:** Create `scripts/core/scrap_shop_catalog.gd`; Test `tests/features/test_scrap_shop_catalog.gd`.

- [ ] **Step 1: Failing test** `tests/features/test_scrap_shop_catalog.gd`
```gdscript
extends RefCounted
const Cat = preload("res://scripts/core/scrap_shop_catalog.gd")
func run() -> Dictionary:
	var f: Array[String] = []; var p := 0
	var want := {0:5, 1:10, 2:15, 3:30, 4:50, 5:33, 6:50}  # COMMON..UNIQUE
	for r in want:
		if Cat.price_for_rarity(r) == want[r]: p += 1
		else: f.append("price[%d]=%d, want %d" % [r, Cat.price_for_rarity(r), want[r]])
	return {"passed": p, "failed": f.size(), "failures": f}
```
Registriere in `tests/features/run_tests.gd`. Inline-Harness (temp SceneTree-Skript) ausführen → FAIL.

- [ ] **Step 2: Implementierung** `scripts/core/scrap_shop_catalog.gd`
```gdscript
class_name ScrapShopCatalog
extends RefCounted
## Rarity → Scrap-Preis für den Biom-Ende-Shop.

const PRICES: Dictionary = {
	UpgradeData.Rarity.COMMON: 5,
	UpgradeData.Rarity.UNCOMMON: 10,
	UpgradeData.Rarity.RARE: 15,
	UpgradeData.Rarity.EPIC: 30,
	UpgradeData.Rarity.LEGENDARY: 50,
	UpgradeData.Rarity.CURSED: 33,
	UpgradeData.Rarity.UNIQUE: 50,
}

static func price_for_rarity(rarity: int) -> int:
	return int(PRICES.get(rarity, 5))
```
- [ ] **Step 3: PASS** (7/7). Editor-Compile `OK`.
- [ ] **Step 4: Commit** `feat(shop): ScrapShopCatalog (Rarity→Preis)` + Co-Authored-By.

---

## Task 2: post_biome — Slot-System → Scrap-Kauf

**Files:** Modify `scripts/ui/post_biome_selection_controller.gd`.

Verhalten neu: Jede gefundene Powerup-Karte zeigt **Preis nach Rarity** statt Slot-Typ. Klick = Kauf, wenn `RunManager.scrap >= preis` und noch nicht gekauft → Scrap abziehen, Karte als „GEKAUFT" markieren, `_bought` Set + `applied_upgrade_ids` behalten. Scrap-Kontostand oben, live. WEITER behält nur gekaufte.

- [ ] **Step 1:** Header-State umbauen — ersetze `_selection`/Slot-Logik durch:
```gdscript
var _bought: Dictionary = {}        # upgrade_id -> true
var _scrap_label: Label = null
var _card_price_labels: Dictionary = {}  # upgrade_id -> Label (für Disable-Style)
```
Slot-Konstanten/`get_slot_type`/`_has_slot_capacity`/`_refresh_slot_labels`/`_build_slots_section`/`_slot_*` können entfernt werden (oder ungenutzt lassen — bevorzugt entfernen für Klarheit, da der UI-Pfad sie nicht mehr ruft).

- [ ] **Step 2:** `_build_ui()` — Slots-Sektion-Aufruf entfernen; **Scrap-Balance-Header** ergänzen (vor der Pool-Sektion):
```gdscript
_scrap_label = _lbl("SCRAP: %d" % _current_scrap(), 28, C_EPIC)
content.add_child(_scrap_label)
```
mit Helfer:
```gdscript
func _current_scrap() -> int:
	return RunManager.scrap if RunManager else 0
```

- [ ] **Step 3:** `_build_pool_section()` — ersetze das `_slot_type_name`-Label (Z.400-404) durch ein **Preis-Label**, und den Button-Connect durch `_buy_card`:
```gdscript
	var price := ScrapShopCatalog.price_for_rarity(ud.rarity)
	var p_lbl := _lbl("%d SCRAP" % price, 18, rarity_col)
	p_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(p_lbl)
	_card_price_labels[ud.upgrade_id] = p_lbl
	btn.pressed.connect(_buy_card.bind(ud))
	_card_buttons[ud.upgrade_id] = btn
```

- [ ] **Step 4:** Kauf-Logik:
```gdscript
func _buy_card(ud: UpgradeData) -> void:
	if _bought.has(ud.upgrade_id):
		return
	var price := ScrapShopCatalog.price_for_rarity(ud.rarity)
	if not RunManager or RunManager.scrap < price:
		if SFX: SFX.play("menu_back", -5.0)  # nicht genug
		return
	RunManager.scrap -= price
	if EventBus: EventBus.scrap_gained.emit(0)  # HUD-Refresh-Trigger (Wert schon geändert)
	_bought[ud.upgrade_id] = true
	if SFX: SFX.play("menu_select", -5.0)
	_mark_card_bought(ud.upgrade_id)
	if _scrap_label: _scrap_label.text = "SCRAP: %d" % _current_scrap()

func _mark_card_bought(uid: StringName) -> void:
	var btn: Button = _card_buttons.get(uid)
	if btn:
		btn.disabled = true
		btn.modulate = Color(0.6, 1.0, 0.6, 1.0)
	var pl: Label = _card_price_labels.get(uid)
	if pl: pl.text = "GEKAUFT ✓"
```
> Hinweis: `EventBus.scrap_gained.emit(0)` ist nur ein HUD-Refresh-Ping (Task 3 liest `RunManager.scrap` direkt). Alternativ ein dediziertes Signal `scrap_changed` einführen — falls vorhanden bevorzugen; sonst genügt der 0-Ping.

- [ ] **Step 5:** `_on_weiter_pressed()` — Keep-Logik auf `_bought` umstellen:
```gdscript
	if RunManager:
		for ud: UpgradeData in RunManager.biome_drops:
			if not _bought.has(ud.upgrade_id):
				RunManager.applied_upgrade_ids.erase(ud.upgrade_id)
		if not _weapon_to_forget.is_empty():
			RunManager.saved_weapon_ids.erase(_weapon_to_forget)
		RunManager.biome_drops.clear()
```
(Rest — Szenenwechsel — unverändert.)

- [ ] **Step 6:** `_ready()` — `_selection`-Init entfernen; sicherstellen, dass `_build_pool()` + `_build_ui()` laufen.

- [ ] **Step 7: Verify** — Editor-Compile `OK`. Headless-Scene-Load von `scenes/ui/post_biome_selection.tscn`: lädt fehlerfrei, kein Slot-Code-Pfad mehr aktiv. Falls ein bestehender Unit-Test `get_slot_type` o.ä. prüft (`test_biome_drops`/post_biome-Test) → an neues Verhalten anpassen oder entfernen.

- [ ] **Step 8: Commit** `feat(shop): post_biome Slot-System -> Scrap-Kauf nach Rarity` + Co-Authored-By.

---

## Task 3: Scrap-Chip im In-Game-HUD

**Files:** Modify `hud/MMCHud.gd` (+ ggf. HUD-Szene, falls Chips als Szenen-Nodes statt Code).

- [ ] **Step 1:** Untersuchen wie ein Stats-Chip erzeugt wird (`_style_stats_chips`, die `%Elapsed/%Kills/...`-Struktur `Root/StatsRow/X/VB/{L,V,S}`). Einen neuen Chip „SCRAP" analog anlegen (Code oder Szene, dem bestehenden Muster folgend — NICHT neu erfinden).
- [ ] **Step 2:** Wert binden: bei `_ready`/Szenen-Eintritt `RunManager.scrap` setzen; Handler auf `EventBus.scrap_gained` → Label auf `str(RunManager.scrap)` aktualisieren (Wert wird in RunManager schon addiert; HUD liest ihn).
```gdscript
func _on_scrap_changed(_amount: int) -> void:
	if _scrap_value_label and RunManager:
		_scrap_value_label.text = str(RunManager.scrap)
```
verbinden via dem bestehenden `_connect_event_bus_signal(&"scrap_gained", _on_scrap_changed)`-Muster.
- [ ] **Step 3: Verify** — Editor-Compile `OK`; Headless-HUD-Load fehlerfrei.
- [ ] **Step 4: Commit** `feat(hud): Scrap-Anzeige am HUD-Rand` + Co-Authored-By.

---

## Task 4: Integration

- [ ] **Step 1:** Run bis Biom-Ende (`godot --path . res://scenes/arenas/main_kantine.tscn`): HUD zeigt Scrap live; am Biom-Ende Shop mit Preisen unter den Karten + Scrap-Balance; Kauf zieht Scrap ab, Karte „GEKAUFT", nicht genug Scrap → kein Kauf; WEITER behält nur gekaufte; gekaufte Upgrades wirken in nächster Arena (über `applied_upgrade_ids`/`restore_upgrades`); bei Tod ist Scrap weg (RunManager-Reset).
- [ ] **Step 2:** `bash tests/run_all.sh` bzw. Feature-Runner grün (alte post_biome/biome_drops-Tests an neues Verhalten angepasst).
- [ ] **Step 3:** Final-Review-Subagent über den ganzen Plan-2-Diff; dann `superpowers:finishing-a-development-branch` (Plan 1+2 zusammen mergen).

---

## Risiken / Offen
- Bestehende Tests (`test_biome_drops`, evtl. post_biome-Slot-Test) prüfen das alte Slot-Verhalten → müssen angepasst/entfernt werden (Task 2 Step 7).
- HUD-Chip: ob Chips Code- oder Szenen-basiert sind, erst in `MMCHud.gd`/HUD-Szene prüfen (Task 3 Step 1) — Muster folgen, nicht neu bauen.
- `scrap_gained.emit(0)` als Refresh-Ping ist ein Hack; sauberer wäre ein `scrap_changed`-Signal in EventBus — beim Umsetzen prüfen, ob es das schon gibt.
- „Pay to keep": Upgrades sind im Biom bereits aktiv (beim Finden angewandt); der Shop entscheidet, welche man BEHÄLT (nicht-gekaufte werden am WEITER aus `applied_upgrade_ids` entfernt). Das ist die minimal-invasive Umsetzung von „gefundene Powerups kaufen".
