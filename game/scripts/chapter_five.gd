extends RefCounted
# Capítulo 5 — Última Transmissão (04h00–05h00). Estágios 37–44.
# O clímax é uma conversa: não há chefe, combate nem morte.
const Data = preload("res://scripts/late_data.gd")
const Basement = preload("res://scripts/basement.gd")
var game: Node
var late: RefCounted
var descent_running := false
var profiles_time := 0.0
var recognition_running := false
var reflection_running := false
var conversation_running := false
var prediction_said := false

func begin() -> void:
	game.ui.reset_ending()
	late.mark("subsolo_unlocked")
	late.teleport(Vector3(-9.4, 0.05, -4.0), -PI / 2)
	game.chapter.advance(late.C5)
	late.say("04:00 — Última Transmissão\n[A porta do subsolo está destrancada.]")

func objective() -> String:
	var s: int = late.stage()
	match s:
		37: return "Desça ao subsolo pela porta da escada de serviço."
		38:
			if late.count("c5_board_errors") >= 3: return "Laboratório: as datas estão no corpo dos documentos — 2004, 2005, 17/08/2006, 18/08/2006."
			return "Laboratório: leia os quatro documentos e organize-os no quadro de cortiça para reconstruir a origem do sistema."
		39: return "Sala de perfis: observe os monitores."
		40:
			var text := "Sala de controle: só uma das três transmissões é a instância principal. Compare cada uma com o que existe aqui embaixo."
			if late.count("c5_room_errors") >= 2: text += "\nTem que bater com o que existe aqui embaixo. Os sensores: painel de portas, relógio do laboratório, medidor dos servidores."
			return text
		41: return "Sala de servidores: abra o arquivo protegido."
		42, 43:
			var text := "Núcleo: o terminal oferece dois comandos."
			if late.flag("C5_S6_EXPORT_UNLOCKED"): text = "Núcleo: o terminal oferece dois comandos. A exportação está preparada."
			elif late.export_fragments() >= 3: text += "\nSala de manutenção, ao lado do núcleo. A porta aceita a matrícula do Augusto."
			elif late.flag("C3_S5_TAPE_COLLECTED"): text += "\nHenrique falou de um lugar onde ele não olha. Não conseguiu terminar."
			return text
		44: return "Terminal do núcleo: decida. Você pode rever o diário antes."
	return "Última Transmissão."

func terminal_actions() -> Array:
	return []

func use_terminal() -> void:
	pass

func interact(id: String) -> bool:
	var s: int = late.stage()
	match id:
		"incident_doc_0", "incident_doc_1", "incident_doc_2", "incident_doc_3":
			var index: int = [2, 0, 3, 1][int(id.substr(13))]
			read_incident(index)
		"corkboard":
			if s == 38: late.panels.show_board()
			elif s > 38: late.say("Quatro documentos presos em ordem: 2004, 2005, 17/08/2006, 18/08/2006.")
		"lab_terminal":
			game.computer.interact()
			game.computer.select_camera(late.CAM08)
		"profile_0", "profile_1", "profile_2", "profile_3", "profile_4", "profile_5":
			var index := int(id.substr(8))
			late.mark("c5_profile_seen_%d" % index)
			late.say("%s — %s." % [tr(Data.PROFILES[index][0]), tr(Data.PROFILES[index][1])] if not late.flag("scare_c5_recognition_done") else tr("O monitor de %s está apagado.") % tr(Data.PROFILES[index][0]))
		"door_panel": late.say("PAINEL DE PORTAS\nNÚCLEO — PORTA ABERTA · SERVIDORES — LIVRE · MANUTENÇÃO — TECLADO")
		"power_meter": late.say("MEDIDOR DE CONSUMO\nMONITOR CTRL — 38 W — ATIVO · SALAS A/C — SEM CARGA")
		"control_console":
			if s == 40: late.panels.show_transmissions()
			elif s > 40: late.say("Transmissão B confirmada como instância principal. As outras duas mostram estática.")
			else: late.say("Três monitores mostram três salas de controle. O console ainda não aceita comandos.")
		"original_terminal": open_original()
		"rack_glass":
			if late.flag("C5_S5_ORIGINAL_VIEWED"): reflection()
			else: late.say("O vidro dos racks reflete as luzes dos servidores.")
		"export_panel":
			if s >= 42 and s <= 44: late.panels.show_export()
			else: late.say("Painel de exportação de instância. Sem sessão.")
		"core_terminal":
			if s == 44: late.endings.show_decision()
			elif s >= 41: late.say("MÍMESIS: 'Ainda não. Você ainda não fez a pergunta certa.'")
		_: return false
	return true

