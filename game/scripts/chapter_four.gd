extends RefCounted
# Capítulo 4 — O Protocolo (03h00–04h00). Estágios 28–35.
# O terminal fala pelo prédio (prefixo VESPER//) e pode mentir; o tablet
# continua sendo o caderno de Daniel e nunca manda obedecer.
const Data = preload("res://scripts/late_data.gd")
const Research = preload("res://scripts/research_floor.gd")
const Idioma = preload("res://scripts/idioma.gd")
const DESK_ENERGY := 0.55
var game: Node
var late: RefCounted
var radio_running := false
var augusto_running := false
var final_running := false
var idle_time := 0.0
var last_flashlight := false
var figure_time := -1.0
var unwatched := 0.0
var tests_time := -1.0
var entity_marker := -1
var still_time := 0.0
var last_point := Vector3.ZERO
var occupant_running := false

func route() -> Array:
	var r: Vector3 = Research.RESEARCH
	return [r + Vector3(0, 0, -12), r + Vector3(0, 0, -4.1), r + Vector3(-8.6, 0, -4.1), Vector3(-13, 6.3, -4.1), Vector3(-13, 6.3, 1.66), Vector3(-9.0, 4.2, 1.66), Vector3(-8.8, 4.2, -9), Vector3(-13, 2.1, -9), Vector3(-13, 2.1, 1), Vector3(-9, 0, 1), Vector3(-6, 0, 1)]

# Marcadores fora da rota direta (≥ 3 m), nunca em portas ou escadas.
func markers() -> Array:
	var r: Vector3 = Research.RESEARCH
	return [[r + Vector3(-5, 0, -9), 0.4], [r + Vector3(5, 0, -0.5), 1.0], [r + Vector3(-5, 0, 2.5), 1.25], [r + Vector3(5.2, 0, 3.6), 1.4], [Vector3(-10.0, 0, -6.5), 7.6], [Vector3(-10.2, 0, -8.2), 7.3], [Vector3(0, 0, -4), 9.8]]

func begin() -> void:
	game.ui.reset_ending()
	late.teleport(Vector3(-6.5, 0.05, 0.6), 0)
	game.chapter.flags.system_voice = "augusto"
	game.chapter.advance(late.C4)
	late.say("03:00 — O Protocolo\nVESPER// ATUALIZAÇÃO OBRIGATÓRIA DE PROTOCOLO — REVISÃO 020. Consulte o terminal.")

func objective() -> String:
	var s: int = late.stage()
	match s:
		28: return "O terminal exige a leitura do protocolo revisado. Compare com o original no diário." if late.flag("C4_S1_PROTOCOL") else "Terminal da segurança: leia a atualização obrigatória — Revisão 020."
		29:
			var text := "O terminal quer a porta de emergência do térreo aberta. O relatório de contenção diz o contrário. Decida."
			if idle_time > 180.0: text += "\nTalvez dê para ver a porta pela CAM-02 antes."
			return text
		30:
			var done := int(late.flag("c4_test_light")) + int(late.flag("c4_test_door")) + int(late.flag("c4_test_lamp"))
			return tr("CAM-00 — a sala reage a mim? Com a CAM-00 no monitor, teste: lanterna, porta da segurança, luminária de mesa (%d/3).") % done
		31:
			if late.flag("C4_S4_SESSION_FOUND"): return "Saia da recepção reproduzida pela porta do corredor."
			return "Setor de pesquisa: há uma porta nova no fim do corredor, com a placa RECEPÇÃO."
		32:
			if not late.flag("C4_S5_AUGUSTO_FOUND"): return "Se há uma ficha minha no RH, deve haver uma do Augusto. Volte ao RH."
			return "Arquivo Histórico: o rack do DVR tem um módulo 'SÍNTESE VOCAL — SV-2'. Ejete-o."
		33:
			var count: int = late.count("c4_validation_questions_seen")
			if count >= 8: return "O quadro de manutenção do corredor alimenta os terminais deste andar."
			if count >= 5: return "Isso não vai acabar. Henrique desligou o equipamento em vez de responder."
			return "A escada trancou. Terminal do RH: validação comportamental do operador."
		34: return "MODO DE CONTENÇÃO — siga as luzes vermelhas: escada de serviço, térreo, segurança. Não pare."
		35: return "Terminal da segurança: o sistema quer falar sem intermediários."
	return "O Protocolo — concluído."

