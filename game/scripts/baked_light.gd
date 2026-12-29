extends Node
## ============================================================================
## NIGHTSHIFT — LUZ ASSADA
## ============================================================================
## FAMÍLIA: Render (res://scripts/baked_light.gd)
## QUEM CRIA: chapter_world.gd, junto do resto do render.
## OBJETIVO DO AGENTE:
##   Aplica no prédio montado em código o lightmap que foi assado a partir da
##   cena exportada. O `LightmapGIData` guarda, por malha, o caminho dela na
##   cena do bake — que não existe aqui. Então o vínculo é refeito pela
##   POSIÇÃO: o exportador grava a posição de cada malha na ordem exportada, e
##   aqui cada fatia do atlas é reapontada para a malha que está naquele ponto.
## AVISO: se o cenário mudar depois do bake, as posições deixam de casar. O nó
##   conta quantas casaram e recusa aplicar se for pouco — luz assada pela
##   metade é pior que nenhuma.
## ============================================================================

# Um mapa por parte do predio (terreo, segundo andar, area externa), gerados
# por scene_export.gd: `<parte>.lmbake` e `<parte>-malhas.json`.
const ExportScript := preload("res://scripts/scene_export.gd")
# Do que a parte exportou, quanto tem de ser reencontrado aqui (importados
# contam: não recebem o mapa, mas provam que o cenário é o mesmo). Abaixo disto
# o bake está velho, e aplicar seria pior que não aplicar.
const MINIMO := 0.8

var game: Node
var aplicado := false
var casadas := 0
var total := 0
var lightmaps: Array = []
# Parte -> lampadas que estao no mapa dela.
var lampadas: Dictionary = {}
# Parte -> texto curto do resultado, para a tela de configuracoes.
var por_parte: Dictionary = {}

# O Godot 4.0 nao abre o .lmbake gravado pela 4.7 e cai ao gravar o seu; la o
# mesmo conteudo vai em texto (.tres), que ele so precisa ler.
func dados_de(parte: String) -> String:
	var texto: String = ExportScript.PASTA + parte + ".tres"
	return texto if ResourceLoader.exists(texto) else ExportScript.PASTA + parte + ".lmbake"
func indice_de(parte: String) -> String: return ExportScript.PASTA + parte + "-malhas.json"

func disponivel() -> bool:
	for parte in ExportScript.PARTES:
		if ResourceLoader.exists(dados_de(parte)) and FileAccess.file_exists(ProjectSettings.globalize_path(indice_de(parte))): return true
	return false

func estado() -> String:
	if not disponivel(): return "Nenhum bake em disco. Gere com tools/godot.ps1 -Mode export e asse cada parte no editor."
	var partes := ", ".join(por_parte.values()) if not por_parte.is_empty() else tr("ainda não montado")
	if not aplicado: return tr("Bake em disco, desligado (%s).") % partes
	return tr("Luz assada ativa em %d de %d malhas (%s); %d lâmpadas assadas.") % [casadas, total, partes, lampadas.values().reduce(func(soma, lista): return soma + lista.size(), 0)]

# Pedido de ligar que espera o cenario ficar pronto: o predio so termina de
# trocar camadas e malhas na ultima etiquetagem (RETAG_AT). Montar antes disso
# casava 637 de 1859 malhas no terreo e nenhuma na area externa.
var pendente := false

func pronto() -> bool:
	return game.world != null and game.world.tag_ticks > game.world.RETAG_AT.max()

func aplicar(ligado: bool) -> void:
	pendente = false
	if ligado == aplicado: return
	if not ligado:
		limpar()
		return
	if not disponivel(): return
	if not pronto():
		pendente = true
		return
	montar()

var partes_aplicadas: Array = []

func limpar() -> void:
	aplicado = false
	for parte in partes_aplicadas: marcar(parte, false)
	luz_da_lua(true)
	for lightmap in lightmaps:
		if is_instance_valid(lightmap): lightmap.queue_free()
	lightmaps.clear()

