extends Node
## ============================================================================
## NIGHTSHIFT — QUALIDADE DE LUZ (oclusão de lâmpadas)
## ============================================================================
## FAMÍLIA: Render (res://scripts/light_culling.gd)
## QUEM CRIA: chapter_world.gd, depois de montar os dois andares.
## OBJETIVO DO AGENTE:
##   O prédio tem 28 lâmpadas com sombra e 4400 malhas; cada lâmpada visível
##   custa uma passada de sombra, e o SubViewport do CCTV paga a conta de novo.
##   Aqui cada lâmpada ganha uma caixa do volume que ela realmente ilumina,
##   recortada nas paredes uma vez só. A cada quadro, uma fatia das lâmpadas é
##   reavaliada: se nenhum canto do volume estiver no quadro E sem parede no
##   caminho, a lâmpada para de iluminar e de projetar sombra.
## AVISO: não mexe em `visible`. Quem decide se a lâmpada está acesa é o
##   capítulo (ritmo do corredor, blecaute, energia) — este nó só desliga a
##   contribuição de quem ninguém está vendo.
## ============================================================================

# Testar a caixa no frustum não adianta nada (medido: 20,1 -> 20,0 fps): num
# prédio quase toda lâmpada está dentro do campo de visão, atrás de uma parede.
# O que paga é o raio. A caixa serve para o raio ter o que mirar além do centro
# da lâmpada: assim o facho que escapa por uma porta aberta mantém a luz acesa.

# Visitas de tolerância antes de apagar: evita piscar ao cruzar uma porta, e
# cobre o rodizio de pontos (RODIZIO visitas + 1) — uma lampada vista so por
# um ponto raro nao apaga enquanto o rodizio nao volta a ele. ~330 ms a 15 Hz.
const GRACE := 5
const FULL_MASK := 0xFFFFF
# Alem disto a lampada continua acesa, mas para de projetar sombra: a sombra de
# um poste a 20 m nao se le e custa uma passada inteira sobre o cenario. Medido
# na entrada olhando a rua: 67,7 -> 80,0 fps. Apagar a luz distante em vez da
# sombra nao rendeu nada e escureceria a rua, entao nao se faz.
var shadow_range := 14.0
const CCTV_ONLY := 4
# O frustum sozinho e estreito demais para luz: uma lampada logo fora do canto
# da tela ainda ilumina o que esta na tela, e apagava. O teste aceita um cone
# mais largo que o campo de visao.
var extra_angulo := 40.0
# Alcance de desenho dos objetos pequenos. Parede, piso, escada e luminaria
# nao entram: so o que e miudo o bastante para nao fazer falta de longe. Vale
# tambem para a escadaria, onde as paredes e as luzes ficam e os objetos so
# aparecem de perto. O motor corta por distancia sozinho, sem custo por quadro.
# Medido no mundo, nao na malha: o modelo importado vem com a escala no no, e
# um arbusto de 0,33 m em cena tem 2,63 m de malha. Media errado, ficava de
# fora. O limiar tambem subiu: o extintor da 0,80 m e caia bem na borda.
const PROP_MAX := 1.2
# Segunda faixa: movel (mesa, cadeira, armario) some no dobro do alcance. Peca
# de parede, piso e teto nunca entra, mesmo pequena — o cabecote de 1,6 m
# sobre a porta sumindo de longe abria um buraco na parede.
const MEDIO_MAX := 3.0
var prop_range := 14.0: set = set_prop_range
const PROP_FADE := 2.0
const LightingFixtureScript := preload("res://scripts/lighting_fixture.gd")

