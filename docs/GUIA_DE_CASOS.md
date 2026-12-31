# Guia de casos — padrão aprovado no piloto

Como construir ou converter um caso do VAT Hunters. O piloto (Fazenda Vale Frio)
é a implementação de referência; o Alex aprovou este padrão em dezembro de 2026.
Os casos 2–4 ainda não seguem tudo isto: ao mexer em um deles, converta para
este padrão. Decisões novas de design continuam sendo do Alex.

> **Reescrita em curso (30/12/2026):** o [plano mestre](PLANO_MUNDO_ABERTO.md) vence
> este guia. O grifo passa a ser opcional e o quadro substitui a ficha.

## 1. Investigação: o jogo não entrega nada

Decisões do Alex:

- **O caso não se resolve sozinho.** Juntar provas não fecha etapa nem abre
  porteira. Quem lê, analisa e liga os pontos é o jogador.
- **Quase nenhuma ajuda para procurar.** Sem marcador, contador, lista de
  lugares ou EMF apontando prova. Só o prompt `[E] Examinar` de perto.
- **Ler e grifar.** O documento abre grande, com cara de papel; o jogador grifa
  trechos, que ficam compartilhados com o parceiro.
- **Ficha do caso** (Quem, Como, Onde). As respostas saem dos trechos grifados.
  A etapa inteira precisa estar certa; o erro não aponta o campo e custa caro
  (susto e espera).

Ao escrever um caso:

- Nenhum texto do jogo conclui por ninguém: nem documento, nem aviso, nem
  diário. Avisos dizem só o que aconteceu no mundo.
- Cada resposta deve exigir cruzar ao menos dois documentos (apelido em um,
  sobrenome em outro; um objeto em um, o dono em outro).
- Coloque pistas falsas plausíveis para cada campo: outros nomes, lugares,
  horários e um suspeito convincente.
- Os termos certos precisam aparecer, curtos, em algum documento: a ficha só
  aceita trechos de até cinco palavras.
- A escolha final (no piloto, a cova) continua sendo do jogador e sai do
  cruzamento das provas; errar tem consequência. A opção certa não pode se
  denunciar pelo jeito de interagir (mesmo tempo, mesmo prompt).
- **Pendente:** o piloto ainda não tem objetos examináveis irrelevantes. Casos
  novos devem ter.

## 2. Tensão e clímax

- A ameaça **cresce por etapa**: nada antes da primeira prova; etapa 1
  espreita; etapa 2 embosca e assusta sem ferir; etapa 3 já fere, com
  intervalos longos.
- O clímax é **defender o ritual**: passos segurando o botão (apanhar ou soltar
  recomeça) e um período em que a entidade investe contra o ritual e pode
  desfazê-lo.
- Os jogadores precisam de uma defesa de área com custo (no piloto, o círculo de
  sal) e a reserva para concluir o ritual não pode ser gasta sem querer.
- Cada caso deve ter sua própria variação do cerco e usar o equipamento dele
  (sinalizador, gravador, UV e giz).
- Os tempos do piloto (cavar 4 s, salgar 3 s, acender 2 s, fogo 45 s, círculo
  12 s) são ponto de partida e **ainda não foram calibrados em partida**. O
  solo precisa ser conferido: uma pessoa defende sozinha.

### Encontros por sinais (decisões do Alex)

Direção aprovada para todos os casos, começando pela Fazenda:

- IA própria por criatura, com sentidos e necessidades.
- Ler sinais antecipa o ataque, vira prova da ficha e constrói atmosfera.
- O vulto aparece na periferia, some quando encarado e deixa marca.
- Pegadas e rastros surgem onde a criatura passa, mostram direção e somem.
- Todo sinal tem causa real; só a especialidade da criatura engana.

Peão Sem Nome (decisões do Alex):

- Sentidos: visão, audição (corrida e tiro) e lanterna; sal e ferro o afastam de leve.
- Necessidade: defende o casarão, o celeiro e a capela; a raiva cresce com as provas.
- Sinal que vira prova: a meia-ferradura no salto esquerdo (folha de pagamento) e,
  a partir da 2ª etapa, o rastro voltando ao celeiro.

