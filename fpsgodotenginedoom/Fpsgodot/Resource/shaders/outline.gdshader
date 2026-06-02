// res://Resource/shaders/outline.gdshader
shader_type canvas_item;

uniform vec4 outline_color : source_color = vec4(1.0, 0.0, 0.0, 1.0);
uniform float outline_size : hint_range(0.0, 0.05) = 0.02;
uniform float outline_intensity : hint_range(0.0, 2.0) = 1.0;

void fragment() {
    vec4 color = texture(TEXTURE, UV);
    
    // Si es un píxel transparente, intentar dibujar outline
    if (color.a < 0.1) {
        float alpha = 0.0;
        
        // Samplear vecinos
        alpha = max(alpha, texture(TEXTURE, UV + vec2(-outline_size, 0.0)).a);
        alpha = max(alpha, texture(TEXTURE, UV + vec2(outline_size, 0.0)).a);
        alpha = max(alpha, texture(TEXTURE, UV + vec2(0.0, -outline_size)).a);
        alpha = max(alpha, texture(TEXTURE, UV + vec2(0.0, outline_size)).a);
        alpha = max(alpha, texture(TEXTURE, UV + vec2(-outline_size, -outline_size)).a);
        alpha = max(alpha, texture(TEXTURE, UV + vec2(outline_size, outline_size)).a);
        alpha = max(alpha, texture(TEXTURE, UV + vec2(-outline_size, outline_size)).a);
        alpha = max(alpha, texture(TEXTURE, UV + vec2(outline_size, -outline_size)).a);
        
        if (alpha > 0.0) {
            COLOR = outline_color;
            COLOR.a = alpha * outline_intensity;
        } else {
            COLOR = vec4(0.0);
        }
    } else {
        // Píxel normal del sprite
        COLOR = color;
    }
}