extends RefCounted
## NIGHTSHIFT — ABANDONO: requisitos das salas de res://scripts/abandono/.
## Só física e geometria, sem foto: cabe na sala, não fura nada, não flutua, não
## tapa porta, câmera nem interação, e o jogador continua chegando em tudo.

const Art = preload("res://scripts/art.gd")
const Kit = preload("res://scripts/abandono/kit.gd")
const PASSO := 0.2
const TETO: float = preload("res://scripts/escala/medidas.gd").TETO
const MAX_PECAS := 45
const MAX_DECALQUES := 14
# Limites por retângulo de chão, para não pesar.
# [sala, x0, z0, x1, z1, motivo]: chão que a história usa.
const PROTEGIDO := [
	["arquivo", 2.9, -7.3, 6.0, -4.2, "a cadeira do arquivo muda de lugar (CAM-03)"],
	["equipamentos", 3.3, -8.3, 5.9, -6.1, "poeira intacta, sem pegadas"],
	["seguranca", -6.9, -0.4, -4.4, 3.1, "o jogador e a figura aparecem aqui (caps. 2 e 4)"],
	["recepcao", -0.7, 7.3, 0.7, 11.2, "entrada do jogador e o duplo do capítulo 1"],
	["corredor_terreo", -0.6, -13.6, 1.3, -1.4, "a figura anda por aqui"],
	["rh", -5.7, 1.8, -4.3, 3.2, "ponto da figura no capítulo 4"],
	["arquivo_historico", -5.7, -9.7, -4.3, -8.3, "ponto da figura no capítulo 4"],
	["observacao", 4.4, -1.2, 5.9, 4.2, "pontos da figura no capítulo 4"],
]

var game: Node
var test: Object
var espaco: PhysicsDirectSpaceState3D
var malhas: Array = []
var terminou := false

func run(jogo: Node, teste: Object, so: Array = []) -> void:
	game = jogo
	test = teste
	var antes: int = test.failures
	espaco = game.world.get_world_3d().direct_space_state
	await game.get_tree().physics_frame
	malhas = []
	for no in game.world.find_children("*", "MeshInstance3D", true, false):
		if no.mesh != null: malhas.append([no, no.global_transform * no.get_aabb()])
	for k in game.abandono:
		var sala := str(k.raiz.name).trim_prefix("Abandono_").rstrip("0123456789")
		if not so.is_empty() and not sala in so: continue
		if k.copia: sala += " (cópia)"
		conferir(k, sala)
	if so.is_empty():
		goteiras()
		variedade()
		faiscas()
		dobras()
	terminou = true
	if test.failures == antes: print("ABANDONO_TEST_OK: %d montagens cabem, apoiam e deixam portas, câmeras, interações e história livres" % game.abandono.size())

# Toda mancha de teto tem, no mesmo prumo, a pocinha do andar de cima ou o
# telhado; e toda pocinha tem a mancha de onde pinga e cai em chão livre.
func goteiras() -> void:
	var manchas: Array = []
	for no in game.world.find_children("*", "Decal", true, false):
		if no.texture_albedo.resource_path.get_file().begins_with("infiltracao"): manchas.append(no.global_position)
	var pocas: Array = []
	for no in game.world.find_children("*", "MeshInstance3D", true, false):
		if str(no.name).begins_with("Pocinha"): pocas.append(no.global_position)
	var juntas := func(lista: Array, p: Vector3) -> bool: return lista.any(func(q): return p.distance_to(q) < 0.05)
	falha(manchas.size() >= 20 and pocas.size() == manchas.size(), "goteiras", "%d manchas para %d pocinhas" % [manchas.size(), pocas.size()])
	for m in manchas:
		# O 2º andar vai até z 10 e o 3º até z 8.
		var telhado: bool = m.y > 10.5 or m.x > 100.0 or m.z > (8.0 if m.y > 6.5 else 10.0)
		falha(telhado or juntas.call(pocas, m + Vector3(0, 4.206 - TETO, 0)), "goteiras", "a mancha em %s não tem goteira em cima" % ponto(m))
	for p in pocas:
		falha(juntas.call(manchas, p + Vector3(0, TETO - 0.006, 0)), "goteiras", "a pocinha em %s não tem de onde pingar" % ponto(p))
		for entrada in malhas:
			var caixa: AABB = entrada[1]
			if caixa.position.y > p.y + 1.0 or caixa.end.y < p.y + 0.08 or caixa.size.x > 5.0 or caixa.size.z > 5.0 or str(entrada[0].name).begins_with("Gota"): continue
			falha(not caixa.has_point(Vector3(p.x, clampf(p.y + 0.1, caixa.position.y, caixa.end.y), p.z)), "goteiras", "%s fica em cima da pocinha em %s" % [entrada[0].name, ponto(p)])

