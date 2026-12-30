extends RefCounted
# Capítulo 3 — O Funcionário Ausente (02h00–03h00). Estágios 19–26.
const Data = preload("res://scripts/late_data.gd")
const Research = preload("res://scripts/research_floor.gd")
const Building = preload("res://scripts/building_layout.gd")
const Idioma = preload("res://scripts/idioma.gd")
var game: Node
var late: RefCounted
var look_time := 0.0
var radio_running := false
var observer_armed := false
var scare_running := false
var phone_time := 0.0
var ring_wait := 0.0
var whisper_running := false
var figure_wait := -1.0
var loop_dark := 0
var final_running := false

func begin() -> void:
	game.ui.reset_ending()
	late.teleport(Vector3(-6.5, 0.05, 0.6), 0)
	game.chapter.advance(late.C3)
	late.say("02:00 — O Funcionário Ausente\nNo terminal: PERFIL COMPORTAMENTAL — CORRESPONDÊNCIA 68% — REFERÊNCIA: HENRIQUE ALMEIDA")

func objective() -> String:
	var s: int = late.stage()
	match s:
		19:
			if not late.flag("C3_S1_MATCH_TICK"): return "Olhe o terminal da segurança: o perfil comportamental continua aberto."
			return "No terminal, abra o perfil de Henrique Almeida."
		20:
			if not late.in_research(late.player_point()): return "Suba a escada de serviço até o patamar do 2º andar. Há uma porta nova: o setor de pesquisa."
			if late.count("c3_folder_errors") >= 3: return "Recursos Humanos: três pastas 'Almeida, H.'. A foto mostra o uniforme da segurança — e as matrículas da segurança começam com 0."
			return "Recursos Humanos: encontre o prontuário de Henrique entre as pastas 'Almeida, H.'. Compare com a fotografia do diário."
		21:
			if not late.flag("C3_S3_RECORDINGS_SOLVED"): return "Arquivo Histórico: no terminal do DVR, assista aos arquivos de 17/08/2006 e reconstrua a ordem da noite."
			return "Assista ao arquivo D até o fim."
		22:
			if not late.flag("C3_S4_AUDIO"): return "A fechadura da sala de observação ficou verde. Entre."
			if not late.flag("scare_c3_observer_done"): return "Examine a mesa da sala de observação."
			return "A porta dos equipamentos está destrancada. Verifique a sala atrás do vidro."
		23:
			if late.count("c3_test_answers") >= 4: return "Henrique não escolheu nenhuma das duas portas. Há um cabo saindo de trás do terminal."
			return "Terminal da observação: descubra qual resposta de Henrique o sistema não conseguiu prever."
		24:
			if late.flag("C3_S5_TEST_BROKEN") and not late.flag("C3_S5_TAPE_COLLECTED"): return "Uma gaveta de segurança se abriu na mesa. Recolha o que há dentro."
			return "O telefone do Arquivo Histórico está tocando — RAMAL 000. Atenda ou ignore."
		25:
			if late.in_loop(late.player_point()):
				if late.count("loop_pass") >= 2: return "O cadeado da porta lateral de emergência sumiu."
				return "O corredor se repete. Procure outra saída."
			return "Volte à escada de serviço."
		26: return "Volte à segurança. Há um novo registro no terminal."
	return "O Funcionário Ausente — concluído."

func terminal_actions() -> Array:
	var s: int = late.stage()
	if s == 19 and late.flag("C3_S1_MATCH_TICK"): return [["Abrir perfil — Henrique Almeida", open_profile]]
	if s == 26 and not final_running: return [["NOVO REGISTRO — CAM-07 — 17/08/2006", play_final]]
	return []

func use_terminal() -> void:
	if late.stage() == 19: game.computer.console.set_contaminated(false)

