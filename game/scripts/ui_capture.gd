extends RefCounted
# Capturas da interface (menu, HUD, documento, diário, bolsa, pausa,
# configurações, tablet) para revisão visual em .local/ui-*.png.
# Uso: Godot ... --path game -- --smoke-test --ui-capture
# Outros idiomas: ... --ui-capture --idioma=de,ru grava ui-de-*.png e acusa
# (IDIOMA_NAO_CABE) o texto que sai da tela ou do painel e em português cabe.
const Idioma = preload("res://scripts/idioma.gd")
var prefixo := ""
var cabe_mal := {}
var larguras := {}

func step(game: Node, test: Node, id: String) -> void:
	print("UI_CAPTURE ", prefixo + id)
	await game.get_tree().process_frame
	await test.capture("ui-" + prefixo + id)
	for item in game.get_tree().root.find_children("*", "Control", true, false):
		if not item is Label and not item is Button: continue
		if item.text.is_empty() or not item.is_visible_in_tree(): continue
		var problema := aperto(item)
		if problema.is_empty(): continue
		var chave := "%s %s %s" % [id, item.get_path(), problema]
		if prefixo.is_empty(): cabe_mal[chave] = true
		elif not cabe_mal.has(chave): print("IDIOMA_NAO_CABE ", prefixo, id, " ", problema, ": ", item.text.c_escape().left(70))

func aperto(item: Control) -> String:
	var area: Rect2 = item.get_viewport().get_visible_rect()
	var texto: Rect2 = item.get_global_rect()
	if item is Label:
		var linha: float = item.get_line_height()
		if item.get_visible_line_count() < item.get_line_count(): return "linhas cortadas"
		if item.clip_text or item.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING:
			var fonte: Font = item.get_theme_font("font")
			if item.autowrap_mode == TextServer.AUTOWRAP_OFF and fonte.get_multiline_string_size(item.text, HORIZONTAL_ALIGNMENT_LEFT, -1, item.get_theme_font_size("font_size")).x > item.size.x + linha * 0.2: return "reticencias"
	var pai: Node = item.get_parent()
	while pai is Control:
		if pai is ScrollContainer: return ""
		if pai is PanelContainer or pai is Panel or pai.clip_contents: area = area.intersection(pai.get_global_rect())
		pai = pai.get_parent()
	return "" if area.grow(2).encloses(texto) else "fora do painel"

func idiomas(game: Node, test: Node) -> void:
	await run(game, test)
	await telas_do_fim(game, test)
	for argumento in OS.get_cmdline_user_args():
		if not argumento.begins_with("--idioma="): continue
		for id in argumento.trim_prefix("--idioma=").split(","):
			Idioma.aplicar(id)
			game.chapter.refresh()
			prefixo = id + "-"
			await run(game, test)
			await telas_do_fim(game, test)
	Idioma.aplicar(Idioma.PADRAO)

# Telas dos capítulos 3 a 5 e largura das placas.
func telas_do_fim(game: Node, test: Node) -> void:
	var late: Object = game.chapter.late.panels
	for tela in ["show_protocol", "show_emergency", "show_board", "show_keypad", "show_export", "show_credits"]:
		late.call(tela)
		await step(game, test, tela.trim_prefix("show_"))
		game.ui.ending = false # os créditos travam o painel
		game.ui.close_modal()
	# A chapa cresce com o texto: placa bem mais larga que a original pode bater em porta ou quina.
	await game.get_tree().create_timer(0.3).timeout
	for placa in game.find_children("*", "Label3D", true, false):
		var largura: float = placa.get_aabb().size.x * placa.global_transform.basis.get_scale().x
		if prefixo.is_empty(): larguras[placa] = largura
		elif largura > maxf(larguras.get(placa, 0.0) * 1.3, 0.6): print("IDIOMA_PLACA_LARGA %s%.2f m, era %.2f: %s = %s" % [prefixo, largura, larguras.get(placa, 0.0), placa.text.c_escape(), placa.tr(placa.text).c_escape()])

func run(game: Node, test: Node) -> void:
	var chapter: Node = game.chapter
	var ui: Node = game.ui
	game.main_menu.show_menu()
	await game.get_tree().create_timer(1.0).timeout
	await step(game, test, "main-menu")
	game.main_menu.show_chapters()
	await step(game, test, "main-menu-chapters")
	game.main_menu.show_main()
	game.main_menu.open_settings()
	await step(game, test, "main-menu-settings")
	game.main_menu.back_to_menu()
	game.main_menu.active = false
	game.main_menu.visible = false
	ui.get_child(0).show()
	ui.resume_override = Callable()
	game.set_player_control(true)
	game.player.position = Vector3(-4.8, 0.05, 6.6)
	game.player.rotation.y = 0
	game.player.camera.rotation = Vector3.ZERO
	game.player.camera.look_at(Vector3(-3.2, 1.05, 7.5))
	ui.replay_objective()
	ui.say("15/11/2008 — 00:00\nFuncionário: 'Alô? Tem alguém aqui?'\nAugusto: 'Boa noite. Seu turno começa à meia-noite.'")
	await game.get_tree().create_timer(0.6).timeout
	await step(game, test, "hud-explore")
	ui.say(chapter.late.line(preload("res://scripts/late_data.gd").RADIO_1[7])) # a fala mais longa montada em partes
	await game.get_tree().create_timer(0.3).timeout
	await step(game, test, "legenda")
	ui.document("Ligação não completada", preload("res://scripts/chapter_two_data.gd").CALL)
	await step(game, test, "chamada")
	ui.close_modal()
	chapter.interact("envelope")
	await step(game, test, "document")
	ui.close_modal()
	ui.show_breakers()
	await step(game, test, "breakers")
	ui.close_modal()
	ui.show_journal()
	await step(game, test, "journal")
	ui.close_modal()
	ui.show_inventory()
	await step(game, test, "inventory")
	ui.close_modal()
	ui.toggle_pause()
	await step(game, test, "pause")
	ui.show_settings()
	await step(game, test, "settings")
	ui.show_video_settings()
	await step(game, test, "video")
	ui.show_light_settings()
	await step(game, test, "video-avancado")
	ui.show_language_settings()
	await step(game, test, "idiomas")
	ui.toggle_pause()
	game.toggle_tablet()
	await game.get_tree().create_timer(0.3).timeout
	await step(game, test, "tablet")
	game.toggle_tablet()
	game.chapter.flags.terminal_booted = true
	game.computer.interact()
	await game.get_tree().create_timer(0.5).timeout
	await step(game, test, "console")
	game.computer.close()
	print("UI_CAPTURE_DONE")


