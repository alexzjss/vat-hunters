# Caso 2 — A Galeria Fechada (Wendigo)

Refeito com as escolhas do Alex. Primeira versão: origem A, golpe final A,
assinatura A+B+C, objetivo A. Refeitura: áreas A+C+D+E, ficha C (quatro
etapas), suspeito falso A, escolha final A, final A. Modelo 3D depois.

## Lore (respostas, para revisar)

Vale do Corvo, inverno. Elias Crane, capataz do turno B, ficou lacrado na
galeria 3 em 1978 e resistiu 61 dias. Três sumiram este ano:

| Noite | Quem | De onde | A que horas |
|---|---|---|---|
| Terça | Davi Lobo (guincho) | Torre de rádio | 1h40 |
| Quinta | Rosa Quintela (lavadeira) | Varal da vila | 4h15 |
| Domingo | Nora Sarmento (viva) | Cemitério | 19h30 |

Suspeito falso: **Tobias Remo**, o cozinheiro (facas, carne sem nota, bilhete
anônimo). A carne é contrabando da cidade.

Escolha final: o relatório diz que lacraram a **galeria 3**; um aviso de 1980
diz que a antiga 3 hoje é a **1**. Arrombar a errada derruba o teto, fere quem
está perto e traz a criatura. Nora está atrás da 1.

Os textos dos 25 documentos ficam em `game/scripts/cases/wendigo_story.gd`.

## Mapa

Maverick e acampamento no centro (com cozinha e armazém); vila dos operários a
leste; morro da torre a oeste; trilha, cabanas e cemitério ao norte; mina; e um
nível inferior alcançado pelo elevador. Mata fechada (pinheiros altos e baixos) e névoa separam as áreas; sem placas,
com sinais estranhos pendurados e rastros à beira das trilhas.
Pontos intermediários: galpão do lenhador, caminhão encalhado, capela em
ruínas, jirau de caça. Nove fogueiras.

## Como joga

- Sem marcador, contador ou aviso que conclua: `[E] Examinar`, grifo e Ficha.
- Cercas e tábuas abrem só quando a ficha da etapa confere.
- Nada acontece antes do primeiro documento. Na primeira noite ele só espreita;
  na segunda assusta sem ferir; da terceira em diante fere.
- Nora esfria longe do fogo (22 s) e para; fogo perto a recupera.
- Defesa de área: mirando nos próprios pés, a gasolina risca um anel (2 usos).
- O fogo só mata com a ficha fechada e Nora entregue (ou morta).
- O EMF reage só à criatura.

## Números revisáveis

Maleta com 7 itens (3 por caçador, 4 no solo). Golpe de 35, aviso de 0,55 s;
7 s entre golpes antes do elevador, 3,8 s depois, 2 s na escolta. Gasolina 5 usos,
2 sinalizadores, uma fogueira acesa no começo; ele apaga fogueira em 6,5 s. Ficha errada:
30 s de espera. Desabamento: 20 de dano.

## Verificação

Na pasta `game/`: `godot4 --headless --path . --script res://tests/wendigo_smoke.gd`
(`-- --loss` para derrota; em dupla, um processo com `-- --host` e outro com
`-- --join`).

## Falta

Playtest humano, modelos 3D (Wendigo e Nora usam substitutos), sons próprios,
medição de desempenho em Forward+ na mata densa.
