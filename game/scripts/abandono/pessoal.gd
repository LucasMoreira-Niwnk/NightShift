extends RefCounted
## Sala do pessoal, onde os vigias se trocavam e descansavam. Um esvaziou o
## armário às pressas e derrubou a cadeira; o resto ficou na caixa e no banco.

const AREAS := [Rect2(1.6, 5, 6.4, 5)]
const ACO := Color(0.27, 0.32, 0.30)
const PORTA := Color(0.30, 0.36, 0.33)
const ESCURO := Color(0.07, 0.08, 0.075)
const FARDA := Color(0.10, 0.14, 0.22)
const PANO := Color(0.34, 0.32, 0.26)

static func montar(k: RefCounted) -> void:
	armario(k, Vector3(5.55, 0, 5.32))
	k.movel("kenney/coatRackStanding", Vector3(2.75, 0, 5.4), Vector3(0.45, 1.7, 0.45), 0.3, "Cabide")
	caixa_de_roupa(k, Vector3(6.6, 0, 5.55))
	dobrado(k, Vector3(4.25, 0.62, 5.47))
	k.tombado("SchoolChair_01", Vector3(3.75, 0, 8.65), Vector3(0.56, 0.92, 0.66), Vector3(0, 0, PI / 2), 0.5, "CadeiraCaida")
	k.papeis(Vector3(6.9, 0, 8.2), 0.6, 9, AREAS[0])
	umidade(k)

# Armário de vestiário de quatro portas; a terceira ficou aberta, sem nada.
static func armario(k: RefCounted, ponto: Vector3) -> void:
	var no: Node3D = k.grupo("Armario", ponto)
	k.bloco(Vector3(0, 0.95, -0.21), Vector3(1.2, 1.70, 0.02), ESCURO, 0.0, null, no)
	for i in 5:
		k.bloco(Vector3(-0.59 + i * 0.295, 0.95, 0), Vector3(0.02, 1.70, 0.44), ACO, 0.0, null, no)
	for y in [0.10, 1.80]:
		k.bloco(Vector3(0, y, 0), Vector3(1.2, 0.03, 0.45), ACO, 0.0, null, no)
	for lado in [-1.0, 1.0]:
		k.bloco(Vector3(lado * 0.56, 0.043, 0), Vector3(0.05, 0.085, 0.40), ESCURO, 0.0, null, no)
	for i in [0, 1, 3]:
		porta_de_armario(k, no, Vector3(-0.59 + i * 0.295, 0.95, 0.225), 0.0)
	porta_de_armario(k, no, Vector3(0.0, 0.95, 0.225), -1.9)
	k.bloco(Vector3(0.147, 1.52, 0), Vector3(0.27, 0.018, 0.42), ACO, 0.0, null, no)
	k.fio([ponto + Vector3(0.04, 1.44, 0), ponto + Vector3(0.25, 1.44, 0)], 0.006, METAL())
	k.colisao(ponto + Vector3(0, 0.91, 0), Vector3(1.2, 1.82, 0.45), 0.0, no)

static func METAL() -> Color:
	return Color(0.34, 0.35, 0.33)

# `dobradica`: borda esquerda da porta. Ângulo negativo abre para fora.
static func porta_de_armario(k: RefCounted, pai: Node3D, dobradica: Vector3, abertura: float) -> void:
	var no := Node3D.new()
	pai.add_child(no)
	no.position = dobradica
	no.rotation.y = abertura
	k.bloco(Vector3(0.147, 0, 0), Vector3(0.28, 1.66, 0.016), PORTA, 0.004, null, no)
	for y in [0.66, 0.61, 0.56, -0.56, -0.61, -0.66]:
		k.bloco(Vector3(0.147, y, 0.010), Vector3(0.17, 0.014, 0.004), ESCURO, 0.0, null, no)
	k.bloco(Vector3(0.245, 0.02, 0.018), Vector3(0.022, 0.10, 0.02), METAL(), 0.004, null, no)

static func caixa_de_roupa(k: RefCounted, ponto: Vector3) -> void:
	k.movel("cardboard_box_01", ponto, Vector3(0.56, 0.36, 0.44), -0.15, "CaixaDeRoupa")
	var no: Node3D = k.grupo("Roupa", ponto + Vector3(0, 0.335, 0), -0.15)
	k.bloco(Vector3(-0.05, 0.035, 0), Vector3(0.36, 0.07, 0.30), PANO, 0.03, null, no)
	var farda: MeshInstance3D = k.bloco(Vector3(0.08, 0.085, 0.02), Vector3(0.30, 0.055, 0.32), FARDA, 0.025, null, no)
	farda.rotation = Vector3(0.05, 0.4, -0.08)

# Toalha e camisa dobradas, esquecidas no banco.
static func dobrado(k: RefCounted, ponto: Vector3) -> void:
	var no: Node3D = k.grupo("Dobrado", ponto, 0.2)
	k.bloco(Vector3(0, 0.025, 0), Vector3(0.34, 0.05, 0.26), PANO, 0.02, null, no)
	k.bloco(Vector3(0.02, 0.07, 0), Vector3(0.28, 0.04, 0.22), FARDA, 0.018, null, no)

static func umidade(k: RefCounted) -> void:
	k.reboco(2, Vector3(1.7, 1.85, 9.2), Vector2(1.7, 1.6), Vector3(1, 0, 0))
	k.lascas(Vector3(1.95, 0, 9.2), 0.45, 24, AREAS[0])
	k.mofo(1, Vector3(1.7, 2.6, 9.45), Vector2(1.6, 1.2), Vector3(1, 0, 0))
	k.mofo(2, Vector3(7.9, 2.55, 9.35), Vector2(1.7, 1.3), Vector3(-1, 0, 0))
	k.infiltracao(1, Vector3(7.0, 3.0, 9.0), Vector2(2.2, 2.0))
