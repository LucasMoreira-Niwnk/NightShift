extends Node
## ============================================================================
## NIGHTSHIFT — QUALIDADE DE OBJETO
## ============================================================================
## FAMÍLIA: Render (res://scripts/object_quality.gd)
## QUEM CRIA: chapter_world.gd, junto do resto do render.
## OBJETIVO DO AGENTE:
##   Quanto de polígono os modelos usam, em % (20 a 100%). O import do Godot
##   4.7 gera níveis de detalhe (LOD) que caem pela metade (100, 50, 25,
##   12%...), e o `lod_bias` de cada objeto antecipa a troca: com bias baixo o
##   nível mais leve vale já de perto, e a queda por distância parte dele.
## POR QUE `lod_bias` E NÃO TROCAR A MALHA: a primeira versão montava uma malha
##   nova com o LOD escolhido como base. Ler a malha exige trazê-la de volta da
##   GPU, e no render multi-thread cada leitura parava o quadro: 628 modelos,
##   60 a 190 ms cada, ~54 s de jogo travado depois de abrir. Mudar o bias é um
##   número por objeto, sem leitura e sem malha nova.
## AVISO: não é um teto exato. A curva foi calibrada pelas primitivas na
##   recepção: bias 0,1 ≈ teto de 50%, bias 0,025 ≈ teto de 20%.
## ============================================================================

const MINIMO := 0.2

var game: Node
var qualidade := 1.0
var pendente := false

func pronto() -> bool:
	return game.world != null and game.world.tag_ticks > game.world.RETAG_AT.max()

# 100% -> 1, 50% -> 0,1, 20% -> 0,025.
static func bias(valor: float) -> float:
	return pow(10.0, 2.0 * (clampf(valor, MINIMO, 1.0) - 1.0))

func aplicar(valor: float) -> void:
	qualidade = clampf(valor, MINIMO, 1.0)
	# Depois da última etiquetagem, quando o mundo para de trocar malhas.
	pendente = not pronto()
	if not pendente: aplicar_agora()

func _process(_delta: float) -> void:
	if pendente and pronto():
		pendente = false
		aplicar_agora()

func aplicar_agora() -> void:
	var b := bias(qualidade)
	for mesh in game.find_children("*", "GeometryInstance3D", true, false):
		mesh.lod_bias = b
