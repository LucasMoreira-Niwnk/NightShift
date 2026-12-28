extends RefCounted
## NIGHTSHIFT — ESCALA: confere o prédio montado contra medidas.gd.
## Só física e geometria, sem foto. Cada falha diz qual peça e quanto mediu.

const Formas = preload("res://scripts/escala/formas.gd")
const M = preload("res://scripts/escala/medidas.gd")
const Art = preload("res://scripts/art.gd")

# [sala, canto (x, piso, z), tamanho (x, z)]. Escadas e marquise ficam de fora.
const SALAS := [
	["recepção", Vector3(-8, 0, 4), Vector2(16, 8)], ["corredor térreo", Vector3(-2, 0, -15.6), Vector2(4, 19.6)],
	["segurança", Vector3(-8, 0, -2), Vector2(6, 6)], ["almoxarifado", Vector3(-8, 0, -6), Vector2(6, 4)],
	["sala técnica", Vector3(-8, 0, -14), Vector2(6, 8)], ["copa", Vector3(2, 0, -2), Vector2(6, 6)],
	["arquivo", Vector3(2, 0, -10), Vector2(6, 8)], ["sanitários", Vector3(2, 0, -12.2), Vector2(6, 2.2)],
	["corredor 2º", Vector3(-1.6, 4.2, -14), Vector2(3.2, 24)], ["administração", Vector3(-8, 4.2, -13), Vector2(6.4, 8)],
	["TI", Vector3(-8, 4.2, -3), Vector2(6.4, 10)], ["gerência", Vector3(-8, 4.2, 7), Vector2(6.4, 3)],
	["reuniões", Vector3(1.6, 4.2, -9), Vector2(6.4, 14)], ["pessoal", Vector3(1.6, 4.2, 5), Vector2(6.4, 5)],
	["sanitários 2º", Vector3(1.6, 4.2, -14), Vector2(6.4, 5)],
	["corredor 3º", Vector3(-1.5, 8.4, -14), Vector2(3, 22)], ["RH", Vector3(-8, 8.4, -3.2), Vector2(6.5, 11.2)],
	["passagem 3º", Vector3(-8, 8.4, -5), Vector2(6.5, 1.8)], ["arquivo histórico", Vector3(-8, 8.4, -14), Vector2(6.5, 9)],
	["observação", Vector3(1.5, 8.4, -3), Vector2(6.5, 11)], ["equipamentos", Vector3(1.5, 8.4, -14), Vector2(6.5, 11)],
	["corredor do subsolo", Vector3(-161.5, 0, -20), Vector2(3, 28)], ["laboratório", Vector3(-169, 0, 0), Vector2(7.5, 8)],
	["perfis", Vector3(-169, 0, -9), Vector2(7.5, 9)], ["servidores", Vector3(-169, 0, -20), Vector2(7.5, 11)],
	["controle", Vector3(-158.5, 0, -2), Vector2(7.5, 10)], ["manutenção", Vector3(-158.5, 0, -20), Vector2(7.5, 10)],
	["núcleo", Vector3(-165, 0, -32), Vector2(10, 12)],
	["corredor repetido", Vector3(158.5, 0, -128), Vector2(3, 28)], ["recepção reproduzida", Vector3(152, 0, 104), Vector2(16, 8)],
	["simulação", Vector3(-163, 0, -103), Vector2(6, 6)], ["sala branca", Vector3(-163, 0, 97), Vector2(6, 6)],
	["transmissão 1", Vector3(-176.5, 0, -177.5), Vector2(5, 5)], ["transmissão 2", Vector3(-162.5, 0, -177.5), Vector2(5, 5)],
	["transmissão 3", Vector3(-148.5, 0, -177.5), Vector2(5, 5)],
]
# Bancada de usar em pé (medidas.gd, BALCAO).
const SALAS_DE_BALCAO := ["copa", "almoxarifado", "sala técnica"]
# Porta encostada em parede inteira: não há vão atrás.
const SEM_VAO := ["fake_door", "loop_back", "loop_far", "research_portal", "basement_portal", "basement_return", "sim_exit"]
const FOLGA_PORTA := 0.05
# Quanto a base de cada objeto fica acima do tampo (negativo: preso embaixo dele).
const SOBRE_MESA := {
	"envelope": 0.002, "flashlight": 0.0, "recorder": 0.0, "logbook": 0.0, "maintenance": 0.0, "phone": 0.0, "report": -0.024, "repair_note": 0.016,
	"admin_notice": 0.016, "network_log": 0.016, "meeting_minutes": 0.016, "access_log": 0.016, "henrique_photo": 0.016, "fuse10": 0.019,
	"it_terminal": 0.0, "meeting_terminal": 0.0, "folder_117": 0.01, "folder_017": 0.01, "folder_170": 0.01, "daniel_folder": 0.01,
	"validation_terminal": 0.0, "dvr_terminal": 0.0, "hist_phone": 0.0, "test_terminal": 0.0, "test_sheet": 0.016, "test_audio": 0.02,
	"envelope_017": 0.016, "envelope_018": 0.02, "envelope_019": 0.024, "envelope_020": 0.028, "export_note_2": -0.224, "incident_doc_0": 0.016,
	"incident_doc_1": 0.016, "incident_doc_2": 0.016, "incident_doc_3": 0.016, "lab_terminal": -0.005, "original_terminal": 0.0, "export_note_3": 0.016,
	"control_console": 0.0, "core_terminal": 0.0, "white_computer": 0.0, "desk_lamp": 0.32, "personnel_key": 0.001, "handover": 0.003, "it_key": 0.001,
	"staff_register": 0.003,
}
# Modelo esticado de propósito: "nome do arquivo": [deformação aceita, motivo].
const DEFORMADOS := {
	"korean_fire_extinguisher_01_1k": [1.52, "extintor não se mexe: pedido do usuário"],
	"metal_office_desk_1k": [2.15, "a largura e a fundura são da planta de cada sala"],
	"cardboard_box_01_1k": [1.8, "caixa de papelão existe em qualquer proporção; fita e carimbo não entortam na foto"],
}
const DEFORMACAO := 1.5
# Os extintores não podem mudar: [canto da caixa, tamanho], medidos antes do ajuste.
const EXTINTORES := [
	[Vector3(2.071, 1.311, 4.090), Vector3(0.250, 0.650, 0.240)], [Vector3(-1.854, 1.051, -6.080), Vector3(0.240, 0.650, 0.250)],
	[Vector3(-7.861, 1.311, -8.678), Vector3(0.240, 0.650, 0.250)], [Vector3(2.171, 0.000, -1.851), Vector3(0.359, 0.590, 0.401)],
	[Vector3(-2.568, 0.000, -5.795), Vector3(0.336, 0.590, 0.389)], [Vector3(1.605, 1.250, -7.325), Vector3(0.330, 0.590, 0.250)],
	[Vector3(1.761, 4.200, 5.245), Vector3(0.378, 0.590, 0.409)], [Vector3(-1.505, 4.200, -12.425), Vector3(0.330, 0.590, 0.250)],
]

