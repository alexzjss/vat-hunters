# Instruções consolidadas para IAs — VAT Hunters

Este documento reúne todas as instruções permanentes do Alex, as decisões de
design e gosto, as diretrizes dos bots especialistas e os aprendizados
verificados em sessões anteriores. Qualquer IA que trabalhe neste repositório
deve ler este arquivo **antes** de começar, junto com o `AGENTS.md` da raiz.
Quando este documento divergir de uma instrução direta e atual do Alex, a
instrução atual vence.

**Para criar ou mudar um caso, leia também o [Guia de casos](GUIA_DE_CASOS.md).**

> **Reescrita em curso (30/12/2026):** o [plano mestre](PLANO_MUNDO_ABERTO.md) vence
> este documento onde divergirem: campanha, itens, EMF, ficha, dificuldade, IA e
> desempenho.

## 1. Regras do dono (Alex)

- **Decisões de design são do Alex.** Sempre que houver uma escolha de design —
  visual, gameplay, estrutura, narrativa, UI — apresente as opções como uma
  lista selecionável para o Alex escolher, com uma recomendação marcada. Não
  decida sozinho nem implemente uma direção sem a escolha dele.
- **Comunicação em português.** Toda a comunicação com o Alex e todo texto
  voltado ao jogador (UI, diário, tutoriais, mensagens) é em português
  brasileiro. Código, identificadores e comentários técnicos seguem o padrão
  já existente no repositório.
- **Modo Lite para subagentes.** Sessões de bots especialistas e subagentes
  rodam em modo Lite (`lite`).
- **Multiplayer online gratuito, sempre.** LAN por ENet + online por WebRTC
  P2P com signaling em Cloudflare Worker/Durable Objects (`signaling/`). Custo zero de
  servidores pagos — nunca proponha infraestrutura paga de relay, matchmaking
  ou hospedagem sem perguntar antes.
- **Nada é publicado sem aprovação.** Nenhum build público, release em loja,
  link externo ou post sai sem o "sim" explícito do Alex para aquele build.

## 2. Direção visual e de assets

- **Referência de tom:** terror sombrio semirrealista no noroeste do Pacífico,
  inspirado em *Supernatural* (linguagem visual de caçadores na estrada),
  *Alan Wake* (leitura do espaço pela lanterna e silhuetas na névoa) e
  *Twin Peaks* (interiores familiares e quentes contra a floresta hostil).
  Extrair composição e contraste; nunca copiar nomes, personagens, identidade
  gráfica ou modelos dessas obras.
- **Paleta:** noite azul-cinza fria e dessaturada (ardósia, carvão, névoa
  cinza-clara, verde profundo de pinheiro, marrom terroso úmido) com âmbar
  quente pontual em janelas, varanda e equipamentos. Sem chuva no piloto.
- **Barra de qualidade obrigatória:** todo modelo, textura e superfície
  (personagens, fantasma, mãos, armas, veículos, props, ambiente) deve ser o
  mais realista e detalhado possível — meshes realistas com PBR completo
  (albedo/normal/rugosidade), nunca primitivas low-poly lisas. Vegetação e
  cenário com volumetria (não cards planos sem profundidade).
- **Forward+ completo:** geometria procedural, PBR, scattering atmosférico,
  nuvens volumétricas, partículas GPU, ruído procedural, mapas de rugosidade,
  ambient occlusion, céu HDRI, sombras suaves, reflexo planar, subsurface
  scattering, luz volumétrica e color grading casado com as referências.
- **Cenário realista (escolha do Alex):** modelos e texturas CC0 do Poly Haven e
  arquitetura com relevo feita no Godot, um caso por vez, sem crédito Tripo. O
  hospital é o padrão (`scripts/cases/hospital_art.gd`); a Fazenda já segue
  (`scripts/farm_art.gd`); faltam os demais mapas.
- **Assets externos:** somente CC0 ou domínio público confirmado **na página
  original da licença** (Poly Haven, ambientCG, Kenney, OpenGameArt etc.).
  Todo asset externo entra em `game/assets/CREDITS.md` com fonte, autoria e
  licença. **Exceção aprovada:** fontes tipográficas sob SIL OFL, com o aviso
  de licença junto (`game/assets/fonts/`). Estudos de IA ficam fora do jogo até revisão.
- **Tripo Studio — regra de créditos:** créditos do Tripo são gastos
  **estritamente** em assets hero difíceis que não podem ser construídos ou
  substituídos localmente. **Zero créditos Tripo** para props de rotina,
  cenário ou itens simples. Rigging de personagens é feito de graça no
  Blender, não no auto-rig pago do Tripo. Assets hero aprovados: Hunter 1,
  Hunter 2, O Peão Sem Nome (ghost), Maverick V8 GT preto, Winchester 1200,
  além de EMF, barra de ferro, lanterna pesada, sal ritual, galão de gasolina
  e isqueiro anos 90.

