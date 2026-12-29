# Menu da estrada, mapa de casos e viagem

Escolhas do Alex (28/12/2026). Entrega por etapas, com aprovação entre elas.
Tudo é original: nada de arte, música, personagens ou interface de outras obras.

## Etapa 1: menu vivo (feita e aprovada)

- Maverick rodando numa estrada sem fim, câmera traseira baixa, entardecer âmbar.
- Parallax em camadas, os dois irmãos dentro do carro, rádio e motor (sons próprios,
  `game/tools/make_menu_audio.py`).
- Opções como placas de rodovia: **Jogar solo, Multijogador, Opções, Sair do jogo**.
- Opções: volumes, tela e gráficos, controles, acessibilidade.
- Parado por 25 s, o menu some e a câmera passeia.

## Etapa 2: todos os casos, solo e multijogador (feita e aprovada)

- O solo abre qualquer caso.
- Equilíbrio do solo (`scripts/cases/solo_rules.gd`): um segundo fôlego, criatura a 85%
  e 40% mais intervalo entre golpes, 4 itens no caso 1 (os outros já dão o kit inteiro)
  e, no caso 2, o mesmo caçador pode segurar a luz e agir.
- Vale o progresso do host; ao vencer, os dois salvam o caso.
- Caso novo é uma ficha em `scripts/cases/case_catalog.gd`; o menu a mostra sozinho.
- Progresso em `user://progress.cfg`: resolvido, melhor tempo e menos quedas.

## Etapa 3: rádio PX e mapa rodoviário (feita e aprovada)

- Serraria, Represa e Motel saíram (o código está no histórico, até o commit 86636d9). Os
  casos 2 a 4 são os novos: Wendigo, Cabeça-Crua e Sem Rosto (`docs/casos/`).
- Multijogador conecta pelo rádio PX: o código da sala é a frequência. Com o par formado,
  o anfitrião escolhe no mapa e dá a partida; o convidado acompanha.
- Mapa rodoviário: fotos presas, barbante do caso resolvido ao próximo, carimbo, rabisco,
  recorte e silhueta dos trancados. O progresso do anfitrião é o que libera.
- Cada ficha tem formato de texto (`manchete`, `bilhete` ou `radio`); a Fazenda é manchete.
- Dificuldades (`scripts/cases/difficulty.gd`): mudam criatura e recursos, não as pistas.
- Nota S, A, B ou C (`scripts/cases/rating.gd`): quedas, tempo acima de 15 min e tiros
  além de 8, ajustada pela dificuldade.
- Sorteio por partida: lugar das pistas, começo da aparição, cartuchos e sal.

## Etapa 4: partida e chegada (feita e aprovada)

- Partida: o menu some, o Maverick acelera e passa pela placa com o nome do caso.
  Corte para o mapa, a rota se desenha e a câmera mergulha no pino.
- Chegada em primeira pessoa, cinemática fixa: mãos no volante, primeira visão da
  fazenda e o presságio "rádio e vulto" (o rádio chia, o motor falha, há alguém na
  estrada, o farol pisca e ele some).
- Tom da conversa: leve, depois seco.
- Nomes dos irmãos: **ainda não decididos** (legendas como "Motorista" e
  "Passageiro", em `game/scripts/cinematics/arrival_lines.gd`).
- Segurar Espaço (ou E) para pular; no co-op, os dois. A partir da segunda viagem ao
  mesmo caso, partida e chegada são mais curtas.
- No co-op o anfitrião dirige. No solo o irmão fica no carro e fala por walkie-talkie
  (aviso em texto na chegada).
- As vozes serão gravadas pelo Alex; até lá, só legendas.

## Etapa 5: retorno ao amanhecer (feita e aprovada)

- Substitui a antiga cena em terceira pessoa rumo ao próximo vale.
- Por enquanto a chegada e a volta filmadas existem só na Fazenda; os casos 2 a 4 têm a
  partida pelo mapa e começam direto.
- Primeira pessoa, cinemática fixa: o olhar começa para trás (a fazenda ficando, o sol
  nascendo) e volta para a estrada.
- Conversa de alívio e, no rádio, um boato vago que aponta para o próximo caso.
- Se alguém caiu na caçada, o passageiro reclama da pancada.
- Caso já resolvido antes: versão curta. Segurar para pular (no co-op, os dois).

## Etapa 6: objetos 3D dentro do carro (feita, aguardando aprovação)

O título continua visto de fora, com as placas. Escolher uma opção leva a câmera para
dentro do carro, até o objeto dela; Esc volta para fora. A estrada nunca para.

