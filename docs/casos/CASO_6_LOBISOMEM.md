# Caso 6 — A Lua do Curtume

Lobisomem na vila de curtidores de **Barro Preto**. Caso comum da campanha, na
seleção de casos (liberado sem resolver o anterior enquanto está em teste).
O que está marcado com *(proposta)* não foi decidido pelo Alex: nomes, textos,
tempos, danos e posições são propostas para revisão.

## Decisões do Alex

| Tema | Escolha |
|---|---|
| Criatura | Lobisomem |
| Lugar | Vila do curtume |
| Virada | O lobo é sorteado, não sabe que é, e o suspeito óbvio (o caçador recluso) é sempre inocente |
| Suspeitos | 8, mais o recluso |
| Itens | 3 do porta-malas (4 no solo); a prata é achada e fundida na vila, com munição contada |
| Derrota | Feridas ou amanhecer: a lua é o relógio, sem contador |
| Clímax | Cerco na igreja, depois a caçada no curtume com o tiro de prata |
| Moradores | Podem morrer no cerco; o caso continua |
| Cura | Matar quem mordeu. O lobo mais velho é outro sorteado entre os 8 e sabe o que é |
| Final | Curar ou matar |
| Campanha | Caso comum, com o selo VF-17; o final do consórcio fica para depois |

## A verdade (só se descobre jogando)

Há dois lobos. O **velho** sabe o que é, se esconde e, na lua passada, mordeu um
vizinho que voltava tarde. O **novo** não lembra de nada: acorda dolorido, e
alguém da casa lava a roupa antes que ele veja. Os dois são sorteados a cada
partida (56 combinações) *(proposta)*.

**Jonas Reis**, o caçador que mora na mata, parece o culpado: correntes no chão,
camisa com sangue, prata guardada, e a vila inteira o acusa. Ele é quem vinha
segurando a fera. Nunca é nenhum dos dois lobos.

## Elenco *(proposta)*

| Morador | Ofício | Marca visível (fica no lobo) |
|---|---|---|
| Benta | parteira | xale verde |
| Davi | aprendiz do curtume | boné vermelho |
| Rosa | dona da venda | avental azul |
| Tião | açougueiro | lenço amarelo |
| Célia | professora | cachecol roxo |
| Otto | mestre curtidor | suspensórios laranja |
| Inácio | padre | estola branca |
| Nena | lavadeira | faixa turquesa |

Para saber quem é cada lobo na forma de fera, é preciso ter visto os moradores:
o nome sai da ficha, a marca sai dos olhos.

## Fluxo

1. **Estrada (cena).** O Maverick desce para o vale; um uivo, e algo atravessa o farol.
2. **Investigação** na vila, em três etapas. A lua sobe no céu o tempo todo.
3. **Lua alta** (15 min, ou antes se tocarem o sino com a ficha fechada) *(proposta)*:
   os suspeitos se trancam em casa e **o cerco** começa na igreja (90 s).
4. **Caçada** no curtume: os dois lobos, até o amanhecer (8 min) *(proposta)*.
5. **Cena final** ao amanhecer.

## Itens

| Item | Origem | Uso |
|---|---|---|
| Lanterna | porta-malas | visão |
| Lanterna UV | porta-malas | mostra sangue lavado e marcas; provas que só aparecem sob UV |
| Giz ritual | porta-malas | sela uma abertura da igreja |
| Barra de ferro | porta-malas | afasta a fera por instantes |
| Sal | porta-malas | linha no chão que barra a passagem |
| Espingarda | porta-malas | sal atordoa; com bala de prata, mata |
| Prata | achada (castiçal da igreja, colher na casa da parteira, medalha na cabana) | fundida na forja do curtume: uma bala por peça |

A lanterna UV é obrigatória para a prova da cerca. O porta-malas fica
disponível o tempo todo para trocar de itens.

## Provas

| Etapa | Prova | O que entrega |
|---|---|---|
| 1. O bicho | Livro paroquial (igreja) | anda na lua cheia; só a prata o mata |
| | Caderno do Jonas (cabana) | "quem mordeu" leva a maldição; morto ele, o mordido volta |
| 2. Quem mordeu | Cerca do curtume, **só sob UV** | o que o velho lobo deixou no lugar da mordida |
| | Caderneta da venda | quem compra cada coisa |
| 3. Quem foi mordido | Bilhete do Jonas na mata | onde o tiro de sal pegou o lobo novo |
| | Caderno de curativos (igreja) | que ferida cada morador tratou nesta semana |

**Pistas falsas:** a cabana do Jonas (correntes, camisa, prata), o papel de
balas no galinheiro de dois meses atrás, o javali que Jonas acertou no mês
passado, as acusações dos moradores.

**Objetos irrelevantes:** receita de pão, calendário, convite de festa, desenho
de criança, conta de luz.

### Ficha do caso

- **O bicho:** quando anda, o que o mata, o que liberta o mordido.
- **Quem mordeu:** o que deixou na cerca, o nome.
- **Quem foi mordido:** onde o sal pegou, o nome.

Objeto, ferida e os dois nomes mudam a cada partida.

## Como a ameaça cresce

| Momento | Comportamento |
|---|---|
| Etapa 1 | Espreita: uivo, vulto parado no fim da rua |
| Etapa 2 | Susto sem dano: unhas na porta, respiração às costas |
| Etapa 3 | Fere, com intervalos longos |
| Cerco | Investe contra uma porta por vez; rompida, um abrigado morre |
| Caçada | Caça de verdade no curtume |

## Cerco

Três aberturas: a porta e as duas janelas. A fera força uma de cada vez. Defesa:
giz (sela por 14 s), sal ou ferro nela (afasta), **E** para escorar. Cada
abertura rompida mata um dos quatro abrigados (Dona Zulmira, Pedrinho, Cecília,
seu Nicanor), que não são suspeitos. *(números proposta)*

## Desfechos

- **Cura:** a bala de prata no lobo velho. O mordido volta a si.
- **Morte:** a bala no lobo novo. Ele morre diante da vila e o velho foge.
- **Derrota:** os dois caídos (no solo, sem vida) ou o amanhecer da lua sem o tiro.

## Modelos

Os oito suspeitos e os quatro abrigados são do MakeHuman (CC0), gerados por
`tools/gerar_moradores.py` com o elenco `barro_preto`. A marca colorida é posta
pelo jogo, presa ao pescoço e ao quadril do esqueleto.

Ainda provisórios, para gerar em 3D: a fera (`curtume_lobo.glb`) e o Jonas
(`curtume_jonas.glb`), em `assets/models/characters/`: origem nos pés, frente em
-Z, 1 unidade = 1 metro.
