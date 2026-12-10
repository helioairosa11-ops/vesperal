extends "res://scripts/boss.gd"
## INQUISIDORA VAEL — subchefe da Catedral (porte de js/game/bosses.js). O mangual crava-se no chão depois
## do segundo golpe (×1,8 enquanto o arranca). Pira: dois muros de fogo fecham-se sobre ti e rebentam no meio.

var pyre := {}
var stuck_hint := false

func _def() -> Dictionary:
	return {"w": 28, "h": 62, "hp": 820, "music": "sb_vael", "phases": [0.5], "eye": Color("#ff8040"), "art_smear": true,
		"attacks": {
			# Arco Carmesim: recua a espada sobre o ombro, passo explosivo e um arco de fogo
			"flail": {"wind": 0.55, "act": 0.15, "rec": 0.5, "dmg": 18, "tell": "white", "sfx": "whip", "hb": [0, 6, 60, 30], "lunge": 120.0},
			# Juízo: corte ascendente, pirueta, salto e espada cravada no chão (fica presa)
			"flail2": {"wind": 0.28, "act": 0.13, "rec": 0.34, "dmg": 16, "tell": "white", "sfx": "whip", "hb": [-6, 10, 50, 46], "lunge": 60.0, "next": "plunge"},
			"plunge": {"wind": 0.34, "act": 0.12, "rec": 0.16, "dmg": 24, "tell": "red", "sfx": "heavy_slam", "hb": [4, 0, 46, 22], "lunge": 140.0, "next": "stuck"},
			"stuck": {"wind": 0.05, "act": 1.5, "rec": 0.42, "tell": "", "sfx": "crush"},
			# 2.ª fase — Rito do Fogo: crava a espada, a máscara racha e a lâmina pega fogo
			"transform": {"wind": 0.9, "act": 0.7, "rec": 0.5, "tell": "", "sfx": "roar"},
			# Procissão: três cortes a avançar, cada um deixa fogo no chão
			"procession": {"wind": 0.5, "act": 0.14, "rec": 0.22, "dmg": 18, "tell": "white", "sfx": "whip", "hb": [0, 6, 60, 30], "lunge": 150.0, "next": "procession2"},
			"procession2": {"anim": "procession", "wind": 0.26, "act": 0.14, "rec": 0.22, "dmg": 18, "tell": "white", "sfx": "whip", "hb": [0, 6, 60, 30], "lunge": 150.0, "next": "procession3"},
			"procession3": {"anim": "procession", "wind": 0.3, "act": 0.16, "rec": 0.6, "dmg": 24, "tell": "red", "sfx": "heavy_slam", "hb": [0, 0, 64, 34], "lunge": 170.0},
			# Auto-de-fé: ergue o candelabro e chovem brasas do teto em sítios marcados no chão
			"autodafe": {"wind": 0.7, "act": 2.0, "rec": 0.5, "tell": "", "sfx": "charge"},
			"pillars": {"wind": 0.5, "act": 1.75, "rec": 0.5, "tell": "", "sfx": "charge"},
			"smoke": {"wind": 0.4, "act": 0.5, "rec": 0.3, "tell": "", "sfx": "wind"},
			"censer": {"wind": 0.6, "act": 0.1, "rec": 0.6, "tell": "", "sfx": "swing"},
		}}

func exposed() -> bool:
	return (not atk.is_empty() and atk["name"] == "stuck") or super.exposed()

func _think_boss(dt: float) -> void:
	if not atk.is_empty():
		return
	face()
	var d := absf(dx())
	if cool > 0:
		walk(facing if d > 90 else (-facing if d < 40 else 0), 80, dt); return
	var r := randf()
	if phase > 0 and randf() < 0.45:
		# golpes só da segunda fase
		attack("procession" if d < 140 and randf() < 0.6 else "autodafe")
		return
	if d < 70:
		attack("flail2" if r < 0.38 else ("flail" if r < 0.75 else "smoke"))
	elif d < 200:
		attack("pillars" if r < 0.3 else ("censer" if r < 0.55 else ("flail2" if r < 0.75 else "smoke")))
	else:
		attack("pillars" if r < 0.5 else "smoke")

