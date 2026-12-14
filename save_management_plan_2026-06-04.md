# Implementierungs-Plan: Save-Management-Menü (MMC)

**Datum**: 2026-06-04 · **Branch**: `feat/save-management-2026-06-04` · **PMTool-Epic**: `0a3c17ac-555a-4f66-91cf-9af688c199c2`
**Design-Doc**: `/home/itiger013/Dokumente/UMBRA-Notes/DDs/MMC/save_management_design_2026-06-04.md`

Reihenfolge: Logik vor UI, TDD. T1+T2 teilen sich `meta_progression.gd` (sequenziell). T3–T6 bauen auf T1/T2 auf.

---

### [SAVE-T1] SaveManager-API: reset_save / export_save / import_save · Phase: Logik · Aufwand: M · Abhängt von: –
**Ziel**: Öffentliche API + Signale + Result-Enums in `MetaProgression`, headless testbar.
**Betroffene Dateien**: `scripts/core/meta_progression.gd` (ändern)
**Umsetzung**:
1. Konstanten (`EXPORT_MAGIC`, `EXPORT_FORMAT_VERSION`, `EXPORT_SECTION`, `PREIMPORT_BACKUP_PATH`, `PRERESET_BACKUP_PATH`), Enums (`ExportResult`, `ImportResult`), Signale (`save_exported/…_failed`, `save_imported/…_failed`, `save_was_reset`).
2. `export_save(target_path) -> int`, `import_save(source_path) -> int`, `reset_save() -> void` (Auto-Backup + bestehendes `reset_progression()`).
3. Reine Kernfunktionen `build_export_text()`, `parse_import(text) -> Dictionary`, Helfer `_copy_file`, `_write_payload_atomic`.
**Tests (TDD zuerst)**: `tests/save_management/test_save_transfer.gd` — Round-Trip, Reset, Auto-Backup. Lauf: `godot --headless --path . --script res://tests/save_management/run_tests.gd`.
**Akzeptanzkriterium**: Round-Trip verlustfrei; `reset_save()` setzt Coins=0/Klaus bleibt + Pre-Reset-Backup; Suite grün.
**Rollback**: `git checkout -- scripts/core/meta_progression.gd`; Branch verwerfen.
**PMTool-Task-ID**: (Phase 4)

### [SAVE-T2] Datei-Format & Integritäts-Check · Phase: Logik · Aufwand: M · Abhängt von: T1
**Ziel**: `[mmc_export]`-Header, Zwei-Ebenen-Checksum, Magic- & Version-Gate, robuste Ablehnung.
**Betroffene Dateien**: `scripts/core/meta_progression.gd` (ändern), `tests/save_management/test_save_format.gd` (neu)
**Umsetzung**:
1. `build_export_text()`: Payload via `_build_save_config().encode_to_text()`, `payload_checksum=str(text.hash())`, `[mmc_export]`-Sektion anhängen.
2. `parse_import()`: Magic → Version-Gate (`> CURRENT_SAVE_VERSION` ⇒ `VERSION_TOO_NEW`) → Payload-Checksum (`erase_section` + re-encode) → `verify_save_integrity()`.
3. Klare Result-Codes je Fehlerfall, kein Crash.
**Tests (TDD zuerst)**: Korruption→`CHECKSUM_MISMATCH`, kein Magic→`BAD_MAGIC`, neuere Version→`VERSION_TOO_NEW`, aufgeblähte Coins→`INTEGRITY_FAILED`, Idempotenz.
**Akzeptanzkriterium**: Alle 5 Ablehnungs-Fälle + Idempotenz grün; gültige Datei importiert sauber.
**Rollback**: wie T1.
**PMTool-Task-ID**: (Phase 4)

