# VAT Hunters — guia para o roteiro

## Premissa e tom

Dois caçadores chegam a lugares isolados para descobrir por que algo sobrenatural
continua ferindo pessoas. Cada caso começa como um mistério: a dupla encontra
indícios, reconstrói o que aconteceu e descobre uma fraqueza específica da criatura.
O confronto final deve fazer sentido à luz da história encontrada, não ser só uma
luta contra um inimigo com mais vida. O projeto se inspira no clima investigativo de
*Supernatural*, mas pede personagens, mitologia e diálogos originais.

O tom é semirrealista, sombrio e contido. No piloto, luz ambiente azul-cinza,
neblina pesada **sem chuva**, lanternas quentes, vento, rangidos e sussurros fazem
o local parecer habitado antes de qualquer aparição. Use silêncios, detalhes
domésticos deslocados e a reação dos caçadores como contraponto ao perigo. O
protótipo não estabelece nomes, biografias, vozes ou um arco narrativo para a
dupla; isso fica em aberto para o roteiro.

## Direção de Arte e Atmosfera

A referência é o noroeste do Pacífico em chave de mistério: estradas escuras,
bosques fechados e construções aparentemente habitadas longe da cidade. De
*Supernatural*, use a linguagem visual de caçadores na estrada; de *Twin Peaks*,
o contraste entre o calor de interiores familiares e a floresta inquietante;
de *Alan Wake*, a leitura do espaço pela lanterna e pelas silhuetas na névoa.
Não copie personagens, cenários específicos nem identidade gráfica dessas obras.

| Camada | Regra visual |
| --- | --- |
| Cor | Azul-ardósia, carvão e cinza-claro de névoa; verde profundo de pinheiro e marrom terroso úmido. O âmbar aparece pontualmente em janelas, varanda e equipamentos. |
| Luz | Luz ambiente fria e fraca. Faróis claros e levemente quentes, lanterna mais concentrada; o feixe recorta vegetação e revela partículas. A névoa encobre o fundo, não as pistas perto da mira. |
| Bosque | Pinheiros e abetos altos como massa de fundo; árvores nuas e galhos mortos recortam o céu. Samambaias, pedras e capim irregular quebram o chão, mantendo caminhos legíveis. |
| Construções | Madeira escura envelhecida, telhado inclinado de telhas, postes de varanda e um poste de energia com fios. Uma janela ou lâmpada quente deve puxar o olhar sem dissipar a escuridão. |
| Carro | Sedã clássico preto, linha comprida e cromados discretos. Os faróis dão referência espacial na bruma; as lanternas traseiras marcam o porta-malas. |
| Túmulo | Lápide e cruz gastas, cerca baixa, grama falhada e terra escura. O local deve parecer antigo e deixado para trás; a luz intensa só chega com o fogo ritual. |

Mantenha a mesma gramática nos casos futuros: materiais reconhecíveis, pouca
saturação, marcos locais contrastados e fundos que desaparecem na névoa. Reserve
luz e cor fortes para orientação, ameaça ou mudança de estado — não como
preenchimento constante.

## O que já é jogável

1. **Lobby.** Dois jogadores iniciam uma sala LAN por endereço ou uma sala online
   por código de seis caracteres. O caso começa ao conectar o segundo caçador.
2. **Chegada.** Em primeira pessoa, os caçadores começam na entrada da fazenda, perto
   do carro. A área é contínua e pode ser explorada em qualquer ordem; a fazenda é
   o mapa do piloto. O lobby também permite escolher o Caso 4, no Vale do Motel; não há campanha persistente ou mapa-múndi.
3. **Investigação em três etapas.** São nove provas, três por etapa: *Quem era?*
   (casarão, alojamento, poço), *Como morreu?* (celeiro, pátio de arrasto, oficina) e
   *Onde está?* (capela e cemitério). Uma etapa fecha quando a ficha
   dela confere, e abre a porteira seguinte. Nada
   aponta onde estão: o **EMF** e o **frio** reagem só à aparição. Com a mira
   sobre uma prova, `E` abre o documento na tela e o guarda no diário.
   - **Ficha do caso.** Cada campo (quem era: nome, função, sinal; como morreu:
     quem, onde, hora; onde está: quem enterrou) só aceita um trecho curto, de até
     cinco palavras, que a dupla tenha grifado. Os documentos trazem pistas
     falsas. Errar não diz qual campo, assusta quem conferiu e exige 30 s antes
     de outra tentativa. Regras em `game/scripts/case_sheet_rules.gd`.
   - **Papéis.** Cada documento usa a letra e o papel de quem o escreveu
     (`HANDS` em `pilot_ui.gd`); o menu ESC amplia o texto da interface até 130%.
