extends RefCounted
## Dá vida à arte parada: um shader que faz as chamas pintadas tremer e subir (desloca os píxeis de fogo) e as luzes
## fortes (velas, olhos, cristais, vitrais) pulsar. Serve para chefes, inimigos, salas e pinturas de fundo.

const CODE := """
shader_type canvas_item;
uniform bool flames = true;
uniform bool glows = true;
uniform bool stepped = true;     // tremor em degraus (pixel art) ou contínuo (pinturas)
uniform float amp = 1.0;         // tamanho do tremor em texels
uniform float cold = 0.0;        // 0..1: o tempo parado (Seraphine) — tira a cor quente, fica prata-azulado com luzes douradas
varying vec4 vcol;
void vertex() { vcol = COLOR; }
bool isf(vec4 c) {
	float mx = max(c.r, max(c.g, c.b)); float mn = min(c.r, min(c.g, c.b));
	float sat = (mx - mn) / max(mx, 0.001);
	return c.a > 0.5 && sat > 0.3 && c.r > 0.6 && c.b < c.g && (c.r - c.b) > 0.2;
}
bool isg(vec4 c) {
	float mx = max(c.r, max(c.g, c.b)); float mn = min(c.r, min(c.g, c.b));
	float sat = (mx - mn) / max(mx, 0.001);
	return c.a > 0.5 && mx > 0.8 && sat > 0.28;
}
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 tp = TEXTURE_PIXEL_SIZE;
	vec2 px = tp * amp;
	float row = floor(UV.y / tp.y / (3.0 * amp));
	float col = floor(UV.x / tp.x / (4.0 * amp));
	float tq = stepped ? floor(TIME * 11.0) : TIME * 7.0;
	vec4 o = c;
	if (flames) {
		float ox = floor(sin(tq * 1.7 + row * 1.31 + col * 0.37) * 2.6 + 0.5);
		float oy = 1.0 + mod(floor(tq) + row + col, 3.0) * 1.5;
		vec4 c2 = texture(TEXTURE, UV + vec2(ox, oy) * px);
		if (isf(c2) && (isf(c) || c.a < 0.1)) {
			float fl = 1.0 + 0.18 * sin(tq * 2.3 + row * 0.9);
			o = vec4(c2.rgb * vec3(fl, fl * 0.94, fl * 0.84), c2.a);
			float m1 = max(o.r, max(o.g, o.b)); if (m1 > 1.0) { o.rgb /= m1; }
		} else if (isf(c) && c2.a < 0.1) {
			o = vec4(0.0);
		}
	}
	if (glows && isg(o)) {
		// cada zona pulsa no seu ritmo (velas, olhos, cristais não piscam todos juntos)
		float zx = floor(UV.x / tp.x / 20.0); float zy = floor(UV.y / tp.y / 20.0);
		float p = 0.9 + 0.16 * sin(TIME * 2.6 + zx * 1.7 + zy * 2.3) + 0.06 * sin(TIME * 9.0 + zx * 3.1);
		o.rgb = o.rgb * p;
		float m2 = max(o.r, max(o.g, o.b)); if (m2 > 1.0) { o.rgb /= m2; }
	}
	if (cold > 0.0) {
		float lum = dot(o.rgb, vec3(0.3, 0.59, 0.11));
		vec3 frozen = vec3(lum * 0.72, lum * 0.82, lum * 1.18);
		vec3 gild = vec3(1.0, 0.88, 0.6) * lum * 1.25;
		o.rgb = mix(o.rgb, mix(frozen, gild, smoothstep(0.45, 0.8, lum)), cold);
	}
	COLOR = o * vcol;
}
"""

static var _shader: Shader
static var _cache := {}

## material partilhado: flames (chamas a tremer), glows (luzes a pulsar), stepped (degraus de pixel art), amp (texels)
static func mat(flames := true, glows := true, stepped := true, amp := 1.0) -> ShaderMaterial:
	var key := "%s_%s_%s_%s" % [flames, glows, stepped, amp]
	if _cache.has(key):
		return _cache[key]
	if _shader == null:
		_shader = Shader.new(); _shader.code = CODE
	var m := ShaderMaterial.new(); m.shader = _shader
	m.set_shader_parameter("flames", flames); m.set_shader_parameter("glows", glows)
	m.set_shader_parameter("stepped", stepped); m.set_shader_parameter("amp", amp)
	_cache[key] = m
	return m