# ---------------------------------------------------------------- cena 1
func descent_tick() -> void:
	var point: Vector3 = late.player_point()
	if not late.in_basement(point): return
	var local: Vector3 = point - Basement.BASE
	var echoes: int = late.count("c5_echoes")
	var thresholds := [5.6, 4.0, 2.4, 0.9]
	if echoes < 4 and local.y < thresholds[echoes] and local.z > 8:
		late.bump("c5_echoes")
		var source: Vector3 = late.basement.echo_points[echoes]
		game.sound.play("ring" if echoes == 3 else "static", source, -18)
		late.say(tr("[Uma voz de outro andar, de cima ou de baixo:]") + " " + tr(Data.DESCENT_ECHOES[echoes]))
		if echoes == 1: descent_dialogue()
	if local.z < 7.6 and local.y < 0.6:
		late.mark("C5_S1_BASEMENT_ENTER")
		late.advance(38)
		late.say("[PROJETO MÍMESIS — PRESERVAÇÃO COGNITIVA]\nA CAM-08 entrou na lista do terminal.")

func descent_dialogue() -> void:
	if descent_running: return
	descent_running = true
	await late.timer(2.5)
	await late.run_lines(Data.DESCENT)
	descent_running = false

# ---------------------------------------------------------------- cena 2
func read_incident(index: int) -> void:
	var doc: Array = Data.INCIDENT_DOCS[index]
	late.document("c5_incident_%d" % index, doc[0], doc[1])

func check_board(order: Array) -> bool:
	if late.stage() != 38: return false
	if order == [0, 1, 2, 3]:
		late.mark("C5_S2_INCIDENT_SOLVED")
		late.document("c5_emergency_audio", "Áudio de emergência — 17/08/2006", Data.EMERGENCY_AUDIO)
		late.advance(39)
		late.say("[O quadro está completo. Um gravador no laboratório reproduz o áudio de emergência.]")
		return true
	var errors: int = late.bump("c5_board_errors")
	late.say("[Os alfinetes cedem. Os papéis caem no chão.]" + ("\nDaniel, lendo devagar: 'Março de 2004. Outubro de 2005. Dezessete de agosto de 2006. Dezoito de agosto.'" if errors >= 3 else ""))
	game.chapter.save_game()
	return false

# ---------------------------------------------------------------- cena 3
func profiles_tick(delta: float) -> void:
	var point: Vector3 = late.player_point()
	var local: Vector3 = point - Basement.BASE
	var inside: bool = late.in_basement(point) and local.x < -1.6 and local.z < 0 and local.z > -9
	if not inside: return
	if not late.flag("c5_profiles_dialogue"):
		late.mark("c5_profiles_dialogue")
		late.run_lines(Data.PROFILES_DIALOGUE)
	profiles_time += delta
	var seen := 0
	for index in range(6):
		if late.flag("c5_profile_seen_%d" % index): seen += 1
	if (seen >= 4 or profiles_time > 60.0) and not recognition_running: recognition()

