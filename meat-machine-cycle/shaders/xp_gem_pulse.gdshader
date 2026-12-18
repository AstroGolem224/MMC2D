shader_type canvas_item;

// Lightweight GPU brightness pulse (1.0 -> 1.4 -> 1.0 over 1.0s) replacing per-gem looping Tweens.
void fragment() {
	float pulse = 1.0 + 0.2 * (1.0 - cos(mod(TIME, 1.0) * 6.2831853));
	COLOR.rgb *= pulse;
}
