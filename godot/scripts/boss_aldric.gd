extends "res://scripts/boss.gd"
## REI ALDRIC — chefe final (porte de js/game/bosses2.js), três barras de vida. Fraqueza: a investida não sabe parar —
## atraído contra uma parede, embate, cai de costas e fica exposto (×1,6). Barras 2 e 3: Juízo do Rei (ondas que matam
## de um golpe: salta-as ou esquiva-te através), teletransporte, Sangria Real (corrente que rouba vida), Comunhão
## (ajoelha-se e cura-se: quatro golpes interrompem-no) e os ecos dos guardiões caídos.

const BARS := [1200.0, 1300.0, 1500.0]
const ECHOS_1 := ["echo_caedmon", "echo_hilde", "echo_elowen", "echo_corvin", "echo_ozias", "echo_coveiro", "echo_matilheira", "echo_automato", "echo_sineiro", "echo_vael"]
const ECHOS_ALL := ["echo_caedmon", "echo_hilde", "echo_elowen", "echo_corvin", "echo_ozias", "echo_coveiro", "echo_matilheira", "echo_automato", "echo_sineiro", "echo_vael",
	"echo_mariposa", "echo_gemeos", "echo_carpideira", "echo_custodio", "echo_seraphine"]
## ecos feitos com os padrões de esquiva do próprio guardião (o rei roubou-lhes a chama)
const ECHO_PAT := {
	"echo_automato": {"type": "grid", "color": Color("#ff8030"), "cycles": 2, "dmg": 18},
	"echo_mariposa": {"type": "spiral", "kind": "scale", "color": Color("#f0e0ff"), "arms": 3, "dmg": 10},
	"echo_sineiro": {"type": "rings", "color": Color8(255, 214, 120), "rings": 1, "dmg": 20},
	"echo_carpideira": {"type": "rings", "color": Color8(255, 120, 110), "rings": 1, "dmg": 22, "sfx": "wail"},
	"echo_custodio": {"type": "spiral", "kind": "light", "color": Color("#fff0c0"), "arms": 4, "dmg": 16},
	"echo_seraphine": {"type": "wall", "kind": "feather", "color": Color("#fff4d8"), "walls": 1, "dmg": 16},
}
const ECHO_COL := {"caedmon": Color("#a0c8ff"), "hilde": Color("#ff8030"), "elowen": Color("#9fffd0"), "corvin": Color("#ffe0a0"), "ozias": Color("#fff0c0"),
	"coveiro": Color("#c8a878"), "automato": Color("#ff9a40"), "mariposa": Color("#f0e0a0"), "sineiro": Color("#ffe0a0"), "carpideira": Color("#ff6070"), "custodio": Color("#fff0c0"), "seraphine": Color("#fff8e0"),
	"matilheira": Color("#ff7a40"), "vael": Color("#ff6020"), "gemeos": Color("#c0c8d8")}

var bar := 0
var trans := {}
var knock := {}
var drain := {}
var healing := {}
var blink_cd := 3.0
var drain_cd := 6.0
var heal_cd := 12.0
var judge_cd := 4.0
var charge_hit := false
var charge_target := 0.0
var echo := ""
var last_echo := ""
var cols: Array = []      # colunas a sair do chão {x, t, warn, h, w, dmg, id, col}
var halos: Array = []
var hounds: Array = []
var pyre := {}
var anvil := {}
var hints := {}

