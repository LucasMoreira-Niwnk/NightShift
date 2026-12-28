extends RefCounted

const Materials = preload("res://scripts/materials.gd")

static func model(parent: Node3D, asset: String, position: Vector3, dimensions: Vector3, angle: float = 0) -> Node3D:
	return load_fitted(parent, "res://assets/models/kenney/" + asset + ".glb", position, dimensions, angle, true)

static func external(parent: Node3D, asset: String, position: Vector3, dimensions: Vector3, angle: float = 0) -> Node3D:
	return load_fitted(parent, "res://assets/models/polyhaven/%s/%s_1k.gltf" % [asset, asset], position, dimensions, angle, false)

static func flashlight(parent: Node3D, position: Vector3, length: float = 0.24) -> Node3D:
	return load_fitted(parent, "res://assets/models/flashlight/led_flashlight.glb", position, Vector3(length, length * 0.246, length * 0.241), PI / 2, false)

static func load_fitted(parent: Node3D, path: String, position: Vector3, dimensions: Vector3, angle: float, stylized: bool) -> Node3D:
	var packed := load(path) as PackedScene
	if packed == null:
		push_error("Missing art asset: " + path)
		return null
	var holder := Node3D.new()
	holder.name = path.get_file().get_basename() + "Model"
	# Keep the imported source resources alive for Godot 4.0's GLES renderer.
	holder.set_meta("source_scene", packed)
	parent.add_child(holder)
	holder.position = position
	holder.rotation.y = angle
	var instance := packed.instantiate() as Node3D
	holder.add_child(instance)
	if "pine_sapling_small" in path:
		for part in instance.find_children("*","MeshInstance3D",true,false):
			part.visible = part.name == "pine_sapling_small_a"
	if "mounted_fluorescent_lights" in path:
		for part in instance.find_children("*", "MeshInstance3D", true, false):
			part.visible = part.name == "mounted_fluorescent_lights_a"
	if "binder_notebook" in path:
		select_closed_notebook(instance)
	if "vintage_radio_transceiver" in path:
		select_radio_body(instance)
	var bounds := mesh_bounds(instance, Transform3D.IDENTITY)
	var factor := dimensions / bounds.size
	if path.ends_with("books.glb"):
		factor = Vector3.ONE * minf(factor.x, minf(factor.y, factor.z))
	instance.scale = factor
	instance.position = -(bounds.position + Vector3(bounds.size.x * 0.5, 0, bounds.size.z * 0.5)) * factor
	if stylized:
		restyle(instance)
	else:
		preserve_pbr(instance)
	return holder

static func wall_diagram(parent: Node3D, size: Vector3) -> void:
	box(parent, Vector3.ZERO, Vector3(0.012, size.y, size.z), Color(0.7, 0.7, 0.58))
	for index in range(4):
		var y := 0.18 - index * 0.12
		box(parent, Vector3(0.008, y, 0), Vector3(0.002, 0.006, 0.22), Color(0.13, 0.2, 0.16))
		var label := Label3D.new()
		label.text = ["ORDEM", "ARQUIVADA", "ADMIN", "2º ANDAR"][index]
		label.position = Vector3(0.012, y + 0.025, 0)
		label.rotation.y = PI / 2
		label.font_size = 32
		label.pixel_size = 0.0008
		label.outline_size = 0
		label.modulate = Color(0.12, 0.17, 0.12)
		parent.add_child(label)

static func select_closed_notebook(node: Node) -> void:
	if node is MeshInstance3D: node.visible = "closed" in node.name.to_lower()
	for child in node.get_children(): select_closed_notebook(child)

static func select_radio_body(node: Node) -> void:
	if node is MeshInstance3D:
		node.visible = node.name == "vintage_radio_transceiver" or node.name == "vintage_radio_transceiver_dial"
	for child in node.get_children(): select_radio_body(child)

# Cache por processo, guardado no Engine: GDScript 4.0 nao tem `static var`.
# Material e malha iguais compartilhados deixam o Forward+ instanciar
# automaticamente — com uma copia por objeto, cada caixa e cada modelo
# importado virava um draw call proprio (medido: 3985 instancias, 2269
# materiais, 3273 malhas, e so 80 cores distintas entre os materiais lisos).
# Ninguem altera depois o material ou a malha devolvidos daqui: luminaria e
# fixture duplicam antes de acender (lighting_fixture.gd, authored_fixture.gd).
static func cache(name: String) -> Dictionary:
	name = "cache_" + name
	if not Engine.has_meta(name): Engine.set_meta(name, {})
	return Engine.get_meta(name)

