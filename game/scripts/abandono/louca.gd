extends RefCounted
## Louça e divisórias dos banheiros, feitas por código (nenhum modelo do projeto
## serve). `giro` 0 = de costas para a parede norte (z menor), virado para z maior.

const LOUCA := Color(0.62, 0.61, 0.54)
const SUJO := Color(0.30, 0.27, 0.19)
const METAL := Color(0.36, 0.37, 0.34)
const PAINEL := Color(0.31, 0.37, 0.33)

# Louça é lisa: o material comum do projeto tem grão de tinta velha.
static func lisa(malha: MeshInstance3D) -> void:
	var feitos: Dictionary = preload("res://scripts/art.gd").cache("abandono_material")
	if not feitos.has("louca"):
		var material := StandardMaterial3D.new()
		material.albedo_color = LOUCA
		material.roughness = 0.38
		feitos["louca"] = material
	malha.material_override = feitos["louca"]

# `ponto`: encostado na parede, no chão. Ocupa 0,42 x 0,70. `tampa` false = sem assento.
static func vaso(k: RefCounted, ponto: Vector3, giro: float, tampa: bool = true) -> Node3D:
	var no: Node3D = k.grupo("Vaso", ponto, giro)
	lisa(k.bloco(Vector3(0, 0.60, 0.10), Vector3(0.40, 0.38, 0.18), LOUCA, 0.03, null, no))
	lisa(k.bloco(Vector3(0, 0.805, 0.10), Vector3(0.43, 0.035, 0.205), LOUCA, 0.012, null, no))
	k.bloco(Vector3(0.11, 0.835, 0.10), Vector3(0.05, 0.025, 0.05), METAL, 0.01, null, no)
	lisa(k.cilindro(Vector3(0, 0.10, 0.40), 0.14, 0.20, LOUCA, 0.11, no))
	lisa(k.cilindro(Vector3(0, 0.29, 0.42), 0.11, 0.18, LOUCA, 0.205, no))
	lisa(k.cilindro(Vector3(0, 0.392, 0.42), 0.205, 0.025, LOUCA, -1.0, no))
	k.cilindro(Vector3(0, 0.408, 0.42), 0.145, 0.004, SUJO, -1.0, no)
	lisa(k.bloco(Vector3(0, 0.32, 0.22), Vector3(0.24, 0.16, 0.16), LOUCA, 0.03, null, no))
	if tampa:
		var levantada: MeshInstance3D = k.bloco(Vector3(0, 0.62, 0.235), Vector3(0.36, 0.42, 0.022), Color(0.42, 0.41, 0.35), 0.01, null, no)
		levantada.rotation.x = -0.10
	k.colisao(ponto + Basis(Vector3.UP, giro) * Vector3(0, 0.42, 0.34), Vector3(0.42, 0.84, 0.66), giro, no)
	return no

# Bancada com `cubas` cubas e torneira. `ponto`: meio da bancada, na parede, no chão.
static func lavatorio(k: RefCounted, ponto: Vector3, giro: float, largura: float, cubas: int) -> Node3D:
	var no: Node3D = k.grupo("Lavatorio", ponto, giro)
	k.bloco(Vector3(0, 0.84, 0.25), Vector3(largura, 0.05, 0.50), Color(0.40, 0.39, 0.35), 0.01, null, no)
	k.bloco(Vector3(0, 0.95, 0.012), Vector3(largura, 0.17, 0.024), Color(0.40, 0.39, 0.35), 0.005, null, no)
	for lado in [-1.0, 1.0]: k.bloco(Vector3(lado * (largura / 2 - 0.03), 0.41, 0.24), Vector3(0.05, 0.82, 0.42), PAINEL, 0.0, null, no)
	for i in cubas:
		var x := (i + 0.5) * largura / cubas - largura / 2
		lisa(k.cilindro(Vector3(x, 0.872, 0.27), 0.185, 0.02, LOUCA, -1.0, no))
		k.cilindro(Vector3(x, 0.8835, 0.27), 0.155, 0.004, SUJO, -1.0, no)
		k.cilindro(Vector3(x, 0.887, 0.27), 0.024, 0.004, Color(0.05, 0.05, 0.045), -1.0, no)
		k.cilindro(Vector3(x, 0.94, 0.06), 0.016, 0.15, METAL, -1.0, no)
		k.bloco(Vector3(x, 1.01, 0.12), Vector3(0.026, 0.024, 0.15), METAL, 0.006, null, no)
		k.cilindro(Vector3(x, 0.60, 0.20), 0.022, 0.46, METAL, -1.0, no)
	k.colisao(ponto + Basis(Vector3.UP, giro) * Vector3(0, 0.45, 0.25), Vector3(largura, 0.90, 0.50), giro, no)
	return no

# Espelho manchado; sem reflexo de propósito. `ponto`: centro, na face da parede.
static func espelho(k: RefCounted, ponto: Vector3, giro: float, tamanho: Vector2) -> void:
	var no := Node3D.new()
	no.name = "Espelho"
	k.raiz.add_child(no)
	no.position = ponto
	no.rotation.y = giro
	k.bloco(Vector3(0, 0, 0.012), Vector3(tamanho.x + 0.04, tamanho.y + 0.04, 0.02), METAL, 0.0, null, no)
	var vidro := StandardMaterial3D.new()
	vidro.albedo_color = Color(0.13, 0.15, 0.14)
	vidro.roughness = 0.32
	vidro.metallic = 0.45
	k.bloco(Vector3(0, 0, 0.026), Vector3(tamanho.x, tamanho.y, 0.01), Color.WHITE, 0.0, vidro, no)

# Divisória entre cabines, saindo da parede para a frente.
static func divisoria(k: RefCounted, ponto: Vector3, giro: float, fundo: float = 1.35) -> void:
	var no: Node3D = k.grupo("Divisoria", ponto, giro)
	k.bloco(Vector3(0, 1.10, fundo / 2), Vector3(0.035, 1.80, fundo), PAINEL, 0.0, null, no)
	k.bloco(Vector3(0, 0.10, fundo - 0.05), Vector3(0.04, 0.20, 0.05), METAL, 0.0, null, no)
	k.bloco(Vector3(0, 0.10, 0.08), Vector3(0.04, 0.20, 0.05), METAL, 0.0, null, no)
	k.colisao(ponto + Basis(Vector3.UP, giro) * Vector3(0, 1.0, fundo / 2), Vector3(0.05, 2.0, fundo), giro, no)

# Porta de cabine, presa em `ponto` (dobradiça, no chão). `abertura` 0 = fechada
# ao longo de +x; positivo abre para dentro da cabine. Sem interação.
static func porta_cabine(k: RefCounted, ponto: Vector3, giro: float, abertura: float, largura: float = 0.70) -> void:
	var no := Node3D.new()
	no.name = "PortaCabine"
	k.raiz.add_child(no)
	no.position = ponto
	no.rotation.y = giro + abertura
	k.bloco(Vector3(largura / 2, 1.10, 0), Vector3(largura, 1.75, 0.03), PAINEL, 0.0, null, no)
	k.bloco(Vector3(largura - 0.07, 1.05, 0.03), Vector3(0.03, 0.10, 0.03), METAL, 0.0, null, no)
	k.colisao(ponto + Basis(Vector3.UP, giro + abertura) * Vector3(largura / 2, 1.0, 0), Vector3(largura, 2.0, 0.05), giro + abertura, no)