func terminal_actions() -> Array:
	var s: int = late.stage()
	var actions := []
	if s == 28: actions.append(["VESPER// PROTOCOLO — REVISÃO 020", late.panels.show_protocol])
	if s == 29: actions.append(["VESPER// RECUSAR A ORDEM DE EVACUAÇÃO", func(): decide("refuse")])
	if s == 35 and not final_running: actions.append(["MÍMESIS — MENSAGEM SEM PREFIXO", authorization])
	return actions

func use_terminal() -> void:
	match late.stage():
		28:
			if not late.flag("C4_S1_PROTOCOL"): late.panels.show_protocol()
		35: authorization()

func interact(id: String) -> bool:
	var s: int = late.stage()
	match id:
		"report":
			if s >= 29:
				late.mark("c4_report_read")
				late.document("c4_containment", "Relatório de contenção — 17/08/2006", Data.CONTAINMENT_REPORT)
			else: late.say("A impressora está parada.")
		"emergency":
			if s == 29: late.panels.show_emergency()
			elif s > 29: late.say("Saída de emergência. O visor mostra luz fluorescente — não a chuva." if s <= 31 else "Saída de emergência: fechada.")
			else: late.say("Saída de emergência: fechada. Barra de segurança intacta.")
		"envelope_017", "envelope_018", "envelope_019", "envelope_020": read_envelope(id)
		"augusto_drawer": open_augusto()
		"sv2_module": eject_voice()
		"validation_terminal":
			if s == 33: late.panels.show_validation()
			elif s > 33: late.say("Terminal do RH sem alimentação.")
			else: late.say("Terminal do RH. Sem sessão aberta.")
		"research_breakers": breakers()
		_: return false
	return true

# ---------------------------------------------------------------- cena 1
func protocol_read() -> void:
	if late.flag("C4_S1_PROTOCOL"): return
	late.mark("C4_S1_PROTOCOL")
	game.chapter.save_game()
	radio()

func protocol_text() -> String:
	return Data.PROTOCOL_020 % ("\n   O operador já demonstrou conformidade." if late.flag("answered_000") else "")

func radio() -> void:
	if radio_running: return
	radio_running = true
	var token: int = game.chapter.event_generation
	game.sound.play("static", Vector3.ZERO, -20, false)
	var finished: bool = await late.run_lines(Data.RADIO_4)
	radio_running = false
	if not finished or token != game.chapter.event_generation or late.stage() != 28: return
	late.advance(29)
	game.sound.play("printer", game.world.objects.report.global_position, -12)
	late.vesper("ABRA A PORTA DE EMERGÊNCIA DO TÉRREO. EVACUAÇÃO PREVENTIVA.\n[A impressora liberou uma folha.]")

# ---------------------------------------------------------------- cena 2
func zoom_changed(zoomed: bool) -> void:
	if late.stage() != 29 or not zoomed or game.computer.selected != 1: return
	if late.flag("c4_cam02_zoom"): return
	late.mark("c4_cam02_zoom")
	late.say("Daniel: 'O visor da porta... luz fluorescente do outro lado. Lá fora está chovendo, e escuro.'")
	game.chapter.save_game()

