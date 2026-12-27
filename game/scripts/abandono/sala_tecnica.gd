extends RefCounted
## Sala técnica. A manutenção parou no meio do conserto do duto: a escada ficou
## encostada embaixo dele, as ferramentas na bancada e o fio ainda enrolado.

const AREAS := [Rect2(-8, -14, 6, 8)]
const MADEIRA := Color(0.29, 0.21, 0.13)
const FERRO := Color(0.17, 0.18, 0.17)
const ACO := Color(0.40, 0.41, 0.39)
const ZINCO := Color(0.37, 0.40, 0.39)
const VERMELHO := Color(0.36, 0.08, 0.05)
const AMARELO := Color(0.48, 0.35, 0.06)

static func montar(k: RefCounted) -> void:
	bancada(k)
	escada(k, Vector3(-3.75, 0, -6.66))
	duto_solto(k)
	material_largado(k)
	estante_de_pecas(k)
	umidade(k)

# Encostada na parede leste, ao sul da porta. No sistema dela, z cresce para a frente.
static func bancada(k: RefCounted) -> void:
	var no: Node3D = k.grupo("Bancada", Vector3(-2.11, 0, -7.6), -PI / 2)
	for i in 3: k.bloco(Vector3(0, 0.875, 0.11 + i * 0.2), Vector3(1.8, 0.05, 0.192), MADEIRA.darkened(i * 0.09), 0.006, null, no)
	for x in [-0.84, 0.84]:
		for z in [0.07, 0.53]: k.bloco(Vector3(x, 0.425, z), Vector3(0.055, 0.85, 0.055), FERRO, 0.0, null, no)
		k.bloco(Vector3(x, 0.22, 0.3), Vector3(0.04, 0.04, 0.46), FERRO, 0.0, null, no)
	k.bloco(Vector3(0, 0.25, 0.3), Vector3(1.68, 0.025, 0.46), MADEIRA.darkened(0.25), 0.0, null, no)
	k.colisao(Vector3(-2.41, 0.46, -7.6), Vector3(0.6, 0.92, 1.8), 0.0, no)
	morsa(k, no, Vector3(0.66, 0.9, 0.47))
	chave_inglesa(k, no, Vector3(0.22, 0.91, 0.38), 0.5)
	chave_de_fenda(k, no, Vector3(0.02, 0.916, 0.22), -0.3)
	alicate(k, no, Vector3(-0.18, 0.912, 0.42), 2.6)
	caixa_de_ferramentas(k, no, Vector3(-0.58, 0.9, 0.24))
	k.objeto("cardboard_box_01", Vector3(-2.4, 0.263, -8.0), Vector3(0.42, 0.3, 0.4), 0.15)

static func peca(no: Node3D, onde: Vector3, giro: float) -> Node3D:
	var filho := Node3D.new()
	no.add_child(filho)
	filho.position = onde
	filho.rotation.y = giro
	return filho

static func morsa(k: RefCounted, pai: Node3D, onde: Vector3) -> void:
	var no := peca(pai, onde, 0.0)
	var cor := Color(0.12, 0.19, 0.24)
	k.bloco(Vector3(0, 0.025, 0), Vector3(0.14, 0.05, 0.18), cor, 0.012, null, no)
	for z in [0.02, 0.1]:
		k.bloco(Vector3(0, 0.09, z), Vector3(0.15, 0.09, 0.04), cor, 0.008, null, no)
		k.bloco(Vector3(0, 0.145, z), Vector3(0.15, 0.022, 0.035), ACO, 0.0, null, no)
	deitado(k, no, Vector3(0, 0.08, 0.17), 0.018, 0.12, ACO)
	var alavanca: MeshInstance3D = k.cilindro(Vector3(0, 0.08, 0.23), 0.008, 0.2, ACO, -1.0, no)
	alavanca.rotation.z = 1.2

# Cilindro deitado ao longo do z local.
static func deitado(k: RefCounted, no: Node3D, onde: Vector3, raio: float, comprimento: float, cor: Color) -> void:
	var c: MeshInstance3D = k.cilindro(onde, raio, comprimento, cor, -1.0, no)
	c.rotation.x = PI / 2

static func chave_inglesa(k: RefCounted, pai: Node3D, onde: Vector3, giro: float) -> void:
	var no := peca(pai, onde, giro)
	k.bloco(Vector3(0, 0, 0), Vector3(0.042, 0.016, 0.27), ACO, 0.006, null, no)
	k.bloco(Vector3(0.008, 0, 0.155), Vector3(0.1, 0.018, 0.055), ACO, 0.008, null, no)
	k.bloco(Vector3(-0.028, 0, 0.21), Vector3(0.028, 0.018, 0.065), ACO, 0.008, null, no)
	k.bloco(Vector3(0.04, 0, 0.205), Vector3(0.028, 0.018, 0.055), ACO, 0.008, null, no)

