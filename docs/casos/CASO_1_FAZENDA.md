# Caso 1 — O Peão Sem Nome (Fazenda Vale Frio)

> A Fazenda antiga (`pilot_case.gd`, `ghost_ai.gd`, `salt_circle.gd`, `vale_frio.gd` e os testes
> dela) saiu do código com a chegada do mundo aberto. O caso atual está em
> [docs/secoes/C1_FAZENDA.md](../secoes/C1_FAZENDA.md) e em `game/scripts/cases/fazenda/`.

Pedido do Alex: pistas com lógica, espalhadas em formas diferentes, que entreguem
quem foi e o que aconteceu por análise, e perguntas mais importantes na ficha.
Texto e respostas escritos na implementação; **revisar jogando**. Tem spoiler.

## O que aconteceu

Tomé Arruda, peão e guarda-livros, descobriu que a safra saía pela metade no
livro do patrão. Silas Hargrove, fora da fazenda, mandou por telegrama resolver;
o capataz Rourke matou Tomé no celeiro às 3h07. Margaret Hargrove o enterrou
sem nome, a leste, onde o sino da capela alcança, e leva sempre-vivas.

## Como se chega

- **Quem:** três homens no alojamento. Elias embarcou no dia 10 (passagem); Bento
  escreve em dezembro (carta do ferrador). Sobra quem não saiu.
- **Rastro:** a meia-ferradura no salto esquerdo está na folha de pagamento e nas
  pegadas que a aparição deixa.
- **Mandante e executor:** o telegrama assinado Silas; o bilhete, o recibo e a
  caderneta do boticário apontam Rourke. O trem do patrão é o álibi que o tira
  da execução, não da ordem.
- **Cova:** data da semana do livro do coveiro e sempre-viva na lápide.

## Ficha

| Folha | Pergunta | Resposta |
| --- | --- | --- |
| Quem era? | Quem nunca saiu da fazenda | Tomé Arruda |
| | O que ele fazia aqui | guarda-livros |
| | O que marca o rastro dele | meia-ferradura |
| | Sinal pelo qual o reconheciam | sempre-viva |
| Como morreu? | O que ele descobriu | as sacas / o livro verdadeiro |
| | Quem mandou fazer | Silas Hargrove |
| | Quem fez | Rourke |
| | Onde | celeiro |
| | A que horas | 3h07 |
| Onde está? | Quem o enterrou | Margaret Hargrove |
| | O que ainda alcança onde ele está | o sino |
| | O que a pedra dele não tem | nome |

## Documentos

Nove provas principais (casarão, celeiro, cemitério), que seguem a ordem das
etapas, e dez papéis soltos (`EXTRAS` em `pilot_case.gd`): passagem, carta, conta
talhada na parede, telegrama, bilhete, caderneta do boticário, recado da
cozinheira, folha de missal e dois que não servem (lista do armazém e almanaque).
