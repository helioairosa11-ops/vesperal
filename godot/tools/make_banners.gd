extends SceneTree
## Estandartes feitos no Godot (pixel art): cada estandarte é uma SubViewport com Polygon2D
## (pano em malha com cores por vértice = pregas, debrum dourado, chama bordada, varão de ferro).
## Depois de desenhado, a imagem é reduzida à paleta curta do jogo e leva contorno de 1 píxel.
## Substitui as regiões banner / banner_w em art/sprites/props.png e grava props_godot/banners.tscn.
## Correr com ecrã: xvfb-run godot --path . --script tools/make_banners.gd

const OUT := Color8(18, 10, 14)
const IRON_D := Color8(30, 26, 32)
const IRON := Color8(62, 58, 68)
const IRON_L := Color8(118, 112, 124)
const RED_DD := Color8(52, 12, 16)
const RED_D := Color8(92, 20, 24)
const RED := Color8(140, 32, 32)
const RED_L := Color8(184, 52, 42)
const RED_LL := Color8(214, 86, 62)
const GOLD_D := Color8(104, 64, 26)
const GOLD := Color8(176, 120, 52)
const GOLD_L := Color8(226, 178, 98)
const PAL := [IRON_D, IRON, IRON_L, RED_DD, RED_D, RED, RED_L, RED_LL, GOLD_D, GOLD, GOLD_L]

# região na folha (x, y, w, h) — as mesmas que data/props.json usa
const REG := {
	"a": Rect2i(135, 818, 67, 166),
	"b": Rect2i(204, 818, 84, 134),
	"w": Rect2i(290, 818, 98, 82),
}

