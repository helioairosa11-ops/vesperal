extends "res://scripts/actor.gd"
## Padrões de esquiva (porte de js/game/patterns.js), ao estilo dos "bullet hells": chuva por colunas com uma falha,
## muros com uma abertura, espirais, anéis com uma falha a rodar e grelhas no chão que rebentam à vez.
## Não se aparam: leem-se e esquivam-se. Usados pelos chefes (golpe "_pattern") e pela Voz da Torre das Provações.

const SPEC := {
	"coveiro": {"type": "rings", "color": Color8(200, 170, 120), "rings": 2, "dmg": 13, "every": [13, 17]},
	"matilheira": {"type": "wall", "kind": "fire", "color": Color("#ff7a30"), "walls": 2, "dmg": 13, "every": [12, 16]},
	"caedmon": {"type": "rings", "color": Color8(170, 205, 255), "rings": 3, "dmg": 14, "every": [12, 15]},
	"automato": {"type": "grid", "color": Color("#ff8030"), "cycles": 3, "dmg": 15, "every": [11, 14]},
	"hilde": {"type": "rain", "kind": "molten", "color": Color("#ff7020"), "waves": 3, "dmg": 15, "every": [11, 14]},
	"mariposa": {"type": "spiral", "kind": "scale", "color": Color("#f0e0ff"), "arms": 3, "dmg": 12, "every": [10, 13]},
	"elowen": {"type": "grid", "color": Color("#9fffd0"), "cycles": 3, "thorn": true, "dmg": 15, "every": [12, 15]},
	"sineiro": {"type": "rings", "color": Color8(255, 214, 120), "rings": 3, "dmg": 15, "every": [10, 13]},
	"corvin": {"type": "rings", "color": Color8(255, 208, 112), "rings": 3, "dmg": 13, "sfx": "note", "every": [11, 14]},
	"vael": {"type": "wall", "kind": "fire", "color": Color("#ff5020"), "walls": 3, "dmg": 16, "every": [10, 13]},
	"ozias": {"type": "grid", "color": Color("#fff0c0"), "cycles": 4, "light": true, "dmg": 16, "every": [10, 13]},
	"gemeo_a": {"type": "rain", "kind": "ingot", "color": Color("#c0c8d8"), "waves": 3, "dmg": 15, "every": [14, 18]},
	"carpideira": {"type": "rings", "color": Color8(255, 120, 110), "rings": 3, "dmg": 16, "sfx": "sob", "every": [12, 15]},
}
const ALDRIC := [
	{"type": "rain", "kind": "fire", "color": Color("#ff4020"), "waves": 3, "dmg": 18, "min": 1},
	{"type": "wall", "kind": "fire", "color": Color("#ff3a20"), "walls": 2, "dmg": 18, "min": 1},
	{"type": "grid", "color": Color("#ff3020"), "cycles": 3, "dmg": 20, "min": 1},
	{"type": "rings", "color": Color8(255, 70, 50), "rings": 3, "dmg": 18, "sfx": "judgement_slam", "min": 2},
	{"type": "spiral", "kind": "fire", "color": Color("#ff6020"), "arms": 4, "dmg": 16, "min": 2},
]

var src           # quem conjura (chefe ou Voz): dá o centro e o chão
var spec := {}
var ph := 0
var dur := 3.0
var done := false
var dmg_scale := 1.0
var waves: Array = []
var walls: Array = []
var rings: Array = []     # {t0, gap, go}
var live_rings: Array = []  # {o, r, speed, max, gap, gw, id}
var arms := 3
var w := 2.0
var a := 0.0
var next := 0.0
var secs: Array = []
var cycles: Array = []
var warn_xs: Array = []
var fire_xs: Array = []
var fire_k := 0.0
var floor_y := 0.0
var x0 := 0.0
var x1 := 0.0

static func spec_for(id: String, phase: int) -> Dictionary:
	if id == "aldric":
		var ok: Array = ALDRIC.filter(func(s): return int(s.get("min", 0)) <= phase)
		return ok.pick_random() if not ok.is_empty() else ALDRIC[0]
	return SPEC.get(id, {})

