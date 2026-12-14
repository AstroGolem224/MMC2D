# Manuelle QA-Checkliste: Save-Management-Menü (2026-06-04)

Interaktive Verifikation (Desktop-Session, da nativer FileDialog + visuelle Platzierung).
Spiel starten → Hauptmenü.

## Einstieg
- [ ] Textlink „SAVE-VERWALTUNG" ist unten rechts sichtbar.
- [ ] Bei vorhandenem Best-Run-Panel überlappt der Link es nicht.
- [ ] Hover/Fokus färbt den Link cyan; Klick öffnet das Save-Panel (Overlay).

## Export
- [ ] „SPIELSTAND EXPORTIEREN" öffnet einen nativen Datei-Speichern-Dialog.
- [ ] Vorgeschlagener Dateiname `mmc_save_<timestamp>.mmcsave`, Filter `*.mmcsave`.
- [ ] Nach Speichern: Status „Spielstand exportiert." (grün); Datei liegt am Zielort.
- [ ] Dialog abbrechen → keine Aktion, kein Fehler.

## Reset
- [ ] „SPIELSTAND ZURÜCKSETZEN" zeigt einen Bestätigungsdialog.
- [ ] Abbrechen → nichts passiert. Bestätigen → Status „Spielstand zurückgesetzt."
- [ ] Nach Schließen des Panels zeigt das Menü MeatCoins = 0.

## Import (Round-Trip)
- [ ] „SPIELSTAND IMPORTIEREN" öffnet nativen Öffnen-Dialog (Filter `*.mmcsave`).
- [ ] Nach Auswahl erscheint ein Bestätigungsdialog; Bestätigen importiert.
- [ ] Status „Spielstand importiert."; die zuvor exportierten Werte sind wiederhergestellt
      (MeatCoins/Unlocks nach Menü-Reload korrekt).
- [ ] Dialog/Confirm abbrechen → keine Änderung.

## Robustheit (Fehlerpfade)
- [ ] Import einer beliebigen Nicht-`.mmcsave` (z.B. .txt umbenannt) → „Keine gültige
      MMC-Spielstanddatei." Aktiver Save unverändert.
- [ ] Import einer manuell beschädigten `.mmcsave` (ein Zeichen im Payload geändert) →
      „Datei beschädigt — Import abgelehnt."
- [ ] ESC im Panel schließt es.

## Integrations-Sequenz (Akzeptanz)
- [ ] Export → Reset (Coins 0) → Spiel neu starten → Import stellt den Stand wieder her.

---
Automatisiert bereits grün (kein manueller Schritt nötig):
`bash tests/run_all.sh` (enthält die Save-Logik-Suite, 19/19) sowie
`godot --headless --path . res://tests/save_management/e2e_driver.tscn` (E2E 6/6).
