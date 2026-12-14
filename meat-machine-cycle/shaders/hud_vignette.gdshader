// ELEG-10: extracted from hud_controller.gd — was an inline string literal.
// Radial vignette that pulses red when the player is at critical health.
shader_type canvas_item;

uniform float strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float v = length((UV - 0.5) * 2.0);
	v = smoothstep(0.35, 1.15, v);
	COLOR = vec4(0.576, 0.0, 0.039, v * strength);
}
