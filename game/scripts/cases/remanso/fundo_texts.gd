## Textos de Remanso Fundo, aprovados pelo Alex em docs/secoes/C5_FALAS.md. Arquivo gerado por
## tools/remanso_textos.py: mude o documento e rode a ferramenta. "lair" vira o covil sorteado; {velha}, {nova} e os
## pedaços {a1}, {a2}, {b1}, {b2}, os nomes da campanha. As falas do carro estão em ride_texts.gd.
extends RefCounted

const CARDS := {
"ghost": "o fantasma de Helena",
"alive": "uma mulher viva",
"robbery": "assalto na estrada",
"names": "o nome das meninas",
"sofia": "o nome Sofia",
"salt": "sal",
"dress": "o vestido",
"house": "o casarão",
"helena": "Helena",
"augusto": "Augusto",
"odete": "Odete",
"moved": "ninguém, mudaram-se",
"bath": "na banheira",
"river": "no rio",
"fever": "de febre",
"taking": "ele ia levá-las",
"hysteria": "histeria",
"affair": "por causa de Odete",
"vidal": "Augusto Vidal",
"genesio": "Genésio",
"queiroz": "Queiroz",
"keeper": "um zelador",
"bridge": "embaixo da ponte",
"wheel": "a roda d'água",
"boat": "o barco virado",
}

