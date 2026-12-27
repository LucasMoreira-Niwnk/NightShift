extends RefCounted
## Copa. Ninguém voltou para lavar a louça: pratos na cuba, café ressecado na
## jarra, geladeira entreaberta e o garrafão vazio no chão.

const AREAS := [Rect2(2, -2, 6, 6)]
const BRANCO := Color(0.55, 0.54, 0.46)
const ENCARDIDO := Color(0.38, 0.34, 0.22)
const ARMARIO := Color(0.33, 0.35, 0.30)
const INOX := Color(0.36, 0.38, 0.37)
const ESCURO := Color(0.045, 0.045, 0.04)
const BORRA := Color(0.09, 0.05, 0.025)

static func montar(k: RefCounted) -> void:
	pia(k)
	geladeira(k)
	abandono_no_chao(k)
	umidade(k)

static func liso(cor: Color, rugoso: float, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = rugoso
	m.metallic = metal
	return m

# Parede sul, a oeste da mesa. No sistema dela, z cresce para a frente (norte).
static func pia(k: RefCounted) -> void:
	var no: Node3D = k.grupo("PiaDaCopa", Vector3(4.1, 0, 3.9), PI)
	var inox := liso(INOX, 0.35, 0.6)
	# tampo em quatro partes em volta da cuba (x -0.3..0.3, z 0.1..0.48)
	k.bloco(Vector3(-0.625, 0.88, 0.29), Vector3(0.65, 0.04, 0.58), INOX, 0.006, inox, no)
	k.bloco(Vector3(0.625, 0.88, 0.29), Vector3(0.65, 0.04, 0.58), INOX, 0.006, inox, no)
	k.bloco(Vector3(0, 0.88, 0.05), Vector3(0.6, 0.04, 0.1), INOX, 0.0, inox, no)
	k.bloco(Vector3(0, 0.88, 0.53), Vector3(0.6, 0.04, 0.1), INOX, 0.0, inox, no)
	k.bloco(Vector3(0, 0.745, 0.29), Vector3(0.6, 0.01, 0.38), INOX.darkened(0.45), 0.0, null, no)
	for z in [0.103, 0.477]: k.bloco(Vector3(0, 0.805, z), Vector3(0.6, 0.11, 0.006), INOX, 0.0, inox, no)
	for x in [-0.297, 0.297]: k.bloco(Vector3(x, 0.805, 0.29), Vector3(0.006, 0.11, 0.38), INOX, 0.0, inox, no)
	k.bloco(Vector3(0, 0.99, 0.012), Vector3(1.9, 0.18, 0.024), BRANCO.darkened(0.2), 0.004, null, no)
	k.cilindro(Vector3(0, 1.01, 0.055), 0.018, 0.22, INOX, -1.0, no).material_override = inox
	k.bloco(Vector3(0, 1.12, 0.13), Vector3(0.03, 0.028, 0.18), INOX, 0.008, inox, no)
	k.bloco(Vector3(0, 1.098, 0.21), Vector3(0.026, 0.03, 0.026), INOX, 0.006, inox, no)
	armario(k, no)
	louca_na_cuba(k, no)
	microondas(k, no, Vector3(0.66, 0.9, 0.25))
	cafeteira(k, no, Vector3(-0.72, 0.9, 0.24))
	caneca(k, no, Vector3(-0.45, 0.9, 0.4), Color(0.30, 0.10, 0.07))
	caneca(k, no, Vector3(0.36, 0.9, 0.46), BRANCO)
	k.colisao(Vector3(4.1, 0.46, 3.61), Vector3(1.9, 0.92, 0.58), 0.0, no)

static func armario(k: RefCounted, no: Node3D) -> void:
	k.bloco(Vector3(0, 0.05, 0.25), Vector3(1.86, 0.1, 0.46), ESCURO, 0.0, null, no)
	k.bloco(Vector3(0, 0.42, 0.04), Vector3(1.86, 0.64, 0.02), ESCURO, 0.0, null, no)
	k.bloco(Vector3(0, 0.11, 0.29), Vector3(1.86, 0.02, 0.52), ARMARIO.darkened(0.4), 0.0, null, no)
	for x in [-0.92, -0.46, 0.0, 0.92]: k.bloco(Vector3(x, 0.48, 0.29), Vector3(0.022, 0.76, 0.52), ARMARIO.darkened(0.2), 0.0, null, no)
	for x in [-0.69, 0.23, 0.69]: porta(k, no, Vector3(x, 0.48, 0.56))
	# a porta embaixo da cuba ficou aberta
	var dobradica := Node3D.new()
	no.add_child(dobradica)
	dobradica.position = Vector3(-0.46, 0.48, 0.56)
	dobradica.rotation.y = -1.25
	porta(k, dobradica, Vector3(0.23, 0, 0))
	k.cilindro(Vector3(-0.1, 0.45, 0.2), 0.028, 0.56, INOX.darkened(0.35), -1.0, no)

static func porta(k: RefCounted, no: Node3D, onde: Vector3) -> void:
	k.bloco(onde, Vector3(0.45, 0.74, 0.022), ARMARIO, 0.006, liso(ARMARIO, 0.7), no)
	k.bloco(onde + Vector3(0, 0.28, 0.022), Vector3(0.12, 0.018, 0.022), INOX, 0.006, null, no)

static func louca_na_cuba(k: RefCounted, no: Node3D) -> void:
	for i in 4:
		var prato: MeshInstance3D = k.cilindro(Vector3(-0.1 + i * 0.012, 0.758 + i * 0.022, 0.29 - i * 0.008), 0.125, 0.014, BRANCO.darkened(i * 0.05), 0.135, no)
		prato.rotation.z = 0.04 * i
		k.cilindro(prato.position + Vector3(0, 0.008, 0), 0.07, 0.002, ENCARDIDO.darkened(0.3), -1.0, no)
	caneca(k, no, Vector3(0.17, 0.75, 0.25), Color(0.10, 0.17, 0.27))
	var talher: MeshInstance3D = k.bloco(Vector3(0.14, 0.86, 0.38), Vector3(0.016, 0.22, 0.006), INOX, 0.0, null, no)
	talher.rotation.z = -0.7

static func caneca(k: RefCounted, no: Node3D, pe: Vector3, cor: Color) -> void:
	k.cilindro(pe + Vector3(0, 0.05, 0), 0.042, 0.1, cor, -1.0, no)
	k.cilindro(pe + Vector3(0, 0.1005, 0), 0.034, 0.002, BORRA, -1.0, no)
	for y in [0.028, 0.076]: k.bloco(pe + Vector3(0.052, y, 0), Vector3(0.028, 0.012, 0.014), cor, 0.0, null, no)
	k.bloco(pe + Vector3(0.068, 0.052, 0), Vector3(0.012, 0.06, 0.014), cor, 0.0, null, no)

static func microondas(k: RefCounted, no: Node3D, pe: Vector3) -> void:
	k.bloco(pe + Vector3(0, 0.155, 0), Vector3(0.5, 0.29, 0.36), BRANCO, 0.015, liso(BRANCO, 0.5), no)
	k.bloco(pe + Vector3(0.062, 0.155, 0.182), Vector3(0.31, 0.21, 0.006), ESCURO, 0.0, liso(ESCURO, 0.25), no)
	k.bloco(pe + Vector3(-0.108, 0.155, 0.195), Vector3(0.018, 0.2, 0.025), INOX, 0.006, null, no)
	k.bloco(pe + Vector3(-0.18, 0.23, 0.182), Vector3(0.09, 0.035, 0.005), Color(0.06, 0.09, 0.06), 0.0, null, no)
	for i in 3:
		for j in 3: k.bloco(pe + Vector3(-0.21 + i * 0.03, 0.16 - j * 0.035, 0.182), Vector3(0.022, 0.022, 0.006), INOX.darkened(0.2), 0.0, null, no)

static func cafeteira(k: RefCounted, no: Node3D, pe: Vector3) -> void:
	var preto := Color(0.07, 0.07, 0.065)
	k.bloco(pe + Vector3(0, 0.025, 0.02), Vector3(0.21, 0.05, 0.24), preto, 0.012, null, no)
	k.bloco(pe + Vector3(0, 0.18, -0.07), Vector3(0.2, 0.28, 0.07), preto, 0.012, null, no)
	k.bloco(pe + Vector3(0, 0.31, 0.02), Vector3(0.21, 0.08, 0.23), preto, 0.02, null, no)
	var vidro := liso(Color(0.32, 0.30, 0.22, 0.4), 0.1)
	vidro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	k.cilindro(pe + Vector3(0, 0.125, 0.05), 0.072, 0.15, BRANCO, 0.06, no).material_override = vidro
	k.cilindro(pe + Vector3(0, 0.068, 0.05), 0.068, 0.035, BORRA, -1.0, no)
	k.cilindro(pe + Vector3(0, 0.207, 0.05), 0.064, 0.016, preto, -1.0, no)
	k.bloco(pe + Vector3(0.09, 0.13, 0.05), Vector3(0.022, 0.13, 0.025), preto, 0.008, null, no)

# Na parede norte, entre o banco e o gaveteiro. Porta presa à direita, entreaberta.
static func geladeira(k: RefCounted) -> void:
	var no: Node3D = k.grupo("Geladeira", Vector3(5.44, 0, -1.9))
	var esmalte := liso(BRANCO, 0.4)
	var dentro := liso(Color(0.075, 0.08, 0.07), 0.8)
	for x in [-0.29, 0.29]: k.bloco(Vector3(x, 0.79, 0.28), Vector3(0.04, 1.5, 0.54), BRANCO, 0.012, esmalte, no)
	k.bloco(Vector3(0, 1.52, 0.28), Vector3(0.62, 0.06, 0.54), BRANCO, 0.016, esmalte, no)
	k.bloco(Vector3(0, 0.09, 0.28), Vector3(0.62, 0.12, 0.54), BRANCO, 0.012, esmalte, no)
	k.bloco(Vector3(0, 0.82, 0.03), Vector3(0.55, 1.36, 0.02), ESCURO, 0.0, dentro, no)
	for y in [0.48, 0.82, 1.14]: k.bloco(Vector3(0, y, 0.28), Vector3(0.54, 0.012, 0.46), INOX, 0.0, dentro, no)
	for x in [-0.24, 0.24]: k.bloco(Vector3(x, 0.015, 0.45), Vector3(0.06, 0.03, 0.06), ESCURO, 0.0, null, no)
	var porta := Node3D.new()
	no.add_child(porta)
	porta.position = Vector3(0.31, 0, 0.555)
	porta.rotation.y = 0.45
	k.bloco(Vector3(-0.31, 0.795, 0.035), Vector3(0.62, 1.5, 0.06), BRANCO, 0.022, esmalte, porta)
	k.bloco(Vector3(-0.31, 0.795, 0.0), Vector3(0.58, 1.45, 0.014), Color(0.13, 0.13, 0.11), 0.0, null, porta)
	k.bloco(Vector3(-0.56, 1.02, 0.095), Vector3(0.035, 0.34, 0.03), INOX, 0.012, liso(INOX, 0.3, 0.6), porta)
	for y in [0.88, 1.16]: k.bloco(Vector3(-0.56, y, 0.07), Vector3(0.03, 0.03, 0.04), INOX, 0.0, null, porta)
	# sujeira de mão em volta do puxador e escorrido embaixo
	k.bloco(Vector3(-0.49, 1.0, 0.0655), Vector3(0.1, 0.3, 0.002), ENCARDIDO, 0.0, null, porta)
	k.bloco(Vector3(-0.31, 0.11, 0.0655), Vector3(0.56, 0.09, 0.002), ENCARDIDO, 0.0, null, porta)
	k.colisao(Vector3(5.44, 0.78, -1.6), Vector3(0.62, 1.55, 0.62), 0.0, no)

static func abandono_no_chao(k: RefCounted) -> void:
	k.tombado("SchoolChair_01", Vector3(4.55, 0, -0.35), Vector3(0.56, 0.92, 0.66), Vector3(-PI / 2, 0, 0), -0.6, "CadeiraCaida")
	garrafao(k, Vector3(3.15, 0, 2.6), 0.9)

# Garrafão de 20 L vazio, deitado; o gargalo aponta para o z local.
static func garrafao(k: RefCounted, ponto: Vector3, giro: float) -> void:
	var no: Node3D = k.grupo("Garrafao", ponto, giro)
	var plastico := liso(Color(0.16, 0.30, 0.42, 0.55), 0.15)
	plastico.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var partes := [[-0.06, 0.135, 0.135, 0.34], [-0.13, 0.142, 0.142, 0.02], [0.0, 0.142, 0.142, 0.02], [0.15, 0.135, 0.04, 0.08], [0.215, 0.034, 0.034, 0.05], [0.25, 0.04, 0.04, 0.025]]
	for p in partes:
		var c: MeshInstance3D = k.cilindro(Vector3(0, 0.142, p[0]), p[1], p[3], INOX, p[2], no)
		c.rotation.x = PI / 2
		c.material_override = plastico
	k.colisao(ponto + Vector3(0, 0.14, 0), Vector3(0.3, 0.28, 0.46), giro, no)

static func umidade(k: RefCounted) -> void:
	k.mofo(1, Vector3(5.45, 2.15, -1.9), Vector2(2.2, 1.9), Vector3(0, 0, 1))
	k.mofo(2, Vector3(5.2, 2.7, -1.9), Vector2(1.6, 1.1), Vector3(0, 0, 1))
	# o aviso da parede sul (x 4.0..4.4, y 1.39..1.91) fica limpo
	k.mofo(2, Vector3(3.45, 2.45, 3.9), Vector2(1.9, 1.3), Vector3(0, 0, -1))
	k.mofo(1, Vector3(4.95, 2.05, 3.9), Vector2(1.5, 1.4), Vector3(0, 0, -1))
	k.infiltracao(2, Vector3(4.3, 3.0, 3.1), Vector2(2.4, 2.2))
	k.infiltracao(1, Vector3(5.6, 3.0, -1.2), Vector2(2.0, 1.8))
	k.reboco(2, Vector3(2.9, 1.5, 3.9), Vector2(1.5, 1.4), Vector3(0, 0, -1))