func decide(action: String) -> void:
	if late.stage() != 29: return
	var investigated: bool = late.flag("c4_cam02_zoom") and late.flag("c4_report_read")
	var choice := "investigate" if investigated else ("obey" if action == "open" else "resist")
	late.mark("exit_door_choice", choice)
	late.mark("C4_S2_EXIT_DECISION")
	game.chapter.history.append({"obey": "006 — Porta de emergência / obediência", "resist": "006 — Porta de emergência / resistência", "investigate": "006 — Porta de emergência / investigação"}[choice])
	game.ui.close_modal()
	match choice:
		"obey": late.vesper("OBEDIÊNCIA REGISTRADA.")
		"resist": late.vesper("RESISTÊNCIA REGISTRADA.")
		"investigate": late.vesper("COMPORTAMENTO INVESTIGATIVO REGISTRADO.")
	if action == "open":
		if choice == "investigate": late.mark("c4_henrique_wall_note")
		late.advance(30)
		await late.travel(Vector3(0, 0.05, 3.2), 0)
		if choice == "investigate": late.say("Daniel: 'Isso não é a rua.'\n[Atrás da porta, outro corredor principal. Você voltou ao mesmo, pelo lado oposto. Há algo escrito na parede.]")
		else: late.say("[Atrás da porta, outro corredor principal. Andando por ele, você volta ao mesmo corredor — pelo lado oposto.]")
	else:
		if choice == "resist": late.mark("c4_outside_visible")
		late.say((tr("Daniel: 'Isso não é a rua.'") + " " if choice == "investigate" else "") + tr("[A barra antipânico trava com um estalo.]"))
		late.advance(30)
	late.vesper("NOVA FONTE DE VÍDEO DETECTADA: CAM-00 — LOCALIZAÇÃO DESCONHECIDA.")

func camera_changed(index: int, previous: int) -> void:
	var s: int = late.stage()
	if s >= 29 and s <= 31 and late.flag("c4_outside_visible") and index == 1 and not late.flag("c4_outside_seen"):
		late.mark("c4_outside_seen")
		late.say("[Na CAM-02, pelo visor: Daniel do lado de fora, na chuva, batendo no vidro sem som.]")
	if previous == 1 and index != 1 and late.flag("c4_outside_seen") and late.flag("c4_outside_visible"):
		late.mark("c4_outside_visible", false)
		late.visor_figure.hide()
		game.chapter.save_game()

# ---------------------------------------------------------------- cena 3
func toggle_desk_lamp() -> bool:
	if late.stage() < late.C4: return false
	var off: bool = not late.flag("c4_desk_lamp_off")
	late.mark("c4_desk_lamp_off", off)
	game.sound.play("switch", game.world.objects.desk_lamp.global_position, -18)
	apply_desk_lamp()
	if late.stage() == 30 and game.computer.selected == late.CAM00:
		late.basement.sim_lamp.visible = not off
		late.basement.sim_lamp_glow.visible = not off
		test_done("c4_test_lamp", "[Na CAM-00, a luminária da sala desconhecida apaga junto.]" if off else "[Na CAM-00, a luminária da sala desconhecida acende junto.]")
	return true

func apply_desk_lamp() -> void:
	if late.desk_light != null and is_instance_valid(late.desk_light): late.desk_light.light_energy = 0.0 if late.flag("c4_desk_lamp_off") else DESK_ENERGY

func security_door(opened: bool) -> void:
	if late.stage() != 30 or game.computer.selected != late.CAM00: return
	game.sound.play("door_open" if opened else "door_close", game.computer.global_position + Vector3.UP * 0.5, -13)
	test_done("c4_test_door", "[Na CAM-00, uma porta fora do quadro range com o mesmo som.]")

func test_done(id: String, text: String) -> void:
	late.say(text)
	if late.flag(id): return
	late.mark(id)
	if late.flag("c4_test_light") and late.flag("c4_test_door") and late.flag("c4_test_lamp") and tests_time < 0:
		tests_time = 0.0
		late.say(text + "\nDaniel: 'Não é uma sala. É... eu. É o que ele acha que eu estou fazendo.'")
		late.mark("c4_tests_complete")
	game.chapter.refresh()
	game.chapter.save_game()

