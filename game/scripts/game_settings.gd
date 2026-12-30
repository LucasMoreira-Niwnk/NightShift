extends RefCounted
# Preferências do jogador (controles e vídeo), separadas do checkpoint.
# O volume continua em user://audio.cfg, gravado por soundscape.gd.

const Idioma = preload("res://scripts/idioma.gd")
const Desempenho = preload("res://scripts/desempenho.gd")
const PATH := "user://settings.cfg"
const BASE_SENSITIVITY := 0.0025
# Os de vídeo são a qualidade "Padrão (recomendado)", ajustada pelo Rhuan na
# tela avançada (2026-12-27); antes valiam os escolhidos pelo Lucas (2026-12-01).
const DEFAULTS := {
	# Qualidade escolhida pela medida deste computador (medir). Mexer em qualquer
	# ajuste de imagem à mão desliga (main.gd, update_settings).
	"qualidade_auto": true,
	# Computador em que a medida foi feita; outro computador mede de novo.
	"auto_computador": "",
	# Uma das chaves de idioma.gd (NOMES).
	"idioma": "pt_BR",
	"mouse_sensitivity": 1.0,
	"invert_y": false,
	# Uma das chaves de WINDOW_MODES.
	"modo_janela": "janela",
	"pause_on_focus_loss": true,
	# Desconforto (discomfort.gd). O pico de frametime só liga se o jogador aceitar.
	"desconforto": true,
	"desconforto_nivel": "Médio",
	"desconforto_pico": false,
	"desconforto_perguntado": false,
	"light_culling": true,
	"static_shadows": true,
	"occlusion_culling": true,
	"shadow_range": 4.0,
	"light_cone_extra": 40.0,
	"prop_range": 9.0,
	"cctv_hz": 1.0,
	"cctv_resolucao": 0.1,
	# Luz e sombra assadas; desligado e o "Traçado de raios" (tudo em tempo real).
	"baked_light": true,
	# Teto de poligonos dos modelos importados (object_quality.gd), 0,2 a 1.
	"qualidade_objetos": 0.3,
	# Lua e lampadas separadas, e mais baixas: 2048 deixava a sombra nitida
	# demais para o clima do jogo. Chaves novas para o padrao valer tambem em
	# perfil que ja tinha salvo `shadow_resolution`.
	"sombra_luzes": 1024,
	"sombra_lua": 512,
	"shadow_filter_quality": 2,
	"render_scale_3d": 1.0,
	# Suavização de bordas (antialiasing) por FXAA.
	"fxaa": true,
	"filtro": "nenhum",
	# High Texture na tela (ultra_graphics.gd): soma com qualquer qualidade.
	# Desligado: o visual padrao e o do Lucas.
	"ultra": false,
}
const WINDOW_MODES := {"cheia": "Tela cheia", "sem_borda": "Janela sem borda", "janela": "Janela com borda"}

# Qualidade em um clique (Configurações > Vídeo). Cada uma diz só o que muda em
# relação ao padrão; Shaders e High Texture entram em escolha(). Só o Alto usa
# luz e sombra em tempo real; do Padrão para baixo é a assada, e em tempo real
# ficam lanterna, personagens, portas e objetos (decisão do Rhuan, 2026-12-29).
# A sombra do cenário fica ligada até no Baixo: sem ela a lua atravessa a parede.
const PRESET_NAMES := {"baixo": "Baixo", "medio": "Médio", "padrao": "Padrão (recomendado)", "alto": "Alto"}
const PRESET_KEYS := ["light_culling", "occlusion_culling", "static_shadows", "shadow_range", "prop_range", "light_cone_extra", "cctv_hz", "cctv_resolucao", "baked_light", "sombra_luzes", "sombra_lua", "qualidade_objetos", "shadow_filter_quality", "render_scale_3d", "fxaa"]
const PRESETS := {
	"baixo": {"sombra_luzes": 512, "qualidade_objetos": 0.2, "shadow_filter_quality": 0, "prop_range": 7.0},
	"medio": {"qualidade_objetos": 0.25, "shadow_filter_quality": 1},
	"padrao": {},
	# Valores do Rhuan (print de 2026-12-28).
	"alto": {"baked_light": false, "sombra_luzes": 4096, "qualidade_objetos": 0.5, "shadow_filter_quality": 3, "shadow_range": 14.0, "prop_range": 20.0, "cctv_hz": 6.0, "cctv_resolucao": 0.35},
}

# Automático: 60 quadros em 1080p no ponto mais pesado (a rua). Ordem de queda
# (Rhuan, 2026-12-29): traçado de raios -> Shaders -> High Texture -> resolução.
# [nota mínima da placa (desempenho.gd), qualidade, escala]. Medido na 4.7 com a
# placa em nota 0,25, ms de placa na rua: Alto 25,0, Padrão 19,4, Médio 17,0,
# Baixo 9,9, Baixo a 75% 8,6. Nota mínima = ms x 0,25 / 15,5, com 10% de folga.
# O Alto pediria só 0,45, mas a máquina de referência (1,0) fica no Padrão.
const DEGRAUS := [[1.2, "alto", 1.0], [0.34, "padrao", 1.0], [0.3, "medio", 1.0], [0.17, "baixo", 1.0], [0.15, "baixo", 0.75], [0.0, "baixo", 0.6]]
# Processador fraco: medido, o que mais pesa nele é o alcance dos objetos
# pequenos e a folga das luzes fora da tela. Sombra e CCTV já estão no mínimo.
const PROCESSADOR_FORTE := 0.5
const POUPA_PROCESSADOR := {"prop_range": 6.0, "light_cone_extra": 20.0}

