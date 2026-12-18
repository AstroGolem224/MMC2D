shader_type canvas_item;
// Pulsierender AOE-Ring — wird auf einen quadratischen Sprite (z.B. eine
// ColorRect oder leeres TextureRect) gelegt und rendert einen radialen
// Ring mit weichem Halo. Verwendet für Jürgens-Trap-Marker (Bug #15) und
// generisch für AoE-Telegraph-Visuals.

uniform vec4 ring_color : source_color = vec4(1.0, 0.85, 0.1, 1.0);
uniform float ring_radius : hint_range(0.0, 0.5) = 0.42;
uniform float ring_thickness : hint_range(0.001, 0.2) = 0.04;
uniform float pulse_speed : hint_range(0.0, 8.0) = 2.0;
uniform float halo_strength : hint_range(0.0, 2.0) = 0.6;

void fragment() {
	vec2 c = UV - vec2(0.5);
	float d = length(c);

	float pulse = sin(mod(TIME * pulse_speed, 6.2831853)) * 0.5 + 0.5;
	float r = ring_radius + pulse * 0.02;

	// Scharfer Ring (gaussian um r)
	float rt = max(ring_thickness, 0.001);
	float ring_d = abs(d - r);
	float ring = exp(-(ring_d * ring_d) / (rt * rt)) * (0.85 + 0.5 * pulse);

	// Weicher Halo nach außen
	float halo = (1.0 - smoothstep(r, r + rt * 2.0, d)) * halo_strength * (0.5 + 0.5 * pulse);

	// Außerhalb 0.5 (UV-Rand) hart abschneiden
	float edge = step(d, 0.5);

	float alpha = clamp(ring + halo * 0.4, 0.0, 1.0) * edge;
	COLOR = vec4(ring_color.rgb, alpha * ring_color.a);
}