var game: Node
var test: Object
var mundo: Node3D
var espaco: PhysicsDirectSpaceState3D
var malhas: Array = []
# grupo -> [conferidos, falhas], para o relatório.
var contagem := {}

func run(jogo: Node, teste: Object) -> void:
	game = jogo
	test = teste
	mundo = game.world
	espaco = mundo.get_world_3d().direct_space_state
	var antes: int = test.failures
	await game.get_tree().physics_frame
	for no in mundo.find_children("*", "GeometryInstance3D", true, false):
		if no.visible and (not no is MeshInstance3D or no.mesh != null): malhas.append([no, no.global_transform * no.get_aabb()])
	forro()
	acima_do_forro()
	penduradas()
	portas()
	passagem()
	var tampos := mesas()
	em_cima(tampos)
	no_ar(tampos)
	cadeiras()
	formas()
	extintores()
	if test.failures == antes: print("ESCALA_TEST_OK: forro a %.2f m, %d portas, %d mesas e o que está nelas na medida do personagem" % [M.TETO, mundo.doors.size(), tampos.size()])

func confere(grupo: String, certo: bool, texto: String) -> void:
	var conta: Array = contagem.get(grupo, [0, 0])
	contagem[grupo] = [conta[0] + 1, conta[1] + int(not certo)]
	test.check(certo, "Escala/%s: %s" % [grupo, texto])

