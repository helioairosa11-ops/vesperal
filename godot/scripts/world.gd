extends Node2D
## O mundo jogável: carrega salas, passa de sala em sala pelas bordas, combate, chefe, câmara, luz e HUD.

const T := 20
const STEP := 1.0 / 60.0
const ENEMY_KINDS := ["husk", "crawler", "wisp", "sexton", "husk_big", "sentinel", "crossbow", "hound", "thrall", "slag", "smelter", "thornmaid", "drowned", "moth", "gargoyle", "acolyte", "raven", "penitent", "vitrail", "choir", "royalguard", "courtier", "torch",
	"hound_big", "thrall_big", "drowned_big", "gargoyle_big", "penitent_big", "royalguard_big"]

var room: Room
var player
var actors: Node2D
var props_node: Node2D
var props_add: Node2D
var fx
var audio
var hud
var cam: Camera2D
var modulate_node: CanvasModulate
const BG_REGION := {"city": "city", "sanct": "sanct", "ramparts": "ramparts", "forge": "forge", "garden": "garden",
	"tower": "tower", "cathedral": "cathedral", "crypt": "crypt", "palace": "throne"}
## arenas dos chefes que partilhavam a pintura da região: cada uma ganha a sua (outra pintura, espelho e luz própria)
## até chegarem as ilustrações definitivas
const BOSS_BG := {
	# cada arena tem a sua pintura própria (Gemini), pensada para o chefe e para o sítio onde ele está
	"r1_coveiro": {"art": "coveiro_pit"},            # a cova escavada, caixões na terra, feixe pelo buraco do tecto
	"r2_watch": {"art": "caedmon_watch"},            # topo da torre de vigia na tempestade
	"r2_kennels": {"art": "ramparts", "flip": true, "tint": Color(0.72, 0.78, 1.05)},   # (serpente_lair.jpg fica para quando a Serpente entrar)
	"r3_bellows": {"art": "automato_bellows"},       # foles colossais, pistões, vapor
	"r3_hilde": {"art": "hilde_forge"},              # a grande forja: bigorna, fornalha, canais de metal
	"r4_moth": {"art": "mariposa_glasshouse"},       # estufa em ruínas ao luar, casulos
	"r4_elowen": {"art": "elowen_nursery"},          # jardim-berçário de silvas, berço pendurado
	"r5_crown": {"art": "corvin_crown"},             # topo da torre acima das nuvens, pôr do sol
	# o Sineiro vive no campanário dos sinos
	"r5_sineiro": {"art": "tower", "tint": Color(0.92, 0.88, 1.1)},
	"r5_ringers": {"art": "tower", "tint": Color(0.9, 0.86, 1.06)},
	"r6_vael": {"art": "vael_square"},               # praça do auto-de-fé ao ar livre, lua de sangue, pira gigante
	"r6_ozias": {"art": "ozias_organ"},              # dentro do mecanismo do órgão gigante
	"r7_twins": {"art": "gemeos_bridge"},            # ponte partida: metade em fogo, metade em gelo
}
const SERAPHINE_TINT := Color(0.9, 0.95, 1.35)   # o trono quando ela acorda: luz fria e dourada, o tempo parado
const BG_ROOM := {"r1_cemetery": "crypt", "r7_throne": "throne", "r6_dome": "dome", "r1_trials": "trials", "trials": "trials", "trials_bells": "trials",
	"trials_dodge": "trials", "trials_echoes": "trials"}
## cenas de ambiente feitas no Godot (ambient/*.tscn): névoa e nuvens com shader, luz, partículas
const AMBIENT := {"r1_cemetery": "coveiro", "r1_coveiro": "coveiro_arena", "r1_crypt": "coveiro",
	"r5_sineiro": "sineiro", "r5_ringers": "sineiro", "r5_stairs": "sineiro",
	# arenas: o que flutua no ar é partícula animada (papéis, pétalas, neve, brasas, corvos, mariposas, vapor)
	"r6_ozias": "ozias", "r4_elowen": "elowen", "r7_twins": "gemeos", "r6_vael": "vael", "r5_crown": "corvin",
	"r4_moth": "mariposa", "r3_hilde": "hilde", "r3_bellows": "automato"}
var ambient: Node2D
var bg_rect: TextureRect
var backdrop
var front
var bg_layer: CanvasLayer
var light_tex: Texture2D
var boss = null
var boss_active := false
var boss_trigger_x := -1.0
var last_area_key := ""   ## última área anunciada no ecrã
var boss_floor_y := -1.0   ## chão da arena (px): o combate só começa com o jogador lá em baixo
var safe_pos := Vector2.INF   # último sítio firme onde a protagonista esteve (para não cair para fora numa luta)
var boss_from_right := false
var doors: Array = []
var interactables: Array = []
var hitstop_t := 0.0
var shake_t := 0.0
var acc := 0.0
var dead_t := 0.0
var flash_c := Color(0, 0, 0, 0)
var hurt := 0.0
var weather: Array = []
var hint_shown: Dictionary = {}

func _ready() -> void:
	# textura radial para todas as luzes 2D
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1)); g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.35, Color(1, 1, 1, 0.55))
	var gt := GradientTexture2D.new()
	gt.gradient = g; gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 256; gt.height = 256
	light_tex = gt
	# fundo pintado da região (parallax lento, como no jogo web)
	bg_layer = CanvasLayer.new(); bg_layer.layer = -10; add_child(bg_layer)
	bg_rect = TextureRect.new()
	bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_rect.size = Vector2(2200, 1240)
	bg_rect.modulate = Color(0.62, 0.6, 0.66)
	bg_rect.material = preload("res://scripts/anim_fx.gd").mat(true, true, false, 1.5)
	bg_layer.add_child(bg_rect)
	modulate_node = CanvasModulate.new(); add_child(modulate_node)
	# fundo da região no mesmo canvas do mundo (a escuridão e as luzes também lhe tocam, como no jogo web)
	backdrop = preload("res://scripts/backdrop.gd").new(); backdrop.world = self; backdrop.z_index = -100
	# cenário vivo: o fogo das pinturas treme e as luzes (velas, vitrais, janelas) pulsam
	backdrop.material = preload("res://scripts/anim_fx.gd").mat(true, true, false, 1.5)
	backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(backdrop)
	front = preload("res://scripts/front.gd").new(); front.world = self; front.z_index = 40
	add_child(front)
	props_node = Node2D.new(); props_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; props_node.material = preload("res://scripts/anim_fx.gd").mat(true, true, true, 1.0); add_child(props_node)
	props_node.draw.connect(_draw_props)
	props_add = Node2D.new()
	var pam := CanvasItemMaterial.new(); pam.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	props_add.material = pam; props_add.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(props_add)
	props_add.draw.connect(_draw_props_add)
	actors = Node2D.new(); actors.z_index = 5; add_child(actors)
	fx = preload("res://scripts/fx.gd").new(); fx.world = self; add_child(fx)
	audio = Audio
	cam = Camera2D.new(); add_child(cam)
	cam.position_smoothing_enabled = true; cam.position_smoothing_speed = 7.0
	hud = preload("res://scripts/hud.gd").new(); hud.world = self; add_child(hud)
	set_process_unhandled_input(true)

func start(room_id: String) -> void:
	load_room(room_id, Vector2.INF)

func _cam_zoom() -> void:
	var vs := get_viewport().get_visible_rect().size
	var ease := _boss_frame * _boss_frame * (3.0 - 2.0 * _boss_frame)
	var z := vs.y / 360.0 * float(Settings.get_v("zoom")) * _punch_z * (1.0 - 0.12 * ease)
	cam.zoom = Vector2(z, z)

var _boss_frame := 0.0

## câmara lenta (tempo real): golpes finais e momentos grandes
var _slow_t := 0.0
func slowmo(scale: float, real_dur: float) -> void:
	Engine.time_scale = scale; _slow_t = maxf(_slow_t, real_dur)

## jogo novo: a abertura (texto da lenda no negro com brasas) e a protagonista a acordar na fossa de cinza
func begin_intro() -> void:
	cutscene = true
	player.wake_state = "lying"
	var it = preload("res://scripts/intro.gd").new()
	it.done = _intro_done
	add_child(it)

func _intro_done() -> void:
	GameState.flags["intro_done"] = true
	player.wake_state = "rising"
	audio.sfx("rest")
	await get_tree().create_timer(2.1).timeout
	player.wake_state = ""
	cutscene = false
	GameState.save()

## golpe final num chefe: ecrã negro com o chefe e a protagonista em silhueta carmesim
func kill_freeze(b) -> void:
	var k = preload("res://scripts/kill_freeze.gd").new()
	add_child(k)
	k.setup(self, b, player)
	hitstop(0.1)
	audio.sfx("boss_die"); audio.sfx("hit_heavy", 0.9)

## letreiro dourado depois de um chefe cair; `cb` corre quando desaparece
func requiem(cb: Callable) -> void:
	var r = preload("res://scripts/requiem.gd").new()
	r.done = cb
	add_child(r)

## a câmara aproxima-se de um ponto (golpe final num chefe) e volta sozinha
var _punch_z := 1.0
var _punch_t := 0.0
var _punch_dur := 1.0
var _punch_amt := 0.0
var _punch_pos := Vector2.ZERO
func cam_punch(p: Vector2, amt: float, real_dur: float) -> void:
	_punch_pos = p; _punch_amt = amt; _punch_dur = real_dur; _punch_t = real_dur

func _cinema_update(delta: float) -> void:
	var real := delta / maxf(0.01, Engine.time_scale)
	if _slow_t > 0:
		_slow_t -= real
		if _slow_t <= 0:
			Engine.time_scale = 1.0
	if _punch_t > 0:
		_punch_t = maxf(0.0, _punch_t - real)
		var k := _punch_t / maxf(0.01, _punch_dur)
		# entra depressa, segura e solta devagar
		var w := clampf((1.0 - k) / 0.15, 0.0, 1.0) * clampf(k / 0.45, 0.0, 1.0)
		w = w * w * (3.0 - 2.0 * w)
		_punch_z = 1.0 + _punch_amt * w
		cam.position = cam.position.lerp(_punch_pos, 0.6 * w)
	else:
		_punch_z = 1.0

