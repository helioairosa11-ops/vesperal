extends ColorRect
## Faixa de erva (life/grass.tscn): o shader desenha as lâminas; aqui só se diz ao shader onde está a heroína.
var world
func _process(_d: float) -> void:
	var m := material as ShaderMaterial
	if m == null or world == null or world.player == null:
		return
	m.set_shader_parameter("rect_size", size)
	var p: Vector2 = world.player.position - global_position
	var near: bool = p.y > -40.0 and p.y < size.y + 30.0
	m.set_shader_parameter("player_x", p.x if near else -9999.0)
