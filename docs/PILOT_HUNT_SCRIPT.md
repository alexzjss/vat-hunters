# O Peão Sem Nome — roteiro da caçada piloto

## 1. Ficha

- **[adaptação] ID e local:** `case_01_peao_sem_nome` — **O Peão Sem Nome**,
  Fazenda Vale Frio, isolada no noroeste do Pacífico. Geada, neblina e frio;
  sem chuva.
- **[adaptação] O que se sabe na chegada:** outra fazenda isolada, outra
  noite de geada. O ponto de partida é o porta-malas; o casarão e o celeiro
  são os dois alvos da investigação. A dupla é anônima e não fala.
- **[adaptação] Pergunta dramática:** por que a mesma aparição volta com a
  geada, e o que os donos tentaram apagar?
- **[adaptação] Verdade escondida:** os donos falsificavam os livros da safra
  e do seguro. Um peão cujo nome não ficou registrado encontrou o livro
  verdadeiro. Numa noite de geada, os donos o mataram no celeiro e o enterraram
  sem nome no bosque, atrás do prédio. A cada geada, ele volta.
- **[existente] Criatura e fraqueza:** fantasma vingativo ligado aos ossos.
  Sal disparado e ferro só o dispersam. Expor os ossos, salgá-los e queimá-los
  encerra a assombração.
- **[adaptação] Revelação reservada à vitória:** o selo VF-17, anotado no
  registro do celeiro, reaparece em registros de outros três vales. É uma
  pista sobre quem comprava a safra, não prova de outro assassinato nem
  abertura jogável de um segundo caso.

## 2. Mapa e progressão

| Ponto | Marco, função e acesso |
| --- | --- |
| **[existente] `trunk`** | Carro e faróis na entrada. Chegada e reabastecimento individual pelo porta-malas, com `E`; aberto o caso inteiro. |
| **[adaptação] `house_clue`** | Diário na mesa do casarão. A rota pode começar aqui ou no celeiro; não exige a outra pista. |
| **[adaptação] `barn_clue`** | Livro na mesa do celeiro. Pode ser lido primeiro; aponta para o fundo do prédio. |
| **[existente] Bosque** | Visível e acessível antes de qualquer pista. Atrás do celeiro, a neblina e as árvores tiram o carro de vista. É possível passar pela cova sem poder abri-la. |
| **[adaptação] `grave`** | Lápide sem inscrição, no bosque atrás do celeiro. As duas pistas confirmam a cova, liberam a abertura e tornam a perseguição mais agressiva. Aqui acontece o ritual e o confronto final. |

- **[adaptação] Ritmo:** chegada e suprimentos em tom seco (1A); ordem livre
  para cruzar diário e registro, com indícios cada vez mais inquietantes (1B);
  ao confirmar a cova, o diário deixa a orientação inicial e passa à ameaça
  e ao ritual (1C).

## 3. Tabela de pistas

| ID e local/prop | Gatilho e slot | Evidência observada e entrada no diário | Inferência, relação e objetivo |
| --- | --- | --- | --- |
| **[adaptação] `house_clue` — diário na mesa do casarão** | Mirar de perto e apertar `E`; qualquer slot. | Casarão — diário: “O peão achou as contas verdadeiras. Os donos o mataram no celeiro, na geada. Toda geada ele volta.” Procure a cova sem nome no bosque atrás do celeiro. | A fraude deu motivo aos donos; as aparições acompanham a geada. O livro do celeiro confirma onde o corpo foi enterrado. Esta pista sozinha orienta a busca; as duas liberam a cova. |
| **[adaptação] `barn_clue` — livro na mesa do celeiro** | Mirar de perto e apertar `E`; qualquer slot. | Celeiro — registro: “Safra e seguro: lançamentos trocados. Enterrado sem nome no bosque atrás do celeiro. Selo do comprador: VF-17.” Procure a lápide sem inscrição. | A sepultura não tem nome e a direção está registrada. O diário do casarão liga o enterro ao peão e à fraude. Esta pista sozinha orienta a busca; as duas liberam a cova. Na vitória, o selo conecta o caso a outros vales. |

