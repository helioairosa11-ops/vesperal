// Corrente / trepadeira pendurada do tecto: elos ou folhas em pixel art, a balançar (só a ponta de baixo anda).
shader_type canvas_item;
#include "res://ambient/noise.gdshaderinc"
uniform int kind = 0;               // 0 = corrente, 1 = trepadeira
uniform vec4 c1 : source_color = vec4(0.18, 0.17, 0.2, 1.0);
uniform vec4 c2 : source_color = vec4(0.38, 0.36, 0.4, 1.0);
uniform float swing = 6.0;          // amplitude (px) na ponta
uniform float seed = 0.0;
uniform vec2 rect_size = vec2(8.0, 50.0);
void vertex() {
	float k = UV.y * UV.y;
	VERTEX.x += sin(TIME * 1.3 + seed) * swing * k + sin(TIME * 2.9 + seed * 2.0) * swing * 0.25 * k;
}
void fragment() {
	vec2 p = floor(UV * rect_size);
	float cx = floor(rect_size.x / 2.0);
	float a = 0.0; vec3 c = c1.rgb;
	if (kind == 0) {
		float link = mod(p.y, 6.0);
		bool vert = mod(floor(p.y / 6.0), 2.0) < 1.0;
		if (vert) { a = (abs(p.x - cx) <= 1.0 && (link < 1.0 || link > 4.0 || abs(p.x - cx) == 1.0)) ? 1.0 : 0.0; c = (p.x <= cx) ? c2.rgb : c1.rgb; }
		else { a = (abs(p.x - cx) < 0.5) ? 1.0 : 0.0; c = c2.rgb; }
	} else {
		float stem = abs(p.x - cx - floor(sin(p.y * 0.4 + seed) * 1.2)) < 0.5 ? 1.0 : 0.0;
		float leaf = 0.0;
		float lp = mod(p.y + floor(seed * 3.0), 7.0);
		if (lp < 3.0) { float side = mod(floor((p.y + seed * 3.0) / 7.0), 2.0) < 1.0 ? -1.0 : 1.0; float dx = (p.x - cx) * side; leaf = (dx >= 1.0 && dx <= 3.0 - lp) ? 1.0 : 0.0; }
		a = max(stem, leaf); c = leaf > 0.5 ? mix(c1.rgb, c2.rgb, 0.6) : c1.rgb;
	}
	float fade = smoothstep(rect_size.y, rect_size.y - 4.0, p.y);
	COLOR = vec4(c, a * fade);
}
