extends SceneTree
func _initialize() -> void:
	var aqui := OS.get_environment("GENTE")
	var jobs: Array = JSON.parse_string(FileAccess.get_file_as_string(aqui + "/" + OS.get_environment("TRABALHO")))
	var g: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(aqui + "/gente.json"))
	var dest := aqui + "/" + OS.get_environment("DESTINO")
	DirAccess.make_dir_recursive_absolute(dest)
	var rd := RenderingServer.create_local_rendering_device()
	var src := RDShaderSource.new()
	src.source_compute = FileAccess.get_file_as_string(aqui + "/cena.comp")
	var sp := rd.shader_compile_spirv_from_source(src)
	if sp.compile_error_compute != "": print("FIM ERRO ", sp.compile_error_compute.substr(0, 1500)); quit(1); return
	var sh := rd.shader_create_from_spirv(sp)
	var pipe := rd.compute_pipeline_create(sh)
	print("FIM compilou em ", Time.get_ticks_msec(), " ms")
	for j in jobs:
		var p: Dictionary = g.pessoas[j.pessoa]
		var r: Dictionary = g.roupas[j.get("roupa", p.roupa)]
		var cam: Array = j.get("cam", [1.655, 0.200] if j.modo == "cabeca" else [0.91, 0.985])
		var v: Array = [j.res, j.res, 0, cam[0], cam[1], j.giro, j.aa, r.id, p.cabelo, p.barba, p.fem, int(j.modo == "cabeca"), int(j.modo == "corpo"), p.gordo, p.acess.brinco, p.idade, p.mand, p.nariz, p.labio, p.rosto, 0, p.acess.oculos, p.acess.tatuagem, p.acess.piercing]
		v.append_array(p.pele + p.cabeloCor + r.c1 + r.c2 + r.c3 + p.olho)
		for k in g.feicoes: v.append(p.feicao[k])
		var f := PackedFloat32Array(v); f.resize(64)
		var buf := rd.storage_buffer_create(256, f.to_byte_array())
		var fmt := RDTextureFormat.new()
		fmt.width = j.res; fmt.height = j.res; fmt.format = RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM
		fmt.usage_bits = RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT
		var tex := rd.texture_create(fmt, RDTextureView.new())
		var u0 := RDUniform.new(); u0.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER; u0.binding = 0; u0.add_id(buf)
		var u1 := RDUniform.new(); u1.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE; u1.binding = 1; u1.add_id(tex)
		var us := rd.uniform_set_create([u0, u1], sh, 0)
		# Em pedacos: a placa nunca fica presa num quadro so.
		for y in range(0, int(j.res), 256):
			for x in range(0, int(j.res), 256):
				var cl := rd.compute_list_begin()
				rd.compute_list_bind_compute_pipeline(cl, pipe)
				rd.compute_list_bind_uniform_set(cl, us, 0)
				rd.compute_list_set_push_constant(cl, PackedInt32Array([x, y, 0, 0]).to_byte_array(), 16)
				rd.compute_list_dispatch(cl, 32, 32, 1)
				rd.compute_list_end()
				rd.submit(); rd.sync()
		DirAccess.make_dir_recursive_absolute((dest + "/" + j.nome).get_base_dir())
		var im := Image.create_from_data(j.res, j.res, false, Image.FORMAT_RGBA8, rd.texture_get_data(tex, 0)); im.convert(Image.FORMAT_RGB8); im.save_png(dest + "/" + j.nome + ".png")
		rd.free_rid(tex); rd.free_rid(buf)
	print("FIM ", jobs.size(), " desenhos em ", Time.get_ticks_msec(), " ms")
	quit(0)