- **[existente] Recuperação:** os documentos ficam nas mesas, podem ser
  registrados novamente e não somem se a dupla se separar. Uma vez registrada,
  cada pista fica no diário compartilhado durante a sessão. O leitor ajuda a
  reencontrar os pontos, mas sua leitura não substitui nenhum documento.

## 4. Ficha da criatura

- **[adaptação] Sinal narrativo:** a geada marca a morte e o retorno. Quando a
  dupla confirma a cova, o diário registra: “Cova sem nome confirmada. Ele
  sabe. Exponham os ossos.”
- **[existente] Sinais e equipamento:** no leitor, o EMF sobe só perto de
  pontos investigáveis (**pista**) e a temperatura cai só perto da aparição
  manifestada (**ameaça**). A aparição tem som espacial; fontes de luz podem
  oscilar. Sal disparado ou ferro, com alcance e linha de mira, dispersam a
  aparição por 8 s. Ela retorna ao ponto inicial.
- **[existente] Transições:** sem alvo, a aparição ronda o ponto inicial. Ao
  notar um caçador em pé, aproxima-se devagar (mais devagar ainda dentro do
  facho de uma lanterna); a 5 m ou menos, dá um grito e persegue a toda
  velocidade, sem ligar para a luz. Se o perde, vasculha o último rastro por
  até 6 s. Com as duas pistas, o alcance sobe de 7 para 18 m e a velocidade de
  2,3 para 3 m/s. A lanterna acesa aumenta o alcance em 40% e atrai a
  aparição. A menos de 1,2 m, ela pode tirar 25 PV a cada 1,5 s.
- **[existente] Lanterna:** é um item da mão (`6` ou `F`); com o leitor, a
  arma ou o material do ritual em mãos, o caçador fica sem a luz dela.
- **[adaptação] Instruções dentro da ficção:** a cova confirmada manda expor
  os ossos; o frio que sobe da cova aponta para o sal; o frio que atravessa o
  sal aponta para o fogo. São instruções do diário, não falas do fantasma nem
  novos cronômetros.

## 5. Ritual

| Estado antes da ação | Ação junto à cova | Consumo e transição |
| --- | --- | --- |
| **[existente] Oculta, com as duas pistas** | Mirar na cova e apertar `E`, qualquer slot. | Nada; ossos expostos. |
| **[existente] Exposta** | Selecionar sal com `4` e apertar `E`. | Uma porção de sal do jogador; ossos salgados. |
| **[existente] Salgada** | Selecionar gasolina + isqueiro com `5` e apertar `E`. | Uma carga de gasolina do jogador; ossos queimados, aparição banida e vitória da dupla. |

- **[adaptação] Bloqueio:** antes das duas pistas, “Faltam provas. Investiguem
  o casarão e o celeiro.” Com slot incorreto ou sem estoque: “A ordem importa:
  sal, depois fogo. Se faltar material, voltem ao carro.”
- **[existente] Recuperação e ação paralela:** nenhuma etapa regride; qualquer
  caçador em pé pode continuar de onde o outro parou. Enquanto um faz o
  ritual, o outro pode dispersar a aparição, reabastecer no carro ou socorrer
  o parceiro. A derrota ocorre apenas quando ambos estão derrubados.
- **[adaptação] Desfechos:** “Fantasma banido. A geada cedeu.” e “O selo
  VF-17 aparece em registros de outros três vales.” aparecem na tela de
  vitória e no diário. Na derrota, ambos mostram “Os dois caçadores caíram.
  A geada não cedeu.”

## 6. Textos de HUD/diário/áudio

- **[adaptação] Voz narrativa:** anotações impessoais no **DIÁRIO DE CAMPO**.
  Os trechos entre aspas são documentos, não vozes. Não há falas, legendas
  de diálogo, rádio ou nomes para os caçadores.

