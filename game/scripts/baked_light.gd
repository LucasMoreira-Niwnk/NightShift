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
# Metade do cenário é modelo importado, que não tem UV2 e por isso fica de fora
# — continua recebendo luz real. Abaixo deste piso é que o bake está velho
# demais para o cenário, e aí aplicar seria pior que não aplicar.
const MINIMO := 0.4
# Apagar a lampada cuja luz ja estaria no mapa renderia 116 -> 201 fps na
# recepcao. Esta DESLIGADO: com o bake antigo a sala ficava preta, e com o bake
# por parte em qualidade alta a escolha foi manter a luz real somando.
const APAGAR_COBERTAS := false

var game: Node
var aplicado := false
var casadas := 0
var total := 0
var lightmaps: Array = []
var apagadas := 0
# Parte -> texto curto do resultado, para a tela de configuracoes.
var por_parte: Dictionary = {}

func dados_de(parte: String) -> String: return ExportScript.PASTA + parte + ".lmbake"
func indice_de(parte: String) -> String: return ExportScript.PASTA + parte + "-malhas.json"

func disponivel() -> bool:
	for parte in ExportScript.PARTES:
		if ResourceLoader.exists(dados_de(parte)) and FileAccess.file_exists(ProjectSettings.globalize_path(indice_de(parte))): return true
	return false

func estado() -> String:
	if not disponivel(): return "Nenhum bake em disco. Gere com tools/godot.ps1 -Mode export e asse cada parte no editor."
	var partes := ", ".join(por_parte.values()) if not por_parte.is_empty() else tr("ainda não montado")
	if not aplicado: return tr("Bake em disco, desligado (%s).") % partes
	return tr("Luz assada ativa em %d de %d malhas (%s); %d lâmpadas apagadas.") % [casadas, total, partes, apagadas]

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

func limpar() -> void:
	aplicado = false
	apagadas = 0
	if game.world != null and game.world.light_culling != null:
		game.world.light_culling.cobertas_pelo_bake.clear()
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

func chave(ponto: Vector3, medida: Vector3) -> String:
	return "%.2f|%.2f|%.2f|%.2f|%.2f|%.2f" % [ponto.x, ponto.y, ponto.z, medida.x, medida.y, medida.z]

func montar() -> void:
	casadas = 0
	total = 0
	por_parte.clear()
	var cenario: Array = game.world.find_children("*", "MeshInstance3D", true, false)
	for parte in ExportScript.PARTES: montar_parte(parte, cenario)
	aplicado = not lightmaps.is_empty()
	if aplicado and APAGAR_COBERTAS: apagar_cobertas()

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
	var aqui := 0
	for mesh in cenario:
		if mesh.mesh == null: continue
		if ExportScript.parte_da_malha(game.world, mesh) != parte: continue
		var k := chave(mesh.global_position, ExportScript.medida(mesh))
		if not mapa.has(k) or mapa[k].is_empty(): continue
		# Consome a fila ANTES de filtrar: o exportador contou tambem os
		# modelos importados, e pular um deles sem consumir entregava a fatia
		# dele a peca seguinte no mesmo ponto.
		var i: int = mapa[k].pop_front() * 4
		# So malha parametrica tem UV2 aqui (ligada no box()). A importada
		# precisaria de desdobramento, que so existe no editor - fica de fora.
		if not (mesh.mesh is PrimitiveMesh): continue
		game.world.caixa_real(mesh)
		mesh.gi_mode = GeometryInstance3D.GI_MODE_STATIC
		novo.add_user(lightmap.get_path_to(mesh), users[i + 1], int(users[i + 2]), int(users[i + 3]))
		aqui += 1
	if exportadas > 0 and float(aqui) / float(exportadas) < MINIMO:
		print("LUZ ASSADA %s: só %d de %d malhas casaram; o bake está velho para este cenário." % [parte, aqui, exportadas])
		por_parte[parte] = "%s: bake velho" % parte
		lightmap.queue_free()
		return
	lightmap.light_data = novo
	lightmaps.append(lightmap)
	casadas += aqui
	total += exportadas
	por_parte[parte] = "%s %d/%d" % [parte, aqui, exportadas]

# A luz dessas lampadas ja esta no mapa. O corredor fica de fora: o pisca do
# reator e personagem da casa, e com a lampada apagada ele sumiria.
func apagar_cobertas() -> void:
	var culling = game.world.light_culling
	if culling == null: return
	culling.cobertas_pelo_bake.clear()
	apagadas = 0
	for lamp in culling.lamps:
		if game.world.corridor_lights.has(lamp): continue
		culling.cobertas_pelo_bake[lamp] = true
		apagadas += 1

# O blecaute tem de continuar escurecendo tudo: escondido, o no para de
# contribuir, e a sala volta a depender so do que estiver aceso.
# A area externa nao depende da energia do predio: o poste continua aceso.
func _process(_delta: float) -> void:
	if pendente and pronto():
		pendente = false
		montar()
	if not aplicado: return
	var ligado: bool = game.world.interior_powered
	for lightmap in lightmaps:
		if lightmap.name == "LuzAssada_externa": continue
		if lightmap.visible != ligado: lightmap.visible = ligado
