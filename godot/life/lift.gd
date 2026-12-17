extends Node2D
## Plataforma móvel (elevador de forja): carril de ferro preso ao teto, carrinho com roldanas que giram,
## duas correntes e uma grade de ferro rebitada. Mexe-se com a plataforma de world.room.movers,
## inclina um pouco ao travar e larga faúlhas das roldanas quando vai depressa.

const T := 20
var m: Dictionary
var rail_y := 0.0
var w := 60.0
var plat: Node2D
var trolley: Node2D
var wheels: Array = []
var chains: Array = []
var sparks: Array = []
var _last := Vector2.ZERO
var _vel := Vector2.ZERO
var _tilt := 0.0
var _roll := 0.0
var hot := false

const IRON_D := Color8(26, 22, 26)
const IRON := Color8(60, 54, 60)
const IRON_L := Color8(112, 104, 110)
const RUST := Color8(110, 58, 34)
const GLOW := Color8(255, 150, 70)

static var _chain_tex: Texture2D
static var _dot_tex: Texture2D

func setup(mover: Dictionary, room, is_hot: bool) -> void:
	m = mover; hot = is_hot
	w = m["r"].size.x
	var a: Vector2 = m["a"]; var b: Vector2 = m["b"]
	# carril: no teto por cima da plataforma (no máximo 110 px acima do ponto mais alto)
	var top := minf(a.y, b.y)
	var tx := int((minf(a.x, b.x) + w / 2.0) / T)
	var ty := int(top / T) - 1
	var lim := top - 110.0
	rail_y = lim
	while ty > 0 and ty * T > lim:
		if room.is_solid_tile(tx, ty):
			rail_y = (ty + 1) * T + 2.0; break
		ty -= 1
	_build_rail(minf(a.x, b.x) - 10.0, maxf(a.x, b.x) + w + 10.0)
	trolley = Node2D.new(); trolley.name = "Carrinho"; add_child(trolley)
	for sx in [6.0, w - 6.0]:
		var ch := Sprite2D.new(); ch.texture = _chain(); ch.centered = false
		ch.region_enabled = true; ch.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		ch.position = Vector2(sx - 1.5, 0)
		add_child(ch); chains.append(ch)
		var wh := _wheel(); wh.position = Vector2(sx, 0); trolley.add_child(wh); wheels.append(wh)
		var sp := _sparker(); sp.position = Vector2(sx, -2); trolley.add_child(sp); sparks.append(sp)
	_poly(trolley, [Vector2(2, -4), Vector2(w - 2, -4), Vector2(w - 2, -1), Vector2(2, -1)], [IRON_L, IRON_L, IRON_D, IRON_D])
	plat = Node2D.new(); plat.name = "Grade"; add_child(plat)
	_build_plat()
	_last = m["r"].position
	_place()

func _poly(p: Node, pts: Array, cols) -> Polygon2D:
	var pg := Polygon2D.new(); pg.antialiased = false
	pg.polygon = PackedVector2Array(pts)
	if cols is Color: pg.color = cols
	else: pg.vertex_colors = PackedColorArray(cols)
	p.add_child(pg)
	return pg

func _build_rail(x0: float, x1: float) -> void:
	var rail := Node2D.new(); rail.name = "Carril"; add_child(rail)
	_poly(rail, [Vector2(x0, rail_y - 3), Vector2(x1, rail_y - 3), Vector2(x1, rail_y + 2), Vector2(x0, rail_y + 2)], [IRON_L, IRON_L, IRON_D, IRON_D])
	_poly(rail, [Vector2(x0, rail_y - 3), Vector2(x1, rail_y - 3), Vector2(x1, rail_y - 2), Vector2(x0, rail_y - 2)], Color8(150, 140, 140))
	var x := x0 + 4.0
	while x < x1:
		# suportes ao teto e rebites
		_poly(rail, [Vector2(x - 1, rail_y - 12), Vector2(x + 1, rail_y - 12), Vector2(x + 1, rail_y - 3), Vector2(x - 1, rail_y - 3)], [IRON, IRON, IRON_D, IRON_D])
		_poly(rail, [Vector2(x, rail_y), Vector2(x + 1, rail_y), Vector2(x + 1, rail_y + 1), Vector2(x, rail_y + 1)], IRON_L)
		x += 26.0
	for ex in [x0, x1]:
		_poly(rail, [Vector2(ex - 2, rail_y - 5), Vector2(ex + 2, rail_y - 5), Vector2(ex + 2, rail_y + 4), Vector2(ex - 2, rail_y + 4)], [IRON_L, IRON, IRON_D, IRON_D])

func _wheel() -> Node2D:
	var n := Node2D.new()
	var pts := []
	for i in 8:
		var an := i * TAU / 8.0
		pts.append(Vector2(cos(an), sin(an)) * 3.5)
	_poly(n, pts, [IRON_L, IRON_L, IRON, IRON_D, IRON_D, IRON_D, IRON, IRON_L])
	_poly(n, [Vector2(-3, -0.5), Vector2(3, -0.5), Vector2(3, 0.5), Vector2(-3, 0.5)], IRON_D)
	_poly(n, [Vector2(-0.5, -3), Vector2(0.5, -3), Vector2(0.5, 3), Vector2(-0.5, 3)], IRON_D)
	_poly(n, [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)], Color8(170, 160, 150))
	return n

