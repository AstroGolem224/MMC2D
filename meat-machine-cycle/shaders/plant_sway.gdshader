shader_type canvas_item;

// Gentle indoor HVAC breeze sway + interactive proximity rustle for 2D Hybrid-A office planters.
// Everything below `anchor_y` (the steel/concrete planter box + soil) stays 100% rigid on the floor,
// while the leaves rising above `anchor_y` sway smoothly and rustle when the player walks past.

uniform float anchor_y = 0.64;
uniform float phase_offset = 0.0;
uniform float sway_speed = 1.45;
uniform float sway_amp = 4.2;
uniform float rustle_strength = 0.0;
uniform float rustle_dir = 0.0;

void vertex() {
	float norm_h = clamp((anchor_y - UV.y) / max(0.05, anchor_y), 0.0, 1.0);
	float flex = pow(norm_h, 1.55);
	float t = TIME * sway_speed + phase_offset;
	float breeze = sin(t) + 0.34 * sin(t * 2.35 + phase_offset * 1.7);
	float rustle_wave = sin(TIME * 11.5 + phase_offset * 3.1) * 0.45 + 0.55;
	float dx = (breeze * sway_amp + rustle_dir * rustle_strength * 7.2 * rustle_wave) * flex;
	float dy = (cos(t * 1.15) * 0.65 - abs(rustle_strength) * 1.1) * flex;
	VERTEX.x += dx;
	VERTEX.y += dy;
}
