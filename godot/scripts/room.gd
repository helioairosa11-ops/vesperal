class_name Room
extends Node2D
## Uma sala: grelha de tiles, colisões (porte fiel de World.moveBody do jogo web) e desenho da pedra.

const T := 20
const SOLID := {"#": true, "C": true, "F": true, "X": true}

var id := ""
var def: Dictionary = {}
var grid: Array = []          # Array de PackedStringArray por linha (um carácter por tile)
var w := 0
var h := 0
var gx := 0.0                  # origem global da sala (unidades)
var gy := 0.0
var reg: Dictionary = {}
var broken: Dictionary = {}
var dyn: Dictionary = {}      # tiles sólidos dinâmicos (portões fechados)
var stone_tex: Texture2D
var layers: Dictionary = {}
var back_tex: Texture2D
var back_tint := Color.WHITE   # luz da pintura da sala (a Seraphine muda-a quando acorda)
var tiles_tex: Texture2D
var time := 0.0

func setup(room_id: String) -> void:
	broken.clear()
	for b in GameState.broken.get(room_id, []):
		broken[Vector2i(int(b[0]), int(b[1]))] = true
	id = room_id
	def = Data.rooms[room_id]
	grid.clear()
	for row in def["map"]:
		var r := String(row)
		var line := PackedStringArray()
		for i in r.length():
			line.append(r[i])
		grid.append(line)
	h = grid.size()
	w = 0
	for r in grid:
		w = max(w, r.size())
	gx = float(def["x"]) * Data.CELL_W * T
	gy = float(def["y"]) * Data.CELL_H * T
	reg = Data.region(String(def.get("region", "r1")))
	stone_tex = Data.tex("res://art/tiles/stone.png")
	# camadas gravadas do jogo web (tools/export_room_layers.py): fundo + adereços, tiles, chamas, luzes, primeiro plano
	layers = {}
	var lp := "res://art/rooms/%s.json" % room_id
	if FileAccess.file_exists(lp):
		layers = JSON.parse_string(FileAccess.get_file_as_string(lp))
		back_tex = load("res://art/rooms/%s_back.png" % room_id)
		if room_id in OPEN_SKY and ResourceLoader.exists("res://art/rooms/%s_back_open.png" % room_id):
			back_tex = load("res://art/rooms/%s_back_open.png" % room_id)
		tiles_tex = load("res://art/rooms/%s_tiles.png" % room_id)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()

## arenas no alto (campanário do Sineiro, a subida): a parede do fundo abre-se para o céu
## (art/rooms/<sala>_back_open.png, feito por tools/open_back.py), fica só o parapeito em baixo
const OPEN_SKY := ["r5_sineiro", "r5_ringers", "r5_stairs",
	# arenas com pintura própria: a parede de tijolo abre-se e fica só o rodapé
	"r3_bellows", "r3_hilde", "r6_vael", "r6_ozias", "r7_twins"]

func size_px() -> Vector2:
	return Vector2(w * T, h * T)

func tile(tx: int, ty: int) -> String:
	if tx < 0 or ty < 0 or ty >= h or tx >= grid[ty].size():
		return ""
	return grid[ty][tx]

func is_solid_tile(tx: int, ty: int) -> bool:
	var ch := tile(tx, ty)
	if ch == "":
		return _outside_solid(tx, ty)
	if dyn.has(Vector2i(tx, ty)):
		return true
	if SOLID.has(ch):
		return not broken.has(Vector2i(tx, ty))
	return false