# ------------------------------------------------------------------ salas
func load_room(id: String, global_pos: Vector2) -> void:
	safe_pos = Vector2.INF
	Engine.time_scale = 1.0; _slow_t = 0.0; _punch_t = 0.0; _punch_z = 1.0
	var _t0 := Time.get_ticks_usec()
	call_deferred("_report_load", _t0, id)
	if room:
		room.queue_free()
	for c in actors.get_children():
		if c != player:
			c.queue_free()
	for n in npcs:
		if is_instance_valid(n): n.queue_free()
	npcs.clear()
	doors.clear(); interactables.clear(); boss = null; boss_active = false; boss_trigger_x = -1.0; boss_floor_y = -1.0; boss_from_right = false
	hud.boss = null
	room = preload("res://scripts/room.gd").new()
	add_child(room); move_child(room, props_node.get_index())
	room.material = preload("res://scripts/anim_fx.gd").mat(true, true, true, 1.0)
	room.setup(id)
	GameState.room = id
	var reg: Dictionary = room.reg
	# escuridão e cor da região
	# igual a G.beginLights(dark da sala ou da região, darkColor): véu escuro com a cor da região
	var dk: float = room.def.get("dark", reg.get("dark", 0.5))
	var dc: Color = Data.color(reg.get("darkColor", "#07060c"))
	modulate_node.color = Color(1, 1, 1).lerp(dc, minf(0.96, dk))
	hud.tint = Data.color(reg.get("tint", "rgba(0,0,0,0)"))
	# pintura de fundo de cada região (e das salas que têm a sua), como no jogo web (backgrounds.js: ART e ROOM_ART)
	var bfx: Dictionary = BOSS_BG.get(id, {})
	var bgk := String(bfx.get("art", BG_ROOM.get(id, BG_REGION.get(String(reg.get("bg", "city")), "city"))))
	var bgp := "res://art/bg/%s.jpg" % bgk
	bg_rect.texture = Data.tex(bgp) if ResourceLoader.exists(bgp) else Data.tex("res://art/bg/city.jpg")
	bg_rect.flip_h = bfx.get("flip", false)
	bg_rect.self_modulate = bfx.get("tint", Color.WHITE)
	backdrop.art_flip = bfx.get("flip", false); backdrop.art_tint = bfx.get("tint", Color.WHITE)
	# nas pinturas próprias das arenas o tremor de chamas do shader fica desligado (num céu de pôr do sol, lava ou fogo
	# grande fazia blocos tipo tijolo); o movimento delas vem das partículas da cena de ambiente
	var still: bool = bfx.has("art") and not ["ramparts", "tower", "crypt", "forge", "garden", "cathedral", "sanct"].has(String(bfx["art"]))
	for m in [backdrop.material, bg_rect.material]:
		if m is ShaderMaterial:
			m.set_shader_parameter("flames", not still)
			m.set_shader_parameter("glows", not still)
	# câmara presa à sala
	var sz: Vector2 = room.size_px()
	cam.limit_left = 0; cam.limit_top = 0; cam.limit_right = int(sz.x); cam.limit_bottom = int(sz.y)
	_cam_zoom()
	# jogador
	if player == null:
		player = preload("res://scripts/player.gd").new()
		player.world = self
		actors.add_child(player)
	var p: Vector2
	if global_pos != Vector2.INF:
		p = global_pos - Vector2(room.gx, room.gy)
	else:
		p = _spawn_point()
	player.pos = Vector2(p.x - player.size.x / 2, p.y - player.size.y)
	player.vel = Vector2(player.vel.x, minf(player.vel.y, 0))
	player.sync_node()
	cam.reset_smoothing()
	cam.position = Vector2(player.cx, player.cy - 20)
	cam.reset_smoothing()
	_spawn_entities()
	props_node.queue_redraw()
	_init_weather()
	_wander_enter()
	Audio.play_music(String(room.def.get("music", reg.get("music", "r1"))))
	Audio.set_ambience(String(room.def.get("amb", reg.get("amb", "r1"))))
	# nome da área: aparece sempre que se entra numa área diferente da anterior (também ao voltar a ela)
	var area_key := String(room.def.get("area", ""))
	if area_key == "":
		area_key = "reg_" + String(room.def.get("region", ""))
	if area_key != last_area_key and Data.t(area_key) != area_key:
		last_area_key = area_key
		hud.banner(Data.t(area_key))
	else:
		hud.banner_t = minf(hud.banner_t, 0.4)

func _spawn_point() -> Vector2:
	for y in room.h:
		for x in room.grid[y].size():
			if room.grid[y][x] == "P":
				return Vector2(x * T + T / 2.0, (y + 1) * T)
	for e in room.def["ents"]:
		if e["t"] == "altar":
			return Vector2(e["x"] * T + T / 2.0 + 24, (e["y"] + 1) * T)
	# primeiro espaço livre perto do meio, depois o chão por baixo dele
	var x: float = room.size_px().x / 2
	for off in [0, 40, -40, 80, -80, 160, -160, 240, -240]:
		var xx: float = x + off
		var y := 30.0
		while y < room.size_px().y - 40 and (room.solid_at(Vector2(xx, y)) or room.solid_at(Vector2(xx, y - 28))):
			y += 10.0
		if y < room.size_px().y - 40:
			return Vector2(xx, room.floor_below(xx, y))
	return Vector2(x, room.floor_below(x, 40))

func _spawn_entities() -> void:
	for e in room.def["ents"]:
		var tp: String = e["t"]
		var x: int = e["x"]; var y: int = e["y"]
		match tp:
			"enemy":
				var k: String = e["k"]
				if not k in ENEMY_KINDS:
					continue
				var en = preload("res://scripts/enemy.gd").new()
				en.world = self
				en.setup(k, x, y)
				actors.add_child(en)
			"boss":
				if e["boss"] == "coveiro" and not GameState.bosses.get("coveiro", false):
					boss_trigger_x = float(e.get("trigger", x - 6)) * T
					boss = preload("res://scripts/boss_coveiro.gd").new()
					boss.world = self
					boss.setup_boss(x, y)
					boss.visible = false
					actors.add_child(boss)
					_add_fog(e)
				elif e["boss"] != "coveiro" and not GameState.bosses.get(e["boss"], false) and ResourceLoader.exists("res://scripts/boss_%s.gd" % e["boss"]):
					boss_trigger_x = float(e.get("trigger", x - 6)) * T
					boss_floor_y = float(e["floor"]) * T if e.has("floor") else -1.0
					boss_from_right = e.get("fromRight", false)
					boss = load("res://scripts/boss_%s.gd" % e["boss"]).new()
					boss.world = self
					boss.setup_boss(e["boss"], e)
					boss.visible = false
					actors.add_child(boss)
					_add_fog(e)
			"platform":
				var mp := {"a": Vector2(x * T, y * T), "b": Vector2(float(e.get("tx", x)) * T, float(e.get("ty", y)) * T), "w": float(e.get("w", 3)) * T,
					"period": float(e.get("period", 4.0)), "phase": float(e.get("phase", 0.0)), "t": 0.0}
				mp["r"] = Rect2(mp["a"], Vector2(mp["w"], 8)); mp["d"] = Vector2.ZERO
				room.movers.append(mp)
			"lever":
				var lid := String(e.get("id", ""))
				var pulled: bool = GameState.flags.get("lever_" + lid, false) or GameState.flags.get("short_" + String(e.get("door", "")), false)
				interactables.append({"t": "lever", "p": Vector2(x * T + 10, (y + 1) * T), "id": lid, "door": String(e.get("door", "")), "pulled": pulled})
			"trialgate":
				interactables.append({"t": "trialgate", "p": Vector2(x * T + 10, (y + 1) * T), "to": String(e.get("to", ""))})
			"trialbell":
				interactables.append({"t": "trialbell", "p": Vector2(x * T + 10, (y + 1) * T)})
			"shrine":
				interactables.append({"t": "shrine", "p": Vector2(x * T + 10, (y + 1) * T), "item": String(e.get("item", "")), "id": "shrine_%s_%d" % [room.id, x]})
			"trap":
				var tr = preload("res://scripts/trap.gd").new()
				tr.world = self
				tr.setup(e)
				actors.add_child(tr)
			"door":
				var d := {"x": x, "y": y, "w": int(e.get("w", 1)), "h": int(e.get("h", 1)), "open": String(e.get("open", "")), "shut": false, "k": 0.0, "id": String(e.get("id", ""))}
				d["shut"] = _door_shut(d)
				d["k"] = 1.0 if d["shut"] else 0.0
				doors.append(d)
				_apply_door(d)
			"npc":
				if _npc_present(String(e["id"])):
					var n = preload("res://scripts/npc.gd").new()
					n.setup(e, self)
					props_node.add_sibling(n)
					npcs.append(n)
					interactables.append({"t": "npc", "p": Vector2(n.cx, n.bottom), "node": n})
			"urn":
				interactables.append({"t": "urn", "p": Vector2(x * T + T / 2.0, (y + 1) * T), "hp": 1})
			"altar":
				interactables.append({"t": "altar", "p": Vector2(x * T + T / 2.0, (y + 1) * T), "id": e.get("id", "")})
			"inscription":
				interactables.append({"t": "inscription", "p": Vector2(x * T + T / 2.0, (y + 1) * T), "id": e.get("id", "")})
			"item":
				if not GameState.flags.get("item_%s_%d_%d" % [room.id, x, y], false):
					interactables.append({"t": "item", "p": Vector2(x * T + T / 2.0, (y + 1) * T - 8), "key": "item_%s_%d_%d" % [room.id, x, y], "item": e.get("item", "")})
			"trigger":
				if e.get("hint", "") != "":
					interactables.append({"t": "hint", "r": Rect2(x * T, (y - int(e.get("h", 4)) + 1) * T, T * 2, int(e.get("h", 4)) * T), "hint": e["hint"]})
			"lastflame":
				var L := PointLight2D.new(); L.texture = light_tex; L.color = Color(1, 0.6, 0.25); L.energy = 1.6; L.texture_scale = 2.4
				L.position = Vector2(x * T + T / 2.0, y * T); room.add_child(L)
	if not room.layers.is_empty():
		# luzes dos adereços gravadas do jogo web (Deco.lights): G.light(x, y, r, cor, i, tremor)
		for Ld in room.layers.get("lights", []):
			var PL := PointLight2D.new(); PL.texture = light_tex
			PL.color = Data.color(String(Ld["c"])); PL.energy = float(Ld["i"]) * 1.2
			PL.texture_scale = float(Ld["r"]) * 2.0 / 256.0 * 1.15
			PL.position = Vector2(Ld["x"], Ld["y"])
			if float(Ld.get("f", 0)) > 0:
				PL.set_meta("flicker", true)
			room.add_child(PL)
		backdrop.room_id = room.id
		backdrop.use_region(String(room.layers["region"]))
		_load_ambient(room.id)
		# vida espalhada pela sala (life/): chamas, erva, corvos, correntes
		var lf = preload("res://life/life.gd").new()
		lf.world = self
		# a erva fica à frente dos objetos assentes no chão (urnas, lápides, altares, alavancas) e atrás das personagens,
		# para os objetos parecerem plantados no cenário e não colados por cima dele
		lf.z_index = 2
		room.add_child(lf)
		lf.build(room)
		# salas com pintura própria (Cúpula, Trono, Provações)
		var rk := String(BOSS_BG.get(room.id, {}).get("art", BG_ROOM.get(room.id, "")))
		if rk != "" and ResourceLoader.exists("res://art/bg/%s.jpg" % rk):
			backdrop.art = Data.tex("res://art/bg/%s.jpg" % rk); backdrop.region_key = ""
		front.items = room.layers.get("front", []); front.region = String(room.layers["region"])
	else:
		front.items = []
	_spawn_cloths()
	if _has_lava():
		var lv = preload("res://life/lava.gd").new(); lv.name = "LavaPools"
		room.add_child(lv); lv.build(room, light_tex)
	if _has_tile("^"):
		var sp = preload("res://life/spikes.gd").new(); sp.name = "Espinhos"
		room.add_child(sp); sp.build(room)
	for mv in room.movers:
		var lift = preload("res://life/lift.gd").new(); lift.name = "Elevador"
		room.add_child(lift); lift.setup(mv, room, _has_lava())
	for pr in (room.def.get("props", []) if room.layers.is_empty() else []):
		if pr["k"] in ["lamppost", "candelabra", "brazier", "lantern", "sconce", "candles"]:
			var L2 := PointLight2D.new(); L2.texture = light_tex; L2.color = Color(1, 0.62, 0.3); L2.energy = 0.9; L2.texture_scale = 1.1
			L2.position = Vector2(pr["x"] * T + T / 2.0, (pr["y"] + 1) * T - 40); room.add_child(L2)
	for it in interactables:
		if it["t"] == "altar":
			# Altar.emitLight: G.light(cx, y, aceso ? 150 : 50, '#ffa040', aceso ? 1 : 0.4)
			var lit: bool = GameState.flags.get("altar_" + String(it["id"]), false)
			var L3 := PointLight2D.new(); L3.texture = light_tex; L3.color = Color("#ffa040")
			L3.energy = 1.2 if lit else 0.5; L3.texture_scale = (150.0 if lit else 50.0) * 2.0 / 256.0 * 1.15
			L3.position = it["p"] + Vector2(0, -26); room.add_child(L3)
			it["light"] = L3