# Placa negativa = não deu para medir: Médio.
static func automatico(placa: float, processador: float) -> Dictionary:
	var degrau: Array = [0.0, "medio", 1.0]
	if placa >= 0.0: degrau = DEGRAUS.filter(func(d): return placa >= d[0])[0]
	var fraco := processador < PROCESSADOR_FORTE
	# O traçado de raios redesenha a sombra do cenário, e isso pesa no processador.
	var values := escolha("padrao" if fraco and degrau[1] == "alto" else degrau[1])
	values.render_scale_3d = degrau[2]
	if fraco: values.merge(POUPA_PROCESSADOR, true)
	values.qualidade_auto = true
	return values
# Mudança de imagem feita pela pessoa, que desliga o automático.
static func manual(changes: Dictionary) -> bool:
	return not changes.has("qualidade_auto") and changes.keys().any(func(key): return key in PRESET_KEYS or key in ["ultra", "filtro"])

static func medir() -> Dictionary:
	var ms: float = Desempenho.placa_ms()
	var placa: float = Desempenho.PLACA_MS / ms if ms > 0.0 else -1.0
	var processador: float = Desempenho.PROCESSADOR_MS / Desempenho.processador_ms()
	print("QUALIDADE_AUTO placa %.2f processador %.2f" % [placa, processador])
	var values := automatico(placa, processador)
	values.auto_computador = Desempenho.computador()
	return values

# Na abertura, antes de montar o prédio: a primeira vez ou em outro computador.
static func precisa_medir(values: Dictionary) -> bool:
	return bool(values.qualidade_auto) and values.auto_computador != Desempenho.computador()

# "75% — 1440 x 810": a escala e o tamanho em que o mundo é desenhado.
static func texto_escala(escala: float, janela: Vector2i) -> String:
	return "%d%% — %d x %d" % [roundi(escala * 100.0), int(janela.x * escala), int(janela.y * escala)]

static func preset(id: String) -> Dictionary:
	var values := {}
	for key in PRESET_KEYS: values[key] = PRESETS[id].get(key, DEFAULTS[key])
	return values

# O que o botão da tela aplica. Da melhor para a pior cai primeiro a luz em
# tempo real, depois o Shaders e por último o High Texture.
# Depois a pessoa liga e desliga os dois sem sair da qualidade.
static func escolha(id: String) -> Dictionary:
	var values := preset(id)
	values.merge({"ultra": id != "baixo", "filtro": "anime" if id in ["alto", "padrao"] else "nenhum"})
	return values

# Qualidade em uso, ou "" quando algo foi mudado à mão na tela avançada.
static func preset_of(values: Dictionary) -> String:
	for id in PRESETS:
		var wanted := preset(id)
		if PRESET_KEYS.all(func(key): return is_equal_approx(float(values.get(key, DEFAULTS[key])), float(wanted[key]))): return id
	return ""

static func load_all(path: String = PATH) -> Dictionary:
	var values: Dictionary = DEFAULTS.duplicate()
	var file := ConfigFile.new()
	if file.load(path) != OK: return values
	for key in DEFAULTS:
		var value = file.get_value("game", key, DEFAULTS[key])
		# Um valor de tipo inesperado (arquivo editado à mão) volta ao padrão.
		if typeof(value) == typeof(DEFAULTS[key]): values[key] = value
	if not Idioma.NOMES.has(values.idioma): values.idioma = Idioma.PADRAO
	values.mouse_sensitivity = clampf(values.mouse_sensitivity, 0.25, 2.5)
	# Arquivo de antes do automático: vale o que a pessoa já tinha.
	if not file.has_section_key("game", "qualidade_auto"): values.qualidade_auto = false
	# Arquivo de antes dos três modos de tela, quando só havia ligar e desligar.
	if not file.has_section_key("game", "modo_janela") and file.get_value("game", "fullscreen", false) == true: values.modo_janela = "cheia"
	return values

static func save_all(values: Dictionary) -> void:
	var file := ConfigFile.new()
	for key in DEFAULTS:
		file.set_value("game", key, values.get(key, DEFAULTS[key]))
	file.save(PATH)

static func apply(game: Node, values: Dictionary) -> void:
	Idioma.aplicar(String(values.get("idioma", Idioma.PADRAO)))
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
	if game.discomfort != null:
		game.discomfort.enabled = bool(values.get("desconforto", true))
		game.discomfort.stutter_enabled = bool(values.get("desconforto_pico", false))
		var nivel := String(values.get("desconforto_nivel", "Médio"))
		if game.discomfort.preset_name != nivel: game.discomfort.apply_preset(nivel)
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
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if bool(values.get("fxaa", true)) else Viewport.SCREEN_SPACE_AA_DISABLED
		var scale_3d: float = clampf(float(values.get("render_scale_3d", 1.0)), 0.5, 1.0)
		if not is_equal_approx(vp.scaling_3d_scale, scale_3d):
			vp.scaling_3d_scale = scale_3d
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if scale_3d < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR
	# Testes automatizados nunca trocam o modo da janela de quem está rodando.
	if OS.get_cmdline_user_args().has("--smoke-test"): return
	apply_window(String(values.get("modo_janela", "janela")))

static func apply_window(id: String) -> void:
	var wanted: int = {"cheia": DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN, "sem_borda": DisplayServer.WINDOW_MODE_FULLSCREEN}.get(id, DisplayServer.WINDOW_MODE_WINDOWED)
	var current := DisplayServer.window_get_mode()
	# Maximizada ou minimizada também é janela com borda: fica como está.
	if wanted == DisplayServer.WINDOW_MODE_WINDOWED and current in [DisplayServer.WINDOW_MODE_MAXIMIZED, DisplayServer.WINDOW_MODE_MINIMIZED]: return
	if current != wanted: DisplayServer.window_set_mode(wanted)
