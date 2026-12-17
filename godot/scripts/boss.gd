extends Enemy
## Base dos chefes (porte de js/game/bosses.js): introdução com título, rugido, música e falas; fases por vida
## (+20% de vida uma vez ao entrar na 2.ª), cada fase mais agressiva; onda de choque se for martelado sem parar;
## 3 aparos (4 na 2.ª fase) deixam-no atordoado; ao morrer tomba, desfaz-se em cinza e dá as recompensas.
## Cada chefe é um script boss_<id>.gd que estende este e preenche _def() e _think_boss().

const REWARDS := {
	"matilheira": {"items": [["ash_heart", 1], ["w_navalhas", 1]], "ability": "dashstrike", "ash": 400},
	"caedmon": {"items": [["ember_1", 1], ["r_captain", 1]], "ability": "wall", "ash": 800},
	"automato": {"items": [["relic_slot", 1], ["ash_steel", 2], ["w_malho", 1]], "ash": 600},
	"hilde": {"items": [["ember_2", 1], ["hilde_hammer", 1]], "ability": "forge", "ash": 1000},
	"mariposa": {"ability": "double", "ash": 600},
	"elowen": {"items": [["ember_3", 1], ["candle_fragment", 1], ["elowen_lullaby", 1]], "ability": "counter", "ash": 1100},
	"sineiro": {"items": [["ash_heart", 1], ["helm_sino", 1]], "ability": "instinct", "ash": 800},
	"corvin": {"items": [["ember_4", 1]], "ability": "veil", "ash": 1300},
	"vael": {"items": [["candle_fragment", 1], ["r_ember", 1]], "ash": 1000},
	"ozias": {"items": [["ember_5", 1]], "ash": 1500},
	"gemeos": {"items": [["ash_heart", 1], ["palace_seal", 1]], "ash": 1200},
	"aldric": {"items": [["ember_6", 1], ["w_montante", 1]]},
	"seraphine": {},
	"carpideira": {"items": [["ash_heart", 1], ["candle_fragment", 1]], "ash": 1600},
	"custodio": {"items": [["ash_heart", 1]], "ash": 2500},
}
const PRE := {"caedmon": ["caedmon_pre1", "caedmon_pre2"], "hilde": ["hilde_pre1", "hilde_pre2"], "elowen": ["elowen_pre1", "elowen_pre2"],
	"corvin": ["corvin_pre1", "corvin_pre2"], "ozias": ["ozias_pre1", "ozias_pre2", "ozias_pre3"], "aldric": ["aldric_pre1", "aldric_pre2", "aldric_pre3"],
	"seraphine": ["seraphine_pre1", "seraphine_pre2"]}
const POST := {"vael": ["vael_post"], "gemeos": ["gemeos_post"], "caedmon": ["caedmon_post1", "caedmon_post2"], "hilde": ["hilde_post1", "hilde_post2"],
	"elowen": ["elowen_post1", "elowen_post2"], "corvin": ["corvin_post1", "corvin_post2"], "ozias": ["ozias_post1", "ozias_post2"],
	"aldric": ["aldric_post1", "aldric_post2", "aldric_post3"], "seraphine": ["seraphine_post"], "carpideira": ["carpideira_post"]}
const REPEL := {"wind": 0.36, "act": 0.18, "rec": 0.42, "tell": "red", "armor": true}

var boss_id := ""
var name_key := ""
var music := ""
var phase := 0
var phases: Array = []
var aggr: Array = [1.45, 1.75, 2.1]
var healed := false
var intro := true
var intro_t := 0.0
var intro_time := 1.6
var started := false
var parry_n := 0
var parry_last := -99.0
var dazed := false
var pressure := 0.0
var idle_t := 0.0
var arena := {}
var anim_map := {}
var spawn_d := {}
var finished := false
var sh_p2: Dictionary = {}
var eye_col := Color(1, 0.7, 0.4)

## cada chefe: {"w","h","hp","music","phases","heavy","attacks":{...}} e opcionalmente "aggr", "anim_map", "eye"
func _def() -> Dictionary:
	return {}