func _def() -> Dictionary:
	return {"w": 32, "h": 68, "hp": 1200, "music": "b_aldric", "phases": [], "eye": Color("#ff7040"),
		"anim_map": {"blink": "atk_thrust", "bloodchain": "atk_thrust", "communion": "kneel_rise", "judgement": "atk_overhead"},
		"attacks": {
			"sweep": {"wind": 0.65, "act": 0.2, "rec": 0.55, "dmg": 24, "tell": "white", "sfx": "swing_heavy", "hb": [-6, 16, 84, 48], "lunge": 90.0},
			"sweep2": {"wind": 0.42, "act": 0.2, "rec": 0.6, "dmg": 24, "tell": "white", "sfx": "swing_royal", "hb": [0, 8, 64, 92], "lunge": 120.0},
			"overhead": {"wind": 0.95, "act": 0.16, "rec": 0.85, "dmg": 32, "tell": "red", "sfx": "swing_heavy", "armor": true, "hb": [6, 0, 58, 100]},
			"grab": {"wind": 0.6, "act": 0.25, "rec": 0.8, "dmg": 34, "tell": "red", "sfx": "whip", "hb": [0, 26, 50, 40], "lunge": 250.0},
			"leap": {"wind": 0.55, "act": 1.0, "rec": 0.7, "tell": "red", "sfx": "wind"},
			"charge": {"wind": 1.05, "act": 2.6, "rec": 0.7, "tell": "red", "sfx": "roar"},
			"judgement": {"wind": 1.7, "act": 1.0, "rec": 1.0, "tell": "red", "sfx": "judgement_slam", "armor": true},
			"blink": {"wind": 0.42, "act": 0.1, "rec": 0.04, "tell": ""},
			"bloodchain": {"wind": 0.6, "act": 0.2, "rec": 0.6, "tell": "red", "sfx": "whip"},
			"communion": {"wind": 0.5, "act": 2.4, "rec": 0.5, "tell": "", "armor": true},
			"echo_caedmon": {"wind": 0.7, "act": 0.22, "rec": 0.7, "dmg": 24, "tell": "white", "hb": [6, 36, 80, 20], "lunge": 440.0},
			"echo_hilde": {"wind": 0.6, "act": 0.9, "rec": 0.5, "tell": "", "sfx": "chime"},
			"echo_elowen": {"wind": 0.5, "act": 1.1, "rec": 0.5, "tell": "", "sfx": "whip"},
			"echo_corvin": {"wind": 0.6, "act": 0.1, "rec": 0.6, "tell": "", "sfx": "note"},
			"echo_ozias": {"wind": 0.5, "act": 1.2, "rec": 0.5, "tell": "", "sfx": "chime"},
			"echo_matilheira": {"wind": 0.6, "act": 2.0, "rec": 0.35, "tell": "red"},
			"echo_vael": {"wind": 0.45, "act": 1.75, "rec": 0.45, "tell": "", "sfx": "charge"},
			"echo_gemeos": {"wind": 0.55, "act": 1.2, "rec": 0.55, "tell": "red", "sfx": "swing_heavy", "armor": true},
			"echo_coveiro": {"wind": 0.5, "act": 1.55, "rec": 0.4, "tell": "", "sfx": "crush"},
			"echo_automato": {"wind": 0.45, "act": 1.8, "rec": 0.4, "tell": "", "sfx": "charge"},
			"echo_mariposa": {"wind": 0.5, "act": 1.5, "rec": 0.4, "tell": "", "sfx": "moth"},
			"echo_sineiro": {"wind": 0.7, "act": 0.6, "rec": 0.45, "tell": "red", "sfx": "bell", "armor": true},
			"echo_carpideira": {"wind": 0.85, "act": 0.5, "rec": 0.5, "tell": "red", "sfx": "sob", "armor": true},
			"echo_custodio": {"wind": 0.6, "act": 2.2, "rec": 0.5, "tell": "red", "sfx": "choir_hit"},
			"echo_seraphine": {"wind": 0.45, "act": 0.1, "rec": 0.45, "tell": "", "sfx": "wind"},
		}}

func _hint(k: String) -> void:
	if not hints.has(k) and not GameState.flags.get(k, false):
		hints[k] = true; GameState.flags[k] = true; world.toast(Data.t(k))

func _tip() -> Vector2:
	var p = _pt(current_frame(), "tip")
	return (position + p) if p != null else Vector2(cx + facing * 50, bottom - 4)

func _heal(n: float) -> void:
	if dead or not trans.is_empty():
		return
	hp = minf(max_hp, hp + n)
	if randf() < 0.6:
		world.fx.emit({"x": cx + randf_range(-10, 10), "y": cy - randf_range(0, 20), "vx": randf_range(-20, 20), "vy": randf_range(-80, -40), "life": 0.6, "size": randf_range(1.2, 2.2), "color": Color("#ff4050"), "add": true, "shrink": true})

func exposed() -> bool:
	return (not knock.is_empty() and knock["ph"] != "getup") or super.exposed()

func damage_mult(_b: Dictionary) -> float:
	return 1.6 if not knock.is_empty() and knock["ph"] != "getup" else 1.0

func bar_hp() -> float:
	# três barras: a barra do HUD mostra a barra atual (o número de barras restantes vê-se nas marcas)
	return clampf(hp / max_hp, 0.0, 1.0)

