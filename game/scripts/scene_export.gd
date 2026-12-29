extends Node
## ============================================================================
## NIGHTSHIFT — EXPORTAR O PRÉDIO COMO CENA (para assar luz)
## ============================================================================
## FAMÍLIA: Ferramenta (res://scripts/scene_export.gd)
## QUEM CRIA: main.gd, só com `--export-scene` (tools/godot.ps1 -Mode export).
## OBJETIVO DO AGENTE:
##   O prédio nasce em código, e o `LightmapGI.bake()` não é exposto a script:
##   assar é ação do editor, e o editor só assa o que está salvo numa cena.
##   Esta ferramenta roda o mundo uma vez e grava a parte estática dele como
##   `.tscn`, com UV2 e `gi_mode = STATIC`, pronta para abrir no editor e
##   apertar "Bake Lightmaps". É o passo que o TrackMania faz uma vez por mapa.
## AVISO: a cena gravada é só para assar. Ela não é o jogo: porta, objeto da
##   história e vulto ficam de fora de propósito, porque se movem.
## ============================================================================

# Binario, nao `.tscn`: em texto a primeira tentativa gravou 2,35 GB, porque
# cada malha vira array escrito por extenso.
const PASTA := "res://scenes/bake/"
# Um mapa por parte, cada um assado sozinho. As cinco ultimas sao as salas da
# historia. O que nao cai em nenhuma e "resto": luz em tempo real.
const PARTES := ["terreo", "andar2", "andar3", "escadas", "externa", "subsolo", "simulacao", "transmissoes", "branca", "repetido", "falsa"]
# O volume de cada parte: o que cruza ele e nao e dela entra so para bloquear
# luz (contexto), ou a lampada vaza pela laje ou pela parede que ficou fora.
const VOLUME := {
	"terreo": AABB(Vector3(-8.4, -0.5, -14.4), Vector3(16.8, 4.0, 26.8)),
	"andar2": AABB(Vector3(-8.4, 3.2, -14.4), Vector3(16.8, 4.8, 26.8)),
	"andar3": AABB(Vector3(-8.4, 7.7, -14.4), Vector3(16.8, 4.6, 26.8)),
	"escadas": AABB(Vector3(-14.7, -0.5, -24.6), Vector3(17.9, 13.0, 28.0)),
	"externa": AABB(Vector3(-15.0, -0.5, -25.0), Vector3(23.6, 9.0, 37.5)),
	"subsolo": AABB(Vector3(-200.0, -8.0, -50.0), Vector3(80.0, 24.0, 100.0)),
	# Salas da historia, longe do predio (basement.gd e research_floor.gd).
	"simulacao": AABB(Vector3(-165.0, -1.0, -105.0), Vector3(10.0, 6.0, 10.0)),
	"transmissoes": AABB(Vector3(-180.0, -1.0, -180.0), Vector3(40.0, 6.0, 10.0)),
	"branca": AABB(Vector3(-165.0, -1.0, 95.0), Vector3(10.0, 6.0, 10.0)),
	"repetido": AABB(Vector3(155.0, -1.0, -130.0), Vector3(10.0, 6.0, 32.0)),
	"falsa": AABB(Vector3(150.0, -1.0, 102.0), Vector3(20.0, 6.0, 15.0)),
}
# O BoxMesh nasce com 20 cm por texel de lightmap. Dentro: 2,5 cm, senao a
# sombra nao tem borda. A rua tem 62 x 80 m numa peca so: 5 cm e o que cabe.
const ESCALA := {"externa": 4.0}
const ESCALA_DENTRO := 8.0
const MOVEL_TEXELS := 16
# Piso: metade do texel da parede (1,25 cm), porque e nele que a sombra cai.
const PISO := 2.0
# Peca menor que isto nao segura luz que importe e so encareceria o bake.
const CONTEXTO_MINIMO := 1.5
# Posicao de cada malha exportada, na ordem em que foi exportada, vai para
# `<parte>-malhas.json`. E por ela que o jogo reencontra, em tempo de execucao,
# qual malha corresponde a cada fatia do lightmap: a ordem da varredura nao se
# repete, a posicao sim.

const Porta := preload("res://scripts/door.gd")
const FORA := [1.0e9, 0.0, 0.0, 0.0, 0.0, 0.0]

var game: Node
# Malhas preparadas, por recurso de origem: sem isto cada uma das 3737 copias
# carregava a sua propria, e o arquivo explodia.
var prontas: Dictionary = {}

# Tamanho no mundo, igual antes e depois de `caixa_real`: a caixa unitaria
# escalada e a caixa de tamanho real dao o mesmo numero.
static func medida(mesh: MeshInstance3D) -> Vector3:
	return mesh.get_aabb().size * mesh.global_transform.basis.get_scale()

