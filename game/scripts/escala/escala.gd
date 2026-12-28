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
