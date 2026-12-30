extends RefCounted
# Capítulos 3–5 e finais: estrutura dos setores (piso, alcance, escadas
# percorridas pelo controlador real) e progressão completa por eventos,
# com posições controladas como em chapter_two_tests.gd.
const Research = preload("res://scripts/research_floor.gd")
const Basement = preload("res://scripts/basement.gd")
const Data = preload("res://scripts/late_data.gd")
var game: Node
var test: Node

func wait(seconds: float) -> void:
	await game.get_tree().create_timer(seconds).timeout

# Sem render loop, quadros de física e de processo não andam juntos: espera os dois.
func frames(count: int = 2) -> void:
	for index in range(count):
		await game.get_tree().physics_frame
		await game.get_tree().process_frame

func check(condition: bool, message: String) -> void:
	test.check(condition, message)
	if not condition: print("LATE_STATE stage=", game.chapter.stage, " pos=", game.player.global_position, " modal=", game.ui.modal, " controls=", game.player.controls_enabled, " zone=", game.chapter.late.zone(game.player.global_position))

# Caminha com o controlador real até a coordenada local (eixo do movimento),
# falhando se travar ou se houver queda livre.
func walk_to(action: String, coordinate: float, origin: Vector3, label: String) -> void:
	game.player.rotation.y = 0
	game.player.velocity = Vector3.ZERO
	var along_x := action in ["move_left", "move_right"]
	var direction := -1.0 if action in ["move_left", "move_forward"] else 1.0
	var last_y: float = game.player.global_position.y
	var largest_drop := 0.0
	var arrived := false
	for tick in range(360):
		Input.action_press(action)
		await game.get_tree().physics_frame
		largest_drop = maxf(largest_drop, last_y - game.player.global_position.y)
		last_y = game.player.global_position.y
		var local: Vector3 = game.player.global_position - origin
		var actual: float = local.x if along_x else local.z
		if (coordinate - actual) * direction < 0.04:
			arrived = true
			break
	Input.action_release(action)
	game.player.velocity = Vector3.ZERO
	check(arrived, "Controller reaches waypoint: " + label)
	if not arrived: print("WALK_DEBUG controls=", game.player.controls_enabled, " modal=", game.ui.modal, " paused=", game.get_tree().paused, " travelling=", game.chapter.late.travelling, " computer=", game.computer.active, " ending=", game.ui.ending)
	check(largest_drop < 0.12, "Controller follows the stair without free fall: " + label)
	print("LATE_ROUTE ", label, " ", game.player.global_position - origin)

func has_floor(point: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.9, point - Vector3.UP * 0.6)
	query.exclude = [game.player.get_rid()]
	return not game.world.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func reach(id: String, stand: Vector3, height: float = 0.0) -> void:
	await test.reachable(id, stand, height)

# Portas não ficam em world.objects: mira no centro da folha.
func reach_door(id: String, stand: Vector3) -> void:
	var door: Node3D = game.world.doors[id]
	game.player.global_position = stand
	game.player.velocity = Vector3.ZERO
	await game.get_tree().physics_frame
	game.player.camera.look_at(door.global_position + Vector3.UP * 1.25)
	game.player.ray.force_raycast_update()
	check(game.player.interaction_target() == door, "Ray can reach door " + id)

func use(id: String) -> void:
	game.chapter.interact(id)

func run() -> void:
	var chapter: Node = game.chapter
	var late: RefCounted = chapter.late
	check(late.prepared, "Late chapter controller is installed")
	await structure(late)
	await chapter_three(chapter, late)
	await chapter_four(chapter, late)
	await chapter_five(chapter, late)
	await finales(chapter, late)