## fora dos limites: passável apenas se a sala vizinha tiver espaço livre nesse ponto
func _outside_solid(tx: int, ty: int) -> bool:
	var gtx := int(def["x"]) * Data.CELL_W + tx
	var gty := int(def["y"]) * Data.CELL_H + ty
	var nb := Data.room_at_cell(Vector2i(floori(float(gtx) / Data.CELL_W), floori(float(gty) / Data.CELL_H)))
	if nb == "" or nb == id:
		return true
	var nd: Dictionary = Data.rooms[nb]
	var lx := gtx - int(nd["x"]) * Data.CELL_W
	var ly := gty - int(nd["y"]) * Data.CELL_H
	if ly < 0 or ly >= nd["map"].size():
		return true
	var row := String(nd["map"][ly])
	if lx < 0 or lx >= row.length():
		return true
	if not SOLID.has(row[lx]):
		return false
	# paredes partidas na sala vizinha também deixam passar (senão fica uma parede invisível na entrada)
	for b in GameState.broken.get(nb, []):
		if int(b[0]) == lx and int(b[1]) == ly:
			return false
	return true

func is_platform(tx: int, ty: int) -> bool:
	return tile(tx, ty) == "="

func is_hazard(tx: int, ty: int) -> bool:
	var ch := tile(tx, ty)
	return ch == "^" or ch == "L"

func solid_at(p: Vector2) -> bool:
	return is_solid_tile(floori(p.x / T), floori(p.y / T))

## linha de vista: nenhum tile sólido entre a e b (passos de 6 unidades)
func ray_clear(a: Vector2, b: Vector2) -> bool:
	var d := b - a
	var n := int(ceil(d.length() / 6.0))
	for i in range(1, n):
		if solid_at(a + d * (float(i) / n)):
			return false
	return true

func rect_solid(r: Rect2) -> bool:
	var x0 := floori(r.position.x / T)
	var x1 := floori((r.position.x + r.size.x - 0.001) / T)
	var y0 := floori(r.position.y / T)
	var y1 := floori((r.position.y + r.size.y - 0.001) / T)
	for ty in range(y0, y1 + 1):
		for tx in range(x0, x1 + 1):
			if is_solid_tile(tx, ty):
				return true
	return false

## move um corpo AABB (b.pos = canto superior esquerdo, b.size, b.vel) contra a grelha
## plataformas móveis da sala (world.gd mexe-as): pisam-se por cima como as de madeira
var movers: Array = []   # [{"r": Rect2, "d": Vector2}]

func _mover_under(b, was_bottom: float, bottom: float) -> Variant:
	for m in movers:
		var r: Rect2 = m["r"]
		if b.pos.x + b.size.x > r.position.x + 1 and b.pos.x < r.end.x - 1 and was_bottom <= r.position.y + 2.0 and bottom >= r.position.y - 0.01:
			return m
	return null

func move_body(b, dt: float) -> Dictionary:
	var res := {"hit_x": 0, "hit_y": 0, "landed": false, "ceiling": false}
	var dx: float = b.vel.x * dt
	var sx := signf(dx)
	while absf(dx) > 0.0:
		var step := sx * 4.0 if absf(dx) > 4.0 else dx
		b.pos.x += step
		if rect_solid(Rect2(b.pos, b.size)):
			b.pos.x -= step
			var s := step
			for i in 6:
				s /= 2.0
				b.pos.x += s
				if rect_solid(Rect2(b.pos, b.size)):
					b.pos.x -= s
			res["hit_x"] = int(sx); b.vel.x = 0.0
			break
		dx -= step
	var dy: float = b.vel.y * dt
	var sy := signf(dy)
	var was_bottom: float = b.pos.y + b.size.y
	b.on_ground = false
	while absf(dy) > 0.0:
		var step := sy * 4.0 if absf(dy) > 4.0 else dy
		b.pos.y += step
		var blocked := rect_solid(Rect2(b.pos, b.size))
		if not blocked and sy > 0 and not b.drop_through and not movers.is_empty():
			var mv = _mover_under(b, was_bottom, b.pos.y + b.size.y)
			if mv != null:
				b.pos.y = mv["r"].position.y - b.size.y
				res["landed"] = true; b.on_ground = true; b.vel.y = 0.0
				return _ground_check(b, res)
		if not blocked and sy > 0 and not b.drop_through:
			var bottom: float = b.pos.y + b.size.y
			var ty := floori(bottom / T)
			if bottom - ty * T <= absf(step) + 0.5 and was_bottom <= ty * T + 0.5:
				for tx in range(floori(b.pos.x / T), floori((b.pos.x + b.size.x - 0.01) / T) + 1):
					if is_platform(tx, ty):
						b.pos.y = ty * T - b.size.y
						res["landed"] = true; b.on_ground = true; b.vel.y = 0.0
						return _ground_check(b, res)
		if blocked:
			b.pos.y -= step
			var s := step
			for i in 6:
				s /= 2.0
				b.pos.y += s
				if rect_solid(Rect2(b.pos, b.size)):
					b.pos.y -= s
			if sy > 0:
				res["landed"] = true; b.on_ground = true
			else:
				res["ceiling"] = true
			res["hit_y"] = int(sy); b.vel.y = 0.0
			break
		dy -= step
	return _ground_check(b, res)

