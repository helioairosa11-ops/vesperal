extends Control
## Menu principal: uma cena viva da catedral em pixel art (luz dos vitrais a pulsar, pó a dançar nos raios, névoa,
## velas do altar a tremer) com a protagonista ajoelhada diante da última chama. Título gótico em ouro ao alto
## e opções ao centro; a escolhida acende-se com uma faixa de luz e dois losangos.
## As medidas estão em px de um ecrã de 900 de altura e escalam com a janela.

signal start_new(slot: int, fresh: bool)
signal continue_game

const SCENE := "res://art/bg/cathedral.jpg"
# pontos da ilustração (fração da imagem): janelas, velas, onde ela se ajoelha e a chama
const WINDOWS := [[0.045, 0.13, 0.06, 0.56], [0.19, 0.26, 0.13, 0.56]]
const CANDLES := [[0.784, 0.583], [0.796, 0.607], [0.851, 0.574], [0.862, 0.6], [0.766, 0.648], [0.842, 0.66], [0.757, 0.728], [0.81, 0.565]]
const KNEEL := Vector2(0.655, 0.872)
const FLAME := Vector2(0.695, 0.872)

var t := 0.0
var glow: Texture2D
var scene: Texture2D
var fire_tex: Texture2D
var hero: Dictionary
var motes: Array = []     # pó nos raios: [u, v, velocidade, fase, raio]
var embers: Array = []    # faúlhas da chama
var fog: Array = []
var items: Array = []
var focus := 0
var f_title: Font
var f_sc: Font
var f_body: FontVariation
var panel := ""
var title_node: Control
var add_node: Node2D
var ui_node: Control
var _rects: Array = []
var _title_at := Vector2.ZERO
var _title_fs := 0.0
var _img := Rect2()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_fit()
	get_viewport().size_changed.connect(_fit)
	scene = load(SCENE)
	fire_tex = load("res://art/sprites/fx_art.png")
	hero = Data.sheet("hero2")
	f_title = load("res://art/fonts/UnifrakturMaguntia.woff2")
	f_sc = load("res://art/fonts/IMFellEnglishSC.woff2")
	f_body = FontVariation.new(); f_body.base_font = load("res://art/fonts/Alegreya-Medium.woff2")
	glow = preload("res://scripts/vfx_atk.gd").glow()
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1)); g.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g; gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1, 0.5); gt.width = 128; gt.height = 128
	glow = gt
	for i in 90:
		motes.append([randf(), randf(), randf_range(0.004, 0.014), randf() * TAU, randf_range(0.6, 1.6)])
	for i in 7:
		fog.append([randf(), randf_range(0.78, 0.95), randf_range(0.004, 0.01) * (1 if randf() < 0.5 else -1), randf_range(0.16, 0.3)])
	# camada aditiva (luz) e camada da interface por cima
	add_node = Node2D.new()
	var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add_node.material = m; add_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_node.draw.connect(_draw_light)
	add_child(add_node)
	ui_node = Control.new(); ui_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_node.draw.connect(_draw_ui)
	add_child(ui_node)
	_build_items()
	Data.lang_changed.connect(_build_items)
	_make_title_node()
	Audio.play_music("menu")
	Audio.set_ambience("sanct")

func _build_items() -> void:
	items.clear()
	if GameState.has_save():
		items.append({"label": Data.t("mm_continue"), "cb": func(): continue_game.emit()})
	items.append({"label": Data.t("mm_play"), "cb": func(): UI.open_slots(func(i: int, fresh: bool): start_new.emit(i, fresh))})
	items.append({"label": Data.t("mm_settings"), "cb": func(): UI.open_settings()})
	items.append({"label": Data.t("mm_credits"), "cb": func(): UI.open_credits()})
	if not OS.has_feature("web"):
		items.append({"label": Data.t("mm_quit"), "cb": func(): get_tree().quit()})
	focus = clampi(focus, 0, items.size() - 1)

func _fit() -> void:
	position = Vector2.ZERO
	size = get_viewport().get_visible_rect().size
	if ui_node:
		ui_node.size = size

