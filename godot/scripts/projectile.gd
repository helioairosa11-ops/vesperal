extends Actor
## Projétil (inimigo): torrões, cera a arder... desenhado com a folha fx_proj do jogo web.

var dmg := 10.0
var life := 3.0
var kind := "orb"
var fire := false
var grav := 0.0
var aid := 0
var spin := 0.0
var sh: Dictionary
var light: PointLight2D
var color := Color("#ffb060")
var trail := false
var parryable := true
var reflectable := false   # devolve-se com o parry (fere quem o lançou)
var breakable := false     # corta-se com a arma
var reflected := false
var homing := 0.0
var on_hit_cb = null   # chamado quando acerta na protagonista
var unblockable := false
var solid := true
var on_wall := ""   # "fire": deixa uma poça de fogo onde bate (o metal fundido do Fundidor)
# igual a PROJ em js/render/enemy_render.js: [animação, modo, tamanho nominal]
const PROJ := {
	"bolt": ["bolt", "dir", 12], "orb": ["orb", "", 9], "spark": ["spark", "dir", 12], "molten": ["molten", "spin", 10], "ingot": ["ingot", "spin", 10],
	"clod": ["clod", "spin", 10], "note": ["note", "", 9], "light": ["light", "", 10], "holy": ["light", "", 10], "seed": ["seed", "spin", 8],
	"thorn": ["thorn", "dir", 10], "moth": ["moth", "flip", 8], "feather": ["feather", "dir", 12], "wave": ["wave", "flip", 22], "fire": ["fire", "", 16],
	"incense": ["incense", "", 12], "spiritwave": ["spiritwave", "flip", 18], "orbFire": ["orb", "", 9],
	"glass": ["glassR", "spin", 7], "shockwave": ["shockwave", "flip", 14], "scale": ["scale", "spin", 8], "tongs": ["tongs", "flip", 12],
	"anvil": ["anvil", "", 30], "dust": ["dust", "", 14],
}

func setup(o: Dictionary) -> void:
	size = o.get("size", Vector2(8, 8))
	pos = o["pos"] - size / 2.0
	vel = o.get("vel", Vector2.ZERO)
	dmg = o.get("dmg", 10.0); life = o.get("life", 3.0); kind = o.get("kind", "orb"); life0 = life
	fire = o.get("fire", false); grav = o.get("grav", 0.0)
	color = o.get("color", Color("#ffb060")); trail = o.get("trail", false)
	parryable = o.get("parryable", true); solid = o.get("solid", true); on_wall = o.get("on_wall", "")
	team = "enemy"
	reflectable = o.get("reflectable", false); breakable = o.get("breakable", false); homing = o.get("homing", 0.0)
	on_hit_cb = o.get("on_hit_cb"); unblockable = o.get("unblockable", false)
	if o.get("player_spell", false):   # Centelha da protagonista: anda do lado dela, como um tiro devolvido
		reflected = true; team = "player"; set_meta("spell", true)
	aid = Actor.new_attack_id()
	sh = Data.sheet("fx_proj")

var life0 := 3.0
const FD = preload("res://scripts/flame_draw.gd")
const SOLIDS := ["clod", "anvil", "ingot", "tongs", "dust"]
## tiros de energia: em vez do disco chapado do sprite, desenha-se um orbe vivo (núcleo + halo + cintilação)
const ENERGY := ["light", "holy", "orb", "orbFire", "spark"]
static var _rad: Texture2D
var glow_node: Node2D
var hist: Array = []

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# camada aditiva por trás do sprite: halo, núcleo quente e rasto (dá corpo e vida aos tiros)
	if _rad == null:
		_rad = preload("res://scripts/vfx_atk.gd").glow()
	glow_node = Node2D.new()
	var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow_node.material = m
	glow_node.show_behind_parent = true
	glow_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(glow_node)
	glow_node.draw.connect(_draw_glow)
	if kind == "spiritwave":
		# a onda da Lâmina do Espírito é uma cena Godot (vfx/spirit_wave.tscn): vitral, rasto e luz próprios
		var sw = preload("res://vfx/spirit_wave.tscn").instantiate()
		sw.scale.x = -1.0 if vel.x < 0 else 1.0
		add_child(sw)
		return
	if kind != "clod":
		# VS.Gfx.light(cx, cy, 40 + w*2, color, 0.6)
		light = PointLight2D.new()
		light.texture = world.light_tex
		light.color = color
		light.energy = 0.6
		light.texture_scale = (40.0 + size.x * 2.0) / 128.0
		add_child(light)

