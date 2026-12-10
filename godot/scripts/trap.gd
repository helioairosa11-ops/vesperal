extends "res://scripts/actor.gd"
## Armadilhas das salas (porte de js/game/objects.js → Trap). Poucas mecânicas partilhadas pelas regiões:
## pêndulo (lâmina, sino, incensário), erupção do chão (fogo, espinhos, ossos), esmagador (prensa, grade),
## dardo, raio de luz e lanças da parede. Desenhadas em pixel art simples, à escala do jogo.

const T := 20.0
const MECH := {"blade": "swing", "bell": "swing", "censer": "swing", "vent": "erupt", "thorns": "erupt", "bones": "erupt",
	"crusher": "crush", "grate": "crush", "dart": "dart", "beam": "beam", "spear": "thrust"}
var k := ""
var mech := ""
var period := 2.4
var off := 0.0
var dir := 1
var length := 4.0
var ext := 0.0
var state := "idle"
var ang := 0.0
var ball := Vector2.ZERO
var head_y := 0.0
var tx := 0
var ty := 0
var cyc := -1
var cyc_id := 0
var last_ph := 0.0
var once := {}

func setup(d: Dictionary) -> void:
	k = d["k"]; mech = MECH.get(k, k); tx = int(d["x"]); ty = int(d["y"])
	period = float(d.get("period", 2.4)); off = float(d.get("off", 0.0)); dir = int(d.get("dir", 1))
	length = float(d.get("len", 2.0 if k in ["thorns", "bones"] else 4.0))
	pos = Vector2(tx * T, ty * T); size = Vector2(T, T); gravity = 0.0; team = "enemy"
	z_index = 2

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _id(tag: int) -> int:
	var c := int(floor((t + off) / (period / (2.0 if mech == "swing" else 1.0))))
	if c != cyc:
		cyc = c; cyc_id = Actor.new_attack_id()
	return cyc_id + tag

func _near() -> bool:
	var p = world.player
	return absf(p.cx - cx) < 400 and absf(p.cy - cy) < 260

func _box(r: Rect2, dmg: float, tag := 0) -> void:
	attack_boxes.append({"rect": r, "dmg": dmg, "id": _id(tag), "unblockable": true, "parryable": false, "knock": 180.0, "src": self})

