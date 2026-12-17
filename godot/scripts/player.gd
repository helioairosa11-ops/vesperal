extends Actor
## O Desperto: movimento, combo de espada, esquiva, aparo, cura, queimadura. Valores iguais aos do jogo web.

const C := {
	"RUN": 160.0, "ACC_G": 1700.0, "ACC_A": 1350.0, "FRIC": 2100.0,
	"GRAV": 1350.0, "FALL_MUL": 1.2, "MAXFALL": 480.0, "JUMP": -452.0, "JUMP_CUT": 0.42, "DOUBLE": -412.0,
	"CLIMB_UP": 58.0, "CLIMB_UP_G": 80.0, "CLIMB_DOWN": 150.0, "CLIMB_STAM": 1.4, "CLIMB_STAM_G": 3.0, "CLIMB_HOP": -300.0,
	"COYOTE": 0.12, "JUMP_BUF": 0.15, "WALL_SLIDE": 70.0, "WALL_JVX": 240.0, "WALL_JVY": -430.0, "WALL_LOCK": 0.16,
	"PARRY": 0.2, "PARRY_LATE": 0.07, "IFRAMES": 0.9,
}
# golpes: tempos (s), alcance e caixa; anim = animação da folha hero2_espada
const ATK := {
	"l1": {"wind": 0.07, "act": 0.09, "rec": 0.2, "mult": 1.0, "lunge": 120.0, "knock": 150.0, "next": "l2", "box": [6, 4, 40, 34]},
	"l2": {"wind": 0.06, "act": 0.09, "rec": 0.22, "mult": 1.0, "lunge": 110.0, "knock": 150.0, "next": "l3", "box": [6, 4, 40, 34]},
	"l3": {"wind": 0.13, "act": 0.1, "rec": 0.32, "mult": 1.35, "lunge": 170.0, "knock": 260.0, "hitstop": 0.075, "box": [4, 0, 48, 42]},
	"air": {"wind": 0.05, "act": 0.09, "rec": 0.15, "mult": 1.0, "knock": 120.0, "next": "air2", "box": [4, 2, 40, 38]},
	"air2": {"wind": 0.05, "act": 0.09, "rec": 0.2, "mult": 1.0, "knock": 120.0, "box": [4, 2, 40, 38]},
	"up": {"wind": 0.06, "act": 0.1, "rec": 0.2, "mult": 1.0, "knock": 100.0, "box": [-22, 26, 44, 40]},
	"down": {"wind": 0.04, "act": 0.13, "rec": 0.15, "mult": 1.0, "knock": 80.0, "pogo": true, "box": [-18, -30, 36, 34]},
	"crouch": {"wind": 0.05, "act": 0.08, "rec": 0.2, "mult": 0.9, "knock": 120.0, "box": [6, 0, 42, 16]},
	"heavy": {"wind": 0.36, "act": 0.12, "rec": 0.38, "mult": 2.1, "lunge": 190.0, "knock": 340.0, "hitstop": 0.1, "box": [4, 0, 50, 42], "kind": "heavy"},
	"riposte": {"wind": 0.05, "act": 0.11, "rec": 0.3, "mult": 2.2, "knock": 320.0, "hitstop": 0.16, "lunge": 260.0, "box": [4, 4, 48, 34], "kind": "riposte"},
}
const WPN = preload("res://scripts/weapons.gd")
var shb: Dictionary     # hero2 sem a espada (para as outras armas)
var shwb: Dictionary    # hero2_espada sem a espada
var wtex: Dictionary = {}

## golpe nm com a arma equipada
func _mv(nm: String) -> Dictionary:
	return WPN.move(GameState.weapon_id, nm, ATK)

var sh: Dictionary
var shw: Dictionary
var action: Dictionary = {}
var coyote := 0.0
var jump_buf := 0.0
var attack_buf := 0.0
var heavy_buf := 0.0
var double_used := false
var air_dash := false
var iframes := 0.0
var dodge_cd := 0.0
var riposte_t := 0.0
var combo := ""
var combo_t := 0.0
var crouch := false
var wall_dir := 0
var climbing := false
var climb_side := 1
var climb_phase := 0.0
var climb_stam := 3.0
var wall_lock := 0.0
var burn := {}
var anim_key := "idle"
var wake_state := ""   # abertura: "lying" (deitada na cinza), "rising" (a levantar-se)
var anim_t := 0.0
var land_t := 0.0
var air_t := 0.0
var afterimages: Array = []
var parry_flash := 0.0
var heal_glow := 0.0
var pending_hit: Dictionary = {}
var parry_lock := 0.0   # depois de um aparo falhado: sem aparar por uns instantes
var _whiffs := 0
var _whiff_t := 0.0
var step_t := 0.0
var light: PointLight2D

func _ready() -> void:
	team = "player"
	size = Vector2(12, 30)
	gravity = C["GRAV"]; max_fall = C["MAXFALL"]
	max_hp = GameState.max_hp; hp = GameState.hp
	sh = Data.sheet("hero2"); shw = Data.sheet("hero2_espada")
	shb = Data.sheet("hero2_bare"); shwb = Data.sheet("hero2_espada_bare")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# imagens residuais da esquiva: silhueta pintada numa cor (Assets.drawTinted do jogo web)
	for addmode in [false, true]:
		var n := Node2D.new()
		var mt := ShaderMaterial.new(); mt.shader = Shader.new()
		mt.shader.code = "shader_type canvas_item;\n" + ("render_mode blend_add;\n" if addmode else "") + "void fragment() { COLOR = vec4(COLOR.rgb, texture(TEXTURE, UV).a * COLOR.a); }"
		n.material = mt
		n.show_behind_parent = true
		add_child(n)
		if addmode:
			ghost_add = n
		else:
			ghost_norm = n
		n.draw.connect(_draw_ghosts.bind(addmode))
	flash_node = Node2D.new()
	var fm := CanvasItemMaterial.new(); fm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	flash_node.material = fm
	add_child(flash_node)
	flash_node.draw.connect(_draw_flash)
	# a brasa no peito: luz quente que acompanha a protagonista
	light = PointLight2D.new()
	light.texture = world.light_tex
	light.color = Color(1.0, 0.62, 0.3)
	light.energy = 1.1
	light.texture_scale = 0.9
	light.position = Vector2(0, -19)
	add_child(light)

func busy() -> bool:
	return not action.is_empty()

func can_act() -> bool:
	if action.is_empty():
		return true
	var ph: String = action.get("phase", "")
	return ph == "rec" and action["t"] > action.get("rec", 0.2) * 0.2

