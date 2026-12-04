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
	dmg = o.get("dmg", 10.0); life = o.get("life", 3.0); kind = o.get("kind", "orb")
	fire = o.get("fire", false); grav = o.get("grav", 0.0)
	color = o.get("color", Color("#ffb060")); trail = o.get("trail", false)
	parryable = o.get("parryable", true); solid = o.get("solid", true); on_wall = o.get("on_wall", "")
	team = "enemy"
	reflectable = o.get("reflectable", false); breakable = o.get("breakable", false); homing = o.get("homing", 0.0)
	on_hit_cb = o.get("on_hit_cb"); unblockable = o.get("unblockable", false)
	aid = Actor.new_attack_id()
	sh = Data.sheet("fx_proj")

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
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1)); g.add_point(0.35, Color(1, 1, 1, 0.45)); g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
		var gt := GradientTexture2D.new()
		gt.gradient = g; gt.fill = GradientTexture2D.FILL_RADIAL; gt.width = 64; gt.height = 64
		gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1, 0.5)
		_rad = gt
	glow_node = Node2D.new()
	var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow_node.material = m
	glow_node.show_behind_parent = true
	glow_node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(glow_node)
	glow_node.draw.connect(_draw_glow)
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
	var flick := 0.85 + 0.15 * sin(t * 30.0 + spin)
	var c := color
	if c.s < 0.25:   # luz quase branca: dá-lhe calor para não virar uma bola branca
		c = c.lerp(Color(1, 0.72, 0.32), 0.55)
	# rasto: manchas que encolhem e esmorecem atrás do tiro
	if vel.length() > 40.0:
		for i in range(hist.size() - 1, 0, -1):
			var q := 1.0 - float(i) / hist.size()
			var p: Vector2 = hist[i] - position
			var rr := r * (0.35 + 0.65 * q) * (0.7 if solid_k else 1.0)
			glow_node.draw_texture_rect(_rad, Rect2(p - Vector2(rr, rr), Vector2(rr, rr) * 2.0), false, Color(c, (0.1 if solid_k else 0.2) * q))
	if solid_k:
		return
	# halo largo + núcleo quente quase branco
	var h := r * 1.5 * flick
	glow_node.draw_texture_rect(_rad, Rect2(Vector2(-h, -h), Vector2(h, h) * 2.0), false, Color(c, 0.28))
	var core := r * 0.75
	glow_node.draw_texture_rect(_rad, Rect2(Vector2(-core, -core), Vector2(core, core) * 2.0), false, Color(c.lerp(Color.WHITE, 0.35), 0.6))

func _draw() -> void:
	if kind in ENERGY:
		var rr: float = maxf(size.x, size.y) * 0.5
		var tw := 0.6 + 0.4 * sin(t * 22.0 + spin)
		draw_circle(Vector2.ZERO, rr * 0.55, Color(1, 1, 0.96, 0.95))
		var cc := color.lerp(Color(1, 0.8, 0.4), 0.5 if color.s < 0.25 else 0.0)
		draw_arc(Vector2.ZERO, rr * 0.8, 0, TAU, 16, Color(cc, 0.9), 1.2)
		var L := rr * (1.4 + tw)
		var rot := t * 3.0
		for i in 2:
			var d := Vector2(cos(rot + i * PI / 2), sin(rot + i * PI / 2)) * L
			draw_line(-d, d, Color(1, 1, 0.9, 0.55 * tw), 1.0)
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
	Data.draw_frame(self, sh, f)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
