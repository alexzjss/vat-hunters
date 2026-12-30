# B1 — Mundo aberto e Maverick

Situação: **plano e esboço aprovados em 30/12/2026; blocos aprovados em seguida; versão final em produção, numa entrega só.** Respostas dadas em
cartões em 30/12/2026. O que está marcado *(proposta)* não foi decidido por ele;
*(técnico)* é escolha de implementação.

## 1. Decisões do Alex

### Mapa

| Tema | Decisão |
|---|---|
| Região | **Vale de Alkor** |
| Rio | **Rio Remanso**: desce da serra, passa por Remanso Fundo e chega ao mar em Porto Amaro |
| Estradas | Dois anéis, em forma de 8, com o posto no cruzamento |
| Entre vizinhos | 2 a 3 min |
| Velocidade | Estradas sinuosas; uns 60 km/h no asfalto e 35 a 40 na terra |
| Lugares para explorar | 8: motel fechado, ônibus tombado, torre de vigia, caverna rasa, farol, represa, capela de estrada, colônia abandonada |
| O que se acha neles | Suprimentos, histórias curtas fechadas, rumores dos casos e lembranças para o carro |
| A pé | Trilhas até 300 m da estrada e dos lugares; além disso, encosta, rio e mata fechada seguram |
| Placas | Claras, mas gastas: nome e distância em todo cruzamento, e marcos de km |
| Trânsito | Um ou outro veículo na mão contrária, de vez em quando |
| Início | No posto central, tanque cheio, com o primeiro chamado no rádio |
| Chegada num caso | Pátio natural para parar, sem obrigar; o carro vai até onde a estrada deixar |

### Encontros na estrada

Um a cada 3 viagens, mais ou menos, sem repetir até acabar a lista. Curtos, sem
combate e sem consequência. A lista aprovada:

- **Vultos na pista:** homem no acostamento que só aparece no retrovisor depois que o
  carro passa; alguém que atravessa no limite do farol e não deixa marca.
- **Mata que observa:** olhos que acompanham o carro; um animal grande parado que se
  levanta em duas pernas ao longe.
- **Carro que falha:** o motor morre e volta; os faróis apagam por um instante e, quando
  acendem, há algo mais perto.
- **Rádio e estrada estranhos:** o rádio diz o nome da dupla entre chiados (som da B2);
  a mesma placa aparece duas vezes seguidas.

### Maverick

| Tema | Decisão |
|---|---|
| Danos | **Só visuais**: amassados, vidro trincado, farol quebrado. Nada muda na direção |
| Conserto | No posto, segurando a ação, com cena curta |
| Gasolina | **Apertada**: um tanque dá uns 10 min |
| Onde abastecer | Posto central (tanque cheio) e 3 bombas velhas (Porto Amaro, São Lázaro, Remanso) que enchem meio tanque |
| Sem gasolina | Galão reserva no porta-malas (uns 3 min); depois, busca a pé em pontos fixos, a até 400 m da estrada |
| Atolar | Trechos visíveis de lama funda e neve alta. Um empurra e o outro acelera; no solo, calça-se o pneu com tábua ou galho |
| Capotar | Desvira-se empurrando. No rio ou preso, a tela escurece e ele volta ao último trecho de estrada, amassado |
| Motorista | Quem entra pela porta do motorista, com o carro parado; atalho no banco para trocar |
| Deixar o outro para trás | Pode; os dois se falam por walkie-talkie |
| Atropelar | Morador pula e reclama; o parceiro se machuca e pode cair |
| Controle | Teclado e gamepad para dirigir e andar. Espaço freio de mão, F faróis, H buzina |
| Câmbio | Automático, com som, ponteiro e mão na alavanca; ré com S parado |
| Câmera | Livre, voltando devagar para a estrada; balanço com opção de reduzir |
| Painel | Velocidade e gasolina só nos ponteiros do carro, com luz de reserva. Atolamento se percebe pelo balanço, pelo som e pela roda. Na tela, só a tecla da ação |
| Física | A da versão em blocos, sem mudança |
| Retrovisor | O central reflete de verdade, em resolução baixa, com opção de desligar |

### Carona e solo