func _process(delta: float) -> void:
	t += delta
	# faúlhas que sobem da chama
	if randf() < delta * 9.0:
		embers.append([FLAME.x + randf_range(-0.004, 0.004), FLAME.y - 0.02, randf_range(-0.006, 0.006), randf_range(0.05, 0.09), 0.0, randf_range(0.9, 1.6)])
	for e in embers:
		e[4] += delta; e[0] += e[2] * delta + sin(t * 3.0 + e[5] * 5.0) * 0.002 * delta; e[1] -= e[3] * delta
	embers = embers.filter(func(e): return e[4] < e[5])
	queue_redraw(); add_node.queue_redraw(); ui_node.queue_redraw(); title_node.queue_redraw()

# ------------------------------------------------------------------ entrada
func _gui_input(e: InputEvent) -> void:
	if UI.is_open():
		return
	if e is InputEventMouseMotion and panel == "":
		var i := _item_at(e.position)
		if i >= 0 and i != focus:
			focus = i; Audio.sfx("ui_move")
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if panel != "":
			_close_panel(); return
		var i := _item_at(e.position)
		if i >= 0:
			_activate(i)

func _unhandled_input(e: InputEvent) -> void:
	if UI.is_open():
		return
	if not e.is_pressed() or e.is_echo():
		return
	if panel != "":
		if e.is_action("ui_cancel") or e.is_action("ui_accept") or e.is_action("jump") or e.is_action("attack") or e.is_action("pause"):
			_close_panel()
			get_viewport().set_input_as_handled()
		return
	if e.is_action("ui_down") or e.is_action("down"):
		focus = (focus + 1) % items.size(); Audio.sfx("ui_move")
	elif e.is_action("ui_up") or e.is_action("up"):
		focus = (focus - 1 + items.size()) % items.size(); Audio.sfx("ui_move")
	elif e.is_action("ui_accept") or e.is_action("jump") or e.is_action("attack"):
		_activate(focus)
	else:
		return
	get_viewport().set_input_as_handled()

func _close_panel() -> void:
	if panel == "credits":
		Audio.play_music("menu")
	panel = ""; Audio.sfx("ui_back")

func _activate(i: int) -> void:
	focus = i
	Audio.sfx("ui_ok")
	items[i]["cb"].call()

func _item_at(p: Vector2) -> int:
	for i in _rects.size():
		if _rects[i].has_point(p):
			return i
	return -1

# ------------------------------------------------------------------ cena
func _P(u: float, v: float) -> Vector2:
	return _img.position + Vector2(u, v) * _img.size

func _draw() -> void:
	var W := size.x; var H := size.y
	if W < 2 or H < 2:
		return
	# a ilustração a cobrir o ecrã, com um zoom lento (respira)
	var z := 1.05 + 0.02 * sin(t * 0.08)
	var k := maxf(W / scene.get_width(), H / scene.get_height()) * z
	var w := scene.get_width() * k; var h := scene.get_height() * k
	_img = Rect2((W - w) * 0.5 + sin(t * 0.05) * 6.0, (H - h) * 0.62, w, h)
	draw_texture_rect(scene, _img, false, Color(0.78, 0.74, 0.8))
	# névoa rasteira a passar devagar
	for f in fog:
		var fx: float = fposmod(f[0] + t * f[2], 1.4) - 0.2
		var c := _P(fx, f[1])
		var r: float = f[3] * _img.size.x
		draw_set_transform(c, 0, Vector2(1.0, 0.22))
		draw_texture_rect(glow, Rect2(-r, -r, r * 2, r * 2), false, Color(0.62, 0.56, 0.66, 0.16))
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	# ela, ajoelhada diante da chama (luz quente do lado da chama)
	if not hero.is_empty():
		var hp := _P(KNEEL.x, KNEEL.y)
		var sc := H * 0.15 / 48.0
		var fr := Data.frame(hero, "rest", t * 4.0)
		draw_set_transform(hp, 0, Vector2(sc, sc))
		Data.draw_frame(self, hero, fr, Color(1.0, 0.86, 0.74))
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	# a chama (sprite animado) no chão
	var fp := _P(FLAME.x, FLAME.y)
	var fh := H * 0.075 * (1.0 + 0.04 * sin(t * 7.0))
	var fw := fh * 53.0 / 81.0
	var fi := int(t * 11.0) % 9
	draw_texture_rect_region(fire_tex, Rect2(fp.x - fw / 2.0, fp.y - fh, fw, fh), Rect2(fi * 53, 0, 53, 81))
	# escurece o alto (título) e o centro de baixo (opções), com vinheta
	_vgrad(Rect2(0, 0, W, H * 0.42), Color(0.02, 0.015, 0.03, 0.82), Color(0.02, 0.015, 0.03, 0.0))
	_vgrad(Rect2(0, H * 0.7, W, H * 0.3), Color(0.02, 0.015, 0.03, 0.0), Color(0.02, 0.015, 0.03, 0.75))
	_hgrad(Rect2(0, 0, W * 0.22, H), Color(0, 0, 0, 0.7), Color(0, 0, 0, 0))
	_hgrad(Rect2(W * 0.78, 0, W * 0.22, H), Color(0, 0, 0, 0), Color(0, 0, 0, 0.7))
	draw_set_transform(Vector2(W / 2.0, H * 0.7), 0, Vector2(1.0, 0.75))
	draw_texture_rect(glow, Rect2(-W * 0.22, -W * 0.22, W * 0.44, W * 0.44), false, Color(0.02, 0.015, 0.03, 0.55))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