func _door_shut(d: Dictionary) -> bool:
	var o: String = d["open"]
	if o == "bossgate":
		# nunca fechar a porta da arena com o jogador dentro dela (ficava preso sem se mexer)
		return boss_active and not _player_in_door(d)
	if GameState.flags.get("short_" + String(d.get("id", "")), false):
		return false
	var kv := o.split(":")
	match kv[0]:
		"boss": return not GameState.bosses.get(kv[1], false)
		"flag": return not GameState.flags.get(kv[1], false)
		"ability": return not GameState.abilities.get(kv[1], false)
		"key", "embers", "side": return true
	return false

func embers_count() -> int:
	var n := 0
	for i in range(1, 7):
		if GameState.has("ember_%d" % i) or GameState.flags.get("ember_given_%d" % i, false):
			n += 1
	return n

## portas que se abrem à mão: chave, brasas (o portão do palácio) ou atalho por um dos lados
func _door_interact(d: Dictionary) -> void:
	var kv: PackedStringArray = String(d["open"]).split(":")
	var ok := false
	match kv[0]:
		"side":
			ok = true; toast(Data.t("msg_shortcut"))
		"key":
			if GameState.has(kv[1]):
				ok = true; toast(Data.t("msg_unlocked"))
			else:
				audio.sfx("ui_back"); toast(Data.t("msg_locked"))
		"embers":
			var need := int(kv[1])
			if embers_count() >= need:
				ok = true; toast(Data.t("msg_palace_open"))
			else:
				audio.sfx("ui_back"); toast(Data.t("msg_need_embers").replace("{n}", str(need)).replace("{have}", str(embers_count())))
	if ok:
		GameState.flags["short_" + String(d["id"])] = true; GameState.save()
		_refresh_doors()

func _pull_lever(it: Dictionary) -> void:
	it["pulled"] = true
	GameState.flags["lever_" + String(it["id"])] = true
	if it["door"] != "":
		GameState.flags["short_" + String(it["door"])] = true
	audio.sfx("lever"); toast(Data.t("msg_lever")); GameState.save()
	_refresh_doors(); props_node.queue_redraw()

func _apply_door(d: Dictionary) -> void:
	for i in d["w"]:
		for j in d["h"]:
			var k := Vector2i(d["x"] + i, d["y"] + j)
			if d["shut"]:
				room.dyn[k] = true
			else:
				room.dyn.erase(k)

func _player_in_door(d: Dictionary) -> bool:
	if player == null or not is_instance_valid(player):
		return false
	var r := Rect2(float(d["x"]) * T - 2.0, float(d["y"]) * T - 2.0, float(d["w"]) * T + 4.0, float(d["h"]) * T + 4.0)
	return r.intersects(player.hurtbox())

func _refresh_doors() -> void:
	for d in doors:
		var s := _door_shut(d)
		if s != d["shut"]:
			d["shut"] = s
			_apply_door(d)
			audio.sfx("door")
			shake(0.15)

# ------------------------------------------------------------------ ciclo
var transition: Dictionary = {}
@warning_ignore("unused_signal")
signal quit_to_menu

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pause") and not UI.is_open() and not hud.dialogue_open():
		UI.open_pause(self)
	elif e.is_action_pressed("inventory") and not UI.is_open() and not hud.dialogue_open() and not cutscene:
		UI.open_inventory(self)
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	# perder o foco da janela (Alt+Tab) põe o jogo em pausa, como num jogo de PC
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not UI.is_open() and room != null and not OS.get_cmdline_user_args().has("--autotest"):
		UI.open_pause(self)
var npcs: Array = []
var cutscene := false

## quem está presente (as condições 'cond' das salas do jogo web, para o que já existe na Região 1)
func _npc_present(id: String) -> bool:
	# as mesmas condições das salas do jogo web (rooms: npc cond)
	var q := func(k: String) -> int: return int(GameState.flags.get("q_" + k, 0))
	var B := func(k: String) -> bool: return GameState.bosses.get(k, false)
	var F := func(k: String) -> bool: return GameState.flags.get(k, false)
	var ending: bool = F.call("ending")
	match room.id + ":" + id:
		"r1_sanct:ione": return not B.call("aldric") or ending
		"r7_throne:ione": return B.call("aldric") and not ending
		"r1_sanct:maren": return (GameState.embers() >= 1 or q.call("maren") >= 2 or q.call("teodoro") == 3) and q.call("maren") < 90
		"r2_gate:maren": return GameState.embers() < 1 and q.call("maren") < 2 and q.call("teodoro") != 3
		"r1_sanct:hrolf": return (B.call("caedmon") or q.call("hrolf") >= 50) and q.call("hrolf") != 60
		"r1_market:hrolf": return not B.call("caedmon") and q.call("hrolf") < 50
		"r1_sanct:teodoro": return q.call("teodoro") == 3
		"r4_greenhouse:teodoro": return q.call("teodoro") < 3
		"r3_foundry:hrolf_body": return q.call("hrolf") == 60 and not F.call("hrolf_body_found")
		"r6_reliquary:teodoro_body": return q.call("teodoro") == 4 and not F.call("teo_body_found")
	return false

func restore_region_audio() -> void:
	var reg: Dictionary = room.reg
	Audio.play_music(String(room.def.get("music", reg.get("music", "r1"))))
	Audio.set_ambience(String(room.def.get("amb", reg.get("amb", "r1"))))

func _physics_process(delta: float) -> void:
	if room == null:
		return
	if not transition.is_empty():
		_update_transition(STEP); return
	if hitstop_t > 0:
		hitstop_t -= delta
		for a in actors.get_children():
			if a is Actor:
				a.prev_pos = a.pos
		return
	_step(STEP)

func _step(dt: float) -> void:
	_movers_step(dt)
	for a in actors.get_children():
		if is_instance_valid(a) and a.has_method("tick") and (a != boss or boss_active or boss.dead):
			a.tick(dt)
	_combat()
	_interact(dt)
	_boss_logic()
	_wander_update(dt)
	if player.on_ground and not player.dead and player.bottom < room.size_px().y - T:
		safe_pos = player.pos
	_check_exit()
	fx.step(dt)
	for d in doors:
		d["k"] = move_toward(d["k"], 1.0 if d["shut"] else 0.0, dt * 3.0)
	_weather_step(dt)
	if player.dead:
		dead_t += dt
		if dead_t > 2.2:
			_respawn()

func _process(delta: float) -> void:
	if room == null:
		return
	_cam_zoom()
	var look: float = player.facing * 28.0
	var pp: Vector2 = player.draw_anchor(player.size / 2.0)
	cam.position = Vector2(pp.x + look, pp.y - 20)
	# luta com um chefe: a câmara afasta-se um pouco e enquadra os dois (a arena inteira à vista)
	var bf := 0.0
	if boss_active and boss != null and is_instance_valid(boss) and not boss.dead:
		bf = 1.0
		var bp := Vector2(boss.cx, boss.cy)
		var mid := pp.lerp(bp, 0.42)
		cam.position = Vector2(mid.x, minf(pp.y, mid.y) - 22)
		# a protagonista nunca sai do ecrã (o Corvin, nos poleiros altos, puxava a câmara para cima)
		var half: Vector2 = get_viewport_rect().size / (2.0 * cam.zoom)
		cam.position.y = maxf(cam.position.y, pp.y - half.y + 70.0)
		cam.position.x = clampf(cam.position.x, pp.x - half.x + 60.0, pp.x + half.x - 60.0)
	_boss_frame = move_toward(_boss_frame, bf, delta * 1.2)
	_cinema_update(delta)
	if shake_t > 0:
		shake_t = maxf(0.0, shake_t - delta)
		cam.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 6.0 * shake_t
	else:
		cam.offset = Vector2.ZERO
	# parallax do fundo: muito lento (é o plano mais longe)
	var vs := get_viewport().get_visible_rect().size
	bg_rect.visible = room.layers.is_empty()
	bg_rect.size = vs * 1.25
	bg_rect.position = Vector2(-cam.get_screen_center_position().x * 0.06, -cam.get_screen_center_position().y * 0.03) - vs * 0.05
	props_node.queue_redraw()
	props_add.queue_redraw()
	flash_c.a = maxf(0.0, flash_c.a - delta * 2.0)
	hud.flash = flash_c
	hurt = maxf(0.0, hurt - delta * 2.2)
	hud.hurt = hurt

