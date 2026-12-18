// ═══════════════════════════════════════════════════════════════
// MMC_neon_glow.gdshader
// Echter Neon-Glow für Labels / ColorRects via radialem Blur
// ═══════════════════════════════════════════════════════════════
// Einsatz pro Label:
//   var mat := ShaderMaterial.new()
//   mat.shader = preload("res://shaders/MMC_neon_glow.gdshader")
//   mat.set_shader_parameter("glow_color", Color(1.0, 0.169, 0.839))
//   mat.set_shader_parameter("glow_size", 4.0)
//   mat.set_shader_parameter("glow_intensity", 2.5)
//   label.material = mat
//
// Zusätzlich für knackigen Look: CanvasItem → Material → BackBuffer? NEIN.
// Stattdessen: WorldEnvironment mit Glow-Bloom aktivieren (siehe README).
// ═══════════════════════════════════════════════════════════════

shader_type canvas_item;
render_mode blend_add;   // Glow ist additiv über Text

uniform vec4  glow_color : source_color = vec4(0.153, 0.898, 1.0, 1.0);
// PERF-04: samples 24→12, rings 4→2 — reduces fragment texture lookups from 96 to 24.
// Visual difference is negligible; Godot's WorldEnvironment Bloom provides the macro glow.
uniform float glow_size      : hint_range(0.0, 24.0) = 8.0;
uniform float glow_intensity : hint_range(0.0, 6.0)  = 1.5;
uniform float glow_samples   : hint_range(4.0, 32.0) = 12.0;

void fragment() {
    vec2 px = TEXTURE_PIXEL_SIZE;
    vec2 r1 = px * (glow_size * 0.55);
    vec2 r2 = px * (glow_size * 1.30);
    vec2 d1 = r1 * 0.70710678;
    vec2 d2 = r2 * 0.70710678;

    // Unrolled 8-direction × 2-ring kernel: 16 texture fetches (was 24) and 0 cos/sin per pixel.
    float inner =
        texture(TEXTURE, UV + vec2( r1.x,  0.0)).a +
        texture(TEXTURE, UV + vec2(-r1.x,  0.0)).a +
        texture(TEXTURE, UV + vec2( 0.0,  r1.y)).a +
        texture(TEXTURE, UV + vec2( 0.0, -r1.y)).a +
        texture(TEXTURE, UV + vec2( d1.x,  d1.y)).a +
        texture(TEXTURE, UV + vec2(-d1.x,  d1.y)).a +
        texture(TEXTURE, UV + vec2( d1.x, -d1.y)).a +
        texture(TEXTURE, UV + vec2(-d1.x, -d1.y)).a;

    float outer =
        texture(TEXTURE, UV + vec2( r2.x,  0.0)).a +
        texture(TEXTURE, UV + vec2(-r2.x,  0.0)).a +
        texture(TEXTURE, UV + vec2( 0.0,  r2.y)).a +
        texture(TEXTURE, UV + vec2( 0.0, -r2.y)).a +
        texture(TEXTURE, UV + vec2( d2.x,  d2.y)).a +
        texture(TEXTURE, UV + vec2(-d2.x,  d2.y)).a +
        texture(TEXTURE, UV + vec2( d2.x, -d2.y)).a +
        texture(TEXTURE, UV + vec2(-d2.x, -d2.y)).a;

    float a = (inner * 0.60 + outer * 0.40) * 0.125;

    vec3 c = glow_color.rgb * a * glow_intensity;
    // Original-Alpha oben drauf für scharfen Kern
    float core = texture(TEXTURE, UV).a;
    c += glow_color.rgb * core;

    COLOR = vec4(c, (a + core) * glow_color.a);
}
