extends Node2D
## Fundo da região — porte de BG.drawSky + BG.draw (js/render/backgrounds.js):
## céu em degradê, a pintura da região a deslizar devagar, e os planos de paralaxe (faixas de 960×360 que emendam),
## gravados do jogo web por tools/export_room_layers.py. Segue a câmara; desenha em unidades do mundo do ecrã.

var world
var bset: Dictionary = {}
var layers: Array = []      # [{tex, p, topRow}]
var art: Texture2D
var sky: Array = []
var haze := Color(0, 0, 0, 0)
var stone_dark := Color.BLACK
var region_key := ""
var art_flip := false            # arena de chefe com a pintura espelhada (para não repetir a do outro chefe da região)
var art_tint := Color.WHITE      # e com outra luz

func use_region(key: String) -> void:
	if key == region_key:
		return
	region_key = key
	layers.clear(); art = null
	var path := "res://art/bglayers/%s.json" % key
	if not FileAccess.file_exists(path):
		return
	bset = JSON.parse_string(FileAccess.get_file_as_string(path))
	var a: String = String(bset.get("art", "")).split("?")[0]
	if a != "" and ResourceLoader.exists("res://art/bg/" + a):
		art = Data.tex("res://art/bg/" + a)
	sky = []
	for c in bset.get("sky", []):
		sky.append(Data.color(c))
	haze = Data.color(String(bset.get("haze", "rgba(0,0,0,0)")))
	stone_dark = Data.color(String(bset.get("stoneDark", "#000000")))
	for i in bset["layers"].size():
		var L: Dictionary = bset["layers"][i]
		layers.append({"tex": Data.tex("res://art/bglayers/%s_L%d.png" % [key, i]), "p": float(L["p"]), "topRow": L["topRow"]})

