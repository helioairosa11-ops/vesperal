extends SceneTree
## Lâmina do Desperto feita no Godot: cada parte é um Polygon2D (cores por vértice, sem antialias),
## dentro de uma SubViewport de 81x33 (a resolução da pixel art: 4 píxeis por unidade do mundo).
## Grava a cena editável (weapons_godot/desperto.tscn) e a imagem que o jogo usa (art/weapons/w_desperto.png).
## Correr com ecrã (precisa de desenhar): xvfb-run godot --path . --script tools/make_weapon_desperto.gd

const W := 81
const H := 33
# paleta curta, como a pixel art do jogo
const IRON_D := Color8(26, 22, 26)
const IRON := Color8(58, 52, 60)
const IRON_L := Color8(110, 102, 112)
const STEEL_D := Color8(70, 74, 88)
const STEEL := Color8(132, 138, 156)
const STEEL_L := Color8(196, 202, 214)
const EDGE := Color8(236, 238, 242)
const GOLD_D := Color8(96, 58, 22)
const GOLD := Color8(176, 116, 44)
const GOLD_L := Color8(232, 176, 92)
const LEATHER_D := Color8(44, 26, 20)
const LEATHER := Color8(92, 52, 34)
const EMBER_D := Color8(150, 40, 16)
const EMBER := Color8(255, 120, 40)
const EMBER_L := Color8(255, 214, 140)

func _initialize() -> void:
	var root := Node2D.new(); root.name = "LaminaDoDesperto"
	var vp := SubViewport.new(); vp.name = "Arte"
	vp.size = Vector2i(W, H); vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	vp.snap_2d_vertices_to_pixel = true
	root.add_child(vp)
	var art := Node2D.new(); art.name = "Lamina"
	vp.add_child(art)
	_build(art)
	# pré-visualização no editor: a imagem da SubViewport, ampliada
	var spr := Sprite2D.new(); spr.name = "Preview"; spr.centered = false; spr.scale = Vector2(6, 6)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(spr)
	get_root().add_child(root)
	for c in root.get_children():
		_own(c, root)
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.save_png("res://art/weapons/w_desperto.png")
	img.save_png("res://weapons_godot/desperto_preview.png")
	spr.texture = vp.get_texture()
	var ps := PackedScene.new(); ps.pack(root)
	ResourceSaver.save(ps, "res://weapons_godot/desperto.tscn")
	print("gravado: art/weapons/w_desperto.png e weapons_godot/desperto.tscn")
	quit()

func _own(n: Node, r: Node) -> void:
	n.owner = r
	for c in n.get_children():
		_own(c, r)

func _poly(parent: Node, nm: String, pts: Array, cols) -> Polygon2D:
	var p := Polygon2D.new(); p.name = nm; p.antialiased = false
	p.polygon = PackedVector2Array(pts)
	if cols is Color:
		p.color = cols
	else:
		p.vertex_colors = PackedColorArray(cols)
	parent.add_child(p)
	return p

