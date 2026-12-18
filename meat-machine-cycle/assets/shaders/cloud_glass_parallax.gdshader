shader_type canvas_item;
// Cloud-Floor "Frosted Glass" — Tiefen-Illusion fuer die Milchglas-Tiles (Slots 1/5/7).
//
// Die leuchtenden Circuit-/Grid-Anteile der Tile-Textur werden ein zweites Mal
// leicht versetzt gesampelt und unter die Oberflaeche gemischt -> wirkt, als laege
// das Kabel ein paar Millimeter UNTER einer Glasscheibe. depth_shift = konstante
// "Glasdicke", cam_parallax wird pro Frame minimal aus der Kameraposition gesetzt
// (Leben beim Scrollen). Kein zweites Sprite/Asset noetig — Glow kommt aus TEXTURE.

uniform vec2 depth_shift = vec2(0.020, 0.026);          // konstanter Tiefen-Versatz (UV)
uniform vec2 cam_parallax = vec2(0.0);                   // pro Frame aus Kamera (UV)
uniform float depth_strength : hint_range(0.0, 1.5) = 0.55;
uniform float glow_threshold : hint_range(0.0, 1.0) = 0.28;
uniform float glow_pulse : hint_range(0.0, 0.6) = 0.14;

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

void fragment() {
	vec4 surf = texture(TEXTURE, UV);
	vec2 uv2 = clamp(UV + depth_shift + cam_parallax, vec2(0.003), vec2(0.997));
	vec4 under = texture(TEXTURE, uv2);
	float lum = max(under.r, max(under.g, under.b));
	float glow = smoothstep(glow_threshold, 0.92, lum);
	float pulse = 1.0 + glow_pulse * sin(mod(TIME * 1.7, 6.2831853));
	vec3 col = mix(surf.rgb, under.rgb * pulse, glow * depth_strength);
	COLOR = vec4(col, surf.a) * v_modulate;
}
