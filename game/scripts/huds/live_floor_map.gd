extends Control
# Mapa do tablet. O fundo é uma foto de cima de cada andar, feita por
# floor_plan_export.gd (tools/godot.ps1 -Mode planta, no projeto 4.0): refaça depois de
# mover parede ou móvel. Portas, câmeras e jogador são desenhados ao vivo.

# Piso de cada andar (0 térreo · 1 segundo andar · 2 sem registro · 3 subsolo) e
# o retângulo x/z em volta dele que a planta mostra.
const OFFSETS := [Vector3.ZERO, Vector3(0, 4.2, 0), preload("res://scripts/research_floor.gd").RESEARCH, preload("res://scripts/basement.gd").BASE]
const AREA := Rect2(-15, -33, 30, 66)
const PLAN := "res://assets/ui/planta-%d.webp"

# Guardada aqui: solta depois do _draw, a foto sairia da memória e viraria branco.
var plan: Texture2D
var plan_sector := -1
var game: Node
var floor_mode := -1
var zoom := 1.0
var origin := Vector2.ZERO
var scale_unit := 1.0
var rooms: Array = []
var upper := false
# 0 térreo · 1 segundo andar · 2 sem registro (3º) · 3 subsolo
var sector := 0
var offset := Vector3.ZERO

func _ready() -> void:
	custom_minimum_size = Vector2(360, 300)
	size_flags_horizontal = SIZE_EXPAND_FILL
	size_flags_vertical = SIZE_EXPAND_FILL
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func _process(_delta: float) -> void:
	if is_visible_in_tree(): queue_redraw()

func project(point: Vector3) -> Vector2:
	return origin + Vector2(point.z, -point.x) * scale_unit

