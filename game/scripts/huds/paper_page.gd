extends PanelContainer
## ============================================================================
## NIGHTSHIFT — FOLHA DATILOGRAFADA
## ============================================================================
## FAMÍLIA: HUD & Telas (res://scripts/huds/paper_page.gd)
## OBJETIVO DO AGENTE:
##   A mesma folha do documento aberto (chapter_ui.gd, document()), num tamanho
##   fixo, para virar textura: folha em cima da mesa e folha da prancheta.
## ============================================================================

const Style := preload("res://scripts/ui_style.gd")
const STAMP := "VESPER · DOCUMENTO RECOLHIDO"

func setup(heading: String, content: String, page: Vector2) -> void:
	custom_minimum_size = page
	size = page
	clip_contents = true
	var sheet := Style.paper()
	sheet.shadow_size = 0
	add_theme_stylebox_override("panel", sheet)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	var bold := FontVariation.new()
	bold.base_font = Style.mono_font()
	bold.variation_embolden = 0.7
	line(column, STAMP, 13, Style.DANGER, bold).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line(column, heading.to_upper(), 25, Style.PAPER_INK, bold)
	var rule := ColorRect.new()
	rule.color = Style.PAPER_EDGE
	rule.custom_minimum_size = Vector2(0, 2)
	column.add_child(rule)
	line(column, content, 19, Style.PAPER_INK, Style.mono_font())

func line(parent: Node, text: String, font_size: int, color: Color, font: Font) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("line_spacing", 4)
	parent.add_child(label)
	return label
