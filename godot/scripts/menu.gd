extends Control
## Menu principal minimalista: escuridão, névoa a passar devagar e, ao centro, a Última Chama em pixel art
## (animada, por cima do título) que ilumina tudo, larga faúlhas e muda de cor depois de acabares o jogo
## (vermelha em "A Nova Chama", azul em "O Cálice de Cinza", branca-dourada em "Aurora").
## Título, subtítulo e opções formam um só bloco ao centro.
## Título gótico em ouro ao alto e opções ao centro; a escolhida acende-se com uma faixa de luz e dois losangos.
## As medidas estão em px de um ecrã de 900 de altura e escalam com a janela.

signal start_new(slot: int, fresh: bool)
signal continue_game


var t := 0.0
var glow: Texture2D
var fire_tex: Texture2D
var hero: Dictionary
var motes: Array = []     # pó nos raios: [u, v, velocidade, fase, raio]
var embers: Array = []    # faúlhas da chama
# partículas da chama (px do ecrã relativos ao pé da chama): língua de fogo, faúlhas e fumo
var fparts: Array = []    # {p, v, life, max, size, kind}
const FIRE_PAL := [["#fffbe0", "#ffd65a", "#ff9a2a", "#e8501a", "#8a1e10"], ["#fff0ea", "#ffa08a", "#ff5034", "#c8161c", "#5a0810"],
	["#f2fbff", "#a8e6ff", "#4aa8ff", "#1e5ae0", "#0e1e78"], ["#ffffff", "#fff4c8", "#ffd890", "#f0aa5a", "#8a5428"]]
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
var flame_tex: Texture2D
var _fsc := 2.0
var flame_row := 0
var flame_at := Vector2.ZERO      # pé da chama no ecrã
var flame_col := Color(1.0, 0.6, 0.28)
const TSP := 0.1         # espaço entre as letras do título (fração do tamanho)
const FLAME_ROWS := {"amber": 0, "red": 1, "blue": 2, "dawn": 3}
const FLAME_LIGHT := [Color(1.0, 0.6, 0.28), Color(1.0, 0.3, 0.22), Color(0.35, 0.65, 1.0), Color(1.0, 0.88, 0.62)]

## cor da chama guardada quando se acaba o jogo (fica para sempre, em todos os jogos guardados)
static func set_flame(kind: String) -> void:
	var cf := ConfigFile.new(); cf.load("user://meta.cfg")
	cf.set_value("menu", "flame", kind); cf.save("user://meta.cfg")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_fit()
	get_viewport().size_changed.connect(_fit)
	fire_tex = load("res://art/sprites/fx_art.png")
	flame_tex = load("res://art/ui/flame.png")
	var cf := ConfigFile.new()
	if cf.load("user://meta.cfg") == OK:
		flame_row = int(FLAME_ROWS.get(String(cf.get_value("menu", "flame", "amber")), 0))
	flame_col = FLAME_LIGHT[flame_row]
	hero = Data.sheet("hero2")
	f_title = load("res://art/fonts/CinzelDecorative-Regular.woff2")
	f_sc = load("res://art/fonts/IMFellEnglishSC.woff2")
	f_body = FontVariation.new(); f_body.base_font = load("res://art/fonts/Alegreya-Medium.woff2")
	glow = preload("res://scripts/vfx_atk.gd").glow()
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1)); g.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g; gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1, 0.5); gt.width = 128; gt.height = 128
	glow = gt
	for i in 160:
		# [x, y, velocidade, fase, profundidade 0..2]
		motes.append([randf(), randf(), randf_range(0.006, 0.022), randf() * TAU, [0, 1, 1, 2, 2, 2][randi() % 6]])
	for i in 14:
		fog.append([randf(), randf_range(0.45, 0.98), randf_range(0.004, 0.012) * (1 if randf() < 0.5 else -1), randf_range(0.14, 0.32)])
	# camada aditiva (luz) e camada da interface por cima
	add_node = Node2D.new()
	var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add_node.material = m; add_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_node.draw.connect(_draw_light)
	add_node.z_index = 1      # luz por cima: as partículas de fogo passam à frente da chama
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
	# faúlhas da fogueira (fração do ecrã)
	if randf() < delta * 10.0 and size.y > 1:
		var fy := (flame_at.y - size.y * 0.1) / size.y
		embers.append([0.5 + randf_range(-0.01, 0.01), fy, randf_range(-0.012, 0.012), randf_range(0.03, 0.08), 0.0, randf_range(1.5, 3.2)])
	for e in embers:
		e[4] += delta; e[0] += e[2] * delta + sin(t * 1.7 + e[5] * 5.0) * 0.006 * delta; e[1] -= e[3] * delta
	embers = embers.filter(func(e): return e[4] < e[5])
	queue_redraw(); add_node.queue_redraw(); ui_node.queue_redraw(); title_node.queue_redraw()

