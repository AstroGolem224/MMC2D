shader_type canvas_item;

// Extern gesteuert (GDScript-Timer): 0.0 = still, 0.8 = Vollglitch
uniform float glitch_intensity : hint_range(0.0, 1.0) = 0.0;

float rand(vec2 co) {
	return fract(sin(dot(co, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float t = mod(TIME, 600.0);

	// ── Horizontaler Slice-Shift ───────────────────────────────────────────────
	float row_fine    = floor(UV.y * 96.0);
	float r_fine      = rand(vec2(row_fine, floor(t * 11.0)));
	float fine_shift  = (r_fine - 0.5) * 0.014
	                   * step(0.45, rand(vec2(row_fine * 0.7, floor(t * 7.0))));

	float row_block   = floor(UV.y * 10.0);
	float r_block     = rand(vec2(row_block, floor(t * 5.0)));
	float block_shift = (r_block - 0.5) * 0.006
	                   * step(0.75, rand(vec2(row_block, floor(t * 3.3))));

	float shift = (fine_shift + block_shift) * glitch_intensity;
	float ca    = 0.005 * glitch_intensity;

	vec2 uv_r = vec2(clamp(UV.x + shift + ca, 0.0, 1.0), UV.y);
	vec2 uv_g = vec2(clamp(UV.x + shift,       0.0, 1.0), UV.y);
	vec2 uv_b = vec2(clamp(UV.x + shift - ca,  0.0, 1.0), UV.y);

	float r   = texture(TEXTURE, uv_r).r;
	float g   = texture(TEXTURE, uv_g).g;
	float b   = texture(TEXTURE, uv_b).b;
	float a   = texture(TEXTURE, uv_g).a;
	vec3  col = vec3(r, g, b);

	// ── Scan-Bar / Strip / Flash-Artefakte (aus card_glitch) ─────────────────
	float h  = rand(vec2(floor(UV.y * 64.0), floor(t * 8.0)));
	float h2 = rand(vec2(floor(UV.y * 64.0), floor(t * 8.0) + 1.0));

	float bar = step(0.92, h) * 0.09;

	float st    = floor(t * 6.0);
	float sr    = fract(sin(st * 37.3) * 43758.5453);
	float sx    = fract(sin(st * 71.9) * 43758.5453);
	float strip = step(0.88, sr) * step(abs(UV.x - sx), 0.019) * 0.11;

	float ft    = floor(t * 12.0);
	float fr    = fract(sin(ft * 53.1) * 43758.5453);
	float fy    = fract(sin(ft * 91.7) * 43758.5453);
	float flash = step(0.91, fr) * step(abs(UV.y - fy), 0.006) * 0.275;

	float edge     = smoothstep(0.0, 0.022, UV.x) * (1.0 - smoothstep(0.978, 1.0, UV.x))
	               * smoothstep(0.0, 0.022, UV.y) * (1.0 - smoothstep(0.978, 1.0, UV.y));
	float artifact = (bar + strip + flash) * edge * glitch_intensity;

	vec3 glitch_col = mix(vec3(0.0, 0.85, 1.0), vec3(1.0, 0.27, 0.73), h2);
	col = mix(col, glitch_col, clamp(artifact, 0.0, 0.425));

	COLOR = vec4(clamp(col, 0.0, 1.0), a);
}
