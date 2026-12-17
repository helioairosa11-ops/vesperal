extends RefCounted
## Arsenal (porte de js/data/weapons.js): cada arma tem a sua classe de golpes, ritmo, dano, sons e alcance.
## Tempos em segundos (antecipação / golpe / recuperação); "next" encadeia o combo; "multi" = golpes dentro do mesmo movimento.

const MOVES := {
	"espada": {
		"l1": {"wind": 0.08, "act": 0.1, "rec": 0.2, "mult": 1.0, "lunge": 110.0, "knock": 150.0, "next": "l2"},
		"l2": {"wind": 0.07, "act": 0.1, "rec": 0.22, "mult": 1.0, "lunge": 100.0, "knock": 150.0, "next": "l3"},
		"l3": {"wind": 0.16, "act": 0.12, "rec": 0.32, "mult": 1.4, "lunge": 170.0, "knock": 260.0, "hitstop": 0.075},
	},
	"facas": {
		"l1": {"wind": 0.035, "act": 0.06, "rec": 0.12, "mult": 0.55, "lunge": 90.0, "knock": 80.0, "next": "l2"},
		"l2": {"wind": 0.035, "act": 0.06, "rec": 0.12, "mult": 0.55, "lunge": 90.0, "knock": 80.0, "next": "l3"},
		"l3": {"wind": 0.035, "act": 0.06, "rec": 0.12, "mult": 0.6, "lunge": 90.0, "knock": 90.0, "next": "l4"},
		"l4": {"wind": 0.08, "act": 0.12, "rec": 0.24, "mult": 0.9, "lunge": 150.0, "knock": 200.0, "hitstop": 0.06, "multi": 2},
		"air": {"wind": 0.03, "act": 0.07, "rec": 0.12, "mult": 0.55, "knock": 80.0, "next": "air2"},
		"air2": {"wind": 0.03, "act": 0.07, "rec": 0.14, "mult": 0.55, "knock": 80.0},
		"riposte": {"wind": 0.04, "act": 0.14, "rec": 0.26, "mult": 1.6, "knock": 260.0, "hitstop": 0.12, "lunge": 280.0, "multi": 3, "kind": "riposte"},
	},
	"malho": {
		"l1": {"wind": 0.26, "act": 0.14, "rec": 0.36, "mult": 1.0, "lunge": 90.0, "knock": 300.0, "hitstop": 0.09, "next": "l2"},
		"l2": {"wind": 0.22, "act": 0.14, "rec": 0.42, "mult": 1.1, "lunge": 90.0, "knock": 320.0, "hitstop": 0.1, "shock": true},
		"air": {"wind": 0.12, "act": 0.14, "rec": 0.24, "mult": 1.0, "knock": 260.0},
		"riposte": {"wind": 0.08, "act": 0.14, "rec": 0.36, "mult": 2.4, "knock": 380.0, "hitstop": 0.18, "lunge": 160.0, "kind": "riposte"},
	},
	"haste": {
		"l1": {"wind": 0.12, "act": 0.1, "rec": 0.24, "mult": 1.0, "lunge": 120.0, "knock": 180.0, "next": "l2"},
		"l2": {"wind": 0.14, "act": 0.12, "rec": 0.28, "mult": 1.05, "lunge": 80.0, "knock": 200.0, "next": "l3"},
		"l3": {"wind": 0.2, "act": 0.12, "rec": 0.34, "mult": 1.4, "lunge": 140.0, "knock": 280.0, "hitstop": 0.08},
		"air": {"wind": 0.08, "act": 0.12, "rec": 0.2, "mult": 1.0, "knock": 150.0},
	},
	"espirito": {
		"l1": {"wind": 0.08, "act": 0.11, "rec": 0.22, "mult": 0.95, "lunge": 100.0, "knock": 140.0, "next": "l2"},
		"l2": {"wind": 0.07, "act": 0.12, "rec": 0.22, "mult": 0.95, "lunge": 80.0, "knock": 140.0, "next": "l3"},
		"l3": {"wind": 0.14, "act": 0.12, "rec": 0.34, "mult": 1.2, "lunge": 120.0, "knock": 200.0, "hitstop": 0.06, "wave": true},
	},
	"montante": {
		"l1": {"wind": 0.26, "act": 0.15, "rec": 0.36, "mult": 1.0, "lunge": 120.0, "knock": 280.0, "hitstop": 0.09, "next": "l2"},
		"l2": {"wind": 0.22, "act": 0.15, "rec": 0.38, "mult": 1.0, "lunge": 110.0, "knock": 280.0, "hitstop": 0.09, "next": "l3"},
		"l3": {"wind": 0.34, "act": 0.16, "rec": 0.5, "mult": 1.5, "lunge": 180.0, "knock": 380.0, "hitstop": 0.13},
		"air": {"wind": 0.12, "act": 0.15, "rec": 0.24, "mult": 1.0, "knock": 240.0},
		"riposte": {"wind": 0.08, "act": 0.15, "rec": 0.36, "mult": 2.6, "knock": 400.0, "hitstop": 0.18, "lunge": 180.0, "kind": "riposte"},
	},
}