# Posição gravada pelo exportador -> FILA de índices da fatia no atlas. Fila, e
# não um índice só: centenas de malhas dividem a posição com outra (peças
# empilhadas no mesmo ponto), e guardar uma só perdia o resto.
func indice_por_posicao(parte: String) -> Array:
	var mapa: Dictionary = {}
	var arquivo := FileAccess.open(indice_de(parte), FileAccess.READ)
	if arquivo == null: return [mapa, 0]
	var lista = JSON.parse_string(arquivo.get_as_text())
	if lista == null: return [mapa, 0]
	for i in range(lista.size()):
		var ponto: Array = lista[i]
		var k := chave(Vector3(ponto[0], ponto[1], ponto[2]), Vector3(ponto[3], ponto[4], ponto[5]))
		if not mapa.has(k): mapa[k] = []
		mapa[k].append(i)
	return [mapa, lista.size()]

# Centimetros, arredondados a partir do milimetro inteiro. Direto do float,
# 0,775 virava 0,77 na malha e 0,78 no indice: um quarto do terreo ficava sem
# mapa. So em milimetros, a peca girada da escada (que varia 1 mm) se perdia.
func chave(ponto: Vector3, medida: Vector3) -> String:
	var partes: Array = []
	for v in [ponto.x, ponto.y, ponto.z, medida.x, medida.y, medida.z]: partes.append(floori((roundi(v * 1000.0) + 5) / 10.0))
	return "%d|%d|%d|%d|%d|%d" % partes

func montar() -> void:
	casadas = 0
	total = 0
	por_parte.clear()
	partes_aplicadas.clear()
	var cenario: Array = game.world.find_children("*", "MeshInstance3D", true, false)
	for parte in ExportScript.PARTES: montar_parte(parte, cenario)
	aplicado = not lightmaps.is_empty()
	separar_lampadas()
	for parte in partes_aplicadas: marcar(parte, true)
	luz_da_lua(not partes_aplicadas.has("externa"))

# Com a rua assada a lua so aparece no ceu (lua.gd) e nao ilumina: a sombra dela
# e redesenhada todo quadro. A rua fica escura, so com os postes (decisao do Rhuan).
func luz_da_lua(acesa: bool) -> void:
	if game.world == null: return
	for lua in game.world.find_children("*", "DirectionalLight3D", true, false): lua.visible = acesa

func montar_parte(parte: String, cenario: Array) -> void:
	if not ResourceLoader.exists(dados_de(parte)):
		por_parte[parte] = "%s: sem bake" % parte
		return
	var dados = load(dados_de(parte))
	var users: Array = dados.get("user_data") if dados != null else []
	var lido := indice_por_posicao(parte)
	var mapa: Dictionary = lido[0]
	var exportadas: int = lido[1]
	# O indice e o bake precisam vir da MESMA exportacao: a ordem dos usuarios
	# no recurso e a ordem dos nos na cena exportada. Contagem diferente quer
	# dizer que o cenario mudou depois de assar, e aplicar assim poria a fatia
	# errada em cada malha — pior que nao aplicar.
	if users.is_empty() or users.size() / 4 != exportadas:
		print("LUZ ASSADA %s: bake tem %d malhas e o indice %d. Reexporte e asse de novo." % [parte, users.size() / 4, exportadas])
		por_parte[parte] = "%s: bake velho" % parte
		return
	# Cada usuário ocupa quatro posições: caminho, escala de UV, fatia e
	# sub-instância. É assim que o recurso guarda em disco.
	var lightmap := LightmapGI.new()
	lightmap.name = "LuzAssada_" + parte
	game.world.add_child(lightmap)
	# Recurso novo, nao `duplicate()`: duplicar LightmapGIData derruba o Godot
	# 4.0 na hora, sem mensagem. Aqui so a textura do atlas e reaproveitada.
	var novo := LightmapGIData.new()
	novo.light_texture = dados.light_texture
	# Traz a area coberta (bounds). Sem ela o mapa vira um ponto na origem, e o
	# Godot o descarta sempre que esse ponto sai da tela.
	novo.set("probe_data", dados.get("probe_data"))
	var aqui := 0
	var achadas := 0
	# Sem as peças de contexto (scene_export.FORA), que nenhuma malha daqui tem.
	var fora := Vector3(ExportScript.FORA[0], ExportScript.FORA[1], ExportScript.FORA[2])
	var proprias: int = exportadas - (mapa.get(chave(fora, Vector3.ZERO), []) as Array).size()
	for mesh in cenario:
		if mesh.mesh == null: continue
		if ExportScript.parte_da_malha(game.world, mesh) != parte: continue
		var k := chave(mesh.global_position, ExportScript.medida(mesh))
		if not mapa.has(k) or mapa[k].is_empty(): continue
		# Consome a fila ANTES de filtrar: o exportador contou tambem os
		# modelos importados, e pular um deles sem consumir entregava a fatia
		# dele a peca seguinte no mesmo ponto.
		var i: int = mapa[k].pop_front() * 4
		achadas += 1
		# So malha parametrica tem UV2 aqui (ligada no box()). A importada
		# precisaria de desdobramento, que so existe no editor - fica de fora.
		if not (mesh.mesh is PrimitiveMesh): continue
		game.world.caixa_real(mesh)
		# Peca criada fora do box() nasce sem UV2 e sairia preta (o asfalto).
		if not mesh.mesh.add_uv2: mesh.mesh.add_uv2 = true
		mesh.gi_mode = GeometryInstance3D.GI_MODE_STATIC
		novo.add_user(lightmap.get_path_to(mesh), users[i + 1], int(users[i + 2]), int(users[i + 3]))
		aqui += 1
	if proprias > 0 and float(achadas) / float(proprias) < MINIMO:
		print("LUZ ASSADA %s: só %d de %d malhas casaram; o bake está velho para este cenário." % [parte, achadas, proprias])
		por_parte[parte] = "%s: bake velho" % parte
		lightmap.queue_free()
		return
	lightmap.light_data = novo
	lightmaps.append(lightmap)
	partes_aplicadas.append(parte)
	casadas += aqui
	total += proprias
	por_parte[parte] = "%s %d/%d" % [parte, achadas, proprias]

