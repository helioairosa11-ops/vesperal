extends "res://scripts/boss.gd"
## O ECO DE SERAPHINE — chefe secreto do final 3 (porte de js/game/bosses2.js). Só a luz devolvida (parry) ou os
## golpes enquanto se apaga a ferem. PARA O TEMPO (a luz fica suspensa e solta-se toda de uma vez) e DESFAZ O TEMPO
## (a luz que passou volta para trás e ela regressa ao sítio onde estava).

var count := 0
var dim := 0.0
var hist: Array = []
var hints := {}
var tint := 0.0

func _def() -> Dictionary:
	return {"w": 30, "h": 64, "hp": 1350, "music": "b_seraphine", "phases": [0.6, 0.3], "flying": true, "center": true, "eye": Color("#fff0d0"),
		"anim_map": {"stoptime": "atk_burst", "rewind": "atk_beams"},
		"attacks": {
			"burst": {"wind": 0.75, "act": 0.1, "rec": 0.6, "tell": "", "sfx": "light"},
			"lance": {"wind": 0.55, "act": 0.6, "rec": 0.45, "tell": "white", "sfx": "light"},
			"embrace": {"wind": 0.75, "act": 0.9, "rec": 0.55, "tell": "red", "sfx": "wind"},
			"beams": {"wind": 0.55, "act": 0.1, "rec": 0.55, "tell": "", "sfx": "wind"},
			"stoptime": {"wind": 0.7, "act": 1.9, "rec": 0.5, "tell": "red"},
			"rewind": {"wind": 0.5, "act": 0.5, "rec": 0.4, "tell": ""},
		}}

func _hint(k: String) -> void:
	if not hints.has(k):
		hints[k] = true; world.toast(Data.t(k))

func repel_r() -> float:
	return 0.0

func _light(o: Dictionary) -> void:
	var d := {"size": Vector2(14, 14), "dmg": 16.0, "kind": "light", "color": Color("#fff8e0"), "life": 5.0, "solid": false, "reflectable": true}
	d.merge(o, true)
	world.spawn_projectile(d)

func _projs() -> Array:
	var r: Array = []
	for a in world.actors.get_children():
		if a.has_method("reflect") and not a.reflected and not a.is_queued_for_deletion():
			r.append(a)
	return r

func _freeze(on: bool) -> void:
	for p in _projs():
		if on and not p.has_meta("fv"):
			p.set_meta("fv", p.vel); p.vel = Vector2.ZERO; p.set_meta("fh", p.homing); p.homing = 0.0
		elif not on and p.has_meta("fv"):
			p.vel = p.get_meta("fv"); p.homing = p.get_meta("fh", 0.0); p.remove_meta("fv"); p.remove_meta("fh")

## quando ela acorda, a sala muda: luz fria e dourada, o tempo parado (a arena dela não é a do Rei)
func begin() -> void:
	super.begin()
	# o tempo parado: a sala perde o fogo e fica prata-azulada, com as luzes douradas (shader do cenário)
	for n in [world.room, world.backdrop, world.bg_rect, world.props_node]:
		if n and n.material is ShaderMaterial:
			n.material = n.material.duplicate()
			world.create_tween().tween_method(func(v: float): n.material.set_shader_parameter("cold", v), 0.0, 0.8, 1.6)

func attack(nm: String) -> void:
	super.attack(nm)
	# o grito dela nos golpes grandes (não em todos, para não cansar)
	if nm in ["embrace", "stoptime", "rewind"] or (nm == "burst" and randf() < 0.5):
		world.audio.sfx("seraphine_scream", 0.75)
	if nm == "stoptime":
		world.audio.sfx("timestop")
	elif nm == "rewind":
		world.audio.sfx("rewind")