## dmg = multiplicador sobre o dano base; reach = alcance da caixa do golpe; sfx = [golpe, golpe forte]
## sprite: grip (ox, oy) em píxeis da imagem, 4 píxeis por unidade do mundo; dual = duas lâminas
const W := {
	"desperto": {"cls": "espada", "dmg": 1.0, "reach": 1.0, "sfx": ["swing", "swing_heavy"], "mat": "blade", "ox": 20.4, "oy": 16.4},
	"navalhas": {"cls": "facas", "dmg": 0.74, "reach": 0.75, "sfx": ["swing_light", "swing"], "mat": "blade", "dual": true, "ox": 17.2, "oy": 13.2},
	"malho": {"cls": "malho", "dmg": 1.85, "reach": 1.1, "sfx": ["swing_heavy", "swing_heavy"], "mat": "blunt", "armor_break": true, "ox": 19.6, "oy": 20.4},
	"alabarda": {"cls": "haste", "dmg": 1.15, "reach": 1.55, "sfx": ["swing", "swing_heavy"], "mat": "blade", "long": true, "ox": 24.0, "oy": 19.6},
	"espirito": {"cls": "espirito", "dmg": 1.0, "reach": 1.1, "sfx": ["spirit_swing", "spirit_swing"], "mat": "spirit", "spirit": true, "ox": 18.8, "oy": 16.4},
	"montante": {"cls": "montante", "dmg": 1.95, "reach": 1.45, "sfx": ["swing_heavy", "swing_royal"], "mat": "blade", "armor_break": true, "ox": 22.8, "oy": 22.0},
}

static func def(id: String) -> Dictionary:
	return W.get(id, W["desperto"])

## o golpe nm desta arma: os tempos da classe por cima dos da espada do Godot (caixa e animação vêm de lá)
static func move(id: String, nm: String, base: Dictionary) -> Dictionary:
	if id == "desperto" or not W.has(id):
		return base.get(nm, base["l1"])
	var cls: Dictionary = MOVES.get(def(id)["cls"], {})
	var b: Dictionary = base.get(nm, base.get("l3", {})).duplicate()
	if cls.has(nm):
		b.merge(cls[nm], true)
		if not cls[nm].has("next"):
			b.erase("next")
	return b

## natureza dos inimigos (js/data/weapons.js VS.NATURE): muda o dano de cada arma
const NATURE := {
	"crawler": {"agile": true}, "wisp": {"spectral": true}, "sentinel": {"armored": true}, "hound": {"agile": true},
	"thrall": {"armored": true}, "slag": {"armored": true}, "moth": {"agile": true, "flying": true}, "gargoyle": {"armored": true, "flying": true},
	"raven": {"agile": true, "flying": true}, "vitrail": {"spectral": true, "flying": true}, "choir": {"spectral": true, "flying": true},
	"royalguard": {"armored": true}, "courtier": {"spectral": true, "flying": true},
	"matilheira": {"agile": true}, "caedmon": {"armored": true}, "automato": {"armored": true}, "mariposa": {"flying": true, "agile": true},
	"elowen": {"spectral": true}, "corvin": {"agile": true}, "vael": {"spectral": true}, "ozias": {"flying": true},
	"gemeo_a": {"armored": true}, "gemeo_b": {"armored": true}, "aldric": {"armored": true}, "seraphine": {"spectral": true, "flying": true},
}

