extends RefCounted
## Segurança, térreo. O posto continuou em uso; só o que Daniel não usa
## (bordas da mesa da impressora, o gaveteiro, o teto) juntou dois anos.

const AREAS := [Rect2(-8, -2, 6, 6)]

static func montar(k: RefCounted) -> void:
	poeira_parada(k)
	caixa_esquecida(k)
	umidade(k)
	k.lampada_apagada(Vector3(-3.7, 3.0, 2.4), PI / 2)

# Só nas bordas: o meio do tampo é onde sai o relatório.
static func poeira_parada(k: RefCounted) -> void:
	k.poeira(-4.88, -1.83, -3.92, -1.70, 1.08)
	k.poeira(-4.88, -1.70, -4.78, -0.87, 1.08)
	k.poeira(-4.66, 3.27, -3.54, 3.84, 1.166)

static func caixa_esquecida(k: RefCounted) -> void:
	k.papeis(Vector3(-3.1, 0, 2.85), 0.55, 6, AREAS[0])
	k.objeto("kenney/trashcan", Vector3(-2.35, 0, 3.6), Vector3(0.3, 0.4, 0.3), 0.3, "Lixeira")

static func umidade(k: RefCounted) -> void:
	k.mofo(2, Vector3(-3.1, 2.55, 3.9), Vector2(2.2, 1.3), Vector3(0, 0, -1))
