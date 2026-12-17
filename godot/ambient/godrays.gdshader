// Feixes de luz suaves, inclinados, que respiram devagar (luz a entrar por fendas ou janelas).
shader_type canvas_item;
render_mode blend_add;
#include "res://ambient/noise.gdshaderinc"
uniform vec4 tint : source_color = vec4(0.8, 0.9, 0.75, 0.25);
uniform float angle = 0.35;
uniform float count = 5.0;
uniform float sharp : hint_range(0.0, 1.0) = 0.55;
uniform float length_y : hint_range(0.1, 1.5) = 0.85;
uniform vec2 scroll = vec2(0.0);
uniform vec2 rect_size = vec2(640.0, 360.0);
void fragment() {
	float x = UV.x * rect_size.x / rect_size.y + UV.y * angle + scroll.x / rect_size.y;
	float r = a_fbm(vec2(x * count, TIME * 0.06));
	r = smoothstep(sharp, sharp + 0.3, r);
	float fl = 0.7 + 0.3 * sin(TIME * 0.6 + x * 4.0);
	float dust = 0.75 + 0.25 * a_fbm(vec2(x * 20.0, UV.y * 6.0 - TIME * 0.3));
	float a = r * fl * dust * (1.0 - smoothstep(0.0, length_y, UV.y)) * smoothstep(0.0, 0.06, UV.y);
	COLOR = vec4(tint.rgb, tint.a * a);
}
