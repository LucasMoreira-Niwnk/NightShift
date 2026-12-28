extends Node
## ============================================================================
## NIGHTSHIFT — ULTRA GRAPHICS (na tela: HIGH TEXTURE, em Configurações > Vídeo)
## ============================================================================
## FAMÍLIA: Render (res://scripts/ultra_graphics.gd)
## QUEM CRIA: chapter_world.gd, junto dos filtros de imagem.
## QUEM APLICA: game_settings.gd, com a chave "ultra" das preferências, e
##   main.gd quando o cenário editável termina de entrar.
## OBJETIVO DO AGENTE:
##   Liga e desliga o visual opcional. Desligado (o padrão), o jogo é o de
##   sempre. São três partes:
##   - imagem (AO, reflexo, tom, cor): screen_filters.gd, que já guarda os
##     valores originais do Environment e convive com o filtro escolhido;
##   - brilho do piso e cor do rodameio por andar: uniforme global
##     `ultra_graphics`, lido por aged_architecture.gdshader;
##   - lâmpadas, chuva, marcas, poeira e luz da rua: aqui.
## AVISO: só muda a cor de lâmpada com luminária. Emergência, pistas, telas e
##   o Mêmesis têm cor com sentido na história e ficam como estão.
## ============================================================================

const RECEPCAO := Color(1.0, 0.72, 0.42)
const SEGUNDO := Color(1.0, 0.74, 0.46)
const TERCEIRO := Color(0.78, 0.92, 1.0)
# [textura, posição, tamanho, normal da face]
const MARCAS := [
	["escorrido", Vector3(1.9, 1.75, -2.5), Vector2(2.2, 1.9), Vector3.LEFT],
	["escorrido", Vector3(-1.9, 1.75, -8.5), Vector2(1.6, 1.9), Vector3.RIGHT],
	["escorrido", Vector3(-5.6, 1.75, 4.1), Vector2(2.6, 1.9), Vector3.BACK],
	["escorrido", Vector3(6, 1.75, -9.9), Vector2(2.4, 1.9), Vector3.BACK],
	["escorrido", Vector3(-1.5, 5.95, -4), Vector2(2.0, 1.9), Vector3.RIGHT],
	["escorrido", Vector3(1.5, 5.95, 2), Vector2(2.4, 1.9), Vector3.LEFT],
	["trilho", Vector3(0, 0, -6), Vector2(2.2, 18), Vector3.UP],
	["trilho", Vector3(0, 4.2, -3), Vector2(1.8, 18), Vector3.UP],
]
# Sódio da rua entrando pelas janelas: [de onde, para onde]. O foco nasce rente ao
# vidro, por dentro: do lado de fora ele pintava um círculo laranja na fachada.
const RUA := [
	[Vector3(4.38, 2.27, 11.7), Vector3(2.5, 0.2, 7)],
	[Vector3(-5.18, 2.27, 11.7), Vector3(-4, 0.2, 7)],
	[Vector3(7.75, 6.35, 2), Vector3(3, 4.4, 2)],
]
const POEIRA := [Vector3(0, 1.7, 8), Vector3(-5, 1.6, 1), Vector3(5, 1.6, -6), Vector3(0, 5.8, 2), Vector3(0, 10, -2)]
const CHUVA := 1100

var game: Node
var ligado := false
# Fora de `world` de propósito: oclusão de lâmpadas, energia, camadas e
# cenário editável varrem os filhos dele e tratariam isto como cenário.
var raiz: Node3D
var focos: Array[SpotLight3D] = []
var lampadas: Array = []
var chuvas: Array = []

func aplicar(ligar: bool) -> void:
	# Antes disso o cenário editável ainda vai reescrever cor e material.
	if ligar == ligado or not game.scenery_applied: return
	ligado = ligar
	RenderingServer.global_shader_parameter_set("ultra_graphics", 1.0 if ligar else 0.0)
	game.world.drifting_fog.fator = 0.4 if ligar else 1.0
	if ligar: montar()
	else: desmontar()

func montar() -> void:
	raiz = Node3D.new()
	raiz.name = "UltraGraphics"
	game.add_child(raiz)
	pintar_lampadas()
	engrossar_chuva()
	for dados in MARCAS: marca(dados)
	for dados in RUA: foco(dados)
	for ponto in POEIRA: poeira(ponto)

func desmontar() -> void:
	raiz.queue_free()
	focos.clear()
	for e in lampadas:
		if not is_instance_valid(e.luz): continue
		e.luz.light_color = e.cor
		e.luz.light_specular = e.brilho
		e.luz.light_volumetric_fog_energy = e.nevoa
	lampadas.clear()
	for e in chuvas:
		if not is_instance_valid(e.no): continue
		e.no.amount = e.gotas
		e.no.material_override = e.material
	chuvas.clear()

