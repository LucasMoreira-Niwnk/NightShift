extends Node
# NIGHTSHIFT — TENSÃO: número invisível de 0 a 1 que sai da história e alimenta o
# som (soundscape.gd) e a imagem (discomfort.gd). Nunca pune, bloqueia ou mata.
# Os sustos são percebidos pelas flags que eles já gravam no checkpoint.
# ponytail: o nível não é salvo; carregar um checkpoint recomeça calmo.

const SUSTOS := ["patrol_event", "chair_moved", "technical_knocks", "corridor_knocks", "voice_shadow_seen", "answered_000", "scare_c3_observer_done", "C3_S6_WHISPER", "C3_S7_LOOP_FIGURE", "scare_c4_cam00_done", "scare_c4_occupant_done", "scare_c5_recognition_done"]
# Trechos longos sem ameaça: TI, RH, gravações de 2006, envelopes, ficha do Augusto.
const PARADOS := [12, 20, 21, 31, 32]
const POR_TRECHO := 2
const INTERVALO := 60.0
const LEGENDAS := ["[Passos se aproximam por trás e param. Não há ninguém.]", "[Uma porta se fecha, longe daqui.]", "[Algo pesado é arrastado, longe daqui.]", "[Um telefone toca uma vez, longe daqui, e para.]"]

var game: Node
var nivel := 0.0
var espera := INTERVALO
var etapa := -1
var geracao := -1
var contados := 0
var ecos_no_trecho := 0
var proximo_eco := randi() % 4
var ecos_ativos := not OS.get_cmdline_user_args().has("--smoke-test")

func _process(delta: float) -> void:
	if game.main_menu != null and game.main_menu.active: return
	var chapter: Node = game.chapter
	acompanhar(chapter)
	if calado():
		nivel = 0.0
		return
	nivel = clampf(nivel + variacao(chapter) * delta, 0.0, 1.0)
	espera = maxf(0.0, espera - delta)
	if ecos_ativos and pode_ecoar(chapter): ecoar()
	revelar(chapter)

# Depois do reflexo (cap. 5) não sobra tensão nenhuma: só silêncio.
func calado() -> bool:
	return game.chapter.has_flag("scare_c5_reflection_done")

# Quanto o jogador sente; zero com o sistema desligado nas configurações.
func forca() -> float:
	return nivel if game.discomfort != null and game.discomfort.enabled else 0.0

# O que o terminal diz ter medido, em porcentagem.
func leitura() -> int:
	return 0 if calado() else int(round(12.0 + nivel * 85.0))

func acompanhar(chapter: Node) -> void:
	var total := SUSTOS.filter(func(id): return chapter.has_flag(id)).size()
	if geracao != chapter.event_generation:
		geracao = chapter.event_generation
		nivel = 0.0
		espera = INTERVALO
	else:
		if total > contados: nivel = minf(1.0, nivel + 0.35)
		# Etapa nova = enigma ou tarefa resolvida: alívio.
		if chapter.stage > etapa: nivel = maxf(0.0, nivel - 0.2)
	if chapter.stage != etapa: ecos_no_trecho = 0
	contados = total
	etapa = chapter.stage

# Quanto a tensão muda por segundo.
func variacao(chapter: Node) -> float:
	var sobe := 0.0
	if not game.world.interior_powered: sobe += 0.015 if game.player.flashlight.visible else 0.03
	if vendo_vulto(): sobe += 0.12
	if game.sound.stare_time >= game.sound.MONITOR_STARE_DELAY: sobe += 0.012
	if chapter.stage in PARADOS and nivel < 0.6: sobe += 0.012
	if sobe > 0.0: return sobe
	return -0.06 if game.world.in_security(game.player.global_position) else -0.02

func vendo_vulto() -> bool:
	var figure: Node3D = game.world.figure
	if not figure.is_visible_in_tree(): return false
	var eye: Camera3D = game.player.camera
	var toward: Vector3 = figure.global_position + Vector3.UP * 1.2 - eye.global_position
	return toward.length() < 25.0 and (-eye.global_transform.basis.z).dot(toward.normalized()) > 0.6 and not game.sound.occluded(eye.global_position + toward * 0.95)

func livre() -> bool:
	return game.player.controls_enabled and not game.ui.modal and not game.ui.ending and not game.computer.active and not game.chapter.late.travelling and game.ui.message_age > 6.0

func pode_ecoar(chapter: Node) -> bool:
	return forca() >= 0.55 and espera <= 0.0 and chapter.stage in PARADOS and ecos_no_trecho < POR_TRECHO and livre()

# Som distante ou alarme falso: alivia a tensão sem mostrar nada.
func ecoar() -> void:
	var token: int = game.chapter.event_generation
	var qual := proximo_eco
	proximo_eco = (proximo_eco + 1) % LEGENDAS.size()
	ecos_no_trecho += 1
	espera = INTERVALO
	nivel = maxf(0.0, nivel - 0.35)
	var origem: Vector3 = game.player.global_position
	var costas: Vector3 = game.player.global_transform.basis.z
	var lado: Vector3 = game.player.global_transform.basis.x
	match qual:
		0:
			for distancia in [8.0, 6.4, 4.8, 3.2]:
				game.sound.play("step", origem + costas * distancia, -12)
				await game.get_tree().create_timer(0.6, false).timeout
				if token != game.chapter.event_generation: return
		1: game.sound.play("door_close", origem + costas * 9.0 + lado * 5.0, -8)
		2: game.sound.play("drag", origem + costas * 7.0 - lado * 6.0, -10)
		3: game.sound.play("ring", origem + costas * 10.0 + lado * 8.0, -12)
	# O som vem antes; a legenda, só depois.
	game.chapter.late.say_later(LEGENDAS[qual], 1.5)

# Cap. 4: lido o envelope que promete "reduzir o desconforto", o prédio mostra que mede.
func revelar(chapter: Node) -> void:
	if chapter.has_flag("c4_desconforto_medido") or not chapter.documents.has("c4_envelope_020") or not chapter.stage in [31, 32]: return
	if game.ui.modal or game.ui.message_age < 3.0: return
	chapter.flags.c4_desconforto_medido = true
	chapter.say("VESPER// " + tr("DESCONFORTO DO OPERADOR: %d%%") % leitura())
