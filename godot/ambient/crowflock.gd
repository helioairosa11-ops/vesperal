extends Node2D
## Bandos de corvos a atravessar o céu da arena (cena dentro de ambient_*.tscn). Usa a folha do corvo (en_raven).
@export var every := 6.0          # segundos entre bandos
@export var flock := 5            # corvos por bando
@export var height := 0.35        # altura (0 topo, 1 fundo do ecrã)
var sh: Dictionary
var birds: Array = []
var cd := 1.0
var vw := 640.0
var vh := 360.0

func _ready() -> void:
	sh = Data.sheet("en_raven")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _process(d: float) -> void:
	var vs := get_viewport_rect().size
	var p = get_parent().get_parent()
	if p and p.get("world") and p.world and p.world.cam:
		vw = vs.x / p.world.cam.zoom.x; vh = vs.y / p.world.cam.zoom.y
	cd -= d
	if cd <= 0.0:
		cd = every * randf_range(0.7, 1.3)
		var dir := -1.0 if randf() < 0.5 else 1.0
		var y0 := vh * height * randf_range(0.6, 1.3)
		var sc := randf_range(0.35, 0.7)
		for i in flock:
			birds.append({"p": Vector2((-30.0 if dir > 0 else vw + 30.0) - dir * i * randf_range(14, 26), y0 + randf_range(-18, 18)),
				"v": Vector2(dir * randf_range(70, 110), randf_range(-8, 4)), "t": randf() * 3.0, "s": sc * randf_range(0.85, 1.1)})
	for b in birds:
		b["t"] += d; b["p"] += b["v"] * d
		b["p"].y += sin(b["t"] * 2.0) * 6.0 * d
	birds = birds.filter(func(b): return b["p"].x > -80.0 and b["p"].x < vw + 80.0)
	queue_redraw()

func _draw() -> void:
	if sh.is_empty():
		return
	for b in birds:
		var f: Dictionary = Data.frame(sh, "move", b["t"] * 12.0)
		draw_set_transform(b["p"], 0, Vector2(signf(b["v"].x) * b["s"], b["s"]))
		Data.draw_frame(self, sh, f, Color(0.25, 0.22, 0.28, 0.9))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