func tick(dt: float) -> void:
	super.tick(dt)
	iframes = maxf(0.0, iframes - dt)
	dodge_cd = maxf(0.0, dodge_cd - dt)
	riposte_t = maxf(0.0, riposte_t - dt)
	combo_t = maxf(0.0, combo_t - dt)
	wall_lock = maxf(0.0, wall_lock - dt)
	parry_flash = maxf(0.0, parry_flash - dt * 3.0)
	GameState.lume = minf(100.0, GameState.lume + dt * 0.6)
	if GameState.lume >= 100.0 and not GameState.abilities.get("spell", false) and not GameState.flags.get("tip_lume_full", false):
		GameState.flags["tip_lume_full"] = true; world.toast(Data.t("tip_lume_full"))
	heal_glow = maxf(0.0, heal_glow - dt)
	jump_buf = maxf(0.0, jump_buf - dt)
	attack_buf = maxf(0.0, attack_buf - dt)
	heavy_buf = maxf(0.0, heavy_buf - dt)
	land_t = maxf(0.0, land_t - dt)
	land_squash = maxf(0.0, land_squash - dt * 4.0)
	attack_boxes.clear()
	_update_burn(dt)
	if dead:
		action["t"] = action.get("t", 0.0) + dt
		vel.x = move_toward(vel.x, 0, C["FRIC"] * dt)
		physics(dt)
		return
	parry_lock = maxf(0.0, parry_lock - dt)
	_whiff_t = maxf(0.0, _whiff_t - dt)
	# golpe à espera: aparo tardio (até 0,07 s depois)
	if not pending_hit.is_empty():
		pending_hit["t"] -= dt
		if _jp("parry") and parry_lock <= 0.0 and action.get("type", "") != "parry":
			_parried(pending_hit["box"])
			pending_hit = {}
		elif pending_hit["t"] <= 0:
			var b: Dictionary = pending_hit["box"]
			pending_hit = {}
			_take_damage(b)
	if _jp("jump"):
		jump_buf = C["JUMP_BUF"]
	if _jp("attack"):
		attack_buf = 0.12
	if _jp("heavy"):
		heavy_buf = 0.1
	var ax := _ax("left", "right")
	ax = signf(ax)
	var up := _pr("up")
	var down := _pr("down")
	if ax != 0 and wall_lock <= 0 and (action.is_empty() or action.get("can_turn", false)):
		facing = int(ax)
	crouch = on_ground and down and action.is_empty()
	# ---- iniciar ações
	if _jp("parry") and (action.is_empty() or can_act()) and action.get("type", "") != "parry" and parry_lock <= 0.0:
		_start_parry()
	elif action.is_empty() or can_act():
		_try_actions(ax, up, down)
	# ---- movimento horizontal
	var speed: float = C["RUN"] * (0.0 if crouch else 1.0)
	var target := ax * speed
	var acc: float = C["ACC_G"] if on_ground else C["ACC_A"]
	if not action.is_empty():
		match action["type"]:
			"dodge":
				target = vel.x; acc = 0.0
			"attack":
				if on_ground:
					var late: bool = action["phase"] == "rec" and action["t"] > action["rec"] * 0.3
					target = action.get("lunge_v", 0.0) + ax * speed * (0.8 if late else 0.3)
					acc = C["ACC_G"] if late else C["FRIC"] * 1.2
				else:
					target = ax * speed * 0.9
			"heal":
				target = ax * speed * 0.25
			"parry":
				target = 0.0 if on_ground else vel.x; acc = C["FRIC"]
			"hurt":
				target = vel.x; acc = 500.0
	if wall_lock > 0:
		acc = 0.0
	if acc > 0:
		var a2: float = C["FRIC"] if (ax == 0 and on_ground and action.is_empty()) else acc
		vel.x = move_toward(vel.x, target, a2 * dt)
	# ---- gravidade, parede
	var grav: float = C["GRAV"]
	max_fall = C["MAXFALL"]
	if action.get("type", "") == "dodge" and action.get("air", false):
		grav = 0.0
	# parede (como no jogo web, player.js): agarra-se e trepa — cima sobe, baixo desliza, nada fica agarrada — com
	# fôlego limitado (renova-se no chão); no topo sobe por cima do rebordo. A Garra (abilities.wall) dá mais fôlego,
	# subida mais rápida, o impulso pela parede acima e o salto de parede.
	wall_dir = 0
	var garra: bool = GameState.abilities.get("wall", false)
	var climb_now := false
	if on_ground and up and ax != 0 and action.is_empty() and not crouch and _touch_wall(int(ax)):
		on_ground = false; pos.y -= 1; vel.y = -30; climbing = true; climb_side = int(ax)
	if not on_ground and (action.is_empty() or action.get("type", "") == "attack"):
		var wd: int = int(ax) if ax != 0 else (climb_side if climbing and (up or down) else 0)
		if wd != 0 and _touch_wall(wd) and (vel.y > -40 or climbing):
			wall_dir = wd; air_dash = false; double_used = false
			if action.is_empty() and climb_stam > 0:
				climb_now = true; climb_side = wd; facing = wd
				vel.y = -(C["CLIMB_UP_G"] if garra else C["CLIMB_UP"]) if up else (C["CLIMB_DOWN"] if down else 0.0)
				grav = 0.0
				climb_stam -= dt * (1.0 if up else (0.0 if down else 0.32))
				if up or down:
					climb_phase = fmod(climb_phase + dt * (1.8 if up else 2.6), 1.0)
				# topo da parede: a cabeça já passa o rebordo → sobe por cima
				if (up or int(ax) == wd) and not down and not world.room.rect_solid(Rect2(pos + Vector2(wd * 2, -4), Vector2(size.x, 10))):
					vel.y = -250; vel.x = wd * 110; wall_lock = 0.2; climb_now = false; world.audio.sfx("jump", 0.3)
			else:
				max_fall = C["WALL_SLIDE"]
	climbing = climb_now
	if on_ground:
		climb_stam = C["CLIMB_STAM_G"] if garra else C["CLIMB_STAM"]; climbing = false
	if vel.y > 0 and max_fall != C["WALL_SLIDE"] and action.get("type", "") != "dodge":
		grav *= C["FALL_MUL"]
	gravity = grav
	# ---- salto
	coyote = C["COYOTE"] if on_ground else maxf(0.0, coyote - dt)
	if on_ground:
		double_used = false; air_dash = false
	if jump_buf > 0 and (action.is_empty() or action.get("type", "") in ["attack"] and action["phase"] == "rec"):
		if on_ground and down and _on_platform():
			drop_through = true; jump_buf = 0
			get_tree().create_timer(0.25).timeout.connect(func(): drop_through = false)
		elif coyote > 0:
			_jump(C["JUMP"]); coyote = 0
		elif climbing and up and GameState.abilities.get("wall", false) and climb_stam > 0.2:
			vel.y = C["CLIMB_HOP"]; climb_stam -= 0.4; jump_buf = 0; world.audio.sfx("jump", 0.35)
		elif wall_dir != 0:
			climbing = false
			vel.x = -wall_dir * C["WALL_JVX"]; facing = -wall_dir; wall_lock = C["WALL_LOCK"]
			_jump(C["WALL_JVY"])
		elif GameState.abilities.get("double", false) and not double_used:
			double_used = true; _jump(C["DOUBLE"])
	if _jr("jump") and vel.y < 0:
		vel.y *= C["JUMP_CUT"]
	var was_ground := on_ground
	var fall_v := vel.y
	var res := physics(dt)
	if res["landed"] and not was_ground and fall_v > 200:
		land_t = 0.18
		land_squash = minf(1.0, fall_v / 600.0)
		world.audio.sfx("land", minf(1.0, fall_v / 500.0))
		world.fx.burst_o(cx, bottom, 6, {"color": "#8a8078", "speed": 60.0, "angle": -PI / 2, "spread": 2.6, "life": 0.4, "size": 1.4, "g": 200.0})
	air_t = 0.0 if on_ground else air_t + dt
	if on_ground and absf(vel.x) > 60 and action.is_empty():
		step_t -= dt * absf(vel.x) / 160.0
		if step_t <= 0:
			step_t = 0.3
			world.audio.sfx("step_stone", 0.35)
	_update_action(dt)
	_lava_t = maxf(0.0, _lava_t - dt)
	# perigos (espinhos, lava)
	var tx := floori(cx / 20.0)
	var ty := floori((bottom - 2) / 20.0)
	# último chão seguro (pedra firme, sem perigo por baixo nem ao lado): é para lá que a lava devolve
	if on_ground and not world.room.is_hazard(tx, ty) and world.room.is_solid_tile(tx, floori((bottom + 2) / 20.0)) \
			and not world.room.is_hazard(floori((pos.x - 6) / 20.0), floori((bottom + 2) / 20.0)) and not world.room.is_hazard(floori((pos.x + size.x + 6) / 20.0), floori((bottom + 2) / 20.0)):
		lava_safe = pos
	if world.room.tile(tx, ty) == "L" or world.room.tile(tx, floori((bottom - 8) / 20.0)) == "L":
		_lava()
	elif world.room.is_hazard(tx, ty) and iframes <= 0:
		_take_damage({"dmg": 20.0, "knock": 200.0, "src": null, "unblockable": true})
	# rasto da esquiva
	for g in afterimages:
		g["a"] -= dt * 2.2
	afterimages = afterimages.filter(func(g): return g["a"] > 0)

