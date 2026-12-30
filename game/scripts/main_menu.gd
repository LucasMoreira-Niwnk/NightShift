extends CanvasLayer
# Menu principal sobre o próprio mundo: a câmera do jogador fica parada no
# estacionamento, diante do Vesper na chuva, enquanto o menu está aberto.
# Novo turno, continuar o checkpoint, escolher capítulo, configurações, sair.
const Style = preload("res://scripts/ui_style.gd")
const Data = preload("res://scripts/late_data.gd")
var game: Node
var active := false
# Carregando para jogar: o menu já não responde, mas o turno ainda não começou.
var saindo := false
var root: Control
var main_list: VBoxContainer
var chapter_list: VBoxContainer
var ask_list: VBoxContainer
var chapter_buttons: Array = []
var continue_button: Button
var continue_note: Label
var drift := 0.0
var fade: ColorRect

func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.theme = Style.theme()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Escurece da esquerda para a direita: o texto lê bem e o prédio aparece.
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.0, 0.0, 0.0, 0.92))
	gradient.set_color(1, Color(0.0, 0.0, 0.0, 0.05))
	gradient.add_point(0.45, Color(0.0, 0.0, 0.0, 0.7))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 256
	texture.height = 4
	var shade := TextureRect.new()
	shade.texture = texture
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var side := MarginContainer.new()
	side.add_theme_constant_override("margin_left", 96)
	side.add_theme_constant_override("margin_top", 64)
	side.add_theme_constant_override("margin_bottom", 64)
	root.add_child(side)
	side.anchor_bottom = 1.0
	side.offset_right = 620
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	side.add_child(column)
	var kicker := text(column, "VIGILÂNCIA NOTURNA · TURNO 020", 15, Style.ACCENT)
	kicker.add_theme_font_override("font", Style.display_font(4, 0.4))
	var logo := text(column, "NIGHTSHIFT", 84, Style.TEXT)
	logo.add_theme_font_override("font", Style.display_font(14, 0.9))
	var tagline := text(column, "Edifício Vesper  ·  14/11/2008  ·  23h57", 19, Style.MUTED)
	tagline.add_theme_font_override("font", Style.display_font(2, 0.2))
	var rule := ColorRect.new()
	rule.color = Style.ACCENT
	rule.custom_minimum_size = Vector2(180, 2)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(rule)
	var gap := Control.new()
	gap.custom_minimum_size.y = 20
	column.add_child(gap)
	main_list = VBoxContainer.new()
	main_list.add_theme_constant_override("separation", 8)
	main_list.custom_minimum_size.x = 420
	main_list.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(main_list)
	item(main_list, "Novo turno", start_new)
	continue_button = item(main_list, "Continuar", continue_game)
	continue_note = text(main_list, "", 14, Style.MUTED)
	item(main_list, "Capítulos", show_chapters)
	item(main_list, "Configurações", open_settings)
	item(main_list, "Sair", func(): get_tree().quit())
	chapter_list = VBoxContainer.new()
	chapter_list.add_theme_constant_override("separation", 8)
	chapter_list.custom_minimum_size.x = 520
	chapter_list.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	chapter_list.hide()
	column.add_child(chapter_list)
	for index in range(5):
		chapter_buttons.append(item(chapter_list, "", pick_chapter.bind(index + 1)))
	var note := text(chapter_list, "Começar por um capítulo não traz as escolhas dos anteriores (ramal 000, porta de emergência…).", 14, Style.MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item(chapter_list, "Voltar", show_main)
	ask_list = VBoxContainer.new()
	ask_list.add_theme_constant_override("separation", 8)
	ask_list.custom_minimum_size.x = 520
	ask_list.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	ask_list.hide()
	column.add_child(ask_list)
	text(ask_list, "MAIS DESCONFORTO?", 26, Style.TEXT)
	var aviso := text(ask_list, "Nos momentos de tensão, o jogo pode travar a imagem por um instante quando você vira a câmera rápido. É de propósito, para incomodar mais. Pode causar enjoo.", 18, Style.MUTED)
	aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item(ask_list, "Jogar sem isso", answer_discomfort.bind(false))
	item(ask_list, "Ativar", answer_discomfort.bind(true))
	var depois := text(ask_list, "Dá para mudar depois em Configurações > Dificuldade.", 14, Style.MUTED)
	depois.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	root.add_child(footer)
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	footer.offset_left = 96
	footer.offset_top = -50
	footer.offset_bottom = -22
	for entry in [["W A S D", "Mover"], ["E", "Interagir"], ["F", "Lanterna"], ["TAB", "Tablet"], ["J", "Diário"], ["ESC", "Pausa"]]:
		footer.add_child(game.ui.keycap(entry[0], true))
		text(footer, entry[1], 15, Style.MUTED)
		var space := Control.new()
		space.custom_minimum_size.x = 6
		footer.add_child(space)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

func text(parent: Node, value: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	parent.add_child(label)
	return label

func item(parent: Node, value: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = value
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size.y = 46
	button.add_theme_font_size_override("font_size", 22)
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func show_menu() -> void:
	active = true
	visible = true
	game.sound.so_chuva(true)
	root.show()
	fade.color.a = 0.0
	if game.settings.desconforto_perguntado: show_main()
	else: show_ask()
	game.set_player_control(false)
	game.ui.resume_override = back_to_menu
	# A HUD do turno fica escondida atrás do menu.
	game.ui.get_child(0).hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# Plano de abertura: estacionamento, olhando a fachada na chuva.
	game.player.position = Vector3(1.5, 0.1, 23)
	game.player.rotation.y = 0.0
	game.player.camera.rotation.x = 0.07

# Uma vez só, ao abrir o jogo: a resposta fica nas preferências.
func show_ask() -> void:
	main_list.hide()
	chapter_list.hide()
	ask_list.show()
	ask_list.find_children("*", "Button", true, false)[0].grab_focus()

func answer_discomfort(on: bool) -> void:
	game.update_settings({"desconforto_pico": on, "desconforto_perguntado": true})
	show_main()

func show_main() -> void:
	chapter_list.hide()
	ask_list.hide()
	main_list.show()
	var saved: bool = FileAccess.file_exists(game.chapter.save_path) or FileAccess.file_exists(game.chapter.backup_path())
	continue_button.disabled = not saved
	continue_note.text = "Retoma o último checkpoint gravado." if saved else "Nenhum checkpoint gravado ainda."
	main_list.get_child(0).grab_focus()

func show_chapters() -> void:
	var times := ["23h57", "01h00", "02h00", "03h00", "04h00"]
	for index in range(5):
		chapter_buttons[index].text = "%d   %s   ·   %s" % [index + 1, tr(Data.CHAPTER_NAMES[index]), tr(times[index])]
	main_list.hide()
	chapter_list.show()
	chapter_list.get_child(0).grab_focus()

func _process(delta: float) -> void:
	if not active or saindo: return
	drift += delta
	# Respiração lenta da câmera parada, como quem espera no carro.
	game.player.rotation.y = sin(drift * 0.07) * 0.05
	game.player.camera.rotation.x = 0.07 + sin(drift * 0.11) * 0.012

func _input(event: InputEvent) -> void:
	if not active or saindo: return
	if event.is_action_pressed("ui_cancel"):
		if game.ui.modal: back_to_menu()
		elif ask_list.visible: answer_discomfort(false)
		elif chapter_list.visible: show_main()
		get_viewport().set_input_as_handled()

# Escurece, carrega em silêncio e só então devolve o controle.
func leave(then: Callable) -> void:
	if saindo: return
	saindo = true
	game.ui.resume_override = Callable()
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 1.0, 0.45)
	await tween.finished
	root.hide()
	var tela := preload("res://scripts/carregamento.gd").new()
	add_child(tela)
	await tela.aquecer(game, entrar.bind(then))
	tela.queue_free()

func entrar(then: Callable) -> void:
	game.ui.get_child(0).show()
	game.player.rotation.y = 0.0
	game.player.camera.rotation.x = 0.0
	active = false
	saindo = false
	visible = false
	game.sound.so_chuva(false)
	then.call()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func start_new() -> void:
	leave(func():
		game.chapter.elapsed = 0.0
		game.ui.message_age = 0.0
		game.ui.opening()
		game.sound.chegada()
		game.ui.replay_objective())

func continue_game() -> void:
	leave(func(): game.chapter.load_game())

func pick_chapter(number: int) -> void:
	if number == 1:
		start_new()
		return
	leave(func(): game.chapter.late.pular_para(number))

func open_settings() -> void:
	root.hide()
	game.ui.show_settings()
	game.ui.open_modal()

func back_to_menu() -> void:
	game.ui.close_modal()
	game.ui.get_child(0).hide()
	root.show()
	show_main()
	game.set_player_control(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
