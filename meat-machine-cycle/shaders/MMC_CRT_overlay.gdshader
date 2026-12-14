// ═══════════════════════════════════════════════════════════════
// MMC_CRT_overlay.gdshader — 1:1 Web-CSS Parität
// Full-screen CRT: animated scanlines + RGB-split + vignette + flicker + haze
// ═══════════════════════════════════════════════════════════════
// Verwendung: ColorRect Full-Rect auf CanvasLayer layer=100, mouse_filter=IGNORE,
// material = ShaderMaterial mit diesem Shader.
// ═══════════════════════════════════════════════════════════════

shader_type canvas_item;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear, repeat_disable;

// ── Scanlines ─────────────────────────────────────
uniform float scanline_strength  : hint_range(0.0, 1.0)      = 0.14;
uniform float scanline_density   : hint_range(100.0, 2000.0) = 720.0;
uniform float scanline_speed     : hint_range(0.0, 200.0)    = 35.0;   // animierte Scanline (CSS-Look)

// ── RGB-Split ─────────────────────────────────────
uniform float chromatic_offset   : hint_range(0.0, 0.01)     = 0.0018;

// ── Vignette ──────────────────────────────────────
uniform float vignette_strength  : hint_range(0.0, 2.0)      = 0.85;
uniform float vignette_inner     : hint_range(0.0, 1.0)      = 0.42;

// ── Flicker ───────────────────────────────────────
uniform float flicker_strength   : hint_range(0.0, 0.2)      = 0.025;

// ── Haze (radialer Magenta-Schimmer) ──────────────
uniform vec4  haze_color         : source_color = vec4(0.45, 0.05, 0.35, 1.0);
uniform float haze_strength      : hint_range(0.0, 1.0)      = 0.22;

void fragment() {
    vec2 uv = SCREEN_UV;
    vec2 center = vec2(0.5);
    vec2 dir = uv - center;
    float dist = length(dir);
    vec2 ndir = normalize(dir + 0.0001);

    // Chromatic aberration: RGB-Split radial vom Zentrum
    // PERF-05: 3→2 SCREEN_TEXTURE lookups — G averaged from both offset samples (visually identical
    // since chromatic_offset is 0.0018; saves one texture read per fragment across full screen).
    vec4 col_neg = texture(SCREEN_TEXTURE, uv - ndir * chromatic_offset * dist);
    vec4 col_pos = texture(SCREEN_TEXTURE, uv + ndir * chromatic_offset * dist);
    vec3 col = vec3(col_neg.r, (col_neg.g + col_pos.g) * 0.5, col_pos.b);

    // Animierte Scanlines: Linien wandern langsam nach unten
    float scan_y = uv.y * scanline_density - TIME * scanline_speed;
    float scan = sin(scan_y) * 0.5 + 0.5;
    col *= 1.0 - scan * scanline_strength;

    // Haze: weicher Magenta-Schimmer als zweite Schicht
    float haze = (1.0 - smoothstep(0.0, 0.7, dist)) * haze_strength;
    col += haze_color.rgb * haze * 0.3;

    // Vignette
    float vig = smoothstep(vignette_inner, 1.0, dist);
    col *= 1.0 - vig * vignette_strength;

    // Flicker — niederfrequentes Schwanken
    float flick = 1.0 - flicker_strength * fract(sin(TIME * 7.3) * 43758.5);
    col *= flick;

    COLOR = vec4(col, 1.0);
}
