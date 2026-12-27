---
name: art-director
description: Dirige e verifica melhorias visuais do VAT Hunters no Godot, da paisagem e da névoa aos modelos e animações em primeira pessoa.
---

# Direção de arte — VAT Hunters

Use para revisar, pesquisar e implementar melhorias visuais. Mantenha o noroeste do Pacífico já aprovado: silhuetas de pinheiros altos, cinza-ardósia e carvão, solo úmido, madeira escura, janelas âmbar e feixes legíveis. Supernatural orienta os objetos dos caçadores; Twin Peaks, a fazenda isolada; Alan Wake, a leitura da luz na névoa. Extraia composição e contraste, não copie identidade, modelos ou gráficos de terceiros.

## Ciclo de revisão em jogo

1. **Capture a referência interna.** Registre enquadramentos reproduzíveis do carro/estrada, varanda e interior da fazenda, horizonte em pelo menos duas direções, túmulo com lanterna ligada/desligada e vista dos itens em repouso, troca e uso. Use a câmera em altura de jogo. Salve ângulo, posição, horário e renderizador; compare com o mesmo enquadramento.
2. **Critique com critérios observáveis.** Registre o problema e onde ele aparece: contraste frio/quente; silhueta reconhecível; profundidade entre bosque, serras e nuvens; dissipação da névoa por distância; relevo e vegetação assentada sem invadir a estrada; material com escala, normal e rugosidade coerentes; mãos, empunhadura, lente/cano e transições legíveis. Marque cada ponto como aprovado, falho ou não verificado. Peça escolha do usuário antes de mudar a direção aprovada.
3. **Pesquise por lacuna.** Busque referências fotográficas e técnicas do noroeste do Pacífico e consulte Poly Haven, Kenney, Quaternius, OpenGameArt, Godot Asset Library e repositórios oficiais de add-ons. Use [o catálogo local](../../../docs/GODOT_MODULES_AND_GUIDES.md) como ponto de partida, não limite. Prefira assets CC0 e código MIT; confirme a licença no arquivo ou página original, versão Godot, ativos incluídos, plataforma/renderizador, custo, escala e restrições. Não execute scripts externos nem importe binários ou arte sem revisão. Referência visual sem licença de redistribuição fica fora do repositório.
4. **Faça a menor intervenção visível.** Escolha uma lacuna, teste numa cena isolada e integre só o que melhorar o jogo. Preserve escala e pontos de interação, colisão e cooperação, mantenha fallbacks de runtime, documente origem/versão e preserve atribuições. Nos itens FPS, sincronize poses com eventos existentes e verifique clipping, empunhadura e retorno ao repouso.
5. **Recapture e compare.** Repita os enquadramentos, compare em OpenGL Compatibility e, quando disponível, em Forward+. Rode inicialização sem cache e os testes de coop para mudanças que possam afetar jogabilidade; resultado headless não prova qualidade visual. Se um critério falhar, volte ao passo 2 com a evidência. Termine quando o objetivo acordado passar ou quando houver um bloqueio de licença, desempenho, ferramenta ou decisão; reporte o bloqueio, as capturas e o próximo ajuste em vez de repetir sem critério.

## Iluminação, neblina e pós-processamento

- **Alan Wake — luz com origem identificável.** Use varanda, faróis e lanterna em tons quentes e luz fria filtrada pelas copas no cemitério. Feixes devem afinar na origem, dissipar nas bordas e terminar sem recorte duro em solo, lápides ou troncos. Use o cone translúcido como base comum; volumetria de Forward+ é complemento, não a única fonte do efeito.
- **Silent Hill — perda de informação com distância.** Separe névoa rasteira, um banco de altura intermediária e um horizonte cinza-ardósia. Uma silhueta próxima deve aparecer inteira, o poste seguinte deve perder contraste e as serras só devem aparecer em fragmentos. As pistas, a estrada próxima e o parceiro precisam continuar legíveis; evite uma lavagem uniforme da imagem.
- **Pós-processamento de terror:** sombras frias e dessaturadas, destaques âmbar preservados, granulação fina e vinheta suave. Reserve a aberração cromática periférica e a oscilação suave para uma aparição próxima; verifique o efeito desligado, próximo, distante e após banimento. Não filtre a interface nem use flashes de tela inteira.
- **Capturas de aceite:** compare o cemitério com feixes atravessando a mata e a estrada em direção aos postes e às serras. Confira opacidade, legibilidade do HUD e ausência de cortes nas duas renderizações, registrando GPU e renderizador.

## Superfícies, interiores e som

| Superfície | Metálico | Rugosidade |
| --- | ---: | ---: |
| Madeira envelhecida | 0,00 | 0,82–0,92 |
| Pedra com musgo | 0,00 | 0,78–0,90 |
| Barro úmido | 0,00 | 0,28–0,45 |
| Poças | 0,00 | 0,06–0,12 |
| Pintura do sedã | 0,20 | 0,28, verniz discreto |
| Aço gasto | 0,82 | 0,36–0,48 |

- Ajuste os mapas de rugosidade à faixa de cada superfície. Para Compatibility, prefira manchas sobrepostas à superfície e reflexo especular das luzes reais; o nó Decal e reflexos em espaço de tela não são o fallback.
- Concentre umidade nas bases, degraus e depressões. Guie a leitura com uma luz motivada por cômodo e reserve a mobília, teias e ferramentas para bordas e cantos, sem bloquear a pista ou a rota da dupla.
- Alterne a intensidade da varanda e do feixe da lanterna somente perto de uma manifestação; mantenha o comando da lanterna independente. Use drone discreto e escolha uma origem por rangido em intervalos irregulares.

### Referências de produção

- **Godot:** [materiais PBR](https://docs.godotengine.org/en/4.5/tutorials/3d/standard_material_3d.html), [decals e limites de renderizador](https://docs.godotengine.org/en/4.5/tutorials/3d/using_decals.html) e [áudio espacial](https://docs.godotengine.org/en/4.5/classes/class_audiostreamplayer3d.html) para implementar e validar em jogo.
- **IA:** [ComfyUI](https://github.com/comfyanonymous/ComfyUI) e [SDXL](https://huggingface.co/stabilityai/stable-diffusion-xl-base-1.0) são opções para estudos de paleta, composição e desgaste. Leia a licença do modelo/checkpoint e mantenha estudos fora do jogo até revisão.
- **Ponte:** use estudos de IA para escolher luz e enquadramento; reconstrua com assets licenciados e materiais PBR. Para variações 3D repetíveis, considere [Geometry Nodes no Blender](https://docs.blender.org/manual/en/latest/modeling/geometry_nodes/index.html) e confira escala, colisão e leitura no Godot.