var game: Node
var enabled := true: set = set_enabled
# Sombra do cenario. Desligada (o padrao), so personagens, portas e objetos da
# historia projetam: dobra o FPS e achata a cena. A classificacao vem do mesmo lugar que escreve
# docs/shadow-map.md, para o menu e o mapa nunca discordarem.
var static_shadows := false: set = set_static_shadows
var static_meshes: Array = []
# Vidros do predio. Servem de gatilho para o exterior: sem nenhum no campo de
# visao, a fachada e o estacionamento nao tem como aparecer, e sao 4000 draw
# calls. Medido no corredor do 2o andar olhando para a entrada: 71 -> 200 fps.
var panes: Array = []
# Distancia abaixo da qual uma vidraca conta mesmo fora do campo de visao.
const PERTO_DO_VIDRO := 3.0
# O cenario termina de nascer depois das preferencias serem aplicadas: no
# arranque a lista pegava 2796 das 3737 malhas e deixava metade do ganho na
# mesa. Por isso a revisita nos primeiros segundos. Depois disso so o menu
# remonta a lista: varrer 4400 malhas nao e coisa de fazer em laco.
const REFRESH_AT := [30, 120, 300]
var ticks := 0
# Cada lampada e revista no maximo CHECK_HZ vezes por segundo, nao a cada
# quadro: a 150 fps eram 150 rodadas de raio por segundo para uma decisao que o
# olho nao distingue de 15. O trabalho e ESPALHADO pelos quadros (uma fatia de
# lampadas por quadro, proporcional ao delta). A primeira versao revisava as 32
# de uma vez a cada 1/15 s: medido com o jogador andando, isso dava picos de
# 19 ms (p95) contra 9,5 ms sem o culling — a GPU ficava em 50% esperando.
const CHECK_HZ := 15.0
var acumulado := 0.0
var relogio_vaos := 0.0
# Medido: lampada escondida custa 190-310 us (25 pontos de amostra com raio, e
# os saltos por vidro); visivel sai cedo, 14-72 us. De 32, 26 a 31 estao
# escondidas em qualquer ponto do predio. Por isso:
# - parado nao custa nada: mesma camera e mesmas portas, mesmo resultado. So
#   para de revisar depois de voltas suficientes para a tolerancia assentar;
# - rodizio de pontos de amostra (ver RODIZIO em seen_from).
# Tentado e tirado: rever lampada longe a 5 Hz. Rendia pouco (predio compacto,
# quase tudo a menos de 10 m) e, somado ao rodizio, o poste da rua acendia
# ~800 ms depois de entrar na vista.
var cena_portas := ""
var cena_cameras: Array = []
var revisoes_estaveis := 0
var visitas: Array = []

var lamps: Array = []
var volumes: Array = []
var grace: Array = []
# Camada original de cada lampada. Uma lampada que so o CCTV enxerga vai para a
# camada do CCTV: continua alimentando a CAM-04 e para de iluminar o jogador.
# Sem isto, 22 lampadas ficavam acesas por causa da camera de seguranca e
# atravessavam parede na vista do jogador, com a sombra do cenario desligada.
var base_layers: Array = []
# Sombra como o cenario autorou. O corte por distancia so pode TIRAR sombra de
# quem tinha; nunca dar sombra a quem foi feito sem ela.
var base_shadow: Array = []
# Mascara de iluminacao de cada lampada. A do poste de rua cobre so a camada
# externa; a oclusao precisa devolver ESSA mascara ao reacender, nao a cheia.
var base_cull: Array = []
# Porta aberta abre a sala: enquanto estiver aberta, o alcance dos objetos do
# outro lado nao vale, senao o movel some justamente quando se olha de fora.
const VAO_RAIO := 9.0
# Lista propria dos objetos que receberam alcance. `static_meshes` nao serve:
# ela e esvaziada quando a sombra do cenario esta ligada, e a porta precisa
# liberar objeto nos dois modos.
var com_alcance: Array = []
var liberados: Dictionary = {}
# Lampadas cuja luz ja esta no lightmap assado: ficam apagadas enquanto a luz
# assada estiver ligada, senao a sala recebe a mesma luz duas vezes e nao ha
# ganho nenhum de desempenho.
var cobertas_pelo_bake: Dictionary = {}
var assinatura_portas := ""
var cursor := 0

func _ready() -> void:
	name = "LightCulling"

