extends Node2D
## Efeitos dos ataques dos chefes, montados no Godot (GPUParticles2D + PointLight2D + Tweens).
## Abre-se a cena (vfx/boss/*.tscn) no editor e afina-se cada sistema de partículas no Inspector.
## play(o): o = {pos, dir (1/-1), mode, dur, w, h, col (Color, opcional), power}
##  fire:   mode "jet" (jato para a frente), "column" (coluna a subir), "burst" (rebenta de uma vez), "pool" (chamas rasteiras)
##  steam:  mode "jet" (para cima), "puff" (nuvem curta)
##  dirt:   mode "burst" (terra e pedras a saltar), "spray" (terra a sair do chão durante dur)
##  charge: mode "gather" (faíscas a juntar-se no ponto, durante dur)

var _lights: Array = []

func play(o: Dictionary) -> void:
	position = o.get("pos", Vector2.ZERO)
	var dir: float = o.get("dir", 1.0)
	var mode: String = o.get("mode", "burst")
	var dur: float = o.get("dur", 0.4)
	var w: float = o.get("w", 16.0)
	var h: float = o.get("h", 60.0)
	var power: float = o.get("power", 1.0)
	var max_life := 0.0
	for n in get_children():
		if n is GPUParticles2D:
			var p := n as GPUParticles2D
			var pm := (p.process_material as ParticleProcessMaterial).duplicate() as ParticleProcessMaterial
			p.process_material = pm
			if o.has("col") and p.has_meta("tint"):
				p.modulate = (o["col"] as Color).lerp(Color.WHITE, 0.25)
			match mode:
				"jet":
					if p.has_meta("jet_up"):
						pm.direction = Vector3(0, -1, 0)
					else:
						# jato: sai disparado para a frente, quase sem travar, e só no fim sobe
						pm.direction = Vector3(dir, -0.06, 0); pm.spread = 9.0
						pm.gravity = Vector3(0, pm.gravity.y * 0.4, 0)
						pm.damping_min = 15.0; pm.damping_max = 40.0
						pm.initial_velocity_min *= 1.3; pm.initial_velocity_max *= 1.3
				"column":
					pm.direction = Vector3(0, -1, 0)
					pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
					pm.emission_box_extents = Vector3(w * 0.5, 2, 1)
					pm.initial_velocity_min *= h / 60.0; pm.initial_velocity_max *= h / 60.0
				"pool", "spray":
					pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
					pm.emission_box_extents = Vector3(w * 0.5, 2, 1)
				"burst", "puff":
					p.one_shot = true; p.explosiveness = 0.9
				"gather":
					pass
			p.amount = maxi(1, int(p.amount * clampf(power, 0.5, 2.5)))
			p.restart()
			p.emitting = true
			max_life = maxf(max_life, p.lifetime)
			if not p.one_shot:
				get_tree().create_timer(dur).timeout.connect(func(): if is_instance_valid(p): p.emitting = false)
		elif n is PointLight2D:
			var L := n as PointLight2D
			_lights.append(L)
			var e0: float = L.energy * clampf(power, 0.6, 1.8)
			if o.has("col") and L.has_meta("tint"):
				L.color = o["col"]
			var tw := create_tween()
			tw.tween_property(L, "energy", e0, 0.06).from(0.0)
			tw.tween_property(L, "energy", e0 * 0.8, maxf(0.05, dur - 0.06))
			tw.tween_property(L, "energy", 0.0, 0.3)
		elif n is Sprite2D and n.name == "Glow":
			# brilho que pulsa e cresce enquanto o golpe carrega
			var g := n as Sprite2D
			if o.has("col"):
				g.modulate = Color(o["col"], 0.0)
			var tg := create_tween()
			tg.tween_property(g, "modulate:a", 0.9, dur).from(0.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tg.parallel().tween_property(g, "scale", Vector2.ONE * 1.25 * power, dur).from(Vector2.ONE * 0.3)
			tg.tween_property(g, "modulate:a", 0.0, 0.12)
	get_tree().create_timer(dur + max_life + 0.5).timeout.connect(queue_free)

func _process(_dt: float) -> void:
	# as luzes de fogo tremem
	for L in _lights:
		if is_instance_valid(L) and L.has_meta("flicker"):
			L.texture_scale = float(L.get_meta("base_scale", 1.0)) * randf_range(0.9, 1.1)
