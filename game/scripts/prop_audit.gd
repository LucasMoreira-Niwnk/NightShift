extends RefCounted
# Auditoria de posicionamento dos assets do mapa, no mundo já montado (código
# + cenário editável). Mede cada modelo e aponta: flutuando sem apoio,
# enterrado no piso, atravessando parede, invadindo outro objeto e obstruindo
# o vão de uma porta. Gera .local/prop-audit.md.
# Uso: Godot ... --path game -- --smoke-test --prop-audit
const Art = preload("res://scripts/art.gd")
# Peças presas à parede ou ao teto: não precisam de apoio embaixo.
const HUNG := ["books", "lamp", "light", "fluorescent", "camera", "clock", "extinguisher", "sign", "power_box", "board", "frame", "poster", "calendar", "vent", "pipe", "shelf_wall", "mirror", "picture", "speaker"]

var game: Node
var space: PhysicsDirectSpaceState3D
var props: Array = []

# Cada instância de modelo importado é medida sozinha: cópias feitas no
# editor costumam ficar penduradas dentro de outro modelo.
func is_prop(node: Node) -> bool:
	if not node is Node3D: return false
	var path: String = node.scene_file_path
	return path.ends_with(".glb") or path.ends_with(".gltf")

func asset_name(node: Node) -> String:
	return node.scene_file_path.get_file().get_basename()

func skip(node: Node) -> bool:
	var world: Node = game.world
	for root in [world.figure, world.figure_volume, world.double]:
		if root != null and (root == node or root.is_ancestor_of(node)): return true
	var cursor: Node = node.get_parent()
	while cursor != null:
		var script: Script = cursor.get_script()
		if script != null and script.resource_path in ["res://scripts/lighting_fixture.gd", "res://scripts/door.gd", "res://scripts/computer.gd"]: return true
		if world.camera_mounts.has(cursor): return true
		cursor = cursor.get_parent()
	return false

func collect() -> void:
	for node in game.world.find_children("*", "Node3D", true, false):
		if not is_prop(node) or skip(node): continue
		var nested := false
		for other in props:
			if other.node.is_ancestor_of(node): nested = true
		if nested: continue
		var bounds := Art.mesh_bounds(node, node.get_parent().global_transform)
		if bounds.size.length() < 0.05: continue
		var own := []
		for body in node.find_children("*", "CollisionObject3D", true, false): own.append(body.get_rid())
		var parent: Node = node.get_parent()
		while parent != null and parent != game.world:
			if parent is CollisionObject3D: own.append(parent.get_rid())
			parent = parent.get_parent()
		props.append({"node": node, "asset": asset_name(node), "box": bounds, "own": own, "issues": []})

func ray(from: Vector3, to: Vector3, exclude: Array) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = exclude
	query.collision_mask = 1
	return space.intersect_ray(query)

func hung(entry: Dictionary) -> bool:
	var name: String = entry.asset.to_lower()
	for word in HUNG:
		if word in name: return true
	return false

# Apoio: o fundo do modelo precisa encostar num piso, tampo ou prateleira.
func check_support(entry: Dictionary) -> void:
	if hung(entry): return
	var box: AABB = entry.box
	var bottom := box.position.y
	var center := box.get_center()
	var exclude: Array = entry.own.duplicate()
	var hit := ray(Vector3(center.x, bottom + 0.25, center.z), Vector3(center.x, bottom - 3.0, center.z), exclude)
	if hit.is_empty():
		entry.issues.append("sem nenhuma superfície embaixo")
		return
	var gap: float = bottom - hit.position.y
	if gap > 0.06: entry.issues.append("flutuando %.2f m acima do apoio" % gap)
	elif gap < -0.06: entry.issues.append("enterrado %.2f m no apoio" % -gap)

