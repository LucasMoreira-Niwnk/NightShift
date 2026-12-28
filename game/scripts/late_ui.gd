extends RefCounted
# Telas dos puzzles dos capítulos 3–5, montadas sobre o painel modal de
# chapter_ui.gd (mesmo estilo, mesmas teclas E/Esc para sair).
const Data = preload("res://scripts/late_data.gd")
const Style = preload("res://scripts/ui_style.gd")
const Idioma = preload("res://scripts/idioma.gd")
var game: Node
var late: RefCounted
var dvr_open := false
var dvr_slots: Array = []
var dvr_status: Label
var dvr_time: Label
var board_slots: Array = []
var board_view: Label
var rooms_open := false
var room_viewports: Array = []
var keypad_code := ""
var keypad_display: Label
var export_fields: Array = []
var export_feedback: Label

func ui() -> Node:
	return game.ui

func panel_label(text: String, size: int = 18, parent: Node = null) -> Label:
	var label: Label = ui().label_at(parent if parent != null else ui().column, Vector2.ZERO, Idioma.t(text), size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label

func row() -> HBoxContainer:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	ui().column.add_child(line)
	return line

# Guarda um documento no diário sem abrir a janela de leitura.
func record(id: String, heading: String, content: String) -> void:
	var chapter: Node = game.chapter
	if not chapter.documents.has(id): chapter.documents.append(id)
	if not chapter.flags.has("document_records"): chapter.flags.document_records = {}
	chapter.flags.document_records[id] = [heading, content]

# ------------------------------------------------------------ cap. 3
func show_dvr(review: bool = false) -> void:
	ui().clear_panel()
	ui().panel.anchor_top = 0.04
	ui().panel.anchor_bottom = 0.96
	ui().title("DVR — HENRIQUE_17-08-2006")
	panel_label("Assista aos arquivos (o carimbo de tempo fica no canto; use o zoom). Monte a ordem da última noite de Henrique.", 15)
	var view := TextureRect.new()
	view.texture = game.computer.recording.viewport.get_texture()
	view.custom_minimum_size = Vector2(480, 250)
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ui().column.add_child(view)
	dvr_time = panel_label("Selecione um arquivo.", 15)
	dvr_time.modulate = Style.ACCENT
	var files := row()
	var kinds := ["h2006_a", "h2006_b", "h2006_c"]
	for kind in kinds:
		ui().button(tr("Assistir %s") % tr(Data.RECORDINGS[kind][0]), play.bind(kind), files)
	if late.flag("C3_S3_RECORDINGS_SOLVED"): ui().button(tr("Assistir %s") % tr("ARQUIVO D"), play.bind("h2006_d"), files)
	ui().button("Zoom [Z]", toggle_recording_zoom, files)
	if not review and not late.flag("C3_S3_RECORDINGS_SOLVED"):
		var slots := row()
		for kind in kinds: ui().button(tr("Adicionar %s") % tr(Data.RECORDINGS[kind][0]), add_slot.bind(kind), slots)
		ui().button("Reiniciar", reset_slots, slots)
		ui().button("Reconstruir sequência", rebuild_sequence, slots)
		dvr_status = panel_label("", 16)
		refresh_slots()
	else:
		dvr_status = panel_label("Sequência reconstruída: B → C → A. O arquivo D mostra o mesmo segundo em duas câmeras.", 16)
	ui().button("Sair [E / Esc]", ui().close_modal)
	ui().open_modal()
	dvr_open = true

func toggle_recording_zoom() -> void:
	var camera: Camera3D = game.computer.recording.camera
	if camera != null: camera.fov = 42.0 if camera.fov > 50.0 else 75.0

func add_slot(kind: String) -> void:
	if dvr_slots.size() >= 3 or dvr_slots.has(kind): return
	dvr_slots.append(kind)
	refresh_slots()

func reset_slots() -> void:
	dvr_slots = []
	refresh_slots()

func rebuild_sequence() -> void:
	if dvr_slots.size() < 3:
		dvr_status.text = "Preencha os três espaços antes de reconstruir."
		return
	var order := dvr_slots.duplicate()
	dvr_slots = []
	if late.three.check_sequence(order): show_dvr()
	else:
		refresh_slots()
		dvr_status.text += "\n" + Idioma.t(game.ui.subtitle.text)

func refresh_slots() -> void:
	if dvr_status == null: return
	var names := []
	for index in range(3):
		if index < dvr_slots.size(): names.append("[%s %s]" % [tr(Data.RECORDINGS[dvr_slots[index]][0]), Data.RECORDINGS[dvr_slots[index]][2]])
		else: names.append(tr("[  vazio  ]"))
	dvr_status.text = tr("Ordem:  %s") % "  →  ".join(names)

func play(kind: String) -> void:
	var recording: Node = game.computer.recording
	recording.play(kind)
	if dvr_time != null: dvr_time.text = recording.label()

func show_test14() -> void:
	ui().clear_panel()
	ui().title("Terminal — teste comportamental 14")
	ui().text_body(Data.TEST14)
	var choices := row()
	ui().button("Porta esquerda", test_answer.bind(0), choices)
	ui().button("Porta direita", test_answer.bind(1), choices)
	panel_label(tr("Respostas registradas: %d") % late.count("c3_test_answers"), 14).modulate = Style.MUTED
	ui().button("Sair [E / Esc]", ui().close_modal)
	ui().open_modal()

func test_answer(door: int) -> void:
	late.three.answer_test(door)
	show_test14()

# ------------------------------------------------------------ cap. 4
func show_protocol() -> void:
	var text: String = late.four.protocol_text()
	record("c4_protocol", "Protocolo de Vigilância — Revisão 020", text)
	ui().clear_panel()
	ui().title("VESPER// PROTOCOLO — REVISÃO 020")
	var body := panel_label(text, 19)
	body.modulate = Color("e0a040")
	ui().button("Comparar com o protocolo original (diário)", compare_protocols)
	ui().button("Guardar / continuar [E ou Esc]", ui().close_modal)
	ui().open_modal()
	late.four.protocol_read()

func compare_protocols() -> void:
	late.mark("C4_S1_COMPARE")
	record("c4_compare", "Protocolos lado a lado", Data.PROTOCOL_COMPARE)
	ui().document("Protocolos lado a lado — original × revisão 020", Data.PROTOCOL_COMPARE)

func show_emergency() -> void:
	ui().clear_panel()
	ui().title("Saída de emergência — térreo")
	var lines := "VESPER// ABRA A PORTA DE EMERGÊNCIA DO TÉRREO. EVACUAÇÃO PREVENTIVA.\n\nO visor de vidro da porta é pequeno demais para ver daqui."
	if late.flag("c4_report_read"): lines += "\n\nRelatório de contenção, 17/08/2006: 'a porta de emergência do térreo deve permanecer FECHADA.'"
	ui().text_body(lines)
	ui().button("Abrir a porta", late.four.decide.bind("open"))
	ui().button("Manter fechada — travar a barra antipânico", late.four.decide.bind("hold"))
	ui().button("Voltar [Esc]", ui().close_modal)
	ui().open_modal()

func show_validation() -> void:
	var index: int = late.count("c4_validation_questions_seen")
	var question: Array = late.four.question(index)
	ui().clear_panel()
	ui().title("MÍMESIS — BEHAVIORAL VALIDATION")
	panel_label(Idioma.t("Avaliação do operador. Responda de acordo com seu julgamento.\nPergunta %d") % (index + 1), 15).modulate = Style.MUTED
	panel_label(question[0], 22)
	for option in range(3):
		var text: String = tr(question[1][option])
		if option == question[2]: text += "        " + tr("PREVISÃO DO SISTEMA: %d%%") % question[3]
		ui().button(text, validation_answer.bind(option))
	panel_label(game.ui.subtitle.text if index > 0 else "", 15).modulate = Style.ACCENT
	ui().button("Afastar-se do terminal [Esc]", ui().close_modal)
	ui().open_modal()

func validation_answer(option: int) -> void:
	late.four.answer_validation(option)
	if late.stage() == 33: show_validation()

# ------------------------------------------------------------ cap. 5
func show_board() -> void:
	ui().clear_panel()
	ui().title("Laboratório — quadro de cortiça")
	panel_label("Leia os documentos e fixe-os em ordem, do mais antigo ao mais recente.", 15)
	for index in [2, 0, 3, 1]:
		var line := row()
		ui().button(tr("Ler: %s") % tr(Data.INCIDENT_DOCS[index][0]), show_board_doc.bind(index), line)
		ui().button("Fixar no quadro", pin_doc.bind(index), line)
	board_view = panel_label("", 16)
	refresh_board()
	var actions := row()
	ui().button("Soltar todos", clear_board, actions)
	ui().button("Confirmar ordem", confirm_board, actions)
	ui().button("Sair [E / Esc]", ui().close_modal)
	ui().open_modal()

func pin_doc(index: int) -> void:
	if not board_slots.has(index) and board_slots.size() < 4: board_slots.append(index)
	refresh_board()

func clear_board() -> void:
	board_slots = []
	refresh_board()

func confirm_board() -> void:
	if board_slots.size() < 4:
		board_view.text = "Fixe os quatro documentos antes de confirmar."
		return
	var order := board_slots.duplicate()
	board_slots = []
	if late.five.check_board(order):
		ui().close_modal()
		return
	refresh_board()
	board_view.text += "\n" + Idioma.t(game.ui.subtitle.text)

func show_board_doc(index: int) -> void:
	var doc: Array = Data.INCIDENT_DOCS[index]
	record("c5_incident_%d" % index, doc[0], doc[1])
	ui().clear_panel()
	ui().title(doc[0])
	ui().text_body(doc[1])
	ui().button("Voltar ao quadro", show_board)
	ui().open_modal()

func refresh_board() -> void:
	if board_view == null: return
	var names := []
	for index in range(4):
		names.append("%d. %s" % [index + 1, tr(Data.INCIDENT_DOCS[board_slots[index]][0]) if index < board_slots.size() else "—"])
	board_view.text = tr("No quadro:  %s") % "   ".join(names)

func show_transmissions() -> void:
	if room_viewports.is_empty():
		for data in late.basement.room_cameras:
			var viewport := SubViewport.new()
			viewport.size = Vector2i(480, 270)
			viewport.world_3d = game.get_viewport().world_3d
			viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
			game.ui.add_child(viewport)
			var camera := Camera3D.new()
			camera.cull_mask = 5
			camera.fov = 72
			viewport.add_child(camera)
			camera.global_position = data[0]
			camera.look_at(data[1], Vector3.UP)
			camera.current = true
			room_viewports.append(viewport)
	ui().clear_panel()
	ui().panel.anchor_left = 0.03
	ui().panel.anchor_right = 0.97
	ui().panel.anchor_top = 0.05
	ui().panel.anchor_bottom = 0.95
	ui().title("Controle — três transmissões / 04:23")
	panel_label("Só uma é a instância principal: a que dá acesso ao núcleo. Observe relógio, porta e monitor de cada sala.", 15)
	var views := row()
	views.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for index in range(3):
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		views.add_child(box)
		var image := TextureRect.new()
		image.texture = room_viewports[index].get_texture()
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.size_flags_vertical = Control.SIZE_EXPAND_FILL
		image.custom_minimum_size = Vector2(300, 170)
		box.add_child(image)
		ui().button(tr("Selecionar %s") % tr(Data.ROOMS[index][0]), late.five.choose_room.bind(index), box)
	ui().button("Voltar [Esc]", ui().close_modal)
	ui().open_modal()
	rooms_open = true
	for viewport in room_viewports: viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS

func show_keypad() -> void:
	keypad_code = ""
	ui().clear_panel()
	ui().title("MANUTENÇÃO — ACESSO POR MATRÍCULA")
	keypad_display = panel_label("_ _ _", 30)
	var grid := GridContainer.new()
	grid.columns = 5
	ui().column.add_child(grid)
	for digit in range(10):
		ui().button(str(digit), press_digit.bind(digit), grid)
	var actions := row()
	ui().button("Apagar", clear_code, actions)
	ui().button("Confirmar", confirm_code, actions)
	ui().button("Voltar [Esc]", ui().close_modal, actions)
	ui().open_modal()

func press_digit(digit: int) -> void:
	if keypad_code.length() < 4: keypad_code += str(digit)
	keypad_display.text = keypad_code

func clear_code() -> void:
	keypad_code = ""
	keypad_display.text = "_ _ _"

func confirm_code() -> void:
	if late.five.enter_code(keypad_code): return
	keypad_code = ""
	keypad_display.text = "MATRÍCULA NÃO RECONHECIDA"

func show_export() -> void:
	ui().clear_panel()
	ui().title("EXPORTAÇÃO DE INSTÂNCIA")
	panel_label("Autorização: matrícula 006 (já validada na porta).", 15).modulate = Style.MUTED
	var instance := OptionButton.new()
	for number in range(1, 21): instance.add_item("DR-%03d" % number)
	var kind := OptionButton.new()
	for text in ["Réplica", "Divergente"]: kind.add_item(text)
	var destination := OptionButton.new()
	for text in ["Principal", "Partição A", "Partição B"]: destination.add_item(text)
	export_fields = [instance, kind, destination]
	for pair in [["Instância", instance], ["Classe", kind], ["Destino", destination]]:
		var line := row()
		panel_label(pair[0], 18, line).custom_minimum_size.x = 140
		line.add_child(pair[1])
	export_feedback = panel_label("EXPORTAÇÃO PREPARADA — CONFIRMAR NO NÚCLEO." if late.flag("C5_S6_EXPORT_UNLOCKED") else "", 17)
	export_feedback.modulate = Style.ACCENT
	ui().button("Preparar exportação", prepare_export)
	ui().button("Rever evidências no diário", ui().show_journal)
	ui().button("Voltar [Esc]", ui().close_modal)
	ui().open_modal()

func prepare_export() -> void:
	export_feedback.text = late.five.check_export(export_fields[0].selected + 1, export_fields[1].selected, export_fields[2].selected)

func show_decision(options: Array) -> void:
	ui().clear_panel()
	ui().title("NÚCLEO — MÍMESIS")
	panel_label("Comandos disponíveis.", 16).modulate = Style.MUTED
	for ending in options:
		ui().button(Data.ENDING_COMMANDS[ending], late.endings.choose.bind(ending))
	ui().button("Rever o diário", ui().show_journal)
	ui().button("Afastar-se do terminal [Esc]", ui().close_modal)
	ui().open_modal()

func show_confirm(ending: String) -> void:
	ui().clear_panel()
	ui().title(Data.ENDING_COMMANDS[ending])
	ui().text_body("Esta decisão é definitiva. Confirmar?\n\n(O checkpoint foi gravado antes desta escolha: depois você pode carregá-lo e decidir de outro modo.)")
	ui().button("Confirmar", late.endings.confirm.bind(ending))
	ui().button("Cancelar", cancel_confirm)
	ui().open_modal()

func cancel_confirm() -> void:
	late.endings.cancel()
	show_decision(late.endings.available())

func show_epilogue(heading: String, text: String, freeze: String) -> void:
	ui().clear_panel()
	ui().title(heading)
	ui().text_body(text + "\n\n" + freeze)
	ui().button("Créditos", show_credits)
	ui().open_modal()

func show_credits() -> void:
	game.set_player_control(false)
	ui().clear_panel()
	ui().title("NIGHTSHIFT")
	var seen: Array = late.endings.endings_seen()
	var names := []
	for ending in seen: names.append(tr(Data.ENDING_NAMES.get(ending, ending)))
	ui().text_body(Idioma.t("Edifício Vesper — 14/11/2008, 23h57.\nÚltima sincronização externa.\n\nFinais vistos: %d/3\n%s\n\nDaniel Reis · Augusto Ferraz · Henrique Almeida · MÍMESIS") % [seen.size(), "\n".join(names)])
	ui().button("Carregar a decisão final", load_decision)
	ui().button("Jogar novamente", game.get_tree().reload_current_scene)
	ui().button("Sair", game.get_tree().quit)
	ui().open_modal()
	ui().ending = true

func load_decision() -> void:
	ui().ending = false
	ui().close_modal()
	game.chapter.load_game()

# ------------------------------------------------------------ ciclo
func tick(_delta: float) -> void:
	var recording: Node = game.computer.recording
	if dvr_open:
		if not game.ui.modal:
			dvr_open = false
			if recording.active and late.owns_recording(recording.kind) and recording.kind != "infinite": recording.stop()
		elif dvr_time != null and is_instance_valid(dvr_time) and recording.active:
			dvr_time.text = recording.label()
	if rooms_open and not game.ui.modal:
		rooms_open = false
		for viewport in room_viewports: viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
