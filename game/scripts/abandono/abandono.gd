extends RefCounted
## NIGHTSHIFT — ABANDONO: monta o desgaste de cada sala por cima do cenário.
## QUEM CHAMA: main.gd, depois da cena editável (que casa peça por posição e não
## pode ver nada disto). Cada sala é um arquivo com `const AREAS := [Rect2(x, z,
## largura, fundo)]` e `static func montar(k)`, onde `k` é o kit.gd.

const Kit = preload("res://scripts/abandono/kit.gd")
const Goteiras = preload("res://scripts/abandono/goteiras.gd")
const TERREO := 0.0
const SEGUNDO := 4.2
const TERCEIRO := 8.4
# [arquivo, andar]. O subsolo fica no bolsão de basement.gd, em x = -160.
const SALAS := [
	["recepcao", TERREO], ["corredor_terreo", TERREO], ["seguranca", TERREO], ["almoxarifado", TERREO], ["sala_tecnica", TERREO],
	["copa", TERREO], ["arquivo", TERREO], ["sanitarios", TERREO], ["escadas", TERREO],
	["corredor_segundo", SEGUNDO], ["ti", SEGUNDO], ["administracao", SEGUNDO], ["reunioes", SEGUNDO], ["pessoal", SEGUNDO],
	["gerencia", SEGUNDO], ["sanitarios_segundo", SEGUNDO],
	["corredor_pesquisa", TERCEIRO], ["rh", TERCEIRO], ["arquivo_historico", TERCEIRO], ["observacao", TERCEIRO], ["equipamentos", TERCEIRO],
	["subsolo", TERREO],
]
# Lugares que a história mostra como cópia de outro: [sala, origem, pai em research].
# O corredor que se repete fica de fora: o jogador procura o que mudou nele, e
# lixo novo viraria pista falsa.
const COPIAS := [["recepcao", Vector3(160, 0, 100), "root_fake"]]

# Kits montados, para o teste.
static func montar(game: Node) -> Array:
	var geral := Node3D.new()
	geral.name = "Abandono"
	game.world.add_child(geral)
	var feitos: Array = []
	for entrada in SALAS:
		var caminho: String = "res://scripts/abandono/%s.gd" % entrada[0]
		if ResourceLoader.exists(caminho): feitos.append_array(montar_uma(game.world, geral, load(caminho), entrada[0], entrada[1]))
	Goteiras.montar(game.world, geral)
	# Depois das salas: a planta que elas puseram também seca.
	envelhecer(game.world)
	return feitos

# A sala e as cópias dela. O 3º andar e os bolsões somem e reaparecem com o setor
# deles, então o desgaste mora dentro do setor.
static func montar_uma(world: Node3D, geral: Node3D, sala: GDScript, nome: String, andar: float) -> Array:
	var pai: Node3D = geral
	var origem := Vector3.ZERO
	if andar == TERCEIRO: pai = world.research.root_research
	if nome == "subsolo":
		pai = world.basement.root_base
		origem = world.basement.BASE
	var feitos := [montar_em(world, sala, pai, nome, origem, andar, false)]
	for copia in COPIAS:
		if copia[0] == nome: feitos.append(montar_em(world, sala, world.research.get(copia[2]), nome, copia[1], 0.0, true))
	return feitos

static func montar_em(world: Node3D, sala: GDScript, pai: Node3D, nome: String, origem: Vector3, andar: float, copia: bool) -> RefCounted:
	var k := Kit.new(world, pai, "Abandono_" + nome, origem, andar)
	k.copia = copia
	k.areas = sala.AREAS
	sala.montar(k)
	return k

# O que já está no cenário e não aguentaria dois anos assim: planta sem rega e
# porta com cara de nova. Só a cor muda; malha, posição e colisão ficam.
static func envelhecer(world: Node3D) -> void:
	# Busca por "*" e filtro à mão: no Godot 4.0, find_children com outro padrão não
	# desce por dentro de nó cujo nome não bate. Muito mais vermelho que verde,
	# senão a folha só escurece e continua viva.
	for malha in world.find_children("*", "MeshInstance3D", true, false):
		if str(malha.name).begins_with("potted_plant_01_leaves"): tingir(malha.get_parent(), Color(0.90, 0.53, 0.34), ["leaves", "stem"])
	for id in world.doors:
		var porta: Node3D = world.doors[id]
		# O subsolo continua em uso e limpo.
		if porta.global_position.x < -100.0: continue
		var tom: float = [0.52, 0.64, 0.76][absi(hash(id)) % 3]
		tingir(porta, Color(tom, tom * 0.93, tom * 0.80), [])

static func tingir(raiz: Node, cor: Color, partes: Array) -> void:
	var feitos := Kit.Art.cache("abandono_tinta")
	for malha in raiz.find_children("*", "MeshInstance3D", true, false):
		if not malha.visible or malha.mesh == null: continue
		if not partes.is_empty() and not partes.any(func(p): return p in str(malha.name)): continue
		for i in malha.mesh.get_surface_count():
			var atual: Material = malha.get_active_material(i)
			if not atual is BaseMaterial3D or atual.metallic > 0.5: continue
			var chave := [atual, cor]
			if not feitos.has(chave):
				var gasto: BaseMaterial3D = atual.duplicate()
				gasto.albedo_color = atual.albedo_color * cor
				feitos[chave] = gasto
			if malha.material_override != null: malha.material_override = feitos[chave]
			else: malha.set_surface_override_material(i, feitos[chave])