# ------------------------------------------------------------------ vida no fundo (névoa que corre, nuvens, aves/morcegos a bater as asas,
# raios de luz, luzes distantes a tremer, relâmpagos, poeira longe): o fundo deixa de ser uma pintura parada
const LIFE := {
	"r1": {"fog": Color(0.75, 0.55, 0.45, 0.10), "clouds": Color(0.35, 0.28, 0.3, 0.35), "fliers": "crow", "rays": Color(1.0, 0.7, 0.45, 0.06), "lights": Color(1.0, 0.6, 0.3), "motes": Color(1.0, 0.7, 0.4, 0.5)},
	"sanct": {"fog": Color(0.9, 0.6, 0.4, 0.08), "rays": Color(1.0, 0.75, 0.5, 0.08), "lights": Color(1.0, 0.65, 0.3), "motes": Color(1.0, 0.75, 0.45, 0.55)},
	"r2": {"fog": Color(0.55, 0.6, 0.7, 0.14), "clouds": Color(0.12, 0.13, 0.17, 0.6), "fliers": "crow", "lightning": true, "lights": Color(1.0, 0.7, 0.4), "motes": Color(0.7, 0.75, 0.85, 0.3)},
	"r3": {"fog": Color(0.6, 0.3, 0.15, 0.14), "rays": Color(1.0, 0.45, 0.2, 0.07), "lights": Color(1.0, 0.45, 0.15), "motes": Color(1.0, 0.5, 0.2, 0.7), "smoke": true},
	"r4": {"fog": Color(0.5, 0.7, 0.55, 0.10), "rays": Color(0.8, 1.0, 0.7, 0.07), "fliers": "moth", "lights": Color(0.6, 1.0, 0.7), "motes": Color(0.7, 1.0, 0.75, 0.6)},
	"r5": {"fog": Color(0.6, 0.62, 0.75, 0.13), "clouds": Color(0.2, 0.2, 0.28, 0.5), "fliers": "bat", "lights": Color(1.0, 0.75, 0.45), "motes": Color(0.8, 0.8, 0.9, 0.35)},
	"r6": {"fog": Color(0.8, 0.75, 0.6, 0.08), "rays": Color(1.0, 0.92, 0.7, 0.10), "lights": Color(1.0, 0.85, 0.5), "motes": Color(1.0, 0.9, 0.7, 0.45)},
	"r7": {"fog": Color(0.7, 0.35, 0.25, 0.13), "clouds": Color(0.3, 0.12, 0.1, 0.5), "fliers": "crow", "lights": Color(1.0, 0.4, 0.2), "motes": Color(1.0, 0.5, 0.3, 0.6), "smoke": true},
	"crypt": {"fog": Color(0.5, 0.6, 0.55, 0.12), "lights": Color(0.6, 0.9, 0.8), "motes": Color(0.75, 0.85, 0.8, 0.35), "fliers": "bat"},
}
# cada arena de chefe (e o caminho até ela) tem a sua marca própria
const UNDER := {"ceiling": Color(0.02, 0.02, 0.03), "drips": true, "dust": true, "fog": Color(0.45, 0.55, 0.5, 0.16), "lights": Color(0.55, 0.95, 0.75), "motes": Color(0.7, 0.8, 0.75, 0.35), "roots": true}
const ROOM_LIFE := {
	# Coveiro: debaixo da terra, ossários, água a pingar, pó a cair do tecto, raízes
	"r1_cemetery": UNDER, "r1_coveiro": UNDER, "r1_crypt": UNDER,
	# Caedmon: topo da torre de vigia em plena tempestade
	"r2_watch": {"clouds": Color(0.1, 0.11, 0.15, 0.75), "fast": 2.5, "wind": Color(0.75, 0.8, 0.95, 0.22), "lightning": true, "fliers": "crow", "fog": Color(0.5, 0.55, 0.65, 0.12)},
	# Matilheira: canis húmidos, névoa espessa no chão, correntes de ar
	"r2_kennels": {"fog": Color(0.4, 0.45, 0.5, 0.24), "drips": true, "lights": Color(1.0, 0.55, 0.3), "motes": Color(0.6, 0.65, 0.7, 0.3), "ceiling": Color(0.03, 0.03, 0.04)},
	# Autómato: foles, vapor a sair em jorros, faíscas
	"r3_bellows": {"steam": true, "smoke": true, "lights": Color(1.0, 0.45, 0.15), "motes": Color(1.0, 0.55, 0.2, 0.85), "fog": Color(0.7, 0.4, 0.25, 0.12), "ceiling": Color(0.04, 0.02, 0.01)},
	# Hilde: a forja respira, brasas a subir em grande
	"r3_hilde": {"glow": Color(1.0, 0.35, 0.1, 0.22), "embers": true, "smoke": true, "lights": Color(1.0, 0.4, 0.1), "motes": Color(1.0, 0.5, 0.15, 0.9), "ceiling": Color(0.05, 0.02, 0.01)},
	# Mariposa: clareira de luar, nuvens de mariposas luminosas, pólen
	"r4_moth": {"rays": Color(0.75, 0.85, 1.0, 0.14), "fliers": "moth", "swarm": 18, "motes": Color(0.85, 1.0, 0.8, 0.8), "fog": Color(0.55, 0.7, 0.75, 0.12), "petals": Color(0.85, 0.9, 1.0, 0.7)},
	# Elowen: jardim, pétalas a cair, pirilampos
	"r4_elowen": {"petals": Color(0.95, 0.6, 0.7, 0.8), "rays": Color(0.9, 1.0, 0.75, 0.09), "motes": Color(0.75, 1.0, 0.6, 0.85), "fliers": "moth", "fog": Color(0.5, 0.7, 0.55, 0.12)},
	# Sineiro e a subida: acima das nuvens, mar de nuvens a correr por baixo, ventania
	"r5_ringers": {"cloudsea": Color(0.55, 0.55, 0.68, 0.55), "clouds": Color(0.3, 0.3, 0.4, 0.5), "fast": 2.0, "wind": Color(0.85, 0.85, 1.0, 0.18), "fliers": "crow"},
	"r5_sineiro": {"cloudsea": Color(0.6, 0.6, 0.72, 0.7), "clouds": Color(0.32, 0.32, 0.42, 0.55), "fast": 3.0, "wind": Color(0.9, 0.9, 1.0, 0.26), "fliers": "crow", "rays": Color(0.9, 0.85, 1.0, 0.07)},
	"r5_stairs": {"cloudsea": Color(0.5, 0.5, 0.62, 0.45), "clouds": Color(0.25, 0.25, 0.35, 0.5), "fast": 1.6, "wind": Color(0.8, 0.8, 0.95, 0.14), "fliers": "bat"},
	# Corvin: a coroa da torre, no meio das nuvens, corvos às dezenas
	"r5_crown": {"cloudsea": Color(0.5, 0.48, 0.6, 0.65), "clouds": Color(0.2, 0.18, 0.26, 0.6), "fast": 2.5, "wind": Color(0.85, 0.85, 1.0, 0.22), "fliers": "crow", "flock": 9},
	# Vael: nave, raios coloridos dos vitrais, incenso
	"r6_vael": {"stained": true, "smoke": true, "motes": Color(1.0, 0.9, 0.7, 0.6), "fog": Color(0.8, 0.7, 0.6, 0.1)},
	# Custódio: a cúpula, um feixe enorme de luz a descer
	"r6_dome": {"pillar": Color(1.0, 0.92, 0.7, 0.16), "motes": Color(1.0, 0.95, 0.75, 0.8), "fog": Color(0.8, 0.75, 0.6, 0.08)},
	# Ozias: coro, centenas de velas
	"r6_ozias": {"stained": true, "candles": true, "lights": Color(1.0, 0.8, 0.45), "motes": Color(1.0, 0.85, 0.6, 0.55)},
	# Gémeos: santuário a arder, tempestade de cinza
	"r7_twins": {"ashfall": true, "glow": Color(0.9, 0.3, 0.15, 0.16), "smoke": true, "motes": Color(1.0, 0.45, 0.25, 0.8), "clouds": Color(0.3, 0.1, 0.08, 0.55)},
	# Aldric: sala do trono, poeira dourada e luz fria pelas janelas
	"r7_throne": {"pillar": Color(1.0, 0.85, 0.55, 0.12), "ashfall": true, "motes": Color(1.0, 0.85, 0.5, 0.75), "fog": Color(0.6, 0.45, 0.35, 0.1)},
}
var room_id := ""
var ambient_on := false    # a sala tem cena de ambiente própria (ambient/*.tscn): os efeitos antigos ficam desligados
var life: Dictionary = {}
var lt := 0.0
var drops: Array = []
var gusts: Array = []
var petals: Array = []
var steam_t := 0.0
var fliers: Array = []
var fl_cd := 2.0
var motes: Array = []
var bolt := 0.0
var bolt_cd := 6.0
var lights: Array = []
var soft: Texture2D

