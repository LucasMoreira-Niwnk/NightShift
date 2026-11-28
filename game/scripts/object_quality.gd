extends Node
## ============================================================================
## NIGHTSHIFT — QUALIDADE DE OBJETO
## ============================================================================
## FAMÍLIA: Render (res://scripts/object_quality.gd)
## QUEM CRIA: chapter_world.gd, junto do resto do render.
## OBJETIVO DO AGENTE:
##   Teto de polígonos dos modelos importados, em % do original (20 a 100%).
##   O import do Godot 4.7 já gera níveis de detalhe (LOD) que caem pela metade:
##   100, 50, 25, 12%... O teto escolhe o nível mais detalhado que cabe nele e
##   faz desse nível a malha "de perto"; a queda por distância continua com os
##   níveis abaixo, então ela parte deste valor.
## AVISO: os passos são os do LOD, não contínuos. Folhagem pula de 100% direto
##   para 15–27% (o simplificador tira cartas inteiras). Malha com esqueleto ou
##   blend shape, e caixa paramétrica, ficam de fora.
## ============================================================================

const MINIMO := 0.2

var game: Node
var qualidade := 1.0
var pendente := false
# Malha original -> {qualidade: malha reduzida}. Uma conversão por malha, não
# por cópia: o prédio tem milhares de cópias de poucas dezenas de modelos.
var reduzidas: Dictionary = {}

func pronto() -> bool:
	return game.world != null and game.world.tag_ticks > game.world.RETAG_AT.max()

func aplicar(valor: float) -> void:
	qualidade = clampf(valor, MINIMO, 1.0)
	# Só depois da última etiquetagem: antes dela o mundo ainda troca malhas
	# (folhagem leve, materiais fundidos) e a troca daqui seria desfeita.
	pendente = not pronto()
	if not pendente: trocar_todas()

# Um modelo por quadro: converter todos de uma vez travava o jogo ~1,6 s.
var fila: Array = []

func _process(_delta: float) -> void:
	if pendente and pronto():
		pendente = false
		trocar_todas()
	if fila.is_empty(): return
	var item: Array = fila.pop_back()
	var malha: Mesh = item[0] if qualidade >= 0.999 else reduzida(item[0])
	for mesh in item[1]:
		if is_instance_valid(mesh): mesh.mesh = malha

# Agrupa as cópias por modelo e põe na fila.
func trocar_todas() -> void:
	var por_original := {}
	for mesh in game.find_children("*", "MeshInstance3D", true, false):
		var original: Mesh = mesh.get_meta("malha_original", mesh.mesh)
		if not elegivel(mesh, original): continue
		if not mesh.has_meta("malha_original"): mesh.set_meta("malha_original", original)
		if not por_original.has(original): por_original[original] = []
		por_original[original].append(mesh)
	fila.clear()
	for original in por_original: fila.append([original, por_original[original]])

func elegivel(mesh: MeshInstance3D, original: Mesh) -> bool:
	if not original is ArrayMesh or original.get_blend_shape_count() > 0 or mesh.skin != null: return false
	for s in range(original.get_surface_count()):
		if original.surface_get_format(s) & Mesh.ARRAY_FORMAT_BONES: return false
	return true

func reduzida(original: ArrayMesh) -> Mesh:
	var chave := snappedf(qualidade, 0.01)
	if not reduzidas.has(original): reduzidas[original] = {}
	var por_qualidade: Dictionary = reduzidas[original]
	if not por_qualidade.has(chave): por_qualidade[chave] = montar(original)
	return por_qualidade[chave]

# Monta uma malha nova cuja base é o LOD escolhido e cujos LODs são os que
# vêm depois dele. Os vértices não mudam: só a lista de triângulos.
func montar(original: ArrayMesh) -> Mesh:
	var nova := ArrayMesh.new()
	for s in range(original.get_surface_count()):
		var arrays: Array = original.surface_get_arrays(s)
		var dados: Dictionary = RenderingServer.mesh_get_surface(original.get_rid(), s)
		var base: int = dados.get("index_count", 0)
		var largura := 2 if int(dados.get("vertex_count", 0)) <= 65535 else 4
		var lods: Array = dados.get("lods", [])
		var escolhido := -1
		for i in range(lods.size()):
			if lods[i].index_data.size() / largura <= base * qualidade:
				escolhido = i
				break
		var restantes := {}
		if escolhido >= 0:
			arrays[Mesh.ARRAY_INDEX] = indices(lods[escolhido].index_data, largura)
			for i in range(escolhido + 1, lods.size()):
				restantes[lods[i].edge_length] = indices(lods[i].index_data, largura)
		else:
			for lod in lods: restantes[lod.edge_length] = indices(lod.index_data, largura)
		nova.add_surface_from_arrays(original.surface_get_primitive_type(s), arrays, [], restantes)
		nova.surface_set_material(s, original.surface_get_material(s))
		nova.surface_set_name(s, original.surface_get_name(s))
	return nova

func indices(bytes: PackedByteArray, largura: int) -> PackedInt32Array:
	if largura == 4: return bytes.to_int32_array()
	var saida := PackedInt32Array()
	saida.resize(bytes.size() / 2)
	for i in range(saida.size()): saida[i] = bytes.decode_u16(i * 2)
	return saida
