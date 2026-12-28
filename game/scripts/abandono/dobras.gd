extends RefCounted
## NIGHTSHIFT — ABANDONO: a mancha não acaba na quina. A que chega perto do teto, do
## chão ou da parede vizinha vai até lá e continua do outro lado; a infiltração do
## teto escorre pela parede e a pocinha encostada na parede deixa o pé dela úmido.
## Roda depois da escala, com o forro já na altura final. As quinas são achadas pela
## colisão das paredes. Reboco quebrado só dobra se já toca na quina.
## Checagem: abandono_tests.gd (dobras).

const Kit = preload("res://scripts/abandono/kit.gd")
const PERTO := 0.30        # da tinta até a quina: menos que isto, encosta
const DENSA := 0.88        # parte da mancha que conta para encostar (a beirada é rala)
const ENTRA := 0.04        # quanto dessa parte passa da quina depois de encostar
const AUMENTO := 1.45      # a infiltração não anda (a goteira cai dela): cresce até isto
const TINTA := 0.18        # alfa a partir do qual a mancha se vê
const LADO := 32
const COLUNAS := 18
const LINHAS := 6
const RENTE := 0.004
# Poça a menos disto da parede molha o pé dela.
const POCA := 0.75

var world: Node3D
var jogador: CollisionObject3D
var espaco: PhysicsDirectSpaceState3D
var tintas := {}
var materiais := {}

static func aplicar(game: Node) -> void:
	var world: Node3D = game.world
	# A colisão recém-montada só responde depois de um passo da física.
	for i in 3: await world.get_tree().physics_frame
	if is_instance_valid(world) and world.is_inside_tree(): new().dobrar_todas(world, game.player)

func dobrar_todas(mundo: Node3D, player: CollisionObject3D) -> void:
	world = mundo
	jogador = player
	espaco = world.get_world_3d().direct_space_state
	for no in world.find_children("*", "MeshInstance3D", true, false):
		if str(no.name).begins_with("Pocinha"): umidade(no)
	for no in world.find_children("*", "Decal", true, false):
		if not no.texture_albedo.resource_path.begins_with("res://assets/textures/abandono/"): continue
		encostar(no)
		for lado in lados(no): dobrar(no, lado)

func familia(no: Decal) -> String:
	return no.texture_albedo.resource_path.get_file().get_slice("_", 0)

# Mofo no chão em volta da poça, para subir a parede como qualquer outra mancha.
func umidade(poca: MeshInstance3D) -> void:
	var centro := poca.global_position
	if not [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK].any(func(rumo): return quina(centro + Vector3.UP * 0.4, rumo, POCA) < POCA): return
	var no := Decal.new()
	no.name = "Umidade"
	no.texture_albedo = load(Kit.TEXTURAS % ("mofo_%d" % (2 + absi(roundi(centro.x * 10.0) + roundi(centro.y)) % 2)))
	no.size = Vector3(1.3, 0.16, 1.3)
	no.modulate = Color(0.85, 0.82, 0.72, 0.8)
	no.normal_fade = 0.4
	no.cull_mask = 1 | world.UPPER_LAYER | world.CCTV_LAYER
	no.distance_fade_enabled = true
	no.distance_fade_begin = Kit.ALCANCE
	no.distance_fade_length = 4.0
	poca.get_parent().add_child(no)
	no.global_position = Vector3(centro.x, centro.y - 0.006, centro.z)

# ------------------------------------------------------------- medidas
# Pontos da mancha que se veem, de -0.5 a 0.5 no plano dela.
func tinta(no: Decal) -> PackedVector2Array:
	var caminho := no.texture_albedo.resource_path
	if not tintas.has(caminho):
		var imagem := no.texture_albedo.get_image()
		if imagem.is_compressed(): imagem.decompress()
		imagem.resize(LADO, LADO, Image.INTERPOLATE_BILINEAR)
		var pontos := PackedVector2Array()
		for y in LADO:
			for x in LADO:
				if imagem.get_pixel(x, y).a > TINTA: pontos.append(Vector2(x + 0.5, y + 0.5) / LADO - Vector2(0.5, 0.5))
		tintas[caminho] = pontos
	return tintas[caminho]