Feito na Fazenda: o que está acima, a regra do vulto e o fim dos sons sem causa.
Falta: calibrar jogando, bafo no frio e portas e objetos mexidos. Os casos 2–4
ainda não têm nada disso.

## 3. Legibilidade e acabamento

- Texto em objeto do mundo **encaixa no objeto**: inscrição talhada que cabe na
  pedra, rótulo que acompanha a curva do pote. Nada de texto plano flutuando.
- Cada documento tem a letra e o papel de quem o escreveu (`HANDS` em
  `pilot_ui.gd`); anotações dos caçadores são datilografadas.
- Luz de preenchimento fraca por ambiente, igual para o que é prova e o que não
  é. Nunca uma luz só em cima da prova.
- O menu ESC ajusta brilho, mouse, tela cheia e tamanho do texto; telas novas
  precisam caber com o texto em 130%.
- O que fica tempo na tela precisa de efeito completo (o fogo do ritual era um
  bloco laranja enquanto durava um instante).

### Derrota

Uma cena só para todos os casos (decisão do Alex): o Maverick parado, os bancos
vazios e o rádio chamando sem resposta; o fundo é o do próprio caso. Dura 17 s,
pula-se segurando Espaço e termina na tela de resultado
(`cinematics/defeat.gd`). As falas do rádio são *(proposta)*. Um caso novo que
não estacione o carro no lugar padrão sobrescreve `_defeat_spot()`.

## 4. Onde está no código

> A Fazenda antiga (`pilot_case.gd`, `ghost_ai.gd`, `salt_circle.gd`, `vale_frio.gd` e os testes
> dela) saiu do código com a chegada do mundo aberto. O caso atual está em
> [docs/secoes/C1_FAZENDA.md](secoes/C1_FAZENDA.md) e em `game/scripts/cases/fazenda/`.

| Assunto | Arquivo |
| --- | --- |
| Documentos, estado, RPCs, fases e cerco | `game/scripts/pilot_case.gd` |
| Respostas certas da ficha | `game/scripts/case_sheet_rules.gd` |
| Tela da ficha | `game/scripts/ui/case_sheet.gd` |
| Grifo | `game/scripts/ui/marked_text.gd` |
| Leitor, papéis e menu | `game/scripts/pilot_ui.gd` |
| Fases da entidade | `game/scripts/ghost_ai.gd` |
| Pegadas da entidade | `game/scripts/spirit_tracks.gd` |
| Círculo de sal | `game/scripts/salt_circle.gd` |
| Fontes (com e sem cache) | `game/scripts/fonts.gd` |

O `game/scripts/cases/sheet_case.gd`, sobre o `hunt_case.gd`, traz documentos,
grifo e ficha (ganchos `documents`, `sheet_stages`, `stage_titles`). O Caso 5
(`remanso_case.gd`) é o exemplo que usa esses ganchos.

## 5. Verificação

Além do que o `AGENTS.md` pede:

- `tests/marks_smoke.gd` (dois processos): grifo e ficha compartilhados.
- `tests/climax_smoke.gd` (um processo): segurar, cerco e círculo.
- `tests/tracks_smoke.gd` (um processo): pegadas, marca ao sumir e encarar.
- `tests/sheet_solver.gd` resolve a ficha pelos mesmos caminhos do jogador; não
  escreva atalhos que pulem a regra.
- Capturas no Godot antes e depois de mudança visual. No OpenGL Compatibility o
  limite de luzes por objeto difere do Forward+.
- Conhecido: a checagem "O braço em repouso não saiu da pose de referência" do
  `pilot_smoke.gd` falha de vez em quando; causa não investigada.

## 6. Próximos pacotes aprovados

- **Campanha:** progresso salvo, quadro de evidências VF-17 entre casos e um 5º
  caso final com o consórcio.
- **Rejogabilidade:** provas e culpado sorteados, dificuldade e nota do dossiê.
- Ideias para co-op, ainda não decididas: voz ou rádio por proximidade e
  informação que só um dos dois percebe.