func interact(id: String) -> bool:
	var s: int = late.stage()
	var chapter: Node = game.chapter
	match id:
		"folder_017", "folder_117", "folder_170": choose_folder(id)
		"hr_poster": late.document("c3_hr_poster", "Aviso do RH — matrículas", Data.HR_POSTER)
		"daniel_folder":
			late.mark("C3_S2_DANIEL_FILE_SEEN")
			late.document("c3_daniel_file", "REIS, DANIEL — ficha cadastral", Data.DANIEL_FILE)
		"dvr_terminal":
			if s < 21: late.say("DVR — ACESSO SOMENTE COM AUDITORIA ABERTA. Localize primeiro o prontuário do operador.")
			elif s == 21: late.panels.show_dvr()
			else: late.panels.show_dvr(true)
		"test_audio":
			late.document("c3_test_audio", "Microcassete — teste 14", Data.TEST_AUDIO)
		"test_sheet":
			late.document("c3_test_sheet", "Folha de controle — sessão de observação", Data.TEST_SHEET)
			if s == 22 and not late.flag("scare_c3_observer_done"): observer_armed = true
		"equipment_floor":
			late.mark("c3_floor_checked")
			late.document("c3_equipment_floor", "Sala de equipamentos", Data.EQUIPMENT_FLOOR)
			finish_observation()
		"test_terminal":
			if s < 23: late.say("TESTE COMPORTAMENTAL 14 — AGUARDANDO OPERADOR.")
			elif s == 23: late.panels.show_test14()
			else: late.say("O terminal está desligado. O interruptor continua na posição 'NÃO'.")
		"test_switch": cut_test_power()
		"test_drawer": open_drawer()
		"hist_phone": answer_phone()
		"loop_side": side_exit()
		_: return false
	return true

# ---------------------------------------------------------------- cena 1
func open_profile() -> void:
	if late.stage() != 19: return
	late.mark("C3_S1_PROFILE_READ")
	late.document("c3_profile", "Perfil comportamental — Henrique Almeida", Data.PROFILE)
	late.advance(20)
	late.say("TERMINAL: SOLICITAÇÃO DE AUDITORIA — SETOR DE PESQUISA COMPORTAMENTAL — ACESSO: ESCADA DE SERVIÇO\n[A planta do tablet ganhou um pavimento: SEM REGISTRO.]")

func match_tick() -> void:
	late.mark("C3_S1_MATCH_TICK")
	game.sound.play("switch", game.computer.global_position, -16)
	late.say("PERFIL COMPORTAMENTAL — CORRESPONDÊNCIA 69%\n[O número mudou sozinho. Um relé estala dentro do gabinete.]")
	game.chapter.refresh()
	game.chapter.save_game()
	radio()

func radio() -> void:
	if radio_running or late.flag("C3_S1_RADIO"): return
	radio_running = true
	var token: int = game.chapter.event_generation
	game.sound.play("static", Vector3.ZERO, -20, false)
	await late.timer(1.2)
	if token != game.chapter.event_generation:
		radio_running = false
		return
	var finished: bool = await late.run_lines(Data.RADIO_1)
	radio_running = false
	if finished:
		late.mark("C3_S1_RADIO")
		game.chapter.save_game()

# ---------------------------------------------------------------- cena 2
func choose_folder(id: String) -> void:
	var folder: Array = Data.FOLDERS[id]
	if late.stage() > 20:
		if folder[2]: late.document("c3_henrique_file", "Prontuário — Henrique Almeida (017)", Data.HENRIQUE_FILE)
		else: late.say("%s — %s." % [tr(folder[0]), tr(folder[1])])
		return
	if late.stage() < 20: return
	if not folder[2]:
		var errors: int = late.bump("c3_folder_errors")
		late.say("%s — %s.\nDaniel: 'Não é ele. Outro setor.' [A pasta volta ao lugar.]" % [tr(folder[0]), tr(folder[1])])
		if errors == 3: late.say("Daniel: 'A foto mostra o uniforme da segurança.' [Dica registrada no tablet.]")
		return
	late.mark("C3_S2_FILE_FOUND")
	late.document("c3_henrique_file", "Prontuário — Henrique Almeida (017)", Data.HENRIQUE_FILE)
	late.advance(21)
	late.say("Daniel: 'É ele. O mesmo rosto da fotografia da reunião.'\n[Último turno: 17/08/2006. Destino: Projeto MÍMESIS. O Arquivo Histórico fica no fim do corredor.]")