## multiplicador do golpe da arma wid contra o alvo (VS.weaponVs)
static func vs(wid: String, target) -> float:
	var w: Dictionary = def(wid)
	var key: String = String(target.get("boss_id")) if target.get("boss_id") != null and String(target.get("boss_id")) != "" else String(target.get("base"))
	var t: Dictionary = NATURE.get(key, {})
	var k := 1.0
	if t.get("spectral", false):
		k *= 1.7 if w.get("spirit", false) else 0.75
	if t.get("armored", false):
		k *= 1.45 if w.get("armor_break", false) else (0.6 if w["cls"] == "facas" else (0.75 if w.get("spirit", false) else 1.0))
	if t.get("agile", false) and w["cls"] == "facas":
		k *= 1.35
	if t.get("flying", false) and w.get("long", false):
		k *= 1.2
	return k

## como cada classe se mexe (sem desenhos novos: pose da folha + arco próprio da arma + peso no corpo)
## anim = pose da folha hero2_espada; arc = ângulo da arma do início ao fim do golpe (graus, 0 = em frente, -90 = para cima);
## lean = inclinação do corpo [antecipação, golpe]; drop = agachar na antecipação; ext = estocada (unidades);
## ghost = rasto de imagens; fx = efeito ao golpear
const STYLE := {
	"facas": {
		"l1": {"anim": "l1", "arc": [-8.0, 4.0], "ext": 10.0, "lean": [-2.0, 8.0], "ghost": true, "fx": "stab"},
		"l2": {"anim": "l2", "arc": [60.0, -50.0], "lean": [4.0, -4.0], "ghost": true, "fx": "cut"},
		"l3": {"anim": "up", "arc": [-110.0, 30.0], "lean": [-4.0, 6.0], "ghost": true, "fx": "cut"},
		"l4": {"anim": "riposte", "arc": [-180.0, 540.0], "lean": [0.0, 12.0], "ghost": true, "fx": "spin"},
		"air": {"anim": "air", "arc": [-70.0, 70.0], "ghost": true, "fx": "cut"},
		"air2": {"anim": "air2", "arc": [70.0, -70.0], "ghost": true, "fx": "cut"},
		"riposte": {"anim": "riposte", "arc": [-180.0, 900.0], "lean": [0.0, 14.0], "ghost": true, "fx": "spin"},
	},
	"malho": {
		"l1": {"anim": "heavy", "arc": [-165.0, 75.0], "lean": [-12.0, 16.0], "drop": 3.0, "fx": "slam"},
		"l2": {"anim": "l3", "arc": [110.0, -95.0], "lean": [8.0, -10.0], "drop": 2.0, "fx": "swing"},
		"air": {"anim": "down", "arc": [-130.0, 95.0], "lean": [-6.0, 14.0], "fx": "swing"},
		"riposte": {"anim": "heavy", "arc": [-170.0, 80.0], "lean": [-14.0, 18.0], "drop": 4.0, "fx": "slam"},
	},
	"haste": {
		"l1": {"anim": "l1", "arc": [0.0, 0.0], "ext": 16.0, "lean": [-3.0, 9.0], "fx": "stab"},
		"l2": {"anim": "l2", "arc": [-45.0, 60.0], "lean": [-4.0, 6.0], "fx": "swing"},
		"l3": {"anim": "heavy", "arc": [-150.0, 35.0], "lean": [-8.0, 12.0], "drop": 2.0, "fx": "slam"},
		"air": {"anim": "air", "arc": [35.0, 35.0], "ext": 12.0, "fx": "stab"},
	},
	"montante": {
		"l1": {"anim": "l1", "arc": [-130.0, 50.0], "lean": [-8.0, 10.0], "drop": 2.0, "fx": "swing"},
		"l2": {"anim": "l2", "arc": [50.0, -120.0], "lean": [6.0, -8.0], "drop": 2.0, "fx": "swing"},
		"l3": {"anim": "heavy", "arc": [-175.0, 70.0], "lean": [-14.0, 16.0], "drop": 4.0, "fx": "slam"},
		"air": {"anim": "down", "arc": [-120.0, 80.0], "lean": [-4.0, 10.0], "fx": "swing"},
		"riposte": {"anim": "heavy", "arc": [-175.0, 80.0], "lean": [-14.0, 18.0], "drop": 4.0, "fx": "slam"},
	},
	"espirito": {
		"l1": {"anim": "l1", "arc": [-100.0, 45.0], "lean": [-3.0, 5.0], "fx": "spirit"},
		"l2": {"anim": "l2", "arc": [45.0, -95.0], "lean": [3.0, -4.0], "fx": "spirit"},
		"l3": {"anim": "l3", "arc": [-160.0, 60.0], "lean": [-6.0, 9.0], "fx": "spirit"},
		"air": {"anim": "air", "arc": [-90.0, 70.0], "fx": "spirit"},
		"air2": {"anim": "air2", "arc": [70.0, -90.0], "fx": "spirit"},
	},
}