func _soft() -> Texture2D:
	if soft == null:
		var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 1)); g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.5, Color(1, 1, 1, 0.45))
		var t := GradientTexture2D.new(); t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(1.0, 0.5); t.width = 128; t.height = 128
		soft = t
	return soft

func _blob(c: Vector2, rx: float, ry: float, col: Color) -> void:
	draw_texture_rect(_soft(), Rect2(c.x - rx, c.y - ry, rx * 2.0, ry * 2.0), false, col)

func _life_init() -> void:
	life = ROOM_LIFE.get(room_id, LIFE.get(region_key, LIFE["r1"])).duplicate()
	# só ficam os efeitos suaves; as formas desenhadas à mão (pássaros de riscos, estalactites, raios duros)
	# pareciam baratas — essas vêm depois como arte pintada
	for k in ["fliers", "swarm", "flock", "rays", "stained", "pillar", "ceiling", "roots", "candles", "wind", "dust"]:
		life.erase(k)
	fliers.clear(); motes.clear(); lights.clear(); drops.clear(); gusts.clear(); petals.clear()
	for i in 22:
		drops.append({"x": randf(), "y": randf(), "v": randf_range(0.6, 1.2), "d": randf_range(0.4, 1.0)})
	for i in 14:
		gusts.append({"x": randf(), "y": randf_range(0.05, 0.85), "l": randf_range(0.08, 0.25), "v": randf_range(0.6, 1.3)})
	for i in 26:
		petals.append({"x": randf(), "y": randf(), "ph": randf() * TAU, "d": randf_range(0.4, 1.0)})
	for i in int(life.get("swarm", 0)):
		fliers.append({"x": randf(), "y": randf_range(0.2, 0.7), "dir": 1.0 if randf() < 0.5 else -1.0, "v": randf_range(0.01, 0.03), "ph": randf() * TAU, "s": randf_range(0.4, 0.9), "k": "moth", "wander": true})
	for i in 46:
		motes.append({"x": randf(), "y": randf(), "d": randf_range(0.25, 0.8), "ph": randf() * TAU, "s": randf_range(0.5, 1.4)})
	for i in 7:
		lights.append({"x": randf(), "y": randf_range(0.3, 0.75), "ph": randf() * TAU, "r": randf_range(1.5, 3.5)})

