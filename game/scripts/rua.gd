extends RefCounted
## A rua em frente ao prédio e a calçada que a separa do estacionamento.
## QUEM CHAMA: main.gd, depois da cena editável. O leito da rua é a peça que o
## editor esticou até z 34 (uma floreira do código, por isso era lisa e cinza);
## aqui ela ganha asfalto, e em volta entram meio-fio, calçada e pintura.
## O asfalto da rua é o `rua` do aged_architecture.gdshader.

const Art = preload("res://scripts/art.gd")
const Materials = preload("res://scripts/materials.gd")
const PERTO := 30.79  # beira da rua do lado do prédio
const LONGE := 37.35
const LEITO := -0.021  # topo do asfalto da rua
# 7 cm acima do estacionamento: a cápsula do jogador sobe até 8 sem pular.
const TOPO := 0.04
const FUNDURA := 1.45
const GUIA := 0.15
const PONTA := 30.0
# Por onde o carro entra: a calçada desce e o meio-fio some.
const ENTRADA := Vector2(0.5, 6.5)
const AMARELO := 4.0  # quanto do meio-fio é pintado de cada lado da entrada
const TINTA_AMARELA := Vector3(0.46, 0.31, 0.06)
const TINTA_BRANCA := Vector3(0.40, 0.40, 0.36)

static func montar(world: Node3D) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Rua"
	world.architecture.add_child(raiz)
	asfaltar(world)
	pintar(world, raiz)
	calcada(world, raiz, PERTO - GUIA - FUNDURA / 2, [Vector2(-PONTA, ENTRADA.x), Vector2(ENTRADA.y, PONTA)])
	calcada(world, raiz, LONGE + GUIA + FUNDURA / 2, [Vector2(-PONTA, PONTA)])
	meio_fio(raiz)
	entrada(world, raiz)
	limpar_mato(world)
	return raiz

static func leito(world: Node3D) -> MeshInstance3D:
	for no in world.architecture.get_children():
		if not no is MeshInstance3D or no.mesh == null: continue
		var caixa: AABB = no.global_transform * no.get_aabb()
		if caixa.size.x > 50.0 and caixa.size.z < 10.0 and absf(caixa.get_center().z - 34.07) < 1.0: return no
	return null

static func asfaltar(world: Node3D) -> void:
	var pista := leito(world)
	if pista == null: return
	var material: ShaderMaterial = world.materials.asphalt.duplicate()
	material.set_shader_parameter("rua", true)
	pista.material_override = material

static func tinta(cor: Vector3) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/weathered_road_paint.gdshader")
	material.set_shader_parameter("dirt", Materials.decay_map("worn_asphalt", "ao"))
	material.set_shader_parameter("tinta", cor)
	return material

# Das três filas de traço fica a do meio, gasta e rente ao chão; as outras duas
# faziam pista de 2 m. No lugar delas, linha contínua nas beiradas.
static func pintar(world: Node3D, raiz: Node3D) -> void:
	var amarela := tinta(TINTA_AMARELA)
	for no in world.architecture.get_children():
		if not no is MeshInstance3D or absf(no.position.y + 0.01) > 0.005 or not no.mesh is BoxMesh or absf(no.mesh.size.x - 2.2) > 0.01: continue
		if is_equal_approx(no.position.z, 34.0):
			no.position = Vector3(no.position.x, LEITO - 0.0015, (PERTO + LONGE) / 2)
			no.material_override = amarela
		elif is_equal_approx(no.position.z, 32.0) or is_equal_approx(no.position.z, 36.0): no.free()
	var branca := tinta(TINTA_BRANCA)
	for trecho in [[PERTO + 0.42, -PONTA, ENTRADA.x], [PERTO + 0.42, ENTRADA.y, PONTA], [LONGE - 0.42, -PONTA, PONTA]]:
		var linha := Art.box(raiz, Vector3((trecho[1] + trecho[2]) / 2, LEITO - 0.0015, trecho[0]), Vector3(trecho[2] - trecho[1], 0.015, 0.1), Color.WHITE)
		linha.material_override = branca

static func escuro() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.07, 0.075, 0.065)
	return material

static func calcada(world: Node3D, raiz: Node3D, z: float, trechos: Array) -> void:
	var juntas: Array = []
	for trecho in trechos:
		var largura: float = trecho.y - trecho.x
		# O colisor vai até a beira da rua, por baixo do meio-fio.
		var piso: MeshInstance3D = world.box(raiz, Vector3((trecho.x + trecho.y) / 2, TOPO - 0.1, z), Vector3(largura, 0.2, FUNDURA), "pavers", false)
		piso.name = "Calcada"
		var x: float = trecho.x + 1.2
		while x < trecho.y - 0.3:
			juntas.append(Transform3D(Basis.IDENTITY, Vector3(x, TOPO, z)))
			x += 1.2
		var meio: float = z + (GUIA / 2 if z < 34.0 else -GUIA / 2)
		colidir(raiz, Vector3((trecho.x + trecho.y) / 2, TOPO - 0.1, meio), Vector3(largura, 0.2, FUNDURA + GUIA))
	espalhar(raiz, Vector3(0.016, 0.004, FUNDURA), juntas, escuro())

