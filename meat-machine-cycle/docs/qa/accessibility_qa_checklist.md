# Onboarding- & Accessibility-QA — P5.4 (Abschluss-Gate) — <DATUM>

> Manuelle Checkliste. Pro Punkt: ✅ ok / ⚠️ Problem (→ Folge-Task) / – n/a.
> Tester / Build / Hardware: __________

## 1. First-Run ohne Vorwissen (frischer Save)
> Save vorher sichern/löschen: `user://` Save-Datei beiseitelegen.
- [ ] Epilepsie-Warnung erscheint und ist lesbar/bestätigbar
- [ ] Title-Screen verständlich (Start klar)
- [ ] Tutorial-Overlay erscheint im ersten Run und erklärt Steuerung
- [ ] Map/Routenwahl verständlich
- [ ] Upgrade-Auswahl verständlich (Texte klar, Rarity erkennbar)
- [ ] Shop verständlich (Preise = Abbuchung; Artefakte 750/875/1125/1250 — P1.1)
- [ ] Difficulty-Namen verständlich (Intern/Analyst/Manager/Exec)

## 2. Eingabe / Navigation
- [ ] Tastatur: alle Aktionen erreichbar
- [ ] Controller: Menüs + Gameplay bedienbar
- [ ] Fokus-Navigation (Tab/Stick) sichtbar + logisch

## 3. Accessibility-Optionen wirken (Optionen → Accessibility)
- [ ] **Reduced Motion** Toggle vorhanden, persistiert nach Neustart (P1.3)
  - [ ] Shake aus · Hit-Freeze/Slow-Mo aus · Vollbild-Blitze gedämpft (Alpha-Cap 0.20)
- [ ] **Screen Shake aus** wirkt
- [ ] **Colorblind-Modi** (off/deut/prot/trit) sichtbar wirksam
- [ ] **Gore-Modi** (splatter/classic/off) wirksam

## 4. FX-Lesbarkeit unter Reduced Motion (Pflicht: Cloud-Boss P1 + P3)
- [ ] Normaler Raum: Treffer/Feedback bleibt lesbar
- [ ] **Cloud-Boss Phase 1:** keine ungefilterten Vollbild-Blitze; Attack-Telegraph bleibt erkennbar
- [ ] **Cloud-Boss Phase 3:** dito
- [ ] CEO-Mech / Kantine-Boss: Flashes gedämpft, Angriffe lesbar
- [ ] Reduziertes FX-Telegraphing bleibt spielerisch lesbar (kein „blind" sterben)

## 5. Ergebnis
- Kritische Pfade geprüft: ja / nein
- Offene Probleme → fokussierte Folge-Tasks:
  - [ ] **<Problem>** — Schritte: __ · erwartet: __ · tatsächlich: __
