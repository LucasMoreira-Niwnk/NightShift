extends Node3D
# Capítulos 3 e 4 — o andar que não consta na planta, o corredor que se repete
# e a recepção reproduzida. O andar fica em cima do 2º, cego por fora, e se
# chega a ele a pé pelo lance extra da torre de serviço (folded_stairs.gd). O
# corredor e a recepção são impossíveis de propósito: bolsões longe do terreno,
# com portas de transição (late_chapters.gd).
const Kit = preload("res://scripts/sector_kit.gd")
const Art = preload("res://scripts/art.gd")
const RESEARCH := Vector3(0, 8.4, 0)
const LOOP := Vector3(160, 0, -100)
const FAKE := Vector3(160, 0, 100)
const LOOP_LENGTH := 14.0
# Pontos de chegada (coordenadas do mundo).
const ARRIVAL := RESEARCH + Vector3(-8.8, -4.15, -6.6)
const VESTIBULE := RESEARCH + Vector3(-8.7, 0.05, -4.1)
const LOOP_START := LOOP + Vector3(0, 0.05, -0.9)
const FAKE_ARRIVAL := FAKE + Vector3(0, 0.05, 5.0)
const FAKE_RETURN := RESEARCH + Vector3(0, 0.05, -12.4)
# Câmeras dos setores: CAM-06 corredor de pesquisa, CAM-07 sala de observação.
const CAM06 := [RESEARCH + Vector3(1.1, 2.7, 7.4), RESEARCH + Vector3(-0.2, 1.0, -12)]
const CAM07 := [RESEARCH + Vector3(7.4, 2.7, 7.4), RESEARCH + Vector3(3.6, 0.9, -1.6)]

var world: Node3D
var kit: Kit
var root_research: Node3D
var root_loop: Node3D
var root_fake: Node3D
var portal_panel: Node3D
var glass: MeshInstance3D
var observer_spot := Vector3.ZERO
var research_clock: Node3D
var loop_clocks: Array = []
var loop_photos: Array = []
var loop_nails: Array = []
var loop_plates: Array = []
var loop_padlocks: Array = []
var loop_lights: Array = []
var side_glow: OmniLight3D
var phone_display: Label3D
var drawer_leaf: Node3D
var switch_handle: Node3D
var cable_hint: OmniLight3D
var breaker_hint: OmniLight3D
var augusto_leaf: Node3D
var sv2_lever: Node3D
var lock_light: MeshInstance3D
var test_screen: MeshInstance3D
var henrique_note: Label3D
var mounts: Array = []
var corridor_markers: Array = []

func _ready() -> void:
	name = "SetorSemRegistro"
	root_research = container("PesquisaComportamental", RESEARCH)
	root_loop = container("CorredorRepetido", LOOP)
	root_fake = container("RecepcaoReproduzida", FAKE)
	build_research()
	build_loop()
	build_fake_reception()
	build_portal()

# No patamar do 2º andar da escada de serviço: parede lisa até o capítulo 3,
# depois a porta "que não existia" para o lance extra.
const PORTAL := Vector3(-8.8, 4.2, -7.8)
var portal_wall: Node3D
var portal_body: StaticBody3D

func build_portal() -> void:
	portal_panel = Node3D.new()
	portal_panel.name = "PortaPesquisa"
	add_child(portal_panel)
	# Placa de pavimento sem nada escrito.
	Art.box(portal_panel, PORTAL + Vector3(0, 2.8, -0.115), Vector3(0.62, 0.24, 0.02), Color(0.72, 0.72, 0.68))
	# Arandela ao lado da porta: sem ela o patamar é um breu e a porta não é vista.
	var glow := OmniLight3D.new()
	glow.position = PORTAL + Vector3(-1.02, 2.1, -0.5)
	glow.light_color = Color(0.8, 0.88, 0.84)
	glow.light_energy = 0.9
	glow.omni_range = 4.5
	glow.shadow_enabled = true
	portal_panel.add_child(glow)
	world.install_fixture(portal_panel, PORTAL + Vector3(-1.02, 2.1, -0.12), glow, true).rotation.y = PI
	portal_wall = Node3D.new()
	portal_wall.name = "ParedeLisa"
	add_child(portal_wall)
	var size := Vector3(1.5, 2.5, 0.24)
	var middle := PORTAL + Vector3(0, 1.25, -0.03)
	world.box(portal_wall, middle, size, "service_wall", false)
	portal_body = StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	portal_body.add_child(shape)
	portal_body.position = middle
	portal_wall.add_child(portal_body)
	world.make_door("research_portal", PORTAL, "pesquisa — sem registro")
	world.doors.research_portal.rotation.y = 0