## luz (aditiva): raios dos vitrais, pó a dançar dentro deles, velas e o halo da chama
func _draw_light() -> void:
	if _img.size.x < 2:
		return
	var H := size.y
	var pulse := 0.8 + 0.2 * sin(t * 0.9) + 0.06 * sin(t * 2.7)
	for wv in WINDOWS:
		for j in 3:
			var a0 := lerpf(wv[0], wv[1], j / 3.0); var a1 := lerpf(wv[0], wv[1], (j + 1) / 3.0)
			var top0 := _P(a0, wv[2] + 0.18); var top1 := _P(a1, wv[2] + 0.18)
			var sh := 0.33 + j * 0.03
			var bot1 := _P(a1 + sh, 0.88); var bot0 := _P(a0 + sh - 0.03, 0.88)
			var cA := Color(0.55, 0.42, 0.62, 0.11 * pulse * (0.8 + 0.4 * sin(t * 0.6 + j)))
			var cB := Color(0.75, 0.55, 0.45, 0.0)
			# meio do raio mais forte: entra suave da janela e apaga-se no chão
			var mid0 := top0.lerp(bot0, 0.3); var mid1 := top1.lerp(bot1, 0.3)
			var c0 := Color(cA, 0.0)
			add_node.draw_polygon(PackedVector2Array([top0, top1, mid1, mid0]), PackedColorArray([c0, c0, cA, cA]))
			add_node.draw_polygon(PackedVector2Array([mid0, mid1, bot1, bot0]), PackedColorArray([cA, cA, cB, cB]))
	# pó a flutuar na luz
	for m in motes:
		var u: float = m[0] + sin(t * 0.3 + m[3]) * 0.01 + t * m[2] * 0.3
		var v: float = fposmod(m[1] + t * m[2], 0.7) + 0.2
		u = 0.05 + fposmod(u + (v - 0.2) * 0.45, 0.5)
		var al := (0.35 + 0.35 * sin(t * 2.0 + m[3])) * clampf((0.9 - v) * 4.0, 0.0, 1.0)
		var q := _P(u, v); var r: float = m[4] * H / 900.0
		add_node.draw_rect(Rect2(q, Vector2(r, r) * 1.5), Color(1.0, 0.9, 0.75, al * 0.7))
	# velas do altar
	for i in CANDLES.size():
		var c: Array = CANDLES[i]
		var fl := 0.75 + 0.15 * sin(t * 9.0 + i * 1.7) + 0.1 * sin(t * 23.0 + i)
		var p := _P(c[0], c[1])
		_glow_at(add_node, p, H * 0.035 * fl, Color(1.0, 0.7, 0.35), 0.4 * fl)
		_glow_at(add_node, p, H * 0.008, Color(1.0, 0.95, 0.8), 0.9)
	# a chama: halo grande a respirar + faúlhas
	var fp := _P(FLAME.x, FLAME.y - 0.03)
	var fk := 0.85 + 0.1 * sin(t * 6.0) + 0.05 * sin(t * 17.0)
	_glow_at(add_node, fp, H * 0.22 * fk, Color(1.0, 0.5, 0.2), 0.32)
	_glow_at(add_node, fp, H * 0.07 * fk, Color(1.0, 0.75, 0.4), 0.5)
	for e in embers:
		var a: float = 1.0 - e[4] / e[5]
		var q2 := _P(e[0], e[1]); var r2 := maxf(1.0, H / 450.0)
		add_node.draw_rect(Rect2(q2, Vector2(r2, r2)), Color(1.0, 0.72, 0.35, a))

