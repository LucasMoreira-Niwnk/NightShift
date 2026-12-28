extends RefCounted
## Devolve a forma aos modelos que a montagem espremeu na caixa pedida, com um
## fator por eixo (Art.load_fitted, prop_slot.gd). Cada um volta a crescer igual
## para os lados, com a base no mesmo apoio, e leva a colisão e o que está em cima.
## Mesa e cadeira: mesas.gd. Porta: portas.gd. Extintor não se mexe.

const Art = preload("res://scripts/art.gd")
const Partes = preload("res://scripts/escala/formas_partes.gd")
# Abaixo disso não se nota.
const LIMITE := 1.2
# Escala no mundo; 1 é o tamanho do arquivo, que é o real. 0 mantém a altura.
const ESCALA := {
	"street_lamp_01_1k": 0.0, "potted_plant_01_1k": 0.0, "painted_wooden_bench_1k": 0.0, "coatRackStanding": 0.0,
	"crt_monitor": 0.0, "desk_lamp_arm_01_1k": 0.67, "vintage_radio_transceiver_1k": 1.1, "binder_notebook_1k": 1.5,
	"office_printer": 1.3, "computerKeyboard": 1.75, "trashcan": 1.15, "book_encyclopedia_set_01_1k": 1.0,
	"clipboard_1k": 0.87,
}
const PROPRIOS := ["drawer_cabinet_1k", "plastic_broom_1k", "power_box_01_1k", "office_notepads_1k", "mounted_fluorescent_lights_1k", "shrub_01_1k"]
const BASE := Vector3(0.5, 0, 0.5)
# Bulbo da luminária de mesa, na boca da cúpula.
const LAMPADA := Vector3(-0.012, 0.65, -0.19)

static func aplicar(game: Node) -> void:
	var cena := levantar(game)
	# O gaveteiro antes: ele ergue as pastas que estão nele.
	for no in cena.modelos.get("drawer_cabinet_1k", []): gaveteiro(game, no, cena)
	for nome in ESCALA:
		for no in cena.modelos.get(nome, []): comum(nome, no, cena)
	for no in cena.modelos.get("plastic_broom_1k", []): Partes.vassoura(no)
	for no in cena.modelos.get("power_box_01_1k", []): Partes.quadro(no)
	for no in cena.modelos.get("office_notepads_1k", []): Partes.blocos(no)
	for no in cena.modelos.get("mounted_fluorescent_lights_1k", []): Partes.fluorescente(no, game.world.emergency_root)
	for no in cena.modelos.get("shrub_01_1k", []): Partes.moita(no)
	Partes.rato(game.computer)
	empilhar(cena.modelos.get("binder_notebook_1k", []))

# Uma passada só pela cena: modelos deformados por nome, caixas de colisão e lâmpadas acesas.
static func levantar(game: Node) -> Dictionary:
	var cena := {"modelos": {}, "colisores": [], "brilhos": []}
	for no in game.find_children("*", "Node3D", true, false):
		if no is CollisionShape3D:
			if no.shape is BoxShape3D: cena.colisores.append(no)
		elif no is MeshInstance3D and no.mesh is SphereMesh: cena.brilhos.append(no)
		elif not no.scene_file_path.is_empty():
			var nome := modelo(no).get_file().get_basename()
			if not (ESCALA.has(nome) or nome in PROPRIOS) or razao(no, nome == "crt_monitor") < LIMITE: continue
			if not cena.modelos.has(nome): cena.modelos[nome] = []
			cena.modelos[nome].append(no)
	return cena

# As salas gravadas no editor usam cópias do modelo ("variant_c565…"); o arquivo
# de origem fica anotado no pai.
static func modelo(no: Node) -> String:
	if "scenery_models" in no.scene_file_path and no.get_parent().has_meta("source_scene"): return no.get_parent().get_meta("source_scene").resource_path
	return no.scene_file_path

# Quanto um eixo foi mais esticado que o outro. TV só se vê de frente.
static func razao(no: Node3D, frente: bool) -> float:
	var e := no.global_transform.basis.get_scale().abs()
	if frente: return maxf(e.x, e.y) / minf(e.x, e.y)
	return e[e.max_axis_index()] / maxf(e[e.min_axis_index()], 0.0001)

static func caixa_de(no: Node3D) -> AABB:
	return Art.mesh_bounds(no, no.get_parent().global_transform)

# Caixa do modelo no sistema dele, sem escala nenhuma.
static func original(no: Node3D) -> AABB:
	return Art.mesh_bounds(no, no.transform.affine_inverse())

# `ponto`, no sistema do modelo, fica parado. Devolve o que leva o lugar antigo ao novo.
static func escalar(no: Node3D, escala: float, ponto: Vector3) -> Transform3D:
	var antes := no.global_transform
	var base := antes.basis.orthonormalized() * Basis.from_scale(Vector3.ONE * escala)
	no.global_transform = Transform3D(base, antes * ponto - base * ponto)
	return no.global_transform * antes.affine_inverse()

