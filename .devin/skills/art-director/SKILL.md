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
