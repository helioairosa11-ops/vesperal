extends Node2D
## Personagem (NPC) — porte de js/game/objects.js (class NPC), js/render/sprites_npc.js (sheetDraw)
## e js/game/npcs.js (o que cada uma diz). Desenhada com as folhas npc_<id> do jogo web.

var world
var nid := ""
var cx := 0.0
var bottom := 0.0
var facing := -1
var t := 0.0
var talking := false
var interactable := true
var range_px := 34.0
var sh: Dictionary = {}
var light: PointLight2D
var glow_tex: Texture2D
var anim_seed := 0.0

const LIGHTS := {"ione": ["#ffd8a0", 70.0], "hrolf": ["#ff9040", 60.0], "maren": ["#ffd090", 60.0], "teodoro": ["#c8c0ff", 50.0]}

func setup(d: Dictionary, w) -> void:
	world = w
	nid = d["id"]
	cx = d["x"] * 20.0 + 8.0
	bottom = (d["y"] + 1) * 20.0
	facing = int(d.get("face", -1))
	sh = Data.sheet("npc_" + nid.trim_suffix("_body"))
	anim_seed = randf() * 3.0
	position = Vector2(cx, bottom)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if LIGHTS.has(nid):
		# G.light(cx, cy, r, cor, 0.8)
		light = PointLight2D.new()
		light.texture = w.light_tex
		light.color = Color(LIGHTS[nid][0])
		light.energy = 0.8
		light.texture_scale = LIGHTS[nid][1] / 64.0
		light.position = Vector2(0, -15)
		add_child(light)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 1.0]); g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g; gt.fill = GradientTexture2D.FILL_RADIAL; gt.width = 64; gt.height = 64
	gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1, 0.5)
	glow_tex = gt

func _process(delta: float) -> void:
	t += delta
	if talking and not world.hud.dialogue_open():
		talking = false
	queue_redraw()

func top_y() -> float:
	return bottom - 30.0

func interact() -> void:
	facing = -1 if world.player.cx < cx else 1
	talking = true
	match nid:
		"ione": _talk_ione()
		"hrolf": _talk_hrolf()
		"maren": _talk_maren()
		"teodoro": _talk_teodoro()
		"hrolf_body": _talk_hrolf_body()
		"teodoro_body": _talk_teodoro_body()
		_: world.hud.dialogue([{"s": "npc_" + nid, "k": nid + "_meet1"}], [], Callable())

func _say(lines: Array, choices := [], cb := Callable()) -> void:
	world.hud.dialogue(lines, choices, cb)