## o salto do Juízo começa na preparação (sobe com a espada erguida e cai a cravá-la)
var _hopped := false
func tick(dt: float) -> void:
	super.tick(dt)
	if dead or atk.is_empty():
		_hopped = false; return
	if atk["name"] == "plunge" and atk["phase"] == "wind" and not _hopped and on_ground:
		_hopped = true; vel.y = -170.0; vel.x = facing * 60.0
	elif atk["name"] != "plunge":
		_hopped = false

## segunda fase: em vez de saltar logo para golpes, faz o Rito do Fogo (não leva dano durante)
func _on_phase(p: int) -> void:
	if p == 1:
		atk = {}; stagger = 0.0; dazed = false
		attack("transform")

var _rain := []   # brasas marcadas no chão: {x, t}
var _rain_cd := 0.0

func _act(nm: String, _s: Dictionary) -> void:
	match nm:
		"transform":
			world.shake(0.8); world.flash_screen(Color(1, 0.6, 0.3), 0.35); world.hitstop(0.1)
			world.fx.burst(Vector2(cx, cy), 50, Color(1, 0.55, 0.2), 260.0, true)
			world.fx.ring(cx, bottom - 6, 80, 22, Color8(255, 150, 60), 0.5, 3.0)
			world.audio.sfx("explode", 0.7); world.audio.sfx("fire")
			for sd in [-1, 1]:
				fire_pool(cx + sd * 40, 36, 2.5)
		"procession", "procession2", "procession3":
			fire_pool(cx + facing * 40, 40 if nm != "procession3" else 60, 3.0)
			if nm == "procession3":
				world.shake(0.45); world.fx.rubble(cx + facing * 40, bottom - 2, 1.2, "#8a8078", facing)
				for sd in [-1, 1]:
					world.spawn_projectile({"pos": Vector2(cx + facing * 40, bottom - 10), "vel": Vector2(sd * 190.0, 0), "size": Vector2(14, 12), "dmg": 14.0, "kind": "shockwave", "color": Color("#ff7020"), "life": 1.0, "solid": false, "parryable": false, "fire": true})
		"autodafe":
			_rain = []; _rain_cd = 0.0
		"flail", "flail2":
			if phase > 0 and nm == "flail":
				# na 2.ª fase o Arco Carmesim solta uma onda de fogo pelo chão
				world.spawn_projectile({"pos": Vector2(cx + facing * 30, bottom - 12), "vel": Vector2(facing * 210.0, 0), "size": Vector2(14, 12), "dmg": 14.0, "kind": "shockwave", "color": Color("#ff7020"), "life": 1.1, "solid": false, "parryable": false, "fire": true})
			# o arco de fogo larga brasas à frente
			for i in 10:
				world.fx.burst_o(cx + facing * randf_range(10, 56), cy + randf_range(-16, 10), 1, {"vx": facing * randf_range(40, 140), "vy": randf_range(-80, -10), "life": randf_range(0.3, 0.6), "size": randf_range(1, 2.2), "color": ["#ffb040", "#ff5010", "#ffe0a0"].pick_random(), "add": true})
		"plunge":
			world.fx.rubble(cx + facing * 26, bottom - 2, 1.2, "#8a8078", facing)
			world.fx.sparks_fx(cx + facing * 26, bottom - 4, 10, facing, {"speed": 280.0})
		"stuck":
			world.shake(0.25); world.fx.dust(Vector2(cx + facing * 34, bottom - 2), 12)
			if not stuck_hint:
				stuck_hint = true; world.toast(Data.t("tip_vael_stuck"))
		"pillars":
			var x0: float = arena["x0"] + 14; var x1: float = arena["x1"] - 14
			var c := clampf(player.cx, x0 + 60, x1 - 60)
			pyre = {"l": maxf(x0, c - 120), "r": minf(x1, c + 120), "boom": 0.0, "lit": false}
		"smoke":
			world.fx.burst(Vector2(cx, cy), 30, Color(0.67, 0.59, 0.75, 0.5), 120.0)
			pos.x = clampf(player.cx - player.facing * 70 - size.x / 2, 40, world.room.size_px().x - 40 - size.x)
			face(); world.fx.burst(Vector2(cx, cy), 20, Color(0.67, 0.59, 0.75, 0.5), 100.0)
		"censer":
			for i in 3:
				world.spawn_projectile({"pos": Vector2(cx, cy - 10), "vel": Vector2(facing * (120 + i * 70), -260), "grav": 700.0, "size": Vector2(10, 10),
					"dmg": 14.0, "kind": "fire", "color": Color("#ff7020"), "life": 3.0, "fire": true, "on_wall": "fire", "parryable": false})

