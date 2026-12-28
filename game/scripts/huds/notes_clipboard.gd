extends SubViewportContainer
## ============================================================================
## NIGHTSHIFT — PRANCHETA DAS NOTAS LIDAS
## ============================================================================
## FAMÍLIA: HUD & Telas (res://scripts/huds/notes_clipboard.gd)
## OBJETIVO DO AGENTE:
##   Prancheta 3D da aba "Notas lidas": cada documento vira uma ou mais folhas
##   presas no clipe, e passar a folha a dobra por cima dele. O mundo é próprio
##   e em decímetros (a prancheta em metros dá sombra falhada de tão pequena).
##   Este nó já para de desenhar sozinho quando a aba não está visível.
## ============================================================================

signal turned

const Style := preload("res://scripts/ui_style.gd")
const PaperPage := preload("res://scripts/huds/paper_page.gd")
const SHEET_SHADER := preload("res://shaders/clipboard_sheet.gdshader")
const BOARD := preload("res://assets/models/polyhaven/clipboard/clipboard_1k.gltf")
const SHEET := Vector2(2.1, 2.86)
const SHEET_CENTER_Z := 0.13
const STACK_Y := 0.031
const PILE := 4
const PAGE := Vector2(560, 762)
# A folha é impressa maior que na tela, para a letra continuar nítida.
const PRINT_SCALE := 1.5
# O clipe cobre o alto da folha: o texto começa depois dele.
const TOP_MARGIN := 80.0
const FLIP_SECONDS := 0.45
# ponytail: 16 folhas prontas na memória (uns 60 MB); as mais antigas são refeitas.
const PRINTED_LIMIT := 16

var documents: Array = [] # [{id, title, text}]
var sheets: Array = [] # [{id, title, text, part, parts}]
var current := 0
var base := 0 # folha de cima da pilha; as que estão virando ficam em flights
var flights := {} # índice da folha -> {node, flip, turning}
var pile: Array = []
var printed := {}
var paginated := {}
var view: SubViewport
var press: Node
var gauge: Control
var sheet_mesh: PlaneMesh

func _ready() -> void:
	stretch = true
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	view = SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	add_child(view)
	# Fora do "view": o container redimensiona todo SubViewport que é filho direto.
	press = Node.new()
	add_child(press)
	build_scene()
	set_process(false)

func build_scene() -> void:
	var board := BOARD.instantiate() as Node3D
	board.scale = Vector3.ONE * 10.0
	view.add_child(board)
	sheet_mesh = PlaneMesh.new()
	sheet_mesh.size = SHEET
	sheet_mesh.center_offset = Vector3(0, 0, SHEET_CENTER_Z)
	sheet_mesh.subdivide_depth = 72
	# A dobra acontece no shader; sem isto a folha some quando sai da caixa parada.
	sheet_mesh.custom_aabb = AABB(Vector3(-1.2, -0.5, -3.0), Vector3(2.4, 2.5, 5.0))
	for depth in PILE:
		var sheet := new_sheet()
		sheet.position.y = STACK_Y - 0.0012 * depth
		pile.append(sheet)
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = Vector3(-58, 38, 0)
	lamp.light_color = Color(1, 0.95, 0.86)
	lamp.light_energy = 0.75
	lamp.light_specular = 0.3
	lamp.shadow_enabled = true
	lamp.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	lamp.directional_shadow_max_distance = 12.0
	view.add_child(lamp)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	# O fundo é transparente; este céu cinza só serve de reflexo para o metal.
	environment.background_color = Color(0.03, 0.04, 0.045)
	var glow := ProceduralSkyMaterial.new()
	glow.sky_top_color = Color(0.5, 0.52, 0.55)
	glow.sky_horizon_color = Color(0.2, 0.2, 0.2)
	glow.ground_bottom_color = Color(0.05, 0.05, 0.05)
	glow.ground_horizon_color = Color(0.2, 0.2, 0.2)
	environment.sky = Sky.new()
	environment.sky.sky_material = glow
	environment.sky.radiance_size = Sky.RADIANCE_SIZE_64
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.9, 0.95, 1)
	environment.ambient_light_energy = 0.4
	var world := WorldEnvironment.new()
	world.environment = environment
	view.add_child(world)
	var eye := Camera3D.new()
	eye.fov = 24.0
	eye.near = 1.0
	eye.far = 20.0
	eye.rotation_degrees.x = -81.0
	view.add_child(eye)
	eye.position = Vector3(0, 0, -0.05) + eye.basis.z * 7.85