func _ground_check(b, res: Dictionary) -> Dictionary:
	if not b.on_ground and b.vel.y >= 0:
		b.pos.y += 1
		if rect_solid(Rect2(b.pos, b.size)):
			b.on_ground = true
		elif not b.drop_through and not movers.is_empty() and _mover_under(b, b.pos.y + b.size.y - 1.5, b.pos.y + b.size.y) != null:
			b.on_ground = true
		elif not b.drop_through:
			var bottom: float = b.pos.y + b.size.y
			var ty := floori(bottom / T)
			if bottom - ty * T < 1.2:
				for tx in range(floori(b.pos.x / T), floori((b.pos.x + b.size.x - 0.01) / T) + 1):
					if is_platform(tx, ty):
						b.on_ground = true
		b.pos.y -= 1
	return res

## chão por baixo de um ponto (para pousar coisas)
func floor_below(x: float, y: float, max_d := 400.0) -> float:
	var d := 0.0
	while d < max_d:
		if solid_at(Vector2(x, y + d)) or is_platform(floori(x / T), floori((y + d) / T)):
			return floori((y + d) / T) * T
		d += 4.0
	return y

# ------------------------------------------------------------------ desenho
func _solid_mask(tx: int, ty: int) -> bool:
	var ch := tile(tx, ty)
	if ch == "":
		return true
	return SOLID.has(ch) and not broken.has(Vector2i(tx, ty))

func _process(delta: float) -> void:
	time += delta
	if not layers.is_empty() and not layers.get("flames", []).is_empty():
		queue_redraw()

## grupo de blocos iguais ligados ao bloco (tx, ty): uma parede parte-se inteira (breakGroup do jogo web)
func break_group(tx: int, ty: int) -> Array:
	var ch := tile(tx, ty)
	var out: Array = []
	var seen := {Vector2i(tx, ty): true}
	var todo: Array = [Vector2i(tx, ty)]
	while not todo.is_empty() and out.size() < 64:
		var c: Vector2i = todo.pop_back()
		out.append(c)
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if not seen.has(n) and tile(n.x, n.y) == ch and not broken.has(n):
				seen[n] = true; todo.append(n)
	return out

