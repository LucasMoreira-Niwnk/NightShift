extends RefCounted
# Ferramentas para os setores sem registro (3º andar, subsolo e salas da
# simulação). O 3º andar fica em cima do 2º. Os outros ficam em "bolsões"
# afastados do terreno, além do alcance da câmera do jogador (70 m), e se ligam
# ao prédio por portas de transição.
const Art = preload("res://scripts/art.gd")
const HEIGHT := 3.0
var world: Node3D
var root: Node3D
var origin := Vector3.ZERO

func _init(target_world: Node3D, parent: Node3D, offset: Vector3) -> void:
	world = target_world
	root = parent
	origin = offset

func at(point: Vector3) -> Vector3:
	return origin + point

func box(point: Vector3, size: Vector3, kind: String = "wall", collision: bool = true, color: Color = Color.WHITE) -> MeshInstance3D:
	return world.box(root, point, size, kind, collision, color)

func floor_slab(x0: float, z0: float, x1: float, z1: float, kind: String, height: float = HEIGHT, y: float = 0.0) -> void:
	var center := Vector3((x0 + x1) / 2, y, (z0 + z1) / 2)
	var size := Vector2(absf(x1 - x0), absf(z1 - z0))
	box(center + Vector3(0, -0.15, 0), Vector3(size.x, 0.3, size.y), kind)
	# Teto grosso: no bolsão não há prédio por cima, então a laje também
	# segura a luz da lua fora do ambiente.
	box(center + Vector3(0, height + 0.2, 0), Vector3(size.x, 0.4, size.y), "ceiling")

# Parede com rodameio, rodapé e friso, como chapter_world.wall().
func wall(point: Vector3, size: Vector3, kind: String = "wall_green", trim: bool = true) -> void:
	box(point, size, kind)
	if not trim or size.y < 2.4: return
	var base_y := point.y - size.y / 2
	var lower := Vector3(size.x + 0.012, 1.05, size.z + 0.012)
	var panel := preload("res://scripts/materials.gd").architectural("wall_green")
	panel.set_shader_parameter("tint", Color(0.3, 0.4, 0.35))
	Art.box(root, Vector3(point.x, base_y + 0.525, point.z), lower, Color.WHITE, panel)
	Art.box(root, Vector3(point.x, base_y + 0.08, point.z), Vector3(size.x + 0.035, 0.16, size.z + 0.035), Color(0.065, 0.085, 0.075))
	Art.box(root, Vector3(point.x, base_y + 1.07, point.z), Vector3(size.x + 0.025, 0.055, size.z + 0.025), Color(0.09, 0.13, 0.12))

# Parede ao longo de X (z constante), com vãos de 1,5 m centrados em `gaps`.
func wall_x(z: float, x0: float, x1: float, gaps: Array = [], kind: String = "wall_green", height: float = HEIGHT, y: float = 0.0) -> void:
	var cursor := x0
	var sorted := gaps.duplicate()
	sorted.sort()
	for gap in sorted:
		if gap - 0.75 > cursor: wall(Vector3((cursor + gap - 0.75) / 2, y + height / 2, z), Vector3(gap - 0.75 - cursor, height, 0.2), kind)
		box(Vector3(gap, y + 2.5 + (height - 2.5) / 2, z), Vector3(1.5, height - 2.5, 0.2), kind)
		cursor = gap + 0.75
	if x1 > cursor: wall(Vector3((cursor + x1) / 2, y + height / 2, z), Vector3(x1 - cursor, height, 0.2), kind)

# Parede ao longo de Z (x constante).
func wall_z(x: float, z0: float, z1: float, gaps: Array = [], kind: String = "wall_green", height: float = HEIGHT, y: float = 0.0) -> void:
	var cursor := z0
	var sorted := gaps.duplicate()
	sorted.sort()
	for gap in sorted:
		if gap - 0.75 > cursor: wall(Vector3(x, y + height / 2, (cursor + gap - 0.75) / 2), Vector3(0.2, height, gap - 0.75 - cursor), kind)
		box(Vector3(x, y + 2.5 + (height - 2.5) / 2, gap), Vector3(0.2, height - 2.5, 1.5), kind)
		cursor = gap + 0.75
	if z1 > cursor: wall(Vector3(x, y + height / 2, (cursor + z1) / 2), Vector3(0.2, height, z1 - cursor), kind)

func light(point: Vector3, color: Color = Color(0.86, 0.82, 0.68), energy: float = 0.8, reach: float = 6.0, shadows: bool = false, pulse: bool = true) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = point
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = reach
	lamp.shadow_enabled = shadows
	lamp.shadow_bias = 0.04
	root.add_child(lamp)
	world.interior_lights.append(lamp)
	if pulse: world.pulse_light(lamp)
	world.install_fixture(root, point + Vector3(0, 0.1, 0), lamp)
	return lamp

# Luz de emergência: independente da rede (não entra no apagão).
func emergency(point: Vector3, reach: float = 6.0) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = point
	lamp.light_color = Color(1, 0.09, 0.04)
	lamp.light_energy = 0.75
	lamp.omni_range = reach
	lamp.visible = false
	world.emergency_root.add_child(lamp)
	lamp.global_position = root.global_position + point
	var housing := Art.box(world.emergency_root, lamp.global_position + Vector3(0, 0.12, 0), Vector3(0.28, 0.08, 0.12), Color(0.35, 0.05, 0.03))
	housing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.emergency_lights.append(lamp)
	return lamp