func attack(nm: String) -> void:
	super.attack(nm)
	if nm.begins_with("echo_"):
		echo = nm.substr(5)
	match nm:
		"charge":
			charge_hit = false
		"judgement":
			world.audio.sfx("judgement"); judge_cd = 13.0 if phase >= 2 else 17.0; _hint("tip_aldric_judgement")
		"blink":
			world.audio.sfx("fire", 0.5); world.fx.burst(Vector2(cx, cy), 20, Color("#ff7030"), 120.0, true)
		"bloodchain":
			_hint("tip_aldric_drain")
		"communion":
			world.audio.sfx("charge", 0.8); _hint("tip_aldric_heal")
		"echo_matilheira":
			world.audio.sfx("howl", 0.7)

func _knock() -> void:
	atk = {}; attack_boxes.clear(); vel.x = -facing * 140.0; knock = {"t": 0.0, "ph": "fall"}
	world.shake(0.9); world.audio.sfx("crush"); world.audio.sfx("heavy_slam"); world.audio.sfx("hit_metal"); world.hitstop(0.12)
	world.fx.dust(Vector2(cx + facing * (size.x / 2 + 4), cy - 10), 14)
	_hint("tip_aldric_wall")

func _burst(x: float) -> void:
	world.fx.burst(Vector2(x, arena["floor"] - 6), 26, Color("#ff7020"), 200.0, true)
	world.spawn_projectile({"pos": Vector2(x, arena["floor"] - 27), "size": Vector2(52, 54), "dmg": 18.0 if phase > 0 else 15.0, "kind": "fire", "color": Color("#ff6020"),
		"life": 0.22, "solid": false, "parryable": false})
	if phase > 0:
		fire_pool(x, 40.0, 1.8)

func _judge_wave(x: float, back: int) -> void:
	for s in [-1, 1]:
		world.spawn_projectile({"pos": Vector2(x + s * 14, arena["floor"] - 17), "vel": Vector2(s * 500, 0), "size": Vector2(22, 34), "dmg": 9999.0, "kind": "fire",
			"color": Color("#ff2030"), "life": 3.0, "solid": true, "parryable": false, "fire": true, "unblockable": true})

