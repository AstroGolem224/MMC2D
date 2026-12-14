# Legacy Powerup Card Pipeline (archived 2026-05-14)

## Was war das?

Pre-rendered Powerup/Weapon-Karten als PNG-Bilder. Ein Python/Pillow-Script
(`generate_powerup_cards.py`) hat aus Frame + Icon + Texten ein fertiges
PNG pro Karten-ID gebakt. Die Bilder lagen unter
`meat-machine-cycle/assets/ui/powerups/generated_cards/card_*.png`.

Ein hardcoded Dictionary in `scripts/ui/upgrade_selection_controller.gd`
(`CARD_ART_PATHS` / `WEAPON_CARD_ART_PATHS`) mappte Powerup-IDs auf
PNG-Pfade.

## Warum ersetzt?

- Keine Lokalisierung möglich (Texte sind ins PNG gebrannt).
- Jede neue Karte brauchte einen manuellen Python-Bake-Schritt.
- Doppelte Datenhaltung (UpgradeData ↔ PNG ↔ Mapping-Dict).

Ersetzt durch: dynamische `PowerupCard.tscn`-Scene + `CardView`-Adapter.
Siehe Design-Doc:
`/home/itiger013/Dokumente/UMBRA-Notes/DDs/MMC/2026-05-14-dynamic-popup-cards-design.md`

## Wie reaktivieren?

1. `generate_powerup_cards.py` zurück nach `assets/ui/powerups/`.
2. `generated_cards/`-Ordner zurück nach `assets/ui/powerups/`.
3. Im Controller die PNG-Lade-Logik aus dem Git-Verlauf vor Commit
   `<insert-merge-commit-hash>` wiederherstellen (Branch `feature/dynamic-popup-cards`,
   Commit "feat: replace PNG cards with dynamic PowerupCard").
4. Python-Deps: `pip install Pillow`.
5. Regenerieren: `python generate_powerup_cards.py`.