# Até onde ela vai do centro naquele rumo. `parte` menor que 1 ignora a beirada rala.
func alcance(no: Decal, rumo: Vector3, parte: float = 1.0) -> float:
	var base := no.global_transform.basis
	var longe := Array(tinta(no)).map(func(p): return (base * Vector3(p.x * no.size.x, 0, p.y * no.size.z)).dot(rumo))
	longe.sort()
	return maxf(longe[int((longe.size() - 1) * parte)], 0.0)

func normal_de(no: Decal) -> Vector3:
	return no.global_transform.basis.y.normalized().round()

func rumos(normal: Vector3) -> Array:
	return [Vector3.LEFT, Vector3.RIGHT, Vector3.UP, Vector3.DOWN, Vector3.FORWARD, Vector3.BACK].filter(func(r): return absf(r.dot(normal)) < 0.5)

# Parede, chão ou forro; móvel e porta não.
func alvenaria(corpo: Object, forma: int) -> bool:
	if not corpo is StaticBody3D or corpo.has_method("interact"): return false
	var pai: Node = corpo.get_parent()
	if pai != null and (str(pai.name).begins_with("Abandono") or pai.has_method("interact")): return false
	var dono: Node = corpo.shape_owner_get_owner(corpo.shape_find_owner(forma))
	if not dono is CollisionShape3D or not dono.shape is BoxShape3D: return false
	var t: Vector3 = dono.shape.size
	return maxf(t.x, maxf(t.y, t.z)) >= 1.9 and minf(t.x, minf(t.y, t.z)) <= 0.62

# Distância até a primeira alvenaria naquele rumo (INF se não houver).
func quina(de: Vector3, rumo: Vector3, ate: float) -> float:
	var raio := PhysicsRayQueryParameters3D.create(de, de + rumo * ate, 1)
	var fora: Array[RID] = [jogador.get_rid()]
	for i in 5:
		raio.exclude = fora
		var achado := espaco.intersect_ray(raio)
		if achado.is_empty(): return INF
		if alvenaria(achado.collider, achado.shape): return de.distance_to(achado.position) if achado.normal.dot(rumo) < -0.9 else INF
		fora.append(achado.rid)
	return INF

func tem_alvenaria(ponto: Vector3) -> bool:
	var pedido := PhysicsPointQueryParameters3D.new()
	pedido.position = ponto
	pedido.collision_mask = 1
	return espaco.intersect_point(pedido, 8).any(func(a): return alvenaria(a.collider, a.shape))

# ----------------------------------------------------------- encostar
func folga(no: Decal, rumo: Vector3, parte: float = 1.0) -> float:
	var ate := alcance(no, rumo, parte)
	return quina(no.global_position + normal_de(no) * 0.06, rumo, ate + PERTO + 0.5) - ate

func encostar(no: Decal) -> void:
	if familia(no) == "reboco": return
	sair_do_forro(no)
	for rumo in rumos(normal_de(no)):
		if folga(no, rumo) > PERTO: continue
		var falta := folga(no, rumo, DENSA)
		if falta < -ENTRA: continue
		if familia(no) == "infiltracao" or no.name == "Umidade":
			var ate := alcance(no, rumo, DENSA)
			var vezes := minf((ate + falta + ENTRA) / maxf(ate, 0.05), AUMENTO)
			no.size = Vector3(no.size.x * vezes, no.size.y, no.size.z * vezes)
			continue
		var antes := no.global_position
		no.global_position += rumo * (falta + ENTRA)
		if em_buraco(no): no.global_position = antes

# O forro desceu e engoliu a mancha que um buraco segurava no lugar.
func sair_do_forro(no: Decal) -> void:
	var frente := no.global_position + normal_de(no) * 0.06
	if normal_de(no).y != 0.0 or not tem_alvenaria(frente): return
	var antes := no.global_position
	var forro := quina(frente + Vector3.DOWN, Vector3.UP, 1.0)
	if forro == INF: return
	no.global_position.y += forro - 1.0 - alcance(no, Vector3.UP, DENSA) + ENTRA
	if em_buraco(no): no.global_position = antes

# Só a parte que se vê; a imagem tem beirada vazia.
func caixa_da_tinta(no: Decal) -> AABB:
	var area := Rect2(tinta(no)[0], Vector2.ZERO)
	for p in tinta(no): area = area.expand(p)
	return no.transform * AABB(Vector3(area.position.x * no.size.x, -no.size.y / 2, area.position.y * no.size.z), Vector3(area.size.x * no.size.x, no.size.y, area.size.y * no.size.z))

