// Onda da Lâmina do Espírito: um crescente de vitral (células de cor com chumbo escuro entre elas),
// núcleo de luz branca, halo e franjas espectrais. Virado para a direita; o nó espelha-se para a esquerda.
shader_type canvas_item;
render_mode blend_add;
#include "res://ambient/noise.gdshaderinc"
uniform vec4 c1 : source_color = vec4(0.62, 0.42, 1.0, 1.0);   // violeta
uniform vec4 c2 : source_color = vec4(0.35, 0.55, 1.0, 1.0);   // azul
uniform vec4 c3 : source_color = vec4(1.0, 0.45, 0.7, 1.0);    // rosa
uniform vec4 c4 : source_color = vec4(1.0, 0.85, 0.5, 1.0);   // ouro
uniform float cells = 7.0;
uniform float intensity = 1.0;
uniform float pix = 48.0;
void fragment() {
	vec2 uv = (floor(UV * pix) + 0.5) / pix;
	vec2 p = (uv - 0.5) * 2.0;
	p.y *= 0.9;
	float outer = length(p - vec2(-0.25, 0.0));
	float inner = length(p - vec2(-0.62, 0.0));
	float body = smoothstep(0.92, 0.86, outer) * smoothstep(0.78, 0.84, inner);
	float halo = smoothstep(1.0, 0.7, outer) * smoothstep(0.6, 0.85, inner) * 0.35;
	float ang = atan(p.y, p.x + 0.25);
	float cid = floor(ang / 3.14159 * cells + a_noise(vec2(ang * 3.0, 1.0)) * 0.8);
	float h = a_hash(vec2(cid, 2.0));
	vec3 col = h < 0.3 ? c1.rgb : (h < 0.55 ? c2.rgb : (h < 0.8 ? c3.rgb : c4.rgb));
	float lead = smoothstep(0.08, 0.0, abs(fract(ang / 3.14159 * cells + a_noise(vec2(ang * 3.0, 1.0)) * 0.8) - 0.0))
		+ smoothstep(0.035, 0.0, abs(outer - 0.875)) * 0.6;
	float shimmer = 0.75 + 0.25 * sin(TIME * 9.0 + cid * 1.7);
	float core = smoothstep(0.86, 0.9, outer) * smoothstep(0.92, 0.88, outer);
	vec3 c = col * shimmer * (1.0 - clamp(lead, 0.0, 0.85)) + vec3(1.0, 0.97, 1.0) * core * 1.2;
	float wisps = a_fbm(vec2(ang * 4.0, outer * 6.0 - TIME * 3.0)) * smoothstep(1.05, 0.9, outer) * smoothstep(0.7, 0.88, outer);
	float a = clamp(body + halo + wisps * 0.5, 0.0, 1.0) * intensity;
	COLOR = vec4(mix(c1.rgb, c, step(0.01, body)) , a);
}