4. **Diário compartilhado.** Guarda os documentos achados, os trechos que a
   dupla grifou e as três perguntas do caso. Não lista lugares, contadores nem conclusões. O texto completo da
   história está em [PROPOSTA_FAZENDA.md](PROPOSTA_FAZENDA.md).
5. **Defesa.** Quando a aparição se aproxima, os jogadores podem dispersá-la com
   um disparo de sal ou um golpe de ferro. Isso compra tempo, não resolve o caso.
   Se um caçador cair, o outro pode socorrê-lo.
6. **Fraqueza e ritual.** O cemitério tem seis covas: cruzem as datas das lápides,
   o diário de Margaret (a fila que o sino alcança) e a sempre-viva. A cova errada
   gasta o sal e provoca uma investida. Na certa, segurem o botão para cavar
   (4 s), salgar (3 s) e acender (2 s); apanhar ou soltar recomeça o passo.
   - **Cerco.** Os ossos queimam por 45 s. O fantasma vem em ondas até a cova:
     sal da espingarda e ferro o afastam por pouco tempo. Se alcançar o fogo, ele
     apaga; a gasolina volta a quem acendeu e o que já queimou fica, com 10 s de
     acréscimo.
   - **Círculo de sal.** Com o sal na mão, clique no chão: por 12 s a aparição não
     entra num raio de 2 m, e quem está dentro não é ferido. A maleta dá 3 cargas
     e a última fica reservada para os ossos.
7. **Desfecho.** A conclusão do ritual bane o fantasma; cair os dois encerra o caso
   em derrota. A tela de resultado oferece **Voltar ao lobby**. Sair pelo menu
   também encerra a sessão para a dupla. O progresso é da sessão, não uma
   campanha persistente.

### Controles e leitura da tela

| Controle | Ação |
| --- | --- |
| `W A S D` / mouse | Andar / olhar e mirar |
| `R` | Recarregar a espingarda (6 na arma, 6 no bolso) |
| `6` / `F` | Equipar a lanterna; `F` também liga ou desliga quando equipada |
| `1` | Equipar leitor EMF e termômetro |
| `2` + clique esquerdo | Equipar e disparar a espingarda de sal |
| `3` + clique esquerdo | Equipar e golpear com a barra de ferro |
| `4` + segurar `E` ou clique no túmulo | Salgar os ossos expostos |
| `4` + clique no chão | Riscar um círculo de sal |
| `5` + segurar `E` ou clique no túmulo | Acender depois do sal |
| `E` | Registrar pista, abrir a etapa dos ossos ou reabastecer no porta-malas |
| Segurar `E` perto de parceiro caído | Reanimar enquanto continuar ao alcance |
| `Tab` / `J` | Mostrar ou ocultar o diário |
| `Esc` | Abrir/recolher o menu (volumes, brilho, sensibilidade do mouse, tela cheia) e liberar/recapturar o mouse; não pausa a sessão |

A tela exibe os atalhos de equipamento, mira central, ação contextual e avisos
temporários. Uma vinheta vermelha indica dano; quando o parceiro cai, um
indicador aponta sua direção. No leitor, os LEDs verdes mostram o EMF e os azuis,
o frio. A lanterna ocupa o slot 6 e apaga ao trocar de equipamento. O diário
mostra as evidências e as instruções de sepultura conforme o progresso.

| Equipamento | Papel no caso |
| --- | --- |
| Lanterna | Visibilidade no escuro, só enquanto é o item em mãos; o outro jogador vê o estado do feixe. Atrai a aparição; o facho também a denuncia, e ela reage ao ser vista. |
| Leitor EMF + termômetro | EMF de 1 a 5 e temperatura de 2 °C a −8 °C, ambos ligados à aparição. Só o EMF gera bipes. |
| Espingarda de sal | Alcance de jogo de até 11 m; consome um cartucho por disparo aceito mesmo quando erra. Não substitui o sal do ritual. |
| Barra de ferro | Alcance de jogo de 2,4 m; não consome estoque. |
| Sal | Uma porção inicial; vai nos ossos expostos, não na aparição. |
| Gasolina + isqueiro | Uma carga inicial de gasolina; o isqueiro faz parte do slot, sem estoque separado. Conclui o ritual nos ossos salgados. |
| Porta-malas do carro | Repõe o inventário do jogador que interage para 6 cartuchos na arma e 6 no bolso, 3 cargas de sal e 1 gasolina, sem exigir retorno do parceiro. |