- Jogar solo: o carona segura o mapa rodoviário (polegar na frente, dedos atrás; `map_hands.gd`); fotos com alfinete e a ficha presa.
- Multijogador: rádio PX encaixado no painel, com microfone e cabo espiralado.
- Opções: aparelho de madeira e metal com teclas, alavancas e chaves.
- Sair do jogo: o botão das luzes é puxado, os faróis apagam e a tela escurece.
- Código: `car_cabin.gd` (aparelhos e mapa), `relief.gd` (dá volume a teclas, fotos e
  chaves a partir da interface), `car_mesh.gd`, `car_style.gd`.

## Etapa 7: cabine com materiais e os dois a bordo (feita, aguardando aprovação)

- Na entrada a câmera para no banco de trás, com os dois nos bancos, e só então vai ao objeto.
- `shaders/car_interior.gdshader` dá material a cada parte da cabine pela posição (couro
  costurado, vinil, nogueira com frisos, carpete, forro, volante). A pintura externa não muda.
- Sombra de contato (SSAO) e sol baixo pelo para-brisa.
- O motorista segura o volante; "Sair" é visto pelos olhos dele. Os bancos foram corrigidos:
  antes os dois sentavam dentro do encosto. A chegada usa a mesma cabine.

## Depois

- Garagem e Diário de caçador.

## Etapa 8: mãos no volante e paisagem da estrada (feita, aguardando aprovação)

- O motorista fecha as duas mãos no aro: `seated_hunter.gd::_hold_wheel` usa o centro, o raio e a grossura do volante medidos na malha do carro.
- Paisagem em `scripts/ui/menu_scenery.gd`: relevo (acostamento, valeta, barranco e morros), pinheiros de galhos recortados, capim, samambaias, arbustos, pedras, tocos, troncos e galhos caídos, todos CC0 (Poly Haven) já creditados.
- Asfalto com brita em relevo e trincas remendadas.

## Etapa 9: menu com o carro parado e os dois do lado de fora (em andamento)

Escolhas do Alex (29/12/2026): take fixo na beira da estrada ao pôr do sol; outdoor com o logo e poste de setas à esquerda; painel e rádio com o mesmo zoom; mapa parado sobre o painel; irmãos vivos (olhar, objetos, conversa, reagir à mata); algo na mata; rádio com notícias; partida com câmera parada e o carro sumindo; animações a partir de movimentos CC0 (Quaternius).

- Feito: poses (`scripts/cinematics/posed_hunter.gd`), outdoor e setas (`scripts/ui/menu_signs3d.gd`), mapa no painel, saída do carro com a câmera acompanhando.
- Falta: animação de abrir as portas (recortar da malha), entrar e dar partida; objetos na mão, conversa, reação à mata, olhos e vultos, rádio com notícias, folhas e insetos, carro vivo.

### Partida e acabamento (29/12/2026)

- Portas recortadas da malha do Maverick (`scripts/car/car_doors.gd`); a partida é um roteiro em quadros-chave de 12,6 s (`scripts/cinematics/boarding.gd`): desencostar, descer do capô, contornar o carro, abrir, entrar, fechar, dar a chave e sair. A viagem curta roda a 55%.
- Animação feita à mão com IK: a biblioteca CC0 da Quaternius no itch.io fica atrás de uma verificação contra robôs e não foi baixada.
- Luz: ACES, sombra fria contra sol laranja, luzes de set, folhas e poeira, vinheta, grão e faixas de cinema.

### Refinamentos escolhidos (29/12/2026)

- Partida com movimento mais natural: impulso antes de desencostar, mão no teto ao entrar, peso no banco (o carro cede) e olhares.
- Cena parada num ciclo de 34 s (`scripts/ui/menu_life.gd`): notícias no rádio (legenda e chiado), um limpa a faca, o outro abre o diário, falas curtas, olhos e um vulto na mata.
- Rostos: `shaders/hunter_skin.gdshader`, aplicado só nos vértices da cabeça.
- As falas são provisórias até o Alex revisar.

### Nomes, faca, passada e cenário (29/12/2026)

- Os irmãos: **Renato** (branco, ruivo, motorista) e **Anderson** (negro, carona).
- Partida: falas antes de entrar, closes (maçaneta, chave, pneu), rodas recortadas que giram (`scripts/car/car_wheels.gd`) e sons próprios (`tools/make_car_sounds.py`).
- Passada refeita: pés no chão, calcanhar e ponta, braços opostos às pernas.
- Faca de caça detalhada nas mãos do Anderson.
- Asfalto com poças e marcas de pneu, cascalho 3D, nuvens em camadas, névoa entre os pinheiros e réstias de sol.

