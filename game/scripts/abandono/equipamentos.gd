extends RefCounted
## Equipamentos, 3º andar. O material de filmagem que não estava montado ficou
## guardado no fundo; o chão que as câmeras olham ninguém pisou.

const AREAS := [Rect2(1.5, -14, 6.5, 11)]
const PRETO := Color(0.075, 0.08, 0.078)
const METAL := Color(0.30, 0.31, 0.29)

static func montar(k: RefCounted) -> void:
	estante_extra(k)
	malas(k)
	rolo(k, Vector3(6.95, 0, -8.55), 0.21)
	rolo(k, Vector3(3.85, 0, -13.35), 0.18)
	tripe_fechado(k, Vector3(1.88, 0, -12.3))
	umidade(k)

# Parede leste, antes das duas estantes que já existem.
static func estante_extra(k: RefCounted) -> void:
	k.movel("wooden_bookshelf_worn", Vector3(7.62, 0, -9.55), Vector3(1.05, 2.08, 0.55), -PI / 2, "EstanteExtra")
	k.objeto("cardboard_box_01", Vector3(7.58, 0.68, -9.7), Vector3(0.4, 0.3, 0.42), -PI / 2, "CaixaDeEquipamento")
	k.objeto("cardboard_box_01", Vector3(7.58, 1.29, -9.4), Vector3(0.42, 0.28, 0.4), -1.4, "CaixaDeCima")
	mala(k, Vector3(7.6, 0.11, -9.55), -PI / 2, Vector3(0.6, 0.24, 0.38))

static func malas(k: RefCounted) -> void:
	mala(k, Vector3(7.5, 0, -7.6), -PI / 2, Vector3(0.82, 0.3, 0.5))
	mala(k, Vector3(7.52, 0.3, -7.55), -PI / 2 + 0.12, Vector3(0.6, 0.22, 0.4))
	k.colisao(Vector3(7.5, 0.26, -7.6), Vector3(0.82, 0.52, 0.5), -PI / 2)
	mala(k, Vector3(4.75, 0, -13.5), 0.08, Vector3(0.75, 0.28, 0.46))
	k.colisao(Vector3(4.75, 0.14, -13.5), Vector3(0.75, 0.28, 0.46), 0.08)

# Mala rígida de câmera: a frente (fechos e alça) é o lado +z antes do giro.
static func mala(k: RefCounted, ponto: Vector3, giro: float, t: Vector3) -> void:
	var no: Node3D = k.grupo("Mala", ponto, giro)
	k.bloco(Vector3(0, t.y / 2, 0), t, PRETO, 0.035, null, no)
	k.bloco(Vector3(0, t.y * 0.66, 0), Vector3(t.x + 0.008, 0.012, t.z + 0.008), METAL, 0.0, null, no)
	for lado in [-0.3, 0.3]:
		k.bloco(Vector3(t.x * lado, t.y * 0.66, t.z / 2 + 0.012), Vector3(0.05, 0.07, 0.016), METAL, 0.004, null, no)
	k.bloco(Vector3(0, t.y * 0.45, t.z / 2 + 0.028), Vector3(t.x * 0.28, 0.028, 0.028), PRETO, 0.008, null, no)

# Cabo enrolado no chão, com a ponta solta.
static func rolo(k: RefCounted, centro: Vector3, raio: float) -> void:
	var pontos: Array = []
	for i in 49:
		var a := i * TAU / 16.0
		var r := raio - 0.012 * (i % 5)
		pontos.append(centro + Vector3(cos(a) * r, 0.014 + i * 0.0008, sin(a) * r))
	pontos.append(centro + Vector3(raio + 0.12, 0.012, 0.1))
	pontos.append(centro + Vector3(raio + 0.2, 0.012, 0.3))
	k.fio(pontos, 0.011)

# Em pé, encostado na parede oeste: três pernas juntas e a cabeça em cima.
static func tripe_fechado(k: RefCounted, pe: Vector3) -> void:
	var topo := pe + Vector3(-0.22, 1.25, 0)
	for desvio in [Vector3(0.11, 0, 0), Vector3(-0.03, 0, 0.1), Vector3(-0.03, 0, -0.1)]:
		k.fio([pe + desvio, topo + desvio * 0.2], 0.018, PRETO)
	var no: Node3D = k.grupo("CabecaDoTripe", topo)
	k.bloco(Vector3(0, 0.02, 0), Vector3(0.09, 0.09, 0.09), PRETO, 0.012, null, no)
	k.bloco(Vector3(0, 0.08, 0), Vector3(0.11, 0.025, 0.08), METAL, 0.004, null, no)
	k.pecas.pop_back()  # a cabeça se apoia nas pernas, que são fio e não contam como apoio

static func umidade(k: RefCounted) -> void:
	k.mofo(Vector3(2.4, 2.55, -13.9), Vector2(2.0, 1.4), Vector3(0, 0, 1))
	k.mofo(Vector3(1.6, 2.65, -13.0), Vector2(1.6, 1.0), Vector3(1, 0, 0))
	k.trinca(Vector3(1.6, 1.8, -8.0), Vector2(1.5, 1.5), Vector3(1, 0, 0))
