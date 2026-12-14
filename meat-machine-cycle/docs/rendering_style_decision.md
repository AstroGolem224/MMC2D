# ADR — Rendering-Stil: HD-Hybrid mit fraktionalem Scaling (2026-07-03)

**Status:** Accepted
**Kontext:** Perf/Stability-Audit R4, Finding [SWARM-UX-06]
(`meat-machine-cycle/perf_stability_plan_2026-07-01.md`, Phase 3).
**Achse:** rendering/visual-consistency (korrigiert von "stability" — fraktionales
Scaling verursacht keine Crashes/Hänger, es ist eine reine Bildschärfe-Frage).

---

## Entscheidung

**HD-Hybrid ist der offizielle Rendering-Stil von Meat Machine Cycle.** Die aktuelle
Konfiguration ist gewollt und bleibt bestehen:

| Setting | Wert | Quelle |
|---|---|---|
| `display/window/size/viewport_width` | `2404` | `project.godot` |
| `display/window/size/viewport_height` | `1315` | `project.godot` |
| `display/window/stretch/mode` | `"canvas_items"` | `project.godot` |
| `display/window/stretch/aspect` | `"expand"` | `project.godot` |
| `display/window/stretch/scale_mode` | nicht gesetzt (fraktional, **kein** `integer`) | `project.godot` |
| `rendering/2d/snap/snap_2d_transforms_to_pixel` | nicht gesetzt (aus) | `project.godot` |
| `rendering/viewport/hdr_2d` | `true` | `project.godot` |
| Glow (`glow_enabled` + HDR-Threshold 1.4) | aktiv | `hud/mmc_environment.tres` |

Das heißt konkret: Der Basis-Viewport 2404x1315 ist **kein** ganzzahliger Teiler von
1920x1080 (Ratio ~1.828 statt 1.778), Sprites werden fraktional skaliert und dürfen
auf Sub-Pixel-Positionen landen. Das ist der akzeptierte Look — weiche HD-Skalierung
mit HDR-Glow, kein hartes Pixel-Art-Raster.

## Verworfene Alternative: Option A (echtes Integer-Pixel-Raster)

Option A wäre: Viewport auf einen sauberen Teiler von 1920x1080 umstellen,
`scale_mode=integer` und `snap_2d_transforms_to_pixel` aktivieren, alle Assets auf
ein einheitliches Pixel-Raster normalisieren.

**Explizit verworfen**, Begründung aus der Audit-Debatte:

- 246 Szenendateien tragen `scale=Vector2(...)`-Werte, die auf das heutige fraktionale
  Scaling kalibriert sind — betroffen wären Hitboxen, Kamera, Partikel und UI-Anker.
  Realistischer Aufwand: XL.
- Es gibt **keinen** Perf- oder Stability-Nutzen; das Finding war fälschlich der
  Stability-Achse zugeordnet. Severity wurde von medium auf low korrigiert,
  Low-End-Relevanz: keine (rein kosmetisch).
- Der HD-Hybrid-Look (fraktionale Skalierung + hdr_2d/Glow) ist das etablierte
  visuelle Ergebnis des Spiels; ein Integer-Raster wäre eine Stiländerung, keine
  Korrektur.

## Offene Option (nicht umgesetzt): Viewport-Korrektur auf exaktes 16:9

Der Plan nennt optional eine Korrektur des Basis-Viewports auf ein sauberes 16:9,
z.B. **2400x1350** statt 2404x1315. Das wurde bewusst **nicht** durchgeführt:

- Die Änderung verschiebt die Aspect-Ratio von ~1.828 auf 1.778. Mit
  `aspect="expand"` ändert sich damit der sichtbare Weltausschnitt — eine sichtbare
  Layout-Änderung, kein reiner Zahlenkosmetik-Fix.
- Braucht einen visuellen Check durch Matthias (HUD-Anker, Arena-Ränder,
  Kamera-Framing), bevor sie umgesetzt werden darf.

Falls später gewünscht: nur die beiden Viewport-Werte in `project.godot` ändern,
`stretch/mode`/`aspect` unverändert lassen, danach visueller Abgleich in mehreren
Biomen. Rollback = Werte auf 2404x1315 zurücksetzen.

## Regel für künftige Arbeit

- Keine Findings mehr gegen fraktionales Scaling / fehlendes Integer-Scaling
  eröffnen — das ist eine dokumentierte Stilentscheidung, kein Bug.
- `stretch/mode="canvas_items"` + `aspect="expand"` und `hdr_2d`/Glow nicht ohne
  neue, hier festgehaltene Entscheidung anfassen.