func setup_boss(id: String, d: Dictionary) -> void:
	boss_id = id; spawn_d = d
	kind = "b_" + id; base = id; name_key = "boss_" + id
	var D := _def()
	K = {"cfg": D, "attacks": D.get("attacks", {}), "think": "_think_boss", "heavy": D.get("heavy", true), "center": D.get("center", false),
		"speed_mult": D.get("speed_mult", 1.4)}   # os chefes andam mais depressa que os bichos normais
	K["attacks"]["_repel"] = REPEL
	K["attacks"]["_pattern"] = {"wind": 0.65, "act": 3.0, "rec": 0.55, "tell": "red", "armor": true, "sfx": "charge"}
	size = Vector2(D["w"], D["h"])
	var tx: int = d["x"]; var ty: int = d["y"]
	pos = Vector2(tx * 20 + 10 - size.x / 2, (ty + 1) * 20 - size.y)
	hp = float(D["hp"]); max_hp = hp
	poise = 9999.0; poise_max = poise
	music = D.get("music", "b_" + id)
	phases = D.get("phases", [0.5])
	aggr = D.get("aggr", aggr)
	anim_map = D.get("anim_map", {})
	eye_col = D.get("eye", eye_col)
	team = "enemy"; facing = -1; gravity = 0.0 if D.get("flying", false) else 1350.0
	flying = D.get("flying", false)
	sh = Data.sheet(D.get("sheet", "en_b_" + id))
	if Data.sprites.has("en_b_%s_p2" % id):
		sh_p2 = Data.sheet("en_b_%s_p2" % id)
	cool = 1.2
	home_x = cx
	arena = {"x0": 40.0, "x1": 0.0, "floor": float(d.get("floor", ty + 1)) * 20.0}
	_init_boss()

func _init_boss() -> void:
	pass

func _ready() -> void:
	super._ready()
	arena["x1"] = world.room.size_px().x - 40.0
	eye_light = PointLight2D.new()
	eye_light.texture = world.light_tex
	eye_light.color = eye_col
	eye_light.energy = 0.6
	eye_light.texture_scale = 0.5
	add_child(eye_light)
	# chefes escuros em salas escuras (forja): mais brilho e uma luz quente no corpo para se verem
	var br: float = K.get("cfg", {}).get("bright", 0.0)
	if br > 0.0:
		self_modulate = Color(br, br * 0.97, br * 0.94)
		var bl := PointLight2D.new()
		bl.texture = world.light_tex; bl.color = Color("#ffb070"); bl.energy = 0.55; bl.texture_scale = 1.6
		bl.position = Vector2(0, -size.y * 0.5)
		add_child(bl)

func is_boss() -> bool:
	return true

func is_heavy() -> bool:
	return K.get("heavy", true)

## janelas de castigo próprias (arfar, derrubado, postura quebrada…): aí bater é merecido, não enche a pressão
func exposed() -> bool:
	return dazed and stagger > 0

## começar o combate (o mundo chama quando a protagonista passa o gatilho)
func begin() -> void:
	intro = true; intro_t = 0.0
	world.audio.sfx("aldric_roar" if boss_id == "aldric" else "roar", 0.8); world.shake(0.4)
	Audio.play_music(music, 0.4)
	world.hud.banner(Data.t(name_key))
	_intro_start()

func _intro_start() -> void:
	pass

