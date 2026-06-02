// res://shaders/blood_splat_shader.gdshader
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, unshaded;

uniform sampler2D albedo_texture : source_color;
uniform float global_life : hint_range(0.0, 1.0) = 0.0;
uniform vec4 color_tint : source_color = vec4(0.8, 0.1, 0.1, 1.0);

void vertex() {
    // Las manchas de sangre NO se mueven, solo rotan aleatoriamente
    float seed = INSTANCE_CUSTOM.y;
    float rot = seed * 6.28318;
    
    // Rotación aleatoria alrededor del eje Y
    vec3 right = vec3(cos(rot), 0.0, sin(rot));
    vec3 forward = vec3(-sin(rot), 0.0, cos(rot));
    vec3 up = vec3(0.0, 1.0, 0.0);
    
    MODELVIEW_MATRIX[0] = vec4(right, 0.0);
    MODELVIEW_MATRIX[1] = vec4(up, 0.0);
    MODELVIEW_MATRIX[2] = vec4(forward, 0.0);
    
    // Escala aleatoria
    float scale = 0.5 + seed * 0.5;
    MODELVIEW_MATRIX[0].xyz *= scale;
    MODELVIEW_MATRIX[2].xyz *= scale;
}

void fragment() {
    vec4 tex = texture(albedo_texture, UV);
    float alpha = tex.a * (1.0 - global_life * 0.3);
    ALBEDO = color_tint.rgb;
    ALPHA = alpha;
}