func ponto(p: Vector3) -> String:
	return "(%.2f, %.2f, %.2f)" % [p.x, p.y, p.z]

func curto(no: Node) -> String:
	return str(no.get_path()).right(70)

func caixa_de(no: Node3D) -> AABB:
	return Art.mesh_bounds(no, no.get_parent().global_transform)

# Sala que contém o ponto; `folga` descarta o que está na parede. Vazio se nenhuma.
func sala_de(p: Vector3, folga: float = 0.0) -> Array:
	for sala in SALAS:
		var chao := Rect2(sala[1].x, sala[1].z, sala[2].x, sala[2].y).grow(-folga)
		if chao.has_point(Vector2(p.x, p.z)) and p.y > sala[1].y - 0.1 and p.y < sala[1].y + 4.0: return sala
	return []

func toca(de: Vector3, ate: Vector3, fora: Array[RID] = []) -> Dictionary:
	return espaco.intersect_ray(PhysicsRayQueryParameters3D.create(de, ate, 1, fora))

func modelos(trecho: String) -> Array:
	return mundo.find_children("*", "Node3D", true, false).filter(func(no): return trecho in no.scene_file_path)

# ---------------------------------------------------------------- teto
# A colisão e a malha: baixar só uma das duas deixaria o teto falso.
func forro() -> void:
	var lajes := malhas.filter(func(m): return laje(m[1]) and m[1].size.y < 0.6)
	for sala in SALAS:
		var medidas: Array[String] = []
		var certo := true
		for canto in [Vector2(0.5, 0.5), Vector2(0.15, 0.15), Vector2(0.85, 0.15), Vector2(0.15, 0.85), Vector2(0.85, 0.85)]:
			# Acima dos armários, senão o raio para neles.
			var p: Vector3 = sala[1] + Vector3(sala[2].x * canto.x, 2.3, sala[2].y * canto.y)
			var toque := toca(p, p + Vector3.UP * 1.6)
			var fisico: float = INF if toque.is_empty() else toque.position.y - sala[1].y
			var visto := INF
			for m in lajes:
				if m[1].position.y > p.y and sobre(m[1], p): visto = minf(visto, m[1].position.y - sala[1].y)
			medidas.append("%.2f/%.2f" % [fisico, visto])
			if absf(fisico - M.TETO) > 0.02 or absf(visto - M.TETO) > 0.02: certo = false
		confere("teto", certo, "%s: forro (colisão/malha) a %s m no meio e nos cantos, esperado %.2f" % [sala[0], ", ".join(medidas), M.TETO])

func laje(caixa: AABB) -> bool:
	return caixa.size.x > 2.0 and caixa.size.z > 2.0

func sobre(caixa: AABB, p: Vector3) -> bool:
	return Rect2(caixa.position.x, caixa.position.z, caixa.size.x, caixa.size.z).has_point(Vector2(p.x, p.z))

