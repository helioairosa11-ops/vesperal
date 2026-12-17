// Nuvens: formas recortadas do ruído, com lado claro e lado escuro, a correr com o vento.
shader_type canvas_item;
#include "res://ambient/noise.gdshaderinc"
uniform vec4 col_dark : source_color = vec4(0.18, 0.17, 0.25, 0.9);
uniform vec4 col_light : source_color = vec4(0.62, 0.58, 0.72, 0.9);
uniform float cover : hint_range(0.0, 1.0) = 0.48;
uniform float softness : hint_range(0.01, 0.5) = 0.14;
uniform float scale = 2.2;
uniform vec2 speed = vec2(0.06, 0.0);
uniform float band_top : hint_range(-0.5, 1.5) = -0.2;
uniform float band_bottom : hint_range(-0.5, 1.5) = 0.55;
uniform float edge : hint_range(0.01, 1.0) = 0.2;
uniform vec2 scroll = vec2(0.0);
uniform vec2 rect_size = vec2(640.0, 360.0);
void fragment() {
	vec2 p = vec2(UV.x * rect_size.x / rect_size.y, UV.y * 1.8) * scale + scroll / rect_size.y * scale + TIME * speed;
	float n = a_fbm(p + 0.8 * a_fbm(p * 0.6 - TIME * speed * 0.4));
	float a = smoothstep(cover, cover + softness, n);
	float sh = a_fbm(p * 1.7 + vec2(0.0, -0.35));
	vec4 c = mix(col_dark, col_light, smoothstep(0.35, 0.75, sh));
	float m = smoothstep(band_top - edge, band_top + edge, UV.y) * (1.0 - smoothstep(band_bottom - edge, band_bottom + edge, UV.y));
	COLOR = vec4(c.rgb, c.a * a * m);
}
