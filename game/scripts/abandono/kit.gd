extends RefCounted
## NIGHTSHIFT — ABANDONO: ferramentas que as salas usam (res://scripts/abandono/).
## O prédio está fechado desde 18/08/2006 e o jogo é de 14/11/2008: dois anos de
## umidade e poeira, sem ruína. Aqui só se ACRESCENTA coisa; nada do cenário nem
## da história é movido. Tudo em metros, no sistema da sala (`origem` soma).
## Regras e checagem: abandono_tests.gd.

const Art = preload("res://scripts/art.gd")
const Mat = preload("res://scripts/materials.gd")
const TEXTURAS := "res://assets/textures/abandono/%s.png"
const ALCANCE := 18.0
# Quantos modelos há de cada mancha (tools/texturas_abandono.py).
const MODELOS := {"reboco": 10, "mofo": 9, "infiltracao": 7, "trinca": 4, "buraco": 6, "quebra": 4}
const LADO_BURACO := 1.3
# Luminária de teto já na forma final de escala/formas.gd (comprimento, largura) e a
# marca que ela deixou, com a sujeira em volta.
const CALHA := Vector2(1.23, 0.055)
const MARCA := Vector2(1.30, 0.125)

var world: Node3D
var raiz: Node3D
var origem := Vector3.ZERO
var piso := 0.0
# Verdadeiro quando a recepção está sendo montada na cópia dela (cap. 4): lá o
# espaço é o mesmo, os móveis nem todos.
var copia := false
# Retângulos do chão da sala (x, z); nada pode sair deles.
var areas: Array = []
var rng := RandomNumberGenerator.new()
# O que o teste confere: [nó, precisa de apoio embaixo]
var pecas: Array = []

func _init(mundo: Node3D, pai: Node3D, nome: String, onde: Vector3, altura: float) -> void:
	world = mundo
	raiz = Node3D.new()
	raiz.name = nome
	pai.add_child(raiz)
	origem = onde
	piso = altura
	raiz.global_position = onde + Vector3(0, altura, 0)
	rng.seed = nome.hash()

# ---------------------------------------------------------------- modelos
# `modelo`: nome da pasta em assets/models/polyhaven; "kenney/nome" ou
# "innerscene/nome" para as outras duas. `ponto` é o centro da base, com y
# contado a partir do piso da sala. `tamanho` em metros (largura, altura, fundo).
func carregar(pai: Node3D, modelo: String, ponto: Vector3, tamanho: Vector3, giro: float) -> Node3D:
	if modelo.begins_with("kenney/"): return Art.model(pai, modelo.trim_prefix("kenney/"), ponto, tamanho, giro)
	if modelo.begins_with("innerscene/"): return Art.imported(pai, modelo.trim_prefix("innerscene/"), ponto, tamanho, giro)
	return Art.external(pai, modelo, ponto, tamanho, giro)

# Objeto pequeno, sem colisão (vai em cima de mesa, estante ou no canto).
func objeto(modelo: String, ponto: Vector3, tamanho: Vector3, giro: float = 0.0, nome: String = "") -> Node3D:
	var no := carregar(raiz, modelo, ponto, tamanho, giro)
	if not nome.is_empty(): no.name = nome
	pecas.append([no, true])
	return no

# Móvel: o jogador esbarra nele.
func movel(modelo: String, ponto: Vector3, tamanho: Vector3, giro: float = 0.0, nome: String = "") -> Node3D:
	var no := objeto(modelo, ponto, tamanho, giro, nome)
	colisao(ponto + Vector3(0, tamanho.y / 2, 0), tamanho, giro, no)
	return no

# Peça caída. `queda` são os ângulos do tombo (ex.: Vector3(-PI/2, 0, 0) cai de
# costas, Vector3(0, 0, PI/2) cai de lado); a altura é acertada sozinha para ela
# encostar em `ponto.y`.
func tombado(modelo: String, ponto: Vector3, tamanho: Vector3, queda: Vector3, giro: float = 0.0, nome: String = "") -> Node3D:
	var no := Node3D.new()
	no.name = nome if not nome.is_empty() else "Tombado"
	raiz.add_child(no)
	carregar(no, modelo, Vector3(0, -tamanho.y / 2, 0), tamanho, 0.0)
	no.transform = Transform3D(Basis(Vector3.UP, giro) * Basis.from_euler(queda), Vector3.ZERO)
	var caixa := Art.mesh_bounds(no, Transform3D.IDENTITY)
	no.position = Vector3(ponto.x, ponto.y - caixa.position.y, ponto.z)
	pecas.append([no, true])
	if caixa.size.y > 0.12: colisao(no.position + caixa.get_center(), caixa.size, 0.0, no)
	return no

