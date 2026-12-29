# Caso 3 — O Cabeça-Crua (Rawhead no hospital alagado)

Implementado com as escolhas do Alex: **origem A, golpe final A, assinatura
A+B+C, objetivo A**. Substitui a Represa no lobby (o código dela continua no
repositório). Modelo 3D do Tripo com poses feitas em código (`rawhead_body.gd`).

## Base comum

Hospital São Lázaro (nome provisório). Noite, névoa, o térreo com água no
tornozelo e o subsolo com água na cintura. Sem chuva: a água vem de uma comporta
e de canos rompidos. Itens: lanterna, EMF e espingarda de sal (existentes);
arma de choque, cabo de força e fusíveis (novos).

## 1. Origem

- **A (recomendada) — A história da ala infantil.** Nos anos 60 as enfermeiras
  calavam as crianças com o "Cabeça-Crua que mora no porão". Tantas crianças
  acreditaram que algo passou a morar lá. Reabriram a ala este ano.
- **B — O poço.** O hospital foi erguido sobre um poço antigo; a enchente o
  destampou.
- **C — Amostra do VF-17.** O consórcio guardava a criatura no subsolo. Liga o
  caso à trama maior.

## 2. Golpe final

- **A (recomendada) — Armadilha na água.** Atraí-lo para uma sala alagada e ligar
  o gerador com o cabo solto dentro. Quem ficar na água leva o choque junto.
- **B — Arma de choque.** Um tiro só, de perto, com ele molhado.
- **C — As duas:** a armadilha enfraquece, a arma finaliza.

## 3. Assinatura (pode marcar mais de uma)

- **A (recomendada) — Caça pelo som na água.** Correr faz barulho e o chama;
  andar devagar quase não.
- **B — Só ataca no escuro.** Sala com energia é refúgio; ele queima fusíveis.
- **C — Some debaixo d'água** e embosca; só as ondulações o denunciam.

## 4. Objetivo da investigação

- **A (recomendada) — Religar o hospital,** ala por ala, enquanto descobre o que
  ele é. A energia ligada é a arma do final.
- **B — Achar um menino sumido** e carregá-lo para fora, de mãos ocupadas.
- **C — Recuperar os prontuários** antes que a água os destrua (contra o tempo).

## Encontros por sinais (escolhas do Alex)

- **Caça:** ouve a água, fareja as pegadas molhadas e tocaia no ralo. Parado,
  ninguém existe para ele, mesmo encostado.
- **Captura:** afoga onde pegou. Etapa 1 só espreita e assusta; etapa 2 agarra e
  solta sozinho; etapa 3 afoga até cair.
- **Resgate:** arma de choque ou a luz da sala acesa. Sozinho, apertar E até
  agarrar um cano (com dano).
- **O que move:** calar quem faz barulho (a ameaça da enfermeira).
- **Chão seco:** estrados fora d'água, silenciosos, onde os pés molhados marcam.
- **Ficha:** três folhas com grifo, como no piloto.

## Como ficou no jogo (números definidos na implementação, revisáveis)

- Cada caçador leva até 3 itens. Fusíveis: 4. Arma de choque: 3 cargas.
- Três etapas (ala oeste, ala leste, subsolo). A grade seguinte abre com a folha
  da etapa conferida e o quadro da ala ligado. Folha errada: 30 s de espera e ele
  ouve.
- Barulho na água: correndo alcança 30 m, andando 14 m, com **Ctrl** 3 m, tiro
  45 m. No estrado só correr faz barulho (14 m).
- Raiva: sobe com o barulho ouvido e cai em 45 s de silêncio. Deixa-o mais rápido
  e faz os fusíveis queimarem antes. Calmo por 30 s, ele volta à banheira.
- Sinais: "shhh" quando ouve, marolas no caminho, bolhas no ralo da tocaia,
  pegadas pequenas no estrado, vulto na periferia que some quando encarado e deixa
  mão na parede ou lodo na água. O EMF só reage a ele.
- Afogamento: aviso de 0,6 s e depois 12 de dano por segundo (vale a
  dificuldade). Na etapa 2 dura 2 s. Sozinho: 10 apertos de E, 10 de dano.
- Arma de choque paralisa 4,5 s a até 3 m (preso, não precisa mirar); dentro da
  água funda, fere quem atirou (15). O sal não faz soltar.
- Ele não entra em sala acesa. A recepção e a hidroterapia nunca acendem.
- Corrente: exige cabo na água e quadro do subsolo ligado. Quem estiver na água
  leva 60. Só mata com as três folhas conferidas.

## Documentos e respostas (revisar)

| Folha | Campo | Resposta | De onde sai |
| --- | --- | --- | --- |
| Quem sumiu? | Quem sumiu primeiro | J. Couto | livro de ponto (capacetes) + prancheta + fita |
| | Onde acharam o rastro | sala das banheiras | fita do vigia |
| | A que horas | 2h40 | fita do vigia |
| O que é isso? | Quem o inventou | Dalva Nogueira | diário (“D.”) + prontuários |
| | Que nome ganhou | Cabeça-Crua | desenhos (o diário não diz o nome) |
| | O que o atiça | barulho | diário |
| Onde ele dorme? | Onde se deita | banheira do fundo | avental + armário |
| | O que chega nele | corrente | manual do gerador |
| | O que não pode haver | alguém dentro da água | manual do gerador |

Irrelevantes: cardápio, cartaz de vacinação e escala de limpeza. As pegadas dele
viram um documento opcional.

## Verificação

Na pasta `game/`: `godot4 --headless --path . --script res://tests/hospital_smoke.gd`
(`-- --loss`, `-- --host`, `-- --join`) e `res://tests/rawhead_smoke.gd` (sem
argumentos, ou `-- --host` / `-- --join`).
