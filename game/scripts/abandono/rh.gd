extends RefCounted
## RH, 3º andar. A umidade chegou nas pastas: o teto vazou no canto sudoeste, o
## papel inchou no chão e ninguém voltou para salvar.

const AREAS := [Rect2(-8, -3.2, 6.5, 11.2)]
const CAPAS := [Color(0.40, 0.33, 0.21), Color(0.33, 0.28, 0.20), Color(0.27, 0.31, 0.26), Color(0.44, 0.39, 0.28)]
const PAPELAO := Color(0.34, 0.26, 0.16)

static func montar(k: RefCounted) -> void:
	cadeiras_afastadas(k)
	pastas_inchadas(k)
	caixa_desmanchada(k)
	umidade(k)

# Levantaram da mesa e não voltaram para empurrar a cadeira.
static func cadeiras_afastadas(k: RefCounted) -> void:
	k.movel("SchoolChair_01", Vector3(-5.9, 0, -0.55), Vector3(0.56, 0.92, 0.66), PI + 0.35, "CadeiraDasPastas")
	k.movel("SchoolChair_01", Vector3(-5.65, 0, 5.65), Vector3(0.56, 0.92, 0.66), PI - 0.3, "CadeiraDoTerminal")
	k.poeira(-6.45, -2.15, -6.2, -1.1, 1.08)

# Empilhadas no chão junto da estante do meio; molhadas, estufaram e escorregaram.
static func pastas_inchadas(k: RefCounted) -> void:
	pilha(k, "PilhaDePastas", Vector3(-6.85, 0, 2.3), 7, 0.15)
	pilha(k, "PilhaMenor", Vector3(-6.4, 0, 2.55), 3, 1.1)
	k.tombado("binder_notebook", Vector3(-6.4, 0, 1.95), Vector3(0.24, 0.05, 0.31), Vector3(0, 0, 0.05), 0.8, "PastaSolta")
	k.papeis(Vector3(-6.7, 0, 1.35), 0.75, 15, AREAS[0])

static func pilha(k: RefCounted, nome: String, ponto: Vector3, quantas: int, giro: float) -> void:
	var no: Node3D = k.grupo(nome, ponto, giro)
	var y := 0.0
	for i in quantas:
		var grossa: float = k.rng.randf_range(0.035, 0.075)
		var meio := Vector3(k.rng.randf_range(-0.04, 0.04), y + grossa / 2, k.rng.randf_range(-0.04, 0.04))
		var torta: float = k.rng.randf_range(-0.25, 0.25)
		var capa: MeshInstance3D = k.bloco(meio, Vector3(0.25, grossa, 0.33), CAPAS[i % CAPAS.size()], 0.014, null, no)
		var folhas: MeshInstance3D = k.bloco(meio + Vector3(0.012, 0, 0), Vector3(0.245, grossa * 0.55, 0.31), Color(0.46, 0.43, 0.35), 0.0, null, no)
		capa.rotation.y = torta
		folhas.rotation.y = torta
		y += grossa

# Caixa de arquivo com o fundo podre: um lado cedeu e as pastas saíram.
static func caixa_desmanchada(k: RefCounted) -> void:
	var no: Node3D = k.grupo("CaixaDesmanchada", Vector3(-6.75, 0, 3.35), 0.35)
	k.bloco(Vector3(0, 0.006, 0), Vector3(0.42, 0.012, 0.52), PAPELAO, 0.0, null, no)
	k.bloco(Vector3(-0.21, 0.13, 0), Vector3(0.015, 0.26, 0.52), PAPELAO, 0.0, null, no)
	k.bloco(Vector3(0, 0.10, -0.26), Vector3(0.42, 0.20, 0.015), PAPELAO, 0.0, null, no)
	var caida: MeshInstance3D = k.bloco(Vector3(0.33, 0.035, 0.02), Vector3(0.27, 0.012, 0.50), PAPELAO, 0.0, null, no)
	caida.rotation.z = 0.2
	var frente: MeshInstance3D = k.bloco(Vector3(0, 0.06, 0.32), Vector3(0.40, 0.012, 0.18), PAPELAO, 0.0, null, no)
	frente.rotation.x = 0.5
	for i in 3:
		var pasta: MeshInstance3D = k.bloco(Vector3(-0.11 + i * 0.12, 0.12, -0.04), Vector3(0.05, 0.23, 0.32), CAPAS[i], 0.012, null, no)
		pasta.rotation.z = -0.12 - i * 0.22

static func umidade(k: RefCounted) -> void:
	k.infiltracao(1, Vector3(-6.3, 3.0, 6.2), Vector2(3.4, 3.2))
	k.infiltracao(2, Vector3(-6.9, 3.0, 3.0), Vector2(1.8, 1.8))
	k.mofo(1, Vector3(-7.9, 2.55, 3.7), Vector2(2.2, 1.3), Vector3(1, 0, 0))
	k.mofo(2, Vector3(-6.7, 2.5, 7.9), Vector2(2.2, 1.6), Vector3(0, 0, -1))
	k.reboco(2, Vector3(-5.7, 1.75, 7.9), Vector2(2.0, 1.8), Vector3(0, 0, -1))
	k.reboco(1, Vector3(-7.9, 1.45, 3.75), Vector2(1.6, 1.5), Vector3(1, 0, 0))
	k.lascas(Vector3(-5.7, 0, 7.72), 0.6, 26, AREAS[0])
	k.lascas(Vector3(-7.7, 0, 3.75), 0.45, 16, AREAS[0])
	k.lampada_apagada(Vector3(-4.8, 3.0, 6.6), 0.0, true)