var lava_safe := Vector2.INF
var _lava_t := 0.0

## cair na lava: queima, salpica e volta ao último chão seguro (em vez de ficar a levar dano lá dentro)
func _lava() -> void:
	if _lava_t > 0.0 or dead:
		return
	_lava_t = 0.6
	world.fx.gvfx("fire", {"pos": Vector2(cx, bottom - 4.0), "mode": "burst", "power": 1.0})
	world.audio.sfx("fire", 0.8)
	var was_if := iframes
	iframes = 0.0
	_take_damage({"dmg": 20.0, "knock": 0.0, "src": null, "unblockable": true})
	if dead or hp <= 0:
		return
	if lava_safe != Vector2.INF:
		pos = lava_safe; prev_pos = pos
	vel = Vector2.ZERO
	iframes = maxf(iframes, maxf(was_if, 1.0))

func _on_platform() -> bool:
	var ty := floori((bottom + 1) / 20.0)
	return world.room.is_platform(floori(cx / 20.0), ty)

func _jump(v: float) -> void:
	var dbl := not on_ground and double_used and air_t > 0.0
	vel.y = v; jump_buf = 0; on_ground = false
	world.audio.sfx("jump", 0.8 if dbl else 0.5)
	if dbl:
		world.fx.burst_o(cx, bottom, 12, {"color": "#d8c8b0", "speed": 90.0, "angle": PI / 2, "spread": 2.2, "life": 0.45, "size": 1.6})
		world.audio.sfx("moth", 0.5)
	else:
		world.fx.burst_o(cx, bottom, 5, {"color": "#8a8078", "speed": 50.0, "angle": -PI / 2, "spread": 2.8, "life": 0.3, "size": 1.2})
	if action.get("type", "") == "attack":
		action = {}

func _try_actions(ax: float, up: bool, down: bool) -> void:
	if _jp("heal") and on_ground:
		_start_heal(); return
	if _jp("spell") and action.is_empty():
		_start_spell(); return
	if _jp("dodge") and dodge_cd <= 0:
		if on_ground or not air_dash:
			_start_dodge(ax); return
	if not action.is_empty() and action.get("phase", "") != "rec":
		return
	if heavy_buf > 0 and riposte_t <= 0:
		heavy_buf = 0; attack_buf = 0
		if ax != 0:
			facing = int(ax)
		_start_attack("heavy")
		world.audio.sfx("charge", 0.5)
		return
	if attack_buf > 0:
		attack_buf = 0
		if ax != 0:
			facing = int(ax)
		var nm := ""
		if riposte_t > 0:
			nm = "riposte"
		elif not on_ground and down:
			nm = "down"
		elif up:
			nm = "up"
		elif crouch:
			nm = "crouch"
		elif not on_ground:
			var nxa: String = _mv(combo).get("next", "") if combo in ["air"] and combo_t > 0 else ""
			nm = nxa if nxa != "" else "air"
		else:
			var nxg: String = _mv(combo).get("next", "") if combo in ["l1", "l2", "l3"] and combo_t > 0 else ""
			nm = nxg if nxg != "" else "l1"
		_start_attack(nm)

## Centelha (startSpell do jogo web): gasta um terço do Lume e lança uma faísca de fogo
func _start_spell() -> void:
	if not GameState.abilities.get("spell", false):
		return
	if GameState.lume < 33:
		world.toast(Data.t("msg_no_lume")); world.audio.sfx("ui_back"); return
	action = {"type": "spell", "t": 0.0, "fired": false, "can_turn": false}

func _start_attack(nm: String) -> void:
	var d: Dictionary = _mv(nm)
	action = {"type": "attack", "name": nm, "phase": "wind", "t": 0.0, "wind": d["wind"], "act": d["act"], "rec": d["rec"], "id": Actor.new_attack_id(), "can_turn": false}
	combo = nm; combo_t = d["wind"] + d["act"] + d["rec"] + 0.25
	if nm == "riposte":
		riposte_t = 0

## a lâmina na pedra (player.js): parte paredes falsas (F) e, com o golpe carregado, as rachadas (C)
func _wall_contact(r: Rect2) -> void:
	if action.get("walled", false):
		return
	var T: float = world.room.T
	var cells: Array = []
	for fy in [0.3, 0.6]:
		for fx2 in [0.5, 0.85, 1.0]:
			var px: float = r.position.x + r.size.x * (fx2 if facing > 0 else 1.0 - fx2)
			cells.append(Vector2i(floori(px / T), floori((r.position.y + r.size.y * fy) / T)))
	for c in cells:
		var ch: String = world.room.tile(c.x, c.y)
		if ch == "" or world.room.broken.has(c):
			continue
		if ch == "F" or (ch == "C" and action.get("charged", false)):
			world.break_wall(c.x, c.y); action["walled"] = true; return
	for c in cells:
		var ch2: String = world.room.tile(c.x, c.y)
		if (ch2 == "#" or ch2 == "C" or ch2 == "X") and not world.room.broken.has(c):
			action["walled"] = true
			world.audio.sfx("block", 0.5)
			if ch2 == "C":
				world.toast(Data.t("hint_charge" if GameState.abilities.get("forge", false) else "hint_cracked"))
			return

