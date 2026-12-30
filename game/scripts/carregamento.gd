extends CanvasLayer
# Tela de carregamento "NIGHTSHIFT", muda. Cobre dois momentos:
# - abrir(): o jogo ligando (cenas/abertura.tscn), até o menu aparecer;
# - aquecer(): entre escolher jogar e receber o controle.
# Fica acima de tudo (o menu é a camada 40) e segue rodando com o jogo pausado.
const Style = preload("res://scripts/ui_style.gd")
const CENA := "res://scenes/main.tscn"
# Quantos nós o prédio põe na árvore ao montar; só dá o tamanho da barra.
# ponytail: número medido, não precisa ser exato — se o cenário crescer muito,
# a barra chega ao fim um pouco antes da hora.
const NOS_DO_PREDIO := 23000.0
const REDESENHO_MS := 400
# Com o prédio quase pronto cada redesenho passa de meio segundo: a barra espera
# FOLGA vezes o custo do último, para não atrasar o carregamento em mais de 5%.
const FOLGA := 20
const LARGURA := 320.0
# Um quadro acima disto ainda é travada; abaixo, seguidos, está assentado.
const QUADRO_BOM := 0.05
const QUADROS_BONS := 12
const ESPERA_MAXIMA_MS := 6000
const MINIMO_MS := 2500
var fundo: ColorRect
var barra: ColorRect
var nos := 0
var respondido := 0
var proximo_desenho := 0

func _init() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	fundo = ColorRect.new()
	fundo.color = Color.BLACK
	add_child(fundo)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var logo := legenda("NIGHTSHIFT", 84, Style.TEXT, 14)
	logo.offset_bottom = -40
	var aviso := legenda("CARREGANDO", 15, Style.MUTED, 6)
	aviso.offset_top = 90
	barra = ColorRect.new()
	barra.color = Style.ACCENT
	fundo.add_child(barra)
	barra.set_anchors_preset(Control.PRESET_CENTER)
	barra.offset_left = -LARGURA / 2
	barra.offset_right = LARGURA / 2
	barra.offset_top = 70
	barra.offset_bottom = 72
	progresso(0.0)

func legenda(texto: String, tamanho: int, cor: Color, espaco: int) -> Label:
	var label := Label.new()
	label.text = texto
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", Style.display_font(espaco, 0.6))
	label.add_theme_font_size_override("font_size", tamanho)
	label.add_theme_color_override("font_color", cor)
	fundo.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return label

# Pela escala, e não pelo tamanho: ela vale na hora, mesmo sem o quadro virar.
func progresso(parte: float) -> void:
	barra.scale.x = clampf(parte, 0.001, 1.0)

func abrir() -> void:
	silenciar(true)
	# A tela tem que aparecer antes de o disco começar a trabalhar.
	for i in 3: await get_tree().process_frame
	ResourceLoader.load_threaded_request(CENA)
	while ResourceLoader.load_threaded_get_status(CENA) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	var cena: PackedScene = ResourceLoader.load_threaded_get(CENA)
	progresso(0.08)
	await get_tree().process_frame
	# O prédio é montado de uma vez só, sem devolver o quadro. Cada nó que entra
	# é a chance de redesenhar a barra e responder ao Windows, senão ele acha que
	# o jogo travou. Teclas e cliques ficam de fora até o fim.
	var janela := get_tree().root
	janela.gui_disable_input = true
	janela.disable_3d = true
	get_tree().node_added.connect(no_montado)
	get_tree().change_scene_to_packed(cena)
	var game: Node = get_tree().current_scene
	while game == null or game.get("scenery_applied") != true:
		await get_tree().process_frame
		game = get_tree().current_scene
	get_tree().node_added.disconnect(no_montado)
	await assentar_predio(game)
	janela.disable_3d = false
	await quadros_calmos()
	janela.gui_disable_input = false
	if game.main_menu.active: await revelar()
	else: await aquecer(game)
	queue_free()

func no_montado(_no: Node) -> void:
	nos += 1
	var agora := Time.get_ticks_msec()
	if agora - respondido < REDESENHO_MS: return
	respondido = agora
	DisplayServer.process_events()
	if agora < proximo_desenho: return
	progresso(0.08 + 0.87 * nos / NOS_DO_PREDIO)
	RenderingServer.force_draw()
	var fim := Time.get_ticks_msec()
	proximo_desenho = fim + (fim - agora) * FOLGA

