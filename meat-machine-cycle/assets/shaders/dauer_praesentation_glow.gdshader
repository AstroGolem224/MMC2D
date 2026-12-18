shader_type canvas_item;
render_mode blend_add;

uniform float pulse : hint_range(0.0, 1.0) = 0.5;
uniform vec4 glow_color : source_color = vec4(0.45, 0.62, 1.0, 1.0);

void fragment() {
	vec2 c = UV - vec2(0.5);
	float d = length(c) * 2.0;

	// Harter, breiter Außenring — sehr hell
	float ring_d = abs(d - 0.9);
	float ring = exp(-ring_d * ring_d * 28.0) * (2.2 + 1.4 * pulse);

	// Breite Glow-Wolke die nach außen strahlt
	float hd = max(d - 0.82, 0.0) * 1.8;
	float halo = exp(-(hd * hd)) * (1.1 + 0.9 * pulse);

	// Mittlerer Akzentring
	float ring2_d = abs(d - 0.52);
	float ring2 = exp(-ring2_d * ring2_d * 100.0) * (0.9 * pulse);

	// Flächenfill — sichtbares blaues Leuchten
	float fill = max(0.0, 1.0 - d * 1.05) * (0.55 + 0.45 * pulse);

	// Horizontale Scanlines (Projektor-Look), etwas kontrastreicher
	float scan = step(0.5, fract(UV.y * 14.0)) * 0.12 * max(0.0, 1.0 - d * 1.1);

	// Außerhalb des Sprites weich ausblenden
	float edge = 1.0 - smoothstep(0.88, 1.18, d);

	float brightness = (ring + halo + ring2 + fill + scan) * edge;

	// COLOR.rgb = Farbwert * Helligkeit (blend_add addiert rgb*a)
	// alpha=1 damit der volle Farbwert addiert wird
	COLOR = vec4(glow_color.rgb * brightness, 1.0);
}
