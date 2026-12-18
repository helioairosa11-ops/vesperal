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
	// base de musgo contínua (1-2 px) para a erva nascer do chão e não flutuar
	float base_h = 1.0 + step(0.5, a_hash(vec2(px, 21.0)));
	if (py < base_h) {
		best = 1.0;
		col = c_dark.rgb * (0.85 + 0.15 * a_hash(vec2(px, 5.0)));
	}
	// vento coerente: todas as lâminas vizinhas inclinam para o mesmo lado (sem formar "^" de arame)
	float gust = sin(TIME * 1.3 * wind + px * 0.04) * 0.8 + (a_noise(vec2(px * 0.02, TIME * 0.5)) - 0.5) * 1.2;
	for (int o = -3; o <= 3; o++) {
		float bx = px + float(o);
		float h = a_hash(vec2(bx, 7.0));
		if (h > density) continue;
		float bh = floor(rect_size.y * height * (0.35 + 0.65 * a_hash(vec2(bx, 3.0))));
		if (py >= bh) continue;
		float t = py / max(bh, 1.0);
		float push = clamp(1.0 - abs(bx - player_x) / 14.0, 0.0, 1.0) * sign(bx - player_x) * 4.0;
		float lean = (a_hash(vec2(bx, 13.0)) - 0.5) * 1.5;
		float sw = (gust + lean) * 1.3 * wind + push;
		float lx = bx + sw * t * t;
		// lâmina com 2 px na base e 1 px na ponta
		float half_w = mix(1.0, 0.5, t);
		if (abs(px - lx) < half_w) {
			best = 1.0;
			float shade = t * (0.55 + 0.45 * a_hash(vec2(bx, 11.0)));
			col = mix(c_dark.rgb, c_light.rgb, shade);
			if (px - lx > 0.0 && t < 0.8) col *= 0.82;   // lado em sombra
		}
	}
	COLOR = vec4(col, best);
}
