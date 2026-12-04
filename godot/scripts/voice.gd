extends "res://scripts/actor.gd"
## A Voz da Torre das Provações (porte de js/game/trials.js → TrialVoice): um olho de luz no alto que lança os padrões
## dos guardiões, um atrás do outro. Aguenta até ao fim.

const TIERS := {
	1: {"phase": 0, "seq": ["coveiro", "matilheira", "mariposa", "caedmon", "sineiro", "automato"], "ash": 1000, "items": [["oil", 2]]},
	2: {"phase": 1, "seq": ["hilde", "vael", "corvin", "elowen", "carpideira", "gemeo_a", "ozias", "mariposa"], "ash": 1500, "items": [["candle_fragment", 1]]},
	3: {"phase": 2, "seq": ["ozias", "vael", "sineiro", "aldric", "corvin", "aldric", "hilde", "aldric", "carpideira", "aldric"], "ash": 2500, "items": [["ash_heart", 1]]},
}
var tier := 1
var idx := -1
var wait := 1.6
var run = null
var hits := 0
var last_hp := 0.0
var floor_y := 0.0
var phase := 0

func setup_voice(n: int, fl: float) -> void:
	tier = n; floor_y = fl; phase = TIERS[n]["phase"]
	size = Vector2(20, 20); gravity = 0.0; team = "enemy"; z_index = 6
	pos = Vector2(world.room.size_px().x / 2.0 - 10, fl - 170)
	last_hp = world.player.hp

func tick(dt: float) -> void:
	t += dt
	if world.player.hp < last_hp:
		hits += 1
	last_hp = world.player.hp
	if run != null:
		if is_instance_valid(run) and not run.done:
			return
		run = null; wait = 0.9 - phase * 0.2
	wait -= dt
	if wait > 0:
		return
	idx += 1
	var seq: Array = TIERS[tier]["seq"]
	if idx >= seq.size():
		world.dodge_won(tier, hits); queue_free(); return
	var P = preload("res://scripts/pattern.gd").new()
	P.world = world
	P.setup(self, P.spec_for(seq[idx], phase), phase, floor_y, 40.0, world.room.size_px().x - 40.0)
	P.dmg_scale = 1.0 + phase * 0.1
	world.actors.add_child(P)
	run = P
	world.audio.sfx("danger_tell", 0.6); world.fx.flare(cx, cy, 30, Color8(200, 220, 255), 0.35)

func on_hit(_b: Dictionary) -> bool:
	return false

func _process(_d: float) -> void:
	position = pos + size / 2.0
	queue_redraw()

func _draw() -> void:
	var y := sin(t * 2.0) * 4.0
	var k := 1.0 if run != null else 0.6
	for i in 5:
		draw_circle(Vector2(0, y), 26.0 * (1.0 - i / 5.0), Color(0.66, 0.75, 1, 0.08 * k))
	draw_arc(Vector2(0, y), 12.0, 0, TAU, 32, Color(0.86, 0.9, 1, 0.7 * k), 1.4)
	draw_circle(Vector2(0, y), 3.0, Color(1, 1, 1, 0.95))
	for i in 8:
		var a := t * 0.8 + i / 8.0 * TAU
		draw_rect(Rect2(Vector2(cos(a) * 20 - 1, y + sin(a) * 12 - 1), Vector2(2, 2)), Color(0.78, 0.84, 1, 0.5))
