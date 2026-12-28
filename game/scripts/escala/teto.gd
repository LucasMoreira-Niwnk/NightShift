extends RefCounted
## Baixa o forro das salas e desce junto o que está preso nele: lâmpadas, luzes,
## câmeras, manchas, mofo, dutos e placas. Escada, marquise e fachada ficam.
## Checagem: escala_tests.gd (teto, peças no forro, luminárias, câmeras, luzes).

const M = preload("res://scripts/escala/medidas.gd")
const DESCE := M.TETO_ANTES - M.TETO
const PISOS := [8.4, 4.2, 0.0]
# A laje cresce para baixo em vez de descer: se descesse, abriria uma fresta entre
# ela e o andar de cima, à vista do poço da escada.
const LAJE_MAXIMA := 0.55
const FOLGA_PLACA := 0.04
# Metros em x. Com a lente mais baixa, a estante ao lado taparia a mesa e a cadeira
# da CAM-03 e da CAM-07, e a planta de emergência entraria no quadro da CAM-04.
const DESVIO_CAMERA := {2: -0.8, 3: -0.3, 6: -0.5}
# Cobertura do lado de fora com o mesmo material: marquise, alpendre da cópia dela.
const LADO_DE_FORA := [Vector2(0, 14), Vector2(160, 113.5)]
# Prédio por fora, escadas, portas e figuras não têm nada preso em forro de sala.
const PULAR := ["building_exterior.gd", "folded_stairs.gd", "door.gd", "drifting_fog.gd", "faiscas.gd", "memesis.gd", "memesis_corpo.gd", "memesis_malha.gd"]

var lajes: Array[AABB] = []
var caixas := {}
# Forro e câmeras já estão no lugar quando o resto desce.
var prontos := {}

static func aplicar(game: Node) -> void:
	new().ajustar(game)

func ajustar(game: Node) -> void:
	var world: Node3D = game.world
	for malha in world.find_children("*", "MeshInstance3D", true, false):
		if malha.mesh is BoxMesh: baixar_laje(world, malha)
	# A laje dos sanitários também cobre o recuo da saída de emergência, que é
	# do lado de fora: só a parte da sala ganha forro mais baixo.
	world.box(world.architecture, Vector3(5, (M.TETO + M.TETO_ANTES) / 2, -11.1), Vector3(6, DESCE, 2.2), "ceiling")
	lajes.append(AABB(Vector3(2, M.TETO, -12.2), Vector3(6, DESCE, 2.2)))
	baixar_cameras(game.computer, world.camera_mounts + world.research.mounts + world.basement.mounts)
	encurtar_placa(world)
	for filho in world.get_children(): medir(filho)
	for filho in world.get_children(): descer(filho)

# ---------------------------------------------------------------- forro
func baixar_laje(world: Node3D, malha: MeshInstance3D) -> void:
	var caixa: AABB = malha.global_transform * malha.get_aabb()
	var piso := piso_de(caixa.position.y)
	if caixa.size.x < 2.5 or caixa.size.z < 2.5 or caixa.size.y > 0.5 or absf(caixa.position.y - piso - M.TETO_ANTES) > 0.01: return
	var centro := caixa.get_center()
	if world.staircases.is_ancestor_of(malha) or world.architecture.is_ancestor_of(malha): return
	for fora in LADO_DE_FORA:
		if fora.distance_to(Vector2(centro.x, centro.z)) < 0.5: return
	# 2 mm para dentro: rente à face do poço do subsolo, a borda da laje aparecia nele.
	caixa = caixa.grow(-0.002)
	caixa.position.y = piso + M.TETO
	caixa.size.y = minf(caixa.size.y + DESCE, LAJE_MAXIMA)
	lajes.append(caixa)
	prontos[malha] = true
	var lugar := Transform3D(Basis.IDENTITY, caixa.get_center())
	var caixote := BoxMesh.new()
	caixote.size = caixa.size
	caixote.add_uv2 = true
	malha.mesh = caixote
	malha.global_transform = lugar
	# world.box() põe a colisão logo depois da malha; na cena das salas novas ela é filha.
	for corpo in malha.get_children() + [malha.get_parent().get_child(malha.get_index() + 1)]:
		if not corpo is StaticBody3D: continue
		corpo.global_transform = lugar
		var forma := BoxShape3D.new()
		forma.size = caixa.size
		corpo.get_child(0).shape = forma

func piso_de(altura: float) -> float:
	for piso in PISOS:
		if altura > piso + 1.5: return piso
	return 0.0

func sob_forro(ponto: Vector3) -> bool:
	for laje in lajes:
		# A folga pega o que está na parede, no limite da sala.
		if absf(laje.position.y - piso_de(ponto.y) - M.TETO) < 0.01 and Rect2(laje.position.x, laje.position.z, laje.size.x, laje.size.z).grow(0.12).has_point(Vector2(ponto.x, ponto.z)): return true
	return false

# -------------------------------------------------------------- câmeras
# O suporte desce, mira de novo no alvo de sempre e passa a ser a fonte da altura:
# os monitores e as gravações leem camera_positions.
func baixar_cameras(computador: Node, suportes: Array) -> void:
	for i in suportes.size():
		var suporte: Node3D = suportes[i]
		prontos[suporte] = true
		var hastes := suporte.get_children().filter(func(filho): return filho.get_class() == "Node3D" and filho.global_transform.basis.is_equal_approx(Basis.IDENTITY))
		var filmando: bool = computador.security_camera.position.is_equal_approx(computador.camera_positions[i])
		suporte.global_position += Vector3(DESVIO_CAMERA.get(i, 0.0), -DESCE, 0)
		suporte.look_at(computador.camera_targets[i], Vector3.UP)
		for haste in hastes: haste.global_transform = Transform3D(Basis.IDENTITY, suporte.global_position)
		computador.camera_positions[i] = suporte.global_position
		if filmando:
			computador.security_camera.position = suporte.global_position
			computador.security_camera.look_at(computador.camera_targets[i], Vector3.UP)