func em_buraco(no: Decal) -> bool:
	for irmao in no.get_parent().get_children():
		var material = irmao.material_override if irmao is MeshInstance3D else null
		if material is ShaderMaterial and material.shader.resource_path.ends_with("buraco.gdshader") and (irmao.transform * AABB(Vector3(-0.5, -0.05, -0.5), Vector3(1.0, 0.1, 1.0))).intersects(caixa_da_tinta(no)): return true
	return false

# ------------------------------------------------------------- dobrar
# Quinas que a tinta cruza: [rumo, distância do centro].
func lados(no: Decal) -> Array:
	var lista: Array = []
	for rumo in rumos(normal_de(no)):
		var falta := folga(no, rumo)
		if falta < -0.02: lista.append([rumo, falta + alcance(no, rumo)])
	return lista

# A continuação é a própria mancha espelhada na quina, então as duas metades se
# encontram certinho; some conforme se afasta.
func dobrar(no: Decal, lado: Array) -> void:
	var normal := normal_de(no)
	var rumo: Vector3 = lado[0]
	var traves := normal.cross(rumo)
	# Água desce: do teto para a parede ela vai longe; da parede para o teto, pouco.
	var estica := 1.3 if normal == Vector3.DOWN else (0.6 if rumo == Vector3.UP else 0.8)
	var fundo := clampf((lado[1] + alcance(no, -rumo)) * estica, 0.12, 0.75)
	var esquerda := alcance(no, -traves) + 0.04
	var direita := alcance(no, traves) + 0.04
	var canto: Vector3 = no.global_position + rumo * (lado[1] - RENTE)
	var volta := no.global_transform.affine_inverse()
	var pontos := PackedVector3Array()
	var normais := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cores := PackedColorArray()
	for c in COLUNAS:
		for l in LINHAS:
			var x0 := lerpf(-esquerda, direita, float(c) / COLUNAS)
			var x1 := lerpf(-esquerda, direita, float(c + 1) / COLUNAS)
			var y0 := fundo * l / LINHAS
			var y1 := fundo * (l + 1) / LINHAS
			var meio: Vector3 = canto + traves * (x0 + x1) / 2 + normal * (y0 + y1) / 2
			# Onde a outra superfície falta (porta, janela, vão), não há onde pintar.
			if not tem_alvenaria(meio + rumo * 0.04) or tem_alvenaria(meio - rumo * 0.04): continue
			for v in [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y0), Vector2(x1, y1), Vector2(x0, y1)]:
				var origem: Vector3 = volta * (canto + traves * v.x - rumo * v.y / estica)
				var uv := Vector2(origem.x / no.size.x + 0.5, origem.z / no.size.z + 0.5)
				pontos.append(canto + traves * v.x + normal * v.y)
				normais.append(-rumo)
				uvs.append(uv)
				cores.append(Color(1, 1, 1, pow(1.0 - v.y / fundo, 0.7) if Rect2(0, 0, 1, 1).has_point(uv) else 0.0))
	if pontos.is_empty(): return
	var dados := []
	dados.resize(Mesh.ARRAY_MAX)
	dados[Mesh.ARRAY_VERTEX] = pontos
	dados[Mesh.ARRAY_NORMAL] = normais
	dados[Mesh.ARRAY_TEX_UV] = uvs
	dados[Mesh.ARRAY_COLOR] = cores
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dados)
	var dobra := MeshInstance3D.new()
	dobra.name = "Dobra"
	dobra.mesh = malha
	dobra.material_override = material_de(no)
	dobra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dobra.visibility_range_end = Kit.ALCANCE
	dobra.set_meta("mancha", no)
	no.get_parent().add_child(dobra)
	dobra.global_transform = Transform3D.IDENTITY

func material_de(no: Decal) -> StandardMaterial3D:
	var chave := [no.texture_albedo, no.modulate]
	if not materiais.has(chave):
		var material := StandardMaterial3D.new()
		material.albedo_texture = no.texture_albedo
		material.albedo_color = no.modulate
		material.vertex_color_use_as_albedo = true
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.texture_repeat = false
		material.roughness = 1.0
		material.metallic_specular = 0.0
		materiais[chave] = material
	return materiais[chave]
