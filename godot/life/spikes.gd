extends Node2D
## Espinhos das salas (tiles "^"), feitos no Godot: por cada fiada de espinhos, um Polygon2D com
## pontas de ferro forjado (face iluminada + face na sombra + ponta clara, algumas com sangue seco)
## presas a uma barra rebitada. Viram-se para o lado livre (chão, teto ou parede).
## Nas raízes (r4) são espinhos de silva: caule torcido com espinhos verdes.
## Um shader dá um brilho lento que corre pelo metal.

const T := 20
const GLINT := preload("res://life/spike_glint.gdshader")

func build(room) -> void:
	var m: Array = room.def["map"]
	var thorn := String(room.def.get("region", "")) == "r4"
	var done := {}
	for y in m.size():
		var row: String = m[y]
		for x in row.length():
			if row[x] != "^" or done.has(Vector2i(x, y)):
				continue
			var o := _orient(room, x, y)
			# junta as casas seguidas com a mesma orientação (na horizontal para chão/teto, na vertical para paredes)
			var step := Vector2i(1, 0) if o.y != 0 else Vector2i(0, 1)
			var n := 0
			var c := Vector2i(x, y)
			while room.tile(c.x, c.y) == "^" and _orient(room, c.x, c.y) == o and not done.has(c):
				done[c] = true; n += 1; c += step
			_run(Vector2i(x, y), n, o, thorn)

## para onde apontam: o lado oposto ao bloco a que estão presos
func _orient(room, x: int, y: int) -> Vector2i:
	if room.is_solid_tile(x, y + 1): return Vector2i(0, -1)
	if room.is_solid_tile(x, y - 1): return Vector2i(0, 1)
	if room.is_solid_tile(x - 1, y): return Vector2i(1, 0)
	if room.is_solid_tile(x + 1, y): return Vector2i(-1, 0)
	return Vector2i(0, -1)

func _run(c0: Vector2i, n: int, o: Vector2i, thorn: bool) -> void:
	var L := n * T
	# referencial local: u ao longo da fiada, v para fora da parede (altura do espinho)
	var origin: Vector2; var along: Vector2; var out := Vector2(o)
	if o == Vector2i(0, -1):
		origin = Vector2(c0.x * T, (c0.y + 1) * T); along = Vector2(1, 0)
	elif o == Vector2i(0, 1):
		origin = Vector2(c0.x * T, c0.y * T); along = Vector2(1, 0)
	elif o == Vector2i(1, 0):
		origin = Vector2(c0.x * T, c0.y * T); along = Vector2(0, 1)
	else:
		origin = Vector2((c0.x + 1) * T, c0.y * T); along = Vector2(0, 1)
	var pts := []; var cols := []; var polys := []
	var add := func(vs: Array, cs: Array) -> void:
		var idx := PackedInt32Array()
		for i in vs.size():
			var uv: Vector2 = vs[i]
			idx.append(pts.size())
			pts.append(origin + along * uv.x + out * uv.y)
			cols.append(cs[i] if i < cs.size() else cs[-1])
		polys.append(idx)
	var seed := c0.x * 7.31 + c0.y * 3.17
	if thorn:
		_thorns(add, L, seed)
	else:
		_iron(add, L, seed)
	var pg := Polygon2D.new(); pg.name = "Espinhos"; pg.antialiased = false
	pg.polygon = PackedVector2Array(pts); pg.vertex_colors = PackedColorArray(cols); pg.polygons = polys
	if not thorn:
		var mat := ShaderMaterial.new(); mat.shader = GLINT; pg.material = mat
	add_child(pg)

func _h(a: float) -> float:
	return fposmod(sin(a * 12.9898) * 43758.5453, 1.0)

func _iron(add: Callable, L: float, seed: float) -> void:
	var D := Color8(22, 20, 26); var M := Color8(78, 76, 88); var Lt := Color8(168, 166, 178); var TIP := Color8(232, 230, 236)
	var BL := Color8(92, 18, 20)
	# barra de base rebitada
	add.call([Vector2(0, 0), Vector2(L, 0), Vector2(L, 3), Vector2(0, 3)], [D, D, M, M])
	add.call([Vector2(0, 2.5), Vector2(L, 2.5), Vector2(L, 3.5), Vector2(0, 3.5)], [Color8(110, 104, 112)])
	var x := 3.0
	while x < L - 2.0:
		add.call([Vector2(x, 1), Vector2(x + 1, 1), Vector2(x + 1, 2), Vector2(x, 2)], [Color8(150, 144, 150)])
		x += 10.0
	# pontas: alternam alta/baixa, com pequenas variações
	var k := 0
	x = 0.5
	while x + 5.0 <= L + 0.01:
		var w := 5.0
		var h := (13.0 if k % 2 == 0 else 9.5) + _h(seed + k) * 2.5
		var bx := x; var mx := x + w / 2.0 + (_h(seed + k * 1.7) - 0.5) * 0.8
		var base := 3.0
		# face iluminada (esquerda), face na sombra (direita), contorno escuro e ponta clara
		add.call([Vector2(bx - 0.5, base), Vector2(mx, base), Vector2(mx, base + h + 0.6)], [D])
		add.call([Vector2(bx, base), Vector2(mx, base), Vector2(mx, base + h)], [M, Lt, TIP])
		add.call([Vector2(mx, base), Vector2(bx + w, base), Vector2(mx, base + h)], [D, D, M])
		if _h(seed + k * 3.3) > 0.72:
			# sangue seco a escorrer da ponta
			add.call([Vector2(mx - 0.8, base + h * 0.55), Vector2(mx + 0.8, base + h * 0.55), Vector2(mx, base + h)], [BL, BL, Color8(140, 30, 28)])
		x += w + 0.5
		k += 1

func _thorns(add: Callable, L: float, seed: float) -> void:
	var SD := Color8(38, 26, 18); var SM := Color8(84, 58, 34); var GD := Color8(30, 52, 22); var GM := Color8(74, 110, 44); var GL := Color8(150, 176, 90)
	# caule torcido ao longo da base
	var segs := int(L / 4.0)
	for i in segs:
		var u0 := i * 4.0; var u1 := u0 + 4.0
		var a0 := 2.0 + sin(u0 * 0.5 + seed) * 1.2; var a1 := 2.0 + sin(u1 * 0.5 + seed) * 1.2
		add.call([Vector2(u0, a0 - 1.5), Vector2(u1, a1 - 1.5), Vector2(u1, a1 + 1.5), Vector2(u0, a0 + 1.5)], [SM, SM, SD, SD])
	# espinhos curvos (verde) a sair do caule
	var k := 0
	var x := 1.5
	while x < L - 1.0:
		var h := 8.0 + _h(seed + k) * 5.0
		var lean := (_h(seed + k * 2.1) - 0.5) * 4.0
		var b := 2.0 + sin(x * 0.5 + seed) * 1.2
		add.call([Vector2(x - 1.6, b), Vector2(x + 1.6, b), Vector2(x + lean * 0.6, b + h * 0.6)], [GD, GM, GM])
		add.call([Vector2(x - 0.8, b + h * 0.5), Vector2(x + 0.8 + lean * 0.3, b + h * 0.5), Vector2(x + lean, b + h)], [GM, GD, GL])
		x += 3.4 + _h(seed + k * 0.7) * 1.6
		k += 1
