# VAT Hunters

Protótipo cooperativo para **dois caçadores**, em primeira pessoa, feito em Godot 4.5 (Windows/Linux, renderizador Forward+). No caso piloto **Fantasma Vingativo**, vocês investigam a morte de um peão em novembro de 1978, numa fazenda isolada, em três etapas (**Quem era?**, **Como morreu?**, **Onde está?**). Vocês grifam trechos dos documentos e preenchem a **ficha do caso**; cada etapa que confere abre uma porteira. No fim, cruzem as provas para escolher a cova certa entre seis, cavem, salguem e queimem os ossos, e defendam o fogo até o fim. O mapa rodoviário traz ainda o Caso 2, **A Galeria Fechada** (Wendigo, Vale do Corvo), o Caso 3, **O Cabeça-Crua** (Hospital São Lázaro), e o Caso 4, **Sem Rosto** (Metamorfo, Porto Amaro), detalhados em [docs/casos](docs/casos/). Se um caçador cair, o parceiro ainda pode reanimá-lo; o caso só é perdido quando ambos caem.

A fazenda combina modelos do Godot com modelos e materiais PBR CC0, neblina pesada sem chuva, áudio espacial, luz ambiente fria e lanternas quentes. Veja [os créditos](game/assets/CREDITS.md) e o [guia de jogo e roteiro](docs/GAME_OVERVIEW.md). Não há download adicional de assets para jogar em LAN.

## Jogar solo

No menu, escolha **Jogar solo**: abre o mapa rodoviário dos casos. Escolha a foto do caso e a dificuldade (**Investigação**, **Caçada** ou **Pesadelo**) e clique em **Começar caçada**. Quem caça sozinho tem um **segundo fôlego** que o levanta uma única vez (menos no Pesadelo), a criatura se move um pouco mais devagar e bate com intervalos maiores, e dá para levar **4 itens** da maleta. A cada partida mudam o lugar das pistas, o ponto de partida da aparição e os suprimentos. Ao vencer, o caso ganha uma nota (S, A, B ou C) e o carimbo no mapa.

A vitória fica salva em cada computador da sala, e o quadro marca o caso como resolvido.

## Rodar e testar em duas janelas

1. Abra `game/project.godot` no Godot 4.5 ou mais recente e pressione **F5** para rodar o projeto. Pelo terminal, use `godot --path game` (ou `godot4`). Abra duas instâncias separadas para o teste.
2. Na primeira, abra **Multijogador** > **Rede local e avançado** e clique em **Hospedar na LAN**. Na segunda, deixe `127.0.0.1` e clique em **Entrar na LAN**. Com a dupla conectada, o anfitrião escolhe o caso no mapa e dá a partida.
3. Em dois PCs na mesma rede, use o IP local do host e permita a porta UDP **24680** no firewall do host.

| Controle | Ação |
| --- | --- |
| WASD + mouse | Mover/olhar |
| Segurar Shift | Correr |
| R | Recarregar a espingarda com os cartuchos do bolso |
| 6 / F | Equipar a lanterna; F também liga ou desliga quando equipada |
| 1 | Leitor: EMF 1–5 e temperatura reagem à aparição; não apontam provas |
| Segurar Ctrl (Caso 3) | Andar sem fazer barulho na água |
| 2 / 3 + clique esquerdo | Dispersar temporariamente com a espingarda de sal / barra de ferro |
| Segurar E ou clique na cova | Cavar; com 4 na mão salgar; com 5 acender |
| 4 + clique esquerdo no chão (piloto) | Riscar um círculo de sal que a aparição não cruza |
| Segurar Q + mouse | Roda de equipamento: aponte o item e solte para empunhar |
| Clique esquerdo na maleta (Caso 1) | Pegar o item sob a mira; no berço vazio, devolver |
| 1 / 2 / 3 (Caso 1) | Equipar os itens na ordem em que foram pegos (substitui as teclas por tipo acima) |
| E | Investigar, reabastecer na maleta ou expor os ossos |
| Segurar E perto do parceiro caído | Reanimar |
| Clique ou arraste no documento aberto | Grifar ou apagar trechos (os dois veem) |
| Aba **Ficha** do diário | Escolher um campo, preencher com um trecho grifado e conferir |
| ESC → Imagem e controle | Brilho, mouse, tamanho do texto e tela cheia |
| Tab / J | Diário das pistas compartilhadas; clique no título para reabrir um documento |
| Esc | Menu para liberar o cursor ou voltar ao lobby |

