@tool
extends RefCounted
# O stationery_supplies vem arrumado em pé, como mostruário (Y do arquivo é a
# coluna). Aqui o copo cai de lado e o conteúdo se espalha a partir da boca.
# Tudo em tamanho real; y = 0 é o tampo.

# Peça: centro (x, z) no tampo e rumo em graus a partir de +X (para onde o copo
# derrubou). A caneta usada fica à parte: ainda meio dentro do copo.
const SOLTAS := {
	"pencil_new_a": [0.022, 0.084, 35.0],
	"pen_blue": [0.030, 0.037, 12.0],
	"pen_red": [0.024, -0.034, -10.0],
	"pencil_new_b": [0.017, -0.081, -32.0],
	"pen_fancy": [0.125, 0.082, 3.0],
	"pencil_old": [0.130, 0.008, 80.0],
	"eraser": [0.078, -0.070, 25.0],
}
const COPO_X := -0.12
const BORDA_DENTRO := 0.0369

# variante 0, 1 (espelhada) ou 2 (leque mais fechado).
static func arrumar(modelo: Node3D, variante: int = 0) -> void:
	modelo.transform = Transform3D.IDENTITY
	var lado := -1.0 if variante == 1 else 1.0
	var leque := 0.75 if variante == 2 else 1.0
	# 0,095 rad: o copo é cônico e, deitado, encosta a base e a boca no tampo.
	var copo := peca(modelo, "pencilcup")
	var deitado := Basis(Vector3.FORWARD, PI / 2 - 0.095)
	apoiar(copo, deitado, Vector2(COPO_X, 0))
	# Ponto mais baixo da borda interna: onde a caneta se apoia.
	var labio := INF
	var borda_x := 0.0
	for v in pontos(copo):
		if v.y > 0.04 and Vector2(v.x, v.z).length() < BORDA_DENTRO + 0.0004:
			var p: Vector3 = copo.transform * v
			if p.y < labio:
				labio = p.y
				borda_x = p.x
	# Rabo 4,5 cm para dentro do copo, meio na borda, ponta no tampo.
	var usada := peca(modelo, "pencil_used")
	var caixa := usada.mesh.get_aabb()
	var rabo := borda_x - 0.045
	var queda := atan(labio / (rabo + caixa.size.x - borda_x))
	var centro := caixa.position.x + caixa.size.x * 0.5
	apoiar(usada, Basis(Vector3.BACK, -queda), Vector2(rabo + caixa.size.x * 0.5 - centro, 0.004 * lado))
	for nome in SOLTAS:
		var dado: Array = SOLTAS[nome]
		var rumo := deg_to_rad(dado[2] * lado * leque)
		apoiar(peca(modelo, nome), Basis(Vector3.UP, -rumo), Vector2(dado[0], dado[1] * lado * leque))

static func peca(modelo: Node3D, nome: String) -> MeshInstance3D:
	return modelo.find_child("stationery_supplies_" + nome, true, false) as MeshInstance3D

static func pontos(parte: MeshInstance3D) -> PackedVector3Array:
	return parte.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]

# Gira, põe a origem em (x, z) e desce até o vértice mais baixo tocar o tampo.
static func apoiar(parte: MeshInstance3D, giro: Basis, ponto: Vector2) -> void:
	var baixo := INF
	for v in pontos(parte): baixo = minf(baixo, (giro * v).y)
	parte.transform = Transform3D(giro, Vector3(ponto.x, -baixo, ponto.y))