func is_wall(collider: Object) -> bool:
	if not collider is StaticBody3D: return false
	if collider.get_script() != null: return false
	for shape_node in collider.find_children("*", "CollisionShape3D", false, false):
		if shape_node.shape is BoxShape3D:
			var size: Vector3 = shape_node.shape.size * shape_node.global_transform.basis.get_scale()
			var dims := [size.x, size.y, size.z]
			dims.sort()
			if dims[0] <= 0.45 and dims[2] >= 1.2 and size.y >= 2.2: return true
	return false

# Parede: caixa do modelo (encolhida 6 cm) não pode cruzar parede.
func check_walls(entry: Dictionary) -> void:
	var box: AABB = entry.box.grow(-0.06)
	if box.size.x <= 0 or box.size.y <= 0 or box.size.z <= 0: return
	var shape := BoxShape3D.new()
	shape.size = box.size
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, box.get_center())
	query.exclude = entry.own
	query.collision_mask = 1
	for result in space.intersect_shape(query, 16):
		if is_wall(result.collider):
			entry.issues.append("atravessa parede (%s)" % result.collider.get_parent().name)
			return

func check_doors(entry: Dictionary) -> void:
	if entry.asset == "interior_door": return
	var box: AABB = entry.box
	for id in game.world.doors:
		var door: Node3D = game.world.doors[id]
		if not door.visible: continue
		var clear := AABB(Vector3(-0.7, 0.1, -0.55), Vector3(1.4, 2.0, 1.1))
		var world_clear: AABB = door.global_transform * clear
		if world_clear.intersects(box.grow(-0.03)):
			entry.issues.append("no vão da porta '%s'" % id)

func check_overlaps() -> void:
	for i in range(props.size()):
		var a: Dictionary = props[i]
		for j in range(i + 1, props.size()):
			var b: Dictionary = props[j]
			if not a.box.intersects(b.box): continue
			if ("books" in a.asset or "books" in b.asset or "book_" in a.asset or "book_" in b.asset) and ("shelf" in a.asset or "shelf" in b.asset): continue
			var inter: AABB = a.box.intersection(b.box)
			if inter.size.x <= 0 or inter.size.y <= 0 or inter.size.z <= 0: continue
			var volume := inter.size.x * inter.size.y * inter.size.z
			var smaller := minf(a.box.get_volume(), b.box.get_volume())
			# Objeto apoiado em outro (papel na mesa) cruza só uma lâmina fina.
			if inter.size.x < 0.08 or inter.size.y < 0.08 or inter.size.z < 0.08: continue
			if volume > 0.004 and volume > smaller * 0.25:
				a.issues.append("invade %s `%s`" % [b.asset, game.world.get_path_to(b.node.get_parent())])
				b.issues.append("invade %s `%s`" % [a.asset, game.world.get_path_to(a.node.get_parent())])

func run(target: Node) -> void:
	game = target
	space = game.world.get_world_3d().direct_space_state
	collect()
	for entry in props:
		check_support(entry)
		check_walls(entry)
		check_doors(entry)
	check_overlaps()
	var lines := ["# Auditoria de posicionamento dos assets", "", "Gerado por `--prop-audit`. %d modelos medidos." % props.size(), "", "| Asset | Nó | Posição (base) | Problemas |", "|---|---|---|---|"]
	var flagged := 0
	for entry in props:
		if entry.issues.is_empty(): continue
		flagged += 1
		var box: AABB = entry.box
		var base := Vector3(box.get_center().x, box.position.y, box.get_center().z)
		lines.append("| %s | `%s` | (%.2f, %.2f, %.2f) tam (%.2f, %.2f, %.2f) | %s |" % [entry.asset, game.world.get_path_to(entry.node), base.x, base.y, base.z, box.size.x, box.size.y, box.size.z, "; ".join(entry.issues)])
	lines.append("")
	lines.append("%d de %d com problema." % [flagged, props.size()])
	var file := FileAccess.open("res://../.local/prop-audit.md", FileAccess.WRITE)
	file.store_string("\n".join(lines))
	file.close()
	print("PROP_AUDIT_DONE ", flagged, "/", props.size())
