extends Node3D

const Item = preload("res://scripts/interactable.gd")
const Door = preload("res://scripts/door.gd")
const Materials = preload("res://scripts/materials.gd")
const Art = preload("res://scripts/art.gd")
var game: Node
var objects: Dictionary = {}
var doors: Dictionary = {}
var corridor_lights: Array = []
var interior_lights: Array = []
var room_lights: Array = []
var lighting_fixtures: Array = []
var building_lights: Array = []
var powered_materials: Array = []

# Reator velho das lampadas do corredor: '-' apagado, '*' aceso. Gagueja em
# rajadas curtas e passa trechos longos no escuro.
const CORRIDOR_RHYTHM := "---*---*-*---**--*-*--------*----"
const RHYTHM_STEP := 0.12
# As salas seguem o mesmo compasso invertido, e nunca apagam de fato: a queda
# vai so ate metade da energia nominal, como uma reatancia oscilando.
const ROOM_DIP := 0.5

var corridor_powered := false
var interior_powered := true
var rhythm_time := 0.0
var ultima_batida := []
var chair: StaticBody3D
var figure: Node3D
var figure_volume: Node3D
var figure_mesh: Node3D
var double: Node3D
var clocks: Array = []
var floor_plans: Array = []
var materials: Dictionary = {}
var dressing: RefCounted
var phone_display: Label3D
var chair_marks: Node3D
var architecture: Node3D
var staircases: Node3D
var upper: Node3D
var fuse_visual: Node3D
var camera_mounts: Array = []
var drifting_fog: Node3D
var light_culling: Node
var baked_light: Node
var filters: Node
var ultra: Node
var object_quality: Node
# Mascara do jogador guardada enquanto o terminal cobre a tela. Sem isto o
# calculo abaixo partia da propria mascara ja zerada e nunca mais voltava: ao
# sair das cameras a tela ficava preta.
var saved_cull_mask := 0
var occluders := 0
# Caixas estruturais juntadas durante a construcao. Viram UM ArrayOccluder3D
# no fim do _ready (ver build_occluders).
var occluder_caixas: Array = []
# Setores sem registro (caps. 3–5) e luzes que não dependem da rede.
var emergency_root: Node3D
var emergency_lights: Array = []
var research: Node3D
var basement: Node3D

# Camada visual exclusiva do 2o andar. O andar sai do cull_mask da camera do
# jogador em vez de `visible = false`, porque o feed do CCTV compartilha o
# mesmo World3D (cull_mask 5) e precisa continuar enxergando a CAM-04.
const UPPER_LAYER := 8
# A camada do CCTV entra junto, e a camada 1 TEM de sair. Com `layers |= 8` a
# malha ficava em 1|8: a camera do jogador sempre carrega o bit 1, entao tirar
# o bit 8 nao escondia nada e o culling de andar era decorativo.
const CCTV_LAYER := 4
# Camada da geometria de fora. O poste da rua so ilumina quem esta nela, senao
# a luz dele entra no predio inteiro — parede nao barra luz quando a sombra do
# cenario esta desligada, e mesmo com ela o alcance atravessava o vao.
const EXTERIOR_LAYER := 32
# A cenografia autorada entra no segundo andar depois do _ready, entao uma
# etiquetagem so nao alcanca tudo: as malhas de cenario_editavel.tscn ficavam
# de fora e o culling de andar nao escondia nada.
const RETAG_AT := [30, 120, 300, 600]
# Porta, placa, luminaria e objeto interativo do segundo andar sao criados pelo
# mundo, nao dentro do no `upper`: so pelo pai, 95 portas e 70 objetos ficavam
# de fora do culling. Acima da laje (o terreo termina em 4,20) e segundo andar.
const UPPER_SLAB := 4.35
# Daqui para cima é o 3º andar sem registro, com visibilidade própria.
const THIRD_FLOOR := 8.0
# Oclusao por occluder: DESLIGADA por padrao ate ser medida de novo.
# A versao antiga criava uma caixa por parede, cobrindo o vao da porta e da
# janela junto — era isso que fazia o movel da sala sumir visto do vao aberto.
# Agora e uma malha so, com os buracos (ver build_occluders).
# So peca estrutural, e so se as duas maiores medidas passarem do minimo: um
# occluder pequeno custa CPU e nao esconde nada.
# O fechamento das salas internas continua dinamico, pelas proprias portas
# (leaf_occluder em door.gd), que ocluem apenas quando fechadas.
# So a fachada. Ja foi tentado duas vezes incluir parede interna, teto e laje:
# com uma caixa por peca (ate 2026-11-10) e com a malha real num
# ArrayOccluder3D (2026-11-19). As duas sumiram com parede vista de dentro.
# A malha tem os vaos certos — o problema e a regra do motor: a AABB do objeto
# tem que caber inteira dentro do occluder, e juntar o predio todo numa malha
# so faz paredes vizinhas somarem e engolirem o que esta a vista.
# O fechamento das salas continua dinamico, pelas portas (leaf_occluder em
# door.gd), que ocluem apenas quando fechadas.
const OCCLUDER_KINDS := ["facade"]
const OCCLUDER_MIN := 1.6
# Encolhe a caixa: um occluder maior que a parede esconde o que aparece na
# quina dela.
const OCCLUDER_FOLGA := 0.4
var tag_ticks := 0
# Acima disto o jogador esta no 2o andar. Escadas contam como comodo proprio:
# de dentro do vao os dois niveis aparecem juntos.
const UPPER_FLOOR_Y := 2.0

