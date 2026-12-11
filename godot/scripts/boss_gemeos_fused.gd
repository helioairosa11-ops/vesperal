extends "res://scripts/boss.gd"
## O GÉMEO FUNDIDO — segunda fase dos Gémeos. Quando o primeiro irmão cai, os dois fundem-se num só gigante de
## duas cabeças: espada na esquerda, maça na direita. Nasce com a animação da fusão (invulnerável) e luta com os
## golpes dos dois: corte de espada, martelada que racha o chão, remoinho com as duas armas e investida.

var whirl_dir := 1
var whirl_n := -1
var _fx_done := {}

func _def() -> Dictionary:
	return {"art_smear": true, "w": 44, "h": 92, "hp": 680, "music": "sb_gemeos", "phases": [], "sheet": "en_b_gemeos_fused",
		"aggr": [1.8, 2.1, 2.4], "speed_mult": 1.3,
		"attacks": {
			"cut": {"wind": 0.42, "act": 0.12, "rec": 0.38, "dmg": 22, "tell": "white", "hb": [4, 14, 74, 44], "lunge": 210.0},
			"slam": {"wind": 0.78, "act": 0.18, "rec": 0.8, "dmg": 30, "tell": "red", "hb": [12, 0, 64, 46], "armor": true},
			"whirl": {"wind": 0.55, "act": 1.15, "rec": 0.7, "tell": "red", "armor": true},
			"charge": {"wind": 0.6, "act": 0.45, "rec": 0.65, "dmg": 26, "tell": "red", "hb": [0, 12, 64, 60], "lunge": 560.0, "armor": true},
		}}

func setup_boss(id: String, d: Dictionary) -> void:
	super.setup_boss(id, d)
	name_key = "boss_gemeos"; boss_id = "gemeos"
	# nasce já em combate, a fundir-se: a entrada é a animação da fusão (sem título nem falas outra vez)
	intro = true; intro_t = 0.0; intro_time = 1.7; started = true
	cool = 0.6

func _intro_update(_dt: float) -> void:
	var fr := intro_t * 5.0
	# os dois chocam (quadro 3) e ficam um clarão de metal derretido (quadro 4)
	if fr >= 2.0 and not _fx_done.has("hit"):
		_fx_done["hit"] = true
		world.flash_screen(Color(1, 0.7, 0.4), 0.35); world.shake(0.6); world.hitstop(0.12)
		world.audio.sfx("heavy_slam"); world.audio.sfx("crush")
		world.fx.burst(Vector2(cx, cy), 40, Color(1, 0.55, 0.2), 220.0, true)
	if fr >= 6.0 and not _fx_done.has("roar"):
		_fx_done["roar"] = true
		world.audio.sfx("roar"); world.shake(0.5)
		world.fx.burst(Vector2(cx, pos.y + size.y * 0.3), 24, Color(1, 0.75, 0.4), 160.0, true)
	if randf() < 0.5:
		world.fx.emit({"x": cx + randf_range(-size.x * 0.6, size.x * 0.6), "y": pos.y + randf() * size.y, "vx": randf_range(-20, 20), "vy": randf_range(-90, -30),
			"life": 0.6, "size": randf_range(1.0, 2.2), "color": Color(1, 0.6, 0.25), "add": true, "shrink": true})
	if intro_t >= intro_time:
		intro = false

func _anim_state() -> Dictionary:
	if intro:
		return {"anim": "fuse", "idx": minf(intro_t * 5.0, 7.95)}
	if not atk.is_empty() and atk["name"] == "whirl" and atk["phase"] == "act":
		return {"anim": "atk_whirl", "idx": 1.0 + fmod(atk["t"] / 0.14, 2.0)}
	return {}

func _think_boss(dt: float) -> void:
	if not atk.is_empty():
		return
	face()
	var d := absf(dx())
	if cool > 0:
		walk(facing if d > 70 else 0, 55, dt); return
	var r := randf()
	if d > 170:
		attack("charge" if r < 0.6 else "slam")
	elif d < 80:
		attack("cut" if r < 0.45 else ("whirl" if r < 0.75 else "slam"))
	else:
		attack("slam" if r < 0.5 else ("charge" if r < 0.75 else "whirl"))

func _act(nm: String, _s: Dictionary) -> void:
	match nm:
		"slam":
			world.shake(0.45); world.audio.sfx("crush"); world.audio.sfx("heavy_slam")
			world.fx.dust(Vector2(cx + facing * 48, bottom - 2), 18)
			world.fx.burst(Vector2(cx + facing * 48, bottom - 6), 16, Color(1, 0.55, 0.2), 120.0, true)
			fire_pool(cx + facing * 60, 50.0, 2.5)
		"charge":
			world.audio.sfx("swing_heavy"); world.shake(0.2)
		"whirl":
			whirl_dir = facing; whirl_n = -1

func _dur(nm: String, _s: Dictionary, _dt: float) -> void:
	if nm == "whirl":
		var n := int(atk["t"] / 0.28)
		vel.x = whirl_dir * 150.0
		var r := Rect2(cx - 56, bottom - 56, 112, 50)
		attack_boxes.append({"rect": r, "dmg": 18.0, "id": atk["id"] * 10 + n, "unblockable": true, "parryable": false, "knock": 220.0, "src": self})
		if n != whirl_n:
			whirl_n = n; world.audio.sfx("swing_heavy", 0.6)
		if wall_ahead(whirl_dir):
			atk["t"] = 99.0

func _on_end(nm: String) -> void:
	if nm == "whirl":
		facing = whirl_dir

## herda a chuva de lâminas do irmão das espadas
func _pattern_key() -> String:
	return "gemeo_a"
