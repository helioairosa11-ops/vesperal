extends "res://scripts/boss.gd"
## CORVIN, O MENESTREL (porte de js/game/bosses2.js). Toca do alto dos balcões no compasso da música (120 BPM):
## notas apontadas (devolvem-se com o parry ou cortam-se), ondas no chão e chuva de notas. De tempos a tempos
## salta cá abaixo, crava o alaúde no chão (ondas de choque) e fica tonto; luta então cá em baixo até voltar a subir.

const PATTERNS := ["n.......w...n...", "n...n...w...r...", "n.n.w...n.r...j."]
const BPM := 120.0
var perches: Array = []
var perch_i := 1
var mode := "perch"
var perch_t := 0.0
var ground_t := 0.0
var groggy := 0.0
var hits_here := 0
var near_t := 0.0
var strum := 0.0
var beat_t := 0.0
var last_beat := -1
var beat_anim := {}
var dv := {}
var hint_groggy := false
var hint_climb := -99.0

func _def() -> Dictionary:
	return {"w": 22, "h": 62, "hp": 1000, "music": "b_corvin", "phases": [0.6, 0.3], "eye": Color("#ffd070"),
		"anim_map": {"strike2": "atk_strike"}, "art_smear": true,
		"attacks": {
			"strike": {"wind": 0.3, "act": 0.14, "rec": 0.35, "dmg": 18, "tell": "white", "sfx": "lute_strike", "hb": [2, 8, 46, 44], "lunge": 90.0},
			"strike2": {"wind": 0.26, "act": 0.14, "rec": 0.45, "dmg": 18, "tell": "white", "sfx": "lute_strike2", "hb": [0, 20, 52, 30], "lunge": 120.0},
			"dive": {"wind": 0.55, "act": 0.62, "rec": 0.2, "tell": "red", "sfx": "lute_dive"},
			"spin": {"wind": 0.5, "act": 0.55, "rec": 0.5, "tell": "red", "sfx": "lute_spin"},
			"fan": {"wind": 0.4, "act": 0.12, "rec": 0.5, "tell": ""},
			# Dança do Corvo: três saltinhos, cada um com um corte do alaúde
			"dance": {"anim": "strike", "wind": 0.24, "act": 0.14, "rec": 0.1, "dmg": 15, "tell": "white", "sfx": "lute_strike", "hb": [0, 8, 46, 40], "lunge": 170.0, "next": "dance2"},
			"dance2": {"anim": "strike", "wind": 0.16, "act": 0.14, "rec": 0.1, "dmg": 15, "tell": "white", "sfx": "lute_strike2", "hb": [0, 8, 46, 40], "lunge": 170.0, "next": "dance3"},
			"dance3": {"anim": "strike", "wind": 0.2, "act": 0.16, "rec": 0.55, "dmg": 20, "tell": "red", "sfx": "lute_dive", "hb": [0, 0, 52, 50], "lunge": 190.0},
			# Balada Fúnebre: cordas de luz esticam-se pelo chão; quem lá estiver quando vibram leva
			"ballad": {"anim": "fan", "wind": 0.5, "act": 1.9, "rec": 0.4, "tell": "", "sfx": "chime"},
			# 2.ª fase: parte o alaúde no joelho e fica com o braço do alaúde como lança
			"transform": {"anim": "strike", "wind": 0.7, "act": 0.4, "rec": 0.6, "tell": "", "sfx": "crush"},
			# Lança (2.ª fase): estocada longa com o braço do alaúde
			"lance": {"anim": "strike2", "wind": 0.4, "act": 0.16, "rec": 0.45, "dmg": 20, "tell": "white", "sfx": "lute_strike2", "hb": [0, 22, 78, 16], "lunge": 230.0},
		}}

func _init_boss() -> void:
	super._init_boss()
	var pr: Array = spawn_d.get("perches", [[2, 8, 10], [28, 35, 8], [55, 61, 10]])
	for q in pr:
		perches.append({"x0": float(q[0]) * Data.TILE, "x1": float(q[1] + 1) * Data.TILE, "y": float(q[2]) * Data.TILE})
	perch_i = mini(1, perches.size() - 1)

func _perch() -> Dictionary:
	return perches[perch_i]

func _on_perch(a) -> bool:
	var P := _perch()
	return a.bottom <= P["y"] + 6 and a.bottom >= P["y"] - 60 and a.cx >= P["x0"] - 24 and a.cx <= P["x1"] + 24

func _note(o: Dictionary) -> void:
	var d := {"size": Vector2(10, 10), "dmg": 13.0, "kind": "note", "color": [Color("#ffd070"), Color("#ff9070"), Color("#c0a0ff")].pick_random(),
		"life": 5.0, "solid": false, "breakable": true, "reflectable": true}
	d.merge(o, true)
	world.spawn_projectile(d)

