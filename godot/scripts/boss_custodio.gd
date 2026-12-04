extends "res://scripts/boss.gd"
## O CUSTÓDIO DE OURO (porte de js/game/bosses3.js) — chefe opcional da Cúpula, todo ele luz: as armas atravessam-no.
## Só o fere o PARRY (a luz do golpe volta-se contra ele) e a luz devolvida (lâminas de ouro e esferas aparadas).
## Raios de sol a girar, lâminas de ouro, golpe de luz ao teu lado, colunas de luz, erupção de esferas e eclipse.

var beams: Array = []      # {ang, sp, t, warn, life, id}
var pillars: Array = []    # {x, t, delay, id, boom}
var glow_k := 0.0
var glint_t := 0.0
var eclipse := 0.0
var combo := 0
var smite_side := 0
var seq: Array = []
var hints := {}
var base_mod := Color.WHITE

func _def() -> Dictionary:
	return {"w": 44, "h": 44, "hp": 1500, "music": "b_custodio", "phases": [0.66, 0.33], "flying": true, "center": true, "parry_stagger": 0.0, "eye": Color("#ffe4a0"),
		"anim_map": {"rays": "atk_charge", "burst": "atk_charge", "blink": "atk_blink", "blades": "atk_cast", "pillars": "atk_cast", "smite": "atk_cast", "eclipse": "atk_charge"},
		"attacks": {
			"rays": {"wind": 0.4, "act": 3.0, "rec": 0.5, "tell": "red"},
			"blades": {"wind": 0.45, "act": 0.7, "rec": 0.4, "tell": "white"},
			"smite": {"wind": 0.46, "act": 0.12, "rec": 0.3, "dmg": 20, "tell": "white", "sfx": "swing_royal", "hb": [0, -50, 66, 96], "centered_y": true},
			"pillars": {"wind": 0.4, "act": 1.4, "rec": 0.45, "tell": "", "sfx": "light"},
			"burst": {"wind": 0.7, "act": 0.25, "rec": 0.55, "tell": "red"},
			"eclipse": {"wind": 0.6, "act": 0.2, "rec": 0.2, "tell": ""},
			"blink": {"wind": 0.25, "act": 0.3, "rec": 0.2, "tell": ""},
		}}

func _hint(k: String) -> void:
	if not hints.has(k):
		hints[k] = true; world.toast(Data.t(k))

func repel_r() -> float:
	return 0.0

func attack(nm: String) -> void:
	super.attack(nm)
	match nm:
		"smite":
			_beside()
		"eclipse":
			world.audio.sfx("eclipse"); glow_k = 1.5
		"rays", "burst":
			world.audio.sfx("laser_charge", 0.8)

func _beside() -> void:
	var x0: float = arena["x0"] + 4; var x1: float = arena["x1"] - size.x - 4
	smite_side = -smite_side if smite_side != 0 else (1 if randf() < 0.5 else -1)
	var at := func(s: int) -> float: return player.cx + s * 54 - size.x / 2.0
	if at.call(smite_side) < x0 or at.call(smite_side) > x1:
		smite_side = -smite_side
	world.fx.burst(Vector2(cx, cy), 18, Color("#ffe8a0"), 120.0, true)
	pos = Vector2(clampf(at.call(smite_side), x0, x1), player.bottom - size.y - 4); vel = Vector2.ZERO
	_keep_above_floor()
	facing = 1 if player.cx > cx else -1; glint_t = 0.22
	world.fx.burst(Vector2(cx, cy), 18, Color("#ffe8a0"), 120.0, true); world.audio.sfx("chime", 0.55)

func _blades(n: int, spread: float) -> void:
	var base := atan2(player.cy - cy, player.cx - cx)
	for i in n:
		var a := base + (i - (n - 1) / 2.0) * spread
		var sp := 210.0 + (i % 2) * 30.0 + phase * 20.0
		world.spawn_projectile({"pos": Vector2(cx + cos(a) * 30, cy + sin(a) * 30), "vel": Vector2(cos(a), sin(a)) * sp, "size": Vector2(12, 12), "dmg": 16.0,
			"kind": "bolt", "color": Color("#ffd870"), "life": 4.0, "solid": false, "reflectable": true, "homing": 0.6})
	world.audio.sfx("chime", 0.5)