### Caso 4 — O Colecionador de Espelhos

No **Vale do Motel**, hóspedes desaparecem enquanto seus reflexos continuam nos quartos. A criatura é invisível no mundo, exceto quando fica sob luz UV; fora isso, sua posição só aparece como reflexo no espelho em que ela está ancorada. O host calcula os saltos entre cinco espelhos, o rastro UV, o estado corporal, os ataques, a prisão e o banimento, sincronizando tudo pela mesma camada RPC usada em LAN ENet e WebRTC.

A investigação registra três pistas: o livro da recepção, o recado do quarto 7 e a ordem de reparo no letreiro. O porta-malas libera a **Lanterna UV** no slot `7` e o **Giz de Círculo** no slot `8`. A lanterna revela temporariamente marcas violeta próximas aos espelhos e expõe a criatura; o giz fecha dezesseis trechos de um círculo no pátio. Quando o Colecionador entra ou já está dentro do círculo completo, ele fica preso e corporal. O banimento exige mirar nele com a UV acesa e usar `E`. A derrota continua sendo os dois caçadores caídos.

### Fantasma Vingativo: mapa, evidências e ritmo

| Região (sul → norte) | Locais e provas |
| --- | --- |
| Chegada | Estrada, ponte, placa e o Maverick com o porta-malas de suprimentos. |
| Etapa 1 — Quem era? | Casarão (folha de pagamento), alojamento (retrato recortado), poço e horta (carta de Tomé, prova-chave). |
| Porteira 1 | Abre quando a etapa 1 fecha. |
| Etapa 2 — Como morreu? | Celeiro (recibo VF-17), atrás dele (marcas de arrasto), estábulo e oficina (relógio parado às 3h07, prova-chave). |
| Porteira 2 | Abre quando a etapa 2 fecha. |
| Etapa 3 — Onde está? | Capela (livro do coveiro; diário de Margaret, prova-chave) e cemitério com seis covas. |

Os locais estão em `game/scripts/vale_frio.gd`. A Serraria continua usando a
planta antiga de `farm.gd` / `farm_terrain.gd`.

**Comportamento do fantasma.** O host calcula tudo (`game/scripts/ghost_ai.gd`).
A aparição passa a maior parte do tempo invisível, rondando quinas, vãos de porta
e a beira do bosque. Escondida, sussurra de tempos em tempos e ainda esfria o
ambiente (no máximo 6 °C no leitor). Ela só espia dessas coberturas e, entre os
caçadores em pé, prefere quem está com a lanterna acesa.

| Momento | O que acontece |
| --- | --- |
| Entrar numa região | Um vulto parado por alguns segundos (janela do casarão, alto do silo, entre as covas). |
| Achar uma prova-chave | Susto às costas de quem achou, sem dano. |
| Fechar uma etapa | Vulto além da porteira que abriu. |
| Ficha errada | Susto às costas de quem conferiu, sem dano. |
| Cova errada | Investida com dano e perda de sal. |
| Investigação, após a 1ª prova | Etapa 1 espreita; etapa 2 embosca e assusta; etapa 3 já fere, com intervalos longos. |
| Ritual na cova certa | A aparição caça de verdade: embosca, investe e causa dano. |
| Fogo aceso | Ondas em linha reta até a cova. |

Toda investida começa com um grito. Antes do golpe a aparição arma o bote; a
menos de 1,2 m, e sem parede no caminho, ele tira 25 PV e a aparição some. Sal ou ferro precisam atingir a mira e ter linha livre; dispersam a
aparição por 8 s, e ela volta escondida. Não há possessão nem diálogo.

### Cooperação e autoridade

- **Dois caçadores, sem classes fixas.** Ambos têm o mesmo kit. A autoria do
  roteiro pode estimular divisão de tarefas sem exigir papéis exclusivos.
- **Derrubado e revive.** A dupla começa com 100 PV cada. A 0 PV não se anda ou
  usa equipamento. O parceiro em pé precisa ficar a até 2,3 m, com linha livre,
  e segurar `E` por 2,5 s. O reanimado retorna com 50 PV. Se ambos caírem, não há
  alguém para reanimar: derrota.
