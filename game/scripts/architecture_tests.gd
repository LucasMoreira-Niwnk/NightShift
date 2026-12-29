extends RefCounted
const Art = preload("res://scripts/art.gd")

const Layout = preload("res://scripts/building_layout.gd")

func run(game: Node, test: Node) -> void:
	var original: Dictionary = game.chapter.serialize_state()
	test.check(game.world.architecture.window_count >= 20, "Facades and stairwells contain real window openings")
	test.check(is_equal_approx(game.world.upper.position.y, 4.2), "Upper storey sits directly above ground floor")
	for id in ["repair_note", "network_patch", "meeting_minutes", "cam04", "cam05"]:
		var point: Vector3 = game.world.objects[id].global_position
		test.check(absf(point.x) < 8 and point.z > -14 and point.z < 10 and point.y > 4.2, "Upper evidence lies within stacked footprint: " + id)
	var space: PhysicsDirectSpaceState3D = game.world.get_world_3d().direct_space_state
	# Regression for daylight slots between the ground ceiling and upper slab.
	for y in [3.3,3.85]:
		var front_seal := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(5,y,12.8),Vector3(5,y,11.5)))
		var side_seal := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(8.8,y,8),Vector3(7.4,y,8)))
		test.check(not front_seal.is_empty() and not side_seal.is_empty(), "Facade plenum closes front and side at " + str(y))
	var corner_joint := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(8.8,2,12.8),Vector3(7.7,2,11.7)))
	test.check(not corner_joint.is_empty(), "Front corner has a joined pier without diagonal daylight slit")
	var canopy_post := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(2.9,3.0,16.0),Vector3(2.9,3.0,15.0)))
	test.check(not canopy_post.is_empty(), "Canopy post reaches underside of slab")
	var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(4, 6, -5), Vector3(4, 3.9, -5)))
	test.check(not floor_hit.is_empty() and absf(floor_hit.position.y - 4.2) < 0.02, "Upper floor has physical support above archive")
	# Regressions for the visible slots around the staircase doorway and slabs.
	for x in [-2.6, -1.0, 1.0, 2.6]:
		for y in [0.5, 1.7, 3.1, 3.8]:
			var jamb := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, y, -16.5), Vector3(x, y, -15.2)))
			test.check(not jamb.is_empty(), "Stair doorway jamb closes former slot: " + str(Vector2(x, y)))
	for y in [2.8, 3.55, 3.95]:
		var lintel := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0, y, -16.5), Vector3(0, y, -15.2)))
		test.check(not lintel.is_empty(), "Ground doorway lintel seals ceiling plenum: " + str(y))
	var upper_lintel := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0, 7, -14.7), Vector3(0, 7, -13.3)))
	test.check(not upper_lintel.is_empty(), "Upper doorway has a solid lintel")
	for z in [-14.05, -13.95, -12.0]:
		test.check(top_surfaces(game.world, Vector3(0, 4.2, z)) == 1, "Landing and upstairs floor meet without coplanar tile overlays: " + str(z))
	var soffit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0, 3.8, -16.7), Vector3(0, 4.3, -16.7)))
	test.check(not soffit.is_empty() and absf(soffit.position.y - 4.04) < 0.01, "Upper landing has a continuous structural soffit")
	var pane_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(7, 1.7, 6.2), Vector3(9, 1.7, 6.2)))
	# Service stair: doorway support, protected landing edges and correctly
	# directed collision ramps. A fall to the ground must not count as descent.
	for x in [-8.3, -8.16, -8.02]:
		var threshold := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 4.8, -9), Vector3(x, 3.8, -9)))
		test.check(not threshold.is_empty() and absf(threshold.position.y - 4.2) < 0.02, "Service landing reaches administration threshold: " + str(x))
	for edge in [[Vector3(-13,2.7,-4),Vector3(-11.5,2.7,-4)], [Vector3(-8.5,4.8,-9),Vector3(-8.5,4.8,-7.5)], [Vector3(-13,2.7,-9),Vector3(-13,2.7,-10.3)]]:
		test.check(not space.intersect_ray(PhysicsRayQueryParameters3D.create(edge[0], edge[1])).is_empty(), "Service landing guard closes drop: " + str(edge[0]))
	for x in [-9.4,-10.4,-11.5]:
		for z in [1.0,-9.0]:
			var height: float = (-9-x)*2.1/2.9 if z > 0 else 2.1+(x+11.9)*2.1/2.9
			var tread := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,height+0.15,z),Vector3(x,height-0.2,z)))
			test.check(not tread.is_empty() and absf(tread.position.y-height)<0.02 and tread.normal.y>0.78, "Door-aligned service flight has continuous ramp support: "+str(Vector2(x,z)))
	for z in [-7.0, -5.0, -3.55, -2.0]:
		test.check(space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-9.7, 0.1, z), Vector3(-9.7, 1.85, z))).is_empty(), "Service ground passage retains capsule headroom: " + str(z))
	test.check(game.world.staircases.service_lights.size() == 3, "Service stair has three mounted directional fixtures")
	for landing in [[Vector3(-8.5,4.25,-9),4.2,-8.2],[Vector3(-13,2.15,1),2.1,1.8]]:
		game.player.position = landing[0]
		game.player.rotation.y = 0
		game.player.velocity = Vector3.ZERO
		Input.action_press("move_back")
		for tick in range(42): await game.get_tree().physics_frame
		Input.action_release("move_back")
		test.check(game.player.position.y>landing[1]-0.1 and game.player.position.z<landing[2], "Service guard physically stops the controller walking off its landing")
	for fixture in game.world.lighting_fixtures:
		test.check(not fixture.glow.is_empty(), "Imported fixture has a controllable diffuser")
		var previous: bool = fixture.source.visible
		fixture.source.visible = false
		fixture.update_state()
		for entry in fixture.glow: test.check(not entry.material.emission_enabled, "Switched-off fixture does not glow")
		fixture.source.visible = previous
		fixture.update_state()
	test.check(not pane_hit.is_empty() and absf(pane_hit.position.x - 8) < 0.03, "Window panes physically close the facade apertures")
	var exterior_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0, 1.7, 17), Vector3(0, 1.7, 23)))
	test.check(exterior_hit.is_empty(), "Former porch end wall no longer blocks exterior exploration")
	game.player.position = Vector3(7, 0.05, 6.2)
	game.player.rotation.y = 0
	game.player.velocity = Vector3.ZERO
	Input.action_press("move_right")
	for tick in range(42): await game.get_tree().physics_frame
	Input.action_release("move_right")
	test.check(game.player.position.x < 7.75 and game.player.position.y > -0.1, "Player cannot walk through facade glass")
	tidy_details(game, test)
	await corrected_plan(game, test, space)
	var legacy: Dictionary = original.duplicate(true)
	legacy.erase("map_revision")
	legacy.position = [-6.6, 4.25, -31.5]
	var file := FileAccess.open(game.chapter.save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	test.check(game.chapter.load_game(), "Old map checkpoint can be loaded")
	test.check(game.player.position.distance_to(Layout.upper_point(Vector3(-6.6, 4.25, -31.5))) < 0.01, "Legacy checkpoint is relocated to its corresponding upstairs room")
	file = FileAccess.open(game.chapter.save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(original))
	file.close()
	test.check(game.chapter.load_game(), "Current architecture checkpoint restores unchanged")
	test.check(game.player.position.distance_to(Vector3(original.position[0], original.position[1], original.position[2])) < 0.01, "Current checkpoint is not transformed a second time")
	if test.failures == 0: print("ARCHITECTURE_TEST_OK: stacked floors, facade glass, exterior access, checkpoint migration")

# Imagem dentro do vidro da TV, batente fora da parede e luminaria fora da janela.
func tidy_details(game: Node, test: Node) -> void:
	var glasses: Array = game.computer.find_children("*", "MeshInstance3D", true, false).filter(func(m): return str(m.name) == "Glass")
	test.check(glasses.size() == 4, "Every surveillance TV has its picture on the glass")
	for glass in glasses:
		var body: AABB = glass.get_parent().get_aabb()
		test.check(glass.mesh.get_faces().size() == 486 and body.grow(0.002).encloses(glass.get_aabb()), "Picture is cut from the TV glass and stays inside its body")
	var door: Node3D = game.world.doors.research_portal
	var frame: Array = door.find_children("*", "MeshInstance3D", true, false).filter(func(m): return str(m.name).begins_with("Frame"))
	test.check(frame.size() >= 3, "Third-floor door frame parts found")
	for part in frame:
		test.check((part.global_transform * part.get_aabb()).end.x < -8.09, "Third-floor door frame stays out of the building wall")
	var panes: Array = game.world.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.mesh != null and m.material_override is ShaderMaterial and m.material_override.shader == game.world.architecture.glass.shader)
	test.check(panes.size() >= 20, "Window panes found")
	for fixture in game.world.lighting_fixtures:
		if fixture.get("wall_mount") != true: continue
		for lamp in fixture.find_children("*", "MeshInstance3D", true, false):
			var box: AABB = (lamp.global_transform * lamp.get_aabb()).grow(0.12)
			test.check(not panes.any(func(p): return box.intersects(p.global_transform * p.get_aabb())), "Wall lamp is not hung over a window: " + str(box.get_center()))
	desk_objects(game, test)