# Lâmpada queimada, placa, duto: nada enfiado no forro nem escondido acima dele.
# Haste fina (menos de 10 cm) pode entrar.
func acima_do_forro() -> void:
	for m in malhas:
		var caixa: AABB = m[1]
		if laje(caixa) or maxf(caixa.size.x, caixa.size.z) < 0.1: continue
		# O recuo tira as vergas e as paredes, que passam do forro mesmo.
		var sala := sala_de(caixa.get_center(), 0.16)
		if sala.is_empty() or caixa.position.y < sala[1].y + 1.5: continue
		confere("peças no forro", caixa.end.y < sala[1].y + M.TETO + 0.03, "%s de %s em %s vai de %.2f a %.2f m, o forro está a %.2f" % [curto(m[0]), sala[0], ponto(caixa.get_center()), caixa.position.y - sala[1].y, caixa.end.y - sala[1].y, M.TETO])

	# Mancha de teto que não desceu some: o decalque só pinta 8 cm para cada lado.
	for mancha in mundo.find_children("*", "Decal", true, false):
		var sala := sala_de(mancha.global_position)
		if sala.is_empty() or mancha.global_transform.basis.y.normalized().y > -0.9: continue
		confere("manchas do teto", absf(mancha.global_position.y - sala[1].y - M.TETO) < 0.02, "%s de %s em %s está a %.2f m, o forro a %.2f" % [mancha.texture_albedo.resource_path.get_file(), sala[0], ponto(mancha.global_position), mancha.global_position.y - sala[1].y, M.TETO])

func penduradas() -> void:
	var quantas := 0
	for no in mundo.lighting_fixtures:
		if no.get("wall_mount") != true: quantas += pendurada("luminárias", no)
	confere("luminárias", quantas >= 25, "só %d luminárias de teto nas salas" % quantas)
	var piscam: Array = mundo.corridor_lights + mundo.room_lights.map(func(e): return e.light)
	for luz in piscam:
		# Pela caixa do modelo: na escada de serviço ele foi movido no editor, longe do nó.
		var acesa: bool = mundo.lighting_fixtures.any(func(no): return no.is_visible_in_tree() == luz.get_parent().is_visible_in_tree() and not no.glow.is_empty() and caixa_de(no).get_center().distance_to(luz.global_position) < 0.9)
		confere("lâmpadas", acesa, "a luz de %s pisca sem lâmpada" % ponto(luz.global_position))
	quantas = 0
	for no in mundo.camera_mounts + mundo.research.mounts + mundo.basement.mounts: quantas += pendurada("câmeras", no)
	confere("câmeras", quantas == 9, "%d câmeras nas salas, esperadas 9" % quantas)
	for luz in mundo.find_children("*", "Light3D", true, false):
		var sala := sala_de(luz.global_position)
		if sala.is_empty(): continue
		var altura: float = luz.global_position.y - sala[1].y
		confere("luzes", altura < M.TETO - 0.02, "luz de %s em %s está a %.2f m, o forro a %.2f" % [sala[0], ponto(luz.global_position), altura, M.TETO])

# O topo da peça com a haste: passa do forro ou solta dele.
func pendurada(grupo: String, no: Node3D) -> int:
	var caixa := caixa_de(no)
	var sala := sala_de(caixa.get_center())
	if sala.is_empty(): return 0
	var topo: float = caixa.end.y - sala[1].y
	confere(grupo, topo < M.TETO + 0.03 and topo > M.TETO - 0.12, "a de %s em %s tem o topo a %.2f m, o forro a %.2f" % [sala[0], ponto(caixa.get_center()), topo, M.TETO])
	return 1

# -------------------------------------------------------------- portas
func portas() -> void:
	for id in mundo.doors:
		var porta: Node3D = mundo.doors[id]
		var medida: Vector2 = M.PORTA_ANTES if porta.glazed else M.PORTA
		# No sistema da porta, em metros do mundo.
		var escala := Transform3D(Basis.from_scale(porta.global_transform.basis.get_scale()), Vector3.ZERO)
		var folha := Art.mesh_bounds(porta.pivot, escala)
		confere("folhas", absf(folha.size.x - medida.x) < FOLGA_PORTA and absf(folha.end.y - medida.y) < FOLGA_PORTA and absf(folha.position.y) < FOLGA_PORTA,
			"%s tem folha de %.2f x %.2f m com a base a %.2f, esperado %.2f x %.2f" % [id, folha.size.x, folha.end.y, folha.position.y, medida.x, medida.y])
		var pega := Art.mesh_bounds(porta.handle, escala * porta.pivot.transform)
		confere("maçanetas", pega.position.z < -0.1 and pega.end.z > 0.05, "%s não tem maçaneta dos dois lados" % id)
		var macaneta := pega.get_center().y
		confere("maçanetas", macaneta > 1.0 and macaneta < 1.12, "%s tem a maçaneta a %.2f m, esperado 1.00 a 1.12" % [id, macaneta])
		var bloco: AABB = escala * porta.collider.transform * AABB(-porta.collider.shape.size / 2, porta.collider.shape.size)
		confere("colisão das portas", absf(bloco.size.x - medida.x) < FOLGA_PORTA and absf(bloco.end.y - medida.y) < FOLGA_PORTA and absf(bloco.get_center().x) < FOLGA_PORTA,
			"%s tem colisão de %.2f x %.2f m centrada em x %.2f, esperado %.2f x %.2f" % [id, bloco.size.x, bloco.end.y, bloco.get_center().x, medida.x, medida.y])
		if not porta.glazed: parede_em_volta(id, porta)

