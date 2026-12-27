extends Node3D

# Preserve the dedicated render pass used by the camera discomfort effect.
const FPV_LAYER := 16
# Movimentos curtos por cima da pegada, em segundos. `mover("usar")` começa um.
const DURACAO := {"sacar": 0.45, "clicar": 0.22, "usar": 0.4}
const ATRASO := 0.06  # quanto a mão pode ficar para trás quando a câmera vira
var time := 0.0
var walking := false
var light: SpotLight3D
var rig: Node3D
var skeleton: Skeleton3D
var torch: Node3D
var lens_point := Vector3.ZERO
var base := Vector3.ZERO
var standalone_preview := false
var falta := {"sacar": 0.0, "clicar": 0.0, "usar": 0.0}  # de 1 até 0
var giro_base := Vector3.ZERO
var arrasto := Vector2.ZERO
var camera_antes := Basis.IDENTITY
var polegar := -1
var polegar_base := Quaternion.IDENTITY

func _ready() -> void:
	rig = $ArmRig
	skeleton = $ArmRig/arms/Skeleton3D
	torch = $Lanterna
	light = $FlashlightBeam
	base = position
	giro_base = rotation
	fpv_layer(rig)
	fpv_layer(torch)
	fpv_layer($UniformSleeve)
	# Play the pose authored in the 3D editor once. Never rebuild the scene's
	# bones, meshes or flashlight transform here: visual edits must survive.
	var pose: AnimationPlayer = $PoseAnimation
	pose.play("Pegada")
	pose.advance(0)
	pose.stop(true)
	skeleton.force_update_all_bone_transforms()
	polegar = skeleton.find_bone("finger_thumb2.r")
	polegar_base = skeleton.get_bone_pose_rotation(polegar)
	var view := get_parent() as Camera3D
	standalone_preview = view == null
	if standalone_preview:
		view = $Preview/PreviewCamera
		# Match the player's camera origin even after editing the root placement.
		view.global_transform = Transform3D.IDENTITY
		view.make_current()
	else:
		# Authoring lights/environment must never leak into the actual level/CCTV.
		$Preview.free()
	lens_point = find_lens(torch)
	light.position = lens_point + Vector3(0, 0, -0.008)
	light.look_at(view.to_global(Vector3(0, 0, -15)), Vector3.UP)
	light.visible = standalone_preview
	# Ao pegar a lanterna e ao voltar de um documento ou do monitor, a mão sobe
	# em vez de surgir pronta.
	visibility_changed.connect(func(): if visible: mover("sacar"))

func mover(nome: String) -> void:
	falta[nome] = 1.0

func find_lens(node: Node3D) -> Vector3:
	if node is MeshInstance3D and "front lens" in node.name.to_lower().replace("_", " "):
		return global_transform.affine_inverse() * node.global_transform * node.get_aabb().get_center()
	for child in node.get_children():
		if child is Node3D:
			var result := find_lens(child)
			if result != Vector3.ZERO: return result
	return Vector3.ZERO

func fpv_layer(node: Node) -> void:
	if node is MeshInstance3D:
		node.layers = 2 | FPV_LAYER
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children(): fpv_layer(child)

func _process(delta: float) -> void:
	if standalone_preview: return
	time += delta * (7.5 if walking else 1.5)
	var amplitude := 0.005 if walking else 0.0012
	var clicando: bool = falta.clicar > 0.0
	for nome in falta: falta[nome] = maxf(falta[nome] - delta / DURACAO[nome], 0.0)
	var descida: float = falta.sacar * falta.sacar
	var clique := sin(falta.clicar * PI)
	var uso := sin(falta.usar * PI)
	if clicando: skeleton.set_bone_pose_rotation(polegar, polegar_base * Quaternion(Vector3.BACK, 0.45 * clique))
	var camera: Basis = get_parent().global_transform.basis.orthonormalized()
	var virada := (camera_antes.inverse() * camera).get_euler()
	camera_antes = camera
	arrasto = ((arrasto + Vector2(virada.x, virada.y) * 0.3) * exp(-9.0 * delta)).limit_length(ATRASO)
	position = base + Vector3(sin(time) * amplitude, cos(time * 2) * amplitude, 0)
	position += Vector3(0.03, -0.24, 0.05) * descida + Vector3(-0.02, 0.014, -0.055) * uso + Vector3(0, -0.004, 0.003) * clique
	rotation = giro_base + Vector3(-0.5 * descida - 0.05 * uso + 0.025 * clique - arrasto.x, -arrasto.y, 0.1 * uso)
