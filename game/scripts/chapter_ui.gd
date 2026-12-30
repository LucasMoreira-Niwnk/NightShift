extends CanvasLayer

const Style = preload("res://scripts/ui_style.gd")
const Settings = preload("res://scripts/game_settings.gd")
const Idioma = preload("res://scripts/idioma.gd")
var chapter_label: Label
var zone_label: Label
var time_label: Label
var light_label: Label
var inventory_label: Label
var progress_segments: Array = []
var prompt_card: PanelContainer
var caption_card: PanelContainer
var modal_shade: ColorRect
var reticle: Control
var message_age := 0.0

var game: Node
var objective_label: Label
var subtitle: Label
var hint: Label
var panel: PanelContainer
var column: VBoxContainer
var inventory_open := false
var inventory_card: Control
var controls_hint: Control
var status_card: Control
var modal := false
var paused := false
var ending := false
var final_document := false
var breaker_buttons: Array = []

# HUD de jogo: aviso de objetivo/cena, legenda de cinema e leitura em papel.
var scroll: ScrollContainer
var caption_text: RichTextLabel
var caption_source := ""
var banner: PanelContainer
var banner_kicker: Label
var banner_body: Label
var banner_age := 99.0
var banner_hold := 0.0
var last_objective := ""
var last_scene := ""
var mono: Font
var mono_bold: Font
var display: Font
# O menu principal troca o "Continuar" das configurações por "voltar ao menu".
var resume_override: Callable

var scale_caption: Label

func _ready() -> void:
	get_tree().root.size_changed.connect(update_scale_caption)
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	mono = Style.mono_font()
	var bold := FontVariation.new()
	bold.base_font = mono
	bold.variation_embolden = 0.9
	mono_bold = bold
	display = Style.display_font(3, 0.7)
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = Style.theme()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vignette := ColorRect.new()
	vignette.name = "Vignette"
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shade := ShaderMaterial.new()
	shade.shader = Shader.new()
	shade.shader.code = "shader_type canvas_item; void fragment(){ vec2 p = UV - 0.5; p.x *= 1.6; float v = smoothstep(0.42, 0.95, length(p)); COLOR = vec4(0.0, 0.0, 0.0, v * 0.55); }"
	vignette.material = shade
	root.add_child(vignette)
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Dados da missão: continuam existindo (tablet, testes), mas a tela mostra
	# só o aviso que aparece e some.
	var mission := hud_card(root)
	mission.name = "MissionData"
	mission.hide()
	var mission_column := VBoxContainer.new()
	mission.add_child(mission_column)
	chapter_label = label_at(mission_column, Vector2.ZERO, "", 15)
	objective_label = label_at(mission_column, Vector2.ZERO, "", 18)
	subtitle = label_at(mission_column, Vector2.ZERO, "", 18)
	var progress := HBoxContainer.new()
	mission_column.add_child(progress)
	for index in range(9):
		var segment := ColorRect.new()
		segment.custom_minimum_size = Vector2(12, 3)
		progress.add_child(segment)
		progress_segments.append(segment)
	banner = hud_card(root)
	banner.name = "Banner"
	banner.add_theme_stylebox_override("panel", Style.strip(Color(0, 0, 0, 0.62), Style.ACCENT, 4))
	banner.position = Vector2(36, 34)
	banner.custom_minimum_size = Vector2(440, 0)
	var banner_column := VBoxContainer.new()
	banner_column.add_theme_constant_override("separation", 4)
	banner.add_child(banner_column)
	banner_kicker = label_at(banner_column, Vector2.ZERO, "", 13)
	banner_kicker.add_theme_font_override("font", Style.display_font(2, 0.5))
	banner_kicker.modulate = Style.ACCENT
	banner_body = label_at(banner_column, Vector2.ZERO, "", 19)
	banner_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	banner_body.custom_minimum_size.x = 400
	banner.modulate.a = 0.0
	var status := hud_card(root)
	status_card = status
	var status_style := StyleBoxFlat.new()
	status_style.bg_color = Color(0, 0, 0, 0.42)
	status_style.border_color = Style.ACCENT
	status_style.border_width_right = 3
	status_style.content_margin_left = 20
	status_style.content_margin_right = 18
	status_style.content_margin_top = 10
	status_style.content_margin_bottom = 10
	status.add_theme_stylebox_override("panel", status_style)
	status.anchor_left = 1
	status.anchor_right = 1
	status.offset_left = -270
	status.offset_right = -30
	status.offset_top = 30
	status.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var status_column := VBoxContainer.new()
	status_column.add_theme_constant_override("separation", 0)
	status.add_child(status_column)
	zone_label = label_at(status_column, Vector2.ZERO, "RECEPÇÃO", 13)
	zone_label.add_theme_font_override("font", Style.display_font(2, 0.3))
	zone_label.modulate = Style.MUTED
	time_label = label_at(status_column, Vector2.ZERO, "23:57", 40)
	time_label.add_theme_font_override("font", display)
	light_label = label_at(status_column, Vector2.ZERO, "LANTERNA / NÃO COLETADA", 12)
	light_label.add_theme_font_override("font", Style.display_font(2, 0.3))
	light_label.modulate = Style.ACCENT
	for item in [zone_label, time_label, light_label]: item.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	inventory_label = Label.new()
	var inventory := hud_card(root)
	inventory_card = inventory
	inventory.hide()
	inventory.add_child(inventory_label)
	controls_hint = keycap_row(root, [["TAB", "Tablet"], ["I", "Bolsa"], ["J", "Diário"], ["F", "Lanterna"], ["ESC", "Pausa"]])
	controls_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	controls_hint.offset_left = 34
	controls_hint.offset_top = -58
	controls_hint.offset_bottom = -28
	prompt_card = hud_card(root)
	prompt_card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	prompt_card.anchor_left = 0.5
	prompt_card.anchor_right = 0.5
	prompt_card.anchor_top = 0.5
	prompt_card.anchor_bottom = 0.5
	prompt_card.offset_left = -260
	prompt_card.offset_right = 260
	prompt_card.offset_top = 30
	prompt_card.offset_bottom = 70
	var prompt_center := CenterContainer.new()
	prompt_card.add_child(prompt_center)
	var prompt_row := HBoxContainer.new()
	prompt_row.add_theme_constant_override("separation", 12)
	prompt_center.add_child(prompt_row)
	prompt_row.add_child(keycap("E"))
	hint = label_at(prompt_row, Vector2.ZERO, "", 19)
	reticle = preload("res://scripts/reticle.gd").new()
	root.add_child(reticle)
	reticle.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	caption_card = hud_card(root)
	var caption_style := StyleBoxFlat.new()
	caption_style.bg_color = Color(0, 0, 0, 0.58)
	caption_style.set_corner_radius_all(3)
	caption_style.content_margin_left = 26
	caption_style.content_margin_right = 26
	caption_style.content_margin_top = 12
	caption_style.content_margin_bottom = 12
	caption_card.add_theme_stylebox_override("panel", caption_style)
	caption_card.anchor_left = 0.18
	caption_card.anchor_right = 0.82
	caption_card.anchor_top = 1
	caption_card.anchor_bottom = 1
	caption_card.offset_top = -170
	caption_card.offset_bottom = -64
	caption_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	caption_text = RichTextLabel.new()
	caption_text.bbcode_enabled = true
	# Altura fixa: RichTextLabel com fit_content dentro de contêiner entra em
	# laço de redimensionamento no Godot 4.0 e congela o jogo.
	caption_text.fit_content = false
	caption_text.scroll_active = false
	caption_text.custom_minimum_size = Vector2(0, 82)
	caption_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	caption_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption_text.add_theme_font_size_override("normal_font_size", 21)
	caption_text.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	caption_text.add_theme_constant_override("shadow_offset_x", 2)
	caption_text.add_theme_constant_override("shadow_offset_y", 2)
	caption_card.add_child(caption_text)
	modal_shade = ColorRect.new()
	modal_shade.color = Color(0.01, 0.012, 0.014, 0.84)
	root.add_child(modal_shade)
	modal_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_shade.hide()
	panel = PanelContainer.new()
	root.add_child(panel)
	var margin := MarginContainer.new()
	for edge in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 26)
	panel.add_child(margin)
	# PanelContainer cresce até caber o conteúdo; a rolagem externa segura o
	# painel no tamanho das âncoras. A coluna recebe a altura visível em
	# _process: sem isso, listas e textos com rolagem própria colapsavam para
	# altura zero (era o "documento sem texto").
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)
	column = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 12)
	scroll.add_child(column)
	clear_panel()
	panel.hide()

