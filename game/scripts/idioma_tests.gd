extends RefCounted
# Acusa texto da tela sem tradução. Junta as frases do código e as placas e
# avisos do prédio montado e procura cada uma em locale/*.po.
# As falas (Daniel, Augusto, MÍMESIS...) ainda não foram traduzidas de propósito:
# ficam listadas em locale/falas.pot e contam como pendentes, não como erro.
# Frase nova fora disso: acrescente nos .po. Se não aparece para o jogador,
# acrescente em IGNORAR.
# Para gravar a lista completa: -- --smoke-test --idioma-lista

const Idioma = preload("res://scripts/idioma.gd")
const Data = preload("res://scripts/late_data.gd")
const Art = preload("res://scripts/art.gd")

# Testes, ferramentas, protótipos (F1/F4/F5) e modelos: não falam com o jogador.
const ARQUIVOS_FORA := "(_tests?\\.gd|_export|capture|zoo|prop_audit|main_hud_demo|hud_(cctv|dos|minimal|contaminated)|escala/|abandono/|shadow|memesis|idioma\\.gd|/(art|hand|rua|player|soundscape|authored_door|notes_clipboard|facade_details|aged_sign|materials|ui_style)\\.gd)"
const LINHAS_FORA := "(push_error|push_warning|print\\(|DEBUG|\\.name = |shader_type|find_child|get_node|\\.volume\\(|Capitulo|CAPITULO)"
const FALA := "^(\\[[^\\]]*\\] ?)?(\\(sussurro|(Daniel|Augusto|Rádio|Henrique|MÍMESIS|Funcionário|Operadora|Voz|Pesquisador|Dra\\.)[^:\\n]*: ?'.)"
# Listas só de fala em late_data.gd e chapter_five.gd.
const LINHA_DE_FALA := "^(\\t\\[\"(Daniel|Augusto|MÍMESIS|Henrique)[^\"]*\", \"|\\t\"(obey|resist|investigate)\": \"|const DESCENT_ECHOES|.*Você se parece com ele)"
const IGNORAR := [
	"NIGHTSHIFT", "TAB", "ESC", "VESPER//", "MÍMESIS//", "VESPER// ", "[color=#%s]%s[/color]   %s", " ms", " px", " Hz",
	"Idioma / Language", "DANIEL", "CAM-07", "CAM-01", "D. REIS", "CAM %02d [%d]", "CAM-%s / ", "● CAM-", "FXAA",
	"Ler documento: ", "Observar monitor — ", "Abrir pasta ", "Ler envelope — ", " e cabeamento", " / arquivo da reunião",
	"Pegar fusível %d A", "Inspecionar CAM-%02d%s", "Envelope — ", "RAMAL — ", "N ←  /  VESPER / ", "● AO VIVO   /   CAM ",
	"%d fps  |  %.1f ms", "MÍMESIS: '%s'", "Augusto/Henrique/Daniel",
	"Histórico: ", "Frame",
	"Latch", "Leaf", "Lens", "Glass", "Rack", "Nucleo", "Subsolo", "Stairwells", "Vignette", "Banner", "Master", "Musicas", "Ambiente", "Kit",
]

func ausente(tr_: Translation, key: String) -> bool:
	return String(tr_.get_message(key)).is_empty()

func regex(pattern: String) -> RegEx:
	var made := RegEx.new()
	made.compile(pattern)
	return made

func arquivos(folder: String) -> Array:
	var found := []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"): found.append(folder + "/" + file)
	for sub in DirAccess.get_directories_at(folder): found.append_array(arquivos(folder + "/" + sub))
	return found

# {frase: onde}. Falas vão para `speech`.
func do_codigo(speech: Dictionary) -> Dictionary:
	var keys := {}
	var literal := regex("\"((?:[^\"\\\\]|\\\\.)*)\"")
	var looks_like_text := regex("[ À-ÿ]|^[A-ZÀ-Ý0-9 .:/'\\[\\]-]{3,}$|^[A-ZÀ-Ý][a-zà-ÿ]+\\.?$")
	var word := regex("[A-Za-zÀ-ÿ]{2}")
	var skip_file := regex(ARQUIVOS_FORA)
	var skip_line := regex(LINHAS_FORA)
	var spoken := regex(FALA)
	var spoken_line := regex(LINHA_DE_FALA)
	for path in arquivos("res://scripts"):
		if skip_file.search(path): continue
		var number := 0
		for line in FileAccess.get_file_as_string(path).split("\n"):
			number += 1
			if line.strip_edges().begins_with("#") or skip_line.search(line): continue
			# Em main.gd só a abertura fala com o jogador; o resto é menu de depuração.
			if path.ends_with("/main.gd") and not "ui.say(" in line and not "chapter.say(" in line: continue
			for hit in literal.search_all(line):
				var text := hit.get_string(1).c_unescape()
				if text in IGNORAR or word.search(text) == null or looks_like_text.search(text) == null: continue
				var where: String = path.trim_prefix("res://scripts/") + ":" + str(number)
				if spoken_line.search(line):
					speech[text] = where
					continue
				var parts := text.split("\n")
				var has_speech := false
				for part in parts: has_speech = has_speech or spoken.search(part) != null
				# Documento (título em maiúsculas e linha em branco) é uma chave só, mesmo com transcrição dentro.
				if parts.size() > 3 and parts[1].is_empty() and parts[0] == parts[0].to_upper(): has_speech = false
				if not has_speech and text.strip_edges() == text:
					keys[text] = where
					continue
				for part in parts:
					if part.is_empty() or part in IGNORAR or word.search(part) == null: continue
					if spoken.search(part): speech[part] = where
					else: keys[part] = where
	# Textos montados ao abrir: o protocolo revisado e os envelopes das sessões.
	keys.erase(Data.PROTOCOL_020)
	for tail in ["", "\n   O operador já demonstrou conformidade."]: keys[Data.PROTOCOL_020 % tail] = "late_data.gd"
	for tab in ["Mapa e dicas", "Notas lidas"]: keys[tab] = "hud_tablet.gd" # nome do nó vira a aba
	for hour in ["23h57", "01h00", "02h00", "03h00", "04h00"]: keys[hour] = "main_menu.gd"
	for id in Data.ENVELOPES: keys["Envelope — " + Data.ENVELOPES[id][0]] = "chapter_four.gd"
	return keys