func _leap() -> void:
	var best := -1; var bd := -1.0
	for i in perches.size():
		if i == perch_i and mode == "perch":
			continue
		var P: Dictionary = perches[i]
		var d := absf((P["x0"] + P["x1"]) / 2.0 - player.cx)
		if d > bd:
			bd = d; best = i
	if best < 0:
		return
	world.fx.burst(Vector2(cx, cy), 18, Color("#ffe0a0"), 110.0, true); world.audio.sfx("chime", 0.6)
	perch_i = best
	var P: Dictionary = perches[best]
	pos = Vector2((P["x0"] + P["x1"]) / 2.0 - size.x / 2.0, P["y"] - size.y); vel = Vector2.ZERO
	hits_here = 0; near_t = 0.0; mode = "perch"; perch_t = 0.0; atk = {}
	world.fx.burst(Vector2(cx, cy), 18, Color("#ffe0a0"), 110.0, true)
	beat_anim = {"anim": "bow", "t": 0.0, "d": 0.35}

func _think_boss(dt: float) -> void:
	strum = maxf(0.0, strum - dt * 4.0)
	if not beat_anim.is_empty():
		beat_anim["t"] += dt
		if beat_anim["t"] > beat_anim["d"]:
			beat_anim = {}
	if groggy > 0:
		groggy -= dt; vel.x = move_toward(vel.x, 0, 600 * dt); return
	if mode == "dive":
		return
	if mode == "ground":
		_ground(dt); return
	# ---- no balcão ----
	beat_t += dt
	var beat := int(floor(beat_t * BPM / 60.0))
	var P := _perch()
	pos.x = clampf(pos.x, P["x0"] + 6 - size.x / 2.0, P["x1"] - 6 - size.x / 2.0)
	if bottom > P["y"] + 30:
		pos = Vector2((P["x0"] + P["x1"]) / 2.0 - size.x / 2.0, P["y"] - size.y); vel.y = 0
	var near := _on_perch(player)
	near_t = near_t + dt if near else maxf(0.0, near_t - dt * 0.5)
	perch_t += dt
	if atk.is_empty() and not near and perch_t > (5.0 if phase >= 2 else (6.0 if phase > 0 else 7.0)):
		attack("dive"); return
	if beat != last_beat:
		last_beat = beat
		var pat: String = PATTERNS[mini(phase, 2)]
		var c := pat[beat % 16]
		if near and (c == "n" or c == "r") and beat % 2 == 0:
			c = "d"
		strum = 1.0
		face()
		match c:
			"n":
				var a := atan2(player.cy - cy + 4, player.cx - cx)
				var L = _pt(current_frame(), "lute")
				var o: Vector2 = (position + L) if L != null else Vector2(cx + facing * 10, cy - 6)
				_note({"pos": o, "vel": Vector2(cos(a), sin(a)) * 190.0})
				world.audio.sfx("note", 0.7)
			"w":
				for sx in [-1, 1]:
					world.spawn_projectile({"pos": Vector2(world.room.size_px().x / 2.0, arena["floor"] - 10), "vel": Vector2(sx * 220, 0), "size": Vector2(12, 22),
						"dmg": 14.0, "kind": "wave", "color": Color("#ffe0a0"), "life": 3.0, "solid": true, "parryable": false})
				world.audio.sfx("bell_small"); beat_anim = {"anim": "heel", "t": 0.0, "d": 0.3}
			"r":
				for i in 4:
					_note({"pos": Vector2(clampf(player.cx + (i - 1.5) * 60 + randf_range(-10, 10), 30, world.room.size_px().x - 30), world.cam.get_screen_center_position().y - 170),
						"vel": Vector2(0, 150), "color": Color("#c0a0ff")})
				beat_anim = {"anim": "flourish", "t": 0.0, "d": 0.35}
			"d":
				if atk.is_empty() and near:
					attack("strike")
			"j":
				if atk.is_empty():
					_leap()
	if not atk.is_empty():
		return
	if hits_here >= (4 if phase > 0 else 5) or near_t > (3.0 if phase > 0 else 4.0):
		_leap(); return
	vel.x = move_toward(vel.x, 0, 600 * dt)
	if near and absf(dx()) < 50 and cool <= 0:
		attack("strike")

## cá em baixo: golpes de alaúde, rodopio, leque de notas; volta a subir ao fim de algum tempo
func _ground(dt: float) -> void:
	ground_t += dt
	if not atk.is_empty():
		return
	face()
	var d := absf(dx())
	if ground_t > (5.2 if phase >= 2 else 6.5):
		_leap(); return
	if cool > 0:
		walk(facing if d > 62 else (-facing if d < 30 else 0), 100, dt); return
	var r := randf()
	if want_transform:
		want_transform = false; attack("transform"); return
	if r < 0.22:
		attack("dance" if d < 150 else "ballad"); return
	if broken and d < 110 and r < 0.5:
		attack("lance"); return
	if d < 64:
		attack("strike" if r < 0.55 else ("spin" if r < 0.8 else "fan"))
	elif d < 170:
		attack("fan" if r < 0.45 else ("spin" if r < 0.7 else "strike"))
	else:
		walk(facing, 120, dt)
		if r < 0.025:
			attack("fan")