| Tema | Decisão |
|---|---|
| Corpo | Preso ao banco; abre a janela e se inclina com a lanterna. Sai com o carro quase parado |
| Mapa de papel | Não mostra onde vocês estão. O carona risca e marca a lápis; as marcas ficam salvas |
| Lanterna | Acha placas laterais, entradas de trilha e coisas na mata que o farol não pega |
| Solo | **O jogador está só**, banco vazio. O rádio se mexe dirigindo; mapa, dossiê e lanterna, só parado, com o mapa aberto no banco para olhar de relance |

O solo vazio substitui a regra antiga do irmão que fica no carro.

## 2. Mapa *(aprovado)*

![Esboço do mapa](B1_esboco_mapa.jpg)

Centro em (0, 0), x para leste, z para o sul, bordas em ±2000 m. As posições vivem em
`game/assets/world/alkor.json`; `python3 game/tools/build_world.py --sketch mapa.png`
refaz relevo, estradas e desenho.

- 20,3 km de estrada, 12 trechos entre vizinhos de 2:01 a 2:44 no cálculo, mais a
  ligação de 0:37 até Barro Preto. Um motorista automático dirigiu 9 dos 13 trechos
  com a física real: 1:50 a 2:40 entre vizinhos.
- Depois da aprovação, as estradas foram desviadas na chegada da Fazenda, do Hospital
  e de Restolho: elas cruzavam a área do caso, que começaria só de passar.
- Rampas de até 7% no vale e 10% na serra. Quatro pontes sobre o Rio Remanso.
- A represa fica rio acima do Hospital São Lázaro e é a origem da água do caso 3 (decisão do Alex).
- O lugar do Wendigo passa a se chamar **Mina do Corvo** (decisão do Alex).
- A vila da Fazenda (C1) fica reservada no caminho entre o posto e a Fazenda.
- Um tanque roda uns 7 km. Ponta a ponta: 5 a 7 min (aceito pelo Alex).

### Os 8 lugares *(aprovados)*

| Lugar | História curta |
|---|---|
| Motel Estrela-d'Alva | A última hóspede pagou 9 noites e nunca saiu do quarto 6 |
| Ônibus da Linha 14 | Tombou vazio. As malas dos passageiros estão arrumadas na mata |
| Torre de Vigia 3 | O vigia anotava uma luz que chegava 1 km mais perto por noite |
| Furna do Sal (caverna) | Alguém dormiu ali um inverno e contou os dias só até 40 |
| Farol do Amaro | O faroleiro apagou a luz de propósito, e escreveu por quê |
| Represa Alkor | Há uma rua inteira sob a água, e um poste que ainda acende |
| Capela da Curva | Um ex-voto para cada batida na curva. O último tem data de amanhã |
| Colônia Santa Rita | Doze casas, doze mesas postas. A escola tem treze carteiras |

## 3. Como será feito *(técnico)*

**Terreno.** O relevo é gerado uma vez por uma ferramenta em `game/tools/` e guardado
como mapa de alturas de 2 m por ponto, mais um mapa de superfície (asfalto, terra,
lama, neve, mata). Em jogo, blocos de 128 m usam o mesmo arquivo para a malha, com
menos detalhe ao longe, e para a colisão. Assim desenho, colisão e máscara de
vegetação nunca divergem. As estradas são curvas em `world/roads.gd`, que também
geram placas, marcos e o mapa de papel.

**Carregamento.** Um anel de blocos em volta de cada jogador, montado em segundo
plano, com limite de trabalho por quadro. Mata com `MultiMesh` por bloco e versões
leves ao longe; a névoa cobre a troca. Cada lugar de caso é uma cena própria,
carregada em segundo plano a uns 400 m. Se a dupla se separa, o anfitrião mantém a
colisão em volta dos dois.

**Carro.** `RigidBody3D` com quatro raios de suspensão e atrito por superfície, sem
`VehicleBody3D`, para controlar derrapagem e lama. Aproveita rodas e portas já
recortadas da malha, o material da cabine, as mãos no volante e o painel.

**Rede.** Quem dirige simula o carro e envia a posição, como os caçadores fazem hoje
com o próprio corpo; o anfitrião valida e decide gasolina, atolamento, danos,
encontros, assentos e chegada nos lugares. O carona fica preso à cabine, então não
treme com a rede.