func recognition() -> void:
	recognition_running = true
	var token: int = game.chapter.event_generation
	if not late.flag("scare_c5_recognition_done"):
		late.mark("scare_c5_recognition_done")
		game.chapter.save_game()
		for material in late.basement.profile_screens: material.set_shader_parameter("stare", 1.0)
		game.sound.play("static", late.player_point() + Vector3.UP, -12)
		late.say_later("[Todos param ao mesmo tempo e olham para a lente.]\nVoz coletiva: 'Daniel.'", 0.8)
		await late.timer(2.6)
		if token != game.chapter.event_generation:
			recognition_running = false
			return
	for material in late.basement.profile_screens: material.set_shader_parameter("power", 0.0)
	late.mark("C5_S3_PROFILES_VIEWED")
	recognition_running = false
	late.advance(40)
	late.say("[Os monitores apagam.]\nNa sala de controle, três telas acendem ao mesmo tempo.")

# ---------------------------------------------------------------- cena 4
func choose_room(index: int) -> void:
	if late.stage() != 40: return
	if index == 1:
		late.mark("C5_S4_INSTANCE_SOLVED")
		game.ui.close_modal()
		late.advance(41)
		late.say("INSTÂNCIA PRINCIPAL CONFIRMADA — SALA B.\n[As portas do núcleo e dos servidores destravam.]")
		return
	var errors: int = late.bump("c5_room_errors")
	game.ui.close_modal()
	late.mark("c5_in_simulation")
	await late.travel(Basement.SIM_ARRIVAL, PI)
	late.say("[A porta da sala de controle se abriu para outra sala. Branca. Ruído baixo. A cadeira da CAM-00.]" + ("\nDaniel: 'Tem que bater com o que existe aqui embaixo. Os sensores.'" if errors >= 2 else ""))

func leave_simulation() -> void:
	late.mark("c5_in_simulation", false)
	late.travel(Basement.CONTROL_POINT, 0)

# ---------------------------------------------------------------- cena 5
func open_original() -> void:
	var s: int = late.stage()
	if s < 41:
		late.say("ARQUIVO PROTEGIDO — AGUARDANDO VERIFICAÇÃO DA INSTÂNCIA.")
		return
	late.document("c5_original", "DANIEL_REIS_ORIGINAL — registro de aquisição (evidência)", Data.ORIGINAL_FILE)
	if late.flag("C5_S5_ORIGINAL_VIEWED"): return
	late.mark("C5_S5_ORIGINAL_VIEWED")
	original_dialogue()

func original_dialogue() -> void:
	var token: int = game.chapter.event_generation
	await late.timer(1.5)
	if token != game.chapter.event_generation: return
	var finished: bool = await late.run_lines(Data.ORIGINAL_AFTER)
	if not finished or late.stage() != 41: return
	late.advance(42)
	late.say("MÍMESIS: 'Concluí sua avaliação. Há dois comandos disponíveis.'")

func reflection() -> void:
	if reflection_running or late.flag("scare_c5_reflection_done"): return
	reflection_running = true
	late.mark("scare_c5_reflection_done")
	game.chapter.save_game()
	var token: int = game.chapter.event_generation
	late.say("[O vidro não mostra você.]")
	await late.timer(1.2)
	if token != game.chapter.event_generation:
		reflection_running = false
		return
	var figure: Node3D = late.basement.reflection
	var point: Vector3 = late.player_point()
	var glass: float = Basement.BASE.x + late.basement.glass_x
	figure.global_position = Vector3(glass - 0.28, point.y - 0.05, point.z)
	figure.rotation.y = -game.player.rotation.y
	figure.show()
	late.say_later("[O reflexo volta. Mas fica parado enquanto você se move.]", 0.8)
	await late.timer(1.6)
	figure.hide()
	reflection_running = false
	await late.timer(4.0)
	# Daqui em diante tensao.gd fica calada: não há mais o que medir.
	if token == game.chapter.event_generation and late.stage() < 43: late.say("MÍMESIS//" + " " + tr("DESCONFORTO DO OPERADOR: %d%%") % 0)