# ------------------------------------------------------------------ IONE (npcs.js N.ione)
func _talk_ione() -> void:
	var I := func(key: String) -> Dictionary: return {"s": "npc_ione", "k": key}
	if world.room.id == "r7_throne" and GameState.bosses.get("aldric", false) and not GameState.flags.get("ending", false):
		world.final_talk(); return
	if not GameState.flags.get("met_ione", false):
		# Story.meetIone: música do momento, cinco falas, e a dica do Altar
		Audio.play_music("event")
		_say([I.call("ione_meet1"), I.call("ione_meet2"), I.call("ione_meet3"), I.call("ione_meet4"), I.call("ione_meet5")], [], func(_c):
			GameState.flags["met_ione"] = true
			world.restore_region_audio()
			world.toast(Data.t("hint_rest"))
			GameState.save())
		return
	# brasas novas: a Ione recebe-as; na primeira ensina a Centelha, à terceira dá a fita (npcs.js N.ione)
	var fresh: Array = []
	for i in range(1, 7):
		if GameState.has("ember_%d" % i) and not GameState.flags.get("ember_given_%d" % i, false):
			fresh.append(i)
	if not fresh.is_empty():
		var el: Array = []
		for i in fresh:
			el.append(I.call("ione_ember%d" % i))
		_say(el, [], func(_c = 0):
			for i in fresh:
				GameState.flags["ember_given_%d" % i] = true
			world.audio.sfx("choir_hit"); world.flash_screen(Color("#ffc070"), 0.3)
			var given := 0
			for i in range(1, 7):
				if GameState.flags.get("ember_given_%d" % i, false): given += 1
			if not GameState.abilities.get("spell", false):
				_say([I.call("ione_spell1"), I.call("ione_spell2")], [], func(_c2 = 0):
					GameState.abilities["spell"] = true; GameState.lume = 100.0
					world.hud.item_get("ab_spell"); world.audio.sfx("pickup_big")
					world.toast(Data.t("tut_spell", {"k": Settings.act_label("spell")})); GameState.save())
			elif given >= 3 and not GameState.flags.get("ione_ribbon", false):
				_say([I.call("ione_ribbon")], [], func(_c2 = 0):
					GameState.flags["ione_ribbon"] = true; _got("r_ione_ribbon"); world.audio.sfx("pickup_big"))
			else:
				GameState.save())
		return
	# as três cartas: condição do terceiro final
	var letters := 0
	for it in GameState.items.keys():
		if String(it).begins_with("letter_") and GameState.has(String(it)):
			letters += 1
	if letters >= 3 and not GameState.flags.get("ione_letters", false):
		_say([I.call("ione_letters_ask")], ["opt_read_letters", "opt_not_now"], func(c = 0):
			if c == 0:
				_say([I.call("ione_letters1"), I.call("ione_letters2"), I.call("ione_letters3"), I.call("ione_letters4")], [], func(_c = 0):
					GameState.flags["ione_letters"] = true; GameState.save(); world.audio.sfx("secret")))
		return
	var k := "ione_hint_end"
	if not GameState.abilities.get("dash", false): k = "ione_hint_dash"
	elif not GameState.bosses.get("caedmon", false): k = "ione_hint_r2"
	elif not GameState.bosses.get("hilde", false): k = "ione_hint_r3"
	elif not GameState.bosses.get("elowen", false): k = "ione_hint_r4"
	elif not GameState.bosses.get("corvin", false): k = "ione_hint_r5"
	elif not GameState.bosses.get("ozias", false): k = "ione_hint_r6"
	elif not GameState.bosses.get("aldric", false): k = "ione_hint_r7b" if GameState.flags.get("ione_letters", false) else "ione_hint_r7"
	var lines := [I.call(k)]
	if letters > 0 and letters < 3:
		lines.append({"s": "npc_ione", "k": "ione_letters_some", "p": {"n": letters}})
	_say(lines)

# ------------------------------------------------------------------ HROLF (npcs.js N.hrolf, início)
func _talk_hrolf() -> void:
	var H := func(key: String) -> Dictionary: return {"s": "npc_hrolf", "k": key}
	var q: int = int(GameState.flags.get("q_hrolf", 0))
	if q == 0:
		_say([H.call("hrolf_meet1"), H.call("hrolf_meet2"), H.call("hrolf_meet3")], [], func(_c):
			GameState.flags["q_hrolf"] = 1; GameState.save())
		return
	# a decisão: o que dizer sobre a Hilde (npcs.js)
	if GameState.has("hilde_hammer") and q < 50:
		_say([H.call("hrolf_hammer1"), H.call("hrolf_hammer2")], ["opt_truth", "opt_lie"], func(c = 0):
			GameState.take("hilde_hammer")
			if c == 0:
				GameState.flags["q_hrolf"] = 50; GameState.flags["hrolf_told"] = "truth"
				_say([H.call("hrolf_truth1"), H.call("hrolf_truth2"), H.call("hrolf_truth3")], [], func(_c2): _got("r_hilde_blade"))
			else:
				GameState.flags["q_hrolf"] = 60; GameState.flags["hrolf_told"] = "lie"
				_say([H.call("hrolf_lie1"), H.call("hrolf_lie2")], [], func(_c2): _leave()))
		return
	# o cálice de Ozias: o Hrolf remenda-o (condição do segundo final)
	if GameState.has("chalice") and not GameState.has("chalice_mended"):
		_say([H.call("hrolf_chalice1"), H.call("hrolf_chalice2")], ["opt_mend", "opt_not_now"], func(c = 0):
			if c == 0:
				GameState.take("chalice")
				_got("chalice_mended"); world.audio.sfx("crush"))
		return
	# forja: até +3 sozinho; +5 depois de saber a verdade sobre a mestra
	var max_lv := 5 if q == 50 else 3
	var greet := "hrolf_greet_after" if q == 50 else ("hrolf_greet_wait" if GameState.bosses.get("hilde", false) else "hrolf_greet")
	_say([H.call(greet)], ["opt_upgrade", "opt_talk", "opt_leave"], func(c = 2):
		if c == 0:
			_smith(max_lv)
		elif c == 1:
			_say([H.call("hrolf_lore_after" if q == 50 else ("hrolf_lore2" if GameState.bosses.get("caedmon", false) else "hrolf_lore1"))]))