static func chave_de_fenda(k: RefCounted, pai: Node3D, onde: Vector3, giro: float) -> void:
	var no := peca(pai, onde, giro)
	deitado(k, no, Vector3(0, 0, -0.07), 0.022, 0.12, AMARELO)
	deitado(k, no, Vector3(0, 0, 0.08), 0.008, 0.18, ACO)

static func alicate(k: RefCounted, pai: Node3D, onde: Vector3, giro: float) -> void:
	var no := peca(pai, onde, giro)
	for lado in [-1.0, 1.0]:
		var cabo: MeshInstance3D = k.bloco(Vector3(lado * 0.028, 0, -0.075), Vector3(0.024, 0.022, 0.14), VERMELHO, 0.009, null, no)
		cabo.rotation.y = lado * 0.22
		var bico: MeshInstance3D = k.bloco(Vector3(lado * 0.012, 0, 0.05), Vector3(0.018, 0.018, 0.085), FERRO, 0.0, null, no)
		bico.rotation.y = -lado * 0.1
	k.cilindro(Vector3(0, 0.004, 0.005), 0.022, 0.024, ACO, -1.0, no)

static func caixa_de_ferramentas(k: RefCounted, pai: Node3D, onde: Vector3) -> void:
	var no := peca(pai, onde, 0.12)
	k.bloco(Vector3(0, 0.01, 0), Vector3(0.48, 0.02, 0.22), VERMELHO.darkened(0.4), 0.0, null, no)
	for z in [-0.11, 0.11]: k.bloco(Vector3(0, 0.08, z), Vector3(0.48, 0.16, 0.012), VERMELHO, 0.0, null, no)
	for x in [-0.234, 0.234]: k.bloco(Vector3(x, 0.08, 0), Vector3(0.012, 0.16, 0.22), VERMELHO, 0.0, null, no)
	var tampa := peca(no, Vector3(0, 0.16, -0.11), 0.0)
	tampa.rotation.x = -1.85
	k.bloco(Vector3(0, 0.02, 0.11), Vector3(0.48, 0.04, 0.22), VERMELHO, 0.012, null, tampa)
	for i in 4:
		var cabo: MeshInstance3D = k.cilindro(Vector3(-0.15 + i * 0.1, 0.135, 0.01), 0.014, 0.16, ACO if i % 2 == 0 else AMARELO, -1.0, no)
		cabo.rotation = Vector3(PI / 2, 0.25 - i * 0.14, 0)

# Fechada e encostada na parede sul, logo abaixo da ponta solta do duto.
static func escada(k: RefCounted, pe: Vector3) -> void:
	var no: Node3D = k.grupo("Escada", pe)
	var corpo := peca(no, Vector3(0, 0.02, 0), 0.0)
	corpo.rotation.x = 0.26
	for x in [-0.23, 0.23]:
		k.bloco(Vector3(x, 0.9, 0), Vector3(0.035, 1.8, 0.075), ACO, 0.006, null, corpo)
		k.bloco(Vector3(x, 0.9, 0.085), Vector3(0.03, 1.76, 0.035), ACO.darkened(0.2), 0.0, null, corpo)
		k.bloco(Vector3(x, 0.02, 0), Vector3(0.05, 0.05, 0.09), FERRO, 0.0, null, corpo)
	for i in 5: k.bloco(Vector3(0, 0.3 + i * 0.29, -0.005), Vector3(0.44, 0.025, 0.085), ZINCO, 0.0, null, corpo)
	k.bloco(Vector3(0, 1.8, 0.04), Vector3(0.53, 0.06, 0.15), VERMELHO, 0.012, null, corpo)
	k.colisao(pe + Vector3(0, 0.9, 0.24), Vector3(0.54, 1.8, 0.56), 0.0, no)

