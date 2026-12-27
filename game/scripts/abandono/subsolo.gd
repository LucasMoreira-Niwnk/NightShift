extends RefCounted
## Subsolo MÍMESIS. Aqui ninguém abandonou nada: a máquina ainda funciona, tudo
## está limpo, alinhado e pronto para uso, e não há ninguém. Por isso não entra
## poeira, mancha, papel nem peça caída, e o material é liso (sem o grão gasto).

const AREAS := [Rect2(-9, 0, 7.5, 8), Rect2(-9, -9, 7.5, 9), Rect2(-9, -20, 7.5, 11), Rect2(1.5, -2, 7.5, 10), Rect2(1.5, -20, 7.5, 10), Rect2(-5, -32, 10, 12), Rect2(-1.5, -20, 3, 29)]

const ACO := Color(0.34, 0.37, 0.38)
const ACO_ESCURO := Color(0.13, 0.15, 0.16)
const CROMO := Color(0.50, 0.53, 0.54)
const BRANCO := Color(0.60, 0.63, 0.62)
const PRETO := Color(0.025, 0.03, 0.032)

static func montar(k: RefCounted) -> void:
	laboratorio(k)
	perfis(k)
	servidores(k)
	controle(k)
	manutencao(k)
	nucleo(k)
	contencao(k)

# ------------------------------------------------------------------ salas
static func laboratorio(k: RefCounted) -> void:
	cadeira(k, Vector3(-4.4, 0, 5.55), 0.0, "CadeiraTerminal")
	cadeira(k, Vector3(-5.2, 0, 3.3), PI, "CadeiraDocumentos")
	armario_de_vidro(k, Vector3(-8.1, 0, 0.34))
	carrinho(k, Vector3(-8.5, 0, 1.55), PI / 2)
	aparelho(k, Vector3(-4.6, 1.08, 1.8))

static func perfis(k: RefCounted) -> void:
	# Uma só, no meio, a 2,5 m dos seis monitores.
	cadeira(k, Vector3(-6.35, 0, -4.5), -PI / 2, "CadeiraDosPerfis")
	mesa_de_controle(k, Vector3(-1.92, 0, -7.3), -PI / 2)

static func servidores(k: RefCounted) -> void:
	cadeira(k, Vector3(-4.2, 0, -11.05), PI, "CadeiraServidores")
	calha(k)
	cabos_no_chao(k)

static func controle(k: RefCounted) -> void:
	# O meio do console fica livre; as três foram empurradas para os lados.
	cadeira(k, Vector3(3.45, 0, 5.2), 0.5, "CadeiraA")
	cadeira(k, Vector3(6.95, 0, 5.2), -0.5, "CadeiraB")
	cadeira(k, Vector3(7.65, 0, 6.5), -PI / 2, "CadeiraC")
	armario_de_fitas(k, Vector3(8.68, 0, 2.2), -PI / 2)
	mesinha_da_prancheta(k, Vector3(2.15, 0, 6.3))

static func manutencao(k: RefCounted) -> void:
	bancada(k, Vector3(5.4, 0, -10.47), PI)
	painel_de_ferramentas(k, Vector3(5.4, 1.62, -10.1), PI)
	for y in [2.45, 2.62]:
		cano(k, Vector3(1.62, y, -19.82), Vector3(8.82, y, -19.82), 0.045)
		cano(k, Vector3(8.82, y, -19.82), Vector3(8.82, y, -10.2), 0.045)
	caixa_fechada(k, Vector3(8.45, 0, -19.3), Vector3(0.62, 0.46, 0.5), "CaixaDeBaixo")
	caixa_fechada(k, Vector3(8.45, 0.46, -19.3), Vector3(0.56, 0.40, 0.46), "CaixaDeCima")

# De propósito quase vazio.
static func nucleo(k: RefCounted) -> void:
	cadeira(k, Vector3(0, 0, -27.1), PI, "CadeiraDoNucleo")
	luminaria(k, Vector3(0, 3.0, -26.0))