# O que está na mesa olha para quem senta, que é o lado das gavetas (+z do modelo).
# A luminária é o contrário: no arquivo dela a cúpula aponta para -z.
func desk_objects(game: Node, test: Node) -> void:
	var placed: Array = game.world.find_children("*", "Node3D", true, false).filter(func(n): return not n.scene_file_path.is_empty())
	placed.append_array(game.computer.find_children("*", "Node3D", true, false).filter(func(n): return not n.scene_file_path.is_empty()))
	var checked := 0
	for desk in placed.filter(func(n): return "metal_office_desk" in n.scene_file_path):
		var top: AABB = Art.mesh_bounds(desk, desk.get_parent().global_transform)
		for prop in placed:
			var asset: String = prop.scene_file_path.get_file()
			var turn := -1.0 if asset.begins_with("desk_lamp") else 1.0
			if turn > 0 and not ["office_phone.glb", "crt_monitor.glb", "vintage_radio_transceiver_1k.gltf", "office_printer.glb"].has(asset): continue
			var box: AABB = Art.mesh_bounds(prop, prop.get_parent().global_transform)
			var center := box.get_center()
			if absf(box.position.y - top.end.y) > 0.1 or not top.has_point(Vector3(center.x, top.get_center().y, center.z)): continue
			checked += 1
			test.check(desk.global_transform.basis.z.normalized().dot(prop.global_transform.basis.z.normalized()) * turn > 0.7, "Desk object faces the seat: %s at %s" % [asset, center])
	test.check(checked >= 20, "Desk objects found: %d" % checked)