# ------------------------------------------------------------------ combate
func _combat() -> void:
	var list := actors.get_children()
	# golpes da protagonista nos inimigos
	for box in player.attack_boxes:
		for a in list:
			if a == player or not is_instance_valid(a) or not a.has_method("on_hit") or a.dead:
				continue
			if a == boss and not boss_active:
				continue
			if box["rect"].intersects(a.hurtbox()) and not a.already_hit(box["id"]):
				if a.on_hit(box):
					GameState.lume = minf(100.0, GameState.lume + 7.0)
					var hr: Rect2 = box["rect"].intersection(a.hurtbox())
					var pw := clampf(float(box.get("hitstop", 0.05)) / 0.05, 1.0, 1.8)
					fx.gvfx("impact", {"pos": hr.get_center(), "dir": player.facing, "col": player.wfx_col(), "power": pw, "shock_r": 22.0})
					hitstop(box.get("hitstop", 0.05))
					player.on_hit_enemy(box)
		# urnas
		for it in interactables:
			if it["t"] == "urn" and it["hp"] > 0 and box["rect"].has_point(it["p"] + Vector2(0, -8)):
				it["hp"] = 0
				fx.burst(it["p"] + Vector2(0, -8), 14, Color(0.55, 0.45, 0.38), 110.0)
				fx.ash_orbs(it["p"] + Vector2(0, -8), 2)
				GameState.ash += 3
				audio.sfx("break", 0.8)
	# projéteis devolvidos com o parry e notas/cacos cortados com a arma
	for pr in list:
		if not is_instance_valid(pr) or not pr.has_method("reflect"):
			continue
		if pr.reflected:
			var sp: bool = pr.has_meta("spell")
			var rb := {"rect": Rect2(pr.pos, pr.size), "dmg": pr.dmg if sp else pr.dmg * 1.4, "id": pr.aid, "projectile": true, "proj_kind": pr.kind, "kind": "spell" if sp else "reflect", "knock": 200.0 if sp else 120.0, "src": player}
			for a in list:
				if a == player or a == pr or not is_instance_valid(a) or not a.has_method("on_hit") or a.dead or a.has_method("reflect"):
					continue
				if a == boss and not boss_active:
					continue
				if rb["rect"].intersects(a.hurtbox()) and not a.already_hit(rb["id"]):
					a.on_hit(rb); pr.queue_free_safe(); break
		elif pr.breakable:
			for box in player.attack_boxes:
				if box["rect"].intersects(Rect2(pr.pos, pr.size)):
					audio.sfx("note", 0.4); pr.queue_free_safe(); break
	# golpes dos inimigos na protagonista
	for a in list:
		if a == player or not is_instance_valid(a) or not ("attack_boxes" in a):
			continue
		for box in a.attack_boxes:
			if box["rect"].intersects(player.hurtbox()) and not player.already_hit(box["id"]):
				player.receive(box)
				if a.get("on_hit_cb") is Callable and a.on_hit_cb.is_valid():
					a.on_hit_cb.call(); a.on_hit_cb = null

func spawn_projectile(o: Dictionary) -> void:
	var p = preload("res://scripts/projectile.gd").new()
	p.world = self
	p.setup(o)
	actors.add_child(p)

func hitstop(d: float) -> void:
	hitstop_t = maxf(hitstop_t, d)

func shake(k: float) -> void:
	shake_t = maxf(shake_t, k * float(Settings.get_v("shake")))
	if Settings.get_v("vibration") and k > 0.2:
		for j in Input.get_connected_joypads():
			Input.start_joy_vibration(j, 0.2 * k, 0.6 * k, 0.12 + 0.2 * k)

func flash_screen(c: Color, a: float) -> void:
	# G.flash: sem clarões intensos, no máximo 0,15
	flash_c = Color(c, a if Settings.get_v("flashes") else minf(a, 0.15))

## parte uma parede falsa ou rachada (game.breakWall do jogo web) e fica gravado
func break_wall(tx: int, ty: int) -> void:
	var ch := room.tile(tx, ty)
	var keys: Array = room.break_group(tx, ty)
	if keys.is_empty():
		return
	var lst: Array = GameState.broken.get(room.id, [])
	for k in keys:
		room.broken[k] = true; lst.append([k.x, k.y])
		fx.burst(Vector2(k.x * room.T + 10, k.y * room.T + 10), 8, Data.color(room.reg.get("stone", "#5a5050")).lightened(0.2), 120.0)
	GameState.broken[room.id] = lst
	room.queue_redraw()
	audio.sfx("break"); shake(0.3)
	if ch == "F":
		audio.sfx("secret"); toast(Data.t("msg_secret"))
	GameState.save()

func toast(s: String) -> void:
	hud.toast(s)

# ------------------------------------------------------------------ interação: altares, inscrições, itens, dicas
func _interact(_dt: float) -> void:
	cutscene = hud.dialogue_open() or UI.is_open()
	var pp := Vector2(player.cx, player.bottom)
	# o mais perto (preferindo aquele para quem se está a olhar), só parada no chão — updateInteract do jogo web
	var best = null; var bd := 1e9
	if player.action.is_empty() and player.on_ground and not cutscene:
		for it in interactables:
			if not it["t"] in ["altar", "inscription", "npc", "item", "lever", "shrine", "trialgate", "trialbell"]:
				continue
			if it["t"] == "lever" and it["pulled"]:
				continue
			if it["t"] == "shrine" and GameState.flags.get(it["id"], false):
				continue
			var p: Vector2 = it["p"]
			var d: float = absf(p.x - pp.x) + absf(p.y - pp.y) * 0.5 + (14.0 if (p.x - pp.x) * player.facing < -4 else 0.0)
			var rng: float = 34.0 if it["t"] == "npc" else 28.0
			if d < rng and d < bd:
				best = it; bd = d
	if player.action.is_empty() and player.on_ground and not cutscene:
		for d in doors:
			var kv: PackedStringArray = String(d["open"]).split(":")
			if not d["shut"] or not kv[0] in ["key", "embers", "side"]:
				continue
			var dc := Vector2((d["x"] + d["w"] / 2.0) * T, (d["y"] + d["h"]) * T)
			if kv[0] == "side" and ((kv[1] == "L") != (pp.x < dc.x)):
				continue
			var dd: float = absf(dc.x - pp.x) + absf(dc.y - pp.y) * 0.3
			if dd < 34 and dd < bd:
				best = {"t": "door", "p": dc, "d": d}; bd = dd
	if best != null:
		var key: String = {"altar": "act_rest", "inscription": "act_read", "npc": "act_talk", "item": "act_take", "lever": "act_pull", "shrine": "act_take", "door": "act_open", "trialgate": "act_enter_trials" if best.get("to", "") == "r1_trials" else "act_leave_trials", "trialbell": "act_trial_bell"}[best["t"]]
		var top: float = best["node"].top_y() if best["t"] == "npc" else best["p"].y - 30.0
		hud.prompt = Data.t(key)
		hud.prompt_kind = {"altar": "interact", "inscription": "examine", "npc": "talk", "item": "interact", "lever": "interact", "shrine": "interact", "door": "interact", "trialgate": "interact", "trialbell": "interact"}[best["t"]]
		hud.prompt_at = Vector2(best["p"].x, top)
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("up"):
			match best["t"]:
				"lever":
					_pull_lever(best)
				"trialgate":
					_go_trialgate(best["to"])
				"trialbell":
					_trial_menu()
				"door":
					_door_interact(best["d"])
				"shrine":
					GameState.flags[best["id"]] = true
					if best["item"] != "":
						GameState.give(best["item"]); hud.item_get(best["item"]); audio.sfx("pickup_big")
					GameState.save(); props_node.queue_redraw()
				"altar":
					GameState.flags["altar_" + String(best["id"])] = true
					GameState.altar_room = room.id
					GameState.flasks = GameState.max_flasks
					player.hp = player.max_hp; GameState.hp = GameState.max_hp
					player.burn = {}
					GameState.save()
					audio.sfx("rest")
					fx.burst_o(player.cx, player.bottom - 10, 18, {"color": "#ffb050", "speed": 70.0, "life": 0.8, "size": 1.4, "add": true})
					# menu do altar: inventário, viajar para outro altar, levantar-se
					var an := "altar_sanct"
					for e in room.def["ents"]:
						if e.get("t", "") == "altar" and String(e.get("id", "")) == String(best["id"]):
							an = String(e.get("name", an))
					UI.open_rest(self, String(best["id"]), an)
				"inscription":
					GameState.flags["ins_" + String(best["id"])] = true
					var k2 := "ins_%s" % best["id"]
					hud.read(Data.t(k2 + "_t"), Data.t(k2))
				"npc":
					best["node"].interact()
				"item":
					_take_item(best)
	else:
		hud.prompt = ""
	for it in interactables:
		match it["t"]:
			"hint":
				if it["r"].has_point(Vector2(player.cx, player.cy)) and not hint_shown.has(it["hint"]):
					hint_shown[it["hint"]] = true
					toast(Data.t(it["hint"]))

## Pickup.interact do jogo web: dá o item, mostra-o e grava
func _take_item(it: Dictionary) -> void:
	var id: String = it["item"]
	GameState.flags[it["key"]] = true
	it["t"] = "taken"
	GameState.give(id)
	player.max_hp = GameState.max_hp
	if id == "ash_heart": player.hp = player.max_hp
	var cat := String(Data.items.get(id, {}).get("cat", ""))
	audio.sfx("pickup" if cat in ["material", "consumable"] else "pickup_big")
	fx.burst(it["p"], 16, Color(1, 0.8, 0.5), 80.0, true)
	hud.item_get(id)
	if id.begins_with("letter_"):
		hud.read(Data.t("item_%s_name" % id), Data.t("letter_%s_text" % id.trim_prefix("letter_")), true)
	GameState.save()

func _load_ambient(id: String) -> void:
	var key := String(AMBIENT.get(id, ""))
	var mood := key == ""
	if mood:
		key = "mood_" + String(room.def.get("region", "r1")) if room != null else ""
	var cur := String(ambient.get_meta("key", "")) if ambient and is_instance_valid(ambient) else ""
	if key == cur:
		return
	if ambient and is_instance_valid(ambient):
		ambient.queue_free()
	ambient = null
	backdrop.ambient_on = not mood
	if mood:
		_region_mood(key)
		return
	ambient = load("res://ambient/ambient_%s.tscn" % key).instantiate()
	ambient.set_meta("key", key)
	ambient.world = self
	ambient.z_index = -99
	add_child(ambient)