var want_transform := false
var broken := false          # 2.ª fase: o alaúde partiu-se
var strings: Array = []      # Balada Fúnebre: {x0, x1, t}

func tick(dt: float) -> void:
	super.tick(dt)
	for st in strings:
		st["t"] += dt
		# 0,6 s de aviso, depois a corda vibra 1,2 s
		if st["t"] > 0.6 and st["t"] < 1.8:
			attack_boxes.append({"rect": Rect2(st["x0"], arena["floor"] - 8, st["x1"] - st["x0"], 8), "dmg": 12.0, "id": st["id"], "unblockable": true, "parryable": false, "src": self})
	strings = strings.filter(func(st): return st["t"] < 1.9)

func _act(nm: String, _s: Dictionary) -> void:
	match nm:
		"dance", "dance2", "dance3":
			vel.y = -170.0
		"ballad":
			# três cordas: uma debaixo de ti e duas ao lado, com espaço entre elas para pousar
			strings.clear()
			var W: float = world.room.size_px().x
			for k in [-1, 0, 1]:
				var c: float = clampf(player.cx + k * 120.0, arena["x0"] + 50, arena["x1"] - 50)
				strings.append({"x0": c - 45.0, "x1": c + 45.0, "t": 0.0, "id": Actor.new_attack_id()})
			world.audio.sfx("note")
		"transform":
			broken = true
			world.shake(0.7); world.hitstop(0.12); world.flash_screen(Color("#ffe0a0"), 0.3)
			world.audio.sfx("crush"); world.audio.sfx("lute_dive")
			for i in 30:
				world.fx.emit({"x": cx + facing * 10, "y": cy, "vx": randf_range(-160, 160), "vy": randf_range(-220, -40), "life": randf_range(0.5, 1.0), "size": randf_range(1.2, 2.6),
					"color": [Color("#7a5030"), Color("#a07040"), Color("#ffe0a0")].pick_random(), "grav": 400.0})
		"dive":
			mode = "dive"
			dv = {"x0": pos.x, "y0": pos.y, "x1": clampf(player.cx - size.x / 2 + randf_range(-30, 30), arena["x0"] + 10, arena["x1"] - size.x - 10),
				"y1": arena["floor"] - size.y, "t": 0.0, "landed": false}
		"spin":
			var n := 12 if phase > 0 else 9
			var off := randf()
			for i in n:
				var a := (i + off) / n * TAU
				_note({"pos": Vector2(cx, cy - 6), "vel": Vector2(cos(a), sin(a)) * 170.0, "life": 2.2, "solid": true})
			world.audio.sfx("note")
		"fan":
			var a0 := atan2(player.cy - cy, player.cx - cx)
			var n := 5 if phase > 0 else 3
			for i in n:
				var a := a0 + (i - (n - 1) / 2.0) * 0.2
				_note({"pos": Vector2(cx, cy - 6), "vel": Vector2(cos(a), sin(a)) * 210.0, "life": 4.0})
			world.audio.sfx("note")

func _dur(nm: String, _s: Dictionary, dt: float) -> void:
	match nm:
		"fan":
			if atk["phase"] == "wind":
				vel.x = -facing * 150.0
		"spin":
			attack_boxes.append({"rect": Rect2(cx - 30, pos.y + 6, 60, size.y - 6), "dmg": 16.0, "id": atk["id"], "unblockable": true, "parryable": false, "src": self})
		"dive":
			if dv.is_empty():
				return
			dv["t"] += dt
			var k := minf(1.0, dv["t"] / 0.55)
			pos.x = lerpf(dv["x0"], dv["x1"], k); pos.y = lerpf(dv["y0"], dv["y1"], k * k) - sin(k * PI) * 40.0; vel = Vector2.ZERO
			attack_boxes.append({"rect": Rect2(pos.x - 4, pos.y, size.x + 8, size.y), "dmg": 22.0, "id": atk["id"], "unblockable": true, "parryable": false, "src": self})
			if k >= 1 and not dv["landed"]:
				dv["landed"] = true; pos.y = dv["y1"]
				for s in [-1, 1]:
					world.spawn_projectile({"pos": Vector2(cx + s * 14, arena["floor"] - 12), "vel": Vector2(s * 250, 0), "size": Vector2(12, 22), "dmg": 16.0,
						"kind": "wave", "color": Color("#ffe0a0"), "life": 2.2, "solid": true, "parryable": false})
				world.shake(0.6); world.audio.sfx("crush"); world.audio.sfx("bell_small")
				world.fx.dust(Vector2(cx, arena["floor"] - 2), 16)
				atk["t"] = atk["s"]["act"]

