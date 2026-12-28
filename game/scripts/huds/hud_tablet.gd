class_name HUDTablet
extends Control

const Idioma = preload("res://scripts/idioma.gd")
signal task_toggled(task_name: String, completed: bool)
var game: Node
var map: Control
var hint_label: Label
var state_label: Label
var note_list: VBoxContainer
var note_buttons := {}
var note_count: Label
var clipboard: SubViewportContainer
var alert_label: Label
var signature := ""
var live_preview: TextureRect
var preview_status: Label
var entries: Dictionary = {}
# Botões de andar: -1 acompanha o jogador, os outros seguem live_floor_map.gd.
var floor_buttons := {}

func label(parent: Node, text: String, font_size: int = 16) -> Label:
	var item := Label.new()
	item.text = text
	item.add_theme_font_size_override("font_size",font_size)
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(item)
	return item

func action(parent: Node, text: String, callback: Callable) -> Button:
	var item := Button.new()
	item.text = text
	item.pressed.connect(callback)
	parent.add_child(item)
	return item

func _ready() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = preload("res://scripts/ui_style.gd").theme()
	var background := ColorRect.new()
	background.color = Color(0.015,0.025,0.03,0.98)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+edge,22)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",12)
	margin.add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	var heading := label(header,"VESPER / TABLET DE RONDA",21)
	heading.size_flags_horizontal = SIZE_EXPAND_FILL
	action(header,"Guardar [Tab / Esc]",func():
		if game != null: game.toggle_tablet())
	state_label = label(column,"SEM CONEXÃO COM O TURNO",13)
	var tabs := TabContainer.new()
	tabs.size_flags_vertical = SIZE_EXPAND_FILL
	column.add_child(tabs)
	var map_page := HBoxContainer.new()
	map_page.name = "Mapa e dicas"
	tabs.add_child(map_page)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 2.2
	map_page.add_child(left)
	var tools := HBoxContainer.new()
	left.add_child(tools)
	var floors := {-1: "Piso atual", 0: "Térreo", 1: "2º andar", 2: "3º — SEM REGISTRO", 3: "Subsolo"}
	for index in floors:
		floor_buttons[index] = action(tools,floors[index],func(): map.floor_mode = index)
		floor_buttons[index].toggle_mode = true
	action(tools,"−",func(): map.zoom = maxf(1.0,map.zoom-0.5))
	action(tools,"+",func(): map.zoom = minf(3.0,map.zoom+0.5))
	action(tools,"Centralizar",func(): map.zoom = 1.0; map.floor_mode = -1)
	map = preload("res://scripts/huds/live_floor_map.gd").new()
	map.game = game
	map.clip_contents = true
	left.add_child(map)
	label(left,"▲ Daniel / direção   ■ Câmera   ▬ Porta: verde aberta · âmbar fechada",12)
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 310
	right.size_flags_horizontal = SIZE_EXPAND_FILL
	map_page.add_child(right)
	label(right,"PRÓXIMA AÇÃO / DICA DO TURNO",16)
	hint_label = label(right,"Abra uma partida para acompanhar a ronda.",18)
	preview_status = label(right,"CÂMERA SELECIONADA NO TERMINAL",12)
	live_preview = TextureRect.new()
	live_preview.custom_minimum_size = Vector2(280,155)
	live_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	live_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	right.add_child(live_preview)
	alert_label = label(right,"Nenhuma ocorrência registrada.",14)
	var notes := HBoxContainer.new()
	notes.name = "Notas lidas"
	tabs.add_child(notes)
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 300
	notes.add_child(side)
	note_count = label(side,"",16)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	side.add_child(scroll)
	note_list = VBoxContainer.new()
	note_list.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(note_list)
	label(side,"Clique na folha para passar; no alto dela, para voltar.\nSetas e roda do mouse também passam as folhas.",12)
	clipboard = preload("res://scripts/huds/notes_clipboard.gd").new()
	clipboard.size_flags_horizontal = SIZE_EXPAND_FILL
	notes.add_child(clipboard)
	clipboard.turned.connect(mark_open_note)
	refresh_notes()

