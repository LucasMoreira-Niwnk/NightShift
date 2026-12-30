extends RefCounted
# Capítulos 3, 4 e 5 e os finais. Mesmo princípio de chapter_two.gd: o
# estado vive em chapter.stage/flags (fonte única do checkpoint), e cada
# capítulo tem seu controlador. Estágios: 19–26 cap. 3 (27 concluído),
# 28–35 cap. 4 (36 concluído), 37–44 cap. 5 (45 epílogo).
const Data = preload("res://scripts/late_data.gd")
const Research = preload("res://scripts/research_floor.gd")
const Basement = preload("res://scripts/basement.gd")
const Idioma = preload("res://scripts/idioma.gd")
const C3 := 19
const C4 := 28
const C5 := 37
const END3 := 27
const END4 := 36
const END5 := 45
const CAM06 := 5
const CAM07 := 6
const CAM08 := 7
const CAM00 := 8
# Evidência-chave → [documento, evento que a concede, título, texto].
const EVIDENCE := {
	"EV_DIVERGENCE_REPORT": ["report2", "c2_final_report_read"],
	"EV_HENRIQUE_TAPE": ["c3_tape", "C3_S5_TEST_BROKEN"],
	"EV_SESSION_019": ["c4_session019", "C4_S4_SESSION_FOUND"],
	"EV_AUGUSTO_RECORDING": ["c4_augusto_tape", "C4_S5_AUGUSTO_FOUND"],
	"EV_DANIEL_ORIGINAL": ["c5_original", "C5_S5_ORIGINAL_VIEWED"],
}

var game: Node
var prepared := false
var three: RefCounted
var four: RefCounted
var five: RefCounted
var endings: RefCounted
var panels: RefCounted
var research: Node3D
var basement: Node3D
var fade: ColorRect
var travelling := false
var ending_active := false
var occupant: Node3D
var desk_light: OmniLight3D
var building_emergency: Array = []
var visor_glass: MeshInstance3D
var visor_figure: Node3D
var wall_note: Label3D

