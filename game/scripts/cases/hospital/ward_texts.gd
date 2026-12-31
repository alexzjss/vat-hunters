## Textos do Hospital São Lázaro, aprovados pelo Alex em docs/secoes/C3_FALAS.md. Arquivo gerado
## por tools/hospital_textos.py: mude o documento e rode a ferramenta. "lair" vira o cômodo
## sorteado; {sobrenome}, o nome da campanha. As frases dos caçadores vêm em [dupla, solo].
extends RefCounted

const CARDS := {
"made": "um corpo feito de vários",
"ghost": "um fantasma",
"alive": "alguém vivo",
"current": "corrente elétrica",
"fire": "fogo",
"salt": "sal",
"light": "luz",
"dalva": "Dalva",
"rubens": "Rubens",
"amadeu": "Amadeu",
"nobody": "ninguém",
"tied": "amarrado vivo",
"drowned": "afogado por acidente",
"dead_before": "já estava morto",
"keep_down": "para ele não subir",
"floodgate": "pela comporta",
"anger": "por raiva",
"prates": "Prates",
"dalva_alone": "Dalva sozinha",
"laundry": "a lavanderia",
"linen": "a rouparia",
"boiler": "a caldeira",
}

const CATALOG := {
"grave": {"side": "creature", "tool": "emf", "place": "Capelinha", "title": "Cova muda", "cards": ["ghost", "made"], "text": "Miguel, 7 anos. O ponteiro não sai do zero."},
"corpse": {"side": "case", "tool": "", "place": "Pé da escada", "title": "Exame de Couto", "cards": ["tied", "drowned"], "text": "De pé, amarrado com faixas de curativo. Unhas gastas por dentro das faixas. A marca da água está acima da boca."},
"knot": {"side": "case", "tool": "", "place": "Pé da escada", "title": "Nó das faixas", "cards": ["dalva", "tied"], "text": "Nó de enfermagem, bem-feito, repetido nove vezes. O último está torto, como se tivesse sido copiado."},
"finger": {"side": "case", "tool": "", "place": "Pé da escada", "title": "Dedo nos lábios", "cards": ["dead_before", "tied"], "text": "O braço foi posto assim depois. Está preso por dentro da manga."},
"request": {"side": "case", "tool": "", "place": "Pé da escada", "title": "Pedido no bolso", "cards": ["dalva"], "text": "“É só ver o gerador, meu bem, pela escada do fundo.” Assinado: D."},
"anchor": {"side": "creature", "tool": "camera", "place": "Pé da escada", "title": "Foto da âncora", "cards": ["amadeu", "made", "alive"], "text": "Um braço segura o morto por trás. No antebraço, uma âncora."},
"burnt": {"side": "creature", "tool": "", "place": "Pé da escada", "title": "Faixa queimada", "cards": ["current", "fire"], "text": "Um fio solto encostou aqui. Há pele presa no pano, e não é de Couto."},
"prints": {"side": "creature", "tool": "", "place": "Ala infantil", "title": "Pegadas molhadas", "cards": ["made", "alive"], "text": "Pés descalços, de dois tamanhos. Fundas: quem passou pesa muito. Vão de um ralo a outro."},
"drains": {"side": "creature", "tool": "emf", "place": "Térreo", "title": "Ralos com carga", "cards": ["current", "ghost"], "text": "O ponteiro treme junto ao ralo, longe de qualquer fio."},
"pipe": {"side": "creature", "tool": "", "place": "Canos", "title": "Cano abafado", "cards": ["lair"], "text": "Dois cômodos devolvem eco. Um devolve um som surdo, de sala com cortina e tapete."},
"warm_pipe": {"side": "creature", "tool": "thermometer", "place": "Canos", "title": "Cano morno", "cards": ["lair"], "text": "24 graus. Os outros dois marcam 9."},
"old_photo": {"side": "creature", "tool": "", "place": "Enfermaria grande", "title": "Foto antiga", "cards": ["made"], "text": "Um rapaz num barco, com dois braços. No direito, uma âncora."},
"drawing": {"side": "creature", "tool": "", "place": "Enfermaria velha", "title": "Desenho na parede", "cards": ["ghost", "alive"], "text": "Giz de cera, já velho. Uma porta, e do outro lado dela alguém de chapéu."},
"clock": {"side": "case", "tool": "", "place": "Casa de força", "title": "Relógio parado", "cards": ["rubens", "floodgate"], "text": "Dez para as quatro."},
"shred": {"side": "creature", "tool": "samples", "place": "Laboratório", "title": "Fiapo que se mexe", "cards": ["current", "made"], "text": "Sal, prata, ferro, fogo: nada. Nos polos da pilha, ele se encolhe."},
"salt_line": {"side": "creature", "tool": "", "place": "Banheiro da ala", "title": "Sal na soleira", "cards": ["salt"], "text": "Uma linha de sal na porta. Um pé descalço passou por cima."},
"bulbs": {"side": "creature", "tool": "", "place": "Escada do fundo", "title": "Lâmpadas quebradas", "cards": ["light", "dalva"], "text": "Todas, uma por andar. Os cacos estão varridos num canto."},
"plate": {"side": "creature", "tool": "", "place": "Escada do fundo", "title": "Prato de comida", "cards": ["alive", "dalva"], "text": "Limpo, com uma colher de criança. O leite ainda está morno."},
"list": {"side": "case", "tool": "", "place": "Sala de espera", "title": "Lista de abrigados", "hand": "ledger", "cards": ["dalva", "keep_down"], "text": "41 pessoas. Leito 12, Osório: saiu de barco, 2ª noite. Leito 13, Couto: desceu, 4ª noite. Crianças: 9, todas dormindo. Leitos 14 e 15: livres."},
"surgery": {"side": "creature", "tool": "", "place": "Arquivo", "title": "Livro de cirurgias", "hand": "ledger", "cards": ["made", "dalva_alone"], "text": "Amadeu {sobrenome}, antebraço direito, infecção. Destino: incinerador. Recebido por: D. — Outras seis linhas no mesmo mês. Destino: incinerador. Recebido por: D. — Incinerador: em conserto desde o dia 2."},
"load_log": {"side": "creature", "tool": "", "place": "Casa de força", "title": "Registro de carga", "hand": "note", "cards": ["current", "prates"], "text": "23h40. Subsolo, sala das banheiras. Pedido: 2 min. Dado: 3 min. Motivo: aquecimento. Queda geral de luz às 23h43. Voltou às 23h51. Não religar aquele circuito com gente dentro. Prates."},
"gate_book": {"side": "case", "tool": "", "place": "Represa", "title": "Livro da comporta", "hand": "ledger", "cards": ["rubens", "floodgate"], "text": "1h30. Nível acima do limite. Aguardando ordem. 1h35. Comporta aberta. 4h30. Aviso à baixada. Quem perguntar: avisado na hora."},
"tape_ward": {"side": "creature", "tool": "recorder", "place": "Ala infantil", "title": "Fita da ala infantil", "cards": ["ghost", "alive"], "text": ""},
"tape_stairs": {"side": "creature", "tool": "recorder", "place": "Pé da escada", "title": "Fita do pé da escada", "cards": ["alive", "made"], "text": ""},
"tape_room": {"side": "creature", "tool": "recorder", "place": "Térreo", "title": "Fita do quarto", "cards": ["lair", "dalva", "keep_down"], "text": ""},
"tape_bath": {"side": "creature", "tool": "recorder", "place": "Banheiro da ala", "title": "Fita do banheiro", "cards": ["ghost", "alive"], "text": ""},
"dalva_couto": {"side": "case", "tool": "talk", "place": "Posto de enfermagem", "title": "Dalva: a teimosia", "cards": ["drowned", "nobody"], "text": "“Couto. Desceu por conta própria, teimoso. Deve ter se amarrado para a água não levar.”"},
"dalva_hospital": {"side": "case", "tool": "talk", "place": "Posto de enfermagem", "title": "Dalva: a vida toda", "cards": [], "text": "“Trabalhei aqui a vida toda. Fechou, e eu esqueci de ir embora.”"},
"dalva_osorio": {"side": "case", "tool": "talk", "place": "Posto de enfermagem", "title": "Dalva: Osório", "cards": [], "text": "“Foi embora de barco, coitado. Nem se despediu.” Ela ajeita o lençol da cama dele."},
"dalva_miguel": {"side": "case", "tool": "talk", "place": "Posto de enfermagem", "title": "Dalva: Miguel", "cards": [], "text": "“Miguel. Sete anos.” Ela olha para o relógio. “Está na hora da sopa.”"},
"dalva_favor": {"side": "case", "tool": "talk", "place": "Posto de enfermagem", "title": "Dalva: o favor", "cards": ["dalva"], "text": "“Me faz um favor antes de escurecer? É só ver o gerador, meu bem, pela escada do fundo.”"},
"prates_couto": {"side": "case", "tool": "talk", "place": "Casa de força", "title": "Prates: o gerador é aqui", "cards": ["dalva"], "text": "“Ninguém precisava ver gerador nenhum. O gerador é aqui em cima, comigo.”"},
"prates_back_then": {"side": "case", "tool": "talk", "place": "Casa de força", "title": "Prates: não estava", "cards": ["dalva_alone"], "text": "“Eu nem estava aqui naquela época.”"},
"prates_load": {"side": "creature", "tool": "talk", "place": "Casa de força", "title": "Prates: a corrente", "cards": ["prates", "current"], "text": "“Ela me pediu dois minutos de corrente. Eu dei três, para garantir. Trinta anos que eu penso naquele minuto.”"},
"prates_what": {"side": "creature", "tool": "talk", "place": "Casa de força", "title": "Prates: a mão", "cards": ["current"], "text": "“O que a corrente levanta, a corrente deita. Eu sei disso desde o primeiro dia. Só não tive mão.”"},
"ivone_couto": {"side": "case", "tool": "talk", "place": "Enfermaria grande", "title": "Ivone: o medo de água", "cards": [], "text": "“Meu irmão não entrava nem em piscina. E morreu com água na boca.”"},
"ivone_last_night": {"side": "case", "tool": "talk", "place": "Enfermaria grande", "title": "Ivone: a frase", "cards": ["dalva"], "text": "“Ele riu e disse: é só ver o gerador, meu bem, pela escada do fundo. Imitando alguém. Não perguntei quem.”"},
"ivone_fight": {"side": "case", "tool": "talk", "place": "Enfermaria grande", "title": "Ivone: a briga", "cards": ["rubens", "anger"], "text": "“Brigou com o Rubens na véspera. Gritou tanto que uma velhinha aplaudiu.”"},
"ivone_boot": {"side": "creature", "tool": "talk", "place": "Enfermaria grande", "title": "Ivone: o riso", "cards": ["alive"], "text": "“Fui até a grade. Alguém riu do outro lado. Eu ri de volta, de nervoso, e parou.”"},
"rubens_warning": {"side": "case", "tool": "talk", "place": "Sala de espera", "title": "Rubens: o aviso", "cards": [], "text": "“Saiu na hora. Está no livro.” Ele corta o mesmo pão duas vezes."},
"rubens_couto": {"side": "case", "tool": "talk", "place": "Sala de espera", "title": "Rubens: a discussão", "cards": ["rubens", "anger"], "text": "“Discutimos, sim. Ele tinha razão, e eu tinha megafone.”"},
"rubens_that_night": {"side": "case", "tool": "talk", "place": "Sala de espera", "title": "Rubens: no rádio", "cards": ["nobody", "dalva"], "text": "“Passei no rádio, pedindo barco, com quarenta pessoas ouvindo eu implorar.”"},
"rubens_hours": {"side": "case", "tool": "talk", "place": "Sala de espera", "title": "Rubens: as três horas", "cards": [], "text": "“Esperei ordem. Ninguém quis dar. Quando avisei, a água já tinha chegado antes de mim.”"},
"amadeu_arm": {"side": "case", "tool": "talk", "place": "Enfermaria grande", "title": "Amadeu: a serraria", "cards": ["amadeu"], "text": "“Serraria.” Ele olha para o lado. “Faz tempo.”"},
"amadeu_osorio": {"side": "case", "tool": "talk", "place": "Enfermaria grande", "title": "Amadeu: Osório", "cards": ["dalva"], "text": "“No meu barco, não. Eu conto cabeça. É só isso que eu tenho para contar.”"},
"amadeu_truth": {"side": "creature", "tool": "talk", "place": "Enfermaria grande", "title": "Amadeu: operado aqui", "cards": ["made"], "text": "“Garrafa, corte, infecção. Cortaram aqui mesmo, no andar de baixo. Nunca perguntei para onde foi.”"},
"neide_haunting": {"side": "creature", "tool": "talk", "place": "Enfermaria velha", "title": "Neide: a assombração", "cards": ["ghost"], "text": "“Aqui sempre teve. A gente cobria a cabeça e contava até dez.”"},
"neide_boy": {"side": "creature", "tool": "talk", "place": "Enfermaria velha", "title": "Neide: o menino", "cards": ["ghost", "alive"], "text": "“Vinha um menino. Só à noite, só do lado de fora da porta. Nunca vi o rosto. Ele queria brincar.”"},
"neide_light_man": {"side": "case", "tool": "talk", "place": "Enfermaria velha", "title": "Neide: o moço da luz", "cards": ["prates"], "text": "“Na noite em que tudo piscou, o moço da luz saiu do porão chorando. A gente achou graça. Homem grande.”"},
"neide_promise": {"side": "creature", "tool": "talk", "place": "Enfermaria velha", "title": "Neide: a promessa", "cards": ["alive", "dalva_alone"], "text": "“Ela disse: se você contar, ele fica sozinho. Eu tinha nove anos. Achei que era caridade.”"},
"lia_friend": {"side": "case", "tool": "talk", "place": "Ala infantil", "title": "Lia: o amigo", "cards": [], "text": "“Ele mora embaixo. A gente bate três vezes, e ele responde. Quando está de bem.”"},
"lia_man": {"side": "case", "tool": "talk", "place": "Ala infantil", "title": "Lia: o moço", "cards": ["tied"], "text": "“Ele perdeu na estátua. Só que ninguém falou para ele que já acabou.”"},
"lia_dalva": {"side": "case", "tool": "talk", "place": "Ala infantil", "title": "Lia: gente grande", "cards": ["dalva", "keep_down"], "text": "“Ela arruma gente grande para brincar com ele. Porque a gente tem que dormir.”"},
}

