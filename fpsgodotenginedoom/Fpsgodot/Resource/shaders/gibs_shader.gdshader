// res://shaders/gibs_shader.gdshader
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform sampler2D albedo_texture : source_color;
uniform float global_life : hint_range(0.0, 1.0) = 0.0;
uniform vec4 color_tint : source_color = vec4(1.0);
uniform float base_speed : hint_range(0.0, 30.0) = 15.0;
uniform float gravity : hint_range(0.0, 30.0) = 20.0;
uniform float spread : hint_range(0.0, 2.0) = 1.0;

void vertex() {
    float life = global_life;
    float seed = INSTANCE_CUSTOM.y;
    
    // Dirección explosiva (más violenta que sangre normal)
    vec3 direction = vec3(
        sin(float(INSTANCE_ID) * 12.9898 + seed) * 2.0 - 1.0,
        abs(cos(float(INSTANCE_ID) * 78.233 + seed)) * 1.5,
        sin(float(INSTANCE_ID) * 45.164 * seed) * 2.0 - 1.0
    );
    direction = normalize(direction) * spread;
    
    // Velocidad balística (más realista para pedazos)
    float speed = base_speed * (1.0 - life * 0.2);
    vec3 velocity = direction * speed;
    vec3 gravity_effect = vec3(0.0, -gravity, 0.0) * life;
    
    vec3 displacement = (velocity + gravity_effect) * life;
    
    MODELVIEW_MATRIX[3].xyz += displacement;
    
    // Rotación aleatoria para los gibs
    float rot_speed = sin(float(INSTANCE_ID) * 3.14159) * 5.0;
    MODELVIEW_MATRIX[0].xyz = normalize(MODELVIEW_MATRIX[0].xyz) * (1.0 - life * 0.5);
    MODELVIEW_MATRIX[1].xyz = normalize(MODELVIEW_MATRIX[1].xyz) * (1.0 - life * 0.5);
    
    // Escala que se mantiene (no se desvanece tanto)
    float scale = 1.0 - life * 0.3;
    MODELVIEW_MATRIX[0].xyz *= scale;
    MODELVIEW_MATRIX[1].xyz *= scale;
    MODELVIEW_MATRIX[2].xyz *= scale;
}

void fragment() {
    vec4 tex = texture(albedo_texture, UV);
    float alpha = tex.a * (1.0 - global_life * 0.5);
    ALBEDO = tex.rgb * color_tint.rgb;
    ALPHA = alpha;
}