func _draw() -> void:
	if game == null or game.player == null: return
	var live: Vector3 = game.player.position
	if floor_mode >= 0: sector = floor_mode
	elif live.x > 100 or game.chapter.late.in_research(live): sector = 2
	elif live.x < -100: sector = 3
	else: sector = 1 if live.y > 3.5 else 0
	upper = sector == 1
	offset = Vector3.ZERO
	if sector == 2: offset = preload("res://scripts/research_floor.gd").RESEARCH
	if sector == 3: offset = preload("res://scripts/basement.gd").BASE
	var player_point: Vector3 = live - offset
	var minimum := Vector2(-14, -26)
	var extent := Vector2(56, 28)
	scale_unit = minf((size.x - 48) / extent.x, (size.y - 48) / extent.y) * zoom
	var center := Vector2(0, 2) if sector < 2 else Vector2(0, -6)
	if zoom > 1.0: center = Vector2(player_point.x, player_point.z)
	origin = size * 0.5 - Vector2(center.y,-center.x) * scale_unit
	draw_rect(Rect2(Vector2.ZERO, size), Color("0b1418"))
	for x in range(-14, 15, 2):
		draw_line(project(Vector3(x,0,minimum.y)),project(Vector3(x,0,30)),Color(0.2,0.35,0.4,0.12))
	for z in range(-26,31,2):
		draw_line(project(Vector3(-14,0,z)),project(Vector3(14,0,z)),Color(0.2,0.35,0.4,0.12))
	var corner := project(Vector3(AREA.end.x, 0, AREA.position.y))
	if plan_sector != sector:
		plan_sector = sector
		plan = load(PLAN % sector)
	draw_texture_rect(plan, Rect2(corner, Vector2(AREA.size.y, AREA.size.x) * scale_unit), false, Color(0.7, 0.8, 0.84))
	rooms = [
		["RECEPÇÃO",Rect2(-8,4,16,8)], ["CORREDOR",Rect2(-2,-16,4,20)],
		["SEGURANÇA",Rect2(-8,-2,6,6)], ["ARQUIVO",Rect2(2,-10,6,8)],
		["TÉCNICA",Rect2(-8,-14,6,8)], ["MARQUISE",Rect2(-3,12,6,4)],
		["ESTACIONAMENTO",Rect2(-12,16,24,12)]]
	if upper:
		rooms = [["CORREDOR • 2º",Rect2(-1.6,-14,3.2,24)],
			["ADMINISTRAÇÃO",Rect2(-8,-13,6.4,8)], ["TI / REDE",Rect2(-8,-3,6.4,10)],
			["REUNIÕES",Rect2(1.6,-9,6.4,14)]]
	if upper:
		rooms.append(["PESSOAL",Rect2(1.6,5,6.4,5)])
		rooms.append(["GER.",Rect2(-8,7,6.4,3)])
		rooms.append(["DEP.",Rect2(-8,-5,6.4,2)])
		rooms.append(["WC",Rect2(1.6,-14,6.4,5)])
	else:
		rooms.append(["ALMOX.",Rect2(-8,-6,6,4)])
		rooms.append(["COPA",Rect2(2,-2,6,6)])
		rooms.append(["WC",Rect2(2,-12.2,6,2.2)])
	if sector < 2:
		rooms.append(["ESCADA PRINCIPAL",Rect2(-2,-25,4,9)])
		rooms.append(["ESCADA SERVIÇO",Rect2(-12,-14,4,18)])
	elif sector == 2:
		rooms = [["CORREDOR • PESQUISA",Rect2(-1.5,-14,3,22)], ["RECURSOS HUMANOS",Rect2(-8,-3.2,6.5,11.2)], ["ARQUIVO HISTÓRICO",Rect2(-8,-14,6.5,9)],
			["OBSERVAÇÃO",Rect2(1.5,-3,6.5,11)], ["EQUIPAMENTOS",Rect2(1.5,-14,6.5,11)], ["",Rect2(-8,-5,6.5,1.8)], ["ESCADA",Rect2(-14.3,-7.8,6.3,10.8)]]
	else:
		rooms = [["CONTENÇÃO",Rect2(-1.5,-20,3,28)], ["LABORATÓRIO",Rect2(-9,0,7.5,8)], ["PERFIS",Rect2(-9,-9,7.5,9)], ["SERVIDORES",Rect2(-9,-20,7.5,11)],
			["CONTROLE",Rect2(1.5,-2,7.5,10)], ["MANUTENÇÃO",Rect2(1.5,-20,7.5,10)], ["NÚCLEO",Rect2(-5,-32,10,12)], ["ESCADARIA",Rect2(-2.5,8,5,10)]]
	var font := ThemeDB.fallback_font
	for room in rooms:
		var rect: Rect2 = room[1]
		var box := Rect2(origin + Vector2(rect.position.y,-rect.end.x) * scale_unit,Vector2(rect.size.y,rect.size.x) * scale_unit)
		var title: String = room[0]
		if title == "SEGURANÇA": title = "VIGILÂNCIA"
		title = tr(title)
		var font_size := 11 if box.size.x < 100 else 13
		var width := font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
		text_at(box.get_center()+Vector2(-width/2,4),title,font_size,Color("e4eef0"))
	for id in game.world.doors:
		var door: Node3D = game.world.doors[id]
		if not door.visible: continue
		var local: Vector3 = door.global_position - offset
		if absf(local.x) > 40 or absf(local.z) > 45: continue
		if sector < 2 and ((door.global_position.y > 3.5) != upper or door.global_position.y > 8.0): continue
		if sector == 2 and door.global_position.y < 8.0 and id != "research_portal": continue
		draw_door(door)
	var positions: Array = game.computer.camera_positions.slice(0, 5)
	if sector >= 2: positions = []
	for i in range(positions.size()):
		if (i >= 3) != upper: continue
		var camera_point := project(positions[i])
		draw_rect(Rect2(camera_point-Vector2(3,3),Vector2(6,6)),Color("53aaff"))
		text_at(camera_point+Vector2(7,3),"%02d" % (i+1),11,Color("7cc0ff"))
	if ((sector == 3 or (sector == 2 and game.chapter.late.in_research(live))) and absf(player_point.x) < 40 and absf(player_point.z) < 45) or (sector < 2 and absf(live.x) < 100 and live.y < 8.0 and (player_point.y > 3.5) == upper):
		var dot := project(player_point)
		var forward := Vector2(-sin(game.player.rotation.y),-cos(game.player.rotation.y))
		forward = Vector2(forward.y,-forward.x)
		var side := Vector2(-forward.y,forward.x)
		draw_colored_polygon(PackedVector2Array([dot+forward*18,dot-forward*8+side*7,dot-forward*8-side*7]),Color("59f3af"))
		draw_arc(dot,12,0,TAU,32,Color(0.35,0.95,0.68,0.5),1.0)
		text_at(dot+Vector2(14,19),"DANIEL",12,Color("59f3af"))
	text_at(Vector2(14,22),"N ←  /  VESPER / " + tr(["TÉRREO E EXTERIOR", "2º ANDAR", "PAVIMENTO SEM REGISTRO", "SUBSOLO — PROJETO MÍMESIS"][sector]),15,Color("9fd0ee"))

# Letra com contorno escuro: a foto por baixo é cheia de detalhe.
func text_at(point: Vector2, text: String, font_size: int, color: Color) -> void:
	draw_string_outline(ThemeDB.fallback_font,point,text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,5,Color(0.02,0.04,0.05,0.92))
	draw_string(ThemeDB.fallback_font,point,text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)

# A folha no lugar em que está, com o arco que ela varreu quando aberta.
func draw_door(door: Node3D) -> void:
	var hinge := project(door.pivot.global_position - offset)
	var tip := project(door.pivot.global_transform * Vector3(door.width,0,0) - offset)
	var color := Color("58f0b4") if door.is_open else Color("ffc45e")
	if door.is_open:
		var closed := project(door.global_transform * (door.pivot.position + Vector3(door.width,0,0)) - offset)
		var from := (closed-hinge).angle()
		draw_arc(hinge,hinge.distance_to(tip),from,from+wrapf((tip-hinge).angle()-from,-PI,PI),16,Color(color,0.55),1.0)
	draw_line(hinge,tip,Color(0.02,0.04,0.05,0.9),maxf(4.0,0.3*scale_unit))
	draw_line(hinge,tip,color,maxf(2.5,0.16*scale_unit))