# O Engine vive mais que o servidor de render: sem soltar o cache quando o
# mundo sai, malha e material morriam depois dele e vazavam na saida.
static func limpar_caches() -> void:
	for name in Engine.get_meta_list():
		if str(name).begins_with("cache_"): Engine.remove_meta(name)

static func preserve_pbr(node: Node) -> void:
	if node is MeshInstance3D:
		var feitas := cache("art_pbr")
		if feitas.has(node.mesh):
			node.mesh = feitas[node.mesh]
			for child in node.get_children(): preserve_pbr(child)
			return
		var fonte: Mesh = node.mesh
		node.mesh = node.mesh.duplicate()
		feitas[fonte] = node.mesh
		for index in range(node.mesh.get_surface_count()):
			var original := node.get_active_material(index) as StandardMaterial3D
			if original == null: continue
			var material := StandardMaterial3D.new()
			material.resource_name = original.resource_name
			for property in ["emission_enabled", "emission", "emission_texture", "emission_energy_multiplier", "albedo_color", "albedo_texture", "metallic", "metallic_texture", "metallic_texture_channel", "roughness", "roughness_texture", "roughness_texture_channel", "normal_enabled", "normal_texture", "normal_scale", "ao_enabled", "ao_texture", "ao_texture_channel", "transparency", "cull_mode"]:
				material.set(property, original.get(property))
			material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			node.mesh.surface_set_material(index, material)
	for child in node.get_children(): preserve_pbr(child)

# O vidro da TV (crt_monitor) como malha propria: sao os triangulos do modelo,
# entao a imagem segue a curva do tubo, cabe na moldura e acompanha a TV.
# GLASS e a parte do vidro que a moldura deixa ver, no espaco do modelo.
const GLASS := Rect2(-0.2495, 0.1195, 0.3675, 0.28)

static func crt_glass(tv: Node3D) -> MeshInstance3D:
	var body: MeshInstance3D = tv.find_children("*", "MeshInstance3D", true, false)[0]
	var made := cache("crt_glass")
	if not made.has("mesh"): made["mesh"] = cut_glass(body.mesh)
	var glass := MeshInstance3D.new()
	glass.name = "Glass"
	glass.mesh = made["mesh"]
	glass.position.z = 0.0015
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(glass)
	return glass

static func cut_glass(source: Mesh) -> ArrayMesh:
	var data := source.surface_get_arrays(0)
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	var order: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var tube := AABB(Vector3(-0.259, 0.112, 0.16), Vector3(0.387, 0.294, 0.035))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for first in range(0, order.size(), 3):
		var corners := [order[first], order[first + 1], order[first + 2]]
		if not corners.all(func(v): return tube.has_point(points[v])): continue
		for v in corners:
			tool.set_normal(normals[v])
			tool.set_uv(Vector2((points[v].x - GLASS.position.x) / GLASS.size.x, 1.0 - (points[v].y - GLASS.position.y) / GLASS.size.y))
			tool.add_vertex(points[v])
	tool.index()
	return tool.commit()

static func mesh_bounds(node: Node3D, parent_transform: Transform3D) -> AABB:
	if not node.visible: return AABB()
	var transform := parent_transform * node.transform
	var result := AABB()
	var found := false
	if node is MeshInstance3D and node.mesh != null:
		result = transform * node.get_aabb()
		found = true
	for child in node.get_children():
		if child is Node3D:
			var bounds := mesh_bounds(child, transform)
			if bounds.size.length_squared() > 0:
				result = result.merge(bounds) if found else bounds
				found = true
	return result

static func restyle(node: Node) -> void:
	if node is MeshInstance3D:
		var feitas := cache("art_restyle")
		if feitas.has(node.mesh):
			node.mesh = feitas[node.mesh]
			for child in node.get_children(): restyle(child)
			return
		var fonte: Mesh = node.mesh
		# Bake per-instance materials into a mesh copy instead of GLES overrides.
		node.mesh = node.mesh.duplicate()
		feitas[fonte] = node.mesh
		for index in range(node.mesh.get_surface_count()):
			var original := node.get_active_material(index) as StandardMaterial3D
			if original == null: continue
			var material := StandardMaterial3D.new()
			material.albedo_color = original.albedo_color
			material.roughness = 0.9
			var name := original.resource_name.to_lower()
			if "wood" in name:
				material = Materials.surface("wood")
			elif "metal" in name:
				material.albedo_color = material.albedo_color.darkened(0.45)
				material.metallic = 0.25
				material.roughness = 0.6
			elif "lamp" in name:
				material.emission_enabled = true
				material.emission = Color(0.65, 0.75, 0.58)
			else:
				material.albedo_color = material.albedo_color.darkened(0.28)
			node.mesh.surface_set_material(index, material)
	for child in node.get_children(): restyle(child)