# ---------------------------------------------------------------- cena 3
func check_sequence(order: Array) -> bool:
	if late.stage() != 21: return false
	if order == ["h2006_b", "h2006_c", "h2006_a"]:
		late.mark("C3_S3_RECORDINGS_SOLVED")
		late.say("SEQUÊNCIA RECONSTRUÍDA — B → C → A.\nNOVO ARQUIVO DESBLOQUEADO: D — 02:17:40")
		game.chapter.refresh()
		game.chapter.save_game()
		return true
	var errors: int = late.bump("c3_sequence_errors")
	late.say("SEQUÊNCIA INCONSISTENTE — VERIFIQUE OS REGISTROS.")
	if errors >= 3: late.say("SEQUÊNCIA INCONSISTENTE — VERIFIQUE OS REGISTROS.\nDaniel: 'A porta tinha que abrir antes dele entrar.'")
	game.chapter.save_game()
	return false

func setup_recording(player: Node, kind: String) -> void:
	var scene: Node3D = player.scene
	var camera: Camera3D = player.camera
	var henrique: Node3D = game.world.humanoid(Color(0.32, 0.42, 0.38), scene)
	player.actors.append(henrique)
	match kind:
		"h2006_a":
			camera.position = game.computer.camera_positions[late.CAM07]
			camera.look_at(Research.CAM07[1])
		"h2006_b", "h2006_c":
			camera.position = game.computer.camera_positions[late.CAM06]
			camera.look_at(Research.CAM06[1])
		"h2006_d":
			camera.position = game.computer.SEGURANCA_VAZIA
			camera.look_at(Vector3(-5, 1, 0))
			player.actors.append(game.world.humanoid(Color(0.32, 0.42, 0.38), scene))
		"infinite":
			camera.position = Vector3(-7.4, 2.3, 3.4)
			camera.look_at(Vector3(-6.4, 1.3, -0.6))
	var lock: Node = scene.get_node_or_null(game.world.get_path_to(late.research.lock_light))
	if lock is MeshInstance3D and lock.material_override != null:
		# Cópia própria: a gravação nunca muda a fechadura do mundo jogável.
		lock.material_override = lock.material_override.duplicate()
		player.door_pivot = lock
	player.duration = 9.0 if kind == "infinite" else 8.0

func pose_recording(player: Node) -> void:
	var t: float = player.elapsed
	var henrique: Node3D = player.actors[0]
	var lock = player.door_pivot
	match player.kind:
		"h2006_b":
			henrique.position = Research.RESEARCH + Vector3(-0.9, 0, -9.0)
			henrique.rotation.y = -PI / 2 + sin(t * 0.8) * 0.2
			set_lock(lock, false)
		"h2006_c":
			henrique.visible = false
			set_lock(lock, t > 3.0)
		"h2006_a":
			var progress := clampf((t - 1.0) / 4.0, 0, 1)
			# Reto até passar da porta (z 1, com 1 m de largura); só então vira para a mesa.
			henrique.position = Research.RESEARCH + Vector3(lerpf(1.0, 4.3, progress), 0, lerpf(1.0, 2.6, maxf(progress - 0.3, 0.0) / 0.7))
			henrique.rotation.y = lerpf(-PI / 2, PI, progress)
			set_lock(lock, true)
		"h2006_d":
			var second: Node3D = player.actors[1]
			var observation := int(t / 1.6) % 2 == 1
			if observation:
				player.camera.position = game.computer.camera_positions[late.CAM07]
				player.camera.look_at(Research.CAM07[1])
			else:
				player.camera.position = game.computer.SEGURANCA_VAZIA
				player.camera.look_at(Vector3(-5, 1, 0))
			henrique.position = Vector3(-5.15, -0.32, 0.2)
			henrique.scale = Vector3(1, 0.86, 1)
			henrique.rotation.y = -2.37
			second.position = Research.RESEARCH + Vector3(2.6, 0, 1.0)
			second.rotation.y = -PI / 2
		"infinite":
			henrique.position = Vector3(-6.4, 0, 0.3)
			henrique.rotation.y = 0.0 if t < 5.5 else lerpf(0.0, 2.6, clampf((t - 5.5) / 1.2, 0, 1))

func set_lock(lock, green: bool) -> void:
	if lock == null or not lock is MeshInstance3D: return
	var material: StandardMaterial3D = lock.material_override
	if material == null: return
	material.albedo_color = Color(0.1, 0.85, 0.3) if green else Color(0.95, 0.08, 0.04)
	material.emission = material.albedo_color