- **Estado comum.** Pistas, etapas do túmulo, PV, inventário e resultado são
  validados pelo host e sincronizados; confirmar ou alterar o diário não é um
  objetivo individual. Os efeitos de disparo/golpe decorrem da ação aceita no
  host. Posição, mira e lanterna do parceiro se atualizam durante a partida.
- **Transporte.** ENet local/LAN usa UDP 24680. WebRTC nativo oferece conexão P2P
  pela internet; o Cloudflare Worker/Durable Objects troca apenas dados de negociação e
  códigos de sala, não hospeda a simulação. Sem relay TURN, NATs/firewalls
  restritivos podem impedir conexão. Isso não é um estado narrativo.

## Formato recomendado para novos casos

O piloto é codificado em GDScript, **não há um importador de roteiro**. Use o
formato abaixo como contrato entre roteiro e implementação, marcando cada
elemento como existente, adaptação ou novo recurso:

1. **Ficha:** ID estável, título, lugar, premissa inicial, verdade escondida,
   pergunta dramática, criatura e fraqueza. Separe o que os caçadores sabem ao
   chegar do que o público só deve descobrir no desfecho.
2. **Mapa e progressão:** ponto de chegada, suprimentos, marcos reconhecíveis,
   rotas alternativas, posições de investigação e localização do confronto.
   Dê IDs aos pontos interativos. Indique pré-condições e o que continua
   acessível sem uma pista específica.
3. **Tabela de pistas:** ID; local/prop; gatilho e slot exigido (se houver);
   evidência observada; entrada curta do diário; inferência esperada; pistas
   relacionadas; objetivo desbloqueado. Para evidência indispensável, inclua
   mecanismo confiável para encontrá-la novamente ou uma segunda fonte.
4. **Ficha da criatura:** sinais recorrentes; o que reage a equipamento;
   transições entre inatividade, perseguição, golpe, dispersão e retorno;
   como a investigação aumenta a pressão; resistência temporária vs.
   fraqueza definitiva. Dê uma pista narrativa para cada etapa obrigatória.
   Habilidades ou estados que o piloto não oferece precisam de implementação.
5. **Ritual:** liste a sequência como estados (ex.: `oculto → exposto → salgado →
   queimado`), locais, estoque consumido, mensagens por ação incorreta,
   condições de vitória/derrota e o que o parceiro pode fazer em paralelo.
   Evite um bloqueio sem recuperação caso alguém volte ao carro, fique
   derrubado ou interaja em ordem diferente.
6. **Diálogos e áudio:** para cada fala, dê ID, falante, destinatário, local,
   gatilho, prioridade, condição de repetição e texto de legenda. Distinga
   aviso de HUD, fala narrativa e som 3D diegético. Se uma pista pode ser
   perdida por distância ou interrupção, registre o conteúdo necessário no
   diário compartilhado.
7. **Aceitação em dupla:** quem pode coletar cada pista, como o outro recebe a
   atualização, se a ordem pode variar, como o caso reage com um derrubado e
   se ambos chegam ao mesmo desfecho. Inclua caminhos de vitória e derrota.

> A Fazenda antiga (`pilot_case.gd`, `ghost_ai.gd`, `salt_circle.gd`, `vale_frio.gd` e os testes
> dela) saiu do código com a chegada do mundo aberto. O caso atual está em
> [docs/secoes/C1_FAZENDA.md](secoes/C1_FAZENDA.md) e em `game/scripts/cases/fazenda/`.

| Área de implementação | Onde consultar |
| --- | --- |
| Lobby, conexão e retorno | `game/scripts/main.gd`, `game/scripts/network/network_manager.gd` |
| Mapa e posições das interações | `game/scripts/vale_frio.gd`, `farm.gd`, `farm_detail.gd` |
| Ações, pistas, diário, fantasma, revive e desfecho | `game/scripts/pilot_case.gd`: `PROOFS`, `targets`, `_handle_action`, `_update_ghost`, `_apply_state`, `_update_hud` |
| Movimento, câmera e modelos dos itens | `game/scripts/hunter.gd`, `equipment_view.gd` |
| Signaling WebRTC | `signaling/src/index.js` |
| Teste automatizado de dupla | `game/tests/pilot_smoke.gd` |