func setup() -> void:
	research = game.world.research
	basement = game.world.basement
	three = preload("res://scripts/chapter_three.gd").new()
	four = preload("res://scripts/chapter_four.gd").new()
	five = preload("res://scripts/chapter_five.gd").new()
	endings = preload("res://scripts/endings.gd").new()
	panels = preload("res://scripts/late_ui.gd").new()
	for part in [three, four, five, endings, panels]:
		part.game = game
		part.late = self
	fade = ColorRect.new()
	fade.name = "TransitionFade"
	fade.color = Color(0, 0, 0, 0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.ui.add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	install_building_details()
	for id in ["research_portal", "basement_portal", "basement_return", "fake_door", "fake_exit", "loop_back", "loop_far", "sim_exit"]:
		var door: Node = game.world.doors[id]
		door.override_action = portal.bind(id)
	game.world.doors.research_gate.override_action = func() -> bool: return three.gate_override()
	game.world.doors.security.operated.connect(func(opened: bool): four.security_door(opened))
	prepared = true
	# Atalho do Jogar.cmd: --capitulo=N comeca direto no capitulo N.
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capitulo="): call_deferred("pular_para", int(arg.get_slice("=", 1)))

func pular_para(numero: int) -> void:
	match numero:
		2:
			# O cap. 1 termina na segurança; o 2 não teleporta.
			teleport(Vector3(-6.5, 0.05, 0.6), 0)
			game.chapter.act_two.begin()
		3: three.begin()
		4: four.begin()
		5: five.begin()
	print("CAPITULO_INICIAL ", numero, " stage=", game.chapter.stage, " pos=", game.player.global_position)

# Peças no prédio real usadas pelos capítulos 4 e 5: visor da porta de
# emergência, luminária de mesa interativa, luzes vermelhas da rota de
# contenção, o "ocupante" e a anotação de Henrique.
func install_building_details() -> void:
	var world: Node3D = game.world
	var emergency: Node3D = world.objects.emergency
	visor_glass = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.32, 0.3)
	visor_glass.mesh = quad
	visor_glass.position = Vector3(-0.072, 0.5, 0.0)
	visor_glass.rotation.y = -PI / 2
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.72, 0.82, 0.8)
	material.emission_enabled = true
	material.emission = Color(0.78, 0.9, 0.86)
	material.emission_energy_multiplier = 0.9
	visor_glass.material_override = material
	emergency.add_child(visor_glass)
	visor_glass.hide()
	visor_figure = Node3D.new()
	emergency.add_child(visor_figure)
	visor_figure.position = Vector3(-0.074, 0.48, 0.02)
	var head := preload("res://scripts/art.gd").box(visor_figure, Vector3(0, 0.05, 0), Vector3(0.01, 0.09, 0.07), Color(0.02, 0.025, 0.03))
	var torso := preload("res://scripts/art.gd").box(visor_figure, Vector3(0, -0.1, 0), Vector3(0.01, 0.14, 0.17), Color(0.02, 0.025, 0.03))
	head.layers = 4
	torso.layers = 4
	visor_figure.hide()
	wall_note = world.add_sign("VOCÊ OLHOU ANTES. BOM.\n— H.", Vector3(-1.88, 1.55, 1.2), PI / 2)
	wall_note.pixel_size = 0.0011
	wall_note.modulate = Color(0.25, 0.22, 0.18)
	wall_note.hide()
	var lamp: StaticBody3D = world.item("desk_lamp", "Ligar / desligar luminária de mesa", Vector3(-7.3, 1.55, -1.42), Vector3(0.22, 0.3, 0.22), Color.WHITE, false)
	lamp.collision_layer = 0
	for light in world.interior_lights:
		if light is OmniLight3D and light.position.is_equal_approx(Vector3(-7.15, 1.65, -1.0)): desk_light = light
	for point in [Vector3(-13.0, 4.4, -5.0), Vector3(-13.0, 4.4, 1.0), Vector3(-10.0, 2.7, 1.5), Vector3(-9.5, 2.7, -7.0), Vector3(-5.0, 2.75, 0.5)]:
		var red := OmniLight3D.new()
		red.light_color = Color(1, 0.09, 0.04)
		red.light_energy = 0.8
		red.omni_range = 6.0
		red.visible = false
		world.emergency_root.add_child(red)
		red.global_position = point
		building_emergency.append(red)
		world.emergency_lights.append(red)
	occupant = world.humanoid(Color(0.19, 0.28, 0.24))
	world.upper.mesh_layers(occupant, 1)
	occupant.position = Vector3(-5.15, -0.32, 0.2)
	occupant.scale = Vector3(1, 0.86, 1)
	occupant.hide()

# ------------------------------------------------------------ utilidades
func chapter() -> Node:
	return game.chapter

func stage() -> int:
	return game.chapter.stage

func flag(id: String) -> bool:
	return game.chapter.has_flag(id)

func mark(id: String, value = true) -> void:
	game.chapter.flags[id] = value

func count(id: String) -> int:
	return int(game.chapter.flags.get(id, 0))

func bump(id: String) -> int:
	var value := count(id) + 1
	game.chapter.flags[id] = value
	return value

func say(text: String) -> void:
	game.chapter.say(text)

# A voz do sistema muda quando o módulo SV-2 é ejetado (cap. 4, cena 5).
func speaker(name: String) -> String:
	if name == "Augusto" and str(game.chapter.flags.get("system_voice", "augusto")) == "mimesis": return "MÍMESIS"
	return name

func line(entry: Array) -> String:
	var name := speaker(entry[0])
	var text: String = tr(entry[1])
	if text.begins_with("["): return name + ": " + text
	return tr("%s: '%s'") % [name, text]

func vesper(text: String) -> void:
	say("VESPER// " + Idioma.t(text))

# Legenda atrasada: o jogador vê ou ouve primeiro, e só depois lê.
func say_later(text: String, seconds: float) -> void:
	var token: int = game.chapter.event_generation
	await timer(seconds)
	if token == game.chapter.event_generation: say(text)

func timer(seconds: float) -> void:
	await game.get_tree().create_timer(seconds, false).timeout

# Diálogo legendado em sequência. Carregar um checkpoint no meio cancela.
func run_lines(sequence: Array, gap: float = -1.0) -> bool:
	var token: int = game.chapter.event_generation
	for entry in sequence:
		say(line(entry))
		var wait := gap if gap > 0 else clampf(1.6 + str(entry[1]).length() * 0.045, 2.2, 5.0)
		if OS.get_cmdline_user_args().has("--smoke-test"): wait = 0.05
		await timer(wait)
		if token != game.chapter.event_generation: return false
	return true