func _draw() -> void:
	if not layers.is_empty():
		_draw_layers(); return
	var stone: Color = Data.color(reg.get("stone", "#2f2e36"))
	var light: Color = Data.color(reg.get("stoneLight", "#5d5762"))
	var dark: Color = Data.color(reg.get("stoneDark", "#121117"))
	var top: Color = Data.color(reg.get("top", "#9a8f8a"))
	var accent: Color = Data.color(reg.get("topAccent", "#b8aba3"))
	# tom da pedra: textura pintada, tingida com a cor da região (como no jogo web)
	var tint := Color(0.62, 0.6, 0.66).lerp(stone.lightened(0.35), 0.5)
	var k := stone_tex.get_width() / 128.0
	for ty in h:
		for tx in w:
			var ch := tile(tx, ty)
			if ch == "":
				continue
			var r := Rect2(tx * T, ty * T, T, T)
			if SOLID.has(ch):
				if broken.has(Vector2i(tx, ty)):
					continue
				var src := Rect2(fposmod(tx * T, 128.0) * k, fposmod(ty * T, 128.0 * stone_tex.get_height() / stone_tex.get_width()) * k, T * k, T * k)
				var c := tint
				if ch == "C":
					c = tint.darkened(0.12)
				draw_texture_rect_region(stone_tex, r, src, c)
				# profundidade: quanto mais longe do ar, mais escuro
				var open_u := not _solid_mask(tx, ty - 1)
				var open_d := not _solid_mask(tx, ty + 1)
				var open_l := not _solid_mask(tx - 1, ty)
				var open_r := not _solid_mask(tx + 1, ty)
				var deep := not (open_u or open_d or open_l or open_r)
				if deep:
					var far := _solid_mask(tx, ty - 2) and _solid_mask(tx, ty + 2) and _solid_mask(tx - 2, ty) and _solid_mask(tx + 2, ty)
					draw_rect(r, Color(dark, 0.55 if far else 0.32))
				if open_u:
					draw_rect(Rect2(r.position, Vector2(T, 3)), top)
					draw_rect(Rect2(r.position + Vector2(0, 3), Vector2(T, 1.5)), Color(accent, 0.55))
					draw_rect(Rect2(r.position + Vector2(0, 4.5), Vector2(T, 3)), Color(0, 0, 0, 0.25))
				if open_d:
					draw_rect(Rect2(r.position + Vector2(0, T - 2.5), Vector2(T, 2.5)), Color(dark, 0.9))
				if open_l:
					draw_rect(Rect2(r.position, Vector2(1.5, T)), Color(light, 0.45))
				if open_r:
					draw_rect(Rect2(r.position + Vector2(T - 2, 0), Vector2(2, T)), Color(dark, 0.7))
			elif ch == "=":
				# plataforma de pedra fina com sombra por baixo
				var src2 := Rect2(fposmod(tx * T, 128.0) * k, 10 * k, T * k, 6 * k)
				draw_texture_rect_region(stone_tex, Rect2(r.position, Vector2(T, 6)), src2, tint)
				draw_rect(Rect2(r.position, Vector2(T, 2)), top)
				draw_rect(Rect2(r.position + Vector2(0, 6), Vector2(T, 3)), Color(0, 0, 0, 0.35))
			elif ch == "^":
				var pts := PackedVector2Array()
				for i in 4:
					var x0 := r.position.x + i * 5.0
					pts = PackedVector2Array([Vector2(x0, r.end.y), Vector2(x0 + 2.5, r.end.y - 11), Vector2(x0 + 5, r.end.y)])
					draw_colored_polygon(pts, Color(0.55, 0.5, 0.5))
					draw_line(pts[0], pts[1], Color(0.85, 0.8, 0.78), 0.8)
			elif ch == "~":
				draw_rect(r, Color(0.15, 0.25, 0.32, 0.55))
			elif ch == "L":
				draw_rect(r, Color(1.0, 0.45, 0.1, 0.9))

# ------------------------------------------------------------------ camadas do jogo web
func _draw_layers() -> void:
	var sz := size_px()
	draw_texture_rect(back_tex, Rect2(Vector2.ZERO, sz), false, back_tint)
	# chamas dos adereços (Deco.flame / fireArt), animadas
	for f in layers["flames"]:
		if f["t"] == "flame":
			_flame(float(f["x"]), float(f["y"]), float(f["s"]), float(f["seed"]))
		elif f["t"] == "fire":
			_fire_art(f["flames"], float(f["hk"]), float(f["seed"]))
	draw_texture_rect(tiles_tex, Rect2(Vector2.ZERO, sz), false)
	_draw_planks()
	# blocos partidos (paredes falsas desfeitas): tapa com o fundo escuro
	# por cima do bloco partido volta a pintar-se o fundo da sala (a parede pintada desaparece)
	for b in broken:
		var rr := Rect2(b.x * T, b.y * T, T, T)
		# a parede pintada também está no fundo: o buraco fica escuro, com a beira um pouco mais clara
		draw_rect(rr, Color(0.035, 0.03, 0.045))
		if not broken.has(Vector2i(b.x, b.y - 1)) and _solid_mask(b.x, b.y - 1):
			draw_rect(Rect2(rr.position, Vector2(T, 3)), Color(0.0, 0.0, 0.0, 0.6))

