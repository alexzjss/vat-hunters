# VAT Hunters — regras para agentes

- Use Godot **4.5.1**, GDScript 4 tipado e APIs Godot 4 (ex.: `Node3D`, `CharacterBody3D`, `@export`, `@rpc`). Não introduza sintaxe Godot 3.
- A execução pelo terminal deve funcionar sem `game/.godot/`. Use `preload()` para scripts/cenas fontes; para áudio, imagem e GLB importados, use os carregadores em runtime e mantenha os fallbacks de arquivo fonte. Não versione o cache do editor.
- Mantenha terreno visual, colisão, máscara de vegetação, marcadores e pontos de interação alinhados. Não mude autoridade multiplayer ou o contrato do ritual para resolver problemas de arte.
- Direção de arte: fazenda isolada no noroeste do Pacífico, inspirada em Supernatural / Twin Peaks / Alan Wake. Priorize silhuetas em camadas, névoa cinza-ardósia, terra úmida, materiais gastos, pinheiros escuros e âmbar pontual. Sem chuva no piloto. Antes de mudar uma decisão de design ou estética, leve as opções ao usuário.
- Antes de commitar, rode `godot4 --headless --path game --quit` com e sem cache e os [smoke tests ENet](README.md#verificação), vitória e derrota. Para mudanças em renderização, capture o antes/depois no Godot e confira a cena em OpenGL Compatibility; valide Forward+ quando houver GPU compatível. Relate o que não testou.
- Credite cada asset externo em `game/assets/CREDITS.md` e preserve os avisos de licença de add-ons vendorizados. Para pesquisa de módulos, consulte [o guia](docs/GODOT_MODULES_AND_GUIDES.md); para arte, siga [a skill de direção](.devin/skills/art-director/SKILL.md).

## Instruções consolidadas

**O jogo está sendo reescrito como mundo aberto.** Leia primeiro **[docs/PLANO_MUNDO_ABERTO.md](docs/PLANO_MUNDO_ABERTO.md)**: decisões do Alex, seções, dono de cada arquivo e contratos. Ele vence este arquivo e os outros documentos quando divergirem.

Antes de criar ou mudar um caso, leia **[docs/GUIA_DE_CASOS.md](docs/GUIA_DE_CASOS.md)**: o padrão de investigação, clímax e legibilidade aprovado no piloto.

Leia **[docs/AI_INSTRUCTIONS.md](docs/AI_INSTRUCTIONS.md)** antes de qualquer trabalho: lá estão todas as regras do Alex, decisões de design, diretrizes dos bots especialistas e aprendados verificados. Pontos essenciais:

- **Decisões de design são do Alex**: apresente opções selecionáveis com recomendação; nunca decida sozinho. Comunicação e texto ao jogador em **português**. Subagentes/bots em modo **Lite**.
- **Multiplayer grátis**: LAN ENet + WebRTC P2P via Cloudflare Worker/Durable Objects, zero servidores pagos. Modos Solo (1P) e Co-op (2P) sempre funcionando.
- **Visual**: terror sombrio semirrealista (Supernatural / Alan Wake / Twin Peaks), noite azul-cinza fria com âmbar pontual, PBR completo e realista em tudo — nunca low-poly liso. Vegetação/cenário volumétricos.
- **Assets**: somente CC0/domínio público confirmado na fonte, creditados em `game/assets/CREDITS.md`. **Tripo Studio só para assets hero difíceis — zero créditos em props/cenário de rotina**; rigging grátis no Blender.
- **Gameplay**: chegada de Maverick de mãos vazias, loadout de 3 itens/jogador no porta-malas (4 no solo), munição de sal limitada, lanterna que pisca com manifestação, micro-pistas que o jogador lê, grifa e liga na ficha do caso (o jogo não conclui por ninguém; os casos 2–4 ainda precisam ser convertidos). Campanha VF-17 de 4 casos: Fazenda, Wendigo (Vale do Corvo), Cabeça-Crua (Hospital São Lázaro) e Metamorfo (Porto Amaro). **Entidade stalking-first em todos os casos**: espreita e sustos antes de escalar para dano.
- **1P/animação**: braços/mãos reais dos modelos Tripo dos caçadores, chirality esquerda/direita correta, 1 item ativo por vez, zero clipping de empunhadura, transições cinematográficas de estrada/Maverick entre casos.
- **UI**: tema "Dossiê de Campo Federal", **sem hotbar de gameplay**, prompts contextuais mínimos, vinheta vermelha progressiva (sem barra de HP), diário em papel antigo, tutorial em português no menu ESC que não pausa.
- **Verificação**: boot headless, smokes ENet/Solo/WebRTC, meta de 30 FPS no máximo de detalhe. **Nunca** publique nada publicamente sem aprovação explícita do Alex. Release Windows `.exe` automático via GitHub Actions em `main`.
