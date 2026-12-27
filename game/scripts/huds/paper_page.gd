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

# Corpo "datilografado" ilegível: o mundo não pode entregar o texto antes da hora.
# Chamar depois de setup(heading, "", page).
func scribble(seed_value: int) -> void:
	# Na mesa a folha é pequena: carimbo e título maiores para se lerem de pé.
	get_child(0).get_child(0).add_theme_font_size_override("font_size", 19)
	get_child(0).get_child(1).add_theme_font_size_override("font_size", 34)
	var body := Control.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	get_child(0).add_child(body)
	body.draw.connect(func():
		var random := RandomNumberGenerator.new()
		random.seed = seed_value
		var y := 14.0
		var left := 0
		while y < body.size.y - 14.0:
			var limit := body.size.x * (random.randf_range(0.25, 0.7) if left == 0 else random.randf_range(0.86, 1.0))
			var x := 0.0
			while true:
				var letters := random.randi_range(2, 9)
				if x + letters * 11.0 > limit: break
				for letter in range(letters):
					var ink := Color(Style.PAPER_INK, random.randf_range(0.5, 0.95))
					var spot := Vector2(x + letter * 11.0, y)
					for stroke in range(3):
						var from := spot + Vector2(random.randi_range(0, 2) * 3.5, random.randi_range(0, 2) * 5.0)
						var to := spot + Vector2(random.randi_range(0, 2) * 3.5, random.randi_range(0, 2) * 5.0)
						body.draw_line(from, to + Vector2(1, 0), ink, 1.8)
				x += (letters + 1) * 11.0
			left -= 1
			if left < 0:
				left = random.randi_range(2, 5)
				y += 16.0
			y += 24.0)

# Verso de foto antiga: nada de rosto nem pista, só o título à máquina.
func photo_back(title: String, page: Vector2) -> void:
	custom_minimum_size = page
	size = page
	var sheet := Style.paper()
	sheet.shadow_size = 0
	sheet.bg_color = Color(0.76, 0.73, 0.64)
	sheet.set_border_width_all(14)
	sheet.border_color = Color(0.84, 0.81, 0.73)
	add_theme_stylebox_override("panel", sheet)
	var label := line(self, title, 30, Style.PAPER_INK, Style.mono_font())
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

# Envelope pardo fechado, visto do lado da aba.
func envelope(page: Vector2) -> void:
	custom_minimum_size = page
	size = page
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	draw.connect(func():
		var width := page.x
		var height := page.y
		var tip := Vector2(width * 0.5, height * 0.6)
		draw_rect(Rect2(Vector2.ZERO, page), Color(0.62, 0.46, 0.27))
		draw_colored_polygon(PackedVector2Array([Vector2(0, height), tip + Vector2(0, -40), Vector2(width, height)]), Color(0.66, 0.5, 0.3))
		draw_polyline(PackedVector2Array([Vector2(0, height), tip + Vector2(0, -40), Vector2(width, height)]), Color(0.38, 0.27, 0.15), 4.0, true)
		draw_colored_polygon(PackedVector2Array([Vector2(6, 14), tip + Vector2(0, 16), Vector2(width - 6, 14)]), Color(0.2, 0.12, 0.05, 0.35))
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO, tip, Vector2(width, 0)]), Color(0.71, 0.55, 0.34))
		draw_polyline(PackedVector2Array([Vector2.ZERO, tip, Vector2(width, 0)]), Color(0.36, 0.25, 0.13), 3.0, true)
		draw_circle(tip + Vector2(0, -8), 34.0, Color(Style.DANGER, 0.92))
		draw_arc(tip + Vector2(0, -8), 24.0, 0.0, TAU, 40, Color(0.3, 0.05, 0.03), 3.0, true)
		draw_rect(Rect2(Vector2.ONE * 3.0, page - Vector2.ONE * 6.0), Color(0.45, 0.33, 0.19), false, 6.0))
	queue_redraw()