## 3. Gameplay, modos e IA da entidade

- **Modos:** 1 jogador Solo e 2 jogadores Co-op. Ambos devem sempre funcionar.
- **Chegada e loadout:** os caçadores chegam no Maverick e começam de mãos
  vazias; cada jogador escolhe **3 itens** no porta-malas (loadout por jogador).
  No Caso 1 os itens ficam visíveis numa maleta aberta sobre a traseira:
  clique pega, clique no berço vazio devolve, **E** reabastece. O estoque é
  compartilhado (um item de cada): só quem pegou pode devolver.
- **Munição de sal limitada:** a espingarda de sal grosso tem munição escassa,
  reabastecida no porta-malas.
- **EMF e lanterna:** o leitor EMF reage só à aparição, nunca aponta pistas; a
  lanterna **pisca** perto de manifestações da entidade (flicker como sinal de
  ameaça). O frio indica a presença, separado do EMF.
- **Micro-pistas ambientais e dedução:** os casos se apoiam em pistas
  sutis que o jogador acha, lê, grifa e liga na **ficha do caso**; o jogo não
  conclui por ninguém. O confronto final deve fazer sentido à luz da história
  encontrada, nunca ser só um inimigo com mais vida.
- **Campanha VF-17** (Serraria, Represa e Motel saíram em 28/12/2026; os casos
  2 a 4 são os novos, detalhados em `docs/casos/`):
  1. **Fazenda (piloto)** — O Peão Sem Nome, fantasma vingativo.
  2. **Vale do Corvo** — Wendigo: gasolina, isqueiro, pistola sinalizadora e coquetel.
  3. **Hospital São Lázaro** — Cabeça-Crua: arma de choque, cabo e fusíveis.
  4. **Porto Amaro** — Metamorfo: lâmina de prata e câmera instantânea.
- **IA da entidade — stalking progressivo em todos os casos:** a entidade
  **primeiro espreita e assusta** (espiar de cantos, sombras, sustos, aparições
  breves) e só depois escala para dano. Essa progressão vale para todos os
  casos, não só o piloto. A agressividade aumenta conforme a investigação
  avança.

## 4. Animação e primeira pessoa

- **Braços/mãos reais do personagem:** as mãos em primeira pessoa usam os
  modelos reais do Tripo dos caçadores (mangas/jaqueta e pele correspondentes
  ao personagem jogado), não braços FPS genéricos separados.
- **Quirografia (chirality) correta:** mão esquerda e mão direita corretas em
  cada empunhadura — verificar sempre.
- **1 item ativo por vez:** apenas um equipamento ativo por vez; trocar de item
  guarda o anterior.
- **Zero clipping de empunhadura:** nenhum clipping entre mãos e itens;
  verificar repouso, troca e uso.
- **Transições cinematográficas entre casos:** viagem na estrada / Maverick
  como transição cinematográfica entre um caso e outro.

## 5. UI e interface

- **Tema de terror frio e sombrio**, com identidade de **"Dossiê de Campo
  Federal"** (papéis de arquivo, carimbos, documentos).
- **SEM hotbar fixa.** Nenhuma barra de slots fica na tela durante o jogo. A
  troca de equipamento é pela **roda radial** (segurar Q, apontar, soltar —
  `game/scripts/ui/item_wheel.gd`) ou pelas teclas numéricas. No Caso 1, as
  teclas 1–3 e a numeração da roda seguem a ordem de coleta na maleta. O Alex
  não quer cartões de itens no canto.
- **Direção da UI (escolha do Alex):** dossiê físico (pasta kraft, fichas,
  carimbos, máquina de escrever) e menu principal sobre uma **cena 3D viva** do
  Maverick na estrada (`game/scripts/ui/`).
- **Só o botão (escolha do Alex):** a ação aparece como a tecla desenhada embaixo
  no centro (apertar, segurar com anel, repetir), sem texto (`ui/key_prompt.gd`,
  que lê o `[E]` dos textos dos casos). Avisos que não são fala viram nota curta
  no canto; **legenda só para falas** (texto com “…”).
- **Prompts contextuais mínimos:** só a ação disponível no momento,
  sem poluir a tela.
- **Sem barra de HP:** dano é indicado por **vinheta vermelha progressiva**
  nas bordas da tela.
- **Diário de campo:** papel antigo envelhecido (antique paper), com pistas e
  deduções compartilhadas pela dupla.
- **Tutorial em português dentro do menu ESC**, que **não pausa** a sessão
  (o jogo continua rodando com o menu aberto).