func _ready() -> void:
	dressing = preload("res://scripts/set_dressing.gd").new()
	for kind in ["tile", "wall", "metal", "wood", "ceiling"]:
		materials[kind] = Materials.surface(kind)
	for kind in ["floor_reception", "floor_security", "floor_archive", "floor_concrete", "upper_floor", "wall_cream", "wall_green", "wall_concrete", "facade", "asphalt", "pavers", "ceiling"]:
		materials[kind] = Materials.architectural(kind)
	materials.service_wall = Materials.photographic("concrete_floor_worn_001",2.4)
	materials.service_wall.albedo_color = Color(0.68,0.7,0.65)
	materials.service_wall.normal_scale = 0.55
	materials.service_floor = Materials.photographic("concrete_floor_worn_001",1.3)
	materials.service_floor.albedo_color = Color(0.49,0.51,0.47)
	materials.service_floor.normal_scale = 0.8
	materials.wall = materials.wall_cream
	architecture = preload("res://scripts/building_exterior.gd").new()
	architecture.world = self
	add_child(architecture)
	room("Recepção", Vector3(0, 0, 8), Vector2(16, 8))
	room("Corredor", Vector3(0, 0, -6), Vector2(4, 20))
	room("Segurança", Vector3(-5, 0, 1), Vector2(6, 6))
	room("Arquivo", Vector3(5, 0, -6), Vector2(6, 8))
	room("Sala técnica", Vector3(-5, 0, -10), Vector2(6, 8))
	# Outer walls and partitions. Each opening is 1.5 m wide and has a door.
	for x in [-8, 8]: architecture.window_wall(self, Vector3(x, 1.5, 8), Vector3(0.2, 3, 8), [-1.8, 1.8], 2.1)
	for x in [-4.375, 4.375]: architecture.window_wall(self, Vector3(x, 1.5, 12), Vector3(7.25, 3, 0.2), [0.0], 4.6)
	wall(Vector3(0, 2.75, 12), Vector3(1.5, 0.5, 0.2))
	room("Marquise", Vector3(0, 0, 14), Vector2(6, 4))

	make_door("entrance", Vector3(0, 0, 12), "entrada do Vesper")
	doors.entrance.rotation.y = 0
	add_sign("EDIFÍCIO VESPER · 1968\nPORTARIA / ACESSO DE FUNCIONÁRIOS", Vector3(0, 2.8, 12.15)).pixel_size = 0.0011
	wall(Vector3(-4, 1.5, 4), Vector3(4, 3, 0.2))
	# Security extends two metres beyond reception: seal its exposed rear edge.
	wall(Vector3(-7, 1.5, 4), Vector3(2, 3, 0.2))
	wall(Vector3(5, 1.5, 4), Vector3(6, 3, 0.2))
	partition(-8, -2, 4, 1)
	wall(Vector3(-5, 1.5, -2), Vector3(6, 3, 0.2))
	wall(Vector3(-8, 1.5, -10), Vector3(0.2, 3, 8))
	wall(Vector3(-5, 1.5, -6), Vector3(6, 3, 0.2))
	wall(Vector3(-5, 1.5, -14), Vector3(6, 3, 0.2))
	architecture.window_wall(self, Vector3(8, 1.5, -6), Vector3(0.2, 3, 8), [-1.8, 1.0], 0.9)
	architecture.window_wall(self, Vector3(8, 1.5, 1), Vector3(0.2, 3, 6), [0.0], 1.8)
	wall(Vector3(5, 1.5, -2), Vector3(6, 3, 0.2))
	wall(Vector3(5, 1.5, -10), Vector3(6, 3, 0.2))
	wall(Vector3(2, 1.5, 1), Vector3(0.2, 3, 6))
	partition(2, -15.86, -10, -11.1)
	wall(Vector3(-2, 1.5, -4), Vector3(0.2, 3, 4))
	wall(Vector3(-2, 1.5, -15), Vector3(0.2, 3, 2))
	make_door("stairs", Vector3(0, 0, -15.8), "acesso ao segundo andar")
	doors.stairs.rotation.y = 0
	make_door("service_exit", Vector3(-8, 0, 1), "saída de serviço")
	partition(-2, -2, 4, 1)
	partition(2, -10, -2, -5)
	partition(-2, -14, -6, -10)
	make_door("security", Vector3(-2, 0, 1), "segurança")
	doors.security.rotation.y = -PI / 2
	make_door("archive", Vector3(2, 0, -5), "arquivo")
	make_door("technical", Vector3(-2, 0, -10), "sala técnica")
	doors.technical.rotation.y = -PI / 2
	make_door("restrooms", Vector3(2, 0, -11.1), "sanitários")
	# Furniture and interactable evidence.
	table(Vector3(-3.3, 0, 7.5), Vector2(3, 1.1))
	table(Vector3(-6.5, 0, -1.2), Vector2(2.2, 1.3))
	table(Vector3(-4.4, 0, -1.35), Vector2(1, 1))
	Art.imported(self,"office_printer",Vector3(-4.4,1.08,-1.4),Vector3(0.72,0.36,0.55))
	table(Vector3(5.5, 0, -7.8), Vector2(2.4, 1.2))
	item("envelope", "Ler envelope e recolher crachá/chave", Vector3(-3.2, 1.086, 7.5), Vector3(0.6, 0.08, 0.4), Color(0.8, 0.72, 0.48))
	item("flashlight", "Pegar lanterna", Vector3(-5.75, 1.11, -1.1), Vector3(0.07, 0.06, 0.25), Color(0.55, 0.58, 0.3))
	item("recorder", "Ouvir gravação 001", Vector3(-7.25, 1.17, -0.85), Vector3(0.32, 0.18, 0.3), Color(0.3, 0.4, 0.42))
	item("logbook", "Ler livro de registros", Vector3(5.8, 1.125, -7.7), Vector3(0.5, 0.09, 0.4), Color(0.38, 0.17, 0.12))
	item("maintenance", "Ler registro de manutenção", Vector3(4.9, 1.105, -7.7), Vector3(0.35, 0.05, 0.4), Color(0.72, 0.75, 0.62))
	item("emergency", "Inspecionar saída de emergência", Vector3(1.84, 1.1, -13.4), Vector3(0.12, 2.2, 1.3), Color(0.17, 0.36, 0.25))
	item("breakers", "Abrir quadro elétrico", Vector3(-7.72, 1.5, -11), Vector3(0.3, 1, 1.1), Color(0.45, 0.45, 0.3))
	item("diagram", "Ler aviso de manutenção", Vector3(-7.75, 1.6, -9.6), Vector3(0.15, 0.6, 0.4), Color(0.8, 0.8, 0.65))
	var fuse := item("fuse_slot", "Examinar cartucho F1 / substituir fusível", Vector3(-7.48, 1.25, -10.65), Vector3(0.15, 0.2, 0.28), Color(0.08, 0.07, 0.05), false)
	Art.rounded_box(fuse, Vector3.ZERO, Vector3(0.15, 0.2, 0.28), Color(0.08, 0.07, 0.05))
	item("phone", "Examinar telefone", Vector3(-2.4, 1.18, 7.5), Vector3(0.34, 0.2, 0.3), Color(0.15, 0.16, 0.15))
	phone_display = add_sign("SEM LINHA", Vector3(-2.4, 1.31, 7.55))
	phone_display.pixel_size = 0.0008
	phone_display.font_size = 24
	item("report", "Ler relatório impresso", Vector3(-4.4, 1.086, -0.93), Vector3(0.36, 0.06, 0.28), Color(0.85, 0.86, 0.75))
	objects.report.hide()
	objects.report.collision_layer = 0
	chair = item("chair", "Examinar cadeira e marcas no piso", Vector3(5.5, 0, -6.5), Vector3(0.7, 0.55, 0.7), Color(0.26, 0.16, 0.1), false)
	Art.external(chair, "SchoolChair_01", Vector3.ZERO, Vector3(0.65, 1.2, 0.65), PI)
	chair_marks = Node3D.new()
	add_child(chair_marks)
	for x in [3.05, 3.45]:
		Art.box(chair_marks, Vector3(x, 0.008, -5.6), Vector3(0.025, 0.008, 1.45), Color(0.045, 0.035, 0.025))
	chair_marks.hide()
	for z in [-3.5, -6.5, -9.0]:
		box(self, Vector3(7.4, 1, z), Vector3(0.9, 2, 1.1), "metal").hide()
		dressing.shelf(self, Vector3(7.4, 0, z), -PI / 2, int(abs(z) * 10))
	# Rolled back from the console so a standing operator has a clear view.
	Art.model(self, "chairDesk", Vector3(-6.1, 0, 1.5), Vector3(0.6, 1.1, 0.6), PI)
	box(self, Vector3(-6.1, 0.35, 1.5), Vector3(0.55, 0.7, 0.55), "metal").hide()
	Art.external(self, "drawer_cabinet", Vector3(-4.1, 0, 3.55), Vector3(1.2, 1.25, 0.65), PI)
	box(self, Vector3(-4.1, 0.625, 3.55), Vector3(1.2, 1.25, 0.65), "metal").hide()
	Art.external(self, "desk_lamp_arm_01", Vector3(-7.25, 1.08, -1.35), Vector3(0.4, 0.65, 0.35))
	# Luminaria de mesa nao e lampada: so o ponto aceso, para o bloom pegar.
	# Borda da frente do capuz, medida na caixa do modelo: x -7,45..-7,05,
	# y 1,08..1,73, z -1,53..-1,17. Fora dela o ponto flutuava solto no ar.
	desk_glow(Vector3(-7.25, 1.58, -1.21), Color(1, 0.8, 0.53))
	dressing.plant(self, Vector3(4.8, 0, 10.8), 1.0, 12)
	box(self, Vector3(4.8, 0.3, 10.8), Vector3(0.5, 0.6, 0.5), "metal").hide()
	# Lixeira e caixas Kenney da segurança e da técnica foram substituídas pelas
	# versões fotográficas de ambientacao.tscn, no mesmo lugar: as duas juntas
	# ficavam uma dentro da outra.
	Art.model(self, "coatRackStanding", Vector3(4.8, 0, 5), Vector3(0.6, 1.8, 0.6))
	box(self, Vector3(4.8, 0.8, 5), Vector3(0.35, 1.6, 0.35), "metal").hide()
	# Imported dressing stays against walls and outside the walking routes.
	Art.external(self,"korean_fire_extinguisher_01",Vector3(1.65,0.15,5.0),Vector3(0.25,0.65,0.24))
	Art.external(self,"plastic_broom",Vector3(-7.55,0,-12.6),Vector3(0.35,1.4,0.18))
	Art.external(self,"cardboard_box_01",Vector3(6.6,0,-9.4),Vector3(0.6,0.5,0.45))
	# O lugar certo está gravado em cenario_editavel.tscn.
	var papelaria := Art.external(self,"stationery_supplies",Vector3(-3.9,1.08,7.5),Vector3(0.3,0.16,0.22))
	preload("res://scripts/papelaria.gd").arrumar(papelaria.get_child(0))
	Art.external(self,"office_notepads",Vector3(6.1,1.08,-7.9),Vector3(0.3,0.06,0.25))
	Art.external(self,"clipboard",Vector3(-3.95,1.08,-1.3),Vector3(0.2,0.035,0.29))
	add_floor_plan(Vector3(-4.8, 1.55, 4.14), 0, "reception")
	add_floor_plan(Vector3(-4.4, 1.55, -1.86), 0, "security")
	add_clock(Vector3(-2.9, 2.28, 4.14))
	add_clock(Vector3(-3.2, 2.28, -1.86))
	add_clock(Vector3(1.86, 2.28, -1), -PI / 2)
	Art.box(self, Vector3(-4.8, 2.6, 4.14), Vector3(1.5, 0.25, 0.05), Color(0.06, 0.1, 0.085))
	var reception_sign := add_sign("PORTARIA · TÉRREO\nIDENTIFICAÇÃO E ENTREGA DE CHAVES", Vector3(-4.8, 2.6, 4.18))
	reception_sign.pixel_size = 0.0013
	var direction_plaque := Art.box(self, Vector3(3.5,2.25,4.14),Vector3(2.2,0.35,0.05),Color(0.06,0.1,0.085))
	direction_plaque.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var direction_sign := add_sign("← VIGILÂNCIA / RAMAL 000   ·   ARQUIVO MORTO →\nMANUTENÇÃO ELÉTRICA: FUNDO DO CORREDOR ←", Vector3(3.5,2.25,4.18))
	direction_sign.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	direction_sign.pixel_size = 0.0013
	add_sign("ARQUIVO MORTO\nREGISTROS · 1968–2008", Vector3(5, 2.6, -9.8))
	add_sign("POSTO DE VIGILÂNCIA\nACESSO RESERVADO AO PLANTONISTA", Vector3(-5, 2.6, -1.8))
	add_sign("MANUTENÇÃO ELÉTRICA\nQUADRO F1 · SOMENTE AUTORIZADOS", Vector3(-5, 2.6, -13.8))
	figure = preload("res://scripts/memesis.gd").new()
	add_child(figure)
	figure.position = Vector3(0, 0, -13)
	figure.hide()
	# Segundo vulto, so para comparacao: a foto refeita em nevoa volumetrica.
	# O F5 o traz; o capitulo nao sabe que ele existe.
	figure_volume = preload("res://scripts/memesis_corpo.gd").new()
	add_child(figure_volume)
	figure_volume.position = Vector3(0, 0, -13)
	figure_volume.hide()
	# Terceiro vulto: malha de verdade. Os de nevoa nao tem corpo e de perto
	# leem como ausencia; este sustenta a silhueta de qualquer angulo.
	figure_mesh = preload("res://scripts/memesis_malha.gd").new()
	add_child(figure_mesh)
	figure_mesh.position = Vector3(0, 0, -13)
	figure_mesh.hide()
	double = humanoid(Color(0.19, 0.28, 0.24))
	double.position = Vector3(0, 0, 8)
	var badge := Art.box(double, Vector3(-0.13, 1.3, 0.14), Vector3(0.09, 0.12, 0.012), Color(0.75, 0.72, 0.6))
	badge.layers = 4
	var duplicate_envelope := Node3D.new()
	double.add_child(duplicate_envelope)
	duplicate_envelope.position = Vector3(0.4, 0.95, 0.1)
	Art.paper(duplicate_envelope, Vector3(0.28, 0.02, 0.18), true)
	for mesh in duplicate_envelope.find_children("*", "MeshInstance3D", true, false): mesh.layers = 4
	duplicate_envelope.hide()
	double.set_meta("envelope", duplicate_envelope)
	double.hide()
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color(0.006, 0.008, 0.011)
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	# ponytail: SSAO nao existe no renderizador Compatibility (4.0); o escuro vem
	# do ambiente fraco e frio, que afunda quinas e vaos sem luz direta
	environment.environment.ambient_light_color = Color(0.18, 0.26, 0.30)
	environment.environment.ambient_light_energy = 0.04
	# Sem isto nenhum FogVolume desenha, nem no Forward+: o Mêmesis (memesis.gd)
	# e um corpo de nevoa, e e esta chave que liga o sistema que o renderiza.
	# Em gl_compatibility a propriedade existe mas nao faz nada.
	environment.environment.volumetric_fog_enabled = true
	# Um fio de nevoa no ar inteiro: sem meio para espalhar, o cone do poste nao
	# existe e so se ve o circulo no chao — que no asfalto gasto some. Com isto
	# a luz vira volume. Knob de calibragem: acima de ~0.03 a cena embaca.
	environment.environment.volumetric_fog_density = 0.012
	# A nevoa e calculada numa grade grossa esticada ate 64 m: cones largos
	# chegavam nela em degraus retangulares, que e o recorte visto no chao.
	# Encurtar a grade concentra a mesma resolucao no que esta perto.
	environment.environment.volumetric_fog_length = 32.0
	environment.environment.volumetric_fog_detail_spread = 1.0
	# Glow so para a franja do Memesis sangrar um pouco no ar. O limiar alto e
	# o que segura o resto da cena de fora: as lampadas do predio ficam abaixo
	# dele, e so a franja, empurrada acima de 1.0 pelo shader, acende o bloom.
	environment.environment.glow_enabled = true
	environment.environment.glow_hdr_threshold = 1.1
	environment.environment.glow_intensity = 0.55
	environment.environment.glow_bloom = 0.05
	add_child(environment)
	# Filtros de imagem escolhidos em Configuracoes > Video > Avancado.
	filters = preload("res://scripts/screen_filters.gd").new()
	filters.game = game
	filters.environment = environment.environment
	add_child(filters)
	ultra = preload("res://scripts/ultra_graphics.gd").new()
	ultra.game = game
	add_child(ultra)
	# Bolhas de nevoa vagando num raio de 10 m do jogador: clima sem custo de
	# geometria. Depende do volumetric_fog_enabled ligado acima.
	drifting_fog = preload("res://scripts/drifting_fog.gd").new()
	drifting_fog.game = game
	add_child(drifting_fog)
	staircases = preload("res://scripts/folded_stairs.gd").new()
	staircases.world = self
	add_child(staircases)
	upper = preload("res://scripts/second_floor.gd").new()
	upper.game = game
	upper.world = self
	add_child(upper)
	fuse_visual = Node3D.new()
	objects.fuse_slot.add_child(fuse_visual)
	fuse_visual.position.x = 0.09
	fuse_visual.rotation.y = PI / 2
	upper.fuse_model(fuse_visual, Color(0.13, 0.09, 0.065))
	preload("res://scripts/security_camera_layout.gd").install(self)
	emergency_root = Node3D.new()
	emergency_root.name = "LuzesIndependentes"
	add_child(emergency_root)
	research = preload("res://scripts/research_floor.gd").new()
	research.world = self
	add_child(research)
	basement = preload("res://scripts/basement.gd").new()
	basement.world = self
	add_child(basement)
	architecture.build()
	build_occluders()
	capture_building_power()
	tag_upper_layer(self)
	light_culling = preload("res://scripts/light_culling.gd").new()
	light_culling.game = game
	add_child(light_culling)
	light_culling.build()
	baked_light = preload("res://scripts/baked_light.gd").new()
	baked_light.game = game
	add_child(baked_light)
	object_quality = preload("res://scripts/object_quality.gd").new()
	object_quality.game = game
	add_child(object_quality)

