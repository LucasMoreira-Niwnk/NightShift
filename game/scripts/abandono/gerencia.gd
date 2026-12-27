extends RefCounted
## Gerência, 2º andar. Quem sentava aqui começou a juntar os pertences e não
## voltou para buscar: caixa pela metade, moldura sem foto, teclado levado.

const AREAS := [Rect2(-8, 7, 6.4, 3)]
const MESA := 1.08

static func montar(k: RefCounted) -> void:
	# A faixa sem pó na frente do monitor é onde ficava o teclado.
	k.poeira(-6.39, 8.11, -6.36, 9.79, MESA)
	k.poeira(-6.36, 8.11, -6.17, 8.22, MESA)
	k.poeira(-6.36, 8.70, -6.17, 9.79, MESA)
	k.poeira(-6.17, 8.11, -5.59, 9.79, MESA)
	caixa_pela_metade(k, Vector3(-4.5, 0, 9.55))
	moldura_vazia(k, Vector3(-7.9, 1.68, 9.0))
	k.papeis(Vector3(-4.05, 0, 8.15), 0.6, 9, AREAS[0])
	k.mofo(1, Vector3(-7.9, 2.45, 7.65), Vector2(1.8, 1.3), Vector3(1, 0, 0))
	k.mofo(2, Vector3(-7.45, 2.6, 7.08), Vector2(1.4, 1.1), Vector3(0, 0, 1))
	k.lampada_apagada(Vector3(-2.9, 3.0, 8.4), PI / 2)

static func caixa_pela_metade(k: RefCounted, ponto: Vector3) -> void:
	k.movel("cardboard_box_01", ponto, Vector3(0.52, 0.34, 0.42), 0.18, "CaixaDePertences")
	k.objeto("binder_notebook", ponto + Vector3(-0.08, 0.315, 0.02), Vector3(0.24, 0.05, 0.31), -0.35)
	k.objeto("office_notepads", ponto + Vector3(0.1, 0.315, -0.06), Vector3(0.22, 0.05, 0.18), 0.7)

# Moldura sem foto, pendurada torta na parede oeste.
static func moldura_vazia(k: RefCounted, ponto: Vector3) -> void:
	var no := Node3D.new()
	no.name = "MolduraVazia"
	k.raiz.add_child(no)
	no.position = ponto
	no.basis = Basis(Vector3.UP, PI / 2) * Basis(Vector3.BACK, 0.16)
	var madeira := Color(0.14, 0.085, 0.045)
	k.bloco(Vector3(0, 0, 0.006), Vector3(0.42, 0.52, 0.006), Color(0.40, 0.37, 0.28), 0.0, null, no)
	for lado in [-1.0, 1.0]:
		k.bloco(Vector3(lado * 0.23, 0, 0.018), Vector3(0.05, 0.58, 0.03), madeira, 0.008, null, no)
		k.bloco(Vector3(0, lado * 0.27, 0.018), Vector3(0.41, 0.05, 0.03), madeira, 0.008, null, no)
