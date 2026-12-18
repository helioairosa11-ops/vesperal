class_name Enemy
extends Actor
## Inimigo com ataques por fases (antecipação → golpe → recuperação), postura, atordoamento e IA própria.
## Valores e comportamentos copiados do jogo web (js/game/enemies.js).

const TELL_LEAD := 0.42

var kind := ""
var base := ""   # tipo de base (os gigantes "_big" portam-se como o bicho normal)
var K: Dictionary = {}
var sh: Dictionary = {}
var atk: Dictionary = {}
var cool := 0.0
var stagger := 0.0
var parried := false
var aggro := false
var mode_t := 0.0
var wander := 0
var anim := 0.0
var last_hit_t := 99.0
var flying := false
var hittable := true
var ash_drop := 10
var poise := 20.0
var interrupt_cd := 0.0   # depois de ser interrompido, o golpe seguinte não pode ser cortado (não dá para prender o inimigo a bater sem parar)
var poise_max := 20.0
var contact_dmg := 0.0
var anim_key := ""
var anim_kt := 0.0
var eye_light: PointLight2D
var surge_t := 0.0
var surging := false

func setup(k: String, tx: int, ty: int) -> void:
	kind = k
	base = k.trim_suffix("_big")
	K = kinds()[k]
	var c: Dictionary = K["cfg"]
	bulk = float(K.get("size", 1.0))
	size = Vector2(round(c["w"] * bulk), round(c["h"] * bulk))
	pos = Vector2(tx * 20 + 10 - size.x / 2, (ty + 1) * 20 - size.y)
	hp = c["hp"]; max_hp = hp
	poise = c.get("poise", 20.0); poise_max = poise
	ash_drop = c.get("ash", 10)
	contact_dmg = c.get("contact", 0.0)
	flying = c.get("flying", false)
	gravity = 0.0 if flying else 1350.0
	facing = -1
	team = "enemy"
	cool = randf_range(0.3, 1.2)
	want_face = [-1, 1].pick_random()
	sh = Data.sheet(K.get("sheet", "en_" + k))
	home_x = pos.x + size.x / 2.0
	if base == "gargoyle":
		perched = true; perch = pos
	if base == "drowned":
		submerged = true; hittable = false; rise = 0.0

var fx_add: Node2D
var _sm: Dictionary = {}
static var _radial: Texture2D

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# camada aditiva (globalCompositeOperation 'lighter' do jogo web): clarão de dano, sinais de ataque, rasto da arma
	fx_add = Node2D.new()
	var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	fx_add.material = m
	fx_add.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fx_add.z_index = 1
	add_child(fx_add)
	fx_add.draw.connect(_draw_add)
	if _radial == null:
		# brilho em degraus com pontilhado, do mesmo tamanho de píxel que a arte
		_radial = preload("res://scripts/vfx_atk.gd").glow()
	if K.has("eye"):
		eye_light = PointLight2D.new()
		eye_light.texture = world.light_tex
		eye_light.color = K["eye"]
		eye_light.energy = 0.7
		eye_light.texture_scale = 0.35
		add_child(eye_light)

# ------------------------------------------------------------------ comportamentos dos tipos da Região 1
static var _kinds: Dictionary = {}
static func kinds() -> Dictionary:
	if not _kinds.is_empty():
		return _kinds
	_kinds = {
		"husk": {
			"cfg": {"w": 14, "h": 30, "hp": 32, "poise": 14, "ash": 12}, "eye": Color(1, 0.55, 0.3),
			"attacks": {
				"swing": {"wind": 0.5, "act": 0.14, "rec": 0.6, "dmg": 13, "hb": [2, 6, 26, 26], "lunge": 70.0, "tell": ""},
				"lunge": {"wind": 0.65, "act": 0.18, "rec": 0.7, "dmg": 16, "hb": [0, 4, 28, 22], "lunge": 200.0, "tell": "white"},
			},
			"think": "_think_husk",
		},
		"crawler": {
			"cfg": {"w": 20, "h": 11, "hp": 18, "poise": 6, "ash": 8, "contact": 9}, "eye": Color(1, 0.5, 0.3),
			"attacks": {
				"pounce": {"wind": 0.45, "act": 0.3, "rec": 0.55, "dmg": 11, "hb": [-6, 0, 22, 12], "lunge": 240.0, "tell": "white"},
				"bite": {"wind": 0.22, "act": 0.1, "rec": 0.38, "dmg": 8, "hb": [4, 0, 15, 10], "lunge": 50.0, "tell": ""},
			},
			"think": "_think_crawler",
		},
		"wisp": {
			"cfg": {"w": 12, "h": 12, "hp": 14, "poise": 4, "ash": 10, "flying": true}, "eye": Color(1, 0.7, 0.3), "center": true,
			"attacks": {
				"spit": {"wind": 0.6, "act": 0.05, "rec": 0.6, "tell": "", "proj": true},
				"dive": {"wind": 0.5, "act": 0.42, "rec": 0.5, "dmg": 13, "tell": "white", "body": true},
			},
			"think": "_think_wisp",
		},
		"sexton": {
			"cfg": {"w": 16, "h": 34, "hp": 60, "poise": 26, "ash": 30}, "eye": Color(1, 0.6, 0.3),
			"attacks": {
				"sweep": {"wind": 0.55, "act": 0.2, "rec": 0.55, "dmg": 16, "hb": [0, 4, 46, 22], "tell": "white"},
				"slam": {"wind": 0.8, "act": 0.15, "rec": 0.8, "dmg": 22, "hb": [8, 0, 34, 14], "tell": "red", "shake": 0.25},
			},
			"think": "_think_sexton",
		},
		# ---------------- Região 2 (Muralhas)
		"sentinel": {
			"cfg": {"w": 16, "h": 32, "hp": 50, "poise": 30, "ash": 22}, "eye": Color(1, 0.55, 0.3), "guard": true,
			"attacks": {
				"thrust": {"wind": 0.5, "act": 0.14, "rec": 0.55, "dmg": 16, "hb": [4, 12, 40, 8], "lunge": 120.0, "tell": "white", "unguard": true},
				"bash": {"wind": 0.35, "act": 0.12, "rec": 0.5, "dmg": 10, "hb": [2, 6, 18, 24], "lunge": 160.0, "tell": "", "sfx": "shield"},
			},
			"think": "_think_sentinel",
		},
		"crossbow": {
			"cfg": {"w": 14, "h": 30, "hp": 26, "poise": 10, "ash": 18}, "eye": Color(1, 0.55, 0.3),
			"attacks": {"shoot": {"wind": 0.85, "act": 0.05, "rec": 0.9, "tell": "white", "sfx": "bolt"}},
			"think": "_think_crossbow",
		},
		"hound": {
			"cfg": {"w": 24, "h": 16, "hp": 28, "poise": 10, "ash": 16}, "eye": Color(1, 0.5, 0.3),
			"attacks": {"bite": {"wind": 0.32, "act": 0.22, "rec": 0.45, "dmg": 13, "hb": [4, 2, 20, 14], "lunge": 280.0, "tell": "", "hop": -160.0}},
			"think": "_think_hound",
		},
		# ---------------- Região 3 (Forjas)
		"thrall": {
			"cfg": {"w": 20, "h": 34, "hp": 75, "poise": 40, "ash": 32}, "eye": Color(1, 0.48, 0.19), "heavy": true,
			"attacks": {
				"slam": {"wind": 0.85, "act": 0.14, "rec": 0.9, "dmg": 24, "hb": [6, 0, 30, 30], "tell": "red", "armor": true, "shake": 0.3, "waves": true},
				"swipe": {"wind": 0.5, "act": 0.16, "rec": 0.6, "dmg": 16, "hb": [0, 8, 36, 22], "tell": "white", "lunge": 60.0, "sfx": "swing_heavy"},
			},
			"think": "_think_thrall",
		},
		"slag": {
			"cfg": {"w": 18, "h": 14, "hp": 24, "poise": 6, "ash": 10, "contact": 11}, "eye": Color(1, 0.4, 0.1),
			"attacks": {},
			"think": "_think_slag",
		},
		"smelter": {
			"cfg": {"w": 16, "h": 30, "hp": 36, "poise": 14, "ash": 22}, "eye": Color(1, 0.45, 0.15),
			"attacks": {"lob": {"wind": 0.7, "act": 0.05, "rec": 0.8, "tell": "", "sfx": "swing"}},
			"think": "_think_smelter",
		},
		# ---------------- Região 4 (Jardins)
		"thornmaid": {
			"cfg": {"w": 16, "h": 32, "hp": 40, "poise": 18, "ash": 20}, "eye": Color(0.63, 1, 0.44), "heavy": true,
			"attacks": {
				"whip": {"wind": 0.55, "act": 0.16, "rec": 0.6, "dmg": 15, "hb": [4, 10, 64, 10], "tell": "white", "sfx": "whip"},
				"burst": {"wind": 0.75, "act": 0.2, "rec": 0.7, "dmg": 18, "hb": [-34, 14, 68, 18], "tell": "red", "sfx": "whip", "centered": true},
			},
			"think": "_think_thornmaid",
		},
		"drowned": {
			"cfg": {"w": 16, "h": 32, "hp": 42, "poise": 20, "ash": 24}, "eye": Color(0.56, 0.94, 0.88),
			"attacks": {
				"grab": {"wind": 0.6, "act": 0.2, "rec": 0.75, "dmg": 20, "hb": [0, 8, 26, 22], "lunge": 110.0, "tell": "red"},
				"claw": {"wind": 0.4, "act": 0.12, "rec": 0.5, "dmg": 13, "hb": [0, 10, 24, 20], "lunge": 60.0, "tell": ""},
			},
			"think": "_think_drowned",
		},
		"moth": {
			"cfg": {"w": 14, "h": 12, "hp": 15, "poise": 4, "ash": 9, "flying": true},
			"attacks": {"dive": {"wind": 0.45, "act": 0.45, "rec": 0.4, "dmg": 11, "tell": "", "body": true, "sfx": "moth"}},
			"think": "_think_moth",
		},
		# ---------------- Região 5 (Torre dos Sinos)
		"gargoyle": {
			"cfg": {"w": 20, "h": 22, "hp": 46, "poise": 22, "ash": 26, "flying": true}, "eye": Color(1, 0.31, 0.19), "center": true,
			"attacks": {
				"dive": {"wind": 0.55, "act": 0.6, "rec": 0.6, "dmg": 18, "tell": "red", "body": true, "sfx": "wind"},
				"claw": {"wind": 0.4, "act": 0.14, "rec": 0.5, "dmg": 14, "hb": [0, 0, 26, 22], "tell": "white", "lunge": 90.0},
			},
			"think": "_think_gargoyle",
		},
		"acolyte": {
			"cfg": {"w": 14, "h": 30, "hp": 34, "poise": 14, "ash": 20}, "eye": Color(1, 0.85, 0.63),
			"attacks": {
				"ring": {"wind": 0.7, "act": 0.05, "rec": 0.8, "tell": "", "sfx": "bell_small"},
				"bash": {"wind": 0.4, "act": 0.12, "rec": 0.5, "dmg": 13, "hb": [0, 8, 24, 20], "tell": "white", "lunge": 80.0},
			},
			"think": "_think_acolyte",
		},
		"raven": {
			"cfg": {"w": 12, "h": 9, "hp": 8, "poise": 2, "ash": 5, "flying": true}, "eye": Color(1, 0.6, 0.25), "center": true,
			"attacks": {"swoop": {"wind": 0.3, "act": 0.5, "rec": 0.3, "dmg": 9, "tell": "", "body": true, "sfx": "wind"}},
			"think": "_think_raven",
		},
		# ---------------- Região 6 (Catedral)
		"penitent": {
			"cfg": {"w": 16, "h": 32, "hp": 55, "poise": 22, "ash": 30}, "eye": Color(1, 0.6, 0.25),
			"attacks": {
				"c1": {"wind": 0.35, "act": 0.12, "rec": 0.15, "dmg": 12, "hb": [0, 8, 34, 22], "lunge": 90.0, "tell": "", "sfx": "whip", "next": "c2"},
				"c2": {"wind": 0.2, "act": 0.12, "rec": 0.18, "dmg": 12, "hb": [0, 8, 34, 22], "lunge": 90.0, "tell": "", "sfx": "whip", "next": "c3"},
				"c3": {"wind": 0.55, "act": 0.15, "rec": 0.75, "dmg": 18, "hb": [0, 0, 40, 30], "lunge": 140.0, "tell": "white", "sfx": "swing_heavy"},
			},
			"think": "_think_penitent",
		},
		"vitrail": {
			"cfg": {"w": 18, "h": 26, "hp": 40, "poise": 16, "ash": 28, "flying": true}, "center": true, "heavy_weak": true,
			"attacks": {"shards": {"wind": 0.75, "act": 0.05, "rec": 0.8, "tell": "", "sfx": "glass"}},
			"think": "_think_vitrail",
		},
		"choir": {
			"cfg": {"w": 16, "h": 16, "hp": 30, "poise": 10, "ash": 20, "flying": true}, "center": true,
			"attacks": {"sing": {"wind": 0.9, "act": 0.05, "rec": 1.0, "tell": "", "sfx": "choir_hit"}},
			"think": "_think_choir",
		},
	}
	# ---------------- Região 7 (Palácio)
	_kinds["royalguard"] = {
		"cfg": {"w": 18, "h": 36, "hp": 95, "poise": 45, "ash": 45}, "eye": Color(1, 0.82, 0.44), "heavy": true, "guard": true,
		"attacks": {
			"sweep": {"wind": 0.6, "act": 0.18, "rec": 0.6, "dmg": 18, "hb": [-6, 4, 56, 24], "tell": "white", "sfx": "swing_heavy", "unguard": true},
			"thrust": {"wind": 0.75, "act": 0.16, "rec": 0.7, "dmg": 24, "hb": [4, 14, 56, 8], "lunge": 220.0, "tell": "red", "unguard": true},
			"overhead": {"wind": 0.7, "act": 0.14, "rec": 0.75, "dmg": 22, "hb": [6, 0, 36, 40], "tell": "white", "sfx": "swing_heavy", "armor": true, "unguard": true, "shake": 0.2},
		},
		"think": "_think_royalguard",
	}
	_kinds["courtier"] = {
		"cfg": {"w": 14, "h": 30, "hp": 30, "poise": 10, "ash": 24, "flying": true}, "eye": Color(0.5, 0.56, 1),
		"attacks": {"stab": {"wind": 0.45, "act": 0.12, "rec": 0.5, "dmg": 15, "hb": [0, 10, 26, 12], "tell": "white", "lunge": 120.0}},
		"think": "_think_courtier",
	}
	_kinds["torch"] = {
		"cfg": {"w": 14, "h": 28, "hp": 26, "poise": 8, "ash": 18}, "eye": Color(1, 0.45, 0.15),
		"attacks": {"burst": {"wind": 0.8, "act": 0.15, "rec": 0.2, "dmg": 22, "hb": [-34, -4, 68, 60], "tell": "red", "sfx": "explode", "centered": true, "shake": 0.35}},
		"think": "_think_torch",
	}
	# tamanho de cada tipo: os humanos ficam da altura da protagonista ou mais altos (antes eram mais baixos que ela),
	# os pesados bem mais altos; os bichos de garras/voadores à proporção (altura da protagonista ≈ 36)
	var SIZE := {"husk": 1.35, "sexton": 1.3, "sentinel": 1.2, "crossbow": 1.2, "hound": 1.35, "crawler": 1.6,
		"thrall": 1.45, "slag": 1.4, "smelter": 1.3, "thornmaid": 1.15, "drowned": 1.3, "moth": 1.3,
		"gargoyle": 1.4, "acolyte": 1.25, "raven": 1.3, "penitent": 1.35, "vitrail": 1.25, "choir": 1.3,
		"royalguard": 1.1, "courtier": 1.25, "torch": 1.05, "wisp": 1.3}
	for k in SIZE:
		_kinds[k]["size"] = SIZE[k]
	# variantes grandes: o mesmo bicho muito maior, mais lento a armar o golpe e muito mais duro (giant() em enemies.js)
	_giant("husk", {"size": 1.85, "cfg": {"hp": 130, "poise": 70, "ash": 75}, "dmg": 1.6, "speed": 0.8, "slow": 1.15})
	_giant("hound", {"size": 1.75, "cfg": {"hp": 115, "poise": 50, "ash": 80}, "dmg": 1.5, "speed": 0.9, "slow": 1.1})
	_giant("thrall", {"size": 1.55, "cfg": {"hp": 230, "poise": 110, "ash": 120}, "dmg": 1.4, "speed": 0.8, "slow": 1.12})
	_giant("drowned", {"size": 1.8, "cfg": {"hp": 150, "poise": 70, "ash": 95}, "dmg": 1.5, "speed": 0.85, "slow": 1.15})
	_giant("gargoyle", {"size": 1.75, "cfg": {"hp": 150, "poise": 70, "ash": 110}, "dmg": 1.45, "speed": 0.85, "slow": 1.1})
	_giant("penitent", {"size": 1.65, "cfg": {"hp": 190, "poise": 80, "ash": 120}, "dmg": 1.45, "speed": 0.75, "slow": 1.15})
	_giant("royalguard", {"size": 1.5, "cfg": {"hp": 280, "poise": 130, "ash": 170}, "dmg": 1.35, "speed": 0.85, "slow": 1.1})
	return _kinds

