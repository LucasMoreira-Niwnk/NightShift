extends Node3D
# Asset zoo: um modelo de cada, em grade, com o peso que cada um gera.
# Nao e cena de jogo; serve para conferir arte e custo de uma vez so apos
# mexer em import, material ou iluminacao. Roda com tools\godot.ps1 -Mode zoo,
# ou headless com -- --zoo-report para so imprimir a tabela.

const MODEL_DIR := "res://assets/models"
const BYTES_PER_PIXEL := 4.0 # RGBA8; VRAM real depende da compressao do .ctex
const MIPMAP_OVERHEAD := 1.33
const SPACING := 0.6 # folga entre vizinhos, em metros
const ROW_WIDTH := 14.0 # largura da fileira antes de quebrar linha, em metros
const LABEL_HEIGHT := 0.22

# Pastas cujos modelos nao sao props de cenario: maos em primeira pessoa e o
# corpo do Memesis tem escala/rig proprios e sujariam a comparacao.
const SKIP := ["wrad_arms", "criatura.glb"]

var _fichas: Array[Dictionary] = []
var _detalhe := true


func _ready() -> void:
	var caminhos := _listar_modelos(MODEL_DIR)
	caminhos.sort()
	for caminho in caminhos:
		var ficha := _medir(caminho)
		if not ficha.is_empty():
			_fichas.append(ficha)
	if OS.get_cmdline_user_args().has("--zoo-report"):
		print(_relatorio())
		get_tree().quit(0 if not _fichas.is_empty() else 1)
		return
	_montar_ambiente()
	_montar_grade()
	_montar_hud()


func _listar_modelos(dir_path: String) -> Array[String]:
	var saida: Array[String] = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		push_warning("asset_zoo: nao abriu %s" % dir_path)
		return saida
	dir.list_dir_begin()
	var nome := dir.get_next()
	while nome != "":
		var caminho := dir_path.path_join(nome)
		if nome in SKIP:
			pass
		elif dir.current_is_dir():
			saida.append_array(_listar_modelos(caminho))
		elif nome.get_extension().to_lower() in ["glb", "gltf"]:
			saida.append(caminho)
		nome = dir.get_next()
	dir.list_dir_end()
	return saida


# ----------------------------------------------------------------- medicao

func _medir(caminho: String) -> Dictionary:
	var cena := load(caminho) as PackedScene
	if cena == null:
		push_warning("asset_zoo: %s nao carregou" % caminho)
		return {}
	var raiz := cena.instantiate()
	var malhas := _coletar_malhas(raiz)
	var vertices := 0
	var triangulos := 0
	var superficies := 0
	var texturas := {} # id -> Vector2i, para nao contar a mesma duas vezes
	for malha in malhas:
		var mesh: Mesh = malha.mesh
		superficies += mesh.get_surface_count()
		for i in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(i)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			vertices += verts.size()
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			triangulos += (indices.size() if indices.size() > 0 else verts.size()) / 3
			var material := malha.get_active_material(i)
			if material != null:
				for tex in _texturas_do_material(material):
					texturas[tex.get_instance_id()] = tex.get_size()
	var pixels := 0
	for tamanho in texturas.values():
		pixels += int(tamanho.x) * int(tamanho.y)
	var caixas := _caixas(raiz, Transform3D.IDENTITY)
	var aabb := caixas[0] if not caixas.is_empty() else AABB()
	for caixa in caixas:
		aabb = aabb.merge(caixa)
	raiz.free()
	var pesos := _pesos_em_disco(caminho)
	return {
		"caminho": caminho,
		"nome": caminho.get_file().get_basename(),
		"pasta": caminho.get_base_dir().replace(MODEL_DIR + "/", ""),
		"cena": cena,
		"aabb": aabb,
		"vertices": vertices,
		"triangulos": triangulos,
		"superficies": superficies,
		"texturas": texturas.size(),
		"vram": int(pixels * BYTES_PER_PIXEL * MIPMAP_OVERHEAD),
		"fonte": pesos.fonte,
		"importado": pesos.importado,
	}


func _coletar_malhas(no: Node) -> Array[MeshInstance3D]:
	var saida: Array[MeshInstance3D] = []
	if no is MeshInstance3D and (no as MeshInstance3D).mesh != null:
		saida.append(no)
	for filho in no.get_children():
		saida.append_array(_coletar_malhas(filho))
	return saida


