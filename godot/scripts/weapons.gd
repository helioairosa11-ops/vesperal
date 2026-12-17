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

static func style(id: String, nm: String) -> Dictionary:
	if id == "desperto" or not W.has(id):
		return {}
	return STYLE.get(def(id)["cls"], {}).get(nm, {})
