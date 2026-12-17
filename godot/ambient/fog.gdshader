// Névoa pintada: ruído com distorção, numa faixa da altura do ecrã. Ajusta tudo no Inspector.
shader_type canvas_item;
#include "res://ambient/noise.gdshaderinc"
uniform vec4 tint : source_color = vec4(0.6, 0.7, 0.65, 0.5);
uniform float scale = 3.0;
uniform vec2 speed = vec2(0.03, 0.0);
uniform float band_top : hint_range(-0.5, 1.5) = 0.55;
uniform float band_bottom : hint_range(-0.5, 1.5) = 1.2;
uniform float edge : hint_range(0.01, 1.0) = 0.25;
uniform float contrast = 1.5;
uniform vec2 scroll = vec2(0.0);        // posto pelo ambient.gd (paralaxe)
uniform vec2 rect_size = vec2(640.0, 360.0);
void fragment() {
	vec2 p = vec2(UV.x * rect_size.x / rect_size.y, UV.y) * scale + scroll / rect_size.y * scale + TIME * speed;
	float n = a_fbm(p + 1.6 * a_fbm(p * 0.5 + TIME * speed * 0.7));
	n = pow(clamp(n, 0.0, 1.0), contrast) * 1.6;
	float m = smoothstep(band_top - edge, band_top + edge, UV.y) * (1.0 - smoothstep(band_bottom - edge, band_bottom + edge, UV.y));
	COLOR = vec4(tint.rgb, clamp(tint.a * n * m, 0.0, 1.0));
}
