# Caso 2 — A Galeria Fechada (Wendigo)

Implementado com as escolhas do Alex: **origem A, golpe final A, assinatura
A+B+C, objetivo A**. Substitui a Serraria no lobby (o código dela continua no
repositório). Modelo 3D só depois dos três casos; até lá, a criatura e Nora usam
substitutos.

## Base comum

Vale do Corvo (nome provisório). Inverno, noite, neve. O consórcio VF-17 explora
uma mina de prata com um acampamento de operários. A estrada fecha com a neve.
Este ano sumiram três pessoas.

Mapa proposto, do carro para dentro:

1. Estrada bloqueada e Maverick (porta-malas).
2. Acampamento: refeitório, alojamento, enfermaria, escritório.
3. Trilha na mata com o varal de caça e a cabana do rádio.
4. Boca da mina, galerias e a câmara da despensa (confronto).

Ritmo: espreita (vozes, pegadas, vulto), depois caça (arrasta, apaga fogueiras),
depois confronto. Fogo afasta; só o golpe final mata. Solo e Co-op.

Itens: lanterna, EMF, espingarda de sal (só atrasa), sinalizador, isqueiro e
gasolina (existentes); pistola sinalizadora e coquetel incendiário (novos).

## 1. Origem

- **A (recomendada) — A galeria fechada.** Em 1978 um desabamento prende cinco
  mineiros. O consórcio manda lacrar a entrada para não parar a produção. O
  capataz Elias Crane sobrevive 61 dias comendo os outros. Toda nevasca forte,
  ele sai.
- **B — O cozinheiro.** Bloqueado pela neve, o cozinheiro alimenta o
  acampamento com os mortos sem contar. Os que sabiam ficaram calados.
- **C — O comprador.** O próprio homem do selo VF-17 fica preso na mina. Liga o
  caso à trama maior.

## 2. Golpe final

- **A (recomendada) — Encharcar e acender.** Gasolina nele, depois sinalizador.
  Em dupla, um atrai e o outro acende; sozinho, rastro de gasolina e isca.
- **B — Armadilha na galeria.** Preparar o local, atrair e incendiar.
- **C — Coração de gelo.** Derrubar com fogo até expor o coração e queimá-lo.

## 3. Assinatura (pode marcar mais de uma)

- **A (recomendada) — Imita vozes** das vítimas e do parceiro.
- **B — Sente calor:** fogueiras e sinalizadores o atraem de longe e o seguram.
- **C — Anda pelas copas:** só galhos, neve caindo e pegadas denunciam.

## 4. Objetivo da investigação

- **A (recomendada) — Há uma sobrevivente.** Achar Nora na despensa e tirá-la
  viva. Ela morrer não encerra o caso, mas muda o final.
- **B — O nome.** Juntar pistas sobre quem ele era; chamá-lo o paralisa.
- **C — Aguentar até o amanhecer** mantendo as fogueiras acesas.

## Pistas (para a combinação A/A/A/A)

| Etapa | Provas |
|---|---|
| Quem sumiu? | Lista do refeitório com três nomes riscados; diário da enfermeira (**chave**); rádio com a voz de um sumido |
| O que é? | Marcas de garra altas; ossos quebrados no varal; relatório de 1978 sobre o lacre (**chave**) |
| Onde come? | Mapa da mina; crachá de Elias Crane; casaco de Nora na boca da galeria (**chave**) |

## Como ficou no jogo (números definidos na implementação, revisáveis)

- A maleta tem 7 itens e cada caçador leva até 3. O isqueiro vem com a gasolina.
- Gasolina: 6 usos. Sinalizadores: 3. Pistola: 2 tiros. Coquetéis: 2.
- Encharcado dura 25 s. De perto (3,4 m) e na mira, encharca; senão vira poça
  no chão, e a criatura que pisar nela fica encharcada.
