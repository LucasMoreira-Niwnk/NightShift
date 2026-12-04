extends Camera3D
# Camera livre, so para o asset zoo. ponytail: sem colisao, sem inercia; e um
# visualizador, nao o jogo.

const VELOCIDADE := 4.0
const TURBO := 4.0
const SENSIBILIDADE := 0.0025

var _girando := false


func _ready() -> void:
	far = 200.0


func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_RIGHT:
		_girando = evento.pressed
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if _girando else Input.MOUSE_MODE_VISIBLE
	elif evento is InputEventMouseMotion and _girando:
		rotation.y -= evento.relative.x * SENSIBILIDADE
		rotation.x = clampf(rotation.x - evento.relative.y * SENSIBILIDADE, -1.5, 1.5)


func _process(delta: float) -> void:
	var direcao := Vector3(
		float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)),
		float(Input.is_key_pressed(KEY_E)) - float(Input.is_key_pressed(KEY_Q)),
		float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))
	)
	if direcao == Vector3.ZERO:
		return
	var velocidade := VELOCIDADE * (TURBO if Input.is_key_pressed(KEY_SHIFT) else 1.0)
	translate(direcao.normalized() * velocidade * delta)