const CATALOG := {
"valter_car": {"side": "creature", "tool": "", "place": "Portão", "title": "Carro de Valter", "cards": ["ghost", "robbery"], "text": "Seco. O retrovisor está virado para o carona."},
"wallet": {"side": "creature", "tool": "", "place": "Portão", "title": "Carteira cheia", "cards": ["ghost"], "text": "Dinheiro, documentos, relógio. Ninguém levou nada."},
"wet_seat": {"side": "creature", "tool": "emf", "place": "Pátio", "title": "Banco molhado", "cards": ["ghost"], "text": "O banco do carona, nos três carros. A água não seca."},
"radio_off": {"side": "case", "tool": "", "place": "Pátio", "title": "Rádio desligado", "cards": [], "text": "Nos três carros: rádio desligado, janela fechada, chave ligada."},
"curve": {"side": "creature", "tool": "camera", "place": "Estrada", "title": "A curva", "cards": ["ghost"], "text": "Na foto há uma mulher de branco. Na estrada, não."},
"lipstick": {"side": "creature", "tool": "", "place": "Pátio", "title": "Batom no espelho", "cards": ["alive"], "text": "Uma marca, por dentro do vidro do carona."},
"footprints": {"side": "creature", "tool": "", "place": "Remanso", "title": "Dois pares de pés", "cards": ["ghost", "alive"], "text": "Um descalço, um de sapato. Entram juntos na água. Nenhum sai."},
"valter": {"side": "creature", "tool": "", "place": "Remanso", "title": "Valter", "cards": ["ghost"], "text": "Afogado. Sem ferida. Os braços estão abertos."},
"thread": {"side": "creature", "tool": "emf", "place": "Covil", "title": "Linha de bordado", "cards": ["lair"], "text": "Branca, presa na madeira. A leitura cresce na direção da água."},
"residue": {"side": "creature", "tool": "", "place": "Serraria", "title": "Resto na pegada", "cards": ["lair"], "text": "Na marca molhada, um resto preso: cal da ponte, limo de roda ou tinta azul de barco, conforme o covil."},
"cold_water": {"side": "creature", "tool": "thermometer", "place": "Covil", "title": "Água fria", "cards": ["lair"], "text": "3 graus. Dois metros adiante, 11."},
"window": {"side": "creature", "tool": "", "place": "Casarão", "title": "Janela a mais", "cards": ["house"], "text": "Quatro janelas nos fundos. Por dentro contei três."},
"wall": {"side": "case", "tool": "thermometer", "place": "Casarão", "title": "Parede do corredor", "cards": [], "text": "O meio da parede está 6 graus mais frio. O rodapé é de outra madeira."},
"iron_feet": {"side": "case", "tool": "", "place": "Casarão", "title": "Pés de ferro", "cards": ["bath"], "text": "Quatro marcas no ladrilho. Falta uma banheira."},
"heights": {"side": "case", "tool": "", "place": "Casarão", "title": "Altura na porta", "cards": ["moved"], "text": "Três riscos, três crianças. Os nomes foram lixados."},
"staged_room": {"side": "creature", "tool": "", "place": "Casarão", "title": "Quarto montado", "cards": ["sofia", "moved"], "text": "Cama feita, brinquedos com etiqueta de preço. “Sofia.”"},
"tickets": {"side": "case", "tool": "", "place": "Casarão", "title": "Três passagens", "cards": ["taking", "augusto"], "text": "Trem do dia 15, de manhã. Um adulto, duas crianças. Só ida."},
"belt": {"side": "case", "tool": "", "place": "Casarão", "title": "Cinto pendurado", "cards": ["augusto"], "text": "Atrás da porta. A tranca é do lado de fora."},
"stones": {"side": "case", "tool": "emf", "place": "Atrás da capela", "title": "Duas pedras", "cards": ["helena", "augusto"], "text": "Pequenas, sem nome, sem mato. Nenhuma leitura."},
"bill": {"side": "case", "tool": "", "place": "Casa de Genésio", "title": "A conta a lápis", "cards": ["bath", "augusto"], "text": "Numa tábua: “Vidal: tirar banheira, fechar vão, rebocar. Dobro.”"},
"coffin": {"side": "case", "tool": "camera", "place": "Cemitério da capela", "title": "Caixão com tábuas", "cards": ["vidal"], "text": "Pela fresta do jazigo: um caixão e, dentro, pinho serrado."},
"mute_tomb": {"side": "case", "tool": "emf", "place": "Cemitério da capela", "title": "Jazigo mudo", "cards": ["vidal"], "text": "Nenhuma leitura. Nem frio."},
"warm_bed": {"side": "case", "tool": "thermometer", "place": "Serraria", "title": "Cama morna", "cards": ["vidal", "keeper"], "text": "24 graus no colchão. Serragem no resto da sala."},
"salt_line": {"side": "creature", "tool": "", "place": "Serraria", "title": "Sal pisado", "cards": ["salt"], "text": "Uma linha de sal com a marca de um pé molhado em cima."},
"bust": {"side": "case", "tool": "", "place": "Cidade", "title": "Busto", "cards": ["vidal"], "text": "“Augusto Vidal. Com jeito, tudo se ajeita.”"},
"folder": {"side": "case", "tool": "", "place": "Delegacia", "title": "Pasta vazia", "cards": ["taking"], "text": "“Vidal, H.” Três datas na capa. Dentro, nada."},
"letters": {"side": "case", "tool": "", "place": "Armazém", "title": "Cartas de Odete", "cards": ["vidal", "affair"], "text": "Dezessete cartas. A última tem três meses. A letra é a mesma."},
"visits": {"side": "case", "tool": "", "place": "Consultório", "title": "Livro de consultas", "cards": ["taking"], "text": "Dia 12: “H. Vidal, primeira vez.”"},
"pattern": {"side": "creature", "tool": "", "place": "Armazém", "title": "Vestido no molde", "cards": ["dress"], "text": "Um molde de noiva, com a cintura corrigida duas vezes."},
"last_trip": {"side": "creature", "tool": "", "place": "Estrada", "title": "A última viagem", "cards": ["ghost", "alive"], "text": "Freada na curva. Pneus parados muito tempo no acostamento. Depois, direto ao portão."},
"ring": {"side": "creature", "tool": "emf", "place": "Portão", "title": "Aliança no cinzeiro", "cards": ["alive"], "text": "A aliança de Valter, fora do dedo."},
"names": {"side": "creature", "tool": "", "place": "Escola", "title": "Os nomes", "cards": ["names"], "text": "“{velha} e {nova}.”"},
"register": {"side": "creature", "tool": "", "place": "Escola", "title": "Livro raspado", "cards": [], "text": "O começo de cada nome: “{a1}…” e “{b1}…”. O resto foi raspado."},
"half": {"side": "creature", "tool": "", "place": "{lugar}", "title": "Segundo pedaço", "cards": [], "text": "O fim de cada nome: “…{a2}” e “…{b2}”."},
"complaint": {"side": "case", "tool": "", "place": "Delegacia", "title": "Queixa de Helena", "hand": "typed", "cards": ["taking", "augusto"], "text": "Declarante: Helena Duarte Vidal, costureira. Contra: o marido. Terceira vez este ano. Traz uma testemunha, que não quis assinar. À mão: Briga de casal. Arquive-se. Queiroz."},
"report": {"side": "case", "tool": "", "place": "Consultório", "title": "Laudo", "hand": "note", "cards": ["hysteria", "taking"], "text": "Histeria. A paciente afirma que não lhe acreditam. Recomendo afastar as filhas do convívio. Dia 11. Ass. Dr. Sales."},
"note": {"side": "case", "tool": "", "place": "Atrás da capela", "title": "Bilhete de Helena", "hand": "letter", "cards": ["helena", "bath"], "text": "Zefa, deixe a água quente antes de sair. Amanhã não precisa vir. O mês está pago, e o outro também. Obrigada por tudo. H."},
"receipt": {"side": "case", "tool": "", "place": "Casarão", "title": "Recibo do cartório", "hand": "typed", "cards": ["taking", "helena"], "text": "Recebi de Augusto Vidal, pessoalmente, às 20h do dia 14, pela guarda das duas menores. Comarca a 200 km. Firma reconhecida na hora."},
"tape_gate": {"side": "creature", "tool": "recorder", "place": "Portão", "title": "Fita do portão", "cards": ["names", "ghost"], "text": ""},
"tape_yard": {"side": "creature", "tool": "recorder", "place": "Pátio", "title": "Fita do pátio", "cards": ["ghost", "alive"], "text": ""},
"tape_lair": {"side": "creature", "tool": "recorder", "place": "Covil", "title": "Fita do covil", "cards": ["lair", "river"], "text": ""},
"tape_mill": {"side": "case", "tool": "recorder", "place": "Serraria", "title": "Fita da serraria", "cards": ["vidal"], "text": ""},
"zefa_family": {"side": "case", "tool": "talk", "place": "Atrás da capela", "title": "Zefa: é o que se diz", "cards": ["moved"], "text": "“A família se mudou. É o que se diz.” Ela olha para trás da capela."},
"zefa_water": {"side": "case", "tool": "talk", "place": "Atrás da capela", "title": "Zefa: a água quente", "cards": ["bath", "helena"], "text": "“Ela pediu que eu deixasse a água quente antes de sair. Era cedo para banho. Eu estranhei, e fui para casa.”"},
"zefa_stones": {"side": "case", "tool": "talk", "place": "Atrás da capela", "title": "Zefa: qual é qual", "cards": ["helena", "augusto"], "text": "“Alguém tem que tirar o mato. Não tem nome porque o doutor Augusto mandou. Eu sei qual é qual.”"},
"zefa_stopped": {"side": "creature", "tool": "talk", "place": "Atrás da capela", "title": "Zefa: a mão no ar", "cards": ["names"], "text": "“Veio para cima de mim na ponte. Eu chamei as meninas, como chamava para o almoço. Ela parou com a mão no ar.”"},
"queiroz_dead": {"side": "creature", "tool": "talk", "place": "Delegacia", "title": "Queiroz: dormiram", "cards": ["robbery"], "text": "“Dormiram ao volante. Três em quatro anos, estrada ruim. Está registrado.”"},
"queiroz_truck": {"side": "creature", "tool": "talk", "place": "Delegacia", "title": "Queiroz: o quarto motorista", "cards": ["ghost"], "text": "“Teve um quarto. Caminhoneiro, rádio no último volume, janela aberta, num frio desses. Disse que uma moça falou com ele a viagem toda, e ele só cantou. Devolvi o caminhão.”"},
"queiroz_vidal": {"side": "case", "tool": "talk", "place": "Delegacia", "title": "Queiroz: era assim", "cards": ["taking"], "text": "“Briga de casal. Era assim que se escrevia.” “Era assim que eu escrevia.”"},
"queiroz_night": {"side": "case", "tool": "talk", "place": "Delegacia", "title": "Queiroz: eu conferi", "cards": ["helena"], "text": "“Ele estava no cartório, longe. Eu conferi. Queria que fosse ele. Seria mais fácil.”"},
"queiroz_burial": {"side": "case", "tool": "talk", "place": "Delegacia", "title": "Queiroz: a pedido", "cards": ["vidal", "queiroz"], "text": "“Caixão fechado, a pedido. Ninguém pede isso para quem morreu na cama.”"},
"sales_helena": {"side": "case", "tool": "talk", "place": "Consultório", "title": "Sales: uma mulher doente", "cards": ["hysteria"], "text": "“Era uma mulher doente. Coitada. Histeria, com laudo.”"},
"sales_girls": {"side": "case", "tool": "talk", "place": "Consultório", "title": "Sales: ou foi febre", "cards": ["fever"], "text": "“A família se mudou.” “Ou foi febre. Não, mudou-se.” Ele arruma uma bandeja arrumada."},
"sales_dates": {"side": "case", "tool": "talk", "place": "Consultório", "title": "Sales: o senhor já escreveu", "cards": ["taking"], "text": "“Assinei dia onze. Vi a moça dia doze. Ela entrou e disse: o senhor já escreveu, não já?”"},
"sales_death": {"side": "case", "tool": "talk", "place": "Consultório", "title": "Sales: eu não vi", "cards": ["vidal"], "text": "“Coração. Foi o que me disseram que foi.” “Eu não vi. Nunca me deixam ver.”"},
"odete_town": {"side": "case", "tool": "talk", "place": "Armazém", "title": "Odete: terminar a frase", "cards": ["odete", "affair"], "text": "“Dizem que a culpa é minha. Perguntem de quê. Ninguém sabe terminar a frase.”"},
"odete_augusto": {"side": "case", "tool": "talk", "place": "Armazém", "title": "Odete: a frase", "cards": ["vidal"], "text": "“Ele ia me levar para o litoral. Com jeito, tudo se ajeita, ele dizia. Até hoje a frase está ali no busto, e eu estou aqui.”"},
"odete_keeper": {"side": "case", "tool": "talk", "place": "Armazém", "title": "Odete: não tem zelador", "cards": ["vidal", "genesio"], "text": "“Zelador? A serraria não tem zelador. Não tem nem porta que feche.”"},
"odete_girls": {"side": "case", "tool": "talk", "place": "Armazém", "title": "Odete: missa de mudança", "cards": ["moved"], "text": "“Ele disse que não tinha filhos. Soube na missa de sétimo dia da mudança. Existe missa de mudança? Nesta cidade teve.”"},
"odete_shopping": {"side": "case", "tool": "talk", "place": "Armazém", "title": "Odete: gato não fuma", "cards": ["vidal", "genesio"], "text": "“O Genésio leva pão para um e diz que é para os gatos. Gato não fuma.”"},
"genesio_cats": {"side": "case", "tool": "talk", "place": "Casa de Genésio", "title": "Genésio: os gatos", "cards": ["genesio"], "text": "“São muitos.” Não há um pelo na roupa dele."},
"genesio_doctor": {"side": "case", "tool": "talk", "place": "Casa de Genésio", "title": "Genésio: me deu a casa", "cards": ["vidal"], "text": "“Homem bom. Me deu esta casa. Com jeito, ele dizia, tudo se ajeita.”"},
"genesio_job": {"side": "case", "tool": "talk", "place": "Casa de Genésio", "title": "Genésio: a mala na mão", "cards": ["bath", "helena"], "text": "“Ele chegou de viagem com a mala na mão e mandou me chamar. Tirei a banheira, fechei o vão, reboquei. Perguntei o que tinha atrás. Ele disse: nada.”"},
"genesio_burial": {"side": "case", "tool": "talk", "place": "Casa de Genésio", "title": "Genésio: pinho de segunda", "cards": ["vidal"], "text": "“Eram tábuas. Pinho de segunda. Ele pediu para descansar, e eu entendi de outro jeito.”"},
"genesio_inside": {"side": "case", "tool": "talk", "place": "Casa de Genésio", "title": "Genésio: quem eu salvei", "cards": ["vidal"], "text": "“Ela anda em volta da serraria. Se pegarem o homem, quem é que eu salvei esses anos todos?”"},
"marina_friend": {"side": "case", "tool": "talk", "place": "Escola", "title": "Marina: o lápis", "cards": ["moved"], "text": "“A família se mudou. Ela tinha um lápis meu. Ninguém se muda com o lápis dos outros.”"},
"marina_register": {"side": "case", "tool": "talk", "place": "Escola", "title": "Marina: desaprendendo", "cards": [], "text": "“Raspei eu? Não. Já estava assim quando me deram a turma. Ninguém me deixou falar o nome dela em voz alta, e eu fui desaprendendo.”"},
"marina_bedroom": {"side": "creature", "tool": "talk", "place": "Escola", "title": "Marina: ouvir a máquina", "cards": ["house"], "text": "“No quarto de costura, para ouvir a máquina. Em cima? Não. Em cima era frio, ninguém usava.”"},
}