## o desenho (o pé do ostensório) desce bem abaixo da caixa: nunca deixa a arte entrar pelo chão
var _art_below := -1.0
func _keep_above_floor() -> void:
	if _art_below < 0:
		_art_below = 0.0
		if not sh.is_empty():
			for fr in sh["meta"]["frames"]:
				if fr.get("oy") != null:
					_art_below = maxf(_art_below, Data.frame_rect(sh, fr).end.y * bulk)
	var lim: float = arena["floor"] - _art_below - size.y / 2.0 - 2.0
	if pos.y > lim:
		pos.y = lim; vel.y = minf(vel.y, 0.0)

func _think_boss(dt: float) -> void:
	_keep_above_floor()
	if glint_t > 0:
		glint_t -= dt
	if eclipse > 0:
		eclipse -= dt
	_tick_fx(dt)
	if not atk.is_empty():
		return
	face()
	var tx := clampf(player.cx + sin(t * 0.7) * 90.0, arena["x0"] + 40, arena["x1"] - 40)
	var ty: float = arena["floor"] - 140.0 + sin(t * 1.3) * 18.0
	fly_to(Vector2(tx, ty), 130.0 + phase * 35.0, dt)
	if randf() < 0.5:
		world.fx.emit({"x": cx + randf_range(-24, 24), "y": cy + randf_range(-24, 24), "vx": randf_range(-10, 10), "vy": randf_range(-20, 0), "life": 0.8, "size": randf_range(0.8, 1.6), "color": Color("#ffe8a0"), "add": true})
	if cool > 0:
		return
	if seq.is_empty():
		var a: Array = ["smite", "rays", "blades", "smite", "eclipse", "burst", "pillars", "smite"] if phase >= 2 else (
			["smite", "rays", "blades", "pillars", "smite", "eclipse", "burst", "blink"] if phase > 0 else ["smite", "blades", "rays", "pillars", "smite", "burst", "blink"])
		a.shuffle(); seq = a
	var nx: String = seq.pop_front()
	if eclipse > 0 and nx in ["rays", "pillars", "blink"]:
		seq.append(nx); nx = "smite" if randf() < 0.6 else "blades"
	if nx == "smite":
		combo = 2 if phase >= 2 else (1 if phase > 0 else 0)
	attack(nx)

func _act(nm: String, _s: Dictionary) -> void:
	match nm:
		"rays":
			var n := 4 + phase * 2
			var dir := 1.0 if randf() < 0.5 else -1.0
			var off := randf() * TAU
			for i in n:
				beams.append({"ang": off + float(i) / n * TAU, "sp": (0.6 + phase * 0.14) * dir, "t": 0.0, "warn": 0.85, "life": 2.2, "id": Actor.new_attack_id()})
			vel = Vector2.ZERO
			_hint("tip_custodio_rays")
		"pillars":
			var n := 3 + phase
			var d := float(player.facing)
			for i in n:
				var x := clampf(player.cx + (i - 0.5) * d * 46.0 + randf_range(-10, 10), arena["x0"] + 20, arena["x1"] - 20)
				pillars.append({"x": x, "t": 0.0, "delay": 0.7 + i * 0.3, "id": Actor.new_attack_id(), "boom": false})
		"burst":
			var n := 18 + phase * 6
			var off := randf()
			for i in n:
				var a := (i + off) / n * TAU
				world.spawn_projectile({"pos": Vector2(cx, cy), "vel": Vector2(cos(a), sin(a)) * 150.0, "size": Vector2(12, 12), "dmg": 15.0, "kind": "light",
					"color": Color("#fff0c0"), "life": 5.0, "solid": true, "reflectable": true})
			world.audio.sfx("laser_fire", 0.9); world.flash_screen(Color("#fff4d0"), 0.25); world.shake(0.4); glow_k = 0.0
		"eclipse":
			eclipse = 5.2 if phase >= 2 else 4.2; combo = 3 if phase >= 2 else 2; glow_k = 0.0
			_hint("tip_custodio_eclipse")
		"blink":
			world.fx.burst(Vector2(cx, cy), 24, Color("#ffe8a0"), 120.0, true)
			var x0: float = arena["x0"] + 60; var x1: float = arena["x1"] - 60
			var x := randf_range(x0, x1)
			if absf(x - player.cx) < 140:
				x = x1 - randf_range(0, 80) if player.cx < (x0 + x1) / 2 else x0 + randf_range(0, 80)
			pos = Vector2(x - size.x / 2.0, arena["floor"] - randf_range(120, 170) - size.y / 2.0); vel = Vector2.ZERO; glint_t = 0.5
			world.audio.sfx("chime", 0.6); world.fx.burst(Vector2(cx, cy), 24, Color("#ffe8a0"), 120.0, true)

