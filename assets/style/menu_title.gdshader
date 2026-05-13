shader_type canvas_item;

uniform vec4 color_start : source_color = vec4(0.22, 0.74, 0.97, 1.0);
uniform vec4 color_end : source_color = vec4(0.51, 0.55, 0.97, 1.0);
uniform int direction : hint_range(0, 3) = 0;
uniform vec2 label_size = vec2(100.0, 30.0);  // 需要在脚本中同步

varying vec2 local_pos;

void vertex() {
    local_pos = VERTEX;  // 局部空间像素坐标
}

void fragment() {
    // 归一化为 0~1 的局部 UV
    vec2 local_uv = local_pos / label_size;
    
    float t = 0.0;
    if (direction == 0) {
        t = local_uv.x;
    } else if (direction == 1) {
        t = local_uv.y;
    } else if (direction == 2) {
        t = (local_uv.x + local_uv.y) * 0.5;
    } else {
        t = ((1.0 - local_uv.x) + local_uv.y) * 0.5;
    }
    
    t = clamp(t, 0.0, 1.0);
    
    vec4 gradient = mix(color_start, color_end, t);
    vec4 texture_color = texture(TEXTURE, UV);
    COLOR = vec4(gradient.rgb, texture_color.a * gradient.a);
}