extends RefCounted
## Modelos em que só mudar a escala não basta (ver formas.gd): o arquivo traz
## várias peças lado a lado, ou a peça precisa encostar na parede.

const Art = preload("res://scripts/art.gd")
const FOLHAGEM := "res://assets/models/polyhaven/shrub_01/shrub_01_leve.res"
# Onde fica cada um dos nove ramos do arquivo (faixa em x) e para onde vai na moita.
const RAMOS := [
	[-2.42, -2.27, Vector2(-0.09, -0.02)], [-2.11, -1.87, Vector2(0.03, -0.06)], [-1.66, -1.54, Vector2(-0.14, 0.10)],
	[-1.34, -1.25, Vector2(0.16, 0.13)], [-1.15, -1.05, Vector2(-0.02, 0.17)], [-0.95, -0.82, Vector2(0.17, -0.09)],
	[-0.68, -0.53, Vector2(-0.13, -0.14)], [-0.35, -0.19, Vector2(0.10, 0.03)], [-0.10, 0.14, Vector2(0.0, 0.07)],
]
# [onde está, onde o cabo encosta, para que lado fica a parede, escala]
const VASSOURAS := [
	[Vector3(-7.55, 0, -12.6), Vector3(-7.89, 0, -12.6), Vector3.LEFT, 1.1],
	[Vector3(-7.6, 0, -5.5), Vector3(-7.89, 0, -5.64), Vector3.LEFT, 1.05],
	[Vector3(7.65, 4.2, -10.35), Vector3(7.89, 4.2, -10.33), Vector3.RIGHT, 0.93],
]
const BATENTE := 1.35  # luminária de 1,23 m
const PORTA_DO_QUADRO := 0.7  # abre mais, para não atravessar a passagem

static func original(no: Node3D) -> AABB:
	return Art.mesh_bounds(no, no.transform.affine_inverse())

# Põe `ponto` do modelo em `lugar`, sem deformação.
static func por(no: Node3D, giro: Basis, escala: float, ponto: Vector3, lugar: Vector3) -> void:
	var base := giro.orthonormalized() * Basis.from_scale(Vector3.ONE * escala)
	no.global_transform = Transform3D(base, lugar - base * ponto)

# O cabo do modelo já é inclinado, para -z: basta encostar a ponta na parede.
static func vassoura(no: Node3D) -> void:
	var caixa := original(no)
	for v in VASSOURAS:
		if no.global_position.distance_to(v[0]) > 0.6: continue
		por(no, Basis(Vector3.UP, atan2(-v[2].x, -v[2].z)), v[3], Vector3(caixa.get_center().x, caixa.position.y, caixa.position.z), v[1])
		return

# A caixa mantém altura, largura e as costas na parede; ganha a fundura que faltava.
static func quadro(no: Node3D) -> void:
	var caixa: AABB = no.get_node("power_box_01_box").get_aabb()
	var costas := Vector3(caixa.get_center().x, caixa.get_center().y, caixa.position.z)
	por(no, no.global_transform.basis, no.global_transform.basis.get_scale().y, costas, no.global_transform * costas)
	no.get_node("power_box_01_door").rotate_y(-PORTA_DO_QUADRO)

# O arquivo tem dez papéis espalhados em 1,1 m: ficam um bloco e o dos recados.
static func blocos(no: Node3D) -> void:
	var caixa := original(no)
	var lugar := no.global_transform * (caixa.position + caixa.size * Vector3(0.5, 0, 0.5))
	# Em cima da caixa de pertences só cabe o pequeno.
	var pequeno := no.global_transform.basis.get_scale().x < 0.22
	var onde := {"office_notepads_note_stack": Vector2(0, -0.03), "office_notepads_sticky_stack": Vector2(0.02, 0.08)} if pequeno else {"office_notepads_yellow_pad": Vector2(-0.04, 0), "office_notepads_sticky_stack": Vector2(0.13, 0.07)}
	por(no, no.global_transform.basis, 1.0, Vector3.ZERO, lugar)
	for parte in no.get_children():
		parte.visible = onde.has(str(parte.name))
		if not parte.visible: continue
		var centro: Vector3 = (parte.transform * parte.get_aabb()).get_center()
		parte.position += Vector3(onde[str(parte.name)].x - centro.x, 0, onde[str(parte.name)].y - centro.z)

# Topo no mesmo forro. A de dois tubos do mesmo arquivo dá corpo à calha, que era
# oito vezes mais larga que o modelo.
static func fluorescente(no: Node3D, emergencia: Node3D) -> void:
	var caixa := original(no)
	var topo := no.global_transform * (caixa.position + caixa.size * Vector3(0.5, 1, 0.5))
	for parte in no.get_children(): parte.visible = str(parte.name).ends_with("lights_b")
	caixa = original(no)
	por(no, no.global_transform.basis, BATENTE, caixa.position + caixa.size * Vector3(0.5, 1, 0.5), topo)
	# A caixa da luz de emergência se escondia dentro da calha larga: vai para o lado.
	var calha := Art.mesh_bounds(no, no.get_parent().global_transform)
	for peca in emergencia.get_children():
		if peca is MeshInstance3D and calha.intersects(peca.global_transform * peca.get_aabb()): peca.global_position += no.global_transform.basis.z.normalized() * 0.3

# O arquivo é uma fileira de nove ramos em 2,5 m, que saía espremida em 30 cm.
# A moita junta os ramos, cada um na proporção certa.
static func moita(no: Node3D) -> void:
	var malha: MeshInstance3D = no.find_children("*", "MeshInstance3D", true, false)[0]
	var caixa := original(no)
	var pe := no.global_transform * (caixa.position + caixa.size * Vector3(0.5, 0, 0.5))
	por(no, no.global_transform.basis, no.global_transform.basis.get_scale().y, Vector3.ZERO, pe)
	malha.transform = Transform3D.IDENTITY
	malha.mesh = moita_de(malha.mesh)

static func moita_de(fonte: Mesh) -> Mesh:
	var feitas := Art.cache("moitas")
	if feitas.has(fonte): return feitas[fonte]
	if not feitas.has("forma"):
		var dados := (load(FOLHAGEM) as Mesh).surface_get_arrays(0)
		var pontos: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
		for i in pontos.size():
			var p := pontos[i]
			for ramo in RAMOS:
				if p.x > ramo[1] + 0.02: continue
				pontos[i] = Vector3(p.x - (ramo[0] + ramo[1]) / 2 + ramo[2].x, p.y, p.z + ramo[2].y)
				break
		dados[Mesh.ARRAY_VERTEX] = pontos
		feitas["forma"] = dados
	var nova := ArrayMesh.new()
	nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, feitas["forma"])
	nova.surface_set_material(0, fonte.surface_get_material(0))
	feitas[fonte] = nova
	return nova

# Com o teclado do tamanho certo, o mouse de 22 cm ao lado virava outro teclado.
static func rato(computador: Node3D) -> void:
	for no in computador.find_children("*", "Node3D", true, false):
		if not str(no.scene_file_path).ends_with("computerMouse.glb"): continue
		var caixa := original(no)
		var pe := caixa.position + caixa.size * Vector3(0.5, 0, 0.5)
		por(no, no.global_transform.basis, no.global_transform.basis.get_scale().y * 0.55, pe, no.global_transform * pe - computador.global_transform.basis.x * 0.2)