## a folha do gigante já é desenhada maior que a do bicho normal: desconta essa diferença para o tamanho final bater certo
static func _big_sheet_ratio(base: String) -> float:
	var a: Dictionary = Data.sprites.get("en_" + base, {}); var b: Dictionary = Data.sprites.get("en_%s_big" % base, {})
	if a.is_empty() or b.is_empty():
		return 1.0
	var fa: Dictionary = a["frames"][a["anims"]["idle"]["frames"][0]]; var fb: Dictionary = b["frames"][b["anims"]["idle"]["frames"][0]]
	var ha: float = fa["h"] / float(fa.get("s", a["scale"])); var hb: float = fb["h"] / float(fb.get("s", b["scale"]))
	return maxf(0.5, hb / maxf(1.0, ha))

static func _giant(base: String, o: Dictionary) -> void:
	var B: Dictionary = _kinds[base]
	var K2: Dictionary = B.duplicate(true)
	K2["sheet"] = "en_%s_big" % base; K2["size"] = o["size"] * float(B.get("size", 1.0)) / _big_sheet_ratio(base); K2["dmg_mult"] = o["dmg"]; K2["speed_mult"] = o["speed"]; K2["heavy"] = true; K2["big"] = true
	var c: Dictionary = K2["cfg"]
	for k in o["cfg"]:
		c[k] = o["cfg"][k]
	var slow: float = o["slow"]
	for an in K2["attacks"]:
		var a: Dictionary = K2["attacks"][an]
		a["wind"] = a["wind"] * slow; a["rec"] = a["rec"] * (1.0 + (slow - 1.0) * 0.6)
		if a.get("sfx", "whip") == "whip": a["sfx"] = "swing_heavy"
	_kinds[base + "_big"] = K2

var player:
	get: return world.player

func dx() -> float:
	return player.cx - cx

func dy() -> float:
	return player.cy - cy

func face() -> void:
	facing = 1 if dx() > 0 else -1

func sees(range_x: float, vert := 90.0) -> bool:
	if player.dead:
		return false
	return absf(dx()) <= range_x and absf(dy()) <= vert

func ledge_ahead(dir: int) -> bool:
	var fx := pos.x + size.x + 2 if dir > 0 else pos.x - 2
	var fy := bottom + 4
	if _hazard_at(fx):
		return true   # espinhos/lava à frente contam como precipício: os inimigos não entram lá
	return not world.room.solid_at(Vector2(fx, fy)) and not world.room.is_platform(floori(fx / 20.0), floori(fy / 20.0))

## há espinhos ou lava nesta coluna, à altura dos pés ou logo por baixo?
func _hazard_at(fx: float) -> bool:
	var tx := floori(fx / 20.0)
	return world.room.is_hazard(tx, floori((bottom - 2) / 20.0)) or world.room.is_hazard(tx, floori((bottom + 4) / 20.0))

var _hazard_cd := 0.0
## se ainda assim cair (empurrão, salto), a lava e os espinhos também lhe fazem dano
func _hazard_damage(dt: float) -> void:
	_hazard_cd -= dt
	if flying or _hazard_cd > 0.0 or is_boss():
		return
	var tx := floori(cx / 20.0)
	var lava: bool = world.room.tile(tx, floori((bottom - 2) / 20.0)) == "L" or world.room.tile(tx, floori((bottom - 8) / 20.0)) == "L"
	if lava or world.room.is_hazard(tx, floori((bottom - 2) / 20.0)):
		_hazard_cd = 0.5
		on_hit({"dmg": max_hp * (0.5 if lava else 0.25), "knock": 0.0, "hitstop": 0.0, "src": null, "unblockable": true, "id": -get_instance_id() * 7 - int(t * 10)})
		if lava:
			vel.y = -260.0

