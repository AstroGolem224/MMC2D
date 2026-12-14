shader_type canvas_item;

// Soft-Blob-Shadow mit radialem Gradient.
//  • Frame-relativer 9-Tap-Gauss-Blur → weiche Silhouette, AUFLÖSUNGSUNABHÄNGIG
//  • Radialer Falloff, korrekt auf den AKTUELLEN Frame zentriert (auch bei Atlas-Sheets)
//  • Peak-Schwarzwert in der Mitte, linearer Fade zum Rand
//
// Bug #35 (2026-06-01): Vorher 9-Tap-Box mit absolutem Texel-Offset
//   (ps = TEXTURE_PIXEL_SIZE * blur_size, blur_size=21). Da TEXTURE_PIXEL_SIZE und UV
//   bei hframes-Sprites ATLAS-relativ sind, war der Offset ein riesiger Bruchteil der
//   einzelnen Frame-Breite (Gegner 8–12 %, nach Sheet-Downscale 16–22 %). Bei nur 3 Taps
//   pro Achse erschienen daraus 3 getrennte Geisterkopien → "3-fach Schatten / Streuung
//   zu hoch". Zusätzlich war der Radial-Gradient auf die SHEET-Mitte zentriert statt auf
//   den Frame. Jetzt: Offset = frame_uv * spread (Anteil der FRAME), und der
//   Radial nutzt frame-lokale UV (fract(UV / frame_uv)).
//
// RENDER-303 (2026-06-03): 5×5-Gauss (25 Taps) → 3×3-Gauss (9 Taps) reduziert.
//   Senkt die Fragment-Kosten des Blurs um ~64 % (25→9 Samples pro Fragment).
//   1D-Kernel von [1,4,6,4,1] (σ≈1.0, Reach ±2) auf [1,2,1] (Reach ±1) verkürzt.
//   Um trotz halbierter Reach denselben sichtbaren Weichzeichen-Radius (≈2·spread)
//   zu halten, ist der Default-`spread` von 0.015 auf 0.030 verdoppelt — die äußersten
//   Taps liegen damit bei ±0.030 statt vorher bei ±2·0.015 = ±0.030. Visuell minimal
//   weicher (weniger Stützstellen), aber durch die Verdopplung gleich breit. Bewusst
//   akzeptierte, geringe visuelle Änderung (RENDER-303 Part B).

// UV-Größe EINES Frames innerhalb der Textur = (1/hframes, 1/vframes).
// Default (1,1): Textur enthält genau einen Frame (z.B. Player-Standalone-Shadow).
uniform vec2  frame_uv = vec2(1.0, 1.0);
// Gauss-Schrittweite als Anteil der Frame-Größe. Sichtbarer Blur-Radius ≈ 1·spread
// (3×3-Kernel: äußerste Taps liegen bei ±1·spread). Default verdoppelt ggü. dem alten
// 5×5-Kernel, damit der Weichzeichen-Radius trotz halbierter Tap-Reach gleich bleibt.
uniform float spread      : hint_range(0.0, 0.1) = 0.030;
uniform float peak_alpha  : hint_range(0.0, 1.0) = 0.94; // Zentrum-Schwarzwert
uniform float radial_inner: hint_range(0.0, 0.5) = 0.30; // Mitte: voll schwarz
uniform float radial_outer: hint_range(0.1, 1.0) = 0.55; // Rand: voll transparent

// 1D-Gauss-Gewicht [1,2,1] über den Tap-Index −1..1 (3-Tap, σ≈0.85).
// Separabel: das 3×3-2D-Kernel ist das äußere Produkt [1,2,1]⊗[1,2,1]
// = [[1,2,1],[2,4,2],[1,2,1]] (Summe 16) — der klassische glatte Gauss-Blur.
float gw(int i) {
	return (i == 0) ? 2.0 : 1.0;
}

void fragment() {
	// ── 1) Frame-relativer 3×3-Gauss-Blur der Silhouette (9 Taps) ──
	vec2 step_uv = frame_uv * spread;
	float a = 0.0;
	float wsum = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			float w = gw(x) * gw(y);
			a += texture(TEXTURE, UV + vec2(float(x), float(y)) * step_uv).a * w;
			wsum += w;
		}
	}
	a /= wsum;

	// ── 2) Radialer Gradient, zentriert auf den aktuellen Frame ────
	vec2 local = fract(UV / frame_uv);
	float r = length(local - vec2(0.5));
	float radial = 1.0 - smoothstep(radial_inner, radial_outer, r);

	// ── 3) Kombination: Silhouette × Radial × Peak ─────────────────
	COLOR = vec4(0.0, 0.0, 0.0, a * radial * peak_alpha);
}