func new_sheet() -> MeshInstance3D:
	var sheet := MeshInstance3D.new()
	sheet.mesh = sheet_mesh
	var material := ShaderMaterial.new()
	material.shader = SHEET_SHADER
	material.set_shader_parameter("paper", Style.PAPER)
	sheet.material_override = material
	view.add_child(sheet)
	return sheet

# Mostra os documentos mantendo aberto o que já estava, na mesma folha.
func show_documents(list: Array) -> void:
	if list == documents: return
	documents = list
	var open_id: String = sheets[current].id if not sheets.is_empty() else ""
	var open_part: int = sheets[current].part if not sheets.is_empty() else 0
	sheets = []
	var kept := {}
	for entry in documents:
		var key: String = entry.title + "\n" + entry.text
		var parts: Array = paginated[key] if paginated.has(key) else paginate(entry.title, entry.text)
		kept[key] = parts
		for part in parts.size():
			sheets.append({"id": entry.id, "title": entry.title, "text": parts[part], "part": part, "parts": parts.size()})
	paginated = kept
	for flight in flights.values(): flight.node.queue_free()
	flights.clear()
	current = 0
	for index in sheets.size():
		if sheets[index].id == open_id and sheets[index].part <= open_part: current = index
	base = current
	lay_pile()
	turned.emit()

func open(id: String) -> void:
	for index in sheets.size():
		if sheets[index].id == id: return go(index)

func next() -> void:
	go(current + 1)

func previous() -> void:
	go(current - 1)

# Num pulo grande só uma folha voa: a que sai, ou a que chega.
func go(target: int) -> void:
	if target == current or target < 0 or target >= sheets.size(): return
	var moving := mini(current, target)
	if not flights.has(moving):
		var sheet := new_sheet()
		dress(sheet, moving)
		flights[moving] = {"node": sheet, "flip": 0.0 if target > current else 1.0, "turning": true}
	if target > current: base = maxi(base, target) if flights.has(target) else target
	current = target
	for index in flights: flights[index].turning = index < current
	lay_pile()
	pose()
	set_process(true)
	turned.emit()

func _process(delta: float) -> void:
	for index in flights.keys():
		var flight: Dictionary = flights[index]
		flight.flip = move_toward(flight.flip, 1.0 if flight.turning else 0.0, delta / FLIP_SECONDS)
		if flight.turning and flight.flip < 1.0 or not flight.turning and flight.flip > 0.0: continue
		if not flight.turning:
			base = mini(base, index)
			lay_pile()
		flight.node.queue_free()
		flights.erase(index)
	pose()
	set_process(not flights.is_empty())

# Entre as folhas no ar, a de índice menor fica por cima na pilha e por dentro
# na dobra; assim várias viram juntas sem uma atravessar a outra.
func pose() -> void:
	var order := flights.keys()
	order.sort()
	for rank in order.size():
		var flight: Dictionary = flights[order[rank]]
		var material: ShaderMaterial = flight.node.material_override
		material.set_shader_parameter("flip", smoothstep(0.0, 1.0, flight.flip))
		material.set_shader_parameter("nest", 0.006 * rank)
		flight.node.position.y = STACK_Y + 0.001 * mini(order.size() - rank, 5)

func lay_pile() -> void:
	for depth in PILE:
		pile[depth].visible = base + depth < sheets.size()
		if pile[depth].visible: dress(pile[depth], base + depth, depth == 0)

# Cada folha tem o próprio desalinho, sempre o mesmo.
func dress(sheet: MeshInstance3D, index: int, with_text: bool = true) -> void:
	sheet.rotation.y = deg_to_rad(0.5) * sin(index * 2.4)
	sheet.position.x = 0.022 * sin(index * 4.1 + 1.0)
	sheet.position.z = 0.015 * sin(index * 3.3)
	var material: ShaderMaterial = sheet.material_override
	material.set_shader_parameter("printed", with_text)
	if with_text: material.set_shader_parameter("page", print_sheet(sheets[index]))

# ------------------------------------------------------------------- impressão

func heading(sheet: Dictionary) -> String:
	return sheet.title if sheet.parts == 1 else "%s  %d/%d" % [sheet.title, sheet.part + 1, sheet.parts]