func recording_label(player: Node) -> String:
	match player.kind:
		"h2006_a": return "HENRIQUE_17-08-2006 / A  ·  CAM-07  ·  02:17:%02d" % (40 + int(player.elapsed))
		"h2006_b": return "HENRIQUE_17-08-2006 / B  ·  CAM-06  ·  02:16:%02d" % (10 + int(player.elapsed))
		"h2006_c": return "HENRIQUE_17-08-2006 / C  ·  CAM-06  ·  02:1?:%02d" % (5 + int(player.elapsed))
		"h2006_d": return ("CAM-07" if int(player.elapsed / 1.6) % 2 == 1 else "CAM-01") + "  ·  17/08/2006  ·  02:17:40"
		"infinite": return "CAM-07  ·  17/08/2006  ·  REGISTRO SEM FIM"
	return ""

func recording_finished(kind: String) -> void:
	match kind:
		"h2006_d":
			if late.stage() == 21 and late.flag("C3_S3_RECORDINGS_SOLVED"):
				late.mark("C3_S3_DOUBLE_SEEN")
				late.document("c3_double", "Arquivo D — 02:17:40", Data.DOUBLE_FILE)
				late.advance(22)
				late.say("Daniel: 'Dois... no mesmo segundo.'\n[No corredor, a fechadura da sala de observação acendeu em verde.]")
		"infinite": final_dialogue()
		_:
			late.mark("c3_watched_" + kind)
			game.chapter.save_game()

# ---------------------------------------------------------------- cena 4
func observation_entered() -> void:
	if late.flag("C3_S4_AUDIO"): return
	late.mark("C3_S4_AUDIO")
	game.sound.play("switch", game.world.objects.test_audio.global_position, -14)
	late.document("c3_test_audio", "Microcassete — teste 14", Data.TEST_AUDIO)
	late.say("[Na mesa, um microcassete começa a tocar sozinho.]")
	game.chapter.save_game()

func observer_scare(fallback: bool) -> void:
	if scare_running or late.flag("scare_c3_observer_done"): return
	scare_running = true
	observer_armed = false
	late.mark("scare_c3_observer_done")
	game.chapter.save_game()
	var token: int = game.chapter.event_generation
	var figure: Node3D = game.world.figure
	figure.global_position = late.research.observer_spot
	figure.show()
	# Aparece em silêncio: quem está olhando percebe antes da legenda.
	late.say_later("[Há alguém refletido no vidro da porta, logo atrás de você.]" if fallback else "[Alguém está parado atrás do vidro. Não tem rosto.]", 0.6 if fallback else 1.3)
	await late.timer(1.0 if fallback else 2.0)
	if token != game.chapter.event_generation:
		scare_running = false
		return
	var lights: Array = late.research.root_research.find_children("*", "OmniLight3D", false, false)
	for light in lights: light.visible = false
	# No escuro, uma única batida no vidro.
	game.sound.play("knock", late.research.glass.global_position, -8)
	await late.timer(0.45)
	figure.hide()
	for light in lights: light.visible = game.world.interior_powered
	scare_running = false
	if token != game.chapter.event_generation: return
	late.say("[A luz volta. A sala de equipamentos está vazia. A porta dela está destrancada.]")

func finish_observation() -> void:
	if late.stage() != 22 or not late.flag("scare_c3_observer_done"): return
	late.advance(23)
	late.say("Daniel: 'Ninguém saiu daqui. Ninguém entrou.'\n[O terminal da observação acende: TESTE COMPORTAMENTAL 14 — OPERADOR 017.]")

# ---------------------------------------------------------------- cena 5
func answer_test(door: int) -> void:
	if late.stage() != 23: return
	var answers: int = late.bump("c3_test_answers")
	late.say(Idioma.t("RESPOSTA REGISTRADA — CONFORME PREVISÃO (%s)\nO teste reinicia.") % tr(["PORTA ESQUERDA", "PORTA DIREITA"][door]))
	if answers == 2: late.say("RESPOSTA REGISTRADA — CONFORME PREVISÃO\nDaniel: 'Ele não escolheu nenhuma das duas.'")
	if answers >= 4: late.research.cable_hint.light_energy = 0.9
	game.chapter.refresh()
	game.chapter.save_game()

