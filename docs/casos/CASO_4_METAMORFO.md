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
- **Caça por etapa:** 1ª anda entre os moradores, troca de cara e observa sem
  ferir; 2ª estuda, chama (voz) e isola; 3ª e original solto chegam por trás, só
  andando quando ninguém olha, e capturam. Encurralado, arranha.
- **Vulto:** quando observa, fica sem rosto; encarado no centro da visão, some e
  deixa a marca dos pés.
- **Reflexo:** se a geometria de espelho permite, a vidraça mostra a forma sem
  rosto, mesmo que ele esteja vestido (modelo 3D espelhado, atrás de vidro escuro).
- **Rastros:** pegadas de sapato que viram pé descalço quando ninguém olha, e pele
  largada onde ele troca. As duas podem ser registradas no diário com **E**.
- **Captura:** o caçador acorda amarrado na ala antiga e a criatura sai com o
  rosto dele. Na dupla, o preso bate na parede (**E**) e o parceiro desamarra
  (segurar **E**, 3 s). No solo, segurar **E** por 8 s, parando quando ele volta
  para conferir. Derrota: os dois sem ação, ou a segunda captura no solo.
- **O que o move:** não ser visto (foge de foto e de quem o encara) e ter uma
  vida (ronda o posto copiado e persegue quem o fotografa ou acha provas).
- **Golpe final:** com as nove provas, soltar o original, levá-lo até a cópia e
  usar a prata com ele a até 9 m e com visada. Sem ele, a cópia foge e troca de corpo.
- **Danos:** garra 25, lâmina no parceiro 30. Ferir inocente muda o final.

Os moradores são modelos do MakeHuman (CC0), gerados por `tools/gerar_moradores.py`
e animados por código (`creatures/townsfolk_rig.gd`). A forma verdadeira já usa
`metamorfo_sem_rosto.glb`, animado por código (`creatures/metamorfo_body.gd`).

## Verificação

`godot4 --headless --path game --script res://tests/town_smoke.gd` (solo; `-- --loss`
para derrota; `-- --host` e `-- --join` para dupla por ENet).
`res://tests/metamorfo_smoke.gd` cobre poses, vulto, rastros, reflexo, captura e
fuga (um processo) e o resgate em dupla (`-- --host` e `-- --join`).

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
