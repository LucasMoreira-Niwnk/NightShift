extends CPUParticles3D
## Faísca do fio arrebentado de uma luminária caída. Solta um punhado a cada piscada
## das luzes (o ritmo é o de chapter_world.gd), nunca igual ao anterior, e nada com o
## prédio sem energia. Checagem: abandono_tests.gd.

const PERTO := 16.0

var world: Node3D
var do_corredor := false
var batida := false
var soltou := 0

func _ready() -> void:
	emitting = false
	one_shot = true
	amount = 22
	lifetime = 0.45
	explosiveness = 0.88
	randomness = 0.6
	local_coords = false
	direction = Vector3.DOWN
	spread = 75.0
	gravity = Vector3(0, -7.5, 0)
	initial_velocity_min = 0.4
	initial_velocity_max = 2.1
	scale_amount_min = 0.4
	scale_amount_max = 1.0
	particle_flag_align_y = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = PERTO
	var cores := Gradient.new()
	cores.set_color(0, Color(1.0, 0.93, 0.72, 1.0))
	cores.set_color(1, Color(0.9, 0.18, 0.02, 0.0))
	cores.add_point(0.45, Color(1.0, 0.58, 0.16, 1.0))
	color_ramp = cores
	var risco := BoxMesh.new()
	risco.size = Vector3(0.0025, 0.020, 0.0025)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.vertex_color_use_as_albedo = true
	material.albedo_color = Color(1.5, 1.1, 0.7)
	risco.material = material
	mesh = risco

func _process(_delta: float) -> void:
	if world.ultima_batida.is_empty() or world.ultima_batida[0] == batida: return
	batida = world.ultima_batida[0]
	if batida and com_energia() and is_visible_in_tree() and perto(): soltar()

func com_energia() -> bool:
	return world.interior_powered and (world.corridor_powered or not do_corredor)

func perto() -> bool:
	var camera := get_viewport().get_camera_3d()
	return camera != null and camera.global_position.distance_to(global_position) < PERTO

func soltar() -> void:
	soltou += 1
	# Ora um estalo, ora um jorro, e cada vez para um lado.
	initial_velocity_max = randf_range(1.0, 2.6)
	scale_amount_max = randf_range(0.6, 1.3)
	direction = Vector3(randf_range(-0.8, 0.8), randf_range(-1.0, 0.3), randf_range(-0.8, 0.8))
	restart()
	emitting = true
