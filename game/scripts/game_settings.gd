extends RefCounted
# Preferências do jogador (controles e vídeo), separadas do checkpoint.
# O volume continua em user://audio.cfg, gravado por soundscape.gd.

const PATH := "user://settings.cfg"
const BASE_SENSITIVITY := 0.0025
# Padroes escolhidos pelo Lucas na tela de Qualidade de luz e sombra (2026-12-01).
const DEFAULTS := {
	"mouse_sensitivity": 1.0,
	"invert_y": false,
	"fullscreen": false,
	"pause_on_focus_loss": true,
	"light_culling": true,
	"static_shadows": true,
	"occlusion_culling": true,
	"shadow_range": 14.0,
	"light_cone_extra": 40.0,
	"prop_range": 9.0,
	"cctv_hz": 6.0,
	"cctv_resolucao": 0.2,
	"baked_light": false,
	# Teto de poligonos dos modelos importados (object_quality.gd), 0,2 a 1.
	"qualidade_objetos": 0.35,
	# Lua e lampadas separadas, e mais baixas: 2048 deixava a sombra nitida
	# demais para o clima do jogo. Chaves novas para o padrao valer tambem em
	# perfil que ja tinha salvo `shadow_resolution`.
	"sombra_luzes": 1024,
	"sombra_lua": 512,
	"shadow_filter_quality": 2,
	"render_scale_3d": 0.9,
	"filtro": "nenhum",
	# Visual opcional (ultra_graphics.gd). Desligado: o visual padrao e o do Lucas.
	"ultra": false,
}

static func load_all() -> Dictionary:
	var values: Dictionary = DEFAULTS.duplicate()
	var file := ConfigFile.new()
	if file.load(PATH) != OK: return values
	for key in DEFAULTS:
		var value = file.get_value("game", key, DEFAULTS[key])
		# Um valor de tipo inesperado (arquivo editado à mão) volta ao padrão.
		if typeof(value) == typeof(DEFAULTS[key]): values[key] = value
	values.mouse_sensitivity = clampf(values.mouse_sensitivity, 0.25, 2.5)
	return values

static func save_all(values: Dictionary) -> void:
	var file := ConfigFile.new()
	for key in DEFAULTS:
		file.set_value("game", key, values.get(key, DEFAULTS[key]))
	file.save(PATH)

static func apply(game: Node, values: Dictionary) -> void:
	if game.world != null and game.world.light_culling != null:
		var lc = game.world.light_culling
		var new_enabled: bool = bool(values.get("light_culling", true))
		if lc.enabled != new_enabled:
			lc.enabled = new_enabled
		var new_static_shadows: bool = bool(values.get("static_shadows", false))
		if lc.static_shadows != new_static_shadows:
			lc.static_shadows = new_static_shadows
		var new_shadow_range: float = float(values.get("shadow_range", 14.0))
		if not is_equal_approx(lc.shadow_range, new_shadow_range):
			lc.shadow_range = new_shadow_range
		var new_extra_angle: float = float(values.get("light_cone_extra", 40.0))
		if not is_equal_approx(lc.extra_angulo, new_extra_angle):
			lc.extra_angulo = new_extra_angle
		var new_prop_range: float = float(values.get("prop_range", 14.0))
		if not is_equal_approx(lc.prop_range, new_prop_range):
			lc.prop_range = new_prop_range
		if game.world.is_inside_tree():
			var new_occ: bool = bool(values.get("occlusion_culling", false))
			if game.world.get_viewport().use_occlusion_culling != new_occ:
				game.world.get_viewport().use_occlusion_culling = new_occ
	if game.world != null and game.world.object_quality != null:
		game.world.object_quality.aplicar(float(values.get("qualidade_objetos", 1.0)))
	if game.world != null and game.world.baked_light != null:
		game.world.baked_light.aplicar(bool(values.baked_light))
	if game.world != null and game.world.filters != null:
		game.world.filters.aplicar(String(values.get("filtro", "nenhum")), bool(values.get("ultra", false)))
		game.world.ultra.aplicar(bool(values.get("ultra", false)))
	if game.computer != null:
		game.computer.feed_hz = float(values.cctv_hz)
		game.computer.cctv_escala = float(values.get("cctv_resolucao", 0.2))
	if game.player != null:
		game.player.sensitivity = BASE_SENSITIVITY * float(values.mouse_sensitivity)
		game.player.invert_y = bool(values.invert_y)
	var vp := game.get_viewport()
	if vp != null:
		var luzes: int = int(values.get("sombra_luzes", 1024))
		if vp.positional_shadow_atlas_size != luzes:
			vp.positional_shadow_atlas_size = luzes
			vp.positional_shadow_atlas_16_bits = true
		# Quadrantes iguais (4 sombras cada, 16 vagas para as 12 lampadas com
		# sombra). No padrao do Godot (4/4/16/64) a lampada muda de quadrante
		# conforme o tamanho na tela, e cada mudanca redesenha a sombra: andando
		# o quadro ia de 4,2 para 8,7 ms. Iguais, ninguem muda: 5,9 ms andando.
		for quadrante in range(4):
			vp.set_positional_shadow_atlas_quadrant_subdiv(quadrante, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4)
		RenderingServer.directional_shadow_atlas_set_size(int(values.get("sombra_lua", 1024)), true)
		var filter_q: int = int(values.get("shadow_filter_quality", 1))
		RenderingServer.positional_soft_shadow_filter_set_quality(filter_q)
		RenderingServer.directional_soft_shadow_filter_set_quality(filter_q)
		var scale_3d: float = clampf(float(values.get("render_scale_3d", 1.0)), 0.5, 1.0)
		if not is_equal_approx(vp.scaling_3d_scale, scale_3d):
			vp.scaling_3d_scale = scale_3d
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if scale_3d < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR
	# Testes automatizados nunca trocam o modo da janela de quem está rodando.
	if OS.get_cmdline_user_args().has("--smoke-test"): return
	var mode := DisplayServer.window_get_mode()
	var fullscreen := mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if bool(values.fullscreen) != fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if values.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
