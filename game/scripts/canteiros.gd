extends RefCounted
## Nada nasce do asfalto liso: cada mato do pátio e da rua sai de uma quebra com
## terra (`quebra` em abandono/kit.gd, o mesmo truque dos buracos de parede) e cada
## árvore, de um canteiro de calçada, com guia de concreto em volta.
## QUEM CHAMA: main.gd, depois da escala, com o mato já no tamanho final. Acha as
## plantas na cena montada: planta nova ganha a sua sem mexer aqui.

const Kit = preload("res://scripts/abandono/kit.gd")
const Rua = preload("res://scripts/rua.gd")
const Formas = preload("res://scripts/escala/formas.gd")
const Materials = preload("res://scripts/materials.gd")
const PATIO := -0.03       # topo do asfalto do estacionamento
const NO_CHAO := 0.3       # mais alto que isto está em floreira
const ENTERRA := 0.012     # o monte da quebra fica pouco abaixo do asfalto
const VAO := Vector2(0.55, 1.25)  # menor e maior quebra, em metros
const FOLGA := 1.5         # quebra em relação à largura da moita
const LADO := 1.5          # canteiro, por fora
const ALTURA := 0.13       # da guia, acima do asfalto
const FUNDO := 0.10        # quanto a guia entra no chão
const MONTE := 0.05        # a terra sobe isto da guia até o tronco
const GRADE := 14

static func montar(world: Node3D) -> Node3D:
	var kit := Kit.new(world, world.architecture, "canteiros", Vector3.ZERO, 0.0)
	var achadas := plantas(world)
	for mato in achadas.matos: quebrar(kit, mato)
	var concreto := Rua.concreto()
	var terra := Materials.photographic("brown_mud_leaves_01", 1.4)
	terra.albedo_color = Color(0.66, 0.50, 0.40)
	for arvore in achadas.arvores: canteiro(kit.raiz, arvore.global_position, concreto, terra)
	return kit.raiz

static func plantas(world: Node3D) -> Dictionary:
	var achadas := {"matos": [], "arvores": []}
	for no in world.architecture.find_children("*", "Node3D", true, false):
		if no.scene_file_path.is_empty() or no.global_position.y > NO_CHAO: continue
		var nome: String = Formas.modelo(no).get_file()
		if nome.begins_with("shrub_01"): achadas.matos.append(no)
		elif nome.begins_with("pine_sapling_small"): achadas.arvores.append(no)
	return achadas

static func quebrar(kit: RefCounted, mato: Node3D) -> void:
	var onde := mato.global_position
	var chao: float = Rua.LEITO if onde.z > Rua.PERTO and onde.z < Rua.LONGE else PATIO
	var caixa: AABB = Formas.caixa_de(mato)
	var lado := clampf(maxf(caixa.size.x, caixa.size.z) * FOLGA, VAO.x, VAO.y)
	var quebra: MeshInstance3D = kit.buraco(Vector3(onde.x, chao, onde.z), Vector3.UP, "quebra", lado)
	quebra.rotate_y(fposmod(onde.x * 2.3 + onde.z * 1.7, TAU))
	mato.global_position.y += chao - ENTERRA - caixa.position.y

static func canteiro(raiz: Node3D, tronco: Vector3, concreto: Material, terra: Material) -> void:
	var no := Node3D.new()
	no.name = "Canteiro"
	raiz.add_child(no)
	no.global_position = Vector3(tronco.x, PATIO, tronco.z)
	# Duas pedras por lado, em roda: a ponta de cada lado cobre a do seguinte.
	var meia := LADO / 2
	var pedra := Vector3((LADO - Rua.GUIA) / 2 - 0.012, ALTURA + FUNDO, Rua.GUIA)
	var pedras: Array = []
	for lado in 4:
		var giro := Basis(Vector3.UP, lado * PI / 2)
		for i in 2:
			var x: float = -meia + (LADO - Rua.GUIA) / 2 * (i + 0.5)
			pedras.append(Transform3D(giro, giro * Vector3(x, (ALTURA - FUNDO) / 2, meia - Rua.GUIA / 2)))
	Rua.espalhar(no, pedra, pedras, concreto)
	monte(no, meia - Rua.GUIA / 2, terra)
	# Uma caixa só, até o alto da guia: o jogador dá a volta e não entra na terra.
	Rua.colidir(no, Vector3(0, (ALTURA - FUNDO) / 2, 0), Vector3(LADO, ALTURA + FUNDO, LADO))

# Terra ondulada, mais alta no tronco. A beira passa por dentro da guia, sem fresta.
static func monte(no: Node3D, meia: float, terra: Material) -> void:
	var ruido := FastNoiseLite.new()
	ruido.seed = roundi(no.global_position.x * 10.0 + no.global_position.z)
	ruido.frequency = 1.6
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in GRADE + 1:
		for x in GRADE + 1:
			var p := (Vector2(x, z) / GRADE * 2.0 - Vector2.ONE) * meia
			var alto := ALTURA - 0.05 + MONTE * (1.0 - smoothstep(0.05, meia, p.length())) + ruido.get_noise_2d(p.x, p.y) * 0.04
			tool.add_vertex(Vector3(p.x, alto, p.y))
	for z in GRADE:
		for x in GRADE:
			var i: int = z * (GRADE + 1) + x
			for v in [i, i + 1, i + GRADE + 1, i + 1, i + GRADE + 2, i + GRADE + 1]: tool.add_index(v)
	tool.generate_normals()
	var malha := MeshInstance3D.new()
	malha.name = "Terra"
	malha.mesh = tool.commit()
	malha.material_override = terra
	no.add_child(malha)