# ----------------------------------------------------- presos no forro
# A placa do corredor do 2º andar desce metade e a haste encurta: 30 cm a
# deixariam na altura da cabeça.
func encurtar_placa(world: Node3D) -> void:
	for peca in world.get_children() + world.upper.get_children():
		if not peca is GeometryInstance3D: continue
		var caixa: AABB = peca.global_transform * peca.get_aabb()
		if absf(caixa.get_center().z + 12.16) > 0.03 or caixa.position.y < 6.4 or caixa.size.z > 0.05: continue
		peca.global_position.y -= DESCE / 2
		if caixa.size.x > 0.1: continue
		peca.scale.y = (caixa.size.y - DESCE / 2) / caixa.size.y
		peca.global_position.y -= DESCE / 4

# Caixa do que aparece em cada nó, guardada para `descer` não medir de novo.
func medir(no: Node) -> AABB:
	var caixa := AABB()
	if not no is Node3D or pular(no): return caixa
	if (no is GeometryInstance3D and (not no is MeshInstance3D or no.mesh != null)) or no is Decal: caixa = no.global_transform * no.get_aabb()
	for filho in no.get_children():
		var dela := medir(filho)
		if filho is Node3D and filho.visible and dela.size != Vector3.ZERO: caixa = dela if caixa.size == Vector3.ZERO else caixa.merge(dela)
	caixas[no] = caixa
	return caixa

func pular(no: Node) -> bool:
	return no.get_script() != null and no.get_script().resource_path.get_file() in PULAR

func descer(no: Node) -> void:
	if not caixas.has(no) or prontos.has(no): return
	var quanto := descida(no, caixas[no])
	if quanto > 0.0:
		no.global_position.y -= quanto
		if no.name in ["CalhaDeCabos", "Duto"]: levar_fios(no, quanto)
		return
	for filho in no.get_children(): descer(filho)

func descida(no: Node3D, caixa: AABB) -> float:
	if no is Light3D: return DESCE if no.global_position.y - piso_de(no.global_position.y) > 2.2 and sob_forro(no.global_position) else 0.0
	if caixa.size == Vector3.ZERO: return 0.0
	var nome := String(no.name)
	# Os seis monitores da sala de perfis encostariam no forro: a parede toda desce um dedo.
	if nome.begins_with("profile_"): return 0.1
	var topo := caixa.end.y - piso_de(caixa.end.y)
	if topo < 2.55 or topo > 3.45 or not sob_forro(Vector3(caixa.get_center().x, caixa.end.y, caixa.get_center().z)): return 0.0
	if no is Decal: return descida_da_mancha(no, caixa) if topo > M.TETO else 0.0
	if topo - caixa.size.y < 1.8: return 0.0
	# Placa de parede desce só o que falta: embaixo dela há porta ou quadro.
	if placa(no, caixa.size): return maxf(topo - M.TETO + FOLGA_PLACA, 0.0)
	# Verga de porta ou janela é parede: só some acima do forro.
	var verga: bool = nome.begins_with("WindowConcreteLintel") or (no is MeshInstance3D and no.mesh is BoxMesh and caixa.size.y > 0.32 and absf(topo - M.TETO_ANTES) < 0.02)
	return DESCE if topo > M.TETO + 0.01 and not verga else 0.0

# Pela textura, não pelo nome: a Godot 4.7 renomeia o segundo "mofo_9" da sala para
# "@Decal@123". O mofo para em cima do buraco da parede, que ele achataria.
func descida_da_mancha(no: Decal, caixa: AABB) -> float:
	var textura := no.texture_albedo.resource_path.get_file()
	if not textura.begins_with("mofo") and not textura.begins_with("infiltracao"): return 0.0
	var embaixo := AABB(caixa.position + Vector3.DOWN * DESCE, caixa.size)
	for irmao in no.get_parent().get_children():
		var material = irmao.material_override if irmao is MeshInstance3D else null
		if material is ShaderMaterial and material.shader.resource_path.ends_with("buraco.gdshader") and embaixo.intersects(caixas[irmao].grow(0.05)): return maxf(caixa.position.y - caixas[irmao].end.y - 0.01, 0.0)
	return DESCE

func placa(no: Node3D, tamanho: Vector3) -> bool:
	if no is Label3D: return true
	if not no is MeshInstance3D: return false
	return no.mesh is QuadMesh or (no.mesh is BoxMesh and minf(tamanho.x, tamanho.z) < 0.06 and maxf(tamanho.x, tamanho.z) > 1.0 and tamanho.y > 0.2 and tamanho.y < 0.5)

# Fios soltos que saem da calha ou do duto são irmãos dele: vão atrás de quem tocam.
func levar_fios(peca: Node3D, quanto: float) -> void:
	var presos: Array[AABB] = [caixas[peca]]
	var soltos := peca.get_parent().get_children().filter(func(no): return no is MeshInstance3D and caixas.has(no) and descida(no, caixas[no]) == 0.0 and caixas[no].size.y < 0.6 and caixas[no].size.x < 0.6 and caixas[no].position.y > 1.2)
	var achou := true
	while achou:
		achou = false
		for fio in soltos:
			if not presos.any(func(preso): return preso.grow(0.02).intersects(caixas[fio])): continue
			presos.append(caixas[fio])
			fio.global_position.y -= quanto
			soltos.erase(fio)
			achou = true
			break