func _start_dodge(ax: float) -> void:
	var air := not on_ground
	if ax != 0:
		facing = int(ax)
	var short: bool = air and not GameState.abilities.get("dash", false)
	# Navalhas: corpo leve, esquiva mais rápida e que volta mais cedo
	var nimble: bool = GameState.weapon_id == "navalhas"
	var dmul := 0.75 if nimble else 1.0
	action = {"type": "dodge", "t": 0.0, "dur": ((0.13 if short else 0.2) if air else 0.34) * dmul, "air": air, "short": short, "dir": facing, "inv": false, "nimble": nimble}
	if air:
		air_dash = true; vel.y = 0
	dodge_cd = (0.3 if air else 0.32) * (0.55 if nimble else 1.0)
	world.audio.sfx("dodge")
	world.fx.burst_o(cx, bottom - 2, 8, {"color": "#c8b8a8" if air else "#7a7068", "speed": 70.0, "angle": PI if facing > 0 else 0.0, "spread": 1.0, "life": 0.4, "size": 1.6})

func _start_parry() -> void:
	action = {"type": "parry", "t": 0.0, "phase": "act", "window": C["PARRY"], "dur": 0.38, "success": false, "can_turn": true}
	if not pending_hit.is_empty():
		_parried(pending_hit["box"]); pending_hit = {}

func _start_heal() -> void:
	if GameState.flasks <= 0:
		world.audio.sfx("ui_back"); world.toast(Data.t("msg_no_flasks")); return
	if hp >= max_hp:
		world.toast(Data.t("msg_full_hp")); return
	action = {"type": "heal", "t": 0.0, "dur": 0.85, "done": false}
	world.audio.sfx("charge", 0.4)
	world.fx.art("heal", cx, pos.y + size.y + 1, {"h": 44.0, "life": 1.1, "follow": self, "alpha": 0.6})

func _update_action(dt: float) -> void:
	if action.is_empty():
		return
	action["t"] += dt
	match action["type"]:
		"attack":
			var d: Dictionary = _mv(action["name"])
			var wd: Dictionary = WPN.def(GameState.weapon_id)
			if action["name"] == "heavy" and action["phase"] == "wind" and GameState.abilities.get("forge", false) and _pr("heavy"):
				action["charge"] = minf(2.2, action.get("charge", 0.0) + dt)
				if action["t"] >= action["wind"]:
					action["t"] = action["wind"] - 0.001
					if action["charge"] > 0.65 and not action.get("charged", false):
						action["charged"] = true; world.audio.sfx("charge_ready")
						world.fx.burst_o(cx, cy, 14, {"color": "#ffb060", "speed": 90.0, "life": 0.4, "size": 1.8})
				elif randf() < 0.5:
					world.fx.burst_o(cx + facing * 10, cy - 2, 1, {"color": "#ffa040", "speed": 30.0, "life": 0.3, "size": 1.4})
			if action["phase"] == "wind" and action["t"] >= action["wind"]:
				action["phase"] = "act"; action["t"] = 0.0; action["hits"] = 0
				action["lunge_v"] = facing * d.get("lunge", 0.0) if on_ground else 0.0
				_style_fx(WPN.style(GameState.weapon_id, action["name"]).get("fx", ""), true)
				punch_tween(Vector2(1.1, 0.92), 0.05, 0.22)
				var strong: bool = d.get("kind", "") == "riposte" or float(d["mult"]) >= 1.3
				world.audio.sfx(wd["sfx"][1] if strong else wd["sfx"][0])
				if d.get("wave", false):
					# Lâmina do Espírito: o terceiro golpe solta uma onda espiritual
					world.spawn_projectile({"pos": Vector2(cx + facing * 14, cy - 4), "vel": Vector2(facing * 300.0, 0), "size": Vector2(14, 22), "dmg": round(GameState.blade_dmg() * 0.7),
						"kind": "spiritwave", "color": Color("#c8b0ff"), "life": 0.55, "player_spell": true, "solid": false})
				# esforço na voz: sempre no golpe forte, às vezes nos rápidos
				var big: bool = action["name"] in ["l3", "riposte"]
				if big:
					world.audio.sfx("grunt_heavy", 0.8)
				elif randf() < 0.5:
					world.audio.sfx("grunt", 0.55)
			elif action["phase"] == "act":
				if WPN.style(GameState.weapon_id, action["name"]).get("ghost", false) and randf() < 0.8:
					afterimages.append({"p": Vector2(cx, bottom), "f": facing, "fr": _current_frame(), "sh": shwb, "a": 0.45, "inv": false})
				# golpes múltiplos (navalhas): cada fatia do golpe é um acerto novo
				if d.get("multi", 0) > 0 and action["t"] > float(action["act"]) / float(d["multi"]) * (action.get("hits", 0) + 1):
					action["hits"] = action.get("hits", 0) + 1; action["id"] = Actor.new_attack_id()
				var b: Array = d["box"].duplicate()
				var rc: float = wd.get("reach", 1.0)
				if action["name"] in ["up", "down"]:
					b[3] *= rc
				else:
					b[2] *= rc
				var r: Rect2
				if action["name"] == "up":
					r = Rect2(cx + b[0], pos.y - b[1] - b[3] + 30, b[2], b[3])
				elif action["name"] == "down":
					r = Rect2(cx + b[0], bottom + b[1] + b[3] - 34, b[2], b[3])
				else:
					r = front(b[0], b[1], b[2], b[3])
				var hmul: float = (1.5 if action.get("charged", false) else 1.0) * (1.35 if action["name"] == "heavy" and "r_hrolf_hammer" in GameState.equipped else 1.0)
				attack_boxes.append({"rect": r, "dmg": GameState.blade_dmg() * d["mult"] * float(wd["dmg"]) * hmul * (1.3 if GameState.buffs.get("oil", 0.0) > 0 else 1.0), "id": action["id"], "knock": d["knock"], "kind": d.get("kind", "slash"), "pogo": d.get("pogo", false), "hitstop": d.get("hitstop", 0.05), "src": self, "wpn": GameState.weapon_id})
				_wall_contact(r)
				if action["t"] >= action["act"]:
					_style_fx(WPN.style(GameState.weapon_id, action["name"]).get("fx", ""), false)
					action["phase"] = "rec"; action["t"] = 0.0; action["lunge_v"] = 0.0
					if d.get("shock", false) and on_ground:
						# Malho: o fim do segundo golpe racha o chão em duas ondas
						world.shake(0.3); world.audio.sfx("crush", 0.7)
						for sd in [-1, 1]:
							world.spawn_projectile({"pos": Vector2(cx + sd * 10, bottom - 6), "vel": Vector2(sd * 230.0, 0), "size": Vector2(16, 10), "dmg": round(GameState.blade_dmg() * 0.8),
								"kind": "shockwave", "color": Color("#d0a070"), "life": 0.5, "player_spell": true, "solid": false})
			elif action["phase"] == "rec" and action["t"] >= action["rec"]:
				action = {}
		"dodge":
			# velocidade, janela de invulnerabilidade e rasto iguais ao jogo web (player.js)
			var a := action
			var k: float = a["t"] / a["dur"]
			var sp: float = (240.0 if a["short"] else 330.0) if a["air"] else lerpf(300.0, 110.0, k * k)
			if a.get("nimble", false):
				sp *= 1.3
			vel.x = a["dir"] * sp
			if a["air"] and not a["short"]:
				vel.y = 0
			var tt: float = a["t"]
			a["inv"] = ((tt > 0.02 and tt < 0.09) if a["short"] else (tt > 0.02 and tt < 0.15)) if a["air"] else (tt > 0.04 and tt < 0.26)
			if randf() < 0.7 or a["inv"]:
				afterimages.append({"p": Vector2(cx, bottom), "f": facing, "fr": _current_frame(), "sh": sh, "a": 0.6 if a["inv"] else 0.4, "inv": a["inv"]})
			if a["inv"] and randf() < 0.9:
				world.fx.emit({"x": cx - a["dir"] * randf_range(4, 12), "y": pos.y + randf_range(4, size.y - 2), "vx": -a["dir"] * randf_range(160, 260), "vy": 0.0, "drag": 6.0,
					"life": randf_range(0.12, 0.22), "size": randf_range(2, 3.2), "color": ["#d8ccff", "#a898f0", "#ffffff"].pick_random(), "add": true, "kind": "line"})
			if a["t"] >= a["dur"]:
				action = {}
				if not a["air"]:
					vel.x *= 0.5
		"parry":
			if action["t"] >= action["dur"]:
				if not action.get("success", false):
					# aparo falhado: a guarda fica aberta um instante (não dá para carregar sem parar)
					_whiffs = _whiffs + 1 if _whiff_t > 0.0 else 1
					_whiff_t = 1.4
					parry_lock = [0.35, 0.6, 0.9][mini(_whiffs - 1, 2)]
				else:
					_whiffs = 0
				action = {}
		"spell":
			vel.x = move_toward(vel.x, 0, 900 * dt)
			if not action["fired"] and action["t"] > 0.14:
				action["fired"] = true; GameState.lume -= 33.0
				var dmg := 22.0
				world.spawn_projectile({"pos": Vector2(cx + facing * 12, cy - 4), "vel": Vector2(facing * 380.0, 0), "size": Vector2(12, 10), "dmg": dmg,
					"kind": "spark", "color": Color("#ffb040"), "life": 1.4, "trail": true, "player_spell": true})
				world.audio.sfx("spell"); vel.x = -facing * 60.0
			if action["t"] > 0.42:
				action = {}
		"heal":
			if randf() < 0.5:
				world.fx.emit({"x": cx + randf_range(-8, 8), "y": bottom - randf_range(0, 20), "vy": -40.0, "life": 0.6, "size": 1.4, "color": "#ffd080", "add": true, "shrink": true})
			if not action["done"] and action["t"] >= action["dur"]:
				action["done"] = true
				GameState.flasks -= 1
				hp = minf(max_hp, hp + round(max_hp * 0.45)); GameState.hp = int(hp)
				heal_glow = 0.8; burn = {}
				world.fx.burst_o(cx, cy, 20, {"color": "#ffd890", "speed": 90.0, "life": 0.7, "size": 1.8, "add": true})
				world.audio.sfx("heal")
			if action["t"] >= action["dur"]:
				action = {}
		"hurt":
			if action["t"] >= 0.32:
				action = {}