func document(id: String, heading: String, content: String) -> void:
	game.chapter.collect_document(id, heading, content)

func advance(next: int) -> void:
	game.chapter.advance(next)

func in_box(point: Vector3, origin: Vector3, x0: float, x1: float, z0: float, z1: float, y0: float = -4.0, y1: float = 4.0) -> bool:
	var local := point - origin
	return local.x > x0 and local.x < x1 and local.z > z0 and local.z < z1 and local.y > y0 and local.y < y1

func in_research(point: Vector3) -> bool:
	return in_shaft(point) or in_box(point, Research.RESEARCH, -8, 8.2, -14.2, 8.2, -0.5, 3.6)

# Lance extra, entre a porta do patamar do 2º andar e a porta de crachá.
func in_shaft(point: Vector3) -> bool:
	return point.x < -8 and game.world.staircases.is_extra(point)

func in_loop(point: Vector3) -> bool:
	return in_box(point, Research.LOOP, -3, 3, -30, 2)

func in_fake(point: Vector3) -> bool:
	return in_box(point, Research.FAKE, -9, 9, 3, 16)

func in_basement(point: Vector3) -> bool:
	return in_box(point, Basement.BASE, -10, 10, -33, 19, -2, 10)

func in_sim(point: Vector3) -> bool:
	return in_box(point, Basement.SIM, -4, 4, -4, 4)

func in_white(point: Vector3) -> bool:
	return in_box(point, Basement.WHITE, -4, 4, -4, 4)

func player_point() -> Vector3:
	return game.player.global_position

# Transição por porta: escurece, desloca o jogador e devolve o controle.
func travel(point: Vector3, yaw: float, sound: bool = true) -> void:
	if travelling: return
	travelling = true
	game.set_player_control(false)
	if sound and game.sound != null: game.sound.play("door_open", player_point() + Vector3.UP, -16, false)
	var smoke := OS.get_cmdline_user_args().has("--smoke-test")
	if not smoke:
		var tween := game.create_tween()
		tween.tween_property(fade, "color:a", 1.0, 0.35)
		await tween.finished
	teleport(point, yaw)
	await game.get_tree().physics_frame
	if sound and game.sound != null: game.sound.play("door_close", point + Vector3.UP, -18, false)
	if not smoke:
		var back := game.create_tween()
		back.tween_property(fade, "color:a", 0.0, 0.45)
		await back.finished
	travelling = false
	game.set_player_control(not game.ui.modal and not game.ui.paused and not game.ui.ending and not game.computer.active)
	game.chapter.refresh()
	game.chapter.save_game()

func teleport(point: Vector3, yaw: float) -> void:
	game.player.global_position = point
	game.player.velocity = Vector3.ZERO
	game.player.rotation.y = yaw
	game.player.camera.rotation.x = 0

# ------------------------------------------------------------ portas
func portal(id: String) -> bool:
	if travelling: return true
	var s := stage()
	match id:
		"research_portal":
			# Porta de verdade: devolver false deixa a folha abrir.
			var inside := in_research(player_point())
			if not portal_exists(): say("Uma porta onde antes havia só parede. Trancada.")
			elif s == 34 and not inside: say("A porta não abre por este lado durante a contenção.")
			elif s == 25 and inside and not flag("c3_loop_exited"): three.enter_loop()
			else: return false
		"basement_portal":
			# O F4 (build de teste) entra a qualquer hora, sem destrancar na história.
			if not flag("subsolo_unlocked") and not Engine.get_main_loop().has_meta("debug_free_roam"): say("SUBSOLO — ACESSO PROIBIDO.\nO protocolo é claro: não tente acessar o subsolo.")
			else: travel(Basement.ARRIVAL, 0)
		"basement_return":
			if ending_active: say("A porta não abre.")
			else: travel(Vector3(-9.3, 0.05, -4.0), PI / 2)
		"fake_door": four.enter_fake()
		"fake_exit": four.leave_fake()
		"loop_back": say("A porta não abre por este lado.")
		"loop_far": say("A porta está longe demais. Ela continua longe.")
		"sim_exit": five.leave_simulation()
	return true