## ------------------------------------------------------------------ moveset de cada arma (keyframes + tweening)
## Cada golpe tem keyframes por fase (wind / act / rec). Cada key = [k (0..1 na fase), ângulo da arma, ângulo da 2.ª arma
## (navalhas), inclinação do corpo (graus), agachar (px), estocada (px), easing até esta key].
## Entre keys o ângulo é interpolado com easing (como um Tween): é isto que dá fluidez ao golpe.
## Ângulos: 0 = em frente, -90 = para cima, 90 = para baixo, 180 = para trás.
const KEYS := {
	"facas": {
		# estocada rápida da mão da frente; a de trás fica em guarda
		"l1": {"wind": [[0, 30, 50, 0, 0, 0], [1, -15, 60, -3, 0, -3, "o"]], "act": [[0, -15], [1, 2, 45, 9, 0, 13, "expo"]], "rec": [[0, 2, 45, 9, 0, 13], [1, 30, 50, 0, 0, 0, "back"]]},
		# estocada da mão de trás (a outra navalha)
		"l2": {"wind": [[0, 30, 50, 0, 0, 0], [1, 55, -25, 3, 0, 0, "o"]], "act": [[0, 55, -25], [1, 45, 8, 8, 0, 6, "expo"]], "rec": [[0, 45, 8, 8, 0, 6], [1, 30, 50, 0, 0, 0, "back"]]},
		# corte em X com as duas
		"l3": {"wind": [[0, 30, 50, 0, 0, 0], [1, -125, -100, -5, 1, 0, "o"]], "act": [[0, -125, -100], [1, 65, 85, 9, 0, 0, "expo"]], "rec": [[0, 65, 85, 9, 0, 0], [1, 30, 50, 0, 0, 0, "back"]]},
		# rodopio com as duas lâminas
		"l4": {"wind": [[0, 30, 50, 0, 2, 0], [1, -170, 10, -2, 2, 0, "o"]], "act": [[0, -170, 10], [1, 550, 730, 12, 0, 0, "o"]], "rec": [[0, 550, 730, 12, 0, 0], [1, 390, 410, 0, 0, 0, "io"]]},
		"air": {"wind": [[0, 30, 50], [1, -80, -60, 0, 0, 0, "o"]], "act": [[0, -80, -60], [1, 75, 95, 0, 0, 0, "expo"]], "rec": [[0, 75, 95], [1, 40, 50, 0, 0, 0, "io"]]},
		"air2": {"wind": [[0, 40, 50], [1, 80, 100, 0, 0, 0, "o"]], "act": [[0, 80, 100], [1, -75, -55, 0, 0, 0, "expo"]], "rec": [[0, -75, -55], [1, 40, 50, 0, 0, 0, "io"]]},
		"riposte": {"wind": [[0, 30, 50, 0, 2, 0], [1, -180, 0, 0, 2, 0, "o"]], "act": [[0, -180, 0], [1, 900, 1080, 14, 0, 0, "o"]], "rec": [[0, 900, 1080, 14, 0, 0], [1, 750, 770, 0, 0, 0, "io"]]},
		"parry": [[0, 30, 50, 0, 0, 0], [0.22, -55, -125, -4, 2, 0, "expo"], [1, -50, -130, -3, 2, 0, "io"]],
	},
	"malho": {
		# levanta o martelo, segura lá em cima, e esmaga a acelerar (peso)
		"l1": {"wind": [[0, 40, 0, 0, 0, 0], [0.75, -160, 0, -12, 3, 0, "o"], [1, -172, 0, -14, 3, 0, "io"]], "act": [[0, -172, 0, -14, 3], [1, 82, 0, 16, 0, 0, "expo_in"]], "rec": [[0, 82, 0, 16, 0, 0], [0.55, 80, 0, 13, 0, 0, "o"], [1, 40, 0, 0, 0, 0, "io"]]},
		# arranca de baixo para cima (de trás, rente ao chão)
		"l2": {"wind": [[0, 40, 0, 0, 0, 0], [1, 135, 0, 8, 2, 0, "o"]], "act": [[0, 135, 0, 8, 2], [1, -105, 0, -11, 0, 0, "expo"]], "rec": [[0, -105, 0, -11, 0, 0], [1, 40, 0, 0, 0, 0, "back"]]},
		"air": {"wind": [[0, 40], [1, -140, 0, -6, 0, 0, "o"]], "act": [[0, -140, 0, -6], [1, 100, 0, 14, 0, 0, "expo_in"]], "rec": [[0, 100, 0, 14], [1, 40, 0, 0, 0, 0, "io"]]},
		"riposte": {"wind": [[0, 40, 0, 0, 0, 0], [1, -178, 0, -15, 4, 0, "o"]], "act": [[0, -178, 0, -15, 4], [1, 88, 0, 18, 0, 0, "expo_in"]], "rec": [[0, 88, 0, 18, 0, 0], [0.6, 86, 0, 15, 0, 0, "o"], [1, 40, 0, 0, 0, 0, "io"]]},
		# o cabo deitado à frente, a aparar com as duas mãos
		"parry": [[0, 40, 0, 0, 0, 0], [0.22, -8, 0, -5, 3, 0, "expo"], [1, -12, 0, -4, 3, 0, "io"]],
	},
	"haste": {
		# estocada longa
		"l1": {"wind": [[0, 30, 0, 0, 0, 0], [1, 4, 0, -4, 0, -7, "o"]], "act": [[0, 4, 0, -4, 0, -7], [1, 0, 0, 9, 0, 20, "expo"]], "rec": [[0, 0, 0, 9, 0, 20], [1, 30, 0, 0, 0, 0, "io"]]},
		# varrida larga à altura do peito
		"l2": {"wind": [[0, 30, 0, 0, 0, 0], [1, -70, 0, -6, 1, 0, "o"]], "act": [[0, -70, 0, -6, 1], [1, 72, 0, 8, 0, 4, "expo"]], "rec": [[0, 72, 0, 8, 0, 4], [1, 30, 0, 0, 0, 0, "back"]]},
		# corte de cima com a lâmina do machado
		"l3": {"wind": [[0, 30, 0, 0, 0, 0], [1, -158, 0, -10, 2, 0, "o"]], "act": [[0, -158, 0, -10, 2], [1, 42, 0, 14, 0, 6, "expo_in"]], "rec": [[0, 42, 0, 14, 0, 6], [1, 30, 0, 0, 0, 0, "io"]]},
		"air": {"wind": [[0, 30], [1, 55, 0, 0, 0, -4, "o"]], "act": [[0, 55, 0, 0, 0, -4], [1, 78, 0, 0, 0, 16, "expo"]], "rec": [[0, 78, 0, 0, 0, 16], [1, 40, 0, 0, 0, 0, "io"]]},
		"parry": [[0, 30, 0, 0, 0, 0], [0.22, -82, 0, -5, 1, 0, "expo"], [1, -85, 0, -4, 1, 0, "io"]],
	},
	"montante": {
		# varrida larga e pesada
		"l1": {"wind": [[0, 40, 0, 0, 0, 0], [1, -140, 0, -9, 2, 0, "o"]], "act": [[0, -140, 0, -9, 2], [1, 58, 0, 11, 0, 0, "expo"]], "rec": [[0, 58, 0, 11, 0, 0], [1, 40, 0, 0, 0, 0, "io"]]},
		"l2": {"wind": [[0, 40, 0, 0, 0, 0], [1, 65, 0, 6, 2, 0, "o"]], "act": [[0, 65, 0, 6, 2], [1, -128, 0, -9, 0, 0, "expo"]], "rec": [[0, -128, 0, -9, 0, 0], [1, 40, 0, 0, 0, 0, "back"]]},
		# cutilada giratória por cima da cabeça
		"l3": {"wind": [[0, 40, 0, 0, 0, 0], [1, -176, 0, -14, 4, 0, "o"]], "act": [[0, -176, 0, -14, 4], [1, 250, 0, 16, 0, 0, "expo"]], "rec": [[0, 250, 0, 16, 0, 0], [1, 400, 0, 0, 0, 0, "io"]]},
		"air": {"wind": [[0, 40], [1, -125, 0, -4, 0, 0, "o"]], "act": [[0, -125, 0, -4], [1, 85, 0, 10, 0, 0, "expo_in"]], "rec": [[0, 85, 0, 10], [1, 40, 0, 0, 0, 0, "io"]]},
		"riposte": {"wind": [[0, 40, 0, 0, 0, 0], [1, -178, 0, -15, 4, 0, "o"]], "act": [[0, -178, 0, -15, 4], [1, 84, 0, 18, 0, 0, "expo_in"]], "rec": [[0, 84, 0, 18, 0, 0], [1, 40, 0, 0, 0, 0, "io"]]},
		# lâmina de pé à frente do corpo
		"parry": [[0, 40, 0, 0, 0, 0], [0.2, -96, 0, -4, 1, 0, "expo"], [1, -94, 0, -3, 1, 0, "io"]],
	},
	"espirito": {
		"l1": {"wind": [[0, 40, 0, 0, 0, 0], [1, -105, 0, -3, 0, 0, "o"]], "act": [[0, -105, 0, -3], [1, 50, 0, 5, 0, 0, "expo"]], "rec": [[0, 50, 0, 5], [1, 40, 0, 0, 0, 0, "io"]]},
		"l2": {"wind": [[0, 40, 0, 0, 0, 0], [1, 52, 0, 3, 0, 0, "o"]], "act": [[0, 52, 0, 3], [1, -100, 0, -4, 0, 0, "expo"]], "rec": [[0, -100, 0, -4], [1, 40, 0, 0, 0, 0, "back"]]},
		"l3": {"wind": [[0, 40, 0, 0, 0, 0], [1, -165, 0, -6, 1, 0, "o"]], "act": [[0, -165, 0, -6, 1], [1, 62, 0, 9, 0, 0, "expo"]], "rec": [[0, 62, 0, 9], [1, 40, 0, 0, 0, 0, "io"]]},
		"air": {"wind": [[0, 40], [1, -95, 0, 0, 0, 0, "o"]], "act": [[0, -95], [1, 72, 0, 0, 0, 0, "expo"]], "rec": [[0, 72], [1, 40, 0, 0, 0, 0, "io"]]},
		"air2": {"wind": [[0, 40], [1, 75, 0, 0, 0, 0, "o"]], "act": [[0, 75], [1, -92, 0, 0, 0, 0, "expo"]], "rec": [[0, -92], [1, 40, 0, 0, 0, 0, "io"]]},
		"parry": [[0, 40, 0, 0, 0, 0], [0.2, -70, 0, -4, 1, 0, "expo"], [1, -68, 0, -3, 1, 0, "io"]],
	},
}