func parede_em_volta(id: String, porta: Node3D) -> void:
	var abertos: Array[String] = []
	for lugar in [Vector2(-0.62, 0.5), Vector2(-0.62, 1.5), Vector2(-0.62, 2.3), Vector2(0.62, 0.5), Vector2(0.62, 1.5), Vector2(0.62, 2.3), Vector2(0, 2.3)]:
		var g := porta.global_transform
		if toca(g * Vector3(lugar.x, lugar.y, 0.8), g * Vector3(lugar.x, lugar.y, -0.8), [porta.get_rid()]).is_empty(): abertos.append("(%.2f, %.1f)" % [lugar.x, lugar.y])
	confere("parede das portas", abertos.is_empty(), "%s tem buraco em volta da folha em %s" % [id, ", ".join(abertos)])

# O jogador (cápsula de 0,3 x 1,8) atravessa pelo meio, com a porta aberta: aberta,
# ela só perde a colisão da folha (door.gd), então basta tirá-la da conta.
func passagem() -> void:
	var pedido := PhysicsShapeQueryParameters3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.3
	capsula.height = 1.8
	pedido.shape = capsula
	pedido.collision_mask = 1
	for id in mundo.doors:
		if id in SEM_VAO: continue
		var porta: Node3D = mundo.doors[id]
		pedido.exclude = [game.player.get_rid(), porta.get_rid()]
		var barra := ""
		for passo in range(-6, 7):
			pedido.transform = Transform3D(Basis.IDENTITY, porta.global_transform * Vector3(0, 0.95, passo * 0.1))
			for achado in espaco.intersect_shape(pedido, 1): barra = "%s a %.1f m da porta" % [curto(achado.collider), passo * 0.1]
		confere("passagem", barra.is_empty(), "o jogador não passa por %s: %s" % [id, barra])

# ------------------------------------------------------------- mobília
func mesas() -> Array:
	var tampos: Array = []
	for no in modelos("metal_office_desk"):
		var caixa := caixa_de(no)
		var sala := sala_de(caixa.get_center())
		if sala.is_empty():
			confere("mesas", false, "a mesa em %s não está em sala nenhuma" % ponto(caixa.get_center()))
			continue
		tampos.append(caixa)
		var medida: float = M.BALCAO if sala[0] in SALAS_DE_BALCAO else M.MESA
		confere("mesas", absf(caixa.end.y - sala[1].y - medida) < 0.01 and absf(caixa.position.y - sala[1].y) < 0.02,
			"a de %s em %s vai de %.3f a %.3f m, esperado tampo a %.2f" % [sala[0], ponto(caixa.get_center()), caixa.position.y - sala[1].y, caixa.end.y - sala[1].y, medida])
	return tampos

func em_cima(tampos: Array) -> void:
	var torre: float = Art.mesh_bounds(game.computer, Transform3D.IDENTITY).position.y
	confere("objetos nas mesas", absf(torre) < 0.02, "o gabinete do computador da segurança está a %.3f m do chão" % torre)
	for id in SOBRE_MESA:
		var folga := folga_do_tampo(mundo.objects[id], tampos)
		confere("objetos nas mesas", absf(folga - SOBRE_MESA[id]) < 0.02, "%s está a %.3f m do tampo, esperado %.3f" % [id, folga, SOBRE_MESA[id]])