func _dur(nm: String, _s: Dictionary, dt: float) -> void:
	if nm == "transform":
		vel.x = 0
		if randf() < 0.8:
			world.fx.burst_o(cx + randf_range(-20, 20), bottom - randf_range(0, 60), 1, {"vx": randf_range(-30, 30), "vy": randf_range(-160, -60), "life": 0.6, "size": randf_range(1.5, 3.2), "color": ["#ffb040", "#ff5010", "#ffe0a0"].pick_random(), "add": true, "shrink": true})
	if nm == "autodafe":
		vel.x = 0
		_rain_cd -= dt
		if _rain_cd <= 0.0 and atk["t"] < float(_s["act"]) - 0.6:
			# marca o chão (perto de ti e ao acaso) e a brasa cai daí a 0,55 s
			_rain_cd = 0.28 if phase > 0 else 0.4
			var x: float = player.cx + randf_range(-30, 30) if randf() < 0.5 else randf_range(arena["x0"] + 20, arena["x1"] - 20)
			_rain.append({"x": x, "t": 0.0, "fell": false})
		for e in _rain:
			e["t"] += dt
			if not e["fell"] and e["t"] >= 0.55:
				e["fell"] = true
				world.spawn_projectile({"pos": Vector2(e["x"] - 6, arena["floor"] - 220), "vel": Vector2(0, 520), "size": Vector2(12, 14), "dmg": 16.0, "kind": "fire", "color": Color("#ff7020"), "life": 1.2, "solid": false, "parryable": false, "fire": true, "trail": true, "on_wall": "fire"})
		_rain = _rain.filter(func(e): return e["t"] < 1.2)
	if nm == "flail" or nm == "flail2":
		# o arco de fogo vive: labaredas que se soltam ao longo do corte
		var k: float = atk["t"] / maxf(0.01, float(_s["act"]))
		for i in 3:
			var ang: float = lerpf(-1.2, 1.0, randf()) if nm == "flail" else lerpf(-1.6, 0.2, randf())
			var r: float = randf_range(30.0, 50.0)
			var p := Vector2(cx + facing * cos(ang) * r, cy - 4 + sin(ang) * r * 0.8)
			world.fx.burst_o(p.x, p.y, 1, {"vx": facing * randf_range(20, 90) * (1.0 - k), "vy": randf_range(-90, -30), "life": randf_range(0.25, 0.5), "size": randf_range(1.4, 3.0),
				"color": ["#ffb040", "#ff5010", "#ffe0a0", "#ff7a20"].pick_random(), "add": true, "shrink": true})
	if nm == "stuck":
		vel.x = 0
		if randf() < 0.08:
			world.fx.dust(Vector2(cx + facing * 34, bottom - 2), 2)
	if nm != "pillars" or pyre.is_empty():
		return
	var fl: float = arena["floor"]
	if atk["t"] < 0.45:
		return
	if not pyre["lit"]:
		pyre["lit"] = true; world.audio.sfx("fire")
	var mid: float = (pyre["l"] + pyre["r"]) / 2.0
	var sp := 150.0 if phase > 0 else 125.0
	if pyre["boom"] > 0:
		pyre["boom"] += dt
		if pyre["boom"] < 0.3:
			attack_boxes.append({"rect": Rect2(mid - 34, fl - 60, 68, 60), "dmg": 22.0, "id": atk["id"] * 10 + 3, "unblockable": true, "parryable": false, "knock": 260.0, "src": self, "fire": true})
		return
	if pyre["r"] - pyre["l"] > 6:
		pyre["l"] = minf(mid, pyre["l"] + sp * dt); pyre["r"] = maxf(mid, pyre["r"] - sp * dt)
	else:
		pyre["boom"] = 0.001; world.shake(0.45); world.audio.sfx("explode", 0.6)
		world.fx.burst(Vector2(mid, fl - 20), 40, Color(1, 0.5, 0.15), 220.0, true)
	for k in [1, 2]:
		var x: float = pyre["l"] if k == 1 else pyre["r"]
		attack_boxes.append({"rect": Rect2(x - 8, fl - 30, 16, 30), "dmg": 18.0, "id": atk["id"] * 10 + k, "unblockable": true, "parryable": false, "knock": 160.0, "src": self, "fire": true})
		if randf() < 0.7:
			world.fx.burst_o(x + randf_range(-6, 6), fl - randf_range(2, 20), 1, {"vx": randf_range(-20, 20), "vy": randf_range(-120, -50), "life": 0.5, "size": randf_range(1.4, 3), "color": ["#ffb040", "#ff5010", "#ffe0a0"].pick_random(), "add": true})