func setup(owner_, s: Dictionary, phase: int, fl: float, ax0: float, ax1: float) -> void:
	src = owner_; spec = s; ph = mini(2, phase); floor_y = fl; x0 = ax0; x1 = ax1
	team = "enemy"; gravity = 0.0; z_index = 6
	var p = world.player
	match String(s["type"]):
		"rain":
			var n: int = int(s.get("waves", 3)) + ph; var iv := 0.95 - ph * 0.12
			for i in n:
				waves.append({"t0": i * iv, "warn": 0.55, "xs": [], "fell": false})
			dur = (n - 1) * iv + 0.55 + 1.0
		"wall":
			var n: int = int(s.get("walls", 2)) + ph; var iv := 1.35 - ph * 0.15
			for i in n:
				walls.append({"t0": 0.2 + i * iv, "go": false})
			dur = 0.2 + (n - 1) * iv + 1.6
		"spiral":
			arms = int(s.get("arms", 3)) + (1 if ph >= 2 else 0); w = (1.0 if randf() < 0.5 else -1.0) * (2.0 + ph * 0.3); a = randf() * TAU
			dur = 2.6 + ph * 0.4
		"rings":
			var n: int = int(s.get("rings", 3)) + ph; var iv := 0.85 - ph * 0.1
			var ga := atan2(p.cy - _c().y, p.cx - _c().x) + (1.0 if randf() < 0.5 else -1.0) * 0.9
			for i in n:
				rings.append({"t0": i * iv, "gap": ga, "go": false}); ga += (1.0 if randf() < 0.5 else -1.0) * randf_range(0.8, 1.3)
			dur = (n - 1) * iv + 2.4
		"grid":
			var n: int = int(s.get("cycles", 3)) + ph; var wn := 0.62 - ph * 0.07; var fi := 0.36
			for k in range(-6, 7):
				var x := roundf(p.cx + k * 44)
				if x > x0 + 10 and x < x1 - 10:
					secs.append({"x": x, "k": k})
			for i in n:
				cycles.append({"t0": i * (wn + fi), "warn": wn, "fire": fi, "set": i % 2, "boom": false, "id": 0})
			dur = n * (wn + fi) + 0.3

func _c() -> Vector2:
	if src != null and is_instance_valid(src):
		return Vector2(src.cx, src.cy)
	return pos

func _dmg() -> float:
	return float(spec.get("dmg", 14)) * dmg_scale

func _view() -> Rect2:
	var c: Vector2 = world.cam.get_screen_center_position()
	return Rect2(c - Vector2(330, 190), Vector2(660, 380))

func _shot(o: Dictionary) -> void:
	var d := {"parryable": false, "solid": false, "life": 4.0, "dmg": _dmg(), "color": spec.get("color", Color.WHITE)}
	d.merge(o, true)
	world.spawn_projectile(d)

func tick(dt: float) -> void:
	t += dt
	attack_boxes.clear()
	pos = _c()
	var p = world.player
	var V := _view()
	match String(spec["type"]):
		"rain":
			warn_xs = []
			for wv in waves:
				if t < wv["t0"]:
					continue
				if wv["xs"].is_empty():
					var gx := clampf(p.cx + randf_range(-80, 80), V.position.x + 50, V.end.x - 50)
					var x := V.position.x + 12
					while x < V.end.x - 6:
						if absf(x - gx) > 36:
							wv["xs"].append(roundf(x))
						x += 30
					world.audio.sfx("danger_tell", 0.35)
				if t < wv["t0"] + wv["warn"]:
					warn_xs = wv["xs"]; continue
				if not wv["fell"]:
					wv["fell"] = true
					for x in wv["xs"]:
						_shot({"pos": Vector2(x, V.position.y - 10 + randf_range(-10, 0)), "vel": Vector2(0, 430), "size": Vector2(10, 14), "kind": String(spec.get("kind", "clod")), "solid": true})
					world.audio.sfx("whip", 0.35)
		"wall":
			for wl in walls:
				if t < wl["t0"] or wl["go"]:
					continue
				wl["go"] = true
				var from_l: bool = (walls.find(wl) + (0 if p.cx > V.get_center().x else 1)) % 2 == 0
				var low := randf() < 0.5
				var g0 := floor_y - 46 if low else floor_y - 104
				var g1 := floor_y if low else floor_y - 52
				var sp := 200.0 + ph * 20.0
				var y := floor_y - 6
				while y > floor_y - 196:
					if not (y > g0 - 4 and y < g1 + 4):
						_shot({"pos": Vector2(V.position.x - 10 if from_l else V.end.x + 10, y), "vel": Vector2((1 if from_l else -1) * sp, 0), "size": Vector2(10, 10),
							"kind": String(spec.get("kind", "fire")), "life": (V.size.x + 40) / sp + 0.3})
					y -= 13
				world.audio.sfx("wind", 0.5)
		"spiral":
			a += w * dt; next -= dt
			if t > 1.4 and ph >= 1 and not has_meta("flip"):
				set_meta("flip", true); w = -w
			if next <= 0:
				next = 0.12 - ph * 0.015
				for i in arms:
					var an := a + i * TAU / arms
					_shot({"pos": _c(), "vel": Vector2(cos(an), sin(an)) * 125.0, "size": Vector2(8, 8), "kind": String(spec.get("kind", "scale")), "life": 3.6})
		"rings":
			for rg in rings:
				if t < rg["t0"] or rg["go"]:
					continue
				rg["go"] = true
				live_rings.append({"o": _c(), "r": 14.0, "speed": 165.0 + ph * 15.0, "max": 460.0, "gap": rg["gap"], "gw": 1.05 - ph * 0.1, "id": Actor.new_attack_id()})
				world.audio.sfx(String(spec.get("sfx", "bell_small")), 0.5)
		"grid":
			warn_xs = []; fire_xs = []
			for c in cycles:
				var tt: float = t - c["t0"]
				if tt < 0 or tt > c["warn"] + c["fire"]:
					continue
				var xs: Array = []
				for q in secs:
					if absi(q["k"]) % 2 == c["set"]:
						xs.append(q["x"])
				if tt < c["warn"]:
					warn_xs = xs; continue
				if not c["boom"]:
					c["boom"] = true; c["id"] = Actor.new_attack_id()
					world.audio.sfx("light" if spec.get("light", false) else "fire", 0.6); world.shake(0.2)
				fire_xs = xs; fire_k = (tt - c["warn"]) / c["fire"]
				for x in xs:
					attack_boxes.append({"rect": Rect2(x - 16, floor_y - 92, 32, 92), "dmg": _dmg(), "id": c["id"], "unblockable": true, "parryable": false, "src": self})
	# anéis vivos
	var H: float = world.room.size_px().y
	for g in live_rings:
		g["r"] += g["speed"] * dt
		var n := maxi(16, int(round(g["r"] / 7.0)))
		for i in n:
			var an := float(i) / n * TAU
			if absf(atan2(sin(an - g["gap"]), cos(an - g["gap"]))) < g["gw"] / 2.0:
				continue
			var q: Vector2 = g["o"] + Vector2(cos(an), sin(an)) * g["r"]
			if q.y < 0 or q.y > H:
				continue
			attack_boxes.append({"rect": Rect2(q.x - 5, q.y - 5, 10, 10), "dmg": _dmg(), "id": g["id"], "unblockable": true, "parryable": false, "src": self})
	live_rings = live_rings.filter(func(g): return g["r"] < g["max"])
	if t >= dur and live_rings.is_empty():
		done = true
		queue_free()