# Luminária caída: fio partido ora de um lado, ora do outro; faísca na piscada, e
# nenhuma sem energia.
func faiscas() -> void:
	var world: Node3D = game.world
	var todas: Array = world.find_children("*", "CPUParticles3D", true, false).filter(func(no): return no.has_method("soltar"))
	var esquerda: int = todas.filter(func(no): return no.position.x < 0.6).size()
	falha(todas.size() >= 9 and esquerda >= 3 and todas.size() - esquerda >= 3, "faíscas", "%d luminárias caídas, %d partidas do lado esquerdo" % [todas.size(), esquerda])
	# A marca no forro é do tamanho da luminária que saiu dali.
	for faisca in todas:
		var luminaria: Node3D = faisca.get_parent().get_child(0)
		var caixa := AABB()
		for malha in luminaria.find_children("*", "MeshInstance3D", true, false):
			if not malha.visible: continue
			var parte: AABB = luminaria.global_transform.affine_inverse() * malha.global_transform * malha.get_aabb()
			caixa = parte if caixa.size == Vector3.ZERO else caixa.merge(parte)
		falha(Vector2(caixa.size.x, caixa.size.z).distance_to(Kit.CALHA) < 0.01, "faíscas", "a luminária em %s tem %.2f x %.3f m e a marca %s" % [ponto(luminaria.global_position), caixa.size.x, caixa.size.z, Kit.CALHA])
	var uma: Node3D = todas.filter(func(no): return no.is_visible_in_tree() and not no.do_corredor)[0]
	var camera := Camera3D.new()
	world.add_child(camera)
	camera.global_position = uma.global_position + Vector3.DOWN
	var antiga: Camera3D = world.get_viewport().get_camera_3d()
	camera.make_current()
	var batida_antes: Array = world.ultima_batida
	var energia_antes: bool = world.interior_powered
	uma.set_process(false)
	for caso in [[true, true, 1], [true, false, 0], [false, true, 0]]:
		world.interior_powered = caso[0]
		world.ultima_batida = [caso[1], true, caso[0]]
		uma.batida = not caso[1]
		var antes: int = uma.soltou
		uma._process(0.0)
		falha(uma.soltou - antes == caso[2], "faíscas", "com energia %s e batida %s soltou %d vezes" % [caso[0], caso[1], uma.soltou - antes])
	world.interior_powered = energia_antes
	world.ultima_batida = batida_antes
	uma.set_process(true)
	if antiga != null: antiga.make_current()
	camera.queue_free()

# Mancha que cruza uma quina com alvenaria do outro lado continua nela; perto da
# quina, sem encostar, só a que um buraco na parede segura no lugar.
func dobras() -> void:
	var regra := preload("res://scripts/abandono/dobras.gd").new()
	regra.world = game.world
	regra.jogador = game.player
	regra.espaco = espaco
	var feitas := {}
	for no in game.world.find_children("*", "MeshInstance3D", true, false):
		if no.has_meta("mancha"): feitas[no.get_meta("mancha")] = feitas.get(no.get_meta("mancha"), 0) + 1
	falha(feitas.size() >= 50, "dobras", "só %d manchas continuam na outra superfície" % feitas.size())
	for no in game.world.find_children("*", "Decal", true, false):
		if regra.familia(no) != "mofo": continue
		for rumo in regra.rumos(regra.normal_de(no)):
			var falta: float = regra.folga(no, rumo)
			if falta > 0.0 and falta < regra.PERTO - 0.01: falha(regra.em_buraco(no) or regra.lados(no).size() > 0, "dobras", "%s em %s para a %.2f m da quina" % [no.texture_albedo.resource_path.get_file(), ponto(no.global_position), falta])
		falha(regra.lados(no).is_empty() or feitas.has(no), "dobras", "%s em %s acaba na quina" % [no.texture_albedo.resource_path.get_file(), ponto(no.global_position)])