# 1 libera, 0 nega, -1 não é uma porta destes capítulos.
func can_open(id: String) -> int:
	if not prepared: return -1
	var s := stage()
	match id:
		"rh", "hist_archive":
			if s == 34:
				say("Trancada. Contenção em andamento — siga as luzes vermelhas.")
				return 0
			return 1
		"observation", "equipment":
			if s < 22:
				say("Fechadura eletrônica: VERMELHA. O registro de acesso desta sala está fechado.")
				return 0
			if s == 34:
				say("Trancada. Contenção em andamento — siga as luzes vermelhas.")
				return 0
			return 1
		"fake_entrance":
			say("A porta não abre. Do outro lado, só chuva e escuro. Nenhuma rua.")
			return 0
		"lab", "profiles", "control": return 1
		"servers":
			if s < 40:
				say("Servidores: acesso bloqueado até a verificação da instância.")
				return 0
			return 1
		"core":
			if s < 41 or (s == 44 and ending_active):
				say("NÚCLEO — PORTA ABERTA. A porta, porém, não se move.")
				return 0
			return 1
		"maintenance": return 1 if five.maintenance_access() else 0
		"service_exit", "security":
			if s == 45 and ending_active and str(game.chapter.flags.get("ending_selected", "")) == "B": return 1
	return -1

# ------------------------------------------------------------ roteamento
func chapter_number() -> int:
	var s := stage()
	if s >= C5: return 5
	if s >= C4: return 4
	if s >= C3: return 3
	return 2 if s >= 9 else 1

func scene_index() -> int:
	var s := stage()
	if s >= C5: return s - C5
	if s >= C4: return s - C4
	return s - C3

func titles() -> Array:
	return [Data.TITLES_3, Data.TITLES_4, Data.TITLES_5][chapter_number() - 3]

func objective() -> String:
	if ending_active: return endings.objective()
	var s := stage()
	if s >= C5: return five.objective()
	if s >= C4: return four.objective()
	return three.objective()

func interact(id: String) -> bool:
	if not prepared: return false
	if ending_active and endings.interact(id): return true
	if id == "desk_lamp": return four.toggle_desk_lamp()
	if id.begins_with("export_note_"): return collect_export_note(id)
	var s := stage()
	if s < C3: return false
	if s >= C5 and five.interact(id): return true
	if s >= C4 and s < C5 and four.interact(id): return true
	if three.interact(id): return true
	match id:
		"report": say("A impressora está parada. Nenhum relatório novo.")
		"phone": say("O telefone da recepção não tem linha.")
		"recorder": say("Gravação 001. Você já sabe o que ela diz — ou o que ela deveria dizer.")
		"emergency": say("Saída de emergência: fechada. Barra de segurança intacta.")
		"breakers": say("Quadro do térreo estável. O circuito D continua isolado.")
		_: return false
	return true

func collect_export_note(id: String) -> bool:
	var index := int(id.substr(12))
	document("export_%d" % index, ["Nota de exportação de Henrique — 1/3", "Nota de exportação de Henrique — 2/3", "Nota de exportação de Henrique — 3/3"][index - 1], [Data.EXPORT_1, Data.EXPORT_2, Data.EXPORT_3][index - 1])
	return true

func export_fragments() -> int:
	var total := 0
	for index in [1, 2, 3]:
		if game.chapter.documents.has("export_%d" % index): total += 1
	return total

func use_terminal() -> bool:
	if not prepared or stage() < C3: return false
	if ending_active: return true
	var s := stage()
	if s >= C5: five.use_terminal()
	elif s >= C4: four.use_terminal()
	else: three.use_terminal()
	return true

# Botões contextuais do console: [rótulo, ação].
func terminal_actions() -> Array:
	if not prepared or ending_active: return []
	var s := stage()
	if s >= C5: return five.terminal_actions()
	if s >= C4: return four.terminal_actions()
	if s >= C3: return three.terminal_actions()
	return []

