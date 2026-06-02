shader_type spatial;
// VITAL: render_mode blend_mix activa la transparencia
render_mode blend_mix, depth_draw_always, cull_disabled;

uniform sampler2D textura_agua : source_color;

void fragment() {
    // Distorsión clásica de Quake/Doom
    vec2 uv = UV + vec2(sin(TIME * 0.5) * 0.02, cos(TIME * 3.5) * 0.02);
    vec4 color = texture(textura_agua, uv);
    ALBEDO = color.rgb;
    ALPHA = 0.6; // Esto activa la transparencia (0.0 a 1.0)
}