shader_type canvas_item;
// Vollbild-Farb-Invertierung als kurzer Flash (CEO-Mech Phase-3-Einstieg).
// `amount` wird von ScreenFX.invert_flash von 1.0 (voll invertiert) auf 0.0 getweent.
uniform float amount : hint_range(0.0, 1.0) = 1.0;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;

void fragment() {
	vec3 s = texture(screen_tex, SCREEN_UV).rgb;
	vec3 inv = 1.0 - s;
	COLOR = vec4(mix(s, inv, amount), 1.0);
}