const TAPES := {
"tape_gate": "elas já jantaram portão range chama as duas chama a nada chama a água",
"tape_yard": "você está cansado rádio estala encosta um pouco",
"tape_lair": "me leva para casa me leva para casa pano molhado é logo ali",
"tape_mill": "augusto pausa augusto pausa augusto abre",
}

## Humor de chegada: 0 aberto, 1 desconfiado, 2 fechado.
const MOODS := {"zefa": 1, "queiroz": 2, "sales": 1, "odete": 0, "genesio": 2, "marina": 0}

const RESIDENTS := {
"zefa": {
"name": "Zefa",
"voice": 1.02,
"topics": {
"family": {
"name": "A família Vidal",
"line": "“A família se mudou. É o que se diz.” Ela olha para trás da capela.",
"wary": "“A família se mudou.”",
"evidence": "zefa_family",
},
"house": {
"name": "A casa",
"line": "“Trabalhei lá nove anos. Saí antes.” “Antes de se mudarem. Antes.”",
"wary": "“Trabalhei em muita casa.”",
},
"woman": {
"name": "A mulher da estrada",
"line": "“Coitada, não. Eu não digo coitada. Ela sabia fazer conta melhor que ele.”",
"wary": "“Não saio de noite.”",
},
"water": {
"name": "A água quente",
"line": "“Ela pediu que eu deixasse a água quente antes de sair. Era cedo para banho. Eu estranhei, e fui para casa.”",
"evidence": "zefa_water",
"locked": true,
},
"stones": {
"name": "As duas pedras",
"line": "“Alguém tem que tirar o mato. Não tem nome porque o doutor Augusto mandou. Eu sei qual é qual.”",
"evidence": "zefa_stones",
"locked": true,
},
"stopped": {
"name": "Ela parou",
"line": "“Veio para cima de mim na ponte. Eu chamei as meninas, como chamava para o almoço. Ela parou com a mão no ar.”",
"evidence": "zefa_stopped",
"needs": "names",
},
"help": {
"name": "Hoje à noite",
"line": "“Não gritem. Chamem como se fosse para entrar.”",
"evidence": "help_zefa",
"locked": true,
},
},
"proofs": {
"note": {
"line": "“Guardei vinte anos atrás do santo.” Ela o pega com as duas mãos. “Pagou o mês seguinte. Por que alguém paga o mês seguinte?”",
"unlock": "water",
},
"stones": {
"line": "Ela se levanta e tira uma folha de cima da menor.",
"unlock": "stones",
},
"names": {
"line": "Ela os diz sem som, só com a boca.",
"unlock": "stopped",
},
"letters": {
"line": "“Essa moça não sabia. Ninguém contou para ela também.”",
},
},
"greeting": "“A capela está fechada. Sento aqui porque é fresco.”",
"closed": "“A família se mudou.”",
"refusal": "“Não conheço, não, senhor.”",
},
"queiroz": {
"name": "Queiroz",
"voice": 0.8,
"topics": {
"dead": {
"name": "Os mortos",
"line": "“Dormiram ao volante. Três em quatro anos, estrada ruim. Está registrado.”",
"evidence": "queiroz_dead",
},
"truck": {
"name": "O caminhão",
"line": "“Teve um quarto. Caminhoneiro, rádio no último volume, janela aberta, num frio desses. Disse que uma moça falou com ele a viagem toda, e ele só cantou. Devolvi o caminhão.”",
"evidence": "queiroz_truck",
"needs": "wet_seat",
},
"vidal": {
"name": "Os Vidal",
"line": "“Briga de casal. Era assim que se escrevia.” “Era assim que eu escrevia.”",
"evidence": "queiroz_vidal",
"locked": true,
},
"night": {
"name": "A noite deles",
"line": "“Ele estava no cartório, longe. Eu conferi. Queria que fosse ele. Seria mais fácil.”",
"evidence": "queiroz_night",
"locked": true,
},
"burial": {
"name": "O enterro",
"line": "“Caixão fechado, a pedido. Ninguém pede isso para quem morreu na cama.”",
"evidence": "queiroz_burial",
"needs": "coffin",
},
"help": {
"name": "Hoje à noite",
"line": "“Vou deixar o holofote aceso. É o que dá para fazer.”",
"evidence": "help_queiroz",
"locked": true,
},
},
"proofs": {
"wet_seat": {
"line": "“Passei pano. Molhou de novo. Parei de passar.”",
},
"folder": {
"line": "Ele põe a mão no bolso do paletó e não a tira. “Extraviou.”",
"unlock": "vidal",
},
"report": {
"line": "“Com um papel desses, eu não precisava fazer nada. Foi um alívio.”",
"unlock": "vidal",
},
"receipt": {
"line": "“Duzentos quilômetros. É.”",
"unlock": "night",
},
},
"greeting": "“Estou aposentado. Os carros, não.”",
"closed": "“Dormiram ao volante. Está registrado.”",
"refusal": "“Isso não é do meu tempo.”",
},
"sales": {
"name": "Dr. Sales",
"voice": 0.9,
"topics": {
"helena": {
"name": "Helena Vidal",
"line": "“Era uma mulher doente. Coitada. Histeria, com laudo.”",
"wary": "“Era uma mulher doente.”",
"evidence": "sales_helena",
},
"girls": {
"name": "As meninas",
"line": "“A família se mudou.” “Ou foi febre. Não, mudou-se.” Ele arruma uma bandeja arrumada.",
"wary": "“A família se mudou.”",
"evidence": "sales_girls",
},
"driver": {
"name": "O motorista",
"line": "“Água do rio nos pulmões, e nenhum arranhão. Morreu contente. Não sei pôr isso num papel.”",
"needs": "valter",
},
"dates": {
"name": "As datas",
"line": "“Assinei dia onze. Vi a moça dia doze. Ela entrou e disse: o senhor já escreveu, não já?”",
"evidence": "sales_dates",
"locked": true,
},
"death": {
"name": "O óbito de Augusto",
"line": "“Coração. Foi o que me disseram que foi.” “Eu não vi. Nunca me deixam ver.”",
"evidence": "sales_death",
"needs": "coffin",
},
"help": {
"name": "Hoje à noite",
"line": "“A porta fica aberta. Vinte anos atrasada, mas fica.”",
"evidence": "help_sales",
"locked": true,
},
},
"proofs": {
"report": {
"line": "“A letra é minha. A ideia, não.”",
"unlock": "dates",
},
"visits": {
"line": "Ele passa o dedo do onze para o doze, e volta.",
"unlock": "dates",
},
"warm_bed": {
"line": "“Quem dorme ali toma remédio para pressão. Eu vendo a receita ao Genésio.” Ele percebe o que disse.",
"unlock": "death",
},
},
"greeting": "“Quem é o doente?”",
"closed": "“Sigilo profissional.”",
"refusal": "“Não é comigo.”",
},
"odete": {
"name": "Odete",
"voice": 1.06,
"topics": {
"town": {
"name": "A cidade",
"line": "“Dizem que a culpa é minha. Perguntem de quê. Ninguém sabe terminar a frase.”",
"evidence": "odete_town",
},
"augusto": {
"name": "Augusto",
"line": "“Ele ia me levar para o litoral. Com jeito, tudo se ajeita, ele dizia. Até hoje a frase está ali no busto, e eu estou aqui.”",
"evidence": "odete_augusto",
},
"keeper": {
"name": "O zelador",
"line": "“Zelador? A serraria não tem zelador. Não tem nem porta que feche.”",
"evidence": "odete_keeper",
},
"girls": {
"name": "As meninas",
"line": "“Ele disse que não tinha filhos. Soube na missa de sétimo dia da mudança. Existe missa de mudança? Nesta cidade teve.”",
"evidence": "odete_girls",
"locked": true,
},
"shopping": {
"name": "As compras",
"line": "“O Genésio leva pão para um e diz que é para os gatos. Gato não fuma.”",
"evidence": "odete_shopping",
"needs": "warm_bed",
},
"help": {
"name": "Hoje à noite",
"line": "“Levem o sal. Ponham na conta dele.”",
"evidence": "help_odete",
"locked": true,
},
},
"proofs": {
"letters": {
"line": "“Estão abertas porque eu releio. Vejam a data da última.” É de três meses atrás.",
"unlock": "girls",
},
"staged_room": {
"line": "“Comprou os brinquedos aqui. Fiado. Uma semana depois de eles se mudarem.”",
"unlock": "girls",
},
"tickets": {
"line": "Ela conta. “Três. Nenhuma era minha.”",
},
},
"greeting": "“Podem olhar. Aqui todo mundo olha.”",
"closed": "“Vão levar alguma coisa?”",
"refusal": "“Isso não fui eu que vendi.”",
},
"genesio": {
"name": "Genésio",
"voice": 0.84,
"topics": {
"cats": {
"name": "Os gatos",
"line": "“São muitos.” Não há um pelo na roupa dele.",
"evidence": "genesio_cats",
},
"doctor": {
"name": "Doutor Augusto",
"line": "“Homem bom. Me deu esta casa. Com jeito, ele dizia, tudo se ajeita.”",
"evidence": "genesio_doctor",
},
"job": {
"name": "O serviço",
"line": "“Ele chegou de viagem com a mala na mão e mandou me chamar. Tirei a banheira, fechei o vão, reboquei. Perguntei o que tinha atrás. Ele disse: nada.”",
"evidence": "genesio_job",
"locked": true,
},
"burial": {
"name": "O enterro",
"line": "“Eram tábuas. Pinho de segunda. Ele pediu para descansar, e eu entendi de outro jeito.”",
"evidence": "genesio_burial",
"locked": true,
},
"inside": {
"name": "Quem está lá",
"line": "“Ela anda em volta da serraria. Se pegarem o homem, quem é que eu salvei esses anos todos?”",
"evidence": "genesio_inside",
"locked": true,
},
"help": {
"name": "Hoje à noite",
"line": "“A marreta está ali. É a mesma.”",
"evidence": "help_genesio",
"locked": true,
},
},
"proofs": {
"bill": {
"line": "“Pagou em dobro. Devia ter devolvido a metade, ou tudo.”",
"unlock": "job",
},
"coffin": {
"line": "Ele se senta. Demora a falar.",
"unlock": "burial",
},
"heights": {
"line": "Ele mede a marca com a mão aberta. “Eram deste tamanho?”",
"unlock": "inside",
},
},
"greeting": "“Estou de saída. É para os gatos.”",
"closed": "“Parede é parede.”",
"refusal": "“Não assentei isso.”",
},
"marina": {
"name": "Marina",
"voice": 1.14,
"topics": {
"friend": {
"name": "A amiga",
"line": "“A família se mudou. Ela tinha um lápis meu. Ninguém se muda com o lápis dos outros.”",
"evidence": "marina_friend",
},
"younger": {
"name": "A mais nova",
"line": "“Vinha com a irmã e ficava no fundo. Cinco anos. Só dormia com a boneca.”",
},
"register": {
"name": "O livro de chamada",
"line": "“Raspei eu? Não. Já estava assim quando me deram a turma. Ninguém me deixou falar o nome dela em voz alta, e eu fui desaprendendo.”",
"evidence": "marina_register",
"needs": "register",
},
"bedroom": {
"name": "Onde elas dormiam",
"line": "“No quarto de costura, para ouvir a máquina. Em cima? Não. Em cima era frio, ninguém usava.”",
"evidence": "marina_bedroom",
"locked": true,
},
"road": {
"name": "A estrada",
"line": "“Quando eu dirijo à noite, deixo a bolsa no banco do lado. Não sei quem me ensinou isso.”",
},
"help": {
"name": "Hoje à noite",
"line": "“Da janela eu vejo a curva. Eu aviso.”",
"evidence": "help_marina",
"locked": true,
},
},
"proofs": {
"staged_room": {
"line": "“Sofia? Que Sofia?”",
"unlock": "bedroom",
},
"heights": {
"line": "“Eu estou aí. A terceira marca. A gente se media no aniversário.”",
"unlock": "bedroom",
},
"names": {
"line": "Ela os escreve no quadro-negro, apaga, e escreve de novo.",
},
"stones": {
"line": "“Passo por ali todo dia.” Ela não termina o caderno que estava corrigindo.",
},
},
"greeting": "“A porta range. Eu deixo, assim sei quem entra.”",
"closed": "“Tenho aula.” Não há aluno nenhum.",
"refusal": "“Nunca vi.”",
},
}

