shader_type canvas_item;
// CEO-Mech Phase-Glow.
// Addiert eine pulsierende Farbe auf alle nicht-transparenten Pixel des Sprites.
// Wird ab Phase 2 (orange) und Phase 3 (rot) auf WalkSprite.material gesetzt.

uniform vec4 glow_color : source_color = vec4(1.0, 0.5, 0.0, 1.0);
uniform float glow_strength : hint_range(0.0, 2.0) = 0.9;
uniform float pulse_speed : hint_range(0.0, 8.0) = 2.5;
uniform float pulse_min : hint_range(0.0, 1.0) = 0.55;

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float t = sin(mod(TIME * pulse_speed, 6.2831853)) * 0.5 + 0.5;
	float pulse = mix(pulse_min, 1.0, t);
	// Glow nur dort wo das Sprite sichtbar ist (tex.a > 0). Premultiplied gegen
	// alpha damit der Glow nicht ueber transparente Bereiche schwappt.
	vec3 glow = glow_color.rgb * glow_strength * pulse * tex.a;
	COLOR = vec4(tex.rgb + glow, tex.a) * v_modulate;
}