func tick(dt: float) -> void:
	if dead:
		_tick_dead(dt); return
	if intro:
		t += dt; anim += dt
		attack_boxes.clear()
		if not flying:
			physics(dt)
		face()
		_intro_update(dt)
		intro_t += dt
		if intro_t > intro_time and not started:
			started = true
			var lines: Array = []
			for k in PRE.get(boss_id, []):
				lines.append({"s": "boss_" + boss_id, "k": k})
			if lines.is_empty():
				intro = false
			else:
				world.hud.dialogue(lines, [], func(_c = 0): self.intro = false)
		return
	# ataques sem sinal (feitiços, projéteis): a luz junta-se no boss enquanto se prepara — o jogador vê que vem aí alguma coisa
	if not atk.is_empty() and atk["phase"] == "wind" and String(atk["s"].get("tell", "")) == "" and atk["name"] != "_repel" and randf() < 0.7:
		var a := randf() * TAU; var rr := randf_range(26.0, 48.0)
		var c0 := Vector2(cx, cy - (0.0 if K.get("center", false) else size.y * 0.25))
		world.fx.emit({"x": c0.x + cos(a) * rr, "y": c0.y + sin(a) * rr, "vx": -cos(a) * rr * 3.0, "vy": -sin(a) * rr * 3.0, "life": 0.3,
			"size": randf_range(1.0, 1.8), "color": eye_col.lightened(0.3), "add": true, "shrink": true})
	_pattern_tick(dt)
	# fases por percentagem de vida
	while phase < phases.size() and hp / max_hp <= phases[phase]:
		phase += 1
		Audio.set_intensity(phase)
		if not healed:
			healed = true
			hp = minf(max_hp, hp + max_hp * 0.2)
			world.fx.burst(Vector2(cx, cy), 26, Color(1, 0.69, 0.31), 140.0, true)
			if not sh_p2.is_empty():
				sh = sh_p2
		world.audio.sfx("roar"); world.shake(0.4); cool = 0.2
		_on_phase(phase)
	# cada fase espera menos entre golpes
	var ag: float = aggr[mini(phase, aggr.size() - 1)]
	if cool > 0:
		cool -= dt * (ag - 1.0)
	K["dmg_mult"] = 1.0 + 0.12 * phase
	pressure = maxf(0.0, pressure - dt * 0.7)
	# se está há muito tempo sem atacar e o jogador está perto, ataca já (nada de ficar parado)
	if atk.is_empty() and stagger <= 0 and not dazed and not intro and world.player and absf(world.player.cx - cx) < 120.0:
		idle_t += dt
		if idle_t > 1.6 and cool > 0:
			cool = 0.0
	else:
		idle_t = 0.0
	# a bater sem parar: o chefe responde (empurrão) em vez de ficar parado a levar
	if pressure >= 3.2 and atk.is_empty() and stagger <= 0 and not exposed():
		pressure = 0.0
		attack("_repel")
		world.audio.sfx("repel_charge", 0.8); world.shake(0.08)
	if dazed and stagger <= 0:
		dazed = false
	super.tick(dt)
	pos.x = clampf(pos.x, 0.0, world.room.size_px().x - size.x)

func _intro_update(_dt: float) -> void:
	pass

func _on_phase(_p: int) -> void:
	pass

func _think_boss(_dt: float) -> void:
	pass

# ------------------------------------------------------------------ golpes
func front_box(dx0: float, dy0: float, w: float, h: float) -> Rect2:
	return Rect2(cx + dx0 if facing > 0 else cx - dx0 - w, bottom - dy0 - h, w, h)

# ------------------------------------------------------------------ padrões de esquiva (patterns.js): de tempos a tempos
var pattern_cd := -1.0
var pattern_run = null

func _pattern_key() -> String:
	if boss_id == "gemeos":
		return "gemeo_a" if String(get("twin")) == "a" else ""
	return boss_id

func _pattern_tick(dt: float) -> void:
	var key := _pattern_key()
	if key == "" or (key != "aldric" and not preload("res://scripts/pattern.gd").SPEC.has(key)):
		return
	if key == "aldric" and phase < 1:
		return
	var every: Array = preload("res://scripts/pattern.gd").SPEC.get(key, {}).get("every", [9, 12])
	if pattern_cd < 0:
		pattern_cd = randf_range(every[0], every[1])
	if not atk.is_empty() or stagger > 0 or dazed or intro:
		return
	pattern_cd -= dt
	if pattern_cd <= 0:
		pattern_cd = randf_range(every[0], every[1])
		attack("_pattern")

func _on_act(nm: String, s: Dictionary) -> void:
	if nm == "_pattern":
		var P = preload("res://scripts/pattern.gd").new()
		P.world = world
		var sp: Dictionary = P.spec_for(_pattern_key(), phase)
		if sp.is_empty():
			P.free(); return
		P.setup(self, sp, phase, arena["floor"], arena["x0"], arena["x1"])
		world.actors.add_child(P)
		pattern_run = P
		atk["s"] = s.duplicate(); atk["s"]["act"] = P.dur
		world.fx.flare(cx, cy, 30, Color8(255, 220, 170), 0.35)
		if not GameState.flags.get("tip_pattern", false):
			GameState.flags["tip_pattern"] = true; world.toast(Data.t("tip_pattern"))
		return
	if nm == "_repel":
		var R := repel_r()
		world.audio.sfx("repel"); world.shake(0.45); world.flash_screen(Color("#ffd8b0"), 0.1)
		world.fx.burst(Vector2(cx, cy), 28, Color(1, 0.75, 0.5), 320.0, true)
		if not flying:
			world.fx.dust(Vector2(cx, bottom - 2), 16)
		if not GameState.flags.get("tip_repel", false):
			GameState.flags["tip_repel"] = true; world.toast(Data.t("tip_repel"))
		return
	world.audio.sfx(String(s.get("sfx", "swing_heavy")))
	_impact_fx(s)
	_atk_vfx(nm)
	_act(nm, s)

