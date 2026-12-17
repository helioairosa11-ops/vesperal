// Vento: filamentos longos e curvos (correntes de ar) que ondulam e passam em rajadas.
shader_type canvas_item;
render_mode blend_add;
#include "res://ambient/noise.gdshaderinc"
uniform vec4 tint : source_color = vec4(0.9, 0.9, 1.0, 0.35);
uniform float lanes = 9.0;           // quantas correntes na altura do ecrã
uniform float speed = 0.9;           // velocidade das rajadas
uniform float curl = 0.12;           // quanto ondulam
uniform float width : hint_range(0.005, 0.2) = 0.035;
uniform float gust_len : hint_range(0.05, 1.0) = 0.35;  // comprimento de cada rajada
uniform float band_top : hint_range(-0.5, 1.5) = 0.05;
uniform float band_bottom : hint_range(-0.5, 1.5) = 0.95;
uniform vec2 scroll = vec2(0.0);
uniform vec2 rect_size = vec2(640.0, 360.0);
void fragment() {
	float asp = rect_size.x / rect_size.y;
	vec2 p = vec2(UV.x * asp + scroll.x / rect_size.y, UV.y);
	// a corrente curva-se com ruído lento
	float y = p.y + (a_fbm(vec2(p.x * 1.3 - TIME * 0.15, p.y * 2.0)) - 0.5) * curl * 2.0;
	float row = floor(y * lanes);
	float fy = fract(y * lanes) - 0.5;
	float rnd = a_hash(vec2(row, 3.7));
	float line = 1.0 - smoothstep(0.0, width * lanes, abs(fy - (rnd - 0.5) * 0.6));
	// rajadas: pedaços da corrente que viajam da direita para a esquerda, com cabeça brilhante e cauda longa
	float x = p.x * (0.8 + rnd * 0.6) + TIME * speed * (0.7 + rnd * 0.6) + rnd * 17.0;
	float seg = fract(x / (gust_len * 3.0));
	float gust = smoothstep(0.0, 0.08, seg) * (1.0 - smoothstep(0.08, gust_len * 0.9 + 0.08, seg));
	gust *= step(0.35, a_hash(vec2(row, floor(x / (gust_len * 3.0)))));   // nem todas as correntes sopram ao mesmo tempo
	float m = smoothstep(band_top - 0.1, band_top + 0.1, UV.y) * (1.0 - smoothstep(band_bottom - 0.1, band_bottom + 0.1, UV.y));
	COLOR = vec4(tint.rgb, tint.a * line * gust * m);
}