- Antes das nove provas o fogo só a expulsa por um tempo; depois, mata.
- Golpe: 30 de dano, com um aviso de 0,55 s. Dentro da luz do fogo não há golpe.
- Fogueiras: duas começam acesas; a criatura apaga a que protege alguém há 9 s.
- Nora aguenta um golpe; o segundo a mata.
- O diário não escreve conclusões, só os documentos e o objetivo da etapa.

## Caça: agarrão, arrasto e gaiola

Decisões do Alex:

- Ele espreita por cima, faz barulho, espera alguém se afastar, agarra e arrasta.
- Solo: no arrasto dá para se soltar com fogo; senão acorda preso na mina e
  escapa em silêncio enquanto ele ronda.
- Dupla: preso vivo numa gaiola na despensa, vendo e chamando o parceiro, até ser
  solto. Os dois levados é derrota.
- Ferir com fogo ou sal durante o arrasto faz ele largar e fugir.
- O arrastado olha em volta, grita, ataca com mira difícil e deixa sulcos.

Números definidos na implementação (`scripts/cases/wendigo_capture.gd`), revisáveis
e ainda não calibrados jogando:

- Só a partir da etapa 1 fechada e só na mata, da primeira porteira em diante
  (galerias inclusas; escolha do Alex). Nunca no acampamento, na luz do fogo ou
  dentro das cabanas.
- Isolado: parceiro a mais de 16 m por 6 s; no solo, 12 s fora da luz.
- Primeiro agarrão 20 s depois; intervalo de 75 s (110 s no solo).
- Aviso de 3,2 s (madeira estala, neve cai do galho) e bote de 0,9 s; a mira do
  bote trava 0,35 s antes de cair. Voltar ao fogo ou ao parceiro cancela.
- Arrasto a 2,2 m/s (ajustado pela dificuldade e pelo solo) até a despensa. Ele
  arromba as porteiras, que ficam abertas.
- Abrir a gaiola: 3 s segurando [E]. Forçar no solo: 6 s no total, com ele a mais
  de 8 m.
- Fuga solo: ele ouve corrida a 16 m, passo a 7 m, Ctrl a 2 m; vê a 6 m (11 m com
  lanterna). Flagrado: 25 de dano e volta à gaiola.
- Nas copas ele salta de tronco em tronco (arco baixo, parada curta agarrado) e o
  galho despeja neve. Para caçar, salta ao chão e pousa agachado; volta num salto
  até o tronco. O cinturão de pinheiros e a trilha fechada por cima deixam
  só o vulto à vista.
- Encarar o vulto na copa por 1,2 s o faz mudar de galho e deixar marca no chão.

## Verificação

Na pasta `game/`: `godot4 --headless --path . --script res://tests/wendigo_smoke.gd`
(`-- --loss` para derrota; em dupla, um processo com `-- --host` e outro com
`-- --join`; `--taken` nos dois para a derrota com os dois presos).

## Cenas de abertura e de final (decisões do Alex)

| Cena | Escolha |
|---|---|
| Abertura | "Voz no rádio": estrada na neve; o rádio capta um pedido de socorro que se repete idêntico; um vulto salta entre as copas e a neve cai no capô. Ensina que ele imita vozes. |
| Final | "Nora no banco": amanhece, Nora enrolada num cobertor no banco de trás, a mina fumega e ela cantarola o que um dos mortos cantava. Se não saiu viva, só o casaco vermelho no banco. |
| Formato | 1ª pessoa no Maverick, legendas, cerca de 20 s, pulável. |

A abertura toca ao chegar; o final, pelo botão "Voltar para a estrada" da tela de
vitória. Em dupla, os dois precisam segurar para pular
(`cinematics/wendigo_scenes.gd`). O carro fica parado no final, para a fumaça da
mina ficar à vista pelo para-brisa.

*(proposta)*, a revisar: as falas, o nome Davi na resposta da Nora, a melodia, a
aparência da Nora e o cobertor. Nora "sai viva" quando foi libertada antes do
fim da criatura.