# Correções do mapa de 12/2026: salas que não tinham porta, sentido de abertura,
# janela da copa e recuo da saída de emergência.
func corrected_plan(game: Node, test: Node, space: PhysicsDirectSpaceState3D) -> void:
	var world: Node = game.world
	for id in ["restrooms", "restrooms_upper", "patio"]:
		world.doors[id].interact()
		test.check(not world.doors[id].is_open, "Closed-off door stays locked: " + id)
	for id in ["security", "stores", "technical", "administration", "it", "management"]:
		var door: Node3D = world.doors[id]
		var open_leaf: Vector3 = door.to_global(Vector3(-0.75, 1.2, 0.75))
		test.check(open_leaf.x < door.global_position.x - 0.5, "Door opens into its room, not the corridor: " + id)
	test.check(world.is_outdoors(Vector3(5, 1, -13.2)) and not world.is_outdoors(Vector3(5, 1, -11)) and not world.is_outdoors(Vector3(0, 1, -13.2)), "Emergency recess is outside; restrooms and corridor are not")
	test.check(space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(5, 1.5, -17), Vector3(5, 1.5, -12.6))).is_empty(), "Emergency recess opens to the rear yard")
	test.check(not space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(4, 1.2, -13.4), Vector3(0, 1.2, -13.4))).is_empty(), "Emergency exit remains a solid wall")
	for id in ["lab", "profiles", "servers", "rh", "hist_archive"]:
		var door: Node3D = world.doors[id]
		test.check(door.to_global(Vector3(-0.75, 1.2, 0.75)).x < door.global_position.x - 0.5, "Sector door opens into its room: " + id)
	test.check(space.intersect_ray(PhysicsRayQueryParameters3D.create(world.objects.meeting_terminal.global_position, world.objects.meeting_terminal.global_position + Vector3.DOWN * 0.3, 4294967295, [world.objects.meeting_terminal.get_rid()])).size() > 0, "Meeting projector rests on the table")
	var pantry := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(7, 1.7, 1.4), Vector3(9, 1.7, 1.4)))
	test.check(not pantry.is_empty() and absf(pantry.position.x - 8) < 0.03, "Pantry window has glass in the outer wall")
	world.doors.management.restore_open(true)
	game.player.position = Vector3(-0.4, 4.25, 8.5)
	game.player.rotation.y = PI / 2
	game.player.velocity = Vector3.ZERO
	Input.action_press("move_forward")
	for tick in range(70): await game.get_tree().physics_frame
	Input.action_release("move_forward")
	test.check(game.player.position.x < -2.3 and game.player.position.y > 4.1, "Management office can be entered from the corridor")
	world.doors.management.restore_open(false)
	await street(game, test)
	await canteiros(game, test)
	lua(game, test)