func cut_test_power() -> void:
	var s: int = late.stage()
	if s < 23:
		late.say("Um interruptor com fita adesiva: 'NÃO'. O cabo alimenta o terminal da sala.")
		return
	if late.flag("C3_S5_TEST_BROKEN"):
		late.say("O interruptor continua desligado.")
		return
	late.mark("C3_S5_TEST_BROKEN")
	late.research.switch_handle.rotation.x = 0.7
	late.research.cable_hint.light_energy = 0.0
	late.research.test_screen.material_override.emission_enabled = false
	late.research.test_screen.material_override.albedo_color = Color(0.01, 0.012, 0.012)
	game.sound.play("switch", late.research.switch_handle.global_position, -10)
	var tween := game.create_tween()
	game.chapter.event_tweens.append(tween)
	tween.tween_property(late.research.drawer_leaf, "position:x", -0.32, 0.6)
	late.say("[O equipamento desliga. Um relé abre uma gaveta de segurança na mesa.]\nTESTE 14 — SESSÃO INTERROMPIDA — PERDA DE ALIMENTAÇÃO")
	late.advance(24)

func open_drawer() -> void:
	if not late.flag("C3_S5_TEST_BROKEN"):
		late.say("Gaveta de segurança trancada por um relé.")
		return
	if late.flag("C3_S5_TAPE_COLLECTED"):
		late.say("A gaveta está vazia.")
		return
	late.mark("C3_S5_TAPE_COLLECTED")
	late.mark("henrique_tape")
	late.document("c3_tape", "Fita de Henrique — evidência", Data.TAPE)
	phone_time = 0.0
	ring_wait = 0.0
	late.say("[Fita de Henrique guardada na bolsa — evidência-chave.]\n[No fim do corredor, um telefone começa a tocar.]")

# ---------------------------------------------------------------- cena 6
func answer_phone() -> void:
	if late.stage() != 24 or not late.flag("C3_S5_TAPE_COLLECTED") or late.flag("c3_phone_resolved"):
		late.say("Telefone com visor de ramal. O visor está apagado." if late.stage() < 24 else "O telefone está mudo.")
		return
	late.mark("c3_phone_resolved")
	late.mark("answered_000", true)
	late.document("c3_call", "Ramal 000 — ligação atendida", Data.WHISPER_CALL)
	whisper(true)

func ignore_phone() -> void:
	if late.flag("c3_phone_resolved"): return
	late.mark("c3_phone_resolved")
	late.mark("answered_000", false)
	late.say("[O telefone para. A secretária eletrônica atende sozinha.]\nHenrique, abafado: 'Não olhe para trás.'")
	whisper(false)

func whisper(answered: bool) -> void:
	if whisper_running: return
	whisper_running = true
	late.research.phone_display.text = "RAMAL 000"
	game.chapter.save_game()
	var token: int = game.chapter.event_generation
	await late.timer(1.0 if answered else 2.2)
	whisper_running = false
	if token != game.chapter.event_generation: return
	var behind: Vector3 = game.player.global_position + game.player.global_transform.basis.z * 1.0 + Vector3.UP * 1.6
	game.sound.play("static", behind, -16)
	late.mark("C3_S6_WHISPER")
	late.say("(sussurro, a um metro atrás de você) 'Não olhe para trás.'")
	late.research.phone_display.text = "RAMAL —"
	late.advance(25)

# ---------------------------------------------------------------- cena 7
func gate_override() -> bool:
	if late.stage() == 25 and not late.flag("c3_loop_exited"):
		if not late.in_shaft(late.player_point()):
			enter_loop()
			return true
	if late.stage() == 33:
		late.say("A porta da escada tranca sozinha. VESPER// AVALIAÇÃO DO OPERADOR EM ANDAMENTO.")
		return true
	return false

func enter_loop() -> void:
	game.chapter.flags.loop_pass = 0
	apply_loop()
	late.travel(Research.LOOP_START, 0)

func apply_loop() -> void:
	var research: Node3D = late.research
	var passes: int = late.count("loop_pass")
	for clock in research.loop_clocks: clock.set_time("02:17" if passes >= 1 else "02:44")
	for photo in research.loop_photos: photo.visible = passes < 2
	for nail in research.loop_nails: nail.visible = passes >= 2
	for plate in research.loop_plates: plate.text = "D. REIS" if passes >= 3 else "SALA DE PESQUISA"
	for lock in research.loop_padlocks: lock.visible = passes < 2
	research.side_glow.light_energy = 1.4 if passes >= 5 else 0.0
	game.world.doors.loop_far.custom_prompt = "E — Escada de serviço" if passes >= 7 else ""