# ------------------------------------------------------------ estrutura
func structure(late: RefCounted) -> void:
	var r: Vector3 = Research.RESEARCH
	var b: Vector3 = Basement.BASE
	var floors := {
		"research arrival": Research.ARRIVAL, "research vestibule": Research.VESTIBULE, "research corridor": r + Vector3(0, 0.05, -6),
		"HR": r + Vector3(-4, 0.05, 2), "historical archive": r + Vector3(-4, 0.05, -11), "observation": r + Vector3(6.5, 0.05, 3.5),
		"equipment": r + Vector3(5, 0.05, -8.5), "loop start": Research.LOOP_START, "loop far half": Research.LOOP + Vector3(0, 0.05, -20),
		"fake reception": Research.FAKE_ARRIVAL, "basement top": Basement.ARRIVAL, "basement middle landing": b + Vector3(0, 4.25, 9.0),
		"basement south landing": b + Vector3(0, 2.15, 17), "basement bottom": Basement.BOTTOM, "containment corridor": b + Vector3(0, 0.05, -8),
		"lab": b + Vector3(-5, 0.05, 4.5), "profiles": b + Vector3(-5, 0.05, -4.5), "servers": b + Vector3(-5, 0.05, -15),
		"control": Basement.CONTROL_POINT, "maintenance": b + Vector3(5, 0.05, -15), "core": b + Vector3(0, 0.05, -24),
		"simulation": Basement.SIM_ARRIVAL, "white room": Basement.WHITE_ARRIVAL,
		"service gallery": Vector3(-13.0, 2.15, -8.9), "extra half landing": Vector3(-13.0, 6.35, -1.0), "basement door": Vector3(-9.4, 0.05, -4.0),
	}
	for label in floors:
		check(has_floor(floors[label]), "Sector point has supporting floor: " + label)
	check(not game.world.is_outdoors(r) and not game.world.is_outdoors(b), "Sectors count as interior for rain and steps")
	check(game.world.camera_mounts.size() == 5 and late.research.mounts.size() == 2 and late.basement.mounts.size() == 2, "Sector lenses mounted apart from the five building cameras")
	check(not late.research.portal_panel.visible and not game.world.doors.research_portal.visible, "Unregistered floor portal hidden before chapter three")
	check(late.research.portal_wall.visible and late.research.portal_body.collision_layer == 1, "Before chapter three there is only wall at the unregistered door")
	# Empilhado: as salas do 3º cabem na planta do 2º, com laje entre os dois.
	for corner in [Vector3(-7.5, 0, -13.5), Vector3(7.5, 0, 7.5), Vector3(7.5, 0, -13.5), Vector3(-7.5, 0, 7.5)]:
		check(has_floor(r + corner + Vector3(0, 0.05, 0)) and has_floor(Vector3(corner.x, 4.25, corner.z)), "Third floor sits right over the second: " + str(corner))
	var layout := preload("res://scripts/building_layout.gd")
	check(late.in_research(layout.research_point(Vector3(160, 0.05, -6))) and late.in_shaft(layout.research_point(Vector3(160, -2.75, 15.6))), "Checkpoints from the old sector land on the stacked floor")
	check(layout.research_point(Vector3(160, 0.05, -101)) == Vector3(160, 0.05, -101) and layout.research_point(Vector3(-6.5, 0.05, 0.6)) == Vector3(-6.5, 0.05, 0.6), "Other checkpoints are left alone")
	check(game.world.doors.basement_portal.visible, "Basement door is present (locked) since chapter one")
	# Luzes de emergência e salas simuladas não entram no apagão do prédio.
	for entry in game.world.building_lights:
		check(not game.world.emergency_root.is_ancestor_of(entry.light), "Independent lights stay outside the mains registry")