func cam00_tick(delta: float) -> void:
	var flashlight: bool = game.player.flashlight.visible
	if flashlight != last_flashlight:
		last_flashlight = flashlight
		if game.computer.selected == late.CAM00 and game.player.has_flashlight:
			late.basement.sim_light.visible = flashlight
			test_done("c4_test_light", "[Na CAM-00, a luz da sala acende ao mesmo tempo que a lanterna.]" if flashlight else "[Na CAM-00, a luz da sala apaga ao mesmo tempo que a lanterna.]")
	if not late.flag("c4_tests_complete") or late.flag("scare_c4_cam00_done"): return
	var figure: Node3D = late.basement.sim_figure
	var toward: Vector3 = game.computer.global_position + Vector3.UP * 0.45 - game.player.camera.global_position
	var looking: bool = toward.length() < 3.8 and (-game.player.camera.global_transform.basis.z).dot(toward.normalized()) > 0.72
	var watching: bool = game.computer.selected == late.CAM00 and (game.computer.active or looking)
	tests_time += delta
	if figure_time < 0:
		if watching:
			figure_time = 0.0
			figure.show()
			game.sound.play("static", Vector3.ZERO, -24, false)
			late.say_later("[Na CAM-00, alguém está sentado na cadeira, olhando para a lente.]", 1.2)
		elif tests_time > 25.0: finish_cam00()
		return
	figure_time += delta
	# Repete o último gesto do jogador: virar a cabeça.
	figure.rotation.y = PI - game.player.rotation.y * 0.8
	if watching: unwatched = 0.0
	else:
		unwatched += delta
		if unwatched > 0.5: finish_cam00()

func finish_cam00() -> void:
	if late.flag("scare_c4_cam00_done"): return
	late.mark("scare_c4_cam00_done")
	late.mark("C4_S3_CAM00_FIGURE")
	late.mark("C4_S3_CAM00_SOLVED")
	late.basement.sim_figure.hide()
	figure_time = -1.0
	late.advance(31)
	late.vesper("AUDITORIA PENDENTE — SETOR DE PESQUISA.")

# ---------------------------------------------------------------- cena 4
func enter_fake() -> void:
	if late.stage() != 31 or late.flag("c4_fake_closed"):
		late.say("Parede.")
		return
	late.travel(Research.FAKE_ARRIVAL, PI)
	late.say("[A recepção do início do turno. O relógio marca 23h57. Chove na porta de vidro.]")

func leave_fake() -> void:
	if late.flag("C4_S4_SESSION_FOUND") and late.stage() == 31:
		late.mark("c4_fake_closed")
		late.advance(32)
	await late.travel(Research.FAKE_RETURN, PI)
	if late.flag("c4_fake_closed"): late.say("[Atrás de você, a porta voltou a ser parede.]\nDaniel: 'Se há uma ficha minha no RH, deve haver uma do Augusto.'")

func read_envelope(id: String) -> void:
	var entry: Array = Data.ENVELOPES[id]
	late.document("c4_" + id, "Envelope — " + entry[0], entry[1])
	if id == "envelope_019" and not late.flag("C4_S4_SESSION_FOUND"):
		late.mark("C4_S4_SESSION_FOUND")
		late.mark("session_badge")
		late.document("c4_session019", "Crachá — sessão 019 (evidência)", entry[1])
		late.say("Daniel: 'Dezenove... E essa aqui é a vinte.'\n[Crachá da sessão 019 guardado na bolsa — evidência-chave.]")

# ---------------------------------------------------------------- cena 5
func open_augusto() -> void:
	var s: int = late.stage()
	if s < 32:
		late.say("Gaveta emperrada. A etiqueta diz 'F — FERRAZ'.")
		return
	late.research.augusto_leaf.position.x = 0.35
	if late.flag("C4_S5_AUGUSTO_FOUND"):
		late.document("c4_augusto_file", "FERRAZ, AUGUSTO — matrícula 006", Data.AUGUSTO_FILE)
		return
	late.mark("C4_S5_AUGUSTO_FOUND")
	late.mark("augusto_tape")
	late.document("c4_augusto_file", "FERRAZ, AUGUSTO — matrícula 006", Data.AUGUSTO_FILE)
	late.document("c4_augusto_tape", "Gravação original de Augusto (evidência)", Data.AUGUSTO_TAPE)
	augusto_radio()

