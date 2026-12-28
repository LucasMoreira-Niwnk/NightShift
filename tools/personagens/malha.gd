extends SceneTree
# Etapas: grade (forma -> grade), malha (reduz e abre a UV), cor (pinta a textura).
var rd: RenderingDevice
var sh: RID
var pipe: RID
var aqui := OS.get_environment("GENTE")
var tmp := OS.get_environment("GENTE") + "/m/"
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(tmp)
	var etapa := OS.get_environment("ETAPA")
	var lista: Array = JSON.parse_string(FileAccess.get_file_as_string(aqui + "/" + OS.get_environment("TRABALHO")))
	rd = RenderingServer.create_local_rendering_device()
	var src := RDShaderSource.new()
	src.source_compute = FileAccess.get_file_as_string(aqui + ("/grade.comp" if etapa == "grade" else "/ponto.comp"))
	var sp := rd.shader_compile_spirv_from_source(src)
	if sp.compile_error_compute != "": print("FIM ERRO ", sp.compile_error_compute.substr(0, 1500)); quit(1); return
	sh = rd.shader_create_from_spirv(sp); pipe = rd.compute_pipeline_create(sh)
	var g: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(aqui + "/gente.json"))
	for j in lista:
		var p: Dictionary = g.pessoas[j.pessoa]; var r: Dictionary = g.roupas[j.roupa]
		var v: Array = [1, 1, 0, 0, 1, 0, 1, r.id, p.cabelo, p.barba, p.fem, int(j.modo == "cabeca"), int(j.modo == "corpo"), p.gordo, p.acess.brinco, p.idade, p.mand, p.nariz, p.labio, p.rosto, {"cabeca": 1, "corpo": 2, "mao": 3, "acess": 4}[j.modo], p.acess.oculos, p.acess.tatuagem, p.acess.piercing]
		v.append_array(p.pele + p.cabeloCor + r.c1 + r.c2 + r.c3 + p.olho)
		for k in g.feicoes: v.append(p.feicao[k])
		var f := PackedFloat32Array(v); f.resize(64)
		var par := rd.storage_buffer_create(256, f.to_byte_array())
		if etapa == "grade": grade(j, par)
		elif etapa == "malha": malha(j, par)
		else: cor(j, par)
		rd.free_rid(par)
	print("FIM ", etapa, " ", lista.size(), " em ", Time.get_ticks_msec(), " ms"); quit(0)
func roda(par: RID, a: RID, b: RID, org: Vector4, n: Vector4i, total: int) -> void:
	var us := []
	for i in 3:
		var u := RDUniform.new(); u.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER; u.binding = i; u.add_id([par, a, b][i]); us.append(u)
	var s := rd.uniform_set_create(us, sh, 0)
	var push := PackedFloat32Array([org.x, org.y, org.z, org.w]).to_byte_array(); push.append_array(PackedInt32Array([n.x, n.y, n.z, 0]).to_byte_array())
	var cl := rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(cl, pipe); rd.compute_list_bind_uniform_set(cl, s, 0); rd.compute_list_set_push_constant(cl, push, 32)
	rd.compute_list_dispatch(cl, 1024 if total > 65536 else ceili(total / 64.0), ceili(total / 65536.0), 1)
	rd.compute_list_end(); rd.submit(); rd.sync(); rd.free_rid(s)
func grade(j: Dictionary, par: RID) -> void:
	var cab: bool = j.modo == "cabeca"
	var mao: bool = j.modo == "mao"
	var h := 0.0024 if j.modo == "corpo" else (0.0005 if j.modo == "acess" else 0.0009)
	var o := Vector3(-0.125, 1.425, -0.18) if cab else (Vector3(0.66, 1.38, -0.085) if mao else Vector3(-0.94, -0.008, -0.17))
	var t := Vector3(0.25, 0.445, 0.33) if cab else (Vector3(0.27, 0.09, 0.17) if mao else Vector3(1.88, 1.565, 0.385))
	if mao and j.roupa == "colete": o.x = 0.485; t.x = 0.445
	if j.modo == "acess": o = Vector3(-0.1, 1.575, -0.05); t = Vector3(0.2, 0.125, 0.18)
	var nx := int(ceil(t.x / h / 4.0)) * 4; var ny := int(ceil(t.y / h)); var nz := int(ceil(t.z / h))
	var fa := FileAccess.open(tmp + j.nome + ".grade", FileAccess.WRITE)
	var fat := 8
	var saida := rd.storage_buffer_create(nx * ny * fat); var vazio := rd.storage_buffer_create(48)
	for z in range(0, nz, fat):
		var k: int = min(fat, nz - z)
		roda(par, saida, vazio, Vector4(o.x, o.y, o.z + z * h, h), Vector4i(nx, ny, k, 0), nx * ny * k / 4)
		fa.store_buffer(rd.buffer_get_data(saida).slice(0, nx * ny * k))
	rd.free_rid(saida); rd.free_rid(vazio)
	FileAccess.open(tmp + j.nome + ".json", FileAccess.WRITE).store_string(JSON.stringify({"n": [nz, ny, nx], "o": [o.x, o.y, o.z], "h": h}))