# A mesma regra vale aqui e em baked_light.gd: e ela que decide em qual mapa a
# malha procura a sua fatia.
static func parte_da_malha(world: Node, mesh: VisualInstance3D) -> String:
	if mesh.layers & world.EXTERIOR_LAYER: return "externa"
	return parte_do_ponto(world, mesh.global_position)

static func parte_do_ponto(world: Node, ponto: Vector3) -> String:
	if world.is_outdoors(ponto): return "externa"
	if absf(ponto.x) > 100.0:
		for parte in ["subsolo", "simulacao", "transmissoes", "branca", "repetido", "falsa"]:
			if VOLUME[parte].has_point(ponto): return parte
		return "resto"
	# As duas torres de escada, de cima a baixo.
	if ponto.x < -8.15 or ponto.z < -14.2: return "escadas"
	if ponto.y < 3.2: return "terreo"
	return "andar2" if ponto.y < 7.8 else "andar3"

func run() -> void:
	await get_tree().process_frame
	# Espera o cenario terminar de nascer e a ultima etiquetagem (RETAG_AT, no
	# quadro 600) trocar camadas e malhas: no _ready do mundo metade nao existe.
	for quadro in range(650): await get_tree().process_frame
	acender_tudo()
	# --parte=nome exporta so uma: reexportar troca o indice das outras.
	var pedidas: Array = []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--parte="): pedidas.append(arg.get_slice("=", 1))
	for parte in PARTES:
		if pedidas.is_empty() or parte in pedidas: exportar(parte)
	print("EXPORT_DONE")
	get_tree().quit(0)