# Um quadro por cômodo, para revisar posição e harmonia dos objetos.
# Uso: Godot ... --path game -- --smoke-test --room-capture
const ROOMS := [
	["recepcao", Vector3(6.5, 0.05, 11.0), Vector3(-3, 1, 6)],
	["recepcao-2", Vector3(-6.5, 0.05, 5.0), Vector3(4, 1, 10)],
	["seguranca", Vector3(-2.6, 0.05, 3.4), Vector3(-7, 1, -1.5)],
	["seguranca-2", Vector3(-7.4, 0.05, -1.4), Vector3(-3, 1, 3.5)],
	["arquivo", Vector3(2.6, 0.05, -2.6), Vector3(7.5, 1, -9.5)],
	["tecnica", Vector3(-2.6, 0.05, -6.6), Vector3(-7.5, 1, -13.5)],
	["almoxarifado", Vector3(-2.6, 0.05, -2.6), Vector3(-7.5, 1, -5.5)],
	["copa", Vector3(2.6, 0.05, 3.4), Vector3(7.5, 1, -1.5)],
	["corredor", Vector3(0, 0.05, 3.5), Vector3(0, 1, -15)],
	["fundos", Vector3(7.0, 0.05, -20.5), Vector3(3.5, 2.6, -13)],
	["patio", Vector3(-11.5, 0.05, 8.5), Vector3(-9.2, 1.5, 3.1)],
	["exterior", Vector3(0, 0.05, 24), Vector3(0, 2, 10)],
	["lua", Vector3(0, 0.05, 24), Vector3(-5.4, 16, 34)],
	["exterior-lado", Vector3(16, 0.05, 20), Vector3(2, 1, 4)],
	["canteiro", Vector3(-23.6, 0.05, 27.2), Vector3(-26.6, 0.3, 25)],
	["mato-no-asfalto", Vector3(-7.2, 0.05, 25.2), Vector3(-9.2, 0, 26.5)],
	["administracao", Vector3(-1.9, 4.25, -5.3), Vector3(-7.5, 5, -12.5)],
	["ti", Vector3(-1.9, 4.25, 6.5), Vector3(-7.5, 5, -2.5)],
	["gerencia", Vector3(-2.3, 4.25, 9.5), Vector3(-7.5, 4.9, 7.8)],
	["reunioes-tela", Vector3(5.8, 4.25, -4.5), Vector3(3.5, 5.6, -8.9)],
	["reunioes", Vector3(1.9, 4.25, 4.5), Vector3(7.5, 5, -8.5)],
	["pessoal", Vector3(1.9, 4.25, 9.6), Vector3(7.5, 5, 5.2)],
	["corredor-2", Vector3(0, 4.25, 9.5), Vector3(0, 5, -13)],
	["s-rh", Vector3(158.2, 0.05, 7.5), Vector3(152.5, 1, -4.5)],
	["s-arquivo-historico", Vector3(158.2, 0.05, -5.4), Vector3(152.5, 1, -13.5)],
	["s-observacao", Vector3(162.0, 0.05, 4.6), Vector3(167.5, 1, -2.5)],
	["s-equipamentos", Vector3(167.5, 0.05, -3.4), Vector3(162, 1, -9.5)],
	["s-recepcao-falsa", Vector3(166.5, 0.05, 111.0), Vector3(157, 1, 106)],
	["b-laboratorio", Vector3(-161.8, 0.05, 7.6), Vector3(-168.5, 1, 0.5)],
	["b-perfis", Vector3(-161.8, 0.05, -0.4), Vector3(-168.5, 1.5, -8.5)],
	["b-servidores", Vector3(-161.8, 0.05, -9.4), Vector3(-168.5, 1, -19.5)],
	["b-controle", Vector3(-158.2, 0.05, -1.6), Vector3(-151.5, 1, 7.5)],
	["b-manutencao", Vector3(-158.2, 0.05, -10.4), Vector3(-151.5, 1, -19.5)],
	["b-nucleo", Vector3(-160, 0.05, -20.6), Vector3(-160, 1, -31)],
	["b-simulacao", Vector3(-157.5, 0.05, -97.5), Vector3(-162.5, 1, -102)],
]

func rooms(game: Node, test: Node) -> void:
	game.set_player_control(false)
	for entry in ROOMS:
		game.player.global_position = entry[1]
		game.player.rotation = Vector3.ZERO
		game.player.camera.rotation = Vector3.ZERO
		await game.get_tree().physics_frame
		game.player.camera.look_at(entry[2])
		await game.get_tree().create_timer(0.35).timeout
		await test.capture("room-" + entry[0])
		print("ROOM_CAPTURE ", entry[0])
	print("ROOM_CAPTURE_DONE")
