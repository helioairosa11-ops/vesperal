// Chama viva em pixel art: forma de gota que dança com ruído, do vermelho na ponta ao branco no coração.
shader_type canvas_item;
render_mode blend_add;
#include "res://ambient/noise.gdshaderinc"
uniform float pix = 16.0;
uniform float speed = 3.0;
uniform float seed = 0.0;
uniform vec4 c_tip : source_color = vec4(0.85, 0.18, 0.05, 1.0);
uniform vec4 c_mid : source_color = vec4(1.0, 0.55, 0.12, 1.0);
uniform vec4 c_core : source_color = vec4(1.0, 0.92, 0.6, 1.0);
void fragment() {
	vec2 uv = (floor(UV * pix) + 0.5) / pix;
	float y = 1.0 - uv.y;                       // 0 em baixo, 1 em cima
	float n = a_fbm(vec2(uv.x * 2.5 + seed, y * 2.2 - TIME * speed));
	float sway = (n - 0.5) * 0.35 * y + sin(TIME * 2.3 + seed) * 0.04 * y;
	float x = abs(uv.x - 0.5 - sway);
	float w = 0.42 * (1.0 - pow(y, 0.9)) + 0.04;
	float shape = smoothstep(w, w - 0.1, x) * (1.0 - smoothstep(0.55, 0.95, y + (n - 0.5) * 0.5));
	float heat = shape * (1.0 - y * 0.9) * (0.8 + 0.4 * n);
	vec3 c = mix(c_tip.rgb, c_mid.rgb, smoothstep(0.1, 0.4, heat));
	c = mix(c, c_core.rgb, smoothstep(0.45, 0.8, heat));
	float a = floor(clamp(shape * 1.2, 0.0, 1.0) * 4.0 + 0.5) / 4.0;   // degraus (pixel art)
	COLOR = vec4(c, a);
}
