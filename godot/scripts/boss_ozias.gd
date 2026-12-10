extends "res://scripts/boss.gd"
## BISPO OZIAS (porte de js/game/bosses2.js). Paira no alto: auréolas de luz que se fecham à tua volta,
## leque de cacos de vitral, o orbe do cálice (devolve-o com o parry: fere-o três vezes mais e atordoa-o),
## varrimento de luz rente ao chão (salta) ou à altura do peito (agacha) e saltos de luz pela sala.

var halos: Array = []
var sweep_low := false
var sweep_line := {}
var orb_hint := false

func _def() -> Dictionary:
	return {"w": 30, "h": 64, "hp": 1200, "music": "b_ozias", "phases": [0.6, 0.3], "flying": true, "center": true, "eye": Color("#fff0c0"),
		"attacks": {
			"pillars": {"wind": 0.3, "act": 1.35, "rec": 0.4, "tell": "", "sfx": "chime"},
			"shards": {"wind": 0.5, "act": 0.1, "rec": 0.7, "tell": "", "sfx": "glass"},
			"orb": {"wind": 0.7, "act": 0.1, "rec": 0.6, "tell": "white", "sfx": "light"},
			"sweep": {"wind": 0.9, "act": 0.9, "rec": 0.6, "tell": "", "sfx": "light"},
			"blink": {"wind": 0.3, "act": 0.3, "rec": 0.2, "tell": "", "sfx": "light"},
			# Excomunhão: corrente de luz rente ao chão; se te apanha, ergue-te no ar e larga-te numa auréola
			"excom": {"anim": "pillars", "wind": 0.55, "act": 0.35, "rec": 0.7, "tell": "red", "sfx": "chime"},
			# 2.ª fase — Mitra Partida: a mitra estilhaça-se e abrem-se asas de vitral (não leva dano)
			"transform": {"anim": "blink", "wind": 0.8, "act": 0.6, "rec": 0.5, "tell": "", "sfx": "choir_hit"},
			# Cálice Derramado (só na 2.ª fase): chuva de gotas de luz em leque à frente dele
			"chalice": {"anim": "orb", "wind": 0.6, "act": 1.2, "rec": 0.5, "tell": "", "sfx": "light"},
		}}

func _think_boss(dt: float) -> void:
	vel.y = sin(t * 1.5) * 12.0; vel.x *= 0.9
	# paira a meia distância da protagonista (sempre à vista)
	if atk.is_empty() or atk["phase"] == "rec":
		var want: float = player.cx + (140.0 if cx > player.cx else -140.0)
		want = clampf(want, arena["x0"] + 30, arena["x1"] - 30)
		vel.x = clampf((want - cx) * 1.5, -110, 110)
		pos.y = lerpf(pos.y, arena["floor"] - size.y - 70.0 + sin(t * 0.7) * 20.0, 0.02)
	pos.y = clampf(pos.y, 40.0, arena["floor"] - size.y - 40.0)
	_halo_tick(dt)
	if not atk.is_empty():
		return
	face()
	if absf(dx()) > 300 and atk.is_empty():
		attack("blink"); return
	if cool > 0:
		return
	var L: Array = [["pillars", "shards", "orb", "blink", "excom"], ["pillars", "sweep", "orb", "shards", "excom", "chalice"], ["sweep", "pillars", "orb", "excom", "chalice", "chalice"]][mini(phase, 2)]
	attack(L[randi() % L.size()])
	cool = maxf(0.3, 0.9 - phase * 0.25)