## plataformas (=): tira pintada do material da região (pontas + meio repetido), alinhada pela linha onde se pisa
const PLAT_MAT := {"r1": "wood", "r2": "stone", "r3": "grate", "r4": "swamp", "r5": "wood", "r6": "cathedral", "r7": "marble"}
static var _plat_meta: Dictionary = {}
## uma tábua solta (plataformas móveis) com a mesma arte das plataformas da região
func draw_plank_at(ci: CanvasItem, x: float, y: float, w: float) -> void:
	if _plat_meta.is_empty():
		var fj := FileAccess.open("res://data/platforms.json", FileAccess.READ)
		if fj: _plat_meta = JSON.parse_string(fj.get_as_text())
	var mat: String = PLAT_MAT.get(String(def.get("region", "r1")), "wood")
	var M: Dictionary = _plat_meta.get(mat, {})
	if M.is_empty():
		ci.draw_rect(Rect2(x, y, w, 6), Color("#4a3426")); return
	var tex := Data.tex("res://art/tiles/plat_%s.png" % mat)
	var dn: float = M["dens"]; var sw: float = M["w"]; var sh2: float = M["h"]; var cap: float = M["cap"]
	var top := y - float(M["top"]) / dn; var hh := sh2 / dn
	ci.draw_rect(Rect2(x + 2, y + 4, w - 4, 4), Color(0, 0, 0, 0.22))
	var capw := minf(cap / dn, w / 2.0)
	ci.draw_texture_rect_region(tex, Rect2(x, top, capw, hh), Rect2(0, 0, capw * dn, sh2))
	ci.draw_texture_rect_region(tex, Rect2(x + w - capw, top, capw, hh), Rect2(sw - capw * dn, 0, capw * dn, sh2))
	var mid := w - capw * 2
	if mid > 0:
		ci.draw_texture_rect_region(tex, Rect2(x + capw, top, mid, hh), Rect2(cap, 0, minf(mid * dn, sw - cap * 2), sh2))

func _draw_planks() -> void:
	if _plat_meta.is_empty():
		var fj := FileAccess.open("res://data/platforms.json", FileAccess.READ)
		if fj: _plat_meta = JSON.parse_string(fj.get_as_text())
	var reg := String(def.get("region", "r1"))
	var mat: String = PLAT_MAT.get(reg, "wood")
	var M: Dictionary = _plat_meta.get(mat, {})
	var tex := Data.tex("res://art/tiles/plat_%s.png" % mat) if not M.is_empty() else null
	var snow: bool = reg == "r1"
	for ty in h:
		var tx := 0
		while tx < grid[ty].size():
			if grid[ty][tx] != "=":
				tx += 1; continue
			var x0 := tx
			while tx < grid[ty].size() and grid[ty][tx] == "=":
				tx += 1
			var x := x0 * T - 1.5; var w := (tx - x0) * T + 3.0; var y := ty * T
			if tex == null:
				draw_rect(Rect2(x, y, w, 5), Color("#4a3426")); continue
			var dn: float = M["dens"]; var sw: float = M["w"]; var sh2: float = M["h"]; var cap: float = M["cap"]
			var top := y - float(M["top"]) / dn; var hh := sh2 / dn
			# sombra suave por baixo
			draw_rect(Rect2(x + 2, y + 4, w - 4, 4), Color(0, 0, 0, 0.22))
			var capw := minf(cap / dn, w / 2.0)
			draw_texture_rect_region(tex, Rect2(x, top, capw, hh), Rect2(0, 0, capw * dn, sh2))
			draw_texture_rect_region(tex, Rect2(x + w - capw, top, capw, hh), Rect2(sw - capw * dn, 0, capw * dn, sh2))
			# meio: pedaços seguidos da tira, a começar num sítio diferente em cada plataforma
			var mid0 := cap; var mid1 := sw - cap
			var src := mid0 + float((x0 * 37 + ty * 11) % int(mid1 - mid0))
			var px := x + capw
			while px < x + w - capw - 0.01:
				var left_w := (x + w - capw) - px
				var avail := (mid1 - src) / dn
				var seg := minf(left_w, avail)
				draw_texture_rect_region(tex, Rect2(px, top, seg, hh), Rect2(src, 0, seg * dn, sh2))
				px += seg; src += seg * dn
				if src >= mid1 - 0.5: src = mid0
			if snow:
				var sx := float(x + 2)
				while sx < x + w - 2:
					var sw2 := 3.0 + float((int(sx) * 31) % 7)
					draw_rect(Rect2(sx, y - 1, minf(sw2, x + w - 2 - sx), 1), Color(0.86, 0.88, 0.92, 0.5))
					sx += sw2 + 3.0 + float((int(sx) * 17) % 6)

