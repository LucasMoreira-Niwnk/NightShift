extends RefCounted
## Toda luz que pisca sai de uma lâmpada à vista. Faltava no fundo do corredor do
## térreo e no subsolo, onde havia só uma caixinha escura. Roda antes de teto.gd e
## formas.gd, que baixam e dão forma a estas como às outras.
## Checagem: escala_tests.gd (lâmpadas).

const TETO := 2.86         # o modelo tem 14 cm: encosta no forro antigo
const PAREDE := 2.48       # face das paredes da escada do subsolo
const CAIXINHA := Vector3(0.22, 0.12, 0.16)

static func aplicar(game: Node) -> void:
	var world: Node3D = game.world
	for luz in world.corridor_lights:
		if not acesa(world, luz): por(world, world, luz, Vector3(luz.position.x, TETO, luz.position.z))
	for luz in world.basement.basement_lights:
		var pai: Node3D = luz.get_parent()
		for peca in pai.get_children():
			if peca is MeshInstance3D and peca.mesh is BoxMesh and peca.mesh.size.is_equal_approx(CAIXINHA) and peca.position.distance_to(luz.position) < 0.2: peca.free()
		# As da escada ficam na parede; as outras, no forro.
		var lado := signf(luz.position.x)
		if luz.position.z > 9.0: por(world, pai, luz, Vector3(lado * PAREDE, luz.position.y, luz.position.z), -lado * PI / 2)
		else: por(world, pai, luz, Vector3(luz.position.x, TETO, luz.position.z))

static func acesa(world: Node3D, luz: Light3D) -> bool:
	return world.lighting_fixtures.any(func(no): return no.global_position.distance_to(luz.global_position) < 0.8)

static func por(world: Node3D, pai: Node3D, luz: Light3D, lugar: Vector3, giro: float = 0.0) -> void:
	var nova: Node3D = world.install_fixture(pai, lugar, luz, not is_zero_approx(giro))
	nova.rotation.y = giro
	# A luz pode estar no meio da piscada: o brilho cheio é o do registro.
	for entrada in world.room_lights:
		if entrada.light == luz: nova.nominal = maxf(entrada.energy, 0.01)