func set_portal(shown: bool) -> void:
	portal_panel.visible = shown
	portal_wall.visible = not shown
	portal_body.collision_layer = 0 if shown else 1
	var door: Node3D = world.doors.research_portal
	door.visible = shown
	# A folha aberta não barra (camada 1), mas continua sendo alvo (camada 2).
	door.collision_layer = 0 if not shown else (2 if door.is_open else 3)

func container(label: String, offset: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = label
	node.position = offset
	add_child(node)
	return node

# ------------------------------------------------------------------ 3º andar
func build_research() -> void:
	kit = Kit.new(world, root_research, RESEARCH)
	# Topo do lance extra: porta de crachá, passagem e corredor.
	kit.door("research_gate", Vector3(-8, 0, -4.1), "pesquisa comportamental")
	kit.plaque("PESQUISA COMPORTAMENTAL\nACESSO RESTRITO — AUDITORIA", Vector3(-8.13, 2.8, -4.1), -PI / 2, 0.0012)
	kit.plaque("PESQUISA COMPORTAMENTAL\nSAÍDA / ESCADA DE SERVIÇO", Vector3(-1.38, 2.75, -4.1), PI / 2, 0.0012)
	kit.light(Vector3(-11.2, 2.75, -1.0), Color(0.9, 0.9, 0.86), 1.3, 9.0, true)
	kit.light(Vector3(-9.0, 2.75, 1.7), Color(0.86, 0.86, 0.8), 0.9, 9.0)
	# Embaixo do patamar de chegada, sobre o corredor.
	kit.light(Vector3(-8.75, -0.36, -4.6), Color(0.86, 0.86, 0.8), 1.6, 8.0)
	kit.emergency(Vector3(-8.75, -0.36, -3.5))
	kit.light(Vector3(-4.8, 2.75, -4.05), Color(0.7, 0.84, 0.8), 0.45, 4.0)
	kit.emergency(Vector3(-11.2, 2.84, -4.1), 8.0)
	kit.emergency(Vector3(-9.0, 2.84, 0.6), 9.0)
	kit.emergency(Vector3(-4.8, 2.84, -4.05))
	# Pisos e tetos de cada ambiente; paredes nas divisas, nunca sobrepostas.
	kit.floor_slab(-1.5, -14, 1.5, 8, "floor_security")
	kit.floor_slab(-8, -5, -1.5, 8, "floor_archive")
	kit.floor_slab(-8, -14, -1.5, -5, "floor_concrete")
	kit.floor_slab(1.5, -3, 8, 8, "floor_security")
	kit.floor_slab(1.5, -14, 8, -3, "floor_concrete")
	kit.wall_z(-8, -14, 8, [-4.1], "wall_green")
	kit.wall_z(8, -14, 8, [], "wall_green")
	kit.wall_x(-14, -8, 8, [], "wall_green")
	kit.wall_x(8, -8, 8, [], "wall_green")
	kit.wall_z(-1.5, -14, 8, [0, -4.1, -10], "wall_green")
	kit.wall_z(1.5, -14, 8, [1], "wall_green")
	kit.wall_x(-5, -8, -1.5, [], "wall_green")
	kit.wall_x(-3.2, -8, -1.5, [], "wall_green")
	observation_glass()
	kit.door("rh", Vector3(-1.5, 0, 0), "recursos humanos")
	kit.door("hist_archive", Vector3(-1.5, 0, -10), "arquivo histórico")
	for id in ["rh", "hist_archive"]: world.doors[id].rotation.y = -PI / 2 # abrem para dentro da sala
	kit.door("observation", Vector3(1.5, 0, 1), "sala de observação")
	kit.door("equipment", Vector3(6.6, 0, -3), "equipamentos", false)
	# Fechadura eletrônica da observação: vermelha até as gravações de 2006.
	lock_light = kit.screen(root_research, Vector3(1.39, 1.3, 2.05), Vector2(0.07, 0.07), Color(0.95, 0.08, 0.04), -PI / 2)
	lock_light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kit.plaque("RECURSOS HUMANOS\nPRONTUÁRIOS / ADMISSÃO", Vector3(-1.38, 2.72, 2.4), PI / 2, 0.0012)
	kit.plaque("ARQUIVO HISTÓRICO\nGRAVAÇÕES 2004–2006", Vector3(-1.38, 2.72, -7.6), PI / 2, 0.0012)
	kit.plaque("SALA DE OBSERVAÇÃO\nSESSÕES CONTROLADAS", Vector3(1.38, 2.72, 3.4), -PI / 2, 0.0012)
	kit.plaque("PAVIMENTO —\nPESQUISA COMPORTAMENTAL", Vector3(0, 2.83, -13.88), 0, 0.0011)
	for z in [4.0, -3.0, -10.0]:
		kit.light(Vector3(0, 2.75, z), Color(0.7, 0.84, 0.8), 0.55, 5.5, z == -3.0)
		kit.emergency(Vector3(0, 2.84, z + 1.5))
	kit.light(Vector3(-4.8, 2.75, 3.5), Color(0.92, 0.82, 0.64), 0.75, 6.5, true)
	kit.light(Vector3(-4.8, 2.75, -2.0), Color(0.92, 0.82, 0.64), 0.6, 5.5)
	kit.light(Vector3(-4.8, 2.75, -9.5), Color(0.82, 0.8, 0.7), 0.65, 6.5, true)
	kit.light(Vector3(4.8, 2.75, 1.0), Color(0.85, 0.88, 0.82), 0.7, 6.5, true)
	kit.light(Vector3(4.8, 2.75, -6.5), Color(0.7, 0.75, 0.72), 0.35, 5.0)
	kit.light(Vector3(4.8, 2.75, 6.2), Color(0.85, 0.88, 0.82), 0.5, 5.0)
	kit.light(Vector3(4.8, 2.75, -11.8), Color(0.7, 0.75, 0.72), 0.3, 5.0)
	for marker in [Vector3(-5, 0, 2), Vector3(-5, 0, -9), Vector3(5, 0, -0.5)]:
		corridor_markers.append(RESEARCH + marker)
	research_clock = preload("res://scripts/wall_clock.gd").new()
	research_clock.position = Vector3(1.38, 2.3, -6)
	research_clock.rotation.y = -PI / 2
	root_research.add_child(research_clock)
	for z in [5.5, -1.0]: kit.blinds(Vector3(-7.86, 1.75, z), 1.6, PI / 2)
	kit.blinds(Vector3(-7.86, 1.75, -10.5), 1.4, PI / 2)
	human_resources()
	historical_archive()
	observation_room()
	corridor_details()
	mounts.append(camera_mount(CAM06[0], CAM06[1]))
	mounts.append(camera_mount(CAM07[0], CAM07[1]))

func observation_glass() -> void:
	# Divisa observação / equipamentos (z = -3) com o vidro e a porta lateral.
	# x 1.5–2.0 pilar · 2.0–5.7 vidro (peitoril 0–1,0 m, verga 2,3–3 m) ·
	# 5.7–5.85 pilar · 5.85–7.35 porta · 7.35–8 parede.
	kit.wall(Vector3(1.75, 1.5, -3), Vector3(0.5, 3, 0.2))
	kit.box(Vector3(3.85, 0.5, -3), Vector3(3.7, 1.0, 0.2), "wall_green")
	kit.box(Vector3(3.85, 2.65, -3), Vector3(3.7, 0.7, 0.2), "wall_green")
	kit.box(Vector3(5.775, 1.5, -3), Vector3(0.15, 3, 0.2), "wall_green")
	kit.box(Vector3(6.6, 2.75, -3), Vector3(1.5, 0.5, 0.2), "wall_green")
	kit.wall(Vector3(7.675, 1.5, -3), Vector3(0.65, 3, 0.2))
	glass = MeshInstance3D.new()
	var pane := BoxMesh.new()
	pane.size = Vector3(3.7, 1.3, 0.04)
	glass.mesh = pane
	glass.position = Vector3(3.85, 1.65, -3)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.12, 0.16, 0.16, 0.32)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.metallic = 0.6
	material.roughness = 0.08
	glass.material_override = material
	root_research.add_child(glass)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = pane.size
	shape.shape = box
	body.add_child(shape)
	body.position = glass.position
	root_research.add_child(body)
	for x in [1.95, 5.75]: Art.box(root_research, Vector3(x, 1.65, -3), Vector3(0.08, 1.38, 0.1), Color(0.1, 0.12, 0.11))
	for y in [1.0, 2.3]: Art.box(root_research, Vector3(3.85, y, -3), Vector3(3.9, 0.08, 0.1), Color(0.1, 0.12, 0.11))
	observer_spot = RESEARCH + Vector3(3.85, 0, -4.4)

