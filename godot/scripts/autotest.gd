extends Node
## Teste automático (só com --autotest): percorre uma sequência de ações, tira capturas para res://../godot_shots e sai.
## Uso: godot --path godot -- --autotest --room=r1_coveiro --seq=boss

var main
var t := 0.0
var shots_dir := ""
var seq := "walk"
var steps: Array = []
var idx := 0
var log_lines: Array = []
var last_enemy

## chefe genérico: entra na arena, salta as falas, força cada golpe, apara, muda de fase e mata
const BOSS_ROOMS := {"coveiro": "r1_coveiro", "caedmon": "r2_watch", "matilheira": "r2_kennels", "automato": "r3_bellows", "hilde": "r3_hilde", "mariposa": "r4_moth",
	"elowen": "r4_elowen", "sineiro": "r5_sineiro", "corvin": "r5_crown", "vael": "r6_vael", "custodio": "r6_dome", "ozias": "r6_ozias",
	"gemeos": "r7_twins", "aldric": "r7_throne"}
func _boss_seq(id: String) -> Array:
	var st: Array = [[0.4, "room", BOSS_ROOMS[id]], [0.2, "bplace", ""], [0.3, "bwalk", ""], [0.9, "release", "left"], [0.0, "release", "right"], [1.8, "shot", "x01_intro"]]
	for i in 7:
		st.append([0.45, "tap", "interact"])
	st.append([1.0, "shot", "x02_fight"])
	st.append([0.1, "battacks", ""])
	st += [[1.5, "shot", "x03"], [1.5, "shot", "x04"], [0.1, "parries", "3"], [0.3, "shot", "x05_parried"], [1.0, "boss_hp", "0.5"], [1.0, "shot", "x06_phase2"],
		[2.0, "shot", "x07"], [1.0, "boss_hp", "0.2"], [1.5, "shot", "x08_phase3"], [0.5, "boss_hp", "0.0"], [1.0, "shot", "x09_dying"]]
	for i in 6:
		st.append([0.6, "tap", "interact"])
	st += [[2.0, "shot", "x10_reward"], [0.3, "quit", ""]]
	return st