## um golpe inimigo chegou: aparo, esquiva, ou dano
func receive(box: Dictionary) -> void:
	if dead or iframes > 0:
		return
	if action.get("type", "") == "dodge" and action.get("inv", false):
		if not action.get("perfect", false):
			action["perfect"] = true
			world.fx.burst_o(cx, cy, 10, {"color": "#d0c0ff", "speed": 60.0, "life": 0.4, "size": 1.4, "add": true})
		return
	# só se apara o que vem pela frente: de costas leva-se o golpe
	var parryable: bool = box.get("parryable", true) and not box.get("unblockable", false) and _from_front(box)
	if action.get("type", "") == "parry" and action["t"] <= action["window"] and parryable:
		_parried(box); return
	if parryable and pending_hit.is_empty():
		pending_hit = {"t": C["PARRY_LATE"], "box": box}
		return
	_take_damage(box)

## o golpe vem do lado para onde ela está virada? (projéteis: pela posição do projétil; corpo a corpo: pelo atacante)
func _from_front(box: Dictionary) -> bool:
	var sx: float
	var src = box.get("src")
	if not box.get("projectile", false) and src != null and is_instance_valid(src) and "cx" in src:
		sx = float(src.cx)
	else:
		sx = (box["rect"] as Rect2).get_center().x if box.has("rect") else cx + facing
	var d: float = sx - cx
	return absf(d) < 4.0 or signf(d) == float(facing)

var parries_done := 0
func _parried(box: Dictionary) -> void:
	parries_done += 1
	action = {"type": "parry", "t": 0.0, "phase": "act", "window": 0.0, "dur": 0.3, "success": true, "can_turn": false}
	riposte_t = 0.9
	parry_flash = 1.0
	GameState.lume = minf(100.0, GameState.lume + 25.0)
	iframes = maxf(iframes, 0.2)
	var src = box.get("src")
	world.fx.parry(cx + facing * 14, pos.y + 12, facing)
	world.hitstop(0.14)
	world.shake(0.25)
	world.flash_screen(Color.WHITE, 0.35)
	world.audio.sfx("parry")
	if src != null and is_instance_valid(src) and src.has_method("on_parried") and not box.get("projectile", false):
		src.on_parried()
	elif box.get("projectile", false) and src != null and is_instance_valid(src):
		if src.get("reflectable"):
			src.reflect()
		else:
			src.queue_free_safe()

func is_fire(box: Dictionary) -> bool:
	if box.get("fire", false):
		return true
	var src = box.get("src")
	return src != null and is_instance_valid(src) and src.has_method("is_fire_source") and src.is_fire_source()