func door(id: String, point: Vector3, label: String, along_z: bool = true) -> Node3D:
	world.make_door(id, at(point), label)
	var made: Node3D = world.doors[id]
	made.rotation.y = PI / 2 if along_z else 0.0
	return made

func item(id: String, prompt: String, point: Vector3, size: Vector3, look: String = "") -> StaticBody3D:
	var body: StaticBody3D = world.item(id, prompt, at(point), size, Color.WHITE, false)
	match look:
		"paper": Art.paper(body, Vector3(size.x, 0.02, size.z), false)
		"envelope": Art.paper(body, Vector3(size.x, 0.02, size.z), true)
		"binder": Art.external(body, "binder_notebook", Vector3(0, -size.y * 0.5, 0), size)
		"radio": Art.external(body, "vintage_radio_transceiver", Vector3(0, -size.y * 0.5, 0), size)
		"phone": Art.imported(body, "office_phone", Vector3(0, -size.y / 2, 0), Vector3(0.35, 0.2, 0.3))
		"box": Art.rounded_box(body, Vector3.ZERO, size, Color(0.07, 0.09, 0.085))
	return body

func plaque(text: String, point: Vector3, angle: float = 0.0, scale: float = 0.0013) -> Label3D:
	var label: Label3D = world.add_sign(text, at(point), angle)
	label.pixel_size = scale
	return label

func table(point: Vector3, size: Vector2, angle: float = 0.0) -> void:
	world.table(at(point), size, angle)

func screen(parent: Node3D, point: Vector3, size: Vector2, color: Color, angle: float = 0.0) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	mesh.mesh = quad
	mesh.position = point
	mesh.rotation.y = angle
	mesh.material_override = lit(color)
	parent.add_child(mesh)
	return mesh

# Tela acesa no vidro da propria TV (Art.imported "crt_monitor").
func tube(tv: Node3D, color: Color) -> MeshInstance3D:
	var glass := Art.crt_glass(tv)
	glass.material_override = lit(color)
	return glass

func lit(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.8
	return material

# Lance de escada reto ao longo de Z, com rampa de colisão contínua sob os
# degraus visíveis (mesmo princípio de folded_stairs.gd).
func flight(x: float, start_z: float, end_z: float, start_y: float, end_y: float, width: float = 2.1, kind: String = "service_floor") -> void:
	var run := absf(end_z - start_z)
	var rise := end_y - start_y
	var length := sqrt(run * run + rise * rise)
	var slope := -atan2(rise, end_z - start_z)
	if absf(slope) > PI / 2: slope += PI if slope < 0 else -PI
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, 0.12, length)
	collision.shape = shape
	body.add_child(collision)
	body.position = Vector3(x, (start_y + end_y) / 2 - 0.06 * cos(slope), (start_z + end_z) / 2 - 0.06 * sin(slope))
	body.rotation.x = slope
	root.add_child(body)
	var steps := int(round(absf(rise) / 0.18))
	for index in range(steps):
		var height := lerpf(start_y, end_y, (index + 1.0) / steps)
		var z := lerpf(start_z, end_z, (index + 0.5) / steps)
		box(Vector3(x, height - 0.1, z), Vector3(width, 0.2, run / steps), kind, false)
		Art.box(root, Vector3(x, height + 0.007, z), Vector3(width - 0.06, 0.012, 0.045), Color(0.58, 0.49, 0.24))
	for side in [-1.0, 1.0]:
		var rail := StaticBody3D.new()
		var rail_shape := CollisionShape3D.new()
		var rail_box := BoxShape3D.new()
		rail_box.size = Vector3(0.09, 1.1, length)
		rail_shape.shape = rail_box
		rail.add_child(rail_shape)
		rail.position = Vector3(x + side * (width / 2 + 0.03), (start_y + end_y) / 2 + 0.53, (start_z + end_z) / 2)
		rail.rotation.x = slope
		root.add_child(rail)
		var bar := box(rail.position + Vector3(0, 0.45, 0), Vector3(0.05, 0.05, length), "metal", false)
		bar.rotation.x = slope

func landing(center: Vector3, size: Vector2, kind: String = "service_floor") -> void:
	box(center - Vector3.UP * 0.1, Vector3(size.x, 0.2, size.y), kind)

# Persianas fechadas: a chuva só se ouve. Mantém a sensação de andar alto sem
# mostrar uma fachada que o prédio não tem.
func blinds(point: Vector3, width: float, angle: float) -> void:
	var holder := Node3D.new()
	holder.position = point
	holder.rotation.y = angle
	root.add_child(holder)
	Art.box(holder, Vector3.ZERO, Vector3(width + 0.16, 1.5, 0.06), Color(0.08, 0.11, 0.1))
	for index in range(18):
		Art.box(holder, Vector3(0, -0.68 + index * 0.08, 0.05), Vector3(width, 0.05, 0.012), Color(0.55, 0.56, 0.5))
	Art.box(holder, Vector3(0, -0.8, 0.07), Vector3(width + 0.2, 0.05, 0.14), Color(0.32, 0.33, 0.3))
