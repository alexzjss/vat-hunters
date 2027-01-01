## Textos de Porto Amaro, aprovados pelo Alex em docs/secoes/C4_FALAS.md. Arquivo gerado por
## tools/porto_textos.py: mude o documento e rode a ferramenta. "lair" vira o covil sorteado;
## {retratista}, {antigo dono}, {cliente}, {covil} e {casa da faca}, os da campanha. Em Lurdes, Moraes e Otávio,
## `copy` é o que diz a cópia. As frases dos caçadores vêm em [dupla, solo].
extends RefCounted

const CARDS := {
"faceless": "alguém que perdeu o rosto",
"ghost": "um fantasma",
"twin": "um irmão gêmeo",
"silver": "prata",
"fire": "fogo",
"mirror": "espelho",
"portrait": "o retrato de {retratista}",
"portrait_owner": "o retrato de {antigo dono}",
"portrait_client": "o retrato de {cliente}",
"lurdes": "Lurdes",
"moraes": "Moraes",
"otavio": "Otávio",
"nico": "Nico",
"irene": "Irene",
"evaristo": "Evaristo",
"creature": "a criatura",
"nobody": "ninguém",
"blow": "um golpe à porta",
"drowned": "afogado",
"burned": "queimado",
"mistaken": "tomou-o pela cópia",
"insurance": "pelo seguro",
"arson": "pelo incêndio",
"studio": "o estúdio queimado",
"icehouse": "o frigorífico",
"cinema": "o cinema",
}