# As lampadas que entraram no mapa de cada parte. Mesma regra de
# scene_export.acender_tudo(): so a luminaria autorada acesa. A de emergencia, a
# autorada apagada e o corredor (pisca no ritmo; dele so a luz rebatida foi
# assada) ficam de fora e continuam em tempo real.
func separar_lampadas() -> void:
	lampadas.clear()
	for parte in partes_aplicadas: lampadas[parte] = []
	var candidatas: Array = game.world.building_lights.filter(func(e): return e.enabled).map(func(e): return e.light)
	# As salas da historia tem luz propria, fora do quadro de forca do predio.
	for lamp in game.world.emergency_root.find_children("*", "Light3D", true, false):
		if ExportScript.parte_do_ponto(game.world, lamp.global_position) in ["simulacao", "transmissoes", "branca"]: candidatas.append(lamp)
	for lamp in candidatas:
		if not is_instance_valid(lamp) or game.world.corridor_lights.has(lamp): continue
		# Nasce com energia zero e so acende na 5a volta do corredor repetido.
		if lamp == game.world.research.side_glow: continue
		var parte: String = ExportScript.parte_do_ponto(game.world, lamp.global_position)
		# ponytail: os dois refletores da frente do 3o andar foram assados no mapa
		# "andar3", mas a fachada esta no "externa". Ficam em tempo real; o certo e
		# manda-los para "externa" em parte_do_ponto() no proximo bake.
		if parte == "andar3" and lamp.global_position.z > 8.2: continue
		if lampadas.has(parte): lampadas[parte].append(lamp)

# A luz direta e a sombra dessas lampadas ja estao no mapa. STATIC faz a
# lampada parar de pintar o que tem lightmap e continuar acendendo o resto
# (jogador, porta, modelo importado). Antes ela somava por cima do mapa: luz
# dobrada e a sombra listrada de tempo real em cima da assada.
func marcar(parte: String, assada: bool) -> void:
	for lamp in lampadas[parte]:
		if is_instance_valid(lamp): lamp.light_bake_mode = Light3D.BAKE_STATIC if assada else Light3D.BAKE_DYNAMIC

# Lampada apagada no jogo continua acesa no mapa. Quando a historia apaga
# qualquer uma (blecaute, susto, teste da CAM-00, Final A), o mapa daquela parte
# some e ela volta ao tempo real ate todas reacenderem.
# ponytail: tudo ou nada por parte. O certo e o segundo bake, apagado.
func _process(_delta: float) -> void:
	if pendente and pronto():
		pendente = false
		montar()
	if not aplicado: return
	for i in partes_aplicadas.size():
		var parte: String = partes_aplicadas[i]
		var acesa: bool = lampadas[parte].all(func(lamp): return not is_instance_valid(lamp) or lamp.visible)
		if lightmaps[i].visible == acesa: continue
		lightmaps[i].visible = acesa
		marcar(parte, acesa)