func _process(d: float) -> void:
	lt += d
	var lk := region_key + "|" + room_id
	if life.is_empty() or life.get("_k", "") != lk:
		_life_init(); life = life.duplicate(); life["_k"] = lk
	# aves / morcegos a atravessar o céu, em bandos pequenos
	fl_cd -= d
	if fl_cd <= 0 and life.has("fliers"):
		fl_cd = randf_range(5.0, 11.0)
		var dir := -1.0 if randf() < 0.5 else 1.0
		var y0 := randf_range(0.08, 0.4); var dep := randf_range(0.5, 1.0)
		for i in randi_range(1, int(life.get("flock", 5))):
			fliers.append({"x": (-0.1 if dir > 0 else 1.1) - dir * i * 0.03, "y": y0 + randf_range(-0.04, 0.04), "dir": dir, "v": randf_range(0.05, 0.09) * dep, "ph": randf() * TAU, "s": dep, "k": life["fliers"]})
	for f in fliers:
		if f.get("wander", false):
			f["dir"] = f["dir"] if randf() > d * 0.4 else -f["dir"]
			if f["x"] < 0.02 or f["x"] > 0.98: f["dir"] = -signf(f["x"] - 0.5)
		f["x"] += f["dir"] * f["v"] * d; f["ph"] += d * (9.0 if f["k"] == "bat" else 6.0)
		f["y"] += sin(f["ph"] * 0.3) * 0.004 * d
	fliers = fliers.filter(func(f): return f["x"] > -0.3 and f["x"] < 1.3)
	var fast: float = life.get("fast", 1.0)
	for g in gusts:
		g["x"] -= d * 0.9 * g["v"] * fast * 0.5
		if g["x"] < -0.3: g["x"] = 1.1; g["y"] = randf_range(0.05, 0.85)
	for dr in drops:
		dr["y"] += d * dr["v"] * 0.9
		if dr["y"] > 1.05: dr["y"] = randf_range(-0.3, 0.0); dr["x"] = randf()
	for pe in petals:
		pe["ph"] += d * 1.5; pe["y"] += d * 0.05 * pe["d"]; pe["x"] += (sin(pe["ph"]) * 0.03 - 0.015 * fast) * d
		if pe["y"] > 1.05: pe["y"] = -0.05; pe["x"] = randf() * 1.2
	steam_t += d
	for m in motes:
		m["ph"] += d
		m["y"] -= d * (0.05 if life.get("embers", false) else 0.012) * m["d"]; m["x"] += sin(m["ph"] * 0.7) * 0.004 * d
		if m["y"] < -0.05: m["y"] = 1.05; m["x"] = randf()
	if life.get("lightning", false):
		bolt = maxf(0.0, bolt - d * 2.5); bolt_cd -= d
		if bolt_cd <= 0:
			bolt_cd = randf_range(7.0, 16.0); bolt = 1.0
	queue_redraw()