# ------------------------------------------------------------ capítulo 3
func chapter_three(chapter: Node, late: RefCounted) -> void:
	var r: Vector3 = Research.RESEARCH
	late.three.begin()
	check(chapter.stage == 19 and not game.ui.ending, "Chapter two ending continues into chapter three")
	check(not late.available_cameras().has(5), "CAM-06 unavailable before the audit")
	await leave_shaft_early(late)
	await basement_debug(late)
	late.portal("basement_portal")
	check(not late.in_basement(game.player.global_position), "Basement stays locked in chapter three")
	game.computer.interact()
	await wait(3.4)
	check(chapter.has_flag("C3_S1_MATCH_TICK"), "Profile correspondence ticks 68 → 69 while looking at the terminal")
	var actions: Array = late.terminal_actions()
	check(actions.size() == 1, "Terminal offers Henrique's profile after the tick")
	actions[0][1].call()
	test.dismiss()
	check(chapter.stage == 20 and chapter.documents.has("c3_profile"), "Profile read authorizes the research audit")
	game.computer.select_camera(5)
	check(game.computer.selected == 5, "CAM-06 selectable after the audit")
	var lens: Marker3D = late.research.mounts[0].get_node("Lens")
	check(game.computer.security_camera.global_position.distance_to(lens.global_position) < 0.001, "CAM-06 feed matches its physical lens")
	game.computer.select_camera(8)
	check(game.computer.selected == 5, "CAM-00 does not exist yet")
	game.computer.close()
	check(late.research.portal_panel.visible and not late.research.portal_wall.visible, "The unregistered door replaces the wall on the upper service landing")
	await reach_door("research_portal", Vector3(-8.96, 4.25, -9.1))
	game.player.interaction_target().interact()
	await wait(0.45)
	await climb(late, r)
	check(late.zone(game.player.global_position) == "3º / CORREDOR DE PESQUISA", "Zone label names the research corridor")
	# Puzzle 1
	await reach("folder_017", r + Vector3(-5.28, 0.05, -0.3))
	for index in range(3): use("folder_117")
	check(chapter.stage == 20 and late.count("c3_folder_errors") == 3, "Wrong folders are returned without penalty")
	check("uniforme" in late.objective(), "Three wrong folders add the uniform hint")
	use("folder_017")
	test.dismiss()
	check(chapter.stage == 21 and chapter.documents.has("c3_henrique_file"), "Folder 017 is Henrique's file")
	# Puzzle 2
	await reach("dvr_terminal", r + Vector3(-4.6, 0.05, -7.2))
	game.player.interaction_target().interact()
	check(game.ui.modal and late.panels.dvr_open, "DVR terminal opens the reconstruction panel")
	late.panels.play("h2006_a")
	check(game.computer.recording.active and game.computer.recording.camera.position.distance_to(game.computer.camera_positions[6]) < 0.001, "File A plays from CAM-07")
	await frames(2)
	await test.capture("chapter3-dvr")
	var live_lock: Color = late.research.lock_light.material_override.albedo_color
	late.panels.play("h2006_c")
	game.computer.recording.seek(6.0)
	check(late.research.lock_light.material_override.albedo_color == live_lock, "Recorded lock light never changes the live lock")
	var wrong := [["h2006_a", "h2006_b", "h2006_c"], ["h2006_a", "h2006_c", "h2006_b"], ["h2006_b", "h2006_a", "h2006_c"], ["h2006_c", "h2006_a", "h2006_b"], ["h2006_c", "h2006_b", "h2006_a"]]
	for order in wrong: check(not late.three.check_sequence(order), "Inconsistent order rejected: " + str(order))
	check("porta tinha que abrir" in game.ui.subtitle.text, "Third wrong order gives Daniel's hint")
	check(late.three.check_sequence(["h2006_b", "h2006_c", "h2006_a"]), "B → C → A reconstructs the night")
	late.panels.play("h2006_d")
	game.computer.recording.seek(7.95)
	await wait(0.3)
	check(chapter.stage == 22 and chapter.has_flag("C3_S3_DOUBLE_SEEN"), "File D seen to the end opens the observation room")
	test.dismiss()
	await frames(2)
	check(not game.computer.recording.active, "Closing the DVR stops the 2006 reconstruction")
	# Cena 4
	game.player.global_position = r + Vector3(3.0, 0.05, 3.6)
	await frames(3)
	check(chapter.has_flag("C3_S4_AUDIO"), "Microcassette plays on entering observation")
	test.dismiss()
	await reach("test_sheet", r + Vector3(3.8, 0.05, 2.0))
	game.player.interaction_target().interact()
	test.dismiss()
	game.player.camera.look_at(late.research.glass.global_position)
	await frames(3)
	check(chapter.has_flag("scare_c3_observer_done") and game.world.figure.visible, "Observer appears behind the glass")
	await wait(2.7)
	check(not game.world.figure.visible, "Observer disappears after the light failure")
	check(game.world.doors.equipment.access.call(), "Equipment door is unlocked")
	await reach("equipment_floor", r + Vector3(4.6, 0.05, -5.6))
	game.player.interaction_target().interact()
	test.dismiss()
	check(chapter.stage == 23, "Dust without footprints starts test 14")
	# Puzzle 3
	for index in range(4): late.three.answer_test(index % 2)
	check(chapter.stage == 23 and late.research.cable_hint.light_energy > 0.0, "Terminal answers never solve test 14; fallback highlights the cable")
	await reach("test_switch", r + Vector3(6.4, 0.05, 1.3))
	game.player.interaction_target().interact()
	check(chapter.stage == 24 and chapter.has_flag("C3_S5_TEST_BROKEN"), "Switching off the equipment interrupts test 14")
	use("test_drawer")
	test.dismiss()
	check(chapter.has_flag("henrique_tape") and chapter.documents.has("c3_tape"), "Henrique's tape enters bag and journal")
	var bag: Array = preload("res://scripts/inventory.gd").entries(chapter)
	check(bag.any(func(item): return item[0] == "henrique_tape"), "Tape appears as a key item in the bag")
	# Cena 6: ignorar e atender
	var before_phone: Dictionary = chapter.serialize_state()
	late.three.phone_time = 26.0
	await frames(3)
	check(chapter.has_flag("c3_phone_resolved") and not chapter.has_flag("answered_000"), "Ignoring ramal 000 is recorded")
	await wait(2.6)
	check(chapter.stage == 25 and chapter.has_flag("C3_S6_WHISPER"), "Answering machine still triggers the whisper")
	restore(before_phone)
	check(chapter.stage == 24 and not chapter.has_flag("c3_phone_resolved"), "Checkpoint restores the ringing phone")
	await reach("hist_phone", r + Vector3(-2.9, 0.05, -11.2))
	game.player.interaction_target().interact()
	test.dismiss()
	await wait(1.3)
	check(chapter.stage == 25 and chapter.has_flag("answered_000"), "Answering ramal 000 records rule breaking and whispers")
	# Cena 7: corredor repetido
	game.world.doors.research_gate.restore_open(true)
	game.player.global_position = r + Vector3(0, 0.05, -8.0)
	await wait(0.6)
	check(not game.world.doors.research_gate.is_open, "The badge door never stays open as a way around the loop")
	game.player.global_position = r + Vector3(-6.6, 0.05, -4.1)
	game.world.doors.research_gate.interact()
	await frames(4)
	check(late.in_loop(game.player.global_position), "Leaving research at 02h44 enters the repeated corridor")
	late.three.side_exit()
	check(chapter.stage == 25, "Side door is padlocked on the first pass")
	await wraps(1, late)
	check(late.research.loop_clocks[0].displayed_time == "02:17", "First pass stops the clock at 02h17")
	check(chapter.save_game() and chapter.load_game(), "Checkpoint inside the loop loads")
	check(late.in_research(game.player.global_position) and late.count("loop_pass") == 0, "Loading inside the loop resumes before it with the counter reset")
	game.world.doors.research_gate.interact()
	await frames(4)
	await wraps(3, late)
	check(not late.research.loop_photos[0].visible and late.research.loop_plates[0].text == "D. REIS", "Photos vanish and plates read D. REIS")
	await test.capture("chapter3-loop")
	await wraps(1, late)
	await wait(3.4)
	check(late.three.loop_dark == 4 and late.research.loop_lights.all(func(lamp): return not lamp.visible), "Loop lamps die one by one towards the player")
	await wait(1.4)
	check(chapter.has_flag("C3_S7_LOOP_FIGURE") and not game.world.figure.visible and late.research.loop_lights.all(func(lamp): return lamp.visible), "The light returns to an empty corridor")
	await reach("loop_side", Research.LOOP + Vector3(0, 0.05, -7))
	game.player.interaction_target().interact()
	await frames(4)
	check(chapter.stage == 26 and game.world.staircases.is_service(game.player.global_position), "Unlocked side door leaves the loop to the service stair")
	check(not late.in_loop(game.player.global_position), "Loop is never recreated after the exit")
	# Cena 8
	game.player.global_position = Vector3(-6.5, 0.05, 0.6)
	await frames(2)
	game.computer.interact()
	actions = late.terminal_actions()
	check(actions.size() == 1, "New CAM-07 record waits in the terminal")
	actions[0][1].call()
	await frames(2)
	check(game.computer.recording.active and game.computer.console.nested_frames[0].visible, "Infinite recording nests the feed inside itself")
	await test.capture("chapter3-infinite")
	game.computer.recording.seek(8.99)
	await wait(1.2)
	check(chapter.stage == 27 and game.ui.ending and game.world.clocks[0].displayed_time == "03:00", "Chapter three concludes at 03h00")
	var value: int = late.correspondence()
	check(value >= 64 and value <= 79, "Correspondence stays within 64–79")
	await test.capture("chapter3-ending")

