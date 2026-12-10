extends CanvasLayer
## Abertura de um jogo novo: ecrã negro com brasas a subir e o texto da lenda, linha a linha.
## No fim nasce uma pequena chama no centro (o Lume no peito dela) e o ecrã abre-se para a fossa de cinza.

const LINES := ["intro_1", "intro_2", "intro_3", "intro_4", "intro_5"]
const T_IN := 1.1
const T_HOLD := 2.6
const T_OUT := 0.9
const T_LAST := 2.2      # a última linha ("Acorda.") fica menos tempo e acaba na chama
const FADE_END := 1.4

var done: Callable
var t := 0.0
var _c: Node2D
var _font: Font
var _font_b: Font
var embers: Array = []
var _end_t := -1.0
var _fired := false

func _init() -> void:
	layer = 30

func _ready() -> void:
	_c = Node2D.new(); add_child(_c); _c.draw.connect(_draw_all)
	var f := FontVariation.new(); f.base_font = load("res://art/fonts/Cinzel-Regular.woff2"); f.spacing_glyph = 2
	_font = f
	var fb := FontVariation.new(); fb.base_font = load("res://art/fonts/Cinzel-Bold.woff2"); fb.spacing_glyph = 4
	_font_b = fb
	for i in 70:
		embers.append(_new_ember(true))

func _new_ember(anywhere := false) -> Dictionary:
	var vs := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(1280, 720)
	return {"x": randf() * vs.x, "y": randf() * vs.y if anywhere else vs.y + randf_range(4, 40),
		"vy": randf_range(18, 60), "sw": randf_range(0.6, 2.2), "ph": randf() * TAU, "s": randf_range(1.0, 3.2),
		"life": randf_range(0.6, 1.0), "c": [Color("#ff9a3a"), Color("#ff6a1a"), Color("#ffd27a"), Color("#e2451a")].pick_random()}

func _line_dur(i: int) -> float:
	return (T_LAST if i == LINES.size() - 1 else T_IN + T_HOLD + T_OUT)

func _total() -> float:
	var s := 0.0
	for i in LINES.size():
		s += _line_dur(i)
	return s

func _unhandled_input(e: InputEvent) -> void:
	# qualquer botão salta a abertura
	if (e is InputEventKey or e is InputEventJoypadButton or e is InputEventMouseButton or e is InputEventScreenTouch) and e.is_pressed() and t > 0.6 and _end_t < 0.0:
		_end_t = 0.0
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	t += delta
	var vs := get_viewport().get_visible_rect().size
	for e in embers:
		e["y"] -= e["vy"] * delta
		e["x"] += sin(t * e["sw"] + e["ph"]) * 12.0 * delta
		if e["y"] < -10:
			var n := _new_ember(); e.merge(n, true)
	if _end_t < 0.0 and t >= _total():
		_end_t = 0.0
	if _end_t >= 0.0:
		_end_t += delta
		if _end_t >= FADE_END:
			_finish()
	_c.queue_redraw()

func _finish() -> void:
	if _fired:
		return
	_fired = true
	if done.is_valid():
		done.call()
	queue_free()

func _draw_all() -> void:
	var vs := get_viewport().get_visible_rect().size
	var u := vs.y / 360.0
	var fade := 1.0 if _end_t < 0.0 else clampf(1.0 - _end_t / FADE_END, 0.0, 1.0)
	_c.draw_rect(Rect2(Vector2.ZERO, vs), Color(0.015, 0.01, 0.01, fade))
	# brasas a subir, quadradinhos de 1–3 px de jogo com um halo fraco
	for e in embers:
		var a: float = clampf((vs.y - e["y"]) / (vs.y * 0.9), 0.0, 1.0)
		a = sin(a * PI) * e["life"] * fade
		var p := Vector2(e["x"], e["y"]).round()
		var s: float = roundf(e["s"] * u * 0.6)
		_c.draw_rect(Rect2(p - Vector2(s * 1.5, s * 1.5), Vector2(s * 3, s * 3)), Color(e["c"], 0.12 * a))
		_c.draw_rect(Rect2(p - Vector2(s, s) / 2.0, Vector2(s, s)), Color(e["c"], a))
	# o texto: uma linha de cada vez
	var acc := 0.0
	for i in LINES.size():
		var d := _line_dur(i)
		if t >= acc and t < acc + d:
			var lt := t - acc
			var last := i == LINES.size() - 1
			var k := 1.0
			if lt < T_IN:
				k = lt / T_IN
			elif not last and lt > T_IN + T_HOLD:
				k = clampf(1.0 - (lt - T_IN - T_HOLD) / T_OUT, 0.0, 1.0)
			k *= fade
			var txt := Data.t(LINES[i])
			var fnt: Font = _font_b if last else _font
			var fs := int((26.0 if last else 16.0) * u)
			_draw_wrapped(txt, fnt, fs, vs, u, k, last)
			if last:
				_flame(Vector2(vs.x / 2.0, vs.y * 0.62), u, clampf(lt / T_LAST, 0.0, 1.0) * fade)
		acc += d
	# dica para saltar
	if _end_t < 0.0 and t > 1.0:
		var hint := Data.t("intro_skip")
		var hs := int(7 * u)
		var hw := _font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, hs).x
		_c.draw_string(_font, Vector2(vs.x - hw - 12 * u, vs.y - 10 * u), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, hs, Color(0.75, 0.6, 0.45, 0.35 * fade))

func _draw_wrapped(txt: String, fnt: Font, fs: int, vs: Vector2, u: float, k: float, last: bool) -> void:
	var maxw := vs.x * 0.7
	var words := txt.split(" ")
	var lines: Array = []
	var cur := ""
	for w in words:
		var tryl := (cur + " " + w).strip_edges()
		if fnt.get_string_size(tryl, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > maxw and cur != "":
			lines.append(cur); cur = w
		else:
			cur = tryl
	lines.append(cur)
	var lh := fs * 1.5
	var y0 := vs.y * (0.45 if not last else 0.44) - (lines.size() - 1) * lh / 2.0
	for j in lines.size():
		var lw := fnt.get_string_size(lines[j], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var p := Vector2(vs.x / 2.0 - lw / 2.0, y0 + j * lh)
		_c.draw_string(fnt, p + Vector2(0, 2 * u), lines[j], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.7 * k))
		_c.draw_string(fnt, p, lines[j], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.93, 0.78, 0.55, k) if not last else Color(1.0, 0.62, 0.28, k))

## a pequena chama do Lume a nascer no escuro
func _flame(c: Vector2, u: float, k: float) -> void:
	if k <= 0.0:
		return
	var FD = preload("res://scripts/flame_draw.gd")
	var sc := u * 3.0
	_c.draw_set_transform(c, 0.0, Vector2(sc, sc))
	for i in 6:
		_c.draw_circle(Vector2(0, -4), (18.0 - i * 2.5) * k, Color(1.0, 0.5, 0.15, 0.04 * k))
	FD.tongue(_c, 0.0, 0.0, 9.0 * k, 22.0 * k, t, 1.3, k)
	FD.tongue(_c, -2.0, 0.0, 5.0 * k, 14.0 * k, t, 4.1, k * 0.9)
	_c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