func pontos(par: RID, v: PackedVector3Array, e: float) -> PackedFloat32Array:
	var fora := PackedFloat32Array()
	var lote := 400000
	for i0 in range(0, v.size(), lote):
		var n: int = min(lote, v.size() - i0)
		var f := PackedFloat32Array(); f.resize(n * 12)
		for i in n:
			var q := v[i0 + i]; f[i * 12] = q.x; f[i * 12 + 1] = q.y; f[i * 12 + 2] = q.z
		fora.append_array(consulta(par, f.to_byte_array(), n, e))
	return fora
func consulta(par: RID, dados: PackedByteArray, n: int, e: float) -> PackedFloat32Array:
	var b := rd.storage_buffer_create(n * 48, dados); var vazio := rd.storage_buffer_create(16)
	roda(par, vazio, b, Vector4(e, 0, 0, 0), Vector4i(n, 0, 0, 0), n)
	var r := rd.buffer_get_data(b).to_float32_array(); rd.free_rid(b); rd.free_rid(vazio); return r
func malha(j: Dictionary, par: RID) -> void:
	var cab: bool = j.modo == "cabeca"
	var vs := FileAccess.get_file_as_bytes(tmp + j.nome + ".v").to_float32_array()
	var idx := FileAccess.get_file_as_bytes(tmp + j.nome + ".i").to_int32_array()
	var v := PackedVector3Array(); v.resize(vs.size() / 3)
	for i in v.size(): v[i] = Vector3(vs[i * 3], vs[i * 3 + 1], vs[i * 3 + 2])
	var q := pontos(par, v, 0.0018 if j.modo == "corpo" else (0.0003 if j.modo == "acess" else 0.0008))
	var nn := PackedVector3Array(); nn.resize(v.size())
	for i in v.size():
		v[i] = Vector3(q[i * 12], q[i * 12 + 1], q[i * 12 + 2]); nn[i] = Vector3(q[i * 12 + 4], q[i * 12 + 5], q[i * 12 + 6]).normalized()
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_NORMAL] = nn; ar[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	var st := SurfaceTool.new(); st.create_from(am, 0)
	var alvo: int = {"cabeca": 18000, "corpo": 20000, "mao": 6000 if j.roupa == "colete" else 4000, "acess": 6000}[j.modo] * 3
	var menos := st.generate_lod(0.05, alvo)
	var novo := {}; var v2 := PackedVector3Array(); var n2 := PackedVector3Array(); var i2 := PackedInt32Array()
	for a in menos:
		if not novo.has(a): novo[a] = v2.size(); v2.append(v[a]); n2.append(nn[a])
		i2.append(novo[a])
	ar[Mesh.ARRAY_VERTEX] = v2; ar[Mesh.ARRAY_NORMAL] = n2; ar[Mesh.ARRAY_INDEX] = i2
	var bm := ArrayMesh.new(); bm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	var err := bm.lightmap_unwrap(Transform3D.IDENTITY, {"cabeca": 0.0011, "corpo": 0.0014, "mao": 0.001, "acess": 0.0006}[j.modo])
	var s := bm.surface_get_arrays(0)
	print("FIM ", j.nome, " ", idx.size() / 3, " -> ", i2.size() / 3, " unwrap ", err, " verts ", s[Mesh.ARRAY_VERTEX].size())
	var fv := FileAccess.open(tmp + j.nome + ".m", FileAccess.WRITE)
	fv.store_32(s[Mesh.ARRAY_VERTEX].size()); fv.store_32(s[Mesh.ARRAY_INDEX].size())
	fv.store_buffer(s[Mesh.ARRAY_VERTEX].to_byte_array()); fv.store_buffer(s[Mesh.ARRAY_NORMAL].to_byte_array()); fv.store_buffer(s[Mesh.ARRAY_TEX_UV2].to_byte_array()); fv.store_buffer(s[Mesh.ARRAY_INDEX].to_byte_array())
	var mm := pontos(par, s[Mesh.ARRAY_VERTEX], 0.001); var mt := PackedInt32Array()
	for i in mm.size() / 12: mt.append(roundi(mm[i * 12 + 3]))
	fv.store_buffer(mt.to_byte_array())
func cor(j: Dictionary, par: RID) -> void:
	var d := FileAccess.get_file_as_bytes(tmp + j.nome + ".t")
	var fa := FileAccess.open(tmp + j.nome + ".c", FileAccess.WRITE)
	var lote := 400000 * 48
	for i in range(0, d.size(), lote):
		var pd := d.slice(i, min(i + lote, d.size()))
		fa.store_buffer(consulta(par, pd, pd.size() / 48, 0.001).to_byte_array())