func folga_do_tampo(no: Node3D, tampos: Array) -> float:
	var caixa := caixa_de(no)
	# Escondido ou sem malha própria: vale a caixa de interação.
	if not caixa.has_volume():
		for filho in no.get_children():
			if filho is CollisionShape3D: caixa = filho.global_transform * AABB(-filho.shape.size / 2, filho.shape.size)
	var centro := caixa.get_center()
	for tampo in tampos:
		if sobre(tampo.grow(0.1), centro) and absf(caixa.position.y - tampo.end.y) < 0.7: return caixa.position.y - tampo.end.y
	return INF

# O que estava na mesa desceu com ela: cada peça pouco acima do tampo encosta nele
# ou em outra peça.
func no_ar(tampos: Array) -> void:
	for tampo in tampos:
		var topo: float = tampo.end.y
		var perto := malhas.filter(func(m): return sobre(tampo, m[1].get_center()) and m[1].position.y > topo - 0.03 and m[1].position.y < topo + 0.43)
		for m in perto:
			var base: float = m[1].position.y
			# Etiqueta em pé atrás do fusível fica a 8 cm.
			if base < topo + 0.1: continue
			var apoio := perto.any(func(o): return o[0] != m[0] and o[1].position.y < base and o[1].end.y > base - 0.03 and o[1].grow(0.02).intersects(m[1]))
			confere("no ar", apoio, "%s em %s está %.2f m acima do tampo, sem nada embaixo" % [curto(m[0]), ponto(m[1].get_center()), base - topo])

func cadeiras() -> void:
	for no in modelos("SchoolChair_01"):
		# As tombadas são do abandono.
		if no.global_transform.basis.y.normalized().y < 0.9: continue
		var caixa := caixa_de(no)
		var razao := deformacao(no)
		confere("cadeiras", absf(caixa.size.y - M.CADEIRA) < 0.01 and razao < 1.02, "a em %s tem %.2f m e escala %.2fx desigual, esperado %.2f m e 1.00x" % [ponto(caixa.get_center()), caixa.size.y, razao, M.CADEIRA])

# -------------------------------------------------------------- formas
func deformacao(no: Node3D) -> float:
	var e := no.global_transform.basis.get_scale().abs()
	return e[e.max_axis_index()] / maxf(e[e.min_axis_index()], 0.0001)

# Uma linha por modelo, com a pior peça.
func formas() -> void:
	var piores := {}
	for no in mundo.find_children("*", "Node3D", true, false):
		var arquivo: String = Formas.modelo(no)
		if not arquivo.get_extension() in ["gltf", "glb"]: continue
		var nome := arquivo.get_file().get_basename()
		var pior: Array = piores.get(nome, [0.0, no, 0])
		var razao := deformacao(no)
		piores[nome] = [maxf(razao, pior[0]), no if razao > pior[0] else pior[1], pior[2] + int(razao > DEFORMACAO)]
	for nome in piores:
		var limite: float = DEFORMADOS[nome][0] if DEFORMADOS.has(nome) else DEFORMACAO
		confere("deformados", piores[nome][0] <= limite, "%s esticado até %.2fx (%d peças acima de %.1fx), pior em %s" % [nome, piores[nome][0], piores[nome][2], DEFORMACAO, ponto(piores[nome][1].global_position)])

func extintores() -> void:
	var caixas := modelos("extinguisher").map(func(no): return caixa_de(no))
	confere("extintores", caixas.size() == EXTINTORES.size(), "%d extintores, eram %d" % [caixas.size(), EXTINTORES.size()])
	for antes in EXTINTORES:
		var igual := caixas.any(func(c): return c.position.distance_to(antes[0]) < 0.003 and c.size.distance_to(antes[1]) < 0.003)
		confere("extintores", igual, "o de %s, tamanho %s, mudou de lugar ou de tamanho" % [ponto(antes[0]), ponto(antes[1])])