func _act(nm: String, _s: Dictionary) -> void:
	var W: float = world.room.size_px().x
	match nm:
		"pillars":
			var d := signf(player.vel.x) if absf(player.vel.x) > 1 else (1.0 if player.cx < W / 2 else -1.0)
			var xs := [player.cx]
			if phase >= 1:
				xs.append(clampf(player.cx + d * 104, 40, W - 40))
			if phase >= 2:
				xs.append(clampf(player.cx - d * 104, 40, W - 40))
			halos.clear()
			for x in xs:
				halos.append({"x": x, "y": player.cy - 4, "r": 46.0, "t": 0.0, "warn": 0.85, "fired": false, "id": Actor.new_attack_id()})
		"shards":
			var n := 5 + phase * 2
			var a0 := atan2(player.cy - cy, player.cx - cx)
			for i in n:
				var a := a0 + (i - (n - 1) / 2.0) * 0.16
				world.spawn_projectile({"pos": Vector2(cx, cy), "vel": Vector2(cos(a), sin(a)) * 215.0, "size": Vector2(7, 7), "dmg": 11.0, "kind": "glass",
					"color": [Color("#ff6080"), Color("#6080ff"), Color("#ffd060"), Color("#a060ff")].pick_random(), "life": 4.0, "solid": true})
			world.fx.burst(Vector2(cx, cy), 16, Color("#c0d0ff"), 140.0, true)
		"orb":
			if not orb_hint:
				orb_hint = true; world.toast(Data.t("tip_ozias_orb"))
			var a := atan2(player.cy - cy, player.cx - cx)
			world.spawn_projectile({"pos": Vector2(cx, cy), "vel": Vector2(cos(a), sin(a)) * 140.0, "size": Vector2(18, 18), "dmg": 18.0, "kind": "holy",
				"color": Color("#ffe8a0"), "life": 6.0, "solid": false, "homing": 0.9, "reflectable": true})
		"excom":
			chain = {"x": cx, "dir": float(facing), "hit": false, "id": Actor.new_attack_id(), "y": arena["floor"] - 18.0}
		"transform":
			world.shake(0.6); world.flash_screen(Color("#c8d8ff"), 0.4); world.hitstop(0.1)
			world.audio.sfx("glass"); world.audio.sfx("choir_hit")
			for i in 40:
				var a := randf() * TAU
				world.fx.emit({"x": cx, "y": cy - 26, "vx": cos(a) * randf_range(60, 220), "vy": sin(a) * randf_range(60, 220), "life": randf_range(0.5, 1.0), "size": randf_range(1.5, 3.0),
					"color": [Color("#ff6080"), Color("#6080ff"), Color("#ffd060"), Color("#ffffff")].pick_random(), "add": true, "shrink": true, "grav": 120.0})
		"blink":
			world.fx.burst(Vector2(cx, cy), 20, Color("#fff0c0"), 120.0, true)
			# reaparece a meia distância, do lado com mais espaço
			var best: float = clampf(player.cx + (160.0 if player.cx < W / 2 else -160.0), arena["x0"] + 30, arena["x1"] - 30)
			pos = Vector2(best - size.x / 2.0, arena["floor"] - 120.0)
			world.fx.burst(Vector2(cx, cy), 20, Color("#fff0c0"), 120.0, true)

var chain := {}       # Excomunhão: {"x": ponta, "dir", "hit"}
var _drops_cd := 0.0

func attack(nm: String) -> void:
	super.attack(nm)
	if nm == "sweep":
		sweep_low = randf() < 0.5
		world.toast(Data.t("tip_jump" if sweep_low else "tip_crouch"))

func _dur(nm: String, _s: Dictionary, _dt: float) -> void:
	if nm == "excom":
		_chain_tick(_dt); return
	if nm == "chalice":
		_drops_cd -= _dt
		if _drops_cd <= 0.0:
			_drops_cd = 0.07
			# gotas de luz a cair em leque à frente dele
			var x: float = cx + facing * randf_range(10, 230)
			world.spawn_projectile({"pos": Vector2(x, arena["floor"] - 200.0), "vel": Vector2(facing * randf_range(-10, 30), randf_range(150, 210)), "size": Vector2(6, 8), "dmg": 10.0,
				"kind": "light", "color": Color("#ffe8a0"), "life": 2.0, "solid": true, "grav": 120.0, "parryable": false})
		return
	if nm == "transform":
		vel = Vector2.ZERO
		if randf() < 0.7:
			world.fx.emit({"x": cx + randf_range(-16, 16), "y": cy - 26 + randf_range(-6, 6), "vx": randf_range(-80, 80), "vy": randf_range(-90, 20), "life": 0.6, "size": randf_range(1.2, 2.4),
				"color": [Color("#ff6080"), Color("#6080ff"), Color("#ffd060")].pick_random(), "add": true, "shrink": true})
		return
	if nm != "sweep":
		return
	var W: float = world.room.size_px().x
	var k: float = atk["t"] / 0.9
	var x := k * W if cx > W / 2 else W * (1.0 - k)
	var y: float = arena["floor"] - (14.0 if sweep_low else 34.0)
	sweep_line = {"x": x, "y": y}
	attack_boxes.append({"rect": Rect2(x - 30, y - 6, 60, 12), "dmg": 20.0, "id": atk["id"], "unblockable": true, "parryable": false, "src": self})

func _on_end(nm: String) -> void:
	super._on_end(nm)
	if nm == "sweep":
		sweep_line = {}
	if nm == "excom":
		chain = {}

