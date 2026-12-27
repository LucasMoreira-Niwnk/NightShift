extends RefCounted
## Corredor do 2º andar. Ninguém passa aqui há anos: o reboco caiu, o teto
## mofou e quase nada ficou para trás.

const AREAS := [Rect2(-1.6, -14, 3.2, 24)]
const LESTE := Vector3(-1, 0, 0)
const OESTE := Vector3(1, 0, 0)

static func montar(k: RefCounted) -> void:
	restos(k)
	paredes(k)
	teto(k)

static func restos(k: RefCounted) -> void:
	k.movel("SchoolChair_01", Vector3(1.14, 0, 0.9), Vector3(0.56, 0.92, 0.66), -PI / 2 + 0.12, "CadeiraEncostada")
	var caixa: Node3D = k.movel("cardboard_box_01", Vector3(1.18, 0, -13.55), Vector3(0.52, 0.34, 0.5), 0.2, "CaixaMolhada")
	encharcar(caixa)
	k.papeis(Vector3(-1.0, 0, -13.4), 0.6, 9, AREAS[0])
	k.papeis(Vector3(1.05, 0, 1.7), 0.6, 8, AREAS[0])

static func encharcar(no: Node3D) -> void:
	for malha in no.find_children("*", "MeshInstance3D", true, false):
		for i in malha.mesh.get_surface_count():
			var molhado: BaseMaterial3D = malha.get_active_material(i).duplicate()
			molhado.albedo_color = molhado.albedo_color * Color(0.38, 0.34, 0.28)
			malha.set_surface_override_material(i, molhado)

# [lado, z, altura, tamanho]: cada falha com as lascas logo abaixo.
static func paredes(k: RefCounted) -> void:
	var falhas := [[LESTE, -6.3, 1.9, Vector2(2.6, 2.1)], [OESTE, -6.4, 2.0, Vector2(2.2, 1.9)],
		[LESTE, 3.6, 2.05, Vector2(2.4, 1.9)], [OESTE, 6.1, 2.0, Vector2(2.0, 1.8)]]
	for falha in falhas:
		var lado: Vector3 = falha[0]
		k.reboco(Vector3(-lado.x * 1.5, falha[2], falha[1]), falha[3], lado)
		k.lascas(Vector3(-lado.x * 1.3, 0, falha[1]), 0.5, 26, AREAS[0])
	k.buraco(Vector3(-OESTE.x * 1.5, 1.7, -0.6), OESTE)
	k.lascas(Vector3(-OESTE.x * 1.3, 0, -0.6), 0.5, 26, AREAS[0])
	k.mofo(Vector3(-1.5, 2.55, -13.1), Vector2(1.7, 1.2), OESTE)
	k.mofo(Vector3(1.5, 2.55, -4.2), Vector2(1.8, 1.2), LESTE)

static func teto(k: RefCounted) -> void:
	k.mofo(Vector3(-0.6, 3.0, -12.9), Vector2(2.0, 1.8), Vector3.DOWN)
	k.mofo(Vector3(0.6, 3.0, 8.9), Vector2(1.8, 1.8), Vector3.DOWN)
	k.trinca(Vector3(1.5, 1.9, 0.4), Vector2(1.5, 1.5), LESTE)
	k.trinca(Vector3(-1.5, 1.8, 4.1), Vector2(1.3, 1.3), OESTE)
	k.lampada_apagada(Vector3(-0.5, 3.0, -7.4), PI / 2, true)
	k.lampada_apagada(Vector3(0.0, 3.0, 5.8))
