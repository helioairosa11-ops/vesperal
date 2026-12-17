extends Node2D
## Vida espalhada pela sala (cenas de life/): chama viva em cada luz que tremula, erva nos chãos,
## corvos pousados nas zonas abertas, correntes e trepadeiras penduradas dos tectos.
## O world.gd cria isto ao carregar cada sala.
const FLAME := preload("res://life/flame.tscn")
const GRASS := preload("res://life/grass.tscn")
const HANG := preload("res://life/hang.tscn")
const CROW := preload("res://life/crow.tscn")
const T := 20
# erva: [densidade, altura px, cor escura, cor clara]
const GRASS_R := {"r4": [0.8, 16.0, Color(0.1, 0.22, 0.12), Color(0.42, 0.68, 0.36)],
	"r1": [0.55, 12.0, Color(0.22, 0.2, 0.13), Color(0.6, 0.55, 0.34)],
	"crypt": [0.35, 7.0, Color(0.12, 0.2, 0.16), Color(0.32, 0.48, 0.38)]}
const HANG_R := {"r3": 0, "crypt": 0, "r6": 0, "r2": 0, "r7": 0, "r4": 1, "sanct": 0}
const CROWS_R := ["r1", "r2", "r5", "r7"]

var world

func build(room) -> void:
	var reg: String = String(room.layers.get("region", ""))
	var interior: bool = room.layers.get("interior", false)
	var rng := RandomNumberGenerator.new(); rng.seed = hash(room.id)
	# chamas vivas nas luzes que tremulam (archotes, candeeiros, braseiros)
	for L in room.layers.get("lights", []):
		if float(L.get("f", 0)) <= 0:
			continue
		var c := Data.color(String(L["c"]))
		if c.r < 0.8 or c.b > 0.6:
			continue   # luzes frias (janelas, vitrais) não são chamas
		var f = FLAME.instantiate()
		f.position = Vector2(float(L["x"]), float(L["y"]) + 4.0)
		var k := clampf(float(L["r"]) / 60.0, 0.6, 1.4)
		f.scale = Vector2(k, k)
		f.get_node("Light").color = c
		f.get_node("Light").energy = float(L.get("i", 0.8))
		f.get_node("AnimationPlayer").seek(rng.randf() * 1.2)
		add_child(f)
	# chãos expostos: erva / musgo
	var gdef = GRASS_R.get(reg)
	if gdef != null and (not interior or reg in ["r4", "crypt"]):
		for run in _floor_runs(room):
			if rng.randf() < 0.25:
				continue
			var g = GRASS.instantiate()
			g.world = world
			var h: float = gdef[1]
			g.position = Vector2(run[0] * T, run[2] * T - h)
			g.size = Vector2((run[1] - run[0] + 1) * T, h)
			var m := g.material as ShaderMaterial
			m.set_shader_parameter("density", gdef[0]); m.set_shader_parameter("c_dark", gdef[2]); m.set_shader_parameter("c_light", gdef[3])
			m.set_shader_parameter("rect_size", g.size)
			m.set_shader_parameter("wind", 0.6 if interior else 1.0)
			add_child(g)
	# tectos: correntes ou trepadeiras a balançar
	if HANG_R.has(reg):
		var kind: int = HANG_R[reg]
		for tx in range(2, room.w - 2):
			for ty in range(1, room.h - 3):
				if room.is_solid_tile(tx, ty) and not room.is_solid_tile(tx, ty + 1) and not room.is_solid_tile(tx, ty + 2) and rng.randf() < 0.06:
					var hn = HANG.instantiate()
					var L2 := rng.randf_range(24.0, 70.0)
					hn.position = Vector2(tx * T + rng.randf_range(4, 14), (ty + 1) * T - 2)
					hn.size = Vector2(8, L2)
					var hm := hn.material as ShaderMaterial
					hm.set_shader_parameter("kind", kind); hm.set_shader_parameter("rect_size", hn.size); hm.set_shader_parameter("seed", rng.randf() * 10.0)
					hm.set_shader_parameter("swing", L2 * 0.08)
					if kind == 1:
						hm.set_shader_parameter("c1", Color(0.1, 0.2, 0.12)); hm.set_shader_parameter("c2", Color(0.28, 0.45, 0.25))
					add_child(hn)
	# corvos pousados nas zonas abertas
	if reg in CROWS_R and not interior:
		var runs := _floor_runs(room)
		for i in mini(3, runs.size()):
			if rng.randf() < 0.45:
				continue
			var r: Array = runs[rng.randi_range(0, runs.size() - 1)]
			var cr = CROW.instantiate()
			cr.world = world
			cr.position = Vector2(rng.randf_range(r[0] * T + 6, (r[1] + 1) * T - 6), r[2] * T)
			add_child(cr)

## troços de chão com ar por cima: [x0, x1, y do topo]
func _floor_runs(room) -> Array:
	var out: Array = []
	for ty in range(1, room.h):
		var x0 := -1
		for tx in range(0, room.w + 1):
			var ok: bool = tx < room.w and room.is_solid_tile(tx, ty) and not room.is_solid_tile(tx, ty - 1) and room.tile(tx, ty - 1) != "=" and room.tile(tx, ty - 1) != "^"
			if ok and x0 < 0:
				x0 = tx
			elif not ok and x0 >= 0:
				if tx - x0 >= 2:
					out.append([x0, tx - 1, ty])
				x0 = -1
	return out
