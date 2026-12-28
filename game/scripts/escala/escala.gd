extends RefCounted
## Põe o prédio montado na medida do personagem. Só mede e move: não cria sala,
## não muda história. A ordem importa: a mesa desce por último, levando o que está
## em cima já na forma certa.

static func aplicar(game: Node) -> void:
	preload("res://scripts/escala/luminarias.gd").aplicar(game)
	preload("res://scripts/escala/teto.gd").aplicar(game)
	preload("res://scripts/escala/portas.gd").aplicar(game)
	preload("res://scripts/escala/formas.gd").aplicar(game)
	preload("res://scripts/escala/mesas.gd").aplicar(game)
	refazer_sombras(game.shadows)

# A sombra da lanterna (cast_shadows.gd) copiou cada peça no tamanho de antes.
static func refazer_sombras(sombras: Node3D) -> void:
	sombras.casters = sombras.casters.map(func(antiga):
		antiga.shadow.free()
		return sombras.build(antiga.source))