func _ready() -> void:
	shots_dir = OS.get_environment("SHOTS")
	if shots_dir == "":
		shots_dir = "user://shots"
	DirAccess.make_dir_recursive_absolute(shots_dir)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seq="):
			seq = a.substr(6)
	if seq == "arenagif":
		for rm in ["r6_ozias", "r4_elowen", "r7_twins", "r6_vael", "r5_crown", "r4_moth"]:
			steps += [[0.05, "room", rm], [0.05, "place", "6"], [1.5, "noop", ""]]
			for i in 22: steps.append([0.08, "shot", "ag_%s_%02d" % [rm, i]])
		steps.append([0.3, "quit", ""])
	elif seq == "lifewalk":
		for rm in ["r1_street", "r4_pond"]:
			steps += [[0.05, "room", rm], [0.05, "place", "3"], [0.6, "noop", ""], [0.0, "press", "right"]]
			for i in 40: steps.append([0.06, "shot", "lw_%s_%02d" % [rm, i]])
			steps.append([0.0, "release", "right"])
		steps.append([0.3, "quit", ""])
	elif seq == "spirit":
		steps += [[0.4, "room", "r1_street"], [0.1, "place", "6"], [0.5, "noop", ""], [0.1, "weapon", "espirito"], [0.3, "noop", ""]]
		steps += [[0.0, "tap", "attack"], [0.3, "tap", "attack"], [0.3, "tap", "attack"], [0.12, "noop", ""]]
		for i in 18:
			steps.append([0.035, "shot", "sp_%03d" % i])
		steps.append([0.3, "quit", ""])
	elif seq == "moves":
		steps += [[0.4, "room", "r1_street"], [0.1, "place", "6"], [0.6, "noop", ""]]
		var wl: Array = ["navalhas", "malho", "alabarda", "montante", "espirito"]
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--w="):
				wl = a.substr(4).split(",")
		for w in wl:
			steps += [[0.1, "weapon", w], [0.3, "noop", ""]]
			var n := 0
			for hit in 4:
				steps.append([0.0, "tap", "attack"])
				for i in 7:
					steps.append([0.045, "shot", "mv_%s_%03d" % [w, n]]); n += 1
			steps.append([0.4, "noop", ""])
			steps.append([0.0, "tap", "parry"])
			for i in 8:
				steps.append([0.045, "shot", "mv_%s_%03d" % [w, n]]); n += 1
			steps.append([0.4, "noop", ""])
		steps.append([0.3, "quit", ""])
	elif seq == "vfxgif":
		steps += [[0.4, "room", "r1_street"], [0.1, "place", "6"], [0.6, "noop", ""]]
		for w in ["desperto", "malho", "alabarda"]:
			steps += [[0.1, "weapon", w], [0.0, "tap", "attack"]]
			for i in 6: steps.append([0.05, "shot", "v_%s_a%d" % [w, i]])
			steps += [[0.25, "tap", "attack"]]
			for i in 6: steps.append([0.05, "shot", "v_%s_b%d" % [w, i]])
			steps += [[0.25, "tap", "attack"]]
			for i in 8: steps.append([0.05, "shot", "v_%s_c%d" % [w, i]])
			steps.append([0.5, "noop", ""])
		steps += [[0.4, "room", BOSS_ROOMS["caedmon"]], [0.2, "bplace", ""], [0.3, "bwalk", ""], [0.9, "release", "left"], [0.0, "release", "right"]]
		for i in 7: steps.append([0.45, "tap", "interact"])
		for i in 60: steps.append([0.06, "shot", "v_boss_%02d" % i])
		steps.append([0.3, "quit", ""])
	elif seq == "flygif":
		steps += [[0.4, "room", "r4_moth"], [0.2, "bplace", ""], [0.3, "bwalk", ""], [0.9, "release", "left"], [0.0, "release", "right"]]
		for i in 7: steps.append([0.45, "tap", "interact"])
		steps.append([1.5, "noop", ""])
		for i in 50: steps.append([0.07, "shot", "fl_%02d" % i])
		steps.append([0.3, "quit", ""])
	elif seq == "amb":
		for rm in ["r1_cemetery", "r1_coveiro", "r5_ringers", "r5_sineiro"]:
			steps += [[0.05, "room", rm], [2.5, "shot", "m_" + rm]]
			for i in 12: steps.append([0.1, "shot", "mg_%s_%02d" % [rm, i]])
		steps.append([0.3, "quit", ""])
	elif seq == "fog2":
		steps += [[0.05, "room", "r1_coveiro"], [0.05, "flag", "fog_r1_coveiro=1"], [0.05, "room", "r1_cemetery"], [0.05, "room", "r1_coveiro"], [0.05, "place", "1"], [0.8, "shot", "f1"], [0.0, "room", "r5_sineiro"], [1.5, "shot", "f2"], [0.0, "room", "r5_crown"], [1.5, "shot", "f3"], [0.0, "room", "r1_cemetery"], [1.5, "shot", "f4"], [0.3, "quit", ""]]
	elif seq == "fog":
		steps += [[0.05, "room", "r1_coveiro"], [0.05, "place", "4"], [1.0, "shot", "f1"], [0.0, "press", "right"], [0.6, "shot", "f2"], [0.3, "release", "right"], [1.5, "shot", "f3"], [0.0, "room", "r5_sineiro"], [0.05, "place", "4"], [1.5, "shot", "f4"], [0.3, "quit", ""]]
	elif seq == "arenas":
		for rm in ["r1_cemetery", "r1_coveiro", "r2_watch", "r2_kennels", "r3_bellows", "r3_hilde", "r4_moth", "r4_elowen", "r5_sineiro", "r5_crown", "r6_vael", "r6_dome", "r6_ozias", "r7_twins", "r7_throne"]:
			steps += [[0.05, "room", rm], [2.0, "shot", "a_" + rm]]
		steps.append([0.3, "quit", ""])
	elif seq == "lifegif":
		for rm in ["r5_eaves", "r2_wall", "r4_pond"]:
			steps += [[0.05, "room", rm], [0.05, "place", "3"], [1.0, "noop", ""]]
			for i in 36: steps.append([0.12, "shot", "g_%s_%02d" % [rm, i]])
		steps.append([0.3, "quit", ""])
	elif seq == "life":
		for rm in ["r1_street", "r2_wall", "r3_foundry", "r4_pond", "r5_eaves", "r6_nave", "r7_hall"]:
			steps += [[0.05, "room", rm], [0.05, "place", "3"], [2.5, "shot", "life_" + rm], [1.5, "shot", "life2_" + rm]]
		steps.append([0.3, "quit", ""])
	elif seq == "t_tour":
		# trailer: corre pelas regiões, salta e ataca
		for rm in ["r1_street", "r1_market", "r2_wall", "r3_foundry", "r4_pond", "r5_eaves", "r6_nave", "r7_hall"]:
			steps += [[0.05, "room", rm], [0.05, "place", "3"], [0.15, "press", "right"], [0.5, "tap", "jump"], [0.5, "tap", "attack"], [0.4, "tap", "dodge"], [0.5, "tap", "attack"], [0.4, "release", "right"]]
		steps.append([0.3, "quit", ""])
		seq = "b_x"
	elif seq.begins_with("exec_"):
		# execução: atordoa o chefe, chega-se a ele e faz o contra-ataque
		var id2 := seq.substr(5)
		steps += [[0.4, "room", BOSS_ROOMS[id2]], [0.2, "bplace", ""], [0.3, "bwalk", ""], [0.9, "release", "left"], [0.0, "release", "right"]]
		for i in 10: steps.append([0.35, "tap", "interact"])
		for k in 2:
			steps += [[0.8, "stun", ""], [0.1, "release_dirs", ""], [0.05, "near_boss", ""], [0.05, "riposte_ready", ""], [0.0, "tap", "attack"], [0.12, "shot", "e%d_a" % k], [0.25, "shot", "e%d_b" % k], [0.5, "shot", "e%d_c" % k], [1.2, "noop", ""]]
		steps.append([0.5, "quit", ""])
		seq = "b_x"
	elif seq.begins_with("kill_"):
		# morte de um chefe: quadro carmesim, queda, últimas palavras, letreiro dourado e recompensa
		var id3 := seq.substr(5)
		steps += [[0.4, "room", BOSS_ROOMS[id3]], [0.2, "bplace", ""], [0.3, "bwalk", ""], [0.9, "release", "left"], [0.0, "release", "right"]]
		for i in 10: steps.append([0.35, "tap", "interact"])
		steps += [[0.6, "noop", ""], [0.0, "near_boss", "30"], [0.0, "tap", "attack"], [0.15, "boss_hp", "0"], [0.12, "shot", "k1_freeze"], [0.6, "shot", "k2_freeze"], [1.2, "shot", "k3_kneel"], [1.6, "shot", "k4_burst"], [1.2, "shot", "k5_after"]]
		for i in 4: steps += [[0.7, "shot", "k6_%d" % i], [0.1, "tap", "interact"]]
		steps += [[0.6, "shot", "k7_card"], [1.2, "shot", "k8_card"], [2.0, "shot", "k9_card"], [1.5, "shot", "k10_reward"], [0.5, "quit", ""]]
		seq = "b_x"
	elif seq == "belfry":
		# subir do campanário (r1_belfry) para a escadaria da torre (r5_stairs) com salto duplo
		steps = [[0.6, "room", "r1_belfry"], [0.1, "abil", "double,dash,wall"], [0.1, "tpos", "15,4"], [0.4, "poslog", "start"], [0.0, "press", "jump"], [0.22, "release", "jump"], [0.05, "press", "jump"], [0.1, "poslog", "dj"], [0.25, "poslog", "peak"], [0.3, "release", "jump"], [0.6, "poslog", "end"], [0.0, "shot", "bf1"]]
	elif seq == "corvin_below":
		# entrar na sala do Corvin por baixo (escadaria) e ver que a luta só começa em terra e que ninguém fica preso
		steps = [[0.6, "room", "r5_stairs"], [0.1, "abil", "double,dash,wall"], [0.1, "tpos", "15,3"], [0.3, "poslog", "start"], [0.0, "press", "jump"], [0.22, "release", "jump"], [0.05, "press", "jump"], [0.5, "release", "jump"], [0.4, "poslog", "landed"], [0.0, "shot", "cb1"]]
		for i in 8: steps += [[0.5, "tap", "interact"]]
		steps += [[0.5, "poslog", "after_intro"], [0.0, "shot", "cb2"], [0.0, "press", "down"], [0.05, "tap", "jump"], [0.3, "release", "down"], [1.2, "poslog", "dropped"], [0.0, "shot", "cb3"]]
	elif seq == "bvfx":
		steps = [[0.6, "room", "r3_foundry"], [0.2, "place", "20"]]
		for k in [["fire,jet,20,0.8", "fj"], ["fire,column,60,0.5", "fc"], ["fire,burst,60,0.3", "fb"], ["steam,jet,60,0.8", "sj"], ["dirt,burst,60,0.3", "db"], ["dirt,spray,60,0.8", "ds"], ["charge,gather,40,0.7", "cg"]]:
			steps += [[0.1, "gv", k[0]], [0.25, "shot", k[1] + "1"], [0.25, "shot", k[1] + "2"], [0.9, "noop", ""]]
	elif seq == "graves":
		steps = [[0.6, "room", "r1_cemetery"], [0.2, "place", "32"], [0.5, "shot", "g1"], [0.1, "place", "44"], [0.6, "shot", "g2"], [0.1, "room", "r1_wake"], [0.2, "place", "8"], [0.6, "shot", "g3"], [0.1, "room", "r1_street"], [0.2, "place", "20"], [0.6, "shot", "g4"]]
	elif seq == "overlap":
		steps = [[0.6, "room", "r1_wake"], [0.2, "tpos", "5.6,15"], [0.6, "shot", "o1"], [0.1, "room", "r1_sanct"], [0.3, "noop", ""], [0.0, "near_altar", ""], [0.6, "shot", "o2"]]
	elif seq == "fwall":
		steps = [[0.0, "flag", "intro_done=1"], [0.6, "room", "r3_shaft"], [0.0, "iframes", ""], [0.1, "tpos", "28.5,33"], [0.4, "tap", "attack"], [0.6, "press", "right"]]
		for i in 8: steps.append([0.06, "poslog", "s%d" % i])
		steps.append([0.0, "state", ""])
		steps += [[0.0, "release", "right"], [0.0, "shot", "f1"], [0.0, "press", "left"]]
		for i in 20: steps.append([0.06, "poslog", "b%d" % i])
		steps += [[0.0, "release", "left"], [0.0, "shot", "f2"], [0.0, "tpos", "10,15"], [0.1, "press", "right"], [0.4, "poslog", "mid1"], [0.0, "release", "right"], [0.0, "tpos", "-0.18,15"], [0.1, "press", "right"], [0.4, "poslog", "edge1"], [0.0, "release", "right"]]
	elif seq == "forest":
		steps = [[0.0, "flag", "intro_done=1"]]
		var k := 0
		for rid in ["r4_greenhouse", "r4_pond", "r4_moth", "r4_nursery", "r4_roots", "r4_ante", "r4_elowen", "r3_pits"]:
			steps += [[0.3, "room", rid], [0.0, "iframes", ""], [0.0, "place", "12"], [0.9, "poslog", rid], [0.0, "feet", "g%d" % k]]
			k += 1
	elif seq == "perf":
		for rid in ["r1_wake", "r1_sanct", "r2_watch", "r3_pits", "r3_foundry", "r4_greenhouse", "r7_gallery", "r7_hall"]:
			steps += [[0.1, "room", rid], [0.8, "perf", "load"], [1.5, "perf", rid]]
	elif seq == "spikes":
		steps = [[0.6, "room", "r2_wall"], [0.0, "iframes", ""], [0.1, "tpos", "70,16"], [0.8, "shot", "s1"], [0.1, "room", "r7_bridge"], [0.1, "tpos", "20,16"], [0.8, "shot", "s2"],
			[0.1, "room", "r1_belfry"], [0.1, "tpos", "5,8"], [0.8, "shot", "s3"], [0.1, "room", "r4_roots"], [0.1, "tpos", "13,15"], [0.8, "shot", "s4"]]
	elif seq == "lift":
		# plataforma móvel dos Fossos: pousa em cima e deixa-se levar
		steps = [[0.6, "room", "r3_pits"], [0.0, "iframes", ""], [0.05, "tpos", "45.5,11.5"], [0.5, "shot", "l1"]]
		for i in 24:
			steps.append([0.1, "poslog", ""])
		steps += [[0.0, "shot", "l2"], [0.0, "tpos", "15.5,14"], [0.3, "noiframes", ""], [0.0, "poslog", "safe"], [0.0, "tpos", "18,16.5"], [0.05, "shot", "l3"], [0.0, "poslog", "l3"], [0.8, "poslog", "after_lava"], [0.0, "shot", "l4"],
			[0.0, "room", "r3_foundry"], [0.0, "tpos", "25,15"], [1.0, "shot", "l5"]]
	elif seq == "cloth2":
		steps = [[0.6, "room", "r7_hall"], [0.2, "place", "16"], [1.2, "shot", "d1"], [0.1, "room", "r7_gallery"], [0.2, "place", "30"], [1.2, "shot", "d2"],
			[0.1, "room", "r7_bridge"], [0.2, "place", "28"], [1.2, "shot", "d3"], [0.1, "room", "r7_stair"], [0.2, "place", "10"], [1.2, "shot", "d4"]]
	elif seq == "cloth":
		# estandartes com física no Santuário: parado (aragem), a atravessar a saltar, e um golpe para cima
		steps = [[0.6, "room", "r1_sanct"], [0.2, "tpos", "8.6,15"], [1.6, "shot", "c1"], [0.0, "press", "right"], [0.12, "tap", "jump"], [0.25, "shot", "c2"],
			[0.2, "release", "right"], [0.3, "shot", "c3"], [0.3, "tpos", "10.6,15"], [0.4, "press", "up"], [0.0, "tap", "attack"], [0.18, "shot", "c4"], [0.1, "release", "up"], [0.3, "shot", "c5"],
			[0.1, "room", "r7_twins"], [0.2, "tpos", "20,15"], [1.0, "shot", "c6"], [0.1, "tpos", "45,15"], [1.0, "shot", "c7"], [0.1, "room", "r1_trials"], [1.0, "shot", "c8"], [0.1, "room", "r3_pits"], [0.2, "tpos", "90,13"], [1.0, "shot", "c9"]]
	elif seq == "banners":
		steps = [[0.6, "room", "r2_watch"], [0.2, "place", "15"], [0.8, "shot", "bn1"], [0.1, "room", "r7_twins"], [0.2, "place", "32"], [0.8, "shot", "bn2"]]
	elif seq == "weapon":
		steps = [[0.6, "room", "r1_wake"], [0.2, "place", "10"], [0.6, "shot", "w1"], [0.0, "tap", "attack"], [0.1, "shot", "w2"], [0.12, "shot", "w3"], [0.5, "tap", "heavy"], [0.3, "shot", "w4"]]
	elif seq == "heavy":
		# golpe pesado normal, depois carregado contra a parede rachada da Fossa; a seguir a forja do Hrolf
		steps = [[0.6, "room", "r1_wake"], [0.1, "place", "4"], [0.1, "forge_kit", ""], [0.2, "face_left", ""], [0.0, "tap", "heavy"], [0.15, "shot", "h1_wind"], [0.25, "shot", "h2_act"], [0.6, "blade_log", ""],
			[0.0, "place", "3"], [0.05, "face_left", ""], [0.0, "press", "heavy"], [0.5, "shot", "h3_charge"], [0.5, "release", "heavy"], [0.2, "shot", "h4_break"], [0.8, "blade_log", ""], [0.3, "shot", "h5_after"],
			[0.4, "room", "r1_market"], [0.1, "place", "8"], [0.1, "met_hrolf", ""], [0.2, "talk", "hrolf"]]
		for i in 3: steps += [[0.45, "tap", "interact"]]
		steps += [[0.3, "shot", "h6_smith"]]
		for i in 3: steps += [[0.45, "tap", "interact"]]
		steps += [[0.4, "blade_log", ""], [0.1, "shot", "h7_done"]]
	elif seq == "fight_vael":
		# vídeo de combate: aproxima-se, ataca, apara, esquiva, castiga a espada presa, execução e morte
		steps += [[0.4, "room", BOSS_ROOMS["vael"]], [0.2, "bplace", ""], [0.3, "bwalk", ""], [0.9, "release", "left"], [0.0, "release", "right"]]
		for i in 10: steps.append([0.35, "tap", "interact"])
		var approach := [[0.0, "heal", ""], [0.0, "face_boss", ""], [0.45, "release_dirs", ""], [0.0, "near_boss", "22"]]
		var combo := [[0.0, "tap", "attack"], [0.28, "tap", "attack"], [0.28, "tap", "attack"], [0.4, "noop", ""]]
		for a in ["flail", "censer", "flail2", "smoke", "flail", "pillars", "flail2", "flail"]:
			steps += approach + combo + [[0.0, "heal", ""], [0.0, "near_boss", "26"], [0.0, "face_boss", ""], [0.0, "release_dirs", ""], [0.0, "boss_attack", a]]
			match a:
				"flail":
					steps += [[0.42, "tap", "parry"], [0.35, "tap", "attack"], [0.3, "tap", "attack"], [0.9, "noop", ""]]
				"flail2":
					steps += [[0.2, "tap", "dodge"], [1.0, "noop", ""], [0.0, "face_boss", ""], [0.25, "release_dirs", ""], [0.0, "near_boss", "14"], [0.0, "tap", "attack"], [0.3, "tap", "attack"], [0.3, "tap", "attack"], [0.3, "tap", "attack"], [1.2, "noop", ""]]
				"pillars":
					steps += [[0.9, "noop", ""], [0.0, "heal", ""], [1.8, "noop", ""]]
				_:
					steps += [[0.35, "tap", "dodge"], [1.3, "noop", ""]]
		steps += approach + [[0.0, "stun", ""], [0.0, "near_boss", "14"], [0.05, "riposte_ready", ""], [0.0, "tap", "attack"], [1.6, "noop", ""]]
		steps += approach + [[0.0, "boss_hp", "0.03"], [0.0, "near_boss", "20"], [0.0, "tap", "attack"], [0.12, "boss_hp", "0"], [5.5, "noop", ""]]
		for i in 4: steps += [[0.9, "tap", "interact"]]
		steps += [[4.5, "noop", ""], [0.3, "quit", ""]]
		seq = "b_x"
	elif seq == "fight_vael2":
		# segunda fase do Vael: o rito, os golpes novos e os antigos em chamas
		steps += [[0.4, "room", BOSS_ROOMS["vael"]], [0.2, "bplace", ""], [0.3, "bwalk", ""], [0.9, "release", "left"], [0.0, "release", "right"]]
		for i in 10: steps.append([0.35, "tap", "interact"])
		var approach2 := [[0.0, "heal", ""], [0.0, "face_boss", ""], [0.45, "release_dirs", ""], [0.0, "near_boss", "30"]]
		steps += approach2 + [[0.0, "tap", "attack"], [0.3, "tap", "attack"], [0.3, "boss_hp", "0.49"], [0.3, "tap", "attack"], [0.3, "tap", "attack"], [0.6, "shot", "t1"], [0.6, "shot", "t2"], [0.8, "shot", "t3"]]
		for a in ["procession", "autodafe", "flail", "procession", "smoke", "autodafe", "flail2"]:
			steps += approach2 + [[0.0, "boss_attack", a], [0.5, "shot", a + "_a"], [0.5, "tap", "dodge"], [0.4, "shot", a + "_b"], [1.2, "shot", a + "_c"], [0.6, "noop", ""]]
		steps += approach2 + [[0.0, "boss_hp", "0.02"], [0.0, "tap", "attack"], [0.1, "boss_hp", "0"], [5.5, "noop", ""]]
		for i in 4: steps += [[0.9, "tap", "interact"]]
		steps += [[4.5, "noop", ""], [0.3, "quit", ""]]
		seq = "b_x"
	elif seq == "intro":
		steps += [[0.4, "room", "r1_wake"], [0.3, "begin_intro", ""], [0.8, "shot", "i0"], [2.0, "shot", "i1"], [4.6, "shot", "i2"], [4.6, "shot", "i3"], [4.6, "shot", "i4"], [1.8, "shot", "i5"], [1.2, "shot", "i6"], [1.2, "shot", "i7"], [1.2, "shot", "i8"], [1.0, "shot", "i9"], [0.3, "quit", ""]]
	elif seq == "fight_corvin":
		steps += [[0.4, "room", BOSS_ROOMS["corvin"]], [0.2, "bplace", ""], [0.3, "bwalk", ""], [0.9, "release", "left"], [0.0, "release", "right"]]
		for i in 10: steps.append([0.35, "tap", "interact"])
		steps += [[0.5, "boss_attack", "dive"], [2.5, "noop", ""]]
		for a in ["dance", "ballad", "strike"]:
			steps += [[0.0, "heal", ""], [0.0, "boss_attack", a], [0.4, "shot", "c_" + a + "_a"], [0.6, "shot", "c_" + a + "_b"], [1.2, "shot", "c_" + a + "_c"], [0.6, "noop", ""]]
		steps += [[0.0, "heal", ""], [0.0, "boss_hp", "0.59"], [0.0, "near_boss", "20"], [0.0, "tap", "attack"], [0.3, "noop", ""], [0.0, "boss_attack", "transform"], [0.5, "shot", "c_tr_a"], [0.7, "shot", "c_tr_b"], [1.0, "noop", ""]]
		steps += [[0.0, "heal", ""], [0.0, "boss_attack", "lance"], [0.5, "shot", "c_lance"], [1.2, "noop", ""], [0.3, "quit", ""]]
		seq = "b_x"
	elif seq == "covcheck":
		steps += [[0.4, "room", BOSS_ROOMS["coveiro"]], [0.2, "bplace", ""], [0.3, "bwalk", ""], [0.9, "release", "left"], [0.0, "release", "right"]]
		for i in 6: steps.append([0.35, "tap", "interact"])
		steps += [[0.5, "near_boss", "60"], [0.6, "shot", "cov_a"], [0.3, "room", "r4_pond"], [0.05, "place", "8"], [1.0, "shot", "g_r4_pond"], [0.3, "quit", ""]]
	elif seq == "uishots":
		# ecrãs da interface: altar (descanso e viagem), pausa, inventário (todas as abas)
		steps += [[0.4, "room", "r1_sanct"], [0.0, "ui_lit_altars", ""], [0.2, "near_altar", ""], [0.3, "tap", "interact"], [0.9, "shot", "ui_rest"],
			[0.0, "ui_travel", ""], [0.6, "shot", "ui_travel"], [0.0, "ui_closeall", ""], [0.3, "ui_pause", ""], [0.6, "shot", "ui_pause"], [0.0, "ui_closeall", ""]]
		for tb in ["weapons", "relics", "consumables", "key", "quest"]:
			steps += [[0.3, "ui_inv", tb], [0.6, "shot", "ui_inv_" + tb], [0.0, "ui_closeall", ""]]
		steps.append([0.3, "quit", ""])
	elif seq == "biomes":
		# um quadro por bioma, para comparar os blocos de cada região
		for rm in ["r1_cemetery", "r1_sanct", "r2_watch", "r3_bellows", "r4_pond", "r5_sineiro", "r6_ozias", "r7_throne", "r1_crypt"]:
			steps += [[0.3, "room", rm], [0.05, "place", "10"], [1.2, "shot", "bio_" + rm]]
		steps.append([0.3, "quit", ""])
	elif seq == "grasscheck":
		for rm in ["r1_street", "r1_cemetery", "r2_watch", "r4_pond", "r3_bellows", "r5_sineiro"]:
			steps += [[0.3, "room", rm], [0.05, "place", "8"], [1.0, "shot", "g_" + rm]]
		steps.append([0.3, "quit", ""])
	elif seq == "ozias_entry":
		# entra na arena do Ozias pelo poço de cima (como no jogo): não pode ficar preso na porta
		steps += [[0.4, "room", BOSS_ROOMS["ozias"]], [0.0, "drop_top", ""], [3.5, "state", "aterrou"], [0.0, "shot", "oz_entry_a"]]
		steps += [[0.0, "press", "left"], [1.0, "release", "left"], [0.0, "state", "depois_de_andar"], [0.0, "shot", "oz_entry_b"], [0.3, "quit", ""]]
	elif seq == "fight_ozias":
		# Ozias: golpes antigos, Excomunhão, 2.ª fase (Mitra Partida) e Cálice Derramado
		steps += [[0.4, "room", BOSS_ROOMS["ozias"]], [0.2, "bplace", ""], [0.3, "bwalk", ""], [0.9, "release", "left"], [0.0, "release", "right"]]
		for i in 10: steps.append([0.35, "tap", "interact"])
		for a in ["excom", "shards", "orb", "pillars", "sweep"]:
			steps += [[0.0, "heal", ""], [0.0, "boss_attack", a], [0.6, "shot", "o_" + a + "_a"], [0.6, "shot", "o_" + a + "_b"], [1.4, "noop", ""]]
		steps += [[0.0, "heal", ""], [0.0, "boss_hp", "0.59"], [0.0, "near_boss", "20"], [0.0, "tap", "attack"], [0.8, "shot", "o_tr_a"], [0.8, "shot", "o_tr_b"], [1.2, "noop", ""]]
		for a in ["chalice", "excom"]:
			steps += [[0.0, "heal", ""], [0.0, "boss_attack", a], [0.8, "shot", "o2_" + a + "_a"], [0.8, "shot", "o2_" + a + "_b"], [1.4, "noop", ""]]
		steps += [[0.3, "quit", ""]]
		seq = "b_x"
	elif seq == "parry_back":
		# aparo de frente (deve resultar) e de costas (deve levar o golpe)
		steps += [[0.4, "room", BOSS_ROOMS["vael"]], [0.2, "bplace", ""], [0.3, "bwalk", ""], [0.9, "release", "left"], [0.0, "release", "right"]]
		for i in 10: steps.append([0.35, "tap", "interact"])
		for k in ["front", "back"]:
			steps += [[0.3, "heal", ""], [0.0, "bcool", "5"], [0.0, "near_boss", "16"], [0.0, "face", k], [0.0, "ptest", k], [0.8, "noop", ""]]
		# carregar no aparo sem parar enquanto ela ataca: não pode aparar tudo
		for r in 4:
			steps += [[0.6, "heal", ""], [0.0, "bcool", "5"], [0.0, "near_boss", "20"], [0.0, "face", "front"], [0.0, "boss_attack", "flail"]]
			for i in 14: steps += [[0.1, "tap", "parry" if r > 0 else "noop_key"], [0.0, "pdbg", ""]]
			steps += [[0.3, "plog", "spam%d" % r]]
		steps += [[0.3, "quit", ""]]
		seq = "b_x"
	elif seq.begins_with("walk_"):
		# o andar de um chefe: o jogador longe, ele vem a andar
		steps += [[0.4, "room", BOSS_ROOMS[seq.substr(5)]], [0.2, "bplace", ""], [0.3, "bwalk", ""], [0.9, "release", "left"], [0.0, "release", "right"]]
		for i in 10: steps.append([0.35, "tap", "interact"])
		steps += [[0.3, "near_boss", "230"], [0.0, "heal", ""], [0.0, "bcool", "5"], [0.3, "noop", ""]]
		for i in 16: steps.append([0.033, "bshot", "w%02d" % i])
		steps += [[0.0, "near_boss", "260"], [0.0, "bcool", "5"], [2.5, "noop", ""], [0.0, "near_boss", "260"], [0.0, "bcool", "5"], [2.5, "noop", ""]]
		steps += [[0.3, "quit", ""]]
		seq = "b_x"
	elif seq == "vid_vael":
		# vídeo do Vael: cada golpe à vista, golpes nela (reação), atordoada e a morte
		steps += [[0.4, "room", BOSS_ROOMS["vael"]], [0.2, "bplace", ""], [0.3, "bwalk", ""], [0.9, "release", "left"], [0.0, "release", "right"]]
		for i in 10: steps.append([0.35, "tap", "interact"])
		steps += [[1.6, "heal", ""]]
		for a in ["flail", "flail2", "pillars", "smoke", "censer", "flail"]:
			steps += [[0.0, "heal", ""], [0.0, "release_dirs", ""], [0.05, "near_boss", "46"], [0.0, "boss_attack", a]]
			if a == "flail2":
				steps += [[1.5, "noop", ""], [0.0, "near_boss", "10"], [0.25, "tap", "attack"], [0.3, "tap", "attack"], [0.3, "tap", "attack"], [1.6, "noop", ""]]
			elif a == "pillars":
				steps += [[3.2, "noop", ""]]
			else:
				steps += [[1.0, "tap", "dodge"], [1.2, "noop", ""]]
		steps += [[0.0, "heal", ""], [0.0, "near_boss", "12"], [0.0, "tap", "attack"], [0.3, "tap", "attack"], [0.3, "tap", "attack"], [0.4, "stun", ""], [0.3, "tap", "attack"], [0.35, "tap", "attack"], [1.6, "noop", ""],
			[0.0, "near_boss", "30"], [0.0, "tap", "attack"], [0.15, "boss_hp", "0"], [5.5, "noop", ""]]
		for i in 4: steps += [[0.9, "tap", "interact"]]
		steps += [[4.5, "noop", ""], [0.3, "quit", ""]]
		seq = "b_x"
	elif seq == "vid_gemeos":
		# vídeo: os dois gémeos lutam, o primeiro cai, fundem-se e o Gémeo Fundido ataca até morrer
		steps += [[0.4, "room", BOSS_ROOMS["gemeos"]], [0.2, "bplace", ""], [0.3, "bwalk", ""], [0.9, "release", "left"], [0.0, "release", "right"]]
		for i in 10: steps.append([0.35, "tap", "interact"])
		for a in ["cut", "maul", "leap", "sweep", "dash", "charge"]:
			steps += [[0.0, "heal", ""], [0.2, "face_boss", ""], [0.2, "release_dirs", ""], [0.1, "boss_attack", a], [0.3, "shot", "g_" + a], [0.2, "tap", "attack"], [0.4, "tap", "dodge"], [0.5, "tap", "jump"], [0.4, "tap", "attack"], [0.4, "tap", "parry"]]
		steps += [[0.3, "tap", "attack"], [0.1, "boss_hp", "0"], [2.4, "noop", ""]]
		for a in ["cut", "slam", "whirl", "charge", "slam", "cut"]:
			steps += [[0.2, "face_boss", ""], [0.2, "release_dirs", ""], [0.1, "boss_attack", a], [0.5, "tap", "attack"], [0.4, "tap", "dodge"], [0.5, "tap", "jump"], [0.4, "tap", "attack"], [0.4, "tap", "parry"]]
		steps += [[0.3, "boss_hp", "0"], [3.2, "noop", ""], [0.3, "quit", ""]]
		seq = "b_x"
	elif seq == "caed_p3":
		# Caedmon: entra na 3.ª fase, o pavês estilhaça-se e passa à espada a duas mãos
		steps += [[0.4, "room", BOSS_ROOMS["caedmon"]], [0.2, "bplace", ""], [0.3, "bwalk", ""], [0.9, "release", "left"], [0.0, "release", "right"]]
		for i in 10: steps.append([0.35, "tap", "interact"])
		steps += [[1.0, "boss_hp", "0.5"], [3.5, "noop", ""], [0.3, "boss_hp", "0.2"], [0.4, "shot", "c1"], [0.4, "shot", "c2"], [0.5, "shot", "c3"]]
		for a in ["combo3a", "thrust"]:
			steps += [[0.2, "face_boss", ""], [0.1, "boss_attack", a], [0.5, "shot", "ca_" + a], [0.5, "shot", "cb_" + a], [0.5, "tap", "dodge"]]
		steps += [[1.5, "shot", "c9"], [0.3, "quit", ""]]
		seq = "b_x"
	elif seq == "fuse":
		# Gémeos: derruba o primeiro, vê a fusão e os golpes do Gémeo Fundido
		steps += [[0.4, "room", BOSS_ROOMS["gemeos"]], [0.2, "bplace", ""], [0.3, "bwalk", ""], [0.9, "release", "left"], [0.0, "release", "right"]]
		for i in 10: steps.append([0.35, "tap", "interact"])
		steps += [[1.0, "shot", "f0_twins"], [0.1, "boss_hp", "0"], [0.3, "shot", "f1"], [0.4, "shot", "f2"], [0.4, "shot", "f3"], [0.4, "shot", "f4"], [0.5, "shot", "f5_fused"]]
		for a in ["cut", "slam", "whirl", "charge"]:
			steps += [[0.2, "face_boss", ""], [0.1, "boss_attack", a], [0.5, "shot", "fa_" + a], [0.6, "shot", "fb_" + a], [0.5, "tap", "dodge"]]
		steps += [[0.3, "boss_hp", "0"], [1.0, "shot", "f9_dying"], [2.5, "shot", "f9_after"], [0.5, "quit", ""]]
		seq = "b_x"
	elif seq == "garg":
		# gárgula nova: voa, mergulha, arranha e não fica presa a levar
		steps = [[0.4, "room", "r1_sanct"], [0.1, "place", "12"], [0.2, "spawn", "gargoyle"], [0.6, "shot", "g1"], [0.5, "shot", "g2"]]
		for i in 12:
			steps += [[0.25, "tap", "attack"], [0.0, "elog", ""]]
		steps += [[0.4, "shot", "g3"], [0.6, "shot", "g4"], [0.3, "quit", ""]]
	elif seq == "enc":
		# inimigos refeitos: perto de cada um, deixa-o atacar e luta um pouco
		for rp in [["r1_crypt", "40"], ["r3_foundry", "80"], ["r2_wall", "48"], ["r4_roots", "50"], ["r6_nave", "50"], ["r7_bridge", "46"], ["r6_reliquary", "11"]]:
			steps += [[0.05, "room", rp[0]], [0.05, "place", rp[1]], [0.7, "shot", rp[0] + "_a"], [0.9, "shot", rp[0] + "_b"], [0.3, "tap", "attack"], [0.4, "tap", "attack"], [0.4, "shot", rp[0] + "_c"], [0.8, "shot", rp[0] + "_d"]]
		steps.append([0.3, "quit", ""])
		seq = "b_x"
	elif seq == "traps":
		for rp in [["r1_cemetery", "13"], ["r1_crypt", "29"], ["r2_wall", "36"], ["r2_armory", "21"], ["r3_foundry", "42"], ["r3_foundry", "54"]]:
			steps += [[0.05, "room", rp[0]], [0.05, "place", rp[1]], [0.6, "shot", rp[0] + "_a"], [0.7, "shot", rp[0] + "_b"], [0.6, "shot", rp[0] + "_c"]]
		steps.append([0.3, "quit", ""])
		seq = "b_x"
	elif seq == "sera":
		steps = [[0.05, "defeat", "aldric"], [0.4, "room", "r7_throne"], [0.1, "place", "40"], [0.2, "call", "awaken_seraphine"]]
		for i in 4: steps.append([0.5, "tap", "interact"])
		steps += [[1.5, "shot", "s01"], [0.1, "battacks", ""], [1.2, "shot", "s02"], [1.2, "shot", "s03"], [1.0, "boss_hp", "0.5"], [1.5, "shot", "s04"], [1.5, "shot", "s05"],
			[1.0, "boss_hp", "0.2"], [1.5, "shot", "s06"], [0.5, "boss_hp", "0.0"], [1.0, "shot", "s07"]]
		for i in 4: steps.append([0.6, "tap", "interact"])
		steps += [[4.0, "shot", "e1"], [8.0, "shot", "e2"], [10.0, "shot", "e3"], [12.0, "shot", "e4"], [0.3, "quit", ""]]
		seq = "b_x"
	elif seq == "objs":
		steps = [[0.4, "room", "r3_pits"], [0.1, "place", "25"], [0.5, "shot", "p1"], [0.8, "shot", "p2"], [0.1, "press", "right"], [0.35, "tap", "jump"], [0.6, "release", "right"], [0.6, "shot", "p3"], [0.8, "shot", "p4"],
			[0.3, "room", "r3_pits"], [0.1, "place", "89"], [0.4, "tap", "interact"], [0.5, "shot", "l1"],
			[0.3, "room", "r1_plaza"], [0.1, "place", "4"], [0.4, "tap", "interact"], [0.5, "shot", "d1"], [0.0, "give", "ember_1"], [0.0, "give", "ember_2"], [0.0, "give", "ember_3"], [0.0, "give", "ember_4"], [0.0, "give", "ember_5"],
			[0.3, "tap", "interact"], [1.2, "shot", "d2"], [0.3, "room", "r1_crypt"], [0.1, "place", "8"], [0.4, "tap", "interact"], [0.6, "shot", "s1"], [0.3, "quit", ""]]
		seq = "b_x"
	elif seq == "hero":
		# protagonista: salto, queda, aterragem, esquiva, dano e os golpes de cada arma (recortes à volta dela)
		steps = [[0.4, "room", "r1_sanct"], [0.1, "place", "12"], [0.6, "pshot", "h00_idle"],
			[0.0, "press", "jump"], [0.05, "pshot", "h01_jump"], [0.12, "pshot", "h02_rise"], [0.15, "pshot", "h03_apex"], [0.0, "release", "jump"], [0.2, "pshot", "h04_fall"],
			[0.25, "pshot", "h05_land"], [0.6, "tap", "dodge"], [0.08, "pshot", "h06_dodge"], [0.1, "pshot", "h07_dodge"], [0.6, "noop", ""]]
		for wpn in ["desperto", "malho", "alabarda", "navalhas", "espirito", "montante"]:
			steps += [[0.1, "weapon", wpn], [0.3, "tap", "attack"], [0.06, "pshot", "a_%s_1" % wpn], [0.08, "pshot", "a_%s_2" % wpn], [0.1, "pshot", "a_%s_3" % wpn],
				[0.12, "tap", "attack"], [0.1, "pshot", "a_%s_4" % wpn], [0.1, "pshot", "a_%s_5" % wpn], [0.8, "noop", ""]]
		steps += [[0.3, "quit", ""]]
	elif seq == "wk":
		steps = [[0.4, "room", "r2_battlement"], [0.1, "place", "40"], [6.0, "shot", "w1"], [0.1, "room", "r2_wall"], [0.1, "place", "12"], [6.0, "shot", "w2"], [0.3, "quit", ""]]
	elif seq == "trials":
		steps = [[0.05, "defeat", "caedmon"], [0.0, "defeat", "hilde"], [0.4, "room", "r1_sanct"], [0.1, "place", "19"], [0.4, "tap", "interact"], [0.8, "shot", "t1"],
			[0.1, "place", "7"], [0.3, "tap", "interact"], [0.6, "shot", "t2"], [0.3, "call", "start_echo:caedmon"], [1.0, "shot", "t3"], [0.5, "boss_hp", "0.0"], [4.0, "shot", "t4"], [2.0, "shot", "t5"], [0.3, "quit", ""]]
		seq = "b_x"
	elif seq == "aldecho":
		steps = [[0.4, "room", "r7_throne"], [0.2, "bplace", ""], [0.3, "bwalk", ""], [0.9, "release", "left"], [0.0, "release", "right"]]
		for i in 16: steps.append([0.4, "tap", "interact"])
		steps.append([0.2, "boss_hp", "0.3"])
		for e in ["echo_coveiro", "echo_automato", "echo_mariposa", "echo_sineiro", "echo_carpideira", "echo_custodio", "echo_seraphine"]:
			steps += [[0.3, "boss_attack", e], [1.4, "shot", e]]
		steps += [[0.3, "quit", ""]]
		seq = "b_x"
	elif seq == "dodge":
		steps = [[0.4, "room", "r1_trials"], [0.1, "place", "10"], [0.2, "call", "_trial_menu"], [0.6, "shot", "m1"], [0.1, "tap", "interact"], [0.2, "call", "start_dodge:2"], [0.0, "tap", "interact"]]
		for i in 12: steps.append([1.5, "shot", "d%02d" % i])
		steps += [[0.3, "quit", ""]]
		seq = "b_x"
	elif seq == "carp":
		steps = [[0.05, "defeat", "caedmon"], [0.0, "defeat", "hilde"], [0.0, "defeat", "elowen"], [0.0, "defeat", "corvin"], [0.0, "flag", "carp_due=1"], [0.4, "room", "r1_street"], [0.1, "place", "30"], [3.0, "shot", "c00"]]
		for i in 6: steps.append([0.5, "tap", "interact"])
		steps += [[1.0, "shot", "c01"], [0.1, "battacks", ""], [1.0, "boss_hp", "0.4"], [2.0, "shot", "c02"], [2.0, "shot", "c03"], [0.5, "boss_hp", "0.0"], [1.5, "shot", "c04"], [0.3, "quit", ""]]
		seq = "b_x"
	elif seq.begins_with("end"):
		steps = [[0.05, "defeat", "aldric"], [0.4, "room", "r7_throne"], [0.2, "call", "play_ending:" + seq], [5.0, "shot", "e1"], [9.0, "shot", "e2"], [10.0, "shot", "e3"], [12.0, "shot", "e4"], [0.3, "quit", ""]]
		seq = "b_x"
	elif seq == "look":
		for rp in [["r1_street", "12"], ["r1_cemetery", "20"], ["r2_wall", "20"], ["r2_armory", "15"], ["r3_foundry", "30"], ["r3_pits", "10"], ["r4_pond", "20"], ["r4_roots", "30"], ["r5_eaves", "20"], ["r5_belfry", "10"], ["r6_nave", "20"], ["r6_dome", "10"], ["r7_hall", "20"], ["r7_throne", "20"]]:
			steps += [[0.05, "room", rp[0]], [0.05, "place", rp[1]], [0.9, "shot", rp[0]]]
		steps.append([0.3, "quit", ""])
		seq = "b_x"
	elif seq.begins_with("bgshots_"):
		# fotografa as salas de uma região (bgshots_r1) para ver o fundo
		for rm in Data.rooms.keys():
			if String(rm).begins_with(seq.substr(8) + "_") or String(Data.rooms[rm].get("region", "")) == seq.substr(8):
				steps += [[0.05, "room", rm], [0.05, "place", "6"], [0.6, "shot", "bg_" + rm]]
		steps.append([0.3, "quit", ""])
		seq = "b_x"
	elif seq == "allrooms":
		# carrega todas as salas, anda um pouco e ataca: apanha erros de script em qualquer sala
		for rm in Data.rooms.keys():
			steps += [[0.05, "room", rm], [0.05, "place", "3"], [0.05, "press", "right"], [0.35, "tap", "attack"], [0.2, "release", "right"]]
		steps.append([0.3, "quit", ""])
		seq = "b_x"
	elif seq.begins_with("tt_"):
		# trailer: ataques escolhidos de um chefe, com a protagonista a lutar (tt_<chefe>)
		var id := seq.substr(3)
		var L: Dictionary = {"custodio": ["rays", "smite", "eclipse", "burst", "pillars"], "aldric": ["charge", "judgement", "echo_custodio", "echo_matilheira", "echo_carpideira", "overhead"],
			"corvin": ["dive", "spin", "fan", "_pattern"], "ozias": ["pillars", "orb", "shards", "sweep"], "seraphine": ["stoptime", "beams", "burst", "rewind"],
			"carpideira": ["scream", "tears", "_pattern"], "vael": ["pillars", "flail2", "_pattern"], "mariposa": ["_pattern", "dust", "gust"], "gemeos": ["maul", "dash", "sweep", "_pattern", "cut"], "coveiro": ["slam", "burrow", "sweep", "slam"], "caedmon": ["cut", "cut2a", "feint", "thrust", "bash", "volley"]}
		steps = []
		if id == "seraphine":
			steps += [[0.05, "defeat", "aldric"], [0.4, "room", "r7_throne"], [0.1, "place", "40"], [0.2, "call", "awaken_seraphine"]]
		elif id == "carpideira":
			steps += [[0.05, "defeat", "caedmon"], [0.0, "defeat", "hilde"], [0.0, "defeat", "elowen"], [0.0, "defeat", "corvin"], [0.0, "flag", "carp_due=1"], [0.4, "room", "r1_street"], [0.1, "place", "30"], [2.6, "release", "right"]]
		else:
			steps += [[0.4, "room", BOSS_ROOMS[id]], [0.2, "bplace", ""], [0.3, "bwalk", ""], [0.9, "release", "left"], [0.0, "release", "right"]]
		for i in 10: steps.append([0.35, "tap", "interact"])
		if id == "aldric":
			steps.append([0.1, "set_phase", "2"])
		for a in L.get(id, []):
			steps += [[0.2, "face_boss", ""], [0.2, "release_dirs", ""], [0.1, "boss_attack", a], [0.5, "tap", "attack"], [0.4, "tap", "dodge"], [0.5, "tap", "jump"], [0.4, "tap", "attack"], [0.4, "tap", "parry"]]
		steps.append([0.6, "quit", ""])
		seq = "b_x"
	elif seq.begins_with("st_"):
		# atordoar chefes seguidos: st_coveiro,hilde,gemeos
		steps = []
		for id in seq.substr(3).split(","):
			steps += [[0.4, "room", BOSS_ROOMS[id]], [0.2, "bplace", ""], [0.3, "bwalk", ""], [0.9, "release", "left"], [0.0, "release", "right"]]
			for i in 10: steps.append([0.35, "tap", "interact"])
			steps += [[0.3, "face_boss", ""], [0.1, "stun", ""], [2.9, "stun_light", ""], [1.2, "noop", ""]]
		steps.append([0.3, "quit", ""])
		seq = "b_x"
	elif seq.begins_with("hit_"):
		# o chefe ataca uma protagonista parada: regista o dano de cada ataque (hit_<chefe>)
		var id := seq.substr(4)
		steps = [[0.4, "room", BOSS_ROOMS[id]], [0.2, "bplace", ""], [0.3, "bwalk", ""], [0.9, "release", "left"], [0.0, "release", "right"]]
		for i in 10: steps.append([0.35, "tap", "interact"])
		steps.append([0.5, "music_id", ""])
		for i in 80: steps.append([0.07, "shot", "h%02d" % i])
		steps.append([0.1, "music_id", ""])
		steps.append([0.5, "quit", ""])
		seq = "h_x"
	elif seq.begins_with("pat_"):
		var id := seq.substr(4)
		steps = [[0.4, "room", BOSS_ROOMS[id]], [0.2, "bplace", ""], [0.3, "bwalk", ""], [0.9, "release", "left"], [0.0, "release", "right"]]
		for i in 16: steps.append([0.4, "tap", "interact"])
		steps += [[0.5, "boss_attack", "_pattern"], [1.1, "shot", "p1"], [0.8, "shot", "p2"], [0.8, "shot", "p3"], [0.25, "shot", "p4"], [0.25, "shot", "p5"], [0.25, "shot", "p6"], [0.3, "quit", ""]]
		seq = "b_x"
	elif seq == "wstyle":
		steps = [[0.1, "spell_on", ""], [0.4, "room", "r1_street"], [0.2, "tpos", "24,15"], [0.8, "release_dirs", ""]]
		for wid in ["navalhas", "malho", "alabarda", "montante"]:
			steps += [[0.1, "weapon", wid], [0.6, "release_dirs", ""]]
			for c in 3:
				steps.append([0.05, "tap", "attack"])
				for i in 6: steps.append([0.06, "shot", "%s_%d_%d" % [wid, c, i]])
		steps.append([0.3, "quit", ""])
		seq = "b_x"
	elif seq == "padui":
		steps = [[0.3, "room", "r1_street"], [0.2, "tpos", "26,15"], [0.1, "pad_on", ""], [0.8, "shot", "p1"], [0.2, "tap", "pause"], [0.6, "shot", "p2"], [0.3, "quit", ""]]
		seq = "b_x"
	elif seq == "wpn":
		# vídeo: as seis armas, uma a uma, contra inimigos no salão do trono
		steps = [[0.1, "spell_on", ""], [0.4, "room", "r7_throne"], [0.2, "place", "14"], [0.8, "release_dirs", ""]]
		for wid in ["desperto", "navalhas", "malho", "alabarda", "espirito", "montante"]:
			steps += [[0.1, "clear", ""], [0.1, "weapon", wid], [0.2, "spawn2", "husk:3"], [0.0, "spawn2", "sentinel:5"], [0.0, "spawn2", "crawler:7"], [0.9, "release_dirs", ""]]
			for c in 2:
				steps += [[0.1, "press", "right"], [0.2, "release_dirs", ""]]
				for i in 4: steps.append([0.2, "tap", "attack"])
				steps.append([0.5, "release_dirs", ""])
			steps += [[0.1, "tap", "jump"], [0.25, "tap", "attack"], [0.5, "tap", "attack"], [0.4, "press", "left"], [0.3, "release_dirs", ""], [0.1, "press", "right"], [0.15, "release_dirs", ""]]
			for i in 4: steps.append([0.2, "tap", "attack"])
			steps.append([0.8, "release_dirs", ""])
		steps.append([0.5, "quit", ""])
		seq = "b_x"
	elif seq == "fin":
		# vídeo: luta com o Rei Aldric até ao fim, a cena da Ione e o primeiro final
		steps = [[0.1, "spell_on", ""], [0.4, "room", "r7_throne"], [0.2, "bplace", ""], [0.3, "bwalk", ""], [0.9, "release", "left"], [0.0, "release", "right"]]
		for i in 10: steps.append([0.35, "tap", "interact"])
		for bar in 3:
			for i in 5:
				steps += [[0.15, "face_boss", ""], [0.3, "release_dirs", ""], [0.1, "tap", "attack"], [0.3, "tap", "attack"], [0.3, "tap", "attack"], [0.35, "tap", "dodge"], [0.4, "tap", "jump"], [0.25, "tap", "attack"], [0.3, "tap", "parry"]]
				if i == 2:
					steps.append([0.1, "tap", "spell"])
			steps.append([0.1, "boss_hp", "0.02"])
			for i in 3:
				steps += [[0.15, "face_boss", ""], [0.25, "release_dirs", ""], [0.1, "tap", "attack"], [0.3, "tap", "attack"]]
			steps.append([4.2, "release_dirs", ""])
		steps.append([0.3, "boss_kill", ""])
		steps.append([6.5, "release_dirs", ""])
		for i in 4: steps.append([1.8, "tap", "interact"])
		steps.append([1.5, "call", "final_talk"])
		for i in 3: steps.append([1.4, "tap", "interact"])
		steps.append([34.0, "quit", ""])
		seq = "b_x"
	elif seq == "spell":
		steps = [[0.3, "room", "r1_street"], [0.2, "place", "30"], [0.1, "spell_on", ""], [0.3, "tap", "spell"], [0.2, "shot", "s1"], [0.06, "shot", "s2"], [0.12, "shot", "s3"], [0.5, "tap", "spell"], [0.5, "tap", "spell"], [0.5, "tap", "spell"], [0.6, "shot", "s4"], [0.3, "quit", ""]]
		seq = "b_x"
	elif seq.begins_with("ts_"):
		# golpes da protagonista com capturas logo a seguir (efeitos de impacto)
		var id := seq.substr(3)
		steps = [[0.4, "room", BOSS_ROOMS[id]], [0.2, "bplace", ""], [0.3, "bwalk", ""], [0.9, "release", "left"], [0.0, "release", "right"]]
		for i in 8: steps.append([0.4, "tap", "interact"])
		for i in 6:
			steps += [[0.2, "face_boss", ""], [0.3, "release_dirs", ""], [0.1, "tap", "attack"], [0.06, "shot", "a%da" % i], [0.04, "shot", "a%db" % i], [0.05, "shot", "a%dc" % i], [0.2, "tap", "attack"], [0.06, "shot", "a%dd" % i], [0.05, "shot", "a%de" % i]]
		steps.append([0.3, "quit", ""])
		seq = "b_x"
	elif seq.begins_with("t_"):
		# trailer: luta a sério com o chefe (avança, golpeia, esquiva-se, salta, apara)
		var id := seq.substr(2)
		steps = [[0.4, "room", BOSS_ROOMS[id]], [0.2, "bplace", ""], [0.3, "bwalk", ""], [0.9, "release", "left"], [0.0, "release", "right"]]
		for i in 8: steps.append([0.4, "tap", "interact"])
		for i in 5:
			steps += [[0.2, "face_boss", ""], [0.35, "release_dirs", ""], [0.12, "tap", "attack"], [0.3, "tap", "attack"], [0.3, "tap", "attack"], [0.35, "tap", "dodge"], [0.4, "tap", "jump"], [0.25, "tap", "attack"], [0.3, "tap", "parry"]]
		steps.append([0.3, "quit", ""])
		seq = "b_x"
	elif seq == "bwalk_caedmon":
		steps = [[0.4, "room", "r2_watch"], [0.2, "bplace", ""], [0.3, "bwalk", ""], [0.9, "release", "left"]]
		for i in 7: steps.append([0.45, "tap", "interact"])
		steps.append([0.3, "dodge_away", ""])
		for i in 10: steps.append([0.1, "shot", "w%02d" % i])
		steps.append([0.2, "quit", ""])
		seq = "b_x"
	elif seq.begins_with("spam_"):
		# bater sem parar no chefe: tem de continuar a atacar (não pode ficar preso a levar)
		var bid := seq.substr(5)
		steps = [[0.4, "room", BOSS_ROOMS[bid]], [0.2, "bplace", ""], [0.3, "bwalk", ""], [0.9, "release", "left"], [0.0, "release", "right"], [1.8, "noop", ""]]
		for i in 7:
			steps.append([0.45, "tap", "interact"])
		steps.append([1.0, "noop", ""])
		for i in 40:
			steps.append([0.0, "near_boss", ""]); steps.append([0.2, "tap", "attack"]); steps.append([0.0, "blog", ""])
		steps.append([0.3, "quit", ""])
	elif seq.begins_with("b_"):
		steps = _boss_seq(seq.substr(2))
	match seq:
		"walk":
			steps = [[0.8, "shot", "01_start"], [0.1, "press", "right"], [1.2, "shot", "02_run"], [0.1, "tap", "jump"], [0.25, "shot", "03_jump"],
				[0.6, "tap", "attack"], [0.12, "shot", "04_attack"], [0.3, "release", "right"], [0.4, "tap", "dodge"], [0.1, "shot", "05_dodge"], [1.0, "shot", "06_end"]]
		"boss":
			steps = [[0.5, "warp", ""], [0.3, "press", "right"], [0.9, "release", "right"], [2.4, "shot", "b01_intro"],
				[0.6, "shot", "b02_fight"], [0.6, "boss_attack", "slam"], [0.5, "shot", "b03_slam_wind"], [0.4, "shot", "b04_slam"],
				[1.0, "boss_attack", "clods"], [0.8, "shot", "b05_clods"], [1.2, "boss_attack", "burrow"], [0.7, "shot", "b06_burrow"], [0.9, "shot", "b07_emerge"],
				[1.2, "boss_hp", "0.45"], [0.6, "shot", "b08_phase2"], [0.2, "parries", "4"], [0.5, "shot", "b09_dazed"],
				[0.3, "tap", "attack"], [0.1, "shot", "b10_attack"], [2.8, "boss_attack", "sweep"], [0.4, "shot", "b11_sweep"],
				[1.0, "boss_hp", "0.0"], [1.6, "shot", "b12_dead"], [1.0, "quit", ""]]
		"play":
			steps = [[0.5, "press", "right"]]
			for i in 24:
				if i % 3 == 0:
					steps.append([0.3, "press", "jump"]); steps.append([0.3, "release", "jump"])
				else:
					steps.append([0.35, "tap", "attack"])
				steps.append([0.25, "shot", "p%02d" % i])
			steps.append([0.2, "release", "right"])
		"fx":
			steps = [[0.5, "room", "r1_street"], [0.3, "spawn", "husk"], [0.1, "enemy_attack", "lunge"], [0.42, "shot", "f01_tell_white"],
				[0.25, "shot", "f02_lunge_act"], [0.8, "spawn", "sexton"], [0.1, "enemy_attack", "slam"], [0.5, "shot", "f03_tell_red"],
				[0.8, "tap", "attack"], [0.07, "shot", "f04_hit"], [0.05, "shot", "f05_hit2"], [0.6, "press", "right"], [0.05, "tap", "dodge"], [0.07, "shot", "f06_dodge_inv"],
				[0.12, "shot", "f07_dodge_end"], [0.1, "release", "right"], [0.4, "tap", "jump"], [0.08, "shot", "f08_jump"], [0.6, "shot", "f09_land"],
				[0.1, "kill", ""], [0.35, "shot", "f10_dissolve"], [0.5, "quit", ""]]
		"regions":
			# uma sala de cada região: confirma a pintura de fundo certa em cada uma
			steps = []
			for r in ["r1_street", "r2_gate", "r3_foundry", "r4_pond", "r5_stairs", "r6_nave", "r6_dome", "r7_hall", "r7_throne", "r1_crypt"]:
				steps.append([0.4, "room", r]); steps.append([0.2, "place", "10"]); steps.append([0.8, "shot", "rg_" + r])
			steps.append([0.2, "quit", ""])
		"r2":
			# inimigos das Muralhas: sentinela de escudo, besteiro e cão
			steps = [[0.4, "room", "r2_wall"], [0.2, "place", "6"], [0.2, "spawn2", "sentinel:5"], [0.05, "spawn2", "crossbow:12"], [0.05, "spawn2", "hound:-6"],
				[1.2, "shot", "e01"], [0.1, "tap", "attack"], [0.2, "shot", "e02_block"], [1.2, "shot", "e03"], [1.5, "shot", "e04"], [0.3, "quit", ""]]
		"r3":
			steps = [[0.4, "room", "r3_foundry"], [0.2, "place", "8"], [0.2, "spawn2", "thrall:5"], [0.05, "spawn2", "smelter:12"], [0.05, "spawn2", "slag:-5"],
				[1.4, "shot", "f01"], [1.4, "shot", "f02"], [1.4, "shot", "f03"], [0.3, "quit", ""]]
		"r4":
			steps = [[0.4, "room", "r4_pond"], [0.2, "place", "10"], [0.2, "spawn2", "thornmaid:3"], [0.05, "spawn2", "drowned:-2"], [0.05, "spawn2", "moth:6"],
				[0.8, "shot", "g01"], [1.2, "shot", "g02"], [1.2, "shot", "g03"], [0.3, "quit", ""]]
		"r5":
			steps = [[0.4, "room", "r5_eaves"], [0.2, "place", "10"], [0.2, "spawn2", "acolyte:6"], [0.05, "spawn2", "raven:-4"], [0.05, "spawn2", "raven:3"],
				[0.8, "shot", "t01"], [1.2, "shot", "t02"], [1.2, "shot", "t03"], [0.3, "quit", ""]]
		"r6":
			steps = [[0.4, "room", "r6_nave"], [0.2, "place", "10"], [0.2, "spawn2", "penitent:6"], [0.05, "spawn2", "vitrail:-5"], [0.05, "spawn2", "choir:3"],
				[0.8, "shot", "c01"], [1.2, "shot", "c02"], [1.2, "shot", "c03"], [0.3, "quit", ""]]
		"r7":
			steps = [[0.4, "room", "r7_hall"], [0.2, "place", "10"], [0.2, "spawn2", "royalguard:6"], [0.05, "spawn2", "torch:-6"], [0.05, "spawn2", "courtier:3"],
				[0.8, "shot", "p01"], [1.2, "shot", "p02"], [1.5, "shot", "p03"], [0.3, "quit", ""]]
		"big":
			# tamanho: rastejante (×1,45), cinzento e os gigantes ao lado da protagonista
			steps = [[0.4, "room", "r1_street"], [0.2, "place", "6"], [0.2, "spawn2", "husk:2"], [0.05, "spawn2", "crawler:4"], [0.05, "spawn2", "sexton:-3"], [0.05, "spawn2", "husk_big:9"],
				[0.5, "shot", "s01"], [0.6, "shot", "s02"], [0.3, "quit", ""]]
		"climb":
			# encosta a uma parede (sala r1_street, muro à direita) e trepa com cima
			steps = [[0.4, "room", "r1_street"], [0.2, "place", "16"], [0.1, "press", "right"], [0.4, "press", "up"], [0.25, "shot", "k01_climb"],
				[0.2, "shot", "k02_climb"], [0.8, "shot", "k03_top"], [0.1, "release", "up"], [0.1, "release", "right"], [0.3, "quit", ""]]
		"items":
			steps = [[0.4, "room", "r1_street"], [0.2, "place", "8"], [0.1, "give", "oil"], [0.1, "give", "incense"], [0.1, "use", "oil"], [0.1, "use", "incense"], [0.6, "shot", "i01_buffs"], [0.3, "quit", ""]]
		"rest":
			steps = [[0.4, "room", "r1_sanct"], [0.2, "place", "14"], [0.6, "tap", "interact"], [1.0, "shot", "a01_rest"], [0.1, "uiact", "0"], [1.0, "shot", "a02_inv"], [0.3, "quit", ""]]
		"walkers":
			steps = [[0.4, "room", "r1_street"], [0.2, "place", "4"], [0.2, "spawn2", "husk:12"], [0.05, "spawn2", "sexton:16"], [0.05, "spawn2", "hound:20"], [0.05, "spawn2", "sentinel:24"],
				[0.35, "shot", "w01"], [0.12, "shot", "w02"], [0.12, "shot", "w03"], [0.12, "shot", "w04"], [0.3, "quit", ""]]
		"walkers2":
			steps = [[0.4, "room", "r1_market"], [0.2, "place", "6"], [0.2, "spawn2", "torch:10"], [0.05, "spawn2", "smelter:14"], [0.05, "spawn2", "acolyte:18"],
				[0.05, "spawn2", "penitent:-8"], [0.05, "spawn2", "royalguard:-12"],
				[0.3, "shot", "x01"], [0.12, "shot", "x02"], [0.12, "shot", "x03"], [0.12, "shot", "x04"], [0.3, "quit", ""]]
		"npcs":
			# Maren nas Muralhas (dá a medalha), Teodoro na Estufa (escolhe ir ter com a irmã), os dois no Santuário
			steps = [[0.4, "room", "r2_gate"], [0.2, "place", "22"], [0.6, "shot", "m01_maren"], [0.1, "tap", "interact"], [2.0, "shot", "m02_maren_talk"],
				[0.1, "tap", "interact"], [0.4, "tap", "interact"], [0.4, "tap", "interact"], [0.6, "tap", "interact"], [0.8, "shot", "m03_after"],
				[0.3, "room", "r4_greenhouse"], [0.2, "place", "14"], [0.6, "shot", "m04_teodoro"], [0.1, "tap", "interact"], [2.0, "shot", "m05_teo_talk"],
				[0.1, "flag", "q_teodoro=3"], [0.3, "room", "r1_sanct"], [0.2, "place", "5"], [0.8, "shot", "m06_sanct"], [0.1, "tap", "interact"], [2.0, "shot", "m07_maren_shop"], [0.3, "quit", ""]]
		"npc":
			steps = [[0.5, "room", "r1_sanct"], [0.2, "place", "22"], [0.6, "shot", "n01_prompt"], [0.1, "tap", "interact"], [0.6, "shot", "n02_typing"],
				[1.8, "shot", "n03_line1"], [0.1, "tap", "interact"], [0.1, "tap", "interact"], [1.0, "shot", "n04_line2"],
				[0.1, "room", "r1_market"], [0.2, "place", "7"], [0.6, "shot", "n05_hrolf_prompt"], [0.1, "tap", "interact"], [2.0, "shot", "n06_hrolf"], [0.3, "quit", ""]]
		"fuzz":
			# 90 s de jogo ao acaso: corre, salta, ataca, esquiva, apara, cura e muda de sala
			var acts := ["left", "right", "jump", "attack", "dodge", "parry", "heal", "down", "up"]
			var rooms := ["r1_wake", "r1_street", "r1_plaza", "r1_market", "r1_cemetery", "r1_sanct", "r1_chapel", "r1_bridge", "r1_crypt", "r1_belfry", "r1_coveiro"]
			for i in 900:
				if i % 75 == 0:
					steps.append([0.05, "room", rooms[int(i / 75.0) % rooms.size()]])
				var a: String = acts[randi() % acts.size()]
				steps.append([randf_range(0.03, 0.15), "press", a])
				steps.append([randf_range(0.03, 0.2), "release", a])
		"ai":
			steps = [[0.3, "room", "r1_street"], [0.2, "place", "30"], [0.1, "spawn", "husk"], [0.05, "spawn2", "husk:-5"], [0.05, "spawn2", "crawler:6"], [0.05, "spawn2", "sexton:-8"]]
			for i in 12:
				steps.append([0.5, "elog", ""])
				if i == 4: steps.append([0.1, "press", "left"])
				if i == 6: steps.append([0.1, "release", "left"])
				if i % 3 == 2: steps.append([0.05, "tap", "attack"])
			steps.append([0.2, "shot", "ai_end"])
		"rooms":
			steps = [[0.6, "shot", "r_wake"], [0.1, "room", "r1_street"], [0.8, "shot", "r_street"], [0.1, "room", "r1_sanct"], [0.8, "shot", "r_sanct"],
				[0.1, "room", "r1_cemetery"], [0.8, "shot", "r_cemetery"], [0.1, "room", "r1_market"], [0.8, "shot", "r_market"], [0.5, "quit", ""]]
	steps.append([0.5, "quit", ""])