func colisao(centro: Vector3, tamanho: Vector3, giro: float = 0.0, dono: Node3D = null) -> StaticBody3D:
	var corpo := StaticBody3D.new()
	corpo.name = "Colisao" if dono == null else "Colisao_" + str(dono.name)
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = tamanho
	forma.shape = caixa
	corpo.add_child(forma)
	raiz.add_child(corpo)
	corpo.position = centro
	corpo.rotation.y = giro
	return corpo

# Peça feita por código (pia, geladeira, armário...). `material` opcional.
func bloco(ponto: Vector3, tamanho: Vector3, cor: Color, chanfro: float = 0.0, material: Material = null, pai: Node3D = null) -> MeshInstance3D:
	var alvo := raiz if pai == null else pai
	var malha: MeshInstance3D = Art.rounded_box(alvo, ponto, tamanho, cor, chanfro) if chanfro > 0.0 else Art.box(alvo, ponto, tamanho, cor)
	malha.material_override = material if material != null else pintura(cor)
	return malha

func cilindro(ponto: Vector3, raio: float, altura: float, cor: Color, raio_topo: float = -1.0, pai: Node3D = null) -> MeshInstance3D:
	var malha: MeshInstance3D = world.dressing.cylinder(raiz if pai == null else pai, ponto, raio, altura, cor, raio_topo)
	malha.material_override = pintura(cor)
	return malha

func fio(pontos: Array, raio: float = 0.012, cor: Color = Color(0.035, 0.042, 0.035)) -> void:
	world.dressing.cable(raiz, pontos, raio, cor)

# Grupo para uma peça de vários blocos; entra na checagem como uma coisa só.
func grupo(nome: String, ponto: Vector3, giro: float = 0.0) -> Node3D:
	var no := Node3D.new()
	no.name = nome
	raiz.add_child(no)
	no.position = ponto
	no.rotation.y = giro
	pecas.append([no, true])
	return no

# ------------------------------------------------------------------- chão
# Folhas soltas, uma malha só para todas. Espalha em volta do centro, mais denso
# no meio. `limite` (x0, z0, x1, z1) corta o que passaria da parede.
func papeis(centro: Vector3, raio: float, quantos: int, limite: Rect2 = Rect2()) -> void:
	var folha := QuadMesh.new()
	folha.size = Vector2(0.21, 0.297)
	folha.orientation = PlaneMesh.FACE_Y
	espalhar("Papeis", folha, cache_material("papel"), centro, raio, quantos, limite, func(t: Transform3D) -> Transform3D:
		var solta := Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_euler(Vector3(rng.randf_range(-0.05, 0.05), 0, rng.randf_range(-0.05, 0.05)))
		return Transform3D(solta, t.origin + Vector3.UP * rng.randf_range(0.010, 0.022)), 0.30)

# Lascas de reboco no pé da parede: use sempre embaixo de um `reboco`.
func lascas(centro: Vector3, raio: float, quantas: int, limite: Rect2 = Rect2()) -> void:
	var lasca := BoxMesh.new()
	lasca.size = Vector3(0.06, 0.010, 0.042)
	espalhar("Lascas", lasca, cache_material("lasca"), centro, raio, quantas, limite, func(t: Transform3D) -> Transform3D:
		var escala := rng.randf_range(0.25, 1.5)
		var solta := Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_euler(Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2)))
		return Transform3D(solta.scaled(Vector3(escala, rng.randf_range(0.5, 1.4), escala * rng.randf_range(0.6, 1.2))), t.origin + Vector3.UP * 0.007), 0.55)

