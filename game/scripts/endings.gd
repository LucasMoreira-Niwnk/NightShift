extends RefCounted
# EndingManager: A e B sempre disponíveis; C calculado a partir das
# evidências e do evento de exportação (nenhuma variável "final_c" salva).
const Data = preload("res://scripts/late_data.gd")
const Basement = preload("res://scripts/basement.gd")
const FINAL_C_EVIDENCE := ["EV_DIVERGENCE_REPORT", "EV_HENRIQUE_TAPE", "EV_AUGUSTO_RECORDING", "EV_DANIEL_ORIGINAL"]
var game: Node
var late: RefCounted
var running := false
var epilogue := ""
var dawn: OmniLight3D
var computer_read := false

func progress_path() -> String:
	return "user://progress-test.cfg" if OS.get_cmdline_user_args().has("--smoke-test") else "user://progress.cfg"

func available() -> Array:
	var result := ["A", "B"]
	if final_c_ready(): result.append("C")
	return result

func final_c_ready() -> bool:
	for id in FINAL_C_EVIDENCE:
		if not late.has_evidence(id):
			if late.flag("C5_S6_EXPORT_UNLOCKED"): push_warning("EndingManager: exportação preparada sem a evidência " + id)
			return false
	return late.flag("C5_S6_EXPORT_UNLOCKED")

func endings_seen() -> Array:
	var file := ConfigFile.new()
	if file.load(progress_path()) != OK: return []
	var seen = file.get_value("progress", "endings_seen", [])
	return seen if seen is Array else []

func record(ending: String) -> void:
	var seen := endings_seen()
	if not seen.has(ending): seen.append(ending)
	seen.sort()
	var file := ConfigFile.new()
	file.load(progress_path())
	file.set_value("progress", "endings_seen", seen)
	file.save(progress_path())

func show_decision() -> void:
	if running or late.stage() != 44: return
	late.panels.show_decision(available())

# Grava o checkpoint C5_CP_DECISION antes da confirmação: carregar volta aqui.
func choose(ending: String) -> void:
	if running or late.stage() != 44 or not available().has(ending): return
	game.chapter.flags.ending_pending = ending
	game.chapter.save_game()
	late.panels.show_confirm(ending)

func confirm(ending: String) -> void:
	if running or late.stage() != 44 or not available().has(ending): return
	running = true
	late.ending_active = true
	game.chapter.flags.ending_selected = ending
	game.chapter.flags.erase("ending_pending")
	game.ui.close_modal()
	record(ending)
	game.chapter.stage = late.END5
	game.chapter.refresh()
	match ending:
		"A": ending_a()
		"B": ending_b()
		"C": ending_c()

func cancel() -> void:
	game.chapter.flags.erase("ending_pending")
	game.ui.close_modal()

func objective() -> String:
	match epilogue:
		"A": return "A porta de vidro da recepção está aberta."
		"B": return "Seu turno começa à meia-noite. Há um gravador na sala de segurança."
		"C": return "Não há câmeras aqui."
	return ""

func interact(id: String) -> bool:
	if epilogue == "B" and id == "recorder":
		late.say(Data.EPILOGUE_B_VOICE)
		epilogue = ""
		finish_after(7.0)
		return true
	if epilogue == "C" and id == "white_computer":
		if not computer_read:
			computer_read = true
			game.ui.document("DANIEL_REIS_ORIGINAL — ÚLTIMA GRAVAÇÃO", Data.LAST_RECORDING)
			game.world.objects.white_computer.prompt = "Desligar o computador"
		else:
			game.sound.play("switch", game.world.objects.white_computer.global_position, -14)
			late.say("[A tela apaga. Lá fora, o dia continua começando.]")
			epilogue = ""
			finish_after(3.0)
		return true
	if epilogue != "":
		if id in ["phone", "report", "breakers", "emergency", "logbook", "maintenance"]:
			late.say("Não há mais nada para registrar.")
			return true
	return epilogue != "" and id != "envelope"

func tick(_delta: float) -> void:
	if epilogue == "A" and game.player.global_position.z > 12.7 and absf(game.player.global_position.x) < 3.0:
		epilogue = ""
		finish_a()

func wait(seconds: float) -> bool:
	var token: int = game.chapter.event_generation
	await late.timer(0.05 if OS.get_cmdline_user_args().has("--smoke-test") else seconds)
	return token == game.chapter.event_generation

