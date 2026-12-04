extends Node
## ==============================================================================
## NIGHTSHIFT — FILTROS DE IMAGEM (Configurações > Qualidade de luz > Filtros)
## ==============================================================================
## FAMÍLIA: Render (res://scripts/screen_filters.gd)
## QUEM CRIA: chapter_world.gd, logo depois do WorldEnvironment.
## QUEM APLICA: game_settings.gd, com a chave "filtro" das preferências.
## OBJETIVO DO AGENTE:
##   Cada filtro é um pacote de ajustes nativos do Godot (Environment, atributos
##   da câmera do jogador) mais, se preciso, um passe de tela. "nenhum" devolve
##   exatamente o que o cenário tinha antes: os valores originais do Environment
##   são guardados na primeira troca, então o visual de terror do jogo não
##   depende de ninguém lembrar dos números dele aqui.
##   Para incluir um filtro: some uma entrada em NOMES e um ramo em aplicar().
## ==============================================================================

# Chave gravada nas preferências -> rótulo do botão na tela de configurações.
const NOMES := {
	"nenhum": "Nenhum (padrão)",
	"anime": "Anime — composição",
}

# Tudo que algum filtro mexe no Environment. É o que é salvo e restaurado.
const PROPRIEDADES := [
	"adjustment_enabled", "adjustment_brightness", "adjustment_contrast", "adjustment_saturation",
	"glow_hdr_threshold", "glow_intensity", "glow_bloom", "glow_blend_mode",
	"fog_enabled", "fog_light_color", "fog_light_energy", "fog_density",
	"tonemap_mode", "tonemap_white",
]

var game: Node
var environment: Environment
var atual := "nenhum"
var original := {}
var camada: CanvasLayer
var degrade: ColorRect

func _ready() -> void:
	# Camada 7: abaixo do grão (8), que continua por cima de tudo que é imagem,
	# e abaixo do HUD (10+), que segue limpo para leitura.
	camada = CanvasLayer.new()
	camada.layer = 7
	add_child(camada)
	degrade = ColorRect.new()
	degrade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	degrade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/anime_compositing.gdshader")
	degrade.material = material
	camada.add_child(degrade)
	camada.visible = false

func aplicar(nome: String) -> void:
	if not NOMES.has(nome): nome = "nenhum"
	if nome == atual: return
	if original.is_empty(): guardar_original()
	restaurar()
	atual = nome
	match nome:
		"anime":
			anime()

func guardar_original() -> void:
	for propriedade in PROPRIEDADES:
		original[propriedade] = environment.get(propriedade)

func restaurar() -> void:
	for propriedade in original:
		environment.set(propriedade, original[propriedade])
	camada.visible = false
	if game.player != null and game.player.camera != null:
		game.player.camera.attributes = null

# Composição de anime (撮影): foco seletivo, difusão nas altas luzes, névoa
# atmosférica, preto levantado e degradê de cima para baixo. O sombreamento
# chapado do desenho em si (cel shading) é material, não filtro, e fica de fora.
func anime() -> void:
	# Versão para terror: a composição de anime fica (difusão, foco, aberração,
	# degradê), mas sem o preto levantado das referências, que são cenas claras
	# de dia. Aqui a imagem escurece um pouco em vez de clarear.
	environment.adjustment_enabled = true
	environment.adjustment_brightness = 0.85
	environment.adjustment_contrast = 1.0
	environment.adjustment_saturation = 1.05
	# Difusão: as altas luzes vazam num halo largo e fraco, em vez do bloom
	# pontual que só o Mêmesis aciona. Contida, para não acender o escuro.
	environment.glow_hdr_threshold = 0.8
	environment.glow_intensity = 0.55
	environment.glow_bloom = 0.08
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	# Profundidade pelo escuro: o que está longe afunda numa névoa quase preta,
	# o inverso da névoa clara das referências. A primeira versão, clara,
	# acendia o vazio do prédio e deixava tudo leitoso.
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.09, 0.08, 0.07)
	environment.fog_light_energy = 1.0
	environment.fog_density = 0.02
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_white = 6.0
	# Foco seletivo bem gradual, na escala do corredor principal (20 m): começa
	# a borrar a 4,5 m e só chega ao desfoque cheio a ~24,5 m, o fundo do
	# corredor visto da recepção. Transições curtas (4 m, depois 16 m) borravam portas e
	# piso do meio do corredor cedo demais.
	if game.player != null and game.player.camera != null:
		var foco := CameraAttributesPractical.new()
		foco.dof_blur_far_enabled = true
		foco.dof_blur_far_distance = 4.5
		foco.dof_blur_far_transition = 20.0
		# Borrão final contido: o fundo amolece, mas não vira mancha.
		foco.dof_blur_amount = 0.05
		game.player.camera.attributes = foco
	camada.visible = true