## 6. Multiplayer e arquitetura técnica

- **ENet (LAN)** e **WebRTC P2P (online)** convivem: sala LAN por endereço,
  sala online por código de seis caracteres via Cloudflare Worker (`signaling/`).
- **Autoridade no host:** a IA da entidade e o estado do ritual são
  host-autoritative; não mude autoridade ou o contrato do ritual para resolver
  problemas de arte.
- **Headless-first:** a execução por terminal deve funcionar sem
  `game/.godot/`; use `preload()` para scripts/cenas e loaders em runtime com
  fallbacks para assets importados. Nunca versionar o cache do editor.
- Godot **4.5.1**, GDScript 4 tipado, APIs Godot 4 apenas — nunca sintaxe
  Godot 3. Binário em `~/bin/godot4`.

## 7. Verificação obrigatória

Antes de commitar, sempre:

1. `godot4 --headless --path game --quit` (boot headless), com e sem cache.
2. **Smoke test ENet co-op:** `godot4 --headless --path game --script
   res://tests/fazenda_night_smoke.gd -- --host` em um processo e `-- --join` em
   outro (o host primeiro); a derrota é `-- --perda`, em solo.
   **Nunca** coloque `pkill -f fazenda_night_smoke` no mesmo comando que inicia o
   teste — o pkill casa com a própria cmdline do shell e o mata.
3. **Smoke test Solo:** `res://tests/fazenda_day_smoke.gd` e `fazenda_night_smoke.gd -- --rito` rodam em um processo só.
4. **WebRTC:** verificar o handshake/código de sala quando mudar `signaling/`
   (`npm --prefix signaling run check`).
5. **Performance Forward+:** alvo **30 FPS no máximo de detalhe**, com opções
   para baixar, medido sem gravação de tela rodando. Mudanças de renderização: capturar
   antes/depois, comparar em OpenGL Compatibility **e** Forward+ quando houver
   GPU (screenshots precisam de `DISPLAY=:0`). Resultado headless não prova
   qualidade visual.
6. Relatar explicitamente o que **não** foi testado.

## 8. Release

- **Release automático de Windows `.exe`** via GitHub Actions ao mergear em
  `main`.
- Versões e builds são marcados por commit; nada vai a link público, loja ou
  post sem aprovação explícita do Alex.

## 9. Organização do trabalho (bots especialistas)

O Alex quer direção de jogo profissional com delegação a especialistas:

| Bot | Área |
| --- | --- |
| VAT Gameplay | mecânicas, multiplayer, estado do ritual |
| VAT Art | visual, assets, iluminação, materiais |
| VAT Animation | animações 1P/3P, rigs, transições |
| VAT Audio | som ambiente, equipamentos, entidade |
| VAT UI | HUD, diário, lobby, menus, overlays |
| VAT Playtest | testes, repros, frame rate, input |
| VAT Story | roteiro, casos, micro-pistas, diário |

Diretrizes dos especialistas (de `.devin/skills/art-director/` e sessões):

- **Revisão visual em ciclo:** capturar enquadramentos reproduzíveis antes de
  mudar, criticar com critérios observáveis, pesquisar por lacuna, fazer a
  menor intervenção visível, recapturar e comparar.
- **Luz com origem identificável** (Alan Wake); **perda de informação com
  distância** em camadas de névoa (Silent Hill); pós de terror com sombras
  frias e âmbar preservado, granulação fina e vinheta suave — sem flashes de
  tela inteira nem aberração cromática fora de aparição próxima.
- **Faixas de rugosidade por superfície** (ver tabela no skill art-director):
  madeira 0,82–0,92; barro úmido 0,28–0,45; poças 0,06–0,12; etc. Concentrar
  umidade em bases e depressões.
- **Áudio sem falas:** ambiente espacial, aparição, equipamentos e fogo;
  nenhum som essencial a uma pista sem equivalente no diário.
- **Bugs e triagem:** crashes, perda de progresso e lag primeiro; evidência de
  reprodução em cada defeito; três rodadas de correção sem sucesso → escalar
  ao Alex em vez de repetir sem critério.

## 10. Aprendizados verificados de sessões

- `vatGodot` é um projeto de luta antigo e **diferente** — não confundir com
  `alexzjss/vat-hunters`.
- Terreno visual, colisão, máscara de vegetação, marcadores e pontos de
  interação devem permanecer alinhados.
- Não alterar autoridade multiplayer nem o contrato do ritual para resolver
  problemas de arte.
- Clip animation GLB precisa de `AnimationMixer`/player ligado — um clip
  embutido sozinho não anima o personagem.
- Ao repassar arquivos entre sessões, usar anexos autorizados ou o
  repositório; URLs de anexo podem dar 401 em outra sessão.