# Nenhuma sala repete o mesmo modelo com o mesmo espelho; buraco não leva outra
# mancha por cima (o decalque achataria a profundidade) e parede quebrada não
# continua na folha da porta. Mofo pode escorrer até o batente.
func variedade() -> void:
	var regra := preload("res://scripts/abandono/dobras.gd").new()
	for k in game.abandono:
		var vistos := {}
		var buracos: Array = []
		for no in k.raiz.get_children():
			if no is MeshInstance3D and str(no.name).begins_with("buraco"): buracos.append(no)
			if not no is Decal: continue
			var qual := "%s %s" % [no.texture_albedo.resource_path.get_file(), no.basis.determinant() > 0]
			falha(not vistos.has(qual), str(k.raiz.name), "repete a mancha " + qual)
			vistos[qual] = true
			if not qual.begins_with("mofo"): fora_da_porta(str(k.raiz.name), no, AABB(-no.size * 0.42, no.size * 0.84))
		for buraco in buracos:
			fora_da_porta(str(k.raiz.name), buraco, AABB(Vector3(-0.5, -0.05, -0.5), Vector3(1.0, 0.1, 1.0)))
			var vao: AABB = (buraco.transform * AABB(Vector3(-0.5, -0.05, -0.5), Vector3(1.0, 0.1, 1.0)))
			for no in k.raiz.get_children():
				if no is Decal: falha(not vao.intersects(regra.caixa_da_tinta(no)), str(k.raiz.name), "%s cobre %s" % [no.name, buraco.name])

func fora_da_porta(sala: String, no: Node3D, caixa: AABB) -> void:
	for id in game.world.doors:
		var folha: AABB = game.world.doors[id].global_transform * AABB(Vector3(-0.6, 0.0, -0.2), Vector3(1.2, 2.25, 0.4))
		falha(not folha.intersects(no.global_transform * caixa), sala, "%s em %s pega a porta %s" % [no.name, ponto(no.global_position), id])

func falha(certo: bool, sala: String, texto: String) -> void:
	test.check(certo, "Abandono/%s: %s" % [sala, texto])

func conferir(k: RefCounted, sala: String) -> void:
	var corpos: Array = k.raiz.find_children("*", "StaticBody3D", true, false)
	var decalques: int = k.raiz.find_children("*", "Decal", true, false).size()
	falha(k.pecas.size() <= MAX_PECAS + 12 * (k.areas.size() - 1) and decalques <= MAX_DECALQUES + 6 * (k.areas.size() - 1), sala, "peças demais (%d) ou manchas demais (%d)" % [k.pecas.size(), decalques])
	var acoes := interacoes(k)
	for peca in k.pecas:
		var no: Node3D = peca[0]
		if not is_instance_valid(no): continue
		var caixa := Art.mesh_bounds(no, no.get_parent().global_transform)
		cabe(k, sala, no, caixa)
		# O que está em cima de um móvel já foi conferido com ele.
		if caixa.position.y < k.piso + 0.05: porta_livre(sala, no, caixa)
		falha(apoiada(no, caixa), sala, "%s flutua ou está enterrada em %s (base em y %.3f)" % [no.name, ponto(caixa.get_center()), caixa.position.y - k.piso])
		for acao in acoes:
			falha(not caixa.grow(-0.01).intersects(acao[1]), sala, "%s em %s tapa a interação %s" % [no.name, ponto(caixa.get_center()), acao[0]])
	for corpo in corpos: solido(k, sala, corpo)
	passagem(k, sala, corpos, acoes)

func ponto(p: Vector3) -> String:
	return "(%.2f, %.2f, %.2f)" % [p.x, p.y, p.z]

func cabe(k: RefCounted, sala: String, no: Node3D, caixa: AABB) -> void:
	var dentro := false
	var local := caixa
	local.position -= k.raiz.global_position
	for area in k.areas:
		var folga: Rect2 = area.grow(0.03)
		if folga.has_point(Vector2(local.position.x, local.position.z)) and folga.has_point(Vector2(local.end.x, local.end.z)): dentro = true
	falha(dentro and local.position.y > -0.05, sala, "%s sai da sala: x %.2f a %.2f, z %.2f a %.2f" % [no.name, local.position.x, local.end.x, local.position.z, local.end.z])

