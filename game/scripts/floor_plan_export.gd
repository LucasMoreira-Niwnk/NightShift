extends Node
## ============================================================================
## NIGHTSHIFT — PLANTA DO TABLET
## ============================================================================
## FAMÍLIA: Ferramenta (res://scripts/floor_plan_export.gd)
## QUEM CRIA: main.gd, só com `--floor-plan` (tools/godot.ps1 -Mode planta).
## OBJETIVO DO AGENTE:
##   Fotografa cada andar de cima, sem luz nem teto, e grava em
##   assets/ui/planta-*.webp, que o tablet (huds/live_floor_map.gd) usa de fundo.
##   Rode depois de mover parede ou móvel, senão o mapa do Tab fica antigo.
## AVISO: porta não entra na foto, porque o tablet desenha a folha ao vivo. Vulto,
##   duplo e Mêmesis também não: o mapa não pode entregar a história.
## ============================================================================

const Map := preload("res://scripts/huds/live_floor_map.gd")
const PIXELS_PER_METER := 40
# Altura do corte acima do piso: tira teto, luminária e verga (a porta tem 2,1 m),
# deixa móvel e parede.
const CUT := 2.0
const CAP_LAYER := 1 << 18
# Faixa em z de cada andar: fora dela é marquise, telhado ou poste da rua.
const RANGE := [Vector2(-33, 33), Vector2(-25, 12.6), Vector2(-14.4, 8.4), Vector2(-33, 33)]
# Vão das escadas (x/z): ali a foto desce mais, senão parece que falta o piso.
const MAIN_SHAFT := Rect2(-3, -24.4, 6, 10.4)
const SERVICE_SHAFT := Rect2(-14.4, -10.6, 6.3, 13.7)
const SHAFTS := [[], [MAIN_SHAFT, SERVICE_SHAFT], [SERVICE_SHAFT], []]

var game: Node

func run() -> void:
	while not game.scenery_applied: await get_tree().process_frame
	await get_tree().process_frame
	var world: Node3D = game.world
	# O mundo esconde o 3º andar de quem não está nele, a cada quadro.
	world.set_process(false)
	world.research.root_research.show()
	for node in [world.figure, world.figure_volume, world.figure_mesh, world.double, world.drifting_fog, game.player]: node.hide()
	for door in world.doors.values(): door.hide()
	# O jogo some com objeto pequeno longe da câmera; aqui a câmera vê o andar todo.
	for mesh in game.find_children("*", "GeometryInstance3D", true, false): mesh.visibility_range_end = 0.0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Map.PLAN.get_base_dir()))
	for sector in Map.OFFSETS.size(): await shoot(sector)
	print("FLOOR_PLAN_DONE")
	get_tree().quit(0)

# Parede cortada é oca: sem esta tampa ela apareceria como um vão.
func caps(height: float) -> Node3D:
	var root := Node3D.new()
	for mesh in game.world.find_children("*", "MeshInstance3D", true, false):
		if not mesh.mesh is BoxMesh or not mesh.is_visible_in_tree(): continue
		var bounds: AABB = mesh.global_transform * mesh.get_aabb()
		if bounds.position.y > height - 1.0 or bounds.end.y < height or mesh.material_override == game.world.architecture.glass: continue
		var cap := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(bounds.size.x, bounds.size.z)
		cap.mesh = plane
		cap.layers = CAP_LAYER
		cap.material_override = StandardMaterial3D.new()
		cap.material_override.albedo_color = Color(0.62, 0.72, 0.74)
		cap.position = Vector3(bounds.get_center().x, height - 0.02, bounds.get_center().z)
		root.add_child(cap)
	return root

func picture(view: SubViewport) -> Image:
	for i in 3:
		await get_tree().process_frame
		RenderingServer.force_draw(false)
	return view.get_texture().get_image()

# Retângulo do chão (x/z) em pixels da foto: z cresce para a direita, x para cima.
func pixels(ground: Rect2) -> Rect2i:
	var area: Rect2 = Map.AREA
	return Rect2i(Vector2i((ground.position.y - area.position.y) * PIXELS_PER_METER, (area.end.x - ground.end.x) * PIXELS_PER_METER), Vector2i(ground.size.y * PIXELS_PER_METER, ground.size.x * PIXELS_PER_METER))

func shoot(sector: int) -> void:
	var area: Rect2 = Map.AREA
	var view := SubViewport.new()
	# Na planta o norte (z negativo) fica à esquerda, como no tablet.
	view.size = Vector2i(area.size.y * PIXELS_PER_METER, area.size.x * PIXELS_PER_METER)
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	view.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = area.size.x
	camera.near = 0.01
	camera.far = CUT + 0.8
	camera.environment = Environment.new()
	var center := area.get_center()
	camera.transform = Transform3D(Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), Map.OFFSETS[sector] + Vector3(center.x, CUT, center.y))
	view.add_child(camera)
	camera.current = true
	var tops := caps(Map.OFFSETS[sector].y + CUT)
	add_child(tops)
	var photo := await picture(view)
	camera.far = CUT + 4.4
	var deep := await picture(view)
	var image := Image.create(photo.get_width(), photo.get_height(), false, photo.get_format())
	for shaft in SHAFTS[sector]: image.blit_rect(deep, pixels(shaft), pixels(shaft).position)
	var shown := pixels(Rect2(area.position.x, RANGE[sector].x, area.size.x, RANGE[sector].y - RANGE[sector].x))
	image.blend_rect(photo, shown, shown.position)
	var error := image.save_webp(Map.PLAN % sector, true, 0.9)
	print("FLOOR_PLAN %d %s erro=%d" % [sector, image.get_size(), error])
	view.free()
	tops.free()