func espalhar(nome: String, malha: Mesh, material: Material, centro: Vector3, raio: float, quantos: int, limite: Rect2, girar: Callable, concentra: float) -> void:
	var lote := MultiMesh.new()
	lote.transform_format = MultiMesh.TRANSFORM_3D
	lote.use_colors = true
	lote.mesh = malha
	lote.instance_count = quantos
	for i in quantos:
		var angulo := rng.randf() * TAU
		var longe := raio * pow(rng.randf(), 0.5 + concentra)
		var p := Vector3(cos(angulo) * longe, 0, sin(angulo) * longe)
		if limite.size != Vector2.ZERO:
			p.x = clampf(centro.x + p.x, limite.position.x + 0.16, limite.end.x - 0.16) - centro.x
			p.z = clampf(centro.z + p.z, limite.position.y + 0.16, limite.end.y - 0.16) - centro.z
		lote.set_instance_transform(i, girar.call(Transform3D(Basis.IDENTITY, p)))
		var tom := rng.randf_range(0.62, 1.0)
		lote.set_instance_color(i, Color(tom, tom * rng.randf_range(0.93, 0.99), tom * rng.randf_range(0.78, 0.92)))
	var no := MultiMeshInstance3D.new()
	no.name = nome
	no.multimesh = lote
	no.material_override = material
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.visibility_range_end = ALCANCE
	no.position = centro
	raiz.add_child(no)

# Camada de pó em cima de um móvel (y = altura do tampo). Para deixar a marca
# limpa de onde havia algo, monte com retângulos em volta do vazio.
func poeira(x0: float, z0: float, x1: float, z1: float, y: float) -> void:
	var plano := PlaneMesh.new()
	plano.size = Vector2(x1 - x0, z1 - z0)
	var no := MeshInstance3D.new()
	no.name = "Poeira"
	no.mesh = plano
	no.material_override = cache_material("poeira")
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(no)
	no.position = Vector3((x0 + x1) / 2, y + 0.004, (z0 + z1) / 2)

# ------------------------------------------------------ paredes e teto
# `ponto` em cima da face; `normal` aponta para dentro da sala. `tamanho` é
# largura x altura. O modelo de cada mancha é sorteado: ver `escolhe`.
func reboco(ponto: Vector3, tamanho: Vector2, normal: Vector3) -> void: decalque("reboco", ponto, tamanho, normal, 0.09)
func mofo(ponto: Vector3, tamanho: Vector2, normal: Vector3) -> void: decalque("mofo", ponto, tamanho, normal)
func trinca(ponto: Vector3, tamanho: Vector2, normal: Vector3) -> void: decalque("trinca", ponto, tamanho, normal, 0.25)
# Mancha de água no teto. Só goteiras.gd usa: em cima dela tem de haver goteira.
func infiltracao(ponto: Vector3, tamanho: Vector2) -> void: decalque("infiltracao", ponto, tamanho, Vector3.DOWN, PI)

# Cada mancha pega o modelo seguinte da família, então nenhum volta antes de todos
# passarem, e na volta seguinte ele sai espelhado. A escolha fica presa ao lugar
# dentro da sala: a cópia da recepção (cap. 4) sai igual à original. Devolve o
# modelo, o espelho (1 ou -1) e três acasos de 0 a 1.
func escolhe(familia: String, ponto: Vector3) -> Array:
	var feitos := Art.cache("abandono_manchas")
	var chave := "%s %s %.2f %.2f %.2f" % [raiz.name, familia, ponto.x, ponto.y, ponto.z]
	if not feitos.has(chave):
		feitos[chave] = feitos.get(familia, 1)
		feitos[familia] = feitos[chave] + 1
	var acaso := RandomNumberGenerator.new()
	acaso.seed = chave.hash()
	var vez: int = feitos[chave]
	return [vez % MODELOS[familia] + 1, 1.0 if vez / MODELOS[familia] % 2 == 0 else -1.0, acaso.randf(), acaso.randf(), acaso.randf()]

func base_da_parede(normal: Vector3) -> Basis:
	var cima := Vector3.UP if absf(normal.y) < 0.5 else Vector3.BACK
	return Basis(normal.cross(-cima), normal, -cima)