# ------------------------------------------------------------------ interface
func _draw_ui() -> void:
	var W := size.x; var H := size.y
	if W < 2 or H < 2 or panel != "":
		return
	var u := H / 900.0
	var cx := W / 2.0
	var cv := ui_node
	# título gótico grande, com sombra funda e um brilho quente por trás
	var tfs := 150.0 * u
	var title := "Vesperal"
	var tw := f_title.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, int(tfs)).x
	var ty := H * 0.24
	_title_at = Vector2(cx - tw / 2.0, ty); _title_fs = tfs
	_glow_at(cv, Vector2(cx, ty - tfs * 0.3), tw * 0.55, Color(1.0, 0.55, 0.25), 0.18)
	for o in [Vector2(0, 5), Vector2(3, 4), Vector2(-3, 4)]:
		cv.draw_string(f_title, _title_at + o * u, title, HORIZONTAL_ALIGNMENT_LEFT, -1, int(tfs), Color(0, 0, 0, 0.8))
	# ornamento e subtítulo, colados ao título
	var oy := ty + 26 * u
	var half := tw * 0.36
	_hgrad_on(cv, Rect2(cx - 14 * u - half, oy, half, maxf(1.0, 1.5 * u)), Color(0.85, 0.66, 0.4, 0.0), Color(0.85, 0.66, 0.4, 0.85))
	_hgrad_on(cv, Rect2(cx + 14 * u, oy, half, maxf(1.0, 1.5 * u)), Color(0.85, 0.66, 0.4, 0.85), Color(0.85, 0.66, 0.4, 0.0))
	_diamond(cv, Vector2(cx, oy + 0.5 * u), 6.0 * u, Color("#e0b878"))
	var sub := Data.t("subtitle")
	var sfs := 26.0 * u
	var sw := _spaced_w(f_sc, sub, sfs, 0.12)
	_spaced(cv, f_sc, sub, Vector2(cx - sw / 2.0, oy + 38 * u), sfs, Color(0.9, 0.82, 0.68), 0.12)
	# opções
	_rects.clear()
	var y := H * 0.6
	var bfs := 30.0 * u
	var step := 48.0 * u
	for i in items.size():
		var lab: String = items[i]["label"]
		var foc := i == focus
		var lw := _spaced_w(f_sc, lab, bfs, 0.06)
		_rects.append(Rect2(cx - 200 * u, y - step * 0.6, 400 * u, step))
		if foc:
			var k := 0.85 + 0.15 * sin(t * 3.0)
			var bw := lw + 160 * u; var bh := 38.0 * u
			var r := Rect2(cx - bw / 2.0, y - bh * 0.72, bw, bh)
			_hgrad_on(cv, Rect2(r.position, Vector2(bw / 2.0, bh)), Color(0.45, 0.26, 0.1, 0.0), Color(0.45, 0.26, 0.1, 0.45 * k))
			_hgrad_on(cv, Rect2(r.position + Vector2(bw / 2.0, 0), Vector2(bw / 2.0, bh)), Color(0.45, 0.26, 0.1, 0.45 * k), Color(0.45, 0.26, 0.1, 0.0))
			for yy in [r.position.y, r.end.y]:
				_hgrad_on(cv, Rect2(r.position.x, yy, bw / 2.0, maxf(1.0, u)), Color(0.92, 0.72, 0.42, 0.0), Color(0.92, 0.72, 0.42, 0.8))
				_hgrad_on(cv, Rect2(cx, yy, bw / 2.0, maxf(1.0, u)), Color(0.92, 0.72, 0.42, 0.8), Color(0.92, 0.72, 0.42, 0.0))
			var dy := y - bfs * 0.3
			_diamond(cv, Vector2(cx - lw / 2.0 - 26 * u, dy), 5.0 * u, Color("#ffcf86"))
			_diamond(cv, Vector2(cx + lw / 2.0 + 26 * u, dy), 5.0 * u, Color("#ffcf86"))
		var col := Color("#fff1d6") if foc else Color(0.78, 0.71, 0.62, 0.85)
		_spaced(cv, f_sc, lab, Vector2(cx - lw / 2.0, y), bfs, col, 0.06)
		y += step
	# assinatura e dica, discretas no fundo
	var cred := "Lourence Manuel"
	var cfs := 16.0 * u
	var crw := _spaced_w(f_sc, cred, cfs, 0.2)
	_spaced(cv, f_sc, cred, Vector2(cx - crw / 2.0, H - 40 * u), cfs, Color(0.84, 0.7, 0.47, 0.6), 0.2)
	var hint := Data.t("mm_hint")
	var hw := f_body.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, int(12 * u)).x
	cv.draw_string(f_body, Vector2(cx - hw / 2.0, H - 20 * u), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, int(12 * u), Color(0.78, 0.75, 0.69, 0.45))

