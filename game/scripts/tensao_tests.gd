extends RefCounted
# Tensão invisível, alarmes falsos e a pergunta do menu inicial.
# Só chama Settings.apply: update_setting gravaria por cima do perfil do jogador.
const Settings := preload("res://scripts/game_settings.gd")

func run(game: Node, test: Node) -> void:
	var falhas: int = test.failures
	var t: Node = game.tensao
	var chapter: Node = game.chapter
	var flags: Dictionary = chapter.flags.duplicate(true)
	var stage: int = chapter.stage
	var antes: Dictionary = game.settings.duplicate()
	var transcript: Array = chapter.transcript.duplicate()
	var powered: bool = game.world.interior_powered
	t.set_process(false)
	# Sobe no escuro, desce na luz; susto soma, etapa resolvida alivia.
	game.world.interior_powered = false
	test.check(t.variacao(chapter) > 0.0, "Tension rises in the dark")
	game.world.interior_powered = true
	chapter.stage = 11
	test.check(t.variacao(chapter) < 0.0, "Tension falls in the light")
	chapter.stage = 12
	test.check(t.variacao(chapter) > 0.0, "A long quiet stretch builds tension")
	t.acompanhar(chapter)
	t.nivel = 0.3
	chapter.flags.chair_moved = true
	t.acompanhar(chapter)
	test.check(is_equal_approx(t.nivel, 0.65), "A scare adds tension once")
	t.acompanhar(chapter)
	test.check(is_equal_approx(t.nivel, 0.65), "The same scare is not counted twice")
	chapter.stage = 13
	t.acompanhar(chapter)
	test.check(is_equal_approx(t.nivel, 0.45), "Solving a stage relieves tension")
	# Alarme falso: só em trecho parado, com intervalo e limite; a legenda vem depois.
	chapter.stage = 12
	t.acompanhar(chapter)
	t.nivel = 0.7
	t.espera = 0.0
	game.ui.message_age = 10.0
	game.player.controls_enabled = true
	test.check(t.pode_ecoar(chapter), "High tension in a quiet stretch allows a distant sound")
	game.settings.desconforto = false
	Settings.apply(game, game.settings)
	test.check(t.forca() == 0.0 and not t.pode_ecoar(chapter), "Turning the system off silences it")
	game.settings.merge({"desconforto": true, "desconforto_pico": true, "desconforto_nivel": "Intenso"}, true)
	Settings.apply(game, game.settings)
	test.check(game.discomfort.stutter_enabled and game.discomfort.trail_alpha == 0.7, "Discomfort preferences reach the effect")
	t.proximo_eco = 1
	t.ecoar()
	test.check(not t.LEGENDAS[1] in chapter.transcript and not t.pode_ecoar(chapter), "The sound comes before its caption and starts the interval")
	await test.get_tree().create_timer(1.8).timeout
	test.check(t.LEGENDAS[1] in chapter.transcript, "The caption follows the sound")
	t.nivel = 0.7
	t.espera = 0.0
	game.ui.message_age = 10.0
	t.ecos_no_trecho = t.POR_TRECHO
	test.check(not t.pode_ecoar(chapter), "Each quiet stretch has a limit")
	# Imagem: desvio de cor só acima da metade.
	t.nivel = 0.3
	game.discomfort.trail_time = 0.0
	game.discomfort.advance_trail(0.016)
	test.check(not game.discomfort.rect.visible, "Calm play has a clean image")
	t.nivel = 0.9
	game.discomfort.advance_trail(0.016)
	test.check(game.discomfort.rect.visible, "High tension drifts the colours")
	await test.capture("tensao-cor")
	chapter.flags.scare_c5_reflection_done = true
	t._process(0.016)
	test.check(t.nivel == 0.0 and t.leitura() == 0, "After the reflection nothing is left to measure")
	# Pergunta do menu: aparece até ser respondida, e o padrão é sem o pico.
	test.check(not Settings.DEFAULTS.desconforto_pico and not Settings.manual({"desconforto_pico": true}), "The frametime spike is opt-in")
	var menu: Node = game.main_menu
	var place: Vector3 = game.player.position
	var turn: float = game.player.rotation.y
	game.settings.desconforto_perguntado = false
	menu.show_menu()
	test.check(menu.ask_list.visible and not menu.main_list.visible, "The first start asks about extra discomfort")
	await test.capture("menu-desconforto")
	game.settings.desconforto_perguntado = true
	menu.show_menu()
	test.check(menu.main_list.visible and not menu.ask_list.visible, "Once answered it is not asked again")
	menu.active = false
	menu.visible = false
	game.ui.resume_override = Callable()
	game.ui.get_child(0).show()
	game.player.position = place
	game.player.rotation.y = turn
	game.player.camera.rotation.x = 0.0
	game.set_player_control(true)
	game.settings = antes
	Settings.apply(game, game.settings)
	chapter.flags = flags
	chapter.stage = stage
	chapter.transcript = transcript
	game.world.interior_powered = powered
	t.nivel = 0.0
	t.acompanhar(chapter)
	t.set_process(true)
	if test.failures == falhas: print("TENSAO_TEST_OK: tension, false alarms, colour drift, opt-in question")
