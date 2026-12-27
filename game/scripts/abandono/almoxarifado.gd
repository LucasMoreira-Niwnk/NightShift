extends RefCounted
## Almoxarifado, térreo. Revirado na última semana: caixas enfiadas nas
## estantes, uma derrubada com as pastas saindo e a limpeza largada no canto.

const AREAS := [Rect2(-8, -6, 6, 4)]
const PAPELAO := "cardboard_box_01"

static func montar(k: RefCounted) -> void:
	estantes(k)
	caixa_derrubada(k)
	limpeza(k)
	cabos(k)
	umidade(k)
	k.lampada_apagada(Vector3(-4.2, 3.0, -3.1), 0.25, true)

# Alturas das tábuas: as de set_dressing.SHELF_ROWS, na escala de cada estante.
static func estantes(k: RefCounted) -> void:
	k.objeto(PAPELAO, Vector3(-4.82, 0.10, -2.4), Vector3(0.42, 0.23, 0.4), 0.08)
	k.objeto(PAPELAO, Vector3(-4.35, 0.10, -2.4), Vector3(0.36, 0.2, 0.4), -0.12)
	k.objeto(PAPELAO, Vector3(-4.45, 0.635, -2.4), Vector3(0.44, 0.24, 0.36), 0.1)
	k.objeto(PAPELAO, Vector3(-4.8, 1.21, -2.4), Vector3(0.38, 0.22, 0.36), -0.15)
	k.objeto("binder_notebook", Vector3(-4.35, 1.21, -2.42), Vector3(0.24, 0.05, 0.31), 0.3)
	# A estante oeste fica onde está; as caixas não passam do vulto dela.
	k.objeto(PAPELAO, Vector3(-7.35, 0.108, -3.8), Vector3(0.44, 0.23, 0.4), PI / 2 + 0.1)
	k.objeto(PAPELAO, Vector3(-7.35, 0.683, -3.25), Vector3(0.4, 0.23, 0.38), PI / 2 - 0.12)
	k.objeto(PAPELAO, Vector3(-7.35, 1.298, -3.72), Vector3(0.36, 0.23, 0.38), PI / 2)

static func caixa_derrubada(k: RefCounted) -> void:
	k.tombado(PAPELAO, Vector3(-4.45, 0, -3.05), Vector3(0.5, 0.4, 0.56), Vector3(0, 0, PI / 2), 0.45, "CaixaDerrubada")
	k.objeto("binder_notebook", Vector3(-4.95, 0, -3.15), Vector3(0.24, 0.05, 0.31), 1.1, "PastaA")
	k.objeto("binder_notebook", Vector3(-5.22, 0, -3.35), Vector3(0.24, 0.05, 0.31), 0.35, "PastaB")
	k.objeto("binder_notebook", Vector3(-5.0, 0, -3.52), Vector3(0.24, 0.05, 0.31), -0.7, "PastaC")
	k.papeis(Vector3(-5.1, 0, -3.3), 0.7, 14, AREAS[0])

# Balde com o esfregão dentro, ao lado da vassoura.
static func limpeza(k: RefCounted) -> void:
	var zinco := Color(0.27, 0.30, 0.31)
	var pano := Color(0.40, 0.37, 0.30)
	var balde: Node3D = k.grupo("BaldeComEsfregao", Vector3(-7.58, 0, -5.22))
	k.cilindro(Vector3(0, 0.14, 0), 0.13, 0.28, zinco, 0.17, balde)
	k.cilindro(Vector3(0, 0.283, 0), 0.178, 0.016, Color(0.34, 0.36, 0.36), -1.0, balde)
	k.cilindro(Vector3(0, 0.293, 0), 0.155, 0.006, Color(0.07, 0.07, 0.06), -1.0, balde)
	k.fio([balde.position + Vector3(0, 0.3, 0), balde.position + Vector3(-0.22, 1.35, -0.14)], 0.016, Color(0.33, 0.25, 0.15))
	# A trouxa de pano transborda e as tiras escorrem por fora, só de um lado.
	k.cilindro(Vector3(0, 0.33, 0), 0.14, 0.08, pano, 0.07, balde)
	for i in 11:
		var a: float = -0.6 + 0.22 * i
		var fora := Vector3(cos(a), 0, sin(a))
		k.fio([balde.position + fora * 0.08 + Vector3(0, 0.36, 0), balde.position + fora * 0.185 + Vector3(0, 0.3, 0), balde.position + fora * 0.19 + Vector3(0, 0.14 + 0.04 * (i % 3), 0)], 0.014, pano)
	k.colisao(balde.position + Vector3(0, 0.15, 0), Vector3(0.34, 0.3, 0.34))

# Um carretel em pé e dois rolos soltos à direita da bancada.
static func cabos(k: RefCounted) -> void:
	var madeira := Color(0.34, 0.27, 0.17)
	var carretel: Node3D = k.grupo("Carretel", Vector3(-4.75, 0, -5.55))
	k.cilindro(Vector3(0, 0.02, 0), 0.24, 0.04, madeira, -1.0, carretel)
	k.cilindro(Vector3(0, 0.17, 0), 0.17, 0.26, Color(0.05, 0.055, 0.06), -1.0, carretel)
	k.cilindro(Vector3(0, 0.32, 0), 0.24, 0.04, madeira, -1.0, carretel)
	k.cilindro(Vector3(0, 0.342, 0), 0.04, 0.006, Color(0.05, 0.04, 0.03), -1.0, carretel)
	k.colisao(carretel.position + Vector3(0, 0.17, 0), Vector3(0.48, 0.34, 0.48))
	rolo(k, Vector3(-4.2, 0, -5.3), 0.2, Color(0.05, 0.055, 0.06))
	rolo(k, Vector3(-4.62, 0, -5.05), 0.15, Color(0.22, 0.23, 0.22))

static func rolo(k: RefCounted, centro: Vector3, raio: float, cor: Color) -> void:
	for volta in 4:
		var pontos := []
		var desvio := Vector3(k.rng.randf_range(-0.012, 0.012), 0.012 + volta * 0.015, k.rng.randf_range(-0.012, 0.012))
		for i in 17:
			var a := TAU * i / 16.0
			pontos.append(centro + desvio + Vector3(cos(a), 0, sin(a)) * (raio - volta * 0.008))
		k.fio(pontos, 0.012, cor)

# Nada na parede oeste.
static func umidade(k: RefCounted) -> void:
	k.mofo(1, Vector3(-6.7, 2.55, -5.9), Vector2(2.1, 1.4), Vector3(0, 0, 1))
	k.reboco(2, Vector3(-4.6, 1.9, -5.9), Vector2(1.9, 1.6), Vector3(0, 0, 1))
	k.lascas(Vector3(-4.6, 0, -5.68), 0.55, 24, AREAS[0])
	k.mofo(2, Vector3(-3.0, 2.6, -2.1), Vector2(1.8, 1.2), Vector3(0, 0, -1))