# Idempotente de proposito: metade das lampadas nasce depois do _ready do
# mundo, entao isto roda de novo nos primeiros segundos e so acrescenta o que
# ainda nao esta na lista.
func build() -> void:
	var space: PhysicsDirectSpaceState3D = game.world.get_world_3d().direct_space_state
	for lamp in game.world.find_children("*", "Light3D", true, false):
		if lamps.has(lamp): continue
		if lamp is DirectionalLight3D: continue
		# Antes so entravam as que projetam sombra, e as outras dez nunca eram
		# apagadas: com a sombra do cenario desligada, elas atravessam parede.
		# Fora ficam so as dos vultos, que andam — o volume delas e calculado
		# uma vez e deixaria de valer no primeiro passo.
		if vulto(lamp): continue
		lamps.append(lamp)
		volumes.append(lit_volume(space, lamp))
		grace.append(GRACE)
		base_layers.append(lamp.layers)
		base_shadow.append(lamp.shadow_enabled)
		# Lampada de fora ilumina so a geometria de fora.
		if game.world.is_outdoors(lamp.global_position):
			lamp.light_cull_mask = game.world.EXTERIOR_LAYER
			# Paraboloide duplo: 2 desenhos da area externa por luz em vez dos 6
			# do cubo. Medido no ponto de entrada: +225 chamadas por quadro contra
			# +420. A deformacao perto do poste some na nevoa.
			if lamp is OmniLight3D: lamp.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
		base_cull.append(lamp.light_cull_mask if lamp.light_cull_mask != 0 else FULL_MASK)

# Luz presa a uma criatura que anda: nao entra na oclusao.
func vulto(lamp: Node) -> bool:
	for nome in ["figure", "figure_volume", "figure_mesh"]:
		var dono = game.world.get(nome)
		if dono != null and (dono == lamp or dono.is_ancestor_of(lamp)): return true
	return false

func reach(lamp: Light3D) -> float:
	if lamp is OmniLight3D: return lamp.omni_range
	if lamp is SpotLight3D: return lamp.spot_range
	return 0.0

func lit_volume(space: PhysicsDirectSpaceState3D, lamp: Light3D) -> AABB:
	# A caixa do alcance recortada na primeira parede de cada eixo. A geometria
	# é estática, então isto roda uma vez e nunca mais.
	var origin: Vector3 = lamp.global_position
	var radius := reach(lamp)
	if game != null and game.world != null and game.world.is_outdoors(origin):
		return AABB(origin - Vector3(radius, radius, radius), Vector3(radius * 2.0, radius * 2.0, radius * 2.0))
	var box := AABB(origin, Vector3.ZERO)
	for axis in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.FORWARD, Vector3.BACK]:
		var target: Vector3 = origin + axis * radius
		var query := PhysicsRayQueryParameters3D.create(origin, target)
		query.collision_mask = 1
		var hit: Dictionary = space.intersect_ray(query)
		box = box.expand(hit["position"] if hit.has("position") else target)
	return box

func cameras() -> Array:
	var list: Array = []
	if game.player != null and game.player.camera != null: list.append(game.player.camera)
	var pc: Node = game.computer
	if pc == null: return list
	# A câmera do CCTV olha outro lugar: sem ela no teste, a CAM-04 escurece.
	# Vale enquanto o monitor estiver ligado, nao so quando o feed esta no modo
	# "sempre": fora do terminal ele atualiza com UPDATE_ONCE, que volta sozinho
	# a desligado, e a camera sumia da lista quase o tempo todo.
	if pc.security_camera != null and pc.monitor_power:
		list.append(pc.security_camera)
	# As tres miniaturas do terminal tem lente propria. Sem elas, so o que a
	# camera selecionada via ficava aceso; o resto das miniaturas escurecia.
	if pc.console != null:
		for i in pc.console.previews.size():
			# Atualizam em revezamento (UPDATE_ONCE): vale a lente ativa, nao o modo.
			if pc.console.lentes_ativas[i]:
				list.append(pc.console.lenses[i])
	return list

# Os cantos da caixa nascem EM CIMA da parede: foi ali que o raio de recorte
# parou. Mirar neles faz todo raio bater na parede um triz antes de chegar, e a
# luz apagava com a area dela bem a vista. Encolhe a caixa antes de amostrar, e
# testa a propria lampada primeiro, que e o ponto mais barato de acertar.
const MARGEM := 0.5