func box(parent: Node3D, location: Vector3, size: Vector3, kind: String = "wall", collision: bool = true, color: Color = Color.WHITE) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var malhas := Art.cache("world_box_mesh")
	if not malhas.has(size):
		var geometry := BoxMesh.new()
		geometry.size = size
		# UV2 de fabrica: sem ela o lightmap assado nao tem onde pousar. Em malha
		# parametrica isto e so uma flag, nao custa memoria de vertice.
		geometry.add_uv2 = true
		malhas[size] = geometry
	mesh.mesh = malhas[size]
	mesh.position = location
	if materials.has(kind):
		mesh.material_override = materials[kind]
	else:
		# Mesma cor, mesmo material: ver Art.cache.
		var cores := Art.cache("world_box_cor")
		if not cores.has(color):
			var material := StandardMaterial3D.new()
			material.albedo_color = color
			cores[color] = material
		mesh.material_override = cores[color]
	parent.add_child(mesh)
	if collision:
		var body := StaticBody3D.new()
		var collider := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collider.shape = shape
		body.position = location
		body.add_child(collider)
		# O vidro barra o jogador mas nao a vista: a oclusao de luz precisa
		# enxergar atraves dele, senao a rua apaga quando olhada da recepcao.
		if kind == "glass": body.set_meta("transparente", true)
		parent.add_child(body)
	if OCCLUDER_KINDS.has(kind): add_occluder(parent, location, size)
	return mesh

