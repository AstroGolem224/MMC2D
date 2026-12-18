// CRT Scanline + Film Grain Overlay
// Legt subtile Scanlines (4px: 2px dunkel / 2px transparent) und
// 0.03-Opacity Film Grain ueber das gesamte Bild.
shader_type canvas_item;

uniform float scanline_opacity : hint_range(0.0, 1.0) = 0.18;
uniform float grain_opacity    : hint_range(0.0, 1.0) = 0.03;
uniform float time_scale       : hint_range(0.0, 10.0) = 1.0;

float rand(vec2 co) {
	return fract(sin(dot(co, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	// Scanlines: alle 4px eine dunkle Zeile (2px dunkel, 2px transparent)
	float scanline_y = mod(FRAGCOORD.y, 4.0);
	float scanline = (scanline_y < 2.0) ? (1.0 - scanline_opacity) : 1.0;

	// Film Grain: zeitbasiertes Rauschen
	float grain = rand(UV + vec2(mod(TIME * time_scale * 0.1, 100.0), 0.0));
	float grain_contribution = (grain - 0.5) * grain_opacity;

	COLOR = vec4(vec3(scanline + grain_contribution), scanline_opacity * 0.5);
}
