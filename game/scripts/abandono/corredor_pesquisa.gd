extends RefCounted
## Corredor de pesquisa, 3º andar. Só o banco onde alguém esperava; o resto é
## silêncio e água que foi entrando.

const AREAS := [Rect2(-1.5, -14, 3, 22)]

static func montar(k: RefCounted) -> void:
	espera(k)
	umidade(k)

static func espera(k: RefCounted) -> void:
	k.movel("painted_wooden_bench", Vector3(-1.12, 0, 5.7), Vector3(1.16, 0.89, 0.5), PI / 2, "BancoDeEspera")
	k.objeto("clipboard", Vector3(-0.75, 0, 6.45), Vector3(0.2, 0.03, 0.29), 0.5)
	k.papeis(Vector3(-0.9, 0, 7.45), 0.5, 7, AREAS[0])

static func umidade(k: RefCounted) -> void:
	k.infiltracao(2, Vector3(-0.55, 3.0, 6.4), Vector2(2.2, 2.4))
	k.mofo(1, Vector3(-1.4, 2.6, 7.2), Vector2(1.8, 1.2), Vector3(1, 0, 0))
	k.reboco(2, Vector3(1.4, 1.9, -5.2), Vector2(1.8, 1.6), Vector3(-1, 0, 0))
	k.lascas(Vector3(1.18, 0, -5.2), 0.45, 20, AREAS[0])
	k.mofo(2, Vector3(1.4, 2.65, -9.4), Vector2(1.6, 1.0), Vector3(-1, 0, 0))
