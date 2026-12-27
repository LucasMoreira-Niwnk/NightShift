extends RefCounted
## Sala de reuniões, 2º andar. A última reunião nunca foi recolhida: o café ficou
## no aparador, o quadro mal apagado e o cavalete aberto no canto.
## A tela de projeção já vem do cenário (parede norte), por isso não há outra aqui.

const AREAS := [Rect2(1.6, -9, 6.4, 14)]
const MADEIRA := Color(0.23, 0.15, 0.09)
const METAL := Color(0.34, 0.35, 0.33)
const PAPEL := Color(0.52, 0.51, 0.45)

static func montar(k: RefCounted) -> void:
	aparador(k, Vector3(3.6, 0, 4.66))
	quadro_branco(k, Vector3(1.71, 1.55, 1.9))
	cavalete(k, Vector3(2.35, 0, 3.75), 2.36)
	vaso_seco(k, Vector3(7.4, 0, -8.4))
	k.papeis(Vector3(3.9, 0, 3.8), 0.8, 11, AREAS[0])
	umidade(k)
	k.lampada_apagada(Vector3(4.8, 3.0, -6.2), 0.0, true)
	k.lampada_apagada(Vector3(4.8, 3.0, 2.2))

# O modelo sai verde; a tinta de planta morta é a mesma do resto do prédio.
static func vaso_seco(k: RefCounted, ponto: Vector3) -> void:
	var no: Node3D = k.movel("potted_plant_01", ponto, Vector3(0.7, 1.1, 0.7), 0.4, "VasoSeco")
	preload("res://scripts/abandono/abandono.gd").tingir(no, Color(0.62, 0.40, 0.20), ["leaves", "stem"])

# Móvel baixo de três portas, com a bandeja do café. `ponto`: meio, no chão.
static func aparador(k: RefCounted, ponto: Vector3) -> void:
	var no: Node3D = k.grupo("Aparador", ponto, PI)
	k.bloco(Vector3(0, 0.45, 0), Vector3(1.6, 0.70, 0.44), MADEIRA, 0.01, null, no)
	k.bloco(Vector3(0, 0.82, 0), Vector3(1.66, 0.04, 0.48), Color(0.28, 0.19, 0.11), 0.008, null, no)
	k.bloco(Vector3(0, 0.05, 0), Vector3(1.5, 0.10, 0.38), Color(0.08, 0.06, 0.045), 0.0, null, no)
	for i in [-1, 0, 1]:
		k.bloco(Vector3(i * 0.52, 0.45, 0.226), Vector3(0.49, 0.62, 0.012), Color(0.26, 0.17, 0.10), 0.004, null, no)
		k.bloco(Vector3(i * 0.52 + 0.17, 0.52, 0.24), Vector3(0.022, 0.09, 0.018), METAL, 0.004, null, no)
	k.colisao(ponto + Vector3(0, 0.42, 0), Vector3(1.66, 0.84, 0.48), 0.0, no)
	cafe(k, ponto + Vector3(0.25, 0.84, 0))
	k.objeto("binder_notebook", ponto + Vector3(-0.5, 0.84, -0.02), Vector3(0.24, 0.05, 0.31), 0.35)
	k.poeira(ponto.x - 0.33, ponto.z - 0.22, ponto.x - 0.1, ponto.z + 0.22, 0.84)

# Garrafa térmica, bandeja e copos; um deles tombado.
static func cafe(k: RefCounted, ponto: Vector3) -> void:
	var no: Node3D = k.grupo("Cafe", ponto)
	k.bloco(Vector3(0.08, 0.008, 0), Vector3(0.62, 0.016, 0.34), METAL, 0.004, null, no)
	k.cilindro(Vector3(-0.12, 0.15, 0), 0.075, 0.27, Color(0.36, 0.10, 0.08), -1.0, no)
	k.cilindro(Vector3(-0.12, 0.305, 0), 0.075, 0.045, Color(0.07, 0.07, 0.065), 0.045, no)
	k.cilindro(Vector3(-0.12, 0.345, 0), 0.04, 0.035, Color(0.07, 0.07, 0.065), -1.0, no)
	k.bloco(Vector3(-0.215, 0.17, 0), Vector3(0.025, 0.17, 0.03), Color(0.07, 0.07, 0.065), 0.008, null, no)
	for p in [Vector2(0.07, -0.08), Vector2(0.15, 0.07), Vector2(0.24, -0.05)]:
		k.cilindro(Vector3(p.x, 0.055, p.y), 0.027, 0.078, PAPEL, 0.035, no)
		k.cilindro(Vector3(p.x, 0.095, p.y), 0.029, 0.002, Color(0.13, 0.08, 0.04), -1.0, no)
	var caido: MeshInstance3D = k.cilindro(Vector3(0.33, 0.049, 0.09), 0.027, 0.078, PAPEL, 0.035, no)
	caido.rotation = Vector3(PI / 2, 0.7, 0)