func human_resources() -> void:
	kit.table(Vector3(-5.2, 0, -1.6), Vector2(2.6, 1.2))
	kit.table(Vector3(-5.2, 0, 4.6), Vector2(2.4, 1.2))
	for z in [-2.52, 1.2, 6.9]:
		world.dressing.shelf(root_research, Vector3(-7.45, 0, z), PI / 2, int(absf(z) * 13) + 7, true)
		kit.box(Vector3(-7.45, 1, z), Vector3(0.6, 2, 1.1), "metal").hide()
	# Longe da porta (z 0) e da passagem ao norte (z -3,2).
	var cabinets := [-2.5, 1.5, 2.75]
	for index in range(3):
		var cabinet := Art.external(root_research, "drawer_cabinet", Vector3(-2.3, 0, cabinets[index]), Vector3(1.15, 1.25, 0.6), -PI / 2)
		cabinet.name = "ArquivoDeAco%d" % index
		kit.box(Vector3(-2.3, 0.625, cabinets[index]), Vector3(0.6, 1.25, 1.15), "metal").hide()
	var ids := ["folder_117", "folder_017", "folder_170"]
	for index in range(3):
		var id: String = ids[index]
		var folder := kit.item(id, "Abrir pasta " + preload("res://scripts/late_data.gd").FOLDERS[id][0], Vector3(-5.9 + index * 0.62, 1.12, -1.55), Vector3(0.36, 0.06, 0.48), "binder")
		var tag := Label3D.new()
		tag.text = id.substr(7)
		tag.rotation.x = -PI / 2
		tag.position = Vector3(0, 0.04, 0.12)
		tag.pixel_size = 0.0009
		tag.font_size = 48
		tag.outline_size = 0
		tag.modulate = Color(0.12, 0.1, 0.06)
		folder.add_child(tag)
	kit.item("hr_poster", "Ler aviso do RH", Vector3(-1.63, 1.75, -2.6), Vector3(0.05, 0.7, 0.55), "")
	Art.box(world.objects.hr_poster, Vector3.ZERO, Vector3(0.02, 0.7, 0.55), Color(0.78, 0.76, 0.62))
	kit.item("daniel_folder", "Examinar pasta 'REIS, DANIEL'", Vector3(-4.4, 1.12, 4.5), Vector3(0.36, 0.06, 0.48), "binder")
	var augusto := kit.item("augusto_drawer", "Examinar gaveta emperrada", Vector3(-2.3, 0.5, 4.6), Vector3(0.62, 0.32, 1.0), "")
	Art.external(augusto, "drawer_cabinet", Vector3(0, -0.5, 0), Vector3(1.1, 1.2, 0.58), -PI / 2)
	augusto_leaf = Node3D.new()
	augusto.add_child(augusto_leaf)
	Art.box(augusto_leaf, Vector3(0.32, 0.18, 0), Vector3(0.04, 0.26, 0.9), Color(0.25, 0.28, 0.25))
	var tag := Label3D.new()
	tag.text = "F — FERRAZ"
	tag.position = Vector3(0.35, 0.2, 0)
	tag.rotation.y = PI / 2
	tag.pixel_size = 0.0008
	tag.font_size = 40
	tag.outline_size = 0
	tag.modulate = Color(0.2, 0.18, 0.12)
	augusto_leaf.add_child(tag)
	var terminal := kit.item("validation_terminal", "Usar terminal do RH", Vector3(-5.2, 1.4, 4.35), Vector3(0.7, 0.6, 0.5), "")
	Art.imported(terminal, "crt_monitor", Vector3(0, -0.32, 0), Vector3(0.62, 0.5, 0.48))
	kit.screen(terminal, Vector3(0, -0.02, 0.26), Vector2(0.42, 0.3), Color(0.05, 0.25, 0.14), 0)
	kit.plaque("RECURSOS HUMANOS — MATRÍCULAS\nSEGURANÇA PATRIMONIAL: 0__", Vector3(-2.5, 2.5, -3.08), 0, 0.0011)