func exportar(parte: String) -> void:
	var raiz := Node3D.new()
	raiz.name = "Assar_" + parte
	var classificador := preload("res://scripts/shadow_map.gd").new()
	classificador.game = game
	var malhas := 0
	var sem_uv2 := 0
	var posicoes: Array = []
	for mesh in game.world.find_children("*", "MeshInstance3D", true, false):
		# Na arvore, nao so `visible`: filho de no escondido entrava no mapa (o
		# sosia na recepcao e os vultos do corredor foram assados assim).
		if mesh.mesh == null or not mesh.is_visible_in_tree(): continue
		# O bake ignora `cast_shadow` e trataria como parede o que no jogo nao faz
		# sombra: o vidro da lanterna prendia a luz do poste. Fora do mapa, a
		# peca segue acesa em tempo real.
		if mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: continue
		var propria: bool = parte_da_malha(game.world, mesh) == parte
		if not propria and not bloqueia(mesh, parte): continue
		if not classificador.reason(mesh).is_empty(): continue
		var copia := MeshInstance3D.new()
		var chave: int = mesh.mesh.get_instance_id()
		if not prontas.has(chave): prontas[chave] = preparar(mesh.mesh)
		copia.mesh = prontas[chave]
		if copia.mesh == null:
			sem_uv2 += 1
			continue
		copia.material_override = mesh.material_override
		copia.gi_mode = GeometryInstance3D.GI_MODE_STATIC
		raiz.add_child(copia)
		copia.owner = raiz
		copia.global_transform = mesh.global_transform
		game.world.caixa_real(copia)
		# Posicao E tamanho: so a posicao trocava a fatia entre pecas empilhadas
		# no mesmo ponto, e a sombra de uma aparecia na outra.
		var medida: Vector3 = medida(mesh)
		# Contexto entra na contagem (a ordem das fatias e a ordem dos nos) com
		# uma posicao que nenhuma malha do jogo tem.
		if not propria:
			# Menor que isso alguma peca vira zero e o Godot recusa o bake inteiro.
			if copia.mesh is PrimitiveMesh: copia.gi_lightmap_texel_scale = 0.1
			posicoes.append(FORA)
			continue
		var tamanho: Vector3 = copia.get_aabb().size * copia.global_transform.basis.get_scale()
		if copia.mesh is BoxMesh and tamanho.y < 0.6 and minf(tamanho.x, tamanho.z) > 1.0:
			var maior: float = maxf(copia.mesh.lightmap_size_hint.x, copia.mesh.lightmap_size_hint.y) * ESCALA.get(parte, ESCALA_DENTRO)
			copia.gi_lightmap_texel_scale = clampf(4000.0 / maior, 1.0, PISO)
		posicoes.append([
			snappedf(mesh.global_position.x, 0.001),
			snappedf(mesh.global_position.y, 0.001),
			snappedf(mesh.global_position.z, 0.001),
			snappedf(medida.x, 0.001), snappedf(medida.y, 0.001), snappedf(medida.z, 0.001)])
		malhas += 1
	classificador.free()
	var portas := 0
	for porta in game.world.find_children("*", "StaticBody3D", true, false):
		if porta.get_script() != Porta or porta.glazed: continue
		if not VOLUME[parte].grow(0.5).has_point(porta.global_position + Vector3.UP): continue
		fechar(raiz, porta)
		posicoes.append(FORA)
		portas += 1
	print("EXPORT %s: %d portas fechadas, %d pecas de contexto" % [parte, portas, posicoes.size() - malhas - portas])
	var luzes := 0
	for lamp in game.world.find_children("*", "Light3D", true, false):
		if lamp is DirectionalLight3D: continue
		if not lamp.is_visible_in_tree(): continue
		if parte_do_ponto(game.world, lamp.global_position) != parte: continue
		var copia: Light3D = lamp.duplicate(0) as Light3D
		if copia == null: continue
		raiz.add_child(copia)
		copia.owner = raiz
		copia.global_transform = lamp.global_transform
		copia.visible = true
		# Sem isto o bake ignora a luz: no Godot 4 o padrao e dinamica. STATIC
		# assa luz direta e sombra; no jogo a lampada vira STATIC tambem e para
		# de pintar o cenario assado (baked_light.gd). O corredor pisca no
		# ritmo: assa so a luz rebatida e a direta continua em tempo real.
		copia.light_bake_mode = Light3D.BAKE_DYNAMIC if game.world.corridor_lights.has(lamp) else Light3D.BAKE_STATIC
		copia.shadow_enabled = true
		copia.layers = 1
		copia.light_cull_mask = 0xFFFFF
		luzes += 1
	var assador := LightmapGI.new()
	assador.name = "LightmapGI"
	# O bake baixo de um salto so carregou quase nenhuma energia (HANDOFF,
	# 2026-11-10). Alta com tres saltos e o teste de se o mapa presta.
	# BAKE_RASCUNHO=1: media, para achar defeito rapido. Oficial e sempre alta.
	assador.quality = LightmapGI.BAKE_QUALITY_MEDIUM if OS.has_environment("BAKE_RASCUNHO") else LightmapGI.BAKE_QUALITY_HIGH
	assador.bounces = 3
	# O filtro de ruido alisa a borda da sombra junto: a cadeira virava mancha.
	assador.use_denoiser = false
	assador.max_texture_size = 4096
	# O ambiente "Cena" assava luz azulada de ceu dentro do predio inteiro (no
	# teste do bloco, chao fora do alcance das lampadas saia aceso). O ambiente
	# e o da noite do jogo, a mesma cor fraca do chapter_world.gd.
	assador.environment_mode = LightmapGI.ENVIRONMENT_MODE_CUSTOM_COLOR
	assador.environment_custom_color = Color(0.18, 0.26, 0.30)
	assador.environment_custom_energy = 0.04
	assador.texel_scale = ESCALA.get(parte, ESCALA_DENTRO)
	raiz.add_child(assador)
	assador.owner = raiz
	var indice := FileAccess.open(PASTA + parte + "-malhas.json", FileAccess.WRITE)
	if indice != null: indice.store_string(JSON.stringify(posicoes))
	conferir(raiz, parte)
	var texels := 0.0
	for malha in raiz.find_children("*", "MeshInstance3D", true, false):
		if not (malha.mesh is PrimitiveMesh): malha.gi_lightmap_texel_scale = 1.0 / assador.texel_scale
		var lado: Vector2 = Vector2(malha.mesh.lightmap_size_hint) * malha.gi_lightmap_texel_scale * assador.texel_scale
		if minf(lado.x, lado.y) < 1.0 or maxf(lado.x, lado.y) > assador.max_texture_size: print("EXPORT_RUIM %s: malha com lightmap %s" % [parte, lado])
		texels += malha.mesh.lightmap_size_hint.x * malha.mesh.lightmap_size_hint.y * pow(malha.gi_lightmap_texel_scale, 2.0)
	print("EXPORT %s: %.1f milhoes de texels" % [parte, texels * assador.texel_scale * assador.texel_scale / 1.0e6])
	gravar(raiz, PASTA + parte + ".scn", malhas, luzes, sem_uv2)
	raiz.free()

func bloqueia(mesh: MeshInstance3D, parte: String) -> bool:
	var caixa: AABB = mesh.global_transform * mesh.get_aabb()
	return caixa.get_longest_axis_size() >= CONTEXTO_MINIMO and VOLUME[parte].intersects(caixa)