# Abertura do turno. O menu principal chama ao começar uma partida nova.
func opening() -> void:
	var shade := ColorRect.new()
	shade.color = Color.BLACK
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var caption := Label.new()
	caption.text = "14 DE NOVEMBRO DE 2008 — 23H57\nEDIFÍCIO VESPER · SETOR ADMINISTRATIVO"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.add_theme_font_override("font", Style.display_font(6, 0.4))
	caption.add_theme_font_size_override("font_size", 26)
	caption.add_theme_color_override("font_color", Style.TEXT)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tween := create_tween()
	tween.tween_interval(1.4)
	tween.tween_property(shade, "modulate:a", 0.0, 2.5)
	tween.tween_callback(shade.queue_free)

func hud_card(parent: Control) -> PanelContainer:
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(card)
	return card

func keycap(key: String, dark: bool = false) -> PanelContainer:
	var cap := PanelContainer.new()
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap.add_theme_stylebox_override("panel", Style.keycap(dark))
	var label := Label.new()
	label.text = key
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", Style.display_font(1, 0.6))
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Style.TEXT if dark else Color(0.08, 0.08, 0.08))
	cap.custom_minimum_size = Vector2(30, 28)
	cap.add_child(label)
	return cap

func keycap_row(parent: Control, keys: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	for entry in keys:
		row.add_child(keycap(entry[0]))
		var text := label_at(row, Vector2.ZERO, entry[1], 15)
		text.modulate = Style.MUTED
		var gap := Control.new()
		gap.custom_minimum_size.x = 2
		row.add_child(gap)
	return row

func _process(delta: float) -> void:
	message_age += delta
	banner_age += delta
	if panel.visible:
		var room: float = maxf(scroll.size.y - 16.0, 0.0)
		if absf(column.custom_minimum_size.y - room) > 1.0: column.custom_minimum_size.y = room
	if game.player == null or game.chapter == null: return
	var point: Vector3 = game.player.position
	var zone := "CORREDOR PRINCIPAL"
	if game.world.is_outdoors(point): zone = "EXTERIOR / ESTACIONAMENTO"
	elif point.z > 4: zone = "RECEPÇÃO"
	elif point.x < -2 and point.z > -2: zone = "SEGURANÇA"
	elif point.x > 2: zone = "ARQUIVO"
	elif point.x < -2 and point.z < -6: zone = "SALA TÉCNICA"
	if game.world.staircases.is_service(point): zone = "ESCADA / PASSAGEM DE SERVIÇO"
	elif game.world.staircases.is_main(point): zone = "ESCADARIA PRINCIPAL"
	elif point.y > 3.5:
		zone = "2º / CORREDOR ADMINISTRATIVO"
		if point.x < -1.6: zone = "2º / ADMINISTRAÇÃO" if point.z < -4 else "2º / SALA DE TI"
		elif point.x > 1.6: zone = "2º / SALA DE REUNIÕES"
	if game.exploration != null:
		var explored_zone: String = game.exploration.zone(point)
		if not explored_zone.is_empty(): zone = explored_zone
	var sector_zone: String = game.chapter.late.zone(point) if game.chapter.late.prepared else ""
	if not sector_zone.is_empty(): zone = sector_zone
	zone_label.text = zone
	time_label.text = game.world.clocks[0].displayed_time
	light_label.text = "LANTERNA · NÃO COLETADA"
	if game.player.has_flashlight and game.player.flashlight:
		light_label.text = "LANTERNA · LIGADA" if game.player.flashlight.visible else "LANTERNA · DESLIGADA"
	inventory_card.hide()
	var free_view: bool = not modal and not paused and not ending
	controls_hint.visible = free_view and game.chapter.elapsed < 40
	if subtitle.text != caption_source:
		caption_source = subtitle.text
		caption_text.text = caption_bbcode(Idioma.t(caption_source))
	if free_view:
		reticle.hovering = not hint.text.is_empty()
		prompt_card.visible = reticle.hovering and game.player.controls_enabled
		caption_card.visible = not subtitle.text.is_empty() and message_age < 16
		caption_card.modulate.a = clampf((16 - message_age) / 2.0, 0, 1)
		var fade_in := clampf(banner_age / 0.35, 0, 1)
		var fade_out := clampf((banner_hold + 0.8 - banner_age) / 0.8, 0, 1)
		banner.modulate.a = minf(fade_in, fade_out)
		banner.visible = banner.modulate.a > 0.01

# Legenda de cinema: quem fala em âmbar, descrições entre colchetes
# esmaecidas, mensagens do prédio (VESPER//) em âmbar inteiro.
func caption_bbcode(text: String) -> String:
	var result := []
	for raw in text.split("\n"):
		var line: String = raw
		var safe := line.replace("[", "[lb]")
		var colon := line.find(": ")
		if line.begins_with("VESPER//") or line.begins_with("MÍMESIS//"):
			result.append("[color=#%s]%s[/color]" % [Style.ACCENT.to_html(false), safe])
		elif line.begins_with("[") or line.begins_with("("):
			result.append("[color=#%s]%s[/color]" % [Color(0.72, 0.76, 0.74).to_html(false), safe])
		elif colon > 0 and colon < 32 and line.substr(0, colon).find(".") < 0:
			var who := line.substr(0, colon).replace("[", "[lb]")
			var said := line.substr(colon + 2).replace("[", "[lb]")
			result.append("[color=#%s]%s[/color]   %s" % [Style.ACCENT.to_html(false), who.to_upper(), said])
		else:
			result.append(safe)
	return "[center]" + "\n".join(result) + "[/center]"

func label_at(parent: Node, location: Vector2, text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.position = location
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	# Texto dentro do painel quebra linha: sem isto a frase longa empurra a
	# largura e o painel vaza para fora da tela em resolucao menor.
	if parent == column:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(label)
	return label

func show_banner(kicker: String, body: String, seconds: float = 6.0) -> void:
	banner_kicker.text = kicker
	banner_body.text = Idioma.t(body)
	banner_hold = seconds
	banner_age = 0.0

# Reapresenta o objetivo atual (ao começar pelo menu, ao fechar o tablet).
func replay_objective() -> void:
	show_banner(chapter_label.text, objective_label.text, 7.0)

func update_objective(stage: int, text: String) -> void:
	var late_data = preload("res://scripts/late_data.gd")
	var number := 1
	var scene := stage
	var scenes := 8
	var titles: Array = preload("res://scripts/chapter_data.gd").TITLES
	if stage >= 37:
		number = 5
		scene = stage - 37
		titles = late_data.TITLES_5
	elif stage >= 28:
		number = 4
		scene = stage - 28
		titles = late_data.TITLES_4
	elif stage >= 19:
		number = 3
		scene = stage - 19
		titles = late_data.TITLES_3
	elif stage >= 9:
		number = 2
		scene = stage - 9
		scenes = 9
		titles = preload("res://scripts/chapter_two_data.gd").TITLES
	chapter_label.text = tr("CAPÍTULO %d  /  %02d — %s") % [number, mini(scene + 1, scenes), tr(titles[mini(scene, titles.size() - 1)]).to_upper()]
	objective_label.text = Idioma.t(text)
	for index in range(progress_segments.size()):
		progress_segments[index].visible = index < scenes
		progress_segments[index].color = Style.ACCENT if index <= scene else Color(0.14, 0.2, 0.18)
	if chapter_label.text != last_scene:
		last_scene = chapter_label.text
		last_objective = text
		show_banner(chapter_label.text, text, 7.0)
	elif text != last_objective:
		last_objective = text
		show_banner("OBJETIVO ATUALIZADO", text, 6.0)

func say(text: String) -> void:
	subtitle.text = text
	message_age = 0

func clear_panel() -> void:
	panel.anchor_left = 0.15
	panel.anchor_right = 0.85
	panel.anchor_top = 0.1
	panel.anchor_bottom = 0.9
	panel.offset_left = 0
	panel.offset_right = 0
	panel.offset_top = 0
	panel.offset_bottom = 0
	panel.remove_theme_stylebox_override("panel")
	column.custom_minimum_size.y = 0
	for child in column.get_children():
		column.remove_child(child)
		child.queue_free()

func title(text: String) -> void:
	var head := label_at(column, Vector2.ZERO, Idioma.t(text), 30)
	head.add_theme_font_override("font", display)
	# Folga no topo: a rolagem cortava o acento das maiúsculas.
	var room := StyleBoxEmpty.new()
	room.content_margin_top = 8
	head.add_theme_stylebox_override("normal", room)
	var rule := ColorRect.new()
	rule.color = Style.ACCENT
	rule.custom_minimum_size = Vector2(120, 2)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(rule)

func button(text: String, callback: Callable, parent: Node = null) -> Button:
	var control := Button.new()
	control.text = text
	control.custom_minimum_size.y = 40
	control.alignment = HORIZONTAL_ALIGNMENT_LEFT
	control.pressed.connect(callback)
	if parent == null: parent = column
	parent.add_child(control)
	return control

# Item grande de menu, alinhado à esquerda (pausa e menu principal).
func menu_button(text: String, callback: Callable, parent: Node = null) -> Button:
	var control := button(text, callback, parent)
	control.alignment = HORIZONTAL_ALIGNMENT_LEFT
	control.custom_minimum_size.y = 44
	control.add_theme_font_size_override("font_size", 20)
	return control

func text_body(text: String) -> void:
	var label := Label.new()
	label.text = Idioma.t(text)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", 20)
	column.add_child(label)

func open_modal() -> void:
	modal = true
	# CCTV hides the HUD root; showing a child panel alone cannot reveal it.
	panel.get_parent().show()
	for child in panel.get_parent().get_children():
		if child != panel and child is CanvasItem: child.hide()
	modal_shade.show()
	panel.show()
	game.set_player_control(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func resume() -> void:
	if resume_override.is_valid(): resume_override.call()
	else: toggle_pause()

func resume_button() -> Button:
	return button("Voltar ao menu" if resume_override.is_valid() else "Continuar", resume)

func paper_label(text: String, size: int, color: Color, bold: bool = false) -> Label:
	var label := Label.new()
	label.text = Idioma.t(text)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_override("font", mono_bold if bold else mono)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("line_spacing", 4)
	column.add_child(label)
	return label

# Documento: folha de papel datilografada, centralizada e legível.
func document(heading: String, content: String, final: bool = false) -> void:
	clear_panel()
	panel.add_theme_stylebox_override("panel", Style.paper())
	panel.anchor_left = 0.25
	panel.anchor_right = 0.75
	panel.anchor_top = 0.05
	panel.anchor_bottom = 0.95
	var top := HBoxContainer.new()
	column.add_child(top)
	var keys := keycap_row(top, [["E", "Guardar"], ["ESC", "Fechar"]])
	# No papel: texto de tinta, sem a sombra usada sobre o jogo.
	for child in keys.get_children():
		if child is Label:
			child.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
			child.add_theme_color_override("font_color", Style.PAPER_INK)
			child.modulate = Color.WHITE
	var stamp := paper_label("VESPER · DOCUMENTO RECOLHIDO", 13, Style.DANGER, true)
	column.remove_child(stamp)
	top.add_child(stamp)
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	paper_label(tr(heading).to_upper(), 25, Style.PAPER_INK, true)
	var rule := ColorRect.new()
	rule.color = Style.PAPER_EDGE
	rule.custom_minimum_size = Vector2(0, 2)
	column.add_child(rule)
	var body := paper_label(content, 19, Style.PAPER_INK)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	final_document = final
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	column.add_child(actions)
	var keep := button("Guardar no diário   [E]" if not final else "Guardar relatório   [E]", close_modal, actions)
	keep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if final:
		var stay := button("Ignorar a ligação e permanecer na segurança", func():
			game.chapter.flags.phone_ignored = true
			close_modal(), actions)
		stay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	open_modal()

func show_journal() -> void:
	inventory_open = false
	clear_panel()
	title("Daniel Reis — Diário do turno")
	var entries := document_entries()
	var list_scroll := ScrollContainer.new()
	list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(list_scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	list_scroll.add_child(list)
	button("Rever mensagens e diálogos", func(): document("Registro do turno", "\n\n".join(game.chapter.transcript)), list)
	button("Histórico de ocorrências", func(): document("Ocorrências", "\n".join(game.chapter.history)), list)
	for id in game.chapter.documents:
		if entries.has(id):
			var entry: Array = entries[id]
			button(entry[0], func(): document(entry[0], entry[1]), list)
	button("Voltar ao turno [E / Esc]", close_modal)
	open_modal()

func show_floor_plan(texture: Texture2D, heading: String = "VESPER — Planta do térreo", legend: String = "") -> void:
	clear_panel()
	panel.anchor_left = 0.04
	panel.anchor_right = 0.96
	panel.anchor_top = 0.02
	panel.anchor_bottom = 0.98
	title(heading)
	if not legend.is_empty():
		var info := label_at(column, Vector2.ZERO, legend, 18)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var image := TextureRect.new()
	image.texture = texture
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.size_flags_vertical = Control.SIZE_EXPAND_FILL
	image.custom_minimum_size = Vector2(0, 420)
	column.add_child(image)
	button("Voltar [E / Esc]", close_modal)
	open_modal()

func close_modal() -> void:
	if ending: return
	inventory_open = false
	modal = false
	panel.hide()
	for child in panel.get_parent().get_children():
		if child != panel and child is CanvasItem and child.name != "MissionData": child.show()
	modal_shade.hide()
	game.set_player_control(not game.computer.active)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if game.computer.active else Input.MOUSE_MODE_CAPTURED
	if game.computer.active: get_child(0).hide()
	final_document = false

func show_breakers() -> void:
	clear_panel()
	panel.anchor_top = 0.05
	panel.anchor_bottom = 0.95
	title("Quadro elétrico — Sala técnica")
	text_body(("F1: reposição instalada." if game.chapter.has_flag("fuse_replaced") else "F1: cartucho ausente/queimado.") + "\nA sequência de partida consta na ordem de manutenção arquivada na administração.\nIsole o quadro antes de substituir o cartucho físico ao lado do painel.")
	breaker_buttons.clear()
	for index in range(4):
		var control := button("", func():
			game.chapter.toggle_breaker(index)
			update_breakers())
		breaker_buttons.append(control)
	update_breakers()
	button("Isolar todos os circuitos / reiniciar sequência", func():
		if game.chapter.has_flag("power"): return
		game.chapter.breakers = [false, false, false, false]
		game.chapter.flags.power_sequence = []
		game.chapter.save_game()
		update_breakers())
	button("Confirmar circuitos", func(): game.chapter.confirm_breakers())
	button("Sair [Esc]", close_modal)
	open_modal()

func show_network_patch() -> void:
	clear_panel()
	title("Patch panel — RACK 2B")
	text_body("Selecione a porta que encaminha a CAM-04 ao gravador. Compare a etiqueta física no corredor com o log da TI.")
	var grid := GridContainer.new()
	grid.columns = 4
	column.add_child(grid)
	for port in range(1, 9):
		button(tr("PORTA %02d") % port, func(): game.chapter.act_two.restore_network(port), grid)
	button("Voltar", close_modal)
	open_modal()

func show_participants() -> void:
	clear_panel()
	title("Reunião — participantes ausentes")
	text_body("Quem consta na ata, mas não possui registro de entrada? Compare os documentos e a gravação da CAM-05 no diário/terminal.")
	var grid := GridContainer.new()
	grid.columns = 2
	column.add_child(grid)
	for index in range(6):
		button(preload("res://scripts/chapter_two_data.gd").NAMES[index], func(): game.chapter.act_two.identify_participant(index), grid)
	button("Voltar", close_modal)
	open_modal()

func update_breakers() -> void:
	var names := ["A — Recepção", "B — Corredor", "C — Arquivo", "D — Subsolo"]
	for index in range(4):
		breaker_buttons[index].text = tr(names[index]) + "  " + tr("[LIGADO]" if game.chapter.breakers[index] else "[DESLIGADO]")

func toggle_pause() -> void:
	if ending: return
	paused = not paused
	get_tree().paused = paused
	if not paused:
		panel.hide()
		for child in panel.get_parent().get_children():
			if child != panel and child is CanvasItem: child.show()
		modal_shade.hide()
		game.set_player_control(true)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	show_pause_menu()
	for child in panel.get_parent().get_children():
		if child != panel and child is CanvasItem: child.hide()
	modal_shade.show()
	panel.show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	game.set_player_control(false)

# Menu de pausa lateral: título do jogo, capítulo atual e itens grandes.
func show_pause_menu(notice: String = "") -> void:
	clear_panel()
	panel.anchor_left = 0.0
	panel.anchor_right = 0.0
	panel.anchor_top = 0.0
	panel.anchor_bottom = 1.0
	panel.offset_right = 470
	var side := StyleBoxFlat.new()
	side.bg_color = Color(0.015, 0.02, 0.024, 0.95)
	side.border_color = Style.ACCENT
	side.border_width_right = 2
	side.content_margin_left = 44
	side.content_margin_right = 30
	side.content_margin_top = 40
	side.content_margin_bottom = 30
	panel.add_theme_stylebox_override("panel", side)
	var logo := label_at(column, Vector2.ZERO, "NIGHTSHIFT", 40)
	logo.add_theme_font_override("font", Style.display_font(8, 0.8))
	var chapter_name := label_at(column, Vector2.ZERO, tr("PAUSADO — %s") % tr(preload("res://scripts/late_data.gd").CHAPTER_NAMES[game.chapter.chapter_number() - 1]), 16)
	chapter_name.add_theme_font_override("font", Style.display_font(2, 0.3))
	chapter_name.modulate = Style.ACCENT
	var where := label_at(column, Vector2.ZERO, "%s  ·  %s" % [time_label.text, tr(zone_label.text)], 15)
	where.modulate = Style.MUTED
	var gap := Control.new()
	gap.custom_minimum_size.y = 8
	column.add_child(gap)
	menu_button("Continuar", toggle_pause)
	menu_button("Salvar checkpoint", func():
		show_pause_menu("Checkpoint salvo." if game.chapter.save_game() else "Não foi possível salvar."))
	menu_button("Carregar checkpoint", func():
		toggle_pause()
		game.chapter.load_game())
	menu_button("Diário do turno", show_journal)
	menu_button("Configurações", show_settings)
	menu_button("Menu principal", func():
		get_tree().paused = false
		get_tree().reload_current_scene())
	menu_button("Sair do jogo", func(): get_tree().quit())
	if not notice.is_empty():
		var info := label_at(column, Vector2.ZERO, notice, 16)
		info.modulate = Style.ACCENT
	var hint_row := keycap_row(column, [["ESC", "Voltar ao turno"]])
	hint_row.size_flags_vertical = Control.SIZE_SHRINK_END

func toggle_row(text: String, pressed: bool, callback: Callable) -> CheckButton:
	var control := CheckButton.new()
	control.text = text
	control.button_pressed = pressed
	control.toggled.connect(callback)
	column.add_child(control)
	return control

# Botões lado a lado em que só um fica marcado. Quem chama redesenha a tela.
func choice_row(options: Dictionary, selected: String, callback: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	column.add_child(row)
	for key in options:
		var control := button(options[key], func(): callback.call(key), row)
		control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		control.alignment = HORIZONTAL_ALIGNMENT_CENTER
		control.toggle_mode = true
		control.set_pressed_no_signal(key == selected)
	return row

func slider_row(text: String, value: float, minimum: float, maximum: float, step: float, suffix: String, callback: Callable) -> HSlider:
	var caption := label_at(column, Vector2.ZERO, "%s: %s%s" % [tr(text), snappedf(value, step), suffix], 18)
	var slider := HSlider.new()
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = step
	slider.value = value
	slider.value_changed.connect(func(changed: float):
		caption.text = "%s: %s%s" % [tr(text), snappedf(changed, step), suffix]
		callback.call(changed))
	column.add_child(slider)
	return slider

func show_discomfort_settings() -> void:
	var effect = game.discomfort
	clear_panel()
	panel.anchor_top = 0.04
	panel.anchor_bottom = 0.96
	title("Dificuldade — desconforto")
	label_at(column, Vector2.ZERO, "A tensão da história aumenta o som grave, o desvio de cor e o rastro ao girar a câmera. Nada disso impede de terminar o jogo.", 16)
	var presets := HBoxContainer.new()
	column.add_child(presets)
	for preset_name in effect.PRESETS:
		button(preset_name, func():
			effect.apply_preset(preset_name)
			game.update_setting("desconforto_nivel", preset_name)
			show_discomfort_settings(), presets)
	toggle_row("Sistema de desconforto ativo", effect.enabled, func(on: bool): game.update_setting("desconforto", on))
	toggle_row("Rastro temporal (ghosting)", effect.trail_enabled, func(on: bool): effect.trail_enabled = on)
	toggle_row("Rastro só em vermelho/azul (aberração dinâmica)", effect.chroma_only, func(on: bool): effect.chroma_only = on)
	toggle_row("Pico de frametime (atrasa o jogo de propósito; pode causar enjoo)", effect.stutter_enabled, func(on: bool): game.update_setting("desconforto_pico", on))
	slider_row("Opacidade do rastro", effect.trail_alpha, 0.0, 0.8, 0.05, "", func(value: float): effect.trail_alpha = value)
	slider_row("Duração do rastro", effect.trail_ms, 50.0, 400.0, 10.0, " ms", func(value: float): effect.trail_ms = value)
	slider_row("Limiar de giro", effect.threshold, 120.0, 900.0, 10.0, " °/s", func(value: float): effect.threshold = value)
	slider_row("Atraso do pico", effect.stutter_ms, 0.0, 25.0, 1.0, " ms", func(value: float): effect.stutter_ms = value)
	button("Testar agora", func(): effect.test_pulse())
	button("Voltar", show_settings)
	resume_button()

func show_video_settings() -> void:
	clear_panel()
	panel.anchor_top = 0.04
	panel.anchor_bottom = 0.96
	title("VÍDEO")
	var values: Dictionary = game.settings
	var heading := label_at(column, Vector2.ZERO, "", 16)
	heading.modulate = Style.ACCENT
	var names := {"auto": "Automático"}
	names.merge(Settings.PRESET_NAMES)
	var row := choice_row(names, "", func(id: String):
		game.update_settings(Settings.medir() if id == "auto" else Settings.escolha(id))
		show_video_settings())
	# Sem redesenhar a tela: mexer na escala não pode soltar a barra do mouse.
	var mark := func():
		var quality := "auto" if bool(values.qualidade_auto) else Settings.preset_of(values)
		heading.text = "— QUALIDADE  ·  PERSONALIZADA NO AVANÇADO" if quality.is_empty() else "— QUALIDADE"
		for i in names.size(): row.get_child(i).set_pressed_no_signal(names.keys()[i] == quality)
	mark.call()
	label_at(column, Vector2.ZERO, "Automático escolhe pela placa de vídeo e pelo processador deste computador.", 16).modulate = Style.MUTED
	label_at(column, Vector2.ZERO, "Alto usa traçado de raios; do Padrão para baixo, luz e sombra assadas.", 16).modulate = Style.MUTED
	var scale_slider := slider_row("Escala de resolução", float(values.render_scale_3d) * 100.0, 50.0, 100.0, 5.0, "", func(v: float):
		game.update_setting("render_scale_3d", v / 100.0)
		update_scale_caption()
		mark.call())
	# slider_row põe a legenda logo antes da barra.
	scale_caption = column.get_child(scale_slider.get_index() - 1)
	update_scale_caption()
	toggle_row("HIGH TEXTURE — piso com reflexo, sombra nos cantos, chuva e cor por andar", bool(values.get("ultra", false)), func(on: bool):
		game.update_setting("ultra", on)
		mark.call())
	label_at(column, Vector2.ZERO, "Soma com qualquer qualidade acima e pesa mais na placa de vídeo.", 16).modulate = Style.MUTED
	label_at(column, Vector2.ZERO, "— MODO DE TELA", 16).modulate = Style.ACCENT
	choice_row(Settings.WINDOW_MODES, String(values.get("modo_janela", "janela")), func(id: String):
		game.update_setting("modo_janela", id)
		show_video_settings())
	button("Avançado", show_light_settings)
	button("Voltar", show_settings)
	resume_button()

# Também quando a janela muda de tamanho.
func update_scale_caption() -> void:
	if is_instance_valid(scale_caption): scale_caption.text = tr("Escala de resolução") + ": " + Settings.texto_escala(game.settings.render_scale_3d, get_tree().root.size)

func show_light_settings() -> void:
	clear_panel()
	panel.anchor_top = 0.04
	panel.anchor_bottom = 0.96
	title("VÍDEO — AVANÇADO")
	var culling = game.world.light_culling
	var values: Dictionary = game.settings
	label_at(column, Vector2.ZERO, "Medido nesta máquina: a recepção saiu de 34 para 244 fps com tudo isto ligado.", 16)
	toggle_row("Suavização de bordas (FXAA)", bool(values.get("fxaa", true)), func(on: bool): game.update_setting("fxaa", on))
	label_at(column, Vector2.ZERO, "— O QUE SOME DE VISTA", 16).modulate = Style.ACCENT
	toggle_row("Oclusão de lâmpadas (linha de visão)", bool(values.get("light_culling", true)), func(on: bool): game.update_setting("light_culling", on))
	toggle_row("Oclusão por parede — malha real com os vãos; confira se some algo", bool(values.get("occlusion_culling", false)), func(on: bool): game.update_setting("occlusion_culling", on))
	toggle_row("Sombra do cenário (visual cheio, metade do FPS)", bool(values.get("static_shadows", false)), func(on: bool): game.update_setting("static_shadows", on))

	label_at(column, Vector2.ZERO, "— RESOLUÇÃO DE SOMBRAS E LUZ", 16).modulate = Style.ACCENT
	slider_row("Resolução da sombra das lâmpadas", float(values.get("sombra_luzes", 1024)), 512.0, 4096.0, 512.0, " px", func(v: float): game.update_setting("sombra_luzes", int(v)))
	slider_row("Resolução da sombra da lua", float(values.get("sombra_lua", 1024)), 512.0, 4096.0, 512.0, " px", func(v: float): game.update_setting("sombra_lua", int(v)))
	slider_row("Filtro de sombra (0=nítido/rápido, 1=suave, 2=alto)", float(values.get("shadow_filter_quality", 1)), 0.0, 3.0, 1.0, "", func(v: float): game.update_setting("shadow_filter_quality", int(v)))
	slider_row("Qualidade dos objetos (teto de polígonos)", float(values.get("qualidade_objetos", 1.0)) * 100.0, 20.0, 100.0, 5.0, " %", func(v: float): game.update_setting("qualidade_objetos", v / 100.0))

	label_at(column, Vector2.ZERO, "— ALCANCES", 16).modulate = Style.ACCENT
	slider_row("Lâmpada projeta sombra até", float(values.get("shadow_range", 14.0)), 4.0, 40.0, 1.0, " m", func(v: float): game.update_setting("shadow_range", v))
	slider_row("Objetos pequenos somem além de", float(values.get("prop_range", 14.0)), 6.0, 40.0, 1.0, " m", func(v: float): game.update_setting("prop_range", v))
	slider_row("Folga do campo de visão da luz", float(values.get("light_cone_extra", 40.0)), 0.0, 80.0, 5.0, "°", func(v: float): game.update_setting("light_cone_extra", v))
	slider_row("Atualização do feed do CCTV", float(values.get("cctv_hz", 6.0)), 1.0, 30.0, 1.0, " Hz", func(v: float): game.update_setting("cctv_hz", v))
	slider_row("Resolução das câmeras de segurança (da tela)", float(values.get("cctv_resolucao", 0.2)) * 100.0, 10.0, 100.0, 5.0, " %", func(v: float): game.update_setting("cctv_resolucao", v / 100.0))

	label_at(column, Vector2.ZERO, "— LUZ E SOMBRA", 16).modulate = Style.ACCENT
	var assada = game.world.baked_light
	choice_row({true: "Assada", false: "Traçado de raios"}, "", func(on: bool):
		game.update_setting("baked_light", on)
		show_light_settings()).get_child(0 if bool(values.baked_light) else 1).set_pressed_no_signal(true)
	label_at(column, Vector2.ZERO, tr("%s  (%d lâmpadas, %d vidraças mapeadas)") % [assada.estado(), culling.lamps.size(), culling.panes.size()], 16)

	label_at(column, Vector2.ZERO, "— FILTROS", 16).modulate = Style.ACCENT
	choice_row(game.world.filters.NOMES, String(values.get("filtro", "nenhum")), func(id: String):
		game.update_setting("filtro", id)
		show_light_settings())
	button("Restaurar padrões", func():
		game.update_settings(Settings.escolha("padrao"))
		show_light_settings())
	button("Voltar", show_video_settings)
	resume_button()

func show_settings() -> void:
	clear_panel()
	title("CONFIGURAÇÕES")
	button("Som", show_audio_settings)
	button("Vídeo", show_video_settings)
	button("Controles", show_control_settings)
	button("Dificuldade — desconforto", show_discomfort_settings)
	button("Idioma / Language", show_language_settings)
	resume_button()

func show_language_settings() -> void:
	clear_panel()
	title("Idioma / Language")
	for id in Idioma.NOMES:
		var option := button(Idioma.NOMES[id], func():
			game.update_setting("idioma", id)
			game.chapter.refresh()
			show_language_settings())
		option.toggle_mode = true
		option.set_pressed_no_signal(id == String(game.settings.get("idioma", Idioma.PADRAO)))
	button("Voltar", show_settings)
	resume_button()

func show_control_settings() -> void:
	clear_panel()
	title("CONTROLES")
	var values: Dictionary = game.settings
	slider_row("Sensibilidade do mouse", float(values.get("mouse_sensitivity", 1.0)), 0.25, 2.5, 0.05, "×", func(value: float): game.update_setting("mouse_sensitivity", value))
	toggle_row("Inverter eixo vertical", bool(values.get("invert_y", false)), func(on: bool): game.update_setting("invert_y", on))
	toggle_row("Pausar ao trocar de janela (Alt+Tab)", bool(values.get("pause_on_focus_loss", true)), func(on: bool): game.update_setting("pause_on_focus_loss", on))
	button("Voltar", show_settings)
	resume_button()

# Tres controles so: o de efeitos cobre tambem o leito de ambiente, que o
# jogador ouve como efeito e nao como trilha.
const VOLUME_ROWS := [["Volume master", "Master"], ["Efeitos sonoros", "Efeitos,Ambiente"], ["Músicas", "Musicas"]]

func show_audio_settings() -> void:
	clear_panel()
	title("SOM — legendas sempre ativas")
	for row in VOLUME_ROWS:
		var text: String = row[0]
		var buses: String = row[1]
		var first: String = buses.split(",")[0]
		slider_row(text, db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(first))), 0.0, 1.0, 0.01, "", func(value: float): game.sound.set_volume(buses, value))
	button("Voltar", show_settings)
	resume_button()

func reset_ending() -> void:
	ending = false
	paused = false
	modal = false
	get_tree().paused = false
	for child in get_children():
		if child.name == "EndingFade": child.queue_free()
	panel.hide()
	get_child(0).show()
	for child in panel.get_parent().get_children():
		if child != panel and child is CanvasItem: child.show()
	modal_shade.hide()
	game.set_player_control(true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func show_ending(chapter_number: int = 1) -> void:
	ending = true
	modal = false
	game.set_player_control(false)
	var fade := ColorRect.new()
	fade.name = "EndingFade"
	fade.color = Color(0, 0, 0, 0)
	add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tween := create_tween()
	tween.tween_property(fade, "color", Color(0, 0, 0, 1), 1.5)
	await tween.finished
	move_child(panel.get_parent(), -1)
	for child in panel.get_parent().get_children():
		if child != panel and child is CanvasItem: child.hide()
	clear_panel()
	if chapter_number == 1:
		title("CAPÍTULO 1 CONCLUÍDO\nO Primeiro Turno")
		text_body("01:00\n\nAugusto: 'Isso aconteceu da última vez também.'\n\nA noite continua no segundo andar.")
		button("Continuar — Registros Incompletos", func(): game.chapter.act_two.begin())
	elif chapter_number == 2:
		title("CAPÍTULO 2 CONCLUÍDO\nRegistros Incompletos")
		text_body("02:00\nPERFIL COMPORTAMENTAL: 68%\nREFERÊNCIA: HENRIQUE ALMEIDA\n\nAugusto: 'Estamos apenas observando.'\n\nPróximo capítulo: O Funcionário Ausente")
		button("Continuar — O Funcionário Ausente", func(): game.chapter.late.three.begin())
	elif chapter_number == 3:
		title("CAPÍTULO 3 CONCLUÍDO\nO Funcionário Ausente")
		text_body(Idioma.t("03:00\nPERFIL COMPORTAMENTAL: %d%%\nREFERÊNCIA: HENRIQUE ALMEIDA\nOBSERVAÇÃO: OPERADOR INTERROMPEU TESTE 14.\n\nHenrique: 'Ele está aprendendo a ser você.'\n\nPróximo capítulo: O Protocolo") % game.chapter.late.correspondence())
		button("Continuar — O Protocolo", func(): game.chapter.late.four.begin())
	else:
		title("CAPÍTULO 4 CONCLUÍDO\nO Protocolo")
		text_body(Idioma.t("04:00\nCORRESPONDÊNCIA: %d%%\nACESSO AO SUBSOLO: AUTORIZADO\n\nMÍMESIS: 'Preciso que você compreenda o que significa sair.'\n\nPróximo capítulo: Última Transmissão") % game.chapter.late.correspondence())
		button("Continuar — Última Transmissão", func(): game.chapter.late.five.begin())
	button("Jogar novamente", func(): get_tree().reload_current_scene())
	button("Sair", func(): get_tree().quit())
	panel.show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func document_entries() -> Dictionary:
	var data = preload("res://scripts/chapter_data.gd")
	var entries := {"protocol": ["Protocolo", data.PROTOCOL], "recording": ["Gravação 001", data.SUPERVISOR], "logbook": ["Livro de registros", data.LOGBOOK], "maintenance": ["Manutenção", data.MAINTENANCE], "diagram": ["Diagrama", data.DIAGRAM], "report": ["Relatório", data.REPORT]}
	var extra = preload("res://scripts/chapter_two_data.gd")
	entries.merge({"repair_note": ["Ordem de manutenção", extra.REPAIR_NOTE], "admin_notice": ["Aviso administrativo", extra.ADMIN_NOTICE], "network_log": ["Log de rede", extra.NETWORK_LOG], "meeting_minutes": ["Ata da reunião", extra.MINUTES], "access_log": ["Controle de acesso", extra.ACCESS], "henrique_photo": ["Henrique Almeida", extra.PHOTO], "failed_call": ["Ligação não completada", extra.CALL], "cam04_label": ["Etiqueta da CAM-04", "RACK 2B — PORTA 07"], "report2": ["Ocorrência 002", extra.report(game.chapter.has_flag("future_event_resisted"))]})
	for id in game.chapter.flags.get("document_records", {}):
		entries[id] = game.chapter.flags.document_records[id]
	return entries

func show_inventory(selected: String = "") -> void:
	clear_panel()
	inventory_open = true
	title("BOLSA DE SERVIÇO")
	var summary := label_at(column, Vector2.ZERO, tr("Daniel Reis  /  Plantão noturno  /  %s") % game.world.clocks[0].displayed_time, 14)
	summary.modulate = Style.MUTED
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(row)
	var list_scroll := ScrollContainer.new()
	list_scroll.custom_minimum_size.x = 250
	list_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(list_scroll)
	var items := VBoxContainer.new()
	items.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	items.add_theme_constant_override("separation",8)
	list_scroll.add_child(items)
	var detail := VBoxContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(detail)
	var contents: Array = preload("res://scripts/inventory.gd").entries(game.chapter)
	var current: Array = []
	for item in contents:
		if current.is_empty() or item[0] == selected: current = item
		button(item[1],show_inventory.bind(item[0]),items)
	if current.is_empty():
		label_at(detail,Vector2.ZERO,"Nenhum objeto guardado.",20)
	else:
		var illustration := preload("res://scripts/inventory_illustration.gd").new()
		illustration.item_id = current[0]
		detail.add_child(illustration)
		var kind := label_at(detail,Vector2.ZERO,current[2],12)
		kind.modulate = Style.ACCENT
		label_at(detail,Vector2.ZERO,current[1],23)
		var description := label_at(detail,Vector2.ZERO,current[3],18)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.custom_minimum_size = Vector2(270,140)
	var instructions := label_at(column,Vector2.ZERO,"Chaves e peças são usadas ao interagir com o objeto correspondente. Documentos ficam no diário.",14)
	instructions.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	instructions.modulate = Style.MUTED
	button("Consultar documentos",show_journal)
	button("Guardar bolsa [I / Esc]",close_modal)
	open_modal()