func sample_points(index: int) -> Array:
	var pontos: Array = [lamps[index].global_position]
	var box: AABB = volumes[index].grow(-MARGEM)
	if box.size.x <= 0.0 or box.size.y <= 0.0 or box.size.z <= 0.0:
		return pontos
	pontos.append(box.get_center())
	for corner in range(8): pontos.append(box.get_endpoint(corner))
	# Centro das faces: pega o facho no chao e na parede, onde a luz aparece.
	for eixo in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
		pontos.append(box.get_center() + eixo * box.size * 0.5)
		pontos.append(box.get_center() - eixo * box.size * 0.5)
	# Vao de porta aberta que da para este volume: e por ele que a luz da sala
	# chega a quem esta do lado de fora. Sem isto a sala so acendia depois de
	# entrar, porque a lampada e os cantos do volume ficam atras da parede.
	for id in game.world.doors:
		var porta = game.world.doors[id]
		if not is_instance_valid(porta) or not (porta.is_open or porta.moving): continue
		var vao: Vector3 = porta.global_position + Vector3.UP * 1.2
		if volumes[index].grow(0.6).has_point(vao): pontos.append(vao)
	# Grade no piso do volume: a poca de luz no chao e o que se enxerga pelo vao
	# de uma porta aberta, enquanto a lampada e os cantos ficam atras da parede.
	var chao: float = box.position.y + 0.05
	for i in range(3):
		for j in range(3):
			pontos.append(Vector3(
				box.position.x + box.size.x * (0.5 + i) / 3.0,
				chao,
				box.position.z + box.size.z * (0.5 + j) / 3.0))
	return pontos

# Rodizio: com `janela` >= 0, testa sempre os pontos essenciais (lampada,
# centro e vaos de porta aberta) e so um quarto dos demais, girando a cada
# visita — escondida custava 25 raios, agora ~8. Todos passam em RODIZIO
# visitas; GRACE cobre esse intervalo para nao piscar.
const RODIZIO := 4

func seen_from(camera: Camera3D, index: int, janela: int = -1) -> bool:
	if camera == null: return false
	var lamp: Light3D = lamps[index]
	# Lampada externa e camera externa: visivel diretamente sem oclusao interna
	if game != null and game.world != null and game.world.is_outdoors(camera.global_position) and game.world.is_outdoors(lamp.global_position):
		if no_cone(camera, lamp.global_position) or lamp.global_position.distance_to(camera.global_position) < reach(lamp) + 10.0:
			return true
	var space: PhysicsDirectSpaceState3D = game.world.get_world_3d().direct_space_state
	var eye: Vector3 = camera.global_position
	# Camera dentro do volume iluminado: se houver linha desobstruida ate a propria
	# lampada ou o centro da sala, a luz alcanca a camera. A checagem de linha
	# evita que a camera do outro lado de uma parede fina acenda a sala fechada.
	if volumes[index].has_point(eye):
		if livre(space, eye, lamp.global_position) or livre(space, eye, volumes[index].get_center()):
			return true
	# Pontos de amostragem no cone de visao (inclui lampada, centro, piso e vaos de portas abertas).
	var pontos := sample_points(index)
	# Ordem de sample_points: 0 lampada, 1 centro, 2-15 cantos e faces, depois
	# os vaos abertos, depois 9 do piso.
	var vaos_fim := pontos.size() - 9
	for i in pontos.size():
		var essencial := i < 2 or (i >= 16 and i < vaos_fim)
		if janela >= 0 and not essencial and i % RODIZIO != janela % RODIZIO: continue
		var point: Vector3 = pontos[i]
		if not no_cone(camera, point): continue
		if livre(space, eye, point): return true
	return false

func no_cone(camera: Camera3D, point: Vector3) -> bool:
	if camera.is_position_in_frustum(point): return true
	var direcao: Vector3 = point - camera.global_position
	if direcao.length_squared() < 0.0001: return true
	# -Z e a frente da camera no Godot.
	var frente: Vector3 = -camera.global_transform.basis.z
	var angulo := rad_to_deg(frente.angle_to(direcao.normalized()))
	return angulo < camera.fov * 0.5 + extra_angulo

func seen(index: int) -> bool:
	for camera in cameras():
		if seen_from(camera, index): return true
	return false

# Caminho livre do olho ate o ponto, atravessando vidro. Tres saltos bastam:
# janela da sala, janela da fachada e a porta envidracada da entrada.
const SALTOS := 3

