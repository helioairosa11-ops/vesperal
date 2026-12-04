extends Control
## Os três finais (porte de js/game/endings.js): cena pintada com as personagens, frases a aparecer e a apagar,
## depois o ecrã de vitória e os créditos; no fim volta ao menu principal.
## end1 — A Nova Chama (Ione recebe as brasas, os mortos descansam, o Desperto desfaz-se em cinza)
## end2 — O Cálice de Cinza (o Desperto sobe ao trono, a coroa arde, a Ione afasta-se)
## end3 — Aurora (o Lume volta ao céu como um sol; o Desperto torna-se luz)

signal finished

const LINES := {"end1": ["end1_l1", "end1_l2", "end1_l3", "end1_l4", "end1_l5", "end1_l6"],
	"end2": ["end2_l1", "end2_l2", "end2_l3", "end2_l4", "end2_l5", "end2_l6"],
	"end3": ["end3_l1", "end3_l2", "end3_l3", "end3_l4", "end3_l5", "end3_l6", "end3_l7"]}
const LINE_T := 6.2
var id := "end1"
var t := 0.0
var li := -1
var text := ""
var text_a := 0.0
var stage := "scene"   # scene → victory
var bg: Texture2D
var hero := {}
var ione := {}
var parts: Array = []
var font: Font
var glow_tex: GradientTexture2D

func setup(eid: String) -> void:
	id = eid
	# a chama do menu muda de cor para sempre conforme o fim que viste
	preload("res://scripts/menu.gd").set_flame({"end1": "red", "end2": "blue", "end3": "dawn"}.get(eid, "amber"))

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg = Data.tex("res://art/bg/%s.jpg" % ("city" if id == "end3" else "throne"))
	hero = Data.sheet("hero2"); ione = Data.sheet("npc_ione")
	font = load("res://art/fonts/" + _font_file()) if _font_file() != "" else ThemeDB.fallback_font
	Audio.play_music(id, 2.0); Audio.set_ambience("")
	var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 1)); g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.35, Color(1, 1, 1, 0.45))
	glow_tex = GradientTexture2D.new(); glow_tex.gradient = g; glow_tex.fill = GradientTexture2D.FILL_RADIAL
	glow_tex.fill_from = Vector2(0.5, 0.5); glow_tex.fill_to = Vector2(1.0, 0.5); glow_tex.width = 128; glow_tex.height = 128

func _font_file() -> String:
	for f in DirAccess.get_files_at("res://art/fonts"):
		if f.ends_with(".ttf") or f.ends_with(".otf"):
			return f
	return ""

func _input(e: InputEvent) -> void:
	if not (e.is_action_pressed("ui_accept") or e.is_action_pressed("attack") or e.is_action_pressed("interact") or (e is InputEventMouseButton and e.pressed)):
		return
	get_viewport().set_input_as_handled()
	if stage == "scene" and t > 2.0:
		t = maxf(t, (li + 1) * LINE_T + 1.5)
	elif stage == "victory" and t > 1.0:
		stage = "done"; finished.emit()

func _process(dt: float) -> void:
	size = get_viewport_rect().size; position = Vector2.ZERO
	t += dt
	if stage == "scene":
		var L: Array = LINES[id]
		var n := int(floor((t - 1.5) / LINE_T))
		if n != li and n >= 0:
			li = n
			if li < L.size():
				text = Data.t(L[li])
			else:
				_victory()
		var local := fmod(t - 1.5, LINE_T)
		text_a = clampf(local / 0.6, 0, 1) * clampf((LINE_T - 1.0 - local) / 0.6, 0, 1) if li >= 0 else 0.0
	# partículas (brasas, cinza, luz)
	if randf() < 0.5:
		var col: Color = [Color("#ffb040"), Color("#ffd080")].pick_random() if id != "end3" else [Color("#fff0c0"), Color("#ffd890")].pick_random()
		parts.append({"p": Vector2(randf() * size.x, size.y + 4), "v": Vector2(randf_range(-8, 8), randf_range(-40, -18)) * 2.0, "l": 7.0, "c": col, "s": randf_range(1.5, 3.0)})
	for q in parts:
		q["p"] += q["v"] * dt; q["l"] -= dt
	parts = parts.filter(func(q): return q["l"] > 0)
	queue_redraw()

func _victory() -> void:
	stage = "victory"; t = 0.0
	GameState.flags["ending_" + id] = true; GameState.flags["ending"] = true
	var prof: Dictionary = GameState.flags.get("_endings_seen", {})
	prof[id] = true; GameState.flags["_endings_seen"] = prof
	GameState.save()
	Audio.play_music("credits", 2.0)