func historical_archive() -> void:
	for x in [-7.45]:
		for z in [-6.0, -7.3, -8.6, -12.9]:
			world.dressing.shelf(root_research, Vector3(x, 0, z), PI / 2, int(absf(z) * 17) + 3, true)
			kit.box(Vector3(x, 1, z), Vector3(0.6, 2, 1.1), "metal").hide()
	kit.table(Vector3(-4.6, 0, -8.6), Vector2(2.6, 1.2))
	var dvr := kit.item("dvr_terminal", "Usar terminal do DVR — gravações de 2006", Vector3(-4.6, 1.4, -8.85), Vector3(0.7, 0.6, 0.5), "")
	Art.imported(dvr, "crt_monitor", Vector3(0, -0.32, 0), Vector3(0.62, 0.5, 0.48))
	kit.screen(dvr, Vector3(0, -0.02, 0.26), Vector2(0.42, 0.3), Color(0.06, 0.2, 0.18), 0)
	var rack := kit.item("sv2_module", "Examinar rack do DVR", Vector3(-4.2, 1.05, -13.55), Vector3(1.2, 2.1, 0.55), "")
	Art.rounded_box(rack, Vector3.ZERO, Vector3(1.2, 2.1, 0.55), Color(0.05, 0.065, 0.06))
	for index in range(6):
		Art.box(rack, Vector3(0, -0.75 + index * 0.28, 0.29), Vector3(1.05, 0.2, 0.02), Color(0.12, 0.15, 0.14))
		Art.box(rack, Vector3(0.42, -0.75 + index * 0.28, 0.3), Vector3(0.05, 0.03, 0.01), Color(0.2, 0.85, 0.35) if index != 3 else Color(0.9, 0.5, 0.1))
	var module_tag := Label3D.new()
	module_tag.text = "SÍNTESE VOCAL — SV-2"
	module_tag.position = Vector3(-0.15, 0.09, 0.31)
	module_tag.pixel_size = 0.0007
	module_tag.font_size = 40
	module_tag.outline_size = 0
	module_tag.modulate = Color(0.85, 0.82, 0.6)
	rack.add_child(module_tag)
	sv2_lever = Node3D.new()
	sv2_lever.position = Vector3(0.48, 0.09, 0.32)
	rack.add_child(sv2_lever)
	Art.box(sv2_lever, Vector3(0, 0.07, 0.04), Vector3(0.04, 0.16, 0.04), Color(0.75, 0.15, 0.08))
	kit.table(Vector3(-2.9, 0, -12.4), Vector2(1.2, 1.0))
	var phone := kit.item("hist_phone", "Examinar telefone com visor", Vector3(-2.9, 1.18, -12.4), Vector3(0.34, 0.2, 0.3), "phone")
	phone.rotation.y = PI / 2
	phone_display = Label3D.new()
	phone_display.text = "RAMAL —"
	phone_display.position = Vector3(0, 0.14, 0.08)
	phone_display.rotation.x = -0.6
	phone_display.pixel_size = 0.00045
	phone_display.font_size = 24
	phone_display.outline_size = 0
	phone_display.modulate = Color(0.55, 0.95, 0.6)
	phone.add_child(phone_display)