func wall_ahead(dir: int) -> bool:
	var fx := pos.x + size.x + 2 if dir > 0 else pos.x - 2
	return world.room.solid_at(Vector2(fx, bottom - 6))

func walk(dir: int, speed: float, dt: float) -> bool:
	if dir == 0:
		vel.x = move_toward(vel.x, 0, 900 * dt); return true
	if (on_ground and ledge_ahead(dir)) or wall_ahead(dir):
		vel.x = 0; return false
	_walk_spd = speed
	vel.x = move_toward(vel.x, dir * speed * K.get("speed_mult", 1.0), 1100 * dt)
	return true

func fly_to(target: Vector2, speed: float, dt: float) -> void:
	var d := target - Vector2(cx, cy)
	var sm: float = K.get("speed_mult", 1.0)
	var v := d.normalized() * minf(speed * sm, d.length() * 3.0 * sm)
	vel = vel.lerp(v, 1.0 - exp(-dt * 3.0 * sm))

func attack(nm: String) -> void:
	var s: Dictionary = K["attacks"][nm]
	var k := tempo()
	if k != 1.0:
		# ritmo de quem ataca (os chefes aceleram a cada fase): antecipação e recuperação mais curtas, o golpe igual
		s = s.duplicate()
		s["wind"] = maxf(0.12, float(s["wind"]) * k); s["rec"] = float(s["rec"]) * k
	atk = {"name": nm, "s": s, "t": 0.0, "phase": "wind", "id": Actor.new_attack_id()}
	atk_tween("wind", float(s["wind"]))
	if randf() < 0.45:
		voice("growl", 0.6)
	face()
	if s.get("tell", "") == "red":
		world.audio.sfx("danger_tell", 0.7)
	# chefes: nos golpes fortes junta-se energia no corpo durante a antecipação (vfx/boss/charge_vfx.tscn)
	if is_boss() and (s.get("tell", "") == "red" or s.get("armor", false)) and float(s["wind"]) >= 0.3:
		world.fx.gvfx("charge", {"pos": Vector2(cx + facing * size.x * 0.25, cy - size.y * 0.15), "dur": float(s["wind"]), "col": Color(s.get("charge_col", "#ff7a40")), "power": 1.0 + (bulk - 1.0) * 0.3})

## voz dos monstros (pack CC0 de Ogrebane): rosnado ao ver-te e ao atacar, gemido ao levar, estertor ao morrer.
## Grandes rosnam grave; espectros uivam com eco; cães, corvos e mariposas têm os sons próprios; os chefes têm os seus.
const VOICELESS := ["hound", "raven", "moth", "crossbow"]
const VOICE_BIG := ["gargoyle", "slag", "royalguard", "thrall", "sentinel"]
const VOICE_SPIRIT := ["wisp", "vitrail", "choir", "courtier"]
var _voice_cd := 0.0
func voice(kind: String, vol := 0.7) -> void:
	if is_boss() or base in VOICELESS or (kind != "die" and _voice_cd > 0.0):
		return
	_voice_cd = randf_range(0.9, 1.6)
	var big: bool = base in VOICE_BIG or K.get("big", false) or bulk > 1.2
	var nm := "mon_" + kind
	if kind == "growl":
		nm = "mon_wail" if base in VOICE_SPIRIT else ("mon_growl_big" if big else "mon_growl")
	elif base in VOICE_SPIRIT:
		nm = "mon_wail"
	world.audio.sfx(nm, vol)

## multiplicadores de ritmo (1 = normal); os chefes reescrevem-nos
func tempo() -> float:
	return 1.0
func cool_mult() -> float:
	return 1.0

# ------------------------------------------------------------------ ciclo
func tick(dt: float) -> void:
	_voice_cd -= dt
	super.tick(dt)
	anim += dt
	last_hit_t += dt
	attack_boxes.clear()
	if dead:
		# como no jogo web: abranda, desfaz-se em cinza a partir de 0,3 s e desaparece aos 0,7 s
		_death_t += dt
		vel.x *= 0.9
		if not flying:
			physics(dt, false)
		if _death_t > 0.3 and not is_boss():
			world.fx.dissolve(self, MATS.get(base, {}).get("ashCol", "#ff9040"))
		if _death_t > 0.7 and not is_boss():
			queue_free()
		return
	if not flying:
		_dist += vel.x * facing * dt   # a recuar de frente, o passo anda para trás
	cool = maxf(0.0, cool - dt)
	interrupt_cd = maxf(0.0, interrupt_cd - dt)
	if stagger > 0:
		stagger -= dt
		vel.x = move_toward(vel.x, 0, 600 * dt)
		if flying:
			vel.y = move_toward(vel.y, 0, 600 * dt)
	else:
		call(K["think"], dt)
		_update_attack(dt)
	if flying:
		pos += vel * dt
		# não atravessa paredes
		if world.room.rect_solid(Rect2(pos, size)):
			pos -= vel * dt; vel *= -0.3
	else:
		physics(dt)
	_hazard_damage(dt)
	if contact_dmg > 0 and not dead:
		attack_boxes.append({"rect": Rect2(pos, size), "dmg": contact_dmg, "id": -get_instance_id() * 10 - int(t), "parryable": false, "knock": 140.0, "src": self})

func _update_attack(dt: float) -> void:
	if atk.is_empty():
		return
	var s: Dictionary = atk["s"]
	atk["t"] += dt
	match atk["phase"]:
		"wind":
			if s.has("lunge"):
				vel.x = move_toward(vel.x, 0, 900 * dt)
			if atk["t"] >= s["wind"]:
				atk["phase"] = "act"; atk["t"] = 0.0
				atk_tween("act", float(s["act"]))
				if s.has("lunge") and on_ground:
					vel.x = facing * s["lunge"]
				_on_act(atk["name"], s)
		"act":
			if s.has("hb"):
				var b: Array = s["hb"]
				var rr: Rect2 = Rect2(cx + b[0] * bulk, bottom - b[3] * bulk, b[2] * bulk, b[3] * bulk) if s.get("centered", false) else front(b[0] * bulk, b[1] * bulk, b[2] * bulk, b[3] * bulk)
				attack_boxes.append({"rect": rr, "dmg": round(s["dmg"] * K.get("dmg_mult", 1.0)), "id": atk["id"], "parryable": s.get("tell", "") != "red", "unblockable": s.get("tell", "") == "red", "knock": 170.0, "src": self, "fire": s.get("fire", false)})
			if s.get("body", false):
				attack_boxes.append({"rect": Rect2(pos - Vector2(2, 2), size + Vector2(4, 4)), "dmg": s["dmg"], "id": atk["id"], "parryable": true, "knock": 160.0, "src": self})
			_during(atk["name"], s, dt)
			if atk.is_empty():
				return   # o ataque foi interrompido a meio (atordoado, morto, trocado)
			if atk["t"] >= s["act"]:
				atk["phase"] = "rec"; atk["t"] = 0.0
				atk_tween("rec", float(s["rec"]))
				if s.has("lunge"):
					vel.x *= 0.3
		"rec":
			vel.x = move_toward(vel.x, 0, 900 * dt)
			if atk["t"] >= s["rec"]:
				_on_end(atk["name"])
				if s.has("next"):
					var nx: String = s["next"]
					atk = {}; _start(nx); return
				atk = {}
				cool = randf_range(0.5, 1.1) * cool_mult()
				# depois de golpear, às vezes dá um passo atrás (não fica colado à espera de levar)
				if randf() < 0.4:
					backoff_t = randf_range(0.2, 0.4)

func _on_act(nm: String, s: Dictionary) -> void:
	if s.get("shake", 0.0) > 0:
		world.shake(s["shake"]); world.audio.sfx("crush")
		world.fx.dust(Vector2(cx + facing * 26, bottom), 10)
	else:
		world.audio.sfx(String(s.get("sfx", "swing")))
	if base == "wisp" and nm == "spit":
		var a := (Vector2(player.cx, player.cy) - Vector2(cx, cy)).normalized()
		world.audio.sfx("shoot")
		world.spawn_projectile({"pos": Vector2(cx + facing * 2, cy + 2), "vel": a * 150.0, "size": Vector2(9, 9), "dmg": 12.0, "kind": "orb", "color": Color("#ff9040"), "trail": true, "life": 4.0})
	if base == "crossbow" and nm == "shoot":
		var o := Vector2(cx + facing * 12, pos.y + 12)
		world.spawn_projectile({"pos": o, "vel": Vector2(facing * 330.0, 0), "size": Vector2(12, 4), "dmg": 15.0, "kind": "bolt", "color": Color("#c0b090"), "life": 3.0})
	if s.get("waves", false):
		# o martelo no chão solta duas ondas de choque, uma para cada lado
		for sd in [-1, 1]:
			world.spawn_projectile({"pos": Vector2(cx + facing * 22, bottom - 6), "vel": Vector2(sd * 170.0, 0), "size": Vector2(14, 10), "dmg": 12.0, "kind": "shockwave", "color": Color("#ff8040"), "life": 1.1, "solid": false, "parryable": false})
	if base == "smelter" and nm == "lob":
		var ddx: float = player.cx - cx
		world.spawn_projectile({"pos": Vector2(cx, pos.y + 4), "vel": Vector2(ddx / 0.9, -330.0), "grav": 700.0, "size": Vector2(10, 10), "dmg": 15.0, "kind": "molten", "color": Color("#ff7020"), "life": 3.0, "parryable": false, "fire": true, "on_wall": "fire"})
	if s.has("hop") and on_ground:
		vel.y = s["hop"]
	if (base == "gargoyle" and nm == "dive") or (base == "raven" and nm == "swoop"):
		vel = (Vector2(player.cx, player.cy) - Vector2(cx, cy)).normalized() * (320.0 if base == "gargoyle" else 240.0)
	if base == "acolyte" and nm == "ring":
		for sd in [-1, 1]:
			world.spawn_projectile({"pos": Vector2(cx, cy), "vel": Vector2(sd * 170.0, 0), "size": Vector2(10, 26), "dmg": 12.0, "kind": "wave", "color": Color("#e8d090"), "life": 2.2})
	if base == "vitrail" and nm == "shards":
		var a0 := (Vector2(player.cx, player.cy) - Vector2(cx, cy)).angle()
		for i in [-1, 0, 1]:
			var a: float = a0 + i * 0.22
			world.spawn_projectile({"pos": Vector2(cx, cy), "vel": Vector2(cos(a), sin(a)) * 230.0, "size": Vector2(7, 7), "dmg": 11.0, "kind": "glass", "color": Color(["#ff6080", "#6080ff", "#ffd060"].pick_random()), "life": 3.0})
	if base == "choir" and nm == "sing":
		for i in 6:
			var a2: float = i / 6.0 * TAU + anim
			world.spawn_projectile({"pos": Vector2(cx, cy), "vel": Vector2(cos(a2), sin(a2)) * 110.0, "size": Vector2(9, 9), "dmg": 10.0, "kind": "note", "color": Color("#d0a0ff"), "life": 3.0, "solid": false})
	if base == "moth" and nm == "dive":
		vel = (Vector2(player.cx, player.cy) - Vector2(cx, cy)).normalized() * 260.0
	if base == "thornmaid" and nm == "burst":
		world.audio.sfx("break", 0.5); world.fx.dust(Vector2(cx, bottom), 14)
	if base == "wisp" and nm == "dive":
		var a2 := (Vector2(player.cx, player.cy) - Vector2(cx, cy)).normalized()
		vel = a2 * 260.0

