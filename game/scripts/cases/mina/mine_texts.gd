## Textos da Mina do Corvo, aprovados pelo Alex em docs/secoes/C2_FALAS.md. Arquivo gerado por
## tools/mina_textos.py: mude o documento e rode a ferramenta. "lair" vira o ramal sorteado;
## {lauro} e {sobrenome}, os nomes da campanha.
extends RefCounted

const CARDS := {
"wendigo": "um wendigo",
"bear": "um urso",
"ghost": "um fantasma",
"davi_beast": "Davi é a criatura",
"fire": "fogo",
"silver": "prata",
"bury": "soterrar",
"nora": "Nora",
"tomas": "Tomás",
"nobody": "ninguém",
"davi": "Davi",
"baltazar": "Baltazar",
"collapse": "o desabamento",
"marked_lot": "um sorteio marcado",
"fall": "na queda",
"fight": "uma briga",
"fear": "medo de ser o escolhido",
"for_silver": "pela prata",
"engine": "a casa de máquinas",
"stable": "o estábulo das mulas",
"pool": "o poço alagado",
}

const CATALOG := {
"claws": {"side": "creature", "tool": "camera", "place": "Pinheiro", "title": "Garras no alto", "cards": ["wendigo", "bear"], "text": "Quatro sulcos na casca, a seis metros. Descem de cima para baixo."},
"corpse": {"side": "creature", "tool": "", "place": "Pinheiro", "title": "Exame do corpo", "cards": ["wendigo", "ghost"], "text": "O tornozelo esquerdo saiu do lugar. A mordida tem dentes de gente, só que maior."},
"trail_end": {"side": "creature", "tool": "", "place": "Mata", "title": "Rastro que some", "cards": ["wendigo"], "text": "As pegadas param no meio da clareira. Três metros acima, um galho partido."},
"old_fire": {"side": "creature", "tool": "", "place": "Mata", "title": "Fogueira velha", "cards": ["fire"], "text": "Pegadas dão duas voltas em torno das cinzas, sempre à mesma distância."},
"bear": {"side": "creature", "tool": "", "place": "Mata", "title": "Urso comido", "cards": ["bear"], "text": "Aberto pelas costas. As garras dele estão limpas."},
"hooks": {"side": "case", "tool": "", "place": "Refeitório", "title": "Nove ganchos", "cards": ["nobody"], "text": "Nove canecas, cinco em uso. As outras quatro também estão limpas."},
"ring": {"side": "case", "tool": "emf", "place": "Alojamento", "title": "Aliança na mochila", "cards": ["davi", "baltazar"], "text": "“A. e Lúcia”, embrulhada num lenço, na mochila de Davi."},
"knife": {"side": "case", "tool": "", "place": "Alojamento", "title": "Canivete", "cards": ["davi", "marked_lot", "fight"], "text": "Lascas de pinho presas na dobradiça."},
"davi_cold": {"side": "creature", "tool": "thermometer", "place": "Refeitório", "title": "Temperatura de Davi", "cards": ["davi_beast", "wendigo"], "text": "6 graus. A caneca na mão dele marca 60."},
"pantry": {"side": "case", "tool": "", "place": "Despensa", "title": "A conta da despensa", "cards": ["nora"], "text": "Faltam nove latas de pêssego. De sardinha, nenhuma."},
"ore_hut": {"side": "creature", "tool": "", "place": "Cabana", "title": "Cabana do minério", "cards": ["silver", "fire"], "text": "Prata empilhada na porta, sem um risco. O fogão lá dentro está quente."},
"broken_store": {"side": "creature", "tool": "", "place": "Paiol, por fora", "title": "Depósito arrombado", "cards": ["silver", "fire"], "text": "Duas barras de prata no batente. A porta foi aberta assim mesmo."},
"silver": {"side": "case", "tool": "emf", "place": "Barraco do chefe", "title": "Prata sob o assoalho", "cards": ["baltazar", "for_silver"], "text": "Onze sacos. O caderno da turma fala em quatro."},
"crack": {"side": "creature", "tool": "", "place": "Galeria", "title": "A fresta", "cards": ["wendigo", "bury"], "text": "Cavada de dentro. Marcas de unha na rocha, cada vez mais fundas."},
"lots": {"side": "case", "tool": "", "place": "Câmara", "title": "A cena do sorteio", "cards": ["davi", "marked_lot"], "text": "Quatro lugares, quatro palitos. As lascas estão no primeiro lugar, à esquerda de quem segurava."},
"stick": {"side": "case", "tool": "", "place": "Câmara", "title": "Palito com talho", "cards": ["marked_lot", "fear"], "text": "O mais curto tem um corte raso, que quase só se sente com o dedo."},
"bones": {"side": "case", "tool": "", "place": "Câmara", "title": "Ossos na câmara", "cards": ["fight", "marked_lot"], "text": "Cortados na junta, com lâmina. Empilhados com cuidado, embaixo de um casaco."},
"shirt": {"side": "creature", "tool": "", "place": "Câmara", "title": "Roupa rasgada", "cards": ["wendigo", "tomas"], "text": "Camisa de homem, aberta nas costas, de dentro para fora. Bordado na gola: T."},
"pipe": {"side": "case", "tool": "", "place": "Câmara", "title": "Resposta no cano", "cards": ["nora", "lair"], "text": "Três batidas, três de volta. Cinco, cinco de volta. Vem de um cano só."},
"warm_vent": {"side": "creature", "tool": "thermometer", "place": "Encosta", "title": "Respiradouro morno", "cards": ["lair", "nora"], "text": "11 graus na grade, no meio da neve. Os outros dois marcam 8 negativos."},
"cans": {"side": "case", "tool": "", "place": "Encosta", "title": "Latas raspadas", "cards": ["nora", "lair"], "text": "Abertas com a unha, raspadas com colher. Três ainda têm calda."},
"vent_photo": {"side": "case", "tool": "camera", "place": "Encosta", "title": "Foto pelo respiradouro", "cards": ["nora", "lair"], "text": "Um prato com carne, sem tocar. Ao lado, uma mão pequena, com luva."},
"shift_book": {"side": "case", "tool": "", "place": "Barraco do chefe", "title": "Caderno de turnos", "hand": "ledger", "cards": ["baltazar", "collapse"], "text": "Dia 1. Todos na pá. Dia 3. Todos na pá. Dia 4. Beto diz que ouviu o cano. É o frio. Dia 5. Parei. Dia 6. Volta a produção no veio de cima. Não anotar mais isto."},
"sick_file": {"side": "case", "tool": "", "place": "Enfermaria", "title": "Ficha da enfermaria", "hand": "note", "cards": ["davi_beast", "davi"], "text": "Davi. 19 dias soterrado. Peso na última pesagem: 71. Hoje: 75. Dentes bons. Unhas inteiras. Temperatura: não subiu. Repeti. Não subiu. Queixa: fome."},
"pantry_sheet": {"side": "case", "tool": "", "place": "Despensa", "title": "Folha da despensa", "hand": "ledger", "cards": ["nora"], "text": "Pêssego: 24. Eu abri 6. Tem 9. Sardinha: 30. Abri 11. Tem 19. Ou desaprendi a somar ou alguém aqui só gosta de doce."},
"tomas_note": {"side": "case", "tool": "", "place": "Câmara", "title": "Bilhete de Tomás", "hand": "note", "cards": ["tomas", "nora", "fear"], "text": "Nora, fica perto da pedra morna. Eu cavo melhor de noite. Não fica brava porque eu comi. Sem comer eu não te tiro daqui. O Davi vai buscar gente. {sobrenome} não larga {sobrenome}. T."},
"tape_pine": {"side": "creature", "tool": "recorder", "place": "Pinheiro", "title": "Fita do pinheiro", "cards": ["wendigo", "ghost"], "text": ""},
"tape_chamber": {"side": "creature", "tool": "recorder", "place": "Câmara", "title": "Fita da câmara", "cards": ["davi", "marked_lot", "fear"], "text": ""},
"tape_vent": {"side": "creature", "tool": "recorder", "place": "Encosta", "title": "Fita do respiradouro", "cards": ["nora", "lair"], "text": ""},
"tape_mess": {"side": "creature", "tool": "recorder", "place": "Refeitório", "title": "Fita do refeitório", "cards": ["wendigo"], "text": ""},
"davi_days": {"side": "case", "tool": "talk", "place": "Refeitório", "title": "Davi: os dezenove dias", "cards": ["fall"], "text": "“Couro de bota, neve derretida e fé. Está gelado aí fora. Você já comeu?”"},
"davi_others": {"side": "case", "tool": "talk", "place": "Refeitório", "title": "Davi: os outros três", "cards": ["fall", "nobody", "collapse"], "text": "“Foi na queda. Os três, na hora. Não sofreram, graças a Deus.”"},
"davi_out": {"side": "case", "tool": "talk", "place": "Refeitório", "title": "Davi: a fresta", "cards": [], "text": "“Achei uma fresta e fui cavando com a mão.” As unhas dele estão inteiras."},
"davi_table": {"side": "case", "tool": "talk", "place": "Refeitório", "title": "Davi: à mesa", "cards": [], "text": "“Eu estava aqui, servindo a sopa. Todo mundo viu. Coitado, saiu sem jantar.”"},
"davi_lots": {"side": "case", "tool": "talk", "place": "Refeitório", "title": "Davi: o sorteio", "cards": ["fear", "marked_lot"], "text": "“Foi justo. Cada um tirou o seu.” Ele sorri. “Eu também estava com medo, sabe? Eu também.”"},
"davi_left": {"side": "case", "tool": "talk", "place": "Refeitório", "title": "Davi: quem ficou", "cards": ["nora"], "text": "“Ela não quis comer. Eu disse: Nora, come. Quem não come não sai.”"},
"zulmira_food": {"side": "case", "tool": "talk", "place": "Refeitório", "title": "Zulmira: a comida", "cards": [], "text": "“Faltar, não falta. Some. É diferente.”"},
"zulmira_appetite": {"side": "case", "tool": "talk", "place": "Refeitório", "title": "Zulmira: o apetite", "cards": [], "text": "“Come por três e agradece por dez. Desconfio de quem gosta tanto da minha sopa.”"},
"zulmira_beast": {"side": "case", "tool": "talk", "place": "Refeitório", "title": "Zulmira: o pêssego", "cards": ["nora"], "text": "“Bicho nenhum abre lata de pêssego e deixa a de sardinha. Isso tem paladar.”"},
"zulmira_stove": {"side": "creature", "tool": "talk", "place": "Refeitório", "title": "Zulmira: o fogão", "cards": ["fire"], "text": "“Na noite em que deixei apagar, riscaram a porta. Agora durmo sentada, com a lenha no colo.”"},
"zulmira_bag": {"side": "case", "tool": "talk", "place": "Refeitório", "title": "Zulmira: a aliança", "cards": ["davi"], "text": "“Fui lavar a roupa e achei uma aliança. Lavei a roupa. Pus a aliança de volta.”"},
"baltazar_collapse": {"side": "case", "tool": "talk", "place": "Barraco do chefe", "title": "Baltazar: a busca", "cards": [], "text": "“Cavamos até não dar mais. Dia e noite.”"},
"baltazar_rescue": {"side": "case", "tool": "talk", "place": "Barraco do chefe", "title": "Baltazar: o trato", "cards": [], "text": "“Chamar quem? Aqui ninguém existe. É esse o trato.”"},
"baltazar_pine": {"side": "creature", "tool": "talk", "place": "Barraco do chefe", "title": "Baltazar: o urso", "cards": ["bear"], "text": "“Urso. Já vi urso fazer pior.”"},
"baltazar_fifth": {"side": "case", "tool": "talk", "place": "Barraco do chefe", "title": "Baltazar: o quinto dia", "cards": [], "text": "“No quinto dia parei. Tinha cinco vivos aqui em cima e quatro mortos lá embaixo. Fiz a conta errada.”"},
"baltazar_silver": {"side": "case", "tool": "talk", "place": "Barraco do chefe", "title": "Baltazar: a prata", "cards": ["for_silver"], "text": "“Tirei a minha parte antes. É roubo, não é matança. Sei a diferença.”"},
"inacio_patient": {"side": "case", "tool": "talk", "place": "Enfermaria", "title": "Inácio: o milagre", "cards": [], "text": "“Estado geral excelente. Escrevi assim mesmo: excelente.”"},
"inacio_weight": {"side": "case", "tool": "talk", "place": "Enfermaria", "title": "Inácio: o peso", "cards": ["davi"], "text": "“Ninguém engorda soterrado. Pesei três vezes. Depois troquei a balança de lugar.”"},
"inacio_fever": {"side": "creature", "tool": "talk", "place": "Enfermaria", "title": "Inácio: o frio dele", "cards": ["davi_beast"], "text": "“Não é febre. É o contrário. O termômetro não sobe, e ele diz que está com calor.”"},
"beto_pine": {"side": "creature", "tool": "talk", "place": "Gerador", "title": "Beto: o chamado do Anselmo", "cards": ["ghost", "wendigo"], "text": "“Ele estava de bota na mão e disse: é o Anselmo, está me chamando. E saiu.”"},
"beto_voice": {"side": "case", "tool": "talk", "place": "Gerador", "title": "Beto: só tinha eu", "cards": [], "text": "“Que outra voz? No rádio só tinha eu.”"},
"beto_pipe": {"side": "case", "tool": "talk", "place": "Gerador", "title": "Beto: o cano", "cards": ["nora"], "text": "“Eu ouvi batida no cano. Depois que o Davi voltou. Contei para ele, e ele me deu o pudim dele.”"},
}