func _on_end(nm: String) -> void:
	match nm:
		"stuck":
			world.audio.sfx("break"); world.fx.burst(Vector2(cx + facing * 34, bottom - 4), 10, Color("#8a8078"), 140.0)
		"pillars":
			pyre = {}
		"flail":
			var s: Dictionary = K["attacks"]["flail"]
			if phase > 0 and randf() < 0.6: s["next"] = "flail2"
			else: s.erase("next")

func on_hit(b: Dictionary) -> bool:
	if not atk.is_empty() and atk["name"] == "transform":
		world.fx.block(cx - facing * 8, cy, -facing, true); world.audio.sfx("hit_metal", 0.6)
		return false
	return super.on_hit(b)

func damage_mult(_b: Dictionary) -> float:
	return 1.8 if not atk.is_empty() and atk["name"] == "stuck" and atk["phase"] != "wind" else 1.0

func _draw() -> void:
	for e in _rain:
		if not e["fell"]:
			var k: float = e["t"] / 0.55
			var lx: float = e["x"] - position.x
			var fl0: float = arena["floor"] - position.y
			draw_rect(Rect2(lx - 7, fl0 - 2, 14, 2), Color(1, 0.4 + 0.4 * k, 0.12, 0.5 + 0.5 * k))
			draw_circle(Vector2(lx, fl0 - 1), 3.0 + 5.0 * k, Color(1, 0.5, 0.15, 0.25 * k))
	# muros de fogo da pira (aviso antes de acender)
	if not pyre.is_empty() and not atk.is_empty() and atk["name"] == "pillars" and pyre["boom"] <= 0:
		var fl: float = arena["floor"] - position.y
		for x in [pyre["l"], pyre["r"]]:
			var lx: float = x - position.x
			if atk["t"] < 0.45:
				draw_rect(Rect2(lx - 8, fl - 2, 16, 2), Color(1, 0.38, 0.12, 0.9))
			else:
				for i in 5:
					var ph: float = t * 16.0 + i * 1.7 + x * 0.05
					var hh: float = 22.0 + 12.0 * absf(sin(ph))
					var ox: float = lx + (i - 2) * 3.2
					var c := Color(1, 0.94, 0.78, 0.9) if i == 2 else Color(1, (110 + i * 20) / 255.0, 0.16, 0.7)
					draw_colored_polygon(PackedVector2Array([Vector2(ox - 4.5, fl), Vector2(ox + sin(ph) * 2.5, fl - hh), Vector2(ox + 4.5, fl)]), c)
	super._draw()