const HELP := {
"zefa": "“Não gritem. Chamem como se fosse para entrar.”",
"queiroz": "“Vou deixar o holofote aceso. É o que dá para fazer.”",
"sales": "“A porta fica aberta. Vinte anos atrasada, mas fica.”",
"odete": "“Levem o sal. Ponham na conta dele.”",
"genesio": "“A marreta está ali. É a mesma.”",
"marina": "“Da janela eu vejo a curva. Eu aviso.”",
}

## Morador -> a prova que o faz oferecer ajuda.
const HELP_AFTER := {"zefa": "zefa_stopped", "queiroz": "queiroz_vidal", "sales": "sales_dates", "odete": "odete_girls", "genesio": "genesio_inside", "marina": "marina_bedroom"}

## Assunto -> as duas provas que o abrem.
const BOTH := {"genesio/inside": ["bill", "warm_bed"]}

const NEUTRAL := {
"brushes": ["Mostruário de Valter", "Vendia escovas. Uma está usada."],
"saint": ["Santinho no painel", "São Cristóvão. Virado para a janela."],
"saw": ["Serra parada", "A lâmina tem ferrugem dos dois lados."],
"garage": ["Placa da oficina", "Volto já. A tinta é de outro ano."],
"metronome": ["Metrônomo na sala de música", "Alguém o deixou no andante."],
"map": ["Mapa da sala de aula", "Remanso Fundo não está marcado."],
"scale": ["Balança do armazém", "Pesa a favor da casa."],
}

