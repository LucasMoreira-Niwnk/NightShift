extends RefCounted
## Recepção. A portaria foi largada com o quadro de chaves vazio, e a espera
## virou depósito de quem ia levar as coisas embora e não voltou.
## Roda também na cópia do cap. 4: só o que depende de móvel fica em `not k.copia`.

const AREAS := [Rect2(-8, 4, 16, 8)]
const TAMPO := 1.08
# Os bancos do meio da espera são um pouco maiores que o do canto.
const ASSENTO := 0.732
const ASSENTO_CANTO := 0.651
const MADEIRA := Color(0.33, 0.23, 0.13)
const LATAO := Color(0.55, 0.45, 0.22)
const FERRO := Color(0.09, 0.10, 0.09)

static func montar(k: RefCounted) -> void:
	portaria_largada(k)
	mudanca_interrompida(k)
	porta_da_rua(k)
	umidade(k)
	luzes_queimadas(k)

static func portaria_largada(k: RefCounted) -> void:
	quadro_de_chaves(k, Vector3(-6.4, 1.62, 4.135))
	k.papeis(Vector3(-4.5, 0, 6.45), 0.75, 14, AREAS[0])
	if k.copia: return
	# Faixa de pó na frente do tampo; o vazio é de um livro que levaram.
	k.poeira(-6.15, 7.68, -5.35, 8.0, TAMPO)
	k.poeira(-4.93, 7.68, -3.30, 8.0, TAMPO)
	k.poeira(-5.35, 7.68, -4.93, 7.73, TAMPO)
	k.poeira(-5.35, 7.96, -4.93, 8.0, TAMPO)
	k.poeira(-3.58, 7.05, -3.28, 7.68, TAMPO)

# Na parede: blocos soltos, porque não tem apoio embaixo.
static func quadro_de_chaves(k: RefCounted, centro: Vector3) -> void:
	k.bloco(centro, Vector3(0.90, 0.66, 0.03), MADEIRA)
	for lado in [-1.0, 1.0]:
		k.bloco(centro + Vector3(0.465 * lado, 0, 0.012), Vector3(0.04, 0.73, 0.05), MADEIRA.darkened(0.35))
		k.bloco(centro + Vector3(0, 0.345 * lado, 0.012), Vector3(0.93, 0.04, 0.05), MADEIRA.darkened(0.35))
	for linha in 3:
		for coluna in 5:
			var p := centro + Vector3(-0.32 + coluna * 0.16, 0.18 - linha * 0.19, 0.022)
			k.bloco(p + Vector3(0, 0.032, 0), Vector3(0.07, 0.03, 0.014), Color(0.52, 0.5, 0.42))
			k.bloco(p, Vector3(0.018, 0.058, 0.016), LATAO)
			k.bloco(p + Vector3(0, -0.022, 0.016), Vector3(0.018, 0.018, 0.032), LATAO)

static func mudanca_interrompida(k: RefCounted) -> void:
	k.movel("cardboard_box_01", Vector3(-7.45, 0, 11.45), Vector3(0.6, 0.48, 0.5), 0.08, "CaixaBase")
	k.objeto("cardboard_box_01", Vector3(-7.42, 0.48, 11.45), Vector3(0.46, 0.38, 0.44), -0.3, "CaixaDeCima")
	k.movel("cardboard_box_01", Vector3(-6.68, 0, 11.42), Vector3(0.52, 0.42, 0.5), -0.18, "CaixaDoLado")
	k.tombado("cardboard_box_01", Vector3(-7.25, 0, 10.45), Vector3(0.44, 0.4, 0.52), Vector3(0, 0, PI / 2), 0.5, "CaixaVirada")
	k.tombado("SchoolChair_01", Vector3(-6.15, 0, 10.55), Vector3(0.56, 0.92, 0.66), Vector3(0, 0, PI / 2), -0.6, "CadeiraDeLado")
	k.papeis(Vector3(-6.85, 0, 10.0), 0.6, 9, AREAS[0])
	# Jornal largado no banco que as duas recepções têm.
	k.papeis(Vector3(6.55, ASSENTO_CANTO, 4.45), 0.14, 3, Rect2(6.05, 4.05, 1.1, 0.75))
	k.papeis(Vector3(5.75, 0, 4.85), 0.4, 4, AREAS[0])
	if k.copia: return
	k.objeto("cardboard_box_01", Vector3(6.15, ASSENTO, 9.75), Vector3(0.44, 0.34, 0.48), 0.2, "CaixaNoBanco")
	k.objeto("binder_notebook", Vector3(6.15, ASSENTO, 10.35), Vector3(0.24, 0.05, 0.31), 0.35, "PastaNoBanco")
	k.objeto("binder_notebook", Vector3(6.17, ASSENTO + 0.05, 10.34), Vector3(0.24, 0.05, 0.31), -0.2, "PastaDeCima")

