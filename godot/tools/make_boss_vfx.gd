extends SceneTree
## Gera as cenas vfx/boss/*.tscn (correr: godot --headless --path . --script tools/make_boss_vfx.gd).
## Depois afina-se tudo no editor; este script só monta a primeira versão.

func _init() -> void:
	_save(_fire(), "res://vfx/boss/fire_vfx.tscn")
	_save(_steam(), "res://vfx/boss/steam_vfx.tscn")
	_save(_dirt(), "res://vfx/boss/dirt_vfx.tscn")
	_save(_charge(), "res://vfx/boss/charge_vfx.tscn")
	quit()

func _save(root: Node, path: String) -> void:
	for c in root.get_children():
		_own(c, root)
	var ps := PackedScene.new()
	ps.pack(root)
	ResourceSaver.save(ps, path)
	print("gravado ", path)

func _own(n: Node, root: Node) -> void:
	n.owner = root
	for c in n.get_children():
		_own(c, root)

func _root(nm: String) -> Node2D:
	var r := Node2D.new(); r.name = nm
	r.set_script(load("res://vfx/boss/boss_vfx.gd"))
	return r

## disco em degraus (sem degradê liso), para combinar com a pixel art
func _radial(sz: int, soft := 0.45) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, maxf(0.2, soft), 0.7, 0.92])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0.25), Color(1, 1, 1, 0)])
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var t := GradientTexture2D.new(); t.gradient = g; t.width = sz; t.height = sz
	t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(1, 0.5)
	return t

func _smooth(sz: int) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 1.0]); g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new(); t.gradient = g; t.width = sz; t.height = sz
	t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(1, 0.5)
	return t

func _square(sz: int) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 1.0]); g.colors = PackedColorArray([Color.WHITE, Color.WHITE])
	var t := GradientTexture2D.new(); t.gradient = g; t.width = sz; t.height = sz
	return t

func _ramp(stops: Array) -> GradientTexture1D:
	var g := Gradient.new()
	var offs := PackedFloat32Array(); var cols := PackedColorArray()
	for s in stops:
		offs.append(s[0]); cols.append(s[1])
	g.offsets = offs; g.colors = cols
	var t := GradientTexture1D.new(); t.gradient = g
	return t

func _curve(pts: Array) -> CurveTexture:
	var c := Curve.new()
	for p in pts:
		c.add_point(Vector2(p[0], p[1]))
	var t := CurveTexture.new(); t.curve = c
	return t

func _parts(nm: String, tex: Texture2D, amount: int, life: float, add: bool) -> GPUParticles2D:
	var p := GPUParticles2D.new(); p.name = nm
	p.texture = tex; p.amount = amount; p.lifetime = life
	p.emitting = false; p.local_coords = false
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if add:
		var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		p.material = m
	return p

func _light(col: Color, energy: float, scale: float) -> PointLight2D:
	var L := PointLight2D.new(); L.name = "Light"
	L.texture = _smooth(128); L.color = col; L.energy = energy; L.texture_scale = scale
	L.set_meta("flicker", true); L.set_meta("base_scale", scale); L.set_meta("tint", true)
	return L

# ---------------------------------------------------------------- fogo
func _fire() -> Node2D:
	var r := _root("FireVFX")
	var fl := _parts("Flames", _radial(14), 80, 0.5, true)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius = 4.0
	pm.direction = Vector3(0, -1, 0); pm.spread = 16.0
	pm.initial_velocity_min = 220.0; pm.initial_velocity_max = 360.0
	pm.gravity = Vector3(0, -80, 0); pm.damping_min = 90.0; pm.damping_max = 160.0
	pm.scale_min = 1.4; pm.scale_max = 2.6
	pm.scale_curve = _curve([[0.0, 0.5], [0.25, 1.0], [1.0, 0.2]])
	pm.color_ramp = _ramp([[0.0, Color(1, 0.85, 0.5, 0.7)], [0.2, Color(1, 0.6, 0.2, 0.75)], [0.6, Color(0.85, 0.25, 0.06, 0.55)], [1.0, Color(0.4, 0.08, 0.02, 0)]])
	pm.turbulence_enabled = true; pm.turbulence_noise_strength = 4.0; pm.turbulence_noise_scale = 3.0
	pm.turbulence_influence_min = 0.05; pm.turbulence_influence_max = 0.2
	fl.process_material = pm; fl.set_meta("tint", true)
	r.add_child(fl)
	var sm := _parts("Smoke", _radial(14, 0.2), 18, 1.2, false)
	var pm2 := ParticleProcessMaterial.new()
	pm2.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm2.emission_sphere_radius = 6.0
	pm2.direction = Vector3(0, -1, 0); pm2.spread = 25.0
	pm2.initial_velocity_min = 30.0; pm2.initial_velocity_max = 60.0; pm2.gravity = Vector3(0, -25, 0)
	pm2.scale_curve = _curve([[0.0, 0.4], [1.0, 1.6]])
	pm2.color_ramp = _ramp([[0.0, Color(0.15, 0.12, 0.12, 0)], [0.2, Color(0.15, 0.12, 0.12, 0.45)], [1.0, Color(0.1, 0.09, 0.1, 0)]])
	sm.process_material = pm2; sm.z_index = -1
	r.add_child(sm)
	var em := _parts("Embers", _square(2), 24, 0.9, true)
	var pm3 := ParticleProcessMaterial.new()
	pm3.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm3.emission_sphere_radius = 6.0
	pm3.direction = Vector3(0, -1, 0); pm3.spread = 50.0
	pm3.initial_velocity_min = 80.0; pm3.initial_velocity_max = 200.0; pm3.gravity = Vector3(0, 120, 0)
	pm3.color_ramp = _ramp([[0.0, Color(1, 0.9, 0.5, 1)], [0.7, Color(1, 0.45, 0.1, 1)], [1.0, Color(1, 0.3, 0.05, 0)]])
	em.process_material = pm3
	r.add_child(em)
	r.add_child(_light(Color(1, 0.55, 0.2), 1.8, 2.0))
	return r

