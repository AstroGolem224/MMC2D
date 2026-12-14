class_name RedactedFileWeapon
extends WeaponBase
## Redacted File — Carmens Waffe. Feuert ein sichtbares, glitchendes Projektil
## (RedactedFileProjectile, ~500 px/s) das Gegner mit SILENCED markiert und einen
## DENIED-Stempel hinterlaesst. Glitch-Schatten-Trail (KINETIC, additiv, HIGH-gated)
## ist in scenes/weapons/redacted_file_projectile.tscn konfiguriert.
##
## Die komplette Feuer-Logik liegt in WeaponBase._fire_impl: Auto-Aim auf den naechsten
## Gegner, Pooling, Multi-Shot-Spread, Crit, und Status-Weitergabe via proj.set_status
## (weapon_data.status_effect = silenced_status.tres, status_chance = 1.0). Den DENIED-
## Stempel + die Status-Anwendung uebernimmt das Projektil selbst beim Treffer
## (RedactedFileProjectile._on_area_entered -> super -> _try_apply_status / _spawn_hit_overlay).
##
## Frueher war dies ein Hitscan ("unsichtbares Projektil", _apply_instant_hit) — bewusst
## auf ein echtes, fliegendes Projektil umgestellt, damit Trail/Glow sichtbar werden.