func observation_room() -> void:
	var chair := Art.external(root_research, "SchoolChair_01", Vector3(4.3, 0, 2.6), Vector3(0.65, 1.2, 0.65), PI)
	chair.name = "CadeiraDoTeste"
	kit.box(Vector3(4.3, 0.45, 2.6), Vector3(0.55, 0.9, 0.55), "metal").hide()
	kit.table(Vector3(4.3, 0, 0.9), Vector2(1.8, 1.0))
	var terminal := kit.item("test_terminal", "Usar terminal — teste 14", Vector3(4.3, 1.4, 0.75), Vector3(0.7, 0.6, 0.5), "")
	Art.imported(terminal, "crt_monitor", Vector3(0, -0.32, 0), Vector3(0.62, 0.5, 0.48))
	test_screen = kit.screen(terminal, Vector3(0, -0.02, 0.26), Vector2(0.42, 0.3), Color(0.05, 0.25, 0.14), 0)
	# Cabo grosso atrás do terminal até o interruptor com fita "NÃO".
	world.dressing.cable(root_research, [Vector3(4.3, 1.3, 0.45), Vector3(4.3, 1.1, 0.42), Vector3(4.9, 0.1, 0.3), Vector3(5.6, 0.1, 0.25)], 0.03)
	var power := kit.item("test_switch", "Examinar interruptor atrás do terminal", Vector3(5.62, 0.35, 0.25), Vector3(0.2, 0.3, 0.16), "box")
	switch_handle = Node3D.new()
	switch_handle.position = Vector3(0, 0.02, 0.09)
	power.add_child(switch_handle)
	Art.box(switch_handle, Vector3(0, 0.05, 0), Vector3(0.04, 0.1, 0.04), Color(0.7, 0.7, 0.62))
	var tape := Label3D.new()
	tape.text = "NÃO"
	tape.position = Vector3(0, -0.08, 0.085)
	tape.pixel_size = 0.0009
	tape.font_size = 48
	tape.outline_size = 0
	tape.modulate = Color(0.08, 0.06, 0.05)
	power.add_child(tape)
	Art.box(power, Vector3(0, -0.08, 0.082), Vector3(0.14, 0.05, 0.004), Color(0.78, 0.74, 0.55))
	cable_hint = OmniLight3D.new()
	cable_hint.position = Vector3(5.5, 0.6, 0.6)
	cable_hint.light_color = Color(0.95, 0.8, 0.45)
	cable_hint.light_energy = 0.0
	cable_hint.omni_range = 1.4
	root_research.add_child(cable_hint)
	var drawer := kit.item("test_drawer", "Examinar gaveta de segurança", Vector3(3.35, 0.82, 0.9), Vector3(0.12, 0.18, 0.5), "box")
	drawer_leaf = Node3D.new()
	drawer.add_child(drawer_leaf)
	Art.box(drawer_leaf, Vector3(-0.07, 0, 0), Vector3(0.02, 0.16, 0.48), Color(0.28, 0.3, 0.27))
	kit.item("test_sheet", "Ler folha de controle", Vector3(3.8, 1.1, 1.05), Vector3(0.32, 0.02, 0.24), "paper")
	kit.item("test_audio", "Ouvir microcassete", Vector3(4.95, 1.13, 1.1), Vector3(0.18, 0.06, 0.12), "box")
	# Sala de equipamentos: tripés, câmeras antigas, poeira sem pegadas.
	for index in range(3):
		var stand := Node3D.new()
		stand.position = Vector3(2.8 + index * 1.4, 0, -5.2 - (index % 2) * 0.8)
		root_research.add_child(stand)
		for angle in [0.0, 2.1, 4.2]:
			var leg: MeshInstance3D = world.dressing.cylinder(stand, Vector3(sin(angle) * 0.18, 0.65, cos(angle) * 0.18), 0.012, 1.32, Color(0.18, 0.18, 0.16))
			leg.rotation = Vector3(cos(angle) * 0.14, 0, -sin(angle) * 0.14)
		Art.external(stand, "security_camera_01", Vector3(0, 1.32, 0), Vector3(0.22, 0.2, 0.36), PI)
	kit.item("equipment_floor", "Examinar a poeira no chão", Vector3(4.6, 0.02, -7.2), Vector3(2.4, 0.04, 2.0), "")
	var dust := Art.box(world.objects.equipment_floor, Vector3.ZERO, Vector3(2.4, 0.004, 2.0), Color(0.36, 0.35, 0.31))
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kit.item("export_note_1", "Examinar papel preso à parede", Vector3(7.3, 1.3, -13.88), Vector3(0.22, 0.3, 0.03), "")
	Art.box(world.objects.export_note_1, Vector3.ZERO, Vector3(0.2, 0.28, 0.006), Color(0.74, 0.7, 0.55))

	# As duas pontas do lado leste, com o que o andar já usa.
	for entry in [[7.45, 6.6, 31], [7.45, -11.0, 47], [7.45, -12.4, 53]]:
		world.dressing.shelf(root_research, Vector3(entry[0], 0, entry[1]), -PI / 2, entry[2], true)
		kit.box(Vector3(entry[0], 1, entry[1]), Vector3(0.6, 2, 1.1), "metal").hide()
	for point in [Vector3(2.1, 0, 7.4), Vector3(2.2, 0, -13.4), Vector3(3.0, 0, -13.5)]:
		Art.external(root_research, "cardboard_box_01", point, Vector3(0.6, 0.5, 0.45))
		kit.box(point + Vector3(0, 0.25, 0), Vector3(0.6, 0.5, 0.45), "metal").hide()

