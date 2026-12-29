extends SceneTree
## Ferramenta: mostra SO a luz assada, para achar defeito no bake.
## Abre res://scenes/bake/<parte>.scn, troca todo material por branco fosco,
## apaga as luzes de tempo real e o ceu, e fotografa cada lampada de cima.
## Uso: godot --path game --script res://scripts/ver_assado.gd -- --parte=terreo --saida=C:/pasta
var parte := "terreo"
var saida := "user://ver_assado"
# --tempo-real: o gabarito. Tira o lightmap e acende as luzes com sombra, para
# comparar foto a foto com o assado.
var tempo_real := false
# --recuo=1.8: afasta a camera da lampada. Embaixo dela o movel tapa a propria sombra.
var recuo := 0.0

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--parte="): parte = arg.get_slice("=", 1)
		if arg.begins_with("--saida="): saida = arg.get_slice("=", 1)
		if arg == "--tempo-real": tempo_real = true
		if arg.begins_with("--recuo="): recuo = float(arg.get_slice("=", 1))
	DirAccess.make_dir_recursive_absolute(saida)
	rodar.call_deferred()

func rodar() -> void:
	root.size = Vector2i(1280, 800)
	var caminho := "res://scenes/bake/%s.scn" % parte
	if not ResourceLoader.exists(caminho): caminho = caminho.replace(".scn", ".tscn")
	if not ResourceLoader.exists(caminho):
		print("VER_ASSADO_FALHOU: nao achei ", caminho)
		quit(1)
		return
	var cena: Node3D = load(caminho).instantiate()
	root.add_child(cena)
	var branco := StandardMaterial3D.new()
	branco.albedo_color = Color(0.8, 0.8, 0.8)
	branco.roughness = 1.0
	branco.metallic_specular = 0.0
	# No jogo o movel importado nao usa o mapa: aqui ele so marca o lugar.
	var movel := StandardMaterial3D.new()
	movel.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	movel.albedo_color = Color(0.12, 0.12, 0.16)
	var pontos: Array = []
	for no in cena.find_children("*", "", true, false):
		if no is Light3D:
			pontos.append(no.global_position)
			no.visible = tempo_real
			no.light_bake_mode = Light3D.BAKE_DISABLED
		elif no is LightmapGI and tempo_real:
			no.queue_free()
		elif no is MeshInstance3D:
			no.material_override = branco if no.mesh is PrimitiveMesh or tempo_real else movel
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_COLOR
	ambiente.background_color = Color(0.2, 0, 0.2)
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color.BLACK
	ambiente.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var mundo := WorldEnvironment.new()
	mundo.environment = ambiente
	cena.add_child(mundo)
	var camera := Camera3D.new()
	camera.fov = 90
	cena.add_child(camera)
	camera.make_current()
	var nome := parte.get_file()
	for i in range(pontos.size()):
		for lado in range(4):
			# Um pouco abaixo da lampada, olhando a sala em diagonal para baixo.
			camera.rotation = Vector3(deg_to_rad(-35), deg_to_rad(90 * lado), 0)
			camera.global_position = pontos[i] + Vector3(0, -0.3, 0) + Vector3.BACK.rotated(Vector3.UP, deg_to_rad(90 * lado)) * recuo
			for quadro in range(4): await process_frame
			root.get_texture().get_image().save_png("%s/%s_%02d_%d.png" % [saida, nome, i, lado])
	print("VER_ASSADO %s: %d fotos em %s" % [parte, pontos.size(), saida])
	quit(0)