static func box(parent: Node3D, position: Vector3, dimensions: Vector3, color: Color, material: Material = null) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var malhas := cache("art_box_mesh")
	if not malhas.has(dimensions):
		var geometry := BoxMesh.new()
		geometry.size = dimensions
		malhas[dimensions] = geometry
	mesh.mesh = malhas[dimensions]
	mesh.position = position
	if material == null:
		var cores := cache("art_box_cor")
		if not cores.has(color):
			var surface := StandardMaterial3D.new()
			surface.albedo_color = color
			surface.roughness = 0.8
			cores[color] = surface
		material = cores[color]
	mesh.material_override = material
	parent.add_child(mesh)
	return mesh

static func rounded_box(parent: Node3D, position: Vector3, dimensions: Vector3, color: Color, radius: float = 0.025) -> MeshInstance3D:
	var mesh := box(parent, position, dimensions, color)
	mesh.mesh = preload("res://scripts/rounded_mesh.gd").box(dimensions, radius)
	return mesh

static func book(parent: Node3D, size: Vector3, title: String, color: Color) -> void:
	box(parent, Vector3.ZERO, size * Vector3(0.94, 0.75, 0.94), Color(0.63, 0.59, 0.45))
	for y in [-size.y * 0.45, size.y * 0.45]:
		box(parent, Vector3(0, y, 0), Vector3(size.x, size.y * 0.1, size.z), color)
	box(parent, Vector3(-size.x * 0.48, 0, 0), Vector3(size.x * 0.06, size.y, size.z), color)
	for y in [-0.02, 0.0, 0.02]:
		box(parent, Vector3(0.01, y, size.z * 0.473), Vector3(size.x * 0.87, 0.002, 0.002), Color(0.27, 0.25, 0.19))
	var label := Label3D.new()
	label.text = title
	label.font_size = 32
	label.pixel_size = 0.0007
	label.outline_size = 0
	label.rotation.x = -PI / 2
	label.position = Vector3(0, size.y * 0.51, 0)
	label.modulate = Color(0.74, 0.67, 0.42)
	parent.add_child(label)

# Folha de mesa. A raiz é um Node3D de propósito: o cenario_editavel.tscn guarda
# MeshInstance3D nessa posição e scenery_layout pula filhos de classe diferente.
# O alto da página aponta para -z (quem senta está em +z); `facing` vira a folha.
static func paper(parent: Node3D, size: Vector3, envelope: bool, facing: float = 0.0) -> void:
	var prompt = parent.get("prompt")
	var title := paper_title(prompt if prompt != null else "Ler envelope")
	var seed_value := absi(hash(title + str(parent.name)))
	var holder := Node3D.new()
	holder.name = "Folha"
	# Na altura do fundo da folha antiga, encostada no tampo.
	holder.position.y = -0.006
	holder.rotation.y = facing + (0.05 + float(seed_value % 8) * 0.01) * (1.0 if seed_value % 2 == 0 else -1.0)
	parent.add_child(holder)
	var photo := title.begins_with("FOTO")
	var height := minf(size.z, size.x * 1.414) * 0.95
	var sheet := Vector2(height * 0.707, height)
	if photo: sheet = Vector2(height * 0.5, height * 0.66)
	sheet_mesh(holder, sheet, 0.002, -1 if envelope else seed_value % 4, paper_material(title, "photo" if photo else "doc"))
	if not envelope: return
	var cover := Vector2(sheet.x * 1.12, sheet.x * 0.74)
	var lying := Node3D.new()
	lying.position = Vector3(sheet.x * 0.04, 0.003, sheet.y * 0.5 - cover.y * 0.52)
	lying.rotation.y = 0.09 if seed_value % 2 == 0 else -0.09
	holder.add_child(lying)
	var shade := box(lying, Vector3(0.006, -0.0004, 0.007), Vector3(cover.x, 0.0002, cover.y), Color.BLACK)
	var dark := StandardMaterial3D.new()
	dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dark.albedo_color = Color(0, 0, 0, 0.35)
	shade.material_override = dark
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet_mesh(lying, cover, 0.002, -1, paper_material("", "envelope"))

# "Ler ordem de manutenção" -> "ORDEM DE MANUTENÇÃO"
static func paper_title(prompt: String) -> String:
	var text := prompt.get_slice(" e recolher", 0)
	for mark in [": ", " — "]:
		if mark in text: return text.get_slice(mark, 1).to_upper()
	return text.substr(text.find(" ") + 1).to_upper()