const TAPES := {
"tape_pine": "aqui me ajuda eu não sinto as pernas aqui me ajuda eu não sinto as pernas galho estala",
"tape_chamber": "corta igual davi corta igual eu tiro primeiro então foi você anselmo foi você unha na pedra",
"tape_vent": "come nora come metal na pedra uma lata rola come nora",
"tape_mess": "já comeu senta perto do fogão já comeu neve range no telhado",
}

## Humor de chegada: 0 aberto, 1 desconfiado, 2 fechado.
const MOODS := {"davi": 0, "zulmira": 1, "baltazar": 2, "inacio": 2, "beto": 0}

## Assuntos que abrem com qualquer uma destas provas.
const OPENS := {"zulmira": {"stove": ["old_fire", "ore_hut"]}, "beto": {"pipe": ["pipe", "shift_book"]}}

const RESIDENTS := {
"davi": {
"name": "Davi",
"voice": 1.0,
"greeting": "“Entrem, entrem. Senta perto do fogão. Vocês já comeram?”",
"closed": "“Desculpa. Estou meio fraco hoje.” Ele raspa um prato que já está limpo.",
"refusal": "“Não sei o que é isso. Mas senta, come alguma coisa.”",
"topics": {
"days": {
"name": "Os dezenove dias",
"line": "“Couro de bota, neve derretida e fé. Está gelado aí fora. Você já comeu?”",
"wary": "“Já contei tanto que cansa. Come, vai esfriar.”",
"evidence": "davi_days",
},
"others": {
"name": "Os outros três",
"line": "“Foi na queda. Os três, na hora. Não sofreram, graças a Deus.”",
"wary": "“Na queda. Todos.”",
"evidence": "davi_others",
},
"out": {
"name": "Como saiu",
"line": "“Achei uma fresta e fui cavando com a mão.” As unhas dele estão inteiras.",
"evidence": "davi_out",
},
"table": {
"name": "O homem do pinheiro",
"line": "“Eu estava aqui, servindo a sopa. Todo mundo viu. Coitado, saiu sem jantar.”",
"evidence": "davi_table",
},
"tomas": {
"name": "Tomás",
"line": "“O Tomás cavava por três. Nunca vi ninguém querer tanto uma coisa.”",
"wary": "“Morreu. Na queda.”",
"needs": "tomas_note",
},
"lots": {
"name": "O sorteio",
"line": "“Foi justo. Cada um tirou o seu.” Ele sorri. “Eu também estava com medo, sabe? Eu também.”",
"evidence": "davi_lots",
"locked": true,
},
"left": {
"name": "Quem ficou lá",
"line": "“Ela não quis comer. Eu disse: Nora, come. Quem não come não sai.”",
"evidence": "davi_left",
"locked": true,
},
},
"proofs": {
"lots": {
"line": "“Montaram direitinho.” Ele conta os lugares. “Falta o prato.”",
"unlock": "lots",
},
"stick": {
"line": "Ele passa o polegar no talho, sem olhar. “Isso é só um pau de fósforo.”",
"unlock": "lots",
},
"ring": {
"line": "“Ele me deu. Para eu entregar à mulher dele.” Anselmo era viúvo.",
"unlock": "lots",
},
"pipe": {
"line": "O sorriso fica; o resto do rosto, não. “Cano faz barulho. É o frio.”",
"unlock": "left",
},
"cans": {
"line": "“Pêssego.” Ele engole em seco. “Tinha calda?”",
"unlock": "left",
},
"sick_file": {
"line": "“Engordei de alegria.”",
},
"tape_chamber": {
"line": "Ele repete a fala junto com a fita, mexendo só os lábios.",
"unlock": "lots",
},
},
},
"zulmira": {
"name": "Zulmira",
"voice": 1.12,
"greeting": "“Dois a mais. Vou pôr água no feijão e cadeado na lata.”",
"closed": "“Cozinha fechada.” A panela está no fogo.",
"refusal": "“Isso se come? Então não é comigo.”",
"topics": {
"food": {
"name": "A comida",
"line": "“Faltar, não falta. Some. É diferente.”",
"wary": "“Aqui não falta comida.”",
"evidence": "zulmira_food",
},
"appetite": {
"name": "Davi à mesa",
"line": "“Come por três e agradece por dez. Desconfio de quem gosta tanto da minha sopa.”",
"wary": "“Come bem. Que bom para ele.”",
"evidence": "zulmira_appetite",
},
"gone": {
"name": "Os que foram",
"line": "“Eram nove canecas. Lavo as nove. É mania.”",
"wary": "“Lavo as que sujam.”",
},
"beast": {
"name": "O bicho",
"line": "“Bicho nenhum abre lata de pêssego e deixa a de sardinha. Isso tem paladar.”",
"wary": "“Vento. Tudo aqui é vento.”",
"evidence": "zulmira_beast",
},
"stove": {
"name": "O fogão",
"line": "“Na noite em que deixei apagar, riscaram a porta. Agora durmo sentada, com a lenha no colo.”",
"evidence": "zulmira_stove",
"locked": true,
},
"bag": {
"name": "A mochila dele",
"line": "“Fui lavar a roupa e achei uma aliança. Lavei a roupa. Pus a aliança de volta.”",
"evidence": "zulmira_bag",
"locked": true,
},
"help": {
"name": "Hoje à noite",
"line": "“Enquanto tiver cadeira, tem lenha.”",
"evidence": "help_zulmira",
"locked": true,
},
},
"proofs": {
"pantry": {
"line": "“Fizeram a conta. Até que enfim alguém nesta serra sabe somar.”",
"unlock": "bag",
},
"ring": {
"line": "“Então não sou só eu que mexo nas coisas dos outros.”",
"unlock": "bag",
},
"cans": {
"line": "“Com colher.” Ela para de mexer a panela. “A Nora gostava de pêssego.”",
},
"sick_file": {
"line": "“Quatro quilos. Com couro de bota. Quero a receita.”",
"unlock": "bag",
},
"silver": {
"line": "“Isso todo mundo sabe. O que ninguém sabe é quanto.”",
},
},
},
"baltazar": {
"name": "Baltazar",
"voice": 0.82,
"greeting": "“Quem chamou vocês? Dou café, dou combustível, e vocês descem antes da neve.”",
"closed": "“A estrada é para lá.”",
"refusal": "“Não me faça perder tempo com isso.”",
"topics": {
"mine": {
"name": "A mina",
"line": "“Não tem mina. Tem um buraco velho e gente teimosa.”",
},
"collapse": {
"name": "O desabamento",
"line": "“Cavamos até não dar mais. Dia e noite.”",
"wary": "“Cavamos. Ponto.”",
"evidence": "baltazar_collapse",
},
"rescue": {
"name": "Socorro",
"line": "“Chamar quem? Aqui ninguém existe. É esse o trato.”",
"evidence": "baltazar_rescue",
},
"pine": {
"name": "O homem do pinheiro",
"line": "“Urso. Já vi urso fazer pior.”",
"wary": "“Urso.”",
"evidence": "baltazar_pine",
},
"fifth": {
"name": "O quinto dia",
"line": "“No quinto dia parei. Tinha cinco vivos aqui em cima e quatro mortos lá embaixo. Fiz a conta errada.”",
"evidence": "baltazar_fifth",
"locked": true,
},
"silver": {
"name": "A prata",
"line": "“Tirei a minha parte antes. É roubo, não é matança. Sei a diferença.”",
"evidence": "baltazar_silver",
"locked": true,
},
"help": {
"name": "Hoje à noite",
"line": "“A chave do paiol. Façam com ela o que eu não fiz.”",
"evidence": "help_baltazar",
"locked": true,
},
},
"proofs": {
"shift_book": {
"line": "“Minha letra. Não adianta dizer que não.”",
"unlock": "fifth",
},
"silver": {
"line": "“Guardem. Se a turma vê isso, amanheço no pinheiro ao lado.”",
"unlock": "silver",
},
"pipe": {
"line": "Ele se senta devagar. “Não. Faz cinco semanas. Não.”",
"unlock": "fifth",
},
"bear": {
"line": "“E o que é que come urso?”",
},
"sick_file": {
"line": "“O Inácio não me contou isso.”",
},
},
},
"inacio": {
"name": "Inácio",
"voice": 0.93,
"greeting": "“Se não estão sangrando, esperem lá fora.”",
"closed": "“Meu paciente está ótimo. Um milagre.”",
"refusal": "“Isso não é clínico.”",
"topics": {
"patient": {
"name": "O paciente",
"line": "“Estado geral excelente. Escrevi assim mesmo: excelente.”",
"wary": "“Ótimo. Um milagre.”",
"evidence": "inacio_patient",
},
"corpse": {
"name": "O corpo",
"line": "“Ainda está lá em cima. Não subo em árvore, e não me peçam para adivinhar.”",
},
"record": {
"name": "O registro",
"line": "“Tive um. Perdi. Garimpo não pede diploma.”",
"wary": "“Não é da sua conta.”",
},
"weight": {
"name": "O peso dele",
"line": "“Ninguém engorda soterrado. Pesei três vezes. Depois troquei a balança de lugar.”",
"evidence": "inacio_weight",
"locked": true,
},
"fever": {
"name": "A febre",
"line": "“Não é febre. É o contrário. O termômetro não sobe, e ele diz que está com calor.”",
"evidence": "inacio_fever",
"locked": true,
},
"help": {
"name": "Hoje à noite",
"line": "“Digo que é quarentena. Ele vai agradecer.”",
"evidence": "help_inacio",
"locked": true,
},
},
"proofs": {
"sick_file": {
"line": "“Estava na gaveta.” Ele fecha a gaveta vazia. “Está bem.”",
"unlock": "weight",
},
"davi_cold": {
"line": "“Então o meu termômetro não está quebrado.” Ele não parece aliviado.",
"unlock": "fever",
},
"corpse": {
"line": "“Tornozelo primeiro. Puxaram pela perna, de cima.” Ele refaz a frase. “De cima.”",
},
"bones": {
"line": "“Isso é corte. Limpo, na junta. Pedra não corta na junta.”",
"unlock": "weight",
},
},
},
"beto": {
"name": "Beto",
"voice": 1.2,
"greeting": "“Não fui eu que chamei.” Ninguém tinha perguntado.",
"closed": "“Tenho que olhar o gerador.”",
"refusal": "“Sei lá. Pergunta para a Zulmira.”",
"topics": {
"call": {
"name": "O chamado",
"line": "“Tá. Fui eu. O Baltazar me tira da turma se souber.”",
"wary": "“Não fui eu.”",
},
"pine": {
"name": "O homem do pinheiro",
"line": "“Ele estava de bota na mão e disse: é o Anselmo, está me chamando. E saiu.”",
"wary": "“Saiu. Não voltou.”",
"evidence": "beto_pine",
},
"voice": {
"name": "A outra voz",
"line": "“Que outra voz? No rádio só tinha eu.”",
"evidence": "beto_voice",
},
"pipe": {
"name": "O cano",
"line": "“Eu ouvi batida no cano. Depois que o Davi voltou. Contei para ele, e ele me deu o pudim dele.”",
"evidence": "beto_pipe",
"locked": true,
},
"nora": {
"name": "Nora",
"line": "“Ela me ensinava a ler mapa. Dizia que quem lê mapa não morre no buraco.”",
},
"help": {
"name": "Hoje à noite",
"line": "“Fico no rádio. Se pisar no telhado, eu aviso.”",
"evidence": "help_beto",
"locked": true,
},
},
"proofs": {
"pipe": {
"line": "“Eu sabia. Eu sabia, eu sabia.”",
"unlock": "pipe",
},
"tape_pine": {
"line": "“É ele. É igualzinho.” Ele ouve de novo. “É igualzinho demais.”",
},
"cans": {
"line": "“Eu que peguei uma. Só uma. As outras não.”",
},
"tomas_note": {
"line": "Ele lê com o dedo na linha e devolve sem dizer nada.",
},
},
},
}

