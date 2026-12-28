extends RefCounted
## Portas internas: folha de 1,0 x 2,1 m e a parede fechada em volta dela.
##
## A folha encolhe peça por peça, e não pelo `pivot`: a maçaneta e as letras
## ficariam achatadas. A parede não ganha remendo: as peças que terminavam no vão
## antigo são esticadas até o novo, e assim cor, faixas e textura (que é medida no
## mundo) continuam as mesmas. As portas de vidro da entrada ficam no tamanho delas.
const M = preload("res://scripts/escala/medidas.gd")
const Art = preload("res://scripts/art.gd")

const ENCOLHE := Vector3(M.PORTA.x / M.PORTA_ANTES.x, M.PORTA.y / M.PORTA_ANTES.y, 1.0)
const FOLHA_FUNDO := 0.15
const PAINEL_FUNDO := 0.12
const MEIO_DA_MADEIRA := -0.0175  # a folha que se vê vai de -0,048 a 0,013 m
const MEIA_FOLHA := 0.03       # do meio da porta até a madeira que se vê
# Quanto door.gd estica o modelo para caber em 1,7 x 2,6. A maçaneta desfaz a
# diferença entre os dois: era oval e volta a ser redonda, e gira sem entortar.
const MODELO := Vector2(1.7 / 0.953, 2.6 / 2.102)
# O batente vai de 0,50 a 0,57 m do meio e de 2,10 a 2,18 m do piso. A parede que
# se vê para embaixo dele, senão cobre o batente; a colisão fecha rente à folha.
const VAO_VISTO := Vector2(0.55, 2.165)
const VAO_FISICO := Vector2(M.PORTA.x / 2.0, M.PORTA.y)
# Onde terminavam as peças em volta do vão antigo, conforme quem montou a parede.
const BORDA := Vector2(0.70, 0.87)
# Nas salas das transmissões a parede parava 0,40 m antes do vão.
const BORDA_TRANSMISSAO := Vector2(0.70, 1.2)
const VERGA := Vector2(2.4, 2.7)
const MACANETA_VIDRO := 1.05

static func aplicar(game: Node) -> void:
	var pecas := pecas_de_parede(game.world)
	for id in game.world.doors:
		var porta: Node3D = game.world.doors[id]
		if porta.glazed:
			baixar_macaneta(porta)
			continue
		encolher_porta(porta)
		fechar_parede(porta.global_transform, pecas)
	refazer_corrente(game.world.staircases, game.world.doors.patio)
	portas_de_cenario(game.world, pecas)
	for porta in game.world.doors.values():
		if not porta.glazed: macaneta_de_tras(porta)

# ------------------------------------------------------------------ a folha

static func encolher_porta(porta: Node3D) -> void:
	porta.width = M.PORTA.x
	for filho in porta.get_children():
		if filho == porta.pivot or filho == porta.collider or filho is OccluderInstance3D or not filho is Node3D: continue
		filho.transform = encolhido(filho.transform)
	porta.pivot.position *= ENCOLHE
	for peca in porta.pivot.get_children():
		if peca == porta.handle or peca is Label3D: peca.position *= ENCOLHE
		elif peca is Node3D: peca.transform = encolhido(peca.transform)
	porta.handle.scale = Vector3(ENCOLHE.y * MODELO.y / MODELO.x, ENCOLHE.y, 1.0)
	var folha := Vector3(M.PORTA.x, M.PORTA.y, FOLHA_FUNDO)
	porta.collider.shape = forma(folha)
	porta.collider.position.y = folha.y / 2.0
	porta.leaf_shape.size = folha - Vector3(0.12, 0.12, 0.0)
	porta.leaf_occluder.position = Vector3(0.0, folha.y / 2.0, 0.0)

static func encolhido(antes: Transform3D) -> Transform3D:
	return Transform3D(Basis.from_scale(ENCOLHE), Vector3.ZERO) * antes

static func forma(tamanho: Vector3) -> BoxShape3D:
	var nova := BoxShape3D.new()
	nova.size = tamanho
	return nova

static func baixar_macaneta(porta: Node3D) -> void:
	var queda: float = porta.handle.position.y - MACANETA_VIDRO
	for peca in porta.pivot.get_children():
		if peca == porta.handle or (peca is MeshInstance3D and is_equal_approx(peca.position.x, porta.handle.position.x)): peca.position.y -= queda