**Arquivos.** `world/`: `locations.gd`, `roads.gd`, `terrain.gd`, `streamer.gd`,
`forest.gd`, `signs.gd`, `places.gd`, `encounters.gd`, `open_world.gd`.
`car/`: `car_body.gd`, `car_seats.gd`, `car_fuel.gd`, `car_damage.gd`, `car_stuck.gd`,
`car_cabin_tools.gd`, `paper_map.gd`. O terreno antigo da fazenda continua intacto
até a C1 ser aprovada.

## 4. Contratos

**Do plano mestre:** `world/locations.gd` com `{id, name, center, radius, parking,
region}` e os sinais `location_entered(id, peer)` e `location_left(id, peer)`.

**Acréscimos propostos**, a combinar com cada seção depois da aprovação:

| Com | O quê |
|---|---|
| B2 | `open_world.save_state()` e `load_state()`: carro, tanque, danos, marcas a lápis, lembranças e lugares visitados. A B2 grava |
| B2 | `set_road_closed(true)` na caçada: o mundo bloqueia as saídas do lugar |
| B2 | O rádio do carro é nosso como objeto; estações, chamados e o walkie-talkie são dela |
| B2 | Falha de rádio nos encontros: pedimos, ela toca |
| B3 | Porta-malas: damos o ponto e a tampa no carro; o conteúdo é dela. Galão e suprimentos entram pela mochila dela |
| B3 | Dossiê no banco do carona: abrimos a tela dela |
| B4 | Atropelamento e desvio de moradores usam as animações dela |
| C1 a C7 | Cada lugar entrega terreno, acesso, pátio e área livre. Rumores nos lugares de explorar são escritos pelos casos |

### Pedidos recebidos das outras seções

| De | Pedido | Situação |
|---|---|---|
| B2 | Reposicionar carro e pessoas (névoa que devolve, no lugar de estrada fechada) | `open_world.send_back(id)` pronto |
| B2 | Região de qualquer ponto, para o clima | `region_at(x, z)` pronto |
| B2 | Bilhete e X no mapa de papel | `paper_map.add_note(id, texto)` e `mark_lost(id)` prontos |
| B2 | Guardar e abrir o estado | `save_state()` e `load_state(d)` prontos |
| B3 | Porta-malas, motor ligado, lugares visitados | `car.trunk_point`, `car.engine_on` e `mark_visited(id)` prontos; a tampa que abre fica para a versão final |
| B4 | Portas, luzes e móveis como nós próprios, nos grupos `ai_*` | na versão final |

## 5. Etapas

1. **Este plano**, aprovado.
2. **Esboço:** mapa de cima com relevo, estradas, rio, regiões, os 7 casos, o posto, os
   8 lugares, bombas e trechos de lama e neve, com o tempo de cada trecho.
3. **Blocos dirigível:** o mapa inteiro com volumes simples, carro em solo e em dupla,
   assentos, gasolina, atolamento e carregamento por blocos. Aberto por um comando
   próprio, sem mexer no menu.
4. **Versão final:** arte, mata, placas, posto, os 8 lugares, danos, funções do carona,
   encontros e capturas.

Cada etapa só começa com a anterior aprovada, e nada vai para a `main` antes disso.

### Versão em blocos: o que há e o que falta

![Versão em blocos](B1_blocos.jpg)

Abre com `godot4 --path game res://scenes/open_world.tscn` (solo ou rede local).
Tem o mapa inteiro, física do carro, os dois bancos, gasolina, bombas e galões,
atolamento, desvirar, resgate do rio, atropelamento, placas, marcos, mapa de papel com
lápis, janela e lanterna do carona, faróis, buzina e gamepad.

Falta para a versão final: arte, mata e estradas definitivas, danos na lataria, tampa do
porta-malas, volante e mãos que giram, ponteiros no painel, retrovisor real, rádio,
dossiê, encontros, outros veículos, moradores que desviam, conteúdo dos 8 lugares e as
texturas da cabine sem o cache do editor.

## 6. Verificação

- Boot sem tela, com e sem cache; todos os testes atuais; e um teste novo do mundo,
  solo e em dupla (dirigir, trocar de motorista, abastecer, atolar, separar-se).
- Conferir que todo trecho cabe em 2 a 3 min com um motorista automático.
- **30 fps não pode ser provado aqui:** o container não tem placa de vídeo. Meço tempo
  de carregamento, número de objetos e picos por quadro, e o Alex mede o fps num PC.
- Gamepad físico e dois computadores reais também dependem do Alex.

## 7. Em aberto

- Lista exata dos encontros: proposta com a versão em blocos.
