shader_type canvas_item;
// Schutz-Sphaeren I-Frame-Blink (Die Korruption, Biom 09).
// Bei Treffern wird flash fuer exakt 2 Frames (0.03s) auf 1.0 gesetzt: das Sprite
// blitzt in reinem, dithered Weiss auf (sofortiger Schadens-Impact). Dithering ueber
// eine 4x4-Bayer-Matrix auf FRAGCOORD, damit das Weiss "digital"/pixelig wirkt statt flach.

uniform float flash : hint_range(0.0, 1.0) = 0.0;

// 4x4 Bayer-Ordered-Dither (Werte 0..15 normalisiert auf 0..1).
float bayer4(vec2 frag) {
	int x = int(mod(frag.x, 4.0));
	int y = int(mod(frag.y, 4.0));
	int idx = x + y * 4;
	// Bayer-Matrix flach ausgerollt (GDShader hat keine const-Array-Literale ueberall).
	float m;
	if (idx == 0) { m = 0.0; }       else if (idx == 1) { m = 8.0; }
	else if (idx == 2) { m = 2.0; }  else if (idx == 3) { m = 10.0; }
	else if (idx == 4) { m = 12.0; } else if (idx == 5) { m = 4.0; }
	else if (idx == 6) { m = 14.0; } else if (idx == 7) { m = 6.0; }
	else if (idx == 8) { m = 3.0; }  else if (idx == 9) { m = 11.0; }
	else if (idx == 10) { m = 1.0; } else if (idx == 11) { m = 9.0; }
	else if (idx == 12) { m = 15.0; } else if (idx == 13) { m = 7.0; }
	else if (idx == 14) { m = 13.0; } else { m = 5.0; }
	return m / 16.0;
}

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	// Dither-Schwelle: bei flash=1.0 liegen praktisch alle Pixel ueber der Schwelle
	// (-> volles Weiss), an den Flanken entsteht das pixelige Dither-Muster.
	float lit = step(bayer4(FRAGCOORD.xy), flash);
	vec3 col = mix(tex.rgb, vec3(1.0), lit * flash);
	// Nur sichtbare Sprite-Pixel einfaerben (keine transparenten Raender ueberschreiben).
	COLOR = vec4(col, tex.a) * v_modulate;
}