var fade := 0.0
var vanish_t := 0.5
var placed := false
var bulk := 1.0   # tamanho do bicho (os grandes e os de garras): corpo, desenho e golpes
var guarding := false
var anim_override := ""
var anim_idx := 0.0
var submerged := false     # o Afogado escondido debaixo de água (só se vê a ondulação)
var rise := 1.0
var open_t := false
var perched := false
var perch := Vector2.ZERO
var returning := false
var circle_t := 0.0
var summoned := false   # chamado por um chefe (não dá cinza e morre com ele)

func _during(_name: String, _s: Dictionary, _dt: float) -> void:
	pass

func _on_end(nm: String) -> void:
	if base == "torch" and nm == "burst":
		die(); return
	if base == "courtier" and nm == "stab":
		vanish_t = 0.8
	if base == "crawler" and nm == "bite":
		vel.x = -facing * 110.0
	if base in ["wisp", "moth", "raven"]:
		vel *= 0.3
	if base == "gargoyle" and nm == "dive":
		returning = true

# ================================================================== IA
## Perceção: vê a protagonista se estiver perto, à frente (ou muito perto, ouve-a) e sem paredes no meio.
## Memória: depois de a perder de vista, vai ao último sítio onde a viu durante uns segundos e depois volta à ronda.
## Combate: fica na sua distância (com margem para não tremer), espera a vez (no máximo dois a atacar ao mesmo
## tempo), escolhe golpes conforme a distância sem repetir sempre o mesmo, recua depois de atacar, reage aos teus
## golpes e às tuas esquivas, e nunca se atira de uma plataforma às cegas.
var home_x := 0.0
var last_seen := Vector2.INF
var memory := 0.0
var alert_t := 0.0
var turn_t := 0.0
var want_face := -1
var last_atk := ""
var backoff_t := 0.0
var strafe_t := 0.0
var react_cd := 0.0
var hold := false

func _sense(range_x: float, vert: float, hear := 46.0) -> bool:
	if player == null or player.dead:
		return false
	var d := Vector2(dx(), dy())
	if absf(d.x) > range_x or absf(d.y) > vert:
		return false
	var in_front := signf(d.x) == facing or absf(d.x) < 8
	if not in_front and d.length() > hear and not aggro:
		return false
	return world.room.ray_clear(Vector2(cx, pos.y + 6), Vector2(player.cx, player.pos.y + 8))

## percebe e atualiza o estado de alerta; devolve true quando está a combater
func _perceive(dt: float, range_x: float, vert := 90.0) -> bool:
	react_cd = maxf(0.0, react_cd - dt)
	backoff_t = maxf(0.0, backoff_t - dt)
	if _sense(range_x, vert):
		if not aggro:
			aggro = true; alert_t = 0.28    # um instante de surpresa antes de avançar
			voice("growl", 0.8)
			want_face = 1 if dx() > 0 else -1; facing = want_face
		last_seen = Vector2(player.cx, player.bottom); memory = 3.0
	elif aggro:
		memory -= dt
		if memory <= 0:
			aggro = false; last_seen = Vector2.INF
	alert_t = maxf(0.0, alert_t - dt)
	return aggro

## vira-se para a protagonista com um pequeno atraso (dá para lhe passar por trás)
func _turn_to(target_x: float, dt: float, delay := 0.16) -> void:
	var w := 1 if target_x > cx else -1
	if w != facing:
		turn_t += dt
		if turn_t >= delay:
			facing = w; turn_t = 0.0
	else:
		turn_t = 0.0

## ainda há chão para onde vai? (deixa descer degraus pequenos, nunca abismos)
func _safe_step(dir: int) -> bool:
	var fx := pos.x + size.x + 3 if dir > 0 else pos.x - 3
	if _hazard_at(fx):
		return false
	if world.room.solid_at(Vector2(fx, bottom - 6)) or world.room.solid_at(Vector2(fx, pos.y + 4)):
		return false
	for k in range(0, 4):
		var fy := bottom + 4 + k * 20
		if world.room.solid_at(Vector2(fx, fy)) or world.room.is_platform(floori(fx / 20.0), floori(fy / 20.0)):
			return true
	return false

## outro inimigo à frente, colado? (não se empilham)
func _crowded(dir: int) -> bool:
	for a in world.actors.get_children():
		if a == self or not (a is Actor) or a.dead or a == world.player or not a.has_method("on_parried"):
			continue
		if absf(a.bottom - bottom) < 20 and signf(a.cx - cx) == dir and absf(a.cx - cx) < (size.x + a.size.x) * 0.5 + 6:
			return true
	return false

func _go(dir: int, speed: float, dt: float) -> bool:
	if dir == 0:
		vel.x = move_toward(vel.x, 0, 900 * dt); return true
	if not on_ground and not flying:
		return true
	if not _safe_step(dir) or _crowded(dir):
		vel.x = move_toward(vel.x, 0, 1200 * dt); return false
	vel.x = move_toward(vel.x, dir * speed, 1100 * dt)
	return true

## ronda calma perto de casa, com pausas
func _patrol(dt: float, speed: float, radius := 90.0) -> void:
	mode_t -= dt
	if mode_t <= 0:
		mode_t = randf_range(1.2, 3.2)
		if absf(cx - home_x) > radius:
			wander = 1 if home_x > cx else -1
		else:
			wander = [-1, 0, 0, 1].pick_random()
		if wander != 0:
			facing = wander
	if not _go(wander, speed, dt):
		wander = -wander if wander != 0 else 0
		if wander != 0:
			facing = wander
		mode_t = minf(mode_t, randf_range(0.4, 1.0))

## vez de atacar: no máximo dois inimigos a atacar a protagonista ao mesmo tempo
func _can_take_turn() -> bool:
	var n := 0
	for a in world.actors.get_children():
		if a != self and a is Actor and not a.dead and a.has_method("on_parried") and not a.atk.is_empty():
			n += 1
	return n < 2

func _choose(options: Array) -> String:
	# options: [[nome, peso]]; o último golpe pesa menos (variedade)
	var total := 0.0
	for o in options:
		total += o[1] * (0.45 if o[0] == last_atk else 1.0)
	var r := randf() * total
	for o in options:
		r -= o[1] * (0.45 if o[0] == last_atk else 1.0)
		if r <= 0:
			return o[0]
	return options[0][0]

func _start(nm: String) -> void:
	last_atk = nm
	attack(nm)

## a protagonista está a atacar perto e à frente?
func _player_threat(range_x: float) -> bool:
	return player.action.get("type", "") == "attack" and absf(dx()) < range_x and signf(cx - player.cx) == player.facing

## ataque de chão comum: aproxima-se até à distância do golpe, espera a vez, ataca, recua um pouco
func _melee(dt: float, speed: float, reach: float, options_near: Array, options_far: Array, far_reach: float) -> void:
	if alert_t > 0:
		vel.x = move_toward(vel.x, 0, 900 * dt); return
	var tx: float = player.cx if _sense(400, 140) else last_seen.x
	_turn_to(tx, dt)
	var d := absf(tx - cx)
	var dir := 1 if tx > cx else -1
	if backoff_t > 0:
		_go(-dir, speed * 0.8, dt); return
	var same_level := absf(dy()) < 34
	if cool <= 0 and same_level and facing == dir and _can_take_turn():
		if d < reach:
			_start(_choose(options_near)); return
		if not options_far.is_empty() and d < far_reach and d > reach * 0.9:
			_start(_choose(options_far)); return
	# distância de espera: um pouco fora do alcance enquanto não é a sua vez
	var band := reach * (0.85 if cool <= 0 else 1.6)
	if d > band + 8:
		hold = false
		if not _go(dir, speed, dt):
			# não consegue chegar (abismo, parede): fica à beira, de frente, à espera
			vel.x = move_toward(vel.x, 0, 900 * dt)
	elif d < band - 12 and cool > 0:
		_go(-dir, speed * 0.45, dt)
	else:
		vel.x = move_toward(vel.x, 0, 900 * dt)

func _think_husk(dt: float) -> void:
	if not atk.is_empty():
		return
	if _perceive(dt, 190):
		# o Cinzento é lento e teimoso: avança, golpeia; às vezes lança-se de mais longe
		var big: bool = K.get("big", false)
		var reach := 30.0 * (1.7 if big else 1.0)
		_melee(dt, 34.0 if big else 50.0, reach, [["swing", 3.0], ["lunge", 1.0]], [["lunge", 1.0]], reach * 2.4)
		if cool > 0.25 and last_atk == "lunge" and randf() < 0.01:
			backoff_t = 0.35
	else:
		_patrol(dt, 22)

func _think_crawler(dt: float) -> void:
	if not atk.is_empty():
		return
	surge_t -= dt
	if surge_t <= 0:
		surging = not surging
		surge_t = randf_range(0.28, 0.42) if surging else randf_range(0.14, 0.3)
	if _perceive(dt, 210, 60):
		if alert_t > 0:
			return
		_turn_to(player.cx, dt, 0.08)
		var d := absf(dx())
		var dir := 1 if dx() > 0 else -1
		# rastejante nervoso: se a protagonista ataca perto, salta para trás
		if react_cd <= 0 and _player_threat(40) and on_ground and randf() < 0.55:
			vel = Vector2(-dir * 170, -120); react_cd = 1.2; return
		if backoff_t > 0:
			_go(-dir, 120, dt); return
		if cool <= 0 and on_ground and absf(dy()) < 30 and _can_take_turn():
			if d < 26:
				_start("bite"); backoff_t = 0.0; return
			if d > 44 and d < 96:
				_start("pounce"); vel.y = -160; return
		# avança aos arrancos e, depois de morder, afasta-se para voltar a atacar
		if d > 30:
			_go(dir, 118.0 if surging else 12.0, dt)
		elif cool > 0:
			_go(-dir, 70, dt)
	else:
		if not _go(facing, 46.0 if surging else 0.0, dt):
			facing *= -1

