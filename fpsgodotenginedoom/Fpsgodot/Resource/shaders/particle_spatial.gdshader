shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform sampler2D albedo_texture : source_color;
uniform float global_life : hint_range(0.0, 1.0) = 0.0;
uniform vec4 color_tint : source_color = vec4(1.0);
uniform int sprite_columns : hint_range(1, 16) = 4;
uniform int sprite_rows : hint_range(1, 16) = 4;

// Velocidad y gravedad configurables
uniform float base_speed : hint_range(0.0, 20.0) = 5.0;
uniform float gravity : hint_range(0.0, 20.0) = 9.8;
uniform float spread : hint_range(0.0, 1.0) = 0.5;

void vertex() {
    // Obtener datos de la instancia
    float life = global_life;
    float seed = INSTANCE_CUSTOM.y;
    
    // Generar dirección aleatoria basada en INSTANCE_ID
    vec3 direction = vec3(
        sin(float(INSTANCE_ID) * 12.9898 + seed),
        cos(float(INSTANCE_ID) * 78.233 + seed) * 0.5,
        sin(float(INSTANCE_ID) * 45.164 * seed)
    );
    direction = normalize(direction) * spread;
    
    // Agregar un poco de aleatoriedad vertical
    direction.y += abs(sin(float(INSTANCE_ID) * 6.283)) * 0.3;
    direction = normalize(direction);
    
    // Física simplificada
    float speed = base_speed * (1.0 - life * 0.5);
    vec3 velocity = direction * speed;
    vec3 gravity_effect = vec3(0.0, -gravity, 0.0) * life * life;
    
    vec3 displacement = (velocity + gravity_effect) * life * 1.5;
    
    // Aplicar desplazamiento
    MODELVIEW_MATRIX[3].xyz += displacement;
    
    // Escala (desvanecimiento)
    float scale = smoothstep(1.0, 0.3, life);
    scale *= smoothstep(0.0, 0.1, life);
    MODELVIEW_MATRIX[0].xyz *= scale;
    MODELVIEW_MATRIX[1].xyz *= scale;
    MODELVIEW_MATRIX[2].xyz *= scale;
    
    // Animación de spritesheet
    int total_frames = sprite_columns * sprite_rows;
    int current_frame = int(life * float(total_frames));
    current_frame = clamp(current_frame, 0, total_frames - 1);
    
    float frame_w = 1.0 / float(sprite_columns);
    float frame_h = 1.0 / float(sprite_rows);
    int frame_x = current_frame % sprite_columns;
    int frame_y = current_frame / sprite_columns;
    
    UV = UV * vec2(frame_w, frame_h) + vec2(float(frame_x) * frame_w, float(frame_y) * frame_h);
}

void fragment() {
    vec4 tex = texture(albedo_texture, UV);
    float alpha = tex.a * (1.0 - global_life);
    ALBEDO = tex.rgb * color_tint.rgb;
    ALPHA = alpha;
}