func _think_boss(dt: float) -> void:
	if (atk.is_empty() or atk["name"] != "stoptime"):
		_freeze(false)
	tint = move_toward(tint, 0.0, dt * 2.0)
	hist.append(pos)
	if hist.size() > 150:
		hist.pop_front()
	if dim > 0:
		dim -= dt; vel.x *= 0.9; vel.y = move_toward(vel.y, 30, 100 * dt); pos.y = minf(pos.y, arena["floor"] - size.y - 4); return
	if not atk.is_empty():
		if atk["phase"] == "wind":
			vel *= 0.9
		return
	face()
	var W: float = world.room.size_px().x
	var cx0 := clampf(player.cx, arena["x0"] + 120, arena["x1"] - 120)
	fly_to(Vector2(cx0 + sin(t * 0.6) * 170.0, arena["floor"] - 150.0 + sin(t) * 30.0), 140.0, dt)
	if W < 0:
		pass
	if count >= 4 - mini(1, phase):
		count = 0; dim = 2.2 if phase >= 2 else 2.7; world.audio.sfx("choir_hit"); world.audio.sfx("seraphine_scream", 0.6); world.toast(Data.t("tip_seraphine_dim")); return
	if cool <= 0:
		var r := randf()
		var pick := ""
		if phase == 0:
			pick = "burst" if r < 0.3 else ("lance" if r < 0.6 else ("beams" if r < 0.8 else "embrace"))
		elif phase == 1:
			pick = "burst" if r < 0.2 else ("lance" if r < 0.4 else ("beams" if r < 0.55 else ("embrace" if r < 0.7 else ("stoptime" if r < 0.88 else "rewind"))))
		else:
			pick = "burst" if r < 0.15 else ("lance" if r < 0.3 else ("beams" if r < 0.42 else ("embrace" if r < 0.55 else ("stoptime" if r < 0.78 else "rewind"))))
		attack(pick); cool = 0.6 - phase * 0.15

func _act(nm: String, _s: Dictionary) -> void:
	var fl: float = arena["floor"]
	match nm:
		"burst":
			var n := 10 + phase * 4
			var off := randf()
			for i in n:
				var a := (i + off) / n * TAU
				_light({"pos": Vector2(cx, cy), "vel": Vector2(cos(a), sin(a)) * 120.0, "size": Vector2(12, 12), "dmg": 14.0, "color": Color("#fff0c0")})
			count += 1
		"embrace":
			var a := atan2(player.cy - cy, player.cx - cx)
			vel = Vector2(cos(a), sin(a)) * 380.0
		"beams":
			var W: float = world.room.size_px().x
			var from_l: bool = player.cx > W / 2
			var low := randf() < 0.5
			var g0 := fl - 50 if low else fl - 104
			var g1 := fl if low else fl - 50
			var y := fl - 6
			while y > fl - 190:
				if not (y > g0 - 4 and y < g1 + 4):
					world.spawn_projectile({"pos": Vector2(18 if from_l else W - 28, y), "vel": Vector2((1 if from_l else -1) * 175, 0), "size": Vector2(10, 10), "dmg": 16.0,
						"kind": "feather", "color": Color("#fff4d8"), "life": W / 175.0 + 0.4, "solid": false, "parryable": false})
				y -= 13
			world.audio.sfx("choir_hit", 0.5); count += 1; _hint("tip_seraphine_wings")
		"stoptime":
			tint = 1.0; _freeze(true)
			var n := 16 + phase * 4
			var R := 118.0; var sp := 260.0
			var side := 1 if player.cx - arena["x0"] < 170 else (-1 if arena["x1"] - player.cx < 170 else (-1 if randf() < 0.5 else 1))
			var gap_a := -0.22 if side > 0 else PI + 0.22
			var rot := randf() * 0.3
			for i in n:
				var a := float(i) / n * TAU + rot
				if absf(atan2(sin(a - gap_a), cos(a - gap_a))) < 0.46:
					continue
				var p := Vector2(player.cx + cos(a) * R, player.cy + sin(a) * R)
				if p.y + 7 > fl - 2 or p.x < arena["x0"] - 8 or p.x > arena["x1"] + 8:
					continue
				_light({"pos": p, "vel": Vector2.ZERO, "life": R / sp + 2.2, "kind": "light"})
			# as lanças nascem paradas: guardam a velocidade para quando o tempo voltar
			for pr in _projs():
				if pr.vel == Vector2.ZERO and not pr.has_meta("fv"):
					var dv: Vector2 = (Vector2(player.cx, player.cy) - Vector2(pr.cx, pr.cy)).normalized() * sp
					pr.set_meta("fv", dv); pr.set_meta("fh", 0.0)
			count += 1; _hint("tip_seraphine_time")
		"rewind":
			var n := 0
			for pr in _projs():
				if pr.kind == "light":
					pr.vel = -pr.vel * 1.15; pr.homing = 0.0; pr.life = maxf(pr.life, 2.5); n += 1
			world.fx.burst(Vector2(cx, cy), 20, Color("#c8b0ff"), 120.0, true)
			if not hist.is_empty():
				pos = hist[0]
			world.fx.burst(Vector2(cx, cy), 20, Color("#c8b0ff"), 120.0, true)
			if n == 0:
				for i in 6:
					var a := i / 6.0 * TAU
					_light({"pos": Vector2(player.cx, player.cy) + Vector2(cos(a), sin(a)) * 200.0, "vel": -Vector2(cos(a), sin(a)) * 160.0, "life": 3.0})
			count += 1; _hint("tip_seraphine_rewind")

