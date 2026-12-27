extends RefCounted
## TI, 2º andar. O segundo posto foi desmontado: o monitor está no chão, a mesa
## guarda a marca limpa de onde ele ficava e os cabos sobraram.

const AREAS := [Rect2(-8, -3, 6.4, 10)]
const MESA := 1.08

static func montar(k: RefCounted) -> void:
	posto_desmontado(k)
	canto_das_caixas(k)
	umidade(k)
	k.papeis(Vector3(-3.0, 0, 3.3), 0.9, 12, AREAS[0])
	k.lampada_apagada(Vector3(-4.8, 3.0, 5.2), 0.0, true)

# Mesa encostada na parede oeste, entre a estante e o rack.
static func posto_desmontado(k: RefCounted) -> void:
	k.movel("metal_office_desk", Vector3(-7.35, 0, -0.05), Vector3(1.5, MESA, 0.95), PI / 2, "MesaDesmontada")
	k.poeira(-7.78, -0.75, -7.05, -0.30, MESA)
	k.poeira(-7.78, 0.20, -7.05, 0.65, MESA)
	k.poeira(-7.78, -0.30, -7.62, 0.20, MESA)
	k.objeto("office_notepads", Vector3(-7.2, MESA, 0.45), Vector3(0.3, 0.05, 0.24), 0.5)
	k.tombado("innerscene/crt_monitor", Vector3(-6.35, 0, 0.75), Vector3(0.46, 0.42, 0.44), Vector3(0, 0, PI / 2), 0.6, "MonitorNoChao")
	k.tombado("SchoolChair_01", Vector3(-5.3, 0, 0.25), Vector3(0.56, 0.92, 0.66), Vector3(-PI / 2, 0, 0), 0.8, "CadeiraCaida")
	k.fio([Vector3(-7.5, 0.012, 0.75), Vector3(-7.1, 0.012, 1.02), Vector3(-6.75, 0.012, 0.9), Vector3(-6.5, 0.012, 0.98)], 0.007)

# Equipamento que ia embora e ficou.
static func canto_das_caixas(k: RefCounted) -> void:
	k.movel("drawer_cabinet", Vector3(-2.7, 0, -2.6), Vector3(1.15, 1.25, 0.55), 0.0, "Arquivo")
	k.movel("cardboard_box_01", Vector3(-3.75, 0, -2.5), Vector3(0.5, 0.42, 0.66), 0.12, "CaixaGrande")
	k.objeto("cardboard_box_01", Vector3(-3.74, 0.39, -2.5), Vector3(0.4, 0.3, 0.5), -0.2, "CaixaDeCima")
	k.tombado("cardboard_box_01", Vector3(-4.45, 0, -2.5), Vector3(0.4, 0.34, 0.52), Vector3(0, 0, PI / 2), 0.7, "CaixaVirada")
	k.objeto("binder_notebook", Vector3(-2.95, 1.166, -2.6), Vector3(0.24, 0.05, 0.31), 0.4)

static func umidade(k: RefCounted) -> void:
	k.reboco(Vector3(-5.9, 1.95, -2.9), Vector2(2.0, 1.7), Vector3(0, 0, 1))
	k.mofo(Vector3(-7.0, 2.6, -2.9), Vector2(2.0, 1.4), Vector3(0, 0, 1))
	k.trinca(Vector3(-1.7, 1.8, 4.2), Vector2(1.6, 1.6), Vector3(-1, 0, 0))
	k.lascas(Vector3(-5.9, 0, -2.62), 0.55, 26, AREAS[0])
