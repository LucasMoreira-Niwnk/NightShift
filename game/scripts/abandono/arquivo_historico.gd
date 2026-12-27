extends RefCounted
## Arquivo histórico, 3º andar. Fitas e registros saíram às pressas: sobraram
## caixas reviradas, fitas pelo chão e uma estante vazia com a marca no pó.

const AREAS := [Rect2(-8, -14, 6.5, 9)]
const FITA := Vector3(0.19, 0.025, 0.10)
const PAPELAO := Color(0.34, 0.26, 0.16)

static func montar(k: RefCounted) -> void:
	k.movel("SchoolChair_01", Vector3(-4.05, 0, -7.55), Vector3(0.56, 0.92, 0.66), PI + 0.45, "CadeiraDoDvr")
	estante_esvaziada(k)
	caixas_reviradas(k)
	fitas(k)
	umidade(k)

static func estante_esvaziada(k: RefCounted) -> void:
	k.movel("wooden_bookshelf_worn", Vector3(-6.3, 0, -13.6), Vector3(1.05, 2.08, 0.55), 0.0, "EstanteVazia")
	# O pó assentou em volta das caixas que ficavam ali; o vão limpo é a marca.
	for y in [0.68, 1.29]:
		k.poeira(-6.76, -13.82, -6.55, -13.38, y)
		k.poeira(-6.15, -13.82, -5.84, -13.38, y)
		k.poeira(-6.55, -13.82, -6.15, -13.72, y)
	k.objeto("binder_notebook", Vector3(-6.0, 0.68, -13.55), Vector3(0.24, 0.05, 0.31), 0.5)

static func caixas_reviradas(k: RefCounted) -> void:
	caixa_aberta(k, "CaixaAberta", Vector3(-6.7, 0, -12.2), 0.25)
	caixa_aberta(k, "CaixaAbertaSul", Vector3(-6.75, 0, -5.55), -0.15)
	k.tombado("cardboard_box_01", Vector3(-6.45, 0, -11.35), Vector3(0.45, 0.36, 0.56), Vector3(0, 0, PI / 2), 0.6, "CaixaTombada")
	k.papeis(Vector3(-6.0, 0, -11.4), 0.7, 14, AREAS[0])

static func caixa_aberta(k: RefCounted, nome: String, ponto: Vector3, giro: float) -> void:
	var no: Node3D = k.grupo(nome, ponto, giro)
	k.bloco(Vector3(0, 0.006, 0), Vector3(0.42, 0.012, 0.52), PAPELAO, 0.0, null, no)
	for lado in [-1.0, 1.0]:
		k.bloco(Vector3(0.21 * lado, 0.15, 0), Vector3(0.015, 0.30, 0.52), PAPELAO, 0.0, null, no)
		k.bloco(Vector3(0, 0.15, 0.26 * lado), Vector3(0.42, 0.30, 0.015), PAPELAO, 0.0, null, no)
		var aba: MeshInstance3D = k.bloco(Vector3(0.28 * lado, 0.285, 0), Vector3(0.17, 0.012, 0.52), PAPELAO, 0.0, null, no)
		aba.rotation.z = -0.55 * lado
	k.colisao(ponto + Vector3(0, 0.15, 0), Vector3(0.44, 0.30, 0.54), giro, no)

static func fitas(k: RefCounted) -> void:
	# Caíram de uma caixa carregada correndo.
	var chao: Node3D = k.grupo("FitasEspalhadas", Vector3(-6.3, 0, -10.2))
	for i in 11:
		var onde := Vector3(k.rng.randf_range(-0.5, 0.5), 0, k.rng.randf_range(-0.55, 0.55))
		fita(k, chao, onde, k.rng.randf() * TAU)
	fita(k, chao, Vector3(0.1, FITA.y, 0.05), 0.7)
	# Separadas para levar e esquecidas na ponta da mesa.
	var mesa: Node3D = k.grupo("FitasEmpilhadas", Vector3(-3.6, 1.08, -8.4), 0.2)
	for i in 6: fita(k, mesa, Vector3(0, i * FITA.y, 0), k.rng.randf_range(-0.12, 0.12))
	for i in 3: fita(k, mesa, Vector3(-0.22, i * FITA.y, 0.04), PI / 2 + k.rng.randf_range(-0.1, 0.1))

static func fita(k: RefCounted, pai: Node3D, base: Vector3, giro: float) -> void:
	var meio := base + Vector3(0, FITA.y / 2, 0)
	var corpo: MeshInstance3D = k.bloco(meio, FITA, Color(0.05, 0.05, 0.055), 0.004, null, pai)
	var rotulo: MeshInstance3D = k.bloco(meio + Vector3(0, FITA.y / 2, 0), Vector3(0.12, 0.002, 0.05), Color(0.42, 0.40, 0.34), 0.0, null, pai)
	corpo.rotation.y = giro
	rotulo.rotation.y = giro

static func umidade(k: RefCounted) -> void:
	k.mofo(Vector3(-7.1, 2.6, -13.9), Vector2(1.8, 1.2), Vector3(0, 0, 1))
	k.trinca(Vector3(-1.6, 1.85, -7.1), Vector2(1.5, 1.5), Vector3(-1, 0, 0))
	k.reboco(Vector3(-7.9, 2.0, -11.85), Vector2(1.2, 1.2), Vector3(1, 0, 0))
	k.lascas(Vector3(-7.7, 0, -11.85), 0.35, 12, AREAS[0])
	k.lampada_apagada(Vector3(-4.8, 3.0, -6.6), 0.0, true)