func tick(delta: float) -> void:
	if not prepared: return
	var s := stage()
	if ending_active:
		endings.tick(delta)
		return
	if s >= C3 and s < C4: three.tick(delta)
	elif s >= C4 and s < C5: four.tick(delta)
	elif s >= C5: five.tick(delta)
	panels.tick(delta)
	sync_sector_clocks()
	if not research.portal_panel.visible and portal_exists(): research.set_portal(true)
	seal_research()

# A porta do lance extra aparece no estágio 20. O F4 (build de teste) atravessa
# parede e chega lá antes: quem está dentro sempre tem por onde sair.
func portal_exists() -> bool:
	return stage() >= 20 or Engine.get_main_loop().has_meta("debug_free_roam") or in_research(player_point())

# O 3º andar tem portas reais: uma folha esquecida aberta deixaria sair a pé do
# corredor repetido (25) e da validação (33). Fecham sozinhas, fora do vão.
func seal_research() -> void:
	if not ((stage() == 25 and not flag("c3_loop_exited")) or stage() == 33): return
	if travelling or not in_research(player_point()): return
	for id in ["research_gate", "research_portal"]:
		var door: Node3D = game.world.doors[id]
		if door.is_open and not door.moving and not door.viewer_in_doorway(): door.set_open(false)

func sync_sector_clocks() -> void:
	var now: String = game.world.clocks[0].displayed_time
	if research.research_clock.displayed_time != now: research.research_clock.set_time(now)
	if basement.lab_clock.displayed_time != now: basement.lab_clock.set_time(now)

func apply_world() -> void:
	if not prepared: return
	var s := stage()
	research.set_portal(portal_exists())
	game.world.objects.desk_lamp.collision_layer = 1 if s >= C4 else 0
	var red := s == 34
	for light in game.world.emergency_lights: light.visible = red
	visor_glass.visible = s >= 29 and s <= 31
	visor_figure.visible = s >= 29 and s <= 31 and flag("c4_outside_visible")
	wall_note.visible = flag("c4_henrique_wall_note") and s < C5
	occupant.visible = false
	research.lock_light.material_override.albedo_color = Color(0.1, 0.85, 0.3) if s >= 22 else Color(0.95, 0.08, 0.04)
	research.lock_light.material_override.emission = research.lock_light.material_override.albedo_color
	if s >= C3:
		three.apply_world()
		four.apply_world()
		five.apply_world()
		game.world.set_time(narrative_time())

func narrative_time() -> String:
	var s := stage()
	if s >= C5:
		if s >= 40: return "04:23"
		return "04:00"
	if s >= C4:
		if s >= END4: return "04:00"
		return ["03:00", "03:04", "03:11", "03:19", "03:26", "03:33", "03:41", "03:52"][s - C4]
	if s >= END3: return "03:00"
	if s == 25: return "02:17" if count("loop_pass") >= 1 else "02:44"
	return ["02:00", "02:05", "02:13", "02:21", "02:28", "02:36", "02:44", "02:56"][s - C3]

func on_load() -> void:
	if not prepared: return
	travelling = false
	fade.color.a = 0.0
	ending_active = false
	game.crt_overlay_layer.visible = true
	three.on_load()
	four.on_load()
	five.on_load()
	endings.on_load()
	reconstruct_evidence()

func zone(point: Vector3) -> String:
	if in_loop(point): return "PESQUISA / CORREDOR"
	if in_fake(point): return "RECEPÇÃO"
	if in_research(point):
		var local := point - Research.RESEARCH
		if in_shaft(point): return "ESCADA / SEM REGISTRO"
		if local.x < -1.5 and (local.z > -3.2 or local.z < -5): return "3º / RECURSOS HUMANOS" if local.z > -5 else "3º / ARQUIVO HISTÓRICO"
		if local.x > 1.5: return "3º / OBSERVAÇÃO" if local.z > -3 else "3º / EQUIPAMENTOS"
		return "3º / CORREDOR DE PESQUISA"
	if in_basement(point):
		var local := point - Basement.BASE
		if local.z > 8: return "ESCADARIA / SUBSOLO"
		if local.z < -20: return "SUBSOLO / NÚCLEO"
		if local.x < -1.5: return "SUBSOLO / LABORATÓRIO" if local.z > 0 else ("SUBSOLO / PERFIS" if local.z > -9 else "SUBSOLO / SERVIDORES")
		if local.x > 1.5: return "SUBSOLO / CONTROLE" if local.z > -2 else "SUBSOLO / MANUTENÇÃO"
		return "SUBSOLO / CONTENÇÃO"
	if in_sim(point): return "LOCALIZAÇÃO DESCONHECIDA"
	if in_white(point): return ""
	return ""