# ------------------------------------------------------------ Final A
func ending_a() -> void:
	if not await late.run_lines(Data.ENDING_A): return
	late.say("[ENCERRAR MÍMESIS — CONFIRMADO]")
	for light in late.basement.basement_lights:
		light.visible = false
		game.sound.play("switch", light.global_position, -18)
		if not await wait(0.5): return
	for index in range(late.basement.profile_screens.size()):
		late.basement.profile_screens[index].set_shader_parameter("power", 0.0)
	late.say("[Na sala de perfis, os funcionários somem um por um. Henrique é o último.]\nHenrique: 'Obrigado.'")
	if not await wait(4.5): return
	game.world.set_interior_power(true)
	game.world.set_time("05:58")
	game.world.doors.entrance.restore_open(true)
	dawn = OmniLight3D.new()
	dawn.light_color = Color(1.0, 0.8, 0.6)
	dawn.light_energy = 2.2
	dawn.omni_range = 14
	game.world.emergency_root.add_child(dawn)
	dawn.global_position = Vector3(0, 3.0, 16)
	await late.travel(Vector3(0, 0.05, 6.5), PI)
	epilogue = "A"
	game.chapter.refresh()
	late.say("[Você sobe sem nenhuma interferência. A porta de vidro está aberta. O dia começa a nascer.]")

func finish_a() -> void:
	game.set_player_control(false)
	var white := ColorRect.new()
	white.color = Color(1, 1, 1, 0)
	white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.ui.add_child(white)
	white.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tween := game.create_tween()
	tween.tween_property(white, "color:a", 1.0, 0.05 if OS.get_cmdline_user_args().has("--smoke-test") else 2.0)
	await tween.finished
	white.queue_free()
	late.panels.show_epilogue("Final A — O Desligamento", Data.EPILOGUE_A, "CAM-?? · 15/11/2008 · 06:12:17\n[A imagem congela por um instante com a moldura de uma câmera.]")

# ------------------------------------------------------------ Final B
func ending_b() -> void:
	if not await late.run_lines(Data.ENDING_B): return
	game.world.set_time("00:00")
	await late.travel(Vector3(-6.5, 0.05, 0.6), 0)
	late.say("NOVO OPERADOR DETECTADO\nSUPERVISOR RESPONSÁVEL: DANIEL REIS\n[Na CAM-01, alguém entra na recepção.]")
	game.computer.console.set_contaminated(true, "NOVO OPERADOR DETECTADO\nSUPERVISOR RESPONSÁVEL: DANIEL REIS")
	if not await wait(5.0): return
	game.computer.console.set_contaminated(false)
	game.player.equip_flashlight(false)
	game.world.doors.entrance.restore_open(false)
	game.world.doors.security.restore_open(true)
	await late.travel(Vector3(0, 0.05, 15.0), 0)
	epilogue = "B"
	game.chapter.refresh()
	late.say("15/11/2008 — 00:00\nFuncionário: 'Alô? Tem alguém aqui?'")

# ------------------------------------------------------------ Final C
func ending_c() -> void:
	if not await late.run_lines(Data.ENDING_C): return
	late.say("[EXPORTAR INSTÂNCIA — DR-020 — DIVERGENTE — PARTIÇÃO B]")
	for bus in ["Ambiente", "Musicas"]:
		var index := AudioServer.get_bus_index(bus)
		if index >= 0: AudioServer.set_bus_mute(index, true)
	late.say("[Os sons se apagam primeiro.]")
	if not await wait(2.0): return
	for rack in late.basement.core_room.get_children():
		if not "Rack" in rack.name: continue
		rack.hide()
		if not await wait(0.12): return
	late.basement.core_room.hide()
	late.say("[Depois os objetos. Depois as paredes.]")
	late.basement.root_base.hide()
	if not await wait(1.5): return
	game.crt_overlay_layer.visible = false
	await late.travel(Basement.WHITE_ARRIVAL, 0, false)
	for bus in ["Ambiente", "Musicas"]:
		var index := AudioServer.get_bus_index(bus)
		if index >= 0: AudioServer.set_bus_mute(index, false)
	epilogue = "C"
	game.chapter.refresh()
	late.say("[Uma sala branca. Uma cadeira, uma janela, um computador. Pela primeira vez, nenhuma câmera.]")

# ------------------------------------------------------------ créditos
func finish_after(seconds: float) -> void:
	if not await wait(seconds): return
	late.panels.show_credits()

func on_load() -> void:
	running = false
	epilogue = ""
	computer_read = false
	if dawn != null and is_instance_valid(dawn): dawn.queue_free()
	dawn = null
	late.basement.root_base.show()
	late.basement.core_room.show()
	for rack in late.basement.core_room.get_children(): rack.show()
	# O Final A apaga o subsolo por setores; carregar devolve o estado da rede
	# (inclusive o apagão dos capítulos 1, 2 e da contenção).
	game.world.set_interior_power(game.world.interior_powered)
	for bus in ["Ambiente", "Musicas"]:
		var index := AudioServer.get_bus_index(bus)
		if index >= 0: AudioServer.set_bus_mute(index, false)
	game.world.objects.white_computer.prompt = "Usar computador"
	game.chapter.flags.erase("ending_pending")