func corridor_details() -> void:
	for side in [-1.0, 1.0]:
		# A oeste, z -3,5 é o vão da passagem.
		for z in [5.0, -2.2 if side < 0 else -3.5, -7.6]:
			var frame := Art.box(root_research, Vector3(side * 1.38, 1.65, z), Vector3(0.03, 0.42, 0.34), Color(0.16, 0.13, 0.09))
			frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			Art.box(root_research, Vector3(side * 1.36, 1.65, z), Vector3(0.012, 0.32, 0.25), Color(0.45, 0.47, 0.42))
	var breakers := kit.item("research_breakers", "Abrir quadro de manutenção do andar", Vector3(1.24, 1.45, -12.2), Vector3(0.25, 0.9, 0.7), "")
	Art.external(breakers, "power_box_01", Vector3(0.05, -0.45, 0), Vector3(0.7, 0.9, 0.22), -PI / 2)
	kit.plaque("QUADRO 3º — TERMINAIS / ILUMINAÇÃO", Vector3(1.38, 2.1, -12.2), PI / 2, 0.0009)
	breaker_hint = OmniLight3D.new()
	breaker_hint.position = Vector3(0.7, 1.6, -12.2)
	breaker_hint.light_color = Color(0.95, 0.8, 0.45)
	breaker_hint.light_energy = 0.0
	breaker_hint.omni_range = 1.6
	root_research.add_child(breaker_hint)
	# Porta "RECEPÇÃO" que não estava lá: aparece só no capítulo 4.
	kit.door("fake_door", Vector3(0, 0, -13.78), "recepção", false)

func camera_mount(point: Vector3, target: Vector3) -> Node3D:
	var mount := Node3D.new()
	add_child(mount)
	mount.global_position = point
	mount.look_at(target, Vector3.UP)
	var lens := Marker3D.new()
	lens.name = "Lens"
	mount.add_child(lens)
	Art.external(mount, "security_camera_01", Vector3(0, -0.08, 0.22), Vector3(0.28, 0.24, 0.43))
	Art.box(mount, Vector3(-0.1, 0.05, 0.02), Vector3(0.02, 0.02, 0.02), Color(0.2, 0.8, 0.35))
	world.upper.mesh_layers(mount, 2)
	return mount

