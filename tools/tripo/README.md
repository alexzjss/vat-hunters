# Conector da Tripo

Gera os modelos 3D das criaturas pela [API v3 da Tripo](https://developers.tripo3d.ai/en/docs).
Precisa só de Python 3.10 ou mais novo. Rode os comandos na raiz do repositório
(no Windows, `python` no lugar de `python3`).

## 1. Colocar o token

Crie a chave em <https://developers.tripo3d.ai/en/keys> (a API tem cobrança em
créditos; confira o saldo com o comando abaixo). Depois escolha um jeito:

- **Arquivo (no seu PC):** crie `tools/tripo/.token` num editor de texto e cole só
  a chave. O git já ignora esse arquivo.
- **Variável:** defina `TRIPO_API_KEY`.
- **Nuvem (Claude Code):** salve a chave como segredo de rede do host
  `openapi.tripo3d.ai` (cabeçalho `Authorization: Bearer`) e defina
  `TRIPO_API_KEY=ficticio`. O proxy põe a chave verdadeira.

Não cole a chave em chat, commit ou issue.

## 2. Usar

```bash
python3 tools/tripo/tripo.py listar                      # offline
python3 tools/tripo/tripo.py saldo                       # testa o token, não gasta
python3 tools/tripo/tripo.py gerar wendigo               # simula e mostra o custo
python3 tools/tripo/tripo.py gerar wendigo --confirmar   # GASTA créditos
python3 tools/tripo/tripo.py status wendigo --esperar
python3 tools/tripo/tripo.py baixar wendigo              # game/assets/models/creatures/
```

Com imagem de referência (o prompt não é usado):
`gerar wendigo --imagem ref.png`. `--textura standard|detailed|extreme` muda o
custo (40, 50 ou 60 créditos). `--repetir` paga uma nova geração do mesmo modelo.

Baixe logo: a Tripo guarda os arquivos por cerca de 7 dias. O `task_id` fica em
`tools/tripo/tarefas.json` (local, fora do git).

## 3. Depois de baixar

- Credite o modelo e o `task_id` em `game/assets/CREDITS.md`.
- Faça o rig no Blender (o auto-rig pago não é usado). Para reaproveitar o
  `character_animator.gd`, os ossos precisam do prefixo `mixamorig_`.
- O modelo ainda **não entra no jogo sozinho**: trocar o substituto em
  `game/scripts/creatures/` é uma tarefa à parte. Origem nos pés, frente em -Z,
  altura em `altura_m` no `modelos.json`.

## Orçamento

`face_limit` de 50 a 80 mil triângulos (os caçadores atuais têm cerca de 100 mil),
uma criatura por caso, com textura PBR. A meta de 60 FPS numa T4 só se confirma
medindo com o modelo no jogo.

## Rede

`openapi.tripo3d.ai` (API e upload) e `cdn.tripo3d.ai` (download, conforme os
exemplos da documentação). Se o download vier de outro host, o erro mostra qual é.

## Testes

```bash
python3 -m unittest discover -s tools/tripo
```
