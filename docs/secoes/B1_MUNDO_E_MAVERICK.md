# B1 — Mundo aberto e Maverick

Situação: **plano e esboço aprovados em 30/12/2026; blocos aprovados em seguida; versão final aprovada.** Respostas dadas em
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

## 3. Como é feito *(técnico)*

**Terreno.** `game/tools/build_world.py` lê `assets/world/alkor.json` (escrito à mão:
lugares, estradas, rio, entradas de terra) e grava `alkor_baked.json`, `alkor_height.bin`
(um ponto a cada 2 m) e `alkor_ground.bin` (distância à pista, piso, neve, mata). Mudou o
json, rode a ferramenta de novo; ela avisa ponte baixa e chão acima da pista. Desenho,
colisão, mata e pneus leem os mesmos arquivos. O terreno tem blocos de 200 m, com colisão
só perto de quem precisa.

**Carregamento.** Mata em células de 50 m e capim em células de 16 m, montados em segundo
plano ou um por quadro. A névoa cobre a troca.

**Carro.** `RigidBody3D` com quatro raios de suspensão e atrito por piso. Volante e tampa
do porta-malas são recortados da malha do Maverick ao abrir.

**Rede.** Quem dirige simula o carro e envia a posição, como os caçadores fazem hoje
com o próprio corpo; o anfitrião valida e decide gasolina, atolamento, danos,
encontros, assentos e chegada nos lugares. O carona fica preso à cabine, então não
treme com a rede.

**Arquivos.** `world/`: `world_data` (dados), `terrain`, `roads`, `water`, `forest`,
`undergrowth`, `roadside`, `signs`, `places`, `place_stories` (textos), `traffic`,
`encounters`, `open_world` (núcleo e regras), `campaign_world` (o mesmo mundo dentro da
campanha) e `world_run` (cena de teste). `car/`: `car_body`, `car_seats`, `car_fuel`,
`car_stuck`, `car_dash`, `car_hands`, `car_parts`, `paper_map` e `road_pilot` (motorista
automático dos testes).

## 4. Contratos