func _build(a: Node2D) -> void:
	var cy := 16.0
	# ---- lâmina: aço com luz por cima, sombra por baixo, ponta comprida
	_poly(a, "LaminaContorno", [Vector2(22, cy - 4.5), Vector2(70, cy - 3.5), Vector2(80.5, cy), Vector2(70, cy + 3.5), Vector2(22, cy + 4.5)], IRON_D)
	_poly(a, "LaminaCima", [Vector2(23, cy - 3.5), Vector2(70, cy - 2.5), Vector2(79, cy), Vector2(23, cy)],
		[STEEL_L, STEEL_L, STEEL, STEEL])
	_poly(a, "LaminaBaixo", [Vector2(23, cy), Vector2(79, cy), Vector2(70, cy + 2.5), Vector2(23, cy + 3.5)],
		[STEEL_D, STEEL, STEEL_D, STEEL_D])
	_poly(a, "Fio", [Vector2(24, cy - 3.5), Vector2(70, cy - 2.5), Vector2(70, cy - 1.7), Vector2(24, cy - 2.6)], EDGE)
	# sulco (fuller) escuro a meio, com runas em brasa que esmorecem para a ponta
	_poly(a, "Sulco", [Vector2(25, cy - 1), Vector2(58, cy - 0.6), Vector2(58, cy + 0.6), Vector2(25, cy + 1)], STEEL_D.darkened(0.35))
	var runes := Node2D.new(); runes.name = "Runas"; a.add_child(runes)
	# runas pequenas e irregulares (1 píxel de altura), a esmorecer da guarda para a ponta
	var R := [[26, 1, -0.5], [28, 2, 0.5], [31, 1, -0.5], [33, 1, 0.5], [36, 2, -0.5], [40, 1, 0.5], [43, 1, -0.5], [47, 2, 0.5], [52, 1, -0.5], [56, 1, 0.5]]
	for i in R.size():
		var x: float = R[i][0]; var w: float = R[i][1]; var dy: float = R[i][2]
		var k := 1.0 - float(i) / R.size()
		var c := EMBER_L.lerp(EMBER, 1.0 - k) if k > 0.6 else EMBER.lerp(EMBER_D, 1.0 - k)
		_poly(runes, "Runa%d" % i, [Vector2(x, cy + dy - 0.5), Vector2(x + w, cy + dy - 0.5), Vector2(x + w, cy + dy + 0.5), Vector2(x, cy + dy + 0.5)], c)
	# ---- guarda em forma de chama: duas línguas de fogo em ferro e ouro, viradas para a lâmina
	# duas línguas de fogo de cada lado, a dobrar na direção da lâmina
	_poly(a, "GuardaContorno", [Vector2(17, cy - 3), Vector2(18, cy - 8), Vector2(21, cy - 12), Vector2(26, cy - 15), Vector2(23.5, cy - 10), Vector2(25.5, cy - 7),
		Vector2(24.5, cy - 4), Vector2(25.5, cy), Vector2(24.5, cy + 4), Vector2(25.5, cy + 7), Vector2(23.5, cy + 10), Vector2(26, cy + 15), Vector2(21, cy + 12), Vector2(18, cy + 8), Vector2(17, cy + 3)], IRON_D)
	_poly(a, "GuardaOuro", [Vector2(18.5, cy - 3), Vector2(19.5, cy - 7.5), Vector2(21.5, cy - 10.5), Vector2(24, cy - 13), Vector2(22.3, cy - 9.5), Vector2(24, cy - 6.5),
		Vector2(23.5, cy - 3.5), Vector2(23.5, cy + 3.5), Vector2(24, cy + 6.5), Vector2(22.3, cy + 9.5), Vector2(24, cy + 13), Vector2(21.5, cy + 10.5), Vector2(19.5, cy + 7.5), Vector2(18.5, cy + 3)],
		[GOLD, GOLD_L, GOLD_L, EMBER_L, GOLD_L, GOLD, GOLD, GOLD_D, GOLD_D, GOLD_D, EMBER, GOLD_D, GOLD_D, GOLD_D])
	_poly(a, "GuardaMiolo", [Vector2(20, cy - 2.5), Vector2(23, cy - 2.5), Vector2(23, cy + 2.5), Vector2(20, cy + 2.5)], IRON)
	_poly(a, "GuardaBrasa", [Vector2(20.5, cy - 1), Vector2(22.5, cy - 1), Vector2(22.5, cy + 1), Vector2(20.5, cy + 1)], EMBER)
	# ---- punho de couro com tiras em diagonal
	_poly(a, "PunhoContorno", [Vector2(7, cy - 2.6), Vector2(18, cy - 2.6), Vector2(18, cy + 2.6), Vector2(7, cy + 2.6)], IRON_D)
	_poly(a, "Punho", [Vector2(8, cy - 1.7), Vector2(17.5, cy - 1.7), Vector2(17.5, cy + 1.7), Vector2(8, cy + 1.7)], [LEATHER, LEATHER, LEATHER_D, LEATHER_D])
	for i in 4:
		var x0 := 8.5 + i * 2.4
		_poly(a, "Tira%d" % i, [Vector2(x0, cy + 1.7), Vector2(x0 + 1.2, cy + 1.7), Vector2(x0 + 2.4, cy - 1.7), Vector2(x0 + 1.2, cy - 1.7)], LEATHER_D.darkened(0.3))
	# ---- pomo: anel de ferro com a gema de brasa
	var pts := []; var pts2 := []; var pts3 := []
	for i in 16:
		var an := TAU * i / 16.0
		pts.append(Vector2(4.5, cy) + Vector2(cos(an), sin(an)) * 4.4)
		pts2.append(Vector2(4.5, cy) + Vector2(cos(an), sin(an)) * 3.2)
		pts3.append(Vector2(4.5, cy) + Vector2(cos(an), sin(an)) * 2.0)
	_poly(a, "PomoContorno", pts, IRON_D)
	_poly(a, "Pomo", pts2, IRON_L)
	var gcols := []
	for i in 16:
		gcols.append(EMBER_L if i in [10, 11, 12] else (EMBER if i < 8 else EMBER_D))
	_poly(a, "Gema", pts3, gcols)