func _think_boss(dt: float) -> void:
	_tick_fx(dt)
	# passagem de barra: de joelhos, a barra enche e ergue-se mais cruel
	if not trans.is_empty():
		trans["t"] += dt; vel.x = move_toward(vel.x, 0, 600 * dt); atk = {}; attack_boxes.clear()
		if trans["t"] > 1.1 and trans["t"] < 2.6:
			max_hp = trans["max"]; hp = maxf(1.0, trans["max"] * clampf((trans["t"] - 1.1) / 1.5, 0, 1))
			var a := randf() * TAU; var rr := randf_range(70, 160)
			world.fx.emit({"x": cx + cos(a) * rr, "y": cy - 10 + sin(a) * rr, "vx": -cos(a) * rr * 2, "vy": -sin(a) * rr * 2, "life": 0.5, "size": randf_range(1, 2.2),
				"color": [Color("#ff6020"), Color("#ffb040")].pick_random(), "add": true, "shrink": true})
		if trans["t"] >= 2.6 and not trans.get("risen", false):
			trans["risen"] = true; hp = trans["max"]; max_hp = trans["max"]; phase = bar; Audio.set_intensity(phase)
			_on_phase(phase)
		if trans["t"] > 3.4:
			trans = {}; cool = 0.4; face()
		return
	# Sangria Real: preso pela corrente, a vida passa de ti para ele
	if not drain.is_empty():
		drain["t"] += dt; drain["tick"] += dt
		var far := Vector2(player.cx - cx, player.cy - cy).length() > 270
		if player.action.get("type", "") == "dodge" or far or not knock.is_empty() or drain["t"] > 1.8:
			drain = {}; world.audio.sfx("proj_break", 0.7); world.fx.burst(Vector2(player.cx, player.cy), 14, Color("#ff3040"), 140.0, true)
		elif drain["tick"] >= 0.2:
			drain["tick"] -= 0.2
			player.hp = maxf(1.0, player.hp - 4.0); GameState.hp = int(player.hp)
			_heal(14.0); world.audio.sfx("drain", 0.5)
	blink_cd -= dt; drain_cd -= dt; heal_cd -= dt; judge_cd = maxf(0.0, judge_cd - dt)
	if atk.is_empty() and echo != "":
		echo = ""; cols.clear(); hounds.clear(); pyre = {}; anvil = {}
	# derrubado: cai, fica estendido (exposto) e levanta-se apoiado no montante
	if not knock.is_empty():
		knock["t"] += dt; vel.x = move_toward(vel.x, 0, 500 * dt); atk = {}
		var DOWN := 1.3 if phase >= 2 else 1.8
		if knock["ph"] == "fall" and knock["t"] > 0.7:
			knock["ph"] = "down"; knock["t"] = 0.0; world.fx.stun_at(cx, pos.y + 2); world.audio.sfx("stagger")
		elif knock["ph"] == "down" and knock["t"] > DOWN:
			knock["ph"] = "getup"; knock["t"] = 0.0
		elif knock["ph"] == "getup" and knock["t"] > 0.9:
			knock = {}; cool = 0.35; face()
		return
	if not atk.is_empty():
		if atk["name"] == "charge" and atk["phase"] == "wind" and randf() < 0.55:
			world.fx.burst(Vector2(_tip().x, arena["floor"] - 2), 1, Color("#ffd080"), 160.0, true)
		return
	face()
	var d := absf(dx())
	if cool > 0:
		walk(facing if d > 100 else (-facing if d < 50 else 0), 80.0 if phase >= 2 else 55.0, dt); return
	var r := randf()
	if phase >= 1:
		if heal_cd <= 0 and hp < max_hp * 0.55:
			heal_cd = 16.0 if phase >= 2 else 20.0; attack("communion"); return
		if drain_cd <= 0 and d > 60 and randf() < 0.5:
			drain_cd = 7.0 if phase >= 2 else 9.5; attack("bloodchain"); return
		if blink_cd <= 0 and randf() < 0.45:
			blink_cd = 3.0 if phase >= 2 else 4.5; attack("blink"); return
		if judge_cd <= 0 and randf() < 0.5:
			attack("judgement"); return
		if r < (0.45 if phase >= 2 else 0.22):
			var pool: Array = ECHOS_ALL if phase >= 2 else ECHOS_1
			var nm: String = pool.pick_random()
			if nm == last_echo:
				nm = pool.pick_random()
			last_echo = nm; attack(nm); return
	if d > 150 and r < (0.6 if phase > 0 else 0.45):
		attack("charge"); return
	if d < 90:
		attack("sweep" if r < 0.5 else ("overhead" if r < 0.78 else "grab"))
		# combos: o varrimento encadeia o segundo e, na última fase, o golpe de cima
		if atk.get("name", "") == "sweep" and randf() < (0.35 if phase == 0 else 0.75):
			atk["s"] = atk["s"].duplicate(); atk["s"]["next"] = "sweep2"
	elif d < 230:
		attack("leap" if r < 0.45 else ("grab" if r < 0.75 else "charge"))
	else:
		attack("charge" if r < 0.5 else "leap")
	if phase >= 2:
		cool = 0.12