### [SAVE-T3] UI: Textlink im Hauptmenü (unten rechts) · Phase: UI · Aufwand: S · Abhängt von: –
**Ziel**: `SaveMgmtLink` (LinkButton) unten rechts, öffnet Panel; Best-Run-Panel um Linkzeile freistellen.
**Betroffene Dateien**: `scenes/ui/main_menu.tscn` (ändern), `scripts/ui/main_menu_controller.gd` (ändern), `scripts/core/loc.gd` (Key `MENU_SAVE_MGMT`).
**Umsetzung**: 1. LinkButton-Node bottom-right in .tscn. 2. `_build_best_run_panel` `offset_bottom` -12→-40. 3. `pressed`→`_on_save_mgmt_pressed()` instanziert Panel in `_ui_root`; Loc-Key (grep vor Insert!). 4. SFX-Wiring.
**Tests**: Headless-Smoke (Scene lädt, Node vorhanden) + manuell sichtbar.
**Akzeptanzkriterium**: Link unten rechts sichtbar, Klick öffnet Panel, kein Layout-Clash mit Best-Run-Panel.
**Rollback**: `git checkout --` der 3 Dateien.
**PMTool-Task-ID**: (Phase 4)

### [SAVE-T4] UI: Save-Panel mit 3 Aktionen + Signal-Verdrahtung · Phase: UI · Aufwand: M · Abhängt von: T1, T3
**Ziel**: Overlay-Panel (Reset/Export/Import/Zurück) + Status-Label, an MetaProgression-Signale gebunden.
**Betroffene Dateien**: `scenes/ui/save_management_panel.tscn` (neu), `scripts/ui/save_management_controller.gd` (neu), `loc.gd` (Keys).
**Umsetzung**: Backdrop+PanelContainer+VBox; 3 Aktions-Buttons + Zurück; Status-Label; Signale verbinden; `closed`-Signal → Menü refresht Coins.
**Tests**: Headless-Smoke (Scene instanziierbar) + manuell.
**Akzeptanzkriterium**: Panel öffnet/schließt, 3 Buttons vorhanden, Status-Label reagiert auf Signale.
**Rollback**: neue Dateien löschen, loc.gd revert.
**PMTool-Task-ID**: (Phase 4)

### [SAVE-T5] Dialoge: Confirmation + FileDialog + Feedback · Phase: UI · Aufwand: M · Abhängt von: T4
**Ziel**: ConfirmationDialog (Reset/Import), nativer FileDialog (Export/Import), farbcodiertes Feedback.
**Betroffene Dateien**: `scripts/ui/save_management_controller.gd` (ändern), `save_management_panel.tscn` (Dialog-Nodes), `loc.gd`.
**Umsetzung**: FileDialog (`use_native_dialog`, Filter `*.mmcsave`, Default-Filename mit Timestamp); ConfirmationDialogs; Result-Code→Loc-Meldung; `canceled` ohne Effekt.
**Tests**: manuell (native Dialoge nicht headless prüfbar) + Code-Review der Verdrahtung.
**Akzeptanzkriterium**: Export schreibt Datei; Import nach Bestätigung; Abbruch ohne Effekt; jede Result-Meldung erscheint korrekt.
**Rollback**: wie T4.
**PMTool-Task-ID**: (Phase 4)

### [SAVE-T6] Edge-Cases & Härtung · Phase: Logik/UI · Aufwand: S · Abhängt von: T1–T5
**Ziel**: Alle Fehlerpfade aus Design §6 abgedeckt + verifiziert.
**Betroffene Dateien**: `meta_progression.gd`, `save_management_controller.gd`, Tests.
**Umsetzung**: kein Save→Export ok; Rollback bei post-Import-Integrity-Fail; Schreibrechte-Fail→Save unangetastet; Doppelklick-Schutz.
**Tests**: Edge-Case-Asserts in Suite grün.
**Akzeptanzkriterium**: Design-§6-Tabelle vollständig abgedeckt, Suite grün.
**Rollback**: per Datei.
**PMTool-Task-ID**: (Phase 4)

### [SAVE-T7] Manuelle Test-Checkliste & Doku · Phase: Doku · Aufwand: S · Abhängt von: T1–T6
**Ziel**: Checkliste abarbeiten, README/Changelog-Notiz, Verifikations-Log.
**Betroffene Dateien**: `docs/` bzw. Changelog, `.audit/2026-06-04/`.
**Umsetzung**: Integrations-Check end-to-end; Verifikations-Log ablegen.
**Akzeptanzkriterium**: Checkliste abgehakt, Logs vorhanden.
**PMTool-Task-ID**: (Phase 4)

---

## Verifikations-Kommando (gesamt)
```bash
cd meat-machine-cycle
godot --headless --import --path . >/tmp/mmc_import.log 2>&1
godot --headless --path . --script res://tests/save_management/run_tests.gd
```
