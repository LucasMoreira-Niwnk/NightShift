extends RefCounted
## Desce o tampo das mesas com tudo o que está em cima e iguala as cadeiras.
## O que é "em cima" sai da medida do prédio montado, não de uma lista.
const M = preload("res://scripts/escala/medidas.gd")
const Art = preload("res://scripts/art.gd")

const MESA := "metal_office_desk_1k.gltf"
const CADEIRA := "SchoolChair_01_1k.gltf"
const EM_PE := ["Almoxarifado", "CopaFuncionarios", "Tecnica"]
const SOBRA := 0.15     # quanto uma peça pode passar da borda do tampo
const ENCOSTO := 0.1    # papéis e consoles entram um pouco no tampo
const ALCANCE := 0.7    # até onde vão luz e letreiro acima do tampo; depois é parede
const PRESO := 0.4      # gaveta e envelope pendurados sob o tampo

static func aplicar(game: Node) -> void:
	var caixas := {}
	medir(game.world, caixas)
	medir(game.computer, caixas)
	var grade := {}
	var cadeiras := []
	for no in caixas:
		var arquivo: String = no.scene_file_path.get_file()
		if arquivo == MESA: baixar_tampo(no, caixas[no], grade)
		elif arquivo == CADEIRA: cadeiras.append(no)
	baixar_pecas(game.world, caixas, grade)
	baixar_computador(game.computer, caixas, grade)
	for no in cadeiras: acertar_cadeira(no, caixas[no])
	# A cadeira da CAM-00 ficou igual à da segurança: a figura senta do mesmo jeito.
	var sentada: Node3D = game.chapter.late.occupant
	var figura: Node3D = game.chapter.late.basement.sim_figure
	figura.scale = sentada.scale
	figura.position.y = sentada.position.y

# Caixa no mundo de cada nó com tudo o que há dentro dele; vazio fica de fora.
static func medir(no: Node, caixas: Dictionary) -> void:
	var soma := AABB()
	var tem := false
	if no is Node3D:
		var propria: Variant = caixa_propria(no)
		if propria != null:
			soma = propria
			tem = true
	for filho in no.get_children():
		medir(filho, caixas)
		if not caixas.has(filho): continue
		soma = soma.merge(caixas[filho]) if tem else caixas[filho]
		tem = true
	if tem and no is Node3D: caixas[no] = soma

static func caixa_propria(no: Node3D) -> Variant:
	if no is CollisionShape3D and no.shape is BoxShape3D:
		return no.global_transform * AABB(no.shape.size * -0.5, no.shape.size)
	# Luz e letreiro contam pelo lugar: o alcance não é tamanho.
	if no is Light3D or no is Label3D or no is CollisionShape3D: return AABB(no.global_position, Vector3.ZERO)
	# Malha escondida é variante do modelo ou caixa de colisão.
	if no is GeometryInstance3D and no.visible: return no.global_transform * no.get_aabb()
	return null

# ------------------------------------------------------------------ mesas
static func baixar_tampo(no: Node3D, caixa: AABB, grade: Dictionary) -> void:
	var nova: float = M.MESA
	var dono := no.get_parent()
	while dono != null:
		if String(dono.name) in EM_PE: nova = M.BALCAO
		dono = dono.get_parent()
	var fator := nova / caixa.size.y
	no.scale.y *= fator
	no.position.y *= fator
	var mesa := {"no": no, "caixa": caixa, "fator": fator, "queda": caixa.size.y - nova}
	# Uma casa por metro: cada peça só olha as mesas da casa dela.
	for x in range(floori(caixa.position.x) - 1, floori(caixa.end.x) + 2):
		for z in range(floori(caixa.position.z) - 1, floori(caixa.end.z) + 2):
			var casa := Vector2i(x, z)
			if not grade.has(casa): grade[casa] = []
			grade[casa].append(mesa)

static func mesa_de(caixa: AABB, grade: Dictionary) -> Dictionary:
	var centro := caixa.get_center()
	for mesa in grade.get(Vector2i(floori(centro.x), floori(centro.z)), []):
		var area: AABB = mesa.caixa
		if caixa.position.y > area.end.y + ALCANCE or caixa.end.y < area.position.y + 0.1: continue
		if cobre(area.grow(ENCOSTO), centro, centro) and cobre(area.grow(SOBRA), caixa.position, caixa.end): return mesa
	return {}

static func cobre(area: AABB, de: Vector3, ate: Vector3) -> bool:
	return de.x >= area.position.x and ate.x <= area.end.x and de.z >= area.position.z and ate.z <= area.end.z