func loop_tick() -> void:
	var point: Vector3 = late.player_point()
	if not late.in_loop(point) or late.travelling: return
	var local := point - Research.LOOP
	# A costura fica 1 m depois do meio: o jogador reaparece a 1 m da porta
	# de trás, nunca sobreposto a ela.
	if local.z < -(Research.LOOP_LENGTH + 1.0):
		game.player.global_position.z += Research.LOOP_LENGTH
		var passes: int = late.bump("loop_pass")
		late.mark("C3_S7_LOOP_PASS_%d" % mini(passes, 4))
		apply_loop()
		game.world.set_time(late.narrative_time())
		match passes:
			1: late.say("[O relógio de parede parou em 02h17.]")
			2: late.say("[As fotografias sumiram. Só restam os pregos. O cadeado da porta lateral não está mais lá.]")
			3: late.say("[As placas das portas dizem: D. REIS.]")
			4:
				late.say_later("[Há alguém no fim do corredor.]", 1.4)
				figure_wait = 0.0
				loop_dark = 0
				var figure: Node3D = game.world.figure
				figure.global_position = Research.LOOP + Vector3(0, 0, -Research.LOOP_LENGTH - 11.5)
				figure.show()
			5: late.say("[A porta lateral está entreaberta. A luz verde ilumina o corredor.]")
		if passes >= 7:
			late.say("[No fim do corredor, os degraus da escada de serviço.]")
			side_exit(true)

func side_exit(forced: bool = false) -> void:
	if late.stage() != 25:
		late.say("Porta de emergência.")
		return
	if late.count("loop_pass") < 2 and not forced:
		late.say("A barra antipânico está travada por um cadeado.")
		return
	late.mark("c3_loop_exited")
	late.mark("C3_S7_LOOP_EXIT")
	game.world.figure.hide()
	figure_wait = -1.0
	late.advance(26)
	await late.travel(Vector3(-10.0, 0.05, -6.5), PI)
	late.say("[Escada de serviço. Atrás de você, onde estava a porta, só parede lisa.]")

func figure_tick(delta: float) -> void:
	if figure_wait < 0: return
	figure_wait += delta
	var figure: Node3D = game.world.figure
	# As lâmpadas morrem uma a uma, do fundo até o jogador, um passo por lâmpada.
	# No escuro ele está perto, sem som nenhum; a luz volta e não há ninguém.
	var apagadas := clampi(int((figure_wait - 1.8) / 0.45) + 1, 0, 4) if figure_wait >= 1.8 else 0
	if apagadas > loop_dark:
		loop_dark = apagadas
		var lamps: Array = late.research.loop_lights.duplicate()
		lamps.sort_custom(func(a, b): return a.global_position.z < b.global_position.z)
		for index in range(apagadas): lamps[index].visible = false
		game.sound.play("step", lamps[apagadas - 1].global_position + Vector3.DOWN * 2.6, -8)
	if figure_wait > 3.6 and figure_wait < 4.3:
		if not late.flag("C3_S7_LOOP_FIGURE"):
			late.mark("C3_S7_LOOP_FIGURE")
			figure.global_position = game.player.global_position - game.player.global_transform.basis.z * 3.2
			figure.global_position.y = Research.LOOP.y
	elif figure_wait >= 4.3:
		figure.hide()
		for lamp in late.research.loop_lights: lamp.visible = game.world.interior_powered
		figure_wait = -1.0

# ---------------------------------------------------------------- cena 8
func play_final() -> void:
	if late.stage() != 26 or final_running: return
	if not game.world.in_security(game.player.position) and not game.computer.active:
		late.say("O registro só abre na estação de segurança.")
		return
	if not game.computer.active: game.computer.interact()
	game.computer.play_recording("infinite")

func final_dialogue() -> void:
	if final_running or late.stage() != 26: return
	final_running = true
	var token: int = game.chapter.event_generation
	var finished: bool = await late.run_lines(Data.INFINITE)
	if not finished or token != game.chapter.event_generation:
		final_running = false
		return
	late.mark("C3_S8_FINAL_RECORDING")
	var value: int = late.correspondence()
	late.say(Idioma.t("PERFIL COMPORTAMENTAL ATUALIZADO\nCORRESPONDÊNCIA: %d%%\nREFERÊNCIA: HENRIQUE ALMEIDA\nOBSERVAÇÃO: OPERADOR INTERROMPEU TESTE 14.") % value)
	game.world.set_time("03:00")
	await late.timer(0.1 if OS.get_cmdline_user_args().has("--smoke-test") else 4.0)
	final_running = false
	if token != game.chapter.event_generation: return
	if game.computer.active: game.computer.close()
	late.advance(late.END3)
	game.ui.show_ending(3)

