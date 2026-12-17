extends Node2D
## Estandarte com física de pano (Verlet): a malha de partículas é presa no varão, cai com a gravidade,
## ondula com uma aragem e reage a quem passa (corpos) e aos golpes (caixas de ataque).
## Desenha-se com um Polygon2D texturado com a arte do estandarte (art/sprites/props.png).

const STEP := 1.0 / 60.0
const GRAV := 420.0
const DAMP := 0.985
const ITERS := 3

var world
var reg: Rect2          # região na folha (píxeis da folha)
var anchor: Vector2     # ponto de suspensão na folha (ox, oy)
var S := 4.0
var p: PackedVector2Array      # posições atuais (locais, píxeis do mundo)
var q: PackedVector2Array      # posições anteriores
var rest: PackedVector2Array
var pinned: PackedByteArray
var la := PackedInt32Array()   # ligações: índice a
var lb := PackedInt32Array()   # índice b
var ll := PackedFloat32Array() # comprimento em repouso
var _awake := true
var _chk := 0.0
var nx := 0
var ny := 0
var poly: Polygon2D
var acc_t := 0.0
var t := 0.0
var phase := 0.0
var seen_ids := {}
var shade := Color(0.62, 0.6, 0.66)   # a mesma penumbra dos objetos nas salas pintadas

## it = entrada de data/props.json [x, y, w, h, ox, oy, ...]; xs/vs = cortes da malha (0..1) na folha
func setup(w, tex: Texture2D, it: Array, s: float, at: Vector2, xs: Array, vs: Array, pin_x := 0.0) -> void:
	world = w; S = s; position = at
	reg = Rect2(it[0], it[1], it[2], it[3]); anchor = Vector2(it[4], it[5])
	phase = fmod(at.x * 0.137, TAU)
	nx = xs.size(); ny = vs.size()
	var uv := PackedVector2Array()
	for j in ny:
		for i in nx:
			var sp := Vector2(xs[i] * reg.size.x, vs[j] * reg.size.y)
			var lp := (sp - anchor) / S
			p.append(lp); q.append(lp); rest.append(lp)
			uv.append(reg.position + sp)
			# preso: as duas primeiras filas (varão e presilhas) e, se houver, o suporte de parede à esquerda
			pinned.append(1 if j <= 1 or sp.x < pin_x else 0)
	for j in ny:
		for i in nx:
			var a := j * nx + i
			if i + 1 < nx: _link(a, a + 1)
			if j + 1 < ny: _link(a, a + nx)
			if i + 1 < nx and j + 1 < ny:
				_link(a, a + nx + 1); _link(a + 1, a + nx)
	poly = Polygon2D.new(); poly.name = "Pano"
	poly.texture = tex; poly.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	poly.antialiased = false
	poly.polygon = p; poly.uv = uv
	var polys := []
	for j in ny - 1:
		for i in nx - 1:
			var a := j * nx + i
			polys.append(PackedInt32Array([a, a + 1, a + nx + 1, a + nx]))
	poly.polygons = polys
	poly.color = shade
	add_child(poly)

func _link(a: int, b: int) -> void:
	la.append(a); lb.append(b); ll.append(rest[a].distance_to(rest[b]))

func _physics_process(delta: float) -> void:
	# fora do ecrã o pano dorme (poupa muito na versão do navegador)
	_chk -= delta
	if _chk <= 0.0:
		_chk = 0.25
		_awake = _on_screen()
	if not _awake:
		return
	acc_t = minf(acc_t + delta, STEP * 2.0)
	var moved := false
	while acc_t >= STEP:
		acc_t -= STEP; t += STEP
		_step(STEP); moved = true
	if moved:
		poly.polygon = p

func _step(dt: float) -> void:
	# aragem: rajadas lentas, mais fortes em baixo do pano
	var gust := sin(t * 0.9 + phase) * 0.6 + sin(t * 2.3 + phase * 2.0) * 0.4
	var wind := Vector2(14.0 + gust * 22.0, sin(t * 1.7 + phase) * 4.0)
	var bodies := _bodies()
	for k in p.size():
		if pinned[k]:
			p[k] = rest[k]; q[k] = rest[k]; continue
		var cur := p[k]
		var v := (cur - q[k]) * DAMP
		var depth := clampf((cur.y - rest[0].y) / 40.0, 0.2, 1.0)
		var a := Vector2(0, GRAV) + wind * depth
		var wp := to_global(cur)
		for b in bodies:
			var r: Rect2 = b[0]
			if r.grow(2.0).has_point(wp):
				# empurrado por quem atravessa: leva parte da velocidade e é afastado para o lado
				var bv: Vector2 = b[1]
				a += Vector2(bv.x * 9.0, minf(bv.y, 0.0) * 4.0)
				var side := signf(wp.x - r.get_center().x)
				if side == 0.0: side = 1.0
				a.x += side * 900.0
		q[k] = cur
		p[k] = cur + v + a * dt * dt
	_hits()
	var nl := la.size()
	for it in ITERS:
		for li in nl:
			var i: int = la[li]; var j: int = lb[li]
			var d := p[j] - p[i]
			var dl := d.length()
			if dl < 0.0001: continue
			var diff := (dl - ll[li]) / dl
			if pinned[i] and pinned[j]: continue
			if pinned[i]:
				p[j] -= d * diff
			elif pinned[j]:
				p[i] += d * diff
			else:
				p[i] += d * diff * 0.5; p[j] -= d * diff * 0.5

func _on_screen() -> bool:
	if world == null or world.cam == null:
		return true
	var vs: Vector2 = get_viewport_rect().size / world.cam.zoom
	var c: Vector2 = world.cam.get_screen_center_position()
	var me := Rect2(global_position - anchor / S, reg.size / S)
	return Rect2(c - vs / 2.0, vs).grow(40.0).intersects(me)

## corpos dos atores vivos (jogador e inimigos): [retângulo no mundo, velocidade]
func _bodies() -> Array:
	var out := []
	if world == null or world.actors == null:
		return out
	var me := Rect2(global_position + (Vector2.ZERO - anchor) / S, reg.size / S).grow(6.0)
	for a in world.actors.get_children():
		if not ("pos" in a) or a.dead:
			continue
		var r := Rect2(a.pos, a.size)
		if r.intersects(me):
			out.append([r, a.vel])
	return out

## golpes: cada ataque novo que toque no pano dá-lhe um safanão para longe de quem golpeou
func _hits() -> void:
	if world == null or world.actors == null:
		return
	for a in world.actors.get_children():
		if not ("attack_boxes" in a):
			continue
		for bx in a.attack_boxes:
			var id = bx.get("id", 0)
			if seen_ids.has(id):
				continue
			var r: Rect2 = bx["rect"]
			var hit := false
			var dir := signf(r.get_center().x - a.cx)
			if dir == 0.0: dir = float(a.facing)
			for k in p.size():
				if pinned[k]: continue
				var wp := to_global(p[k])
				if r.has_point(wp):
					hit = true
					var push := Vector2(dir * 5.5, -1.5 - randf() * 1.5)
					q[k] = p[k] - push
			if hit:
				seen_ids[id] = true
				if seen_ids.size() > 64: seen_ids.clear()
				if world.has_method("_cloth_sfx"): world._cloth_sfx()