# Desce sempre o nó mais alto que cabe inteiro na mesa: corpo, malha, letreiro
# e luz de uma peça vão juntos, e o que a história ainda vai mostrar também.
static func baixar_pecas(no: Node, caixas: Dictionary, grade: Dictionary) -> void:
	for filho in no.get_children():
		if not caixas.has(filho): continue
		var caixa: AABB = caixas[filho]
		var mesa := mesa_de(caixa, grade)
		if mesa.is_empty():
			baixar_pecas(filho, caixas, grade)
			continue
		if filho == mesa.no: continue
		var base: float = caixa.position.y - mesa.caixa.end.y
		var pendurado: bool = filho is StaticBody3D and filho.get_script() != null and base > -PRESO
		if base > -ENCOSTO or pendurado:
			filho.global_position.y -= mesa.queda
		elif filho is CollisionShape3D:
			if caixa.end.y > mesa.caixa.end.y - 0.2: baixar_colisao(filho, mesa)
		elif filho is MeshInstance3D and filho.mesh is CylinderMesh and caixa.end.y > mesa.caixa.end.y - ENCOSTO:
			esticar(filho, -mesa.queda, 0.0)
		else:
			baixar_pecas(filho, caixas, grade)

# A forma é nova porque as caixas do mesmo tamanho dividem o recurso.
static func baixar_colisao(no: CollisionShape3D, mesa: Dictionary) -> void:
	var piso: float = mesa.caixa.position.y
	redimensionar(no, no.shape.size * Vector3(1, mesa.fator, 1))
	no.global_position.y = piso + (no.global_position.y - piso) * mesa.fator

static func redimensionar(no: CollisionShape3D, tamanho: Vector3) -> void:
	var forma := BoxShape3D.new()
	forma.size = tamanho
	no.shape = forma

# Trecho de cabo entre a mesa e o chão: cada ponta anda o seu tanto.
static func esticar(cabo: MeshInstance3D, alta: float, baixa: float) -> void:
	var meia: Vector3 = cabo.global_transform.basis.y * cabo.mesh.height * 0.5
	if meia.y < 0.0: meia = -meia
	var de := cabo.global_position - meia + Vector3.UP * baixa
	var ate := cabo.global_position + meia + Vector3.UP * alta
	var raio := cabo.global_transform.basis.x.length()
	var giro := Basis(Quaternion(Vector3.UP, (ate - de).normalized()))
	cabo.global_transform = Transform3D(giro * Basis.from_scale(Vector3(raio, de.distance_to(ate) / cabo.mesh.height, raio)), (de + ate) / 2.0)

# O computador desce inteiro (as TVs dos postes também), porque os capítulos
# usam a posição dele; o que está no chão volta para o chão.
static func baixar_computador(computador: Node3D, caixas: Dictionary, grade: Dictionary) -> void:
	var mesa := mesa_de(AABB(computador.global_position, Vector3.ZERO), grade)
	if mesa.is_empty(): return
	computador.global_position.y -= mesa.queda
	for filho in computador.get_children():
		if not caixas.has(filho) or caixas[filho].position.y > mesa.caixa.position.y + 0.2: continue
		if filho is MeshInstance3D and filho.mesh is CylinderMesh: esticar(filho, 0.0, mesa.queda)
		else: filho.global_position.y += mesa.queda

# --------------------------------------------------------------- cadeiras
# Mexe só no modelo: os capítulos reposicionam o nó de fora, com y no chão.
static func acertar_cadeira(no: Node3D, antes: AABB) -> void:
	var velha := no.scale
	var nova: float = M.CADEIRA * velha.y / Art.mesh_bounds(no, Transform3D.IDENTITY).size.y
	no.scale = Vector3.ONE * nova
	no.position *= Vector3.ONE * nova / velha
	var pai: Node3D = no.get_parent()
	var agora: AABB = Art.mesh_bounds(no, pai.global_transform)
	no.global_position.y += antes.position.y - agora.position.y
	var forma := colisao_da_cadeira(pai)
	if forma == null: return
	var em_pe: bool = pai.global_transform.basis.y.y > 0.9
	redimensionar(forma, forma.shape.size * Vector3.ONE * nova / velha if em_pe else agora.size)
	forma.global_position.y = antes.position.y + forma.shape.size.y / 2.0

# As de `kit.movel` e `prop_slot` têm caixa do tamanho do modelo; as outras têm
# uma de 0,90 m, que já serve.
static func colisao_da_cadeira(dono: Node) -> CollisionShape3D:
	for _nivel in 2:
		var corpo := dono.get_node_or_null("PropCollision")
		if corpo == null: corpo = dono.get_parent().get_node_or_null("Colisao_" + String(dono.name))
		if corpo != null: return corpo.get_child(0)
		dono = dono.get_parent()
	return null