## efeitos Godot (vfx/boss/*.tscn) de cada golpe de cada chefe, no instante em que o golpe sai.
## [tipo, modo, onde ("front" à frente, "feet" nos pés, "body" no corpo, "player" debaixo da protagonista), dx, cor, duração, força]
## (Hilde, Autómato e Coveiro têm os seus nos próprios scripts, ligados ao tempo de cada golpe)
const ATK_VFX := {
	"matilheira": {"lunge": [["dirt", "burst", "front", 40, "", 0.3, 1.0]], "leap": [["dirt", "burst", "feet", 0, "", 0.3, 1.3]],
		"rampage": [["dirt", "spray", "feet", 0, "", 1.2, 0.8]], "howl": [["steam", "puff", "front", 30, "#9ad07a", 0.6, 1.2]]},
	"caedmon": {"bash": [["dirt", "burst", "front", 34, "", 0.3, 1.0]], "combo3c": [["dirt", "burst", "front", 44, "", 0.3, 1.3]], "volley": [["charge", "gather", "body", 10, "#b0c8ff", 0.5, 1.0]]},
	"corvin": {"strike": [["fire", "burst", "front", 40, "", 0.3, 1.0]], "strike2": [["fire", "burst", "front", 40, "", 0.3, 1.0]],
		"dive": [["fire", "burst", "feet", 0, "", 0.3, 1.4], ["dirt", "burst", "feet", 0, "", 0.3, 1.0]], "spin": [["fire", "burst", "body", 0, "", 0.3, 1.1]]},
	"sineiro": {"stomp": [["dirt", "burst", "feet", 0, "", 0.3, 1.7]], "ring": [["steam", "puff", "body", 0, "#d8c090", 0.5, 1.4]], "charge": [["dirt", "spray", "feet", 0, "", 0.8, 0.8]]},
	"gemeos": {"maul": [["dirt", "burst", "front", 44, "", 0.3, 1.4]], "leap": [["dirt", "burst", "feet", 0, "", 0.3, 1.3]],
		"charge": [["dirt", "spray", "feet", 0, "", 0.8, 0.8]], "dash": [["dirt", "spray", "feet", 0, "", 0.4, 0.6]]},
	"aldric": {"overhead": [["fire", "burst", "front", 50, "#ff8a50", 0.3, 1.4], ["dirt", "burst", "front", 50, "", 0.3, 1.2]], "leap": [["dirt", "burst", "feet", 0, "", 0.3, 1.5]],
		"sweep": [["dirt", "spray", "front", 40, "", 0.4, 0.8]], "judgement": [["fire", "burst", "body", 0, "#ffd890", 0.3, 1.6]],
		"communion": [["charge", "gather", "body", 0, "#ff6040", 0.8, 1.5]], "blink": [["charge", "gather", "body", 0, "#c090ff", 0.3, 0.8]]},
	"mariposa": {"dive": [["dirt", "burst", "feet", 0, "", 0.3, 1.0]], "gust": [["steam", "puff", "front", 30, "#f0e0b0", 0.5, 1.2]]},
	"elowen": {"rootwave": [["dirt", "spray", "front", 50, "#5a4a30", 0.8, 1.2]], 
		"spores": [["steam", "puff", "body", 0, "#9ad07a", 0.8, 1.4]], "burrow": [["dirt", "burst", "feet", 0, "", 0.3, 1.4]], "thornring": [["dirt", "burst", "feet", 0, "#5a4a30", 0.3, 1.6]]},
	"vael": {"plunge": [["dirt", "burst", "front", 40, "", 0.3, 1.8], ["fire", "burst", "front", 40, "", 0.3, 1.2]], "autodafe": [["fire", "burst", "feet", 0, "", 0.3, 1.6]],
		"smoke": [["steam", "puff", "body", 0, "#6a6070", 1.0, 1.6]], "censer": [["fire", "burst", "front", 40, "", 0.3, 1.0]], "transform": [["charge", "gather", "body", 0, "#ff6030", 1.0, 1.8]]},
	"ozias": {"pillars": [["charge", "gather", "body", 0, "#ffe8a0", 0.6, 1.4]], "excom": [["charge", "gather", "body", 0, "#ffe0a0", 0.8, 1.6]], "transform": [["charge", "gather", "body", 0, "#ffe0a0", 1.0, 1.8]]},
	"custodio": {"smite": [["charge", "gather", "body", 0, "#fff0c0", 0.6, 1.6]], "pillars": [["charge", "gather", "body", 0, "#fff0c0", 0.6, 1.4]],
		"eclipse": [["charge", "gather", "body", 0, "#a080ff", 1.0, 1.8]], "burst": [["fire", "burst", "body", 0, "#ffe0a0", 0.3, 1.5]]},
	"carpideira": {"scream": [["steam", "puff", "body", 0, "#b8c8e0", 0.6, 1.4]]},
	"seraphine": {"burst": [["fire", "burst", "body", 0, "#fff0d0", 0.3, 1.5]], "stoptime": [["charge", "gather", "body", 0, "#d0e0ff", 0.8, 1.6]], "rewind": [["charge", "gather", "body", 0, "#d0e0ff", 0.6, 1.4]]},
}