const ASIDES := {
"arrival": "O zelador disse que era para não parar.",
"valter_car": "Espelho virado. Ele não estava olhando a estrada.",
"footprints": "Entraram juntos.",
"odete_keeper": "Então com quem a gente falou?",
"iron_feet": "Falta a banheira.",
"coffin": "Não tem ninguém aqui.",
"bust": "Com jeito.",
"four": "Quatro.",
"three": "Três.",
}

const STUCK := [{"place": "gate", "line": "“É o Américo. O carro do moço continua na porta da casa velha. Ninguém mexeu, por respeito.”"}, {"place": "cove", "line": "“É o Américo. O rio devolve as coisas ali no remanso. Com jeito, acha-se.”"}, {"place": "station", "line": "“É o Américo. O Queiroz guarda os carros dos outros. Homem caprichoso.”"}, {"place": "clinic", "line": "“É o Américo. O doutor Sales conheceu a moça. Coitada.”"}, {"place": "store", "line": "“É o Américo. A dona Odete fala muito. Não levem tudo a sério.”"}, {"place": "school", "line": "“É o Américo. A professora é nova, não sabe de nada. Mas é educada.”"}, {"place": "house", "line": "“É o Américo. A casa está vazia faz tempo. Não há o que ver lá.”"}, {"place": "road", "line": "“É o Américo. Ela fica na curva. Dizem que, de dia, sai em retrato.”"}]

const UNMASKED := "“É a Marina, da escola. Vocês já foram {ao lugar}? Eu nunca tive coragem.”"

## O par de cada campanha, e onde cada nome se parte.
const NAMES := [["Cla", "ra", "In", "ês"], ["Lau", "ra", "Bea", "triz"], ["Jú", "lia", "Mar", "ta"]]