func tick(dt: float) -> void:
	t += dt
	attack_boxes.clear()
	var ph := fmod(t + off, period) / period
	match mech:
		"swing":
			ang = sin((t + off) / period * TAU) * 1.1
			var L := length * T
			var piv := Vector2(tx * T + T / 2, ty * T)
			ball = piv + Vector2(sin(ang), cos(ang)) * L
			var hb: Array = [32, 26, -2, 26] if k == "bell" else ([16, 18, 2, 18] if k == "censer" else [28, 12, 0, 22])
			_box(Rect2(ball.x - hb[0] / 2.0, ball.y - hb[1] / 2.0 + hb[2], hb[0], hb[1]), hb[3])
			if _near() and absf(ang) < 0.08 and not once.get("swish", false):
				once["swish"] = true; world.audio.sfx("swing_heavy", 0.35)
			if absf(ang) > 0.5:
				once["swish"] = false
			if k == "bell" and _near() and absf(ang) > 1.06 and not once.get("toll", false):
				once["toll"] = true; world.audio.sfx("bell_small", 0.25)
			if absf(ang) < 0.6:
				once["toll"] = false
		"erupt":
			if k == "vent":
				state = "idle" if ph < 0.55 else ("warn" if ph < 0.72 else "fire")
				if state == "fire":
					var h := length * T
					_box(Rect2(pos.x + 2, pos.y + T - h, T - 4, h), 18.0)
					if randf() < 0.9:
						world.fx.emit({"x": cx + randf_range(-5, 5), "y": pos.y + T, "vx": randf_range(-15, 15), "vy": randf_range(-380, -260), "life": h / 320.0,
							"size": randf_range(2, 4), "color": [Color("#ffb040"), Color("#ff6010"), Color("#ffe080")].pick_random(), "add": true, "shrink": true})
					if _near() and not once.get("fire", false):
						once["fire"] = true; world.audio.sfx("fire", 0.5)
				else:
					once["fire"] = false
					if state == "warn" and randf() < 0.5:
						world.fx.emit({"x": cx + randf_range(-5, 5), "y": pos.y + T - 2, "vy": -40, "life": 0.4, "size": 1.5, "color": Color("#ff8030"), "add": true})
			else:
				state = "idle" if ph < 0.55 else ("warn" if ph < 0.72 else ("fire" if ph < 0.9 else "back"))
				ext = minf(1.0, ext + dt * 14.0) if state == "fire" else (maxf(0.0, ext - dt * 5.0) if state == "back" else 0.0)
				if ext > 0.4:
					var h := length * T * ext
					_box(Rect2(pos.x + 2, pos.y + T - h, T - 4, h), 16.0)
				if state == "fire" and not once.get("fire", false):
					once["fire"] = true
					if _near():
						world.audio.sfx("hit_stone" if k == "bones" else "whip", 0.5)
				if state != "fire":
					once["fire"] = false
				if state == "warn" and randf() < 0.3:
					world.fx.emit({"x": cx + randf_range(-6, 6), "y": pos.y + T - 1, "vy": -20, "life": 0.4, "size": 1.2, "color": Color("#8a7e6a") if k == "bones" else Color("#6a8a4a")})
		"thrust":
			state = "idle" if ph < 0.55 else ("warn" if ph < 0.72 else ("fire" if ph < 0.88 else "back"))
			ext = minf(1.0, ext + dt * 16.0) if state == "fire" else (maxf(0.0, ext - dt * 4.0) if state == "back" else 0.0)
			if ext > 0.3:
				var L := length * T * ext
				_box(Rect2(pos.x if dir > 0 else pos.x + T - L, cy - 4, L, 8), 20.0)
			if state == "fire" and not once.get("fire", false):
				once["fire"] = true
				if _near():
					world.audio.sfx("whip", 0.55)
			if state != "fire":
				once["fire"] = false
		"crush":
			var drop := length * T
			var kk := 0.0
			if ph < 0.45:
				kk = 0.0
			elif ph < 0.55:
				kk = pow((ph - 0.45) / 0.1, 2)
			elif ph < 0.7:
				kk = 1.0
			else:
				kk = 1.0 - (ph - 0.7) / 0.3
			head_y = ty * T + kk * drop
			_box(Rect2(pos.x - 8, head_y, T + 16, 16), 30.0)
			if kk >= 1 and not once.get("slam", false):
				once["slam"] = true
				if _near():
					world.audio.sfx("crush", 0.7); world.shake(0.15)
				world.fx.burst(Vector2(cx, head_y + 16), 8, Color("#a08070"), 80.0)
			if kk < 0.5:
				once["slam"] = false
		"dart":
			if ph < last_ph:
				world.spawn_projectile({"pos": Vector2(cx + dir * 10, cy), "vel": Vector2(dir * 300, 0), "size": Vector2(10, 4), "dmg": 14.0, "kind": "bolt",
					"color": Color("#c0b090"), "life": 3.0, "solid": true})
				if _near():
					world.audio.sfx("bolt", 0.5)
			last_ph = ph
		"beam":
			state = "idle" if ph < 0.6 else ("warn" if ph < 0.78 else "fire")
			if state == "fire":
				_box(Rect2(pos.x + 3, pos.y, T - 6, length * T), 20.0)
				if _near() and not once.get("fire", false):
					once["fire"] = true; world.audio.sfx("light", 0.5)
			else:
				once["fire"] = false

func on_hit(_b: Dictionary) -> bool:
	return false

func _process(_d: float) -> void:
	position = pos
	queue_redraw()