func _take_damage(box: Dictionary) -> void:
	if dead or iframes > 0:
		return
	var dmg: float = box.get("dmg", 10.0) * (0.7 if GameState.buffs.get("incense", 0.0) > 0 else 1.0)
	hp = maxf(0.0, hp - dmg); GameState.hp = int(hp)
	flash = 0.15
	iframes = C["IFRAMES"]
	var src = box.get("src")
	var dir := -facing
	if src != null and is_instance_valid(src):
		dir = 1 if cx >= src.cx else -1
	vel = Vector2(dir * box.get("knock", 160.0), -200)
	action = {"type": "hurt", "t": 0.0}
	world.fx.hurt(cx, cy - 4, dir)
	world.hitstop(0.08); world.shake(0.3)
	world.audio.sfx("hurt"); world.flash_screen(Color("#a01010"), 0.24); world.hurt = 1.0
	if hp <= 0:
		_die(); return
	if is_fire(box):
		burn = {"t": 3.0, "tick": 0.6}

func _update_burn(dt: float) -> void:
	if burn.is_empty() or dead:
		return
	var k := 3.0 if action.get("type", "") == "dodge" else 1.0
	burn["t"] -= dt * k
	burn["tick"] -= dt
	if randf() < 0.5:
		world.fx.ember(Vector2(cx + randf_range(-6, 6), pos.y + randf_range(4, 26)))
	if burn["tick"] <= 0:
		burn["tick"] = 0.6
		if hp > 1:
			hp = maxf(1.0, hp - 3.0); GameState.hp = int(hp); flash = 0.06
	if burn["t"] <= 0:
		burn = {}

func _die() -> void:
	dead = true
	action = {"type": "dead", "t": 0.0}
	world.audio.sfx("death")
	world.on_player_dead()

## "punch" do golpe (Tween): estica para a frente quando o golpe sai, encolhe ao acertar, volta com elasticidade
var punch := Vector2.ONE
var _punch_tw: Tween
func punch_tween(to: Vector2, t_in: float, t_out: float) -> void:
	if _punch_tw:
		_punch_tw.kill()
	_punch_tw = create_tween()
	_punch_tw.tween_property(self, "punch", to, t_in).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_punch_tw.tween_property(self, "punch", Vector2.ONE, t_out).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func on_hit_enemy(box: Dictionary) -> void:
	punch_tween(Vector2(0.93, 1.07), 0.04, 0.18)
	if box.get("pogo", false):
		vel.y = -380; double_used = false; air_dash = false
		action = {}

func _touch_wall(d: int) -> bool:
	return world.room.rect_solid(Rect2(pos + Vector2(d * 2, 2), size - Vector2(0, 8)))

# ------------------------------------------------------------------ desenho
func _current_frame() -> Dictionary:
	var k := anim_key
	if action.get("type", "") == "attack":
		var nm: String = action["name"]
		# arma com folha própria (golpes desenhados com essa arma na mão)
		var wsh := _wsheet()
		if not wsh.is_empty() and wsh["meta"]["anims"].has(nm):
			var wd: float = action[action["phase"]]
			var wa: Dictionary = wsh["meta"]["anims"][nm]
			if wa.get("phases") != null:
				return Data.phase_frame(wsh, nm, action["phase"], action["t"] / maxf(wd, 0.001))
			var wn: int = wa["frames"].size()
			var j0 := 0.0; var j1 := wn * 0.35
			if action["phase"] == "act":
				j0 = wn * 0.35; j1 = wn * 0.65
			elif action["phase"] == "rec":
				j0 = wn * 0.65; j1 = wn
			return Data.frame(wsh, nm, j0 + (j1 - j0) * clampf(action["t"] / maxf(wd, 0.001), 0, 0.999))
		var stl: Dictionary = WPN.style(GameState.weapon_id, nm)
		if stl.has("anim"):
			nm = stl["anim"]
		if not shw["meta"]["anims"].has(nm):
			nm = "l3" if nm == "l4" else "l1"
		var d: float = action[action["phase"]]
		var a: Dictionary = shw["meta"]["anims"][nm]
		var n: int = a["frames"].size()
		# wind = primeiro terço, act = meio, rec = resto
		var i0 := 0.0; var i1 := n * 0.3
		if action["phase"] == "act":
			i0 = n * 0.3; i1 = n * 0.6
		elif action["phase"] == "rec":
			i0 = n * 0.6; i1 = n
		return Data.frame(shw, nm, i0 + (i1 - i0) * clampf(action["t"] / maxf(d, 0.001), 0, 0.999))
	if action.get("type", "") == "parry":
		return Data.frame(shw, "parry", action["t"] * 18.0)
	if k == "climb":
		return Data.frame(sh, k, climb_phase * float(sh["meta"]["anims"][k]["frames"].size()))
	return Data.frame(sh, k, anim_t * float(sh["meta"]["anims"][k]["fps"]))

func _pick_anim(dt: float) -> void:
	if wake_state != "":
		if anim_key != "wake":
			anim_key = "wake"; anim_t = 0.0
		if wake_state == "rising":
			anim_t += dt
		return
	var k := "idle"
	var tp: String = action.get("type", "")
	if dead:
		k = "death"
	elif tp == "dodge":
		k = "airdash" if action.get("air", false) else "dodge"
	elif tp == "hurt":
		k = "hurt"
	elif tp == "heal":
		k = "heal"
	elif not on_ground:
		if climbing:
			k = "climb" if absf(vel.y) > 5 else "climbIdle"
		elif wall_dir != 0:
			k = "wall"
		elif vel.y < -60:
			k = "double" if double_used else "jump"
		elif vel.y < 60:
			k = "apex"
		else:
			k = "fall"
	elif crouch:
		k = "crawl" if absf(vel.x) > 10 else "crouchIdle"
	elif land_t > 0:
		k = "land"
	elif absf(vel.x) > 120:
		k = "run"
	elif absf(vel.x) > 12:
		k = "walk"
	if k != anim_key:
		anim_key = k; anim_t = 0.0
	else:
		anim_t += dt

func _process(delta: float) -> void:
	_pick_anim(delta)
	sync_node()
	light.energy = 1.0 + 0.15 * sin(t * 7.0) + heal_glow + parry_flash * 0.8

var flash_node: Node2D
var land_squash := 0.0
var _last_sh: Dictionary = {}
var _last_f: Dictionary = {}

## clarão de dano: o fotograma por cima em aditivo, 1 + 0,6 (Assets.drawFlash duas vezes)
func _draw_flash() -> void:
	if flash <= 0 or _last_f.is_empty():
		return
	var sx := 1.0; var sy := 1.0
	if land_squash > 0:
		sx = 1.0 + land_squash * 0.12; sy = 1.0 - land_squash * 0.1
	flash_node.draw_set_transform(Vector2.ZERO, 0, Vector2(facing * sx, sy))
	Data.draw_frame(flash_node, _last_sh, _last_f, Color(1, 1, 1, 1))
	Data.draw_frame(flash_node, _last_sh, _last_f, Color(1, 1, 1, 0.6))
	flash_node.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