# Só refaz a lista e as folhas quando algum texto mudou de verdade.
func refresh_notes() -> void:
	var folder := []
	if game != null:
		entries = game.ui.document_entries()
		for id in game.chapter.documents:
			if entries.has(id): folder.append({"id": id, "title": Idioma.t(entries[id][0]), "text": Idioma.t(entries[id][1])})
	if folder.is_empty(): folder.append({"id": "", "title": tr("Arquivo pessoal de Daniel"), "text": tr("Somente documentos já lidos aparecem aqui. As notas acompanham o checkpoint.")})
	if game != null:
		folder.append({"id": "transcript", "title": tr("Registro do turno"), "text": Idioma.t("\n\n".join(game.chapter.transcript))})
		folder.append({"id": "history", "title": tr("Ocorrências registradas"), "text": Idioma.t("\n".join(game.chapter.history) if not game.chapter.history.is_empty() else "Nenhuma ocorrência registrada.")})
	if folder == clipboard.documents: return
	for child in note_list.get_children():
		note_list.remove_child(child)
		child.queue_free()
	note_buttons = {}
	label(note_list,tr("LIDOS / %02d") % folder.filter(func(note): return not note.id in ["", "transcript", "history"]).size(),13)
	var names := {"transcript": "Mensagens e diálogos", "history": "Histórico de ocorrências"}
	for note in folder:
		if note.id == "": continue
		note_buttons[note.id] = action(note_list,names.get(note.id,note.title),read_entry.bind(note.id))
		note_buttons[note.id].toggle_mode = true
		# O contorno de foco é igual à marca de "aberta"; as setas já são da prancheta.
		note_buttons[note.id].focus_mode = FOCUS_NONE
	clipboard.show_documents(folder)

func mark_open_note() -> void:
	var sheet: Dictionary = clipboard.sheets[clipboard.current]
	for id in note_buttons: note_buttons[id].set_pressed_no_signal(id == sheet.id)
	note_count.text = "%d / %d" % [note_buttons.keys().find(sheet.id) + 1, note_buttons.size()]
	if sheet.parts > 1: note_count.text += "   ·   " + tr("folha %d de %d") % [sheet.part + 1, sheet.parts]
	if note_buttons.has(sheet.id): note_list.get_parent().ensure_control_visible(note_buttons[sheet.id])

# Um andar só aparece na lista depois que a história deixa chegar nele.
func floor_unlocked(index: int) -> bool:
	match index:
		1: return game.chapter.stage >= 9 or game.chapter.has_flag("fault_inspected")
		2: return game.chapter.stage >= 20
		3: return game.chapter.stage >= 37
	return true

func refresh_floors() -> void:
	# Checkpoint antigo carregado com um andar escolhido que ele ainda não tem.
	if not floor_unlocked(map.floor_mode): map.floor_mode = -1
	for index in floor_buttons:
		floor_buttons[index].visible = floor_unlocked(index)
		floor_buttons[index].set_pressed_no_signal(index == map.floor_mode)

func read_entry(id: String) -> void:
	clipboard.open(id)
	mark_open_note() # o botão da folha que já estava aberta não pode desmarcar

func _process(_delta: float) -> void:
	if not is_visible_in_tree() or game == null: return
	hint_label.text = Idioma.t(game.chapter.objective())
	state_label.text = tr("%s  /  %s  /  CAPÍTULO %d  /  LOCALIZAÇÃO ATUALIZADA") % [game.world.clocks[0].displayed_time,tr(game.ui.zone_label.text),game.chapter.chapter_number()]
	refresh_floors()
	var selected: int = game.computer.selected
	var signal_ok: bool = game.computer.monitor_power and not (game.computer.signal_lost and selected == 1) and (not selected in [3, 4] or game.chapter.has_flag("cam04_restored"))
	preview_status.text = "CAM-%s / " % game.computer.camera_names[selected].substr(0,2) + tr("AO VIVO" if signal_ok else "SEM SINAL / TERMINAL DESLIGADO" if not game.computer.monitor_power else "SEM SINAL")
	live_preview.texture = game.computer.feed.get_texture() if signal_ok else null
	alert_label.text = game.chapter.history.back() if not game.chapter.history.is_empty() else "Nenhuma ocorrência registrada."
	var current := TranslationServer.get_locale() + str(game.chapter.documents) + str(game.chapter.stage) + str(game.chapter.history.size()) + str(game.chapter.transcript.back() if not game.chapter.transcript.is_empty() else "")
	if current != signature:
		signature = current
		refresh_notes()

func set_alert(active: bool, text: String = "") -> void:
	if alert_label != null: alert_label.text = text if active else "Nenhum alerta."