## Atmosfera das salas comuns (sem cena de ambiente própria): névoa rasteira da cor da região e
## partículas que dizem onde estamos (cinza na cidade, brasas nas forjas, esporos nos jardins, pó de incenso na
## catedral...). Feito com nós do Godot (ColorRect + shader de névoa, GPUParticles2D); o ambient.gd prende-o à câmara.
const MOOD := {
	"r1": {"fog": 0.20, "p": "ash", "n": 40, "col": Color(0.75, 0.7, 0.68, 0.55), "dir": Vector2(-0.4, 1), "spd": 14.0, "add": false},
	"sanct": {"fog": 0.12, "p": "glow", "n": 26, "col": Color(1.0, 0.75, 0.4, 0.5), "dir": Vector2(0, -1), "spd": 8.0, "add": true},
	"r2": {"fog": 0.22, "p": "glow", "n": 18, "col": Color(0.75, 0.85, 1.0, 0.25), "dir": Vector2(-1, 0.2), "spd": 18.0, "add": true},
	"r3": {"fog": 0.18, "p": "glow", "n": 34, "col": Color(1.0, 0.5, 0.15, 0.85), "dir": Vector2(0.2, -1), "spd": 26.0, "add": true},
	"r4": {"fog": 0.30, "p": "glow", "n": 30, "col": Color(0.6, 1.0, 0.75, 0.6), "dir": Vector2(0.3, -0.4), "spd": 6.0, "add": true},
	"r5": {"fog": 0.16, "p": "ash", "n": 30, "col": Color(0.85, 0.85, 0.95, 0.4), "dir": Vector2(-1, 0.3), "spd": 20.0, "add": false},
	"r6": {"fog": 0.18, "p": "glow", "n": 30, "col": Color(1.0, 0.85, 0.55, 0.45), "dir": Vector2(0.1, -1), "spd": 5.0, "add": true},
	"r7": {"fog": 0.20, "p": "glow", "n": 36, "col": Color(1.0, 0.45, 0.25, 0.7), "dir": Vector2(-0.3, -1), "spd": 18.0, "add": true},
	"crypt": {"fog": 0.24, "p": "ash", "n": 24, "col": Color(0.7, 0.75, 0.95, 0.35), "dir": Vector2(0, 1), "spd": 4.0, "add": false},
}
func _region_mood(key: String) -> void:
	if room == null:
		return
	var reg := String(room.def.get("region", "r1"))
	var M: Dictionary = MOOD.get(reg, MOOD["r1"])
	var A: Node2D = load("res://ambient/ambient.gd").new()
	A.set_meta("key", key)
	A.world = self
	A.z_index = -99
	var back := Node2D.new(); back.name = "Back"; A.add_child(back)
	var front := Node2D.new(); front.name = "Front"; front.z_index = 145; A.add_child(front)
	# névoa rasteira (atrás das personagens) com a cor de névoa da região
	var fc := Data.color(String(room.reg.get("fog", "#4a4450")))
	for layer in [[back, 0.12, M["fog"], 0.62, 2.2], [front, 0.3, M["fog"] * 0.35, 0.8, 3.4]]:
		var cr := ColorRect.new()
		var sm := ShaderMaterial.new(); sm.shader = load("res://ambient/fog.gdshader")
		var tint: Color = fc.lightened(0.15); tint.a = float(layer[2])
		sm.set_shader_parameter("tint", tint)
		sm.set_shader_parameter("band_top", float(layer[3])); sm.set_shader_parameter("band_bottom", 1.25)
		sm.set_shader_parameter("scale", float(layer[4])); sm.set_shader_parameter("speed", Vector2(0.012, 0.0))
		cr.material = sm; cr.set_meta("par", layer[1]); cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer[0].add_child(cr)
	# partículas da região
	var gp := GPUParticles2D.new()
	gp.amount = int(M["n"]); gp.lifetime = 9.0; gp.preprocess = 9.0; gp.local_coords = false
	gp.set_meta("span", 0.5)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(400, 260, 1)
	var dv: Vector2 = M["dir"]
	pm.direction = Vector3(dv.x, dv.y, 0); pm.spread = 25.0
	pm.initial_velocity_min = float(M["spd"]) * 0.6; pm.initial_velocity_max = float(M["spd"]) * 1.4
	pm.gravity = Vector3.ZERO
	pm.turbulence_enabled = true; pm.turbulence_noise_strength = 0.6; pm.turbulence_noise_scale = 3.0
	pm.scale_min = 0.5; pm.scale_max = 1.1
	var ramp := Gradient.new()
	var c0: Color = M["col"]
	ramp.set_color(0, Color(c0, 0.0)); ramp.add_point(0.2, c0); ramp.add_point(0.8, c0); ramp.set_color(ramp.get_point_count() - 1, Color(c0, 0.0))
	var gt := GradientTexture1D.new(); gt.gradient = ramp
	pm.color_ramp = gt
	gp.process_material = pm
	if M["p"] == "ash" and ResourceLoader.exists("res://ambient/tex/ash.png"):
		gp.texture = load("res://ambient/tex/ash.png")
	else:
		var g2 := Gradient.new(); g2.set_color(0, Color(1, 1, 1, 1)); g2.set_color(1, Color(1, 1, 1, 0))
		var gt2 := GradientTexture2D.new(); gt2.gradient = g2; gt2.width = 8; gt2.height = 8
		gt2.fill = GradientTexture2D.FILL_RADIAL; gt2.fill_from = Vector2(0.5, 0.5); gt2.fill_to = Vector2(1, 0.5)
		gp.texture = gt2
	gp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if M["add"]:
		var cm := CanvasItemMaterial.new(); cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		gp.material = cm
	back.add_child(gp)
	ambient = A
	add_child(A)

# ------------------------------------------------------------------ chefe
## névoa à entrada da arena: só aparece depois de se morrer para este chefe (antes ninguém sabe que é arena),
## e fica logo à porta, antes de se entrar
func _add_fog(e: Dictionary) -> void:
	if not GameState.flags.get("fog_" + room.id, false):
		return
	var fr: bool = e.get("fromRight", false)
	var fx := room.size_px().x - T * 2.0 if fr else T * 2.0
	for d in room.def.get("ents", []):
		if d["t"] == "door" and String(d.get("open", "")) == "bossgate":
			fx = float(d["x"]) * T + (-T * 0.5 if fr else T * 1.5)
	var fy: float = room.floor_below(fx, float(e.get("y", 10)) * T - T * 3.0, 800.0)
	if fy <= 0:
		fy = (float(e.get("y", 10)) + 1.0) * T
	var fg = preload("res://scripts/fog_gate.gd").new()
	fg.world = self; fg.fx = fx; fg.floor_y = fy
	room.add_child(fg)

func _boss_logic() -> void:
	if boss == null or not is_instance_valid(boss):
		return
	var past: bool = player.cx <= boss_trigger_x if boss_from_right else player.cx >= boss_trigger_x
	var on_arena_floor: bool = boss_floor_y < 0.0 or player.bottom >= boss_floor_y - 3.0 * T
	if boss_active:
		_refresh_doors()   # a porta fecha assim que o jogador sai do vão
	if not boss_active and not boss.dead and boss_trigger_x >= 0 and past and on_arena_floor and not player.dead and player.on_ground and player.bottom < room.size_px().y - 2.0 * T:
		boss_active = true
		boss.visible = true
		hud.boss = boss
		if boss.has_method("begin"):
			boss.begin()
		else:
			hud.banner(Data.t("boss_coveiro"))
			Audio.play_music("sb_coveiro", 0.4)
		_refresh_doors()

## chefe novo derrotado (boss.gd): abre as portas; as recompensas vêm do próprio chefe
func boss_down(_b) -> void:
	boss_active = false
	hud.boss = null
	_refresh_doors()

## depois de um chefe cair: últimas palavras, letreiro dourado e só então as recompensas
func boss_reward_flow(id: String, R: Dictionary, lines: Array) -> void:
	var card := func(_c = 0): requiem(_give_boss_reward.bind(id, R))
	if lines.is_empty():
		card.call()
	else:
		hud.dialogue(lines, [], card)

func _give_boss_reward(id: String, R: Dictionary) -> void:
	var i := 0
	for it in R.get("items", []):
		GameState.give(it[0], it[1])
		get_tree().create_timer(0.4 + i * 1.6).timeout.connect(func(): hud.item_get(it[0], it[1]); audio.sfx("pickup_big"))
		i += 1
	if R.has("ability"):
		GameState.abilities[R["ability"]] = true
		get_tree().create_timer(0.3 + i * 1.6).timeout.connect(func():
			hud.item_get("ab_" + R["ability"]); audio.sfx("pickup_big"); toast(Data.t("tut_" + R["ability"])))
	GameState.save()
	after_boss(id)

## consequências depois de cada chefe (Story.afterBoss)
func after_boss(id: String) -> void:
	GameState.save()
	if id == "ozias":
		await get_tree().create_timer(3.6).timeout
		hud.dialogue([{"k": "chalice_found"}], ["chalice_keep", "chalice_shatter"], func(c = 0):
			if c == 0:
				GameState.flags["chalice_choice"] = "keep"; GameState.give("chalice"); hud.item_get("chalice")
			else:
				GameState.flags["chalice_choice"] = "shatter"; GameState.give("r_chalice_shard"); hud.item_get("r_chalice_shard"); audio.sfx("glass")
			GameState.save())

	if id == "aldric":
		await get_tree().create_timer(3.6).timeout
		final_scene()
	if id == "seraphine":
		await get_tree().create_timer(2.5).timeout
		play_ending("end3")

## Story.finalScene: depois de Aldric, a Ione vem ao trono; a escolha fica nas mãos do jogador
func final_scene() -> void:
	GameState.flags["final_save"] = true; GameState.save()
	Audio.play_music("event")
	var I := func(k: String) -> Dictionary: return {"s": "npc_ione", "k": k}
	var has_ione := false
	for n0 in npcs:
		if is_instance_valid(n0) and n0.nid == "ione":
			has_ione = true
	if not has_ione:
		var n = load("res://scripts/npc.gd").new()
		n.setup({"t": "npc", "id": "ione", "x": int(player.cx / T) - 4, "y": int((player.bottom - 2) / T), "face": 1}, self)
		props_node.add_sibling(n)
		npcs.append(n)
		interactables.append({"t": "npc", "p": Vector2(n.cx, n.bottom), "node": n})
	await get_tree().create_timer(1.2).timeout
	hud.dialogue([I.call("final_ione1"), I.call("final_ione2"), I.call("final_wait")], [], func(_c = 0):
		toast(Data.t("msg_final_ready")); GameState.save())

## falar com a Ione no trono depois de Aldric: pronto para escolher?
func final_talk() -> void:
	hud.dialogue([{"s": "npc_ione", "k": "final_ready_ask"}], ["opt_ready", "opt_not_yet"], func(c = 0):
		if c == 0:
			final_choice())