const CATALOG := {
"lurdes_faces": {"side": "creature", "tool": "camera", "place": "Lanchonete", "title": "Lurdes, hoje e antes", "cards": ["lurdes", "nobody"], "text": "Duas fotos. Em ambas, uma pinta sob um olho."},
"moraes_faces": {"side": "creature", "tool": "camera", "place": "Delegacia", "title": "Moraes, hoje e antes", "cards": ["moraes", "nobody"], "text": "Duas fotos. Em ambas, distintivo e uma cicatriz no queixo."},
"otavio_faces": {"side": "creature", "tool": "camera", "place": "Farmácia", "title": "Otávio, hoje e antes", "cards": ["otavio", "nobody"], "text": "Duas fotos. Em ambas, um relógio e a risca no cabelo."},
"window": {"side": "creature", "tool": "", "place": "Estúdio", "title": "Vitrine do estúdio", "cards": ["faceless", "ghost"], "text": "Retratos com data. Dois homens seguram jornais de depois do próprio enterro."},
"flipped": {"side": "case", "tool": "", "place": "Estúdio", "title": "Retrato da ponta", "cards": [], "text": "O letreiro atrás dele se lê de trás para frente."},
"knob": {"side": "case", "tool": "", "place": "Estúdio", "title": "Maçaneta do estúdio", "cards": ["nico", "arson"], "text": "Derretida por fora. O ferrolho também está por fora."},
"bed": {"side": "creature", "tool": "", "place": "Estúdio", "title": "Cama do quarto escuro", "cards": ["faceless", "fire"], "text": "Queimada inteira, menos uma forma deitada de lado."},
"skin": {"side": "creature", "tool": "emf", "place": "Lama", "title": "Pele largada", "cards": ["faceless"], "text": "Fina como papel molhado. Tem pálpebras."},
"tracks": {"side": "creature", "tool": "", "place": "Lama", "title": "Dois rastros", "cards": ["faceless", "twin", "mistaken"], "text": "A mesma bota, a mesma maré. Num deles, o pé direito está do lado esquerdo."},
"table": {"side": "case", "tool": "", "place": "Casa de Jonas", "title": "A mesa de Jonas", "cards": ["mistaken", "evaristo"], "text": "Quatro pratos. No quarto, a colher está à esquerda e o guardanapo, dobrado."},
"sill": {"side": "case", "tool": "", "place": "Casa de Jonas", "title": "Soleira lavada", "cards": ["blow", "irene"], "text": "Mais clara que o resto do chão. Entre as tábuas, não."},
"sleeve": {"side": "case", "tool": "", "place": "Casa de Jonas", "title": "Manga rasgada", "cards": ["evaristo", "irene"], "text": "Um vestido, rasgado no punho, de cima para baixo."},
"policy": {"side": "case", "tool": "", "place": "Casa de Jonas", "title": "Apólice do barco", "cards": ["irene", "insurance"], "text": "Cobre o barco. O nome dele só aparece como piloto."},
"hook": {"side": "case", "tool": "emf", "place": "Galpão das redes", "title": "Gancho do cais", "cards": ["evaristo", "blow"], "text": "O cabo está gasto em dois pontos. Evaristo segura a agulha com a mesma distância."},
"boots": {"side": "case", "tool": "", "place": "Delegacia", "title": "Botas e camisa", "cards": ["blow", "evaristo"], "text": "Botas secas, sem sal. Um furo na gola, largo de um dedo."},
"corpse": {"side": "case", "tool": "", "place": "Delegacia", "title": "Foto do corpo", "cards": ["blow", "creature"], "text": "A cicatriz na mão é a mesma do retrato de casamento, na mesma mão."},
"ring": {"side": "case", "tool": "emf", "place": "Cemitério, com Zeca", "title": "Aliança de Jonas", "cards": ["nobody", "creature"], "text": "Nenhuma leitura. Por dentro: \"I. e J.\""},
"key": {"side": "case", "tool": "", "place": "Lanchonete", "title": "Chave do estúdio", "cards": ["nico", "arson"], "text": "No molho de Lurdes, uma chave preta de fuligem."},
"knife": {"side": "case", "tool": "emf", "place": "Casa sorteada", "title": "Faca de Jonas", "cards": ["nico", "irene"], "text": "\"J.\", no cabo. A bainha é de canhoto."},
"negative": {"side": "creature", "tool": "", "place": "Lugar sorteado", "title": "Negativo", "cards": ["portrait"], "text": "Um homem de lado, diante de um espelho. No envelope, um nome."},
"portrait": {"side": "creature", "tool": "", "place": "Casa de Nico", "title": "Retrato revelado", "cards": ["portrait", "faceless"], "text": "Um rosto comum. Ninguém na cidade o cumprimentaria."},
"plate": {"side": "creature", "tool": "", "place": "Estúdio", "title": "Placa do estúdio", "cards": ["portrait_owner"], "text": "\"Foto {antigo dono}\". A tinta é mais velha que o prédio."},
"client": {"side": "creature", "tool": "", "place": "Estúdio", "title": "Cliente da vitrine", "cards": ["portrait_client"], "text": "O maior retrato da vitrine. Embaixo: \"{cliente}\"."},
"covered_mirror": {"side": "creature", "tool": "", "place": "Casa de Nico", "title": "Espelho coberto", "cards": ["mirror"], "text": "Um pano preso com alfinetes, pelo lado de fora."},
"salts": {"side": "creature", "tool": "", "place": "Casa de Nico", "title": "Sais de prata", "cards": ["silver"], "text": "Um vidro pela metade, e uma lâmina ainda no molde."},
"warm_room": {"side": "creature", "tool": "thermometer", "place": "Covil", "title": "Cômodo morno", "cards": ["lair"], "text": "24 graus atrás da parede. Ao lado, 9."},
"backdrop": {"side": "creature", "tool": "camera", "place": "Covil", "title": "Fundo pintado", "cards": ["lair", "faceless"], "text": "Pela fresta: um mar de tinta, cinco cadeiras, uma ocupada."},
"receipt": {"side": "creature", "tool": "", "place": "Porta de Donato", "title": "Recibo da balsa", "cards": ["lair", "ghost"], "text": "\"Cinco cadeiras, um pano pintado. Entregar: {covil}. Pago por Jonas.\" A data é de anteontem."},
"ribbon": {"side": "case", "tool": "", "place": "Porta de Rosália", "title": "Fita de Rosália", "cards": [], "text": "\"A Lurdes quase ficou no canal. Ninguém sabe. 11 anos.\"", "optional": true},
"badge": {"side": "case", "tool": "", "place": "Porta de Donato", "title": "Distintivo na balsa", "cards": [], "text": "Um distintivo de polícia numa lata, com linha de pesca amarrada.", "optional": true},
"newspaper": {"side": "case", "tool": "", "place": "Cemitério", "title": "Jornal no túmulo", "cards": [], "text": "Uma página de esportes, desta semana, sob uma pedra. A lápide não tem nome.", "optional": true},
"orders": {"side": "creature", "tool": "", "place": "Lanchonete", "title": "Caderno de encomendas", "hand": "ledger", "cards": ["evaristo", "mistaken", "faceless"], "text": "Seg: Rosália (marido), 8h. Ter: Evaristo (Alzira), 7h. Qua: Otávio, 9h, não dizer para quem. Qui: folga. Ele pediu folga. Sex: Evaristo (Alzira), 7h. Sáb: duas casas, ver se ele aguenta. Dom: Rosália. Última página: Jantar aqui, todos. Assunto: o estúdio. O Jonas aceitou."},
"report": {"side": "case", "tool": "", "place": "Delegacia", "title": "Laudo de Jonas", "hand": "note", "cards": ["drowned", "nobody"], "text": "Afogamento. Hora: madrugada. Pertences: botas, camisa, aliança. Estado das roupas: em branco. Ass. Moraes. Ass. Otávio."},
"poisons": {"side": "case", "tool": "", "place": "Farmácia", "title": "Livro de venenos", "hand": "ledger", "cards": ["arson"], "text": "Dia 2: nada. Dia 9: sonífero, 10 gotas. Para: a cidade. Dia 10: pomada para queimadura, 3 potes, Nico."},
"letter": {"side": "creature", "tool": "", "place": "Praça", "title": "Bilhete do retratista", "hand": "note", "cards": ["portrait", "faceless"], "text": "Dona Lurdes, esta semana eu queria vir eu mesmo. Só um jantar. Não precisa preparar ninguém, só me dizer como eu era. Assinado: {retratista}."},
"tape_grate": {"side": "creature", "tool": "recorder", "place": "Porto", "title": "Fita da grade", "cards": ["lair", "faceless"], "text": ""},
"tape_studio": {"side": "creature", "tool": "recorder", "place": "Estúdio", "title": "Fita do estúdio", "cards": ["ghost", "fire"], "text": ""},
"tape_sill": {"side": "creature", "tool": "recorder", "place": "Casa de Jonas", "title": "Fita da soleira", "cards": ["faceless", "mistaken"], "text": ""},
"tape_mud": {"side": "creature", "tool": "recorder", "place": "Lama", "title": "Fita da lama", "cards": ["ghost"], "text": ""},
"lurdes_jonas": {"side": "creature", "tool": "talk", "place": "Lanchonete", "title": "Lurdes: Jonas está morto", "cards": ["ghost"], "text": "“O Jonas? O Jonas foi enterrado há três dias. Vocês querem açúcar?”"},
"lurdes_studio": {"side": "case", "tool": "talk", "place": "Lanchonete", "title": "Lurdes: a fiação", "cards": [], "text": "“Fiação velha. É o que disseram.”"},
"lurdes_portraitist": {"side": "creature", "tool": "talk", "place": "Lanchonete", "title": "Lurdes: como ele era", "cards": ["faceless"], "text": "“Era um homem… Como ele era?”"},
"lurdes_orders": {"side": "case", "tool": "talk", "place": "Lanchonete", "title": "Lurdes: o caderno", "cards": [], "text": "“Alguém tinha que marcar a hora. Senão brigavam por ele.”"},
"lurdes_channel": {"side": "creature", "tool": "talk", "place": "Lanchonete", "title": "Lurdes: o canal", "cards": ["lurdes", "nobody"], "text": "“Foi a Rosália que contou? Ela me puxou pelo cabelo. A gente jurou.”"},
"moraes_jonas": {"side": "case", "tool": "talk", "place": "Delegacia", "title": "Moraes: afogamento", "cards": ["drowned"], "text": "“Afogamento. Está no laudo.”"},
"moraes_fire": {"side": "case", "tool": "talk", "place": "Delegacia", "title": "Moraes: os bombeiros", "cards": [], "text": "“Os bombeiros demoraram. A estrada é ruim.” Ela não olha para a estrada."},
"moraes_clothes": {"side": "case", "tool": "talk", "place": "Delegacia", "title": "Moraes: a roupa seca", "cards": ["blow"], "text": "“Está seca. Eu sei. Fui eu que dobrei.”"},
"moraes_call": {"side": "case", "tool": "talk", "place": "Delegacia", "title": "Moraes: alarme falso", "cards": [], "text": "“Liguei e disse que era alarme falso. Depois… depois esperei.”"},
"moraes_ferry": {"side": "creature", "tool": "talk", "place": "Delegacia", "title": "Moraes: a balsa", "cards": ["moraes", "nobody"], "text": "“O Donato guardou? Joguei na água duas vezes. Ele puxou com a rede.”"},
"otavio_corpse": {"side": "case", "tool": "talk", "place": "Farmácia", "title": "Otávio: água nos pulmões", "cards": ["drowned"], "text": "“Água nos pulmões. Havia água.”"},
"otavio_nico": {"side": "case", "tool": "talk", "place": "Farmácia", "title": "Otávio: a pomada", "cards": [], "text": "“Óleo de cozinha, ele disse. Passei a pomada e não perguntei.”"},
"otavio_coffee": {"side": "case", "tool": "talk", "place": "Farmácia", "title": "Otávio: dez gotas", "cards": [], "text": "“Dez gotas. Ele não ia sentir. Foi o que… foi o que eu disse a eles.”"},
"otavio_blow": {"side": "case", "tool": "talk", "place": "Farmácia", "title": "Otávio: o gancho", "cards": ["blow", "evaristo"], "text": "“Foi no pescoço. Gancho. Escrevi água porque a delegada já tinha escrito.”"},
"otavio_newspaper": {"side": "creature", "tool": "talk", "place": "Farmácia", "title": "Otávio: o jornal", "cards": ["otavio", "nobody"], "text": "“Ele gostava da página de esportes. Eu leio para ele. Não digam o nome aqui, por favor.”"},
"evaristo_jonas": {"side": "case", "tool": "talk", "place": "Galpão das redes", "title": "Evaristo: o mar levou", "cards": ["drowned"], "text": "“O mar levou. Leva os bons.”"},
"evaristo_wife": {"side": "case", "tool": "talk", "place": "Galpão das redes", "title": "Evaristo: terça e sexta", "cards": ["mistaken"], "text": "“Terça e sexta. Seis anos. Ela pedia sal, igualzinho. Nunca errei. Eu sabia que não era ela, e sabia quando era.”"},
"evaristo_monster": {"side": "case", "tool": "talk", "place": "Galpão das redes", "title": "Evaristo: matei o bicho", "cards": ["creature", "evaristo"], "text": "“Matei o bicho. Bateu na minha porta com a cara do meu filho, e eu não caí. Conheço aquilo melhor que ninguém.”"},
"irene_night": {"side": "case", "tool": "talk", "place": "Casa de Jonas", "title": "Irene: não voltou", "cards": [], "text": "“Ele não voltou do mar. Jantamos sem ele.”"},
"irene_insurance": {"side": "case", "tool": "talk", "place": "Casa de Jonas", "title": "Irene: o seguro", "cards": ["insurance"], "text": "“Do barco. Dele não tinha. Ninguém faz seguro de marido.”"},
"irene_leaving": {"side": "case", "tool": "talk", "place": "Casa de Jonas", "title": "Irene: a mala", "cards": [], "text": "“A mala já estava feita. De antes. Ele sabia.”"},
"irene_table": {"side": "case", "tool": "talk", "place": "Casa de Jonas", "title": "Irene: a colher", "cards": ["mistaken"], "text": "“Foi gentil a noite inteira. Perguntou do meu dia. Devia ter sido isso. Mas foi a colher: ele pegou com a outra mão.”"},
"irene_knocker": {"side": "case", "tool": "talk", "place": "Casa de Jonas", "title": "Irene: a chave", "cards": ["blow"], "text": "“Bateu e disse: Irene, esqueci a chave. Ele sempre esquecia a chave.”"},
"nico_hands": {"side": "case", "tool": "talk", "place": "Casa de Nico", "title": "Nico: óleo", "cards": ["burned"], "text": "“Óleo. Fritando peixe.” Há três latas de sardinha na pia, e nenhuma frigideira."},
"nico_master": {"side": "case", "tool": "talk", "place": "Casa de Nico", "title": "Nico: o mestre", "cards": [], "text": "“Ele dizia que retrato é paciência. Ninguém nunca perguntou se ele queria sair num.”"},
"nico_learning": {"side": "creature", "tool": "talk", "place": "Casa de Nico", "title": "Nico: no espelho", "cards": ["mirror"], "text": "“Era no espelho. Ele ficava horas no espelho, com o retrato do lado.”"},
"nico_door": {"side": "case", "tool": "talk", "place": "Casa de Nico", "title": "Nico: a porta", "cards": [], "text": "“Estava trancada. Por fora. Eu puxei até a mão ficar.”"},
"nico_negative": {"side": "creature", "tool": "talk", "place": "Casa de Nico", "title": "Nico: entre dois", "cards": ["faceless"], "text": "“Ele estava entre a dona Alzira e um moço. Levou um segundo. Era um homem comum. Eu bati a foto.”"},
"nico_name": {"side": "case", "tool": "talk", "place": "Casa de Nico", "title": "Nico: o nome", "cards": [], "text": "“Eu chamava de mestre. Está escrito em algum lugar. Tem que estar.”"},
"rosalia_saw": {"side": "case", "tool": "talk", "place": "Porta de Rosália", "title": "Rosália: aos domingos", "cards": [], "text": "“Meu marido vinha aos domingos. Morto há oito anos, e pontual como nunca foi.”", "optional": true},
"vilma_saw": {"side": "case", "tool": "talk", "place": "Porta de Vilma", "title": "Vilma: tudo servia", "cards": [], "text": "“Ajustei o terno do falecido da Rosália no corpo dele. Serviu. Depois de um tempo, tudo servia.”", "optional": true},
"graca_saw": {"side": "creature", "tool": "talk", "place": "Frigorífico", "title": "Graça: dois Jonas", "cards": ["twin", "faceless"], "text": "“Vi o Jonas amarrando o barco. Virei, e vi o Jonas dobrando a esquina de casa. Achei que era sono.”", "optional": false},
"donato_saw": {"side": "case", "tool": "talk", "place": "Porta de Donato", "title": "Donato: atravessei o Jonas", "cards": ["blow"], "text": "“Atravessei o Jonas naquela noite. Estava molhado, com frio, falando da mulher. Não era bicho nenhum.”", "optional": false},
"celso_saw": {"side": "case", "tool": "talk", "place": "Cinema", "title": "Celso: a boca", "cards": [], "text": "“Ele vinha ver o mesmo filme. Mexia a boca junto com o ator.”", "optional": true},
"zeca_saw": {"side": "case", "tool": "talk", "place": "Cemitério", "title": "Zeca: a marca", "cards": ["blow"], "text": "“Enterrei o Jonas sem a aliança. O pai não quis ficar com ela; está aqui. A marca no dedo era funda. Isso não se copia.”", "optional": false},
}