func _initialize() -> void:
	var root := Node2D.new(); root.name = "Estandartes"
	get_root().add_child(root)
	var vps := {}
	var px := 0
	for k in ["a", "b", "w"]:
		var r: Rect2i = REG[k]
		var vp := SubViewport.new(); vp.name = "Estandarte_" + k
		vp.size = r.size; vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
		vp.snap_2d_vertices_to_pixel = true
		root.add_child(vp)
		var art := Node2D.new(); art.name = "Arte"; vp.add_child(art)
		call("_build_" + k, art)
		var spr := Sprite2D.new(); spr.name = "Preview_" + k; spr.centered = false
		spr.position = Vector2(px, 0); spr.scale = Vector2(3, 3)
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		root.add_child(spr)
		px += r.size.x * 3 + 12
		vps[k] = [vp, spr]
	for c in root.get_children():
		_own(c, root)
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var sheet := Image.load_from_file(ProjectSettings.globalize_path("res://art/sprites/props.png"))
	sheet.convert(Image.FORMAT_RGBA8)
	var prev := Image.create(px, 170 * 3, false, Image.FORMAT_RGBA8)
	prev.fill(Color8(54, 52, 62))
	var ox := 0
	for k in ["a", "b", "w"]:
		var img: Image = vps[k][0].get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		_holes(k, img)
		_pixelize(img)
		var r: Rect2i = REG[k]
		sheet.blit_rect(img, Rect2i(Vector2i.ZERO, r.size), r.position)
		vps[k][1].texture = vps[k][0].get_texture()
		var big := img.duplicate(); big.resize(r.size.x * 3, r.size.y * 3, Image.INTERPOLATE_NEAREST)
		prev.blend_rect(big, Rect2i(Vector2i.ZERO, big.get_size()), Vector2i(ox, 0))
		ox += r.size.x * 3 + 12
	sheet.save_png(ProjectSettings.globalize_path("res://art/sprites/props.png"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://props_godot"))
	prev.save_png(ProjectSettings.globalize_path("res://props_godot/banners_preview.png"))
	var ps := PackedScene.new(); ps.pack(root)
	ResourceSaver.save(ps, "res://props_godot/banners.tscn")
	print("gravado: art/sprites/props.png (estandartes) e props_godot/banners.tscn")
	quit()

func _own(n: Node, r: Node) -> void:
	n.owner = r
	for c in n.get_children():
		_own(c, r)

# ---------- peças ----------

func _poly(p: Node, pts: PackedVector2Array, cols, nm := "") -> Polygon2D:
	var pg := Polygon2D.new(); pg.antialiased = false
	if nm != "": pg.name = nm
	pg.polygon = pts
	if cols is Color:
		pg.color = cols
	else:
		pg.vertex_colors = PackedColorArray(cols)
	p.add_child(pg)
	return pg

## pano em malha: colunas de 1 px, filas de 3 px; a orla de baixo é bottom(x); cor = pregas + debrum
func _cloth(p: Node, x0: float, x1: float, y0: float, bottom: Callable, trim: float, folds: float, phase: float, nm := "Pano") -> void:
	var pg := Polygon2D.new(); pg.name = nm; pg.antialiased = false
	var pts := PackedVector2Array(); var cols := PackedColorArray(); var polys := []
	var nx := int(x1 - x0)
	var ny := 0
	var rows := []
	for i in nx + 1:
		var x := x0 + i
		var yb: float = bottom.call(x)
		var col := []
		var yy := y0
		var n := int(ceil((yb - y0) / 3.0))
		for j in n + 1:
			var y := minf(y0 + j * 3.0, yb)
			col.append(y)
		rows.append(col)
		ny = maxi(ny, col.size())
	# vértices (i, j) com j limitado pela coluna mais curta das duas vizinhas
	var idx := {}
	for i in nx + 1:
		var x := x0 + i
		var yb: float = bottom.call(x)
		for j in rows[i].size():
			var y: float = rows[i][j]
			idx[Vector2i(i, j)] = pts.size()
			pts.append(Vector2(x, y))
			cols.append(_cloth_col(x - x0, x1 - x0, y - y0, yb - y0, trim, folds, phase))
	for i in nx:
		var m := mini(rows[i].size(), rows[i + 1].size())
		for j in m - 1:
			polys.append(PackedInt32Array([idx[Vector2i(i, j)], idx[Vector2i(i + 1, j)], idx[Vector2i(i + 1, j + 1)], idx[Vector2i(i, j + 1)]]))
		# a coluna mais longa fecha em triângulo até à ponta
		if rows[i].size() > m:
			for j in range(m - 1, rows[i].size() - 1):
				polys.append(PackedInt32Array([idx[Vector2i(i, j)], idx[Vector2i(i + 1, m - 1)], idx[Vector2i(i, j + 1)]]))
		elif rows[i + 1].size() > m:
			for j in range(m - 1, rows[i + 1].size() - 1):
				polys.append(PackedInt32Array([idx[Vector2i(i, m - 1)], idx[Vector2i(i + 1, j)], idx[Vector2i(i + 1, j + 1)]]))
	pg.polygon = pts; pg.vertex_colors = cols; pg.polygons = polys
	p.add_child(pg)

func _cloth_col(x: float, w: float, y: float, h: float, trim: float, folds: float, phase: float) -> Color:
	var u := x / w
	var fold := cos((u * folds + phase) * TAU + y * 0.012)   # pregas verticais
	var top := clampf(y / 10.0, 0.0, 1.0)                     # sombra debaixo do varão
	var low := clampf((y - h * 0.55) / (h * 0.45), 0.0, 1.0)  # o fundo gasto escurece
	var edge := minf(x, w - x)
	if edge < trim:
		var g := 0.55 + 0.45 * (0.5 + 0.5 * fold)
		if edge < 1.0: g *= 0.6
		return GOLD_D.lerp(GOLD_L, clampf(g * top - low * 0.35, 0.0, 1.0))
	var v := 0.5 + 0.5 * fold
	v = v * 0.86 * (0.45 + 0.55 * top) - low * 0.45
	if v > 0.5:
		return RED.lerp(RED_LL, (v - 0.5) * 2.0)
	return RED_DD.lerp(RED, clampf(v * 2.0, 0.0, 1.0))

## varão de ferro com pontas em lança
func _rod(p: Node, x0: float, x1: float, y: float, th: float) -> void:
	var n := Node2D.new(); n.name = "Varao"; p.add_child(n)
	_poly(n, PackedVector2Array([Vector2(x0, y - th / 2), Vector2(x1, y - th / 2), Vector2(x1, y + th / 2), Vector2(x0, y + th / 2)]),
		[IRON_L, IRON_L, IRON_D, IRON_D], "Barra")
	for s in [-1, 1]:
		var tx: float = x0 if s < 0 else x1
		_poly(n, PackedVector2Array([Vector2(tx, y - th), Vector2(tx + s * 3, y - th), Vector2(tx + s * 7, y), Vector2(tx + s * 3, y + th), Vector2(tx, y + th)]),
			[IRON_L, IRON_L, IRON, IRON_D, IRON_D], "Ponta")

## presilhas de pano dobradas sobre o varão
func _loops(p: Node, xs: Array, y: float, w: float) -> void:
	for x in xs:
		_poly(p, PackedVector2Array([Vector2(x - w / 2, y - 3), Vector2(x + w / 2, y - 3), Vector2(x + w / 2, y + 4), Vector2(x - w / 2, y + 4)]),
			[RED_L, RED_L, RED_D, RED_D], "Presilha")

## chama bordada a fio de ouro (três línguas)
func _flame(p: Node, c: Vector2, s: float) -> void:
	var n := Node2D.new(); n.name = "Chama"; p.add_child(n)
	var outer := PackedVector2Array([
		Vector2(0, 10), Vector2(-7, 6), Vector2(-8, -1), Vector2(-5, -7), Vector2(-4, -2), Vector2(-2, -6),
		Vector2(-1, -13), Vector2(2, -7), Vector2(4, -10), Vector2(5, -4), Vector2(7, -6), Vector2(8, 1), Vector2(6, 7)])
	var inner := PackedVector2Array([Vector2(0, 7), Vector2(-4, 4), Vector2(-4, -1), Vector2(-2, 1), Vector2(0, -5), Vector2(2, 0), Vector2(4, -1), Vector2(4, 4)])
	var o2 := PackedVector2Array(); for v in outer: o2.append(c + v * s)
	var i2 := PackedVector2Array(); for v in inner: i2.append(c + v * s)
	var oc := []; for v in outer: oc.append(GOLD_L if v.y < -3 else GOLD)
	_poly(n, o2, oc, "Bordado")
	_poly(n, i2, RED_D, "Miolo")

# ---------- os três estandartes ----------

func _jag(pts: Array) -> Callable:
	# orla rasgada: interpolação linear entre pontos (x, y)
	return func(x: float) -> float:
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]; var b: Vector2 = pts[i + 1]
			if x <= b.x:
				return lerpf(a.y, b.y, clampf((x - a.x) / maxf(b.x - a.x, 0.001), 0.0, 1.0))
		return pts[-1].y

func _build_a(art: Node) -> void:
	# estandarte comprido, de rabo rasgado (66x166, preso ao centro em cima)
	_cloth(art, 9, 58, 4, _jag([Vector2(9, 150), Vector2(14, 158), Vector2(18, 146), Vector2(23, 162), Vector2(28, 150),
		Vector2(33, 164), Vector2(37, 149), Vector2(42, 157), Vector2(46, 144), Vector2(51, 155), Vector2(55, 141), Vector2(58, 147)]), 3.5, 2.5, 0.1)
	_flame(art, Vector2(33.5, 58), 1.55)
	# faixa dourada atravessada por baixo da chama
	_poly(art, PackedVector2Array([Vector2(13, 84), Vector2(54, 84), Vector2(54, 87), Vector2(13, 87)]), [GOLD_L, GOLD_L, GOLD_D, GOLD_D], "Faixa")
	_rod(art, 8, 59, 3, 3)
	_loops(art, [16, 27, 40, 51], 4, 5)

func _build_b(art: Node) -> void:
	# estandarte de parede, com suporte à esquerda (84x134)
	var br := Node2D.new(); br.name = "Suporte"; art.add_child(br)
	_poly(br, PackedVector2Array([Vector2(1, 0), Vector2(8, 0), Vector2(8, 22), Vector2(1, 22)]), [IRON_L, IRON, IRON_D, IRON_D], "Chapa")
	_poly(br, PackedVector2Array([Vector2(3, 3), Vector2(5, 3), Vector2(5, 5), Vector2(3, 5)]), IRON_L, "Rebite")
	_poly(br, PackedVector2Array([Vector2(3, 17), Vector2(5, 17), Vector2(5, 19), Vector2(3, 19)]), IRON_L, "Rebite2")
	_cloth(art, 17, 68, 10, _jag([Vector2(17, 112), Vector2(22, 124), Vector2(27, 110), Vector2(32, 130), Vector2(38, 116),
		Vector2(43, 128), Vector2(49, 112), Vector2(54, 122), Vector2(59, 108), Vector2(64, 118), Vector2(68, 104)]), 3.5, 2.0, 0.3)
	_flame(art, Vector2(42.5, 62), 1.6)
	_rod(art, 8, 76, 10, 3)
	_loops(art, [24, 36, 49, 61], 10, 5)

func _build_w(art: Node) -> void:
	# tapeçaria quadrada (98x82, presa pelo centro)
	_cloth(art, 13, 85, 5, _jag([Vector2(13, 74), Vector2(22, 77), Vector2(31, 74), Vector2(40, 78), Vector2(49, 75),
		Vector2(58, 78), Vector2(67, 74), Vector2(76, 77), Vector2(85, 73)]), 4.0, 3.0, 0.0, "Tapecaria")
	# moldura interior bordada
	var fr := Node2D.new(); fr.name = "Moldura"; art.add_child(fr)
	for r in [Rect2(19, 12, 60, 2), Rect2(19, 64, 60, 2), Rect2(19, 12, 2, 54), Rect2(77, 12, 2, 54)]:
		_poly(fr, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), [GOLD_L, GOLD, GOLD_D, GOLD], "Fio")
	_flame(art, Vector2(49, 40), 1.4)
	_rod(art, 8, 90, 4, 3)
	_loops(art, [22, 40, 58, 76], 5, 6)