func _dur(nm: String, _s: Dictionary, _dt: float) -> void:
	match nm:
		"rays":
			vel *= 0.9; glow_k = 1.0
			if phase >= 2 and not atk.has("bl") and atk["t"] > 1.2:
				atk["bl"] = true; _blades(3, 0.2)
		"blades":
			var k := int(floor(atk["t"] / 0.28))
			if k != atk.get("k", -1) and k < 3:
				atk["k"] = k; _blades(3 + phase, 0.18)
		"burst":
			if atk["phase"] == "wind":
				glow_k = minf(2.0, glow_k + 0.03)

func _on_end(nm: String) -> void:
	super._on_end(nm)
	match nm:
		"rays":
			glow_k = 0.0
		"blades":
			_hint("tip_custodio_blades")
		"smite":
			if combo > 0:
				combo -= 1; attack("smite")
		"eclipse":
			attack("smite")

func _tick_fx(dt: float) -> void:
	var W: float = world.room.size_px().x
	for b in beams:
		b["t"] += dt
		if b["t"] < b["warn"]:
			continue
		if not b.get("snd", false):   # o feixe acende: disparo + zumbido do raio (um som para todos os raios do mesmo golpe)
			b["snd"] = true
			if not beams[0].get("snd_main", false):
				beams[0]["snd_main"] = true; world.audio.sfx("laser_fire", 0.9); world.audio.sfx("laser_beam", 0.55)
		b["ang"] += b["sp"] * dt
		var c := Vector2(cos(b["ang"]), sin(b["ang"]))
		var d := 26.0
		while d < 640.0:
			var p := Vector2(cx, cy) + c * d
			if world.room.solid_at(p):
				break
			attack_boxes.append({"rect": Rect2(p.x - 6, p.y - 6, 12, 12), "dmg": 20.0, "id": b["id"], "unblockable": true, "parryable": false, "src": self})
			d += 12.0
	beams = beams.filter(func(b): return b["t"] < b["warn"] + b["life"] and not dead)
	for p in pillars:
		p["t"] += dt
		if p["t"] >= p["delay"] and p["t"] < p["delay"] + 0.45:
			if not p["boom"]:
				p["boom"] = true; world.audio.sfx("laser_fire", 0.6); world.shake(0.25)
				world.fx.burst(Vector2(p["x"], arena["floor"] - 2), 18, Color("#fff0c0"), 160.0, true)
			attack_boxes.append({"rect": Rect2(p["x"] - 15, 0, 30, arena["floor"]), "dmg": 22.0, "id": p["id"], "unblockable": true, "parryable": false, "src": self})
	pillars = pillars.filter(func(p): return p["t"] < p["delay"] + 0.85)
	# eclipse: a cúpula escurece
	var want := 0.82 if eclipse > 0 else 0.0
	var cur: float = get_meta("dark", 0.0)
	cur = move_toward(cur, want, dt * 2.2)
	set_meta("dark", cur)
	if cur > 0.001 or want > 0:
		if base_mod == Color.WHITE and cur < 0.05:
			base_mod = world.modulate_node.color
		world.modulate_node.color = base_mod.lerp(Color(0.05, 0.04, 0.07), cur)
	elif base_mod != Color.WHITE:
		world.modulate_node.color = base_mod; base_mod = Color.WHITE
	if W < 0:
		pass

