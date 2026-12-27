extends RefCounted
## NIGHTSHIFT — ABANDONO: por onde a chuva desce o prédio.
## Cada prumo começa no telhado e desce reto: mancha no teto, goteira, pocinha no
## chão e, embaixo dela, a mancha do andar seguinte. É a única fonte de mancha de
## teto; os pontos foram escolhidos em chão livre nos três andares.
## Checagem: abandono_tests.gd. A gota e a onda na poça são do goteira.gdshader.

const Kit = preload("res://scripts/abandono/kit.gd")
const TETO := 3.0
# x, z, tamanho da mancha no teto mais alto, andar onde começa (2 = 3º andar). O
# 2º andar acaba em z 10: a mancha da entrada tem só o telhado em cima.
const PRUMOS := [
	[-5.32, 10.88, Vector2(3.4, 2.6), 0],
	[5.58, 6.68, Vector2(2.6, 2.4), 2], [3.62, 3.07, Vector2(2.4, 2.4), 2], [6.43, -0.38, Vector2(2.2, 2.4), 2],
	[-3.22, 5.58, Vector2(2.8, 3.0), 2], [-1.02, -13.22, Vector2(2.2, 2.4), 2], [-0.82, -5.62, Vector2(2.4, 2.8), 2],
	[-2.97, -7.82, Vector2(2.6, 2.4), 2], [-5.78, -11.72, Vector2(2.8, 2.6), 2],
	[5.58, -11.12, Vector2(2.8, 2.4), 2], [2.88, -7.82, Vector2(2.8, 2.6), 2],
]

# Um kit por andar; a cópia da recepção (cap. 4) repete o que é da recepção.
static func montar(world: Node3D, geral: Node3D) -> Array:
	var andares := [
		Kit.new(world, geral, "Abandono_goteiras_terreo", Vector3.ZERO, 0.0),
		Kit.new(world, geral, "Abandono_goteiras_segundo", Vector3.ZERO, 4.2),
		Kit.new(world, world.research.root_research, "Abandono_goteiras_terceiro", Vector3.ZERO, 8.4),
	]
	var copia := Kit.new(world, world.research.root_fake, "Abandono_goteiras_terreo", world.research.FAKE, 0.0)
	for prumo in PRUMOS:
		for andar in range(prumo[3], -1, -1):
			# Desce perdendo água: cada mancha é um pouco menor que a de cima.
			var tamanho: Vector2 = prumo[2] * pow(0.88, prumo[3] - andar)
			vazar(andares[andar], prumo, tamanho, andar)
			if andar == 0 and prumo[1] > 4.0: vazar(copia, prumo, tamanho, andar)
	return andares + [copia]

static func vazar(k: RefCounted, prumo: Array, tamanho: Vector2, andar: int) -> void:
	k.infiltracao(Vector3(prumo[0], TETO, prumo[1]), tamanho)
	var raio := 0.26 if andar == 0 else 0.36
	agua(k, "Pocinha", prumo, raio, false)
	agua(k, "Gota", prumo, raio, true)

static func agua(k: RefCounted, nome: String, prumo: Array, raio: float, gota: bool) -> void:
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE * raio * 2.0
	# O shader estica a gota até o teto: sem esta caixa ela sumiria com o chão fora da tela.
	if gota: plano.custom_aabb = AABB(Vector3(-0.1, 0, -0.1), Vector3(0.2, TETO, 0.2))
	var chave := "agua %s %s" % [raio, gota]
	var feitos := Kit.Art.cache("abandono_material")
	if not feitos.has(chave):
		var material := ShaderMaterial.new()
		material.shader = preload("res://shaders/goteira.gdshader")
		material.set_shader_parameter("gota", gota)
		material.set_shader_parameter("raio", raio)
		feitos[chave] = material
	var no := MeshInstance3D.new()
	no.name = nome
	no.mesh = plano
	no.material_override = feitos[chave]
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.visibility_range_end = Kit.ALCANCE
	k.raiz.add_child(no, true)
	no.position = Vector3(prumo[0], 0.006, prumo[1])
