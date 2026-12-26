extends RefCounted
# Ligar muda; desligar devolve exatamente o que havia, com ou sem filtro.

const Settings := preload("res://scripts/game_settings.gd")

# Sem update_setting(): ele grava, e o teste apagaria as preferências de quem roda.
func ajustar(game: Node, chave: String, valor) -> void:
	game.settings[chave] = valor
	Settings.apply(game, game.settings)

func retrato(game: Node) -> Dictionary:
	var mundo: Node = game.world
	var foto := {"nevoa": mundo.drifting_fog.fator, "raiz": game.has_node("UltraGraphics")}
	for propriedade in mundo.filters.PROPRIEDADES:
		foto[propriedade] = mundo.filters.environment.get(propriedade)
	for luz in mundo.find_children("*", "Light3D", true, false):
		foto[luz.get_instance_id()] = [luz.light_color, luz.light_specular, luz.light_volumetric_fog_energy]
	for no in mundo.architecture.find_children("*", "GPUParticles3D", true, false):
		foto[no.get_instance_id()] = [no.amount, no.material_override]
	return foto

func run(game: Node, test: Node) -> void:
	var falhas: int = test.failures
	var mundo: Node = game.world
	var antes := retrato(game)
	test.check(not game.settings.ultra and not antes.raiz, "Ultra Graphics starts disabled")
	ajustar(game, "ultra", true)
	var com := retrato(game)
	test.check(com.raiz and com.ssr_enabled and com.ssao_enabled and com.adjustment_color_correction != null, "Ultra Graphics turns on scene and image effects")
	test.check(mundo.ultra.lampadas.size() > 10 and mundo.ultra.chuvas.size() == 4, "Ultra Graphics reaches fixtures and rain")
	for luz in mundo.emergency_lights:
		test.check(com[luz.get_instance_id()] == antes[luz.get_instance_id()], "Ultra Graphics keeps emergency light colour")
	ajustar(game, "filtro", "anime")
	test.check(mundo.filters.environment.tonemap_mode == Environment.TONE_MAPPER_FILMIC and mundo.filters.environment.ssr_enabled, "Image filter works on top of Ultra Graphics")
	ajustar(game, "ultra", false)
	test.check(not mundo.filters.environment.ssr_enabled and mundo.filters.atual == "anime", "Disabling Ultra Graphics keeps the chosen filter")
	ajustar(game, "filtro", "nenhum")
	await game.get_tree().process_frame
	test.check(retrato(game) == antes, "Disabling Ultra Graphics restores the original look")
	if test.failures == falhas: print("ULTRA_GRAPHICS_TEST_OK: on, off, with image filter, story lights untouched")