func is_transparent(corpo: Object) -> bool:
	if corpo == null: return false
	if corpo.has_meta("transparente") and bool(corpo.get_meta("transparente")): return true
	if corpo is Node:
		var p = (corpo as Node).get_parent()
		if p is MeshInstance3D and p.material_override != null:
			var mat = p.material_override
			if mat is ShaderMaterial and mat.shader != null and "glass" in mat.shader.resource_path.to_lower():
				corpo.set_meta("transparente", true)
				return true
			if mat is StandardMaterial3D and mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				corpo.set_meta("transparente", true)
				return true
	return false

func livre(space: PhysicsDirectSpaceState3D, eye: Vector3, point: Vector3) -> bool:
	var origem := eye
	for salto in range(SALTOS):
		var query := PhysicsRayQueryParameters3D.create(origem, point)
		query.collision_mask = 1
		var hit: Dictionary = space.intersect_ray(query)
		if hit.is_empty(): return true
		var corpo = hit.get("collider")
		if corpo == null or not is_transparent(corpo): return false
		# Recomeca logo depois do vidro, senao o proximo raio bate nele de novo.
		origem = hit["position"] + (point - origem).normalized() * 0.05
	return false

# O alcance da propria lampada entra na conta: um poste de rua com 10 m de
# alcance ainda ilumina area visivel a 20 m, e cortar a sombra dele pela
# distancia nua apagava a sombra da rua inteira.
func perto(lamp: Light3D) -> bool:
	var limite: float = shadow_range + reach(lamp)
	for camera in cameras():
		if lamp.global_position.distance_to(camera.global_position) < limite: return true
	return false

func light_on(index: int, on: bool) -> void:
	var lamp: Light3D = lamps[index]
	lamp.light_cull_mask = int(base_cull[index]) if on else 0
	# Lâmpadas internas nunca devem perder sombra enquanto acesas: sem sombra
	# a luz atravessa todas as paredes sólidas do cômodo. O corte por distância
	# de sombra só se aplica às lâmpadas externas (ao ar livre).
	var is_ext: bool = game != null and game.world != null and game.world.is_outdoors(lamp.global_position)
	var shadow_ok: bool = perto(lamp) if is_ext else true
	lamp.shadow_enabled = on and bool(base_shadow[index]) and shadow_ok

func set_enabled(value: bool) -> void:
	enabled = value
	if not value:
		if game != null and game.world != null and game.world.architecture != null:
			game.world.architecture.visible = true
		for index in range(lamps.size()):
			grace[index] = GRACE
			lamps[index].light_cull_mask = int(base_cull[index])
			lamps[index].shadow_enabled = bool(base_shadow[index])
			lamps[index].layers = int(base_layers[index])
		for mesh in com_alcance:
			if is_instance_valid(mesh):
				mesh.visibility_range_end = 0.0
		com_alcance.clear()
	else:
		for index in range(lamps.size()):
			grace[index] = GRACE
			lamps[index].light_cull_mask = int(base_cull[index])
			lamps[index].shadow_enabled = bool(base_shadow[index])
			lamps[index].layers = int(base_layers[index])
		if game != null and game.world != null:
			collect_static()

# So a conta do frustum, sem raio: se o vidro esta no quadro o exterior fica,
# mesmo que uma parede esteja na frente dele. Perde um pouco de otimizacao e
# nao arrisca sumir com a rua que o jogador esta vendo.
func update_exterior() -> void:
	if game.world.architecture == null or game.player == null: return
	if not enabled:
		game.world.architecture.visible = true
		return
	var mostra: bool = game.world.is_outdoors(game.player.global_position)
	if not mostra:
		for body in panes:
			if not is_instance_valid(body): continue
			var ponto: Vector3 = body.global_position
			for camera in cameras():
				# Colado no vidro ele sai do campo de visao e o exterior sumia.
				# Vidraca a menos de PERTO_DO_VIDRO vale independente do angulo.
				if camera.global_position.distance_to(ponto) < PERTO_DO_VIDRO or no_cone(camera, ponto):
					mostra = true
					break
			if mostra: break
	game.world.architecture.visible = mostra