# Entrou no lance extra antes da hora (F4): sai a pé para o 2º andar.
func leave_shaft_early(late: RefCounted) -> void:
	var o := Vector3.ZERO
	var before: Vector3 = game.player.global_position
	check(late.research.portal_wall.visible, "At stage 19 the landing still shows only wall")
	game.player.global_position = Vector3(-8.96, 4.25, -5.0)
	await frames(3)
	check(late.research.portal_panel.visible and not late.research.portal_wall.visible, "Whoever is inside the extra flight always gets a door out")
	var culling: Node = game.world.light_culling
	# A medida certa sai no quadro 30; so com --late-only o teste chega antes.
	while culling.ticks <= culling.REFRESH_AT[0]: await frames(1)
	for index in culling.lamps.size():
		if culling.lamps[index].global_position.distance_to(Vector3(-8.75, 8.04, -4.6)) < 0.1:
			check(culling.volumes[index].position.y < 4.3, "The lamp over the strip is measured down to the floor, so it stays lit by the door")
	var gate: Node3D = game.world.doors.research_gate
	check(gate.to_local(gate.out_of_wall(gate.to_global(Vector3(0.6, 0, 0.2)))).is_equal_approx(Vector3(0, 0, 0.2)), "A save beside the old jamb wakes up in the doorway, not in the wall")
	await reach_door("research_portal", Vector3(-8.96, 4.25, -6.3))
	game.world.doors.research_portal.interact()
	await wait(0.45)
	await walk_to("move_forward", -9.0, o, "out of the extra flight before the audit")
	var upper: Node3D = game.world.doors.service_upper
	var was_open: bool = upper.is_open
	if not was_open:
		await reach_door("service_upper", game.player.global_position)
		upper.interact()
		await wait(0.45)
	await walk_to("move_right", -6.5, o, "from the service landing into the second floor")
	check(absf(game.player.global_position.y - 4.2) < 0.15, "The landing leads straight into the second floor")
	upper.restore_open(was_open)
	game.world.doors.research_portal.restore_open(false)
	game.player.global_position = before
	late.apply_world()
	check(late.research.portal_wall.visible and game.world.doors.research_portal.collision_layer == 0, "Back in the story the landing is plain wall again")

# Sem F4 a porta do subsolo só avisa; com F4 ela entra e volta, sem destrancar nada.
func basement_debug(late: RefCounted) -> void:
	var before: Vector3 = game.player.global_position
	var portal: Node = game.world.doors.basement_portal
	check(not late.flag("subsolo_unlocked"), "The basement is still locked in the story at this point")
	portal.interact()
	await wait(0.2)
	check(not late.in_basement(game.player.global_position), "Without F4 the basement door stays shut")
	game.get_tree().set_meta("debug_free_roam", true)
	portal.interact()
	await wait(0.4)
	check(late.in_basement(game.player.global_position), "F4 opens the basement door")
	check(late.basement.root_base.is_visible_in_tree(), "The basement is visible when reached through F4")
	game.world.doors.basement_return.interact()
	await wait(0.4)
	check(not late.in_basement(game.player.global_position), "The basement door leads back to the ground floor")
	game.get_tree().remove_meta("debug_free_roam")
	check(not late.flag("subsolo_unlocked"), "F4 does not unlock the basement in the story")
	game.player.global_position = before