func _atk_vfx(nm: String) -> void:
	for e in ATK_VFX.get(boss_id, {}).get(nm, []):
		var p := Vector2(cx, bottom)
		match String(e[2]):
			"front": p = Vector2(cx + facing * float(e[3]) * bulk, bottom)
			"body": p = Vector2(cx + facing * float(e[3]), cy)
			"player": p = Vector2(player.cx, world.room.floor_below(player.cx, player.bottom - 4.0))
		if flying and String(e[2]) in ["front", "feet"] and String(e[0]) == "dirt":
			continue
		var o := {"pos": p, "mode": e[1], "dir": facing, "dur": float(e[5]), "power": float(e[6]), "w": 26.0, "h": 120.0}
		if String(e[4]) != "":
			o["col"] = Color(String(e[4]))
		world.fx.gvfx(String(e[0]), o)

## golpe corpo a corpo de chefe: faíscas e, nos pesados, onda no chão e tremor
func _impact_fx(s: Dictionary) -> void:
	if not s.has("hb"):
		return
	var b: Array = s["hb"]
	var rr: Rect2 = front(b[0] * bulk, b[1] * bulk, b[2] * bulk, b[3] * bulk)
	var heavy: bool = s.get("tell", "") == "red" or float(s.get("dmg", 0)) >= 28.0
	var col := Color(1, 0.45, 0.25) if s.get("tell", "") == "red" else Color(1, 0.86, 0.6)
	var tip := Vector2(rr.end.x if facing > 0 else rr.position.x, rr.get_center().y)
	if not K.get("art_smear", false) and not s.get("no_slash", false):
		var R := clampf(maxf(rr.size.x, rr.size.y) * 0.6, 26.0, 80.0)
		world.fx.gvfx("slash", {"pos": Vector2(cx + facing * 6, rr.get_center().y), "dir": facing, "col": col, "mode": "slam" if heavy else "swing", "radius": R, "dur": 0.24 if heavy else 0.2})
	world.fx.sparks_fx(tip.x, tip.y, 6 if heavy else 3, facing, {"speed": 300.0 if heavy else 220.0})
	if heavy and on_ground:
		var gx := roundf(rr.get_center().x)
		world.fx.gvfx("slam", {"pos": Vector2(gx, bottom), "dir": facing, "col": col, "power": 1.5, "shock_r": 44.0})
		world.audio.sfx("heavy_slam", 0.85)
		world.shake(0.22)

func _act(_nm: String, _s: Dictionary) -> void:
	pass

## chefes mais agressivos: menos pausa entre golpes e golpes mais rápidos a cada fase
func tempo() -> float:
	return [0.9, 0.8, 0.7][clampi(phase, 0, 2)]
func cool_mult() -> float:
	return [0.55, 0.38, 0.24][clampi(phase, 0, 2)]

func repel_r() -> float:
	return maxf(size.x, size.y) * 0.5 + 46.0