# A folha fechada, so para o bake: no jogo a porta continua abrindo, em tempo
# real. Assada aberta, a luz da sala ficava pintada no corredor de porta fechada.
func fechar(raiz: Node3D, porta: Node3D) -> void:
	var caixa := BoxMesh.new()
	var escala: Vector3 = porta.global_transform.basis.get_scale()
	# O batente e filho da porta e fica fora do bake: a folha cobre o lugar dele
	# e entra na parede. Da largura exata, a luz passava por uma fresta.
	caixa.size = Vector3((porta.width + 0.3) / escala.x, 2.7, 0.1)
	caixa.add_uv2 = true
	var folha := MeshInstance3D.new()
	folha.mesh = caixa
	folha.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	folha.gi_lightmap_texel_scale = 0.1
	raiz.add_child(folha)
	folha.owner = raiz
	folha.global_transform = porta.global_transform.translated_local(Vector3(0, 1.3, 0))

# UV2 é a condição do lightmap. BoxMesh gera sozinho com `add_uv2`; o resto
# precisa do desdobrador, que existe no binário do editor.
# O bake tem de pegar o predio aceso. Rodando, o que existe e o estado do
# capitulo 1: corredor sem energia, ritmo piscando as lampadas e a oclusao
# apagando tudo o que a camera nao ve. Nada disso pode ir para o lightmap.
func acender_tudo() -> void:
	if game.world.light_culling != null:
		game.world.light_culling.enabled = false
		game.world.light_culling.static_shadows = true
	game.world.set_interior_power(true)
	game.world.corridor_powered = true
	if game.world.upper != null: game.world.upper.apply_state()
	# O 3o andar e o exterior somem quando o jogador esta longe deles.
	if game.world.research != null: game.world.research.root_research.visible = true
	game.world.architecture.visible = true
	# O ritmo do corredor reescreve `visible` todo quadro: para o relogio.
	game.world.set_process(false)
	# Respeita o estado autorado de cada luminaria: forcar todas acendia tambem
	# a luz vermelha de emergencia do segundo andar, que nunca acende em jogo,
	# e o bake sairia com as salas em vermelho.
	for entrada in game.world.building_lights: entrada.light.visible = bool(entrada.enabled)
	for luz in game.world.corridor_lights: luz.visible = true
	if game.world.upper != null:
		for luz in game.world.upper.emergency_lights:
			if is_instance_valid(luz): luz.visible = false

func preparar(origem: Mesh) -> Mesh:
	if origem is PrimitiveMesh:
		var copia: PrimitiveMesh = origem.duplicate() as PrimitiveMesh
		copia.set("add_uv2", true)
		return copia
	# baked_light.gd so aplica o mapa em caixa e afins: o modelo importado entra
	# so para fazer sombra e rebater. O raio le a opacidade no mapa da peca, e no
	# desdobramento normal a luz vazava pelas emendas (riscos claros na sombra da
	# cadeira). Todas as faces apontam para o mesmo ponto do mapa, e um triangulo
	# de 0,1 mm pinta esse ponto de opaco.
	var arrays := ArrayMesh.new()
	var ponto := Vector3.ZERO
	for superficie in range(origem.get_surface_count()):
		var dados: Array = origem.surface_get_arrays(superficie)
		ponto = dados[Mesh.ARRAY_VERTEX][0]
		var uv2 := PackedVector2Array()
		uv2.resize(dados[Mesh.ARRAY_VERTEX].size())
		uv2.fill(Vector2(0.25, 0.25))
		dados[Mesh.ARRAY_TEX_UV2] = uv2
		arrays.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dados)
	var selo: Array = []
	selo.resize(Mesh.ARRAY_MAX)
	selo[Mesh.ARRAY_VERTEX] = PackedVector3Array([ponto, ponto + Vector3(0.0001, 0, 0), ponto + Vector3(0, 0, 0.0001)])
	selo[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP])
	selo[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0, 1)])
	selo[Mesh.ARRAY_TEX_UV2] = selo[Mesh.ARRAY_TEX_UV]
	arrays.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, selo)
	arrays.lightmap_size_hint = Vector2i(MOVEL_TEXELS, MOVEL_TEXELS)
	return arrays
func gravar(raiz: Node3D, destino: String, malhas: int, luzes: int, sem_uv2: int) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(destino).get_base_dir())
	var pacote := PackedScene.new()
	if pacote.pack(raiz) != OK:
		print("EXPORT: nao consegui empacotar a cena")
		return
	var erro := ResourceSaver.save(pacote, destino)
	if erro != OK:
		print("EXPORT: falha ao gravar %s (erro %d)" % [destino, erro])
		return
	print("EXPORT: %s | %d malhas estaticas, %d luzes assaveis, %d malhas sem UV2" % [destino, malhas, luzes, sem_uv2])

func conferir(raiz: Node3D, parte: String) -> void:
	var acesas := 0
	var assaveis := 0
	for luz in raiz.find_children("*", "Light3D", true, false):
		if luz.visible: acesas += 1
		if luz.light_bake_mode != Light3D.BAKE_DISABLED: assaveis += 1
	print("EXPORT conferencia %s: %d luzes acesas, %d marcadas para assar" % [parte, acesas, assaveis])