# ---------------------------------------------------------------- ciclo
func tick(delta: float) -> void:
	var s: int = late.stage()
	var point: Vector3 = late.player_point()
	if s == 19 and not late.flag("C3_S1_MATCH_TICK"):
		var toward: Vector3 = (game.computer.global_position + Vector3.UP * 0.4 - game.player.camera.global_position)
		var looking: bool = toward.length() < 3.2 and (-game.player.camera.global_transform.basis.z).dot(toward.normalized()) > 0.8
		if game.computer.active or looking: look_time += delta
		else: look_time = maxf(0.0, look_time - delta)
		if look_time > 3.0: match_tick()
	if s == 22:
		var local := point - Research.RESEARCH
		var inside: bool = late.in_research(point) and local.x > 1.6 and local.z > -2.9 and local.z < 8
		if inside: observation_entered()
		if observer_armed and not game.ui.modal:
			var glass: Vector3 = late.research.glass.global_position
			var direction: Vector3 = (glass - game.player.camera.global_position).normalized()
			if (-game.player.camera.global_transform.basis.z).dot(direction) > 0.6: observer_scare(false)
			elif inside and local.x < 2.3: observer_scare(true)
	if s == 24 and late.flag("C3_S5_TAPE_COLLECTED") and not late.flag("c3_phone_resolved") and not game.ui.modal:
		phone_time += delta
		ring_wait -= delta
		late.research.phone_display.text = "RAMAL 000"
		var distance: float = point.distance_to(game.world.objects.hist_phone.global_position)
		if distance < 6.0: late.mark("c3_phone_near")
		if ring_wait <= 0:
			ring_wait = 4.0
			game.sound.play("ring", game.world.objects.hist_phone.global_position, -11)
		if phone_time > 25.0 or (late.flag("c3_phone_near") and distance > 6.5) or not late.in_research(point): ignore_phone()
	if s == 25:
		loop_tick()
		figure_tick(delta)

func apply_world() -> void:
	var s: int = late.stage()
	var research: Node3D = late.research
	research.drawer_leaf.position.x = -0.32 if late.flag("C3_S5_TEST_BROKEN") else 0.0
	research.switch_handle.rotation.x = 0.7 if late.flag("C3_S5_TEST_BROKEN") else 0.0
	var powered: bool = s >= 23 and not late.flag("C3_S5_TEST_BROKEN")
	research.test_screen.material_override.emission_enabled = powered
	research.test_screen.material_override.albedo_color = Color(0.05, 0.25, 0.14) if powered else Color(0.01, 0.012, 0.012)
	research.cable_hint.light_energy = 0.9 if s == 23 and late.count("c3_test_answers") >= 4 else 0.0
	research.phone_display.text = "RAMAL 000" if s == 24 and late.flag("C3_S5_TAPE_COLLECTED") else "RAMAL —"
	game.world.doors.research_gate.custom_prompt = "E — Voltar à escada de serviço" if s == 25 and not late.flag("c3_loop_exited") else ""
	apply_loop()

func on_load() -> void:
	look_time = 0.0
	radio_running = false
	observer_armed = false
	scare_running = false
	whisper_running = false
	final_running = false
	figure_wait = -1.0
	phone_time = 0.0
	if late.stage() == 22 and game.chapter.documents.has("c3_test_sheet") and not late.flag("scare_c3_observer_done"): observer_armed = true
	if late.stage() == 19 and late.flag("C3_S1_MATCH_TICK") and not late.flag("C3_S1_RADIO"): radio()
	# Dentro do loop: volta ao corredor de pesquisa (C3_CP2), contador zerado.
	if late.stage() == 25 and late.in_loop(late.player_point()) and not late.flag("c3_loop_exited"):
		game.chapter.flags.loop_pass = 0
		late.teleport(Research.RESEARCH + Vector3(-0.3, 0.05, -4.1), PI / 2)
		apply_loop()
		game.world.figure.hide()