# Quais portas estao abertas agora. So refaz a liberacao quando o conjunto
# muda, entao andar pelo predio nao custa nada.
func update_doorways() -> void:
	if game.world.doors.is_empty(): return
	var assinatura := ""
	for id in game.world.doors:
		var porta = game.world.doors[id]
		if is_instance_valid(porta) and (porta.is_open or porta.moving): assinatura += str(id) + ","
	if assinatura == assinatura_portas: return
	assinatura_portas = assinatura
	for mesh in liberados:
		if is_instance_valid(mesh): mesh.visibility_range_end = float(liberados[mesh])
	liberados.clear()
	for id in game.world.doors:
		var porta = game.world.doors[id]
		if not is_instance_valid(porta) or not (porta.is_open or porta.moving): continue
		for mesh in com_alcance:
			if not is_instance_valid(mesh) or mesh.visibility_range_end <= 0.0: continue
			if mesh.global_position.distance_to(porta.global_position) > VAO_RAIO: continue
			liberados[mesh] = mesh.visibility_range_end
			mesh.visibility_range_end = 0.0

func _process(delta: float) -> void:
	ticks += 1
	relogio_vaos += delta
	if relogio_vaos >= 1.0 / CHECK_HZ:
		relogio_vaos = 0.0
		update_doorways()
		update_exterior()
	# O alcance dos objetos vale com a sombra do cenario ligada ou desligada,
	# entao a varredura roda nos dois casos.
	if REFRESH_AT.has(ticks):
		# A primeira medida roda com cenario_editavel.tscn ainda carregado: peca que
		# so existe la recortava o volume, e a lampada apagava com a luz a vista.
		if ticks == REFRESH_AT[0]:
			var space: PhysicsDirectSpaceState3D = game.world.get_world_3d().direct_space_state
			for index in lamps.size(): volumes[index] = lit_volume(space, lamps[index])
		build()
		if static_shadows: collect_static()
		else: set_static_shadows(false)
	if not enabled or lamps.is_empty(): return
	var cams := cameras()
	var olho: Camera3D = cams[0] if cams.size() > 0 else null
	var cctv: Array = cams.slice(1)
	# Comparacao direta, sem montar string por quadro.
	var mudou := assinatura_portas != cena_portas or cams.size() != cena_cameras.size()
	if not mudou:
		for n in cams.size():
			if not cams[n].global_transform.is_equal_approx(cena_cameras[n]):
				mudou = true
				break
	if mudou:
		cena_portas = assinatura_portas
		cena_cameras.resize(cams.size())
		for n in cams.size(): cena_cameras[n] = cams[n].global_transform
		revisoes_estaveis = 0
	if revisoes_estaveis >= lamps.size() * (GRACE + 1): return
	if visitas.size() != lamps.size():
		visitas.resize(lamps.size())
		visitas.fill(0)
	acumulado += delta * CHECK_HZ * lamps.size()
	var fatia := mini(int(acumulado), lamps.size())
	# Quadro lento nao acumula divida: no maximo uma volta inteira por quadro.
	acumulado = minf(acumulado - fatia, lamps.size())
	for step in range(fatia):
		cursor = (cursor + 1) % lamps.size()
		revisoes_estaveis += 1
		visitas[cursor] += 1
		var pelo_jogador := seen_from(olho, cursor, visitas[cursor])
		var so_cctv := false
		if not pelo_jogador:
			for lente in cctv:
				if seen_from(lente, cursor, visitas[cursor]):
					so_cctv = true
					break
		if pelo_jogador or so_cctv:
			grace[cursor] = GRACE
		else:
			grace[cursor] = maxi(grace[cursor] - 1, 0)
		var lamp: Light3D = lamps[cursor]
		if cobertas_pelo_bake.has(lamp):
			light_on(cursor, false)
			continue
		light_on(cursor, grace[cursor] > 0)
		# So o CCTV enxerga: sai da vista do jogador em vez de atravessar parede.
		lamp.layers = CCTV_ONLY if so_cctv else int(base_layers[cursor])