func _think_wisp(dt: float) -> void:
	if _perceive(dt, 240, 170):
		if not atk.is_empty():
			if atk["name"] != "dive" or atk["phase"] == "rec":
				vel *= 0.92
			return
		# chama errante: mantém-se de lado e acima, muda de lado de vez em quando, e foge se a protagonista se aproxima
		strafe_t -= dt
		if strafe_t <= 0:
			strafe_t = randf_range(2.0, 3.5)
			want_face = -want_face if randf() < 0.5 else want_face
		var side := want_face if want_face != 0 else 1
		var target := Vector2(player.cx + side * 96, player.cy - 64 + sin(anim * 2.0) * 18.0)
		if Vector2(dx(), dy()).length() < 50:
			target = Vector2(cx, cy) - Vector2(dx(), dy()).normalized() * 80.0
		fly_to(target, 90, dt)
		face()
		if cool <= 0 and _can_take_turn():
			var d := Vector2(dx(), dy()).length()
			_start("dive" if d < 130 and randf() < 0.4 and last_atk != "dive" else "spit")
	else:
		vel = vel.lerp(Vector2(sin(anim) * 12.0, cos(anim * 1.3) * 8.0), 0.05)

func _think_sexton(dt: float) -> void:
	if not atk.is_empty():
		return
	if _perceive(dt, 210):
		# o Sacristão guarda distância: varre de longe, bate no chão quando estás parado perto ou depois de levar golpes
		var d := absf(dx())
		if d < 24 and cool > 0.3 and react_cd <= 0:
			backoff_t = 0.4; react_cd = 1.0
		var slam_w := 2.0 if absf(player.vel.x) < 20 else 0.6
		if last_hit_t < 0.8:
			slam_w += 1.5
		_melee(dt, 40, 50, [["sweep", 2.0], ["slam", slam_w]], [], 0.0)
	else:
		_patrol(dt, 18, 60)

# ---------------- Região 2
## Sentinela: escudo sempre à frente (só baixa a guarda na estocada); se a encostam, empurra com o escudo
func _think_sentinel(dt: float) -> void:
	if not atk.is_empty():
		guarding = not atk["s"].get("unguard", false) or atk["phase"] == "rec"
		return
	guarding = true
	if _perceive(dt, 200):
		var d := absf(dx())
		if d < 26 and cool <= 0 and _can_take_turn():
			_start("bash"); return
		_melee(dt, 38, 52, [["thrust", 1.0]], [], 0.0)
	else:
		_patrol(dt, 18, 60)

## Besteiro: mantém distância e dispara ao nível da protagonista
func _think_crossbow(dt: float) -> void:
	if not atk.is_empty():
		return
	if _perceive(dt, 300, 60):
		if alert_t > 0:
			return
		face()
		var d := absf(dx())
		if d < 70:
			_go(-facing, 60, dt)
		else:
			vel.x = move_toward(vel.x, 0, 900 * dt)
		if cool <= 0 and absf(dy()) < 40 and d < 320 and _can_take_turn():
			_start("shoot")
	else:
		_patrol(dt, 16, 50)

## Cão de Cinza: uiva ao ver, rodeia a galope e salta quando lhe viram costas ou param
func _think_hound(dt: float) -> void:
	if not atk.is_empty():
		return
	var was := aggro
	if _perceive(dt, 260, 80):
		if not was:
			world.audio.sfx("howl", 0.35); circle_t = randf_range(0.6, 1.2)
		var p = player
		var d := absf(dx())
		var exposed: bool = ((p.facing > 0) == (cx < p.cx)) or absf(p.vel.x) < 10
		circle_t -= dt
		if d < 90 and cool <= 0 and on_ground and (exposed or circle_t <= 0) and _can_take_turn():
			face(); _start("bite"); circle_t = randf_range(1.0, 1.8); return
		if d < 60:
			facing = 1 if cx > p.cx else -1; _go(facing, 110, dt)
		elif d > 120:
			face(); _go(facing, 150, dt)
		else:
			face(); _go(facing if sin(anim * 2.2) > 0 else -facing, 70, dt)
	else:
		_patrol(dt, 25, 90)

# ---------------- Região 3
## Escravo da Forja: lento e pesado, martela o chão (ondas para os dois lados) ou varre
func _think_thrall(dt: float) -> void:
	if not atk.is_empty():
		return
	if _perceive(dt, 220):
		_melee(dt, 32, 48, [["slam", 1.0], ["swipe", 1.0]], [], 0.0)
	else:
		_patrol(dt, 14, 50)

var hop_t := 0.8
## Escória: salta aos saltos para cima de quem a vê; ao morrer parte-se em duas mais pequenas
func _think_slag(dt: float) -> void:
	_perceive(dt, 220, 100)
	hop_t -= dt
	if on_ground:
		vel.x = move_toward(vel.x, 0, 600 * dt)
		if hop_t <= 0:
			hop_t = randf_range(0.7, 1.3)
			if aggro: face()
			else: facing = [-1, 1].pick_random()
			vel.y = -randf_range(240, 330); vel.x = facing * randf_range(80, 130)
			world.audio.sfx("splash", 0.2)

## Fundidor: fica longe e atira metal fundido em arco (deixa fogo onde cai)
func _think_smelter(dt: float) -> void:
	if not atk.is_empty():
		return
	if _perceive(dt, 280, 140):
		if alert_t > 0:
			return
		face()
		var d := absf(dx())
		if d < 60: _go(-facing, 50, dt)
		else: vel.x = move_toward(vel.x, 0, 900 * dt)
		if cool <= 0 and d < 300 and _can_take_turn():
			_start("lob")
	else:
		_patrol(dt, 14, 50)

# ---------------- Região 4
## Espinheira: enraizada, adormecida até alguém chegar perto; chicoteia de longe e rebenta raízes de perto
func _think_thornmaid(dt: float) -> void:
	vel.x = 0
	if not atk.is_empty():
		anim_override = ""; return
	if _sense(110, 60) or (aggro and absf(dx()) < 110 and absf(dy()) < 60):
		aggro = true; face(); anim_override = ""
		if cool <= 0 and _can_take_turn():
			_start("burst" if absf(dx()) < 30 else "whip")
	else:
		aggro = false
		anim_override = "dormant" if last_hit_t > 0.3 else ""

## Afogado: escondido na água até a protagonista passar perto; ergue-se e agarra
func _think_drowned(dt: float) -> void:
	if submerged:
		hittable = false
		if absf(dx()) < 70 and absf(dy()) < 60:
			submerged = false; hittable = true; rise = 0.01; aggro = true
			world.audio.sfx("splash"); world.fx.dust(Vector2(cx, bottom), 12)
		return
	if rise < 1.0:
		rise = minf(1.0, rise + dt * 1.6)
		anim_override = "rise"; anim_idx = rise * 6.0
		return
	anim_override = ""
	if not atk.is_empty():
		return
	face()
	var d := absf(dx())
	if d < 36 and cool <= 0 and _can_take_turn():
		_start("grab" if randf() < 0.4 else "claw")
	else:
		_go(facing, 35, dt)

## Mariposa: voa à volta da cabeça da protagonista e mergulha
func _think_moth(dt: float) -> void:
	if not atk.is_empty():
		if atk["phase"] != "act":
			vel *= 0.9
		return
	var t2 := anim
	if _perceive(dt, 220, 160):
		var p = player
		fly_to(Vector2(p.cx + sin(t2 * 1.7) * 70.0, p.cy - 50.0 + cos(t2 * 2.3) * 30.0), 110, dt)
		if cool <= 0 and Vector2(dx(), dy()).length() < 140 and _can_take_turn():
			_start("dive")
	else:
		fly_to(Vector2(home_x + sin(t2) * 40.0, pos.y + sin(t2 * 2.1) * 4.0), 50, dt)
	face()

# ---------------- Região 5
## Gárgula: pousada como estátua (não leva dano), acorda quando passam por baixo, mergulha e volta ao poleiro
func _think_gargoyle(dt: float) -> void:
	if perched:
		vel = Vector2.ZERO; hittable = false; anim_override = "perch"; anim_idx = 0.0
		if absf(dx()) < 90 and dy() > 0 and dy() < 220:
			perched = false; hittable = true; anim_override = ""; aggro = true
			world.audio.sfx("roar", 0.4); _start("dive")
		return
	if not atk.is_empty():
		if atk["phase"] == "wind":
			vel.x *= 0.9; vel.y = -30
		return
	if returning:
		fly_to(perch + size / 2.0, 160, dt)
		if (Vector2(cx, cy) - perch - size / 2.0).length() < 8:
			returning = false; cool = 1.0
		if cool <= 0 and Vector2(dx(), dy()).length() < 160:
			returning = false
		return
	var p = player
	face()
	fly_to(Vector2(p.cx - facing * 40, p.cy - 50), 120, dt)
	if cool <= 0 and _can_take_turn():
		_start("claw" if Vector2(dx(), dy()).length() < 50 else "dive")

## Acólito dos Sinos: toca o sino (ondas para os dois lados) de longe, empurra de perto
func _think_acolyte(dt: float) -> void:
	if not atk.is_empty():
		return
	if _perceive(dt, 240):
		if alert_t > 0:
			return
		face()
		var d := absf(dx())
		if cool <= 0 and _can_take_turn():
			_start("bash" if d < 36 else "ring"); return
		if d > 120: _go(facing, 40, dt)
		elif d < 50: _go(-facing, 40, dt)
		else: vel.x = move_toward(vel.x, 0, 900 * dt)
	else:
		_patrol(dt, 16, 50)

## Corvo: em bando, dá voltas por cima da protagonista e pica
func _think_raven(dt: float) -> void:
	if not atk.is_empty():
		return
	var t2 := anim + home_x * 0.01
	if _perceive(dt, 240, 180):
		var p = player
		fly_to(Vector2(p.cx + cos(t2 * 1.4) * 80.0, p.cy - 70.0 + sin(t2 * 2.0) * 20.0), 140, dt)
		if cool <= 0:
			_start("swoop")
	else:
		vel = Vector2.ZERO
	facing = 1 if vel.x > 0 else -1