# Branco e papel sem o grão de tinta velha, que os faz parecer cortiça.
static func liso(cor: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	material.roughness = 0.6
	return material

# Na parede oeste (`ponto`: centro, na face). Só as sombras do que foi apagado.
static func quadro_branco(k: RefCounted, ponto: Vector3) -> void:
	var no := Node3D.new()
	no.name = "QuadroBranco"
	k.raiz.add_child(no)
	no.position = ponto
	no.rotation.y = PI / 2
	k.bloco(Vector3(0, 0, 0.012), Vector3(1.66, 1.06, 0.024), METAL, 0.006, null, no)
	k.bloco(Vector3(0, 0, 0.027), Vector3(1.58, 0.98, 0.008), Color.WHITE, 0.0, liso(Color(0.55, 0.56, 0.52)), no)
	# Nada de traço que pareça escrita: borrões largos e quase da cor do fundo.
	for b in [[-0.42, 0.18, 0.46, 0.15, 0.10], [-0.30, 0.05, 0.34, 0.10, -0.14], [0.30, -0.17, 0.55, 0.19, -0.06], [0.45, 0.24, 0.24, 0.11, 0.2]]:
		var borrao: MeshInstance3D = k.bloco(Vector3(b[0], b[1], 0.0315 + b[4] * 0.001), Vector3(b[2], b[3], 0.001), Color.WHITE, 0.0, liso(Color(0.525, 0.535, 0.50)), no)
		borrao.rotation.z = b[4]
	k.bloco(Vector3(0, -0.53, 0.06), Vector3(1.2, 0.025, 0.08), METAL, 0.004, null, no)
	k.bloco(Vector3(0.25, -0.50, 0.065), Vector3(0.13, 0.025, 0.025), Color(0.07, 0.09, 0.16), 0.008, null, no)
	k.bloco(Vector3(-0.28, -0.492, 0.065), Vector3(0.15, 0.045, 0.055), Color(0.16, 0.14, 0.12), 0.008, null, no)

# Flip-chart de três pés com a folha em branco, uma já meio virada para trás.
static func cavalete(k: RefCounted, ponto: Vector3, giro: float) -> void:
	var no: Node3D = k.grupo("Cavalete", ponto, giro)
	for lado in [-1.0, 1.0]:
		var pe: MeshInstance3D = k.bloco(Vector3(lado * 0.34, 0.875, 0.10), Vector3(0.03, 1.77, 0.03), METAL, 0.006, null, no)
		pe.rotation.x = -0.11
	var traseiro: MeshInstance3D = k.bloco(Vector3(0, 0.83, -0.22), Vector3(0.03, 1.72, 0.03), METAL, 0.006, null, no)
	traseiro.rotation.x = 0.30
	var tabua: MeshInstance3D = k.bloco(Vector3(0, 1.28, 0.072), Vector3(0.72, 0.94, 0.02), Color(0.22, 0.23, 0.22), 0.004, null, no)
	tabua.rotation.x = -0.11
	var folha: MeshInstance3D = k.bloco(Vector3(0.0, 1.25, 0.092), Vector3(0.62, 0.84, 0.006), PAPEL, 0.0, liso(PAPEL), no)
	folha.rotation = Vector3(-0.11, 0, -0.025)
	k.bloco(Vector3(0, 1.70, 0.04), Vector3(0.66, 0.07, 0.05), Color(0.09, 0.09, 0.085), 0.008, null, no)
	k.bloco(Vector3(0, 0.80, 0.16), Vector3(0.76, 0.025, 0.07), METAL, 0.004, null, no)
	k.colisao(ponto + Vector3(0, 0.88, 0), Vector3(0.78, 1.76, 0.5), giro, no)

# Canto noroeste: a água desce pelo teto, o reboco cai.
static func umidade(k: RefCounted) -> void:
	k.infiltracao(2, Vector3(2.9, 3.0, -7.8), Vector2(2.8, 2.6))
	k.reboco(1, Vector3(1.7, 1.9, -7.4), Vector2(2.2, 1.9), Vector3(1, 0, 0))
	k.mofo(2, Vector3(1.7, 2.55, -8.2), Vector2(1.8, 1.4), Vector3(1, 0, 0))
	k.mofo(1, Vector3(2.5, 2.6, -8.9), Vector2(1.9, 1.3), Vector3(0, 0, 1))
	k.lascas(Vector3(1.98, 0, -7.4), 0.55, 30, AREAS[0])