func decalque(familia: String, ponto: Vector3, tamanho: Vector2, normal: Vector3, inclina: float = 0.0) -> void:
	var sorte := escolhe(familia, ponto)
	var no := Decal.new()
	no.name = "%s_%d" % [familia, sorte[0]]
	no.texture_albedo = load(TEXTURAS % no.name)
	# Raso: a divisória tem 20 cm e a mancha não pode sair do outro lado.
	no.size = Vector3(tamanho.x, 0.16, tamanho.y)
	# Nenhuma com a mesma inclinação e o mesmo tom.
	no.basis = Basis(normal, (sorte[2] - 0.5) * 2.0 * inclina) * base_da_parede(normal) * Basis.from_scale(Vector3(sorte[1], 1, 1))
	var tom: float = lerpf(0.78, 1.0, sorte[3])
	no.modulate = Color(tom, tom * lerpf(0.94, 1.0, sorte[4]), tom * lerpf(0.86, 1.0, sorte[4]))
	no.position = ponto
	no.normal_fade = 0.4
	no.cull_mask = 1 | world.UPPER_LAYER | world.CCTV_LAYER
	no.distance_fade_enabled = true
	no.distance_fade_begin = ALCANCE
	no.distance_fade_length = 4.0
	raiz.add_child(no)

# Buraco na parede: um plano com mapa de profundidade (buraco.gdshader), sem furar
# nada; a parede continua inteira atrás. Não ponha outra mancha em cima dele.
# `quebra` é o mesmo no asfalto, com terra dentro (canteiros.gd).
func buraco(ponto: Vector3, normal: Vector3, familia: String = "buraco", lado: float = LADO_BURACO) -> MeshInstance3D:
	var sorte := escolhe(familia, ponto)
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE * lado
	var no := MeshInstance3D.new()
	no.name = "%s_%d" % [familia, sorte[0]]
	no.mesh = plano
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/buraco.gdshader")
	material.set_shader_parameter("mapa", load(TEXTURAS % ("%s_%d" % [familia, sorte[0]])))
	material.set_shader_parameter("lado", lado)
	material.set_shader_parameter("espelho", sorte[1])
	no.material_override = material
	raiz.add_child(no)
	no.basis = base_da_parede(normal)
	no.position = ponto + normal * 0.004
	return no

# Luminária queimada: explica o escuro. `solta` caiu do forro e ficou pendurada
# torta: um fio ainda segura a ponta alta, o da ponta baixa está meio arrebentado e
# solta faísca. Lado, tombo e giro mudam de uma para outra; o lugar decide, então a
# cópia da recepção sai igual à original.
func lampada_apagada(ponto: Vector3, giro: float = 0.0, solta: bool = false) -> void:
	var no := Node3D.new()
	no.name = "LampadaQueimada"
	raiz.add_child(no)
	no.position = ponto
	no.rotation.y = giro
	var calha := Node3D.new()
	no.add_child(calha)
	Art.external(calha, "mounted_fluorescent_lights", Vector3(0.0 if not solta else 0.60, -0.14, 0), Vector3(1.12, 0.14, 0.32))
	if solta: pendurar(no, calha, ponto)
	for malha in no.find_children("*", "MeshInstance3D", true, false):
		for i in malha.mesh.get_surface_count():
			if malha.get_active_material(i).emission_enabled: malha.set_surface_override_material(i, cache_material("tubo"))

