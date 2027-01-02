extends RefCounted

## O que cada caso diz à campanha. Quem escreve é a seção do caso; aqui só há dados.
## - `losses`: quem ou o que se perde na 1ª, na 2ª e na 3ª noite falha.
## - `reward`: o que fica depois de vencer: as ferramentas achadas ali (nomes da B3) e o item.
## - `floor`: o mínimo de consumíveis para vencer uma noite.
## - `stuck`: [{place, line}] ditas pelo rádio do carro, de dia, a quem passou uns minutos
##   sem achar nada; só vale a de um lugar ainda não visitado.
## - `mornings`: a fala do rádio na manhã depois da 1ª e da 2ª falha.
## - `defeat`: [[segundo, fala]] da cena do caso perdido; `knocks` são batidas, em segundos.
## Áreas: o mundo devolve em `case_place(id).areas`; a primeira é onde o dia se encerra.

const SHEETS := {
	"case_01_peao_sem_nome": {
		"losses": ["norberto", "olivia", "teresa"],
		"reward": ["emf", "camera", "recorder", "thermometer", "sal_de_norberto"],
		# Lenha em segundos de fogo.
		"floor": {"sal": 2, "cartuchos": 2, "lenha": 90, "isqueiro": 1},
		# C1_FALAS.md, seções 9 e 11.
		"mornings": [
			"“É a Cida. O Norberto saiu de madrugada com o saco nas costas e não voltou.”",
			"“É a Cida. A casa da Olívia está aberta. Não como sempre. Está branca por dentro.”",
		],
		"defeat": [[2.0, "CIDA, DA VENDA: “É a Cida. A Teresa foi aí. Vocês viram a Teresa?”"], [7.4, "CIDA, DA VENDA: “Alguém?”"]],
		"knocks": [11.4, 12.0, 12.6, 14.2],
		# C1_FALAS.md, seção 7. `place` é o nome do lugar em `inv.places`.
		"stuck": [
			{"place": "capela", "line": "“Ninguém passou no Simão ainda? Ele não gosta de ficar sozinho com o homem.”"},
			{"place": "oficina", "line": "“O Caio está com a porta aberta. Hoje não consertou nada.”"},
			{"place": "olivia", "line": "“A Olívia perguntou de vocês. Ela nunca pergunta.”"},
			{"place": "norberto", "line": "“O Norberto está em casa. Vi a luz.”"},
			{"place": "porteira", "line": "“O carro do homem ainda está lá. Ninguém quis mexer.”"},
			{"place": "cozinha", "line": "“A porta da cozinha sempre foi a boa. A da frente emperra.”"},
			{"place": "andar", "line": "“Lá em cima ninguém sobe faz tempo.”"},
			{"place": "cemiterio", "line": "“O cemitério da família fica no morrinho. Tem nome na pedra, pelo menos.”"},
			{"place": "alojamento", "line": "“O pessoal dormia no alojamento. Deixaram tudo lá.”"},
		],
	},
	# docs/secoes/C2_WENDIGO.md, seções 9 e 10. O piso é proposta, a calibrar jogando.
	"case_02_galeria_fechada": {
		"losses": ["baltazar", "inacio", "acampamento"],
		"reward": ["pistola_sinalizadora"],
		"floor": {"dinamite": 3, "galao": 2, "sinalizador": 1, "isqueiro": 1},
		# C2_FALAS.md, seção 9.
		"mornings": [
			"“É o Beto. O Baltazar saiu com a espingarda. Disse que tinham achado um vivo.”",
			"“É o Beto. A porta da enfermaria está aberta. O Davi não está. O Inácio… está.”",
		],
		"defeat": [[2.0, "BETO: “Tem alguém nesse canal? Fala baixo, por favor.”"], [7.4, "“Aqui embaixo!”"]],
	},
	# docs/secoes/C3_CABECA_CRUA.md, seções 10 e 11. O piso é proposta, a calibrar jogando.
	"case_03_hospital_alagado": {
		"losses": ["ivone", "prates", "dalva"],
		"reward": ["samples"],
		"floor": {"fusivel": 3, "despertador": 1},
		# C3_FALAS.md, seção 9.
		"mornings": [
			"“É a Lia. A Dona Ivone não veio no barco. O seu Amadeu contou duas vezes.”",
			"“É a Lia. A luz do hospital apagou, e o seu Prates nunca deixa. O Tino está chorando, mas é por causa da sopa.”",
		],
		"defeat": [[2.0, "“Um. Dois. Três. Quatro… nove.”"], [8.4, "(um riso)"]],
	},
	# docs/secoes/C4_METAMORFO.md, seções 10 e 11. O piso é proposta, a calibrar jogando.
	"case_04_porto_amaro": {
		"losses": ["otavio", "irene", "cidade"],
		"reward": ["lamina_de_prata"],
		"floor": {"magnesio": 5},
		# C4_FALAS.md, seção 11.
		"defeat": [[2.0, "“Porto Amaro? Alguém aí?”"], [7.4, "“Boa noite. Aqui está tudo resolvido. Podem vir.”"]],
		"mornings": [
			"“Aqui é o Jonas. O Otávio não chegou em casa. Ele quase chegou.”",
			"“Aqui é o Jonas. Meu pai acertou de novo.”",
		],
	},
	# docs/secoes/C5_MULHER_DE_BRANCO.md, seções 9 e 10. O piso é proposta. As dicas e as manhãs são ditas
	# pelo próprio caso: quem fala no rádio muda conforme o que a dupla descobriu.
	"case_05_mulher_de_branco": {
		"losses": ["queiroz", "marina", "cidade"],
		"reward": ["fita_de_cabelo"],
		"floor": {"sal": 3},
		# C5_FALAS.md, seção 12.
		"defeat": [[2.0, "“Tem alguém em Remanso Fundo?”"], [7.4, "“Tem. Você está de carro?”"]],
	},
	"case_06_lobisomem": {"reward": ["uv"]},
	"case_07_espantalho": {"reward": ["vigil"]},
}


static func sheet(case_id: String) -> Dictionary:
	return SHEETS.get(case_id, {})


## Quem se perde na falha de número `night` (1 a 3); "" se o caso não disser.
static func loss(case_id: String, night: int) -> String:
	var losses: Array = sheet(case_id).get("losses", [])
	return losses[night - 1] if night >= 1 and night <= losses.size() else ""


## A fala para quem emperrou, ou "" se já passaram por todos os lugares citados.
static func nudge(entries: Array, visited: Array) -> String:
	for entry: Dictionary in entries:
		if not entry.place in visited:
			return entry.line
	return ""