# Apoio: alguma malha logo abaixo da base, no centro ou perto dos cantos.
func apoiada(no: Node3D, caixa: AABB) -> bool:
	for canto in [Vector2(0.5, 0.5), Vector2(0.15, 0.15), Vector2(0.85, 0.15), Vector2(0.15, 0.85), Vector2(0.85, 0.85)]:
		var x: float = caixa.position.x + caixa.size.x * canto.x
		var z: float = caixa.position.z + caixa.size.z * canto.y
		for entrada in malhas:
			var outra: AABB = entrada[1]
			if x < outra.position.x or x > outra.end.x or z < outra.position.z or z > outra.end.z: continue
			if caixa.position.y < outra.position.y - 0.03 or caixa.position.y > outra.end.y + 0.03: continue
			if no.is_ancestor_of(entrada[0]) or not is_instance_valid(entrada[0]): continue
			if face_embaixo(entrada[0], Vector3(x, caixa.position.y, z)): return true
	return false

# A caixa da estante ou do armário não diz onde está a tábua, a malha diz.
func face_embaixo(no: MeshInstance3D, p: Vector3) -> bool:
	var paraLocal := no.global_transform.affine_inverse()
	# Raio longo: num curto, o Godot descarta triângulo pequeno como se fosse paralelo.
	var a := paraLocal * (p + Vector3.UP)
	var b := paraLocal * (p - Vector3.UP)
	var faces := faces_de(no.mesh)
	for i in range(0, faces.size(), 3):
		var toque: Variant = Geometry3D.segment_intersects_triangle(a, b, faces[i], faces[i + 1], faces[i + 2])
		if toque != null and absf((no.global_transform * toque).y - p.y) < 0.03: return true
	return false

var faces_prontas := {}
func faces_de(malha: Mesh) -> PackedVector3Array:
	if not faces_prontas.has(malha): faces_prontas[malha] = malha.get_faces()
	return faces_prontas[malha]

# Tudo que responde ao E perto da sala: [nome, caixa no mundo, nó].
func interacoes(k: RefCounted) -> Array:
	var lista: Array = []
	for corpo in game.world.find_children("*", "StaticBody3D", true, false):
		if not corpo.has_method("interact") or k.raiz.is_ancestor_of(corpo): continue
		var forma: CollisionShape3D = null
		for filho in corpo.get_children():
			if filho is CollisionShape3D and filho.shape is BoxShape3D: forma = filho
		if forma == null: continue
		var caixa: AABB = forma.global_transform * AABB(-forma.shape.size / 2, forma.shape.size)
		var meio: Vector3 = caixa.get_center() - k.raiz.global_position
		if meio.y < -0.3 or meio.y > TETO + 0.3: continue
		for area in k.areas:
			if not area.grow(0.4).has_point(Vector2(meio.x, meio.z)): continue
			var nome: Variant = game.world.objects.find_key(corpo)
			if nome == null: nome = game.world.doors.find_key(corpo)
			lista.append([str(nome if nome != null else corpo.name), caixa, corpo])
			break
	return lista

func solido(k: RefCounted, sala: String, corpo: StaticBody3D) -> void:
	var forma: CollisionShape3D = corpo.get_child(0)
	var pedido := PhysicsShapeQueryParameters3D.new()
	var menor := BoxShape3D.new()
	menor.size = (forma.shape.size - Vector3.ONE * 0.05).clamp(Vector3.ONE * 0.01, Vector3.ONE * 20)
	pedido.shape = menor
	pedido.transform = forma.global_transform
	pedido.exclude = [corpo.get_rid(), game.player.get_rid()]
	for achado in espaco.intersect_shape(pedido, 8):
		var outro: Node = achado.collider
		falha(false, sala, "%s em %s atravessa %s" % [corpo.name, ponto(corpo.global_position), descreve(outro)])
	var caixa: AABB = forma.global_transform * AABB(-forma.shape.size / 2, forma.shape.size)
	porta_livre(sala, corpo, caixa)
	for area in PROTEGIDO:
		if area[0] != sala.trim_suffix(" (cópia)"): continue
		var local: Vector3 = caixa.position - k.raiz.global_position
		var chao := Rect2(local.x, local.z, caixa.size.x, caixa.size.z)
		falha(not chao.intersects(Rect2(area[1], area[2], area[3] - area[1], area[4] - area[2])), sala, "%s está em chão reservado: %s" % [corpo.name, area[5]])
	for montagem in cameras():
		falha(not caixa.grow(0.05).intersects_segment(montagem[0], montagem[1]), sala, "%s tapa a visão de uma câmera do CFTV" % corpo.name)