func tick(dt: float) -> void:
	super.tick(dt)
	life -= dt
	if life <= 0:
		queue_free(); return
	vel.y += grav * dt
	if homing > 0 and not reflected and is_instance_valid(world.player):
		var want: Vector2 = (Vector2(world.player.cx, world.player.cy) - Vector2(cx, cy)).normalized() * vel.length()
		vel = vel.lerp(want, clampf(homing * dt, 0.0, 1.0))
	pos += vel * dt
	spin += dt * 8.0
	attack_boxes.clear()
	if reflected:
		return
	attack_boxes.append({"rect": Rect2(pos, size), "dmg": dmg, "id": aid, "parryable": parryable, "knock": 150.0, "src": self, "projectile": true, "fire": fire, "unblockable": unblockable})
	if solid and world.room.solid_at(Vector2(cx, cy)):
		if on_wall == "fire":
			world.spawn_projectile({"pos": Vector2(cx, cy - 6), "size": Vector2(20, 8), "dmg": 8.0, "kind": "fire", "color": Color("#ff6010"), "life": 1.5, "solid": false, "parryable": false, "fire": true})
		world.fx.burst(Vector2(cx, cy), 8, Color(0.45, 0.36, 0.28) if kind == "clod" else color, 90.0, kind != "clod")
		queue_free()
	if trail and randf() < 0.6:
		world.fx.emit({"x": cx, "y": cy, "vx": randf_range(-10, 10), "vy": randf_range(-10, 10), "life": 0.35, "size": size.x * 0.35, "color": color, "add": true, "shrink": true})
	elif fire and randf() < 0.6:
		world.fx.ember(Vector2(cx, cy))

## parry num projétil devolvível: volta para quem o lançou (ou para trás), mais rápido
func reflect() -> void:
	reflected = true; team = "player"; homing = 0.0; life = maxf(life, 2.0)
	var tgt = world.boss if world.boss != null and is_instance_valid(world.boss) and not world.boss.dead else null
	var sp := maxf(220.0, vel.length() * 1.4)
	vel = (Vector2(tgt.cx, tgt.cy - 8) - Vector2(cx, cy)).normalized() * sp if tgt != null else -vel * 1.4
	color = Color(1, 0.95, 0.7); aid = Actor.new_attack_id()

func queue_free_safe() -> void:
	world.fx.burst(Vector2(cx, cy), 8, color, 90.0, true)
	queue_free()

func _process(_d: float) -> void:
	position = draw_anchor(size / 2.0)
	hist.push_front(position)
	if hist.size() > 9:
		hist.pop_back()
	queue_redraw()
	if glow_node:
		glow_node.queue_redraw()

func _draw_glow() -> void:
	var r: float = maxf(size.x, size.y)
	var solid_k := kind in SOLIDS
	var c := color
	if c.s < 0.25:   # luz quase branca: dá-lhe calor para não virar uma bola branca
		c = c.lerp(Color(1, 0.72, 0.32), 0.55)
	# rasto em píxeis: quadrados que encolhem e esmorecem em degraus atrás do tiro
	if vel.length() > 40.0 and kind in ENERGY:
		for i in range(hist.size() - 1, 0, -1):
			var q := 1.0 - float(i) / hist.size()
			var p: Vector2 = (hist[i] - position).round()
			var sz := maxf(1.0, roundf(r * 0.45 * q))
			var al := 0.6 if q > 0.66 else (0.35 if q > 0.33 else 0.18)
			glow_node.draw_rect(Rect2(p - Vector2(sz, sz) / 2.0, Vector2(sz, sz)), Color(c, al * (0.4 if solid_k else 1.0)))
	if solid_k or kind == "spiritwave":
		return
	if kind == "pollen":
		for q in _pollen():
			glow_node.draw_texture_rect(_rad, Rect2(q[0] - Vector2(5, 5), Vector2(10, 10)), false, Color(color, 0.35 * q[1] * q[2]))
		return
	# halo em degraus, a 1 píxel por unidade (ou 2 nos tiros grandes)
	var h := 16.0 if r < 13 else 32.0
	var fl := 0.32 if int(t * 12.0) % 2 == 0 else 0.26
	glow_node.draw_texture_rect(_rad, Rect2(Vector2(-h, -h), Vector2(h, h) * 2.0), false, Color(c, fl))

