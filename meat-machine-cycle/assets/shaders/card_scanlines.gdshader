shader_type canvas_item;
/// Sanfte Scanlines fuer Level-Karten. Texture wird 1:1 durchgereicht,
/// nur jede zweite Textur-Zeile leicht abgedunkelt.
uniform float strength : hint_range(0.0, 0.5) = 0.18;

void fragment() {
	vec4 col = texture(TEXTURE, UV);
	float line = mod(floor(UV.y / TEXTURE_PIXEL_SIZE.y), 2.0);
	col.rgb *= mix(1.0 - strength, 1.0, line);
	COLOR = col;
}