# A folha é desenhada uma vez e guardada; só volta a ser feita se saiu do limite.
func print_sheet(sheet: Dictionary) -> ViewportTexture:
	var key: String = heading(sheet) + "\n" + sheet.text
	var paper: SubViewport = printed.get(key)
	if paper == null:
		paper = SubViewport.new()
		paper.size = Vector2i(PAGE * PRINT_SCALE)
		paper.disable_3d = true
		paper.render_target_update_mode = SubViewport.UPDATE_ONCE
		press.add_child(paper)
		paper.add_child(typed_page(heading(sheet), sheet.text))
	printed.erase(key)
	printed[key] = paper
	if printed.size() > PRINTED_LIMIT:
		var oldest: String = printed.keys()[0]
		printed[oldest].queue_free()
		printed.erase(oldest)
	return paper.get_texture()

func typed_page(title: String, text: String) -> Control:
	var page := PaperPage.new()
	page.setup(title, text, PAGE * PRINT_SCALE)
	var box: StyleBoxFlat = page.get_theme_stylebox("panel")
	box.content_margin_top = TOP_MARGIN
	for side in 4: box.set_content_margin(side, box.get_content_margin(side) * PRINT_SCALE)
	for label in page_labels(page):
		label.add_theme_font_size_override("font_size", roundi(label.get_theme_font_size("font_size") * PRINT_SCALE))
		label.add_theme_constant_override("line_spacing", roundi(label.get_theme_constant("line_spacing") * PRINT_SCALE))
	# Na tela a folha fica menor que o documento aberto: a letra fina sumia.
	var body: Label = page_labels(page).back()
	var ink := FontVariation.new()
	ink.base_font = body.get_theme_font("font")
	ink.variation_embolden = 0.35
	body.add_theme_font_override("font", ink)
	return page

# Sem depender do tamanho das letras da folha: mede o que ela mesma montou.
func page_labels(page: Node) -> Array:
	return page.find_children("*", "Label", true, false)

# Divide o texto em folhas, linha por linha, sem perder nenhuma.
func paginate(title: String, text: String) -> Array:
	# Uma folha só serve de régua: montar outra recarrega a letra (5 ms cada).
	if gauge == null:
		gauge = typed_page("X", "X")
		gauge.hide()
		press.add_child(gauge)
	var labels := page_labels(gauge)
	labels[-2].text = title.to_upper() + "  88/88"
	var body: Label = labels[-1]
	body.text = "X"
	var box: StyleBox = gauge.get_theme_stylebox("panel")
	var width := PAGE.x * PRINT_SCALE - box.get_minimum_size().x
	var space := PAGE.y * PRINT_SCALE - box.get_minimum_size().y
	for part in body.get_parent().get_children():
		part.size = Vector2(width, 0)
		if part != body:
			space -= maxf(part.get_minimum_size().y, part.custom_minimum_size.y) + body.get_parent().get_theme_constant("separation")
	var lines := TextParagraph.new()
	lines.width = width
	lines.add_string(text, body.get_theme_font("font"), body.get_theme_font_size("font_size"))
	# Altura de uma linha e de cada linha a mais, medidas no próprio texto.
	var one := body.get_minimum_size().y
	body.text = "X\nX"
	var room := 1 + maxi(0, floori((space - one) / (body.get_minimum_size().y - one)))
	var parts := []
	for first in range(0, maxi(1, lines.get_line_count()), room):
		var from: int = lines.get_line_range(first).x if first > 0 else 0
		var to: int = lines.get_line_range(first + room).x if first + room < lines.get_line_count() else text.length()
		parts.append(text.substr(from, to - from).strip_edges())
	return parts

# -------------------------------------------------------------------- comandos

func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed): return
	match event.button_index:
		MOUSE_BUTTON_LEFT:
			if event.position.y < size.y * 0.5: previous()
			else: next()
		MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_WHEEL_UP: previous()
		MOUSE_BUTTON_WHEEL_DOWN: next()
		_: return
	accept_event()

# Só com a aba aberta; as outras teclas seguem para o tablet.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not (event is InputEventKey and event.pressed and not event.echo): return
	match event.keycode:
		KEY_RIGHT, KEY_DOWN: next()
		KEY_LEFT, KEY_UP: previous()
		_: return
	get_viewport().set_input_as_handled()