# Do patamar do 2º andar ao corredor de pesquisa, a pé, sem teletransporte.
func climb(late: RefCounted, r: Vector3) -> void:
	var o := Vector3.ZERO
	await walk_to("move_back", -6.0, o, "through the unregistered door")
	check(late.in_shaft(game.player.global_position), "The door opens straight into the extra flight")
	await walk_to("move_back", 1.6, o, "strip to the extra flight")
	await walk_to("move_left", -13.0, o, "extra flight, first half")
	check(absf(game.player.global_position.y - 6.3) < 0.15, "First half reaches the closed half landing")
	await walk_to("move_forward", -4.1, o, "half landing")
	await walk_to("move_right", -8.8, o, "extra flight, second half")
	check(absf(game.player.global_position.y - r.y) < 0.15, "Extra flight climbs continuously to the research landing")
	await reach_door("research_gate", Vector3(-9.3, game.player.global_position.y, -4.1))
	game.player.interaction_target().interact()
	await wait(0.45)
	await walk_to("move_right", 0.0, o, "through research gate and passage")

# De volta: do corredor à segurança pela mesma escada, com as portas abertas.
func descend() -> void:
	var o := Vector3.ZERO
	game.player.global_position = Research.RESEARCH + Vector3(0, 0.05, -4.1)
	for id in ["research_gate", "research_portal"]: game.world.doors[id].restore_open(true)
	await walk_to("move_left", -13.0, o, "containment: down to the half landing")
	await walk_to("move_back", 1.66, o, "containment: across the half landing")
	# Entre a ponta do corrimão (x -9,18) e o batente da porta (x -8,46).
	await walk_to("move_right", -8.82, o, "containment: down to the second floor")
	await walk_to("move_forward", -9.0, o, "containment: out of the unregistered door")
	await walk_to("move_left", -13.0, o, "containment: down to the gallery")
	await walk_to("move_back", 1.0, o, "containment: along the gallery")
	await walk_to("move_right", -8.7, o, "containment: down to the ground")

func wraps(count: int, late: RefCounted) -> void:
	for index in range(count):
		var point: Vector3 = game.player.global_position
		game.player.global_position = Vector3(0.0 + Research.LOOP.x, point.y, Research.LOOP.z - Research.LOOP_LENGTH - 0.6)
		await step_through(late)

func step_through(late: RefCounted) -> void:
	var before: int = late.count("loop_pass")
	game.player.rotation.y = 0
	for tick in range(40):
		Input.action_press("move_forward")
		await game.get_tree().physics_frame
		if late.count("loop_pass") > before: break
	Input.action_release("move_forward")
	var local: Vector3 = game.player.global_position - Research.LOOP
	check(late.count("loop_pass") == before + 1 and late.in_loop(game.player.global_position), "Crossing the seam wraps without leaving the corridor")
	check(local.z < -0.7 and local.z > -1.6 and absf(local.y) < 0.2, "Wrapped player lands clear of the back door")

