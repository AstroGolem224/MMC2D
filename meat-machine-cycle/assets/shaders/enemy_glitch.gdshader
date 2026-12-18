shader_type canvas_item;
// Unruhiger Edge-Glitch fuer Gegner-Sprites (HR-Manager: "Kanten flimmern permanent").
// Chromatische Aberration mit flackernder Staerke. Alpha + Gruen-Kanal kommen aus der
// ORIGINAL-UV → die Silhouette bleibt exakt; bei hframes/vframes-Spritesheets blutet
// nichts in Nachbar-Frames (deshalb KEIN UV-Shift auf dem Alpha-Sample). Kein Greenscreen-Key
// noetig — die Sprites sind bereits gekeyt.
uniform float ca_base    : hint_range(0.0, 0.02) = 0.003;
uniform float glitch_rate : hint_range(0.0, 2.0) = 1.0;

float rand(vec2 co) {
	return fract(sin(dot(co, vec2(127.1, 311.7))) * 43758.5453);
}

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

void fragment() {
	float t = mod(TIME * glitch_rate, 600.0);
	// Glitch-Impuls: feuert in kurzen Bursts (staerkere Aberration); bei glitch_rate == 0 aus (Reduced Motion).
	float g = step(0.88, rand(vec2(floor(t * 1.7), 0.0))) * step(0.001, glitch_rate);
	float ca = ca_base + 0.006 * g;

	vec4 base = texture(TEXTURE, UV);                                       // Silhouette (Alpha) + Gruen
	float r = texture(TEXTURE, vec2(clamp(UV.x + ca, 0.0, 1.0), UV.y)).r;   // Rot leicht versetzt
	float b = texture(TEXTURE, vec2(clamp(UV.x - ca, 0.0, 1.0), UV.y)).b;   // Blau gegenversetzt
	COLOR = vec4(r, base.g, b, base.a) * v_modulate;
}