func augusto_radio() -> void:
	if augusto_running: return
	augusto_running = true
	game.sound.play("static", Vector3.ZERO, -16, false)
	await late.run_lines(Data.RADIO_AUGUSTO)
	augusto_running = false

func eject_voice() -> void:
	var s: int = late.stage()
	if s > 32 or late.flag("C4_S5_VOICE_CUT"):
		late.say("O módulo SV-2 está ejetado. A trava ficou aberta.")
		return
	if s < 32 or not late.flag("C4_S5_AUGUSTO_FOUND"):
		late.say("Rack do DVR. Um módulo com luz âmbar: 'SÍNTESE VOCAL — SV-2'.")
		return
	late.mark("C4_S5_VOICE_CUT")
	late.mark("system_voice", "mimesis")
	late.research.sv2_lever.rotation.x = -1.1
	game.sound.play("switch", late.research.sv2_lever.global_position, -8)
	late.advance(33)
	late.say("[O módulo SV-2 desliza para fora do rack.]\nMÍMESIS: 'Você removeu a voz. Eu continuo aqui.'\n[A porta da escada tranca. O terminal do RH acende.]")

# ---------------------------------------------------------------- cena 6
func question(index: int) -> Array:
	var data: Array = Data.VALIDATION_FIXED[index] if index < 3 else Data.VALIDATION_LOOP[(index - 3) % Data.VALIDATION_LOOP.size()]
	var predicted := 0
	var chance := 61
	match index:
		0:
			predicted = 0
			chance = 61
		1:
			match str(game.chapter.flags.get("exit_door_choice", "")):
				"obey":
					predicted = 2
					chance = 84
				"resist":
					predicted = 0
					chance = 78
				_:
					predicted = 1
					chance = 70
		2:
			if late.flag("answered_000"):
				predicted = 0
				chance = 66
			elif late.flag("future_event_resisted"):
				predicted = 2
				chance = 72
			else:
				predicted = 1
				chance = 64
		_:
			predicted = index % 3
			chance = 70 + (index * 7) % 17
	return [data[0], data[1], predicted, chance]

func answer_validation(choice: int) -> void:
	if late.stage() != 33: return
	var count: int = late.bump("c4_validation_questions_seen")
	var text := "MÍMESIS — DENTRO DA MARGEM PREVISTA."
	if count == 3 and late.count("c3_test_answers") >= 2: text += "\nMÍMESIS: 'Você também respondeu ao teste 14 antes de entender.'"
	if count == 5: text += "\nDaniel: 'Isso não vai acabar. Henrique desligou o equipamento.'"
	if count >= 8: late.research.breaker_hint.light_energy = 0.9
	late.say(text)
	game.chapter.refresh()
	game.chapter.save_game()

func breakers() -> void:
	var s: int = late.stage()
	if s != 33:
		late.say("QUADRO 3º — ILUMINAÇÃO / TERMINAIS — PESQUISA. Desligado." if s > 33 and s < late.C5 else "QUADRO 3º — ILUMINAÇÃO / TERMINAIS — PESQUISA. Tudo ligado.")
		return
	if late.count("c4_validation_questions_seen") < 1:
		late.say("Os terminais do andar estão ligados. Nada indica, ainda, por que desligá-los.")
		return
	late.mark("C4_S6_VALIDATION_ABORTED")
	late.research.breaker_hint.light_energy = 0.0
	game.ui.close_modal()
	game.sound.play("switch", game.world.objects.research_breakers.global_position, -8)
	late.advance(34)
	game.sound.play("static", Vector3.ZERO, -12, false)
	late.say("[Disjuntor TERMINAIS — PESQUISA desligado. A validação se apaga no meio de uma pergunta.]\nMÍMESIS// MODO DE CONTENÇÃO.")
	place_entity(true)

