// Subtiles CRT-Scanline-Overlay für das Cyber-Terminal-UI.
// Ausgabe: dunkle semi-transparente Zeilen, dazwischen nahezu transparent.
// Funktioniert auf einem Fullscreen-ColorRect ohne BackBufferCopy.
shader_type canvas_item;

uniform float scanline_strength  : hint_range(0.0, 0.4)   = 0.14;
uniform float scanline_count     : hint_range(100.0, 2000.0) = 900.0;
uniform float noise_strength     : hint_range(0.0, 0.08)  = 0.020;
uniform float flicker_strength   : hint_range(0.0, 0.05)  = 0.006;
uniform float vignette_strength  : hint_range(0.0, 1.0)   = 0.32;
uniform float base_opacity       : hint_range(0.0, 0.3)   = 0.06;

float rand(vec2 co) {
	return fract(sin(dot(co.xy, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;

	// Scanline-Maske: Sinuskurve mit scanline_count Oszillationen,
	// clamp auf positive Hälfte.
	float scan = max(sin(uv.y * scanline_count * 3.14159265), 0.0);
	float scan_alpha = scan * scanline_strength;

	// Feines Pixel-Noise (kleine Alpha-Modulation).
	float n = rand(vec2(uv.x * 640.0, uv.y * 360.0 + mod(TIME * 24.0, 1000.0)));
	float noise_alpha = (n - 0.5) * noise_strength;

	// Subtiler zeitbasierter Flicker.
	float flicker_alpha = abs(sin(mod(TIME * 31.0, 6.2831853))) * flicker_strength;

	// Weiche Vignette — dunkelt die Ecken.
	float d = distance(uv, vec2(0.5));
	float vignette_alpha = smoothstep(0.38, 0.88, d) * vignette_strength;

	float total_alpha = base_opacity + scan_alpha + noise_alpha + flicker_alpha + vignette_alpha;
	total_alpha = clamp(total_alpha, 0.0, 0.85);

	// Dunkelblau-schwarzer Tint (nie reines Schwarz, leicht bläulich).
	COLOR = vec4(0.005, 0.015, 0.025, total_alpha);
}
