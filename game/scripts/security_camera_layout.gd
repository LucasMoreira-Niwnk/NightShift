extends RefCounted

# One reference for the physical lenses, live feeds and recorded viewpoints.
const POSITIONS := [Vector3(5.5, 2.7, 11.4), Vector3(1.7, 2.7, 3.4), Vector3(7.6, 2.7, -9.5), Vector3(1.2, 6.8, -12), Vector3(7.44, 6.9, 4)]
const TARGETS := [Vector3(-2, 1.1, 7.5), Vector3(0, 1.1, -11), Vector3(4, 0.8, -5.5), Vector3(0, 5.3, 3), Vector3(4.4, 5.1, -2)]
const Art = preload("res://scripts/art.gd")
# Na frente do corpo, abaixo e ao lado do vidro.
const LED := Vector3(-0.055, -0.05, 0.044)

static func install(world: Node3D) -> void:
	for index in range(POSITIONS.size()):
		var mount: Node3D
		if index >= 3:
			mount = world.item("cam%02d" % (index + 1), "Inspecionar CAM-%02d%s" % [index + 1, " e cabeamento" if index == 3 else " / arquivo da reunião"], POSITIONS[index], Vector3(0.36, 0.4, 0.6), Color.WHITE, false)
		else:
			mount = Node3D.new()
			world.add_child(mount)
			mount.position = POSITIONS[index]
		mount.name = "CAM_%02d_Mount" % (index + 1)
		mount.look_at(TARGETS[index], Vector3.UP)
		var lens := Marker3D.new()
		lens.name = "Lens"
		mount.add_child(lens)
		housing(mount)
		Art.box(mount, LED, Vector3(0.02, 0.02, 0.02), Color(0.2, 0.8, 0.35))
		hang(mount, 3.0 if index < 3 else 7.2)
		# Main camera sees layer 2. CCTV excludes it, so a lens cannot film itself.
		world.upper.mesh_layers(mount, 2)
		world.camera_mounts.append(mount)
	world.upper.add_label("CAM-04\nRACK 2B — PORTA 07", Vector3(1.82, 1.58, -28), -PI / 2, 0.0009)

# Corpo atrás da lente, em tamanho real. O vidro do modelo olha para +Z e o
# suporte filma para -Z, por isso o giro de 180°.
static func housing(mount: Node3D) -> void:
	var holder := Art.external(mount, "security_camera_01", Vector3(0, -0.08, 0.22), Vector3(0.28, 0.24, 0.43))
	var model := holder.get_child(0) as Node3D
	model.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, -0.108, 0.03))
	remove_bracket(model)

# Haste a prumo, do teto até dentro do topo do corpo.
static func hang(mount: Node3D, ceiling: float) -> void:
	var support := Node3D.new()
	mount.add_child(support)
	support.global_transform = Transform3D(Basis.IDENTITY, mount.global_position)
	var top := mount.to_global(Vector3(0, 0.05, 0.24)) - mount.global_position
	var height := ceiling - mount.global_position.y - top.y
	Art.box(support, top + Vector3(0, height / 2, 0), Vector3(0.065, height, 0.065), Color(0.17, 0.2, 0.18))
	Art.box(support, top + Vector3(0, height, 0), Vector3(0.23, 0.035, 0.23), Color(0.17, 0.2, 0.18))

# O pé de parede vem na mesma malha do corpo: saem as peças soltas (braço,
# sapata, junta e parafusos) que ficam inteiras abaixo da caixa.
static func remove_bracket(model: Node3D) -> void:
	var body := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var made := Art.cache("camera_body")
	if not made.has(body.mesh): made[body.mesh] = without_bracket(body.mesh)
	body.mesh = made[body.mesh]

static func without_bracket(source: Mesh) -> ArrayMesh:
	var result := ArrayMesh.new()
	for surface in source.get_surface_count():
		var data := source.surface_get_arrays(surface)
		var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var order: PackedInt32Array = data[Mesh.ARRAY_INDEX]
		# Vértices no mesmo lugar contam como um: as costuras de UV não separam.
		var welded := {}
		var ids := PackedInt32Array()
		for point in points:
			var key := Vector3i((point * 10000.0).round())
			if not welded.has(key): welded[key] = welded.size()
			ids.append(welded[key])
		var parent := PackedInt32Array(range(welded.size()))
		for first in range(0, order.size(), 3):
			var a := root_of(parent, ids[order[first]])
			for corner in [1, 2]: parent[root_of(parent, ids[order[first + corner]])] = a
		var top := {}
		for v in points.size():
			var piece := root_of(parent, ids[v])
			top[piece] = maxf(top.get(piece, -INF), points[v].y)
		var kept := PackedInt32Array()
		for v in order:
			if top[root_of(parent, ids[v])] > 0.12: kept.append(v)
		if kept.is_empty(): continue
		# Os vértices que sobram vão para um ponto do corpo, senão a caixa da malha
		# continuaria do tamanho do braço.
		var used := {}
		for v in kept: used[v] = true
		for v in points.size():
			if not used.has(v): points[v] = points[kept[0]]
		data[Mesh.ARRAY_VERTEX] = points
		data[Mesh.ARRAY_INDEX] = kept
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		result.surface_set_material(result.get_surface_count() - 1, source.surface_get_material(surface))
	return result

static func root_of(parent: PackedInt32Array, v: int) -> int:
	while parent[v] != v: v = parent[v]
	return v