static func ez(k: float, e: String) -> float:
	match e:
		"o": return 1.0 - pow(1.0 - k, 3.0)
		"i": return k * k * k
		"io": return -(cos(PI * k) - 1.0) / 2.0
		"expo": return 1.0 if k >= 1.0 else 1.0 - pow(2.0, -10.0 * k)
		"expo_in": return 0.0 if k <= 0.0 else pow(2.0, 10.0 * k - 10.0)
		"back":
			var c1 := 1.70158; var c3 := c1 + 1.0
			return 1.0 + c3 * pow(k - 1.0, 3.0) + c1 * pow(k - 1.0, 2.0)
	return k

## valor das keys no instante k: [ângulo, ângulo2, inclinação, agachar, estocada]
static func sample(keys: Array, k: float) -> Array:
	var cur := [0.0, 0.0, 0.0, 0.0, 0.0]
	var full: Array = []
	for key in keys:
		var v := cur.duplicate()
		for i in range(1, mini(key.size(), 6)):
			if typeof(key[i]) != TYPE_STRING:
				v[i - 1] = float(key[i])
		if key.size() < 3:
			v[1] = v[0] + 20.0
		full.append([float(key[0]), v, String(key[6]) if key.size() > 6 else "io"])
		cur = v
	if k <= full[0][0]:
		return full[0][1]
	for i in range(1, full.size()):
		if k <= full[i][0]:
			var a: Array = full[i - 1]; var b: Array = full[i]
			var u: float = ez((k - a[0]) / maxf(b[0] - a[0], 0.0001), b[2])
			var out := []
			for j in 5:
				out.append(lerpf(a[1][j], b[1][j], u))
			return out
	return full[-1][1]

static func keys_of(id: String, nm: String):
	if id == "desperto" or not W.has(id):
		return null
	return KEYS.get(def(id)["cls"], {}).get(nm)

static func style(id: String, nm: String) -> Dictionary:
	if id == "desperto" or not W.has(id):
		return {}
	return STYLE.get(def(id)["cls"], {}).get(nm, {})
