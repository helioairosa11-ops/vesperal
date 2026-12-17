extends Node2D
## Cena de ambiente de uma sala ou região (névoa, nuvens, luz, partículas), feita com nós do Godot.
## Abre-se no editor e ajusta-se tudo no Inspector. Este script só a mantém presa à câmara:
##  - ColorRect com shader: estica ao ecrã; metadata "par" = quanto se move com a câmara (paralaxe)
##  - GPUParticles2D: fica no ecrã; metadata "span" = altura (0 topo, 1 fundo) onde nasce; a largura cobre o ecrã
## O nó "Back" fica atrás da sala; o nó "Front" à frente de tudo.

var world

func _process(_d: float) -> void:
	if world == null or world.cam == null or world.room == null:
		return
	var vs := get_viewport_rect().size
	var z: float = world.cam.zoom.x
	var vw := vs.x / z
	var vh := vs.y / z
	var cam: Vector2 = world.cam.get_screen_center_position() - Vector2(vw, vh) / 2.0
	global_position = cam
	var wpos := cam + Vector2(world.room.gx, world.room.gy)
	for n in find_children("*", "", true, false):
		if n is ColorRect:
			n.position = Vector2(-24, -24)
			n.size = Vector2(vw + 48, vh + 48)
			var m := n.material as ShaderMaterial
			if m:
				m.set_shader_parameter("rect_size", n.size)
				m.set_shader_parameter("scroll", wpos * float(n.get_meta("par", 0.1)))
		elif n is GPUParticles2D and n.has_meta("span"):
			# metadata "x0"/"x1": só uma parte da largura (ex.: metade em fogo, metade em gelo)
			var x0: float = float(n.get_meta("x0", 0.0)); var x1: float = float(n.get_meta("x1", 1.0))
			n.position = Vector2(vw * (x0 + x1) / 2.0, vh * float(n.get_meta("span")))
			n.visibility_rect = Rect2(-vw, -vh * 1.5, vw * 2.0, vh * 3.0)
			var pm := n.process_material as ParticleProcessMaterial
			if pm:
				pm.emission_box_extents.x = vw * (x1 - x0) / 2.0 + (80.0 if x1 - x0 > 0.99 else 0.0)
