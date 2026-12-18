shader_type canvas_item;

// Gentle indoor HVAC breeze sway + interactive proximity rustle for 2D Hybrid-A office planters.
// Everything below `anchor_y` (the steel/concrete planter box + soil) stays 100% rigid on the floor,
// while the leaves rising above `anchor_y` sway smoothly and rustle when the player walks past.
// Uses instance uniforms so every planter across all 9 wrap tiles shares ONE ShaderMaterial.

// sway_params = (anchor_y, phase_offset, sway_speed, sway_amp)
instance uniform vec4 sway_params = vec4(0.64, 0.0, 1.45, 4.2);
// rustle_params = (rustle_strength, rustle_dir)
instance uniform vec2 rustle_params = vec2(0.0, 0.0);
// Reduced Motion accessibility toggle (1.0 normal, 0.0 static)
uniform float motion_scale : hint_range(0.0, 1.0) = 1.0;

varying float v_rustle_sheen;

void vertex() {
	float anchor_y = sway_params.x;
	float phase_offset = sway_params.y;
	float sway_speed = sway_params.z;
	float sway_amp = sway_params.w;
	float rustle_strength = rustle_params.x;
	float rustle_dir = rustle_params.y;

	float norm_h = clamp((anchor_y - UV.y) / max(0.05, anchor_y), 0.0, 1.0);
	float flex = pow(norm_h, 1.55) * motion_scale;
	// Wrap phase periodically so long runs never lose float precision inside sin/cos.
	float t = mod(TIME * sway_speed + phase_offset, 62.831853);
	float rt = mod(TIME * 11.5 + phase_offset * 3.1, 62.831853);
	float breeze = sin(t) + 0.34 * sin(t * 2.35 + phase_offset * 1.7);
	float rustle_wave = sin(rt) * 0.45 + 0.55;
	float dx = (breeze * sway_amp + rustle_dir * rustle_strength * 7.2 * rustle_wave) * flex;
	float dy = (cos(t * 1.15) * 0.65 - abs(rustle_strength) * 1.1) * flex;
	VERTEX.x += dx;
	VERTEX.y += dy;
	v_rustle_sheen = rustle_strength * flex * rustle_wave;
}

void fragment() {
	// COLOR is already texture(TEXTURE, UV) * modulate in Godot 4 canvas_item shaders.
	// Subtle specular catch when upper leaves rustle past the player.
	COLOR.rgb *= 1.0 + 0.05 * v_rustle_sheen;
}
