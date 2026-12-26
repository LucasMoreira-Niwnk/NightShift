extends SceneTree
# Refaz scenes/cenario_ids_40.json, a tabela que o 4.7 usa para encaixar
# cenario_editavel.tscn. Rode SEMPRE com o Godot 4.0 depois de criar ou tirar
# pecas no codigo; sem isso as pecas do 4.7 caem no lugar errado.
# Godot_v4.0 --headless --path game --script <tools/ids_40.gd> -- --bake-scenery --codigo=<game/scripts do 4.7> --saida=<arquivo.json>
# --bake-scenery so impede a cena do editor de ser aplicada; nada e assado.
# --codigo monta o predio com o codigo do 4.7 (na memoria): a ordem das pecas
# tem de ser a de la, e as duas versoes nao criam exatamente as mesmas.
const SCENERY := ["chapter_world", "building_exterior", "set_dressing", "research_floor", "basement", "folded_stairs", "facade_details", "building_layout", "late_chapters", "chapter_three", "chapter_four"]
# Trechos que so existem no 4.7 e nao criam peca do cenario.
const ONLY_47 := {"Art.para_gpu(rain)": "rain", "\tobject_quality = preload(\"res://scripts/object_quality.gd\").new()\n\tobject_quality.game = game\n\tadd_child(object_quality)\n": ""}
var swapped := []
var keys := {}
var table := {}

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var target := ""
	var code := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="): target = arg.trim_prefix("--saida=")
		if arg.begins_with("--codigo="): code = arg.trim_prefix("--codigo=")
	if target.is_empty() or not FileAccess.file_exists(code.path_join("chapter_world.gd")) or not OS.get_cmdline_user_args().has("--bake-scenery") or Engine.get_version_info().minor != 0:
		push_error("Use o Godot 4.0 com --bake-scenery, --codigo=<game/scripts do 4.7> e --saida=<arquivo.json>.")
		quit(1)
		return
	for name in SCENERY:
		var script: GDScript = load("res://scripts/" + name + ".gd")
		var source := FileAccess.get_file_as_string(code.path_join(name + ".gd")).replace("\r", "")
		for text in ONLY_47: source = source.replace(text, ONLY_47[text])
		script.source_code = source
		if script.reload() != OK:
			push_error("O codigo do 4.7 nao abre no 4.0: " + name)
			quit(1)
			return
		swapped.append(script)
	var game: Node3D = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	for node in [game, game.chapter, game.world]: node.set_process(false)
	game.player.set_physics_process(false)
	await process_frame
	var layout = load("res://scripts/scenery_layout.gd").new()
	layout.build_index(game)
	for key in layout.nodes: keys[layout.nodes[key]] = key
	walk(game.world, "world")
	walk(game.computer, "terminal")
	if table.size() != layout.nodes.size():
		push_error("Tabela incompleta: %d de %d." % [table.size(), layout.nodes.size()])
		quit(1)
		return
	var file := FileAccess.open(target, FileAccess.WRITE)
	file.store_string(JSON.stringify(table, "", true))
	print("IDS_40_OK ", table.size())
	quit(0)

# Mesma ordem de scenery_layout.gd no 4.7: pai, tipo e posicao entre irmaos do tipo.
func walk(node: Node, place: String) -> void:
	table[place] = keys[node]
	var counts := {}
	for child in node.get_children():
		if not child is Node3D: continue
		var script: Script = child.get_script()
		var kind: String = child.get_class() + (script.resource_path if script != null else "")
		var order: int = counts.get(kind, 0)
		counts[kind] = order + 1
		if keys.has(child): walk(child, place + "/" + kind + "#" + str(order))