# ------------------------------------------------------------ capítulo 4
func chapter_four(chapter: Node, late: RefCounted) -> void:
	var r: Vector3 = Research.RESEARCH
	late.four.begin()
	check(chapter.stage == 28 and not game.ui.ending, "Chapter three ending continues into chapter four")
	game.computer.interact()
	check(game.ui.modal and chapter.documents.has("c4_protocol"), "Terminal forces revision 020")
	check(("conformidade" in late.four.protocol_text()) == chapter.has_flag("answered_000"), "Revision 020 remembers ramal 000")
	test.dismiss()
	game.computer.close()
	await wait(1.0)
	check(chapter.stage == 29, "Radio exchange leads to the evacuation order")
	check(game.computer.console.late_row != null, "Console exposes contextual late-chapter actions")
	var before: Dictionary = chapter.serialize_state()
	# obey
	late.four.decide("open")
	await frames(4)
	check(chapter.flags.get("exit_door_choice") == "obey" and chapter.stage == 30 and game.player.global_position.z > 2.5, "Opening without looking is obedience and loops the corridor")
	restore(before)
	# resist
	late.four.decide("hold")
	check(chapter.flags.get("exit_door_choice") == "resist" and late.visor_figure.visible, "Keeping it closed is resistance; CAM-02 shows Daniel outside")
	game.computer.interact()
	game.computer.select_camera(1)
	game.computer.select_camera(2)
	check(not late.visor_figure.visible, "Outside Daniel vanishes after switching cameras")
	game.computer.close()
	restore(before)
	# investigate
	game.computer.interact()
	game.computer.select_camera(1)
	game.computer.toggle_zoom()
	game.computer.toggle_zoom()
	game.computer.close()
	use("report")
	test.dismiss()
	check(chapter.has_flag("c4_cam02_zoom") and chapter.has_flag("c4_report_read"), "Zoom on CAM-02 visor and containment report are tracked")
	late.four.decide("open")
	await frames(4)
	check(chapter.flags.get("exit_door_choice") == "investigate" and late.wall_note.visible, "Looking first is investigation; Henrique's note appears")
	check(chapter.save_game() and chapter.load_game() and chapter.flags.get("exit_door_choice") == "investigate", "Door decision persists")
	# CAM-00
	check(late.available_cameras().has(8), "CAM-00 appears in the CCTV list")
	game.player.global_position = Vector3(-6.5, 0.05, 0.6)
	game.player.rotation.y = 0
	game.computer.interact()
	game.computer.select_camera(8)
	await test.capture("chapter4-cam00")
	game.computer.close()
	game.player.flashlight.visible = not game.player.flashlight.visible
	await frames(2)
	use("desk_lamp")
	game.world.doors.security.restore_open(false)
	game.world.doors.security.set_open(true)
	await frames(2)
	check(chapter.has_flag("c4_tests_complete"), "Flashlight, door and desk lamp tests work in any order")
	game.computer.interact()
	await frames(3)
	if not late.basement.sim_figure.visible: print("CAM00_DEBUG stage=", chapter.stage, " selected=", game.computer.selected, " active=", game.computer.active, " complete=", chapter.has_flag("c4_tests_complete"), " done=", chapter.has_flag("scare_c4_cam00_done"), " figure_time=", late.four.figure_time, " tests_time=", late.four.tests_time)
	check(late.basement.sim_figure.visible, "Figure sits in the CAM-00 chair while watched")
	game.computer.close()
	game.player.global_position = Vector3(-4.0, 0.05, 2.6)
	game.player.rotation.y = PI
	await wait(0.8)
	check(chapter.stage == 31 and not late.basement.sim_figure.visible, "Looking away empties the chair and opens the audit")
	check(not late.available_cameras().has(8) and game.computer.selected != 8, "CAM-00 vanishes after its scene")
	# Recepção reproduzida
	check(game.world.doors.fake_door.visible, "A RECEPÇÃO door appears at the end of the research corridor")
	game.player.global_position = Research.FAKE_RETURN
	late.portal("fake_door")
	await frames(4)
	check(late.in_fake(game.player.global_position), "The door leads into a copy of the reception")
	check(not game.world.doors.fake_entrance.access.call(), "The copied entrance has no street behind it")
	await reach("envelope_019", Research.FAKE + Vector3(-3.06, 0.05, 6.2))
	game.player.interaction_target().interact()
	test.dismiss()
	check(chapter.has_flag("C4_S4_SESSION_FOUND") and chapter.documents.has("c4_session019"), "Session 019 badge proves this is session 020")
	late.portal("fake_exit")
	await frames(4)
	check(chapter.stage == 32 and not game.world.doors.fake_door.visible and late.in_research(game.player.global_position), "Leaving turns the door back into wall")
	# Augusto
	await reach("augusto_drawer", r + Vector3(-3.6, 0.05, 4.6))
	game.player.interaction_target().interact()
	test.dismiss()
	test.dismiss()
	check(chapter.documents.has("c4_augusto_tape") and chapter.documents.has("c4_augusto_file"), "Augusto's file (006) and original recording are found")
	await reach("sv2_module", r + Vector3(-4.6, 0.05, -12.0))
	game.player.interaction_target().interact()
	check(chapter.stage == 33 and late.speaker("Augusto") == "MÍMESIS", "Ejecting SV-2 switches the system voice to MÍMESIS")
	# Validação
	check(game.world.doors.research_gate.override_action.call(), "Stair door locks during validation")
	use("research_breakers")
	check(chapter.stage == 33, "Breaker does nothing before the validation starts")
	use("validation_terminal")
	for index in range(8): late.panels.validation_answer(index % 3)
	check(chapter.stage == 33 and late.research.breaker_hint.light_energy > 0.0, "Validation never ends by answering; eighth question highlights the panel")
	test.dismiss()
	await reach("research_breakers", r + Vector3(0, 0.05, -12.2))
	game.player.interaction_target().interact()
	check(chapter.stage == 34, "Cutting TERMINAIS — PESQUISA aborts validation and starts containment")
	await frames(2)
	check(not game.world.interior_powered and late.research.root_research.get_child_count() > 0, "Containment cuts mains")
	var red := 0
	for light in game.world.emergency_lights: if light.visible: red += 1
	check(red >= 8, "Red emergency lights mark the route")
	check(game.world.figure.visible, "Entity occupies a predefined marker")
	for marker in late.four.markers():
		var distance := INF
		var route: Array = late.four.route()
		for index in range(route.size() - 1):
			if route[index].distance_to(route[index + 1]) > 60.0: continue
			var segment: Vector3 = route[index + 1] - route[index]
			var t := clampf((marker[0] - route[index]).dot(segment) / segment.length_squared(), 0.0, 1.0)
			distance = minf(distance, marker[0].distance_to(route[index] + segment * t))
		check(distance >= 3.0, "Entity marker keeps 3 m from the route: " + str(marker[0]))
	await test.capture("chapter4-containment")
	var containment: Dictionary = chapter.serialize_state()
	game.player.global_position = Vector3(-8.96, 4.25, -9.1)
	check(late.portal("research_portal"), "During containment the door does not open from the landing")
	await descend()
	check(game.player.global_position.y < 0.2 and chapter.stage == 34, "Containment route is walked down to the ground without any jump")
	restore(containment)
	game.player.global_position = Vector3(-5.0, 0.05, 1.0)
	await wait(4.3)
	check(chapter.has_flag("scare_c4_occupant_done") and chapter.stage == 35 and game.world.interior_powered, "Occupant appears once and the lights return")
	containment.flags.scare_c4_occupant_done = true
	restore(containment)
	check(game.chapter.stage == 34 and not game.world.interior_powered, "Containment checkpoint restores emergency lighting, not full power")
	game.player.global_position = Vector3(-5.0, 0.05, 1.0)
	await frames(4)
	check(chapter.stage == 35 and not late.occupant.visible, "Reloading containment never repeats the occupant")
	late.four.authorization()
	await wait(1.2)
	check(chapter.stage == 36 and game.ui.ending and chapter.has_flag("subsolo_unlocked"), "Chapter four ends at 04h00 with basement access")

