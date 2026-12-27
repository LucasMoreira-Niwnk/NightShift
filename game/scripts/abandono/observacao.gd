extends RefCounted
## Observação, 3º andar. A segunda mesa era de quem anotava o teste: o gravador
## ficou, o que estava ao lado dele foi levado e deixou a marca na poeira.

const AREAS := [Rect2(1.5, -3, 6.5, 11)]
const MESA := 1.08

static func montar(k: RefCounted) -> void:
	mesa_de_anotacao(k)
	arquivo_esvaziado(k)
	umidade(k)
	k.lampada_apagada(Vector3(2.9, 3.0, 4.2), PI / 2)

# Encostada na parede oeste, ao sul da porta.
static func mesa_de_anotacao(k: RefCounted) -> void:
	k.movel("metal_office_desk", Vector3(2.1, 0, 5.9), Vector3(1.6, MESA, 0.95), PI / 2, "MesaDeAnotacao")
	# Poeira em volta do retângulo limpo (x 1.95..2.45, z 6.0..6.4).
	k.poeira(1.68, 5.15, 2.52, 6.0, MESA)
	k.poeira(1.68, 6.4, 2.52, 6.65, MESA)
	k.poeira(1.68, 6.0, 1.95, 6.4, MESA)
	k.poeira(2.45, 6.0, 2.52, 6.4, MESA)
	k.objeto("vintage_radio_transceiver", Vector3(1.9, MESA, 5.55), Vector3(0.46, 0.24, 0.28), PI / 2 + 0.15, "Gravador")
	k.objeto("clipboard", Vector3(2.3, MESA, 5.3), Vector3(0.2, 0.03, 0.29), 1.9)
	k.objeto("clipboard", Vector3(2.35, MESA, 5.85), Vector3(0.2, 0.03, 0.29), 1.4)
	k.papeis(Vector3(2.85, 0, 5.7), 0.6, 7, AREAS[0])
	k.objeto("cardboard_box_01", Vector3(2.9, 0, 7.45), Vector3(0.55, 0.4, 0.45), 0.2, "CaixaMeioCheia")
	k.colisao(Vector3(2.9, 0.2, 7.45), Vector3(0.55, 0.4, 0.45), 0.2)

# Na parede leste, longe do vidro.
static func arquivo_esvaziado(k: RefCounted) -> void:
	k.movel("drawer_cabinet", Vector3(7.6, 0, 2.4), Vector3(1.15, 1.25, 0.55), -PI / 2, "Gaveteiro")
	k.objeto("binder_notebook", Vector3(7.58, 1.166, 2.15), Vector3(0.24, 0.05, 0.31), -1.2)
	k.papeis(Vector3(7.1, 0, 2.7), 0.5, 6, AREAS[0])

static func umidade(k: RefCounted) -> void:
	k.mofo(Vector3(7.9, 2.6, 7.2), Vector2(2.0, 1.4), Vector3(-1, 0, 0))
	k.mofo(Vector3(7.0, 2.65, 7.9), Vector2(2.0, 1.2), Vector3(0, 0, -1))
	k.trinca(Vector3(1.6, 1.8, 3.4), Vector2(1.5, 1.5), Vector3(1, 0, 0))