# O modelo só tem maçaneta na frente: espelha as peças na outra face da folha.
static func macaneta_de_tras(porta: Node3D) -> void:
	for peca in porta.handle.get_children():
		if not peca is MeshInstance3D or not peca.visible: continue
		var copia: Node3D = peca.duplicate()
		porta.handle.add_child(copia)
		copia.transform = Transform3D(Basis.from_scale(Vector3(1, 1, -1)), Vector3(0, 0, 2.0 * MEIO_DA_MADEIRA)) * peca.transform

# A corrente do pátio ia da maçaneta antiga até a parede, dos dois lados.
static func refazer_corrente(escada: Node3D, porta: Node3D) -> void:
	var antiga := porta.global_transform * AABB(Vector3(0.5, 0.88, -0.25), Vector3(0.4, 0.32, 0.5))
	for peca in escada.get_children():
		if peca is MeshInstance3D and antiga.encloses(peca.global_transform * peca.get_aabb()): peca.free()
	for face in [[-0.135, -0.14, -0.11], [0.1, 0.14, 0.11]]:
		var pontos := [Vector3(0.32, 1.06, face[0]), Vector3(0.52, 0.86, face[1]), Vector3(0.68, 1.0, face[2])].map(func(p): return escada.to_local(porta.to_global(p)))
		for i in 2: escada.pipe(pontos[i], pontos[i + 1], 0.012, Color(0.3, 0.3, 0.27))
		Art.box(escada, pontos[1] - Vector3.UP * 0.06, Vector3(0.07, 0.09, 0.035), Color(0.42, 0.36, 0.17))

# ------------------------------------------------ portas que só fazem cena

static func portas_de_cenario(mundo: Node3D, pecas: Array) -> void:
	for id in ["emergency", "loop_side"]: encolher_porta_cega(mundo.objects[id])
	por_macaneta(mundo, mundo.objects.knock_door, encolher_porta_cega(mundo.objects.knock_door), PI / 2, 0.075)
	por_macaneta(mundo, mundo.objects.voice_door, encolher_porta_cega(mundo.objects.voice_door), PI, 0.06)
	# O outro lado da saída de emergência é o modelo da porta, com o batente.
	for modelo in mundo.architecture.find_children("*", "Node3D", true, false):
		if "interior_door" in modelo.scene_file_path: modelo.get_parent().scale = Vector3(M.PORTA.x * 1.7 / 1.5 / 1.3, M.PORTA.y * 2.6 / 2.5 / 2.2, 1.0)
	var folha := Vector2(M.PORTA.x, M.PORTA.y)
	for painel in paineis(mundo.research.root_loop): encolher_painel(painel, folha)
	for placa in mundo.research.loop_plates:
		placa.position = Vector3(placa.position.x + 0.03, placa.position.y * ENCOLHE.y, placa.position.z)
		por_macaneta(mundo, placa, placa.get_parent().to_global(placa.position * Vector3(1, 0, 1)), PI / 2, -0.01)
	for painel in paineis(mundo.basement.root_sim):
		encolher_painel(painel, folha)
		por_macaneta(mundo, painel, painel.to_global(Vector3.DOWN * folha.y / 2.0), -PI / 2, PAINEL_FUNDO / 2.0)
	# A barra antipânico das saídas laterais encurta com a folha.
	for cadeado in mundo.research.loop_padlocks: cadeado.get_parent().get_child(1).scale.z = M.PORTA.x / 1.4
	# Nas transmissões não há batente: a folha ocupa também o lugar dele.
	for painel in paineis(mundo.basement.root_rooms): encolher_painel(painel, VAO_VISTO * Vector2(2, 1) - Vector2(0.03, 0.025))
	for sala in mundo.basement.root_rooms.get_children():
		fechar_parede(sala.global_transform * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(2.6, 0, -1.15)), pecas, BORDA_TRANSMISSAO)

static func paineis(sala: Node3D) -> Array:
	return sala.find_children("*", "MeshInstance3D", true, false).filter(func(malha): return malha.mesh is BoxMesh and is_equal_approx(malha.mesh.size.y, M.PORTA_ANTES.y) and malha.mesh.size.z < M.PORTA_ANTES.x)