# ---------------- Região 6
## Penitente: avança depressa e encadeia três golpes (o último aparável)
func _think_penitent(dt: float) -> void:
	if not atk.is_empty():
		return
	if _perceive(dt, 230):
		_melee(dt, 70, 50, [["c1", 1.0]], [], 0.0)
	else:
		_patrol(dt, 20, 60)

var blink_t := 3.0
## Vitral: flutua, desaparece num clarão e reaparece perto, dispara três estilhaços (frágil a golpes pesados)
func _think_vitrail(dt: float) -> void:
	if not _perceive(dt, 280, 200):
		fly_to(Vector2(home_x, pos.y + sin(anim) * 2.0), 30, dt); return
	face()
	blink_t -= dt
	if blink_t <= 0 and atk.is_empty():
		blink_t = randf_range(3, 5)
		world.audio.sfx("light", 0.4); world.fx.burst(Vector2(cx, cy), 14, Color("#c0a0ff"), 100.0, true)
		var old := pos
		var sz: Vector2 = world.room.size_px()
		pos = Vector2(clampf(player.cx + [-1, 1].pick_random() * randf_range(90, 140), 20, sz.x - 40), clampf(player.cy - randf_range(50, 90), 20, sz.y - 60))
		if world.room.rect_solid(Rect2(pos, size)):
			pos = old
		world.fx.burst(Vector2(cx, cy), 14, Color("#c0a0ff"), 100.0, true)
	if atk.is_empty():
		vel.x *= 0.9; vel.y = sin(anim * 2.0) * 10.0
		if cool <= 0:
			_start("shards")

## Coro: anjo cantor que paira por cima e solta notas em círculo
func _think_choir(dt: float) -> void:
	if _perceive(dt, 260, 200):
		var p = player
		fly_to(Vector2(p.cx + sin(anim * 0.6) * 100.0, p.cy - 80.0), 60, dt)
		if cool <= 0 and atk.is_empty():
			_start("sing")
	else:
		fly_to(Vector2(home_x, pos.y + sin(anim) * 2.0), 30, dt)

# ---------------- Região 7
## Guarda Real: escudo erguido até golpear; três golpes pesados à escolha
func _think_royalguard(dt: float) -> void:
	if not atk.is_empty():
		guarding = not atk["s"].get("unguard", false) or atk["phase"] == "rec"
		return
	guarding = true
	if _perceive(dt, 240):
		_melee(dt, 34, 64, [["sweep", 1.0], ["thrust", 1.0], ["overhead", 1.0]], [], 0.0)
	else:
		_patrol(dt, 14, 50)

## Cortesão: fantasma que se apaga, reaparece nas costas da protagonista e apunhala
func _think_courtier(dt: float) -> void:
	hittable = fade >= 0.5
	modulate.a = 0.08 + 0.82 * clampf(fade, 0, 1)
	if not _perceive(dt, 260, 160):
		fade = move_toward(fade, 0.4, dt); return
	if not atk.is_empty():
		fade = move_toward(fade, 1.0, dt * 4.0); vel.y = 0; return
	vanish_t -= dt
	if vanish_t > 0:
		fade = move_toward(fade, 0.0, dt * 3.0); vel *= 0.9; return
	if fade <= 0.01 and not placed:
		var p = player
		pos = Vector2(p.cx - p.facing * 34 - size.x / 2.0, p.bottom - size.y)
		if world.room.rect_solid(Rect2(pos, size)):
			pos.x = p.cx + p.facing * 34 - size.x / 2.0
		placed = true
	fade = move_toward(fade, 1.0, dt * 2.5)
	if fade >= 1.0:
		placed = false; face(); _start("stab")

## Archote Vivo: corre para a protagonista e explode
func _think_torch(dt: float) -> void:
	if not atk.is_empty():
		vel.x = 0; return
	if _perceive(dt, 240):
		face()
		if absf(dx()) < 34: _start("burst")
		else: _go(facing, 95, dt)
	if randf() < 0.35:
		world.fx.ember(Vector2(cx + randf_range(-6, 6), pos.y + randf_range(-8, 10)))

# ------------------------------------------------------------------ dano
func on_hit(box: Dictionary) -> bool:
	if dead or not hittable:
		return false
	var src0 = box.get("src")
	if K.get("guard", false) and guarding and stagger <= 0 and src0 != null and is_instance_valid(src0) and signf(src0.cx - cx) == facing:
		if box.get("kind", "") in ["heavy", "riposte"]:
			guarding = false; do_stagger(0.5, false)
		else:
			world.audio.sfx("shield"); world.fx.block(cx + facing * 8, cy - 2, -facing)
			poise -= box.get("poise", 10.0) * 0.5
			if poise <= 0:
				poise = poise_max; do_stagger(0.6, false)
			return true
	var dmg: float = box["dmg"] * damage_mult(box)
	if box.has("wpn"):   # golpe de arma da protagonista: fraquezas e resistências do alvo
		dmg *= preload("res://scripts/weapons.gd").vs(String(box["wpn"]), self)
	if stagger > 0 and parried:
		dmg *= 1.5
	hp -= dmg
	flash = 0.16
	last_hit_t = 0.0
	aggro = true
	var heavy: bool = box.get("kind", "") in ["heavy", "riposte"]
	var mat: String = MATS.get(base, {}).get("mat", "flesh")
	# som do golpe conforme a arma: navalhas cortam fino, o malho esmaga, a alabarda perfura, o espírito ressoa
	var wp: String = String(box.get("wpn", ""))
	var HS := {"navalhas": ["hit_soft", 0.9], "malho": ["hit_blunt", 1.0], "alabarda": ["hit_metal", 0.75], "espirito": ["hit_spirit", 0.9], "montante": ["hit_heavy", 1.0]}
	if HS.has(wp):
		world.audio.sfx(HS[wp][0], HS[wp][1])
		if wp in ["malho", "montante"]:
			world.audio.sfx("crush", 0.45)
	else:
		world.audio.sfx("hit_heavy" if heavy else "hit")
	world.audio.sfx({"armor": "hit_metal", "stone": "hit_stone", "spirit": "hit_spirit", "wax": "hit_soft", "wood": "hit_wood"}.get(mat, "enemy_hurt"), 0.5)
	if is_boss():
		world.audio.sfx("boss_hit", 0.75 if heavy else 0.55)   # peso extra num chefe
	world.hitstop(box.get("hitstop", 0.085 if heavy else 0.05))
	world.shake((0.24 if heavy else 0.1) * (1.15 if is_boss() else 1.0))
	var src = box.get("src")
	var kx: float = signf(cx - src.cx) if src != null and is_instance_valid(src) and src.cx != cx else 1.0
	# ponto de contacto: entre a ponta da arma e o centro do alvo
	var hx: float = clampf(box["tip"].x, pos.x + 2, pos.x + size.x - 2) if box.has("tip") else cx - kx * 4
	var hy: float = clampf(box["tip"].y, pos.y + 3, pos.y + size.y - 3) if box.has("tip") else cy - 2
	world.fx.hit_fx({"x": hx, "y": hy, "mat": mat, "ang": box.get("cut_a", 0.0 if kx > 0 else PI), "dir": kx, "power": 1.5 if heavy else 1.0, "heavy": heavy})
	if hp <= 0:
		die(); return true
	if randf() < 0.55:
		voice("hurt", 0.6)
	poise -= box.get("poise", 10.0)
	var armor: bool = not atk.is_empty() and atk["s"].get("armor", false) and atk["phase"] != "rec"
	if (not is_heavy() or heavy) and not armor:
		vel.x = kx * box.get("knock", 150.0) * (0.4 if is_heavy() else 1.0)
	# chefes: os golpes normais não os interrompem (a postura parte-se com aparos e golpes pesados, no código de cada chefe)
	if is_boss():
		poise = maxf(poise, 1.0)
		return true
	if poise <= 0 and not armor and interrupt_cd <= 0:
		poise = poise_max; do_stagger(0.55, false); interrupt_cd = 2.2
	elif not armor and not is_heavy() and not atk.is_empty() and atk["phase"] == "wind" and interrupt_cd <= 0:
		atk = {}; cool = 0.25; interrupt_cd = 2.2
	elif poise <= 0:
		poise = poise_max * 0.5
	return true

func is_boss() -> bool:
	return false

func damage_mult(box: Dictionary) -> float:
	return 1.6 if K.get("heavy_weak", false) and box.get("kind", "") == "heavy" else 1.0

func is_heavy() -> bool:
	return K.get("heavy", false)

func do_stagger(dur: float, from_parry: bool) -> void:
	stagger = dur; atk = {}; parried = from_parry
	if from_parry:
		world.audio.sfx("stagger")
		world.fx.stun_at(cx, pos.y + 2)

func on_parried() -> void:
	do_stagger(1.3, true)
	vel.x = facing * -120.0

func is_fire_source() -> bool:
	return false

func die() -> void:
	if dead:
		return
	dead = true; hittable = false; atk = {}; contact_dmg = 0.0; _death_t = 0.0
	GameState.ash += ash_drop
	world.fx.ash_orbs(Vector2(cx, cy), mini(6, maxi(1, ceili(ash_drop / 8.0))))
	world.audio.sfx("enemy_die")
	voice("die", 0.85)
	world.shake(0.15)

# ------------------------------------------------------------------ desenho
func current_frame() -> Dictionary:
	if sh.is_empty():
		return {}
	var A: Dictionary = sh["meta"]["anims"]
	if dead:
		return Data.frame(sh, "death", (t - (t - anim)) * 0 + _death_k())
	# estados próprios de alguns tipos (a Espinheira adormecida, o Afogado a sair da água)
	if anim_override != "" and A.has(anim_override):
		return Data.frame(sh, anim_override, anim_idx)
	if stagger > 0 and A.has("stagger"):
		return _timed("stagger")
	if not atk.is_empty():
		var an := "atk_" + String(atk["s"].get("anim", atk["name"]))
		if A.has(an):
			var s: Dictionary = atk["s"]
			var d: float = s[atk["phase"]]
			return Data.phase_frame(sh, an, atk["phase"], atk["t"] / maxf(0.001, d))
	if last_hit_t < 0.22 and A.has("hurt"):
		return Data.frame(sh, "hurt", (last_hit_t / 0.22) * A["hurt"]["frames"].size())
	# os que andam aos saltos (Escória): impulso, queda e aterragem
	if not flying and A.has("jump"):
		if not on_ground:
			_was_air = true
			return _timed("jump" if vel.y < 0 or not A.has("fall") else "fall")
		if _was_air:
			_was_air = false; _land_t = 0.0
		if _land_t < 0.2 and A.has("land"):
			return Data.frame(sh, "land", (_land_t / 0.2) * A["land"]["frames"].size())
	if (flying or absf(vel.x) > 6) and A.has("move"):
		var mv: Dictionary = A["move"]
		if mv.get("stride", 0.0) > 0 and not flying:
			return Data.frame(sh, "move", (_dist / (float(mv["stride"]) * bulk)) * mv["frames"].size())
		if not flying and _walk_spd > 1.0:
			# sem passada medida: o andar avança com a distância percorrida (mais depressa = passos mais rápidos)
			return Data.frame(sh, "move", _dist * float(mv.get("fps", 8)) / _walk_spd)
		return _timed("move")
	return _timed("idle")

