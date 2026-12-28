extends RefCounted
## Texto de documento com palavras grifáveis. Cada palavra é identificada pela posição.

const MARKER := "#e6c35a"


static func words(text: String) -> PackedStringArray:
	return text.split(" ", false)


## Com `clickable`, cada palavra vira um link com o próprio índice.
static func bbcode(text: String, marks: Array, clickable := false) -> String:
	var out := ""
	var list := words(text)
	for i in range(list.size()):
		var word := list[i].replace("[", "[lb]")
		if clickable:
			word = "[url=%d]%s[/url]" % [i, word]
		if i in marks:
			word = "[bgcolor=%s]%s[/bgcolor]" % [MARKER, word]
		if i > 0:
			# O espaço entre duas palavras grifadas também leva tinta.
			out += "[bgcolor=%s] [/bgcolor]" % MARKER if i in marks and i - 1 in marks else " "
		out += word
	return out


## Trechos contínuos grifados, na ordem do texto.
static func excerpts(text: String, marks: Array) -> PackedStringArray:
	var found := PackedStringArray()
	var list := words(text)
	var run := PackedStringArray()
	for i in range(list.size() + 1):
		if i < list.size() and i in marks:
			run.append(list[i])
		elif not run.is_empty():
			found.append(" ".join(run))
			run.clear()
	return found