# Calha no alto da parede sul; o último trecho perdeu o suporte e caiu.
static func duto_solto(k: RefCounted) -> void:
	var no := Node3D.new()
	no.name = "Duto"
	k.raiz.add_child(no)
	trecho(k, no, Vector3(-7.9, 2.78, -6.26), Vector3(-4.7, 2.78, -6.26))
	trecho(k, no, Vector3(-4.6, 2.74, -6.27), Vector3(-3.0, 2.14, -6.3))
	for x in [-7.1, -5.3]: k.bloco(Vector3(x, 2.9, -6.26), Vector3(0.04, 0.2, 0.34), FERRO, 0.0, null, no)
	k.bloco(Vector3(-3.25, 2.93, -6.22), Vector3(0.04, 0.14, 0.04), FERRO, 0.0, null, no)
	k.fio([Vector3(-4.75, 2.72, -6.3), Vector3(-4.35, 2.2, -6.2), Vector3(-4.3, 1.7, -6.16), Vector3(-4.42, 1.35, -6.18)], 0.01)
	k.fio([Vector3(-3.05, 2.1, -6.3), Vector3(-2.9, 1.8, -6.32), Vector3(-2.98, 1.55, -6.3)], 0.008)

static func trecho(k: RefCounted, pai: Node3D, a: Vector3, b: Vector3) -> void:
	var no := peca(pai, (a + b) / 2, 0.0)
	var d := b - a
	no.rotation.z = atan2(d.y, d.x)
	var c := d.length()
	k.bloco(Vector3.ZERO, Vector3(c, 0.2, 0.3), ZINCO, 0.008, null, no)
	for x in [-c / 2 + 0.02, 0.0, c / 2 - 0.02]: k.bloco(Vector3(x, 0, 0), Vector3(0.035, 0.225, 0.325), ZINCO.darkened(0.3), 0.0, null, no)
	k.bloco(Vector3(c / 2 + 0.002, 0, 0), Vector3(0.004, 0.16, 0.26), Color(0.03, 0.03, 0.03), 0.0, null, no)

static func material_largado(k: RefCounted) -> void:
	rolo(k, Vector3(-3.0, 0, -7.0), 0.17, Color(0.30, 0.05, 0.04))
	rolo(k, Vector3(-4.55, 0, -6.55), 0.21, Color(0.035, 0.04, 0.04))
	rolo(k, Vector3(-4.42, 0.03, -6.6), 0.18, Color(0.05, 0.09, 0.2))
	# eletroduto solto e a sobra cortada dele
	k.fio([Vector3(-5.2, 0.022, -7.05), Vector3(-3.55, 0.022, -7.45)], 0.018, ACO)
	k.fio([Vector3(-3.4, 0.022, -7.15), Vector3(-3.05, 0.022, -7.55)], 0.018, ACO)
	k.fio([Vector3(-4.55, 0.012, -6.76), Vector3(-4.9, 0.012, -7.3), Vector3(-4.6, 0.012, -7.75), Vector3(-4.05, 0.012, -7.7)], 0.008)

static func rolo(k: RefCounted, centro: Vector3, raio: float, cor: Color) -> void:
	var pontos := []
	for i in 61:
		var a := i * TAU / 15.0
		var r := raio - 0.012 * (i / 15)
		pontos.append(centro + Vector3(cos(a) * r, 0.012 + i * 0.0009, sin(a) * r))
	k.fio(pontos, 0.009, cor)

static func estante_de_pecas(k: RefCounted) -> void:
	k.movel("wooden_bookshelf_worn", Vector3(-2.4, 0, -12.2), Vector3(1.05, 2.08, 0.55), -PI / 2, "EstanteDePecas")
	k.objeto("cardboard_box_01", Vector3(-2.4, 2.08, -12.35), Vector3(0.5, 0.3, 0.42), PI / 2 + 0.12)
	k.movel("cardboard_box_01", Vector3(-2.5, 0, -11.35), Vector3(0.45, 0.36, 0.5), 0.3, "CaixaAoLado")

static func umidade(k: RefCounted) -> void:
	k.infiltracao(1, Vector3(-3.4, 3.0, -7.4), Vector2(2.8, 2.6))
	k.infiltracao(2, Vector3(-6.6, 3.0, -12.8), Vector2(2.2, 2.0))
	k.mofo(1, Vector3(-2.1, 2.4, -7.0), Vector2(2.2, 1.7), Vector3(-1, 0, 0))
	k.mofo(2, Vector3(-3.0, 2.3, -6.1), Vector2(1.8, 1.6), Vector3(0, 0, -1))
	k.reboco(2, Vector3(-5.5, 1.9, -6.1), Vector2(1.6, 1.4), Vector3(0, 0, -1))
	k.mofo(1, Vector3(-7.2, 2.55, -13.9), Vector2(1.8, 1.3), Vector3(0, 0, 1))
	k.reboco(1, Vector3(-2.1, 2.0, -13.2), Vector2(1.6, 1.5), Vector3(-1, 0, 0))
	k.lascas(Vector3(-2.35, 0, -13.2), 0.45, 18, AREAS[0])
	k.lascas(Vector3(-5.5, 0, -6.35), 0.4, 14, AREAS[0])