func on_hit(_b: Dictionary) -> bool:
	return false

func _process(_d: float) -> void:
	position = Vector2.ZERO
	queue_redraw()

func _draw() -> void:
	var col: Color = spec.get("color", Color.WHITE)
	# avisos: linhas finas por onde vai cair / rebentar
	for x in warn_xs:
		if String(spec["type"]) == "rain":
			draw_line(Vector2(x, _view().position.y), Vector2(x, floor_y), Color(col, 0.22), 1.0)
		var fk := 0.55 + 0.35 * sin(t * 20)
		draw_rect(Rect2(x - 11, floor_y - 3, 22, 3), Color(col, fk))
		draw_rect(Rect2(x - 7, floor_y - 2, 14, 1), Color(1, 1, 0.9, fk))
		if randf() < 0.3:
			world.fx.emit({"x": x + randf_range(-8, 8), "y": floor_y - 2, "vy": -40, "life": 0.4, "size": 1.4, "color": col, "add": true})
	# colunas a rebentar (grelha)
	if not fire_xs.is_empty():
		var h := 96.0 * minf(1.0, fire_k * 5.0) * (maxf(0.0, 1.0 - (fire_k - 0.7) / 0.3) if fire_k > 0.7 else 1.0)
		for x in fire_xs:
			if spec.get("thorn", false):
				for dx in [-8.0, 0.0, 8.0]:
					draw_colored_polygon(PackedVector2Array([Vector2(x + dx - 5, floor_y), Vector2(x + dx, floor_y - h * (0.75 if dx != 0 else 1.0)), Vector2(x + dx + 5, floor_y)]), Color(col, 0.85))
			else:
				# labareda: forma afunilada a tremer, com o miolo claro
				for layer in 3:
					var ww: float = [13.0, 8.0, 3.5][layer]
					var hh: float = h * [1.0, 0.82, 0.62][layer]
					var c2: Color = [Color(col, 0.45), Color(col.lightened(0.35), 0.7), Color(1, 1, 0.95, 0.85)][layer]
					var pts := PackedVector2Array()
					for i in 9:
						var k := i / 8.0
						var wob := sin(t * 24.0 + x * 0.3 + k * 6.0) * 2.0 * k
						pts.append(Vector2(x - ww * (1.0 - k * k) + wob, floor_y - hh * k))
					for i in range(8, -1, -1):
						var k := i / 8.0
						var wob := sin(t * 24.0 + x * 0.3 + k * 6.0) * 2.0 * k
						pts.append(Vector2(x + ww * (1.0 - k * k) + wob, floor_y - hh * k))
					draw_colored_polygon(pts, c2)
	for g in live_rings:
		var k: float = 1.0 - g["r"] / g["max"]
		var a0: float = g["gap"] + g["gw"] / 2.0
		var a1: float = g["gap"] - g["gw"] / 2.0 + TAU
		draw_arc(g["o"], maxf(1.0, g["r"] - 5), a0, a1, 48, Color(col, 0.32 * k), 9.0)
		draw_arc(g["o"], g["r"], a0, a1, 48, Color(col.lightened(0.2), 0.75 * k), 2.6)
