extends RefCounted
## Sanitários e DML do 2º andar, piores que o térreo: espelho quebrado, porta de
## cabine no chão, reboco caindo e o material de limpeza largado no canto.

const AREAS := [Rect2(1.6, -14, 6.4, 5)]
const Louca = preload("res://scripts/abandono/louca.gd")
const FRENTE := 6.55
const PLASTICO := Color(0.16, 0.22, 0.27)
const MADEIRA := Color(0.24, 0.18, 0.11)

static func montar(k: RefCounted) -> void:
	pias(k)
	cabines(k)
	dml(k)
	umidade(k)

static func pias(k: RefCounted) -> void:
	Louca.lavatorio(k, Vector3(3.6, 0, -13.9), 0.0, 2.2, 3)
	# Falta o canto de baixo à direita do espelho; os cacos ficaram na bancada e no chão.
	Louca.espelho(k, Vector3(3.3, 1.55, -13.9), 0.0, Vector2(1.45, 0.75))
	Louca.espelho(k, Vector3(4.37, 1.74, -13.9), 0.0, Vector2(0.60, 0.37))
	for c in [Vector3(4.3, 0.868, -13.6), Vector3(4.55, 0.868, -13.75), Vector3(4.75, 0.008, -13.25), Vector3(4.6, 0.008, -13.1), Vector3(4.95, 0.008, -13.45)]:
		var caco: MeshInstance3D = k.bloco(c, Vector3(0.11, 0.006, 0.05), Color(0.22, 0.26, 0.25))
		caco.rotation.y = c.x * 17.0

static func cabines(k: RefCounted) -> void:
	Louca.vaso(k, Vector3(7.9, 0, -13.4), -PI / 2)
	Louca.vaso(k, Vector3(7.9, 0, -12.4), -PI / 2, false)
	Louca.vaso(k, Vector3(7.9, 0, -11.4), -PI / 2)
	for z in [-12.9, -11.9, -10.9]: Louca.divisoria(k, Vector3(7.9, 0, z), -PI / 2)
	for t in [Vector2(-13.9, -13.75), Vector2(-13.05, -12.75), Vector2(-12.05, -11.75), Vector2(-11.05, -10.9)]:
		var no: Node3D = k.grupo("Montante", Vector3(FRENTE, 0, (t.x + t.y) / 2))
		k.bloco(Vector3(0, 1.10, 0), Vector3(0.035, 1.80, t.y - t.x), Louca.PAINEL, 0.0, null, no)
		k.bloco(Vector3(0, 0.10, 0), Vector3(0.04, 0.20, 0.05), Louca.METAL, 0.0, null, no)
	Louca.porta_cabine(k, Vector3(FRENTE, 0, -13.75), -PI / 2, 0.35)
	Louca.porta_cabine(k, Vector3(FRENTE, 0, -11.75), -PI / 2, 1.57)
	porta_no_chao(k, Vector3(5.55, 0, -12.3), 1.25)

# A do meio soltou das dobradiças.
static func porta_no_chao(k: RefCounted, ponto: Vector3, giro: float) -> void:
	var no: Node3D = k.grupo("PortaNoChao", ponto, giro)
	k.bloco(Vector3(0, 0.02, 0), Vector3(0.70, 0.03, 1.75), Louca.PAINEL, 0.0, null, no)
	k.bloco(Vector3(0.28, 0.045, 0.05), Vector3(0.03, 0.025, 0.10), Louca.METAL, 0.0, null, no)

static func dml(k: RefCounted) -> void:
	Louca.divisoria(k, Vector3(7.9, 0, -10.55), -PI / 2, 1.9)
	estante_de_galoes(k, Vector3(6.55, 0, -9.1))
	tanque(k, Vector3(7.9, 0, -9.85))
	balde_com_esfregao(k, Vector3(5.75, 0, -9.45))
	k.objeto("plastic_broom", Vector3(7.65, 0, -10.35), Vector3(0.34, 1.4, 0.18), PI / 2, "Vassoura")

# Encostada na parede sul.
static func estante_de_galoes(k: RefCounted, ponto: Vector3) -> void:
	var no: Node3D = k.grupo("EstanteLimpeza", ponto, PI)
	for x in [-0.55, 0.55]: k.bloco(Vector3(x, 0.85, 0.17), Vector3(0.035, 1.70, 0.32), Louca.METAL, 0.0, null, no)
	for y in [0.15, 0.75, 1.35]: k.bloco(Vector3(0, y, 0.17), Vector3(1.10, 0.03, 0.32), Louca.METAL, 0.0, null, no)
	galao(k, no, Vector3(-0.33, 0.165, 0.17), Color(0.45, 0.45, 0.38))
	galao(k, no, Vector3(-0.08, 0.165, 0.17), PLASTICO)
	galao(k, no, Vector3(0.30, 0.765, 0.17), Color(0.45, 0.45, 0.38))
	galao(k, no, Vector3(-0.30, 1.365, 0.17), Color(0.33, 0.18, 0.10))
	k.cilindro(Vector3(0.08, 0.875, 0.17), 0.05, 0.22, Color(0.20, 0.30, 0.20), -1.0, no)
	k.colisao(ponto + Vector3(0, 0.85, -0.17), Vector3(1.14, 1.70, 0.32), 0.0, no)

