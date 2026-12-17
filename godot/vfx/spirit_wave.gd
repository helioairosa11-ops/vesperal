extends Node2D
## Onda da Lâmina do Espírito (cena: vfx/spirit_wave.tscn). As animações estão no AnimationPlayer:
## "spawn" (o vitral abre-se) e "pulse" (respira enquanto voa). Afina-se tudo na linha do tempo do editor.
func _ready() -> void:
	var ap := $AnimationPlayer as AnimationPlayer
	ap.play("spawn")
	ap.queue("pulse")
	$Trail.emitting = true
