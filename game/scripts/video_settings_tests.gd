extends RefCounted
# Tela de vídeo: qualidades, FXAA, modos de tela e arquivo antigo de preferências.
# Só chama Settings.apply: update_setting gravaria por cima do perfil do jogador.
const Settings := preload("res://scripts/game_settings.gd")
const TEMP := "user://settings-teste.cfg"

func pressed_in(ui: Node, names: Dictionary) -> Array:
	return ui.column.find_children("*", "Button", true, false).filter(func(b): return b.toggle_mode and b.button_pressed and b.text in names.values()).map(func(b): return b.text)

# Qualidade por desempenho (1.0 = PC de referência) e escala em % e pixels.
func automatico(game: Node, test: Node) -> void:
	for caso in [[1.0, "padrao", true, "anime"], [0.7, "padrao", true, "anime"], [0.69, "padrao", true, "nenhum"], [0.5, "padrao", true, "nenhum"], [0.49, "padrao", false, "nenhum"], [0.33, "padrao", false, "nenhum"], [0.32, "medio", false, "nenhum"], [0.1, "baixo", false, "nenhum"], [-1.0, "padrao", false, "nenhum"]]:
		var v: Dictionary = Settings.automatico(caso[0], 1.0)
		test.check(Settings.preset_of(v) == caso[1] and v.ultra == caso[2] and v.filtro == caso[3] and v.qualidade_auto and not v.baked_light, "Automatic quality for GPU %s" % caso[0])
	var fraco := Settings.automatico(1.0, 0.4)
	test.check(fraco.prop_range == 6.0 and fraco.light_cone_extra == 20.0 and not fraco.ultra and fraco.filtro == "nenhum" and not fraco.baked_light, "Weak processor shortens the ranges")
	test.check(Settings.Desempenho.placa_ms() > 0.0 and Settings.Desempenho.processador_ms() > 0.0, "This computer can be measured")
	for id in Settings.PRESETS:
		var v := Settings.escolha(id)
		test.check(Settings.preset_of(v) == id and v.ultra == (id == "alto") and v.filtro == ("anime" if id == "alto" else "nenhum") and Settings.manual(v), "Only High comes with High Texture and anime: " + id)
	test.check(Settings.texto_escala(0.75, Vector2i(1920, 1080)) == "75% — 1440 x 810", "Scale shows percentage and pixels")
	game.settings.qualidade_auto = true
	game.ui.show_video_settings()
	var auto: Array = game.ui.column.find_children("*", "Button", true, false).filter(func(b): return b.toggle_mode and b.button_pressed and b.text == "Automático")
	test.check(auto.size() == 1 and game.ui.scale_caption.text.ends_with(Settings.texto_escala(game.settings.render_scale_3d, game.get_tree().root.size)), "Automatic is marked and the scale is on the main video screen")
	game.settings.render_scale_3d = 0.5
	game.get_tree().root.size_changed.emit()
	test.check("50% — " in game.ui.scale_caption.text, "Scale text follows the window")
	# update_settings gravaria no perfil de quem testa: só a regra dela.
	test.check(not Settings.manual({"modo_janela": "cheia"}) and Settings.manual({"ultra": true}) and Settings.manual(Settings.preset("alto")) and not Settings.manual(Settings.automatico(1.0, 1.0)), "A manual choice beats the automatic one")
	game.settings.render_scale_3d = Settings.DEFAULTS.render_scale_3d

func run(game: Node, test: Node) -> void:
	var falhas: int = test.failures
	var antes: Dictionary = game.settings.duplicate()
	var vp: Viewport = game.get_viewport()
	automatico(game, test)
	game.settings.qualidade_auto = false
	test.check(Settings.preset_of(Settings.DEFAULTS) == "padrao", "Default settings are the recommended quality")
	for id in Settings.PRESETS:
		game.settings.merge(Settings.preset(id), true)
		Settings.apply(game, game.settings)
		game.ui.show_video_settings()
		test.check(Settings.preset_of(game.settings) == id and pressed_in(game.ui, Settings.PRESET_NAMES) == [Settings.PRESET_NAMES[id]], "Quality is recognised and marked: " + id)
		test.check(is_equal_approx(vp.scaling_3d_scale, game.settings.render_scale_3d) and vp.screen_space_aa == Viewport.SCREEN_SPACE_AA_FXAA, "Quality reaches the viewport with FXAA: " + id)
	test.check(pressed_in(game.ui, Settings.WINDOW_MODES) == ["Janela com borda"], "Window mode is marked")
	game.settings.fxaa = false
	Settings.apply(game, game.settings)
	game.ui.show_video_settings()
	test.check(vp.screen_space_aa == Viewport.SCREEN_SPACE_AA_DISABLED and pressed_in(game.ui, Settings.PRESET_NAMES).is_empty(), "FXAA can be turned off, which leaves the ready-made qualities")
	var file := ConfigFile.new()
	file.set_value("game", "fullscreen", true)
	file.save(TEMP)
	test.check(Settings.load_all(TEMP).modo_janela == "cheia", "Old fullscreen preference is kept")
	file.set_value("game", "render_scale_3d", 0.75)
	file.save(TEMP)
	var antigas := Settings.load_all(TEMP)
	test.check(not antigas.qualidade_auto and antigas.render_scale_3d == 0.75 and not Settings.precisa_medir(antigas), "Preferences saved before the automatic mode are kept")
	file.set_value("game", "qualidade_auto", true)
	file.save(TEMP)
	test.check(Settings.precisa_medir(Settings.load_all(TEMP)), "Automatic measures on a new computer")
	file.set_value("game", "auto_computador", Settings.Desempenho.computador())
	file.save(TEMP)
	test.check(not Settings.precisa_medir(Settings.load_all(TEMP)), "Automatic does not measure twice on the same computer")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP))
	game.settings = antes
	Settings.apply(game, game.settings)
	game.ui.clear_panel()
	if test.failures == falhas: print("VIDEO_SETTINGS_TEST_OK: automatic, resolution scale, qualities, FXAA, window modes, old preferences")