func _halo_tick(dt: float) -> void:
	if halos.is_empty():
		return
	for h in halos:
		h["t"] += dt
		if h["t"] >= h["warn"] and not h["fired"]:
			h["fired"] = true; world.audio.sfx("light"); world.flash_screen(Color("#fff6e0"), 0.12)
			world.fx.flare(h["x"], h["y"], h["r"] * 1.4, Color8(255, 240, 200), 0.35)
		if h["fired"] and h["t"] < h["warn"] + 0.22:
			var r: float = h["r"] * 0.86
			attack_boxes.append({"rect": Rect2(h["x"] - r, h["y"] - r, r * 2, r * 2), "dmg": 20.0, "id": h["id"], "unblockable": true, "parryable": false, "src": self})
		elif not h["fired"] and randf() < 0.5:
			var a := randf() * TAU
			world.fx.emit({"x": h["x"] + cos(a) * h["r"], "y": h["y"] + sin(a) * h["r"], "vx": -cos(a) * 30, "vy": -sin(a) * 30, "life": 0.4, "size": 1.2,
				"color": Color("#ffe8a0"), "add": true, "shrink": true})
	halos = halos.filter(func(h): return h["t"] < h["warn"] + 0.4)

## o orbe do cálice devolvido fere-o gravemente e atordoa-o
func _hit_boss(b: Dictionary) -> Variant:
	if b.get("kind", "") == "reflect" and b.get("proj_kind", "") == "holy":
		var b2 := b.duplicate(); b2["dmg"] = b["dmg"] * 3.0
		world.audio.sfx("choir_hit"); do_stagger(1.2, true)
		return on_hit_raw(b2)
	return null

func _on_phase(p: int) -> void:
	world.audio.sfx("choir_hit"); world.flash_screen(Color("#fff6e0"), 0.4)
	if p == 1:
		atk = {}; halos.clear(); attack("transform")

## a corrente de luz corre rente ao chão; apanhada, a protagonista é erguida e cai numa auréola
func _chain_tick(dt: float) -> void:
	if chain.is_empty():
		return
	if not chain["hit"]:
		chain["x"] += chain["dir"] * 520.0 * dt
		var r := Rect2(minf(cx, chain["x"]), chain["y"] - 5, absf(chain["x"] - cx), 10)
		if r.intersects(Rect2(player.pos, player.size)) and player.iframes <= 0.0 and player.action.get("type", "") != "dodge":
			chain["hit"] = true
			player.receive({"rect": r, "dmg": 12.0, "id": chain["id"], "parryable": false, "unblockable": true, "knock": 0.0, "src": self})
			player.vel = Vector2((cx - player.cx) * 1.2, -420.0)
			world.audio.sfx("chime"); world.shake(0.3)
			halos.append({"x": player.cx + (cx - player.cx) * 0.4, "y": arena["floor"] - 30.0, "r": 40.0, "t": 0.0, "warn": 0.75, "fired": false, "id": Actor.new_attack_id()})

func on_hit(b: Dictionary) -> bool:
	if not atk.is_empty() and atk["name"] == "transform":
		world.fx.block(cx - facing * 8, cy, -facing, true); world.audio.sfx("glass", 0.6)
		return false
	return super.on_hit(b)

func _draw() -> void:
	super._draw()
	if dead:
		return
	# auréolas: anel que se fecha; varrimento: linha de luz
	for h in halos:
		var c := Vector2(h["x"], h["y"]) - position
		if not h["fired"]:
			var k: float = h["t"] / h["warn"]
			draw_arc(c, h["r"] * (1.25 - 0.25 * k), 0, TAU, 40, Color(1, 0.91, 0.63, 0.35 + 0.5 * k), 2.0)
		else:
			draw_circle(c, h["r"] * 0.86, Color(1, 0.95, 0.8, 0.45))
	if not chain.is_empty() and not atk.is_empty() and atk["name"] == "excom":
		# corrente de luz: elos dourados a correr rente ao chão
		var a0 := Vector2(0, chain["y"] - position.y)
		var a1 := Vector2(chain["x"] - position.x, chain["y"] - position.y)
		var n := int(absf(a1.x - a0.x) / 6.0)
		for i in n:
			var q := a0.lerp(a1, float(i) / maxf(1.0, n))
			draw_rect(Rect2(q.round() - Vector2(2, 1), Vector2(4, 3) if i % 2 == 0 else Vector2(3, 2)), Color(1, 0.9, 0.55, 0.95))
		draw_circle(a1, 4.0, Color(1, 0.97, 0.8, 0.9))
	if not sweep_line.is_empty():
		var p := Vector2(sweep_line["x"], sweep_line["y"]) - position
		draw_line(p + Vector2(-40, 0), p + Vector2(40, 0), Color(1, 0.95, 0.75, 0.9), 4.0)