# Abajur de mesa: um ponto emissivo acima do limiar do glow (1.1 no ambiente)
# acende o bloom e nada mais. Nao ilumina o comodo e nao projeta sombra — uma
# luz real aqui custava uma passada inteira sobre o predio por um abajur. O
# material entra no registro de energia junto com as outras superficies
# emissivas, entao apaga no blecaute como o resto.
func desk_glow(point: Vector3, color: Color) -> MeshInstance3D:
	var bulb := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.04
	sphere.height = 0.08
	sphere.radial_segments = 8
	sphere.rings = 4
	bulb.mesh = sphere
	bulb.position = point
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 1.8
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bulb.material_override = material
	add_child(bulb)
	return bulb

func add_occluder(_parent: Node3D, location: Vector3, size: Vector3) -> void:
	var medidas := [size.x, size.y, size.z]
	medidas.sort()
	# medidas[1] e medidas[2] sao as duas maiores: e a area que tapa a vista.
	if medidas[1] < OCCLUDER_MIN: return
	occluder_caixas.append([location, size])

# Um unico OccluderInstance3D com a malha real das paredes. A doc do Godot
# chama isto de equivalente ao bake do editor para cenario feito por script
# (ArrayOccluder3D, "useful for procedural generation from a script") — o bake
# nao existe aqui porque o predio nasce em tempo de execucao.
func build_occluders() -> void:
	if occluder_caixas.is_empty(): return
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	# Ordem dos 8 cantos: bit 0 = x, bit 1 = y, bit 2 = z.
	const FACES := [
		[0, 2, 3, 1], [4, 5, 7, 6],  # -z, +z
		[0, 1, 5, 4], [2, 6, 7, 3],  # -y, +y
		[0, 4, 6, 2], [1, 3, 7, 5],  # -x, +x
	]
	for caixa in occluder_caixas:
		var centro: Vector3 = caixa[0]
		var tamanho: Vector3 = caixa[1]
		# Encolhe: um occluder do tamanho exato da parede esconde o que
		# aparece raspando a quina dela.
		var meio := Vector3(
			maxf(tamanho.x - OCCLUDER_FOLGA, 0.02),
			maxf(tamanho.y - OCCLUDER_FOLGA, 0.02),
			maxf(tamanho.z - OCCLUDER_FOLGA, 0.02)) * 0.5
		var base := vertices.size()
		for canto in range(8):
			vertices.append(centro + Vector3(
				meio.x if canto & 1 else -meio.x,
				meio.y if canto & 2 else -meio.y,
				meio.z if canto & 4 else -meio.z))
		for face in FACES:
			# Duas faces por lado, uma em cada sentido: o rasterizador nao
			# promete descartar costas, e uma parede vista do lado errado que
			# nao oclui seria pior do que o custo destes triangulos.
			for tri in [[0, 1, 2], [0, 2, 3], [0, 2, 1], [0, 3, 2]]:
				for k in tri:
					indices.append(base + int(face[k]))
	var shape := ArrayOccluder3D.new()
	shape.set_arrays(vertices, indices)
	var instance := OccluderInstance3D.new()
	instance.occluder = shape
	add_child(instance)
	occluders = occluder_caixas.size()