var ghost_norm: Node2D
var ghost_add: Node2D

## invulnerável: rasto claro e esticado (#7a6ad8, aditivo); os outros, sombra azul (#3a5aa0)
func _draw_ghosts(addmode: bool) -> void:
	var n: Node2D = ghost_add if addmode else ghost_norm
	for g in afterimages:
		if g["fr"].is_empty() or g["inv"] != addmode:
			continue
		if addmode:
			n.draw_set_transform(g["p"] - position, 0, Vector2(g["f"] * 1.12, 0.94))
			Data.draw_frame(n, g["sh"], g["fr"], Color(Color("#7a6ad8"), g["a"] * 0.6))
		else:
			n.draw_set_transform(g["p"] - position, 0, Vector2(g["f"], 1))
			Data.draw_frame(n, g["sh"], g["fr"], Color(Color("#3a5aa0"), g["a"] * 0.45))
	n.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

func _draw() -> void:
	if sh.is_empty():
		return
	ghost_norm.queue_redraw(); ghost_add.queue_redraw()
	# escala como no jogo web: achata ao aterrar, estica na esquiva
	var sx := 1.0; var sy := 1.0
	if land_squash > 0:
		sx = 1.0 + land_squash * 0.12; sy = 1.0 - land_squash * 0.1
	if action.get("type", "") == "dodge":
		var kk := sin(minf(1.0, action["t"] / action["dur"]) * PI)
		sx *= 1.0 + 0.14 * kk; sy *= 1.0 - 0.08 * kk
	sx *= punch.x; sy *= punch.y
	draw_set_transform(Vector2.ZERO, 0, Vector2(facing * sx, sy))
	var f := _current_frame()
	var useweapon: bool = action.get("type", "") in ["attack", "parry"]
	var mod := Color.WHITE
	if iframes > 0.06 and iframes < 0.9 and not dead and int(floor(t * 20.0)) % 2 == 0:
		mod.a = 0.5
	_last_sh = shw if useweapon else sh
	_last_f = f
	var wid: String = GameState.weapon_id
	var wsh := _wsheet()
	if useweapon and action.get("type", "") == "attack" and not wsh.is_empty() and wsh["meta"]["anims"].has(String(action["name"])):
		_last_sh = wsh
		Data.draw_frame(self, wsh, f, mod)
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		flash_node.queue_redraw()
		return
	var swb := _swing()
	if absf(swb[1]) > 0.001 or swb[2] > 0.0:
		# peso da arma no corpo: inclina para trás na antecipação e para a frente no golpe, agacha nos pesados
		draw_set_transform(Vector2(0, swb[2]), swb[1] * facing, Vector2(facing * sx, sy))
	if wid == "desperto" or shb.is_empty():
		Data.draw_frame(self, _last_sh, f, mod)
	else:
		# outra arma: corpo sem a espada e a arma presa à mão, no ângulo da lâmina desse quadro
		var g = (f.get("pts") if f.get("pts") else {}).get("grip")
		var front: bool = g == null or g.size() < 4 or int(g[3]) == 1
		if g != null and not front:
			_draw_weapon(wid, f, g, mod)
		Data.draw_frame(self, shwb if useweapon else shb, f, mod)
		if g != null and front:
			_draw_weapon(wid, f, g, mod)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	flash_node.queue_redraw()

## efeitos próprios de cada arma: o malho esmaga o chão, as navalhas riscam o ar, a alabarda estoca
## cor e alcance do rasto de cada arma
const WFX := {"desperto": [Color(1, 0.6, 0.25), 26.0], "navalhas": [Color(1, 0.86, 0.6), 20.0], "malho": [Color(1, 0.52, 0.18), 30.0],
	"alabarda": [Color(0.95, 0.82, 0.6), 34.0], "espirito": [Color(0.72, 0.58, 1.0), 28.0], "montante": [Color(1, 0.42, 0.18), 34.0]}
func wfx_col() -> Color:
	return WFX.get(GameState.weapon_id, WFX["desperto"])[0]

## efeitos próprios de cada arma (cenas Godot em vfx/): rasto do golpe a varrer, e o malho/montante a partir o chão
func _style_fx(kind: String, start: bool) -> void:
	var fx = world.fx
	var W: Array = WFX.get(GameState.weapon_id, WFX["desperto"])
	var col: Color = W[0]; var R: float = W[1]
	var nm: String = action.get("name", "")
	if start:
		var mode := kind
		if kind == "cut" and nm.begins_with("air"):
			mode = "air"
		elif kind == "cut" and nm == "l3":
			mode = "up"
		elif kind == "" or not kind in ["swing", "cut", "slam", "stab", "spin", "spirit"]:
			mode = "swing"
		if kind == "spirit":
			mode = "swing"
		var at := Vector2(cx + facing * (2.0 if mode != "stab" else 6.0), cy - 7)
		var heavy: bool = mode == "slam" or nm == "riposte"
		var o := {"pos": at, "dir": facing, "col": col, "mode": mode, "radius": R, "dur": float(action.get("act", 0.2))}
		# o rasto nasce na mão e segue o mesmo arco e a mesma curva da arma
		var st: Dictionary = WPN.style(GameState.weapon_id, nm)
		var g = _last_f.get("pts", {}).get("grip") if _last_f.get("pts") else null
		if g != null and g.size() >= 2:
			o["pos"] = position + Vector2(float(g[0]) * facing, float(g[1]))
		var mk = WPN.keys_of(GameState.weapon_id, nm)
		var arcv: Array = st.get("arc", [])
		if mk != null and mk.has("act"):
			arcv = [WPN.sample(mk["act"], 0.0)[0], WPN.sample(mk["act"], 1.0)[0]]
		if arcv.size() == 2 and absf(float(arcv[1]) - float(arcv[0])) > 20.0 and mode != "stab":
			o["arc"] = [clampf(float(arcv[0]), -200.0, 200.0), clampf(float(arcv[1]), float(arcv[0]) - 330.0, float(arcv[0]) + 330.0)]
			var wd: Dictionary = WPN.def(GameState.weapon_id)
			if not wtex.has(GameState.weapon_id):
				wtex[GameState.weapon_id] = load("res://art/weapons/w_%s.png" % GameState.weapon_id)
			o["radius"] = (wtex[GameState.weapon_id].get_width() - float(wd["ox"])) / 4.0 + 3.0
		fx.gvfx("slash", o)
		if mode == "spin":
			get_tree().create_timer(0.1).timeout.connect(func(): if is_instance_valid(self): fx.gvfx("slash", {"pos": Vector2(cx, cy - 4), "dir": -facing, "col": col, "mode": "spin", "radius": R * 0.85, "dur": 0.2}))
	elif kind == "slam" and on_ground:
		world.shake(0.35); world.hitstop(0.05); world.audio.sfx("crush", 0.8)
		fx.gvfx("slam", {"pos": Vector2(cx + facing * 26, bottom), "dir": facing, "col": col, "power": 1.2, "shock_r": 34.0})

