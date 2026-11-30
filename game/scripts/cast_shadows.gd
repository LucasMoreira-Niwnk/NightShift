extends Node3D

# Sombra da lanterna, agora real e na GPU.
#
# No Godot 4.0 com o renderer Compatibility a spot light nao projetava sombra,
# entao cada objeto ganhava uma copia preta deitada no chao, posicionada por
# raycast na CPU. No 4.7 (Forward+) a propria lanterna projeta sombra: a placa
# faz o trabalho, a CPU nao faz mais raycast por objeto, e a sombra cai em tudo,
# nao so no chao. Nao e o mesmo visual da sombra falsa.

var game: Node

func _ready() -> void:
	var luz: SpotLight3D = game.player.flashlight
	if luz == null: return
	luz.shadow_enabled = true
	# Folga para a lente colada na camera nao sombrear o proprio cano.
	luz.shadow_bias = 0.06
	luz.shadow_normal_bias = 1.5
