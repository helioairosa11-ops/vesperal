// Lava em pixel art: crosta escura que corre devagar, veios incandescentes, ondas à superfície e bolhas que rebentam.
shader_type canvas_item;
render_mode blend_mix, unshaded;
#include "res://ambient/noise.gdshaderinc"
uniform vec2 rect_size = vec2(100.0, 40.0);   // em píxeis do mundo
uniform float px = 1.0;                       // tamanho do píxel da arte (mundo)
uniform float seed = 0.0;
uniform vec4 c_crust : source_color = vec4(0.16, 0.03, 0.02, 1.0);
uniform vec4 c_red : source_color = vec4(0.62, 0.1, 0.03, 1.0);
uniform vec4 c_orange : source_color = vec4(1.0, 0.42, 0.06, 1.0);
uniform vec4 c_yellow : source_color = vec4(1.0, 0.78, 0.36, 1.0);

void fragment() {
	// grelha de pixel art
	vec2 p = floor(UV * rect_size / px) * px;
	float t = TIME;
	// superfície ondulada (a lava começa 3 px abaixo do topo do retângulo)
	float wave = 1.6 + sin(p.x * 0.16 + t * 1.8 + seed) * 1.0 + sin(p.x * 0.05 - t * 1.1) * 0.8;
	float d = p.y - wave;                       // profundidade abaixo da superfície
	if (d < 0.0) {
		// salpicos/gotas acima da superfície
		float drop = step(0.985, a_hash(vec2(floor(p.x / 3.0), floor(t * 3.0) + seed)));
		COLOR = vec4(c_orange.rgb, drop * step(-2.0, d));
	} else {
		// corrente: duas camadas de ruído a deslizar em sentidos opostos
		vec2 q = vec2(p.x * 0.045 + t * 0.12, p.y * 0.09 - t * 0.05);
		float n = a_fbm(q + seed) * 0.65 + a_fbm(vec2(p.x * 0.09 - t * 0.2, p.y * 0.16 + t * 0.07) + 3.1) * 0.35;
		// veios: onde o ruído passa perto de 0.5 a crosta abre-se
		float vein = 1.0 - smoothstep(0.0, 0.09, abs(n - 0.5));
		float heat = clamp((n - 0.35) * 1.3 + vein * 0.75 - d * 0.018, 0.0, 1.2);
		// a superfície brilha mais (é onde a crosta parte)
		heat += (1.0 - smoothstep(0.0, 3.0, d)) * 0.5;
		// bolhas: células que incham e rebentam
		vec2 cell = floor(vec2(p.x / 9.0, 0.0));
		float ph = fract(t * 0.35 + a_hash(cell + seed) * 7.0);
		float bx = cell.x * 9.0 + 4.5;
		float br = ph * 3.2 * step(0.55, a_hash(cell + 11.0));
		float bub = 1.0 - step(br, length(vec2(p.x - bx, d - 1.0)));
		heat += bub * (1.0 - ph) * 0.9;
		// quantiza em 4 tons (pixel art)
		vec3 col;
		if (heat < 0.3) col = c_crust.rgb;
		else if (heat < 0.5) col = c_red.rgb;
		else if (heat < 0.78) col = c_orange.rgb;
		else col = c_yellow.rgb;
		COLOR = vec4(col, 1.0);
	}
}