# Placas, avisos de interação, portas e folhas do prédio montado.
func do_mundo(game: Node) -> Dictionary:
	var keys := {}
	for sign_label in game.find_children("*", "Label3D", true, false): keys[sign_label.text] = "placa"
	for body in game.find_children("*", "StaticBody3D", true, false):
		if body.has_method("interaction_prompt") and "prompt" in body: keys[body.prompt] = "aviso"
	for id in game.world.doors: keys[game.world.doors[id].display_name] = "porta"
	for key in Art.cache("art_paper"): keys[key.substr(key.find(":") + 1)] = "folha"
	var word := regex("[A-Za-zÀ-ÿ]{3}")
	for key in keys.keys():
		if word.search(key) == null or key in IGNORAR: keys.erase(key)
	return keys

func numeros(text: String, pattern: RegEx) -> Array:
	return pattern.search_all(text).map(func(hit): return hit.get_string())

func run(game: Node, test: Node) -> void:
	var failures_before: int = test.failures
	var speech := {}
	var keys := do_codigo(speech)
	keys.merge(do_mundo(game))
	if OS.get_cmdline_user_args().has("--idioma-lista"):
		var list := FileAccess.open("res://../.local/idioma-lista.json", FileAccess.WRITE)
		list.store_string(JSON.stringify({"textos": keys, "falas": speech}, "", false))
	var template := FileAccess.get_file_as_string("res://locale/falas.pot")
	for text in speech:
		test.check(("msgid \"" + text.replace("\"", "\\\"") + "\"") in template, "Fala fora de locale/falas.pot: " + text)
	# Os códigos dos quebra-cabeças e os espaços de encaixe não podem sumir na tradução.
	var digits := regex("[0-9]{2,}")
	var slots := regex("%[0-9]*[ds%]")
	for id in Idioma.NOMES:
		if id == Idioma.PADRAO: continue
		var translation: Translation = load("res://locale/%s.po" % id)
		test.check(translation != null, "Idioma sem arquivo: " + id)
		if translation == null: continue
		var missing := 0
		for key in keys:
			var parts: Array = [key] if not ausente(translation, key) else Array(key.split("\n"))
			for part in parts:
				if part.is_empty() or speech.has(part): continue
				if ausente(translation, part):
					missing += 1
					test.check(false, "Sem tradução em %s: %s (%s)" % [id, part.c_escape(), keys[key]])
					continue
				var translated := String(translation.get_message(part))
				test.check(numeros(part, slots) == numeros(translated, slots), "Encaixe trocado em %s: %s" % [id, part.c_escape()])
				for number in numeros(part, digits):
					test.check(number in translated, "Número %s sumiu em %s: %s" % [number, id, part.c_escape()])
	troca(game, test)
	if test.failures == failures_before: print("IDIOMA_TEST_OK: %d textos em %d idiomas; %d falas à espera de tradução" % [keys.size(), Idioma.NOMES.size() - 1, speech.size()])

# Trocar o idioma muda a tela; voltar ao português devolve tudo como era.
func troca(game: Node, test: Node) -> void:
	var before: String = game.ui.objective_label.text
	Idioma.aplicar("en")
	test.check(TranslationServer.translate("Voltar") == "Back", "Interface em inglês")
	test.check(Idioma.t("[É Daniel.]\nTexto que não existe") == "[It's Daniel.]\nTexto que não existe", "Tradução linha por linha")
	game.chapter.refresh()
	test.check(game.ui.objective_label.text != before or before.is_empty(), "Objetivo muda com o idioma")
	Idioma.aplicar(Idioma.PADRAO)
	game.chapter.refresh()
	test.check(game.ui.objective_label.text == before, "Português volta igual")
	# A escolha fica guardada; idioma desconhecido volta ao português.
	var file := ConfigFile.new()
	for saved in ["ru", "xx"]:
		file.set_value("game", "idioma", saved)
		file.save("user://idioma-test.cfg")
		test.check(game.Settings.load_all("user://idioma-test.cfg").idioma == ("ru" if saved == "ru" else Idioma.PADRAO), "Idioma guardado: " + saved)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://idioma-test.cfg"))