func _q(p0: Vector2, c0: Vector2, p1: Vector2, out: PackedVector2Array) -> void:
	for i in 6:
		var u := i / 6.0
		out.append(p0.lerp(c0, u).lerp(c0.lerp(p1, u), u))

## chama viva: gota com núcleo claro, a tremeluzir (deco.js flame)
func _flame(x: float, y: float, s: float, sd: float) -> void:
	var fv := sin(time * 13.0 + sd * 7.1) * 0.5 + sin(time * 21.0 + sd * 3.3) * 0.5
	var hh := (2.6 + fv * 0.5) * s; var ww := 1.05 * s; var lean := sin(time * 5.0 + sd) * 0.35 * s
	var pts := PackedVector2Array()
	_q(Vector2(x - ww, y), Vector2(x - ww * 1.1, y - hh * 0.5), Vector2(x + lean, y - hh), pts)
	_q(Vector2(x + lean, y - hh), Vector2(x + ww * 1.1, y - hh * 0.5), Vector2(x + ww, y), pts)
	_q(Vector2(x + ww, y), Vector2(x, y + ww * 0.6), Vector2(x - ww, y), pts)
	if not Geometry2D.triangulate_polygon(pts).is_empty():
		draw_colored_polygon(pts, Color(1.0, 120 / 255.0, 40 / 255.0, 0.9))
	var p2 := PackedVector2Array()
	_q(Vector2(x - ww * 0.45, y), Vector2(x - ww * 0.5, y - hh * 0.4), Vector2(x + lean * 0.6, y - hh * 0.68), p2)
	_q(Vector2(x + lean * 0.6, y - hh * 0.68), Vector2(x + ww * 0.5, y - hh * 0.4), Vector2(x + ww * 0.45, y), p2)
	if not Geometry2D.triangulate_polygon(p2).is_empty():
		draw_colored_polygon(p2, Color("#ffe9a8"))

var _fx_art: Texture2D
func _fire_art(flames: Array, hk: float, sd: float) -> void:
	if _fx_art == null:
		_fx_art = Data.tex("res://art/sprites/fx_art.png")
	var cxs := 0.0; var by := -1e9; var mx := 0.0
	for q in flames:
		cxs += q[0]; by = maxf(by, q[1]); mx = maxf(mx, q[2])
	cxs /= flames.size()
	var i := 2 + (int(floor(time * 10.0 + sd * 17.0)) % 3)
	var fh := mx * hk; var fw := 53.0 * fh / 81.0
	draw_texture_rect_region(_fx_art, Rect2(cxs - fw / 2.0, by + fh * 0.12 - fh, fw, fh), Rect2(i * 53, 0, 53, 81), Color(1.4, 1.2, 1.0, 1))