# Engrossa para a frente do rodapé e do friso, que passavam por cima da folha.
static func encolher_painel(painel: MeshInstance3D, folha: Vector2) -> void:
	painel.mesh = painel.mesh.duplicate()
	painel.mesh.size = Vector3(PAINEL_FUNDO, folha.y, folha.x)
	painel.position.y = folha.y / 2.0
	# A folha aberta das transmissões volta a encostar na parede.
	if not is_zero_approx(painel.rotation.y): painel.position = Vector3(2.575 + folha.x / 2.0, painel.position.y, -1.1 - VAO_VISTO.x)

# Maçaneta igual à das outras: `pe` é o meio do painel no piso, `giro` aponta para
# quem olha e `frente` vai do meio do painel até a face dele.
static func por_macaneta(mundo: Node3D, pai: Node3D, pe: Vector3, giro: float, frente: float) -> void:
	var porta: Node3D = mundo.doors.archive
	var copia: Node3D = porta.handle.duplicate()
	pai.add_child(copia)
	copia.global_transform = Transform3D(Basis(Vector3.UP, giro), pe) * Transform3D(Basis.IDENTITY, porta.pivot.position + Vector3(0, 0, frente - MEIA_FOLHA)) * porta.handle.transform

# As que se examinam são uma caixa com o pé no piso; devolve onde ele fica.
static func encolher_porta_cega(objeto: Node3D) -> Vector3:
	var caixa: CollisionShape3D = objeto.get_children().filter(func(n): return n is CollisionShape3D)[0]
	var antes: Vector3 = caixa.shape.size
	var largura := 0 if antes.x > antes.z else 2
	var escala := Vector3.ONE
	escala[largura] = M.PORTA.x / antes[largura]
	escala.y = M.PORTA.y / antes.y
	var desce := Vector3.UP * (M.PORTA.y - antes.y) / 2.0
	for peca in objeto.get_children():
		if peca == caixa: continue
		peca.transform = Transform3D(Basis.from_scale(escala), desce) * peca.transform
	caixa.shape = forma(antes * escala)
	caixa.position += desce
	return objeto.to_global(caixa.position + Vector3.DOWN * M.PORTA.y / 2.0)

# ------------------------------------------------------------------ a parede

# [nó, caixa no mundo] do que tem jeito de parede, faixa ou verga: uma lista só
# para as 36 portas.
static func pecas_de_parede(mundo: Node3D) -> Array:
	var pecas := []
	for malha in mundo.find_children("*", "MeshInstance3D", true, false):
		if malha.mesh is BoxMesh and malha.visible: guardar(pecas, malha, malha.get_aabb())
	for colisao in mundo.find_children("*", "CollisionShape3D", true, false):
		if colisao.shape is BoxShape3D and not colisao.get_parent().has_method("restore_open"):
			guardar(pecas, colisao, AABB(-colisao.shape.size / 2.0, colisao.shape.size))
	return pecas

static func guardar(pecas: Array, no: Node3D, local: AABB) -> void:
	var caixa := no.global_transform * local
	var fundo := minf(caixa.size.x, caixa.size.z)
	if fundo > 0.14 and fundo < 0.30: pecas.append([no, caixa])

# `ida` é o lugar da porta: x na largura do vão, z atravessando a parede.
static func fechar_parede(ida: Transform3D, pecas: Array, borda: Vector2 = BORDA) -> void:
	var volta := ida.affine_inverse()
	var perto := ida * AABB(Vector3(-borda.y - 0.1, 0.0, -0.05), Vector3(borda.y * 2.0 + 0.2, 3.0, 0.1))
	var fechados := {}
	var vergas := []
	var laterais := []
	for peca in pecas:
		if not perto.intersects(peca[1]): continue
		var antes: AABB = volta * peca[1]
		if antes.size.z > antes.size.x and antes.size.z > 0.30: continue
		var vao := VAO_FISICO if peca[0] is CollisionShape3D else VAO_VISTO
		var depois := antes
		if antes.position.y > VERGA.x and antes.position.y < VERGA.y and antes.position.x < -borda.x and antes.end.x > borda.x and antes.size.x < 2.0:
			vergas.append([peca, antes])
			continue
		elif antes.position.x > borda.x and antes.position.x < borda.y:
			depois = trecho(antes, vao.x, antes.end.x)
			fechados[1] = true
		elif antes.end.x < -borda.x and antes.end.x > -borda.y:
			depois = trecho(antes, antes.position.x, -vao.x)
			fechados[-1] = true
		else: continue
		refazer(peca, antes, depois, ida)
		if peca[0] is MeshInstance3D and antes.size.y > 2.0: laterais.append([depois, peca[0].material_override])
	for verga in vergas: baixar_verga(verga[0], verga[1], ida, fechados, laterais)