static func contencao(k: RefCounted) -> void:
	# Acima das placas (topo em 2,86), que ficam na mesma parede.
	for x in [-1.33, 1.33]:
		for y in [2.895, 2.965]:
			cano(k, Vector3(x, y, -19.9), Vector3(x, y, 7.9), 0.026)
		for i in 10:
			k.bloco(Vector3(x * 1.035, 2.93, -18.6 + i * 2.8), Vector3(0.05, 0.135, 0.04), ACO_ESCURO, 0.0, liso(ACO_ESCURO))
	carrinho_hospitalar(k, Vector3(-1.06, 0, -9.3), PI / 2)
	visor_de_cela(k, Vector3(-1.38, 1.5, -11.1), PI / 2)
	visor_de_cela(k, Vector3(1.38, 1.5, -7.4), -PI / 2)

# ------------------------------------------------------------------ peças
static func liso(cor: Color, rugoso: float = 0.6, metal: float = 0.0) -> StandardMaterial3D:
	var feitos: Dictionary = preload("res://scripts/art.gd").cache("abandono_material")
	var chave := "subsolo%s%s%s" % [cor.to_html(), rugoso, metal]
	if not feitos.has(chave):
		var material := StandardMaterial3D.new()
		material.albedo_color = cor
		material.roughness = rugoso
		material.metallic = metal
		feitos[chave] = material
	return feitos[chave]

static func chapa(k: RefCounted, no: Node3D, ponto: Vector3, tamanho: Vector3, cor: Color, chanfro: float = 0.0) -> MeshInstance3D:
	return k.bloco(ponto, tamanho, cor, chanfro, liso(cor, 0.45, 0.25 if cor != BRANCO else 0.0), no)

static func tubo(k: RefCounted, no: Node3D, ponto: Vector3, raio: float, altura: float, cor: Color) -> MeshInstance3D:
	var malha: MeshInstance3D = k.cilindro(ponto, raio, altura, cor, -1.0, no)
	malha.material_override = liso(cor, 0.35, 0.35)
	return malha

# Peça de parede ou teto: não entra na lista do que precisa de apoio embaixo.
static func preso(k: RefCounted, nome: String, ponto: Vector3, giro: float = 0.0) -> Node3D:
	var no := Node3D.new()
	no.name = nome
	k.raiz.add_child(no)
	no.position = ponto
	no.rotation.y = giro
	return no

static func solido(k: RefCounted, no: Node3D, tamanho: Vector3) -> void:
	k.colisao(no.position + Vector3(0, tamanho.y / 2, 0), tamanho, no.rotation.y, no)

# `giro` 0 = sentado olhando para z maior.
static func cadeira(k: RefCounted, ponto: Vector3, giro: float, nome: String) -> void:
	k.movel("SchoolChair_01", ponto, Vector3(0.56, 0.92, 0.66), giro, nome)

static func armario_de_vidro(k: RefCounted, ponto: Vector3) -> void:
	var no: Node3D = k.grupo("ArmarioDeVidro", ponto)
	chapa(k, no, Vector3(0, 0.95, -0.20), Vector3(1.2, 1.9, 0.03), ACO)
	for x in [-0.585, 0.585]: chapa(k, no, Vector3(x, 0.95, 0), Vector3(0.03, 1.9, 0.43), BRANCO)
	for y in [0.06, 0.50, 0.95, 1.40, 1.885]:
		chapa(k, no, Vector3(0, y, 0), Vector3(1.17, 0.03, 0.42), BRANCO)
	# Frascos e caixas em fileiras iguais, sem rótulo.
	for andar in [0.515, 0.965, 1.415]:
		for i in 6:
			var x := -0.46 + i * 0.184
			if andar == 0.965:
				chapa(k, no, Vector3(x, andar + 0.09, 0.02), Vector3(0.14, 0.18, 0.22), BRANCO, 0.008)
			else:
				tubo(k, no, Vector3(x, andar + 0.09, 0.03), 0.045, 0.18, BRANCO)
				tubo(k, no, Vector3(x, andar + 0.20, 0.03), 0.022, 0.04, ACO_ESCURO)
	for x in [-0.45, -0.15, 0.15, 0.45]: chapa(k, no, Vector3(x, 0.27, 0.02), Vector3(0.26, 0.38, 0.30), ACO, 0.012)
	var vidro := StandardMaterial3D.new()
	vidro.albedo_color = Color(0.35, 0.45, 0.48, 0.14)
	vidro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vidro.roughness = 0.08
	for x in [-0.293, 0.293]:
		k.bloco(Vector3(x, 0.95, 0.214), Vector3(0.556, 1.84, 0.006), Color.WHITE, 0.0, vidro, no)
	for x in [-0.585, 0.0, 0.585]: chapa(k, no, Vector3(x, 0.95, 0.218), Vector3(0.028, 1.9, 0.016), CROMO)
	for x in [-0.05, 0.05]: chapa(k, no, Vector3(x, 1.0, 0.232), Vector3(0.018, 0.14, 0.018), ACO_ESCURO)
	solido(k, no, Vector3(1.2, 1.9, 0.44))