static func porta_da_rua(k: RefCounted) -> void:
	porta_guarda_chuva(k, Vector3(1.35, 0, 11.68))
	capacho_enrolado(k, Vector3(-1.5, 0, 11.76))

# Vazio: só o aro, as quatro hastes e a bandeja do fundo.
static func porta_guarda_chuva(k: RefCounted, ponto: Vector3) -> void:
	var no: Node3D = k.grupo("PortaGuardaChuva", ponto)
	k.bloco(Vector3(0, 0.025, 0), Vector3(0.34, 0.05, 0.24), FERRO, 0.01, null, no)
	for x in [-0.15, 0.15]:
		for z in [-0.10, 0.10]:
			k.cilindro(Vector3(x, 0.32, z), 0.011, 0.56, FERRO, -1.0, no)
	for y in [0.42, 0.60]:
		for z in [-0.10, 0.10]:
			k.bloco(Vector3(0, y, z), Vector3(0.32, 0.022, 0.022), FERRO, 0.0, null, no)
		for x in [-0.15, 0.0, 0.15]:
			k.bloco(Vector3(x, y, 0), Vector3(0.018, 0.018, 0.21), FERRO, 0.0, null, no)
	k.colisao(ponto + Vector3(0, 0.31, 0), Vector3(0.34, 0.62, 0.24), 0.0, no)

static func capacho_enrolado(k: RefCounted, ponto: Vector3) -> void:
	var no: Node3D = k.grupo("CapachoEnrolado", ponto, 0.06)
	var cor := Color(0.17, 0.13, 0.09)
	var rolo: MeshInstance3D = k.cilindro(Vector3(0, 0.095, 0), 0.095, 0.95, cor, -1.0, no)
	rolo.rotation.z = PI / 2
	for x in [-0.478, 0.478]:
		var miolo: MeshInstance3D = k.cilindro(Vector3(x, 0.095, 0), 0.055, 0.012, cor.darkened(0.6), -1.0, no)
		miolo.rotation.z = PI / 2
	for x in [-0.28, 0.28]:
		var amarra: MeshInstance3D = k.cilindro(Vector3(x, 0.095, 0), 0.099, 0.025, Color(0.36, 0.31, 0.2), -1.0, no)
		amarra.rotation.z = PI / 2
	k.colisao(ponto + Vector3(0, 0.095, 0), Vector3(0.97, 0.19, 0.19), 0.06, no)

static func umidade(k: RefCounted) -> void:
	k.infiltracao(1, Vector3(-5.6, 3.0, 10.0), Vector2(4.0, 3.4))
	k.infiltracao(2, Vector3(5.8, 3.0, 5.6), Vector2(2.4, 2.2))
	k.reboco(3, Vector3(-7.9, 1.9, 8.0), Vector2(1.8, 1.7), Vector3(1, 0, 0))
	k.lascas(Vector3(-7.65, 0, 8.0), 0.55, 24, AREAS[0])
	k.reboco(2, Vector3(5.35, 1.75, 4.11), Vector2(2.0, 1.7), Vector3(0, 0, 1))
	k.lascas(Vector3(5.35, 0, 4.35), 0.5, 20, AREAS[0])
	k.mofo(1, Vector3(7.0, 2.6, 4.11), Vector2(2.2, 1.3), Vector3(0, 0, 1))
	k.mofo(2, Vector3(7.9, 2.55, 4.7), Vector2(1.6, 1.3), Vector3(-1, 0, 0))
	k.mofo(2, Vector3(-7.9, 2.6, 11.3), Vector2(1.8, 1.3), Vector3(1, 0, 0))

static func luzes_queimadas(k: RefCounted) -> void:
	k.lampada_apagada(Vector3(-4.6, 3.0, 6.2))
	k.lampada_apagada(Vector3(4.8, 3.0, 8.4), PI / 2, true)
