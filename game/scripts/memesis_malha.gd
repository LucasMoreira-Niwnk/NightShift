extends Node3D

## ==============================================================================
## NIGHTSHIFT — MÊMESIS DE MALHA (terceiro vulto)
## ==============================================================================
## RELACIONADOS:
##   - assets/models/criatura.glb (a malha; veja a procedência abaixo)
##   - shaders/memesis_malha.gdshader (corpo, com o sumiço da cintura p/ baixo)
##   - shaders/memesis_olhos.gdshader (as brasas, o mesmo dos vultos de névoa)
##   - memesis.gd, memesis_corpo.gd (os dois vultos de névoa)
##   - main.gd (lista do F5), chapter_world.gd (cria os três)
## OBJETIVO DO AGENTE:
##   Os outros dois vultos são névoa e não têm corpo: de perto leem como
##   ausência. Este tem capuz, manto e braços que se mexem — é o vulto para
##   quando o Mêmesis precisa ser visto e reconhecido.
##   Da cintura para baixo ele se desfaz, então não parece apoiado no chão:
##   a metade de cima é coisa, a de baixo é fumaça.
##
## PROCEDÊNCIA DA MALHA:
##   gerada no Tripo e preparada fora do projeto. O original tinha 374.839
##   triângulos e compressão `EXT_meshopt_compression`, que o Godot 4.0 NÃO lê.
##   O que está em assets foi descomprimido, reduzido a ~25.000 triângulos,
##   posto em escala de metro, GIRADO para olhar -Z (vinha olhando +X, e sem
##   isso ele anda de lado) e riggado com dez ossos da cintura para cima.
##   Se trocar a malha, refaça tudo isso — não é importação direta.
##
## O ESQUELETO É SÓ DE CINTURA PARA CIMA:
##   braços, antebraços, ombros, tronco, peito e cabeça. Abaixo da cintura há
##   um osso só, o `quadril`, com o manto inteiro presinho nele. Isso é de
##   propósito: a barra some na transparência, e articular o que não se vê é
##   trabalho jogado fora. Também garante que mover os braços não puxe a saia.
##
## O QUE ELE NÃO FAZ: não tem ciclo de caminhada. `rondar()` desloca o nó e os
##   braços balançam, mas não há passada — o manto desliza. Dar passo de
##   verdade pede animar pernas que a malha não tem.

const CAMINHO := "res://assets/models/criatura.glb"
const SHADER_CORPO := "res://shaders/memesis_malha.gdshader"
const SHADER_OLHOS := "res://shaders/memesis_olhos.gdshader"

const ALTURA := 2.2                    # metros, como a malha sai do preparo
const CINTURA := 1.30                  # onde o manto começa a sumir
const VELOCIDADE := 1.05               # m/s
const CHEGOU := 0.25
const GIRO := 2.5

## Olhos: duas brasas em cima dos olhos PINTADOS na textura, não num lugar
## escolhido no olho. Posição medida: procurei na textura os texels claros e
## quentes dentro do capuz e li a posição 3D dos vértices que caem neles —
## y 2,025, z -0,155, x ±0,040. Valores relativos ao osso da cabeça (y = 2,02).
## Chutando, as brasas ficaram 8,5 cm baixas e acendiam abaixo do rosto.
## Meia-distância: é multiplicada por -1 e +1, não por ±0,5.
const OLHO_SEPARACAO := 0.040
const OLHO_ALTURA := 0.005
const OLHO_FRENTE := -0.158
const OLHO_TAMANHO := 0.048

const RONDA: Array[Vector3] = [
	Vector3(0, 0, 4), Vector3(0, 0, 1), Vector3(-5, 0, 1), Vector3(0, 0, 1),
	Vector3(0, 0, -5), Vector3(5, 0, -6), Vector3(0, 0, -5),
	Vector3(0, 0, -10), Vector3(-5, 0, -10), Vector3(0, 0, -10),
]

var corpo: Node3D = null
var rondando := false
var _destino := 0
var _esqueleto: Skeleton3D = null
var _ossos := {}                       # nome -> índice, resolvido uma vez
var _tempo := 0.0

func _ready() -> void:
	var cena := load(CAMINHO) as PackedScene
	if cena == null:
		push_warning("memesis_malha: %s não encontrado; o vulto de malha fica fora." % CAMINHO)
		return
	corpo = cena.instantiate()
	add_child(corpo)
	# A malha sai do preparo com os pés em y = 0, então nada de deslocar aqui.
	_esqueleto = _achar(corpo, "Skeleton3D") as Skeleton3D
	if _esqueleto != null:
		for i in _esqueleto.get_bone_count():
			_ossos[_esqueleto.get_bone_name(i)] = i
	else:
		push_warning("memesis_malha: malha sem Skeleton3D; os braços ficam parados.")
	_vestir()
	_acender_olhos()
	hide()

func _achar(raiz: Node, tipo: String) -> Node:
	if raiz.get_class() == tipo:
		return raiz
	for f in raiz.get_children():
		var achado := _achar(f, tipo)
		if achado != null:
			return achado
	return null

func _malhas(raiz: Node, fora: Array) -> void:
	if raiz is MeshInstance3D:
		fora.append(raiz)
	for f in raiz.get_children():
		_malhas(f, fora)