## Morador -> assuntos que, uma vez ditos, abrem a conversa sobre a noite.
const HELP_AFTER := {"baltazar": ["fifth"], "zulmira": ["stove", "bag"], "inacio": ["weight", "fever"], "beto": ["pipe"]}
const HELP := {
"baltazar": "“A chave do paiol. Façam com ela o que eu não fiz.”",
"zulmira": "“Enquanto tiver cadeira, tem lenha.”",
"inacio": "“Digo que é quarentena. Ele vai agradecer.”",
"beto": "“Fico no rádio. Se pisar no telhado, eu aviso.”",
}

const NEUTRAL := {
"cards": ["Baralho no alojamento", "Falta o sete de copas. Alguém desenhou outro."],
"calendar": ["Calendário do refeitório", "Parado em novembro. Bonita paisagem de praia."],
"boot": ["Bota sem par", "Número 44. Está cheia de jornal."],
"helmet": ["Capacete na galeria", "Lâmpada queimada. Um santo colado por dentro."],
"scale": ["Balança da enfermaria", "Funciona. Está virada para a parede."],
"guitar": ["Violão sem corda", "Alguém guarda pregos dentro."],
"letter": ["Carta de amor", "Não é da conta de ninguém."],
}

const ASIDES := {
"arrival": "Muita fumaça para pouca gente.",
"hooks": "Ela lava as nove.",
"pine": "Olha para cima.",
"trail_end": "Acaba aqui. Ninguém acaba aqui.",
"davi_cold": "Está quente demais para segurar. Ele segura.",
"mouth": "Ar morno.",
"chamber": "Moraram aqui.",
"lots": "Tira primeiro quem quer.",
"pipe": "Não é eco.",
}

const STUCK := [{"place": "pinheiro", "line": "“Ninguém tirou ele de lá ainda. Fica olhando para cima que vocês acham.”"}, {"place": "despensa", "line": "“A Zulmira anda brigando com as latas. Pergunta para ela.”"}, {"place": "alojamento", "line": "“O Davi arruma a cama todo dia. A dos outros também.”"}, {"place": "enfermaria", "line": "“O Inácio saiu para fumar. Ele não fuma.”"}, {"place": "mata", "line": "“Tem uma fogueira velha na mata. Não é nossa.”"}, {"place": "galeria", "line": "“O Davi disse que a galeria não presta. Mas está aberta.”"}, {"place": "camara", "line": "“Depois da fresta tem mais. Eu nunca passei.”"}, {"place": "encosta", "line": "“Lá em cima tem uns respiradouros. Num deles a neve não para.”"}, {"place": "chefe", "line": "“O Baltazar não deixa pisar no canto do assoalho.”"}]

const SURNAMES := ["Sarmento", "Quintela", "Barreto", "Valadão"]
const LAUROS := ["Lauro", "Osvaldo", "Gérson", "Jair"]