func final_choice() -> void:
	var opts := ["final_opt1"]; var map := ["end1"]
	if GameState.has("chalice_mended"):
		opts.append("final_opt2"); map.append("end2")
	var letters := 0
	for k in GameState.items.keys():
		if String(k).begins_with("letter_"):
			letters += 1
	if GameState.flags.get("ione_letters", false) and letters >= 3:
		opts.append("final_opt3"); map.append("end3")
	hud.dialogue([{"s": "npc_ione", "k": "final_ask"}], opts, func(c = 0):
		var e: String = map[maxi(0, c)]
		if e == "end3":
			awaken_seraphine()
		else:
			play_ending(e))

## Story.awakenSeraphine: as cartas acordam o eco dela
func awaken_seraphine() -> void:
	hud.dialogue([{"s": "npc_ione", "k": "final_letters1"}, {"s": "npc_ione", "k": "final_letters2"}], [], func(_c = 0):
		flash_screen(Color.WHITE, 0.6); shake(0.6); audio.sfx("choir_hit")
		await get_tree().create_timer(0.8).timeout
		spawn_boss_live("seraphine", {"boss": "seraphine", "x": int(player.cx / T) + 6, "y": int((player.bottom - 1) / T) - 3, "floor": int((player.bottom) / T)}))

## chefe criado a meio da sala (guião, provações, errante): entra logo em combate
func spawn_boss_live(id: String, d: Dictionary) -> void:
	if not ResourceLoader.exists("res://scripts/boss_%s.gd" % id):
		return
	boss = load("res://scripts/boss_%s.gd" % id).new()
	boss.world = self
	boss.setup_boss(id, d)
	actors.add_child(boss)
	boss_trigger_x = 0.0 if not d.get("fromRight", false) else 999999.0
	boss_from_right = false
	_boss_logic()

# ------------------------------------------------------------------ plataformas móveis (objects.js MovingPlatform)
func _movers_step(dt: float) -> void:
	if room == null or room.movers.is_empty():
		return
	for m in room.movers:
		m["t"] += dt
		var k: float = (1.0 - cos((m["t"] / m["period"] + m["phase"]) * TAU)) / 2.0
		var np: Vector2 = m["a"].lerp(m["b"], k)
		var d: Vector2 = np - m["r"].position
		# quem está em cima vai com ela
		# (a heroína também é filha de "actors": levá-la duas vezes arrastava-a pela plataforma fora)
		var riders: Array = actors.get_children()
		if not riders.has(player): riders.append(player)
		for a in riders:
			if not is_instance_valid(a) or not ("on_ground" in a) or not a.on_ground or a.get("flying"):
				continue
			var r: Rect2 = m["r"]
			var bt: float = a.pos.y + a.size.y
			if absf(bt - r.position.y) < 1.6 and a.pos.x + a.size.x > r.position.x + 1 and a.pos.x < r.end.x - 1:
				a.pos += d
				if a == player:
					a.prev_pos += d
		m["r"].position = np; m["d"] = d

# ------------------------------------------------------------------ Torre das Provações (trials.js: os ecos dos guardiões)
var trial_echo := ""

func _go_trialgate(to: String) -> void:
	if to == "":
		return
	var from := room.id
	audio.sfx("door")
	load_room(to, Vector2.INF)
	for e in room.def["ents"]:
		if e["t"] == "trialgate" and String(e.get("to", "")) == from:
			player.pos = Vector2(e["x"] * T + 24, (e["y"] + 1) * T - player.size.y); player.vel = Vector2.ZERO
	if to == "r1_trials" and not GameState.flags.get("trials_seen", false):
		GameState.flags["trials_seen"] = true; toast(Data.t("trials_welcome"))

func _trial_menu() -> void:
	audio.sfx("bell_small")
	var D: Dictionary = GameState.flags.get("trials_echoes", {})
	var bells: int = int(GameState.flags.get("trials_bells", 0))
	Data.lang["_tr_echoes"] = Data.t("trials_echoes", {"n": D.size(), "m": 16})
	Data.lang["_tr_bells"] = Data.t("trials_bells", {"n": bells, "m": 6, "have": GameState.count("lost_bell")})
	hud.dialogue([{"k": "trials_text"}], ["trials_dodge", "_tr_echoes", "_tr_bells", "back"], func(c = 0):
		if c == 0:
			_trial_dodge_menu()
		elif c == 1:
			_trial_echo_menu()
		elif c == 2:
			_return_bells())

func _trial_dodge_menu() -> void:
	var done: Dictionary = GameState.flags.get("trials_dodge", {})
	var opts: Array = []
	for n in [1, 2, 3]:
		Data.lang["_tr_d%d" % n] = Data.t("trials_dodge_%d" % n) + (" ✓" if done.has(str(n)) else "")
		opts.append("_tr_d%d" % n)
	opts.append("back")
	hud.dialogue([{"k": "trials_dodge_text"}], opts, func(c = 0):
		if c >= 0 and c < 3:
			start_dodge(c + 1))

func _trial_floor() -> float:
	var x := int(room.size_px().x / 2.0 / T)
	for y in range(4, room.h - 1):
		if not room.is_solid_tile(x, y) and room.is_solid_tile(x, y + 1):
			return (y + 1) * T
	return (room.h - 3) * T

func start_dodge(n: int) -> void:
	for a in actors.get_children():
		if a.has_method("setup_voice"):
			a.queue_free()
	player.pos.x = room.size_px().x / 2.0 - 60; player.vel = Vector2.ZERO
	var v = load("res://scripts/voice.gd").new()
	v.world = self
	v.setup_voice(n, _trial_floor())
	actors.add_child(v)
	toast(Data.t("trial_start", {"name": Data.t("trials_dodge_%d" % n)}))
	Audio.play_music("b_custodio", 0.6)

func dodge_won(n: int, hits: int) -> void:
	var done: Dictionary = GameState.flags.get("trials_dodge", {})
	var first := not done.has(str(n))
	done[str(n)] = true; GameState.flags["trials_dodge"] = done
	audio.sfx("pickup_big"); flash_screen(Color("#e0e8ff"), 0.3)
	var T0: Dictionary = load("res://scripts/voice.gd").TIERS[n]
	if first:
		GameState.ash += int(T0["ash"])
		var i := 0
		for it in T0["items"]:
			GameState.give(it[0], it[1])
			get_tree().create_timer(0.6 + i * 1.5).timeout.connect(func(): hud.item_get(it[0], it[1]); audio.sfx("pickup_big"))
			i += 1
		toast(Data.t("trial_won_first", {"name": Data.t("trials_dodge_%d" % n), "n": hits}))
	else:
		GameState.ash += 200
		toast(Data.t("trial_won", {"name": Data.t("trials_dodge_%d" % n), "n": hits}))
	GameState.hp = GameState.max_hp; player.hp = player.max_hp; GameState.flasks = GameState.max_flasks
	restore_region_audio(); GameState.save()

func _return_bells() -> void:
	var n := GameState.count("lost_bell")
	if n <= 0:
		return
	GameState.take("lost_bell", n)
	var before: int = int(GameState.flags.get("trials_bells", 0))
	var now := before + n
	GameState.flags["trials_bells"] = now; GameState.ash += 300 * n
	audio.sfx("bell"); toast(Data.t("msg_bells_returned", {"n": now, "m": 6}))
	var R := {3: [["r_tower_bell", 1]], 6: [["ash_heart", 1], ["relic_slot", 1]]}
	for k in R:
		if before < k and now >= k:
			var i := 0
			for it in R[k]:
				GameState.give(it[0], it[1])
				get_tree().create_timer(0.6 + i * 1.5).timeout.connect(func(): hud.item_get(it[0], it[1]); audio.sfx("pickup_big"))
				i += 1
	GameState.save()

func _trial_echo_menu() -> void:
	var ids: Array = []
	var D: Dictionary = GameState.flags.get("trials_echoes", {})
	for id in ["coveiro", "matilheira", "caedmon", "automato", "hilde", "mariposa", "elowen", "sineiro", "corvin", "vael", "ozias", "gemeos", "aldric", "seraphine", "carpideira", "custodio"]:
		if GameState.bosses.get(id, false) and ResourceLoader.exists("res://scripts/boss_%s.gd" % id):
			ids.append(id)
	if ids.is_empty():
		hud.dialogue([{"k": "trials_echo_none"}], [], Callable()); return
	var opts: Array = []
	for id in ids:
		Data.lang["_tr_e_" + id] = Data.t("boss_" + id) + (" ✓" if D.has(id) else "")
		opts.append("_tr_e_" + id)
	opts.append("back")
	hud.dialogue([{"k": "trials_echo_text"}], opts, func(c = 0):
		if c >= 0 and c < ids.size():
			start_echo(ids[c]))

func _boss_room(id: String) -> Dictionary:
	for rid in Data.rooms:
		for e in Data.rooms[rid]["ents"]:
			if e["t"] == "boss" and e.get("boss", "") == id:
				return {"room": rid, "d": e}
	return {}

func start_echo(id: String) -> void:
	trial_echo = id
	var br := _boss_room(id)
	if br.is_empty():
		load_room("r1_trials", Vector2.INF)
		spawn_boss_live(id, {"boss": id, "x": int(player.cx / T) + 9, "y": int(player.bottom / T) - (4 if id == "seraphine" else 1), "floor": int(player.bottom / T)})
	else:
		load_room(br["room"], Vector2.INF)
		var d: Dictionary = br["d"]
		var trig: int = int(d.get("trigger", d["x"]))
		var tx: int = trig - 3 if d.get("fromRight", false) else trig + 3
		player.pos = Vector2(tx * T + 4, room.floor_below(tx * T + 10, 60.0) - player.size.y); player.vel = Vector2.ZERO
		spawn_boss_live(id, d)
	if boss != null and is_instance_valid(boss):
		boss.max_hp *= 1.5; boss.hp = boss.max_hp
	toast(Data.t("echo_start").replace("{name}", Data.t("boss_" + id)))

func echo_won(id: String) -> void:
	var D: Dictionary = GameState.flags.get("trials_echoes", {})
	var first := not D.has(id)
	D[id] = true; GameState.flags["trials_echoes"] = D
	if first:
		GameState.ash += 700
		toast(Data.t("echo_won_first").replace("{name}", Data.t("boss_" + id)).replace("{n}", str(D.size())).replace("{m}", "16"))
	else:
		toast(Data.t("echo_won").replace("{name}", Data.t("boss_" + id)))
	trial_echo = ""
	GameState.save()
	await get_tree().create_timer(3.2).timeout
	GameState.hp = GameState.max_hp; GameState.flasks = GameState.max_flasks
	load_room("r1_trials", Vector2.INF)
	player.hp = player.max_hp

# ------------------------------------------------------------------ a Carpideira errante (wanderer.js)
var wander_t := 0.0
var wander_spot := {}