func wall(location: Vector3, size: Vector3) -> void:
	var kind := "wall_cream" if location.z > 4 else ("wall_concrete" if location.x < -2 and location.z < -6 else "wall_green")
	box(self, location, size, kind)
	if size.y > 2.9:
		var lower := Vector3(size.x + 0.012, 1.05, size.z + 0.012)
		var panel := Materials.architectural("wall_green")
		panel.set_shader_parameter("tint", Color(0.3, 0.4, 0.35))
		# Lambri, rodape e friso sao parede: o alcance de objetos nao os corta.
		Art.box(self, Vector3(location.x, 0.525, location.z), lower, Color.WHITE, panel).set_meta("estrutura", true)
		Art.box(self, Vector3(location.x, 0.08, location.z), Vector3(size.x + 0.035, 0.16, size.z + 0.035), Color(0.065, 0.085, 0.075)).set_meta("estrutura", true)
		Art.box(self, Vector3(location.x, 1.07, location.z), Vector3(size.x + 0.025, 0.055, size.z + 0.025), Color(0.09, 0.13, 0.12)).set_meta("estrutura", true)

func partition(x: float, start: float, end: float, opening: float) -> void:
	wall(Vector3(x, 1.5, (start + opening - 0.75) / 2), Vector3(0.2, 3, opening - 0.75 - start))
	wall(Vector3(x, 1.5, (end + opening + 0.75) / 2), Vector3(0.2, 3, end - opening - 0.75))
	wall(Vector3(x, 2.75, opening), Vector3(0.2, 0.5, 1.5))

func room(label: String, center: Vector3, size: Vector2) -> void:
	var floor_kind := {"Recepção": "floor_reception", "Segurança": "floor_security", "Arquivo": "floor_archive", "Sala técnica": "floor_concrete", "Marquise": "floor_concrete", "Corredor": "floor_reception"}
	box(self, center + Vector3(0, -0.15, 0), Vector3(size.x, 0.3, size.y), floor_kind[label])
	box(self, center + Vector3(0, 3.1, 0), Vector3(size.x, 0.2, size.y), "ceiling")
	var light := OmniLight3D.new()
	light.position = center + Vector3(0, 2.6, 0)
	light.light_color = Color(0.66, 0.79, 0.72) if label == "Segurança" else Color(0.92, 0.79, 0.6)
	light.light_energy = 0.85
	light.omni_range = 5.6
	light.shadow_enabled = true
	light.shadow_bias = 0.04
	add_child(light)
	interior_lights.append(light)
	if label != "Corredor":
		pulse_light(light)
	if label == "Corredor":
		light.light_color = Color(0.46, 0.64, 0.66)
		light.light_energy = 0.3
		light.omni_range = 4.2
		corridor_lights.append(light)
		for z in [1.0, -12.0]:
			var extra := light.duplicate() as OmniLight3D
			extra.position.z = z
			add_child(extra)
			interior_lights.append(extra)
			corridor_lights.append(extra)
	install_fixture(self,center+Vector3(0,2.72,0),light)

## O mesmo reator gagueja no predio inteiro: ter andar e escada no registro e o
## que faz a variacao existir fora do terreo.
func pulse_light(light: Light3D) -> void:
	room_lights.append({"light": light, "energy": light.light_energy})

func make_door(id: String, location: Vector3, label: String) -> void:
	var door := Door.new()
	door.position = location
	door.rotation.y = PI / 2
	door.display_name = label
	door.glazed = id == "entrance"
	door.access = func(): return game.chapter.can_open(id)
	add_child(door)
	doors[id] = door
	door.operated.connect(func(opened: bool):
		if game.sound != null:
			game.sound.play("door_open" if opened else "door_close", door.global_position + Vector3.UP, -18))