static func galao(k: RefCounted, pai: Node3D, base: Vector3, cor: Color) -> void:
	k.bloco(base + Vector3(0, 0.15, 0), Vector3(0.20, 0.30, 0.24), cor, 0.035, null, pai)
	k.cilindro(base + Vector3(0.04, 0.325, 0), 0.03, 0.05, Color(0.07, 0.07, 0.06), -1.0, pai)

# Tanque de lavar pano, na parede leste.
static func tanque(k: RefCounted, ponto: Vector3) -> void:
	var no: Node3D = k.grupo("Tanque", ponto, -PI / 2)
	Louca.lisa(k.bloco(Vector3(0, 0.62, 0.25), Vector3(0.55, 0.06, 0.48), Louca.LOUCA, 0.02, null, no))
	for x in [-0.25, 0.25]: Louca.lisa(k.bloco(Vector3(x, 0.76, 0.25), Vector3(0.05, 0.24, 0.48), Louca.LOUCA, 0.015, null, no))
	for z in [0.035, 0.465]: Louca.lisa(k.bloco(Vector3(0, 0.76, z), Vector3(0.50, 0.24, 0.05), Louca.LOUCA, 0.015, null, no))
	k.bloco(Vector3(0, 0.655, 0.25), Vector3(0.44, 0.012, 0.38), Louca.SUJO, 0.0, null, no)
	Louca.lisa(k.cilindro(Vector3(0, 0.30, 0.22), 0.09, 0.60, Louca.LOUCA, 0.13, no))
	k.cilindro(Vector3(0, 1.02, 0.03), 0.018, 0.10, Louca.METAL, -1.0, no)
	k.bloco(Vector3(0, 1.06, 0.09), Vector3(0.028, 0.028, 0.14), Louca.METAL, 0.006, null, no)
	k.colisao(ponto + Vector3(-0.25, 0.44, 0), Vector3(0.50, 0.88, 0.55), 0.0, no)

static func balde_com_esfregao(k: RefCounted, ponto: Vector3) -> void:
	var no: Node3D = k.grupo("BaldeEsfregao", ponto)
	k.cilindro(Vector3(0, 0.16, 0), 0.14, 0.32, Color(0.40, 0.32, 0.08), 0.18, no)
	k.cilindro(Vector3(0, 0.322, 0), 0.165, 0.004, Color(0.05, 0.045, 0.03), -1.0, no)
	var cabo: MeshInstance3D = k.cilindro(Vector3(0.14, 0.78, 0), 0.014, 1.25, MADEIRA, -1.0, no)
	cabo.rotation.z = -0.22
	k.cilindro(Vector3(0.01, 0.34, 0), 0.09, 0.07, Color(0.30, 0.28, 0.22), 0.05, no)
	k.colisao(ponto + Vector3(0, 0.18, 0), Vector3(0.36, 0.36, 0.36), 0.0, no)

static func umidade(k: RefCounted) -> void:
	k.infiltracao(1, Vector3(5.8, 3.0, -12.6), Vector2(3.2, 3.0))
	k.infiltracao(2, Vector3(3.0, 3.0, -10.6), Vector2(2.2, 2.0))
	k.mofo(1, Vector3(5.8, 2.5, -13.9), Vector2(2.4, 1.7), Vector3(0, 0, 1))
	k.mofo(2, Vector3(2.35, 2.55, -13.9), Vector2(1.4, 1.2), Vector3(0, 0, 1))
	k.mofo(1, Vector3(7.9, 2.5, -12.0), Vector2(2.6, 1.6), Vector3(-1, 0, 0))
	k.reboco(3, Vector3(1.7, 1.7, -12.6), Vector2(2.2, 1.8), Vector3(1, 0, 0))
	k.lascas(Vector3(1.95, 0, -12.6), 0.6, 32, AREAS[0])
	k.reboco(1, Vector3(3.6, 1.8, -9.1), Vector2(2.0, 1.6), Vector3(0, 0, -1))
	k.lascas(Vector3(3.6, 0, -9.35), 0.55, 26, AREAS[0])
	k.papeis(Vector3(4.6, 0, -13.05), 0.7, 9, AREAS[0])
	k.lampada_apagada(Vector3(3.9, 3.0, -11.6), 0.3, true)
