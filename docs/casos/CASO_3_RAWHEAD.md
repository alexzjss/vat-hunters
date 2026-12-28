# Caso 3 — O Cabeça-Crua (Rawhead no hospital alagado)

Implementado com as escolhas do Alex: **origem A, golpe final A, assinatura
A+B+C, objetivo A**. Substitui a Represa no lobby (o código dela continua no
repositório). Modelo 3D só depois dos três casos; até lá, a criatura usa um
substituto.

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

## Como ficou no jogo (números definidos na implementação, revisáveis)

- Cada caçador leva até 3 itens. Fusíveis: 4. Arma de choque: 3 cargas.
- Três etapas (ala oeste, ala leste, subsolo). A grade seguinte abre com as três
  provas e o quadro da ala ligado.
- Barulho: correndo alcança 30 m, andando 14 m, com **Ctrl** 3 m, tiro 45 m.
- Ele não entra em sala acesa. A recepção e a hidroterapia nunca acendem.
- Antes da primeira etapa só assusta. Depois, golpe de 30, com aviso de 0,6 s.
- Com alguém numa ala acesa, um fusível estala por 3 s e queima (a cada 45–75 s);
  para com o cabo já na água.
- Arma de choque paralisa 4,5 s a até 3 m; disparada dentro da água funda, fere
  quem atirou (15).
- Corrente: exige cabo na água e quadro do subsolo ligado. Quem estiver na água
  leva 60. Só mata com as nove provas.

## Verificação

Na pasta `game/`: `godot4 --headless --path . --script res://tests/hospital_smoke.gd`
(`-- --loss`, `-- --host`, `-- --join`).