# ------------------------------------------------------------------ título em degradê de ouro
func _make_title_node() -> void:
	title_node = Control.new()
	title_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform float top;
uniform float height;
varying float vy;
void vertex() { vy = VERTEX.y; }
void fragment() {
	float k = clamp((vy - top) / height, 0.0, 1.0);
	vec3 c0 = vec3(1.0, 0.95, 0.82);
	vec3 c1 = vec3(0.93, 0.76, 0.48);
	vec3 c2 = vec3(0.62, 0.38, 0.18);
	vec3 c = k < 0.5 ? mix(c0, c1, k / 0.5) : mix(c1, c2, (k - 0.5) / 0.5);
	COLOR = vec4(c, texture(TEXTURE, UV).a * COLOR.a);
}"""
	var m := ShaderMaterial.new(); m.shader = sh
	title_node.material = m
	title_node.draw.connect(_draw_title)
	add_child(title_node)

func _draw_title() -> void:
	if panel != "" or _title_fs <= 0:
		return
	var m: ShaderMaterial = title_node.material
	m.set_shader_parameter("top", _title_at.y - _title_fs * 0.78)
	m.set_shader_parameter("height", _title_fs * 0.95)
	title_node.draw_string(f_title, _title_at, "Vesperal", HORIZONTAL_ALIGNMENT_LEFT, -1, int(_title_fs), Color.WHITE)

# ------------------------------------------------------------------ ajudas
func _glow_at(ci: CanvasItem, c: Vector2, r: float, col: Color, a: float) -> void:
	ci.draw_texture_rect(glow, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(col, a))

func _diamond(ci: CanvasItem, p: Vector2, d: float, col: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -d), p + Vector2(d, 0), p + Vector2(0, d), p + Vector2(-d, 0)]), col)

func _hgrad(r: Rect2, a: Color, b: Color) -> void:
	_hgrad_on(self, r, a, b)

func _hgrad_on(ci: CanvasItem, r: Rect2, a: Color, b: Color) -> void:
	ci.draw_polygon(PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]), PackedColorArray([a, b, b, a]))

func _vgrad(r: Rect2, a: Color, b: Color) -> void:
	draw_polygon(PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]), PackedColorArray([a, a, b, b]))

func _spaced_w(f: Font, s: String, fs: float, ls: float) -> float:
	var w := 0.0
	for ch in s:
		w += f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs)).x + fs * ls
	return w - fs * ls

func _spaced(ci: CanvasItem, f: Font, s: String, at: Vector2, fs: float, col: Color, ls: float) -> void:
	var x := at.x
	for ch in s:
		ci.draw_string(f, Vector2(x, at.y + maxf(1.0, fs / 16.0)), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs), Color(0, 0, 0, col.a * 0.85))
		ci.draw_string(f, Vector2(x, at.y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs), col)
		x += f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs)).x + fs * ls