func _draw() -> void:
	var dark := Color("#1c1a1e"); var iron := Color("#4a4650"); var edge := Color("#8a8690"); var hi := Color("#c8c0b8")
	match mech:
		"swing":
			var piv := Vector2(T / 2, 0)
			var b := ball - pos
			# corrente em elos
			var n := int(length * 3)
			for i in n:
				var q := piv.lerp(b, (i + 0.5) / n)
				draw_rect(Rect2(q - Vector2(1, 1), Vector2(2, 2)), iron if i % 2 == 0 else edge)
			draw_rect(Rect2(piv - Vector2(3, 2), Vector2(6, 4)), dark)
			draw_set_transform(b, -ang, Vector2.ONE)
			if k == "bell":
				# sino de bronze com verdete, como os do campanário
				var pts := PackedVector2Array([Vector2(-5, -13), Vector2(5, -13), Vector2(8, -6), Vector2(10, 3), Vector2(15, 9), Vector2(-15, 9), Vector2(-10, 3), Vector2(-8, -6)])
				draw_colored_polygon(pts, Color("#3e5046"))
				draw_colored_polygon(PackedVector2Array([Vector2(-4, -12), Vector2(-1, -12), Vector2(-3, 2), Vector2(-8, 7), Vector2(-9, 3)]), Color("#6a8a76"))
				draw_polyline(pts + PackedVector2Array([pts[0]]), Color("#141a16"), 1.0)
				draw_rect(Rect2(-14, 7, 28, 2), Color("#8a9a70"))
				draw_rect(Rect2(-3, -16, 6, 3), Color("#2a2a26"))
				draw_circle(Vector2(0, 11), 2.0, Color("#2a2a26"))
			elif k == "censer":
				draw_circle(Vector2(0, 4), 7.0, Color("#7a6040")); draw_circle(Vector2(0, 4), 7.0, Color("#2a2018"), false, 1.0)
				draw_rect(Rect2(-5, 1, 10, 2), Color("#ffb060")); draw_rect(Rect2(-2, -4, 4, 3), Color("#5a4630"))
			else:
				var pts := PackedVector2Array([Vector2(-16, -2), Vector2(16, -2), Vector2(12, 6), Vector2(0, 9), Vector2(-12, 6)])
				draw_colored_polygon(pts, iron)
				draw_polyline(PackedVector2Array([Vector2(-12, 6), Vector2(0, 9), Vector2(12, 6)]), hi, 1.0)
				draw_rect(Rect2(-3, -6, 6, 5), dark)
			draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		"erupt":
			if k == "vent":
				draw_rect(Rect2(1, T - 4, T - 2, 4), dark)
				for i in 4:
					draw_rect(Rect2(3 + i * 4, T - 3, 2, 2), Color("#ff6010") if state != "idle" else Color("#3a2018"))
				if state == "fire":
					# coluna de fogo viva a sair da grelha
					var h := length * T
					var FD = preload("res://scripts/flame_draw.gd")
					for i in 3:
						FD.tongue(self, T / 2.0 + (i - 1) * 4.0, T - 3, 9.0 - absf(i - 1) * 3.0, h * (0.75 - absf(i - 1) * 0.25) * (0.85 + 0.15 * sin(t * 9.0 + i)), t, tx * 1.3 + i * 2.2)
			else:
				var c1 := Color("#d8ccb0") if k == "bones" else Color("#4a6a3a")
				var c2 := Color("#8a7e6a") if k == "bones" else Color("#2a3a20")
				draw_rect(Rect2(1, T - 2, T - 2, 2), c2)
				if ext > 0:
					var h := length * T * ext
					for i in 3:
						var x := 3.0 + i * 6.0
						draw_colored_polygon(PackedVector2Array([Vector2(x, T), Vector2(x + 5, T), Vector2(x + 2.5, T - h)]), c1)
						draw_line(Vector2(x + 2.5, T - h), Vector2(x + 5, T), c2, 1.0)
		"thrust":
			draw_rect(Rect2(0 if dir > 0 else T - 4, cy - pos.y - 5, 4, 10), dark)
			if ext > 0:
				var L := length * T * ext
				var x0 := 0.0 if dir > 0 else T
				for yy in [-3.0, 3.0]:
					draw_line(Vector2(x0, T / 2 + yy), Vector2(x0 + dir * L, T / 2 + yy), Color("#5a4a3a"), 2.0)
					draw_colored_polygon(PackedVector2Array([Vector2(x0 + dir * L, T / 2 + yy - 2), Vector2(x0 + dir * (L + 6), T / 2 + yy), Vector2(x0 + dir * L, T / 2 + yy + 2)]), edge)
		"crush":
			var hy := head_y - pos.y
			draw_rect(Rect2(T / 2 - 2, -4, 4, hy + 4), iron)
			if k == "grate":
				for i in 5:
					draw_rect(Rect2(-8 + i * 8, hy - 6, 2, 22), iron)
				draw_rect(Rect2(-8, hy, T + 16, 2), edge); draw_rect(Rect2(-8, hy + 14, T + 16, 2), edge)
				for i in 5:
					draw_colored_polygon(PackedVector2Array([Vector2(-8 + i * 8, hy + 16), Vector2(-6 + i * 8, hy + 16), Vector2(-7 + i * 8, hy + 20)]), hi)
			else:
				draw_rect(Rect2(-8, hy, T + 16, 16), iron)
				draw_rect(Rect2(-8, hy, T + 16, 2), edge)
				draw_rect(Rect2(-8, hy + 14, T + 16, 2), dark)
				for i in 3:
					draw_rect(Rect2(-4 + i * 10, hy + 5, 4, 4), dark)
		"dart":
			draw_rect(Rect2(2, 5, T - 4, T - 10), iron)
			draw_rect(Rect2((T - 4) if dir > 0 else 0, T / 2 - 2, 4, 4), dark)
			draw_rect(Rect2(4, 7, T - 8, 1), edge)
		"beam":
			draw_rect(Rect2(3, 0, T - 6, 4), Color("#a08a50"))
			if state == "warn":
				draw_rect(Rect2(T / 2 - 1, 4, 2, length * T - 4), Color(1, 0.94, 0.7, 0.35))
			elif state == "fire":
				draw_rect(Rect2(3, 4, T - 6, length * T - 4), Color(1, 0.9, 0.6, 0.4))
				draw_rect(Rect2(7, 4, T - 14, length * T - 4), Color(1, 0.98, 0.9, 0.85))
