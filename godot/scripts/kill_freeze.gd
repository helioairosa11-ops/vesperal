extends CanvasLayer
## Golpe final num chefe: o mundo pára, o ecrã fica negro e só restam o chefe e a protagonista
## em silhueta carmesim, com o sangue a jorrar do corte (como nos chefes de um soulslike clássico).
## Tudo em tempo real; o jogo fica parado (hitstop) enquanto isto dura.

const DUR := 1.55
const FADE := 0.16
const BG := Color(0.07, 0.025, 0.025)
const RED := Color(0.74, 0.07, 0.17)

var world
var t := 0.0
var sils: Array = []      # {node, sh, f, L, fc, bulk}
var drops: Array = []     # gotas de sangue (coordenadas do mundo)
var splats: Array = []    # manchas no chão
var bg: Node2D
var fg: Node2D

func _init() -> void:
	layer = 6

func setup(w, b, p) -> void:
	world = w
	for a in [b, p]:
		if a == null or not is_instance_valid(a):
			continue
		var d := {"node": a, "fc": float(a.facing)}
		if a == p:
			d["sh"] = a.get("_last_sh"); d["f"] = a.get("_last_f"); d["L"] = [Vector2.ZERO, 0.0, Vector2.ONE]; d["bulk"] = 1.0
		else:
			d["sh"] = a.sh; d["f"] = a.current_frame(); d["L"] = a._life(); d["bulk"] = float(a.bulk)
		if d["sh"] == null or (d["sh"] as Dictionary).is_empty() or d["f"] == null:
			continue
		sils.append(d)
	# o sangue sai do corpo do chefe, para o lado contrário de quem deu o golpe
	var c := Vector2(b.cx, b.cy)
	var away := signf(b.cx - p.cx) if p != null else 1.0
	if away == 0.0:
		away = 1.0
	for i in 46:
		var ang := randf_range(-PI * 0.95, -PI * 0.05)
		if randf() < 0.75:
			ang = -PI / 2 + away * randf_range(0.5, 1.45)
		var sp := randf_range(80.0, 380.0)
		drops.append({"p": c + Vector2(randf_range(-b.size.x, b.size.x) * 0.25, randf_range(-b.size.y, b.size.y) * 0.3),
			"v": Vector2(cos(ang), sin(ang)) * sp, "r": randf_range(0.5, 1.6) * (1.8 if randf() < 0.12 else 1.0)})
	var fl: float = b.pos.y + b.size.y
	for i in 7:
		splats.append({"p": Vector2(b.cx + away * randf_range(-10, 60), fl), "w": randf_range(10, 34), "h": randf_range(1.5, 3.5)})
	bg = Node2D.new(); add_child(bg); bg.draw.connect(_draw_bg)
	fg = Node2D.new(); fg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; add_child(fg); fg.draw.connect(_draw_fg)
	var m := ShaderMaterial.new(); m.shader = _sil_shader()
	fg.material = m

static var _shader: Shader
static func _sil_shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = "shader_type canvas_item;\nrender_mode blend_mix;\nvarying vec4 vc;\nvoid vertex(){ vc = COLOR; }\nvoid fragment(){ float a = texture(TEXTURE, UV).a; COLOR = vec4(vc.rgb, step(0.35, a) * vc.a); }"
	return _shader

func _process(delta: float) -> void:
	var real := delta / maxf(0.01, Engine.time_scale)
	t += real
	# o jacto sai depressa e quase pára: o sangue fica suspenso no ar, como num quadro
	var k := clampf(1.0 - t / 0.35, 0.04, 1.0)
	for d in drops:
		d["v"].y += 260.0 * real * k
		d["p"] += d["v"] * real * k
	if world != null:
		world.hitstop(0.05)
	bg.queue_redraw(); fg.queue_redraw()
	if t > DUR:
		queue_free()

func _alpha() -> float:
	if t > DUR - FADE:
		return clampf((DUR - t) / FADE, 0.0, 1.0)
	return 1.0

func _xf() -> Transform2D:
	return get_viewport().get_canvas_transform()

func _draw_bg() -> void:
	var vs := get_viewport().get_visible_rect().size
	var a := _alpha()
	bg.draw_rect(Rect2(Vector2.ZERO, vs), Color(BG, a))
	# primeiro instante: clarão branco (o corte)
	if t < 0.05:
		bg.draw_rect(Rect2(Vector2.ZERO, vs), Color(1, 0.95, 0.9, (1.0 - t / 0.05) * (0.6 if Settings.get_v("flashes") else 0.15)))

func _draw_fg() -> void:
	var xf := _xf()
	var z: float = xf.get_scale().x
	var a := _alpha()
	var col := Color(RED, a)
	for s in splats:
		var p: Vector2 = xf * s["p"]
		fg.draw_rect(Rect2(p.x - s["w"] * z / 2, p.y - s["h"] * z * 0.5, s["w"] * z, s["h"] * z), col)
	for s in sils:
		var n = s["node"]
		if not is_instance_valid(n):
			continue
		var L: Array = s["L"]
		var p: Vector2 = xf * n.global_position
		fg.draw_set_transform(p + Vector2(L[0]) * z, L[1], Vector2(s["fc"] * s["bulk"] * L[2].x, s["bulk"] * L[2].y) * z)
		Data.draw_frame(fg, s["sh"], s["f"], col)
	fg.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	for d in drops:
		var p: Vector2 = xf * d["p"]
		var r: float = d["r"] * z
		var v: Vector2 = d["v"]
		# gotas esticadas na direção do jacto
		var tail := v.normalized() * minf(v.length() * 0.025, 6.0) * z
		fg.draw_line(p - tail, p, col, r * 1.4)
		fg.draw_circle(p, r, col)