# ------------------------------------------------------------ câmeras
func available_cameras() -> Array:
	var list := [0, 1, 2, 3, 4]
	var s := stage()
	if s >= 20: list.append_array([CAM06, CAM07])
	if s >= 38: list.append(CAM08)
	if s == 30: list.append(CAM00)
	return list

func camera_changed(index: int, previous: int) -> void:
	if not prepared: return
	four.camera_changed(index, previous)

func zoom_changed(zoomed: bool) -> void:
	if prepared: four.zoom_changed(zoomed)

# ------------------------------------------------------------ gravações
func owns_recording(kind: String) -> bool:
	return kind in ["h2006_a", "h2006_b", "h2006_c", "h2006_d", "infinite"]

func setup_recording(player: Node, kind: String) -> void:
	three.setup_recording(player, kind)

func pose_recording(player: Node) -> void:
	three.pose_recording(player)

func recording_label(player: Node) -> String:
	return three.recording_label(player)

func recording_finished(kind: String) -> void:
	three.recording_finished(kind)

# ------------------------------------------------- evidência e comportamento
func has_evidence(id: String) -> bool:
	return game.chapter.documents.has(EVIDENCE[id][0])

func evidence_text(id: String) -> Array:
	match id:
		"EV_DIVERGENCE_REPORT": return ["Ocorrência 002 — Divergência temporal", preload("res://scripts/chapter_two_data.gd").report(flag("future_event_resisted"))]
		"EV_HENRIQUE_TAPE": return ["Fita de Henrique", Data.TAPE]
		"EV_SESSION_019": return ["Crachá — sessão 019", Data.ENVELOPES.envelope_019[1]]
		"EV_AUGUSTO_RECORDING": return ["Gravação original de Augusto", Data.AUGUSTO_TAPE]
		"EV_DANIEL_ORIGINAL": return ["DANIEL_REIS_ORIGINAL", Data.ORIGINAL_FILE]
	return ["", ""]

# Save antigo ou interrompido: se o evento já ocorreu e a evidência sumiu,
# ela volta ao diário (com aviso no log), sem abrir a janela de leitura.
func reconstruct_evidence() -> void:
	var chapter: Node = game.chapter
	for id in EVIDENCE:
		var doc: String = EVIDENCE[id][0]
		var event: String = EVIDENCE[id][1]
		var done: bool = flag(event) or (id == "EV_DIVERGENCE_REPORT" and stage() >= 18)
		if done and not chapter.documents.has(doc):
			var text := evidence_text(id)
			chapter.documents.append(doc)
			if not chapter.flags.has("document_records"): chapter.flags.document_records = {}
			chapter.flags.document_records[doc] = text
			push_warning("EvidenceManager: evidência %s reconstruída a partir de %s" % [id, event])
	if flag("C3_S5_TEST_BROKEN") and not flag("henrique_tape"): mark("henrique_tape")
	if flag("C4_S4_SESSION_FOUND") and not flag("session_badge"): mark("session_badge")
	if flag("C4_S5_AUGUSTO_FOUND") and not flag("augusto_tape"): mark("augusto_tape")

# Correspondência: valor narrativo (64–79), calculado sempre a partir das
# escolhas salvas, para nunca somar duas vezes após carregar.
func correspondence() -> int:
	var value := 68
	if stage() >= C3 and flag("C3_S1_MATCH_TICK"): value += 1
	if flag("C3_S8_FINAL_RECORDING") or stage() >= END3:
		if flag("future_event_resisted"): value += 2
		if flag("answered_000"): value += 1
		if flag("C3_S5_TEST_BROKEN") and count("c3_test_answers") <= 1: value += 1
	match str(game.chapter.flags.get("exit_door_choice", "")):
		"obey": value -= 1
		"investigate": value += 1
		"resist": value += 2
	if flag("C4_S6_VALIDATION_ABORTED"): value += 2
	return clampi(value, 64, 79)
