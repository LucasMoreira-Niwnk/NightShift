extends RefCounted

# Cada andar entra na lista quando a história chega nele, e tem a própria foto.
func floors(game: Node, test: Node) -> void:
	var hud: Node = game.tablet_hud
	var stage: int = game.chapter.stage
	for etapa in [[0, 2], [9, 3], [20, 4], [37, 5]]:
		game.chapter.stage = etapa[0]
		hud.refresh_floors()
		test.check(hud.floor_buttons.values().filter(func(b): return b.visible).size() == etapa[1], "Tablet floors unlocked at stage %d" % etapa[0])
	hud.floor_buttons[3].pressed.emit()
	test.check(hud.map.floor_mode == 3, "Floor button selects the floor")
	game.chapter.stage = stage
	hud.refresh_floors()
	test.check(hud.map.floor_mode == -1, "A locked floor falls back to the current one")
	for index in hud.map.OFFSETS.size(): test.check(ResourceLoader.exists(hud.map.PLAN % index), "Floor has a plan picture: %d" % index)

# O que está escrito de fato na folha aberta, e não só guardado na lista.
func typed(board: Node) -> String:
	var sheet: Dictionary = board.sheets[board.current]
	return board.page_labels(board.printed[board.heading(sheet) + "\n" + sheet.text]).back().text

func press(game: Node, key: int) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	game.get_viewport().push_input(event)

# Prancheta das notas: só o que já foi lido, texto inteiro e folhas que passam.
func clipboard(game: Node, test: Node) -> void:
	var hud: Node = game.tablet_hud
	var board: Node = hud.clipboard
	var read: Array = game.chapter.documents.duplicate()
	var listed: Array = board.documents.map(func(note): return note.id)
	test.check(listed.filter(func(id): return not id in ["transcript", "history"]) == read.filter(func(id): return hud.entries.has(id)),"Clipboard holds only documents already read")
	var open: int = board.current
	for id in hud.entries:
		if not read.has(id): hud.read_entry(id)
	test.check(board.current == open and hud.note_buttons.size() == listed.size(),"An unread document cannot be opened")
	var button: Button = hud.note_buttons["tablet_test_note"]
	var pages: int = board.press.get_child_count()
	hud.refresh_notes()
	test.check(button == hud.note_buttons["tablet_test_note"] and pages == board.press.get_child_count(),"Refreshing unchanged notes rebuilds nothing")
	test.check(board.press.get_children().all(func(node): return node is SubViewport or not node.visible),"Measuring sheet never shows on screen")
	test.check(button.button_pressed and hud.note_count.text.begins_with("%d / %d" % [listed.find("tablet_test_note") + 1, listed.size()]),"List marks the open note")
	# Todo texto do jogo cabe nas folhas, sem perder nem cortar nada.
	var texts: Array = hud.entries.values()
	texts.append(["Registro longo", "\n\n".join(range(80).map(func(line): return "Mensagem %d do turno, comprida o bastante para quebrar em mais de uma linha da folha." % line))])
	for entry in texts:
		var parts: Array = board.paginate(entry[0], entry[1])
		test.check("".join(parts).replace("\n", "").replace(" ", "") == str(entry[1]).replace("\n", "").replace(" ", ""),"Sheets keep the whole text: " + entry[0])
		var sheet: Control = board.typed_page("%s  %d/%d" % [entry[0], parts.size(), parts.size()], parts[0])
		board.press.add_child(sheet)
		await game.get_tree().process_frame
		await game.get_tree().process_frame
		test.check(sheet.size.y <= board.PAGE.y * board.PRINT_SCALE + 1.0,"Text fits the sheet: " + entry[0])
		sheet.queue_free()
	# Cliques rápidos: todas as folhas pousam e a de cima da pilha é a aberta.
	hud.read_entry(listed[0])
	for turn in 2: press(game, KEY_RIGHT)
	press(game, KEY_LEFT)
	test.check(board.current == 1,"Arrow keys turn the sheets")
	await game.get_tree().create_timer(1.2).timeout
	test.check(board.flights.is_empty() and board.base == board.current,"Every turned sheet settles")
	hud.read_entry(listed[0])
	game.chapter.documents = []
	hud.refresh_notes()
	test.check(typed(board).begins_with("Somente documentos já lidos"),"Empty clipboard explains itself")
	game.chapter.documents = read
	hud.refresh_notes()
	hud.visible = false
	test.check(board.view.render_target_update_mode == SubViewport.UPDATE_DISABLED,"Closed tablet stops drawing the clipboard")
	press(game, KEY_RIGHT)
	test.check(board.current == 0,"Arrow keys belong to the open tab only")
	hud.visible = true
	hud.read_entry("tablet_test_note")