const TAPES := {
"tape_ward": "um dois três quatro nove dez riso alguém corre descalço na água",
"tape_stairs": "batida batida batida pausa riso um dois três faixa que se estica um nó que aperta",
"tape_room": "uma mulher canta dorme que a água já vai baixar hoje vem um moço deixa os pequenos dormirem dedo batendo no compasso",
"tape_bath": "água goteja dois três a contagem para respiração muito perto",
}

## Humor de chegada: 0 aberto, 1 desconfiado, 2 fechado.
const MOODS := {"dalva": 0, "prates": 2, "ivone": 1, "rubens": 0, "amadeu": 1, "neide": 0, "lia": 0}

## Assuntos que abrem com qualquer uma destas provas.
const OPENS := {"neide": {"light_man": ["load_log", "grave"]}}

const RESIDENTS := {
"dalva": {
"name": "Dalva",
"voice": 1.08,
"greeting": "“Pé molhado? Tira a bota, meu bem. Tem café, e tem meia seca, de par trocado.”",
"closed": "“Agora não, querido. Tem gente me esperando.” Não há ninguém na fila.",
"refusal": "“Guarda isso, meu bem. Aqui tem criança.”",
"topics": {
"couto": {
"name": "O moço lá embaixo",
"line": "“Couto. Desceu por conta própria, teimoso. Deve ter se amarrado para a água não levar.”",
"wary": "“Já rezei por ele. Vocês deviam também.”",
"evidence": "dalva_couto",
},
"shelter": {
"name": "O abrigo",
"line": "“Quarenta e uma pessoas e onze cobertores. A gente dobra as pessoas, não os cobertores.”",
},
"hospital": {
"name": "Este hospital",
"line": "“Trabalhei aqui a vida toda. Fechou, e eu esqueci de ir embora.”",
"evidence": "dalva_hospital",
},
"children": {
"name": "As crianças",
"line": "“Criança dorme bem quando sabe que tem alguém cuidando. É só isso que eu faço.”",
"wary": "“Deixa os pequenos fora disso.”",
},
"osorio": {
"name": "Osório",
"line": "“Foi embora de barco, coitado. Nem se despediu.” Ela ajeita o lençol da cama dele.",
"evidence": "dalva_osorio",
"needs": "list",
},
"miguel": {
"name": "O menino da capelinha",
"line": "“Miguel. Sete anos.” Ela olha para o relógio. “Está na hora da sopa.”",
"evidence": "dalva_miguel",
"needs": "grave",
},
"favor": {
"name": "Um favorzinho",
"line": "“Me faz um favor antes de escurecer? É só ver o gerador, meu bem, pela escada do fundo.”",
"evidence": "dalva_favor",
"locked": true,
},
"song": {
"name": "A canção",
"line": "“Toda mãe canta. Cantar é jeito de dizer onde a gente está.”",
"locked": true,
},
},
"proofs": {
"tape_room": {
"line": "Ela escuta até o fim. “Ficou bonita, a gravação.” As mãos param de dobrar.",
"unlock": "song",
},
"request": {
"line": "“É a minha letra. Eu peço tanta coisa a tanta gente.”",
},
"corpse": {
"line": "“Quem fez esse curativo fez direito.” Ela percebe o que disse.",
},
"anchor": {
"line": "“Que horror. Isso é sombra, meu bem.” Ela não chega a olhar.",
},
"load_log": {
"line": "“Prates sempre anotou demais.”",
},
},
},
"prates": {
"name": "Prates",
"voice": 0.82,
"greeting": "“Se é para reclamar da luz, a fila começa lá fora.”",
"closed": "“Sou eu e esta máquina. E ela não gosta de conversa.”",
"refusal": "“Não entendo disso. Entendo de diesel.”",
"topics": {
"generator": {
"name": "O gerador",
"line": "“Aguenta duas alas. Três, ele tosse. Quatro, a gente janta no escuro.”",
"wary": "“Aguenta duas alas.”",
},
"couto": {
"name": "O moço lá embaixo",
"line": "“Ninguém precisava ver gerador nenhum. O gerador é aqui em cima, comigo.”",
"wary": "“Não vi ninguém.”",
"evidence": "prates_couto",
},
"back_then": {
"name": "Naquela época",
"line": "“Eu nem estava aqui naquela época.”",
"evidence": "prates_back_then",
},
"clock": {
"name": "O relógio",
"line": "“Parou quando a água bateu no quadro. Dez para as quatro. Não acertei porque dá azar.”",
"needs": "clock",
},
"load": {
"name": "A noite da carga",
"line": "“Ela me pediu dois minutos de corrente. Eu dei três, para garantir. Trinta anos que eu penso naquele minuto.”",
"evidence": "prates_load",
"locked": true,
},
"what": {
"name": "O que ele é",
"line": "“O que a corrente levanta, a corrente deita. Eu sei disso desde o primeiro dia. Só não tive mão.”",
"evidence": "prates_what",
"locked": true,
},
"help": {
"name": "Hoje à noite",
"line": "“Fico no telefone. Digam a ala, e eu troco. E levem isto: é a chave da grade.”",
"evidence": "help_prates",
"locked": true,
},
},
"proofs": {
"load_log": {
"line": "Ele reconhece a própria assinatura antes de ler. “Fecha a porta.”",
"unlock": "load",
"also": ["what"],
},
"tape_room": {
"line": "“Desliga.” Ele tira o boné. “Ela ainda canta a mesma.”",
"unlock": "load",
},
"neide_light_man": {
"line": "“A menina do leito sete.” Ele quase sorri. “Ela não dormia nunca.”",
"unlock": "load",
},
"shred": {
"line": "“Não faz mais isso. Por favor.”",
"unlock": "what",
},
"corpse": {
"line": "“Isso é o jeito dela de amarrar.” Ele cala, tarde demais.",
"unlock": "load",
},
},
},
"ivone": {
"name": "Ivone",
"voice": 1.1,
"greeting": "“São da polícia? Não. Polícia tira o chapéu.”",
"closed": "“Vou descer. Só estou esperando vocês pararem de falar.”",
"refusal": "“Isso não traz ninguém de volta.”",
"topics": {
"couto": {
"name": "Couto",
"line": "“Meu irmão não entrava nem em piscina. E morreu com água na boca.”",
"wary": "“Era meu irmão.”",
"evidence": "ivone_couto",
},
"last_night": {
"name": "A última noite",
"line": "“Ele riu e disse: é só ver o gerador, meu bem, pela escada do fundo. Imitando alguém. Não perguntei quem.”",
"wary": "“Saiu e disse que voltava.”",
"evidence": "ivone_last_night",
},
"fight": {
"name": "A briga",
"line": "“Brigou com o Rubens na véspera. Gritou tanto que uma velhinha aplaudiu.”",
"wary": "“Pergunta ao Rubens.”",
"evidence": "ivone_fight",
},
"boot": {
"name": "A bota molhada",
"line": "“Fui até a grade. Alguém riu do outro lado. Eu ri de volta, de nervoso, e parou.”",
"wary": "“Pisei numa poça.”",
"evidence": "ivone_boot",
"needs": "corpse",
},
"alarm": {
"name": "O despertador",
"line": "“Era dele. Toca alto como o quê. Ele dormia assim mesmo.”",
"locked": true,
},
"help": {
"name": "Hoje à noite",
"line": "“Fico perto do telefone. Uma hora. Depois eu desço.”",
"evidence": "help_ivone",
"locked": true,
},
},
"proofs": {
"corpse": {
"line": "“Então ele tentou sair.” Ela passa o dedo pelas unhas dela mesma. “Obrigada por me dizer.”",
"unlock": "alarm",
},
"request": {
"line": "Ela lê duas vezes. “Meu bem.” Olha para o posto de enfermagem. “Me deixem pensar.”",
"unlock": "alarm",
},
"anchor": {
"line": "“Esse braço não é do Couto.”",
},
"gate_book": {
"line": "“Três horas. Dava para salvar até a geladeira.”",
},
},
},
"rubens": {
"name": "Rubens",
"voice": 0.92,
"greeting": "“Um por pessoa. Se for por culpa, pode levar dois.”",
"closed": "“Tenho pão para cortar.”",
"refusal": "“Não é da minha alçada. Quase nada é.”",
"topics": {
"flood": {
"name": "A cheia",
"line": "“Ou eu abria a comporta, ou a represa abria sozinha. Escolhi a que tinha volante.”",
"wary": "“Foi necessário.”",
},
"warning": {
"name": "O aviso",
"line": "“Saiu na hora. Está no livro.” Ele corta o mesmo pão duas vezes.",
"wary": "“Saiu na hora.”",
"evidence": "rubens_warning",
},
"couto": {
"name": "Couto",
"line": "“Discutimos, sim. Ele tinha razão, e eu tinha megafone.”",
"wary": "“Um bom voluntário.”",
"evidence": "rubens_couto",
},
"that_night": {
"name": "Aquela noite",
"line": "“Passei no rádio, pedindo barco, com quarenta pessoas ouvindo eu implorar.”",
"evidence": "rubens_that_night",
},
"police": {
"name": "A polícia",
"line": "“Chamei. A estrada caiu em dois lugares. Mandaram não mexer no corpo, então ninguém mexeu.”",
},
"hours": {
"name": "As três horas",
"line": "“Esperei ordem. Ninguém quis dar. Quando avisei, a água já tinha chegado antes de mim.”",
"evidence": "rubens_hours",
"locked": true,
},
"gate": {
"name": "A comporta",
"line": "“Dá para fechar um pouco. É pesado, e eu não tenho coragem de voltar lá. A chave fica na porta.”",
"wary": "“Está como tem de estar.”",
},
"help": {
"name": "Hoje à noite",
"line": "“Uma caixa de fusíveis. Peguei da represa. Não está no livro.”",
"evidence": "help_rubens",
"locked": true,
},
},
"proofs": {
"gate_book": {
"line": "“É. Esse é o livro.” Ele põe a faca na mesa, com o cabo para vocês.",
"unlock": "hours",
},
"clock": {
"line": "“Dez para as quatro. O aviso foi às quatro e meia.” Ele fez a conta sozinho.",
"unlock": "hours",
},
"ivone_fight": {
"line": "“Se ela quiser me bater, eu seguro o pão.”",
},
"list": {
"line": "“Osório foi embora? Eu anoto quem come. Ele não veio jantar, e o prato ficou.”",
},
},
},
"amadeu": {
"name": "Amadeu",
"voice": 0.86,
"greeting": "“Barco só sai com fila. Fila só anda com paciência.”",
"closed": "“Estou remando.” Ele está sentado.",
"refusal": "“Sei de rio. Disso aí, não.”",
"topics": {
"boat": {
"name": "O barco",
"line": "“Remo com um braço. Vou em curva, mas chego.”",
},
"arm": {
"name": "O braço",
"line": "“Serraria.” Ele olha para o lado. “Faz tempo.”",
"wary": "“Serraria.”",
"evidence": "amadeu_arm",
},
"osorio": {
"name": "Osório",
"line": "“No meu barco, não. Eu conto cabeça. É só isso que eu tenho para contar.”",
"evidence": "amadeu_osorio",
"needs": "list",
},
"call": {
"name": "O chamado",
"line": "“A Lia mexeu no rádio? Essa menina ainda vai chamar a Marinha.”",
"wary": "“Meu rádio está desligado.”",
},
"truth": {
"name": "A verdade do braço",
"line": "“Garrafa, corte, infecção. Cortaram aqui mesmo, no andar de baixo. Nunca perguntei para onde foi.”",
"evidence": "amadeu_truth",
"locked": true,
},
"help": {
"name": "Hoje à noite",
"line": "“Prendo as tábuas soltas antes de sair. É o que dá para fazer com uma mão.”",
"evidence": "help_amadeu",
"locked": true,
},
},
"proofs": {
"anchor": {
"line": "Ele leva a mão à manga vazia. “Essa âncora é minha.”",
"unlock": "truth",
},
"old_photo": {
"line": "“Eu era bonito. Devolve.”",
"unlock": "truth",
},
"surgery": {
"line": "“Meu nome está escrito errado até aqui.”",
"unlock": "truth",
},
"list": {
"line": "“Riscaram o Osório. Quem risca não rema.”",
},
},
},
"neide": {
"name": "Neide",
"voice": 1.14,
"greeting": "“Eu dormia naquela cama ali. Voltei trinta anos depois, e o colchão é o mesmo.”",
"closed": "“Promessa é promessa.”",
"refusal": "“Nunca vi. Eu só via à noite.”",
"topics": {
"haunting": {
"name": "A assombração",
"line": "“Aqui sempre teve. A gente cobria a cabeça e contava até dez.”",
"wary": "“Coisa de criança.”",
"evidence": "neide_haunting",
},
"bed_seven": {
"name": "O leito sete",
"line": "“Fiquei quatro meses. A Dona Dalva foi mais mãe que a minha.”",
},
"boy": {
"name": "O menino da noite",
"line": "“Vinha um menino. Só à noite, só do lado de fora da porta. Nunca vi o rosto. Ele queria brincar.”",
"wary": "“Prometi não contar.”",
"evidence": "neide_boy",
},
"light_man": {
"name": "O moço da luz",
"line": "“Na noite em que tudo piscou, o moço da luz saiu do porão chorando. A gente achou graça. Homem grande.”",
"evidence": "neide_light_man",
"locked": true,
},
"promise": {
"name": "A promessa",
"line": "“Ela disse: se você contar, ele fica sozinho. Eu tinha nove anos. Achei que era caridade.”",
"evidence": "neide_promise",
"locked": true,
},
"help": {
"name": "Hoje à noite",
"line": "“Ele parava quando a música parava. Ficava batendo o dedo, esperando.”",
"evidence": "help_neide",
"locked": true,
},
},
"proofs": {
"tape_room": {
"line": "Ela canta o verso seguinte sem perceber. “Era essa.”",
"unlock": "promise",
},
"grave": {
"line": "“Então o Miguel morreu mesmo.” Pausa. “E quem é que batia na porta?”",
"unlock": "light_man",
},
"drawing": {
"line": "“Fui eu que fiz. Ele pediu para sair de chapéu.”",
"unlock": "promise",
},
},
},
"lia": {
"name": "Lia",
"voice": 1.42,
"greeting": "“Vocês vieram! Eu disse que eles vinham. Quem perde fica no meio.”",
"closed": "Tino: “Isso não é brinquedo.”",
"refusal": "Tino: “Isso não é brinquedo.”",
"topics": {
"friend": {
"name": "O amigo do cano",
"line": "“Ele mora embaixo. A gente bate três vezes, e ele responde. Quando está de bem.”",
"evidence": "lia_friend",
},
"man": {
"name": "O moço de pé",
"line": "“Ele perdeu na estátua. Só que ninguém falou para ele que já acabou.”",
"evidence": "lia_man",
},
"how": {
"name": "Como ele joga",
"line": "“Ele rouba. Mas fica bravo se você roubar.” Tino: “Muito bravo.”",
},
"dalva": {
"name": "Dona Dalva",
"line": "“Ela arruma gente grande para brincar com ele. Porque a gente tem que dormir.”",
"evidence": "lia_dalva",
},
"fear": {
"name": "Medo",
"line": "“Do cano, não. Tenho medo de cachorro.” Tino: “Eu tenho medo de sopa.”",
},
"play": {
"name": "Jogar estátua",
"line": "“Eu conto. Vocês andam. Quando eu virar, ninguém respira.”",
},
},
"proofs": {},
},
}

