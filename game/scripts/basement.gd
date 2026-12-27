extends Node3D
# Capítulo 5 — o subsolo do Projeto MÍMESIS, a sala que a CAM-00 filma, as três
# salas de controle das transmissões e a sala branca do Final C.
const Kit = preload("res://scripts/sector_kit.gd")
const Art = preload("res://scripts/art.gd")
const Data = preload("res://scripts/late_data.gd")
const BASE := Vector3(-160, 0, 0)
const SIM := Vector3(-160, 0, -100)
const ROOMS := Vector3(-160, 0, -175)
const WHITE := Vector3(-160, 0, 100)
const ARRIVAL := BASE + Vector3(0, 6.35, 16.9)
const BOTTOM := BASE + Vector3(0, 0.05, 9.5)
const CONTROL_POINT := BASE + Vector3(4.5, 0.05, 1.0)
const SIM_ARRIVAL := SIM + Vector3(-0.6, 0.05, 1.7)
const WHITE_ARRIVAL := WHITE + Vector3(0, 0.05, 2.0)
const CAM08 := [BASE + Vector3(1.1, 2.7, 7.4), BASE + Vector3(-0.2, 1.0, -18)]
const CAM00 := [SIM + Vector3(2.45, 2.6, 2.45), SIM + Vector3(-0.2, 0.9, -0.3)]
# Porta do subsolo no térreo: face oeste da parede do almoxarifado, dentro da
# escada de serviço. Trancada desde o capítulo 1.
const DOOR_POINT := Vector3(-8.22, 0, -4)

var world: Node3D
var kit: Kit
var root_base: Node3D
var root_sim: Node3D
var root_rooms: Node3D
var root_white: Node3D
var mounts: Array = []
var basement_lights: Array = []
var profile_screens: Array = []
var lab_clock: Node3D
var sim_light: OmniLight3D
var sim_lamp: OmniLight3D
var sim_figure: Node3D
var sim_lamp_glow: MeshInstance3D
var room_cameras: Array = []
var glass_x := 0.0
var reflection: Node3D
var core_room: Node3D
var white_window: MeshInstance3D
var echo_points: Array = []

func _ready() -> void:
	name = "SubsoloMimesis"
	root_base = container("Subsolo", BASE)
	root_sim = container("SalaDeSimulacao", SIM)
	root_rooms = container("SalasDasTransmissoes", ROOMS)
	root_white = container("SalaBranca", WHITE)
	build_door()
	build_stairwell()
	build_corridor()
	build_rooms()
	build_simulation()
	build_transmissions()
	build_white_room()

