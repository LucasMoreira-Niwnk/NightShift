extends RefCounted
## Corredor do térreo. Quase nada ficou: o bebedouro secou, uma caixa parou a
## caminho da saída e as folhas dela se soltaram. O resto é umidade.
## Lugar de passagem e de susto: tudo baixo e encostado nas paredes.

const AREAS := [Rect2(-2, -15.8, 4, 19.8)]

static func montar(k: RefCounted) -> void:
	bebedouro_seco(k)
	caixa_esquecida(k)
	k.movel("kenney/trashcan", Vector3(1.69, 0, -1.85), Vector3(0.3, 0.4, 0.3), 0.0, "Lixeira")
	umidade(k)
	k.lampada_apagada(Vector3(0, 3.0, -1.2))
	k.lampada_apagada(Vector3(0, 3.0, -12.4), 0.0, true)

# De coluna, encostado na parede oeste entre as portas da técnica e o quadro.
static func bebedouro_seco(k: RefCounted) -> void:
	var no: Node3D = k.grupo("Bebedouro", Vector3(-1.70, 0, -8.6))
	var corpo := Color(0.55, 0.54, 0.47)
	var inox := Color(0.36, 0.38, 0.38)
	var escuro := Color(0.10, 0.11, 0.11)
	k.bloco(Vector3(0, 0.04, 0), Vector3(0.30, 0.08, 0.30), escuro, 0.0, null, no)
	k.bloco(Vector3(0, 0.52, 0), Vector3(0.34, 0.88, 0.34), corpo, 0.02, null, no)
	k.bloco(Vector3(0, 0.98, 0), Vector3(0.37, 0.04, 0.37), inox, 0.01, null, no)
	k.cilindro(Vector3(0.02, 1.003, 0), 0.11, 0.006, escuro, -1.0, no)
	k.cilindro(Vector3(-0.10, 1.05, 0), 0.014, 0.10, inox, -1.0, no)
	k.bloco(Vector3(-0.055, 1.095, 0), Vector3(0.11, 0.025, 0.025), inox, 0.0, null, no)
	for i in 4: k.bloco(Vector3(0.172, 0.22 + i * 0.05, 0), Vector3(0.006, 0.018, 0.22), escuro, 0.0, null, no)
	k.bloco(Vector3(0.18, 0.86, 0.07), Vector3(0.02, 0.05, 0.05), inox, 0.0, null, no)
	k.colisao(Vector3(-1.70, 0.5, -8.6), Vector3(0.37, 1.0, 0.37), 0.0, no)

static func caixa_esquecida(k: RefCounted) -> void:
	k.movel("cardboard_box_01", Vector3(-1.55, 0, -15.35), Vector3(0.48, 0.40, 0.56), 0.18, "CaixaNoFim")
	k.papeis(Vector3(-1.35, 0, -14.7), 0.5, 7, AREAS[0])

static func umidade(k: RefCounted) -> void:
	var oeste := Vector3(1, 0, 0)
	var leste := Vector3(-1, 0, 0)
	k.reboco(1, Vector3(-1.9, 2.0, -13.0), Vector2(1.9, 1.6), oeste)
	k.lascas(Vector3(-1.66, 0, -13.0), 0.45, 18, AREAS[0])
	k.reboco(3, Vector3(1.9, 1.9, -3.6), Vector2(1.5, 1.4), leste)
	k.lascas(Vector3(1.66, 0, -3.9), 0.3, 12, AREAS[0])
	k.reboco(2, Vector3(-1.9, 1.9, -1.0), Vector2(1.6, 1.4), oeste)
	k.lascas(Vector3(-1.66, 0, -1.0), 0.4, 14, AREAS[0])
	k.mofo(1, Vector3(-1.9, 2.65, -14.6), Vector2(2.0, 1.1), oeste)
	k.mofo(1, Vector3(1.9, 2.75, -9.6), Vector2(1.4, 0.9), leste)
	k.mofo(1, Vector3(-1.9, 2.75, -2.3), Vector2(1.8, 0.9), oeste)
	k.infiltracao(1, Vector3(-0.8, 3.0, -13.6), Vector2(2.2, 2.4))
	k.infiltracao(2, Vector3(0.9, 3.0, -2.6), Vector2(2.0, 2.2))