func run(game: Node, test: Node) -> void:
	var point: Vector3 = game.player.position
	var stage: int = game.chapter.stage
	var initial_flags: Dictionary = game.chapter.flags.duplicate(true)
	var initial_transcript: Array = game.chapter.transcript.duplicate()
	game.toggle_tablet()
	await game.get_tree().process_frame
	test.check(game.tablet_hud.visible and not game.player.controls_enabled,"Tablet owns input and blocks movement")
	test.check(game.tablet_hud.hint_label.text == game.chapter.objective(),"Objectives live in tablet hints")
	test.check(not game.ui.get_child(0).get_node("MissionData").visible,"Exploration mission card remains hidden")
	await test.capture("tablet-live-ground")
	var old_projection: Vector2 = game.tablet_hud.map.project(point)
	game.player.position = point + Vector3(2,0,0)
	await test.capture("tablet-live-position")
	test.check(game.tablet_hud.map.project(game.player.position).distance_to(old_projection)>1,"Map projects actual player movement")
	game.player.position = Vector3(0,4.25,-12)
	await test.capture("tablet-live-upper")
	test.check(game.tablet_hud.map.upper,"Tablet follows upper floor without opening a different modal")
	floors(game, test)
	game.player.position = point
	game.toggle_tablet()
	test.check(game.player.controls_enabled and not game.tablet_hud.visible,"Closing tablet restores movement")
	game.chapter.collect_document("tablet_test_note","Nota de teste","Conteúdo exato de uma nota já lida.")
	game.ui.close_modal()
	game.toggle_tablet()
	game.tablet_hud.refresh_notes()
	game.tablet_hud.read_entry("tablet_test_note")
	test.check(typed(game.tablet_hud.clipboard) == "Conteúdo exato de uma nota já lida.","Tablet rereads actual collected note content")
	var tabs: TabContainer = game.tablet_hud.find_children("*", "TabContainer", true, false)[0]
	tabs.current_tab = 1
	await clipboard(game, test)
	await test.capture("tablet-note-history")
	tabs.current_tab = 0
	game.toggle_tablet()
	game.chapter.documents.erase("tablet_test_note")
	game.chapter.flags.document_records.erase("tablet_test_note")
	game.computer.interact()
	game.computer.select_camera(2)
	game.computer.console.open_report()
	test.check(game.computer.console.report_dialog.visible and game.computer.console.report_camera == 2,"Single report button opens types for selected camera")
	await test.capture("cctv-report-selector")
	test.check(game.computer.console.cancel_report() and game.computer.active,"Cancelling report preserves CCTV session")
	game.computer.console.submit_report(2)
	test.check(game.chapter.stage == stage and game.chapter.history.is_empty(),"Unconfirmed incident does not fabricate history")
	game.computer.console.feedback = ""
	game.computer.console.set_contaminated(true,"DANIEL. A TRANSMISSÃO NÃO É SUA.")
	await test.capture("cctv-memesis-ready")
	test.check(game.computer.console.contaminated,"Narrative hook activates contaminated console")
	game.computer.console.set_contaminated(false)
	game.computer.close()
	game.chapter.flags = initial_flags
	game.chapter.transcript = initial_transcript
	game.computer.set_monitor_power(false)
	test.check(game.chapter.stage == stage,"HUD checks preserve chapter progression")
	print("TABLET_CONSOLE_TEST_OK: live position, both floors, real notes, report selector, contamination hook, input ownership")