| Com | O que está pronto |
|---|---|
| Todos | `Locations.all()`, `find(id)`, `at(ponto)`: `{id, name, center, radius, areas, parking, region}`. `areas` traz as áreas do lugar; a Fazenda tem duas (a sede e São Brás do Vau). Sinais `location_entered(id, peer)` e `location_left(id, peer)` |
| Todos | `World.height_at`, `surface_at`, `road_distance`, `water_level_at`, `add_floor` (tira o capim de dentro de uma construção) |
| B2 | `campaign_world.gd` troca `test_ground.gd` em `run.build(...)`, com a mesma interface, inclusive `car_transform()` e `show_car(on)`. Numa noite perdida todos acordam ao lado do carro. `add_person` e `remove_person` para o parceiro que entra ou cai, `set_lead(irmão)` para o caçador do anfitrião e `empty_seats()` para tirar todos do carro. `case_areas`, `stuck_lines` e `visited_places` respondem à campanha; `_outfit(caçador)` prepara o caçador antes de ele entrar na cena |
| B2 | `save_state()` / `load_state(d)`, `send_back(id)`, `region_at(Vector3)`, `paper_map.add_note` e `mark_lost`; o encontro de rádio chama `radio.glitch` e `radio.say` |
| B3 | `car.trunk_point`, `car.trunk_lid`, `car.open_trunk(on)`, `car.engine_on`, `mark_visited(id)` e os sinais `supply_found`, `paper_opened`, `keepsake_found`. Quem está sentado fica com `captive = &"seated"` |
| B4 | Sinal `person_hit`; lâmpadas no grupo `ai_light` |
| C1 a C7 | `places.hand_over(id)` tira o volume provisório do lugar. Rumores nos lugares de explorar ficam em `place_stories.gd` (`RUMORS`) |
| C2 | Mina do Corvo com as alturas da planta (`steps` no `alkor.json`: 175 m no acampamento, 185 m no fim da mata, 200 m na encosta), vaga do carro em (-306, -1396) e entrada de terra. Aberturas em `holes`, para a boca, a saída lateral e os 3 respiradouros: ficam fechadas até `places.hand_over(id)`, que abre desenho e colisão. As medidas são múltiplas de 2 m. `World.height_at` continua devolvendo a encosta por cima do buraco; `World.in_hole(x, z)` diz se há abertura |
| C3 | Pátio do hospital alagado (`ponds` no `alkor.json`: fundo a 40,0 m, água a 40,7, borda a 41); `world.set_pond("patio_hospital", nível)` sobe, desce ou esvazia (`-INF`). Vaga em (880, -619) com entrada de terra e descida a pé até (898, -624); planos (`levels`) da capelinha e do galpão. Na represa, `world.mark("represa_volante")` e `world.mark("represa_livro")` dão os pontos do volante e do livro. A margem agora encosta na barragem, e sobe-se nela a pé |
| C4 | Porto Amaro: praça a 6 m, porto a 3 m, canal com fundo a 0,6, mar até x 1638 e vaga em (1472, 1053). No `alkor.json`: `terraces`, `coasts`, `canals` e `grades` (rampas). `world.set_pond("canal_porto", nível)` é a maré: 0,4 de dia, 2,8 à noite, e sobe o mar junto. A rua baixa tem rampas de x 1516 a 1576. A base não devolve à margem quem entra na água a pé, só o carro |
| C5 | Remanso Fundo: circuito fechado de 944 m (`loops` no `alkor.json`), que é a estrada de índice 13, com `loop = true`; sem placas, postes, defensas nem trânsito. Braço de água `remanso` com ponte, faixa de mata de 8 a 26 m da pista, quedas limpas e vaga em (-1212, 1399). `Locations.find` devolve o círculo do caso (`area`: centro (-1270, 1440), raio 172), e não o centro da planta; a estrada vizinha fica fora dele |
| C1 | Morrinho do cemitério em (-1130, 176); porteira aberta em (-928, 218), que continua depois do `hand_over`; rua de terra da vila, de (-456, 256) a (-472, 412). As duas entradas ficam em `lanes`, no `alkor.json` |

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

### Versão final: o que há

![Versão final](B1_final.jpg)

Abre com `godot4 --path game res://scenes/open_world.tscn` (solo ou rede local).
`-- --at=motel` começa em outro lugar e `-- --hour=22` em outra hora; F3 mostra fps e F4
muda a hora. O mapa tem 20 km de estrada, os 8 lugares com interior, histórias,
suprimentos e lembranças, o posto e 3 bombas, trânsito raro e 8 encontros dos 4 tipos.
O Maverick tem mãos no volante, ponteiros, rádio, retrovisor, danos visuais e porta-malas.

Os 7 lugares de caso têm só volumes provisórios: o conteúdo é das sessões C1 a C7. O
porta-malas abre, mas o que vai dentro é da B3; as vozes e o walkie-talkie são da B2.

O centro do posto foi de (45, 45) para (22, 62): o prédio ficava em cima da estrada para
Porto Amaro.

## 6. Verificação

- `world_smoke.gd` (solo, e `-- --host` / `-- --guest`), `world_campaign_smoke.gd` (igual)
  e os testes antigos do piloto e da campanha. O primeiro também confere que nenhuma das
  13 estradas passa sob a água nem tem obstáculo fixo.
- Motorista automático com física real nos 13 trechos: de 1:50 a 2:47 entre vizinhos, fora
  Barro Preto à Encruzilhada Sul (0:31).
- Dirigindo 2,3 km sem tela: 0,9 ms por quadro no meio, 7,2 ms no pior. Isso é só o
  trabalho do processador; abrir o mundo leva 5 s no container.
- **Não testado:** fps com placa de vídeo, Forward+, gamepad físico, dois computadores e
  Windows. O container só tem OpenGL por software.