func _during(nm: String, s: Dictionary, dt: float) -> void:
	if nm == "_pattern":
		if flying:
			vel *= 0.9
		else:
			vel.x = 0.0
		return
	if nm == "_repel":
		var R := repel_r()
		attack_boxes.append({"rect": Rect2(cx - R, cy - R, R * 2, R * 2), "dmg": 14.0, "id": atk["id"], "unblockable": true, "parryable": false, "knock": 360.0, "src": self})
		return
	_dur(nm, s, dt)

func _dur(_nm: String, _s: Dictionary, _dt: float) -> void:
	pass

func box(r: Rect2, dmg: float, extra := {}) -> void:
	var b := {"rect": r, "dmg": round(dmg * K.get("dmg_mult", 1.0)), "id": atk["id"] if not atk.is_empty() else Actor.new_attack_id(), "parryable": true, "knock": 180.0, "src": self}
	b.merge(extra, true)
	attack_boxes.append(b)

# ------------------------------------------------------------------ levar
func on_hit(b: Dictionary) -> bool:
	if intro or dead or not hittable:
		return false
	# EXECUÇÃO: contra-ataque num chefe atordoado (aparo ou postura quebrada) — o tempo pára, a câmara aproxima-se
	var execu: bool = b.get("kind", "") == "riposte" and stagger > 0 and not b.get("projectile", false)
	if execu:
		b = b.duplicate()
		b["dmg"] = float(b["dmg"]) * (1.6 if dazed else 1.25)
		b["hitstop"] = 0.2
	var r = _hit_boss(b)
	if r == null:
		r = super.on_hit(b)
	if execu and r == true:
		_execution_fx()
	if r == true and not dead and not b.get("projectile", false) and not exposed():
		pressure += 1.7 if b.get("kind", "") in ["heavy", "riposte"] else 1.0
	return r == true

func _execution_fx() -> void:
	world.slowmo(0.32, 0.5)
	world.cam_punch(Vector2(cx, cy), 0.22, 1.0)
	world.flash_screen(Color(1, 0.85, 0.75), 0.4); world.shake(0.5)
	world.audio.sfx("crush", 0.8); world.audio.sfx("boss_hit", 0.9)
	world.fx.burst(Vector2(cx, cy), 28, Color(1, 0.35, 0.25), 230.0, true)
	world.fx.ring(cx, cy, size.x * 0.9, size.x * 0.45, Color8(255, 210, 180), 0.35, 2.0)
	vel.x = -facing * 160.0

func on_hit_raw(b: Dictionary) -> bool:
	return super.on_hit(b)

## devolve null para o golpe normal, true/false para tratar à parte
func _hit_boss(_b: Dictionary) -> Variant:
	return null

func on_parried() -> void:
	if dazed and stagger > 0:
		return
	if _parried():
		return
	do_stagger(K["cfg"].get("parry_stagger", 0.7), true)
	vel.x = -facing * 80.0
	if t - parry_last > 8.0:
		parry_n = 0
	parry_last = t; parry_n += 1
	if parry_n >= (4 if phase >= 1 else 3):
		parry_n = 0
		do_stagger(2.4, true); dazed = true
		world.audio.sfx("choir_hit"); world.flash_screen(Color(1, 0.96, 0.88), 0.3); world.hitstop(0.12)

## poça de fogo no chão (queima quem a pisa)
func fire_pool(x: float, w := 40.0, life := 3.5) -> void:
	world.spawn_projectile({"pos": Vector2(x, arena["floor"] - 5), "size": Vector2(w, 9), "dmg": 8.0, "kind": "fire", "color": Color("#ff6010"),
		"life": life, "solid": false, "parryable": false, "fire": true})

## chama um inimigo comum para a arena (matilha, sinos, etc.)
func summon(k: String, x: float) -> void:
	var en = load("res://scripts/enemy.gd").new()
	en.world = world
	en.setup(k, int(x / 20.0), int((bottom - 1) / 20.0))
	en.aggro = true; en.summoned = true; en.ash_drop = 0
	world.actors.add_child(en)
	world.fx.dust(Vector2(en.cx, en.bottom), 10)

func summoned_alive() -> int:
	var n := 0
	for a in world.actors.get_children():
		if a is Enemy and a != self and a.summoned and not a.dead:
			n += 1
	return n

## devolve true se o chefe trata o aparo à sua maneira
func _parried() -> bool:
	return false