func _process(_delta: float) -> void:
	# A luz da rua cai com o apagão, como os postes. Sem sombra do cenário ela
	# atravessaria a parede, então também sai.
	for f in focos: f.visible = game.world.interior_powered and game.world.light_culling.static_shadows
	if not ligado: return
	# O amanhecer da sala branca (final) ficava leitoso com a exposição do
	# Ultra: lá a imagem volta à original, e só lá.
	var camera := get_viewport().get_camera_3d()
	if camera == null: return
	var p := camera.global_position
	game.world.filters.aplicar(game.world.filters.atual, not (p.x < -100.0 and p.z > 50.0))

# Cor por andar; null deixa a lâmpada como está. A recepção reproduzida e o
# corredor repetido (caps. 3–5) copiam lugares do prédio e seguem a cor deles.
func cor_do_lugar(p: Vector3):
	if p.x > 100.0: return TERCEIRO if p.z < 0.0 else RECEPCAO
	if absf(p.x) > 9.0 or game.world.is_outdoors(p): return null
	if p.y > 8.0: return TERCEIRO
	if p.y > 4.0: return SEGUNDO
	return RECEPCAO if p.z > 4.0 else null

func pintar_lampadas() -> void:
	for luminaria in game.world.lighting_fixtures:
		if not is_instance_valid(luminaria): continue
		var luz: Light3D = luminaria.source
		if not is_instance_valid(luz) or game.world.is_outdoors(luz.global_position): continue
		lampadas.append({"luz": luz, "cor": luz.light_color, "brilho": luz.light_specular, "nevoa": luz.light_volumetric_fog_energy})
		var cor = cor_do_lugar(luz.global_position)
		if cor != null: luz.light_color = cor
		# O piso encerado reflete a sala, mas sem um ponto limpo embaixo de cada
		# lâmpada (decisão do Lucas para o piso, ver materials.gd).
		luz.light_specular = 0.12
		luz.light_volumetric_fog_energy = 1.2

func engrossar_chuva() -> void:
	var gota := StandardMaterial3D.new()
	gota.albedo_color = Color(0.75, 0.80, 0.85, 0.34)
	gota.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Gota colada na câmera virava uma barra branca atravessando a tela.
	gota.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	gota.distance_fade_min_distance = 1.5
	gota.distance_fade_max_distance = 4.0
	for no in game.world.architecture.find_children("*", "CPUParticles3D", true, false):
		chuvas.append({"no": no, "gotas": no.amount, "material": no.material_override})
		no.amount = CHUVA
		no.material_override = gota

func marca(dados: Array) -> void:
	var decalque := Decal.new()
	decalque.texture_albedo = load("res://assets/textures/ultra/%s.png" % dados[0])
	var normal: Vector3 = dados[3]
	decalque.size = Vector3(dados[2].x, 0.5, dados[2].y)
	var cima := Vector3.UP if absf(normal.y) < 0.5 else Vector3.BACK
	decalque.basis = Basis(normal.cross(-cima), normal, -cima)
	decalque.position = dados[1]
	decalque.normal_fade = 0.4
	decalque.cull_mask = 1 | game.world.UPPER_LAYER
	raiz.add_child(decalque)

func foco(dados: Array) -> void:
	var luz := SpotLight3D.new()
	luz.light_color = Color(1.0, 0.62, 0.28)
	luz.light_energy = 2.0
	# De perto, o reflexo virava uma bola de luz no piso.
	luz.light_specular = 0.05
	luz.spot_range = 14.0
	luz.spot_angle = 38.0
	luz.spot_attenuation = 0.6
	luz.shadow_enabled = true
	luz.light_volumetric_fog_energy = 0.35
	raiz.add_child(luz)
	luz.look_at_from_position(dados[0], dados[1])
	focos.append(luz)

# Parada no ar e iluminada: só aparece dentro da luz.
func poeira(ponto: Vector3) -> void:
	var graos := CPUParticles3D.new()
	graos.name = "Poeira"
	graos.amount = 260
	graos.lifetime = 14.0
	graos.preprocess = 14.0
	graos.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	graos.emission_box_extents = Vector3(7.0 if ponto.z == 8.0 else 3.0, 1.3, 3.4)
	graos.gravity = Vector3(0, -0.004, 0)
	graos.initial_velocity_min = 0.01
	graos.initial_velocity_max = 0.05
	graos.spread = 180.0
	var material := StandardMaterial3D.new()
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.9, 0.85, 0.75, 0.5)
	var grao := QuadMesh.new()
	grao.size = Vector2(0.005, 0.005)
	grao.material = material
	graos.mesh = grao
	graos.position = ponto
	graos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(graos)
