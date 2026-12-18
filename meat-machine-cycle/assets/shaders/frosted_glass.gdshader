shader_type canvas_item;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear, repeat_disable;
uniform float blur_radius : hint_range(0.0, 8.0) = 3.0;
uniform vec4 tint : source_color = vec4(0.02, 0.02, 0.08, 0.88);

// RENDER-305: 7x7 box blur (49 taps) -> tuned 3x3 Gaussian (9 taps).
// Sample offsets are scaled by blur_radius so the 3 sample positions span the
// full +/-blur_radius texel range, preserving the original blur radius despite
// the reduced tap count. Weights are a separable Gaussian (1,2,1) outer-product,
// normalized to sum to 1 (no brightening/darkening).
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 texel = 1.0 / vec2(textureSize(SCREEN_TEXTURE, 0));
	// Offset distance for the outer ring: spread the 3 taps across +/-blur_radius.
	vec2 off = blur_radius * texel;

	// Separable Gaussian kernel [1,2,1] -> 2D outer product, sum = 16.
	vec4 blurred =
		  texture(SCREEN_TEXTURE, uv + vec2(-off.x, -off.y)) * 1.0
		+ texture(SCREEN_TEXTURE, uv + vec2( 0.0,   -off.y)) * 2.0
		+ texture(SCREEN_TEXTURE, uv + vec2( off.x, -off.y)) * 1.0
		+ texture(SCREEN_TEXTURE, uv + vec2(-off.x,  0.0))   * 2.0
		+ texture(SCREEN_TEXTURE, uv)                        * 4.0
		+ texture(SCREEN_TEXTURE, uv + vec2( off.x,  0.0))   * 2.0
		+ texture(SCREEN_TEXTURE, uv + vec2(-off.x,  off.y)) * 1.0
		+ texture(SCREEN_TEXTURE, uv + vec2( 0.0,    off.y)) * 2.0
		+ texture(SCREEN_TEXTURE, uv + vec2( off.x,  off.y)) * 1.0;
	blurred /= 16.0;

	COLOR = vec4(mix(blurred.rgb, tint.rgb, tint.a), 1.0) * COLOR.a;
}
