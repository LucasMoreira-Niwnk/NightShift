extends RefCounted
# Identidade visual da interface: painéis quase pretos, âmbar de lâmpada de
# sódio como acento, fonte condensada de sistema (Bahnschrift no Windows) e
# máquina de escrever nos documentos. Tudo local, sem baixar fontes.

const INK := Color(0.025, 0.032, 0.036, 0.95)
const PANEL := Color(0.04, 0.05, 0.055, 0.97)
const LINE := Color(0.2, 0.24, 0.23)
const ACCENT := Color(0.86, 0.64, 0.28)
const TEXT := Color(0.9, 0.91, 0.87)
const MUTED := Color(0.55, 0.6, 0.58)
const DANGER := Color(0.86, 0.32, 0.27)
const PAPER := Color(0.84, 0.8, 0.69)
const PAPER_EDGE := Color(0.6, 0.55, 0.44)
const PAPER_INK := Color(0.14, 0.12, 0.1)

static func ui_font() -> Font:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Bahnschrift", "Segoe UI", "Arial"])
	return font

static func mono_font() -> Font:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Courier New", "Consolas", "Lucida Console"])
	return font

# Títulos: a mesma fonte, mais encorpada e com as letras espaçadas.
static func display_font(spacing: int = 3, weight: float = 0.6) -> Font:
	var font := FontVariation.new()
	font.base_font = ui_font()
	font.spacing_glyph = spacing
	font.variation_embolden = weight
	return font

static func card(color: Color = INK, radius: int = 3) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = LINE
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	box.content_margin_left = 16
	box.content_margin_right = 16
	box.content_margin_top = 10
	box.content_margin_bottom = 10
	return box

# Faixa com acento à esquerda: avisos, legendas e itens de menu.
static func strip(color: Color, accent: Color = ACCENT, width: int = 3) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = accent
	box.border_width_left = width
	box.content_margin_left = 18
	box.content_margin_right = 18
	box.content_margin_top = 10
	box.content_margin_bottom = 10
	return box

static func paper() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = PAPER
	box.border_color = PAPER_EDGE
	box.set_border_width_all(2)
	box.set_corner_radius_all(2)
	box.shadow_color = Color(0, 0, 0, 0.6)
	box.shadow_size = 18
	box.shadow_offset = Vector2(6, 8)
	box.content_margin_left = 30
	box.content_margin_right = 30
	box.content_margin_top = 26
	box.content_margin_bottom = 22
	return box

static func keycap(dark: bool = false) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.9, 0.9, 0.86, 0.92) if not dark else Color(0.12, 0.14, 0.14)
	box.border_color = Color(0.45, 0.45, 0.42)
	box.border_width_bottom = 3
	box.set_corner_radius_all(4)
	box.content_margin_left = 8
	box.content_margin_right = 8
	box.content_margin_top = 2
	box.content_margin_bottom = 2
	return box

static func theme() -> Theme:
	var theme := Theme.new()
	theme.default_font = ui_font()
	theme.default_font_size = 18
	theme.set_color("font_color", "Label", TEXT)
	theme.set_color("default_color", "RichTextLabel", TEXT)
	theme.set_stylebox("panel", "PanelContainer", card(PANEL))
	theme.set_stylebox("panel", "PopupMenu", card(PANEL))
	theme.set_color("font_color", "PopupMenu", TEXT)
	theme.set_color("font_hover_color", "PopupMenu", ACCENT)
	theme.set_stylebox("hover", "PopupMenu", strip(Color(ACCENT, 0.14)))
	for type in ["Button", "OptionButton", "CheckButton"]:
		var normal := strip(Color(0.07, 0.085, 0.09, 0.92), LINE, 2)
		normal.content_margin_top = 8
		normal.content_margin_bottom = 8
		var hover := strip(Color(ACCENT, 0.16), ACCENT, 4)
		hover.content_margin_top = 8
		hover.content_margin_bottom = 8
		var pressed := strip(Color(ACCENT, 0.28), ACCENT, 4)
		pressed.content_margin_top = 8
		pressed.content_margin_bottom = 8
		var focus := strip(Color(0, 0, 0, 0), ACCENT, 4)
		var disabled := strip(Color(0.05, 0.06, 0.06, 0.7), Color(0.15, 0.17, 0.17), 2)
		theme.set_stylebox("normal", type, normal)
		theme.set_stylebox("hover", type, hover)
		theme.set_stylebox("pressed", type, pressed)
		theme.set_stylebox("hover_pressed", type, pressed)
		theme.set_stylebox("focus", type, focus)
		theme.set_stylebox("disabled", type, disabled)
		theme.set_color("font_color", type, TEXT)
		theme.set_color("font_hover_color", type, Color(1, 0.9, 0.7))
		theme.set_color("font_pressed_color", type, Color(1, 0.86, 0.6))
		theme.set_color("font_focus_color", type, TEXT)
		theme.set_color("font_disabled_color", type, Color(0.4, 0.43, 0.42))
	# Abas do tablet.
	theme.set_stylebox("panel", "TabContainer", card(Color(0.03, 0.04, 0.045, 0.9), 2))
	theme.set_stylebox("tab_selected", "TabContainer", strip(Color(ACCENT, 0.2), ACCENT, 3))
	theme.set_stylebox("tab_unselected", "TabContainer", strip(Color(0.06, 0.07, 0.075), LINE, 1))
	theme.set_stylebox("tab_hovered", "TabContainer", strip(Color(ACCENT, 0.12), ACCENT, 2))
	theme.set_color("font_selected_color", "TabContainer", Color(1, 0.9, 0.7))
	theme.set_color("font_unselected_color", "TabContainer", MUTED)
	# Controles deslizantes e barras de rolagem finas.
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.14, 0.16, 0.16)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	theme.set_stylebox("slider", "HSlider", track)
	var filled := StyleBoxFlat.new()
	filled.bg_color = ACCENT
	filled.content_margin_top = 3
	filled.content_margin_bottom = 3
	theme.set_stylebox("grabber_area", "HSlider", filled)
	theme.set_stylebox("grabber_area_highlight", "HSlider", filled)
	var bar := StyleBoxFlat.new()
	bar.bg_color = Color(0.1, 0.12, 0.12, 0.6)
	bar.content_margin_left = 4
	bar.content_margin_right = 4
	theme.set_stylebox("scroll", "VScrollBar", bar)
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color(ACCENT, 0.55)
	grab.set_corner_radius_all(3)
	grab.content_margin_left = 4
	grab.content_margin_right = 4
	theme.set_stylebox("grabber", "VScrollBar", grab)
	theme.set_stylebox("grabber_highlight", "VScrollBar", grab)
	theme.set_stylebox("grabber_pressed", "VScrollBar", grab)
	return theme
