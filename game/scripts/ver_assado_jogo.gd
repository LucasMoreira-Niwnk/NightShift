extends Node
## ============================================================================
## NIGHTSHIFT — SO A LUZ ASSADA, DENTRO DO JOGO
## ============================================================================
## FAMÍLIA: Ferramenta (res://scripts/ver_assado_jogo.gd)
## QUEM CRIA: main.gd, só com `-- --ver-assado[=<pasta>]`.
## OBJETIVO DO AGENTE:
##   Liga a luz assada, troca todo material por branco fosco e apaga o resto:
##   luz de tempo real, ambiente, nevoa, glow, filtros e HUD. Sobra so o mapa.
##   Fotografa cada luminaria do predio de dois lados. O que sai PRETO nao tem
##   mapa (nao casou ou ficou de fora); mancha, vazamento e emenda sao do bake.
## ============================================================================
var game: Node
var saida := "res://../.local/ver_assado_jogo"

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ver-assado="): saida = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(saida))
	get_window().size = Vector2i(640, 400)
	var world = game.world
	world.baked_light.aplicar(true)
	while not world.baked_light.aplicado:
		await get_tree().process_frame
		if Engine.get_process_frames() > 3000:
			print("VER_ASSADO_JOGO_FALHOU: ", world.baked_light.estado())
			get_tree().quit(1)
			return
	print("VER_ASSADO_JOGO ", world.baked_light.estado())
	apagar_o_resto(world)
	var camera := Camera3D.new()
	camera.fov = 90
	world.add_child(camera)
	camera.make_current()
	var fotos := 0
	for i in range(world.building_lights.size()):
		var entrada: Dictionary = world.building_lights[i]
		if not bool(entrada.enabled) or not is_instance_valid(entrada.light): continue
		for lado in range(2):
			camera.global_position = entrada.light.global_position + Vector3(0, -0.3, 0)
			camera.rotation = Vector3(deg_to_rad(-35), deg_to_rad(45 + 180 * lado), 0)
			for quadro in range(4): await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("%s/luz_%03d_%d.png" % [saida, i, lado])
			fotos += 1
	print("VER_ASSADO_JOGO_FIM %d fotos em %s" % [fotos, ProjectSettings.globalize_path(saida)])
	get_tree().quit(0)

func apagar_o_resto(world: Node) -> void:
	# Quem reescreve luz e material todo quadro para de rodar primeiro.
	world.set_process(false)
	if world.light_culling != null:
		world.light_culling.enabled = false
		world.light_culling.set_process(false)
	for nome in ["filters", "ultra"]:
		var no = world.get(nome)
		if no is Node: no.set_process(false)
	var branco := StandardMaterial3D.new()
	branco.albedo_color = Color(0.8, 0.8, 0.8)
	branco.roughness = 1.0
	branco.metallic_specular = 0.0
	for no in game.find_children("*", "", true, false):
		if no is Light3D or no is Decal or no is FogVolume or no is GPUParticles3D or no is CPUParticles3D or no is Label3D or no is SpriteBase3D:
			no.visible = false
		elif no is GeometryInstance3D:
			no.material_override = branco
		elif no is CanvasLayer:
			no.visible = false
		elif no is WorldEnvironment:
			var limpo := Environment.new()
			limpo.background_mode = Environment.BG_COLOR
			limpo.background_color = Color(0.2, 0, 0.2)
			limpo.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			limpo.ambient_light_color = Color.BLACK
			limpo.tonemap_mode = Environment.TONE_MAPPER_LINEAR
			no.environment = limpo