var _pf := {"n": 0, "proc": 0.0, "pmax": 0.0, "phys": 0.0, "fmax": 0.0}
func _process(delta: float) -> void:
	if seq == "perf":
		var pr := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		var ph := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		_pf["n"] += 1; _pf["proc"] += pr; _pf["phys"] += ph; _pf["pmax"] = maxf(_pf["pmax"], pr); _pf["fmax"] = maxf(_pf["fmax"], ph)
	if seq.begins_with("b_") and main.world and main.world.player:
		main.world.player.hp = main.world.player.max_hp   # no teste dos chefes a protagonista não morre
		main.world.player.iframes = maxf(main.world.player.iframes, 0.05)   # nem leva golpes que matam de uma vez
	if seq == "h_x" and main.world and main.world.player:
		var P = main.world.player
		if P.hp < P.max_hp:
			var bb = null
			for a in main.world.actors.get_children():
				if a.get("boss_id") != null: bb = a
			print("HIT ", P.max_hp - P.hp, " atk=", (bb.atk.get("name", "?") if bb and not bb.atk.is_empty() else "-"))
			P.hp = P.max_hp
	if idx >= steps.size():
		return
	t += delta
	var s: Array = steps[idx]
	if t < s[0]:
		return
	t = 0.0
	idx += 1
	var w = main.world
	if s[1] == "music_id":
		print("STREAM ", Audio.music_a.stream, " ", Audio.music_b.stream, " ", ResourceLoader.exists("res://audio/music/b_aldric.ogg"), " ", load("res://audio/music/b_aldric.ogg"))
		Audio.sfx("bell"); print("SFX playing ", Audio.players.any(func(q): return q.playing), " dev ", AudioServer.get_output_device(), " mix ", AudioServer.get_mix_rate())
		print("POS ", Audio.music_a.get_playback_position(), " ", Audio.music_b.get_playback_position(), " vols ", Audio.music_a.volume_db, " ", Audio.music_b.volume_db, " bus ", Audio.music_a.bus, " ", AudioServer.get_bus_index("Music"), " mute ", AudioServer.is_bus_mute(AudioServer.get_bus_index(Audio.music_a.bus)))
		print("MUSIC ", Audio.music_id, " playing=", Audio.music_a.playing, " ", Audio.music_b.playing, " vol=", AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")))
		return
	if s[1] == "pad_on":
		Settings.pad = true
		return
	if s[1] == "tpos":
		var xy := String(s[2]).split(",")
		main.world.player.pos = Vector2(float(xy[0]) * 20.0, float(xy[1]) * 20.0 - main.world.player.size.y); main.world.player.vel = Vector2.ZERO
		return
	if s[1] == "weapon":
		GameState.weapon_id = String(s[2])
		if not GameState.weapons.has(s[2]): GameState.weapons.append(String(s[2]))
		main.world.toast(Data.t("item_w_%s_name" % s[2]))
		main.world.audio.sfx("equip")
		return
	if s[1] == "clear":
		for a in main.world.actors.get_children():
			if a != main.world.player and a.has_method("on_hit") and not a.has_method("reflect"):
				a.queue_free()
		return
	if s[1] == "boss_kill":
		if main.world.boss and is_instance_valid(main.world.boss) and not main.world.boss.dead:
			main.world.boss.set("bar", 2); main.world.boss.hp = 0.0; main.world.boss.die()
		return
	if s[1] == "spell_on":
		GameState.abilities["spell"] = true; GameState.lume = 100.0
		print("lume ", GameState.lume)
		return
	match s[1]:
		"blog":
			if w.boss and is_instance_valid(w.boss):
				log_lines.append("t=%.1f boss atk=%s ph=%s stagger=%.2f hp=%d player_hp=%d" % [t, w.boss.atk.get("name", ""), w.boss.atk.get("phase", ""), w.boss.stagger, w.boss.hp, w.player.hp])
		"weapon":
			GameState.weapon_id = String(s[2])
		"pshot":
			var im3 := get_viewport().get_texture().get_image()
			var pl = w.player
			var sp3: Vector2 = w.get_viewport().get_canvas_transform() * Vector2(pl.cx, pl.bottom)
			var k3: float = float(im3.get_width()) / w.get_viewport().get_visible_rect().size.x
			sp3 *= k3
			var cw := int(im3.get_width() * 0.34); var chh := int(im3.get_height() * 0.5)
			var r3 := Rect2i(int(sp3.x) - cw / 2, int(sp3.y) - int(chh * 0.85), cw, chh).intersection(Rect2i(0, 0, im3.get_width(), im3.get_height()))
			if r3.size.x > 10 and r3.size.y > 10:
				im3.get_region(r3).save_png(shots_dir.path_join(s[2] + ".png"))
			log_lines.append("%s act=%s anim=%s" % [s[2], pl.action.get("type", ""), pl.anim_key])
		"bshot":
			# recorte à volta dos pés do chefe (para ver se desliza)
			var im2 := get_viewport().get_texture().get_image()
			var b2 = w.boss
			var sp: Vector2 = w.get_viewport().get_canvas_transform() * Vector2(b2.cx, b2.bottom)
			var ks: float = float(im2.get_width()) / w.get_viewport().get_visible_rect().size.x
			sp *= ks
			var r := Rect2i(int(sp.x) - 200, int(sp.y) - 170, 400, 200).intersection(Rect2i(0, 0, im2.get_width(), im2.get_height()))
			if r.size.x > 10 and r.size.y > 10:
				im2.get_region(r).save_png(shots_dir.path_join(s[2] + ".png"))
			log_lines.append("%s boss_x=%.1f vel=%.1f sx=%d sy=%d k=%.2f" % [s[2], b2.pos.x, b2.vel.x, int(sp.x), int(sp.y), ks])
		"shot":
			var img := get_viewport().get_texture().get_image()
			img.save_png(shots_dir.path_join(s[2] + ".png"))
			var p = w.player
			log_lines.append("%s: room=%s hp=%d pos=(%d,%d) ground=%s act=%s" % [s[2], w.room.id, p.hp, p.cx, p.bottom, p.on_ground, p.action.get("type", "")])
			for e in w.actors.get_children():
				if e.get("kind") != null and e.get("base") != null:
					log_lines.append("   en %s pos=(%d,%d) hp=%s ak=%s atk=%s vis=%s a=%.2f fade=%.2f" % [e.kind, e.position.x, e.position.y, str(e.get("hp")), e.anim_key, e.atk.get("name", ""), e.visible, e.modulate.a, e.fade])
			if w.boss and is_instance_valid(w.boss):
				log_lines.append("   active=%s intro=%s dlg=%s dead=%s dt=%.2f" % [w.boss_active, w.boss.get("intro"), w.hud.dialogue_open(), w.boss.dead, w.boss._death_t])
				log_lines.append("   boss hp=%d phase=%d atk=%s stagger=%.2f dazed=%s sheet=%s" % [w.boss.hp, w.boss.phase, w.boss.atk.get("name", ""), w.boss.stagger, w.boss.dazed, w.boss.sh["meta"]["name"]])
		"press":
			Input.action_press(s[2])
		"release":
			Input.action_release(s[2])
		"tap":
			var ev := InputEventAction.new(); ev.action = s[2]; ev.pressed = true
			Input.parse_input_event(ev)
			var ev2 := InputEventAction.new(); ev2.action = s[2]; ev2.pressed = false
			get_tree().create_timer(0.08).timeout.connect(func(): Input.parse_input_event(ev2))
			if false:
				Input.action_press(s[2])
		"warp":
			w.load_room("r1_coveiro", Vector2.INF)
			w.player.pos = Vector2(8 * 20, 15 * 20 - w.player.size.y)
		"room":
			w.load_room(s[2], Vector2.INF)
		"uiact":
			# carrega na opção n do menu aberto
			var top: Dictionary = UI.stack[-1]
			top["items"][int(s[2])]["action"].call()
		"give":
			GameState.give(String(s[2]))
		"use":
			UI._use({"world": w}, String(s[2]))
		"flag":
			var kv: PackedStringArray = String(s[2]).split("=")
			GameState.flags[kv[0]] = int(kv[1])
		"face_boss":
			if w.boss and is_instance_valid(w.boss):
				Input.action_press("right" if w.boss.cx > w.player.cx else "left")
		"release_dirs":
			Input.action_release("left"); Input.action_release("right")
		"dodge_away":
			# afasta a protagonista para o chefe ter de andar até ela
			w.player.pos.x = minf(w.room.size_px().x - 60, w.boss.cx + 260)
		"bplace":
			var tr: float = w.boss_trigger_x
			var tx2 := int(tr / 20.0) + (3 if w.boss_from_right else -3)
			w.player.pos = Vector2(tx2 * 20.0 + 4.0, w.room.floor_below(tx2 * 20.0 + 10.0, 200.0) - w.player.size.y)
			w.player.vel = Vector2.ZERO
		"bwalk":
			Input.action_press("left" if w.boss_from_right else "right")
		"battacks":
			# força os golpes um a um, espaçados, e regista o que aconteceu
			var b = w.boss
			var names: Array = b.K["attacks"].keys()
			var ins: Array = []
			for nm in names:
				if nm == "_repel": continue
				ins.append([1.6 if not ins.is_empty() else 0.2, "boss_attack", nm])
				ins.append([0.6, "shot", "a_" + nm])
			for i in ins.size():
				steps.insert(idx + i, ins[i])
		"set_phase":
			if w.boss and is_instance_valid(w.boss):
				w.boss.phase = int(s[2]); w.boss.set("bar", int(s[2]))
		"defeat":
			GameState.bosses[String(s[2])] = true
		"call":
			var parts := String(s[2]).split(":")
			if parts.size() > 1:
				w.call(parts[0], int(parts[1]) if parts[1].is_valid_int() else parts[1])
			else:
				w.call(parts[0])
		"forge_kit":
			GameState.abilities["forge"] = true; GameState.give("ash_steel", 3); GameState.ash = 5000
		"face_left":
			w.player.facing = -1
		"tpos":
			var xy: PackedStringArray = String(s[2]).split(",")
			w.player.pos = Vector2(float(xy[0]) * 20.0 + 4.0, float(xy[1]) * 20.0 - w.player.size.y)
			w.player.vel = Vector2.ZERO
		"abil":
			for a in String(s[2]).split(","):
				GameState.abilities[a] = true
		"perf":
			var nl := 0; var np := 0; var ni := 0
			var st: Array = [w]
			while not st.is_empty():
				var n = st.pop_back()
				if n is PointLight2D and n.visible: nl += 1
				if (n is GPUParticles2D or n is CPUParticles2D) and n.emitting: np += 1
				if n is CanvasItem and n.visible: ni += 1
				st.append_array(n.get_children())
			var nn: float = maxf(1.0, _pf["n"])
			log_lines.append("   avg proc=%.2f max=%.2f avg phys=%.2f max=%.2f over %d frames" % [_pf["proc"] / nn, _pf["pmax"], _pf["phys"] / nn, _pf["fmax"], _pf["n"]])
			_pf = {"n": 0, "proc": 0.0, "pmax": 0.0, "phys": 0.0, "fmax": 0.0}
			log_lines.append("perf %s fps=%d proc=%.2fms phys=%.2fms draws=%d items=%d lights=%d particles=%d prims=%d" % [s[2], Engine.get_frames_per_second(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), ni, nl, np, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
		"state":
			log_lines.append("STATE trn=%s act=%s ts=%s hitstop=%s tree_paused=%s" % [str(w.transition), str(w.player.action), str(Engine.time_scale), str(w.get("hitstop")), str(get_tree().paused)])
			for p in w.get_property_list():
				var nm0: String = p["name"]
				if p["type"] in [TYPE_FLOAT, TYPE_INT] and w.get(nm0) != 0 and w.get(nm0) != null: log_lines.append("  w.%s=%s" % [nm0, str(w.get(nm0))])
			for p in w.get_property_list():
				var nm: String = p["name"]
				if p["type"] == TYPE_BOOL and w.get(nm) == true: log_lines.append("  w." + nm)
			for p in w.player.get_property_list():
				var nm2: String = p["name"]
				if p["type"] == TYPE_BOOL and w.player.get(nm2) == true: log_lines.append("  p." + nm2)
		"feet":
			# recorte ampliado aos pés da heroína (para ver se flutua)
			var img := get_viewport().get_texture().get_image()
			var xf: Transform2D = w.player.get_viewport().get_screen_transform() * w.player.get_global_transform_with_canvas()
			var sp: Vector2 = xf * (Vector2(w.player.cx, w.player.bottom) - w.player.global_position)
			var rr := Rect2i(int(sp.x) - 60, int(sp.y) - 70, 120, 90).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
			var c := img.get_region(rr); c.resize(rr.size.x * 3, rr.size.y * 3, Image.INTERPOLATE_NEAREST)
			c.save_png(shots_dir + "/" + String(s[2]) + ".png")
		"iframes":
			w.player.iframes = 999.0
		"noiframes":
			w.player.iframes = 0.0
		"poslog":
			var mvs := ""
			for m in w.room.movers: mvs += "%.1f " % m["r"].position.x
			log_lines.append("%s room=%s pos=(%.1f,%.1f) vx=%.1f vy=%d ground=%s anim=%s safe=%s hp=%d movers=%s" % [s[2], w.room.id, w.player.cx, w.player.bottom, w.player.vel.x, w.player.vel.y, w.player.on_ground, w.player.anim_key, str(w.player.get("lava_safe")), w.player.hp, mvs])
		"gv":
			# dispara um efeito: "tipo,modo,dx,dur" à frente da protagonista
			var a2: PackedStringArray = String(s[2]).split(",")
			var pp := Vector2(w.player.cx + float(a2[2]), w.player.bottom)
			w.fx.gvfx(a2[0], {"pos": pp if not a2[0] in ["charge"] and a2[1] != "jet" else pp - Vector2(0, 30), "mode": a2[1], "dir": 1.0, "dur": float(a2[3]), "w": 24.0, "h": 120.0, "power": 1.5})
		"near_altar":
			for it in w.interactables:
				if it["t"] == "altar":
					w.player.pos = Vector2(it["p"].x - w.player.size.x / 2.0 + 3.0, it["p"].y - w.player.size.y)
		"met_hrolf":
			GameState.flags["q_hrolf"] = 1
		"talk":
			for n in w.npcs:
				if is_instance_valid(n) and String(n.get("nid")) == s[2]:
					n.interact()
		"blade_log":
			log_lines.append("blade=%d ash=%d steel=%d broken=%s" % [GameState.blade, GameState.ash, GameState.count("ash_steel"), str(GameState.broken)])
		"ui_lit_altars":
			for rid in Data.rooms:
				for e in Data.rooms[rid]["ents"]:
					if e.get("t", "") == "altar": GameState.flags["altar_" + String(e["id"])] = true
			for wid in ["navalhas", "malho", "alabarda", "espirito", "montante"]:
				if not wid in GameState.weapons: GameState.weapons.append(wid)
			for it in ["oil", "incense", "salt", "feather", "letter_1", "ossuary_key", "lost_bell", "chalice"]:
				GameState.give(it)
			for r in ["r_rosary", "r_amber", "r_lantern"]:
				if not r in GameState.relics: GameState.relics.append(r)
		"ui_travel":
			var lit := []
			for rid in Data.rooms:
				for e in Data.rooms[rid]["ents"]:
					if e.get("t", "") == "altar": lit.append({"room": rid, "e": e})
			UI._open_travel(w, lit)
		"ui_closeall":
			UI.close_all(); w.get_tree().paused = false
		"ui_pause":
			UI.open_pause(w)
		"ui_inv":
			UI.open_inventory(w, String(s[2]))
		"drop_top":
			w.player.pos = Vector2(47.5 * 20.0, 2.0 * 20.0)
			w.player.vel = Vector2.ZERO
		"state":
			var gate := false
			for d in w.doors:
				if String(d.get("open", "")) == "bossgate": gate = d["shut"]
			print("STATE ", s[2], " pos=", w.player.pos, " chao=", w.player.on_ground, " boss_ativo=", w.boss_active, " porta_fechada=", gate, " preso_na_porta=", w._player_in_door(w.doors[0]) if not w.doors.is_empty() else false)
		"place":
			var tx := int(s[2])
			w.player.pos = Vector2(tx * 20.0 + 4.0, w.room.floor_below(tx * 20.0 + 10.0, 100.0) - w.player.size.y)
			w.player.vel = Vector2.ZERO
			w.player.facing = 1
		"spawn":
			var en = load("res://scripts/enemy.gd").new()
			en.world = w
			en.setup(s[2], int(w.player.cx / 20.0) + 3, int(w.player.bottom / 20.0) - 1)
			w.actors.add_child(en)
			last_enemy = en
		"enemy_attack":
			if is_instance_valid(last_enemy):
				last_enemy.aggro = true; last_enemy.facing = -1 if last_enemy.cx > w.player.cx else 1
				last_enemy.atk = {}; last_enemy.attack(s[2])
		"spawn2":
			var pr: PackedStringArray = String(s[2]).split(":")
			var en2 = load("res://scripts/enemy.gd").new()
			en2.world = w
			en2.setup(pr[0], int(w.player.cx / 20.0) + int(pr[1]), int(w.player.bottom / 20.0) - 1)
			w.actors.add_child(en2)
		"elog":
			var line := "t=%.1f P(%d)" % [Time.get_ticks_msec() / 1000.0, w.player.cx]
			for a in w.actors.get_children():
				if a != w.player and a.has_method("on_parried"):
					line += " %s(%d,%s,%s)" % [a.kind, a.cx, a.atk.get("name", "-"), "A" if a.aggro else "p"]
			log_lines.append(line)
		"kill":
			for a in w.actors.get_children():
				if a != w.player and a.has_method("die") and not a.dead:
					a.die()
		"boss_attack":
			if w.boss and is_instance_valid(w.boss) and not w.boss.dead:
				var bb = w.boss
				# os gémeos: o golpe pode ser do irmão
				if not bb.K["attacks"].has(s[2]) and "partner" in bb and bb.partner != null and is_instance_valid(bb.partner) and bb.partner.K["attacks"].has(s[2]):
					bb = bb.partner
				bb.atk = {}; bb.stagger = 0; bb.face(); bb.attack(s[2])
		"boss_hp":
			if w.boss and is_instance_valid(w.boss):
				w.boss.hp = w.boss.max_hp * float(s[2])
				if float(s[2]) <= 0.0:
					w.boss.die()
		"stun", "stun_light":
			if w.boss and is_instance_valid(w.boss) and not w.boss.dead:
				w.boss.atk = {}; w.boss.dazed = s[1] == "stun"; w.boss.do_stagger(2.4 if s[1] == "stun" else 0.8, true)
		"riposte_ready":
			w.player.riposte_t = 0.9
		"near_boss":
			if w.boss and is_instance_valid(w.boss):
				var sd := -1.0 if w.player.cx < w.boss.cx else 1.0
				var gap := 14.0 if str(s[2]) == "" else float(s[2])
				w.player.pos.x = w.boss.cx + sd * (w.boss.size.x * 0.5 + gap) - w.player.size.x * 0.5
				w.player.facing = int(-sd)
		"noop":
			pass
		"plog":
			log_lines.append("PLOG %s hp=%d parries=%d lock=%.2f whiffs=%d" % [s[2], w.player.hp, w.player.parries_done, w.player.parry_lock, w.player._whiffs])
		"pdbg":
			var bb = w.boss
			log_lines.append("DBG atk=%s ph=%s t=%.2f dx=%.1f bface=%d pif=%.2f boxes=%d pact=%s" % [bb.atk.get("name", "-"), bb.atk.get("phase", "-"), bb.atk.get("t", 0.0), w.player.cx - bb.cx, bb.facing, w.player.iframes, bb.attack_boxes.size(), w.player.action.get("type", "")])
		"ptest":
			var p = w.player
			p.iframes = 0.0; p.action = {}; p.pending_hit = {}
			p._start_parry()
			var hp0: float = p.hp
			p.receive({"rect": Rect2(w.boss.cx - 10, p.pos.y, 20, 20), "dmg": 18.0, "id": 999000 + randi() % 1000, "parryable": true, "knock": 170.0, "src": w.boss})
			log_lines.append("PTEST %s facing=%d boss_side=%d parried=%s hp %d -> %d" % [s[2], p.facing, signi(int(w.boss.cx - p.cx)), str(p.action.get("success", false)), hp0, p.hp])
		"face":
			var sd: int = 1 if w.boss.cx > w.player.cx else -1
			w.player.facing = sd if s[2] == "front" else -sd
		"begin_intro":
			w.begin_intro()
		"bcool":
			w.boss.atk = {}; w.boss.cool = float(s[2])
		"heal":
			w.player.hp = w.player.max_hp; GameState.hp = GameState.max_hp
		"parries":
			for i in int(s[2]):
				w.boss.t += 0.5
				w.boss.on_parried()
		"quit":
			var f := FileAccess.open(shots_dir.path_join("log.txt"), FileAccess.WRITE)
			f.store_string("\n".join(log_lines))
			get_tree().quit()
