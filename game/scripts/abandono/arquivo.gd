extends RefCounted
## Arquivo. Alguém tirou pastas às pressas e uma caixa de arquivo morto ficou
## tombada no canto. Pouco de propósito: a cadeira e as marcas são o puzzle.

const AREAS := [Rect2(2, -10, 6, 8)]

static func montar(k: RefCounted) -> void:
	pastas_caidas(k)
	caixa_tombada(k)
	umidade(k)

static func pastas_caidas(k: RefCounted) -> void:
	k.tombado("binder_notebook", Vector3(6.8, 0, -3.2), Vector3(0.24, 0.05, 0.31), Vector3.ZERO, 0.5, "PastaSul")
	k.tombado("binder_notebook", Vector3(6.7, 0, -3.65), Vector3(0.24, 0.05, 0.31), Vector3.ZERO, -0.9, "PastaSul2")
	k.tombado("binder_notebook", Vector3(6.82, 0, -8.85), Vector3(0.24, 0.05, 0.31), Vector3.ZERO, 1.2, "PastaNorte")
	k.papeis(Vector3(6.75, 0, -3.4), 0.55, 11, Rect2(6.2, -4.3, 1.0, 2.0))
	k.papeis(Vector3(6.75, 0, -8.9), 0.45, 7, Rect2(6.2, -9.6, 1.0, 1.4))

static func caixa_tombada(k: RefCounted) -> void:
	k.tombado("cardboard_box_01", Vector3(2.75, 0, -2.65), Vector3(0.45, 0.36, 0.56), Vector3(0, 0, PI / 2), -0.5, "CaixaTombada")
	k.papeis(Vector3(3.05, 0, -2.75), 0.45, 9, Rect2(2.1, -3.3, 1.5, 1.2))

static func umidade(k: RefCounted) -> void:
	k.mofo(1, Vector3(3.0, 2.55, -9.9), Vector2(2.0, 1.5), Vector3(0, 0, 1))
	k.reboco(2, Vector3(3.45, 1.55, -9.9), Vector2(1.8, 1.5), Vector3(0, 0, 1))
	k.lascas(Vector3(3.45, 0, -9.65), 0.45, 20, AREAS[0])
	k.mofo(2, Vector3(6.9, 2.6, -9.9), Vector2(1.6, 1.2), Vector3(0, 0, 1))
	k.lampada_apagada(Vector3(3.4, 3.0, -3.6), PI / 2, true)
