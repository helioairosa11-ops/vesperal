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