func _dur(nm: String, _s: Dictionary, dt: float) -> void:
	match nm:
		"lance":
			var k := int(floor(atk["t"] / 0.2))
			if k != atk.get("k", -1) and k < 3:
				atk["k"] = k
				var a := atan2(player.cy - cy, player.cx - cx)
				_light({"pos": Vector2(cx, cy), "vel": Vector2(cos(a), sin(a)) * 240.0, "size": Vector2(12, 12)})
				if k == 2:
					count += 1
		"embrace":
			attack_boxes.append({"rect": Rect2(pos, size), "dmg": 26.0, "id": atk["id"], "unblockable": true, "parryable": false, "src": self})
			vel *= 0.97
		"stoptime":
			if not atk.get("go", false):
				tint = 1.0
				for pr in _projs():
					if pr.has_meta("fv"):
						pr.vel = Vector2.ZERO; pr.life += dt
				if atk["t"] > 1.5:
					atk["go"] = true; _freeze(false); world.audio.sfx("timeresume"); world.shake(0.3)

func _on_end(nm: String) -> void:
	super._on_end(nm)
	if nm == "stoptime":
		_freeze(false)

## só a luz devolvida (ou golpes enquanto se apaga) a ferem
func _hit_boss(b: Dictionary) -> Variant:
	if b.get("kind", "") == "reflect":
		var b2 := b.duplicate(); b2["dmg"] = 40.0
		world.audio.sfx("choir_hit")
		return on_hit_raw(b2)
	if dim > 0:
		return null
	world.audio.sfx("light", 0.5); _hint("tip_seraphine")
	return false

func _anim_state() -> Dictionary:
	if dim > 0 and not dead:
		return {"anim": "dim"}
	return {}

func _draw() -> void:
	# a desfazer o tempo: as imagens dela pelo caminho de volta
	if not atk.is_empty() and atk["name"] == "rewind" and atk["phase"] == "wind" and hist.size() > 10:
		var k: float = minf(1.0, atk["t"] / atk["s"]["wind"])
		for i in range(1, 5):
			var h: Vector2 = hist[int((hist.size() - 1) * (1.0 - i / 4.0))]
			var o := h - pos
			draw_set_transform(o + (position - draw_anchor(size / 2.0) if false else Vector2.ZERO), 0, Vector2(facing, 1))
			Data.draw_frame(self, sh, current_frame(), Color(1, 0.88, 0.62, (0.1 + 0.07 * i) * k))
			draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	super._draw()