static func estrutura_de_carrinho(k: RefCounted, no: Node3D, largura: float, fundo: float, alturas: Array) -> void:
	var topo: float = alturas.back()
	for x in [-largura / 2 + 0.02, largura / 2 - 0.02]:
		for z in [-fundo / 2 + 0.02, fundo / 2 - 0.02]:
			tubo(k, no, Vector3(x, (topo + 0.08) / 2, z), 0.014, topo - 0.02, CROMO)
			var roda := tubo(k, no, Vector3(x, 0.05, z), 0.05, 0.03, PRETO)
			roda.rotation.z = PI / 2
	for y in alturas: chapa(k, no, Vector3(0, y, 0), Vector3(largura, 0.025, fundo), CROMO, 0.006)
	tubo(k, no, Vector3(largura / 2 + 0.04, topo + 0.04, 0), 0.012, fundo, CROMO).rotation.x = PI / 2
	for z in [-fundo / 2 + 0.02, fundo / 2 - 0.02]:
		chapa(k, no, Vector3(largura / 2 + 0.015, topo + 0.025, z), Vector3(0.06, 0.02, 0.02), CROMO)

static func carrinho(k: RefCounted, ponto: Vector3, giro: float) -> void:
	var no: Node3D = k.grupo("CarrinhoDeInstrumentos", ponto, giro)
	estrutura_de_carrinho(k, no, 0.75, 0.46, [0.30, 0.84])
	chapa(k, no, Vector3(-0.06, 0.857, 0), Vector3(0.48, 0.01, 0.32), ACO)
	for i in 7:
		tubo(k, no, Vector3(-0.25 + i * 0.065, 0.868, 0), 0.008, 0.21 if i < 4 else 0.16, CROMO).rotation.x = PI / 2
	for x in [-0.17, 0.12]: chapa(k, no, Vector3(x, 0.375, 0), Vector3(0.24, 0.12, 0.30), BRANCO, 0.01)
	solido(k, no, Vector3(0.80, 0.90, 0.48))

static func aparelho(k: RefCounted, ponto: Vector3) -> void:
	var no: Node3D = k.grupo("AparelhoDeMedicao", ponto)
	chapa(k, no, Vector3(0, 0.115, 0), Vector3(0.40, 0.23, 0.24), BRANCO, 0.015)
	chapa(k, no, Vector3(-0.07, 0.135, 0.121), Vector3(0.21, 0.12, 0.006), ACO_ESCURO)
	chapa(k, no, Vector3(-0.07, 0.135, 0.125), Vector3(0.18, 0.09, 0.004), PRETO)
	for i in 3:
		tubo(k, no, Vector3(0.115, 0.175 - i * 0.055, 0.125), 0.017, 0.022, ACO_ESCURO).rotation.x = PI / 2

