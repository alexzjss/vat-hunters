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

## Verificação

Na pasta `game/`: `godot4 --headless --path . --script res://tests/wendigo_smoke.gd`
(`-- --loss` para derrota; em dupla, um processo com `-- --host` e outro com
`-- --join`).
