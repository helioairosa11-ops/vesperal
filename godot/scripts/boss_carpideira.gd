extends "res://scripts/boss.gd"
## A CARPIDEIRA (porte de js/game/bosses3.js) — chefe errante: aparece em salas largas ao acaso (world.gd/_wanderer).
## Grito em anéis (não se apara nem se salta: atravessa-se com a esquiva), lágrimas de cera, abraço (aparável)
## e o rosário rente ao chão (salta-o). Na fase 2 grita duas vezes e fica exausta (dano ×1,8).

var rings: Array = []      # {o, r, speed, max, dmg, id}
var tired := 0.0
var scream_cd := 3.5
var hints := {}

func _def() -> Dictionary:
	return {"w": 34, "h": 72, "hp": 1100, "music": "b_carpideira", "phases": [0.5], "eye": Color("#ff4a3a"),
		"attacks": {
			"scream": {"wind": 1.0, "act": 0.95, "rec": 0.9, "tell": "red", "armor": true},
			"tears": {"wind": 0.7, "act": 0.8, "rec": 0.7, "tell": ""},
			"grab": {"wind": 0.75, "act": 0.24, "rec": 0.95, "dmg": 26, "tell": "white", "sfx": "swing_heavy", "lunge": 300.0, "hb": [0, 18, 66, 46]},
			"rosary": {"wind": 0.62, "act": 0.22, "rec": 0.75, "dmg": 20, "tell": "", "sfx": "whip", "hb": [-16, 0, 106, 20]},
		}}

func _hint(k: String) -> void:
	if not hints.has(k) and not GameState.flags.get(k, false):
		hints[k] = true; GameState.flags[k] = true; world.toast(Data.t(k))

func _mouth() -> Vector2:
	var p = _pt(current_frame(), "mouth")
	return (position + p) if p != null else Vector2(cx + facing * 10, pos.y + 16)

func _wail(big: bool) -> void:
	var m := _mouth()
	world.audio.sfx("wail", 1.0 if big else 0.85); world.shake(0.7 if big else 0.5); world.flash_screen(Color("#3a0a10"), 0.22)
	rings.append({"o": m, "r": 12.0, "speed": 215.0, "max": 430.0, "dmg": 22.0, "id": Actor.new_attack_id()})
	world.fx.burst(m, 14, Color("#ff8070"), 140.0, true)

func attack(nm: String) -> void:
	super.attack(nm)
	if nm == "scream":
		world.audio.sfx("sob", 0.7)

func _think_boss(dt: float) -> void:
	# memória da vida entre aparições
	GameState.flags["carp_hp"] = hp
	_tick_rings(dt)
	if tired > 0:
		tired -= dt; vel.x = move_toward(vel.x, 0, 600 * dt); return
	if not atk.is_empty():
		return
	var d := absf(dx())
	face()
	scream_cd -= dt
	if cool > 0:
		walk(facing if d > 100 else 0, 42, dt); return
	if scream_cd <= 0:
		scream_cd = 7.5 if phase >= 1 else 9.5; attack("scream"); return
	if d < 84:
		attack("grab" if randf() < 0.55 else "rosary"); return
	if d < 150 and randf() < 0.45:
		attack("rosary"); return
	if randf() < 0.35:
		attack("tears"); return
	walk(facing, 48, dt)

func _act(nm: String, _s: Dictionary) -> void:
	match nm:
		"scream":
			_wail(false); _hint("tip_carpideira_scream")
		"tears":
			var n := 9 if phase >= 1 else 7
			var top: float = world.cam.get_screen_center_position().y - 190
			for i in n:
				var x: float = player.cx + (i - (n - 1) / 2.0) * 34 + randf_range(-8, 8)
				world.spawn_projectile({"pos": Vector2(x, top - i * 14), "vel": Vector2(0, 60), "grav": 900.0, "size": Vector2(8, 10), "dmg": 12.0, "kind": "molten",
					"color": Color("#f0e2c8"), "life": 3.0, "parryable": false, "solid": true})
		"rosary":
			world.shake(0.2)

func _dur(nm: String, _s: Dictionary, _dt: float) -> void:
	if nm == "scream" and phase >= 1 and not atk.get("second", false) and atk["t"] > 0.5:
		atk["second"] = true; _wail(true)

func _on_end(nm: String) -> void:
	super._on_end(nm)
	if nm == "scream" and phase >= 1:
		tired = 2.6; cool = 0.2; _hint("tip_carpideira_tired")

func _tick_rings(dt: float) -> void:
	var H: float = world.room.size_px().y
	for g in rings:
		g["r"] += g["speed"] * dt
		var n := maxi(16, int(round(g["r"] / 7.0)))
		for i in n:
			var a := float(i) / n * TAU
			var p: Vector2 = g["o"] + Vector2(cos(a), sin(a)) * g["r"]
			if p.y < 0 or p.y > H:
				continue
			attack_boxes.append({"rect": Rect2(p.x - 5, p.y - 5, 10, 10), "dmg": g["dmg"], "id": g["id"], "unblockable": true, "parryable": false, "src": self})
	rings = rings.filter(func(g): return g["r"] < g["max"])

func damage_mult(_b: Dictionary) -> float:
	return 1.8 if tired > 0 else 1.0

func _on_phase(_p: int) -> void:
	world.audio.sfx("wail"); world.shake(0.6); scream_cd = 1.2

func _anim_state() -> Dictionary:
	if tired > 0 and atk.is_empty() and not dead:
		return {"anim": "stagger"}
	return {}

func _process(delta: float) -> void:
	super._process(delta)
	if intro:
		modulate.a = clampf(intro_t / 1.6, 0.0, 1.0)

func _draw() -> void:
	super._draw()
	for g in rings:
		var k: float = 1.0 - g["r"] / g["max"]
		var o: Vector2 = g["o"] - position
		draw_arc(o, maxf(1.0, g["r"] - 5), 0, TAU, 64, Color(1, 0.47, 0.43, 0.3 * k), 9.0)
		draw_arc(o, g["r"], 0, TAU, 64, Color(1, 0.82, 0.78, 0.6 * k), 2.6)
		draw_arc(o, g["r"] + 3.5, 0, TAU, 64, Color(1, 1, 1, 0.35 * k), 1.0)