const TAPES := {
"tape_grate": "o café acabou de sair não o café acabou de sair assim sentem por favor cadeira arrasta",
"tape_studio": "como eu era fósforo como eu era tábua estala",
"tape_sill": "obrigado pelo jantar uma porta obrigado pelo jantar passos sem pressa",
"tape_mud": "irene esqueci a chave irene esqueci a chave água",
}

## Humor de chegada: 0 aberto, 1 desconfiado, 2 fechado.
const MOODS := {"lurdes": 0, "moraes": 1, "otavio": 0, "evaristo": 2, "irene": 1, "nico": 1}

const RESIDENTS := {
"lurdes": {
"name": "Lurdes",
"voice": 1.06,
"topics": {
"jonas": {
"name": "Jonas chamou",
"line": "“O Jonas? O Jonas foi enterrado há três dias. Vocês querem açúcar?”",
"copy": "“O Jonas foi enterrado há três dias. Que pena, fazerem essa viagem.”",
"evidence": "lurdes_jonas",
},
"town": {
"name": "A cidade",
"line": "“Aqui todo mundo se dava.”",
"copy": "“Aqui todo mundo se dá.”",
},
"studio": {
"name": "O estúdio",
"line": "“Fiação velha. É o que disseram.”",
"copy": "“Fiação velha. Um susto para todos.”",
"evidence": "lurdes_studio",
},
"portraitist": {
"name": "O retratista",
"line": "“Era um homem… Como ele era?”",
"copy": "“Um homem prestativo. Por que a pergunta?”",
"evidence": "lurdes_portraitist",
"needs": "window",
},
"orders": {
"name": "O caderno",
"line": "“Alguém tinha que marcar a hora. Senão brigavam por ele.”",
"copy": "“Alguém tinha que anotar. As pessoas ficavam felizes.”",
"evidence": "lurdes_orders",
"locked": true,
},
"channel": {
"name": "O canal",
"line": "“Foi a Rosália que contou? Ela me puxou pelo cabelo. A gente jurou.”",
"copy": "“A Rosália conta cada coisa. Mais café?”",
"evidence": "lurdes_channel",
"needs": "ribbon",
},
"knife": {
"name": "A faca de Jonas",
"line": "“Ele cortava pão com aquilo, aqui no balcão. Sumiu, não foi?”",
"copy": "“Não estava com ele? Alguém comentou que viu {casa da faca}.”",
"needs": "boots",
},
},
"proofs": {
"orders": {
"line": "Ela limpa a capa com o avental. “Isso era para ter queimado.”",
"copy": "“Onde estava isso? Faz tempo que não vejo.”",
"unlock": "orders",
},
"key": {
"line": "“É do depósito.” Ela põe a mão no molho. “Era.”",
"copy": "“Do depósito, acho. São tantas.”",
"unlock": "orders",
},
"portrait": {
"line": "Ela olha, e olha de novo. “É esse? Era esse?”",
"copy": "Ela vira o retrato para baixo. “Não conheço.”",
"unlock": "portraitist",
},
},
"greeting": "“Entrem. Tem café. Sempre tem.”",
"copy_greeting": "“Entrem. O café acabou de sair.”",
"closed": "“Vou ver o forno.” O forno está apagado.",
"copy_closed": "“Vou ver o forno.” O forno está apagado.",
"refusal": "“Isso aí não é meu, não.”",
"copy_refusal": "“Não é daqui. De onde é?”",
},
"moraes": {
"name": "Moraes",
"voice": 1.0,
"topics": {
"jonas": {
"name": "Jonas",
"line": "“Afogamento. Está no laudo.”",
"copy": "“Afogamento. Coitado do pai.”",
"evidence": "moraes_jonas",
},
"two_places": {
"name": "Dois lugares",
"line": "“As pessoas se enganam. De noite, todo mundo parece outro.”",
"copy": "“As pessoas se enganam, de noite.”",
},
"fire": {
"name": "O incêndio",
"line": "“Os bombeiros demoraram. A estrada é ruim.” Ela não olha para a estrada.",
"copy": "“Os bombeiros demoraram. Ninguém teve culpa.”",
"evidence": "moraes_fire",
},
"clothes": {
"name": "A roupa dele",
"line": "“Está seca. Eu sei. Fui eu que dobrei.”",
"copy": "“Roupa seca, em três dias.”",
"evidence": "moraes_clothes",
"locked": true,
},
"call": {
"name": "O telefonema",
"line": "“Liguei e disse que era alarme falso. Depois… depois esperei.”",
"copy": "“Liguei e disse que era alarme falso. Era o que a cidade queria.”",
"evidence": "moraes_call",
"locked": true,
},
"ferry": {
"name": "A balsa",
"line": "“O Donato guardou? Joguei na água duas vezes. Ele puxou com a rede.”",
"copy": "“O Donato guarda de tudo.”",
"evidence": "moraes_ferry",
"needs": "badge",
},
"knife": {
"name": "A faca de Jonas",
"line": "“Não veio com o corpo. Eu anotei, e depois… risquei.”",
"copy": "“Não veio com o corpo. Parece que foi vista {casa da faca}.”",
"needs": "boots",
},
},
"proofs": {
"boots": {
"line": "“Fechem o armário.” Ela mesma não fecha.",
"copy": "“Obrigada. Vou guardar.”",
"unlock": "clothes",
},
"report": {
"line": "“É a minha assinatura. Saiu tremida.”",
"copy": "“É a minha assinatura.”",
"unlock": "clothes",
},
"knob": {
"line": "“Por dentro. Ele estava do lado de…” Ela se levanta.",
"copy": "“Por dentro. Que coisa horrível.”",
"unlock": "call",
},
},
"greeting": "“Jornalistas? Não. Então sentem.”",
"copy_greeting": "“Sentem, por favor. Em que posso ajudar?”",
"closed": "“O caso está encerrado. Obrigada pela visita.”",
"copy_closed": "“O caso está encerrado. Obrigada pela visita.”",
"refusal": "“Não vejo relação.”",
"copy_refusal": "“Posso ficar com isso?”",
},
"otavio": {
"name": "Otávio",
"voice": 0.88,
"topics": {
"corpse": {
"name": "O corpo de Jonas",
"line": "“Água nos pulmões. Havia água.”",
"copy": "“Água nos pulmões. Não sofreu.”",
"evidence": "otavio_corpse",
},
"nico": {
"name": "As mãos de Nico",
"line": "“Óleo de cozinha, ele disse. Passei a pomada e não perguntei.”",
"copy": "“Óleo de cozinha. Está melhorando.”",
"evidence": "otavio_nico",
},
"sleep": {
"name": "Dormir",
"line": "“Vendo muito para dormir. Este mês, mais.”",
"copy": "“A cidade dorme mal. Vocês dormem bem?”",
},
"coffee": {
"name": "O café dele",
"line": "“Dez gotas. Ele não ia sentir. Foi o que… foi o que eu disse a eles.”",
"copy": "“Dez gotas. Ele não ia sentir nada.”",
"evidence": "otavio_coffee",
"locked": true,
},
"blow": {
"name": "O golpe",
"line": "“Foi no pescoço. Gancho. Escrevi água porque a delegada já tinha escrito.”",
"copy": "“Foi no pescoço. Gancho. O Evaristo precisava de paz.”",
"evidence": "otavio_blow",
"locked": true,
},
"newspaper": {
"name": "O jornal",
"line": "“Ele gostava da página de esportes. Eu leio para ele. Não digam o nome aqui, por favor.”",
"copy": "“Leio o jornal todo dia. Chega atrasado.”",
"evidence": "otavio_newspaper",
"needs": "newspaper",
},
"knife": {
"name": "A faca de Jonas",
"line": "“Não vi faca nenhuma. Vi só o que me mostraram.”",
"copy": "“Não vi. Mas ouvi que está {casa da faca}. Não quero criar problema.”",
"needs": "boots",
},
},
"proofs": {
"poisons": {
"line": "“Dia 9. É. Dia 9.” Ele fecha o livro com cuidado.",
"copy": "“Dia 9. Minha letra é péssima, não?”",
"unlock": "coffee",
},
"corpse": {
"line": "“Não me mostrem de… está bem. Está bem.”",
"copy": "“Ele parece sereno.”",
"unlock": "blow",
},
"boots": {
"line": "“Um homem afogado com a bota seca.” Ele ri, e para.",
"copy": "“É estranho mesmo. O mar tem dessas coisas.”",
"unlock": "blow",
},
},
"greeting": "“Pois não? Dor de quê?”",
"copy_greeting": "“Pois não? Vocês parecem cansados.”",
"closed": "“Estou fazendo o inventário.” Ele conta o mesmo vidro duas vezes.",
"copy_closed": "“Estou fazendo o inventário.” Ele conta o mesmo vidro duas vezes.",
"refusal": "“Não é da minha área.”",
"copy_refusal": "“Curioso. Não é da minha área.”",
},
"evaristo": {
"name": "Evaristo",
"voice": 0.76,
"topics": {
"jonas": {
"name": "Jonas",
"line": "“O mar levou. Leva os bons.”",
"evidence": "evaristo_jonas",
},
"net": {
"name": "A rede",
"line": "“É dele. Está quase boa.”",
},
"wife": {
"name": "A mulher",
"line": "“Terça e sexta. Seis anos. Ela pedia sal, igualzinho. Nunca errei. Eu sabia que não era ela, e sabia quando era.”",
"evidence": "evaristo_wife",
"needs": "orders",
},
"monster": {
"name": "O monstro",
"line": "“Matei o bicho. Bateu na minha porta com a cara do meu filho, e eu não caí. Conheço aquilo melhor que ninguém.”",
"evidence": "evaristo_monster",
"locked": true,
},
},
"proofs": {
"hook": {
"line": "“É meu.” Ele estende a mão para pegar.",
"unlock": "monster",
},
"table": {
"line": "“Quatro? Não. Éramos três.” Ele conta nos dedos. “Éramos três.”",
"unlock": "monster",
},
"ring": {
"line": "Ele a guarda no bolso da camisa. “O bicho copia até isso.”",
},
"portrait": {
"line": "“Esse aí eu nunca vi.”",
},
},
"greeting": "“Cuidado com o fio.” Ele remenda um buraco já remendado.",
"closed": "“A maré vira às seis.”",
"refusal": "“Isso não pesca nada.”",
},
"irene": {
"name": "Irene",
"voice": 1.12,
"topics": {
"night": {
"name": "Aquela noite",
"line": "“Ele não voltou do mar. Jantamos sem ele.”",
"wary": "“Não voltou.”",
"evidence": "irene_night",
},
"insurance": {
"name": "O seguro",
"line": "“Do barco. Dele não tinha. Ninguém faz seguro de marido.”",
"wary": "“É do barco.”",
"evidence": "irene_insurance",
},
"leaving": {
"name": "Ir embora",
"line": "“A mala já estava feita. De antes. Ele sabia.”",
"evidence": "irene_leaving",
},
"father": {
"name": "O sogro",
"line": "“Ele dorme bem. Eu escuto.”",
"wary": "“Está de luto.”",
},
"table": {
"name": "O da mesa",
"line": "“Foi gentil a noite inteira. Perguntou do meu dia. Devia ter sido isso. Mas foi a colher: ele pegou com a outra mão.”",
"evidence": "irene_table",
"locked": true,
},
"knocker": {
"name": "O que bateu",
"line": "“Bateu e disse: Irene, esqueci a chave. Ele sempre esquecia a chave.”",
"evidence": "irene_knocker",
"locked": true,
},
"help": {
"name": "Hoje à noite",
"line": "“O portão da passarela emperra. Hoje eu deixo aberto.”",
"evidence": "help_irene",
"locked": true,
},
},
"proofs": {
"table": {
"line": "“Vocês puseram o quarto prato.” Ela o lava.",
"unlock": "table",
},
"sleeve": {
"line": "“Segurei o braço dele. Não adiantou.”",
"unlock": "knocker",
},
"tracks": {
"line": "“Um veio. O outro foi.”",
"unlock": "table",
},
"knife": {
"line": "“Ele era destro. Quem pôs nessa bainha?”",
},
"hook": {
"line": "Ela se afasta até encostar na parede.",
"unlock": "knocker",
},
},
"greeting": "“Se é do seguro, eu já assinei.”",
"closed": "“Preciso pôr a mesa.” Ela não põe.",
"refusal": "“Não sei de quem é.”",
},
"nico": {
"name": "Nico",
"voice": 1.04,
"topics": {
"hands": {
"name": "As mãos",
"line": "“Óleo. Fritando peixe.” Há três latas de sardinha na pia, e nenhuma frigideira.",
"wary": "“Óleo.”",
"evidence": "nico_hands",
},
"master": {
"name": "O mestre",
"line": "“Ele dizia que retrato é paciência. Ninguém nunca perguntou se ele queria sair num.”",
"wary": "“Era meu patrão.”",
"evidence": "nico_master",
},
"learning": {
"name": "Aprender um rosto",
"line": "“Era no espelho. Ele ficava horas no espelho, com o retrato do lado.”",
"evidence": "nico_learning",
},
"door": {
"name": "A porta",
"line": "“Estava trancada. Por fora. Eu puxei até a mão ficar.”",
"evidence": "nico_door",
"locked": true,
},
"negative": {
"name": "O negativo",
"line": "“Ele estava entre a dona Alzira e um moço. Levou um segundo. Era um homem comum. Eu bati a foto.”",
"evidence": "nico_negative",
"locked": true,
},
"name": {
"name": "O nome",
"line": "“Eu chamava de mestre. Está escrito em algum lugar. Tem que estar.”",
"evidence": "nico_name",
"needs": "portrait",
},
"help": {
"name": "Hoje à noite",
"line": "“Deixo a luz vermelha acesa. Ela não aparece da rua.”",
"evidence": "help_nico",
"locked": true,
},
},
"proofs": {
"knob": {
"line": "Ele esconde as mãos. Depois mostra.",
"unlock": "door",
},
"negative": {
"line": "“Pensei que tinha perdido. Queria ter perdido.”",
"unlock": "negative",
},
"window": {
"line": "“Essa da ponta saiu ao contrário. Ele me fez repetir três vezes, e a cidade gostou da errada.”",
"unlock": "negative",
},
"portrait": {
"line": "“Oi, mestre.”",
"unlock": "negative",
},
},
"greeting": "“Não repara na luz. É que eu… eu revelava.”",
"closed": "“Minhas mãos doem. Outra hora.”",
"refusal": "“Não fotografei isso, não.”",
},
"rosalia": {
"name": "Rosália",
"voice": 1.1,
"greeting": "“Vocês têm mãe viva? Que bom.”",
"closed": "“Vocês têm mãe viva? Que bom.”",
"refusal": "“Ele me disse o nome. Eu disse: não precisa.”",
"proofs": {},
"topics": {
"saw": {
"name": "O que viu",
"line": "“Meu marido vinha aos domingos. Morto há oito anos, e pontual como nunca foi.”",
"evidence": "rosalia_saw",
},
"portraitist": {
"name": "O retratista",
"line": "“Ele me disse o nome. Eu disse: não precisa.”",
},
},
},
"vilma": {
"name": "Vilma",
"voice": 1.16,
"greeting": "“Essa barra está torta. Posso?”",
"closed": "“Essa barra está torta. Posso?”",
"refusal": "“Tirei a medida dele umas trinta vezes. Nunca deu igual.”",
"proofs": {},
"topics": {
"saw": {
"name": "O que viu",
"line": "“Ajustei o terno do falecido da Rosália no corpo dele. Serviu. Depois de um tempo, tudo servia.”",
"evidence": "vilma_saw",
},
"portraitist": {
"name": "O retratista",
"line": "“Tirei a medida dele umas trinta vezes. Nunca deu igual.”",
},
},
},
"graca": {
"name": "Graça",
"voice": 1.05,
"greeting": "“Cuidado, escorrega.”",
"closed": "“Cuidado, escorrega.”",
"refusal": "“O dos retratos? Comprava sardinha. Ou era outro?”",
"proofs": {
"tracks": {
"line": "“Então eu não estava com sono.”",
"unlock": "help",
"evidence": "help_graca",
},
},
"topics": {
"saw": {
"name": "O que viu",
"line": "“Vi o Jonas amarrando o barco. Virei, e vi o Jonas dobrando a esquina de casa. Achei que era sono.”",
"evidence": "graca_saw",
},
"portraitist": {
"name": "O retratista",
"line": "“O dos retratos? Comprava sardinha. Ou era outro?”",
},
"help": {
"name": "Hoje à noite",
"line": "“Então eu não estava com sono.”",
"evidence": "help_graca",
"locked": true,
},
},
},
"donato": {
"name": "Donato",
"voice": 0.84,
"greeting": "“Hoje a balsa não cobra.”",
"closed": "“Hoje a balsa não cobra.”",
"refusal": "“Atravessei ele muito. Cada dia me pagava um.”",
"proofs": {
"ring": {
"line": "“Se virem alguém na água, chamem. Eu puxo.”",
"unlock": "help",
"evidence": "help_donato",
},
},
"topics": {
"saw": {
"name": "O que viu",
"line": "“Atravessei o Jonas naquela noite. Estava molhado, com frio, falando da mulher. Não era bicho nenhum.”",
"evidence": "donato_saw",
},
"portraitist": {
"name": "O retratista",
"line": "“Atravessei ele muito. Cada dia me pagava um.”",
},
"help": {
"name": "Hoje à noite",
"line": "“Se virem alguém na água, chamem. Eu puxo.”",
"evidence": "help_donato",
"locked": true,
},
},
},
"celso": {
"name": "Celso",
"voice": 0.95,
"greeting": "“Não tem sessão. Faz uns anos.”",
"closed": "“Não tem sessão. Faz uns anos.”",
"refusal": "“Sentava na fila quatro. É só o que eu sei.”",
"proofs": {},
"topics": {
"saw": {
"name": "O que viu",
"line": "“Ele vinha ver o mesmo filme. Mexia a boca junto com o ator.”",
"evidence": "celso_saw",
},
"portraitist": {
"name": "O retratista",
"line": "“Sentava na fila quatro. É só o que eu sei.”",
},
},
},
"zeca": {
"name": "Zeca",
"voice": 0.92,
"greeting": "“Está tudo regado.”",
"closed": "“Está tudo regado.”",
"refusal": "“Para ele não abri cova. Ninguém pediu.”",
"proofs": {},
"topics": {
"saw": {
"name": "O que viu",
"line": "“Enterrei o Jonas sem a aliança. O pai não quis ficar com ela; está aqui. A marca no dedo era funda. Isso não se copia.”",
"evidence": "zeca_saw",
},
"portraitist": {
"name": "O retratista",
"line": "“Para ele não abri cova. Ninguém pediu.”",
},
},
},
}