# A rua tem asfalto próprio, a calçada a separa do pátio, e se atravessa a pé dos
# dois jeitos: subindo o meio-fio e pela entrada dos carros.
func street(game: Node, test: Object) -> void:
	var Rua = preload("res://scripts/rua.gd")
	var pista: MeshInstance3D = Rua.leito(game.world)
	test.check(pista != null and pista.material_override is ShaderMaterial and pista.material_override.get_shader_parameter("rua") == true, "Street has its own asphalt")
	test.check(game.world.architecture.has_node("Rua/Calcada"), "Sidewalk separates the street from the staff yard")
	var before: Vector3 = game.player.position
	game.player.rotation.y = 0
	for x in [-6.0, 3.5]:
		game.player.position = Vector3(x, 0.02, 27.6)
		game.player.velocity = Vector3.ZERO
		var highest := -1.0
		for step in [["move_back", 34.0], ["move_forward", 28.0]]:
			Input.action_press(step[0])
			for tick in range(150):
				await game.get_tree().physics_frame
				highest = maxf(highest, game.player.position.y)
				if absf(game.player.position.z - step[1]) < 0.1: break
			Input.action_release(step[0])
			test.check(absf(game.player.position.z - step[1]) < 0.2, "Player walks across the sidewalk at x " + str(x) + ": " + step[0])
		test.check(highest > 0.03 if x < 0 else highest < 0.03, "Curb is raised except at the car entrance: x " + str(x))
	game.player.velocity = Vector3.ZERO
	game.player.position = before

# Cada mato tem a sua quebra e cada árvore o seu canteiro; o jogador esbarra na
# guia, não fica preso e dá a volta pelo lado da grade.
# A lua fica de onde vem a luz dela e o pátio a vê sem nada na frente.
func lua(game: Node, test: Object) -> void:
	var luz: Node3D = game.world.find_children("*", "DirectionalLight3D", true, false)[0]
	var direcao: Vector3 = game.get_node("Lua").material_override.get_shader_parameter("direcao")
	test.check(direcao.dot(luz.global_transform.basis.z.normalized()) > 0.999, "Moon sits where its light comes from")
	var olho := Vector3(0, 1.7, 25)
	test.check(game.world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(olho, olho + direcao * 60.0)).is_empty(), "Moon is visible from the yard")