static func concreto() -> StandardMaterial3D:
	var material := Materials.photographic("concrete_floor_worn_001", 1.3)
	material.albedo_color = Color(0.86, 0.86, 0.80)
	return material

# Pedra por pedra, com a fresta entre elas. Perto da entrada leva a faixa amarela
# de quem não pode parar.
static func meio_fio(raiz: Node3D) -> void:
	var pedras: Array = []
	var pintadas: Array = []
	var x := -PONTA + 0.5
	while x < PONTA:
		pedras.append(Transform3D(Basis.IDENTITY, Vector3(x, TOPO - 0.09, LONGE + GUIA / 2)))
		if x + 0.5 <= ENTRADA.x or x - 0.5 >= ENTRADA.y:
			var lugar := Transform3D(Basis.IDENTITY, Vector3(x, TOPO - 0.09, PERTO - GUIA / 2))
			pedras.append(lugar)
			if x > ENTRADA.x - AMARELO and x < ENTRADA.y + AMARELO: pintadas.append(lugar)
		x += 1.0
	espalhar(raiz, Vector3(0.985, 0.2, GUIA), pedras, concreto())
	espalhar(raiz, Vector3(0.986, 0.206, GUIA + 0.006), pintadas, tinta(TINTA_AMARELA))

# A rampa do carro: quase rente aos dois asfaltos, com os lados descendo.
static func entrada(world: Node3D, raiz: Node3D) -> void:
	var fundo := FUNDURA + GUIA
	var z := PERTO - fundo / 2
	var baixo := -0.012
	var lado := 0.7
	var largura := ENTRADA.y - ENTRADA.x
	world.box(raiz, Vector3((ENTRADA.x + ENTRADA.y) / 2, baixo - 0.1, z), Vector3(largura, 0.2, fundo), "pavers").name = "Entrada"
	var juntas: Array = []
	for i in 3: juntas.append(Transform3D(Basis.IDENTITY, Vector3(ENTRADA.x + 1.5 * (i + 1), baixo, z)))
	espalhar(raiz, Vector3(0.016, 0.004, fundo), juntas, escuro())
	for sinal in [-1.0, 1.0]:
		var x: float = (ENTRADA.x + lado / 2) if sinal < 0 else (ENTRADA.y - lado / 2)
		var aba: MeshInstance3D = world.box(raiz, Vector3(x, (TOPO + baixo) / 2 - 0.05, z), Vector3(sqrt(lado * lado + (TOPO - baixo) * (TOPO - baixo)), 0.1, fundo), "pavers", false)
		aba.rotation.z = sinal * atan2(TOPO - baixo, lado)
		aba.name = "Aba"

# Mato no meio da pista vai para a sarjeta, e o que ficaria dentro da calçada, para
# a beira dela. As rachaduras de arame saem: o shader já faz as do asfalto.
static func limpar_mato(world: Node3D) -> void:
	var detalhes: Node3D = world.architecture.get_node_or_null("AbandonedFacadeDetails")
	if detalhes == null: return
	for no in detalhes.get_children():
		var onde: Vector3 = no.global_position if no is Node3D else Vector3.ZERO
		if onde.z < 23.0: continue
		if no is MeshInstance3D and no.mesh is CylinderMesh and absf(onde.y) < 0.05: no.free()
		elif onde.z > PERTO:
			no.global_position.z = PERTO + 0.1 if onde.z < 34.0 else LONGE - 0.1
			if onde.x > ENTRADA.x and onde.x < ENTRADA.y: no.global_position.x = ENTRADA.y + 0.7
		elif onde.z > PERTO - GUIA - FUNDURA: no.global_position.z = PERTO - GUIA - FUNDURA - 0.08

static func colidir(raiz: Node3D, centro: Vector3, tamanho: Vector3) -> void:
	var corpo := StaticBody3D.new()
	var colisor := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = tamanho
	colisor.shape = forma
	corpo.add_child(colisor)
	raiz.add_child(corpo)
	corpo.position = centro

static func espalhar(raiz: Node3D, tamanho: Vector3, lugares: Array, material: Material) -> void:
	var malha := BoxMesh.new()
	malha.size = tamanho
	malha.material = material
	var pecas := MultiMesh.new()
	pecas.transform_format = MultiMesh.TRANSFORM_3D
	pecas.mesh = malha
	pecas.instance_count = lugares.size()
	for i in lugares.size(): pecas.set_instance_transform(i, lugares[i])
	var no := MultiMeshInstance3D.new()
	no.multimesh = pecas
	raiz.add_child(no)