## partículas da chama: fogo que sobe e encolhe à volta do sprite (dá corpo), faúlhas rápidas que dançam e fumo
func _fire_particles(dt: float) -> void:
	if flame_at == Vector2.ZERO:
		return
	var s := maxf(1.0, roundf(size.y / 320.0))
	var spawn := func(kind: String, n: float):
		var k := n * dt
		while k > 0:
			if randf() < k:
				var q := {"kind": kind, "life": 0.0}
				match kind:
					"fire":
						var sx := randf_range(-1, 1)
						q["p"] = Vector2(sx * 15 * s, randf_range(-10, 0) * s); q["v"] = Vector2(-sx * randf_range(4, 14) * s, -randf_range(40, 80) * s)
						q["max"] = randf_range(0.5, 1.0); q["size"] = randf_range(3.0, 6.0) * s
					"spark":
						q["p"] = Vector2(randf_range(-6, 6) * s, -randf_range(20, 40) * s); q["v"] = Vector2(randf_range(-18, 18) * s, -randf_range(45, 95) * s)
						q["max"] = randf_range(0.9, 2.2); q["size"] = (1.0 if randf() < 0.7 else 2.0) * s * 0.5; q["ph"] = randf() * TAU
					"smoke":
						q["p"] = Vector2(randf_range(-4, 4) * s, -randf_range(48, 58) * s); q["v"] = Vector2(randf_range(-4, 4) * s, -randf_range(10, 20) * s)
						q["max"] = randf_range(2.0, 3.4); q["size"] = randf_range(6, 10) * s
				fparts.append(q)
			k -= 1.0
	spawn.call("spark", 0.0)
	for q in fparts:
		q["life"] += dt
		if q["kind"] == "spark":
			q["v"].x += sin(t * 6.0 + q["ph"]) * 60.0 * s * dt; q["v"] *= exp(-0.6 * dt)
		elif q["kind"] == "smoke":
			q["v"].x += sin(t * 0.8 + q["p"].y * 0.05) * 6.0 * s * dt
		q["p"] += q["v"] * dt
	fparts = fparts.filter(func(q): return q["life"] < q["max"])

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
func _draw() -> void:
	var W := size.x; var H := size.y
	if W < 2 or H < 2:
		return
	_img = Rect2(Vector2.ZERO, size)
	var fk := 0.9 + 0.07 * sin(t * 5.3) + 0.03 * sin(t * 13.7)
	draw_rect(Rect2(0, 0, W, H), Color("#050407"))
	# a luz da chama a cair sobre a escuridão (tingida da cor da chama)
	var lc := Vector2(W / 2.0, flame_at.y - H * 0.05)
	draw_set_transform(lc, 0, Vector2(1.0, 0.85))
	draw_texture_rect(glow, Rect2(-H * 0.9, -H * 0.9, H * 1.8, H * 1.8), false, Color(flame_col.darkened(0.55), 0.35 * fk))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	_vgrad(Rect2(0, H * 0.6, W, H * 0.4), Color(0, 0, 0, 0), Color(0.02, 0.015, 0.02, 0.6))
	# névoa a passar devagar, mais clara perto da luz
	for f in fog:
		var fx: float = fposmod(f[0] + t * f[2], 1.4) - 0.2
		var c := Vector2(fx * W, f[1] * H)
		var r: float = f[3] * W
		var near := clampf(1.0 - c.distance_to(lc) / (H * 0.9), 0.0, 1.0)
		draw_set_transform(c, 0, Vector2(1.0, 0.3))
		var fc := Color(0.4, 0.38, 0.42).lerp(flame_col, 0.35 * near)
		draw_texture_rect(glow, Rect2(-r, -r, r * 2, r * 2), false, Color(fc, 0.05 + 0.07 * near))
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	_hgrad(Rect2(0, 0, W * 0.25, H), Color(0, 0, 0, 0.65), Color(0, 0, 0, 0))
	_hgrad(Rect2(W * 0.75, 0, W * 0.25, H), Color(0, 0, 0, 0), Color(0, 0, 0, 0.65))
	# fumo que sobe da ponta da chama e se desfaz
	for q in fparts:
		if q["kind"] != "smoke":
			continue
		var k: float = q["life"] / q["max"]
		var r: float = q["size"] * (1.0 + k * 2.5)
		var al := sin(k * PI) * 0.16
		draw_texture_rect(glow, Rect2(flame_at + q["p"] - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(0.32, 0.28, 0.3, al))

## luz (aditiva): halo da chama a respirar, faúlhas e cinza
func _draw_light() -> void:
	var W := size.x; var H := size.y
	if W < 2 or flame_at == Vector2.ZERO:
		return
	var fk := 0.9 + 0.07 * sin(t * 5.3) + 0.03 * sin(t * 13.7)
	var c := flame_at - Vector2(0, 34 * _fsc)
	_glow_at(add_node, c, H * 0.42 * fk, flame_col, 0.16)
	_glow_at(add_node, c, H * 0.15 * fk, flame_col.lightened(0.2), 0.28)
	_glow_at(add_node, c + Vector2(0, H * 0.03), H * 0.05 * fk, Color(1, 0.95, 0.85), 0.35)
	var px := maxf(1.0, roundf(H / 450.0))
	if _title_fs > 0:
		var tc := Vector2(W / 2.0, _title_at.y - _title_fs * 0.75)
		add_node.draw_set_transform(tc, 0, Vector2(2.6, 0.55))
		add_node.draw_texture_rect(glow, Rect2(-_title_fs, -_title_fs, _title_fs * 2, _title_fs * 2), false, Color(flame_col, 0.16 * fk))
		add_node.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	# corpo de fogo à volta da chama: quadrados que sobem, encolhem e passam do claro ao escuro
	var pal: Array = FIRE_PAL[flame_row]
	for q in fparts:
		var k: float = q["life"] / q["max"]
		if q["kind"] == "fire":
			var sz: float = maxf(px, roundf(q["size"] * (1.0 - k) / px) * px)
			var ci := mini(4, int(k * 5.0))
			var pp: Vector2 = (flame_at + q["p"]).floor()
			add_node.draw_rect(Rect2(pp - Vector2(sz, sz) / 2.0, Vector2(sz, sz)), Color(Color(pal[ci]), 0.55 * (1.0 - k * 0.6)))
		elif q["kind"] == "spark":
			var tw := 0.6 + 0.4 * sin(t * 25.0 + q["ph"] * 5.0)
			var pp2: Vector2 = (flame_at + q["p"]).floor()
			var sz2: float = maxf(px, q["size"] * 2.0)
			var c2 := Color(pal[0 if k < 0.3 else (1 if k < 0.6 else 2)])
			add_node.draw_rect(Rect2(pp2, Vector2(sz2, sz2)), Color(c2, (1.0 - k) * tw))
			_glow_at(add_node, pp2, sz2 * 4.0, c2, 0.25 * (1.0 - k) * tw)
	for e in embers:
		var a2: float = 1.0 - e[4] / e[5]
		add_node.draw_rect(Rect2(Vector2(e[0] * W, e[1] * H).floor(), Vector2(px, px)), Color(flame_col.lightened(0.3), a2))
	# partículas do fundo em três profundidades: luzes grandes e desfocadas (perto), cinza a flutuar e pontinhos ao longe
	for m in motes:
		var dp: int = m[4]
		var spd: float = m[2] * (1.6 if dp == 0 else (1.0 if dp == 1 else 0.55))
		var mx: float = fposmod(m[0] + sin(t * 0.25 + m[3]) * 0.02 + t * spd * 0.25, 1.0)
		var my: float = fposmod(m[1] - t * spd, 1.0)
		var tw := 0.55 + 0.45 * sin(t * (1.2 + dp * 0.7) + m[3] * 3.0)
		var fade := clampf(my * 6.0, 0.0, 1.0) * clampf((1.0 - my) * 6.0, 0.0, 1.0)
		var p := Vector2(mx * W, my * H)
		var near := clampf(1.0 - p.distance_to(flame_at) / (H * 0.8), 0.0, 1.0)
		var col := Color(0.85, 0.8, 0.75).lerp(flame_col.lightened(0.25), 0.4 + 0.5 * near)
		match dp:
			0:
				_glow_at(add_node, p, H * 0.012, col, 0.22 * tw * fade)
				_glow_at(add_node, p, H * 0.004, col, 0.35 * tw * fade)
			1:
				add_node.draw_rect(Rect2(p.floor(), Vector2(px, px) * 1.5), Color(col, 0.55 * tw * fade))
				_glow_at(add_node, p, px * 4.0, col, 0.15 * tw * fade)
			_:
				add_node.draw_rect(Rect2(p.floor(), Vector2(px, px)), Color(col, 0.35 * tw * fade))

# ------------------------------------------------------------------ interface
func _draw_ui() -> void:
	var W := size.x; var H := size.y
	if W < 2 or H < 2 or panel != "":
		return
	var u := H / 900.0
	var cx := W / 2.0
	var cv := ui_node
	# bloco ao centro: a chama, título, subtítulo e opções juntos
	var fsc := maxf(1.0, roundf(H / 450.0))           # escala inteira (píxeis certinhos)
	_fsc = fsc
	var flh := 80.0 * fsc                              # da ponta da chama à borda do cálice
	var chh := 12.0 * fsc                              # espaço por baixo da chama
	var block := flh + chh + 62 * u + 74 * u + 56 * u + items.size() * 46 * u
	var y0 := (H - block) / 2.0
	flame_at = Vector2(roundf(cx), roundf(y0 + flh))   # = borda do cálice
	var fi := int(t * 16.0) % 24
	cv.draw_texture_rect_region(flame_tex, Rect2(flame_at.x - 40 * fsc, flame_at.y - 92 * fsc + 3 * fsc, 80 * fsc, 100 * fsc), Rect2(fi * 80, flame_row * 100, 80, 100))
	# título em Cinzel Decorative, aceso de cima pela chama (topo quente, base na sombra) e com sombra funda
	var tfs := 100.0 * u
	var title := "VESPERAL"
	var tw := _spaced_w(f_title, title, tfs, TSP)
	var ty := flame_at.y + chh + 62 * u
	_title_at = Vector2(cx - tw / 2.0, ty); _title_fs = tfs
	_glow_at(cv, Vector2(cx, ty - tfs * 0.32), tw * 0.5, Color(1.0, 0.62, 0.32), 0.07)
	var x0 := _title_at.x
	for ch in title:
		cv.draw_string(f_title, Vector2(x0, ty + 3 * u), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, int(tfs), Color(0, 0, 0, 0.75))
		x0 += f_title.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, int(tfs)).x + tfs * TSP
	# ornamento e subtítulo, colados ao título
	var oy := ty + 30 * u
	var half := tw * 0.36
	_hgrad_on(cv, Rect2(cx - 14 * u - half, oy, half, maxf(1.0, 1.5 * u)), Color(0.85, 0.66, 0.4, 0.0), Color(0.85, 0.66, 0.4, 0.85))
	_hgrad_on(cv, Rect2(cx + 14 * u, oy, half, maxf(1.0, 1.5 * u)), Color(0.85, 0.66, 0.4, 0.85), Color(0.85, 0.66, 0.4, 0.0))
	_diamond(cv, Vector2(cx, oy + 0.5 * u), 4.0 * u, Color("#d8c8a8"))
	var sub := Data.t("subtitle")
	var sfs := 26.0 * u
	var sw := _spaced_w(f_sc, sub, sfs, 0.12)
	_spaced(cv, f_sc, sub, Vector2(cx - sw / 2.0, oy + 38 * u), sfs, Color(0.9, 0.82, 0.68), 0.12)
	# opções
	_rects.clear()
	var y := oy + 38 * u + 56 * u
	var bfs := 30.0 * u
	var step := 46.0 * u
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
	# versão do jogo, discreta no canto inferior direito
	var ver := "Ver. " + String(ProjectSettings.get_setting("application/config/version", "1.0.0"))
	var vfs := int(13 * u)
	var vw := f_body.get_string_size(ver, HORIZONTAL_ALIGNMENT_LEFT, -1, vfs).x
	cv.draw_string(f_body, Vector2(W - vw - 22 * u, H - 20 * u), ver, HORIZONTAL_ALIGNMENT_LEFT, -1, vfs, Color(0.78, 0.74, 0.66, 0.55))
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
uniform vec3 lightc = vec3(1.0, 0.6, 0.28);
uniform float pulse = 1.0;
varying vec2 vp;
void vertex() { vp = VERTEX; }
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float s = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { s += vn(p) * a; p *= 2.03; a *= 0.5; } return s; }
void fragment() {
	float al = texture(TEXTURE, UV).a;
	float k = clamp((vp.y - top) / height, 0.0, 1.0);
	// ouro gasto como o de Elden Ring: manchas largas, grão fino, riscos e picadas; aceso de cima pela chama
	float patches = fbm(vp * 0.035);
	float grain = fbm(vp * 0.32 + 7.0);
	float pits = vn(vp * 0.55 + 3.0);
	float scr = pow(abs(sin(vp.x * 0.21 + vp.y * 0.07 + patches * 9.0)), 60.0);
	vec3 gold_d = vec3(0.36, 0.23, 0.1);
	vec3 gold_l = vec3(0.98, 0.8, 0.48);
	vec3 c = mix(gold_d, gold_l, smoothstep(0.25, 0.75, patches));
	c *= 0.72 + 0.4 * grain;
	c = mix(c, c * 0.55, smoothstep(0.45, 0.2, patches) * 0.6);
	c += scr * vec3(0.25, 0.2, 0.12);
	// luz de cima (a chama) e brilho nas arestas de cima das letras
	float lit = pow(1.0 - k, 1.4);
	vec3 hot = mix(vec3(1.0, 0.86, 0.6), lightc, 0.3) * pulse;
	c = mix(c * 0.45, c * hot * 1.35, lit);
	float above = texture(TEXTURE, UV - vec2(0.0, TEXTURE_PIXEL_SIZE.y * 2.0)).a;
	c += clamp(al - above, 0.0, 1.0) * vec3(0.45, 0.36, 0.22) * (0.5 + lit);
	c = min(c, vec3(1.0));
	// picadas: pequenos buracos onde o metal se gastou
	al *= smoothstep(0.08, 0.16, pits) ;
	COLOR = vec4(c, al * COLOR.a);
}"""

	var m := ShaderMaterial.new(); m.shader = sh
	title_node.material = m
	title_node.draw.connect(_draw_title)
	add_child(title_node)

func _draw_title() -> void:
	if panel != "" or _title_fs <= 0:
		return
	var m: ShaderMaterial = title_node.material
	m.set_shader_parameter("top", _title_at.y - _title_fs * 0.7)
	m.set_shader_parameter("height", _title_fs * 0.74)
	m.set_shader_parameter("lightc", Vector3(flame_col.r, flame_col.g, flame_col.b))
	m.set_shader_parameter("pulse", 0.94 + 0.06 * sin(t * 5.3) + 0.03 * sin(t * 13.7))
	var x := _title_at.x
	for ch in "VESPERAL":
		title_node.draw_string(f_title, Vector2(x, _title_at.y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, int(_title_fs), Color.WHITE)
		x += f_title.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, int(_title_fs)).x + _title_fs * TSP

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