func canteiros(game: Node, test: Object) -> void:
	var Canteiros = preload("res://scripts/canteiros.gd")
	var raiz: Node3D = game.world.architecture.get_node("canteiros")
	var achadas: Dictionary = Canteiros.plantas(game.world)
	var quebras: Array = raiz.get_children().filter(func(no): return no is MeshInstance3D)
	var vasos: Array = raiz.get_children().filter(func(no): return no.has_node("Terra"))
	test.check(achadas.matos.size() > 30 and quebras.size() == achadas.matos.size(), "Every weed has its own asphalt break: %d of %d" % [quebras.size(), achadas.matos.size()])
	test.check(achadas.arvores.size() == 8 and vasos.size() == 8, "Every tree has its own planter")
	for mato in achadas.matos:
		var embaixo: Array = quebras.filter(func(no): return Vector2(no.position.x - mato.global_position.x, no.position.z - mato.global_position.z).length() < 0.02)
		test.check(embaixo.size() == 1, "Weed grows from the middle of its break: " + str(mato.global_position))
		if embaixo.size() == 1: test.check(absf(preload("res://scripts/escala/formas.gd").caixa_de(mato).position.y - embaixo[0].position.y) < 0.03, "Weed touches the soil: " + str(mato.global_position))
	for i in quebras.size():
		for j in i:
			var longe: float = quebras[i].position.distance_to(quebras[j].position)
			test.check(longe > (quebras[i].mesh.size.x + quebras[j].mesh.size.x) / 2, "Breaks do not overlap: " + str(quebras[i].position))
	var space: PhysicsDirectSpaceState3D = game.world.get_world_3d().direct_space_state
	var antes: Vector3 = game.player.position
	game.player.rotation.y = 0
	for vaso in vasos:
		var centro: Vector3 = vaso.global_position
		var caixa := BoxShape3D.new()
		caixa.size = Vector3(Canteiros.LADO, 1.0, Canteiros.LADO)
		var busca := PhysicsShapeQueryParameters3D.new()
		busca.shape = caixa
		busca.transform.origin = centro + Vector3.UP * 0.6
		var batidas: Array = space.intersect_shape(busca).filter(func(b): return not vaso.is_ancestor_of(b.collider) and b.collider != game.player)
		test.check(batidas.is_empty(), "Planter is clear of cars, walls and fence: " + str(centro))
	var perto: Vector3 = vasos.filter(func(v): return v.global_position.x > 0 and v.global_position.z > 20)[0].global_position
	var beira: float = Canteiros.LADO / 2 + 0.3
	for passo in [[Vector3(0, 0.02, -2.2), "move_back", 60], [Vector3(0, 0.02, 2.2), "move_forward", 60]]:
		game.player.position = perto + passo[0]
		game.player.velocity = Vector3.ZERO
		Input.action_press(passo[1])
		for tick in passo[2]: await game.get_tree().physics_frame
		Input.action_release(passo[1])
		# O pé da cápsula é redondo: na altura da guia ele entra uns 5 cm.
		var sobra: float = absf(game.player.position.z - perto.z)
		test.check(sobra > beira - 0.08 and sobra < beira + 0.1 and game.player.position.y < 0.05, "Curb stops the player: %.2f" % sobra)
		# Solta e recua: a guia não segura ninguém.
		var volta: String = "move_forward" if passo[1] == "move_back" else "move_back"
		Input.action_press(volta)
		for tick in 30: await game.get_tree().physics_frame
		Input.action_release(volta)
		test.check(absf(game.player.position.z - perto.z) > sobra + 0.4, "Player walks away from the curb")
	# Entre o canteiro e a grade passa gente.
	game.player.position = perto + Vector3(1.7, 0.02, -2.0)
	Input.action_press("move_back")
	for tick in 150:
		await game.get_tree().physics_frame
		if game.player.position.z > perto.z + 1.8: break
	Input.action_release("move_back")
	test.check(game.player.position.z > perto.z + 1.7, "Player walks between planter and fence")
	game.player.velocity = Vector3.ZERO
	game.player.position = antes

func top_surfaces(world: Node3D, point: Vector3) -> int:
	var count := 0
	for mesh in world.find_children("*", "MeshInstance3D", true, false):
		if not mesh.mesh is BoxMesh or not mesh.visible: continue
		var bounds: AABB = mesh.global_transform * mesh.get_aabb()
		if absf(bounds.end.y - point.y) < 0.002 and point.x > bounds.position.x and point.x < bounds.end.x and point.z > bounds.position.z and point.z < bounds.end.z:
			count += 1
	return count