| ID, canal e destinatário | Local, gatilho, prioridade e repetição | Texto |
| --- | --- | --- |
| **[adaptação] `briefing` — lobby, dupla** | Antes de entrar; fixo em cada visita ao lobby. | Caso piloto: O Peão Sem Nome • Fazenda Vale Frio / Outra fazenda isolada. Outra noite de geada. / Confiram o porta-malas antes da neblina. Comecem pelo casarão ou pelo celeiro. |
| **[adaptação] `arrival` — aviso, dupla** | Entrada da fazenda, uma vez por sessão; temporário, substituível por outro aviso. | Vale Frio. Outra noite de geada. Confiram o porta-malas. |
| **[adaptação] `field_open` — diário, dupla** | Aberto com `Tab` ou `J`; orientação persistente enquanto o caso está ativo e faltar pista. | Geada, de novo. Confiram o porta-malas. Investiguem o casarão e o celeiro. |
| **[adaptação] `supplies` — aviso, quem reabasteceu** | Porta-malas, a cada uso aceito; temporário. | Suprimentos conferidos. O porta-malas não fornece agasalho. |
| **[adaptação] `house_logged` / `barn_logged` — avisos, quem registrou** | Na mesa correspondente, a cada registro aceito; avisos temporários. As entradas completas da seção 3 ficam no diário da dupla. | Diário do casarão registrado. As contas não fecham. / Registro do celeiro arquivado. Alguém ficou sem nome. |
| **[adaptação] `grave_found` / `grave_exposed` / `grave_salted` — diário, dupla** | A segunda pista e cada etapa do ritual substituem a instrução anterior. As duas últimas também aparecem como aviso temporário para quem agiu. | Cova sem nome confirmada. Ele sabe. Exponham os ossos. / O frio sobe da cova. Salguem os ossos [4] + [E]. / O frio atravessa o sal. Queimem os ossos [5] + [E]. |
| **[adaptação] `deduction` — diário, dupla** | Com as duas pistas, enquanto o caso está ativo; acima da instrução do ritual. | Dedução: o frio da geada é o peão voltando; diário e registro levam à cova sem nome no bosque. O ritual é lá. |
| **[adaptação] `grave_locked` / `grave_wrong_action` — HUD, quem mira ou tenta** | Na cova; bloqueio contextual enquanto apontar, aviso temporário a cada tentativa recusada. | Faltam provas. Investiguem o casarão e o celeiro. / A ordem importa: sal, depois fogo. Se faltar material, voltem ao carro. |
| **[adaptação] `pause` — menu local** | A cada abertura com `Esc`; não pausa a partida nem a investigação do parceiro. | Registro em aberto. [Esc] para voltar à investigação. |
| **[adaptação] `win` / `loss` — resultado e diário, dupla** | Na conclusão; estado final, acima das instruções do ritual. Diário consultável no desfecho. | Ver textos exatos na seção 5. |

- **[existente] Áudio sem falas:** ambiente espacial da fazenda, aparição,
  equipamentos e fogo; bipes do medidor no aparelho local. A progressão
  dramática usa os sons existentes. Nenhum som necessário para entender uma
  pista fica sem equivalente no diário.

## 7. Aceitação em dupla

1. **[adaptação] Chegada:** ambas as instâncias mostram o mesmo nome do caso e
   local; cada uma abre o diário localmente. Não há pistas nem revelação do
   selo antes de coletar documentos.
2. **[existente] Investigação:** qualquer caçador em pé pode registrar qualquer
   pista; um pode fazer ambas, ou cada um registrar uma. A primeira funciona
   sozinha nos dois percursos. A outra instância recebe o mesmo registro;
   apenas quem interagiu recebe o aviso de coleta.
3. **[adaptação] Cova e erros:** tentar abrir a cova cedo mostra a orientação
   sem mudar o progresso. A segunda pista troca a orientação no diário da
   dupla. Exposição e sal atualizam a instrução; tentar queimar antes de
   salgar não avança o estado. O porta-malas continua disponível.
4. **[existente] Socorro:** com um caçador derrubado, o outro pode seguir o
   ritual ou reanimá-lo segurando `E` ao alcance e com linha livre. Ser
   derrubado ou reabastecer não apaga pistas nem etapas.
5. **[adaptação] Vitória:** concluído o ritual, os dois veem a confirmação do
   banimento e a conexão do selo VF-17 com outros três vales, na tela final e
   no diário.
6. **[adaptação] Derrota:** se ambos caírem, os dois veem o texto de derrota na
   tela final e no diário, sem o gancho da vitória. Ambos os desfechos permitem
   voltar ao lobby.
