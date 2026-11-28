extends CanvasLayer
## Contador de FPS do proprio jogo (F7). Overlay externo (RivaTuner, NVIDIA)
## nem sempre se prende quando o render roda em thread separada; este le o
## motor direto. Atualiza 4 vezes por segundo, nao todo quadro.

const INTERVALO := 0.25

var rotulo := Label.new()
var acumulado := 0.0

func _ready() -> void:
	layer = 100
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	rotulo.position = Vector2(12, 8)
	rotulo.add_theme_font_size_override("font_size", 18)
	rotulo.add_theme_color_override("font_outline_color", Color.BLACK)
	rotulo.add_theme_constant_override("outline_size", 4)
	add_child(rotulo)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F7:
		visible = not visible
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not visible: return
	acumulado += delta
	if acumulado < INTERVALO: return
	acumulado = 0.0
	var fps := Engine.get_frames_per_second()
	rotulo.text = "%d fps  |  %.1f ms" % [fps, 1000.0 / maxf(fps, 1.0)]