var _death_t := 0.0
var _dist := 0.0
var _walk_spd := 0.0
var _was_air := false
var _land_t := 9.0
## material e cor da cinza (VS.NATURE e cfg.ashCol do jogo web)
const MATS := {"husk": {"mat": "ash"}, "husk_big": {"mat": "ash"}, "crawler": {"mat": "ash", "ashCol": "#ff6010"},
	"wisp": {"mat": "wax", "ashCol": "#ffb040"}, "sexton": {"mat": "flesh"}, "coveiro": {"mat": "flesh", "ashCol": "#7a6a58"}}
func _death_k() -> float:
	return _death_t * float(sh["meta"]["anims"].get("death", {"fps": 8})["fps"])

func _timed(an: String) -> Dictionary:
	if an != anim_key:
		anim_key = an; anim_kt = 0.0
	return Data.frame(sh, an, anim_kt * float(sh["meta"]["anims"][an]["fps"]))

func _process(delta: float) -> void:
	anim_kt += delta; _land_t += delta
	if flying:
		_fly_tweens(delta)
	if not _mat_set and not sh.is_empty():
		# todos os bichos e chefes: luzes fortes a pulsar; os que têm fogo no corpo também com chamas a tremer
		_mat_set = true
		var fl: bool = sh["meta"].get("name", "") in FLAME_SHEETS
		material = preload("res://scripts/anim_fx.gd").mat(fl, true, true, 1.0)
		if fl:
			_flames_setup()
	if _flame_on:
		_flame_embers(delta)
	if K.get("center", false):
		position = draw_anchor(size / 2.0)
	else:
		position = draw_anchor(Vector2(size.x / 2.0, size.y))
	if eye_light:
		var f := current_frame()
		var e = Data.point(f, "eye")
		eye_light.position = Vector2(e.x * facing, e.y) if e != null else Vector2(0, -size.y * 0.8)
		eye_light.enabled = not dead
	queue_redraw()
	fx_add.queue_redraw()

func tell_glow() -> Color:
	if atk.is_empty() or atk["phase"] != "wind":
		return Color(0, 0, 0, 0)
	var s: Dictionary = atk["s"]
	var left: float = s["wind"] - atk["t"]
	if s.get("tell", "") == "white" and left <= TELL_LEAD:
		return Color(1, 0.95, 0.85, 0.85)
	if s.get("tell", "") == "red":
		return Color(1, 0.15, 0.1, 0.85)
	return Color(0, 0, 0, 0)

func _draw() -> void:
	if submerged:
		draw_set_transform(Vector2(0, -1), 0, Vector2(1, 0.2))
		draw_circle(Vector2.ZERO, 10.0, Color(0.16, 0.27, 0.27, 0.6))
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		return
	if sh.is_empty():
		draw_rect(Rect2(-size.x / 2, -size.y, size.x, size.y), Color(0.3, 0.3, 0.35))
		return
	var f := current_frame()
	var nf: Dictionary = Data.blend_f; var bk: float = Data.blend_k
	var mod := Color.WHITE
	var L := _life()
	draw_set_transform(L[0], L[1], Vector2(facing * bulk * L[2].x, bulk * L[2].y))
	Data.draw_frame(self, sh, f, mod)
	# fusão com o quadro seguinte na reta final de cada quadro: a animação parece ter mais quadros (mais suave)
	if false and not nf.is_empty() and nf != f and bk > 0.45:
		Data.draw_frame(self, sh, nf, Color(1, 1, 1, bk))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

## chefes com fogo no corpo (Rei, Seraphine, Autómato...): as chamas tremem (shader) e largam faúlhas
const FLAME_SHEETS := ["en_b_aldric", "en_b_seraphine", "en_b_automato", "en_b_coveiro_p2", "en_b_hilde", "en_b_vael"]
var _flame_on := false
var _ember_acc := 0.0
var _mat_set := false

func _flames_setup() -> void:
	_flame_on = true

func _flame_embers(delta: float) -> void:
	if dead or not visible or world == null:
		return
	_ember_acc += delta * (9.0 if size.y > 50 else 5.0)
	if _ember_acc < 1.0:
		return
	_ember_acc -= 1.0
	var pts = current_frame().get("pts", {})
	var fl = pts.get("fl") if pts is Dictionary else null
	if fl == null or fl.is_empty():
		return
	var q: Array = fl.pick_random()
	var at := position + Vector2(q[0] * facing * bulk, q[1] * bulk)
	world.fx.emit({"x": at.x, "y": at.y, "vx": randf_range(-12, 12), "vy": randf_range(-60, -25), "drag": 1.2, "life": randf_range(0.35, 0.7),
		"size": randf_range(0.8, 1.5), "color": ["#ffb040", "#ffd27a", "#ff7a20"].pick_random(), "add": true, "shrink": true, "wobble": 4.0})

var _phase := randf() * TAU

# ------------------------------------------------------------------ voo com Tween (tweening do Godot)
# os voadores não ficam parados no ar: pairam (sobe e desce com easing), cada bater de asas dá um impulso
# (o corpo estica e encolhe e sobe um pouco), e inclinam-se para onde voam
var tw_bob := 0.0              # -1..1, pairar
var tw_lift := 0.0             # impulso de cada bater de asas (px, negativo = para cima)
var tw_sq := Vector2.ONE       # estica/encolhe do bater de asas
var tw_tilt := 0.0             # inclinação para onde voa
var _bob_tw: Tween
var _flap_cd := 0.0
var _tilt_goal := 0.0

# ------------------------------------------------------------------ ataques com Tween
# antecipação (recua e encolhe, a carregar), golpe (estica e avança num estalo), recuperação (volta com elasticidade)
var atk_off := 0.0             # avanço do corpo (px, + = para a frente)
var atk_rot := 0.0             # inclinação (+ = para a frente)
var atk_sq := Vector2.ONE
var _atk_tw: Tween