# ------------------------------------------------------------ capítulo 5
func chapter_five(chapter: Node, late: RefCounted) -> void:
	var b: Vector3 = Basement.BASE
	late.five.begin()
	check(chapter.stage == 37 and not game.ui.ending, "Chapter four ending continues into chapter five")
	await reach_door("basement_portal", Vector3(-9.4, 0.05, -4.0))
	game.player.interaction_target().interact()
	await frames(4)
	check(late.in_basement(game.player.global_position), "Unlocked basement door leads to the long stair")
	await walk_to("move_left", -1.2, b, "basement top lane")
	await walk_to("move_forward", 10.6, b, "basement flight 1")
	check(absf(game.player.global_position.y - (b.y + 4.2)) < 0.15, "First flight reaches the middle landing")
	await walk_to("move_right", 1.2, b, "basement middle landing")
	await walk_to("move_back", 17.0, b, "basement flight 2")
	check(absf(game.player.global_position.y - (b.y + 2.1)) < 0.15, "Second flight reaches the south landing")
	await walk_to("move_left", -1.2, b, "basement south landing")
	await walk_to("move_forward", 9.5, b, "basement flight 3")
	check(absf(game.player.global_position.y - b.y) < 0.15, "Third flight reaches the basement floor")
	await walk_to("move_right", 0.0, b, "basement bottom")
	await walk_to("move_forward", 6.5, b, "into containment corridor")
	check(chapter.stage == 38 and late.count("c5_echoes") >= 3, "Descent plays echoes and enters the project corridor")
	check(late.available_cameras().has(7), "CAM-08 joins the CCTV list")
	await reach("corkboard", b + Vector3(-7.4, 0.05, 4.0))
	check(not late.five.check_board([1, 0, 2, 3]) and not late.five.check_board([0, 1, 3, 2]) and not late.five.check_board([3, 2, 1, 0]), "Wrong incident orders drop the pins")
	check("2004" in game.ui.subtitle.text, "Third error reads the dates aloud")
	check(late.five.check_board([0, 1, 2, 3]), "2004 → 2005 → 17/08 → 18/08 reconstructs the incident")
	test.dismiss()
	check(chapter.stage == 39 and chapter.documents.has("c5_emergency_audio"), "Emergency audio unlocked")
	game.player.global_position = b + Vector3(-6.5, 0.05, -4.5)
	for index in range(4): use("profile_%d" % index)
	await wait(0.2)
	await test.capture("chapter5-profiles")
	await wait(3.0)
	check(chapter.stage == 40 and chapter.has_flag("scare_c5_recognition_done"), "Profiles recognize Daniel once, then switch off")
	check(game.world.clocks[0].displayed_time == "04:23", "Basement time reads 04h23")
	await reach("control_console", b + Vector3(5.2, 0.05, 5.0))
	game.player.interaction_target().interact()
	await frames(3)
	check(late.panels.rooms_open and late.panels.room_viewports.size() == 3, "Three live transmissions render")
	await test.capture("chapter5-transmissions")
	late.five.choose_room(0)
	await frames(4)
	check(late.in_sim(game.player.global_position) and chapter.stage == 40, "Wrong room leads to the simulation room")
	late.portal("sim_exit")
	await frames(4)
	check(late.in_basement(game.player.global_position), "Simulation room returns to the control room")
	late.five.choose_room(2)
	await frames(4)
	late.portal("sim_exit")
	await frames(4)
	check("sensores" in late.objective(), "Two wrong rooms add the sensor hint")
	late.five.choose_room(1)
	check(chapter.stage == 41, "Room B matches all three sensors")
	check(not game.world.doors.maintenance.access.call(), "Maintenance keypad stays dead before the original file")
	test.dismiss()
	await reach("original_terminal", b + Vector3(-4.2, 0.05, -11.0))
	game.player.interaction_target().interact()
	test.dismiss()
	await wait(2.0)
	check(chapter.stage == 42 and chapter.documents.has("c5_original") and "DR-020" in Data.ORIGINAL_FILE, "Original file shows active instance DR-020")
	check(late.endings.available() == ["A", "B"], "Before export only endings A and B exist")
	check(not late.five.enter_code("017") and late.five.enter_code("006"), "Maintenance accepts Augusto's 006 only")
	check(game.world.doors.maintenance.is_open, "Maintenance door opens with 006")
	check("INATIVA" in late.five.check_export(19, 1, 2), "Wrong instance names the field")
	check("RÉPLICA" in late.five.check_export(20, 0, 2), "Wrong class names the field")
	check("MONITORADO" in late.five.check_export(20, 1, 0), "Wrong destination names the field")
	check(not chapter.has_flag("C5_S6_EXPORT_UNLOCKED"), "Wrong export fields have no consequence")
	check("PREPARADA" in late.five.check_export(20, 1, 2), "DR-020 / Divergente / Partição B prepares the export")
	check(late.endings.available() == ["A", "B", "C"], "Ending C becomes available with evidence and export")
	var evidence: Array = chapter.documents.duplicate()
	chapter.documents.erase("c3_tape")
	check(late.endings.available() == ["A", "B"], "Missing evidence removes ending C")
	chapter.documents = evidence
	game.player.global_position = b + Vector3(0, 0.05, -21.5)
	await wait(1.5)
	check(chapter.stage == 44 and chapter.has_flag("C5_S7_DIALOGUE_END"), "Last conversation in the core hands control back")