## todo luz: as armas atravessam-no; só a luz devolvida o fere
func _hit_boss(b: Dictionary) -> Variant:
	if b.get("kind", "") == "reflect":
		var b2 := b.duplicate(); b2["dmg"] = b["dmg"] * 2.2
		world.audio.sfx("choir_hit", 0.6)
		return on_hit_raw(b2)
	world.audio.sfx("light", 0.35)
	world.fx.burst(Vector2(cx, cy), 6, Color("#fff0c0"), 70.0, true)
	if t - float(hints.get("pass_t", -99.0)) > 9.0:
		hints["pass_t"] = t; world.toast(Data.t("tip_custodio_parry"))
	return false

## o PARRY fere-o: a luz do golpe volta-se contra ele (não fica atordoado)
func _parried() -> bool:
	var dmg := max_hp * (0.045 if phase >= 2 else 0.05)
	hp -= dmg; flash = 0.22; last_hit_t = 0.0; vel.x = -facing * 140.0
	world.audio.sfx("choir_hit"); world.audio.sfx("boss_hit", 0.7); world.flash_screen(Color("#fff6e0"), 0.28); world.shake(0.35)
	world.fx.flare(cx, cy, 74, Color8(255, 244, 210), 0.4)
	if hp <= 0:
		die()
	return true

func _on_phase(_p: int) -> void:
	world.audio.sfx("choir_hit"); world.flash_screen(Color("#fff4d0"), 0.3)
	atk = {}; attack("eclipse" if phase >= 2 else "burst")

func _process(delta: float) -> void:
	super._process(delta)
	if glint_t > 0:
		modulate.a = maxf(0.0, 1.0 - glint_t * 1.6)
	elif not dead:
		modulate.a = 1.0

func _draw() -> void:
	super._draw()
	if dead:
		return
	var o := Vector2(cx, cy) - position
	for b in beams:
		var c := Vector2(cos(b["ang"]), sin(b["ang"]))
		if b["t"] < b["warn"]:
			var k: float = b["t"] / b["warn"]
			draw_dashed_line(o + c * 26, o + c * 640, Color(1, 0.92, 0.67, 0.2 + k * 0.4), 1.0, 6.0)
		else:
			var k := minf(1.0, (b["t"] - b["warn"]) / 0.12) * minf(1.0, (b["warn"] + b["life"] - b["t"]) / 0.2)
			# raio em píxeis: degraus quadrados ao longo da linha (sem traço liso)
			if k > 0.5:
				_pix_beam(self, o, c, 640.0, 5.0, Color(1, 0.98, 0.88))
			_pix_beam(self, o, c, 640.0, 3.0 if k > 0.5 else 2.0, Color(1, 1, 1))
	for p in pillars:
		var x: float = p["x"] - position.x
		var fl: float = arena["floor"] - position.y
		if p["t"] < p["delay"]:
			var k: float = p["t"] / p["delay"]
			draw_rect(Rect2(x - 12, -position.y, 24, arena["floor"]), Color(1, 0.94, 0.78, 0.08 + 0.12 * k))
			draw_arc(Vector2(x, fl - 1), 16.0 * (1.4 - k * 0.4), 0, TAU, 24, Color(1, 0.9, 0.63, 0.3 + 0.5 * k), 1.4)
		else:
			var k := 1.0 if p["t"] < p["delay"] + 0.45 else maxf(0.0, 1.0 - (p["t"] - p["delay"] - 0.45) / 0.4)
			draw_rect(Rect2(x - 18, -position.y, 36, arena["floor"]), Color(1, 0.85, 0.45, 0.3 * k))
			draw_rect(Rect2(x - 8, -position.y, 16, arena["floor"]), Color(1, 0.98, 0.9, 0.9 * k))
	# lâmina de luz do golpe
	if not atk.is_empty() and atk["name"] == "smite":
		var s: Dictionary = atk["s"]
		var k: float = minf(1.0, atk["t"] / s["wind"]) if atk["phase"] == "wind" else (1.0 if atk["phase"] == "act" else maxf(0.0, 1.0 - atk["t"] / s["rec"]))
		if atk["phase"] == "wind":
			var ang := -PI / 2 + facing * (0.3 + 0.9 * k)
			var L := 18.0 + 30.0 * k
			var bp := o + Vector2(cos(ang), sin(ang)) * 8
			draw_line(bp, bp + Vector2(cos(ang), sin(ang)) * L, Color(1, 0.93, 0.67, 0.5 + 0.4 * k), 4.0)
			draw_line(bp, bp + Vector2(cos(ang), sin(ang)) * L, Color(1, 1, 0.98, 0.9), 1.4)
		else:
			var a0 := -1.4 if facing > 0 else PI + 1.4
			var a1 := 0.9 if facing > 0 else PI - 0.9
			draw_arc(o, 40, minf(a0, a1), maxf(a0, a1), 20, Color(1, 0.94, 0.75, 0.8 * k), 9.0 * k + 0.1)