# ------------------------------------------------------- corredor repetido
func build_loop() -> void:
	var loop_kit := Kit.new(world, root_loop, LOOP)
	var length := LOOP_LENGTH * 2
	loop_kit.floor_slab(-1.5, -length, 1.5, 0, "floor_security")
	loop_kit.wall_z(-1.5, -length, 0, [], "wall_green")
	loop_kit.wall_z(1.5, -length, 0, [], "wall_green")
	loop_kit.box(Vector3(0, 1.5, 0.15), Vector3(3.2, 3, 0.2), "wall_green")
	loop_kit.box(Vector3(0, 1.5, -length - 0.15), Vector3(3.2, 3, 0.2), "wall_green")
	loop_kit.door("loop_back", Vector3(0, 0, -0.07), "escada de serviço", false)
	loop_kit.door("loop_far", Vector3(0, 0, -length + 0.07), "escada de serviço", false)
	world.doors.loop_far.rotation.y = PI
	for half in range(2):
		var shift := -LOOP_LENGTH * half
		var lamp_a := loop_kit.light(Vector3(0, 2.75, shift - 3.5), Color(0.7, 0.84, 0.8), 0.55, 5.5, false, false)
		var lamp_b := loop_kit.light(Vector3(0, 2.75, shift - 10.5), Color(0.7, 0.84, 0.8), 0.55, 5.5, false, false)
		loop_lights.append_array([lamp_a, lamp_b])
		var clock := preload("res://scripts/wall_clock.gd").new()
		clock.position = Vector3(-1.38, 2.3, shift - 5.0)
		clock.rotation.y = PI / 2
		root_loop.add_child(clock)
		loop_clocks.append(clock)
		for z in [shift - 2.0, shift - 9.0, shift - 12.5]:
			var frame := Art.box(root_loop, Vector3(1.38, 1.65, z), Vector3(0.03, 0.42, 0.34), Color(0.16, 0.13, 0.09))
			var photo := Art.box(root_loop, Vector3(1.36, 1.65, z), Vector3(0.012, 0.32, 0.25), Color(0.45, 0.47, 0.42))
			loop_photos.append_array([frame, photo])
			var nail := Art.box(root_loop, Vector3(1.39, 1.82, z), Vector3(0.02, 0.012, 0.012), Color(0.5, 0.48, 0.42))
			nail.hide()
			loop_nails.append(nail)
		for z in [shift - 3.0, shift - 11.0]:
			Art.box(root_loop, Vector3(-1.42, 1.25, z), Vector3(0.06, 2.5, 1.4), Color(0.2, 0.25, 0.22))
			var plate := Label3D.new()
			plate.text = "SALA DE PESQUISA"
			plate.position = Vector3(-1.38, 2.15, z)
			plate.rotation.y = PI / 2
			plate.pixel_size = 0.001
			plate.font_size = 40
			plate.outline_size = 0
			plate.modulate = Color(0.75, 0.82, 0.7)
			root_loop.add_child(plate)
			loop_plates.append(plate)
		# Porta lateral de emergência: placa verde visível desde a 1ª passagem.
		var side := Node3D.new()
		side.position = Vector3(1.42, 0, shift - 7.0)
		root_loop.add_child(side)
		Art.box(side, Vector3(0, 1.25, 0), Vector3(0.06, 2.5, 1.4), Color(0.12, 0.2, 0.17))
		Art.box(side, Vector3(-0.06, 1.05, 0), Vector3(0.05, 0.07, 1.0), Color(0.45, 0.46, 0.38))
		var exit_sign := loop_kit.screen(side, Vector3(-0.05, 2.7, 0), Vector2(0.6, 0.22), Color(0.1, 0.8, 0.35), -PI / 2)
		exit_sign.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var lock := Art.box(side, Vector3(-0.09, 1.05, 0.05), Vector3(0.06, 0.1, 0.08), Color(0.55, 0.5, 0.3))
		loop_padlocks.append(lock)
	loop_kit.item("loop_side", "Abrir porta lateral de emergência", Vector3(1.38, 1.25, -7.0), Vector3(0.12, 2.5, 1.4), "")
	# Névoa densa no corredor: o fundo fica a 13 m antes da costura e a 27 m
	# depois; com o ar carregado, as duas distâncias se leem igual.
	var haze := FogVolume.new()
	haze.size = Vector3(3.0, 3.0, length)
	haze.position = Vector3(0, 1.5, -length / 2)
	var haze_material := FogMaterial.new()
	haze_material.density = 0.12
	haze_material.albedo = Color(0.05, 0.065, 0.065)
	haze.material = haze_material
	root_loop.add_child(haze)
	side_glow = OmniLight3D.new()
	side_glow.position = Vector3(0.8, 1.6, -7.0)
	side_glow.light_color = Color(0.3, 1.0, 0.55)
	side_glow.light_energy = 0.0
	side_glow.omni_range = 3.0
	root_loop.add_child(side_glow)

