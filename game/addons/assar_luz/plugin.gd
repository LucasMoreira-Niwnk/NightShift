@tool
extends EditorPlugin
# O bake do LightmapGI nao e exposto a script: so o botao "Bake Lightmaps" do
# editor o dispara. Com `-- --assar=res://cena.tscn` este plugin abre a cena,
# seleciona cada LightmapGI, aperta o botao, salva e fecha o editor.
# ponytail: acha o botao pelo texto; se o editor mudar de idioma, ajustar BOTAO.
const BOTAO := "lightmap"

func _enter_tree() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--assar="):
			assar.call_deferred(arg.get_slice("=", 1))

func esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout

func achar_botao(no: Node) -> Button:
	if no is Button and BOTAO in (no as Button).text.to_lower() and (no as Button).is_visible_in_tree(): return no
	for filho in no.get_children():
		var achado := achar_botao(filho)
		if achado != null: return achado
	return null

# O editor mostra erro de bake em janela, nao no log.
func avisos(no: Node, dentro := false) -> Array:
	var lista: Array = []
	var aberto := dentro or (no is Window and no != EditorInterface.get_base_control().get_window() and (no as Window).visible)
	if aberto and no is Window: lista.append("[janela] " + (no as Window).title)
	if aberto and no is AcceptDialog and (no as AcceptDialog).dialog_text != "": lista.append((no as AcceptDialog).dialog_text.replace("\n", " "))
	if aberto and no is Label and (no as Label).text != "": lista.append((no as Label).text.replace("\n", " "))
	for filho in no.get_children(): lista.append_array(avisos(filho, aberto))
	return lista

# O bake importa o .exr no fim e espera a varredura de arquivos do editor:
# apertar no meio dela trava o editor dormindo num laco.
func esperar_varredura(quando: String) -> void:
	var fs := EditorInterface.get_resource_filesystem()
	var segundos := 0
	while fs.is_scanning() and segundos < 600:
		if segundos % 10 == 0: print("ASSAR varrendo (%s) %d%% %d s" % [quando, int(fs.get_scanning_progress() * 100), segundos])
		await esperar(1.0)
		segundos += 1
	print("ASSAR varredura ok (%s) em %d s" % [quando, segundos])

func assar(cena: String) -> void:
	await esperar(5.0)
	await esperar_varredura("inicio")
	print("ASSAR abrindo ", cena, " ", Time.get_time_string_from_system())
	EditorInterface.open_scene_from_path(cena)
	await esperar(5.0)
	var raiz := EditorInterface.get_edited_scene_root()
	if raiz == null:
		print("ASSAR_FALHOU: cena nao abriu ", cena)
		get_tree().quit(1)
		return
	var falhas := 0
	if raiz.find_children("*", "LightmapGI", true, false).is_empty():
		print("ASSAR_FALHOU: nenhum LightmapGI em ", cena)
		falhas += 1
	for lightmap in raiz.find_children("*", "LightmapGI", true, false):
		# Sem dados com caminho o botao abre a escolha de arquivo: cria antes.
		if lightmap.light_data == null or lightmap.light_data.resource_path == "":
			# Um LightmapGI por cena: <cena>.lmbake, o nome que baked_light.gd procura.
			var caminho := cena.get_basename() + ".lmbake"
			if raiz.find_children("*", "LightmapGI", true, false).size() > 1: caminho = cena.get_basename() + "-" + lightmap.name + ".lmbake"
			ResourceSaver.save(LightmapGIData.new(), caminho)
			lightmap.light_data = load(caminho)
		EditorInterface.get_selection().clear()
		EditorInterface.get_selection().add_node(lightmap)
		EditorInterface.edit_node(lightmap)
		await esperar(2.0)
		var botao := achar_botao(EditorInterface.get_base_control())
		if botao == null:
			print("ASSAR_FALHOU: botao nao achado para ", lightmap.name)
			falhas += 1
			continue
		await esperar_varredura("antes do bake")
		var inicio := Time.get_ticks_msec()
		print("ASSAR apertando ", lightmap.name, " ", Time.get_time_string_from_system())
		botao.pressed.emit()
		await esperar(1.0)
		for aviso in avisos(EditorInterface.get_base_control()): print("ASSAR_AVISO ", aviso)
		var dados = lightmap.light_data
		print("ASSAR %s: %.1f s, dados %s" % [lightmap.name, (Time.get_ticks_msec() - inicio) / 1000.0, dados.resource_path if dados else "NENHUM"])
		# O Godot recusa o bake sem devolver erro aqui: o mapa sai vazio.
		if dados == null or dados.get_user_count() == 0:
			print("ASSAR_FALHOU: mapa vazio em ", lightmap.name)
			falhas += 1
	EditorInterface.save_scene()
	await esperar(2.0)
	print("ASSAR_FIM falhas=", falhas)
	get_tree().quit(1 if falhas > 0 else 0)