## forja do Hrolf (Menus.smith): tempera a lâmina com Aço Cinzento e cinza
func _smith(max_lv: int) -> void:
	var lv: int = GameState.blade
	var C: Array = GameState.UPGRADE_COST
	if lv >= max_lv or lv >= C.size():
		_say([{"s": "npc_hrolf", "k": "smith_max" if lv >= C.size() else "smith_cap"}]); return
	var cost: Array = C[lv]
	var line := {"s": "smith_title", "k": "smith_text", "p": {"lvl": lv, "next": lv + 1, "steel": cost[0], "ash": cost[1], "have": GameState.count("ash_steel"), "hash": GameState.ash}}
	_say([line], ["smith_upgrade", "back"], func(c = 1):
		if c != 0:
			return
		if GameState.count("ash_steel") < int(cost[0]) or GameState.ash < int(cost[1]):
			world.audio.sfx("ui_back"); world.toast(Data.t("msg_no_materials")); return
		GameState.take("ash_steel", int(cost[0])); GameState.ash -= int(cost[1]); GameState.blade += 1
		world.audio.sfx("crush"); world.audio.sfx("pickup_big")
		world.toast(Data.t("msg_upgraded", {"n": GameState.blade})); GameState.save()
		_smith(max_lv))

# ------------------------------------------------------------------ desenho (sheetDraw)
# ------------------------------------------------------------------ MAREN (npcs.js N.maren): vendedora; irmã de Teodoro
func _q(k: String) -> int:
	return int(GameState.flags.get("q_" + k, 0))

func _setq(k: String, v: int) -> void:
	GameState.flags["q_" + k] = v

func _got(id: String) -> void:
	GameState.give(id); world.hud.item_get(id); GameState.save()

func _maren_stock() -> Array:
	var s := [["salt", 80, false], ["oil", 140, false], ["incense", 140, false], ["feather", 60, false],
		["r_heron", 1500, true], ["r_anchor", 1800, true], ["r_amber", 1400, true]]
	if not GameState.flags.get("bought_ash_steel", false): s.append(["ash_steel", 900, true])
	if _q("maren") >= 2: s.append(["w_alabarda", 2200, true])
	if _q("maren") >= 50: s.append(["relic_slot", 2500, true]); s.append(["r_hairshirt", 2000, true])
	# o que é único e já se tem não volta a aparecer
	return s.filter(func(e): return not (e[2] and GameState.has(e[0])))

func _talk_maren() -> void:
	var M := func(key: String) -> Dictionary: return {"s": "npc_maren", "k": key}
	if _q("maren") == 0:
		_say([M.call("maren_meet1"), M.call("maren_meet2"), M.call("maren_meet3")], [], func(_c):
			_setq("maren", 1); _got("teodoro_medal"))
		return
	if _q("teodoro") == 3 and _q("maren") < 50:
		_say([M.call("maren_reunited1"), M.call("maren_reunited2")], [], func(_c):
			_setq("maren", 50); _got("r_rosary"))
		return
	if _q("maren") < 2 and GameState.embers() >= 1:
		_setq("maren", 2)
	var greet := "maren_greet_after" if _q("maren") >= 50 else "maren_greet"
	_say([M.call(greet)], ["opt_buy", "opt_talk", "opt_leave"], func(c):
		if c == 0: _maren_shop()
		elif c == 1:
			var k := "maren_lore_after" if _q("maren") >= 50 else ("maren_lore1" if _q("teodoro") == 0 else "maren_lore2")
			_say([M.call(k)]))

## loja da Maren: cada escolha é um artigo com o preço; compra com cinza e volta a abrir
func _maren_shop() -> void:
	var stock := _maren_stock()
	var opts: Array = []
	for e in stock:
		opts.append("%s — %d" % [Data.t("item_%s_name" % e[0]), e[1]])
	opts.append("opt_leave")
	_say([{"s": "npc_maren", "k": "maren_greet"}], opts, func(c):
		if c < 0 or c >= stock.size():
			return
		var e: Array = stock[c]
		if GameState.ash < int(e[1]):
			world.hud.toast(Data.t("msg_no_ash") if Data.has_key("msg_no_ash") else "Cinza insuficiente")
		else:
			GameState.ash -= int(e[1])
			if e[0] == "ash_steel": GameState.flags["bought_ash_steel"] = true
			_got(String(e[0]))
		_maren_shop())

