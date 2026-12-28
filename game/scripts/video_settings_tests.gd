extends RefCounted
# Tela de vídeo: qualidades, FXAA, modos de tela e arquivo antigo de preferências.
# Só chama Settings.apply: update_setting gravaria por cima do perfil do jogador.
const Settings := preload("res://scripts/game_settings.gd")
const TEMP := "user://settings-teste.cfg"

func pressed_in(ui: Node, names: Dictionary) -> Array:
	return ui.column.find_children("*", "Button", true, false).filter(func(b): return b.toggle_mode and b.button_pressed and b.text in names.values()).map(func(b): return b.text)

func run(game: Node, test: Node) -> void:
	var falhas: int = test.failures
	var antes: Dictionary = game.settings.duplicate()
	var vp: Viewport = game.get_viewport()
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
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP))
	game.settings = antes
	Settings.apply(game, game.settings)
	game.ui.clear_panel()
	if test.failures == falhas: print("VIDEO_SETTINGS_TEST_OK: qualities, FXAA, window modes, old preferences")
