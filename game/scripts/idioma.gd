extends RefCounted
# Idiomas do jogo, com a tradução nativa do Godot (locale/*.po). A chave é a
# própria frase em português: o código, os testes e o checkpoint continuam em
# português, e só o que vai para a tela é traduzido.
# Frase nova: escreva em português no código e acrescente em cada .po;
# idioma_tests.gd acusa o que faltar.

const PADRAO := "pt_BR"
const NOMES := {
	"pt_BR": "Português (Brasil)",
	"en": "English",
	"zh_CN": "简体中文",
	"ru": "Русский",
	"es": "Español (Latinoamérica)",
	"ja": "日本語",
	"ko": "한국어",
	"de": "Deutsch",
}

# Traduz o texto inteiro ou, se ele for montado de várias partes, linha por linha.
# Texto já traduzido (ou sem tradução) volta como veio.
static func t(text: String) -> String:
	var whole := String(TranslationServer.translate(text))
	if whole != text or not "\n" in text: return whole
	var lines := []
	for line in text.split("\n"): lines.append(line if line.is_empty() else String(TranslationServer.translate(line)))
	return "\n".join(lines)

static func aplicar(id: String) -> void:
	if TranslationServer.get_locale() == id: return
	TranslationServer.set_locale(id)
	preload("res://scripts/art.gd").reprint_papers()