func _act(nm: String, _s: Dictionary) -> void:
	var fl: float = arena["floor"]
	match nm:
		"overhead":
			world.shake(0.7); world.audio.sfx("crush"); world.audio.sfx("heavy_slam"); _burst(cx + facing * 56)
		"leap":
			vel.x = (player.cx - cx) / 0.8; vel.y = -580.0
		"charge":
			charge_target = player.cx + facing * 200; world.audio.sfx("wind")
		"judgement":
			world.shake(1.0); world.flash_screen(Color("#ff1020"), 0.45)
			_judge_wave(cx + facing * 30, 1 if phase >= 2 else 0)
		"blink":
			var back := -float(player.facing)
			var x: float = player.cx + back * 64
			if x < arena["x0"] + 30 or x > arena["x1"] - 30:
				x = player.cx - back * 64
			world.fx.burst(Vector2(cx, cy), 24, Color("#ff6020"), 160.0, true)
			pos = Vector2(clampf(x - size.x / 2, arena["x0"], arena["x1"] - size.x), fl - size.y); vel = Vector2.ZERO; face()
			world.fx.burst(Vector2(cx, cy), 24, Color("#ffb040"), 160.0, true); world.audio.sfx("blink")
		"bloodchain":
			var h := Vector2(cx, cy - 10)
			var an := atan2(player.cy - h.y, player.cx - h.x)
			world.spawn_projectile({"pos": h, "vel": Vector2(cos(an), sin(an)) * 540.0, "size": Vector2(14, 14), "dmg": 8.0, "kind": "bolt", "color": Color("#ff2030"),
				"life": 0.8, "solid": true, "parryable": false, "on_hit_cb": Callable(self, "_chain_hit")})
		"communion":
			healing = {"hits": 0, "tick": 0.0}; world.audio.sfx("choir_hit", 0.6)
		"echo_hilde":
			anvil = {"x": player.cx, "t": 0.0, "dropped": false}
		"echo_elowen":
			for x in [player.cx - 50, player.cx, player.cx + 50]:
				cols.append({"x": x, "t": 0.0, "warn": 0.65, "h": 60.0, "w": 14.0, "dmg": 18.0, "id": Actor.new_attack_id(), "col": Color("#6a7a3a"), "life": 1.1})
		"echo_corvin":
			for i in 10:
				var a := i / 10.0 * TAU
				world.spawn_projectile({"pos": Vector2(cx, cy - 20), "vel": Vector2(cos(a), sin(a)) * 150.0, "size": Vector2(10, 10), "dmg": 13.0, "kind": "note",
					"color": Color("#ffd070"), "life": 4.0, "solid": false, "breakable": true, "reflectable": true})
		"echo_ozias":
			var W: float = world.room.size_px().x
			for x in [player.cx, clampf(player.cx + (-1 if randf() < 0.5 else 1) * 100.0, 40, W - 40)]:
				halos.append({"x": x, "y": player.cy - 4, "r": 44.0, "t": 0.0, "warn": 0.8, "fired": false, "id": Actor.new_attack_id()})
		"echo_matilheira":
			var from_l: bool = player.cx > (arena["x0"] + arena["x1"]) / 2.0
			var far := 370.0
			var st := func(dir: int) -> float: return maxf(arena["x0"] - 30, player.cx - far) if dir > 0 else minf(arena["x1"] + 30, player.cx + far)
			hounds = [{"x": st.call(1 if from_l else -1), "dir": 1 if from_l else -1, "t": 0.0, "id": Actor.new_attack_id(), "snd": false}]
			if phase >= 2:
				hounds.append({"x": st.call(-1 if from_l else 1), "dir": -1 if from_l else 1, "t": -0.55, "id": Actor.new_attack_id(), "snd": false})
		"echo_vael":
			var x0: float = arena["x0"] + 14; var x1: float = arena["x1"] - 14
			var c := clampf(player.cx, x0 + 60, x1 - 60)
			pyre = {"l": maxf(x0, c - 125), "r": minf(x1, c + 125), "boom": 0.0, "lit": false}
		"echo_gemeos":
			atk["dir"] = facing
		"echo_coveiro":
			var sg := 1.0 if randf() < 0.5 else -1.0
			for i in 3:
				cols.append({"x": clampf(player.cx + (i - 1) * 64.0 * sg, 40, world.room.size_px().x - 40), "t": -i * 0.3, "warn": 0.48, "h": 72.0, "w": 24.0, "dmg": 22.0,
					"id": Actor.new_attack_id(), "col": Color("#4a3826"), "life": 0.3})
	if ECHO_PAT.has(nm):
		var P = preload("res://scripts/pattern.gd").new()
		P.world = world
		P.setup(self, ECHO_PAT[nm], phase, arena["floor"], arena["x0"], arena["x1"])
		world.actors.add_child(P)
		atk["s"] = atk["s"].duplicate(); atk["s"]["act"] = maxf(atk["s"]["act"], minf(P.dur, 2.6))

func _chain_hit() -> void:
	if not dead and trans.is_empty():
		drain = {"t": 0.0, "tick": 0.0}; world.audio.sfx("drain")