## brilho aditivo dos raios e colunas de luz: halo largo que tremeluz e faíscas ao longo
func _draw_add() -> void:
	super._draw_add()
	if dead:
		return
	var o := Vector2(cx, cy) - position
	var fl := 0.85 + 0.15 * sin(t * 40.0)
	for b in beams:
		if b["t"] < b["warn"]:
			continue
		var k := minf(1.0, (b["t"] - b["warn"]) / 0.12) * minf(1.0, (b["warn"] + b["life"] - b["t"]) / 0.2)
		var c := Vector2(cos(b["ang"]), sin(b["ang"]))
		_pix_beam(fx_add, o, c, 640.0, 14.0, Color(1, 0.55, 0.18, 0.22 * k * fl), 14.0)
		_pix_beam(fx_add, o, c, 640.0, 8.0, Color(1, 0.8, 0.4, 0.3 * k * fl), 8.0)
		_glow((o + c * 24).round(), 16.0, Color(1, 0.9, 0.6, 0.8 * k))
		for i in 4:
			var d := randf_range(40, 600)
			var q: Vector2 = (o + c * d + Vector2(-c.y, c.x) * randf_range(-8, 8)).round()
			fx_add.draw_rect(Rect2(q, Vector2(2, 2)), Color(1, 1, 0.85, 0.9 * k))
	for p in pillars:
		if p["t"] < p["delay"]:
			continue
		var k := 1.0 if p["t"] < p["delay"] + 0.45 else maxf(0.0, 1.0 - (p["t"] - p["delay"] - 0.45) / 0.4)
		var x: float = p["x"] - position.x
		var fy: float = arena["floor"] - position.y
		x = roundf(x)
		fx_add.draw_rect(Rect2(x - 28, -position.y, 56, arena["floor"]), Color(1, 0.6, 0.2, 0.1 * k * fl))
		fx_add.draw_rect(Rect2(x - 22, -position.y, 4, arena["floor"]), Color(1, 0.85, 0.5, 0.25 * k))
		fx_add.draw_rect(Rect2(x + 18, -position.y, 4, arena["floor"]), Color(1, 0.85, 0.5, 0.25 * k))
		_glow(Vector2(x, roundf(fy) - 4), 32.0, Color(1, 0.85, 0.5, 0.6 * k))
		for i in 3:
			fx_add.draw_rect(Rect2(Vector2(x + randi_range(-10, 10), roundf(fy) - randi_range(0, 300)), Vector2(2, 2)), Color(1, 1, 0.9, 0.9 * k))


## linha em degraus de píxeis (passo = largura quando é aditiva, para não somar brilho)
func _pix_beam(ci: CanvasItem, o: Vector2, c: Vector2, ln: float, w: float, col: Color, step := 2.0) -> void:
	var d := 22.0
	var hw := Vector2(w, w) / 2.0
	while d < ln:
		var p: Vector2 = (o + c * d).round()
		ci.draw_rect(Rect2(p - hw, Vector2(w, w)), col)
		d += step * maxf(absf(c.x), absf(c.y)) if step > 2.0 else step