func _wander_unlocked() -> bool:
	var n := 0
	for k in GameState.bosses:
		if GameState.bosses[k] and k != "carpideira":
			n += 1
	return n >= 4

func _wander_eligible() -> bool:
	var d: Dictionary = room.def
	if d.get("noWanderer", false) or room.w < 64:
		return false
	for e in d["ents"]:
		if e["t"] in ["boss", "altar", "npc", "shrine"]:
			return false
	return true

func _wander_spot() -> Dictionary:
	var ptx := int(player.cx / T); var pty := int((player.bottom - 2) / T)
	var best := {}
	for ty in range(2, room.h - 1):
		for tx in range(3, room.w - 3):
			if not room.is_solid_tile(tx, ty + 1) or room.is_hazard(tx, ty + 1):
				continue
			var free := true
			for ddx in range(-1, 2):
				for ddy in 6:
					if room.is_solid_tile(tx + ddx, ty - ddy) or room.is_hazard(tx + ddx, ty - ddy):
						free = false
			if not free:
				continue
			var dist := absi(tx - ptx); var lvl := absi(ty - pty)
			if dist < 9:
				continue
			var score := -lvl * 6 - absi(dist - 14)
			if best.is_empty() or score > best["score"]:
				best = {"tx": tx, "ty": ty, "score": score}
	return best

func _wander_enter() -> void:
	wander_t = 0.0
	if GameState.bosses.get("carpideira", false) or not _wander_unlocked():
		return
	var f := GameState.flags
	f["carp_steps"] = int(f.get("carp_steps", 0)) + 1
	if not f.has("carp_due"):
		f["carp_due"] = 5 + randi() % 4
	var left: int = int(f["carp_due"]) - int(f["carp_steps"])
	if left > 0:
		if left == 1 or (left <= 3 and randf() < 0.8):
			get_tree().create_timer(0.7 + randf() * 1.5).timeout.connect(func(): audio.sfx("wail_far", 0.35 + (3 - left) * 0.15))
			if not f.get("carp_heard", false):
				f["carp_heard"] = true; toast(Data.t("msg_wail_far"))
		return
	if not _wander_eligible():
		return
	var sp := _wander_spot()
	if sp.is_empty():
		return
	f["carp_steps"] = 0; f["carp_due"] = 6 + randi() % 5
	wander_spot = {"room": room.id, "x": sp["tx"], "y": sp["ty"]}; wander_t = 2.4
	audio.sfx("wail_far", 0.9); toast(Data.t("msg_wail_near"))

func _wander_update(dt: float) -> void:
	if wander_t <= 0:
		return
	wander_t -= dt
	if wander_t > 0:
		return
	if wander_spot.get("room", "") != room.id or (boss != null and is_instance_valid(boss) and not boss.dead) or hud.dialogue_open():
		return
	spawn_boss_live("carpideira", {"boss": "carpideira", "x": wander_spot["x"], "y": wander_spot["y"], "floor": wander_spot["y"] + 1})
	var hp0: float = GameState.flags.get("carp_hp", 0.0)
	if boss != null and hp0 > 0 and hp0 < boss.max_hp:
		boss.hp = hp0

## os finais: cena por cima de tudo; no fim, os créditos e o menu principal
func play_ending(eid: String) -> void:
	get_tree().paused = false
	var layer := CanvasLayer.new(); layer.layer = 50
	add_child(layer)
	var e = load("res://scripts/ending.gd").new()
	e.setup(eid)
	layer.add_child(e)
	e.finished.connect(func(): quit_to_menu.emit())

func on_boss_defeated(b) -> void:
	audio.sfx("boss_die"); audio.sfx("cov_death"); shake(0.8); flash_screen(Color.WHITE, 0.6); hitstop(0.4)
	fx.burst(Vector2(b.cx, b.cy), 60, Color(1, 0.7, 0.4), 220.0, true)
	boss_active = false
	hud.boss = null
	Audio.stop_music(1.2)
	_refresh_doors()
	GameState.save()
	await get_tree().create_timer(2.6).timeout
	requiem(func():
		hud.item_get("ab_dash")
		toast(Data.t("tut_dash")))

func on_player_dead() -> void:
	dead_t = 0.0
	# morrer para um chefe: daí em diante a entrada da arena fica marcada com névoa (como no Dark Souls / Elden Ring)
	if boss_active and boss != null and is_instance_valid(boss) and not boss.dead:
		GameState.flags["fog_" + GameState.room] = true
	hud.died()

func _respawn() -> void:
	GameState.deaths += 1
	GameState.hp = GameState.max_hp
	player.hp = player.max_hp; player.dead = false; player.action = {}; player.burn = {}
	player.iframes = 1.0
	GameState.flasks = GameState.max_flasks
	var r: String = GameState.altar_room if GameState.altar_room != "" else "r1_wake"
	load_room(r, Vector2.INF)

# ------------------------------------------------------------------ mudar de sala pelas bordas
func _check_exit() -> void:
	if player.dead:
		return
	var sz: Vector2 = room.size_px()
	var c := Vector2(player.cx, player.cy)
	if c.x >= 0 and c.x < sz.x and c.y >= 0 and c.y < sz.y:
		return
	var gp := c + Vector2(room.gx, room.gy)
	var cell := Vector2i(floori(gp.x / (Data.CELL_W * T)), floori(gp.y / (Data.CELL_H * T)))
	var nb := Data.room_at_cell(cell)
	if nb == "" or nb == room.id:
		player.pos.x = clampf(player.pos.x, 0, sz.x - player.size.x)
		return
	var bottom_g := Vector2(player.cx, player.bottom) + Vector2(room.gx, room.gy)
	if boss_active:
		# as saídas estão fechadas durante a luta: em vez de ficar presa fora da sala, volta ao último chão firme
		player.pos.x = clampf(player.pos.x, 0, sz.x - player.size.x)
		if c.y >= sz.y or c.y < 0:
			if safe_pos != Vector2.INF:
				player.pos = safe_pos
			else:
				player.pos.y = room.floor_below(player.cx, 0.0) - player.size.y
			player.vel = Vector2.ZERO
		return
	# como no jogo web: escurece 0,07 s, troca de sala, e clareia 0,12 s com a protagonista a continuar o movimento
	var up := c.y < 0
	if up:
		bottom_g.y -= 4.0
	transition = {"t": 0.0, "phase": "out", "to": nb, "entry": bottom_g, "vel": player.vel, "up": up}

func _update_transition(dt: float) -> void:
	var trn := transition
	trn["t"] += dt
	if trn["phase"] == "out":
		hud.fade = minf(1.0, trn["t"] / 0.07)
		if trn["t"] >= 0.07:
			var keep: Dictionary = {} if player.action.get("type", "") in ["dodge", "attack"] else player.action
			var v: Vector2 = trn["vel"]
			load_room(trn["to"], trn["entry"])
			player.vel = v
			# a sair pelo teto, um impulso para chegar ao chão da sala de cima (game.checkExit do jogo web)
			if trn.get("up", false):
				player.vel.y = minf(v.y, -500.0)
			player.action = keep
			trn["phase"] = "in"; trn["t"] = 0.0
			GameState.room = room.id
			GameState.save()
	else:
		hud.fade = maxf(0.0, 1.0 - trn["t"] / 0.12)
		player.tick(dt)
		fx.step(dt)
		if trn["t"] >= 0.12:
			transition = {}; hud.fade = 0.0

# ------------------------------------------------------------------ tempo de cada região (como weather em js/data/regions.js)
# n: quantas, v: queda (px/s), dx: vento, s: tamanho, c: cor, k: "dot" ponto | "streak" risco de chuva | "glow" brilho que pulsa
const WEATHER := {
	"ash": {"n": 60, "v": [8.0, 22.0], "dx": -4.0, "s": [0.6, 1.6], "c": Color(0.85, 0.8, 0.78, 0.5), "k": "dot"},
	"rain": {"n": 110, "v": [260.0, 340.0], "dx": -40.0, "s": [7.0, 12.0], "c": Color(0.7, 0.8, 0.95, 0.35), "k": "streak"},
	"embers": {"n": 26, "v": [-14.0, -6.0], "dx": 2.0, "s": [0.8, 1.6], "c": Color(1.0, 0.65, 0.3, 0.7), "k": "glow"},
	"sparks": {"n": 34, "v": [-30.0, -12.0], "dx": 3.0, "s": [0.7, 1.4], "c": Color(1.0, 0.55, 0.2, 0.8), "k": "glow"},
	"fireflies": {"n": 22, "v": [-4.0, 4.0], "dx": 0.0, "s": [1.0, 1.8], "c": Color(0.7, 1.0, 0.8, 0.75), "k": "glow"},
	"wind": {"n": 40, "v": [10.0, 26.0], "dx": -70.0, "s": [0.6, 1.3], "c": Color(0.8, 0.78, 0.85, 0.4), "k": "dot"},
	"incense": {"n": 24, "v": [-6.0, -2.0], "dx": 1.0, "s": [0.8, 1.6], "c": Color(1.0, 0.9, 0.7, 0.35), "k": "glow"},
	"ashstorm": {"n": 90, "v": [20.0, 50.0], "dx": -60.0, "s": [0.7, 1.8], "c": Color(1.0, 0.55, 0.35, 0.55), "k": "dot"},
	"dust": {"n": 22, "v": [2.0, 6.0], "dx": 0.5, "s": [0.6, 1.2], "c": Color(0.8, 0.8, 0.9, 0.3), "k": "dot"},
}
var weather_kind := {}

func _init_weather() -> void:
	weather.clear()
	var key := "ash"
	if room != null:
		key = String(room.reg.get("weather", "ash"))
	weather_kind = WEATHER.get(key, WEATHER["ash"])
	for i in int(weather_kind["n"]):
		weather.append({"p": Vector2(randf() * 700, randf() * 400), "s": randf_range(weather_kind["s"][0], weather_kind["s"][1]),
			"v": randf_range(weather_kind["v"][0], weather_kind["v"][1]), "ph": randf() * TAU})

func _weather_step(dt: float) -> void:
	var dx: float = weather_kind.get("dx", -4.0)
	for w in weather:
		w["ph"] += dt
		w["p"] += Vector2(sin(w["ph"]) * 6.0 + dx, w["v"]) * dt
		if w["p"].y > 400: w["p"].y -= 420
		if w["p"].y < -20: w["p"].y += 420
		if w["p"].x < -20: w["p"].x += 720
		if w["p"].x > 700: w["p"].x -= 720

