shader_type canvas_item;

uniform vec4 shadow_color : source_color = vec4(0.04, 0.00, 0.08, 0.55);
uniform vec4 cyan_tint : source_color = vec4(0.00, 0.75, 0.90, 0.08);
uniform float softness : hint_range(0.01, 1.0) = 0.55;
uniform float horizontal_scale : hint_range(0.5, 5.0) = 2.8;
uniform float vertical_scale : hint_range(0.5, 5.0) = 0.85;
uniform float intensity : hint_range(0.0, 1.0) = 0.65;

void fragment() {
	vec2 uv = UV - vec2(0.5, 0.5);

	uv.x *= horizontal_scale;
	uv.y *= vertical_scale;

	float dist = length(uv);

	float alpha = 1.0 - smoothstep(0.5 - max(0.001, softness), 0.5, dist);
	alpha *= intensity;

	vec4 col = shadow_color;
	col.rgb += cyan_tint.rgb * cyan_tint.a;

	COLOR = vec4(col.rgb, col.a * alpha);
}