# Papel fino: grade levemente ondulada, cantos gastos e, se `curl` >= 0, um canto levantado.
static func sheet_mesh(parent: Node3D, sheet: Vector2, lift: float, curl: int, material: Material) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var columns := 12
	var rows := 16
	var points: Array = []
	for row in range(rows + 1):
		for column in range(columns + 1):
			var uv := Vector2(float(column) / columns, float(row) / rows)
			var flat := (uv - Vector2(0.5, 0.5)) * sheet
			var height := lift + 0.0009 * maxf(0.0, 1.0 - absf(uv.y - 0.52) * 9.0)
			if curl >= 0:
				var corner := Vector2(curl % 2, curl / 2)
				height += 0.008 * pow(maxf(0.0, 1.0 - uv.distance_to(corner) * 2.6), 2.0)
			if (column == 0 or column == columns) and (row == 0 or row == rows):
				var worn := 0.012 + 0.008 * float((column + row) % 3)
				uv += (Vector2(0.5, 0.5) - uv).sign() * worn
				flat = (uv - Vector2(0.5, 0.5)) * sheet
			points.append([Vector3(flat.x, height, flat.y), uv])
	for row in range(rows):
		for column in range(columns):
			var i := row * (columns + 1) + column
			for index in [i, i + 1, i + columns + 2, i, i + columns + 2, i + columns + 1]:
				tool.set_smooth_group(0)
				tool.set_uv(points[index][1])
				tool.add_vertex(points[index][0])
	tool.index()
	tool.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.mesh = tool.commit()
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)

# Uma textura por título, desenhada uma vez num SubViewport e guardada.
static func paper_material(title: String, kind: String) -> StandardMaterial3D:
	var made := cache("art_paper")
	var key := kind + ":" + title
	if made.has(key): return made[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.45, 0.31, 0.17) if kind == "envelope" else Color(0.7, 0.66, 0.54)
	material.roughness = 1.0
	material.metallic_specular = 0.05
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	made[key] = material
	bake_paper(title, kind, material)
	return material

static func bake_paper(title: String, kind: String, material: StandardMaterial3D) -> void:
	if DisplayServer.get_name() == "headless": return
	var bake := PaperBake.new()
	bake.title = title
	bake.kind = kind
	bake.material = material
	(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(bake)

# Trocou o idioma: imprime de novo o título das folhas que já estão nas mesas.
static func reprint_papers() -> void:
	var made := cache("art_paper")
	for key in made:
		var kind: String = key.get_slice(":", 0)
		if kind != "envelope": bake_paper(key.substr(kind.length() + 1), kind, made[key])

class PaperBake extends SubViewport:
	var title := ""
	var kind := ""
	var material: StandardMaterial3D

	func _ready() -> void:
		var page := Vector2(480, 679)
		if kind == "photo": page = Vector2(400, 528)
		elif kind == "envelope": page = Vector2(600, 396)
		size = Vector2i(page * 1.5)
		size_2d_override = Vector2i(page)
		size_2d_override_stretch = true
		disable_3d = true
		gui_disable_input = true
		render_target_update_mode = SubViewport.UPDATE_ONCE
		var content: Control
		if kind == "doc":
			content = preload("res://scripts/huds/paper_page.gd").new()
			content.setup(tr(title), "", page)
			content.scribble(hash(title))
		else:
			content = preload("res://scripts/huds/paper_page.gd").new()
			if kind == "photo": content.photo_back(title, page)
			else: content.envelope(page)
		add_child(content)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var image := get_texture().get_image()
		if image != null and not image.is_empty():
			image.generate_mipmaps()
			material.albedo_texture = ImageTexture.create_from_image(image)
			material.albedo_color = Color(0.82, 0.82, 0.82)
		queue_free()

static func imported(parent: Node3D, asset: String, point: Vector3, dimensions: Vector3, angle: float = 0) -> Node3D:
	return load_fitted(parent,"res://assets/models/innerscene/"+asset+".glb",point,dimensions,angle,false)

# Particula na GPU: as particulas sao configuradas como CPUParticles3D (API
# mais simples e a mesma desde o 4.0) e convertidas aqui. A simulacao passa a
# rodar na placa; a CPU nao toca mais em cada gota a cada quadro.
static func para_gpu(cpu: CPUParticles3D) -> GPUParticles3D:
	var gpu := GPUParticles3D.new()
	gpu.convert_from_particles(cpu)
	gpu.name = cpu.name
	gpu.transform = cpu.transform
	gpu.layers = cpu.layers
	gpu.material_override = cpu.material_override
	# Particula nunca projeta sombra: gota caindo no alcance de um poste fazia
	# a sombra em cubo dele (6 desenhos da area externa) ser refeita todo
	# quadro, em vez de ficar guardada.
	gpu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cpu.free()
	return gpu
