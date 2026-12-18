shader_type canvas_item;
// Mikrowellen-Strahlungszone: radialer Alpha-Verlauf — Mitte transparenter als Rand.
// COLOR traegt das per-Frame modulierte Pulsieren (modulate.a) und multipliziert hier
// drauf, der Verlauf bleibt also unabhaengig vom Puls erhalten.

uniform float center_alpha : hint_range(0.0, 1.0) = 0.30;  // Multiplikator in der Mitte
uniform float edge_alpha : hint_range(0.0, 1.0) = 1.0;     // Multiplikator am Rand
uniform float falloff_start : hint_range(0.0, 0.7) = 0.05;
uniform float falloff_end : hint_range(0.0, 0.7) = 0.50;

void fragment() {
	// In Godot 4 canvas_item shaders COLOR is already texture(TEXTURE, UV) * modulate.
	float d = distance(UV, vec2(0.5));
	float ramp = smoothstep(falloff_start, max(falloff_end, falloff_start + 0.001), d);  // 0 = Mitte, 1 = Rand
	float a_mul = mix(center_alpha, edge_alpha, ramp);
	COLOR.a *= a_mul;
}
