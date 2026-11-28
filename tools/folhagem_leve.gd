extends SceneTree
# Gera assets/models/polyhaven/shrub_01/shrub_01_leve.res a partir do gltf.
# O arbusto da Poly Haven tem 156 mil triangulos e aparece com 0,2 a 0,6 m em
# cena; 52 deles eram 20 dos 29 milhoes de primitivas na vista da recepcao. O
# LOD automatico do Godot nao alivia folhagem (cartoes soltos nao se fundem:
# ele so gera um nivel, 59,6 mil, e so o usa num tamanho minusculo de tela).
# Aqui: esse nivel vira a malha base, e metade dos cartoes sai inteira — a
# silhueta fica, a folhagem so rareia. Resultado: 27,8 mil (-82%).
# Rodar (o script precisa estar dentro do projeto para enxergar res://):
#   copie para game/, rode `godot --headless --path game --script res://folhagem_leve.gd`
#   e apague a copia.
func achar(pai: Array, i: int) -> int:
	while pai[i] != i:
		pai[i] = pai[pai[i]]
		i = pai[i]
	return i
func ralear(arrays: Array, indices: PackedInt32Array, manter_1_de: int) -> PackedInt32Array:
	var n: int = arrays[Mesh.ARRAY_VERTEX].size()
	var pai := []
	pai.resize(n)
	for i in n: pai[i] = i
	# Cartao = componente conexo; vertice duplicado na costura e o mesmo ponto.
	var por_pos := {}
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in n:
		var k := verts[i].snapped(Vector3.ONE * 0.0001)
		if por_pos.has(k): pai[achar(pai, i)] = achar(pai, por_pos[k])
		else: por_pos[k] = i
	for t in range(0, indices.size(), 3):
		var a := achar(pai, indices[t])
		pai[achar(pai, indices[t + 1])] = a
		pai[achar(pai, indices[t + 2])] = a
	var rotulo := {}
	var saida := PackedInt32Array()
	for t in range(0, indices.size(), 3):
		var c := achar(pai, indices[t])
		if not rotulo.has(c): rotulo[c] = rotulo.size()
		if int(rotulo[c]) % manter_1_de == 0:
			saida.append(indices[t]); saida.append(indices[t + 1]); saida.append(indices[t + 2])
	print("LODT cartoes=", rotulo.size(), " manter 1 de ", manter_1_de, " -> tris=", saida.size() / 3)
	return saida
# So os vertices usados: sem isto o arquivo carregava os 4x de vertice dos
# cartoes removidos (4,7 MB).
func salvar(arrays: Array, indices: PackedInt32Array, material: Material, caminho: String):
	var novo := {}
	var ordem := PackedInt32Array()
	for v in indices:
		if not novo.has(v):
			novo[v] = ordem.size()
			ordem.append(v)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	for canal in Mesh.ARRAY_MAX:
		var dados = arrays[canal]
		if dados == null or canal == Mesh.ARRAY_INDEX: continue
		var por_vertice: int = dados.size() / arrays[Mesh.ARRAY_VERTEX].size()
		var saida = dados.duplicate()
		saida.resize(ordem.size() * por_vertice)
		for i in ordem.size():
			for k in por_vertice: saida[i * por_vertice + k] = dados[ordem[i] * por_vertice + k]
		a[canal] = saida
	var idx := PackedInt32Array()
	for v in indices: idx.append(novo[v])
	a[Mesh.ARRAY_INDEX] = idx
	print("LODT salvo ", caminho, " ", ResourceSaver.save(com_lods(a, material), caminho))

# Niveis de detalhe na malha leve: sem eles a qualidade de objeto
# (object_quality.gd) e a queda por distancia nao alcancam o arbusto.
static func com_lods(arrays: Array, material: Material) -> ArrayMesh:
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, material, "")
	im.generate_lods(60.0, 25.0, [])
	return im.get_mesh()
func _init():
	var src: ArrayMesh = load("res://assets/models/polyhaven/shrub_01/shrub_01_1k.gltf").instantiate().find_children("*", "MeshInstance3D", true, false)[0].mesh
	var arrays := src.surface_get_arrays(0)
	var material := src.surface_get_material(0)
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, material, "")
	im.generate_lods(25.0, 60.0, [])
	var lod := im.get_surface_lod_indices(0, 0)
	salvar(arrays, ralear(arrays, lod, 2), material, "res://assets/models/polyhaven/shrub_01/shrub_01_leve.res")
	quit()
