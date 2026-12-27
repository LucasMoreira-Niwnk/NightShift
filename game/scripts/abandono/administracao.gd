extends RefCounted
## Administração, 2º andar. O pessoal saiu no meio do expediente: um posto ficou
## montado, outro foi levado, e o arquivo morto estava sendo encaixotado.

const AREAS := [Rect2(-8, -13, 6.4, 8)]
const MESA := 1.08
const ARQUIVO := 1.25
# A tábua do arquivo fica abaixo do arco de metal; a tampa da caixa, abaixo da borda.
const TABUA := 1.166
const TAMPA := 0.365

static func montar(k: RefCounted) -> void:
	posto_com_monitor(k)
	posto_levado(k)
	arquivo_revirado(k)
	encaixotamento(k)
	umidade(k)
	k.lampada_apagada(Vector3(-2.9, 3.0, -11.0), PI / 2, true)

# Parede leste, entre a porta e o canto nordeste.
static func posto_com_monitor(k: RefCounted) -> void:
	k.movel("metal_office_desk", Vector3(-2.2, 0, -11.05), Vector3(1.6, MESA, 0.95), PI / 2, "MesaDoMonitor")
	k.objeto("innerscene/crt_monitor", Vector3(-2.08, MESA, -11.2), Vector3(0.46, 0.42, 0.44), -PI / 2)
	k.objeto("office_notepads", Vector3(-2.3, MESA, -10.55), Vector3(0.3, 0.05, 0.24), -1.2)
	k.poeira(-2.66, -11.83, -1.74, -11.5, MESA)
	k.movel("SchoolChair_01", Vector3(-3.1, 0, -10.3), Vector3(0.56, 0.92, 0.66), PI / 2 + 0.55, "CadeiraAfastada")

# Canto sudeste: levaram o computador e a marca limpa ficou na poeira.
static func posto_levado(k: RefCounted) -> void:
	k.movel("metal_office_desk", Vector3(-2.6, 0, -5.6), Vector3(1.6, MESA, 0.95), 0.0, "MesaVazia")
	k.poeira(-3.36, -6.03, -2.92, -5.16, MESA)
	k.poeira(-2.36, -6.03, -1.84, -5.16, MESA)
	k.poeira(-2.92, -6.03, -2.36, -5.78, MESA)
	k.poeira(-2.92, -5.34, -2.36, -5.16, MESA)
	k.tombado("SchoolChair_01", Vector3(-2.75, 0, -6.95), Vector3(0.56, 0.92, 0.66), Vector3(-PI / 2, 0, 0), 2.5, "CadeiraCaida")

# Parede norte: o único ponto com papel no chão.
static func arquivo_revirado(k: RefCounted) -> void:
	k.movel("drawer_cabinet", Vector3(-6.5, 0, -12.6), Vector3(1.15, ARQUIVO, 0.55), 0.0, "ArquivoNorte")
	k.objeto("binder_notebook", Vector3(-6.8, TABUA, -12.6), Vector3(0.24, 0.05, 0.31), 0.3)
	k.objeto("binder_notebook", Vector3(-6.78, TABUA + 0.05, -12.6), Vector3(0.24, 0.05, 0.31), -0.15)
	k.objeto("kenney/books", Vector3(-6.25, TABUA, -12.65), Vector3(0.3, 0.28, 0.25))
	for pasta in [[-6.9, -12.05, 0.7], [-6.55, -11.8, -0.4], [-6.3, -12.15, 1.9], [-6.75, -11.45, 2.6]]:
		k.objeto("binder_notebook", Vector3(pasta[0], 0, pasta[1]), Vector3(0.24, 0.05, 0.31), pasta[2])
	k.papeis(Vector3(-6.55, 0, -11.75), 0.8, 18, AREAS[0])

# Segundo gaveteiro e as caixas que não chegaram a sair.
static func encaixotamento(k: RefCounted) -> void:
	k.movel("drawer_cabinet", Vector3(-1.99, 0, -7.3), Vector3(1.15, ARQUIVO, 0.55), -PI / 2, "ArquivoLeste")
	k.objeto("binder_notebook", Vector3(-1.98, TABUA, -7.55), Vector3(0.24, 0.05, 0.31), PI / 2 + 0.2)
	k.objeto("book_encyclopedia_set_01", Vector3(-1.95, TABUA, -7.05), Vector3(0.8, 0.22, 0.21), -PI / 2)
	k.movel("cardboard_box_01", Vector3(-7.6, 0, -5.45), Vector3(0.46, 0.4, 0.55), 0.1, "CaixaMeioCheia")
	k.objeto("binder_notebook", Vector3(-7.63, TAMPA, -5.5), Vector3(0.24, 0.05, 0.31), 0.2)
	k.objeto("binder_notebook", Vector3(-7.6, TAMPA + 0.05, -5.47), Vector3(0.24, 0.05, 0.31), -0.25)
	k.movel("cardboard_box_01", Vector3(-7.55, 0, -6.1), Vector3(0.45, 0.42, 0.5), -0.25, "CaixaFechada")
	k.objeto("kenney/trashcan", Vector3(-3.25, 0, -12.6), Vector3(0.3, 0.4, 0.3))

static func umidade(k: RefCounted) -> void:
	k.infiltracao(1, Vector3(-6.6, 3.0, -11.6), Vector2(2.6, 2.4))
	k.infiltracao(2, Vector3(-2.8, 3.0, -6.2), Vector2(2.0, 2.0))
	k.mofo(1, Vector3(-7.0, 2.55, -12.9), Vector2(1.9, 1.3), Vector3(0, 0, 1))
	k.mofo(2, Vector3(-7.9, 2.55, -12.0), Vector2(1.7, 1.3), Vector3(1, 0, 0))
	k.mofo(1, Vector3(-1.7, 2.55, -5.9), Vector2(1.6, 1.2), Vector3(-1, 0, 0))
	k.reboco(1, Vector3(-7.9, 1.85, -6.3), Vector2(2.0, 1.7), Vector3(1, 0, 0))
	k.lascas(Vector3(-7.72, 0, -6.1), 0.45, 24, AREAS[0])
	k.reboco(3, Vector3(-1.7, 2.0, -12.0), Vector2(1.8, 1.6), Vector3(-1, 0, 0))
	k.lascas(Vector3(-1.85, 0, -12.45), 0.4, 18, AREAS[0])
