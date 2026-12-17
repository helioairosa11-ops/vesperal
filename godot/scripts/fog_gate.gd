extends Node2D
## Névoa à entrada da arena de um chefe (como no Dark Souls): uma cortina de névoa branca e cinzenta que rodopia.
## Atravessa-se para entrar; durante a luta fica a selar a entrada; quando o chefe cai, desfaz-se.

var world
var fx := 0.0          # x da cortina (unidades da sala)
var floor_y := 0.0     # chão por baixo dela
var height := 150.0
var t := 0.0
var alpha := 0.0
var gone := false
var soft: Texture2D
var wisps: Array = []

func _ready() -> void:
	z_index = 40
	var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 1)); g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.45, Color(1, 1, 1, 0.5))
	var tx := GradientTexture2D.new(); tx.gradient = g; tx.fill = GradientTexture2D.FILL_RADIAL
	tx.fill_from = Vector2(0.5, 0.5); tx.fill_to = Vector2(1.0, 0.5); tx.width = 96; tx.height = 96
	soft = tx
	for i in 46:
		wisps.append({"y": randf(), "ph": randf() * TAU, "sp": randf_range(0.4, 1.2), "r": randf_range(18.0, 38.0), "dx": randf_range(-1.0, 1.0)})
	material = CanvasItemMaterial.new()
	(material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

func _process(d: float) -> void:
	t += d
	var b = world.boss if world else null
	var dead: bool = b == null or not is_instance_valid(b) or b.dead
	if dead:
		gone = true
	alpha = move_toward(alpha, 0.0 if gone else 1.0, d * (0.6 if gone else 1.5))
	if gone and alpha <= 0.0:
		queue_free()
		return
	# atravessar a névoa abranda o passo por um instante, como quem empurra algo pesado
	var p = world.player if world else null
	if p and not gone and abs(p.cx - fx) < 10.0:
		p.vel.x *= 0.85
	queue_redraw()

func _draw() -> void:
	if alpha <= 0.0:
		return
	var top := floor_y - height
	# brilho de fundo da cortina
	draw_texture_rect(soft, Rect2(fx - 70, top - 40, 140, height + 60), false, Color(0.6, 0.65, 0.75, 0.35 * alpha))
	for k in 3:
		var sw := sin(t * 0.9 + k * 2.0) * 6.0
		draw_texture_rect(soft, Rect2(fx - 34 + sw, top + k * height * 0.25, 68, height * 0.6), false, Color(0.75, 0.78, 0.88, 0.22 * alpha))
	# fiapos que sobem e rodopiam
	for w in wisps:
		var yy: float = fposmod(w["y"] - t * 0.06 * w["sp"], 1.0)
		var py := floor_y - yy * height
		var px: float = fx + sin(t * w["sp"] + w["ph"]) * 12.0 + w["dx"] * 16.0
		var fade := sin(yy * PI)
		var r: float = w["r"] * (0.8 + 0.3 * sin(t * 0.7 + w["ph"]))
		draw_texture_rect(soft, Rect2(px - r * 0.7, py - r, r * 1.4, r * 2.0), false, Color(0.82, 0.85, 0.92, 0.2 * fade * alpha))
	# linha central mais densa, a ondular
	var pts := PackedVector2Array()
	for k in 16:
		var yk := floor_y - height * k / 15.0
		pts.append(Vector2(fx + sin(t * 2.0 + k * 0.7) * 3.0, yk))
	draw_polyline(pts, Color(0.9, 0.92, 1.0, 0.12 * alpha), 10.0)
	# névoa a rastejar no chão, para os dois lados
	for i in 6:
		var s := float(i) / 5.0 - 0.5
		draw_texture_rect(soft, Rect2(fx + s * 70.0 - 28 + sin(t + i) * 5.0, floor_y - 18, 56, 26), false, Color(0.8, 0.83, 0.9, 0.25 * alpha))