# ------------------------------------------------------------------ desenho de adereços, portões, urnas, altares
## estandartes com física: cortes da malha (colunas xs, filas vs, em fração da região) e zona presa à esquerda
const CLOTH_CUTS := {
	"banner": {"xs": [0.0, 0.25, 0.5, 0.75, 1.0], "vs": [0.0, 0.06, 0.2, 0.36, 0.52, 0.68, 0.84, 1.0], "pin": 0.0},
	"banner_w": {"xs": [0.0, 0.13, 0.3, 0.5, 0.7, 0.87, 1.0], "vs": [0.0, 0.12, 0.3, 0.48, 0.66, 0.84, 1.0], "pin": 0.0},
}

static var _cloths: Dictionary = {}

## estandartes com física: lista por sala em data/cloths.json ({k, x, y = ponto de suspensão no mundo, s = escala})
func _spawn_cloths() -> void:
	if _cloths.is_empty():
		var j = JSON.parse_string(FileAccess.get_file_as_string("res://data/cloths.json"))
		_cloths = j if j is Dictionary else {"_": []}
	var pm: Dictionary = Data.props
	var ptex := Data.tex("res://art/sprites/props.png")
	for e in _cloths.get(room.id, []):
		var items = pm["items"].get(e["k"])
		if items == null or not (e["k"] in CLOTH_CUTS):
			continue
		var cut: Dictionary = CLOTH_CUTS[e["k"]]
		var c = preload("res://scripts/banner_cloth.gd").new()
		c.setup(self, ptex, items[0], float(e.get("s", pm.get("S", 4))), Vector2(e["x"], e["y"]), cut["xs"], cut["vs"], float(cut["pin"]) * float(items[0][2]))
		room.add_child(c)

func _has_lava() -> bool:
	return _has_tile("L")

func _has_tile(ch: String) -> bool:
	for row in room.def["map"]:
		if ch in String(row):
			return true
	return false

var _cloth_sfx_t := 0
func _cloth_sfx() -> void:
	var now := Time.get_ticks_msec()
	if now - _cloth_sfx_t > 250:
		_cloth_sfx_t = now; audio.sfx("dodge", 0.3)

func _draw_props() -> void:
	if room == null:
		return
	var pm: Dictionary = Data.props
	var ptex := Data.tex("res://art/sprites/props.png")
	var S: float = pm.get("S", 4)
	# sombras de contacto: os objetos assentes no chão deixam de parecer a flutuar (também nas salas com arte gravada)
	for pr in room.def.get("props", []):
		var its = pm["items"].get(pr["k"])
		if its != null and _grounded(its[0], S):
			_shadow(Vector2(pr["x"] * T + T / 2.0, (pr["y"] + 1) * T), its[0][2] / S)
	for it3 in interactables:
		if it3["t"] in ["urn", "altar", "inscription"] and not (it3["t"] == "urn" and it3["hp"] <= 0):
			var its2 = pm["items"].get(it3["t"])
			if its2 != null:
				_shadow(_back(it3["p"], 0.0), its2[0][2] / S * BACK_SCALE)
	for pr in (room.def.get("props", []) if room.layers.is_empty() else []):
		var items = pm["items"].get(pr["k"])
		if items == null:
			continue
		if pr["k"] in CLOTH_CUTS:
			continue   # estandartes: pano com física (banner_cloth.gd)
		var it: Array = items[0]
		var base := Vector2(pr["x"] * T + T / 2.0, (pr["y"] + 1) * T + 1.0)
		props_node.draw_texture_rect_region(ptex, Rect2(base - Vector2(it[4], it[5]) / S, Vector2(it[2], it[3]) / S), Rect2(it[0], it[1], it[2], it[3]), Color(0.85, 0.82, 0.86))
	for it2 in interactables:
		match it2["t"]:
			"urn":
				if it2["hp"] > 0:
					_draw_prop_item("urn", it2["p"], ptex, S, pm, int(it2["p"].x / T) % 2 == 1)
			"altar":
				_draw_prop_item("altar", it2["p"], ptex, S, pm)
				if not GameState.flags.get("altar_" + String(it2["id"]), false):
					# apagado: só uma brasa a pulsar na taça (SpritesObj.altar)
					props_node.draw_circle(_back(it2["p"], -29 + 0.5), 1.0, Color(1, 0.38, 0.13, 0.35 + sin(Time.get_ticks_msec() / 500.0) * 0.2))
			"inscription":
				_draw_prop_item("inscription", it2["p"], ptex, S, pm)
			"item":
				# SpritesObj.pickup: ponto claro a flutuar com quatro faúlhas a rodar
				var tt := Time.get_ticks_msec() / 1000.0
				var ip: Vector2 = it2["p"] + Vector2(0, sin(tt * 2.5) * 2.0)
				props_node.draw_circle(ip, 2.4, Color("#fff6e0"))
				for q in 4:
					var an := tt * 1.5 + q * PI / 2.0
					props_node.draw_rect(Rect2(ip + Vector2(cos(an), sin(an)) * 5.0 - Vector2(0.5, 0.5), Vector2(1, 1)), Color("#fff6e0"))
	# plataformas móveis: desenhadas pelos nós de life/lift.gd (carril, roldanas, correntes e grade)
	for it3 in interactables:
		if it3["t"] == "lever":
			_draw_prop_item("lever_down" if it3["pulled"] else "lever_up", it3["p"], ptex, S, pm)
		elif it3["t"] == "shrine":
			_draw_prop_item("shrine_empty" if GameState.flags.get(it3["id"], false) else "shrine", it3["p"], ptex, S, pm)
	var gtex := Data.tex("res://art/sprites/grate.png")
	for d in doors:
		if d["k"] <= 0.01:
			continue
		var r := Rect2(d["x"] * T, d["y"] * T, d["w"] * T, d["h"] * T)
		var hh: float = r.size.y * d["k"]
		props_node.draw_texture_rect(gtex, Rect2(r.position, Vector2(r.size.x, hh)), false, Color(0.8, 0.78, 0.8))
	# cinza a cair à frente da câmara
	var c := cam.get_screen_center_position() - Vector2(350, 200)
	var wc: Color = weather_kind.get("c", Color(0.85, 0.8, 0.78, 0.5)); var wk: String = weather_kind.get("k", "dot")
	for w in weather:
		var q: Vector2 = c + w["p"]
		match wk:
			"streak":
				props_node.draw_line(q, q + Vector2(weather_kind["dx"], w["v"]).normalized() * w["s"], wc, 1.0)
			"glow":
				var a := 0.5 + 0.5 * sin(w["ph"] * 2.3)
				props_node.draw_circle(q, w["s"] * 1.6, Color(wc.r, wc.g, wc.b, wc.a * 0.25 * a))
				props_node.draw_rect(Rect2(q, Vector2(w["s"], w["s"])), Color(wc.r, wc.g, wc.b, wc.a * a))
			_:
				props_node.draw_rect(Rect2(q, Vector2(w["s"], w["s"])), wc)

## o adereço tem a âncora nos pés (não está pendurado nem preso à parede)
func _grounded(it: Array, _S: float) -> bool:
	return float(it[5]) >= float(it[3]) * 0.85

## sombra em píxeis por baixo de um objeto pousado: três degraus, sem gradiente
func _shadow(p: Vector2, w: float) -> void:
	var c := Vector2(roundf(p.x), roundf(p.y))
	var hw := roundf(w * 0.5)
	props_node.draw_rect(Rect2(c.x - hw - 2, c.y - 1, hw * 2 + 4, 2), Color(0, 0, 0, 0.28))
	props_node.draw_rect(Rect2(c.x - hw, c.y - 2, hw * 2, 3), Color(0, 0, 0, 0.32))
	props_node.draw_rect(Rect2(c.x - hw + 3, c.y - 2, hw * 2 - 6, 2), Color(0, 0, 0, 0.3))

const BACK_SCALE := 0.8
const BACK_RISE := 5.0

## ponto de um objeto de fundo: oy é o desvio vertical no desenho original (ex. -29 = taça do altar)
func _back(p: Vector2, oy: float) -> Vector2:
	return Vector2(p.x, p.y - BACK_RISE + oy * BACK_SCALE)

func _draw_prop_item(k: String, p: Vector2, ptex: Texture2D, S: float, pm: Dictionary, flip := false) -> void:
	var items = pm["items"].get(k)
	if items == null:
		return
	var it: Array = items[0]
	# objetos "ao fundo": mais pequenos, um pouco acima (encostados à parede) e mais escuros,
	# para o jogador passar claramente à frente deles
	p = _back(p, 0.0) + Vector2(0, 1)
	props_node.draw_set_transform(p, 0, Vector2(-BACK_SCALE if flip else BACK_SCALE, BACK_SCALE))
	var shade := Color(0.46, 0.44, 0.52) if not room.layers.is_empty() else Color(0.68, 0.66, 0.74)
	props_node.draw_texture_rect_region(ptex, Rect2(-Vector2(it[4], it[5]) / S, Vector2(it[2], it[3]) / S), Rect2(it[0], it[1], it[2], it[3]), shade)
	props_node.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

## brilhos aditivos dos objetos: fogo pintado e auréola do altar aceso, runas por ler (SpritesObj do jogo web)
func _draw_props_add() -> void:
	if room == null:
		return
	var tt := Time.get_ticks_msec() / 1000.0
	var fx_art: Texture2D = Data.tex("res://art/sprites/fx_art.png")
	for it2 in interactables:
		match it2["t"]:
			"altar":
				if GameState.flags.get("altar_" + String(it2["id"]), false):
					# fireArt(flames=[[0,-29,3]], 5.2): fotogramas 2–4 do fogo pintado
					var i := 2 + (int(floor(tt * 10.0 + 0.3 * 17.0)) % 3)
					var hh := 3.0 * 5.2 * BACK_SCALE; var ww := 53.0 * hh / 81.0
					var by: float = _back(it2["p"], -29.0).y
					props_add.draw_texture_rect_region(fx_art, Rect2(it2["p"].x - ww / 2.0, by + hh * 0.12 - hh, ww, hh), Rect2(i * 53, 0, 53, 81))
					_glow(props_add, Vector2(it2["p"].x, by - 3), 26.0, Color("#ff9030"), 0.45)
			"item":
				_glow(props_add, it2["p"] + Vector2(0, sin(tt * 2.5) * 2.0), 16.0, Color("#ffd8a0"), 0.7)
			"inscription":
				if not GameState.flags.get("ins_" + String(it2["id"]), false):
					_glow(props_add, _back(it2["p"], -14), 15.0, Color("#8aa8ff"), 0.3 + sin(tt * 2.0) * 0.08)

func _glow(ci: CanvasItem, at: Vector2, r: float, c: Color, a: float) -> void:
	ci.draw_texture_rect(fx.radial, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(c, a))

func _report_load(t0: int, id: String) -> void:
	if OS.is_debug_build():
		print("[sala] %s carregada em %.1f ms" % [id, (Time.get_ticks_usec() - t0) / 1000.0])