func _draw_life(vw: float, vh: float, bx: float) -> void:
	if life.is_empty():
		return
	var fast: float = life.get("fast", 1.0)
	# brilho da forja / do fogo que respira por trás de tudo
	if life.has("glow"):
		var gc: Color = life["glow"]
		var br := 0.7 + 0.3 * sin(lt * 1.7) + 0.1 * sin(lt * 5.3)
		_blob(Vector2(vw * 0.5, vh * 1.0), vw * 0.8, vh * 0.7, Color(gc.r, gc.g, gc.b, gc.a * br))
	# feixe de luz enorme vindo do alto (cúpula, trono)
	if life.has("pillar"):
		var pc: Color = life["pillar"]
		var px := vw * 0.5 - bx * 0.03
		for k in 3:
			var w := vw * (0.12 + 0.07 * k)
			var a := pc.a * (0.6 + 0.4 * sin(lt * 0.6 + k)) / (k + 1.0)
			draw_colored_polygon(PackedVector2Array([Vector2(px - w * 0.4, -10), Vector2(px + w * 0.4, -10), Vector2(px + w, vh), Vector2(px - w, vh)]), Color(pc.r, pc.g, pc.b, a))
	# vitrais: raios de várias cores que descem e mudam devagar
	if life.get("stained", false):
		var cols := [Color(0.9, 0.2, 0.25), Color(0.25, 0.45, 1.0), Color(1.0, 0.8, 0.3), Color(0.5, 0.25, 0.9)]
		for i in 5:
			var x := fposmod(i * 210.0 + 80.0 - bx * 0.05, vw + 300.0) - 150.0
			var c2: Color = cols[i % 4]
			var a := 0.09 * (0.5 + 0.5 * sin(lt * 0.35 + i * 1.3))
			draw_colored_polygon(PackedVector2Array([Vector2(x, -10), Vector2(x + 40, -10), Vector2(x + 40 + vh * 0.3, vh), Vector2(x + vh * 0.3, vh)]), Color(c2.r, c2.g, c2.b, a))
	# nuvens escuras a correr pelo céu (duas camadas, velocidades diferentes)
	if life.has("clouds"):
		var cc: Color = life["clouds"]
		for layer in 2:
			var sp := (6.0 + layer * 9.0) * fast
			for i in 5:
				var cx := fposmod(i * 260.0 - lt * sp - bx * (0.02 + layer * 0.02), vw + 400.0) - 200.0
				var cy := vh * (0.08 + 0.07 * layer) + sin(i * 2.3) * 14.0
				var col := Color(cc.r, cc.g, cc.b, cc.a * (0.6 + 0.4 * layer))
				for j in 4:
					var rr := 46.0 + 14.0 * sin(i + j)
					_blob(Vector2(cx + j * 40.0, cy + sin(j * 1.7 + i) * 8.0), rr * 1.5, rr * 0.7, col)
	# raios de luz diagonais que respiram
	if life.has("rays"):
		var rc: Color = life["rays"]
		for i in 4:
			var x := fposmod(i * 230.0 + 60.0 - bx * 0.05, vw + 300.0) - 150.0
			var a := rc.a * (0.55 + 0.45 * sin(lt * 0.45 + i * 1.9))
			var w := 34.0 + 18.0 * i
			draw_colored_polygon(PackedVector2Array([Vector2(x, -10), Vector2(x + w, -10), Vector2(x + w + vh * 0.45, vh), Vector2(x + vh * 0.45, vh)]), Color(rc.r, rc.g, rc.b, a))
	# luzes distantes (janelas, archotes, velas) a tremer
	if life.has("lights"):
		var lc: Color = life["lights"]
		for L in lights:
			var x2 := fposmod(L["x"] * (vw + 200.0) - bx * 0.06, vw + 200.0) - 100.0
			var fl := 0.55 + 0.25 * sin(lt * 3.1 + L["ph"]) + 0.2 * sin(lt * 7.3 + L["ph"] * 2.0)
			_blob(Vector2(x2, L["y"] * vh), L["r"] * 7.0, L["r"] * 7.0, Color(lc.r, lc.g, lc.b, 0.12 * fl))
			draw_circle(Vector2(x2, L["y"] * vh), L["r"] * 1.6, Color(lc.r, lc.g, lc.b, 0.16 * fl))
			draw_circle(Vector2(x2, L["y"] * vh), L["r"] * 0.6, Color(lc.r, lc.g, lc.b, 0.55 * fl))
	# fumo que sobe de chaminés e fornalhas longe
	if life.get("smoke", false):
		for i in 3:
			var sx := fposmod(i * 310.0 + 120.0 - bx * 0.05, vw + 300.0) - 150.0
			for k in 9:
				var tt := fposmod(lt * 0.18 + k / 9.0 + i * 0.31, 1.0)
				var sr := 12.0 + tt * 40.0
				_blob(Vector2(sx + sin(tt * 5.0 + i) * 16.0 + tt * 40.0, vh * 0.7 - tt * vh * 0.6), sr, sr, Color(0.12, 0.1, 0.1, 0.28 * (1.0 - tt)))
	# aves / morcegos / mariposas a bater as asas
	for f in fliers:
		var p := Vector2(f["x"] * vw, f["y"] * vh); var s: float = 3.0 + 4.0 * f["s"]
		var flap := sin(f["ph"])
		var col2 := Color(0.06, 0.05, 0.07, 0.55 + 0.35 * f["s"])
		if f["k"] == "moth":
			col2 = Color(0.8, 1.0, 0.8, 0.5)
		var wy := -flap * s * 0.9
		draw_polyline(PackedVector2Array([p + Vector2(-s, wy), p + Vector2(-s * 0.4, wy * 0.3 - 1), p, p + Vector2(s * 0.4, wy * 0.3 - 1), p + Vector2(s, wy)]), col2, 1.4 if f["s"] > 0.7 else 1.0)
		if f["k"] == "bat":
			draw_circle(p, s * 0.22, col2)
	# mar de nuvens por baixo (estamos acima delas): três camadas que correm com o vento
	if life.has("cloudsea"):
		var sc: Color = life["cloudsea"]
		for layer in 3:
			var y := vh * (0.55 + layer * 0.14)
			for i in 9:
				var fx := fposmod(i * 150.0 - lt * (14.0 + layer * 12.0) * fast - bx * (0.06 + layer * 0.05), vw + 300.0) - 150.0
				var r := 90.0 + 35.0 * sin(i * 2.1 + layer)
				_blob(Vector2(fx, y + sin(lt * 0.4 + i) * 5.0), r * 1.6, r * 0.55, Color(sc.r * (0.8 + 0.1 * layer), sc.g * (0.8 + 0.1 * layer), sc.b * (0.85 + 0.1 * layer), sc.a * (0.5 + 0.25 * layer)))
	# jorros de vapor (foles)
	if life.get("steam", false):
		for i in 3:
			var cyc := fposmod(steam_t * 0.45 + i * 0.37, 1.0)
			var sx := fposmod(i * 360.0 + 150.0 - bx * 0.07, vw + 300.0) - 150.0
			if cyc < 0.5:
				for k in 6:
					var tt := cyc * 2.0 * (k + 1) / 6.0
					var r2 := 10.0 + tt * 60.0
					_blob(Vector2(sx + tt * 30.0, vh * 0.75 - tt * vh * 0.5), r2, r2 * 0.8, Color(0.85, 0.8, 0.75, 0.22 * (1.0 - tt)))
	# velas do coro: filas de chamas pequenas
	if life.get("candles", false):
		for i in 30:
			var cx2 := fposmod(i * 43.0 - bx * 0.08, vw + 100.0) - 50.0
			var cy2 := vh * (0.55 + 0.08 * (i % 3))
			var fl2 := 0.7 + 0.3 * sin(lt * 9.0 + i * 1.7)
			_blob(Vector2(cx2, cy2), 9.0, 12.0, Color(1.0, 0.7, 0.3, 0.25 * fl2))
			draw_circle(Vector2(cx2, cy2), 1.6 * fl2, Color(1.0, 0.9, 0.6, 0.9))
	# névoa baixa em duas faixas que correm devagar
	if life.has("fog"):
		var fc: Color = life["fog"]
		for layer in 3:
			var y := vh * (0.62 + layer * 0.12)
			var sp2 := 8.0 + layer * 7.0
			for i in 7:
				var fx := fposmod(i * 170.0 - lt * sp2 * (1 if layer % 2 == 0 else -1) - bx * (0.08 + layer * 0.05), vw + 340.0) - 170.0
				var fr := 110.0 + 30.0 * sin(i * 1.3)
				_blob(Vector2(fx, y + sin(lt * 0.3 + i) * 6.0), fr * 1.8, fr * 0.45, Color(fc.r, fc.g, fc.b, fc.a * (1.2 + 0.3 * layer)))
	# poeira / brasas longe (parallax lento)
	if life.has("motes"):
		var mc: Color = life["motes"]
		for m in motes:
			var mx := fposmod(m["x"] * vw - bx * 0.1 * m["d"], vw)
			var tw := 0.5 + 0.5 * sin(lt * 2.0 + m["ph"] * 3.0)
			draw_circle(Vector2(mx, m["y"] * vh), m["s"] * m["d"], Color(mc.r, mc.g, mc.b, mc.a * tw * m["d"]))
	# pétalas / folhas a cair a rodopiar
	if life.has("petals"):
		var pcol: Color = life["petals"]
		for pe in petals:
			var pp := Vector2(fposmod(pe["x"] * vw - bx * 0.12 * pe["d"], vw), pe["y"] * vh)
			var rot: float = sin(pe["ph"]) * 1.2
			var sz: float = 2.5 * pe["d"] + 1.0
			draw_colored_polygon(PackedVector2Array([pp + Vector2(cos(rot), sin(rot)) * sz * 1.6, pp + Vector2(-sin(rot), cos(rot)) * sz * 0.6, pp - Vector2(cos(rot), sin(rot)) * sz * 1.6, pp - Vector2(-sin(rot), cos(rot)) * sz * 0.6]), Color(pcol.r, pcol.g, pcol.b, pcol.a * pe["d"]))
	# cinza a cair (santuário, trono)
	if life.get("ashfall", false):
		for pe in petals:
			var ap := Vector2(fposmod(pe["x"] * vw + sin(pe["ph"]) * 10.0, vw), fposmod(pe["y"] * vh * 1.3, vh))
			draw_rect(Rect2(ap, Vector2(2, 2) * pe["d"] * 1.5), Color(0.75, 0.7, 0.68, 0.5 * pe["d"]))
	# rajadas de vento: riscos brancos rápidos
	if life.has("wind"):
		var wc: Color = life["wind"]
		for g in gusts:
			var gx: float = g["x"] * vw; var gy: float = g["y"] * vh + sin(lt * 2.0 + g["l"] * 30.0) * 6.0
			var ln: float = g["l"] * vw
			draw_polyline(PackedVector2Array([Vector2(gx, gy), Vector2(gx + ln * 0.5, gy - 3), Vector2(gx + ln, gy + 1)]), Color(wc.r, wc.g, wc.b, wc.a), 1.5)
	# subterrâneo: tecto de pedra a pesar por cima, raízes, pó e gotas a cair
	if life.has("ceiling"):
		var cc2: Color = life["ceiling"]
		for k in 8:
			draw_rect(Rect2(0, k * vh * 0.035, vw, vh * 0.035), Color(cc2.r, cc2.g, cc2.b, 0.85 * (1.0 - k / 8.0)))
		for i in 9:
			var sx2 := fposmod(i * 140.0 + 40.0 - bx * 0.1, vw + 200.0) - 100.0
			var sl := vh * (0.08 + 0.06 * sin(i * 3.1) + 0.05)
			draw_colored_polygon(PackedVector2Array([Vector2(sx2 - 14, 0), Vector2(sx2 + 14, 0), Vector2(sx2 + 2, sl), Vector2(sx2 - 2, sl)]), Color(cc2.r + 0.03, cc2.g + 0.03, cc2.b + 0.03, 0.9))
	if life.get("roots", false):
		for i in 7:
			var rx2 := fposmod(i * 190.0 + 90.0 - bx * 0.1, vw + 200.0) - 100.0
			var pts2 := PackedVector2Array()
			var rl := vh * (0.18 + 0.1 * sin(i * 2.7))
			for k in 8:
				var tk := k / 7.0
				pts2.append(Vector2(rx2 + sin(tk * 4.0 + i) * 10.0 + sin(lt * 0.8 + i) * 3.0 * tk, tk * rl))
			draw_polyline(pts2, Color(0.08, 0.06, 0.05, 0.9), 3.0 - 1.0 * (i % 2))
	if life.get("dust", false):
		for i in 3:
			var cyc2 := fposmod(lt * 0.25 + i * 0.33, 1.0)
			var dx := fposmod(i * 410.0 + 200.0 - bx * 0.1, vw)
			for k in 5:
				draw_rect(Rect2(dx + sin(k * 2.0) * 6.0, (cyc2 * 1.4 - k * 0.03) * vh, 1.5, 1.5), Color(0.6, 0.55, 0.5, 0.5 * (1.0 - cyc2)))
	if life.get("drips", false):
		for dr in drops:
			var dp := Vector2(fposmod(dr["x"] * vw - bx * 0.12 * dr["d"], vw), dr["y"] * vh)
			draw_line(dp, dp + Vector2(0, 6.0 * dr["d"]), Color(0.6, 0.75, 0.85, 0.45 * dr["d"]), 1.0)
	# relâmpago: o céu acende e apaga
	if bolt > 0:
		draw_rect(Rect2(0, 0, vw, vh), Color(0.75, 0.8, 1.0, 0.35 * bolt * (0.5 + 0.5 * sin(lt * 60.0))))