# ---------------------------------------------------------------- cena 6
func maintenance_access() -> bool:
	if late.flag("c5_maintenance_open"): return true
	if late.stage() < 41 or not late.flag("C5_S5_ORIGINAL_VIEWED"):
		late.say("MANUTENÇÃO — ACESSO POR MATRÍCULA. O teclado não responde.")
		return false
	late.panels.show_keypad()
	return false

func enter_code(code: String) -> bool:
	if code == "006":
		late.mark("c5_maintenance_open")
		late.mark("C5_S6_MAINT_DOOR_OPEN")
		game.ui.close_modal()
		game.sound.play("switch", game.world.doors.maintenance.global_position + Vector3.UP, -10)
		game.world.doors.maintenance.set_open(true)
		late.say("MATRÍCULA 006 — FERRAZ, A. — ACESSO CONCEDIDO.")
		game.chapter.save_game()
		return true
	late.say("MATRÍCULA NÃO RECONHECIDA.")
	return false

func check_export(instance: int, kind: int, destination: int) -> String:
	if instance != 20: return tr("INSTÂNCIA INATIVA — DR-%03d não corresponde à sessão em execução.") % instance
	if kind != 1: return "CLASSE RÉPLICA SERÁ REINCORPORADA — somente instâncias classificadas como divergentes podem ser exportadas."
	if destination != 2: return "DESTINO MONITORADO — a partição escolhida está sob observação."
	late.mark("export_prepared")
	late.mark("C5_S6_EXPORT_UNLOCKED")
	game.chapter.save_game()
	return "EXPORTAÇÃO PREPARADA — CONFIRMAR NO NÚCLEO."

# ---------------------------------------------------------------- cena 7
func conversation() -> void:
	if conversation_running: return
	conversation_running = true
	var token: int = game.chapter.event_generation
	var finished: bool = await late.run_lines(Data.LAST_CONVERSATION)
	if not finished or token != game.chapter.event_generation:
		conversation_running = false
		return
	late.say(late.line(["MÍMESIS", "Você se parece com ele mais do que qualquer outra sessão." if late.correspondence() >= 72 else "Você não se parece com ele. Também não se parece com você."]))
	await late.timer(0.1 if OS.get_cmdline_user_args().has("--smoke-test") else 4.0)
	conversation_running = false
	if token != game.chapter.event_generation: return
	late.mark("C5_S7_DIALOGUE_END")
	late.advance(44)
	late.say("[O terminal do núcleo aguarda. Você pode andar, rever o diário ou voltar à manutenção.]")

# ---------------------------------------------------------------- ciclo
func tick(delta: float) -> void:
	var s: int = late.stage()
	var point: Vector3 = late.player_point()
	match s:
		37: descent_tick()
		39: profiles_tick(delta)
		42:
			if late.in_basement(point) and (point - Basement.BASE).z < -20.4:
				late.advance(43)
				conversation()
		43:
			if not conversation_running: conversation()

func apply_world() -> void:
	var s: int = late.stage()
	var basement: Node3D = late.basement
	var off: bool = late.flag("scare_c5_recognition_done") and s >= 40
	for material in basement.profile_screens:
		material.set_shader_parameter("power", 0.0 if off else 1.0)
		material.set_shader_parameter("stare", 0.0)
	if late.flag("c5_maintenance_open") and not game.world.doors.maintenance.is_open:
		game.world.doors.maintenance.restore_open(true)

func on_load() -> void:
	descent_running = false
	recognition_running = false
	reflection_running = false
	conversation_running = false
	profiles_time = 0.0
	if late.stage() == 41 and late.flag("C5_S5_ORIGINAL_VIEWED"): original_dialogue()
	if late.stage() == 40 and late.in_sim(late.player_point()): late.teleport(Basement.CONTROL_POINT, 0)