Os caçadores chegam de mãos vazias no Maverick: cliquem nos itens da maleta aberta no porta-malas — no máximo **3 itens por caçador**, equipados pela roda (Q) ou pelas teclas 1 a 3, na ordem de coleta. A maleta tem um só de cada: o que um pega some para o outro — então a dupla precisa dividir leitor, armas e materiais do ritual. Os cartuchos de sal de rocha são contados numa reserva compartilhada do porta-malas; cada caçador leva 6 na arma e 6 no bolso (**[R]** recarrega); reabasteçam lá quando acabarem. Nada aponta onde estão as provas: examinem o lugar, leiam cada documento e façam as ligações vocês mesmos. A cova certa muda a cada caso, e nem todo sussurro é ouvido pelos dois; abrir a cova errada gasta o sal e atrai o fantasma. Fora dos momentos marcados (entrar numa região, achar uma prova-chave, fechar uma etapa), de uma ficha errada e do ritual, a assombração cresce com a investigação: depois da primeira prova ele espreita, na segunda etapa assusta e na terceira já pode ferir.

## Jogar pela internet (WebRTC P2P)

O lobby já vem preenchido com o Worker oficial: `https://vat-hunters-signaling.alexzjs.workers.dev`. Jogadores não precisam de conta Cloudflare nem de configuração adicional do serviço.

**Configuração opcional para quem quer hospedar o próprio serviço:**

1. Com Node.js 22+ e uma conta Cloudflare no plano **Workers Free**, entre em `signaling/` e execute `npm install` e `npx wrangler login`.
2. Não há banco para criar: o `wrangler.toml` declara o Durable Object das salas (SQLite, incluído no plano gratuito) e o deploy o cria.
3. Rode `npm run deploy` e anote a URL HTTPS `https://….workers.dev`.