## Morador -> assuntos que, uma vez ditos, abrem a conversa sobre a noite.
const HELP_AFTER := {"prates": ["load"], "ivone": ["alarm"], "rubens": ["hours"], "amadeu": ["truth"], "neide": ["promise"]}
const HELP := {
"prates": "“Fico no telefone. Digam a ala, e eu troco. E levem isto: é a chave da grade.”",
"ivone": "“Fico perto do telefone. Uma hora. Depois eu desço.”",
"rubens": "“Uma caixa de fusíveis. Peguei da represa. Não está no livro.”",
"amadeu": "“Prendo as tábuas soltas antes de sair. É o que dá para fazer com uma mão.”",
"neide": "“Ele parava quando a música parava. Ficava batendo o dedo, esperando.”",
}

const NEUTRAL := {
"notices": ["Quadro de avisos", "Proibido visitar depois das 18h. Alguém escreveu embaixo: nem antes."],
"suitcase": ["Mala na passarela", "Só tem sapatos. Todos do pé esquerdo."],
"cage": ["Gaiola coberta", "O papagaio foi salvo. O nome dele é Prefeito."],
"poster": ["Cartaz de higiene", "Lave as mãos. A torneira está sem água."],
"wheelchair": ["Cadeira de rodas", "Tem um lençol e três crianças já disseram que é um navio."],
"domino": ["Jogo de dominó", "Falta o duplo seis. Usam um biscoito."],
"album": ["Álbum molhado", "As fotos grudaram. Dá para ver um bolo."],
}