# Vão mais a área da folha, dos dois lados. Vale também para o que não tem colisão.
func porta_livre(sala: String, no: Node3D, caixa: AABB) -> void:
	for id in game.world.doors:
		var porta: Node3D = game.world.doors[id]
		if porta.global_position.distance_to(caixa.get_center()) > 4.0: continue
		var vao: AABB = porta.global_transform * AABB(Vector3(-0.85, 0.05, -1.25), Vector3(1.7, 2.4, 2.5))
		falha(not vao.intersects(caixa), sala, "%s em %s está na frente da porta %s" % [no.name, ponto(caixa.get_center()), id])

func descreve(no: Node) -> String:
	var id: Variant = game.world.objects.find_key(no)
	if id == null: id = game.world.doors.find_key(no)
	var caixa := ""
	for filho in no.get_children():
		if filho is CollisionShape3D and filho.shape is BoxShape3D: caixa = " centro %s tamanho %s" % [ponto(filho.global_position), ponto(filho.shape.size)]
	return "%s%s" % [str(id) if id != null else str(no.get_path()).get_slice("/ChapterWorld/", 1), caixa]

func cameras() -> Array:
	return range(8).map(func(i): return [game.computer.camera_positions[i], game.computer.camera_targets[i]])

# Enche o chão com a cápsula do jogador, com e sem as peças novas: tudo que se
# alcançava continua alcançável, e toda interação ainda é vista de algum lugar.
func passagem(k: RefCounted, sala: String, corpos: Array, acoes: Array) -> void:
	if corpos.is_empty(): return
	var fora: Array[RID] = [game.player.get_rid()]
	for id in game.world.doors: fora.append(game.world.doors[id].get_rid())
	var sem: Array[RID] = fora.duplicate()
	for corpo in corpos: sem.append(corpo.get_rid())
	var chao: Rect2 = k.areas[0]
	for area in k.areas: chao = chao.merge(area)
	chao = chao.grow(0.9)
	var livre_antes := celulas(k, chao, sem)
	var livre_depois := celulas(k, chao, fora)
	var maior_antes := maior_ilha(livre_antes)
	var maior_depois := maior_ilha(livre_depois)
	var presas := 0
	for c in livre_depois:
		if maior_antes.has(c) and not maior_depois.has(c): presas += 1
	falha(presas * PASSO * PASSO < 0.35, sala, "%.1f m2 de chão ficaram sem acesso" % (presas * PASSO * PASSO))
	for acao in acoes:
		if alcanca(k, maior_antes, acao, sem) and not alcanca(k, maior_depois, acao, fora):
			falha(false, sala, "não dá mais para alcançar %s" % acao[0])

func celulas(k: RefCounted, chao: Rect2, ignora: Array[RID]) -> Dictionary:
	var livre := {}
	var pedido := PhysicsShapeQueryParameters3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.3
	capsula.height = 1.7
	pedido.shape = capsula
	pedido.exclude = ignora
	pedido.collision_mask = 1
	for i in int(chao.size.x / PASSO) + 1:
		for j in int(chao.size.y / PASSO) + 1:
			var p := Vector3(chao.position.x + i * PASSO, 0.93, chao.position.y + j * PASSO)
			pedido.transform = Transform3D(Basis.IDENTITY, k.raiz.global_position + p)
			if espaco.intersect_shape(pedido, 1).is_empty(): livre[Vector2i(i, j)] = pedido.transform.origin
	return livre

func maior_ilha(livre: Dictionary) -> Dictionary:
	var vistas := {}
	var maior := {}
	for inicio in livre:
		if vistas.has(inicio): continue
		var ilha := {}
		var fila: Array = [inicio]
		vistas[inicio] = true
		while not fila.is_empty():
			var c: Vector2i = fila.pop_back()
			ilha[c] = livre[c]
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if livre.has(c + d) and not vistas.has(c + d):
					vistas[c + d] = true
					fila.append(c + d)
		if ilha.size() > maior.size(): maior = ilha
	return maior

func alcanca(_k: RefCounted, ilha: Dictionary, acao: Array, ignora: Array[RID]) -> bool:
	var corpo: StaticBody3D = acao[2]
	var alvo: Vector3 = acao[1].get_center()
	for c in ilha:
		var olho: Vector3 = ilha[c] + Vector3.UP * 0.68
		if olho.distance_to(alvo) > 2.4: continue
		var raio := PhysicsRayQueryParameters3D.create(olho, olho + (alvo - olho).normalized() * 2.5, 3)
		raio.exclude = ignora.filter(func(rid): return rid != corpo.get_rid())
		var achado := espaco.intersect_ray(raio)
		if not achado.is_empty() and achado.collider == corpo: return true
	return false