**Montagem do jogo para distribuir:** baixe [`godot-extension-webrtc_native.zip`](https://github.com/godotengine/webrtc-native/releases) e extraia `addons/webrtc_native/` dentro de `game/`. Reabra o projeto no editor para detectar a extensão antes de rodar ou exportar. Nas builds distribuídas com a extensão, **os jogadores não instalam nada além do jogo**. LAN não depende do plugin.

Os dois caçadores mantêm a URL padrão no lobby ou informam a mesma URL alternativa. Em **Multijogador**, um clica em **Abrir frequência** no rádio PX e passa os seis caracteres; o outro os digita e clica em **Sintonizar**. O anfitrião então escolhe a campanha no mapa. Compartilhe o código só com o parceiro: ele dá acesso à oferta P2P da sala. O Worker guarda os dados da sala, incluindo SDP e candidatos ICE (que podem conter endereços de rede), por até uma hora; o tráfego do jogo segue entre os dois PCs.

**Limites do modo gratuito:** não há servidor de jogo ou relay TURN. STUN permite conexão direta em muitas redes, mas NAT restritivo, CGNAT ou firewall podem impedi-la; nesse caso, tentem outra rede ou LAN quando estiverem na mesma rede. O plano gratuito tem teto de requisições e de armazenamento em Durable Objects: não é serviço ilimitado.

## Verificação

- Projeto: `godot --headless --path game --quit`.
- Clímax (segurar, cerco ao fogo e círculo de sal) com `res://tests/climax_smoke.gd`, em um processo.
- Grifo compartilhado em dois processos, com `res://tests/marks_smoke.gd` no lugar de `pilot_smoke.gd`.
- Worker: `npm --prefix signaling run check` (sintaxe e testes sem conta Cloudflare).
- Coop em dois processos (execute o primeiro comando e depois o segundo em outro terminal):
  ```sh
  godot --headless --path game --script res://tests/pilot_smoke.gd -- --host
  godot --headless --path game --script res://tests/pilot_smoke.gd
  ```
  Passe `--loss` para os dois processos depois do `--` para verificar a derrota.
- Lugares sorteados das pistas: `godot --headless --path game --script res://tests/clue_spots_smoke.gd`.
- IA das criaturas: 40 noites simuladas com `res://tests/ai_night_smoke.gd` (um processo) e captura e resgate em rede com `res://tests/ai_duo_smoke.gd` (`-- --host` e `-- --join`).
- Campanha (o jogo que o menu abre). Os testes dos casos antigos ligam `campaign_mode = false` no `main.gd`; o jogador não chega mais a eles.
  - Regras e ciclo no terreno de teste, em um processo: `godot --headless --path game --fixed-fps 60 --script res://tests/campaign_smoke.gd`.
  - No Vale de Alkor com a Fazenda, pelo menu: `res://tests/campaign_alkor_smoke.gd` (em dupla, sem `--fixed-fps`, `-- --host` e depois `-- --join`).
  - Dupla por ENet: `res://tests/campaign_duo_smoke.gd`, com `-- --host` e depois `-- --join`.
  - Volta pela internet com o mesmo código: `res://tests/campaign_rejoin_smoke.gd` (precisa da extensão WebRTC e do Worker; ver o cabeçalho).
- Menu (placas, objetos 3D no carro, teclado): `godot --headless --path game --script res://tests/menu_smoke.gd`.
- Partida, chegada e volta animadas (solo; em dupla, `-- --host` e depois `-- --guest`): `godot --headless --path game --script res://tests/cinematics_smoke.gd`.
- Investigação nova: regras com `res://tests/investigation_smoke.gd`, mouse e teclado com `res://tests/investigation_input_smoke.gd` e o mini caso em solo com `res://tests/investigation_duo_smoke.gd` (em dupla, `-- --host` e depois `-- --join`). Para abrir o mini caso: `godot --path game res://scenes/training_case.tscn`.
- Cada caso no solo (derrota, segundo fôlego e vitória): `godot --headless --path game --script res://tests/solo_cases_smoke.gd`.
- Solo do piloto (um processo, sem rede):
  ```sh
  godot --headless --path game --script res://tests/solo_smoke.gd
  ```
  Passe `--loss` depois do `--` para verificar a derrota solo sem segundo fôlego.
- Caso 4 em dois processos (execute o primeiro comando e depois o segundo em outro terminal):
  ```sh
  godot --headless --path game --script res://tests/case4_smoke.gd -- --host
  godot --headless --path game --script res://tests/case4_smoke.gd
  ```
  Passe `--loss` para os dois processos depois do `--` para verificar a derrota. O smoke do piloto também aceita `--online <worker>` e `--code <código>` quando a extensão WebRTC está instalada.

- Caso 2 (O Espreitador da Névoa), mesma sequência com `res://tests/sawmill_smoke.gd` no lugar de `pilot_smoke.gd`, também com `--loss` opcional.
- Caso 3 (A Sombra do Silêncio), mesma sequência com `res://tests/dam_smoke.gd` no lugar de `pilot_smoke.gd`, também com `--loss` opcional.

## Builds para Windows e Linux

O workflow **Desktop builds** gera ZIPs x86-64 com jogo, pacote de recursos e extensão WebRTC. Baixe o ZIP na página de Releases e extraia todos os arquivos juntos antes de abrir o executável. Builds de pull request só verificam a exportação, sem arquivo para baixar. Cada push na `main` publica o ZIP do Windows (com o `.exe`) em uma release `build-<número>` na página [Releases](https://github.com/alexzjss/vat-hunters/releases). Tags `v*` anexam os ZIPs de Windows e Linux à release da tag. Nos mesmos casos, a pasta do Windows é enviada ao itch.io (`alexjsz/vat-hunters`, canal `windows`) com o secret `BUTLER_API_KEY`; quem instala pelo [app do itch](https://itch.io/app) recebe as atualizações por ele.