func _sprite(sh: Dictionary, anim: String, k: float, p: Vector2, s: float, dir: float, mod := Color.WHITE) -> void:
	if sh.is_empty():
		return
	var f := Data.frame(sh, anim, k)
	draw_set_transform(p, 0, Vector2(dir * s, s))
	Data.draw_frame(self, sh, f, mod)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

func _glow(p: Vector2, r: float, c: Color, a: float) -> void:
	draw_texture_rect(glow_tex, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(c, minf(1.0, a)))

func _draw() -> void:
	var W := size.x; var H := size.y
	var S := H / 360.0     # escala do ecrã lógico (360 de altura)
	if stage != "scene":
		draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.015, 0.03))
		var y := H * 0.3
		_center(Data.t("victory_title"), y, 30 * S, Color("#e8c890")); y += 40 * S
		_center(Data.t(id + "_name"), y, 20 * S, Color("#ffe0b0")); y += 46 * S
		var mins := int(GameState.play_time / 60.0)
		_center(Data.t("victory_time").replace("{t}", "%d:%02d" % [mins / 60, mins % 60]), y, 13 * S, Color(0.85, 0.82, 0.8)); y += 22 * S
		_center(Data.t("victory_deaths").replace("{n}", str(GameState.deaths)), y, 13 * S, Color(0.85, 0.82, 0.8)); y += 40 * S
		var seen: int = GameState.flags.get("_endings_seen", {}).size()
		_center(Data.t("victory_more" if seen < 3 else "victory_all"), y, 12 * S, Color(0.75, 0.7, 0.7)); y += 40 * S
		_center(Data.t("death_continue"), y, 13 * S, Color(1, 0.85, 0.6, 0.6 + 0.4 * sin(t * 3)))
		return
	var gy := H - 46 * S
	# fundo pintado com a cor de cada final
	if bg:
		var bs := maxf(W / bg.get_width(), H / bg.get_height()) * 1.08
		var off := Vector2(-(bg.get_width() * bs - W) * clampf(t / 60.0, 0, 1), -(bg.get_height() * bs - H) * 0.5)
		draw_texture_rect(bg, Rect2(off, Vector2(bg.get_width(), bg.get_height()) * bs), false)
	match id:
		"end1":
			var gk := clampf((t - 10) / 14.0, 0, 1)
			draw_rect(Rect2(0, 0, W, H), Color(0.05, 0.02, 0.03, 0.55 - 0.25 * gk))
			draw_rect(Rect2(0, 0, W, H), Color(1, 0.6, 0.27, 0.05 + 0.18 * gk))
			draw_rect(Rect2(0, gy, W, H - gy), Color("#0d0708"))
			var ix := W / 2 + 30 * S
			_glow(Vector2(ix, gy - 34 * S), (50 + gk * 140) * S, Color("#ff9a40"), 0.25 + gk * 0.5)
			# os mortos que finalmente descansam
			for i in 6:
				var rise := maxf(0.0, t - 5 - i * 1.6) * 7.0
				var a := maxf(0.0, 0.42 - rise / 230.0)
				if a > 0 and rise > 0:
					var x := ix + (1 if i % 2 else -1) * (70 + i * 34) * S
					_sprite(hero, "idle", t * 4 + i, Vector2(x, gy - rise * S), 1.7 * S, -1 if i % 2 else 1, Color(0.55, 0.66, 0.9, a))
			_sprite(ione, "idle", t * 5, Vector2(ix, gy), 2.3 * S, -1, Color(1, 1, 1).lerp(Color("#ffe8c0"), gk * 0.5))
			for i in 6:
				var r := maxf(0.0, 64 - maxf(0.0, t - 8) * 3) * S
				if r > 0:
					var an := t * 0.8 + i * TAU / 6
					_glow(Vector2(ix + cos(an) * r, gy - 44 * S + sin(an) * r * 0.5), 10 * S, Color("#ffb040"), 0.9)
			var fade := maxf(0.0, 1.0 - maxf(0.0, t - 22) / 10.0)
			_sprite(hero, "rest" if Data.has_anim(hero, "rest") else "idle", 3, Vector2(W / 2 - 74 * S, gy), 2.2 * S, 1, Color(1, 1, 1, fade))
		"end2":
			var burn := clampf((t - 8) / 10.0, 0, 1)
			draw_rect(Rect2(0, 0, W, H), Color(0.12, 0.015, 0.04, 0.5 + 0.2 * burn))
			draw_rect(Rect2(0, gy, W, H - gy), Color("#0c0506"))
			var tx := W / 2
			# o trono
			draw_rect(Rect2(tx - 46 * S, gy - 12 * S, 92 * S, 12 * S), Color("#0c0608"))
			draw_rect(Rect2(tx - 34 * S, gy - 130 * S, 68 * S, 118 * S), Color("#0c0608"))
			for i in 7:
				var x := tx - 34 * S + i * 68.0 / 6.0 * S
				draw_colored_polygon(PackedVector2Array([Vector2(x - 4 * S, gy - 130 * S), Vector2(x, gy - (145 + (i % 3) * 6) * S), Vector2(x + 4 * S, gy - 130 * S)]), Color("#0c0608"))
			draw_line(Vector2(tx - 30 * S, gy - 16 * S), Vector2(tx - 30 * S, gy - 112 * S), Color("#a8803e"), 1.2)
			draw_line(Vector2(tx + 30 * S, gy - 16 * S), Vector2(tx + 30 * S, gy - 112 * S), Color("#a8803e"), 1.2)
			_glow(Vector2(tx, gy - 70 * S), (40 + burn * 80) * S, Color("#ff4010"), 0.25 + burn * 0.45)
			_sprite(hero, "idle", t * 3, Vector2(tx, gy - 12 * S), 2.2 * S, 1, Color(1, 1, 1).lerp(Color("#a03020"), burn * 0.6))
			if burn > 0.3:
				for i in 7:
					var fx := tx - 9 * S + i * 3 * S
					var fh := (6 + 5 * sin(i * 1.9 + t * 9)) * burn * S
					draw_colored_polygon(PackedVector2Array([Vector2(fx - 1.6 * S, gy - 66 * S), Vector2(fx, gy - 66 * S - fh), Vector2(fx + 1.6 * S, gy - 66 * S)]), Color(1, 0.6 + 0.3 * (i % 2), 0.3, 0.9))
			var ixx := minf(W + 60, tx + 110 * S + maxf(0.0, t - 18) * 9 * S)
			var ia := maxf(0.0, 1.0 - maxf(0.0, t - 30) / 6.0)
			_sprite(ione, "idle", t * 5, Vector2(ixx, gy), 2.2 * S, 1, Color(0.45, 0.35, 0.4, ia))
		"end3":
			var dawn := clampf((t - 6) / 26.0, 0, 1)
			draw_rect(Rect2(0, 0, W, H), Color(0.03, 0.02, 0.05, 0.45 - 0.35 * dawn))
			draw_rect(Rect2(0, 0, W, H * 0.6), Color(0.94, 0.63, 0.44, 0.25 * dawn))
			var sy := H - (70 + dawn * 150) * S
			_glow(Vector2(W / 2, sy), (90 + dawn * 190) * S, Color("#ffd890"), 0.45 + dawn * 0.45)
			draw_circle(Vector2(W / 2, sy), (16 + dawn * 10) * S, Color("#fff4d8", 0.6 + dawn * 0.4))
			for i in 6:
				var bx := fmod(t * 18 + i * W / 7.0, W + 40) - 20
				var by := (70 + sin(t + i) * 10 + i * 8) * S
				var f := sin(t * 8 + i) * 3
				draw_polyline(PackedVector2Array([Vector2(bx - 5, by - f), Vector2(bx, by), Vector2(bx + 5, by - f)]), Color(0.08, 0.04, 0.08, 0.7), 1.0)
			draw_rect(Rect2(0, gy, W, H - gy), Color("#0a070a"))
			draw_line(Vector2(0, gy), Vector2(W, gy), Color("#ffd890", 0.25 + 0.4 * dawn), 1.2)
			_sprite(ione, "idle", t * 5, Vector2(W / 2 + 42 * S, gy + 1), 2.2 * S, -1, Color(1, 1, 1).lerp(Color("#fff0c0"), dawn * 0.35))
			var fade := maxf(0.0, 1.0 - maxf(0.0, t - 26) / 10.0)
			var lit := clampf((t - 22) / 6.0, 0, 1)
			_sprite(hero, "idle", t * 3, Vector2(W / 2 - 40 * S, gy + 1), 2.2 * S, 1, Color(1, 1, 1).lerp(Color("#fff8e0"), lit).lerp(Color(1, 1, 1, 0), 1.0 - fade))
	for q in parts:
		draw_rect(Rect2(q["p"], Vector2(q["s"], q["s"])), Color(q["c"], clampf(q["l"] / 3.0, 0, 0.9)))
	# vinheta e entrada a negro
	draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, 1.0 - minf(1.0, t / 2.0)))
	if text_a > 0.01 and text != "":
		_center(text, H * 0.16, 15 * S, Color(1, 0.94, 0.85, text_a), W * 0.8)

func _center(s: String, y: float, fs: float, c: Color, width := 0.0) -> void:
	var w := width if width > 0 else size.x * 0.9
	draw_multiline_string(font, Vector2((size.x - w) / 2, y), s, HORIZONTAL_ALIGNMENT_CENTER, w, int(fs), -1, c)
