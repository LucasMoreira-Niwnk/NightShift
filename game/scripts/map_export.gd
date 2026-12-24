extends Node
# Exporta o mapa montado (código + cenário editável) como caixas em JSON, para
# o sketch em falso 3D de docs/mapa. Só lê a cena; não altera nada.
# QUEM CRIA: main.gd, com `--map-export` (tools/godot.ps1 -Mode mapa).
const OUTPUT := "res://../.local/map-export.json"

var game: Node
# Forma de cada modelo, uma vez por conjunto de malhas visíveis.
var shapes := {}

func numbers(value: Vector3) -> Array:
	return [snappedf(value.x, 0.001), snappedf(value.y, 0.001), snappedf(value.z, 0.001)]

func basis_numbers(basis: Basis) -> Array:
	return [numbers(basis.x), numbers(basis.y), numbers(basis.z)]

# Modelos têm escala pequena; 1 mm de arredondamento os deformaria.
func exact_basis(basis: Basis) -> Array:
	var out := []
	for axis in [basis.x, basis.y, basis.z]: out.append([snappedf(axis.x, 0.00001), snappedf(axis.y, 0.00001), snappedf(axis.z, 0.00001)])
	return out

func is_model(node: Node) -> bool:
	return node.scene_file_path.ends_with(".glb") or node.scene_file_path.ends_with(".gltf")

# União das malhas de um modelo, em coordenadas do mundo.
func model_box(node: Node3D) -> AABB:
	var meshes: Array = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D: meshes.append(node)
	var total := AABB()
	var started := false
	for mesh in meshes:
		if mesh.mesh == null or not mesh.is_visible_in_tree(): continue
		var bounds: AABB = mesh.global_transform * mesh.get_aabb()
		total = total.merge(bounds) if started else bounds
		started = true
	return total

# Triângulos do modelo no espaço da própria raiz; a instância leva só a transformação.
func shape_key(node: Node3D) -> String:
	var meshes: Array = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D: meshes.append(node)
	meshes = meshes.filter(func(mesh): return mesh.mesh != null and mesh.is_visible_in_tree())
	var key: String = node.scene_file_path.get_file().get_basename()
	for mesh in meshes: key += "|" + str(node.get_path_to(mesh)).get_file().rstrip("0123456789_")
	if shapes.has(key): return key
	var points := PackedFloat32Array()
	var faces := PackedInt32Array()
	var inverse := node.global_transform.affine_inverse()
	for mesh in meshes:
		var local: Transform3D = inverse * mesh.global_transform
		for surface in mesh.mesh.get_surface_count():
			var arrays: Array = mesh.mesh.surface_get_arrays(surface)
			var start := points.size() / 3
			for vertex in arrays[Mesh.ARRAY_VERTEX]:
				var point: Vector3 = local * vertex
				points.append_array([point.x, point.y, point.z])
			if arrays[Mesh.ARRAY_INDEX] == null:
				for index in arrays[Mesh.ARRAY_VERTEX].size(): faces.append(start + index)
			else:
				for index in arrays[Mesh.ARRAY_INDEX]: faces.append(start + index)
	shapes[key] = {"p": Marshalls.raw_to_base64(points.to_byte_array()), "f": Marshalls.raw_to_base64(faces.to_byte_array())}
	return key

# Script do ancestral mais próximo que tem um: diz quem montou a peça.
func maker(node: Node) -> String:
	var cursor := node
	while cursor != null and cursor != game.world:
		if cursor.get_script() != null: return cursor.get_script().resource_path.get_file().get_basename()
		cursor = cursor.get_parent()
	return ""

func color_of(mesh: MeshInstance3D) -> Array:
	var material: Material = mesh.material_override
	if material is StandardMaterial3D: return [snappedf(material.albedo_color.r, 0.01), snappedf(material.albedo_color.g, 0.01), snappedf(material.albedo_color.b, 0.01)]
	return []

func kind_of(mesh: MeshInstance3D) -> String:
	for kind in game.world.materials:
		if game.world.materials[kind] == mesh.material_override: return kind
	if mesh.material_override == game.world.architecture.glass: return "glass"
	if mesh.material_override == game.world.architecture.frame_material: return "frame"
	if mesh.material_override == game.world.architecture.surround_material: return "surround"
	return ""

func walk(node: Node, out: Dictionary) -> void:
	if node in [game.world.figure, game.world.figure_volume, game.world.figure_mesh, game.world.double, game.world.drifting_fog]: return
	if node in game.world.doors.values(): return
	if node is Node3D and is_model(node):
		var bounds := model_box(node)
		if bounds.size.length() > 0.02:
			out.models.append({"asset": node.scene_file_path.get_file().get_basename(), "path": str(game.world.get_path_to(node)), "min": numbers(bounds.position), "size": numbers(bounds.size), "shape": shape_key(node), "origin": numbers(node.global_position), "basis": exact_basis(node.global_transform.basis)})
		return
	if node is Label3D and node.is_visible_in_tree():
		out.labels.append({"text": node.text, "at": numbers(node.global_position), "yaw": snappedf(node.global_rotation.y, 0.01), "path": str(game.world.get_path_to(node)), "size": numbers(node.get_aabb().size), "maker": maker(node)})
	if node is MeshInstance3D and node.mesh != null and node.is_visible_in_tree():
		var bounds: AABB = node.get_aabb()
		out.meshes.append({"kind": kind_of(node), "path": str(game.world.get_path_to(node)), "center": numbers(node.global_transform * bounds.get_center()), "size": numbers(bounds.size), "basis": basis_numbers(node.global_transform.basis), "color": color_of(node), "shape": node.mesh.get_class(), "maker": maker(node)})
	if node is CollisionShape3D and node.shape is BoxShape3D and not node.disabled:
		out.colliders.append({"path": str(game.world.get_path_to(node)), "center": numbers(node.global_position), "size": numbers(node.shape.size), "basis": basis_numbers(node.global_transform.basis)})
	for child in node.get_children(): walk(child, out)

func run() -> void:
	while not game.scenery_applied: await get_tree().process_frame
	await get_tree().process_frame
	var out := {"meshes": [], "models": [], "colliders": [], "labels": [], "doors": [], "items": [], "cameras": []}
	walk(game.world, out)
	# O terminal da vigilância não é filho do mundo.
	for extra in game.get_children():
		if extra is Node3D and extra != game.world and extra != game.player: walk(extra, out)
	for id in game.world.doors:
		var door: Node3D = game.world.doors[id]
		out.doors.append({"id": str(id), "at": numbers(door.global_position), "yaw": snappedf(door.global_rotation.y, 0.001), "visible": door.visible, "label": str(door.display_name)})
	for id in game.world.objects:
		var object: Node3D = game.world.objects[id]
		out.items.append({"id": str(id), "at": numbers(object.global_position), "prompt": str(object.get("prompt")), "visible": object.is_visible_in_tree()})
	for point in preload("res://scripts/security_camera_layout.gd").POSITIONS: out.cameras.append(numbers(point))
	out["shapes"] = shapes
	var file := FileAccess.open(OUTPUT, FileAccess.WRITE)
	if file == null:
		push_error("MAP_EXPORT: nao consegui escrever " + OUTPUT)
		get_tree().quit(1)
		return
	file.store_string(JSON.stringify(out))
	file.close()
	print("MAP_EXPORT_DONE malhas=%d modelos=%d portas=%d" % [out.meshes.size(), out.models.size(), out.doors.size()])
	get_tree().quit(0)