# ------------------------------------------------------------------ morte e recompensas
func die() -> void:
	if dead:
		return
	if _lethal():
		return
	dead = true; hittable = false; atk = {}; contact_dmg = 0.0; _death_t = 0.0; attack_boxes.clear()
	hp = 0.0
	for a in world.actors.get_children():
		if a.get_script() == preload("res://scripts/projectile.gd") and a.get("team") == "enemy":
			a.queue_free()
		elif a != self and a is Enemy and a.summoned:
			a.die()
	world.shake(0.8)
	# golpe final: o mundo pára num quadro negro com o chefe e a protagonista em silhueta carmesim
	world.kill_freeze(self)
	world.fx.burst(Vector2(cx, cy), 30, Color(0.75, 0.08, 0.12), 200.0, false)
	Audio.stop_music(1.2)
	world.boss_down(self)

## chefes com várias barras de vida: devolve true se esta "morte" não é a última
func _lethal() -> bool:
	return false

func _tick_dead(dt: float) -> void:
	_death_t += dt; t += dt
	attack_boxes.clear()
	vel.x *= 0.9
	if not flying:
		physics(dt, false)
	else:
		vel.y = minf(vel.y + 200 * dt, 120); pos.y = minf(pos.y + vel.y * dt, arena["floor"] - size.y)
	if _death_t < KNEEL_T:
		# ajoelhado: brasas a soltarem-se do corpo e o chão a tremer
		if randf() < 0.55:
			world.fx.burst(Vector2(cx + randf_range(-size.x / 2.5, size.x / 2.5), pos.y + randf() * size.y), 1, Color(1, 0.6, 0.25), 50.0, true)
		if randf() < 0.08:
			world.shake(0.12)
	elif not _burst_done:
		_burst_done = true
		world.flash_screen(Color(1, 0.95, 0.85), 0.55); world.shake(0.7); world.hitstop(0.12)
		world.audio.sfx("boss_die", 0.8)
		world.fx.burst(Vector2(cx, cy), 46, Color(1, 0.85, 0.55), 240.0, true)
		world.fx.ring(cx, cy, size.x * 1.4, size.x * 0.7, Color8(255, 230, 190), 0.5, 3.0)
	else:
		world.fx.dissolve(self, "#ffd080")
	if _death_t > DEATH_T and not finished:
		finished = true
		GameState.bosses[boss_id] = true
		world.fx.burst(Vector2(cx, cy), 40, Color(1, 0.85, 0.6), 160.0, true)
		reward()
		queue_free()

const KNEEL_T := 1.6   # quanto tempo o chefe fica de joelhos antes de rebentar em luz
const DEATH_T := 3.2   # fim da morte: recompensas
var _burst_done := false

func reward() -> void:
	if world.trial_echo != "":
		world.requiem(Callable(world, "echo_won").bind(boss_id))
		return
	var R: Dictionary = REWARDS.get(boss_id, {})
	GameState.ash += int(R.get("ash", 0))
	var lines: Array = []
	var sp := "boss_" + boss_id
	for k in POST.get(boss_id, []):
		lines.append({"s": sp, "k": k})
	# o resto corre no mundo (este chefe desaparece já a seguir)
	world.boss_reward_flow(boss_id, R, lines)

# ------------------------------------------------------------------ desenho
func _process(delta: float) -> void:
	super._process(delta)
	visible = visible and _death_t < DEATH_T
	if dead:
		modulate.a = clampf(1.0 - (_death_t - (DEATH_T - 0.6)) / 0.6, 0.0, 1.0)
	_ghost_track()

## estados com pose própria: devolve {} para o normal
func _anim_state() -> Dictionary:
	return {}

func current_frame() -> Dictionary:
	if sh.is_empty():
		return {}
	var A: Dictionary = sh["meta"]["anims"]
	if dead:
		if _death_t < KNEEL_T:
			# de joelhos: pose de atordoado (ou de dor) enquanto treme
			var kn: String = "stagger" if A.has("stagger") else ("hurt" if A.has("hurt") else "idle")
			return Data.frame(sh, kn, fmod(_death_t * 3.0, float(A[kn]["frames"].size())))
		return Data.frame(sh, "death", minf((_death_t - KNEEL_T) * 7.0, A["death"]["frames"].size() - 0.1))
	var st := _anim_state()
	if not st.is_empty() and A.has(st["anim"]):
		if st.has("idx"):
			return Data.frame(sh, st["anim"], st["idx"])
		return _timed(st["anim"])
	if not atk.is_empty() and atk["name"] != "_repel":
		var an: String = anim_map.get(atk["name"], "atk_" + String(atk["s"].get("anim", atk["name"])))
		if A.has(an):
			var s: Dictionary = atk["s"]
			var d: float = s[atk["phase"]]
			return Data.phase_frame(sh, an, atk["phase"], atk["t"] / maxf(0.001, d))
	return super.current_frame()

