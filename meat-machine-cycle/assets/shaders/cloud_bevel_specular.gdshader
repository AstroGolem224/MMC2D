shader_type canvas_item;
// Cloud-Floor "Edge-Specular" — plastische Kanten fuer die Titan-/Gitter-Tiles
// (Slots 2/3/9). Statt einer extra Normal-Map wird die "Hoehe" aus der Luminanz
// der Tile-Textur abgeleitet (2 diagonale Taps + Center = 3 Samples statt 5,
// GPU-04) -> Pseudo-Normale. Bewegt sich der
// Spieler schnell, blitzen die dem Bewegungsvektor zugewandten Bevel-Kanten kurz
// reinweiss auf (Lichtbrechung an physischen Kanten).
//
// light_dir = normalisierte Spieler-Bewegungsrichtung (pro Frame gesetzt),
// flash     = 0 im Stand, steigt mit der Geschwindigkeit (pro Frame gesetzt).

uniform vec2 light_dir = vec2(0.0, -1.0);
uniform float flash : hint_range(0.0, 3.0) = 0.0;
uniform float sharpness : hint_range(1.0, 32.0) = 11.0;
uniform float intensity : hint_range(0.0, 12.0) = 6.0;
uniform vec4 edge_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

float _lum(sampler2D tex, vec2 uv) {
	vec3 c = texture(tex, uv).rgb;
	return dot(c, vec3(0.333));
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec2 ts = TEXTURE_PIXEL_SIZE;
	float c = dot(base.rgb, vec3(0.333));           // Center-Luminanz aus Basis-Sample
	float d1 = _lum(TEXTURE, UV + vec2(ts.x, ts.y));   // diagonal unten-rechts
	float d2 = _lum(TEXTURE, UV + vec2(ts.x, -ts.y));  // diagonal oben-rechts
	vec2 grad = vec2(d1 + d2 - 2.0 * c, d1 - d2);   // zeigt zur helleren (erhabenen) Kante
	float gl = length(grad);
	vec2 n = gl > 0.001 ? grad / gl : vec2(0.0);
	float ldl = length(light_dir);
	vec2 ld = ldl > 0.0001 ? light_dir / ldl : vec2(0.0, -1.0);
	float facing = max(dot(n, ld), 0.0);
	float spec = (facing > 0.0001 ? pow(facing, sharpness) : 0.0) * gl * intensity * flash;
	COLOR = vec4(base.rgb + edge_color.rgb * spec, base.a) * v_modulate;
}