func pendurar(no: Node3D, calha: Node3D, ponto: Vector3) -> void:
	var acaso := RandomNumberGenerator.new()
	acaso.seed = ("solta %.1f %.1f" % [ponto.x, ponto.z]).hash()
	var lado := 1.0 if posmod(roundi(ponto.x * 10.0) + roundi(ponto.z * 10.0), 2) == 0 else -1.0
	var tombo := Basis(Vector3.UP, acaso.randf_range(-0.10, 0.10)) * Basis(Vector3.BACK, -lado * acaso.randf_range(0.20, 0.36)) * Basis(Vector3.RIGHT, acaso.randf_range(-0.22, 0.22))
	# Gira em volta da ponta que continua no alto.
	var alto := Vector3(0.08 if lado > 0.0 else 1.12, 0, 0)
	calha.transform = Transform3D(tombo, alto + Vector3.DOWN * acaso.randf_range(0.07, 0.15) - tombo * alto)
	var inteiro: Vector3 = calha.transform * (alto + Vector3.DOWN * 0.005)
	var furo_alto := Vector3(inteiro.x + lado * 0.05, 0, acaso.randf_range(-0.01, 0.01))
	var baixo: Vector3 = calha.transform * Vector3(1.20 - alto.x, -0.005, 0)
	var furo_baixo := Vector3(baixo.x + lado * acaso.randf_range(-0.02, 0.09), 0, acaso.randf_range(-0.012, 0.012))
	var solto := func(quanto: float) -> Vector3: return Vector3(acaso.randf_range(-1, 1), acaso.randf_range(-0.5, 0.5), acaso.randf_range(-1, 1)) * quanto
	# A capa abriu no meio: em cima e embaixo sobra fio inteiro, entre os dois só um
	# fiapo de cobre segura; os outros fiapos já partiram e ficaram abertos.
	var de_cima: Vector3 = furo_baixo.lerp(baixo, acaso.randf_range(0.36, 0.48)) + solto.call(0.022)
	var de_baixo: Vector3 = furo_baixo.lerp(baixo, acaso.randf_range(0.70, 0.80)) + solto.call(0.022)
	fiacao(no, [
		[[inteiro, inteiro.lerp(furo_alto, 0.5) + Vector3(lado * 0.012, 0, 0), furo_alto + Vector3.UP * 0.01], 0.005],
		[[furo_baixo + Vector3.UP * 0.01, furo_baixo.lerp(de_cima, 0.5) + solto.call(0.015), de_cima], 0.006],
		[[de_baixo, de_baixo.lerp(baixo, 0.5) + solto.call(0.010), baixo], 0.006],
	], Color(0.05, 0.05, 0.045))
	var cobre := [[[de_cima, de_cima.lerp(de_baixo, 0.5) + solto.call(0.012), de_baixo], 0.0016]]
	for i in 7:
		var sai: Vector3 = de_cima if i < 4 else de_baixo
		var rumo := (Vector3.DOWN if i < 4 else Vector3.UP) * acaso.randf_range(0.018, 0.034)
		var abre: Vector3 = solto.call(0.028)
		cobre.append([[sai, sai + rumo + abre * 0.4, sai + rumo * 1.5 + abre * 1.5], 0.0013])
	fiacao(no, cobre, Color(0.62, 0.30, 0.13))
	marca_da_calha(no)
	for furo in [furo_alto, furo_baixo]: furo_no_forro(no, furo)
	var faiscas := preload("res://scripts/abandono/faiscas.gd").new()
	faiscas.name = "Faiscas"
	faiscas.world = world
	faiscas.do_corredor = "corredor" in str(raiz.name)
	no.add_child(faiscas)
	faiscas.position = de_cima

# Onde a luminária ficou encaixada por anos: a tinta coberta não amarelou, e a
# sujeira parou na beirada dela.
func marca_da_calha(no: Node3D) -> void:
	var plano := PlaneMesh.new()
	plano.size = Vector2(MARCA.x, MARCA.y)
	var marca := MeshInstance3D.new()
	marca.name = "MarcaNoForro"
	marca.mesh = plano
	marca.material_override = cache_material("marca")
	marca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marca.visibility_range_end = ALCANCE
	no.add_child(marca)
	marca.transform = Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0.60, -0.0015, 0))

static func textura_da_marca() -> ImageTexture:
	var ruido := FastNoiseLite.new()
	ruido.seed = 1808
	ruido.frequency = 0.03
	var lado := Vector2i(512, 50)
	var imagem := Image.create(lado.x, lado.y, false, Image.FORMAT_RGBA8)
	for y in lado.y:
		for x in lado.x:
			# Distância até a beirada da calha, em metros: positiva do lado de dentro.
			var p := (Vector2(x + 0.5, y + 0.5) / Vector2(lado) - Vector2(0.5, 0.5)).abs() * MARCA
			var dentro := minf(CALHA.x / 2 - p.x, CALHA.y / 2 - p.y)
			var falha := ruido.get_noise_2d(x, y)
			var limpo := smoothstep(0.0, 0.004, dentro) * (0.50 + falha * 0.25)
			var sujo := (1.0 - smoothstep(0.0, 0.020 + falha * 0.018, absf(dentro))) * (0.62 + falha * 0.5) * (1.0 if dentro < 0.002 else 0.25)
			imagem.set_pixel(x, y, Color(0.80, 0.79, 0.73, limpo).lerp(Color(0.17, 0.14, 0.09, clampf(sujo, 0, 1)), clampf(sujo, 0, 1)))
	imagem.generate_mipmaps()
	return ImageTexture.create_from_image(imagem)

