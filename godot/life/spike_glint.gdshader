// Brilho lento a correr pelo metal dos espinhos (uma faixa clara de vez em quando, sem piscar).
shader_type canvas_item;
varying vec2 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}
void fragment() {
	float band = fract((wp.x * 0.8 + wp.y * 0.5) / 260.0 - TIME * 0.09);
	float g = 1.0 - smoothstep(0.0, 0.02, abs(band - 0.5));
	float lum = dot(COLOR.rgb, vec3(0.33));
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0, 0.97, 0.9), g * 0.45 * step(0.15, lum));
}
