extends Node
# Primeira cena do jogo: mostra a tela de carregamento e chama a principal.
# Testes e ferramentas (--smoke-test, --map-export...) entram direto nela.
const Settings = preload("res://scripts/game_settings.gd")
const Idioma = preload("res://scripts/idioma.gd")
const Carregamento = preload("res://scripts/carregamento.gd")

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and not arg.begins_with("--capitulo="):
			get_tree().change_scene_to_file.call_deferred(Carregamento.CENA)
			return
	# Idioma e janela já certos nesta tela, em vez de mudarem no meio.
	var settings := Settings.load_all()
	Idioma.aplicar(settings.idioma)
	Settings.apply_window(String(settings.modo_janela))
	var tela := Carregamento.new()
	get_tree().root.add_child.call_deferred(tela)
	await tela.ready
	tela.abrir()