func atk_tween(ph: String, dur: float) -> void:
	if _atk_tw:
		_atk_tw.kill()
	_atk_tw = create_tween().set_parallel()
	var big: float = clampf(size.y / 30.0, 0.6, 2.0)
	match ph:
		"wind":
			var d := clampf(dur * 0.85, 0.08, 0.6)
			_atk_tw.tween_property(self, "atk_off", -3.0 * big, d).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			_atk_tw.tween_property(self, "atk_rot", -0.09, d).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			_atk_tw.tween_property(self, "atk_sq", Vector2(0.95, 1.05), d).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		"act":
			var d2 := clampf(dur * 0.4, 0.04, 0.1)
			_atk_tw.tween_property(self, "atk_off", 5.0 * big, d2).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			_atk_tw.tween_property(self, "atk_rot", 0.11, d2).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			_atk_tw.tween_property(self, "atk_sq", Vector2(1.08, 0.93), d2).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		_:
			var d3 := clampf(dur * 0.8, 0.12, 0.5)
			_atk_tw.tween_property(self, "atk_off", 0.0, d3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_atk_tw.tween_property(self, "atk_rot", 0.0, d3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_atk_tw.tween_property(self, "atk_sq", Vector2.ONE, d3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## voa agora? (a Mariposa pousada, por exemplo, não)
func air_ok() -> bool:
	return flying and not perched and not dead

func _fly_tweens(dt: float) -> void:
	if not air_ok():
		if _bob_tw:
			_bob_tw.kill(); _bob_tw = null
			var back := create_tween().set_parallel()
			back.tween_property(self, "tw_bob", 0.0, 0.25).set_trans(Tween.TRANS_SINE)
			back.tween_property(self, "tw_tilt", 0.0, 0.25).set_trans(Tween.TRANS_SINE)
			back.tween_property(self, "tw_sq", Vector2.ONE, 0.25).set_trans(Tween.TRANS_SINE)
		return
	var big: bool = size.y > 30
	if _bob_tw == null:
		var per := 1.1 if big else 0.75
		_bob_tw = create_tween().set_loops()
		_bob_tw.tween_property(self, "tw_bob", 1.0, per).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_bob_tw.tween_property(self, "tw_bob", -1.0, per).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# bater de asas: mais rápido a atacar ou a subir
	_flap_cd -= dt
	if _flap_cd <= 0.0:
		var fast := not atk.is_empty() or vel.y < -40.0
		_flap_cd = (0.32 if fast else 0.55) * (1.25 if big else 1.0)
		flap_tween(fast)
	# inclinar para onde voa (só refaz o tween quando a direção muda a sério)
	var goal := clampf(vel.x / 520.0, -0.32, 0.32)
	if not atk.is_empty() and atk.get("phase", "") == "act":
		goal = clampf(vel.x / 380.0, -0.5, 0.5)    # mergulho: deita-se muito mais
	if absf(goal - _tilt_goal) > 0.06:
		_tilt_goal = goal
		create_tween().tween_property(self, "tw_tilt", goal, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

## um bater de asas: desce as asas (corpo encolhe e sobe), depois volta com elasticidade
func flap_tween(strong := false) -> void:
	var big: bool = size.y > 30
	var lift := (-9.0 if strong else -6.0) * (1.4 if big else 1.0)
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "tw_sq", Vector2(1.07, 0.88) if strong else Vector2(1.05, 0.92), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "tw_lift", lift, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.chain().set_parallel()
	tw.tween_property(self, "tw_sq", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "tw_lift", 0.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## vida no desenho: respirar parado, pairar e inclinar no ar, encolher ao levar e ao aterrar
func _life() -> Array:
	var off := Vector2.ZERO; var rot := 0.0; var sc := Vector2.ONE
	if dead:
		return [off, rot, sc]
	var tt := t + _phase
	if air_ok():
		off.y = tw_bob * (5.0 if size.y > 30 else 3.0) + tw_lift
		rot = tw_tilt
		sc = tw_sq
	elif on_ground and absf(vel.x) < 6 and atk.is_empty():
		var b := sin(tt * 2.4) * 0.018
		sc = Vector2(1.0 - b * 0.5, 1.0 + b)
	if atk.is_empty() and (_atk_tw == null or not _atk_tw.is_running()) and absf(atk_off) > 0.01:
		atk_tween("rec", 0.3)
	off.x += atk_off * facing
	rot += atk_rot * facing
	sc *= atk_sq
	if last_hit_t < 0.14:
		var k := 1.0 - last_hit_t / 0.14
		sc *= Vector2(1.0 + 0.08 * k, 1.0 - 0.07 * k)
		off.x -= facing * 2.0 * k
	if _land_t < 0.16:
		var q := 1.0 - _land_t / 0.16
		sc *= Vector2(1.0 + 0.14 * q, 1.0 - 0.14 * q)
	return [off, rot, sc]

## atordoado: o corpo dá o tranco do golpe, os joelhos cedem e balança tonto (chefes: boss.gd e o Coveiro chamam isto; vale para todos,
## mesmo os que só têm 1-2 quadros de "stagger" na folha)
var _stag_t0 := -99.0
var _stag_prev := 0.0

func _stun_life(L: Array, dz: bool) -> Array:
	if dead:
		return L
	if stagger > _stag_prev + 0.05:
		_stag_t0 = t
	_stag_prev = stagger
	if stagger <= 0:
		return L
	var el := t - _stag_t0
	var off: Vector2 = L[0]; var rot: float = L[1]; var sc: Vector2 = L[2]
	var heavy := 1.0 if dz else 0.55
	# 1) tranco: recua e afunda
	var k := clampf(1.0 - el / 0.28, 0.0, 1.0)
	off.x -= facing * 6.0 * k * heavy
	sc *= Vector2(1.0 + 0.1 * k, 1.0 - 0.13 * k)
	rot -= facing * 0.12 * k * heavy
	# 2) tonto: balança à volta dos pés, joelhos dobrados, respiração pesada
	var w := clampf(el / 0.35, 0.0, 1.0)
	var sw := sin(el * 3.1) * w
	if flying:
		rot += sw * 0.14 * heavy
		off.y += 3.0 * w + absf(sin(el * 6.2)) * 2.0
	else:
		rot += sw * 0.075 * heavy
		off.x += sw * 2.5 * heavy
		var kn := (0.06 + 0.025 * sin(el * 6.2)) * w * heavy
		sc *= Vector2(1.0 + kn * 0.5, 1.0 - kn)
	return [off, rot, sc]

func _stun_stars(dz: bool) -> void:
	if stagger > 0 and not dead:
		# estrelas a girar à volta da cabeça (mais e maiores quando está mesmo atordoado)
		var n := 4 if dz else 3
		var hy := -size.y - 8.0 if not K.get("center", false) else -size.y * 0.5 - 8.0
		for i in n:
			var a := t * 3.6 + i * TAU / n
			var p := Vector2(cos(a) * (14.0 + size.x * 0.15), hy + sin(a) * 4.0)
			var front := sin(a) > 0
			var r := (2.6 if dz else 2.0) * (1.0 if front else 0.75)
			var c := Color(1, 0.92, 0.55, 0.95 if front else 0.55)
			var sp := t * 5.0 + i
			for j in 4:
				var d := Vector2.from_angle(sp + j * PI / 2.0)
				draw_line(p - d * r * 1.6, p + d * r * 1.6, c, 1.0)
			draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), Color(1, 1, 0.9, c.a))

## ponto do fotograma em coordenadas deste nó (a âncora é a origem)
func _pt(f: Dictionary, which: String) -> Variant:
	var p = Data.point(f, which)
	if p == null:
		return null
	return Vector2(p.x * facing, p.y)

func _anchor_y() -> float:
	return cy if K.get("center", false) else bottom

func _glow(at: Vector2, r: float, c: Color) -> void:
	fx_add.draw_texture_rect(_radial, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, c)

func _draw_add() -> void:
	if sh.is_empty():
		return
	var f := current_frame()
	# clarão de dano: o mesmo fotograma por cima, aditivo a 0,75 (Assets.drawFlash)
	if flash > 0 and not dead:
		var L := _life()
		fx_add.draw_set_transform(L[0], L[1], Vector2(facing * bulk * L[2].x, bulk * L[2].y))
		Data.draw_frame(fx_add, sh, f, Color(1, 1, 1, 0.75))
		fx_add.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	_draw_smear(f)
	if dead or atk.is_empty() or atk["phase"] != "wind" or not Settings.get_v("telegraphs"):
		return
	var st: Dictionary = atk["s"]
	var kind_t: String = st.get("tell", "")
	if kind_t == "":
		return
	var k: float = atk["t"] / maxf(0.001, st["wind"])
	var left: float = st["wind"] - atk["t"]
	var tip = _pt(f, "tip")
	var pt: Vector2 = tip if tip != null else Vector2(facing * size.x * 0.6, (pos.y + 6) - _anchor_y())
	if kind_t == "white":
		# brilho branco na ponta: aparece 0,42 s antes do golpe (ER.tell)
		if left < 0.42:
			var q := 1.0 - left / 0.42
			var a := (q / 0.5 if q < 0.5 else 1.0 - (q - 0.5) * 1.2) * 0.95
			var r := 4.0 + q * 9.0
			_glow(pt, r * 1.6 * 0.55, Color(1, 1, 0.98, a))
			_glow(pt, r * 1.6, Color(1, 0.92, 0.78, a * 0.45))
			# reflexo de metal: raios finos e afunilados
			var rot := -0.12 + q * 0.2
			_ray(pt, rot, r * 1.7, 0.8, Color(1, 1, 1, a))
			_ray(pt, rot + PI / 2, r * 0.35, 0.5, Color(1, 0.98, 0.92, a * 0.6))
	elif kind_t == "red":
		# brasa vermelha a pulsar: não se apara, esquiva-se
		var pulse := 0.55 + 0.45 * sin(t * 26.0)
		_glow(Vector2(0, cy - _anchor_y()), size.x + 16.0, Color(1, 0.16, 0.08, 0.22 * k))
		var eye = _pt(f, "eye")
		var ep: Vector2 = eye if eye != null else pt
		var rr := 8.0 + 6.0 * k
		_glow(ep, rr * 0.4, Color(1, 0.86, 0.78, 0.9 * pulse))
		_glow(ep, rr, Color(1, 0.2, 0.12, 0.7 * pulse))

func _ray(at: Vector2, rot: float, ln: float, w: float, c: Color) -> void:
	var pts := PackedVector2Array()
	var d := Vector2(cos(rot), sin(rot)); var n := Vector2(-d.y, d.x)
	for i in 9:
		var u := i / 8.0
		var x := lerpf(-ln, ln, u)
		pts.append(at + d * x - n * w * 2.0 * u * (1.0 - u) * 2.0)
	for i in range(8, -1, -1):
		var u := i / 8.0
		var x := lerpf(-ln, ln, u)
		pts.append(at + d * x + n * w * 2.0 * u * (1.0 - u) * 2.0)
	if not Geometry2D.triangulate_polygon(pts).is_empty():
		fx_add.draw_colored_polygon(pts, c)

## corte de lâmina quando o fotograma não traz punho/ponta: crescente que varre a área do golpe
func _draw_slash() -> void:
	var st: Dictionary = atk["s"]
	if not st.has("hb") or st.get("no_slash", false):
		return
	var VA = preload("res://scripts/vfx_atk.gd")
	var b: Array = st["hb"]
	var rr: Rect2 = Rect2(cx + b[0] * bulk, bottom - b[3] * bulk, b[2] * bulk, b[3] * bulk) if st.get("centered", false) else front(b[0] * bulk, b[1] * bulk, b[2] * bulk, b[3] * bulk)
	rr.position -= position
	# o corte é sempre rápido (≤ 0,2 s), mesmo nos golpes de fase "act" longa: nada de marcas paradas no ar
	var k: float = atk["t"] / clampf(st["act"], 0.05, 0.2)
	if k >= 1.0:
		return
	var col := Color(1, 0.82, 0.5)
	if st.get("tell", "") == "red":
		col = Color(1, 0.3, 0.16)
	elif st.get("fire", false):
		col = Color(1, 0.55, 0.15)
	var R: float = maxf(rr.size.x, rr.size.y) * 0.52 + 6.0
	var ctr := Vector2(rr.get_center().x - facing * rr.size.x * 0.3, rr.get_center().y - rr.size.y * 0.12)
	# escala em meios inteiros para os píxeis do corte ficarem do tamanho dos da arte
	var sc := maxf(0.5, roundf(R / 40.0 * 2.0) / 2.0)
	var fi := int(k * 6.0)
	VA.draw(fx_add, "slash", fi, ctr.round(), sc, col, facing)
	VA.draw(fx_add, "slashc", fi, ctr.round(), sc, Color.WHITE, facing)

## rasto da arma durante o golpe: crescente curvo à volta do punho (ER.smear)
func _draw_smear(f: Dictionary) -> void:
	if atk.is_empty() or atk["phase"] != "act" or dead or atk["t"] > 0.18 or K.get("art_smear", false):
		_sm = {}; return
	var g = _pt(f, "grip"); var tp = _pt(f, "tip")
	if g == null or tp == null:
		_sm = {}; _draw_slash(); return
	var ang := atan2(tp.y - g.y, tp.x - g.x)
	var r: float = (tp - g).length()
	if _sm.is_empty() or _sm["id"] != atk["id"]:
		_sm = {"f": f, "a0": ang, "a1": ang, "id": atk["id"]}
	if _sm["f"] != f:
		_sm["a0"] = _sm["a1"]; _sm["a1"] = ang; _sm["f"] = f
	var dd: float = wrapf(_sm["a1"] - _sm["a0"], -PI, PI)
	if absf(dd) < 0.25 or r < 12:
		_draw_slash(); return
	var n := 14; var r0 := r * 0.7
	var pts := PackedVector2Array(); var cols := PackedColorArray()
	for i in n + 1:
		var kk := float(i) / n; var aa: float = _sm["a0"] + dd * kk; var rr := r * (0.94 + 0.06 * kk)
		pts.append(g + Vector2(cos(aa), sin(aa)) * rr); cols.append(Color(1, 0.96, 0.9, 0.6 * kk + 0.12))
	for i in range(n, -1, -1):
		var kk := float(i) / n; var aa: float = _sm["a0"] + dd * kk; var ri := r - (r - r0) * kk * kk
		pts.append(g + Vector2(cos(aa), sin(aa)) * ri); cols.append(Color(1, 0.92, 0.78, 0.0))
	if not Geometry2D.triangulate_polygon(pts).is_empty():
		fx_add.draw_polygon(pts, cols)