const HELP := {
"nico": "“Deixo a luz vermelha acesa. Ela não aparece da rua.”",
"irene": "“O portão da passarela emperra. Hoje eu deixo aberto.”",
"graca": "“Então eu não estava com sono.”",
"donato": "“Se virem alguém na água, chamem. Eu puxo.”",
}

const NEUTRAL := {
"menu": ["Cardápio da lanchonete", "O prato do dia é sempre o de ontem."],
"ticket": ["Ingresso antigo", "Fila 4. Ninguém rasgou."],
"dummy": ["Manequim da costureira", "Alfinetes no lugar do coração. É só para segurar o pano."],
"regatta": ["Cartaz de regata", "Cancelada por falta de barcos."],
"ashtray": ["Cinzeiro da delegacia", "Cheio. A delegada não fuma."],
"buoy": ["Boia com nome de barco", "Santa Luzia. Cinco lugares."],
"scale": ["Balança da farmácia", "Dá a mesma medida para todos: bom."],
}

const ASIDES := {
"arrival": ["Ninguém perguntou quem a gente é.", "Ninguém perguntou quem a gente é."],
"lurdes_jonas": ["Então com quem a gente falou?", "Então com quem a gente falou?"],
"window": ["Olha a data do jornal.", "Olha a data do jornal."],
"tracks": ["Pé direito. Pé direito.", "Pé direito. Pé direito."],
"table": ["Sobrou um prato.", "Sobrou um prato."],
"portrait": ["Aí está você.", "Aí está você."],
"tape_grate": ["Está treinando.", "Está treinando."],
"signal": ["Só nós dois. E não na frente deles.", "Só nós dois. E não na frente deles."],
}

const STUCK := [{"place": "lanchonete", "line": "“Aqui é o Jonas. A Lurdes faz um bom café. Perguntem o que ela anota.”"}, {"place": "delegacia", "line": "“Aqui é o Jonas. Minhas botas ficaram na delegacia.”"}, {"place": "farmacia", "line": "“Aqui é o Jonas. O Otávio guarda um livro. Ele escreve tudo.”"}, {"place": "casa_jonas", "line": "“Aqui é o Jonas. Passem lá em casa. A mesa ainda está posta.”"}, {"place": "estudio", "line": "“Aqui é o Jonas. Vocês viram os retratos? São muito bons.”"}, {"place": "lama", "line": "“Aqui é o Jonas. Na maré baixa dá para ver por onde eu passei.”"}, {"place": "casa_nico", "line": "“Aqui é o Jonas. O Nico não dorme. Batam com calma.”"}, {"place": "cemiterio", "line": "“Aqui é o Jonas. Podem me visitar.”"}, {"place": "cais", "line": "“Aqui é o Jonas. No cais, encostem o ouvido nas grades.”"}]

const NAMES := ["Abel", "Ciro", "Heitor"]