## Troca o material importado pelo shader do corpo, levando as texturas junto:
## o shader substitui o material inteiro, então sem repassar albedo, normal e
## ORM a criatura perde o relevo do tecido.
func _vestir() -> void:
	var shader: Shader = load(SHADER_CORPO)
	if shader == null:
		push_warning("memesis_malha: shader do corpo ausente; fica o material cru.")
		return
	var achadas := []
	_malhas(corpo, achadas)
	for mi in achadas:
		var origem := mi.mesh.surface_get_material(0) as StandardMaterial3D
		var pele := ShaderMaterial.new()
		pele.shader = shader
		if origem != null:
			pele.set_shader_parameter("albedo_tex", origem.albedo_texture)
			var nrm := origem.normal_texture
			pele.set_shader_parameter("normal_tex", nrm)
			pele.set_shader_parameter("tem_normal", nrm != null)
			# O importador do glTF espalha o ORM entre rugosidade, oclusão e
			# metal, mas é a MESMA textura: basta a primeira que existir.
			var orm: Texture2D = origem.roughness_texture
			if orm == null: orm = origem.ao_texture
			if orm == null: orm = origem.metallic_texture
			pele.set_shader_parameter("orm_tex", orm)
			pele.set_shader_parameter("tem_orm", orm != null)
		pele.set_shader_parameter("cintura", CINTURA)
		mi.material_override = pele
		# Sem sombra, e isto NAO e detalhe: o passe de sombra ignora o alfa, entao
		# a criatura projetava no chao a silhueta inteira e solida, justamente a
		# metade de baixo que ela nao tem mais. Virava uma poca preta nos pes.
		# Sombra respeitando o desvanecimento exigiria recorte por alfa no passe
		# de sombra, que serrilha a barra; para um vulto que se desfaz, nao ter
		# sombra le melhor que ter uma errada.
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _acender_olhos() -> void:
	if _esqueleto == null or not _ossos.has("cabeca"):
		return
	var shader: Shader = load(SHADER_OLHOS)
	if shader == null:
		return
	# Preso ao osso da cabeça: assim as brasas acompanham quando ele se inclina,
	# em vez de ficarem flutuando onde a cabeça estava.
	var grude := BoneAttachment3D.new()
	grude.name = "Olhar"
	_esqueleto.add_child(grude)
	grude.bone_name = "cabeca"

	var quad := QuadMesh.new()
	quad.size = Vector2(OLHO_TAMANHO, OLHO_TAMANHO)
	for lado in [-1.0, 1.0]:
		var olho := MeshInstance3D.new()
		olho.mesh = quad
		olho.position = Vector3(OLHO_SEPARACAO * lado, OLHO_ALTURA, OLHO_FRENTE)
		olho.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pele := ShaderMaterial.new()
		pele.shader = shader
		# Sementes diferentes: iguais, os dois tremem em compasso e leem como LED.
		pele.set_shader_parameter("seed", 0.0 if lado < 0.0 else 0.37)
		olho.material_override = pele
		grude.add_child(olho)

func _process(delta: float) -> void:
	if not visible:
		return
	_tempo += delta
	_respirar()
	if not rondando or corpo == null:
		return
	var alvo: Vector3 = RONDA[_destino]
	var rumo := alvo - global_position
	rumo.y = 0.0
	if rumo.length() < CHEGOU:
		_destino = (_destino + 1) % RONDA.size()
		return
	global_position += rumo.normalized() * VELOCIDADE * delta
	# A malha foi girada no preparo para olhar -Z, igual ao Godot.
	var desejado := atan2(-rumo.x, -rumo.z)
	global_rotation.y = lerp_angle(global_rotation.y, desejado, delta * GIRO)

## Balanço lento dos braços e da cintura. Frequências primas entre si de
## propósito: em múltiplos, os membros voltam juntos ao mesmo ponto e o
## movimento vira um pêndulo mecânico.
func _respirar() -> void:
	if _esqueleto == null:
		return
	var vivo := 1.6 if rondando else 1.0
	_girar("tronco", Vector3(0.0, sin(_tempo * 0.37) * 0.16, sin(_tempo * 0.23) * 0.05) * vivo)
	_girar("peito", Vector3(sin(_tempo * 0.41) * 0.05, sin(_tempo * 0.29) * 0.10, 0.0) * vivo)
	_girar("cabeca", Vector3(sin(_tempo * 0.31) * 0.08, sin(_tempo * 0.19) * 0.14, 0.0))

	# Os dois braços em contrafase: juntos, o vulto parece bater asas.
	var bal := sin(_tempo * 0.53) * 0.22 * vivo
	var cot := sin(_tempo * 0.47 + 1.1) * 0.16 * vivo
	_girar("braco_dir", Vector3(0.0, 0.0, bal))
	_girar("braco_esq", Vector3(0.0, 0.0, -bal))
	_girar("antebraco_dir", Vector3(0.0, sin(_tempo * 0.61) * 0.12, cot))
	_girar("antebraco_esq", Vector3(0.0, -sin(_tempo * 0.61) * 0.12, -cot))

func _girar(nome: String, euler: Vector3) -> void:
	if not _ossos.has(nome):
		return
	_esqueleto.set_bone_pose_rotation(_ossos[nome], Quaternion.from_euler(euler))

func chamar_para_frente(olho: Camera3D) -> void:
	if olho == null or corpo == null:
		return
	var frente := -olho.global_transform.basis.z
	frente.y = 0.0
	if frente.length_squared() < 0.0001:
		frente = Vector3.FORWARD
	global_position = olho.global_position + frente.normalized() * 2.8
	global_position.y = 0.0
	look_at(Vector3(olho.global_position.x, global_position.y, olho.global_position.z))
	rondando = false
	show()

func rondar() -> void:
	if corpo == null:
		return
	_destino = 0
	global_position = RONDA[0]
	rondando = true
	show()

func parar() -> void:
	rondando = false
	hide()