## estado do golpe com estilo da arma: [ângulo da arma (graus) ou null, inclinação do corpo (rad), agachar, estocada]
func _swing() -> Array:
	var typ: String = action.get("type", "")
	# parry próprio de cada arma
	if typ == "parry":
		var pk = WPN.keys_of(GameState.weapon_id, "parry")
		if pk == null:
			return [null, 0.0, 0.0, 0.0]
		var v: Array = WPN.sample(pk, clampf(action["t"] / maxf(0.001, float(action.get("dur", 0.38))) * 1.6, 0.0, 1.0))
		return [v[0], deg_to_rad(v[2]), v[3], v[4], v[1]]
	if typ != "attack":
		return [null, 0.0, 0.0, 0.0]
	# moveset da arma: keyframes por fase com easing (tweening)
	var mk = WPN.keys_of(GameState.weapon_id, action["name"])
	if mk != null and mk.has(action["phase"]):
		var kk: float = clampf(action["t"] / maxf(0.001, float(action[action["phase"]])), 0.0, 1.0)
		var v2: Array = WPN.sample(mk[action["phase"]], kk)
		return [v2[0], deg_to_rad(v2[2]), v2[3], v2[4], v2[1]]
	var st: Dictionary = WPN.style(GameState.weapon_id, action["name"])
	if st.is_empty():
		return [null, 0.0, 0.0, 0.0]
	var ph: String = action["phase"]
	var k: float = clampf(action["t"] / maxf(0.001, float(action[ph])), 0.0, 1.0)
	var arc: Array = st.get("arc", [])
	var lean: Array = st.get("lean", [0.0, 0.0])
	var drop: float = st.get("drop", 0.0)
	var ext: float = st.get("ext", 0.0)
	var ang = null; var ln := 0.0; var dr := 0.0; var ex := 0.0
	if ph == "wind":
		if not arc.is_empty():
			ang = float(arc[0]) - signf(float(arc[1]) - float(arc[0])) * 14.0 * ease(k, 0.5)
		ln = float(lean[0]) * ease(k, 0.6); dr = drop * ease(k, 0.6); ex = -ext * 0.3 * k
	elif ph == "act":
		var e := 1.0 - pow(1.0 - k, 3.0)
		if not arc.is_empty():
			ang = lerpf(float(arc[0]), float(arc[1]), e)
		ln = lerpf(float(lean[0]), float(lean[1]), e); dr = drop * (1.0 - e); ex = ext * sin(minf(1.0, k * 1.6) * PI * 0.5)
	else:
		if not arc.is_empty():
			ang = float(arc[1])
		ln = float(lean[1]) * (1.0 - ease(k, 0.5)); ex = ext * (1.0 - k)
	return [ang, deg_to_rad(ln), dr, ex]

## folha da protagonista com os golpes da arma equipada (hero2_w_<arma>), se existir
var _wsh_cache: Dictionary = {}
func _wsheet() -> Dictionary:
	var wid: String = GameState.weapon_id
	if wid == "desperto":
		return {}
	if not _wsh_cache.has(wid):
		_wsh_cache[wid] = Data.sheet("hero2_w_" + wid)
	return _wsh_cache[wid]

func _draw_weapon(wid: String, f: Dictionary, g: Array, mod: Color) -> void:
	if not wtex.has(wid):
		wtex[wid] = load("res://art/weapons/w_%s.png" % wid)
	var tx: Texture2D = wtex[wid]
	var wd: Dictionary = WPN.def(wid)
	var sw := _swing()
	var ang: float = deg_to_rad(float(sw[0]) if sw[0] != null else float(f["pts"].get("wang", g[2])))
	var sx := 1.0; var sy := 1.0
	if land_squash > 0:
		sx = 1.0 + land_squash * 0.12; sy = 1.0 - land_squash * 0.1
	var base := Transform2D(sw[1], Vector2(facing * sx, sy), 0, Vector2(0, sw[2])) if facing > 0 else Transform2D(-sw[1], Vector2(facing * sx, sy), 0, Vector2(0, sw[2]))
	var gp := Vector2(g[0], g[1]) + Vector2(cos(ang), sin(ang)) * float(sw[3])
	var lst := [[gp, ang]]
	if wd.get("dual", false):
		# a navalha da outra mão tem o seu próprio ângulo no moveset
		var ang2: float = deg_to_rad(float(sw[4])) if sw.size() > 4 and sw[0] != null else ang + 0.5
		lst.push_front([Vector2(g[0] - 4.0, g[1] + 2.0), ang2])
	# espada espiritual: imagens espectrais da lâmina a ficar para trás durante o golpe
	if wd.get("spirit", false) and action.get("type", "") == "attack" and action.get("phase", "") == "act":
		var mk = WPN.keys_of(wid, action["name"])
		if mk != null and mk.has("act"):
			var k0: float = clampf(action["t"] / maxf(0.001, float(action["act"])), 0.0, 1.0)
			for gi in [3, 2, 1]:
				var va: Array = WPN.sample(mk["act"], maxf(0.0, k0 - gi * 0.12))
				var trg := base * Transform2D(deg_to_rad(va[0]), Vector2(g[0], g[1]))
				draw_set_transform_matrix(trg)
				draw_texture_rect(tx, Rect2(-Vector2(wd["ox"], wd["oy"]) / 4.0, tx.get_size() / 4.0), false, Color(0.6 + 0.1 * gi, 0.5, 1.0, 0.42 - gi * 0.11))
	for it in lst:
		var tr := base * Transform2D(it[1], it[0])
		draw_set_transform_matrix(tr)
		draw_texture_rect(tx, Rect2(-Vector2(wd["ox"], wd["oy"]) / 4.0, tx.get_size() / 4.0), false, mod)
		if wd.get("spirit", false):   # a lâmina de vitral acende-se
			draw_texture_rect(tx, Rect2(-Vector2(wd["ox"], wd["oy"]) / 4.0, tx.get_size() / 4.0), false, Color(0.8, 0.7, 1.0, 0.25 + 0.15 * sin(t * 8.0)))
	draw_set_transform_matrix(base)

# ------------------------------------------------------------------ entrada (bloqueada durante diálogos e cenas)
func _blocked() -> bool:
	return world.cutscene
func _jp(a: String) -> bool:
	return not _blocked() and Input.is_action_just_pressed(a)
func _pr(a: String) -> bool:
	return not _blocked() and Input.is_action_pressed(a)
func _jr(a: String) -> bool:
	return not _blocked() and Input.is_action_just_released(a)
func _ax(a: String, b: String) -> float:
	return 0.0 if _blocked() else Input.get_axis(a, b)
