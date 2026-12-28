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

## Etapa 2: todos os casos, solo e multijogador (feita)

- O solo abre qualquer caso.
- Equilíbrio do solo (`scripts/cases/solo_rules.gd`): um segundo fôlego, criatura a 85%
  e 40% mais intervalo entre golpes, 4 itens no caso 1 (os outros já dão o kit inteiro)
  e, no caso 2, o mesmo caçador pode segurar a luz e agir.
- Vale o progresso do host; ao vencer, os dois salvam o caso.
- Caso novo é uma ficha em `scripts/cases/case_catalog.gd`; o menu a mostra sozinho.
- Progresso em `user://progress.cfg`: resolvido, melhor tempo e menos quedas.

## Etapa 3: rádio PX e mapa rodoviário

- Multijogador conecta por um rádio PX no painel: o código é a frequência.
- Depois, a mesma tela do solo: mapa rodoviário velho com fotos dos casos.
- Liberação em sequência, com barbante animado, carimbo de resolvido, recortes e
  rabiscos de casos já feitos e silhuetas dos fechados.
- Texto sem spoiler; cada caso define o seu formato: manchete com lugar, bilhete do
  informante ou recado de rádio.
- Dificuldades (investigação, caçada, pesadelo), avaliação ao fim do caso e sorteio
  por partida.

## Etapa 4: partida e chegada

- Ao confirmar o caso, o menu some, o Maverick acelera e passa por uma placa com o
  nome do caso. Corte: volta ao mapa, a rota se desenha e a câmera mergulha no pino.
- Segurar para pular (no co-op, os dois).
- Chegada em primeira pessoa, cinemática fixa: mãos no volante, primeira visão do
  local e um mau presságio.
- Dois irmãos de estrada. O Alex grava as falas; até lá, só legendas.
- No co-op, o host dirige. No solo, o irmão fica no carro e fala por walkie-talkie.

## Depois

- Retorno ao amanhecer após vencer, Garagem e Diário de caçador.
