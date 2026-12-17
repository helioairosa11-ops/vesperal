extends Node2D
## Corvo pousado (life/crow.tscn): debica, olha à volta; quando a heroína se aproxima, levanta voo e foge.
## Usa a folha do corvo dos inimigos (en_raven).
var world
var sh: Dictionary
var t := randf() * 3.0
var flying := false
var vel := Vector2.ZERO
var facing := 1.0
var peck := 0.0

func _ready() -> void:
	sh = Data.sheet("en_raven")
	facing = -1.0 if randf() < 0.5 else 1.0
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _process(d: float) -> void:
	t += d
	if world == null or world.player == null:
		return
	if not flying:
		peck -= d
		if peck <= 0.0:
			peck = randf_range(1.2, 3.5)
			if randf() < 0.3:
				facing = -facing
		var dp: Vector2 = world.player.position - position
		if dp.length() < 90.0 or (absf(dp.x) < 140.0 and absf(world.player.vel.x) > 150.0):
			flying = true
			facing = -signf(dp.x) if dp.x != 0.0 else 1.0
			vel = Vector2(facing * randf_range(90.0, 140.0), -randf_range(140.0, 200.0))
			if world.has_method("get") and world.audio:
				world.audio.sfx("wing", 0.35)
	else:
		vel.y -= 60.0 * d
		vel.x += facing * 40.0 * d
		position += vel * d
		if t > 60.0 or position.y < -400.0:
			queue_free()
	queue_redraw()

func _draw() -> void:
	if sh.is_empty():
		return
	var f: Dictionary
	if flying:
		f = Data.frame(sh, "move", t * 14.0)
	else:
		# parado a respirar; de vez em quando debica (quadros de ataque, curtos)
		f = Data.frame(sh, "atk_swoop", 1.0) if peck < 0.18 else Data.frame(sh, "idle", t * 5.0)
	draw_set_transform(Vector2.ZERO, 0, Vector2(facing * 0.8, 0.8))
	Data.draw_frame(self, sh, f, Color(0.85, 0.85, 0.9))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