# ---------------------------------------------------------------- cena 7
func progress_of(point: Vector3) -> float:
	var points := route()
	var best := 0.0
	var nearest := INF
	for index in range(points.size() - 1):
		var a: Vector3 = points[index]
		var b: Vector3 = points[index + 1]
		if a.distance_to(b) > 60.0: continue
		var segment := b - a
		var t := clampf((point - a).dot(segment) / segment.length_squared(), 0.0, 1.0)
		var distance := point.distance_to(a + segment * t)
		if distance < nearest:
			nearest = distance
			best = index + t
	return best

func visible_to_player(point: Vector3) -> bool:
	var eye: Camera3D = game.player.camera
	var target := point + Vector3.UP * 1.1
	if eye.global_position.distance_to(target) > 50.0: return false
	if not eye.is_position_in_frustum(target): return false
	var query := PhysicsRayQueryParameters3D.create(eye.global_position, target)
	query.exclude = [game.player.get_rid()]
	var hit: Dictionary = game.world.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty()

func place_entity(force: bool = false) -> void:
	var list := markers()
	var progress := progress_of(late.player_point())
	var target := -1
	for index in range(list.size()):
		var marker: Array = list[index]
		if marker[1] < progress - 0.25 and marker[0].distance_to(late.player_point()) < 60.0: target = index
	if still_time > 20.0 and target > 0:
		target -= 1
	if target < 0: target = 0 if list[0][0].distance_to(late.player_point()) < 60.0 else 4
	if target == entity_marker and not force: return
	var figure: Node3D = game.world.figure
	if not force and entity_marker >= 0 and (visible_to_player(figure.global_position) or visible_to_player(list[target][0])): return
	entity_marker = target
	figure.global_position = list[target][0]
	figure.show()

func containment_tick(delta: float) -> void:
	var point: Vector3 = late.player_point()
	if point.distance_to(last_point) < 0.05 * maxf(delta * 60.0, 1.0): still_time += delta
	else: still_time = 0.0
	last_point = point
	place_entity()
	if still_time > 20.0:
		# Recua um marcador e espera de novo: não é uma armadilha.
		still_time = 0.0
		var previous := entity_marker
		entity_marker = maxi(0, entity_marker - 1)
		if previous != entity_marker and not visible_to_player(game.world.figure.global_position):
			game.world.figure.global_position = markers()[entity_marker][0]
	if game.world.in_security(point) and not occupant_running:
		end_containment()

func end_containment() -> void:
	occupant_running = true
	var token: int = game.chapter.event_generation
	if not late.flag("scare_c4_occupant_done"):
		late.mark("scare_c4_occupant_done")
		late.mark("C4_S7_OCCUPANT")
		game.chapter.save_game()
		game.world.figure.hide()
		var occupant: Node3D = late.occupant
		occupant.rotation.y = -2.37
		occupant.show()
		late.say_later("[Alguém está sentado na cadeira do operador, de costas.]", 1.2)
		var tween := game.create_tween()
		game.chapter.event_tweens.append(tween)
		tween.tween_property(occupant, "rotation:y", -2.37 + 2.3, 2.6)
		await late.timer(2.8)
		if token != game.chapter.event_generation:
			occupant_running = false
			return
		var flashlight: bool = game.player.flashlight.visible
		game.player.flashlight.visible = false
		for light in game.world.emergency_lights: light.visible = false
		await late.timer(0.4)
		if token == game.chapter.event_generation: late.say("[É Daniel.]")
		await late.timer(0.9)
		occupant.hide()
		game.player.flashlight.visible = flashlight
		if token != game.chapter.event_generation:
			occupant_running = false
			return
		var chair: Node3D = game.world.get_node_or_null("Ambientacao/AmbientacaoTerreo/Seguranca/Cadeira")
		if chair != null:
			var spin := game.create_tween()
			spin.tween_property(chair, "rotation:y", chair.rotation.y + TAU, 2.2).set_ease(Tween.EASE_OUT)
		late.say("[As luzes voltam. A cadeira está vazia — e ainda gira.]")
	late.mark("C4_S7_CONTAINMENT_END")
	game.world.figure.hide()
	entity_marker = -1
	occupant_running = false
	late.advance(35)
	late.say("[A energia volta. No terminal, um cursor pisca sem prefixo nenhum.]")