func _texturas_do_material(material: Material) -> Array[Texture2D]:
	# Varre as propriedades em vez de listar cada slot: o importador de glTF
	# mexe nos slots que quiser, e a lista fixa envelhece calada.
	var saida: Array[Texture2D] = []
	for prop in material.get_property_list():
		if not (prop.name as String).ends_with("texture"):
			continue
		var valor = material.get(prop.name)
		if valor is Texture2D:
			saida.append(valor)
	return saida


func _caixas(no: Node, acumulado: Transform3D) -> Array[AABB]:
	# A cena nao esta na arvore enquanto medimos, e global_transform so responde
	# dentro dela; por isso o transform desce acumulado na recursao.
	var saida: Array[AABB] = []
	var local := acumulado
	if no is Node3D:
		local = acumulado * (no as Node3D).transform
	if no is MeshInstance3D and (no as MeshInstance3D).mesh != null:
		saida.append(local * (no as MeshInstance3D).get_aabb())
	for filho in no.get_children():
		saida.append_array(_caixas(filho, local))
	return saida


func _pesos_em_disco(caminho: String) -> Dictionary:
	# fonte = o que esta no repositorio; importado = o que o Godot gera em
	# .godot/imported e vai no .pck. Sao numeros diferentes e os dois importam.
	var fonte := _tamanho(caminho)
	var importado := 0
	for destino in _dest_files(caminho):
		importado += _tamanho(destino)
	for dependencia in _dependencias_do_gltf(caminho):
		fonte += _tamanho(dependencia)
		for destino in _dest_files(dependencia):
			importado += _tamanho(destino)
	return {"fonte": fonte, "importado": importado}


func _dependencias_do_gltf(caminho: String) -> Array[String]:
	# .glb traz buffer e imagens embutidos; .gltf aponta para .bin e texturas.
	var saida: Array[String] = []
	if caminho.get_extension().to_lower() != "gltf":
		return saida
	var texto := FileAccess.get_file_as_string(caminho)
	var json = JSON.parse_string(texto)
	if not json is Dictionary:
		return saida
	var base := caminho.get_base_dir()
	for chave in ["buffers", "images"]:
		for item in json.get(chave, []):
			var uri: String = item.get("uri", "")
			if uri.is_empty() or uri.begins_with("data:"):
				continue
			saida.append(base.path_join(uri.uri_decode()))
	return saida


func _dest_files(caminho: String) -> Array[String]:
	var saida: Array[String] = []
	var config := ConfigFile.new()
	if config.load(caminho + ".import") != OK:
		return saida
	for destino in config.get_value("deps", "dest_files", []):
		saida.append(destino)
	return saida


func _tamanho(caminho: String) -> int:
	var arquivo := FileAccess.open(caminho, FileAccess.READ)
	return 0 if arquivo == null else arquivo.get_length()


# ----------------------------------------------------------------- montagem

func _montar_ambiente() -> void:
	# Mesmos valores de chapter_world.gd: um zoo com iluminacao propria mentiria
	# sobre como o prop aparece no predio. O unico acrescimo e uma luz de apoio,
	# senao a grade fica preta e nao da para conferir nada.
	var mundo := WorldEnvironment.new()
	mundo.environment = Environment.new()
	mundo.environment.background_mode = Environment.BG_COLOR
	mundo.environment.background_color = Color(0.006, 0.008, 0.011)
	mundo.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	mundo.environment.ambient_light_color = Color(0.18, 0.26, 0.30)
	mundo.environment.ambient_light_energy = 0.04
	add_child(mundo)

	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, -40, 0)
	sol.light_energy = 1.2
	sol.light_color = Color(0.86, 0.9, 1.0)
	sol.shadow_enabled = true
	add_child(sol)

	var piso := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(80, 80)
	piso.mesh = plano
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.1, 0.1, 0.11)
	piso.material_override = material
	add_child(piso)