func is_light_or_fixture(mesh: MeshInstance3D) -> bool:
	if mesh.has_meta("light_shaper") or mesh.has_meta("emissive_bulb"): return true
	var p: Node = mesh
	while p != null and p != game.world:
		if p.get_script() == LightingFixtureScript: return true
		var n: String = p.name.to_lower()
		if "lamp" in n or "fixture" in n or "reflector" in n or "bulb" in n: return true
		p = p.get_parent()
	if mesh.material_override is StandardMaterial3D and (mesh.material_override as StandardMaterial3D).emission_enabled:
		return true
	if mesh.mesh != null:
		for i in range(mesh.mesh.get_surface_count()):
			var mat = mesh.get_active_material(i)
			if mat is StandardMaterial3D and (mat as StandardMaterial3D).emission_enabled:
				return true
	return false

# A lista e montada na hora de desligar, nao no _ready do mundo: ali metade do
# cenario ainda nao nasceu, e malhas efemeras (nevoa, puffs) morrem no meio do
# turno, deixando referencia podre para tras.
# Roda junto da coleta: mesma varredura, custo zero a mais.
func apply_prop_range(mesh: MeshInstance3D) -> void:
	if not enabled: return
	if mesh.mesh == null: return
	# Luminárias, bulbos e refletores nunca somem por corte de prop
	if is_light_or_fixture(mesh): return
	# Fachada externa e arquitetura visíveis de longe não somem por corte de prop
	if game != null and game.world != null:
		if game.world.architecture != null and game.world.architecture.is_ancestor_of(mesh): return
		if game.world.is_outdoors(mesh.global_position): return
	var tamanho: float = (mesh.global_transform * mesh.mesh.get_aabb()).size.length()
	if tamanho > MEDIO_MAX: return
	# box() da arquitetura usa sempre um material do registro do mundo.
	if game.world.materials.values().has(mesh.material_override) or mesh.has_meta("estrutura"): return
	mesh.visibility_range_end = prop_range if tamanho <= PROP_MAX else prop_range * 2.0
	mesh.visibility_range_end_margin = PROP_FADE
	com_alcance.append(mesh)

# Mudar o alcance pelo menu tem de alcancar o que ja esta em cena.
func set_prop_range(value: float) -> void:
	if is_equal_approx(prop_range, value): return
	prop_range = value
	if game == null or game.world == null or lamps.is_empty(): return
	collect_static()

func collect_static() -> void:
	static_meshes.clear()
	com_alcance.clear()
	# A liberacao precisa ser refeita contra a lista nova.
	liberados.clear()
	assinatura_portas = ""
	if game.world == null: return
	var classifier := preload("res://scripts/shadow_map.gd").new()
	classifier.game = game
	# So malha de cenario entra: porta e objeto da historia nunca podem sumir
	# por distancia. O alcance e aplicado aqui mesmo, na mesma varredura.
	for mesh in game.world.find_children("*", "MeshInstance3D", true, false):
		if not classifier.reason(mesh).is_empty(): continue
		apply_prop_range(mesh)
		static_meshes.append(mesh)
	classifier.free()
	panes.clear()
	for body in game.world.find_children("*", "StaticBody3D", true, false):
		if not is_transparent(body): continue
		# O ponto de teste e o centro do colisor, nao a origem do corpo: a porta
		# de vidro nasce no chao, e um ponto no pe do jogador cai fora do campo
		# de visao mesmo com a porta inteira na frente dele.
		var ponto: Node3D = body
		for filho in body.get_children():
			if filho is CollisionShape3D:
				ponto = filho
				break
		panes.append(ponto)

func set_static_shadows(value: bool) -> void:
	static_shadows = value
	if not value: collect_static()
	var mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if value else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for mesh in static_meshes:
		if is_instance_valid(mesh):
			# Guarda a sombra de origem antes de desligar: religando, 386 pecas
			# feitas para nao projetar sombra passavam a projetar ate fechar o jogo.
			if not mesh.has_meta("sombra_original"): mesh.set_meta("sombra_original", mesh.cast_shadow)
			if mesh.has_meta("light_shaper") or "reflector" in mesh.name.to_lower():
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			else:
				mesh.cast_shadow = mesh.get_meta("sombra_original") if value else mode
	if value: static_meshes.clear()
