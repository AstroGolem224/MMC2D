// MMC_contrast.gdshader — globale Kontrast-/Sättigungs-Justierung als Postprocess.
// ColorRect Full-Rect mit diesem Material auf einem CanvasLayer (z.B. layer=99).
// Modifiziert das Screen-Texture; Pivot = Mitten-Grau (0.5).

shader_type canvas_item;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear, repeat_disable;
uniform float contrast   : hint_range(0.5, 2.0) = 1.0;
uniform float saturation : hint_range(0.5, 2.0) = 1.0;
uniform float brightness : hint_range(0.5, 1.5) = 1.0;

void fragment() {
	vec3 col = texture(SCREEN_TEXTURE, SCREEN_UV).rgb;
	// Brightness — multiplikativ.
	col *= brightness;
	// Saturation — Mix mit Luminanz-Grau.
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(lum), col, saturation);
	// Contrast — Pivot 0.5.
	col = (col - 0.5) * contrast + 0.5;
	COLOR = vec4(col, 1.0);
}
