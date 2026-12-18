shader_type canvas_item;

uniform float contrast    : hint_range(0.8, 2.0)  = 1.12;
uniform float saturation  : hint_range(0.0, 3.0)  = 1.22;
uniform float glitch_rate : hint_range(0.0, 1.0)  = 0.5;  // Zeitskala der Impulse
uniform float ca_base     : hint_range(0.0, 0.02) = 0.003; // Chrom. Aberration — immer aktiv
uniform float chroma_lo   : hint_range(0.0, 1.0)  = 0.2;  // Greenscreen-Key: untere Schwelle
uniform float chroma_hi   : hint_range(0.0, 1.0)  = 0.4;  // Greenscreen-Key: obere Schwelle

// ── Helpers ───────────────────────────────────────────────────────────────────
float rand(vec2 co) {
	return fract(sin(dot(co, vec2(127.1, 311.7))) * 43758.5453);
}

// ── Fragment ──────────────────────────────────────────────────────────────────
void fragment() {
	float t = mod(TIME * glitch_rate, 600.0);

	// Glitch-Impuls: feuert ca. 6-8% der Zeit in kurzen Bursts; bei glitch_rate == 0 garantiert aus.
	float g1 = step(0.935, rand(vec2(floor(t * 1.1), 0.0)));
	float g2 = step(0.960, rand(vec2(floor(t * 1.9), 1.0)));
	float glitch_on = clamp(g1 + g2, 0.0, 1.0) * step(0.001, glitch_rate);

	// ── Horizontaler Slice-Shift ───────────────────────────────────────────────
	// Feine Zeilen
	float row_fine   = floor(UV.y * 96.0);
	float r_fine     = rand(vec2(row_fine, floor(t * 11.0)));
	float fine_shift = (r_fine - 0.5) * 0.011
					   * glitch_on
					   * step(0.45, rand(vec2(row_fine * 0.7, floor(t * 7.0))));

	// Breite Blöcke
	float row_block  = floor(UV.y * 10.0);
	float r_block    = rand(vec2(row_block, floor(t * 5.0)));
	float block_shift = (r_block - 0.5) * 0.005
					   * glitch_on
					   * step(0.75, rand(vec2(row_block, floor(t * 3.3))));

	float shift = fine_shift + block_shift;

	// ── Chromatic Aberration ──────────────────────────────────────────────────
	float ca = ca_base + 0.0045 * glitch_on;

	vec2 uv_r = vec2(clamp(UV.x + shift + ca,  0.0, 1.0), UV.y);
	vec2 uv_g = vec2(clamp(UV.x + shift,        0.0, 1.0), UV.y);
	vec2 uv_b = vec2(clamp(UV.x + shift - ca,   0.0, 1.0), UV.y);

	float r = texture(TEXTURE, uv_r).r;
	float g = texture(TEXTURE, uv_g).g;
	float b = texture(TEXTURE, uv_b).b;
	float a = texture(TEXTURE, uv_g).a;

	vec3 col = vec3(r, g, b);

	// ── Greenscreen Removal ───────────────────────────────────────────────────
	vec3 orig = texture(TEXTURE, UV).rgb;
	float greenness = orig.g - max(orig.r, orig.b);
	a *= 1.0 - smoothstep(chroma_lo, chroma_hi, greenness);

	// ── Kontrast ──────────────────────────────────────────────────────────────
	col = (col - 0.5) * contrast + 0.5;

	// ── Sättigung ─────────────────────────────────────────────────────────────
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(lum), col, saturation);

	COLOR = vec4(clamp(col, 0.0, 1.0), a);
}