# ------------------------------------------------------ recepção reproduzida
func build_fake_reception() -> void:
	var fake := Kit.new(world, root_fake, FAKE)
	fake.floor_slab(-8, 4, 8, 12, "floor_reception")
	fake.wall_z(-8, 4, 12, [], "wall_cream")
	fake.wall_z(8, 4, 12, [], "wall_cream")
	fake.wall_x(4, -8, 8, [0], "wall_cream")
	fake.wall_x(12, -8, 8, [0], "wall_cream")
	fake.door("fake_exit", Vector3(0, 0, 4), "corredor", false)
	# Porta de vidro como a original; atrás dela, só o alpendre com chuva.
	var entrance := preload("res://scripts/door.gd").new()
	entrance.glazed = true
	entrance.display_name = "entrada do Vesper"
	entrance.position = FAKE + Vector3(0, 0, 12)
	entrance.access = func(): return world.game.chapter.can_open("fake_entrance")
	world.add_child(entrance)
	world.doors["fake_entrance"] = entrance
	# A rua nunca chega: um alpendre fechado com chuva e escuro.
	fake.floor_slab(-3, 12, 3, 15, "floor_concrete")
	fake.box(Vector3(0, 1.5, 15.2), Vector3(6.4, 3, 0.2), "wall_concrete")
	for x in [-3.1, 3.1]: fake.box(Vector3(x, 1.5, 13.6), Vector3(0.2, 3, 3.2), "wall_concrete")
	var night := Art.box(root_fake, Vector3(0, 1.5, 15.08), Vector3(6, 3, 0.02), Color(0.01, 0.015, 0.02))
	night.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rain := CPUParticles3D.new()
	rain.position = Vector3(0, 2.9, 13.6)
	rain.amount = 160
	rain.lifetime = 0.5
	rain.preprocess = 0.5
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(2.8, 0.1, 1.4)
	rain.direction = Vector3(0.05, -1, 0.04)
	rain.spread = 3
	rain.initial_velocity_min = 8
	rain.initial_velocity_max = 10
	var drop := BoxMesh.new()
	drop.size = Vector3(0.008, 0.18, 0.008)
	var drop_material := StandardMaterial3D.new()
	drop_material.albedo_color = Color(0.23, 0.31, 0.35)
	drop.material = drop_material
	rain.mesh = drop
	root_fake.add_child(rain)
	var street_glow := OmniLight3D.new()
	street_glow.position = Vector3(0, 2.6, 14.2)
	street_glow.light_color = Color(0.45, 0.55, 0.7)
	street_glow.light_energy = 0.35
	street_glow.omni_range = 4.0
	root_fake.add_child(street_glow)
	fake.table(Vector3(-3.3, 0, 7.5), Vector2(3, 1.1))
	var clock := preload("res://scripts/wall_clock.gd").new()
	clock.position = Vector3(-2.9, 2.28, 4.14)
	root_fake.add_child(clock)
	clock.set_time("23:57")
	fake.plaque("PORTARIA · TÉRREO\nIDENTIFICAÇÃO E ENTREGA DE CHAVES", Vector3(-4.8, 2.6, 4.18), 0, 0.0013)
	world.dressing.plant(root_fake, Vector3(4.8, 0, 10.8), 1.0, 12)
	# Mesmos móveis da recepção real: banco de espera e vaso junto à parede.
	Art.external(root_fake, "painted_wooden_bench", Vector3(6.6, 0, 4.42), Vector3(1.165, 0.889, 0.497))
	fake.box(Vector3(6.6, 0.44, 4.42), Vector3(1.165, 0.889, 0.497), "metal").hide()
	Art.external(root_fake, "potted_plant_01", Vector3(4.8, 0, 5.0), Vector3(0.6, 0.9, 0.6))
	fake.light(Vector3(0, 2.75, 8), Color(0.92, 0.79, 0.6), 0.85, 8.0, true)
	fake.light(Vector3(-4.5, 2.75, 8), Color(0.92, 0.79, 0.6), 0.5, 5.0)
	var ids := ["envelope_017", "envelope_018", "envelope_019", "envelope_020"]
	for index in range(4):
		var envelope := fake.item(ids[index], "Ler envelope — " + preload("res://scripts/late_data.gd").ENVELOPES[ids[index]][0], Vector3(-4.3 + index * 0.62, 1.1 + index * 0.004, 7.5), Vector3(0.5, 0.02, 0.36), "envelope")
		envelope.rotation.y = (index - 1.5) * 0.12
	fake.item("export_note_2", "Examinar papel colado sob o balcão", Vector3(-3.3, 0.86, 7.0), Vector3(0.4, 0.04, 0.3), "paper")