# ---------- pós-processo: rasgões, paleta e contorno ----------

func _holes(k: String, img: Image) -> void:
	var hs := {"a": [Vector2(20, 132), Vector2(44, 120), Vector2(30, 142)], "b": [Vector2(26, 100), Vector2(57, 94), Vector2(46, 108)], "w": []}
	for h in hs[k]:
		for dy in range(-4, 5):
			for dx in range(-2, 3):
				if dx * dx * 2.2 + dy * dy <= 8.5 + float((dx * 7 + dy * 13) % 5) - 2.0:
					var q := Vector2i(int(h.x) + dx, int(h.y) + dy)
					if Rect2i(Vector2i.ZERO, img.get_size()).has_point(q):
						img.set_pixelv(q, Color(0, 0, 0, 0))

func _pixelize(img: Image) -> void:
	var w := img.get_width(); var h := img.get_height()
	for y in h:
		for x in w:
			var c := img.get_pixel(x, y)
			if c.a < 0.5:
				img.set_pixel(x, y, Color(0, 0, 0, 0)); continue
			var best: Color = PAL[0]; var bd := 1e9
			for p in PAL:
				var d: float = (c.r - p.r) ** 2 * 0.9 + (c.g - p.g) ** 2 * 1.2 + (c.b - p.b) ** 2 * 0.7
				if d < bd: bd = d; best = p
			img.set_pixel(x, y, best)
	# contorno escuro de 1 píxel (como o resto da pixel art do jogo)
	var src := img.duplicate()
	for y in h:
		for x in w:
			if src.get_pixel(x, y).a > 0.5:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h and src.get_pixelv(q).a > 0.5:
					img.set_pixel(x, y, OUT); break
