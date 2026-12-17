// Erva e ervas daninhas: lâminas em pixel art que ondulam com o vento e se afastam da heroína quando ela passa.
shader_type canvas_item;
#include "res://ambient/noise.gdshaderinc"
uniform vec4 c_dark : source_color = vec4(0.12, 0.2, 0.1, 1.0);
uniform vec4 c_light : source_color = vec4(0.35, 0.5, 0.22, 1.0);
uniform float density = 0.55;       // fração de colunas com lâmina
uniform float height = 1.0;         // altura relativa das lâminas
uniform vec2 rect_size = vec2(100.0, 12.0);
uniform float player_x = -9999.0;   // x da heroína em píxeis do retângulo (posto pelo grass.gd)
uniform float wind = 1.0;
void fragment() {
	float px = floor(UV.x * rect_size.x);
	float py = floor((1.0 - UV.y) * rect_size.y);     // 0 = chão
	float best = 0.0; vec3 col = vec3(0.0);
	// cada coluna pode ter uma lâmina; procura nas vizinhas (as lâminas inclinam-se)
	for (int o = -3; o <= 3; o++) {
		float bx = px + float(o);
		float h = a_hash(vec2(bx, 7.0));
		if (h > density) continue;
		float bh = floor(rect_size.y * height * (0.45 + 0.55 * a_hash(vec2(bx, 3.0))));
		if (py >= bh) continue;
		float t = py / max(bh, 1.0);
		float push = clamp(1.0 - abs(bx - player_x) / 14.0, 0.0, 1.0) * sign(bx - player_x) * 4.0;
		float sw = (sin(TIME * 1.7 * wind + bx * 0.35) + a_noise(vec2(bx * 0.1, TIME * 0.8)) - 0.5) * 1.6 * wind + push;
		float lx = bx + floor(sw * t * t + 0.5);
		if (abs(px - lx) < 0.5) {
			best = 1.0;
			col = mix(c_dark.rgb, c_light.rgb, t * (0.6 + 0.4 * a_hash(vec2(bx, 11.0))));
		}
	}
	COLOR = vec4(col, best);
}