func _montar_grade() -> void:
	var x := 0.0
	var z := 0.0
	var profundidade_da_fileira := 0.0
	for ficha in _fichas:
		var aabb: AABB = ficha.aabb
		var largura: float = maxf(aabb.size.x, 0.1)
		if x > 0.0 and x + largura > ROW_WIDTH:
			x = 0.0
			z += profundidade_da_fileira + SPACING
			profundidade_da_fileira = 0.0
		# Escala real, nao normalizada: comparar tamanho entre props e metade
		# do motivo de existir um zoo. O prop vai dentro de um suporte em vez de
		# ter a propria posicao reescrita, senao o transform de raiz do glTF
		# (apply_root_scale) seria perdido e a medicao deixaria de bater.
		var no := Node3D.new()
		no.position = Vector3(x + largura * 0.5 - aabb.get_center().x, -aabb.position.y, z)
		no.add_child((ficha.cena as PackedScene).instantiate())
		add_child(no)
		ficha["no"] = no

		var etiqueta := Label3D.new()
		etiqueta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		etiqueta.no_depth_test = true
		etiqueta.font_size = 48
		etiqueta.pixel_size = LABEL_HEIGHT / 48.0
		etiqueta.position = no.position + Vector3(0, maxf(aabb.size.y, 0.2) + 0.25, 0)
		etiqueta.text = _texto_da_etiqueta(ficha)
		add_child(etiqueta)
		ficha["etiqueta"] = etiqueta

		x += largura + SPACING
		profundidade_da_fileira = maxf(profundidade_da_fileira, aabb.size.z)

	var camera := preload("res://scripts/zoo_camera.gd").new()
	camera.position = Vector3(ROW_WIDTH * 0.5, 2.0, z + 6.0)
	add_child(camera)


func _texto_da_etiqueta(ficha: Dictionary) -> String:
	if not _detalhe:
		return ficha.nome
	return "%s\n%s\n%s fonte · %s pck · %s VRAM\n%s tri · %d sup · %d tex" % [
		ficha.nome,
		ficha.pasta,
		_kb(ficha.fonte),
		_kb(ficha.importado),
		_kb(ficha.vram),
		_milhar(ficha.triangulos),
		ficha.superficies,
		ficha.texturas,
	]


func _montar_hud() -> void:
	var painel := Label.new()
	painel.name = "Totais"
	painel.position = Vector2(12, 12)
	painel.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0))
	painel.add_theme_color_override("font_outline_color", Color.BLACK)
	painel.add_theme_constant_override("outline_size", 6)
	painel.text = _texto_dos_totais()
	var camada := CanvasLayer.new()
	camada.add_child(painel)
	add_child(camada)


func _texto_dos_totais() -> String:
	var totais := _totais()
	return "ASSET ZOO — %d modelos\n%s em fonte · %s no pck · %s de VRAM\n%s triangulos · %d superficies\n[L] etiquetas  [WASD/Q/E + mouse] camera  [Esc] sair" % [
		_fichas.size(),
		_kb(totais.fonte),
		_kb(totais.importado),
		_kb(totais.vram),
		_milhar(totais.triangulos),
		totais.superficies,
	]


func _totais() -> Dictionary:
	var soma := {"fonte": 0, "importado": 0, "vram": 0, "triangulos": 0, "superficies": 0}
	for ficha in _fichas:
		for chave in soma:
			soma[chave] += ficha[chave]
	return soma


func _input(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_cancel"):
		get_tree().quit()
	elif evento is InputEventKey and evento.pressed and evento.keycode == KEY_L:
		_detalhe = not _detalhe
		for ficha in _fichas:
			(ficha.etiqueta as Label3D).text = _texto_da_etiqueta(ficha)


# ----------------------------------------------------------------- relatorio

func _relatorio() -> String:
	var linhas := PackedStringArray()
	linhas.append("| modelo | pasta | fonte | pck | VRAM | tri | sup | tex |")
	linhas.append("| --- | --- | --: | --: | --: | --: | --: | --: |")
	var ordenadas := _fichas.duplicate()
	ordenadas.sort_custom(func(a, b): return a.importado > b.importado)
	for ficha in ordenadas:
		linhas.append("| %s | %s | %s | %s | %s | %s | %d | %d |" % [
			ficha.nome, ficha.pasta, _kb(ficha.fonte), _kb(ficha.importado),
			_kb(ficha.vram), _milhar(ficha.triangulos), ficha.superficies, ficha.texturas,
		])
	var totais := _totais()
	linhas.append("| **%d modelos** | | **%s** | **%s** | **%s** | **%s** | **%d** | |" % [
		_fichas.size(), _kb(totais.fonte), _kb(totais.importado), _kb(totais.vram),
		_milhar(totais.triangulos), totais.superficies,
	])
	return "\n".join(linhas)


func _kb(bytes: int) -> String:
	if bytes >= 1024 * 1024:
		return "%.1f MB" % (bytes / 1048576.0)
	# ponytail: so ASCII; a tabela passa pelo console do PowerShell antes do .md
	return "%d KB" % maxi(bytes / 1024, 1) if bytes > 0 else "0"


func _milhar(valor: int) -> String:
	var texto := str(valor)
	var saida := ""
	for i in texto.length():
		if i > 0 and (texto.length() - i) % 3 == 0:
			saida += "."
		saida += texto[i]
	return saida