# ---------------------------------------------------------------- vapor
func _steam() -> Node2D:
	var r := _root("SteamVFX")
	var pf := _parts("Puffs", _radial(20, 0.3), 60, 1.1, false)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius = 5.0
	pm.direction = Vector3(0, -1, 0); pm.spread = 22.0
	pm.initial_velocity_min = 140.0; pm.initial_velocity_max = 240.0
	pm.damping_min = 120.0; pm.damping_max = 180.0; pm.gravity = Vector3(0, -20, 0)
	pm.scale_curve = _curve([[0.0, 0.6], [1.0, 2.8]])
	pm.color_ramp = _ramp([[0.0, Color(1, 1, 1, 0)], [0.08, Color(0.95, 0.95, 0.98, 0.9)], [0.6, Color(0.85, 0.85, 0.9, 0.5)], [1.0, Color(0.8, 0.8, 0.85, 0)]])
	pm.turbulence_enabled = true; pm.turbulence_noise_strength = 3.0; pm.turbulence_influence_min = 0.05; pm.turbulence_influence_max = 0.15
	pf.process_material = pm; pf.set_meta("jet_up", true); pf.set_meta("tint", true)
	r.add_child(pf)
	var dr := _parts("Drops", _square(1), 16, 0.6, true)
	var pm2 := ParticleProcessMaterial.new()
	pm2.direction = Vector3(0, -1, 0); pm2.spread = 40.0
	pm2.initial_velocity_min = 90.0; pm2.initial_velocity_max = 180.0; pm2.gravity = Vector3(0, 300, 0)
	pm2.color_ramp = _ramp([[0.0, Color(0.9, 0.95, 1, 0.9)], [1.0, Color(0.9, 0.95, 1, 0)]])
	dr.process_material = pm2; dr.set_meta("jet_up", true)
	r.add_child(dr)
	return r

# ---------------------------------------------------------------- terra e pedras
func _dirt() -> Node2D:
	var r := _root("DirtVFX")
	var cl := _parts("Clods", _square(3), 26, 0.9, false)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius = 6.0
	pm.direction = Vector3(0, -1, 0); pm.spread = 38.0
	pm.initial_velocity_min = 140.0; pm.initial_velocity_max = 300.0; pm.gravity = Vector3(0, 700, 0)
	pm.angular_velocity_min = -300.0; pm.angular_velocity_max = 300.0
	pm.scale_min = 0.6; pm.scale_max = 1.5
	pm.color_ramp = _ramp([[0.0, Color(0.42, 0.33, 0.24, 1)], [0.85, Color(0.3, 0.23, 0.17, 1)], [1.0, Color(0.3, 0.23, 0.17, 0)]])
	cl.process_material = pm; cl.set_meta("tint", true)
	r.add_child(cl)
	var du := _parts("Dust", _radial(16, 0.25), 14, 0.9, false)
	var pm2 := ParticleProcessMaterial.new()
	pm2.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm2.emission_sphere_radius = 8.0
	pm2.direction = Vector3(0, -1, 0); pm2.spread = 80.0
	pm2.initial_velocity_min = 30.0; pm2.initial_velocity_max = 90.0; pm2.damping_min = 60.0; pm2.damping_max = 90.0
	pm2.scale_curve = _curve([[0.0, 0.5], [1.0, 1.8]])
	pm2.color_ramp = _ramp([[0.0, Color(0.55, 0.47, 0.38, 0)], [0.15, Color(0.55, 0.47, 0.38, 0.55)], [1.0, Color(0.5, 0.43, 0.35, 0)]])
	du.process_material = pm2; du.z_index = -1
	r.add_child(du)
	return r

# ---------------------------------------------------------------- carregar golpe forte
func _charge() -> Node2D:
	var r := _root("ChargeVFX")
	var g := Sprite2D.new(); g.name = "Glow"; g.texture = _radial(64, 0.1)
	var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; g.material = m
	g.modulate = Color(1, 0.5, 0.3, 0)
	r.add_child(g)
	var sp := _parts("Gather", _square(2), 48, 0.45, true)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_radius = 34.0; pm.emission_ring_inner_radius = 26.0; pm.emission_ring_height = 0.0
	pm.emission_ring_axis = Vector3(0, 0, 1)
	pm.radial_accel_min = -260.0; pm.radial_accel_max = -200.0
	pm.gravity = Vector3.ZERO
	pm.scale_curve = _curve([[0.0, 0.4], [0.7, 1.0], [1.0, 0.0]])
	pm.color_ramp = _ramp([[0.0, Color(1, 0.55, 0.3, 0)], [0.3, Color(1, 0.7, 0.45, 1)], [1.0, Color(1, 0.95, 0.8, 0)]])
	sp.process_material = pm; sp.local_coords = true; sp.set_meta("tint", true)
	r.add_child(sp)
	r.add_child(_light(Color(1, 0.45, 0.3), 1.4, 1.2))
	return r
