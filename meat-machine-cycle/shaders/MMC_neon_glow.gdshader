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
    float a = 0.0;
    float total = 0.0;
    int samples = int(glow_samples);

    // 2 rings (was 4) × 12 samples (was 24) = 24 texture lookups per fragment (was 96).
    // Weights adjusted to maintain the same weighted falloff as the 4-ring variant.
    for (int i = 0; i < samples; i++) {
        float ang = float(i) / float(samples) * 6.2831853;
        vec2 offset = vec2(cos(ang), sin(ang)) * glow_size * px;
        a += texture(TEXTURE, UV + offset * 0.55).a * 0.60;
        a += texture(TEXTURE, UV + offset * 1.30).a * 0.40;
        total += 1.0;
    }
    a /= total;

    vec3 c = glow_color.rgb * a * glow_intensity;
    // Original-Alpha oben drauf für scharfen Kern
    float core = texture(TEXTURE, UV).a;
    c += glow_color.rgb * core;

    COLOR = vec4(c, (a + core) * glow_color.a);
}