# `apoio`: que fração da caixa do modelo fica parada.
static func uniforme(no: Node3D, escala: float, colisores: Array, apoio: Vector3 = BASE) -> Transform3D:
	var antes := caixa_de(no)
	var caixa := original(no)
	var muda := escalar(no, escala, caixa.position + caixa.size * apoio)
	# Peça tombada se apoia de lado, não na base do modelo.
	if absf(no.global_transform.basis.y.normalized().y) < 0.99: no.global_position.y += antes.position.y - caixa_de(no).position.y
	acompanhar(no, antes, caixa.size * escala, colisores)
	return muda

# A caixa de colisão que cobria o modelo passa a ter o tamanho novo dele.
static func acompanhar(no: Node3D, antes: AABB, tamanho: Vector3, colisores: Array) -> void:
	for colisor in colisores:
		if colisor.global_position.distance_squared_to(antes.get_center()) > 0.04: continue
		var caixa: AABB = colisor.global_transform * AABB(-colisor.shape.size / 2, colisor.shape.size)
		var folga: Vector3 = caixa.size / antes.size
		if folga[folga.min_axis_index()] < 0.75 or folga[folga.max_axis_index()] > 1.35: continue
		var vira: Basis = colisor.global_transform.basis.orthonormalized().inverse() * no.global_transform.basis.orthonormalized()
		var forma := BoxShape3D.new()
		forma.size = Vector3(absf(vira.x.x), absf(vira.x.y), absf(vira.x.z)) * tamanho.x + Vector3(absf(vira.y.x), absf(vira.y.y), absf(vira.y.z)) * tamanho.y + Vector3(absf(vira.z.x), absf(vira.z.y), absf(vira.z.z)) * tamanho.z
		colisor.shape = forma
		colisor.global_position = caixa_de(no).get_center()

static func comum(nome: String, no: Node3D, cena: Dictionary) -> void:
	var altura := no.global_transform.basis.get_scale().y
	var escala: float = ESCALA[nome] if ESCALA[nome] > 0.0 else altura
	var apoio := BASE
	var antes := caixa_de(no)
	match nome:
		"binder_notebook_1k":
			if str(no.get_parent().get_parent().name) == "logbook": escala = 1.9
		"trashcan":
			# A da calçada é das grandes.
			if antes.size.y > 0.8: escala = altura
		"book_encyclopedia_set_01_1k":
			# Encostados num lado da prateleira, ora um, ora outro: a sobra vira vão.
			apoio.x = float(absi(int(antes.position.y * 10.0) + int(antes.position.z * 10.0)) % 2)
	# O cabide é uma cruz fina: a colisão continua só em volta do pé.
	uniforme(no, escala, [] if nome == "coatRackStanding" else cena.colisores, apoio)
	if nome == "crt_monitor":
		for vidro in no.find_children("*", "MeshInstance3D", true, false):
			if vidro.material_override is ShaderMaterial: vidro.material_override.set_shader_parameter("glass_aspect", Art.GLASS.size.x / Art.GLASS.size.y)
	elif nome == "desk_lamp_arm_01_1k":
		for brilho in cena.brilhos:
			if antes.has_point(brilho.global_position): brilho.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * escala), no.global_transform * LAMPADA)

# O modelo é uma estante de 1,88 m com gavetas embaixo.
const GAVETEIRO := 0.93

static func gaveteiro(game: Node, no: Node3D, cena: Dictionary) -> void:
	var antes := caixa_de(no)
	var alto := original(no).size.y
	var escala := GAVETEIRO
	var cresce := AABB(antes.position + Vector3(-0.5, antes.size.y, -0.5), Vector3(antes.size.x + 1.0, maxf(alto * GAVETEIRO - antes.size.y, 0.0), antes.size.z + 1.0))
	# Alto, taparia o que se lê na parede atrás dele: aí ele encolhe por igual.
	for alvo in game.world.objects.values():
		if not alvo.is_ancestor_of(no) and cresce.intersects(caixa_de(alvo)): escala = antes.size.y / alto
	# Costas na parede. O da recepção foi posto no editor de costas para a sala.
	var muda := uniforme(no, escala, cena.colisores, Vector3(0.5, 0, 1 if str(no.name).ends_with("_1766") else 0))
	for sala in game.abandono:
		for peca in sala.raiz.get_children():
			if not (peca is MeshInstance3D or peca.has_meta("source_scene")) or peca.is_ancestor_of(no): continue
			var caixa := caixa_de(peca)
			var pe := Vector3(caixa.get_center().x, caixa.position.y, caixa.get_center().z)
			if caixa.position.y < antes.position.y + 0.3 or not antes.grow(0.05).has_point(pe): continue
			# A poeira cobre a tábua inteira: encolhe com ela.
			if peca is MeshInstance3D: peca.global_transform = muda * peca.global_transform
			else: peca.global_position += muda * pe - pe

# Pasta em cima de pasta: a de cima desce até a de baixo, que ficou mais fina.
static func empilhar(pastas: Array) -> void:
	for cima in pastas:
		var caixa := caixa_de(cima)
		for baixo in pastas:
			var outra := caixa_de(baixo)
			var falta := caixa.position.y - outra.end.y
			if falta > 0.0 and falta < 0.05 and outra.has_point(Vector3(caixa.get_center().x, outra.get_center().y, caixa.get_center().z)): cima.global_position.y -= falta
