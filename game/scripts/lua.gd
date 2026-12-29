extends RefCounted
# A lua no céu. A luz dela já existia (building_exterior.gd) e brilhava no
# asfalto molhado sem nada lá em cima. A direção sai da própria luz: girou a
# luz, a lua vai junto. Fica fora de `world`, que varre os filhos como cenário.

static func montar(game: Node) -> void:
	var luzes: Array = game.world.find_children("*", "DirectionalLight3D", true, false)
	if luzes.is_empty(): return
	var direcao: Vector3 = luzes[0].global_transform.basis.z.normalized()
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/lua.gdshader")
	material.set_shader_parameter("direcao", direcao)
	# Atrás de vidro e chuva, que também são transparentes.
	material.render_priority = -100
	var disco := QuadMesh.new()
	disco.size = Vector2(2, 2)
	var lua := MeshInstance3D.new()
	lua.name = "Lua"
	lua.mesh = disco
	lua.material_override = material
	lua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# O shader põe a lua na frente de cada câmera; o motor não pode descartá-la.
	lua.extra_cull_margin = 16384.0
	game.add_child(lua)