func _life() -> Array:
	var L: Array = _stun_life(super._life(), dazed)
	var off: Vector2 = L[0]; var rot: float = L[1]; var sc: Vector2 = L[2]
	if dead:
		if _death_t < KNEEL_T:
			# cai de joelhos e treme
			var k := clampf(_death_t / 0.35, 0.0, 1.0)
			sc *= Vector2(1.0 + 0.06 * k, 1.0 - 0.1 * k)
			off.x += sin(_death_t * 70.0) * 1.2 * k
			rot += sin(_death_t * 9.0) * 0.03 * k
		return [off, rot, sc]
	if not atk.is_empty() and atk["name"] != "_repel":
		var st: Dictionary = atk["s"]
		var heavy: bool = st.get("armor", false) or String(st.get("tell", "")) == "red"
		if atk["phase"] == "wind":
			# antecipação: encolhe e inclina-se para trás a ganhar balanço; nos pesados treme no fim
			var k: float = clampf(atk["t"] / maxf(0.05, float(st["wind"])), 0.0, 1.0)
			var e := k * k * (3.0 - 2.0 * k)
			var amt := 1.0 if heavy else 0.6
			sc *= Vector2(1.0 + 0.05 * e * amt, 1.0 - 0.06 * e * amt)
			off.x -= facing * 3.5 * e * amt
			rot -= facing * 0.05 * e * amt
			if heavy and float(st["wind"]) - atk["t"] < 0.18:
				off.x += sin(t * 95.0) * 0.9
		elif atk["phase"] == "act" and atk["t"] < 0.16:
			# o golpe sai: estica para a frente e volta
			var q: float = 1.0 - atk["t"] / 0.16
			sc *= Vector2(1.0 + 0.09 * q, 1.0 - 0.06 * q)
			off.x += facing * 4.0 * q
			rot += facing * 0.05 * q
	elif on_ground and absf(vel.x) > 20 and not flying:
		# passo pesado: o corpo sobe e desce com cada passada
		var ph := t * clampf(absf(vel.x) / 22.0, 3.0, 9.0)
		off.y -= absf(sin(ph)) * 1.6
		rot += sin(ph) * 0.015
	if last_hit_t < 0.16:
		# recuo de chefe ao levar o golpe (além do pequeno tranco base)
		var h := 1.0 - last_hit_t / 0.16
		off.x -= facing * 2.5 * h
	return [off, rot, sc]

## rastos: cópias fantasma do corpo nos golpes e investidas rápidas — o movimento parece fluido e pesado
var _ghosts: Array = []
var _ghost_acc := 0.0
func _ghost_track() -> void:
	if dead or sh.is_empty() or not visible:
		_ghosts.clear(); return
	var fast: bool = absf(vel.x) > 210.0 or (not atk.is_empty() and atk["name"] != "_repel" and atk["phase"] == "act")
	_ghost_acc += get_process_delta_time()
	if fast and _ghost_acc > 0.035:
		_ghost_acc = 0.0
		_ghosts.push_front({"p": pos, "f": current_frame(), "fc": facing, "L": _life(), "a": 0.5})
		if _ghosts.size() > 5:
			_ghosts.pop_back()
	for g in _ghosts:
		g["a"] -= get_process_delta_time() * (2.2 if fast else 4.0)
	_ghosts = _ghosts.filter(func(g): return g["a"] > 0.02)

func _draw_add() -> void:
	for g in _ghosts:
		var L: Array = g["L"]
		var o: Vector2 = Vector2(g["p"]) - pos + Vector2(L[0])
		fx_add.draw_set_transform(o, L[1], Vector2(g["fc"] * bulk * L[2].x, bulk * L[2].y))
		Data.draw_frame(fx_add, sh, g["f"], Color(eye_col.r * 0.55, eye_col.g * 0.45, eye_col.b * 0.4, g["a"] * 0.55))
	fx_add.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	super._draw_add()

func _draw() -> void:
	_stun_stars(dazed)
	super._draw()
