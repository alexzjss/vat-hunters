# VAT Hunters — regras para agentes

- Use Godot **4.5.1**, GDScript 4 tipado e APIs Godot 4 (ex.: `Node3D`, `CharacterBody3D`, `@export`, `@rpc`). Não introduza sintaxe Godot 3.
- A execução pelo terminal deve funcionar sem `game/.godot/`. Use `preload()` para scripts/cenas fontes; para áudio, imagem e GLB importados, use os carregadores em runtime e mantenha os fallbacks de arquivo fonte. Não versione o cache do editor.
- Mantenha terreno visual, colisão, máscara de vegetação, marcadores e pontos de interação alinhados. Não mude autoridade multiplayer ou o contrato do ritual para resolver problemas de arte.
- Direção de arte: fazenda isolada no noroeste do Pacífico, inspirada em Supernatural / Twin Peaks / Alan Wake. Priorize silhuetas em camadas, névoa cinza-ardósia, terra úmida, materiais gastos, pinheiros escuros e âmbar pontual. Sem chuva no piloto. Antes de mudar uma decisão de design ou estética, leve as opções ao usuário.
- Antes de commitar, rode `godot4 --headless --path game --quit` com e sem cache e os [smoke tests ENet](README.md#verificação), vitória e derrota. Para mudanças em renderização, capture o antes/depois no Godot e confira a cena em OpenGL Compatibility; valide Forward+ quando houver GPU compatível. Relate o que não testou.
- Credite cada asset externo em `game/assets/CREDITS.md` e preserve os avisos de licença de add-ons vendorizados. Para pesquisa de módulos, consulte [o guia](docs/GODOT_MODULES_AND_GUIDES.md); para arte, siga [a skill de direção](.devin/skills/art-director/SKILL.md).