# As gavetas (lado de quem senta) ficam em +z; `angle` vira a mesa.
func table(location: Vector3, size: Vector2, angle: float = 0.0) -> void:
	box(self, location + Vector3(0, 1, 0), Vector3(size.x, 0.16, size.y), "wood").hide()
	for x in [-size.x * 0.4, size.x * 0.4]:
		box(self, location + Vector3(x, 0.46, 0), Vector3(0.12, 0.92, size.y * 0.8), "metal").hide()
	Art.external(self, "metal_office_desk", location, Vector3(size.x, 1.08, size.y), angle)

func item(id: String, prompt: String, location: Vector3, size: Vector3, color: Color, visible_box: bool = true) -> StaticBody3D:
	var body := Item.new()
	body.name = id
	body.prompt = prompt
	body.action = func(): game.chapter.interact(id)
	body.position = location
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	if id == "chair":
		collider.position.y = 0.55
	body.add_child(collider)
	add_child(body)
	if visible_box:
		match id:
			"logbook", "maintenance": Art.external(body, "binder_notebook", Vector3(0, -size.y * 0.5, 0), size)
			"envelope", "report": Art.paper(body, size, id == "envelope")
			"diagram": Art.wall_diagram(body, size)
			"recorder": Art.external(body, "vintage_radio_transceiver", Vector3(0, -size.y * 0.5, 0), size)
			"flashlight": Art.flashlight(body, Vector3(0, -size.y * 0.5, 0), 0.24)
			"phone":
				Art.rounded_box(body, Vector3.ZERO, size, color, 0.045)
				decorate_item(body, id, size)
			_:
				box(body, Vector3.ZERO, size, "plain", false, color)
				decorate_item(body, id, size)
	objects[id] = body
	return body

func decorate_item(body: Node3D, id: String, size: Vector3) -> void:
	if id == "phone":
		for child in body.get_children():
			if child is MeshInstance3D: child.hide()
		Art.imported(body,"office_phone",Vector3(0,-size.y/2,0),Vector3(0.35,0.2,0.3))
	elif id == "breakers":
		for child in body.get_children():
			if child is MeshInstance3D: child.hide()
		Art.external(body,"power_box_01",Vector3(0,-size.y/2,0),Vector3(0.9,1.0,0.24),PI/2)
		for index in range(4):
			Art.box(body, Vector3(size.x * 0.51, -0.3 + index * 0.2, 0), Vector3(0.04, 0.12, 0.24), Color(0.06, 0.08, 0.075))
			Art.box(body, Vector3(size.x * 0.6, -0.3 + index * 0.2, 0), Vector3(0.06, 0.05, 0.08), Color(0.56, 0.24, 0.12))
	elif id == "emergency" or id == "stairs":
		var inset := size * 0.85
		Art.box(body, Vector3.ZERO, inset, Color(0.12, 0.2, 0.17))
		var bar := Vector3(0.05, 0.06, 0.9) if id == "emergency" else Vector3(1.15, 0.06, 0.05)
		var position := Vector3(-0.1, 0, 0) if id == "emergency" else Vector3(0, 0, 0.1)
		Art.box(body, position, bar, Color(0.42, 0.43, 0.35))

# Segunda linha na própria folha da porta (o nome e o aviso de tecla não mudam).
func door_subtitle(id: String, text: String) -> void:
	for label in doors[id].find_children("*", "Label3D", true, false): label.text += "\n" + text

func add_sign(text: String, location: Vector3, angle: float = 0) -> Label3D:
	var label := Label3D.new()
	label.set_script(preload("res://scripts/aged_sign.gd"))
	label.text = text
	label.position = location
	label.rotation.y = angle
	label.shaded = true
	label.font_size = 48
	label.pixel_size = 0.003
	label.outline_size = 0
	label.modulate = Color(0.64, 0.9, 0.75)
	add_child(label)
	return label

func humanoid(color: Color, parent: Node3D = null) -> Node3D:
	var root := Node3D.new()
	if parent == null: parent = self
	parent.add_child(root)
	for data in [[Vector3(0, 1.15, 0), Vector3(0.48, 0.65, 0.25)], [Vector3(-0.15, 0.42, 0), Vector3(0.18, 0.85, 0.2)], [Vector3(0.15, 0.42, 0), Vector3(0.18, 0.85, 0.2)], [Vector3(-0.33, 1.05, 0), Vector3(0.16, 0.7, 0.2)], [Vector3(0.33, 1.05, 0), Vector3(0.16, 0.7, 0.2)]]:
		var mesh := MeshInstance3D.new()
		var capsule := CapsuleMesh.new()
		capsule.radius = 0.5
		capsule.height = 2
		capsule.radial_segments = 24
		mesh.mesh = capsule
		mesh.position = data[0]
		mesh.scale = Vector3(data[1].x, data[1].y / 2.0, data[1].z)
		var surface := StandardMaterial3D.new()
		surface.albedo_color = color
		mesh.material_override = surface
		root.add_child(mesh)
		mesh.layers = 4
	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.17
	sphere.height = 0.36
	head.mesh = sphere
	head.position.y = 1.7
	head.layers = 4
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	head.material_override = material
	root.add_child(head)
	return root

func set_corridor_power(powered: bool) -> void:
	corridor_powered = powered
	if not powered:
		for light in corridor_lights: light.visible = false

func set_interior_power(powered: bool) -> void:
	interior_powered = powered
	for entry in building_lights: entry.light.visible = powered and entry.enabled
	for entry in powered_materials: entry.material.emission_enabled = powered
	if game.computer != null and game.computer.monitor_glow != null:
		game.computer.monitor_glow.visible = powered and game.computer.monitor_power

# Muitos caminhos criam StandardMaterial3D proprio por peca (fachada, cano,
# figura, placa); os caches de Art.box nao alcancam todos. Aqui, uma vez por
# etiquetagem, material liso IDENTICO em todas as propriedades passa a ser um
# so — o Forward+ entao instancia as pecas iguais num draw call.
# Fica de fora o que muda em jogo: emissivo (blecaute liga e desliga) e o
# fusivel (second_floor.gd troca a cor dele). Material novo com essa regra
# precisa entrar nesta lista, senao muda junto com os iguais.
func fundir_materiais() -> void:
	var vistos := {}
	var trocas := trocas_de_folhagem()
	for mesh in find_children("*", "MeshInstance3D", true, false):
		if trocas.has(mesh.mesh): mesh.mesh = trocas[mesh.mesh]
		var material = mesh.material_override
		if not material is StandardMaterial3D or material.emission_enabled: continue
		if fuse_visual != null and fuse_visual.is_ancestor_of(mesh): continue
		var partes := []
		for propriedade in material.get_property_list():
			if propriedade.usage & PROPERTY_USAGE_STORAGE: partes.append(material.get(propriedade.name))
		var chave := str(partes)
		if vistos.has(chave): mesh.material_override = vistos[chave]
		else: vistos[chave] = material
		caixa_unitaria(mesh)

