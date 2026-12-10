extends CanvasLayer
## Depois de cair um chefe: o ecrã escurece e aparece o letreiro dourado
## com a chama-ornamento ("Requiescat in cinere" — descansa na cinza). Chama `done` no fim.

const T_IN := 1.0
const T_HOLD := 2.2
const T_OUT := 1.0
const GOLD := Color(0.86, 0.63, 0.27)
const GOLD_HI := Color(1.0, 0.86, 0.55)

var t := 0.0
var done: Callable
var _fired := false
var _c: Node2D
var _f_big: Font
var _f_small: Font

func _init() -> void:
	layer = 7

func _ready() -> void:
	_c = Node2D.new(); add_child(_c); _c.draw.connect(_draw_card)
	var fb := FontVariation.new(); fb.base_font = load("res://art/fonts/Cinzel-Bold.woff2"); fb.spacing_glyph = 3
	_f_big = fb
	var fs := FontVariation.new(); fs.base_font = load("res://art/fonts/Cinzel-Regular.woff2"); fs.spacing_glyph = 6
	_f_small = fs

func _process(delta: float) -> void:
	t += delta / maxf(0.01, Engine.time_scale)
	_c.queue_redraw()
	if t > T_IN + T_HOLD + T_OUT:
		_finish()

func _finish() -> void:
	if _fired:
		return
	_fired = true
	if done.is_valid():
		done.call()
	queue_free()

func _k() -> float:
	if t < T_IN:
		var k := t / T_IN
		return k * k * (3.0 - 2.0 * k)
	if t < T_IN + T_HOLD:
		return 1.0
	return clampf(1.0 - (t - T_IN - T_HOLD) / T_OUT, 0.0, 1.0)

func _draw_card() -> void:
	var vs := get_viewport().get_visible_rect().size
	var k := _k()
	var u := vs.y / 360.0
	# o mundo escurece por trás, mais no centro (onde está o letreiro)
	_c.draw_rect(Rect2(Vector2.ZERO, vs), Color(0.02, 0.01, 0.01, 0.42 * k))
	var cy := vs.y * 0.43
	var cx := vs.x * 0.5
	for i in 6:
		var r := (60.0 + i * 26.0) * u
		_c.draw_circle(Vector2(cx, cy + 30 * u), r, Color(0.0, 0.0, 0.0, 0.05 * k))
	# chama-ornamento: sobe um pouco enquanto aparece
	var rise := (1.0 - minf(1.0, t / T_IN)) * 10.0 * u
	_flame(Vector2(cx, cy - 8 * u + rise), 44.0 * u, k)
	# texto
	var a := Color(GOLD, k)
	var small := "REQUIESCAT"
	var big := "IN CINERE"
	var ss := int(13 * u); var bs := int(34 * u)
	var sw := _f_small.get_string_size(small, HORIZONTAL_ALIGNMENT_LEFT, -1, ss).x
	var bw := _f_big.get_string_size(big, HORIZONTAL_ALIGNMENT_LEFT, -1, bs).x
	var y1 := cy + 34 * u
	var y2 := y1 + 36 * u
	# sombra suave por baixo das letras
	for o in [Vector2(0, 2) * u, Vector2(1, 1) * u]:
		_c.draw_string(_f_small, Vector2(cx - sw / 2, y1) + o, small, HORIZONTAL_ALIGNMENT_LEFT, -1, ss, Color(0, 0, 0, 0.6 * k))
		_c.draw_string(_f_big, Vector2(cx - bw / 2, y2) + o, big, HORIZONTAL_ALIGNMENT_LEFT, -1, bs, Color(0, 0, 0, 0.6 * k))
	_c.draw_string(_f_small, Vector2(cx - sw / 2, y1), small, HORIZONTAL_ALIGNMENT_LEFT, -1, ss, a)
	_c.draw_string(_f_big, Vector2(cx - bw / 2, y2), big, HORIZONTAL_ALIGNMENT_LEFT, -1, bs, a)
	# brilho que corre pelas letras grandes
	var sweep := fmod(t * 0.55, 1.6) - 0.3
	if k > 0.5:
		var sx := cx - bw / 2 + bw * sweep
		_c.draw_rect(Rect2(sx - 3 * u, y2 - bs * 0.8, 6 * u, bs * 0.95), Color(GOLD_HI, 0.08 * k))
	# filete com losangos de cada lado do texto pequeno
	var lw := (bw - sw) / 2 - 14 * u
	if lw > 8:
		for sgn: float in [-1.0, 1.0]:
			var x0 := cx + sgn * (sw / 2 + 8 * u)
			var x1 := x0 + sgn * lw
			var yy := y1 - ss * 0.35
			_c.draw_line(Vector2(x0, yy), Vector2(x1, yy), Color(GOLD, 0.8 * k), maxf(1.0, u * 0.8), true)
			_diamond(Vector2(x1, yy), 3.0 * u, Color(GOLD, k))

func _diamond(p: Vector2, r: float, c: Color) -> void:
	_c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)]), c)

## a chama de Vesperal: contorno duplo dourado, com uma lágrima de luz dentro
func _flame(base: Vector2, h: float, k: float) -> void:
	var outer := _flame_pts(base, h, 0.55)
	var inner := _flame_pts(base + Vector2(0, -h * 0.05), h * 0.62, 0.5)
	var sway := sin(t * 3.0) * 0.04
	for i in outer.size():
		var q := 1.0 - (base.y - outer[i].y) / h
		outer[i].x += sway * h * (1.0 - q)
	_c.draw_colored_polygon(inner, Color(GOLD_HI, 0.22 * k))
	_c.draw_polyline(outer, Color(GOLD, k), maxf(1.5, h * 0.07), true)
	_c.draw_polyline(inner, Color(GOLD, 0.85 * k), maxf(1.0, h * 0.045), true)
	# base: barra com losango e duas volutas
	var u := h / 26.0
	_c.draw_line(base + Vector2(-h * 0.6, 3 * u), base + Vector2(h * 0.6, 3 * u), Color(GOLD, k), maxf(1.0, u * 1.2), true)
	_diamond(base + Vector2(0, 3 * u), 3.2 * u, Color(GOLD, k))
	for sgn: float in [-1.0, 1.0]:
		var c0 := base + Vector2(sgn * h * 0.6, 3 * u)
		var arc := PackedVector2Array()
		for j in 9:
			var aa := PI * 0.5 + sgn * (PI * 0.5 + j / 8.0 * PI * 1.2)
			arc.append(c0 + Vector2(cos(aa), sin(aa)) * 3.5 * u + Vector2(sgn * 3.5 * u, 0))
		_c.draw_polyline(arc, Color(GOLD, k), maxf(1.0, u * 1.0), true)

func _flame_pts(base: Vector2, h: float, wr: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n := 28
	for i in n + 1:
		var s := float(i) / n          # 0..1 a dar a volta
		var ang := s * TAU
		# lágrima invertida: larga em baixo, ponta fina e curva no topo
		var y := -(1.0 - cos(ang)) * 0.5
		var w := sin(ang) * wr * pow(maxf(0.0, 1.0 + y), 0.9) * (0.35 + 0.65 * sqrt(maxf(0.0, -y * 1.6)))
		var curl := 0.12 * pow(-y, 3.0)
		pts.append(base + Vector2((w + curl) * h, y * h))
	return pts
