extends RefCounted
## Sanitários do térreo: banheiro de escritório sem água há dois anos. Acabou o
## papel, o balde ficou ao lado da pia e o teto mofou.

const AREAS := [Rect2(2, -12.2, 6, 2.2)]
const Louca = preload("res://scripts/abandono/louca.gd")
const FRENTE := 6.55

static func montar(k: RefCounted) -> void:
	pia(k)
	cabines(k)
	restos(k)
	umidade(k)

static func pia(k: RefCounted) -> void:
	Louca.lavatorio(k, Vector3(4.05, 0, -12.1), 0.0, 1.45, 2)
	Louca.espelho(k, Vector3(4.05, 1.55, -12.1), 0.0, Vector2(1.3, 0.75))
	var toalheiro := na_parede(k, "Toalheiro", Vector3(5.15, 1.25, -12.1), 0.0)
	k.bloco(Vector3(0, 0, 0.06), Vector3(0.28, 0.36, 0.12), Color(0.45, 0.45, 0.40), 0.02, null, toalheiro)
	k.bloco(Vector3(0, -0.185, 0.09), Vector3(0.18, 0.012, 0.03), Color(0.05, 0.05, 0.045), 0.0, null, toalheiro)

static func cabines(k: RefCounted) -> void:
	for z in [-11.62, -10.58]: Louca.vaso(k, Vector3(7.9, 0, z), -PI / 2)
	Louca.divisoria(k, Vector3(7.9, 0, -11.1), -PI / 2)
	frente(k, [Vector2(-12.1, -11.95), Vector2(-11.25, -10.95), Vector2(-10.25, -10.1)])
	Louca.porta_cabine(k, Vector3(FRENTE, 0, -11.95), -PI / 2, 1.57)
	Louca.porta_cabine(k, Vector3(FRENTE, 0, -10.95), -PI / 2, 0.55)
	suporte_sem_papel(k, Vector3(7.25, 0.75, -11.12), PI)
	suporte_sem_papel(k, Vector3(7.25, 0.75, -10.1), PI)

# Os trechos fixos ao lado das portas (z inicial, z final).
static func frente(k: RefCounted, trechos: Array) -> void:
	for t in trechos:
		var no: Node3D = k.grupo("Montante", Vector3(FRENTE, 0, (t.x + t.y) / 2))
		k.bloco(Vector3(0, 1.10, 0), Vector3(0.035, 1.80, t.y - t.x), Louca.PAINEL, 0.0, null, no)
		k.bloco(Vector3(0, 0.10, 0), Vector3(0.04, 0.20, 0.05), Louca.METAL, 0.0, null, no)

# Só o rolo de papelão no arame.
static func suporte_sem_papel(k: RefCounted, ponto: Vector3, giro: float) -> void:
	var no := na_parede(k, "SuportePapel", ponto, giro)
	k.bloco(Vector3(0, 0, 0.006), Vector3(0.16, 0.06, 0.012), Louca.METAL, 0.0, null, no)
	var rolo: MeshInstance3D = k.cilindro(Vector3(0, -0.02, 0.05), 0.024, 0.11, Color(0.30, 0.22, 0.13), -1.0, no)
	rolo.rotation.z = PI / 2

static func restos(k: RefCounted) -> void:
	var balde: Node3D = k.grupo("Balde", Vector3(5.35, 0, -11.85))
	k.cilindro(Vector3(0, 0.15, 0), 0.12, 0.30, Color(0.16, 0.22, 0.27), 0.16, balde)
	k.cilindro(Vector3(0, 0.302, 0), 0.145, 0.004, Color(0.05, 0.045, 0.03), -1.0, balde)
	k.fio([Vector3(5.19, 0.29, -11.85), Vector3(5.25, 0.40, -11.82), Vector3(5.45, 0.40, -11.82), Vector3(5.51, 0.29, -11.85)], 0.005, Louca.METAL)
	k.colisao(Vector3(5.35, 0.15, -11.85), Vector3(0.32, 0.30, 0.32), 0.0, balde)
	k.objeto("kenney/trashcan", Vector3(2.45, 0, -10.35), Vector3(0.3, 0.4, 0.3))
	k.papeis(Vector3(4.7, 0, -11.45), 0.55, 10, AREAS[0])
	k.papeis(Vector3(6.9, 0, -11.55), 0.4, 6, Rect2(6.6, -12.1, 1.2, 0.95))

static func umidade(k: RefCounted) -> void:
	k.infiltracao(2, Vector3(5.6, 3.0, -11.1), Vector2(2.6, 2.0))
	k.mofo(1, Vector3(5.5, 2.55, -12.1), Vector2(2.2, 1.5), Vector3(0, 0, 1))
	k.mofo(2, Vector3(7.4, 2.5, -12.1), Vector2(1.6, 1.5), Vector3(0, 0, 1))
	k.mofo(2, Vector3(3.0, 2.65, -10.1), Vector2(1.8, 1.2), Vector3(0, 0, -1))
	k.mofo(1, Vector3(7.9, 2.5, -10.8), Vector2(2.0, 1.4), Vector3(-1, 0, 0))
	k.reboco(1, Vector3(5.2, 1.5, -10.1), Vector2(1.8, 1.5), Vector3(0, 0, -1))
	k.lascas(Vector3(5.2, 0, -10.35), 0.4, 18, AREAS[0])
	k.lampada_apagada(Vector3(4.6, 3.0, -11.1))

# Preso na parede: não passa pela conferência de apoio das peças de chão.
static func na_parede(k: RefCounted, nome: String, ponto: Vector3, giro: float) -> Node3D:
	var no := Node3D.new()
	no.name = nome
	k.raiz.add_child(no)
	no.position = ponto
	no.rotation.y = giro
	return no