func _dur(nm: String, s: Dictionary, dt: float) -> void:
	var fl: float = arena["floor"]
	match nm:
		"leap":
			attack_boxes.append({"rect": Rect2(pos.x - 6, pos.y, size.x + 12, size.y), "dmg": 28.0, "id": atk["id"], "unblockable": true, "parryable": false, "src": self})
			if on_ground and atk["t"] > 0.25:
				atk["t"] = 99.0; vel.x = 0; world.shake(0.7); world.audio.sfx("crush"); world.audio.sfx("heavy_slam")
				fire_pool(cx - 46, 34.0, 2.2); fire_pool(cx + 46, 34.0, 2.2)
		"charge":
			vel.x = facing * minf(520.0 if phase >= 2 else 470.0, 140.0 + atk["t"] * 1000.0)
			if randf() < 0.6:
				world.fx.dust(Vector2(cx - facing * 8, bottom - 2), 1)
			attack_boxes.append({"rect": Rect2(pos.x if facing > 0 else pos.x - 16, pos.y + 12, size.x + 16, size.y - 12), "dmg": 30.0, "id": atk["id"],
				"unblockable": true, "parryable": false, "knock": 420.0, "src": self})
			var ax: bool = pos.x + size.x >= arena["x1"] - 2 if facing > 0 else pos.x <= arena["x0"] + 2
			if wall_ahead(facing) or ax:
				_knock(); return
			if charge_hit:
				atk["hit_t"] = atk.get("hit_t", 0.0) + dt
				if atk["hit_t"] > 0.14:
					atk["t"] = s["act"]
				return
			if (cx - charge_target) * facing > 0:
				atk["t"] = s["act"]
		"communion":
			vel.x = 0
			if healing.is_empty():
				return
			healing["tick"] += dt
			if healing["tick"] >= 0.25:
				healing["tick"] -= 0.25; _heal(max_hp * 0.025)
		"echo_hilde":
			anvil["t"] += dt
			if anvil["t"] >= 0.7 and not anvil["dropped"]:
				anvil["dropped"] = true
				world.spawn_projectile({"pos": Vector2(anvil["x"], world.cam.get_screen_center_position().y - 190), "vel": Vector2(0, 520), "grav": 1400.0, "size": Vector2(30, 20),
					"dmg": 26.0, "kind": "anvil", "color": Color("#ff7020"), "life": 2.0, "parryable": false, "on_wall": "fire"})
		"echo_matilheira":
			for h in hounds:
				h["t"] += dt
				if h["t"] < 0:
					continue
				h["x"] += h["dir"] * 440.0 * dt
				if h["x"] > arena["x0"] - 60 and h["x"] < arena["x1"] + 60:
					attack_boxes.append({"rect": Rect2(h["x"] - 24, fl - 30, 48, 30), "dmg": 20.0, "id": h["id"], "unblockable": true, "parryable": false, "src": self})
				if randf() < 0.9:
					world.fx.emit({"x": h["x"] - h["dir"] * randf_range(0, 24), "y": fl - randf_range(4, 28), "vx": -h["dir"] * randf_range(30, 90), "vy": randf_range(-80, -20),
						"life": 0.45, "size": randf_range(1.2, 2.6), "color": [Color("#ff6020"), Color("#ffb040"), Color("#ff3010")].pick_random(), "add": true, "shrink": true})
				if not h["snd"] and h["x"] > arena["x0"] and h["x"] < arena["x1"]:
					h["snd"] = true; world.audio.sfx("roar", 0.35)
		"echo_vael":
			if pyre.is_empty() or atk["t"] < 0.45:
				return
			if not pyre["lit"]:
				pyre["lit"] = true; world.audio.sfx("fire")
			var mid: float = (pyre["l"] + pyre["r"]) / 2.0
			if pyre["boom"] > 0:
				pyre["boom"] += dt
				if pyre["boom"] < 0.3:
					attack_boxes.append({"rect": Rect2(mid - 34, fl - 60, 68, 60), "dmg": 22.0, "id": atk["id"] * 10 + 3, "unblockable": true, "parryable": false, "src": self, "fire": true})
				return
			if pyre["r"] - pyre["l"] > 6:
				pyre["l"] = minf(mid, pyre["l"] + 150.0 * dt); pyre["r"] = maxf(mid, pyre["r"] - 150.0 * dt)
			else:
				pyre["boom"] = 0.001; world.shake(0.45); world.audio.sfx("explode", 0.6)
				world.fx.burst(Vector2(mid, fl - 10), 30, Color("#ff8030"), 220.0, true)
			for k in [1, 2]:
				var x: float = pyre["l"] if k == 1 else pyre["r"]
				attack_boxes.append({"rect": Rect2(x - 8, fl - 30, 16, 30), "dmg": 18.0, "id": atk["id"] * 10 + k, "unblockable": true, "parryable": false, "src": self, "fire": true})
				if randf() < 0.7:
					world.fx.ember(Vector2(x + randf_range(-6, 6), fl - randf_range(2, 20)))
		"echo_gemeos":
			var n := int(floor(atk["t"] / 0.3))
			vel.x = atk.get("dir", facing) * 200.0
			attack_boxes.append({"rect": Rect2(cx - 52, bottom - 52, 104, 48), "dmg": 20.0, "id": atk["id"] * 10 + n, "unblockable": true, "parryable": false, "src": self})
			if n != atk.get("n", -1):
				atk["n"] = n; world.audio.sfx("swing_heavy", 0.6)