# A verga desce até o batente e fica entre as paredes. Do lado em que não há peça
# (a porta da pesquisa encosta na parede do prédio) ela guarda a largura e ganha
# uma perna até o piso.
static func baixar_verga(peca: Array, antes: AABB, ida: Transform3D, fechados: Dictionary, laterais: Array) -> void:
	var vao := VAO_FISICO if peca[0] is CollisionShape3D else VAO_VISTO
	var esquerda := -vao.x if fechados.has(-1) else antes.position.x
	var direita := vao.x if fechados.has(1) else antes.end.x
	var depois := trecho(antes, esquerda, direita)
	depois.position.y = vao.y
	depois.size.y = antes.end.y - vao.y
	if peca[0] is MeshInstance3D:
		var lateral := lateral_da_verga(antes, peca[0].material_override, laterais)
		depois.position.z = lateral[0].position.z
		depois.size.z = lateral[0].size.z
		peca[0].material_override = lateral[1]
	for lado in [[-1, esquerda, -vao.x], [1, vao.x, direita]]:
		if fechados.has(lado[0]): continue
		var perna := trecho(antes, lado[1], lado[2])
		perna.position.y = 0.0
		perna.size.y = vao.y
		var corpo: Node3D = peca[0] if peca[0] is MeshInstance3D else peca[0].get_parent()
		var copia := corpo.duplicate() as Node3D
		corpo.get_parent().add_child(copia)
		copia.global_transform = corpo.global_transform
		refazer([copia if copia is MeshInstance3D else copia.get_child(0), peca[1]], antes, perna, ida)
	refazer(peca, antes, depois, ida)

# No 2º andar a verga era de outra cor ou mais grossa que a parede. Ela segue a
# peça ao lado que está no mesmo plano e, se empatar, a que já é da cor dela.
static func lateral_da_verga(verga: AABB, material: Material, laterais: Array) -> Array:
	var melhor := [verga, material]
	var menor := INF
	for lateral in laterais:
		var nota := absf(lateral[0].get_center().z - verga.get_center().z) + (0.0 if lateral[1] == material else 0.001)
		if nota < menor:
			menor = nota
			melhor = lateral
	return melhor

static func trecho(caixa: AABB, inicio: float, fim: float) -> AABB:
	return AABB(Vector3(inicio, caixa.position.y, caixa.position.z), Vector3(fim - inicio, caixa.size.y, caixa.size.z))

# Leva a caixa `antes` (no espaço da porta) a `depois`. Malha e forma são cópias:
# as originais são divididas com todas as peças do mesmo tamanho.
static func refazer(peca: Array, antes: AABB, depois: AABB, ida: Transform3D) -> void:
	var no: Node3D = peca[0]
	var filhos := no.get_children().filter(func(n): return n is Node3D).map(func(n): return [n, n.global_transform])
	no.global_position += ida.basis * (depois.get_center() - antes.get_center())
	# A colisão de algumas paredes do editor é filha da malha e tem a vez dela.
	for filho in filhos: filho[0].global_transform = filho[1]
	var cresce := (no.global_transform.basis.orthonormalized().inverse() * ida.basis * (depois.size / antes.size)).abs()
	if no is MeshInstance3D:
		no.mesh = no.mesh.duplicate()
		no.mesh.size *= cresce
		# Sem isto light_culling.gd some com peça de parede pequena vista de longe.
		no.set_meta("estrutura", true)
		no.visibility_range_end = 0.0
	else: no.shape = forma(no.shape.size * cresce)
	peca[1] = ida * depois