# Vários fios da mesma cor numa malha só. `fios`: [[pontos], raio].
func fiacao(pai: Node3D, fios: Array, cor: Color) -> void:
	var tubo := CylinderMesh.new()
	tubo.top_radius = 1.0
	tubo.bottom_radius = 1.0
	tubo.height = 1.0
	tubo.radial_segments = 6
	tubo.rings = 1
	var feitura := SurfaceTool.new()
	feitura.begin(Mesh.PRIMITIVE_TRIANGLES)
	for fio_solto in fios:
		var pontos: Array = fio_solto[0]
		for i in pontos.size() - 1:
			var a: Vector3 = pontos[i]
			var b: Vector3 = pontos[i + 1]
			var base := Basis(Quaternion(Vector3.UP, (b - a).normalized())) * Basis.from_scale(Vector3(fio_solto[1], a.distance_to(b), fio_solto[1]))
			feitura.append_from(tubo, 0, Transform3D(base, (a + b) / 2))
	var no := MeshInstance3D.new()
	no.name = "Fiacao"
	no.mesh = feitura.commit()
	no.material_override = pintura(cor)
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.visibility_range_end = ALCANCE
	pai.add_child(no)

# Gesso quebrado em volta de um vão escuro: duas manchas irregulares rentes ao forro.
func furo_no_forro(pai: Node3D, ponto: Vector3) -> void:
	for camada in [[0.052, -0.003, "lasca"], [0.025, -0.005, "vao"]]:
		var pontos := PackedVector3Array()
		var normais := PackedVector3Array()
		var cores := PackedColorArray()
		var borda: Array = range(11).map(func(i): return Vector3(cos(i * TAU / 11), 0, sin(i * TAU / 11)) * camada[0] * rng.randf_range(0.7, 1.25))
		for i in borda.size():
			for p in [Vector3.ZERO, borda[(i + 1) % borda.size()], borda[i]]:
				pontos.append(p)
				normais.append(Vector3.DOWN)
				cores.append(Color.WHITE)
		var dados := []
		dados.resize(Mesh.ARRAY_MAX)
		dados[Mesh.ARRAY_VERTEX] = pontos
		dados[Mesh.ARRAY_NORMAL] = normais
		dados[Mesh.ARRAY_COLOR] = cores
		var malha := ArrayMesh.new()
		malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dados)
		var no := MeshInstance3D.new()
		no.name = "FuroNoForro"
		no.mesh = malha
		no.material_override = cache_material(camada[2])
		no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		no.visibility_range_end = ALCANCE
		pai.add_child(no)
		no.position = ponto + Vector3.UP * camada[1]

# ---------------------------------------------------------------- material
# O material comum do projeto (dressing.surface) tem um grão forte, que em peça
# clara e pequena vira estampa. Mesmo brilho médio, grão discreto.
static func pintura(cor: Color) -> StandardMaterial3D:
	var feitos := Art.cache("abandono_material")
	var chave := "tinta" + cor.to_html()
	if feitos.has(chave): return feitos[chave]
	if not feitos.has("grao"):
		var rampa := Gradient.new()
		rampa.set_color(0, Color(0.60, 0.58, 0.52))
		rampa.set_color(1, Color(0.80, 0.785, 0.72))
		feitos["grao"] = Mat.noise_texture(0.03, 3, 128, 128, rampa)
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	material.roughness = 0.85
	material.albedo_texture = feitos["grao"]
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE * 2
	feitos[chave] = material
	return material

static func cache_material(nome: String) -> Material:
	var feitos := Art.cache("abandono_material")
	if feitos.has(nome): return feitos[nome]
	var material := StandardMaterial3D.new()
	material.roughness = 1.0
	material.metallic_specular = 0.0
	match nome:
		"papel":
			material.albedo_color = Color(0.50, 0.49, 0.45)
			material.vertex_color_use_as_albedo = true
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
		"lasca":
			material = Mat.photographic("damaged_plaster", 0.6)
			material.vertex_color_use_as_albedo = true
		"poeira":
			material.albedo_color = Color(0.36, 0.33, 0.27, 0.55)
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		"marca":
			material.albedo_texture = textura_da_marca()
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		"vao":
			material.albedo_color = Color(0.012, 0.011, 0.010)
		"tubo":
			material.albedo_color = Color(0.36, 0.36, 0.32)
	feitos[nome] = material
	return material
