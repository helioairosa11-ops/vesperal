// Onda de choque: anel que se expande e distorce o que está por trás (o ar treme), com aro de luz.
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float radius : hint_range(0.0, 1.0) = 0.3;
uniform float thickness : hint_range(0.01, 0.5) = 0.12;
uniform float strength = 0.012;
uniform vec4 rim : source_color = vec4(1.0, 0.85, 0.6, 0.5);
uniform float fade = 1.0;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float ring = 1.0 - smoothstep(0.0, thickness, abs(r - radius));
	vec2 dir = r > 0.0001 ? p / r : vec2(0.0);
	vec2 off = dir * ring * strength * fade;
	vec4 bg = texture(screen_tex, SCREEN_UV - off);
	vec3 c = bg.rgb + rim.rgb * rim.a * ring * fade * (1.0 - radius * 0.6);
	COLOR = vec4(c, ring > 0.001 ? 1.0 : 0.0);
}
