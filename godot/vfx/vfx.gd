extends Node2D
## Efeito de ataque montado no Godot (abre-se a cena no editor e afina-se no Inspector).
## play(o) posiciona, pinta e anima tudo com Tweens; no fim apaga-se sozinho.
## o: {pos, dir (1/-1), col (Color), power, mode ("swing","cut","slam","stab","spin"), radius}

const ARCS := {
	# [início, fim] do arco em graus (0 = frente, +90 = para baixo), raio relativo, rasto
	"swing": [-115.0, 55.0, 1.0, 0.6], "cut": [-55.0, 55.0, 0.75, 0.5], "slam": [-150.0, 85.0, 1.25, 0.7],
	"spin": [-180.0, 160.0, 0.95, 0.75], "up": [100.0, -100.0, 0.95, 0.6], "air": [-70.0, 80.0, 0.9, 0.6],
}

func play(o: Dictionary) -> void:
	position = o.get("pos", Vector2.ZERO)
	var dir: float = o.get("dir", 1.0)
	var col: Color = o.get("col", Color(1, 0.6, 0.25))
	var power: float = o.get("power", 1.0)
	var arc := get_node_or_null("Arc") as ColorRect
	if arc:
		var mode: String = o.get("mode", "swing")
		var R: float = o.get("radius", 34.0)
		var m := arc.material as ShaderMaterial
		var A: Array = ARCS.get(mode, ARCS["swing"])
		if mode == "stab":
			m.set_shader_parameter("mode", 1)
			# risco para a frente; virado para a esquerda espelha-se à volta do ponto de partida
			arc.size = Vector2(R * 2.2, R * 0.7); arc.position = Vector2(0, -R * 0.35)
			if dir < 0:
				arc.scale.x = -1.0
			m.set_shader_parameter("pix", roundf(R * 1.1))
		else:
			R *= float(A[2]) if not o.has("arc") else 1.0
			arc.size = Vector2(R, R) * 2.0; arc.position = -Vector2(R, R)
			var a0 := deg_to_rad(float(A[0])); var a1 := deg_to_rad(float(A[1]))
			if o.has("arc"):   # o mesmo arco que a arma faz no golpe (weapons.gd), à volta da mão
				a0 = deg_to_rad(float(o["arc"][0])); a1 = deg_to_rad(float(o["arc"][1]))
				m.set_shader_parameter("r_in", 0.38)
			if dir < 0:   # espelho: ângulo a -> PI - a
				a0 = PI - a0; a1 = PI - a1
			m.set_shader_parameter("a0", a0); m.set_shader_parameter("a1", a1)
			m.set_shader_parameter("trail", float(A[3]))
			m.set_shader_parameter("pix", roundf(R * 2.0))   # 1 píxel do rasto = 1 unidade do mundo (como a arte)
		m.set_shader_parameter("col_edge", col)
		m.set_shader_parameter("col_core", col.lerp(Color(1, 0.98, 0.9), 0.8))
		var dur: float = o.get("dur", 0.2)
		var tw := create_tween()
		# mesma curva que a arma (cúbica a sair): a cabeça do rasto vai colada à lâmina, depois a cauda apaga-se
		tw.tween_method(func(v): m.set_shader_parameter("progress", v), 0.0, 1.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(v): m.set_shader_parameter("progress", v), 1.0, 1.0 + float(A[3]), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		if mode != "stab":
			var tw2 := create_tween()
			arc.pivot_offset = arc.size / 2.0
			tw2.tween_property(arc, "scale", Vector2.ONE, dur).from(Vector2.ONE * 0.82).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var shock := get_node_or_null("Shock") as ColorRect
	if shock:
		var S: float = o.get("shock_r", 30.0) * power
		shock.size = Vector2(S, S) * 2.0; shock.position = -Vector2(S, S)
		var sm := shock.material as ShaderMaterial
		sm.set_shader_parameter("rim", Color(col.r, col.g, col.b, 0.55))
		var t3 := create_tween().set_parallel()
		t3.tween_method(func(v): sm.set_shader_parameter("radius", v), 0.05, 0.95, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		t3.tween_method(func(v): sm.set_shader_parameter("fade", v), 1.0, 0.0, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var flash := get_node_or_null("Flash") as Sprite2D
	if flash:
		flash.modulate = Color(col.lerp(Color.WHITE, 0.6), 0.95)
		var t4 := create_tween().set_parallel()
		t4.tween_property(flash, "scale", Vector2.ONE * 1.1 * power, 0.12).from(Vector2.ONE * 0.25).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		t4.tween_property(flash, "modulate:a", 0.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for n in get_children():
		if n is GPUParticles2D:
			var pm := n.process_material as ParticleProcessMaterial
			if n.has_meta("aim") and pm:
				pm.direction = Vector3(dir, float(n.get_meta("aim")), 0)
			if n.has_meta("tint"):
				n.modulate = col.lerp(Color.WHITE, 0.35)
			n.amount = maxi(1, int(n.amount * clampf(power, 0.6, 2.0)))
			n.restart()
			n.emitting = true
	get_tree().create_timer(1.2).timeout.connect(queue_free)