static func mesa_de_controle(k: RefCounted, ponto: Vector3, giro: float) -> void:
	var no: Node3D = k.grupo("MesaDeControle", ponto, giro)
	chapa(k, no, Vector3(0, 0.90, 0), Vector3(1.5, 0.05, 0.55), ACO, 0.01)
	for x in [-0.70, 0.70]: chapa(k, no, Vector3(x, 0.44, 0), Vector3(0.06, 0.88, 0.50), ACO_ESCURO)
	chapa(k, no, Vector3(0, 0.55, -0.22), Vector3(1.36, 0.45, 0.02), ACO_ESCURO)
	var painel := Node3D.new()
	no.add_child(painel)
	painel.position = Vector3(0, 0.975, -0.07)
	painel.rotation.x = 0.35
	chapa(k, painel, Vector3.ZERO, Vector3(1.36, 0.045, 0.30), ACO_ESCURO, 0.008)
	# Seis canais, um por monitor, todos na mesma posição.
	for i in 6:
		var x := -0.55 + i * 0.22
		tubo(k, painel, Vector3(x, 0.035, -0.07), 0.024, 0.026, PRETO)
		chapa(k, painel, Vector3(x, 0.03, 0.05), Vector3(0.022, 0.016, 0.09), CROMO)
		chapa(k, painel, Vector3(x, 0.042, 0.03), Vector3(0.05, 0.02, 0.022), BRANCO)
	solido(k, no, Vector3(1.5, 1.05, 0.55))

static func calha(k: RefCounted) -> void:
	var no := preso(k, "CalhaDeCabos", Vector3(-8.55, 2.66, -14.5))
	for x in [-0.20, 0.20]: chapa(k, no, Vector3(x, 0.03, 0), Vector3(0.02, 0.09, 10.7), ACO)
	for i in 27: chapa(k, no, Vector3(0, -0.005, -5.2 + i * 0.4), Vector3(0.40, 0.015, 0.035), ACO)
	for i in 5:
		tubo(k, no, Vector3(-0.12 + i * 0.06, 0.028, 0), 0.022, 10.7, PRETO).rotation.x = PI / 2
	for i in 5: chapa(k, no, Vector3(0, 0.20, -4.6 + i * 2.3), Vector3(0.02, 0.30, 0.02), ACO_ESCURO)
	for i in 6:
		var z := -18.6 + i * 1.15
		k.fio([Vector3(-8.50, 2.68, z), Vector3(-8.42, 2.52, z), Vector3(-8.55, 2.20, z)], 0.018, PRETO)

static func cabos_no_chao(k: RefCounted) -> void:
	for i in 3:
		var z := -19.82 + i * 0.07
		k.fio([Vector3(-8.45, 0.30, z), Vector3(-8.25, 0.018, z), Vector3(-2.0 - i * 0.07, 0.018, z), Vector3(-1.72 - i * 0.04, 0.018, z + 0.12), Vector3(-1.66 - i * 0.04, 0.45, z + 0.12)], 0.016, PRETO)
	for i in 6:
		k.bloco(Vector3(-7.6 + i * 1.05, 0.022, -19.75), Vector3(0.05, 0.044, 0.26), ACO, 0.0, liso(ACO))
	var caixa := preso(k, "CaixaDeLigacao", Vector3(-1.66, 0.55, -19.66))
	chapa(k, caixa, Vector3.ZERO, Vector3(0.10, 0.24, 0.24), ACO, 0.008)

static func armario_de_fitas(k: RefCounted, ponto: Vector3, giro: float) -> void:
	var no: Node3D = k.grupo("ArmarioDeFitas", ponto, giro)
	chapa(k, no, Vector3(0, 1.0, -0.19), Vector3(2.0, 2.0, 0.02), ACO_ESCURO)
	for x in [-0.99, 0.0, 0.99]: chapa(k, no, Vector3(x, 1.0, 0), Vector3(0.025, 2.0, 0.40), ACO)
	for andar in 6: chapa(k, no, Vector3(0, 0.03 + andar * 0.39, 0), Vector3(2.0, 0.025, 0.40), ACO)
	for andar in 5:
		var base := 0.045 + andar * 0.39
		for i in 32:
			var x := -0.93 + i * 0.056 + (0.09 if i >= 16 else 0.0)
			chapa(k, no, Vector3(x, base + 0.13, 0.01), Vector3(0.048, 0.26, 0.34), PRETO, 0.004)
			k.bloco(Vector3(x, base + 0.16, 0.182), Vector3(0.032, 0.11, 0.004), BRANCO, 0.0, liso(BRANCO), no)
	solido(k, no, Vector3(2.0, 2.0, 0.42))