# ------------------------------------------------------------------ TEODORO (npcs.js N.teodoro): escolha irreversível
func _talk_teodoro() -> void:
	var D := func(key: String) -> Dictionary: return {"s": "npc_teodoro", "k": key}
	if _q("teodoro") == 3:
		if not GameState.has("ossuary_key") and not GameState.flags.get("got_ossuary_key", false):
			_say([D.call("teo_key1"), D.call("teo_key2")], [], func(_c):
				GameState.flags["got_ossuary_key"] = true; _got("ossuary_key"))
			return
		if GameState.bosses.get("ozias", false) and _q("teodoro") < 50:
			_say([D.call("teo_truth1"), D.call("teo_truth2"), D.call("teo_truth3")], [], func(_c):
				_setq("teodoro", 50); GameState.save())
			return
		_say([D.call("teo_after" if GameState.bosses.get("ozias", false) else "teo_wait")])
		return
	if _q("teodoro") == 0:
		_setq("teodoro", 1)
	if not GameState.has("teodoro_medal"):
		_say([D.call("teo_meet1"), D.call("teo_meet2"), D.call("teo_nomedal")], [], func(_c): GameState.save())
		return
	_say([D.call("teo_meet1"), D.call("teo_medal1"), D.call("teo_medal2"), D.call("teo_medal3")], ["opt_teo_sister", "opt_teo_cathedral", "opt_teo_stay"], func(c):
		if c == 0:
			_setq("teodoro", 3); GameState.flags["teodoro_choice"] = "sister"; GameState.take("teodoro_medal")
			_say([D.call("teo_go_sister")], [], func(_c2): _leave())
		elif c == 1:
			_setq("teodoro", 4); GameState.flags["teodoro_choice"] = "cathedral"; GameState.take("teodoro_medal")
			_say([D.call("teo_go_cathedral")], [], func(_c2): _leave())
		else:
			_say([D.call("teo_stay")]))

# ------------------------------------------------------------------ corpos (consequências irreversíveis)
func _talk_hrolf_body() -> void:
	_say([{"s": "", "k": "hrolf_body1"}, {"s": "", "k": "hrolf_body2"}], [], func(_c):
		GameState.flags["hrolf_body_found"] = true; _got("r_hrolf_hammer"); _leave())

func _talk_teodoro_body() -> void:
	_say([{"s": "", "k": "teo_body1"}, {"s": "", "k": "teo_body2"}, {"s": "", "k": "teo_body3"}], [], func(_c):
		GameState.flags["teo_body_found"] = true; _setq("teodoro", 60)
		if _q("maren") < 90: _setq("maren", 95)
		_got("ossuary_key"); world.hud.toast(Data.t("msg_maren_left")); _leave())

## sai de cena (depois de uma escolha): deixa de se poder falar com ele
func _leave() -> void:
	GameState.save()
	world.npcs.erase(self)
	world.interactables = world.interactables.filter(func(it): return it.get("node") != self)
	queue_free()

func _draw() -> void:
	if sh.is_empty():
		return
	var A: Dictionary = sh["meta"]["anims"]
	var dead := nid.ends_with("_body")
	var an := "dead" if dead and A.has("dead") else ("talk" if talking and A.has("talk") else "idle")
	var f := Data.frame(sh, an, t * float(A[an]["fps"]) + anim_seed)
	draw_set_transform(Vector2.ZERO, 0, Vector2(1 if dead else facing, 1))
	Data.draw_frame(self, sh, f)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

## brilho aditivo (o halo da Ione) — desenhado pelo mundo na camada de brilho
func draw_glow(ci: CanvasItem) -> void:
	if nid == "ione":
		var r := 16.0; var a := 0.22 + sin(t * 2.0) * 0.04
		var p := Vector2(cx + facing * 1.5, bottom - 19)
		ci.draw_texture_rect(glow_tex, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(Color("#ffd8a0"), a))