func _pollen() -> Array:
	var out: Array = []
	var R: float = size.x * 0.55
	var fade := clampf(life / 0.5, 0.0, 1.0) * clampf((life0 - life) / 0.2, 0.0, 1.0)
	for i in 18:
		var a := float(i) * 2.399 + float(aid % 31)
		var rr: float = R * sqrt(fposmod(float(i) * 0.618, 1.0))
		var p := Vector2(cos(a + t * 0.6), sin(a + t * 0.6)) * rr + Vector2(sin(t * 2.0 + i) * 2.0, 0)
		out.append([p, 0.5 + 0.5 * sin(t * 9.0 + i * 1.7), fade])
	return out

func _draw() -> void:
	if kind == "spiritwave":
		return
	if kind == "pollen":
		# pó das asas da Mariposa: escamas douradas a cair a cintilar (sem nuvem de fumo)
		for q in _pollen():
			var p: Vector2 = q[0]; var tw: float = q[1]; var fade: float = q[2]
			draw_rect(Rect2(p.round() - Vector2(1, 1), Vector2(2, 2) if tw > 0.6 else Vector2(1, 1)), Color(1, 0.97, 0.85, (0.6 + 0.4 * tw) * fade))
		return
	if kind in ENERGY:
		# orbe em pixel art: halo tingido com a cor do tiro + núcleo quente que cintila
		var VA = preload("res://scripts/vfx_atk.gd")
		var cc := color.lerp(Color(1, 0.78, 0.4), 0.55) if color.s < 0.25 else color
		var sc := 1.0 if maxf(size.x, size.y) < 13 else 2.0
		var fi := int(t * 10.0 + spin) % 4
		VA.draw(self, "orb", fi, Vector2.ZERO, sc, cc)
		VA.draw(self, "orbc", fi, Vector2.ZERO, sc, Color.WHITE)
		return
	if kind == "fire" and vel.length() < 30.0:
		# fogo no chão: línguas de chama vivas, que nascem e se apagam (nada de imagem colada)
		var grow := clampf((life0 - life) / 0.25, 0.0, 1.0) * clampf(life / 0.45, 0.0, 1.0)
		FD.floor_fire(self, -size.x / 2.0, size.y / 2.0, size.x, clampf(size.x * 0.45, 10.0, 22.0), t, float(aid % 97), grow)
		return
	if kind == "shockwave" and fire:
		# onda de fogo a correr pelo chão: a frente é a chama mais alta, atrás vai baixando
		var dirx := signf(vel.x) if vel.x != 0.0 else 1.0
		var grow2 := clampf((life0 - life) / 0.12, 0.0, 1.0) * clampf(life / 0.3, 0.0, 1.0)
		var y0 := size.y / 2.0
		draw_rect(Rect2(-size.x / 2.0 - dirx * 10.0 if dirx > 0 else -size.x / 2.0, y0 - 1, size.x + 10.0, 1.0), Color(1.0, 0.45, 0.1, 0.8 * grow2))
		for i in 5:
			var k := float(i) / 4.0
			var hx := dirx * (size.x * 0.5 - k * (size.x + 12.0))
			FD.tongue(self, hx, y0 - 1, 7.0 - k * 2.5, (26.0 - k * 17.0) * grow2 * (0.85 + 0.15 * sin(t * 13.0 + i)), t, float(aid % 53) + i * 1.7)
		return
	var def: Array = PROJ.get(kind, [])
	if sh.is_empty() or def.is_empty() or not Data.has_anim(sh, def[0]):
		return   # sem sprite: o halo aditivo já desenha o tiro
	var an: String = def[0]
	if kind == "glass":   # vitral: a cor do caco escolhe o vidro
		an = "glassB" if color.b > color.r and color.b > color.g else ("glassY" if color.g > 0.6 else "glassR")
	var f := Data.frame(sh, an, t * 12.0)
	var sc := clampf(maxf(size.x, size.y) / float(def[2]), 0.6, 2.4)
	var rot := 0.0
	var sx := sc
	match def[1]:
		"dir": rot = atan2(vel.y, vel.x)
		"flip": sx = -sc if vel.x < 0 else sc
		"spin": rot = t * 6.0
	draw_set_transform(Vector2.ZERO, rot, Vector2(sx, sc))
	# penas de luz (Seraphine): claras e quentes, não cinzentas
	Data.draw_frame(self, sh, f, Color(1.9, 1.7, 1.25) if kind == "feather" else Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