static func mesinha_da_prancheta(k: RefCounted, ponto: Vector3) -> void:
	var no: Node3D = k.grupo("Mesinha", ponto)
	chapa(k, no, Vector3(0, 0.73, 0), Vector3(0.55, 0.035, 0.55), ACO, 0.01)
	tubo(k, no, Vector3(0, 0.37, 0), 0.03, 0.70, CROMO)
	tubo(k, no, Vector3(0, 0.015, 0), 0.22, 0.03, ACO_ESCURO)
	solido(k, no, Vector3(0.55, 0.75, 0.55))
	k.objeto("clipboard", ponto + Vector3(0, 0.748, 0), Vector3(0.2, 0.03, 0.29), 0.0, "Prancheta")

static func bancada(k: RefCounted, ponto: Vector3, giro: float) -> void:
	var no: Node3D = k.grupo("Bancada", ponto, giro)
	chapa(k, no, Vector3(0, 0.90, 0), Vector3(2.4, 0.07, 0.70), ACO, 0.012)
	for x in [-1.14, 1.14]:
		for z in [-0.30, 0.30]: chapa(k, no, Vector3(x, 0.44, z), Vector3(0.07, 0.87, 0.07), ACO_ESCURO)
	chapa(k, no, Vector3(0, 0.25, 0), Vector3(2.28, 0.03, 0.62), ACO_ESCURO)
	for x in [-0.6, 0.0, 0.6]: chapa(k, no, Vector3(x, 0.385, 0), Vector3(0.46, 0.24, 0.40), ACO, 0.012)
	# Morsa numa ponta, parafusadeira alinhada com a borda na outra.
	chapa(k, no, Vector3(-0.95, 0.975, 0.18), Vector3(0.18, 0.08, 0.22), ACO_ESCURO, 0.015)
	for z in [0.13, 0.27]: chapa(k, no, Vector3(-0.95, 1.05, z), Vector3(0.20, 0.09, 0.045), ACO_ESCURO, 0.008)
	tubo(k, no, Vector3(-0.95, 0.99, 0.35), 0.009, 0.18, CROMO).rotation.z = PI / 2
	chapa(k, no, Vector3(0.75, 0.975, 0.10), Vector3(0.36, 0.08, 0.20), ACO_ESCURO, 0.02)
	solido(k, no, Vector3(2.4, 0.95, 0.70))

static func painel_de_ferramentas(k: RefCounted, ponto: Vector3, giro: float) -> void:
	var no := preso(k, "PainelDeFerramentas", ponto, giro)
	chapa(k, no, Vector3(0, 0, 0.015), Vector3(2.4, 0.95, 0.03), BRANCO)
	# Chaves de boca, da maior para a menor, penduradas na mesma linha.
	for i in 6:
		var x := -1.05 + i * 0.13
		var comprimento := 0.44 - i * 0.04
		chapa(k, no, Vector3(x, 0.30 - comprimento / 2, 0.042), Vector3(0.028, comprimento, 0.014), ACO_ESCURO)
		for y in [0.30, 0.30 - comprimento]:
			tubo(k, no, Vector3(x, y, 0.042), 0.042 - i * 0.003, 0.014, ACO_ESCURO).rotation.x = PI / 2
	# Chaves de fenda.
	for i in 5:
		var x := -0.12 + i * 0.11
		tubo(k, no, Vector3(x, 0.22, 0.05), 0.024, 0.14, PRETO)
		tubo(k, no, Vector3(x, 0.07, 0.05), 0.008, 0.18, ACO_ESCURO)
	# Martelos e serrote.
	for x in [0.55, 0.75]:
		chapa(k, no, Vector3(x, 0.06, 0.045), Vector3(0.035, 0.42, 0.028), PRETO)
		chapa(k, no, Vector3(x, 0.28, 0.055), Vector3(0.15, 0.065, 0.05), ACO_ESCURO, 0.01)
	chapa(k, no, Vector3(1.02, 0.22, 0.045), Vector3(0.20, 0.14, 0.028), PRETO, 0.02)
	chapa(k, no, Vector3(1.02, -0.08, 0.04), Vector3(0.12, 0.46, 0.008), ACO)
	for i in 9:
		chapa(k, no, Vector3(-1.0 + i * 0.25, -0.34, 0.075), Vector3(0.16, 0.12, 0.09), ACO, 0.008)