# ------------------------------------------------------------ finais
func finales(chapter: Node, late: RefCounted) -> void:
	var b: Vector3 = Basement.BASE
	var path: String = late.endings.progress_path()
	if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	await reach("core_terminal", b + Vector3(0, 0.05, -26.9))
	game.player.interaction_target().interact()
	check(game.ui.modal, "Core terminal offers the commands")
	late.endings.choose("A")
	check(game.ui.modal and int(read_saved().get("stage", 0)) == 44, "Decision checkpoint is saved before confirmation")
	late.panels.cancel_confirm()
	check(chapter.stage == 44 and not late.ending_active, "Cancelling keeps the decision open")
	test.dismiss()
	# Final A
	late.endings.choose("A")
	late.endings.confirm("A")
	await wait(2.5)
	check(late.endings.epilogue == "A" and game.world.doors.entrance.is_open, "Ending A climbs to the open reception at dawn")
	game.player.global_position = Vector3(0, 0.05, 13.2)
	await wait(0.6)
	check(game.ui.modal and late.endings.endings_seen().has("A"), "Ending A reaches its epilogue and records progress")
	await test.capture("ending-a")
	late.panels.show_credits()
	late.panels.load_decision()
	await frames(2)
	check(chapter.stage == 44 and not late.ending_active, "Loading after an ending returns to the decision")
	# Final B
	late.endings.choose("B")
	late.endings.confirm("B")
	await wait(2.0)
	check(late.endings.epilogue == "B" and not game.player.has_flashlight and game.player.global_position.z > 14, "Ending B hands control to the new operator outside")
	await reach("recorder", Vector3(-7.25, 0.05, 0.4))
	game.player.interaction_target().interact()
	await wait(0.4)
	check(game.ui.ending and late.endings.endings_seen().has("B") and "Seu turno" in "
".join(game.chapter.transcript), "Ending B plays Daniel's recorded voice")
	late.panels.load_decision()
	await frames(2)
	# Final C
	late.endings.choose("C")
	late.endings.confirm("C")
	await wait(3.0)
	check(late.endings.epilogue == "C" and late.in_white(game.player.global_position) and not game.crt_overlay_layer.visible, "Ending C dissolves into the white room without cameras")
	await test.capture("ending-c")
	await reach("white_computer", Basement.WHITE + Vector3(-1.6, 0.05, 0.5))
	game.player.interaction_target().interact()
	test.dismiss()
	game.player.interaction_target().interact()
	await wait(0.4)
	check(game.ui.ending, "Ending C closes with credits")
	check(late.endings.endings_seen().size() == 3, "All three endings recorded outside the save")
	late.panels.load_decision()
	await frames(2)
	check(game.crt_overlay_layer.visible and late.basement.root_base.visible, "Loading restores the world after ending C")

func read_saved() -> Dictionary:
	var file := FileAccess.open(game.chapter.save_path, FileAccess.READ)
	if file == null: return {}
	var data = JSON.parse_string(file.get_as_text())
	return data if data is Dictionary else {}

func restore(snapshot: Dictionary) -> void:
	var file := FileAccess.open(game.chapter.save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(snapshot))
	file.close()
	check(game.chapter.load_game(), "Late checkpoint restores")