func container(label: String, offset: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = label
	node.position = offset
	add_child(node)
	return node

func build_door() -> void:
	world.make_door("basement_portal", DOOR_POINT, "subsolo")
	world.doors.basement_portal.rotation.y = PI / 2
	var plate: Label3D = world.add_sign("SUBSOLO — ACESSO RESTRITO\nCIRCUITO D / ISOLADO", DOOR_POINT + Vector3(-0.14, 2.85, 0), -PI / 2)
	plate.pixel_size = 0.0011

func wall_lamp(point: Vector3, color: Color = Color(0.82, 0.86, 0.78), energy: float = 0.9, reach: float = 6.0) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = point
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = reach
	lamp.shadow_enabled = true
	lamp.shadow_bias = 0.04
	root_base.add_child(lamp)
	world.interior_lights.append(lamp)
	world.pulse_light(lamp)
	basement_lights.append(lamp)
	var cage := Art.box(root_base, point + Vector3(0, 0.12, 0), Vector3(0.22, 0.12, 0.16), Color(0.2, 0.22, 0.2))
	cage.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return lamp

func build_stairwell() -> void:
	kit = Kit.new(world, root_base, BASE)
	# Três lances: mais fundo do que o prédio permitiria.
	kit.box(Vector3(0, -0.15, 13), Vector3(5, 0.3, 10), "floor_concrete")
	kit.box(Vector3(0, 9.2, 13), Vector3(5.4, 0.4, 10.4), "ceiling")
	for x in [-2.6, 2.6]: kit.box(Vector3(x, 4.5, 13), Vector3(0.2, 9.0, 10.4), "service_wall")
	kit.box(Vector3(0, 4.5, 18.1), Vector3(5.4, 9.0, 0.2), "service_wall")
	kit.box(Vector3(0, 6.0, 7.9), Vector3(5.4, 6.0, 0.2), "service_wall")
	kit.landing(Vector3(0, 6.3, 17), Vector2(5, 2))
	# O patamar intermediário vai até a parede norte: nenhum vão para o fundo.
	kit.landing(Vector3(0, 4.2, 9.75), Vector2(5, 3.5))
	kit.landing(Vector3(0, 2.1, 17), Vector2(5, 2))
	kit.flight(-1.2, 16.0, 11.5, 6.3, 4.2, 2.0)
	kit.flight(1.2, 11.5, 16.0, 4.2, 2.1, 2.0)
	kit.flight(-1.2, 16.0, 11.5, 2.1, 0.0, 2.0)
	kit.box(Vector3(0, 4.25, 13.75), Vector3(0.4, 8.5, 4.5), "service_wall")
	# Fecha o vão sob o patamar sul e sob o lance do meio.
	kit.box(Vector3(0, 1.0, 17), Vector3(5, 2.0, 2), "service_wall")
	kit.box(Vector3(1.3, 1.0, 13.75), Vector3(2.2, 2.0, 4.5), "service_wall")
	kit.box(Vector3(1.3, 6.85, 16.0), Vector3(2.2, 1.1, 0.1), "metal")
	kit.door("basement_return", Vector3(0, 6.3, 17.78), "escada de serviço", false)
	for entry in [[Vector3(2.45, 7.6, 17.0), "SUBSOLO 1"], [Vector3(2.45, 5.5, 10.5), "SUBSOLO 2"], [Vector3(-2.45, 3.4, 17.0), "SUBSOLO 3"], [Vector3(-2.45, 1.4, 9.6), "SUBSOLO 7\nPROJETO MÍMESIS"]]:
		var side: float = 1.0 if entry[0].x > 0 else -1.0
		kit.plaque(entry[1], entry[0], -side * PI / 2, 0.0016)
	wall_lamp(Vector3(-2.35, 8.4, 17.0))
	wall_lamp(Vector3(2.35, 6.3, 10.5), Color(0.82, 0.86, 0.78), 0.7)
	wall_lamp(Vector3(-2.35, 4.2, 17.0), Color(0.8, 0.82, 0.7), 0.6)
	wall_lamp(Vector3(2.35, 2.1, 9.6), Color(0.85, 0.75, 0.62), 0.7)
	echo_points = [BASE + Vector3(0, 7.5, 10.0), BASE + Vector3(0, 5.0, 18.0), BASE + Vector3(0, 3.5, 9.0), BASE + Vector3(0, 9.0, 17.0)]

func build_corridor() -> void:
	kit.floor_slab(-1.5, -20, 1.5, 8, "floor_concrete")
	kit.wall_x(8, -9, 9, [0], "service_wall")
	kit.wall_z(-1.5, -20, 8, [4, -4.5, -14.5], "wall_green")
	kit.wall_z(1.5, -20, 8, [3, -15], "wall_green")
	kit.wall_z(-9, -20, 8, [], "wall_green")
	kit.wall_z(9, -20, 8, [], "wall_green")
	kit.wall_x(0, -9, -1.5, [], "wall_green")
	kit.wall_x(-9, -9, -1.5, [], "wall_green")
	kit.wall_x(-2, 1.5, 9, [], "wall_green")
	kit.wall_x(-10, 1.5, 9, [], "wall_green")
	kit.wall_x(-20, -9, 9, [0], "wall_concrete")
	kit.plaque("PROJETO MÍMESIS — PRESERVAÇÃO COGNITIVA", Vector3(0, 2.78, 7.78), PI, 0.0015)
	for z in [5.0, -4.0, -13.0]: wall_lamp(Vector3(0, 2.8, z), Color(0.62, 0.78, 0.74), 0.55, 5.5)
	var panel := kit.item("door_panel", "Ler painel de portas", Vector3(-1.38, 1.5, -18.2), Vector3(0.06, 0.6, 0.9), "")
	Art.box(panel, Vector3.ZERO, Vector3(0.04, 0.6, 0.9), Color(0.05, 0.07, 0.065))
	var text := Label3D.new()
	text.text = "PAINEL DE PORTAS\nNÚCLEO — PORTA ABERTA\nSERVIDORES — LIVRE\nMANUTENÇÃO — TECLADO"
	text.position = Vector3(0.04, 0, 0)
	text.rotation.y = PI / 2
	text.pixel_size = 0.0008
	text.font_size = 40
	text.outline_size = 0
	text.modulate = Color(0.5, 1.0, 0.65)
	panel.add_child(text)
	mounts.append(camera_mount(CAM08[0], CAM08[1]))

func build_rooms() -> void:
	kit.floor_slab(-9, 0, -1.5, 8, "floor_security")
	kit.floor_slab(-9, -9, -1.5, 0, "floor_reception")
	kit.floor_slab(-9, -20, -1.5, -9, "floor_concrete")
	kit.floor_slab(1.5, -2, 9, 8, "floor_security")
	kit.floor_slab(1.5, -20, 9, -10, "floor_concrete")
	kit.floor_slab(-5, -32, 5, -20, "floor_concrete")
	kit.wall_z(-5, -32, -20, [], "wall_concrete")
	kit.wall_z(5, -32, -20, [], "wall_concrete")
	kit.wall_x(-32, -5, 5, [], "wall_concrete")
	kit.door("lab", Vector3(-1.5, 0, 4), "laboratório")
	kit.door("profiles", Vector3(-1.5, 0, -4.5), "perfis")
	kit.door("servers", Vector3(-1.5, 0, -14.5), "servidores")
	for id in ["lab", "profiles", "servers"]: world.doors[id].rotation.y = -PI / 2 # abrem para dentro da sala
	kit.door("control", Vector3(1.5, 0, 3), "sala de controle")
	kit.door("maintenance", Vector3(1.5, 0, -15), "manutenção")
	kit.door("core", Vector3(0, 0, -20), "núcleo", false)
	kit.plaque("LABORATÓRIO", Vector3(-1.38, 2.72, 5.9), PI / 2)
	kit.plaque("PERFIS PRESERVADOS", Vector3(-1.38, 2.72, -2.6), PI / 2)
	kit.plaque("SERVIDORES", Vector3(-1.38, 2.72, -12.6), PI / 2)
	kit.plaque("CONTROLE DE TRANSMISSÕES", Vector3(1.38, 2.72, 4.9), -PI / 2)
	kit.plaque("MANUTENÇÃO\nACESSO POR MATRÍCULA", Vector3(1.38, 2.72, -13.1), -PI / 2)
	kit.plaque("NÚCLEO", Vector3(0, 2.8, -19.88), 0, 0.0017)
	laboratory()
	profiles_room()
	servers_room()
	control_room()
	maintenance_room()
	core()

func laboratory() -> void:
	wall_lamp(Vector3(-5.2, 2.8, 4.0), Color(0.9, 0.86, 0.74), 0.8, 6.5)
	kit.table(Vector3(-5.2, 0, 2.2), Vector2(3.0, 1.2))
	kit.table(Vector3(-4.0, 0, 6.6), Vector2(2.2, 1.0))
	for index in range(4):
		var doc := kit.item("incident_doc_%d" % index, "Ler documento: " + Data.INCIDENT_DOCS[[2, 0, 3, 1][index]][0], Vector3(-6.3 + index * 0.72, 1.1, 2.2), Vector3(0.36, 0.02, 0.28), "paper")
		doc.rotation.y = (index - 1.5) * 0.1
	var board := kit.item("corkboard", "Organizar documentos no quadro de cortiça", Vector3(-8.86, 1.6, 4.0), Vector3(0.06, 1.1, 2.0), "")
	Art.box(board, Vector3.ZERO, Vector3(0.04, 1.1, 2.0), Color(0.45, 0.32, 0.18))
	for index in range(4):
		Art.box(board, Vector3(0.03, 0.1, -0.7 + index * 0.47), Vector3(0.01, 0.42, 0.34), Color(0.7, 0.67, 0.54))
		Art.box(board, Vector3(0.04, 0.32, -0.7 + index * 0.47), Vector3(0.02, 0.03, 0.03), Color(0.75, 0.1, 0.08))
	Art.imported(root_base, "crt_monitor", Vector3(-4.4, 1.08, 6.6), Vector3(0.55, 0.42, 0.45), PI)
	Art.external(root_base, "vintage_radio_transceiver", Vector3(-3.4, 1.08, 6.6), Vector3(0.32, 0.18, 0.3))
	var terminal := kit.item("lab_terminal", "Usar terminal de monitoramento — CAM-08", Vector3(-4.4, 1.3, 6.6), Vector3(0.55, 0.45, 0.45), "")
	terminal.rotation.y = PI
	for index in range(5):
		var frame := Art.box(root_base, Vector3(-3.0 - index * 1.0, 1.75, 0.12), Vector3(0.36, 0.44, 0.02), Color(0.16, 0.13, 0.09))
		frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Art.box(root_base, Vector3(-3.0 - index * 1.0, 1.75, 0.135), Vector3(0.27, 0.34, 0.01), Color(0.42, 0.44, 0.4))
	lab_clock = preload("res://scripts/wall_clock.gd").new()
	lab_clock.position = Vector3(-6.4, 2.3, 7.88)
	lab_clock.rotation.y = PI
	root_base.add_child(lab_clock)

func profiles_room() -> void:
	wall_lamp(Vector3(-5.2, 2.8, -4.5), Color(0.55, 0.65, 0.7), 0.35, 5.5)
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode unshaded;
uniform float stare = 0.0;
uniform float power = 1.0;
uniform float seed = 0.0;
uniform float empty = 0.0;
float person(vec2 p, vec2 c){
 vec2 q=p-c;
 float head=1.0-smoothstep(0.85,1.0,length((q-vec2(0.0,0.22))/vec2(0.07,0.09)));
 float body=1.0-smoothstep(0.85,1.0,length((q-vec2(0.0,-0.12))/vec2(0.16,0.24)));
 return max(head,body);
}
void fragment(){
 vec2 p=UV; p.y=1.0-p.y;
 float grain=fract(sin(dot(UV*vec2(311.0,197.0)+TIME*0.7,vec2(12.98,78.23)))*43758.54);
 float line=step(0.92,fract(UV.y*120.0+TIME*2.0));
 vec3 room=vec3(0.04,0.07,0.065)+vec3(0.02,0.035,0.03)*p.y;
 float drift=sin(TIME*0.6+seed*3.1)*0.16*(1.0-stare);
 float who=person(p,vec2(0.5+drift,0.42))*(1.0-empty);
 vec3 color=mix(room,vec3(0.11,0.16,0.15),who);
 float eyes=stare*(1.0-empty)*(1.0-smoothstep(0.0,0.012,min(length(p-vec2(0.47+drift,0.65)),length(p-vec2(0.53+drift,0.65)))));
 color+=vec3(0.8,0.95,0.9)*eyes;
 color+=grain*0.05+line*0.02;
 ALBEDO=color*power;
}"""
	for index in range(6):
		var row := index / 3
		var column := index % 3
		var point := Vector3(-8.86, 1.35 + row * 0.95, -2.3 - column * 2.2)
		var monitor := kit.item("profile_%d" % index, "Observar monitor — " + Data.PROFILES[index][0], point, Vector3(0.12, 0.7, 1.0), "")
		Art.rounded_box(monitor, Vector3(-0.02, 0, 0), Vector3(0.1, 0.76, 1.06), Color(0.035, 0.045, 0.04))
		var screen := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(0.9, 0.6)
		screen.mesh = quad
		screen.position = Vector3(0.035, 0, 0)
		screen.rotation.y = PI / 2
		var material := ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter("seed", float(index))
		material.set_shader_parameter("empty", 1.0 if index == 5 else 0.0)
		screen.material_override = material
		monitor.add_child(screen)
		profile_screens.append(material)
		var tag := Label3D.new()
		tag.text = Data.PROFILES[index][0]
		tag.position = Vector3(0.04, -0.42, 0)
		tag.rotation.y = PI / 2
		tag.pixel_size = 0.0007
		tag.font_size = 36
		tag.outline_size = 0
		tag.modulate = Color(0.75, 0.78, 0.68)
		monitor.add_child(tag)

func servers_room() -> void:
	wall_lamp(Vector3(-5.2, 2.8, -14.5), Color(0.5, 0.62, 0.75), 0.5, 6.5)
	# Racks com frente de vidro: o reflexo ausente do capítulo.
	for index in range(6):
		var z := -18.6 + index * 1.15
		kit.box(Vector3(-8.7, 1.1, z), Vector3(0.5, 2.2, 1.05), "metal")
		for level in range(7):
			Art.box(root_base, Vector3(-8.44, 0.35 + level * 0.27, z), Vector3(0.02, 0.18, 0.9), Color(0.08, 0.1, 0.09))
			Art.box(root_base, Vector3(-8.43, 0.35 + level * 0.27, z + 0.38), Vector3(0.01, 0.02, 0.02), Color(0.2, 0.9, 0.4) if (index + level) % 3 else Color(0.9, 0.45, 0.1))
	glass_x = -7.95
	var glass := MeshInstance3D.new()
	var pane := BoxMesh.new()
	pane.size = Vector3(0.03, 2.1, 6.9)
	glass.mesh = pane
	glass.position = Vector3(glass_x, 1.15, -15.7)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.05, 0.07, 0.08, 0.45)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.metallic = 0.9
	material.roughness = 0.05
	glass.material_override = material
	root_base.add_child(glass)
	kit.item("rack_glass", "Examinar vidro do rack", Vector3(glass_x, 1.15, -15.7), Vector3(0.05, 2.1, 6.9), "")
	reflection = world.humanoid(Color(0.19, 0.28, 0.24), root_base)
	world.upper.mesh_layers(reflection, 1)
	reflection.hide()
	kit.table(Vector3(-4.2, 0, -12.2), Vector2(2.2, 1.1))
	var terminal := kit.item("original_terminal", "Abrir arquivo protegido — DANIEL_REIS_ORIGINAL", Vector3(-4.2, 1.4, -12.4), Vector3(0.7, 0.6, 0.5), "")
	Art.imported(terminal, "crt_monitor", Vector3(0, -0.32, 0), Vector3(0.62, 0.5, 0.48))
	kit.screen(terminal, Vector3(0, -0.02, 0.26), Vector2(0.42, 0.3), Color(0.25, 0.08, 0.06), 0)
	var meter := kit.item("power_meter", "Ler medidor de consumo", Vector3(-3.5, 1.6, -9.12), Vector3(0.6, 0.5, 0.05), "")
	Art.box(meter, Vector3.ZERO, Vector3(0.6, 0.5, 0.04), Color(0.06, 0.08, 0.07))
	var reading := Label3D.new()
	reading.text = "MEDIDOR DE CONSUMO\nMONITOR CTRL — 38 W — ATIVO\nSALAS A/C — SEM CARGA"
	reading.position = Vector3(0, 0, -0.03)
	reading.rotation.y = PI
	reading.pixel_size = 0.0007
	reading.font_size = 40
	reading.outline_size = 0
	reading.modulate = Color(0.95, 0.75, 0.35)
	meter.add_child(reading)
	kit.item("export_note_3", "Examinar papel dobrado sob o teclado", Vector3(-3.4, 1.1, -12.0), Vector3(0.24, 0.02, 0.18), "paper")

func control_room() -> void:
	wall_lamp(Vector3(5.2, 2.8, 3.0), Color(0.75, 0.85, 0.8), 0.65, 6.5)
	kit.table(Vector3(5.2, 0, 6.6), Vector2(3.4, 1.2))
	var console := kit.item("control_console", "Usar console — três transmissões", Vector3(5.2, 1.3, 6.5), Vector3(2.6, 0.6, 0.6), "")
	for index in range(3):
		Art.imported(console, "crt_monitor", Vector3(-0.85 + index * 0.85, -0.22, 0), Vector3(0.6, 0.46, 0.46), PI)
		kit.screen(console, Vector3(-0.85 + index * 0.85, 0.05, -0.25), Vector2(0.4, 0.28), Color(0.05, 0.2, 0.14), PI)
		var label := Label3D.new()
		label.text = ["A", "B", "C"][index]
		label.position = Vector3(-0.85 + index * 0.85, 0.36, -0.2)
		label.rotation.y = PI
		label.pixel_size = 0.0012
		label.font_size = 48
		label.outline_size = 0
		console.add_child(label)

func maintenance_room() -> void:
	wall_lamp(Vector3(5.2, 2.8, -15.0), Color(0.85, 0.72, 0.55), 0.5, 6.0)
	var keypad := Art.box(root_base, Vector3(1.38, 1.35, -14.0), Vector3(0.05, 0.22, 0.16), Color(0.08, 0.09, 0.085))
	keypad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var panel := kit.item("export_panel", "Usar painel de exportação de instância", Vector3(8.85, 1.4, -15.0), Vector3(0.12, 1.0, 1.4), "")
	Art.rounded_box(panel, Vector3.ZERO, Vector3(0.1, 1.0, 1.4), Color(0.06, 0.075, 0.07))
	kit.screen(panel, Vector3(-0.06, 0.12, 0), Vector2(1.1, 0.55), Color(0.05, 0.22, 0.16), -PI / 2)
	var label := Label3D.new()
	label.text = "EXPORTAÇÃO DE INSTÂNCIA\nMANUTENÇÃO — USO RESTRITO"
	label.position = Vector3(-0.07, -0.35, 0)
	label.rotation.y = -PI / 2
	label.pixel_size = 0.0008
	label.font_size = 40
	label.outline_size = 0
	panel.add_child(label)
	for index in range(3):
		kit.box(Vector3(2.4 + index * 1.2, 1.0, -19.5), Vector3(1.0, 2.0, 0.6), "metal")

func core() -> void:
	core_room = Node3D.new()
	core_room.name = "Nucleo"
	root_base.add_child(core_room)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 2.4, -26)
	glow.light_color = Color(0.45, 0.6, 0.85)
	glow.light_energy = 0.55
	glow.omni_range = 9
	glow.shadow_enabled = true
	root_base.add_child(glow)
	world.interior_lights.append(glow)
	basement_lights.append(glow)
	for side in [-1.0, 1.0]:
		for index in range(5):
			var z := -30.5 + index * 2.0
			var rack := Art.box(core_room, Vector3(side * 4.4, 1.2, z), Vector3(0.9, 2.4, 1.6), Color(0.04, 0.05, 0.055))
			rack.name = "Rack"
			for level in range(8):
				Art.box(core_room, Vector3(side * 3.93, 0.3 + level * 0.27, z + 0.5), Vector3(0.02, 0.02, 0.02), Color(0.3, 0.6, 1.0))
	kit.box(Vector3(-4.4, 1.2, -26.5), Vector3(0.9, 2.4, 10), "metal", true).hide()
	kit.box(Vector3(4.4, 1.2, -26.5), Vector3(0.9, 2.4, 10), "metal", true).hide()
	kit.table(Vector3(0, 0, -28.2), Vector2(2.0, 1.1))
	var terminal := kit.item("core_terminal", "Usar terminal do núcleo", Vector3(0, 1.4, -28.3), Vector3(0.7, 0.6, 0.5), "")
	Art.imported(terminal, "crt_monitor", Vector3(0, -0.32, 0), Vector3(0.62, 0.5, 0.48))
	kit.screen(terminal, Vector3(0, -0.02, 0.26), Vector2(0.42, 0.3), Color(0.08, 0.2, 0.3), 0)

func camera_mount(point: Vector3, target: Vector3) -> Node3D:
	var mount := Node3D.new()
	add_child(mount)
	mount.global_position = point
	mount.look_at(target, Vector3.UP)
	var lens := Marker3D.new()
	lens.name = "Lens"
	mount.add_child(lens)
	Art.external(mount, "security_camera_01", Vector3(0, -0.08, 0.22), Vector3(0.28, 0.24, 0.43))
	world.upper.mesh_layers(mount, 2)
	return mount

# ---------------------------------------------- sala filmada pela CAM-00
func build_simulation() -> void:
	var sim := Kit.new(world, root_sim, SIM)
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.78, 0.8, 0.78)
	white.roughness = 0.9
	world.materials.sim_white = white
	sim.floor_slab(-3, -3, 3, 3, "floor_concrete")
	sim.box(Vector3(0, 1.5, -3.1), Vector3(6.4, 3, 0.2), "sim_white")
	sim.box(Vector3(-3.1, 1.5, 0), Vector3(0.2, 3, 6.4), "sim_white")
	sim.box(Vector3(3.1, 1.5, 0), Vector3(0.2, 3, 6.4), "sim_white")
	sim.box(Vector3(0, 1.5, 3.1), Vector3(6.4, 3, 0.2), "sim_white")
	var chair := Art.external(root_sim, "SchoolChair_01", Vector3(-0.2, 0, -0.3), Vector3(0.65, 1.2, 0.65), PI * 0.8)
	chair.name = "CadeiraCAM00"
	sim_light = OmniLight3D.new()
	sim_light.position = Vector3(0, 2.7, 0)
	sim_light.light_color = Color(0.9, 0.92, 0.88)
	sim_light.light_energy = 0.9
	sim_light.omni_range = 6
	sim_light.shadow_enabled = true
	world.emergency_root.add_child(sim_light)
	sim_light.global_position = SIM + Vector3(0, 2.7, 0)
	Art.box(root_sim, Vector3(0, 2.95, 0), Vector3(0.6, 0.06, 0.25), Color(0.85, 0.85, 0.8))
	# Mesa no canto noroeste: longe da porta de saída e dentro do quadro da CAM-00.
	sim.table(Vector3(-2.2, 0, -2.2), Vector2(1.0, 0.8))
	Art.external(root_sim, "desk_lamp_arm_01", Vector3(-2.2, 1.08, -2.2), Vector3(0.4, 0.65, 0.35))
	sim_lamp = OmniLight3D.new()
	sim_lamp.light_color = Color(1, 0.8, 0.53)
	sim_lamp.light_energy = 0.7
	sim_lamp.omni_range = 2.4
	world.emergency_root.add_child(sim_lamp)
	sim_lamp.global_position = SIM + Vector3(-2.1, 1.65, -2.0)
	sim_lamp_glow = sim.screen(root_sim, Vector3(-2.1, 1.6, -1.95), Vector2(0.08, 0.08), Color(1, 0.85, 0.6), 0)
	# Uma porta fora do quadro: só o rangido aparece na transmissão.
	Art.box(root_sim, Vector3(2.98, 1.25, -1.6), Vector3(0.05, 2.5, 1.4), Color(0.25, 0.27, 0.24))
	sim_figure = world.humanoid(Color(0.08, 0.09, 0.09), root_sim)
	sim_figure.position = Vector3(-0.2, 0, -0.3)
	sim_figure.hide()
	sim.door("sim_exit", Vector3(-1.2, 0, 2.88), "saída", false)
	world.doors.sim_exit.rotation.y = PI
	mounts.append(camera_mount(CAM00[0], CAM00[1]))

# ------------------------------------- três salas de controle (transmissões)
func build_transmissions() -> void:
	for index in range(3):
		var data: Array = Data.ROOMS[index]
		var offset := Vector3((index - 1) * 14.0, 0, 0)
		var room := Node3D.new()
		room.name = "Transmissao%s" % ["A", "B", "C"][index]
		room.position = offset
		root_rooms.add_child(room)
		var room_kit := Kit.new(world, room, ROOMS + offset)
		room_kit.floor_slab(-2.5, -2.5, 2.5, 2.5, "floor_security")
		room_kit.box(Vector3(0, 1.5, -2.6), Vector3(5.4, 3, 0.2), "wall_green")
		room_kit.box(Vector3(-2.6, 1.5, 0), Vector3(0.2, 3, 5.4), "wall_green")
		room_kit.box(Vector3(0, 1.5, 2.6), Vector3(5.4, 3, 0.2), "wall_green")
		room_kit.box(Vector3(2.6, 1.5, 1.35), Vector3(0.2, 3, 2.7), "wall_green")
		room_kit.box(Vector3(2.6, 1.5, -2.3), Vector3(0.2, 3, 0.8), "wall_green")
		room_kit.box(Vector3(2.6, 2.75, -1.15), Vector3(0.2, 0.5, 1.5), "wall_green")
		# Folha clara contra o vão escuro: aberta ou fechada se lê na transmissão.
		var leaf := Art.box(room, Vector3(2.6, 1.25, -1.15), Vector3(0.12, 2.5, 1.45), Color(0.62, 0.56, 0.42))
		if data[2]:
			leaf.position = Vector3(3.3, 1.25, -1.85)
			leaf.rotation.y = PI / 2
		var beyond := Art.box(room, Vector3(3.5, 1.25, -1.15), Vector3(0.05, 2.5, 1.5), Color(0.02, 0.025, 0.03))
		beyond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(0, 2.6, 0)
		lamp.light_color = Color(0.82, 0.86, 0.8)
		lamp.light_energy = 0.8
		lamp.omni_range = 6
		world.emergency_root.add_child(lamp)
		lamp.global_position = ROOMS + offset + Vector3(0, 2.6, 0)
		var clock := preload("res://scripts/wall_clock.gd").new()
		clock.position = Vector3(-1.4, 2.2, -2.48)
		room.add_child(clock)
		clock.set_time(data[1])
		# Relógio digital grande: legível na transmissão de baixa resolução.
		var digits := Label3D.new()
		digits.text = data[1]
		digits.position = Vector3(0.4, 2.35, -2.48)
		digits.pixel_size = 0.006
		digits.font_size = 64
		digits.outline_size = 0
		digits.modulate = Color(0.95, 0.35, 0.25)
		room.add_child(digits)
		room_kit.table(Vector3(0.6, 0, -1.6), Vector2(1.6, 0.9))
		Art.imported(room, "crt_monitor", Vector3(0.6, 1.08, -1.6), Vector3(0.62, 0.5, 0.48))
		var tube := room_kit.screen(room, Vector3(0.6, 1.35, -1.35), Vector2(0.42, 0.3), Color(0.1, 0.5, 0.3) if data[3] else Color(0.01, 0.012, 0.012), 0)
		if not data[3]: tube.material_override.emission_enabled = false
		room_cameras.append([ROOMS + offset + Vector3(-2.1, 2.5, 2.1), ROOMS + offset + Vector3(0.8, 1.2, -1.2)])

# ---------------------------------------------- sala branca (Final C)
func build_white_room() -> void:
	var room := Kit.new(world, root_white, WHITE)
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.9, 0.9, 0.88)
	white.roughness = 0.95
	world.materials.final_white = white
	room.box(Vector3(0, -0.15, 0), Vector3(6, 0.3, 6), "final_white")
	room.box(Vector3(0, 3.2, 0), Vector3(6, 0.4, 6), "final_white")
	room.box(Vector3(-3.1, 1.5, 0), Vector3(0.2, 3, 6.4), "final_white")
	room.box(Vector3(3.1, 1.5, 0), Vector3(0.2, 3, 6.4), "final_white")
	room.box(Vector3(0, 1.5, 3.1), Vector3(6.4, 3, 0.2), "final_white")
	# Janela ao norte: o amanhecer, sem câmeras.
	room.box(Vector3(-2.15, 1.5, -3.1), Vector3(1.9, 3, 0.2), "final_white")
	room.box(Vector3(2.15, 1.5, -3.1), Vector3(1.9, 3, 0.2), "final_white")
	room.box(Vector3(0, 0.45, -3.1), Vector3(2.4, 0.9, 0.2), "final_white")
	room.box(Vector3(0, 2.6, -3.1), Vector3(2.4, 0.8, 0.2), "final_white")
	white_window = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2.4, 1.4)
	white_window.mesh = quad
	white_window.position = Vector3(0, 1.55, -3.4)
	var dawn := ShaderMaterial.new()
	dawn.shader = Shader.new()
	dawn.shader.code = "shader_type spatial; render_mode unshaded; void fragment(){ float h=UV.y; vec3 sky=mix(vec3(0.98,0.78,0.55),vec3(0.42,0.55,0.75),pow(1.0-h,0.0+1.6)); float sun=1.0-smoothstep(0.0,0.09,length((UV-vec2(0.62,0.78))*vec2(1.7,1.0))); ALBEDO=sky*(1.0-step(0.84,h)*0.55)+vec3(1.0,0.9,0.7)*sun; }"
	white_window.material_override = dawn
	root_white.add_child(white_window)
	for x in [-1.2, 1.2]: Art.box(root_white, Vector3(x, 1.55, -3.0), Vector3(0.06, 1.5, 0.12), Color(0.8, 0.8, 0.78))
	Art.box(root_white, Vector3(0, 0.88, -3.0), Vector3(2.5, 0.05, 0.25), Color(0.8, 0.8, 0.78))
	var sun := OmniLight3D.new()
	sun.position = Vector3(0, 1.8, -2.2)
	sun.light_color = Color(1.0, 0.82, 0.62)
	sun.light_energy = 1.2
	sun.omni_range = 7
	world.emergency_root.add_child(sun)
	sun.global_position = WHITE + Vector3(0, 1.8, -2.2)
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.9, 0.92, 0.95)
	fill.light_energy = 0.5
	fill.omni_range = 7
	world.emergency_root.add_child(fill)
	fill.global_position = WHITE + Vector3(0, 2.6, 1.0)
	Art.external(root_white, "SchoolChair_01", Vector3(0.9, 0, 0.6), Vector3(0.65, 1.2, 0.65), PI * 0.9)
	room.table(Vector3(-1.6, 0, 1.6), Vector2(1.4, 0.8))
	var computer := room.item("white_computer", "Usar computador", Vector3(-1.6, 1.35, 1.55), Vector3(0.62, 0.5, 0.48), "")
	Art.imported(computer, "crt_monitor", Vector3(0, -0.27, 0), Vector3(0.62, 0.5, 0.48), PI)
