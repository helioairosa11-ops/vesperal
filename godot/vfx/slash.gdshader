// Rasto de golpe: crescente de luz que varre do início ao fim do arco (mode 0) ou risco de estocada (mode 1).
// O Tween do slash_vfx.gd anima "progress" de 0 a ~1.6: a cabeça avança e a cauda apaga-se atrás.
shader_type canvas_item;
render_mode blend_add;
#include "res://ambient/noise.gdshaderinc"
uniform float progress = 0.5;
uniform float a0 = -1.9;            // início do arco (rad; 0 = frente, positivo = para baixo)
uniform float a1 = 0.9;             // fim do arco
uniform float r_in : hint_range(0.0, 1.0) = 0.45;
uniform float r_out : hint_range(0.0, 1.0) = 0.95;
uniform float trail : hint_range(0.1, 1.0) = 0.6;
uniform int mode = 0;
uniform vec4 col_edge : source_color = vec4(1.0, 0.55, 0.2, 1.0);
uniform vec4 col_core : source_color = vec4(1.0, 0.97, 0.88, 1.0);
uniform float fade = 1.0;
uniform float pix = 64.0;           // tamanho do "píxel" (o rasto fica em pixel art como o resto do jogo)
void fragment() {
	vec2 uv = (floor(UV * pix) + 0.5) / pix;
	vec2 p = (uv - 0.5) * 2.0;
	float k; float d;
	if (mode == 1) {
		k = uv.x;                        // estocada: risco ao longo de x
		d = abs(p.y) / mix(0.08, 0.32, k);
	} else {
		float r = length(p);
		float ang = atan(p.y, p.x);
		float span = a1 - a0;
		float sg = sign(span);
		float dd = mod(sg * (ang - a0) + 12.566370, 6.283185);
		k = dd / max(abs(span), 0.001);
		float w = (r_out - r_in);
		float rc = r_in + w * 0.62;
		d = abs(r - rc) / (w * 0.5);
	}
	float head = progress;
	float tail = progress - trail;
	float along = (k - tail) / max(head - tail, 0.001);
	float inside = step(0.0, k) * step(k, 1.0) * step(0.0, along) * step(along, 1.0);
	float thick = mix(0.2, 1.0, smoothstep(0.0, 0.85, along));
	float band = 1.0 - smoothstep(thick * 0.55, thick, d);
	float streak = 0.65 + 0.35 * a_noise(vec2(k * 14.0, d * 5.0 + progress * 3.0));
	float a = inside * band * pow(clamp(along, 0.0, 1.0), 0.7) * streak * fade * 1.3;
	float core = smoothstep(0.55, 0.0, d) * smoothstep(0.5, 1.0, along);
	vec3 c = mix(col_edge.rgb, col_core.rgb, core);
	COLOR = vec4(c, a);
}
