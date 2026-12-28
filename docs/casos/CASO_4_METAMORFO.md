# Caso 4 — Sem Rosto (Metamorfo)

Escolhas do Alex: origem **A** (nunca teve rosto), descoberta **A** (foto),
assinatura **A+B+C** (copia o parceiro, troca de corpo, vira a cidade), golpe
final **A** (prata na frente do original vivo). As opções ficam abaixo como registro.

## Como ficou no jogo

- **Porto Amaro:** posto, lanchonete, delegacia, motel com a ala antiga e casa de bombas.
- **Cinco moradores:** Dona Lurdes, Seu Baltazar, Nico, Delegada Moraes, Irene. A
  cada partida um é copiado; o original fica amarrado num quarto da ala antiga (ou
  na casa de bombas, no caso da Irene).
- **Três etapas de três provas:** lanchonete e posto; delegacia e beco; ala antiga.
  Cada etapa completa destranca a próxima porta.
- **Foto:** os olhos brancos só aparecem na instantânea (8 fotos, repõe no porta-malas).
- **Troca de corpo:** a partir da 2ª etapa, a cada 50–75 s, quando ninguém olha
  para a cópia nem para o próximo alvo.
- **Parceiro:** na dupla, a cada 45–70 s ele veste o outro caçador por 14 s, longe
  do parceiro verdadeiro, e chama a vítima com a voz dele. No solo, com o original
  solto, os dois trocam de lugar; é preciso fotografar de novo.
- **Cidade contra vocês:** três pontos de suspeita (flash num inocente vale 1,
  ferir um vale 2) trancam os prédios por 25 s e os moradores atacam (10 de dano).
- **Golpe final:** com as nove provas, soltar o original, levá-lo até a cópia e
  usar a prata com ele a até 9 m e com visada. Sem ele, a cópia foge e troca de corpo.
- **Danos:** garra 25, lâmina no parceiro 30. Ferir inocente muda o final.

Os moradores são bonecos provisórios até os modelos 3D.

## Verificação

`godot4 --headless --path game --script res://tests/town_smoke.gd` (solo; `-- --loss`
para derrota; `-- --host` e `-- --join` para dupla por ENet).

## Base comum

Porto Amaro (nome provisório). Noite de névoa, uma rua principal: lanchonete,
motel, posto, delegacia e a casa de bombas. Cinco moradores acordados; um deles
não é quem diz. Itens: lanterna, EMF e espingarda de sal (existentes); lâmina de
prata e câmera instantânea (novos).

## 1. Origem

- **A (recomendada) — O que nunca teve rosto.** Criado trancado no porão do
  motel, aprendeu a ser gente olhando hóspedes pela fresta. Saiu quando o motel
  fechou a ala antiga.
- **B — O retorno.** Um morador dado como morto há vinte anos voltou, e a cidade
  prefere não perguntar.
- **C — Produto do VF-17,** solto para testar se os caçadores atiram em gente.
  Liga o caso à trama maior.

## 2. Como descobrir quem é (pode marcar mais de uma)

- **A (recomendada) — Foto.** Na instantânea, os olhos dele saem em branco. Filme
  contado.
- **B — Perguntas.** Cada morador tem memórias; a cópia erra um detalhe que está
  nas provas.
- **C — Vestígios.** Pele largada onde ele trocou, e marcas que somem do original.

## 3. Assinatura (pode marcar mais de uma)

- **A (recomendada) — Copia o parceiro** (solo: copia o morador que acompanha).
- **B — Troca de corpo** quando ninguém está olhando.
- **C — Vira a cidade contra vocês:** acusa, chama ajuda, tranca portas.

## 4. Golpe final e objetivo

- **A (recomendada) — Achar o original vivo** e ferir o falso com a prata na
  frente dele. Ferir um inocente custa o final bom.
- **B — Encurralar** na casa de bombas, sem civis por perto, e usar a prata.
- **C — Três golpes,** um em cada forma que ele assume.