func _sparker() -> GPUParticles2D:
	var pt := GPUParticles2D.new(); pt.amount = 6; pt.lifetime = 0.5; pt.emitting = false
	pt.texture = _dot(); pt.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0); pm.spread = 50.0
	pm.initial_velocity_min = 30.0; pm.initial_velocity_max = 70.0
	pm.gravity = Vector3(0, 220, 0)
	var g := Gradient.new(); g.colors = PackedColorArray([Color(1, 0.9, 0.55, 1), Color(1, 0.4, 0.1, 0)])
	var gt := GradientTexture1D.new(); gt.gradient = g; pm.color_ramp = gt
	pt.process_material = pm
	var add := CanvasItemMaterial.new(); add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; pt.material = add
	return pt

func _build_plat() -> void:
	# grade de ferro com aro, ripas escuras, rebites e dois ganchos onde prendem as correntes
	_poly(plat, [Vector2(0, 0), Vector2(w, 0), Vector2(w, 7), Vector2(0, 7)], [IRON_L, IRON_L, IRON_D, IRON_D])
	_poly(plat, [Vector2(0, 0), Vector2(w, 0), Vector2(w, 1), Vector2(0, 1)], Color8(160, 150, 146))
	var x := 4.0
	while x < w - 4.0:
		_poly(plat, [Vector2(x, 2), Vector2(x + 3, 2), Vector2(x + 3, 5), Vector2(x, 5)], Color8(14, 10, 12))
		if hot:
			_poly(plat, [Vector2(x, 4), Vector2(x + 3, 4), Vector2(x + 3, 5), Vector2(x, 5)], Color(1.0, 0.45, 0.12, 0.55))
		x += 5.0
	for rx in [1.5, w - 2.5]:
		_poly(plat, [Vector2(rx, 2), Vector2(rx + 1, 2), Vector2(rx + 1, 3), Vector2(rx, 3)], Color8(190, 180, 170))
		_poly(plat, [Vector2(rx, 5), Vector2(rx + 1, 5), Vector2(rx + 1, 6), Vector2(rx, 6)], Color8(190, 180, 170))
	for sx in [6.0, w - 6.0]:
		_poly(plat, [Vector2(sx - 2, -3), Vector2(sx + 2, -3), Vector2(sx + 1, 0), Vector2(sx - 1, 0)], [IRON_L, IRON_L, IRON, IRON])
	# ferrugem nas pontas e sombra por baixo
	_poly(plat, [Vector2(0, 5), Vector2(6, 5), Vector2(4, 7), Vector2(0, 7)], RUST)
	_poly(plat, [Vector2(2, 7), Vector2(w - 2, 7), Vector2(w - 4, 10), Vector2(4, 10)], Color(0, 0, 0, 0.3))
	if hot:
		var L := PointLight2D.new(); L.texture = _dot(); L.texture_scale = 22.0; L.energy = 0.35
		L.color = GLOW; L.position = Vector2(w / 2.0, 12); plat.add_child(L)

func _physics_process(delta: float) -> void:
	_place(delta)

func _place(delta := 0.0) -> void:
	var r: Rect2 = m["r"]
	var p := r.position
	if delta > 0.0:
		var v := (p - _last) / delta
		var acc := (v - _vel) / delta
		_vel = v
		# inclina para trás ao arrancar/travar (só visual: o chão continua direito)
		_tilt = lerpf(_tilt, clampf(-acc.x * 0.00025, -0.06, 0.06), 0.15)
		_roll += (p.x - _last.x) / 3.5
		for i in sparks.size():
			sparks[i].emitting = absf(v.x) > 42.0 or absf(v.y) > 42.0
	_last = p
	plat.position = p.round(); plat.rotation = _tilt
	trolley.position = Vector2(roundf(p.x), rail_y)
	for wh in wheels: wh.rotation = _roll
	for i in chains.size():
		var ch: Sprite2D = chains[i]
		var top := rail_y + 2.0
		var hgt := maxf(1.0, p.y - 3.0 - top)
		ch.position = Vector2(roundf(p.x) + (6.0 if i == 0 else w - 6.0) - 1.5, top)
		# a corrente "corre" pelas roldanas quando a plataforma sobe ou desce
		ch.region_rect = Rect2(0, fposmod(-p.y, 6.0), 3, hgt)

static func _chain() -> Texture2D:
	if _chain_tex == null:
		var im := Image.create(3, 6, false, Image.FORMAT_RGBA8)
		var a := Color8(118, 110, 114); var d := Color8(40, 36, 40); var l := Color8(170, 162, 160)
		# elo de frente (oval) e elo de lado (barra)
		for y in 4:
			im.set_pixel(0, y, d); im.set_pixel(2, y, d)
		im.set_pixel(1, 0, l); im.set_pixel(1, 3, a); im.set_pixel(0, 1, a); im.set_pixel(2, 2, d)
		im.set_pixel(1, 4, a); im.set_pixel(1, 5, l)
		_chain_tex = ImageTexture.create_from_image(im)
	return _chain_tex

static func _dot() -> Texture2D:
	if _dot_tex == null:
		var g := Gradient.new(); g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
		var gt := GradientTexture2D.new(); gt.gradient = g; gt.width = 8; gt.height = 8
		gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1, 0.5)
		_dot_tex = gt
	return _dot_tex
