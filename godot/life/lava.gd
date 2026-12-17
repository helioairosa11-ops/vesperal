extends Node2D
## Lava das salas (tiles "L"): para cada poço cria um ColorRect com o shader da lava,
## faúlhas (GPUParticles2D) a subir da superfície e luzes quentes fixas a iluminar a sala.

const T := 20
const SHADER := preload("res://life/lava.gdshader")

static var _spark_tex: Texture2D

func build(room, light_tex: Texture2D) -> void:
	var m: Array = room.def["map"]
	var rows := m.size()
	for y in rows:
		var row: String = m[y]
		var x := 0
		while x < row.length():
			if row[x] == "L" and (y == 0 or _ch(m, x, y - 1) != "L"):
				var x0 := x
				while x < row.length() and row[x] == "L" and (y == 0 or _ch(m, x, y - 1) != "L"):
					x += 1
				var depth := 1
				while y + depth < rows and _ch(m, x0, y + depth) == "L":
					depth += 1
				_pool(Rect2(x0 * T, y * T - 3, (x - x0) * T, depth * T + 3), light_tex, x0 * 0.37 + y)
			else:
				x += 1

func _ch(m: Array, x: int, y: int) -> String:
	var r: String = m[y]
	return r[x] if x < r.length() else " "

func _pool(r: Rect2, light_tex: Texture2D, seed: float) -> void:
	var pool := Node2D.new(); pool.name = "Lava"; pool.position = r.position
	add_child(pool)
	var cr := ColorRect.new(); cr.size = r.size; cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new(); mat.shader = SHADER
	mat.set_shader_parameter("rect_size", r.size); mat.set_shader_parameter("seed", seed)
	cr.material = mat
	pool.add_child(cr)
	# faúlhas que saltam da superfície
	var pt := GPUParticles2D.new(); pt.name = "Faulhas"
	pt.amount = clampi(int(r.size.x / 10.0), 4, 40); pt.lifetime = 1.4; pt.preprocess = 1.4
	pt.position = Vector2(r.size.x / 2.0, 3)
	pt.texture = _spark()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(r.size.x / 2.0, 1, 0)
	pm.direction = Vector3(0, -1, 0); pm.spread = 25.0
	pm.initial_velocity_min = 12.0; pm.initial_velocity_max = 46.0
	pm.gravity = Vector3(0, 30, 0)
	pm.scale_min = 0.6; pm.scale_max = 1.3
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	g.colors = PackedColorArray([Color(1, 0.9, 0.5, 1), Color(1, 0.45, 0.08, 0.9), Color(0.6, 0.1, 0.02, 0)])
	var gt := GradientTexture1D.new(); gt.gradient = g
	pm.color_ramp = gt
	pt.process_material = pm
	var add := CanvasItemMaterial.new(); add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	pt.material = add
	pool.add_child(pt)
	# brilho quente por cima (fixo, sem piscar)
	var n := maxi(1, int(r.size.x / 200.0))   # poucas luzes: na versão do navegador cada luz custa caro
	for i in n:
		var L := PointLight2D.new(); L.texture = light_tex
		L.color = Color(1.0, 0.42, 0.12); L.energy = 1.1
		L.texture_scale = clampf(r.size.x / n / 120.0, 0.6, 1.8)
		L.position = Vector2((i + 0.5) * r.size.x / n, 2)
		pool.add_child(L)

static func _spark() -> Texture2D:
	if _spark_tex == null:
		var im := Image.create(2, 2, false, Image.FORMAT_RGBA8); im.fill(Color.WHITE)
		_spark_tex = ImageTexture.create_from_image(im)
	return _spark_tex