# Folhagem pesada -> versao leve gerada por tools/folhagem_leve.gd. A troca e
# pela MALHA, nao pelo nome do no: o cenario editavel instancia o gltf direto,
# sem passar por Art.external. A copia que preserve_pbr fez (material
# convertido) ganha a versao leve com o mesmo material dela.
const FOLHAGEM_LEVE := {
	"res://assets/models/polyhaven/shrub_01/shrub_01_1k.gltf": "res://assets/models/polyhaven/shrub_01/shrub_01_leve.res",
}

func trocas_de_folhagem() -> Dictionary:
	var trocas := Art.cache("folhagem")
	var fontes := Art.cache("folhagem_fonte")
	for gltf in FOLHAGEM_LEVE:
		# A malha de origem e achada uma vez: instanciar o gltf a cada
		# etiquetagem era um soluco de carga a toa.
		if not fontes.has(gltf):
			var cena: Node = (load(gltf) as PackedScene).instantiate()
			fontes[gltf] = (cena.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
			cena.free()
		var fonte: Mesh = fontes[gltf]
		var leve: Mesh = trocas[fonte] if trocas.has(fonte) else load(FOLHAGEM_LEVE[gltf])
		trocas[fonte] = leve
		for nome in ["art_pbr", "art_restyle"]:
			var copia: Mesh = Art.cache(nome).get(fonte)
			if copia == null or trocas.has(copia): continue
			var leve_copia: Mesh = leve.duplicate()
			for s in leve_copia.get_surface_count(): leve_copia.surface_set_material(s, copia.surface_get_material(s))
			trocas[copia] = leve_copia
	return trocas

# Material igual so instancia com malha igual, e cada caixa tinha o proprio
# tamanho. Caixa lisa (sem textura, que esticaria) vira a caixa 1x1x1 comum
# escalada para o tamanho dela: medido, 777 caixas lisas usavam so 49
# materiais. Quem le o tamanho usa global_transform * get_aabb(), que ja conta
# a escala. Fica de fora caixa com filho (a escala passaria para ele) ou ja
# escalada.
func caixa_unitaria(mesh: MeshInstance3D) -> void:
	if not mesh.mesh is BoxMesh or mesh.get_child_count() > 0: return
	var material: StandardMaterial3D = mesh.material_override
	if material.albedo_texture != null or material.normal_texture != null or material.uv1_triplanar: return
	if not mesh.scale.is_equal_approx(Vector3.ONE): return
	# Ja recebeu fatia do lightmap: a UV2 dela e a da caixa no tamanho real.
	if mesh.gi_mode == GeometryInstance3D.GI_MODE_STATIC: return
	var tamanho: Vector3 = (mesh.mesh as BoxMesh).size
	if tamanho.is_equal_approx(Vector3.ONE): return
	var malhas := Art.cache("world_box_mesh")
	if not malhas.has(Vector3.ONE):
		var unidade := BoxMesh.new()
		unidade.add_uv2 = true
		malhas[Vector3.ONE] = unidade
	mesh.mesh = malhas[Vector3.ONE]
	mesh.scale = tamanho

# O inverso, para o lightmap: a UV2 da caixa unitaria da a mesma area do atlas
# a toda face, e o bake mede o tamanho pela malha, nao pela escala — uma parede
# de 10 m sairia com meia duzia de texels. Bake e jogo passam por aqui, entao
# a UV2 assada e a aplicada sao a mesma.
func caixa_real(mesh: MeshInstance3D) -> void:
	if not mesh.mesh is BoxMesh or not (mesh.mesh as BoxMesh).size.is_equal_approx(Vector3.ONE): return
	if mesh.scale.is_equal_approx(Vector3.ONE): return
	var tamanho: Vector3 = mesh.scale.snapped(Vector3.ONE * 0.0001)
	var malhas := Art.cache("world_box_mesh")
	if not malhas.has(tamanho):
		var geometry := BoxMesh.new()
		geometry.size = tamanho
		geometry.add_uv2 = true
		malhas[tamanho] = geometry
	mesh.mesh = malhas[tamanho]
	mesh.scale = Vector3.ONE

func _exit_tree() -> void:
	Art.limpar_caches()

func _process(delta: float) -> void:
	tag_ticks += 1
	if RETAG_AT.has(tag_ticks):
		tag_upper_layer(self)
		tag_exterior_layer()
		fundir_materiais()
	update_floor_culling()
	if corridor_lights.is_empty(): return
	rhythm_time += delta
	var step := int(rhythm_time / RHYTHM_STEP) % CORRIDOR_RHYTHM.length()
	var beat := CORRIDOR_RHYTHM[step] == "*"
	# So na virada da batida (ou da energia): escrever energia e visibilidade
	# todo quadro mandava comando ao RenderingServer sem nada mudar.
	var batida := [beat, corridor_powered, interior_powered]
	if batida == ultima_batida: return
	ultima_batida = batida
	for light in corridor_lights:
		light.visible = beat and corridor_powered and interior_powered
	# Invertido em relacao ao corredor: onde o corredor acende, a sala cai.
	for entry in room_lights:
		entry.light.light_energy = entry.energy * (ROOM_DIP if beat else 1.0)

func in_security(point: Vector3) -> bool:
	return point.y < 1.0 and point.x < -2.3 and point.x > -7.8 and point.z > -1.8 and point.z < 3.8

func add_clock(location: Vector3, angle: float = 0) -> void:
	var clock := preload("res://scripts/wall_clock.gd").new()
	clock.position = location
	clock.rotation.y = angle
	add_child(clock)
	clocks.append(clock)

func set_time(value: String) -> void:
	for clock in clocks: clock.set_time(value)

func add_floor_plan(location: Vector3, angle: float, id: String) -> void:
	var board := Item.new()
	board.prompt = "Consultar planta do térreo"
	board.position = location
	board.rotation.y = angle
	var texture := load("res://assets/signage/floor_plan_" + id + ".svg") as Texture2D
	board.action = func(): game.ui.show_floor_plan(texture)
	add_child(board)
	Art.box(board, Vector3.ZERO, Vector3(1.16, 1.66, 0.055), Color(0.085, 0.12, 0.1))
	var image := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.07, 1.55)
	image.mesh = quad
	image.position.z = 0.03
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.albedo_color = Color(0.75, 0.75, 0.7)
	image.material_override = material
	board.add_child(image)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.16, 1.66, 0.055)
	collision.shape = shape
	board.add_child(collision)
	floor_plans.append(board)


