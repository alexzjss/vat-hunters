# C2 — Mina do Corvo (Wendigo)

Situação: **em perguntas.** Nada de código ainda. Etapas: cartões, roteiro e esboço, versão em
blocos, versão final; cada uma para na aprovação do Alex. *(proposta)* marca o que esta sessão
sugeriu e ele ainda não aprovou. Complementa o [plano mestre](../PLANO_MUNDO_ABERTO.md) e parte de
[CASO_2_WENDIGO.md](../casos/CASO_2_WENDIGO.md).

**Este arquivo entrega a história inteira.**

## 1. Já decidido fora daqui

- Lugar: serra nevada, centro (-330, -1510), raio 142 m, 2:41 de Restolho e 2:44 do Hospital.
  A mina carrega ao entrar.
- Fim em armadilha; modelo 3D mantido; 45 a 60 min; três noites; solo e dupla.
- Wendigo: fome com memória de gente, hesita como o homem que foi, pavor de fogo. Movimentos só
  dele: saltar entre copas, cair do galho, farejar calor, ficar de pé inteiro (uma vez por noite),
  arrastar pelo tornozelo, hesitar olhando as mãos, encolher do fogo, chamar com voz imitada.
- O caso não pode supor que é o segundo jogado. Ferramentas certas: EMF, câmera, gravador e
  termômetro. Ultravioleta, kit de amostras e armadilhas de vigília só como caminho extra.

## 2. Conflitos encontrados

| Tema | Conflito | Situação |
|---|---|---|
| VF-17 | Plano: sem trama solta | **Sai por completo** (Alex) |
| Nevasca que fecha a estrada | Plano: estrada livre; névoa à noite | A história não depende disso |
| Fogueiras o atraem (caso antigo) | B4: pavor de fogo, fareja calor | Resolvido: corpo atrai, chama espanta |
| "O que voltou também muda" | O Lobisomem (C6) tem velho e novo | Resolvido: só vira a segunda criatura se as noites falharem |

## 3. Decisões do Alex (31/12/2026)

| Tema | Decisão |
|---|---|
| História | **Nova, do zero.** Saem Elias Crane, a galeria lacrada, a VF-17 e o varal antigo. Ficam Nora viva na despensa e a imitação de vozes |
| Premissa | "O homem que voltou": quatro entraram na mina e um saiu 19 dias depois, corado e bem alimentado. A criatura é um dos que ele deixou |
| Época | Neste inverno, há semanas |
| Lugar | Acampamento de turma pequena: garimpo clandestino de prata. Chamar socorro seria entregar todos |
| O que ele esconde | Deixou dois vivos lá dentro e jurou que todos morreram; roubou o sorteio de quem seria comido; também está mudando |
| Criatura | O irmão mais velho de Nora. Prometeu tirá-la dali, comeu para ter força de cavar, ainda a protege e lhe leva carne |
| Regra | Muda quem come gente sabendo que é gente. Nora recusou: está fraca, mas humana |
| O que voltou | Gentil demais e com fome. Avança a cada falha; na 3ª noite há duas criaturas. Vencer cedo o salva |
| Moradores | Cinco: ele, o chefe, a cozinheira, quem cuida dos doentes, o mais novo. Cada um tem um pedaço e não contou |
| Nora de dia | Dada como morta; as pistas dizem que vive. Resgate só à noite, quando a criatura abre a passagem |
| Chamado | O mais novo, escondido, com outra voz por baixo pedindo socorro, sempre idêntica |
| Chegada | Mal recebidos, mas precisam da dupla |
| Já aconteceu | Um corpo no alto de um pinheiro, a seis metros |
| Atividades do dia | Rastrear na neve e nas copas; descer à mina até o bloqueio; reconstruir o sorteio; a conta da comida |

### A noite e as falhas

| Tema | Decisão |
|---|---|
| Armadilha | **Explodir a galeria com ele dentro.** Dinamite e combustível: só dinamite o enterra, e ele volta |
| Montagem | Três cargas nos escoramentos, fio e detonador de alavanca fora da galeria. Ele pode arrancar carga ou fio |
| Disparo | Ele hesita na entrada e olha as mãos; a isca o segura até passar das cargas. Cedo só o fere; tarde pega a isca |
| Iscas | Um caçador, a voz da Nora, o homem que voltou, carne do acampamento |
| Fogo e calor | Corpo quente e parado atrai; chama aberta espanta, e ele espera no limite da luz |
| Fraqueza falsa | Prata: a cabana com minério ficou intacta por causa do fogão aceso |
| Solo | Nora aciona o detonador. Com uma prova mostrada a ela, dispara na hora; sem nenhuma, hesita uns segundos. Sem Nora: pavio lento e corrida |
| Nora na dupla | Escolhe-se: ajuda como isca ou fica segura no Maverick |
| Captura | Arrasto pelo tornozelo até a despensa, ao lado da Nora; o parceiro segue os sulcos |
| Saída no solo | Nora solta e saem em silêncio. Sem ela, corta-se a corda num osso, com demora e ruído |
| Três atos | 1: mata e copas, só chama. 2: arrasta, e a passagem aberta leva à Nora. 3: cargas e galeria |
| Covil | Um de três na mina: casa de máquinas, estábulo das mulas, poço alagado |
| Dia muda noite | Covil certo: corda no respiradouro. Fraqueza certa: combustível na boca da mina. Moradores ajudam. O que voltou pode ser trancado |
| Vozes | Frase idêntica, sem vapor, vinda do alto; não responde a perguntas |
| 1ª falha | O chefe. Fica o caderno que mostra que parou a busca |
| 2ª falha | O que voltou come quem cuidava dele e foge para a mina |
| 3ª falha | Acampamento vazio, mesa fumegando; o chamado do mais novo se repete no rádio, com a voz da dupla por baixo |

### Quadro e item

| Tema | Decisão |
|---|---|
| Pergunta extra | Quem ainda está vivo? |
| Quem, como, por quê | A morte do colega no sorteio (palito marcado) |
| Pistas falsas | O chefe matou por prata; o que voltou é a criatura (estava à mesa quando levaram o do pinheiro); um urso, que também foi comido |
| Item liberado | Pistola sinalizadora |

## 4. Antes de escrever código *(técnico, informado pela sessão mestra)*

- Um caso novo entra na lista `CASES` de `main.gd`; o mundo da campanha é a constante `WORLD`, hoje
  `farm_world.gd`, montado pelo caso da Fazenda. **Combinar com a B2 e a C1** como dois casos
  convivem no mesmo mapa antes de construir.