func _on_end(nm: String) -> void:
	super._on_end(nm)
	match nm:
		"sweep":
			if phase > 0 and randf() < 0.55:
				attack("sweep2")
		"blink":
			cool = 0.0; attack(["sweep", "overhead", "grab"].pick_random())
		"communion":
			healing = {}
	if nm.begins_with("echo_"):
		echo = ""
		if phase >= 2 and randf() < 0.55:
			cool = 0.0

func _tick_fx(dt: float) -> void:
	var fl: float = arena["floor"]
	for c in cols:
		c["t"] += dt
		if c["t"] >= c["warn"] and c["t"] < c["warn"] + 0.45:
			if not c.get("s", false):
				c["s"] = true; world.audio.sfx("whip", 0.6)
			attack_boxes.append({"rect": Rect2(c["x"] - c["w"], fl - c["h"], c["w"] * 2, c["h"]), "dmg": c["dmg"], "id": c["id"], "unblockable": true, "parryable": false, "src": self})
	cols = cols.filter(func(c): return c["t"] < c["warn"] + 0.6)
	for h in halos:
		h["t"] += dt
		if h["t"] >= h["warn"] and not h["fired"]:
			h["fired"] = true; world.audio.sfx("light"); world.flash_screen(Color("#fff6e0"), 0.12)
		if h["fired"] and h["t"] < h["warn"] + 0.22:
			var r: float = h["r"] * 0.86
			attack_boxes.append({"rect": Rect2(h["x"] - r, h["y"] - r, r * 2, r * 2), "dmg": 20.0, "id": h["id"], "unblockable": true, "parryable": false, "src": self})
	halos = halos.filter(func(h): return h["t"] < h["warn"] + 0.4)

## a barra acabou: cai de joelhos, a chama roubada volta-lhe ao peito e ergue-se com a barra seguinte cheia
func _lethal() -> bool:
	if bar >= BARS.size() - 1:
		return false
	var mul := 1.0
	bar += 1; hp = 1.0; trans = {"t": 0.0, "max": BARS[bar] * mul}
	atk = {}; knock = {}; drain = {}; healing = {}; attack_boxes.clear(); stagger = 0.0; cols.clear(); halos.clear(); hounds.clear(); pyre = {}
	for a in world.actors.get_children():
		if a.has_method("reflect") and not a.reflected:
			a.queue_free()
	world.audio.sfx("boss_hit"); world.audio.sfx("stagger"); world.shake(0.8); world.flash_screen(Color.WHITE, 0.4); world.hitstop(0.25)
	# cai de joelhos com um urro de dor e raiva
	world.audio.sfx("aldric_roar_2", 0.9)
	return true

func _hit_boss(b: Dictionary) -> Variant:
	if not trans.is_empty():
		world.audio.sfx("block", 0.5); return false
	if not healing.is_empty():
		healing["hits"] += 2 if b.get("kind", "") in ["heavy", "riposte"] else 1
		if healing["hits"] >= 4:
			healing = {}; atk = {}; knock = {"t": 0.0, "ph": "fall"}; world.audio.sfx("stagger"); world.shake(0.5)
	return null

func _on_phase(p: int) -> void:
	# ergue-se com um grito de guerra; na última barra o salão inteiro treme
	world.audio.sfx("aldric_roar_3" if p >= 2 else "aldric_roar", 1.0)
	world.audio.sfx("roar", 0.6); world.flash_screen(Color("#ff6030"), 0.45 if p >= 2 else 0.3)
	world.shake(1.2 if p >= 2 else 0.8)
	world.fx.burst(Vector2(cx, cy - 10), 50 if p >= 2 else 30, Color("#ff5020"), 260.0, true)
	if p >= 2:
		world.fx.atk_fx("ring", roundf(cx), arena["floor"] - 10, {"life": 0.6, "col": Color(1, 0.4, 0.15)})
		world.hud.banner(Data.t("aldric_final_banner") if Data.has_key("aldric_final_banner") else "")
	if p >= 2:   # última barra: o segundo varrimento acaba sempre com o golpe de cima
		K["attacks"]["sweep2"]["next"] = "overhead"