static func caixa_fechada(k: RefCounted, ponto: Vector3, tamanho: Vector3, nome: String) -> void:
	var no: Node3D = k.grupo(nome, ponto)
	chapa(k, no, Vector3(0, tamanho.y / 2, 0), tamanho, ACO, 0.02)
	chapa(k, no, Vector3(0, tamanho.y - 0.07, 0), Vector3(tamanho.x + 0.008, 0.016, tamanho.z + 0.008), ACO_ESCURO)
	for x in [-0.16, 0.16]: chapa(k, no, Vector3(x, tamanho.y - 0.09, tamanho.z / 2 + 0.008), Vector3(0.05, 0.07, 0.016), CROMO)
	solido(k, no, tamanho)

static func cano(k: RefCounted, de: Vector3, ate: Vector3, raio: float) -> void:
	var malha: MeshInstance3D = k.cilindro((de + ate) / 2, raio, de.distance_to(ate), ACO, -1.0)
	malha.material_override = liso(ACO, 0.4, 0.5)
	malha.quaternion = Quaternion(Vector3.UP, (ate - de).normalized())

static func luminaria(k: RefCounted, ponto: Vector3) -> void:
	var no := preso(k, "LuminariaDeTeto", ponto)
	chapa(k, no, Vector3(0, -0.04, 0), Vector3(1.3, 0.08, 0.45), ACO, 0.012)
	k.bloco(Vector3(0, -0.083, 0), Vector3(1.18, 0.012, 0.35), BRANCO, 0.0, liso(BRANCO, 0.25), no)

static func carrinho_hospitalar(k: RefCounted, ponto: Vector3, giro: float) -> void:
	var no: Node3D = k.grupo("CarrinhoHospitalar", ponto, giro)
	estrutura_de_carrinho(k, no, 0.95, 0.52, [0.28, 0.58, 0.88])
	for x in [-0.22, 0.20]: chapa(k, no, Vector3(x, 0.945, 0), Vector3(0.32, 0.10, 0.34), BRANCO, 0.012)
	chapa(k, no, Vector3(0, 0.66, 0), Vector3(0.70, 0.13, 0.40), BRANCO, 0.04)
	solido(k, no, Vector3(1.0, 1.0, 0.54))

# Chapa rente à parede com uma fresta escura. Não é porta: não tem maçaneta.
static func visor_de_cela(k: RefCounted, ponto: Vector3, giro: float) -> void:
	var no := preso(k, "VisorDeCela", ponto, giro)
	chapa(k, no, Vector3(0, 0, 0.012), Vector3(0.52, 0.66, 0.024), ACO, 0.008)
	chapa(k, no, Vector3(0, 0.08, 0.027), Vector3(0.34, 0.22, 0.008), ACO_ESCURO)
	k.bloco(Vector3(0, 0.08, 0.033), Vector3(0.28, 0.16, 0.006), PRETO, 0.0, liso(PRETO, 0.12), no)
	for x in [-0.22, 0.22]:
		for y in [-0.29, 0.29]: tubo(k, no, Vector3(x, y, 0.028), 0.014, 0.012, CROMO).rotation.x = PI / 2