func _on_end(nm: String) -> void:
	super._on_end(nm)
	match nm:
		"strike":
			if mode == "ground" and randf() < (0.7 if phase > 0 else 0.45):
				attack("strike2")
		"dive":
			dv = {}; mode = "ground"; ground_t = 0.0; groggy = 1.0 if phase >= 2 else 1.4; cool = 0.3
			world.audio.sfx("stagger"); world.fx.stun_at(cx, pos.y + 2)
			if not hint_groggy:
				hint_groggy = true; world.toast(Data.t("tip_corvin_groggy"))

func _on_phase(p: int) -> void:
	world.audio.sfx("chime")
	if p == 1:
		want_transform = true
	if mode == "perch":
		_leap()

func on_hit(b: Dictionary) -> bool:
	if not atk.is_empty() and atk["name"] == "transform":
		world.fx.block(cx - facing * 8, cy, -facing, true); return false
	return super.on_hit(b)

func damage_mult(_b: Dictionary) -> float:
	return 1.4 if groggy > 0 else 1.0

## fere-se cá em baixo, no balcão ao pé dele, ou com as notas devolvidas; do chão, a canção desvia o resto
func _hit_boss(b: Dictionary) -> Variant:
	var reflected: bool = b.get("kind", "") == "reflect"
	if mode != "perch" or (_on_perch(player) and not b.get("projectile", false)) or reflected:
		if mode == "perch":
			hits_here += 1
		return on_hit_raw(b)
	world.audio.sfx("note", 0.5); world.fx.burst(Vector2(cx, cy - 10), 8, Color("#ffe0a0"), 80.0, true)
	if t - hint_climb > 8.0:
		hint_climb = t; world.toast(Data.t("tip_corvin_climb"))
	return false

func _anim_state() -> Dictionary:
	if groggy > 0:
		return {"anim": "stagger"}
	if not atk.is_empty():
		var s: Dictionary = atk["s"]
		match atk["name"]:
			"dive":
				if atk["phase"] == "wind":
					return {"anim": "flourish", "idx": minf(4.99, atk["t"] / s["wind"] * 5.0)}
				return {"anim": "heel", "idx": minf(4.99, (dv["t"] / 0.55 if not dv.is_empty() else 1.0) * 5.0)}
			"spin":
				return {"anim": "flourish", "idx": fmod(atk["t"] * 12.0, 5.0)}
			"fan":
				if atk["phase"] == "wind":
					return {"anim": "bow", "idx": minf(4.99, atk["t"] / s["wind"] * 5.0)}
				return {"anim": "flourish", "idx": minf(4.99, atk["t"] / 0.3 * 5.0)}
	if mode != "perch":
		return {}
	if not beat_anim.is_empty() and atk.is_empty():
		return {"anim": beat_anim["anim"], "idx": minf(4.99, beat_anim["t"] / beat_anim["d"] * 5.0)}
	if atk.is_empty() and absf(vel.x) < 6:
		return {"anim": "play", "idx": minf(5.99, (1.0 - strum) * 6.0)}
	return {}

## Balada Fúnebre: corda apagada (aviso) e depois a vibrar, dourada
func _draw() -> void:
	super._draw()
	for st in strings:
		var y: float = arena["floor"] - position.y - 3.0
		var x0: float = st["x0"] - position.x
		var x1: float = st["x1"] - position.x
		if st["t"] < 0.6:
			var a: float = 0.3 + 0.5 * st["t"] / 0.6
			draw_line(Vector2(x0, y), Vector2(x1, y), Color(1, 0.88, 0.6, a), 1.0)
			draw_rect(Rect2(x0 - 1, y - 3, 2, 6), Color(0.6, 0.45, 0.3, a)); draw_rect(Rect2(x1 - 1, y - 3, 2, 6), Color(0.6, 0.45, 0.3, a))
		else:
			# vibra: onda que corre pela corda
			var n := int((x1 - x0) / 2.0)
			var prev := Vector2(x0, y)
			for i in range(1, n + 1):
				var px: float = x0 + i * 2.0
				var amp: float = 3.0 * sin(float(i) / n * PI)
				var q := Vector2(px, y + sin(t * 60.0 + i * 0.9) * amp)
				draw_line(prev, q, Color(1, 0.9, 0.55, 0.95), 1.0)
				prev = q
			draw_rect(Rect2(x0 - 1, y - 3, 2, 6), Color(0.8, 0.6, 0.35)); draw_rect(Rect2(x1 - 1, y - 3, 2, 6), Color(0.8, 0.6, 0.35))