func _anim_state() -> Dictionary:
	if not trans.is_empty():
		return {"anim": "kneel_rise", "idx": clampf((trans["t"] - 1.6) / 1.8, 0.0, 0.999) * float(sh["meta"]["anims"]["kneel_rise"]["frames"].size())}
	if not knock.is_empty():
		var an: String = {"fall": "knock_fall", "down": "knock_down", "getup": "knock_getup"}[knock["ph"]]
		if knock["ph"] == "down":
			return {"anim": an}
		var n: int = sh["meta"]["anims"][an]["frames"].size()
		return {"anim": an, "idx": minf(n - 0.01, knock["t"] / (0.7 if knock["ph"] == "fall" else 0.9) * n)}
	if not atk.is_empty():
		if atk["name"] == "charge" and atk["phase"] == "act":
			return {"anim": "charge_run"}
		if atk["name"].begins_with("echo_") and atk["phase"] == "wind" and atk["name"] != "echo_caedmon":
			return {"anim": "atk_echo", "idx": minf(0.999, atk["t"] / atk["s"]["wind"]) * float(sh["meta"]["anims"]["atk_echo"]["frames"].size())}
		if atk["name"] == "communion" and atk["phase"] == "act":
			return {"anim": "kneel_rise", "idx": 0.0}
	return {}

func _draw() -> void:
	# eco do guardião: a sombra dele, com a cor do dono, atrás do rei
	if echo != "" and not dead:
		var c: Color = ECHO_COL.get(echo, Color(1, 0.8, 0.6))
		draw_circle(Vector2(-facing * 14, -size.y * 0.55), 34.0, Color(c, 0.18))
	super._draw()
	if dead:
		return
	var fl: float = arena["floor"] - position.y
	for c in cols:
		var x: float = c["x"] - position.x
		if c["t"] < c["warn"]:
			draw_rect(Rect2(x - c["w"], fl - 3, c["w"] * 2, 3), Color(0.54, 0.63, 0.31, 0.6 + 0.3 * sin(t * 18)))
		else:
			# espinhos/raízes a romper do chão
			var kk: float = clampf((c["t"] - c["warn"]) / 0.06, 0.0, 1.0)
			for i in [-1, 0, 1]:
				var hh: float = c["h"] * kk * (1.0 - absf(i) * 0.25)
				var bx: float = x + i * c["w"] * 0.5
				draw_colored_polygon(PackedVector2Array([Vector2(bx - 5, fl), Vector2(bx + sin(t * 9 + i) * 1.5, fl - hh), Vector2(bx + 5, fl)]), c["col"])
				draw_line(Vector2(bx, fl), Vector2(bx + sin(t * 9 + i) * 1.5, fl - hh), c["col"].lightened(0.35), 1.0)
	for h in halos:
		var p := Vector2(h["x"], h["y"]) - position
		if not h["fired"]:
			draw_arc(p, h["r"] * (1.25 - 0.25 * h["t"] / h["warn"]), 0, TAU, 40, Color(1, 0.91, 0.63, 0.6), 2.0)
		else:
			draw_circle(p, h["r"] * 0.86, Color(1, 0.95, 0.8, 0.45))
	if not anvil.is_empty() and not anvil["dropped"]:
		draw_rect(Rect2(anvil["x"] - position.x - 16, fl - 3, 32, 3), Color(1, 0.2, 0.1, 0.5 + 0.3 * sin(t * 18)))
	if not pyre.is_empty() and pyre["boom"] <= 0:
		for x in [pyre["l"], pyre["r"]]:
			draw_rect(Rect2(x - position.x - 6, fl - 30, 12, 30), Color(1, 0.45, 0.1, 0.55 if atk.get("t", 0.0) >= 0.45 else 0.25))
	for h in hounds:
		if h["t"] >= 0:
			draw_circle(Vector2(h["x"] - position.x, fl - 14), 14.0, Color(1, 0.45, 0.15, 0.5))
