extends RefCounted
## Escadas (principal e de serviço). Dois anos sem ninguém abrir as janelas:
## mofo no alto, reboco solto e as lascas no canto do patamar de baixo.
## Nada com colisão e nada nos degraus.

const AREAS := [Rect2(-3, -24.3, 6, 8.5), Rect2(-14.3, -10.5, 6.3, 13.5)]

static func montar(k: RefCounted) -> void:
	escada_principal(k)
	escada_de_servico(k)

static func escada_principal(k: RefCounted) -> void:
	var oeste := Vector3(1, 0, 0)
	var leste := Vector3(-1, 0, 0)
	var norte := Vector3(0, 0, 1)
	k.reboco(2, Vector3(1.9, 1.1, -24.2), Vector2(2.0, 1.7), norte)
	k.lascas(Vector3(1.9, 0, -23.9), 0.6, 24, AREAS[0])
	k.papeis(Vector3(2.3, 0, -23.6), 0.5, 5, AREAS[0])
	k.mofo(1, Vector3(2.85, 6.0, -23.2), Vector2(2.4, 1.6), leste)
	k.mofo(2, Vector3(-2.85, 6.2, -19.6), Vector2(2.0, 1.5), oeste)
	k.reboco(1, Vector3(2.85, 1.7, -19.9), Vector2(1.7, 1.5), leste)
	k.lascas(Vector3(2.6, 0, -19.9), 0.45, 16, AREAS[0])

static func escada_de_servico(k: RefCounted) -> void:
	var leste := Vector3(-1, 0, 0)
	var oeste := Vector3(1, 0, 0)
	var norte := Vector3(0, 0, 1)
	k.reboco(3, Vector3(-13.0, 1.5, -10.5), Vector2(2.2, 1.9), norte)
	k.lascas(Vector3(-13.0, 0, -10.1), 0.6, 24, AREAS[1])
	k.mofo(1, Vector3(-9.2, 2.3, -10.5), Vector2(2.0, 1.4), norte)
	k.mofo(2, Vector3(-14.2, 6.0, -6.6), Vector2(2.4, 1.6), oeste)
	k.reboco(1, Vector3(-14.2, 1.5, 2.15), Vector2(1.6, 1.5), oeste)
	k.lascas(Vector3(-13.9, 0, 2.15), 0.5, 16, AREAS[1])
	k.papeis(Vector3(-13.6, 0, -9.6), 0.55, 6, AREAS[1])
