shader_type canvas_item;
render_mode unshaded;

// 0 = off, 1 = Deuteranopia (green-blind), 2 = Protanopia (red-blind), 3 = Tritanopia (blue-blind)
uniform int mode : hint_range(0, 3) = 0;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;

void fragment() {
	vec4 col = texture(screen_texture, SCREEN_UV);

	if (mode == 1) {
		// Deuteranopia — green channel deficiency (most common, ~6% men)
		mat3 m = mat3(
			vec3(0.625, 0.700, 0.000),
			vec3(0.375, 0.300, 0.300),
			vec3(0.000, 0.000, 0.700)
		);
		COLOR = vec4(m * col.rgb, col.a);
	} else if (mode == 2) {
		// Protanopia — red channel deficiency
		mat3 m = mat3(
			vec3(0.567, 0.558, 0.000),
			vec3(0.433, 0.442, 0.242),
			vec3(0.000, 0.000, 0.758)
		);
		COLOR = vec4(m * col.rgb, col.a);
	} else if (mode == 3) {
		// Tritanopia — blue channel deficiency (rare)
		mat3 m = mat3(
			vec3(0.950, 0.000, 0.000),
			vec3(0.050, 0.433, 0.475),
			vec3(0.000, 0.567, 0.525)
		);
		COLOR = vec4(m * col.rgb, col.a);
	} else {
		COLOR = col;
	}
}