const ASIDES := {
"arrival": ["Tábua molhada. Vai na frente.", "Tábua molhada. Devagar."],
"chapel": ["Sete anos.", "Sete anos."],
"shelter": ["Muita cama para um hospital fechado.", "Muita cama para um hospital fechado."],
"corpse": ["Ele tentou sair.", "Ele tentou sair."],
"gate": ["Abriram por dentro.", "Abriram por dentro."],
"game": ["Eu não me mexi.", "Eu não me mexi."],
"pipe": ["Bate de novo. Não. Não bate.", "Bate de novo. Não. Não bate."],
"tape_room": ["Isso é canção de ninar.", "Isso é canção de ninar."],
"dalva_favor": ["A gente vê isso, dona.", "Eu vejo isso, dona."],
}

## A partida de estátua com Lia.
const GAME := {
"invite": "“Eu conto. Vocês andam. Quando eu virar, ninguém respira.”",
"caught": "“Eu vi! Volta. Volta tudo.”",
"won": "“Ganhou. Agora vou ensinar do jeito dele.”",
"teach_count": "“Ele conta batendo. Conta junto, senão ele pula do quatro para o nove.”",
"teach_peek": "“Se a batida sai torta, ele já está olhando.”",
"teach_breath": "Ela sopra na nuca de um. “Ele faz isso. Se você aguentar, ele vai embora bravo.”",
"teach_hide": "“Quando ele fica quieto demais, é que ele se escondeu.”",
"end": "“Vocês são bons. Para gente grande.”",
}

const STUCK := [{"place": "capelinha", "line": "“Tem um menino na casinha de pedra. Ele não brinca. Já chamei.”"}, {"place": "escada", "line": "“O moço de pé ainda está lá. Ninguém deu tchau para ele.”"}, {"place": "canos", "line": "“Já bateram no cano do banheiro? Cada um tem um barulho.”"}, {"place": "abrigo", "line": "“O seu Amadeu tem uma foto com dois braços. É verdade, eu vi.”"}, {"place": "enfermaria", "line": "“A dona Neide fala dormindo. Fala do menino da porta.”"}, {"place": "forca", "line": "“O seu Prates conversa com o motor. O motor não responde.”"}, {"place": "arquivo", "line": "“Tem uma sala só de papel. O Tino fez um barco, e brigaram.”"}, {"place": "laboratorio", "line": "“Tem um armário com vidrinho. Eu não abri. Quase.”"}, {"place": "represa", "line": "“O seu Rubens disse que a torneira grande fica lá em cima, na represa.”"}]

const SURNAMES := ["Queiroz", "Moura", "Teles", "Brandão"]