# O prédio se reorganiza (camadas, materiais iguais, sombras, luz assada) em
# quadros contados, até o 600. Cada vez custa mais de um segundo, e as últimas
# caíam com o jogador já andando. Com tudo montado, basta fazer aqui.
func assentar_predio(game: Node) -> void:
	var world: Node = game.world
	for i in 3: await get_tree().process_frame
	await get_tree().physics_frame
	# Primeiro as malhas e materiais, depois o alcance, que é medido neles.
	world.tag_ticks = world.RETAG_AT.max() - 1
	while world.tag_ticks <= world.RETAG_AT.max() or world.baked_light.pendente: await get_tree().process_frame
	var marcos: Array = world.light_culling.REFRESH_AT
	for quadro in [marcos.min(), marcos.max()]:
		world.light_culling.ticks = quadro - 1
		for i in 2: await get_tree().process_frame
	progresso(1.0)

func quadros_calmos() -> void:
	var bons := 0
	var limite := Time.get_ticks_msec() + ESPERA_MAXIMA_MS
	while bons < QUADROS_BONS and Time.get_ticks_msec() < limite:
		await get_tree().process_frame
		bons = bons + 1 if get_process_delta_time() < QUADRO_BOM else 0

# A placa só prepara cada material quando ele aparece pela primeira vez: uma
# câmera à parte olha o prédio inteiro atrás da tela preta, com o jogo pausado,
# para nada da história andar. `entrar` põe o jogador no lugar.
func aquecer(game: Node, entrar: Callable = Callable()) -> void:
	silenciar(true)
	get_tree().root.gui_disable_input = true
	progresso(0.0)
	var comeco := Time.get_ticks_msec()
	await get_tree().process_frame
	var world: Node = game.world
	var pausado := get_tree().paused
	get_tree().paused = true
	var camera := Camera3D.new()
	camera.fov = game.player.camera.fov
	camera.far = game.player.camera.far
	camera.cull_mask = game.player.camera.cull_mask | world.UPPER_LAYER
	add_child(camera)
	camera.make_current()
	var setor: bool = world.research.root_research.visible
	world.research.root_research.show()
	var pontos: Array = world.doors.values().map(func(porta): return porta.global_position)
	for i in pontos.size():
		for lado in 4:
			camera.global_position = Vector3(pontos[i].x, pontos[i].y + 1.5, pontos[i].z)
			camera.rotation.y = lado * PI / 2
			await get_tree().process_frame
		progresso(0.9 * (i + 1) / pontos.size())
	await mostrar(camera, world.figure)
	world.research.root_research.visible = setor
	game.player.camera.make_current()
	camera.queue_free()
	get_tree().paused = pausado
	if entrar.is_valid(): entrar.call()
	game.set_player_control(false)
	# O que fica na mão também precisa de um quadro na tela.
	var mao: bool = game.player.hand.visible
	game.player.hand.show()
	var relogio = game.player.get("relogio")
	if relogio != null: relogio.show()
	for i in 2: await get_tree().process_frame
	game.player.hand.visible = mao
	await quadros_calmos()
	while Time.get_ticks_msec() - comeco < MINIMO_MS: await get_tree().process_frame
	progresso(1.0)
	get_tree().root.gui_disable_input = false
	game.set_player_control(true)
	await revelar()

# O vulto, visto de perto uma vez: o primeiro susto não pode engasgar.
func mostrar(camera: Camera3D, corpo: Node3D) -> void:
	var antes := corpo.visible
	corpo.show()
	camera.global_position = corpo.global_position + Vector3(0, 1.2, 2.5)
	camera.rotation.y = 0.0
	for i in 2: await get_tree().process_frame
	corpo.visible = antes

func revelar() -> void:
	silenciar(false)
	var tween := create_tween()
	tween.tween_property(fundo, "modulate:a", 0.0, 0.8)
	await tween.finished

func silenciar(mudo: bool) -> void:
	AudioServer.set_bus_mute(0, mudo)

func _exit_tree() -> void:
	silenciar(false)
	get_tree().root.gui_disable_input = false
	get_tree().root.disable_3d = false