# A geometria de fora ganha um bit a mais, sem perder o que tinha: camera
# nenhuma muda de comportamento, e a luz passa a poder escolher so ela.
# Por POSICAO, nao por quem e o pai: asfalto, calcada, banco e placa nascem
# direto no mundo, nao dentro do no da fachada. Marcar so pelo pai deixava o
# chao do estacionamento fora da camada, e o poste parava de iluminar o chao.
func tag_exterior_layer() -> void:
	for mesh in find_children("*", "VisualInstance3D", true, false):
		if mesh is Light3D: continue
		var de_fora: bool = is_outdoors(mesh.global_position)
		if not de_fora and architecture != null and architecture.is_ancestor_of(mesh):
			de_fora = true
		if de_fora: mesh.layers |= EXTERIOR_LAYER

func tag_upper_layer(node: Node, within: bool = false) -> void:
	# Malhas e luzes ja movidas de proposito para a camada do jogador (2) ou do
	# CCTV (4) ficam como estao; so o que esta no padrao ganha a camada do andar.
	# `1 | UPPER_LAYER` e o valor que a versao errada desta funcao gravava, e
	# ele foi parar salvo dentro de cenario_editavel.tscn. Retagueia tambem,
	# senao as malhas autoradas ficam fora do culling para sempre.
	for child in node.get_children():
		# A escadaria e o exterior nunca somem: a escada e comodo permanente e a
		# fachada e o que se ve da rua e pela janela.
		if child == staircases or child == architecture: continue
		# Setores sem registro (caps. 3–5): não pertencem ao 2º andar do prédio.
		if child == research or child == basement or child == emergency_root: continue
		var dentro: bool = within or child == upper
		if child is VisualInstance3D and (dentro or (child.global_position.y > UPPER_SLAB and child.global_position.y < THIRD_FLOOR)):
			if child.layers == 1 or child.layers == (1 | UPPER_LAYER):
				child.layers = UPPER_LAYER | CCTV_LAYER
			# Suportes de camera ficam na camada so-do-jogador (2) de proposito:
			# somem com o andar, mas continuam fora do proprio feed do CCTV.
			elif child.layers == 2:
				child.layers = UPPER_LAYER
		tag_upper_layer(child, dentro)

# O 3º andar é cego: só se desenha (e só ilumina) para quem está nele, no lance
# extra, ou o vê por uma câmera. Sem isso as luzes dele, que não têm sombra,
# vazariam pela laje para o 2º andar.
func update_research_visibility() -> void:
	if research == null or game.computer == null: return
	var point: Vector3 = game.player.global_position
	var near: bool = point.y > 3.2 and (point.y > THIRD_FLOOR or staircases.is_service(point) or staircases.is_extra(point))
	research.root_research.visible = near or game.computer.active or game.computer.selected in [5, 6]

func update_floor_culling() -> void:
	if game.player == null: return
	update_research_visibility()
	# O overlay do terminal e opaco e cobre a tela: desenhar o 3D atras dele e
	# trabalho jogado fora (79 -> 110 fps na sala de seguranca).
	if game.computer != null and game.computer.active:
		if saved_cull_mask == 0: saved_cull_mask = game.player.camera.cull_mask
		game.player.camera.cull_mask = 0
		return
	if saved_cull_mask != 0:
		# Devolve exatamente o que era, inclusive o bit da mao que o desconforto
		# mexe por conta propria.
		game.player.camera.cull_mask = saved_cull_mask
		saved_cull_mask = 0
	var point: Vector3 = game.player.global_position
	# Visivel da rua tambem, senao as janelas do 2o andar ficariam vazias.
	var sees_upper: bool = (point.y > UPPER_FLOOR_Y and point.y < THIRD_FLOOR) or staircases.is_main(point) or staircases.is_service(point) or is_outdoors(point)
	var mask: int = game.player.camera.cull_mask
	game.player.camera.cull_mask = (mask | UPPER_LAYER) if sees_upper else (mask & ~UPPER_LAYER)

func is_outdoors(point: Vector3) -> bool:
	# Bolsões dos setores sem registro: sempre ambiente interno.
	if absf(point.x) > 100: return false
	# Recuo da saída de emergência: coberto, mas do lado de fora.
	if point.x > 2.1 and point.x < 7.9 and point.z > -14.2 and point.z < -12.3 and point.y > -0.5 and point.y < 3: return true
	if absf(point.x) < 8.15 and point.z > -14.2 and point.z < 12: return false
	if absf(point.x) < 3.05 and point.z > -24.4 and point.z < -14: return false
	if point.x > -14.5 and point.x < -8 and point.z > -10.7 and point.z < 3.2: return false
	return true

func capture_building_power() -> void:
	# Capture fixtures once, after both floors, stairs and exterior are built.
	# Moonlight and the colleague's autonomous Mêmesis are not mains fixtures.
	for lamp in find_children("*", "Light3D", true, false):
		if lamp is DirectionalLight3D or independent_effect(lamp): continue
		building_lights.append({"light": lamp, "enabled": lamp.visible})
	var known: Dictionary = {}
	for mesh in find_children("*", "MeshInstance3D", true, false):
		if independent_effect(mesh) or mesh.mesh == null: continue
		for index in range(mesh.mesh.get_surface_count()):
			var material: Material = mesh.get_active_material(index)
			if material is StandardMaterial3D and material.emission_enabled and not known.has(material.get_instance_id()):
				known[material.get_instance_id()] = true
				powered_materials.append({"material": material})

func independent_effect(node: Node) -> bool:
	if emergency_root != null and emergency_root.is_ancestor_of(node): return true
	return figure.is_ancestor_of(node) or (figure_volume != null and figure_volume.is_ancestor_of(node))

func disable_fixture_shadows(fixture: Node3D) -> void:
	# The point light sits inside this decorative housing. Its mesh must not
	# occlude the emitter and project an oversized black patch on the ceiling.
	for part in fixture.find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func install_fixture(parent: Node3D, point: Vector3, source: Light3D, wall_mount: bool = false, asset: String = "", dimensions: Vector3 = Vector3.ZERO) -> Node3D:
	var fixture := preload("res://scripts/lighting_fixture.gd").new()
	fixture.source = source
	fixture.world = self
	fixture.wall_mount = wall_mount
	fixture.model_asset = asset
	fixture.model_dimensions = dimensions
	fixture.position = point
	parent.add_child(fixture)
	lighting_fixtures.append(fixture)
	return fixture