func _draw() -> void:
	if world == null or world.room == null:
		return
	var vs := get_viewport_rect().size
	var z: float = world.cam.zoom.x
	var vw := vs.x / z; var vh := vs.y / z
	var center: Vector2 = world.cam.get_screen_center_position()
	var cam := center - Vector2(vw, vh) / 2.0
	position = cam
	var room_h: float = world.room.size_px().y
	# a câmara do fundo anda no mundo inteiro (a posição da sala conta), como bcam no jogo web
	var bx: float = cam.x + world.room.gx
	# céu
	if sky.size() >= 3:
		var p := PackedVector2Array([Vector2(0, 0), Vector2(vw, 0), Vector2(vw, vh * 0.6), Vector2(0, vh * 0.6)])
		draw_polygon(p, PackedColorArray([sky[0], sky[0], sky[1], sky[1]]))
		var p2 := PackedVector2Array([Vector2(0, vh * 0.6), Vector2(vw, vh * 0.6), Vector2(vw, vh), Vector2(0, vh)])
		draw_polygon(p2, PackedColorArray([sky[1], sky[1], sky[2], sky[2]]))
	# pintura da região (drawArt)
	if art:
		var k := maxf(vw * 1.25 / art.get_width(), vh * 1.12 / art.get_height())
		var w := art.get_width() * k; var h := art.get_height() * k
		var span := w - vw
		var px := fposmod(bx * 0.035, span * 2.0)
		var x := -(span * 2.0 - px if px > span else px)
		var max_y := maxf(0.0, room_h - vh)
		var y := -(h - vh) * (clampf(cam.y / max_y, 0, 1) if max_y > 0 else 0.6)
		if art_flip:
			draw_set_transform(Vector2(vw, 0), 0, Vector2(-1, 1))
		draw_texture_rect(art, Rect2(x, y, w, h), false, art_tint)
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	var LW: float = bset.get("LW", 960.0); var LH: float = bset.get("LH", 360.0)
	for li in layers.size():
		var L: Dictionary = layers[li]
		# com pintura da região, as silhuetas lisas do jogo web antigo (reis, arcadas, colunas) já não se desenham
		if art:
			continue
		var ox := -fmod(bx * L["p"], LW)
		var max_y2 := maxf(0.0, room_h - vh)
		var oy: float = (max_y2 - cam.y) * L["p"] * 0.5 if max_y2 > 0 else 0.0
		var x2 := ox - LW
		while x2 < vw + LW:
			if x2 + LW >= 0 and x2 <= vw:
				draw_texture_rect(L["tex"], Rect2(x2, oy, LW + 0.5, LH), false)
			x2 += LW
		if oy > 0:
			draw_rect(Rect2(0, oy + LH - 1, vw, vh), stone_dark)
	if not ambient_on:
		_draw_life(vw, vh, bx)
	if haze.a > 0:
		draw_rect(Rect2(0, 0, vw, vh), haze)