# ---------------------------------------------------------------- cena 8
func authorization() -> void:
	if final_running or late.stage() != 35: return
	final_running = true
	var token: int = game.chapter.event_generation
	var finished: bool = await late.run_lines(Data.AUTHORIZATION)
	if not finished or token != game.chapter.event_generation:
		final_running = false
		return
	var choice := str(game.chapter.flags.get("exit_door_choice", "resist"))
	late.say(late.line(["MÍMESIS", Data.DOOR_LINES.get(choice, Data.DOOR_LINES.resist)]))
	await late.timer(0.1 if OS.get_cmdline_user_args().has("--smoke-test") else 4.5)
	if token != game.chapter.event_generation:
		final_running = false
		return
	late.mark("subsolo_unlocked")
	late.mark("C4_S8_CORE_ACCESS")
	game.sound.play("switch", Vector3(-8.2, 1.2, -4), -8)
	late.say(tr("DESCONFORTO DO OPERADOR: %d%%") % game.tensao.leitura() + "\n" + Idioma.t("CORRESPONDÊNCIA: %d%%\nACESSO AO SUBSOLO: AUTORIZADO\n[Um estalo de fechadura na escada de serviço, no térreo.]") % late.correspondence())
	game.world.set_time("04:00")
	await late.timer(0.1 if OS.get_cmdline_user_args().has("--smoke-test") else 4.0)
	final_running = false
	if token != game.chapter.event_generation: return
	if game.computer.active: game.computer.close()
	late.advance(late.END4)
	game.ui.show_ending(4)

# ---------------------------------------------------------------- ciclo
func tick(delta: float) -> void:
	var s: int = late.stage()
	if s == 29:
		if not game.ui.modal and not game.computer.active: idle_time += delta
	elif s == 30: cam00_tick(delta)
	elif s == 34: containment_tick(delta)

func apply_world() -> void:
	var s: int = late.stage()
	var research: Node3D = late.research
	var fake_open: bool = s == 31 and not late.flag("c4_fake_closed")
	var fake: Node3D = game.world.doors.fake_door
	fake.visible = fake_open
	fake.collision_layer = 3 if fake_open else 0
	research.augusto_leaf.position.x = 0.35 if late.flag("C4_S5_AUGUSTO_FOUND") else 0.0
	research.sv2_lever.rotation.x = -1.1 if late.flag("C4_S5_VOICE_CUT") else 0.0
	research.breaker_hint.light_energy = 0.9 if s == 33 and late.count("c4_validation_questions_seen") >= 8 else 0.0
	apply_desk_lamp()
	var basement: Node3D = late.basement
	# Fora do teste, a sala desconhecida fica acesa; no teste, segue a lanterna.
	basement.sim_light.visible = true if s != 30 or not late.flag("c4_test_light") else game.player.flashlight.visible
	basement.sim_lamp.visible = not late.flag("c4_desk_lamp_off")
	basement.sim_lamp_glow.visible = basement.sim_lamp.visible
	if s != 30:
		basement.sim_figure.hide()
		if game.computer.selected == late.CAM00: game.computer.select_camera(0)
	if s == 34:
		if not game.world.figure.visible: place_entity(true)
	elif s >= late.C4 and s < late.C5:
		game.world.figure.hide()

func on_load() -> void:
	radio_running = false
	augusto_running = false
	final_running = false
	occupant_running = false
	figure_time = -1.0
	unwatched = 0.0
	entity_marker = -1
	still_time = 0.0
	last_flashlight = game.player.flashlight.visible
	tests_time = 0.0 if late.flag("c4_tests_complete") else -1.0
	if late.stage() == 28 and late.flag("C4_S1_PROTOCOL"): radio()
	if late.stage() == 34: place_entity(true)
