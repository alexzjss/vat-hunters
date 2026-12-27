# Créditos de assets

Todos os assets de terceiros nesta pasta foram publicados sob [CC0 1.0 Universal](https://creativecommons.org/publicdomain/zero/1.0/). O cenário combina esses assets com geometria, materiais e iluminação montados no Godot. Os modelos de itens em primeira pessoa são originais do projeto.

## Texturas PBR

Mapas 1K `Diffuse` (albedo), `nor_gl` (normal OpenGL) e `Rough` (rugosidade), baixados da [API do Poly Haven](https://polyhaven.com/our-api) ([licença](https://polyhaven.com/license)):

| Arquivos | Asset original | Autoria |
| --- | --- | --- |
| `textures/wood_*.jpg` | [Wood Planks Grey](https://polyhaven.com/a/wood_planks_grey) | Rob Tuytel |
| `textures/ground_*.jpg` | [Forest Ground 04](https://polyhaven.com/a/forest_ground_04) | Rob Tuytel, Rico Cilliers |
| `textures/stone_*.jpg` | [Rock Wall 13](https://polyhaven.com/a/rock_wall_13) | Amal Kumar |
| `textures/metal_*.jpg` | [Rusty Metal 04](https://polyhaven.com/a/rusty_metal_04) | Amal Kumar |
| `textures/roof_*.jpg` | [Roof Tiles 14](https://polyhaven.com/a/roof_tiles_14) | Rob Tuytel |
| `textures/bark_*.jpg` | [Bark Brown 02](https://polyhaven.com/a/bark_brown_02) | Rob Tuytel |
| `textures/brick_*.jpg` | [Brick Wall 04](https://polyhaven.com/a/brick_wall_04) | Dario Barresi, Dimitrios Savva, Rico Cilliers |
| `textures/granite_*.jpg` | [Dark Rock](https://polyhaven.com/a/dark_rock) | Amal Kumar |
| `textures/gravel_{albedo,normal}.jpg` | [Gravelly Sand](https://polyhaven.com/a/gravelly_sand) | Dario Barresi |

## Céu panorâmico

`textures/sky_overcast.hdr`: [Overcast Soil (Pure Sky)](https://polyhaven.com/a/overcast_soil_puresky), versão HDR equiretangular em 2K, de Sergej Majboroda (original) e Jarod Guest (edição do céu), via Poly Haven.

## Modelos 3D

GlTF com mapas 1K do [Poly Haven](https://polyhaven.com/license), reempacotados em GLB para manter malhas e texturas juntas.

| Arquivo em `models/` | Asset original | Autoria |
| --- | --- | --- |
| `pine_sapling_small.glb` | [Pine Sapling Small](https://polyhaven.com/a/pine_sapling_small) | Rob Tuytel, Rico Cilliers |
| `fern_02.glb` | [Fern 02](https://polyhaven.com/a/fern_02) | Rob Tuytel, Rico Cilliers |
| `dry_branches_medium_01.glb` | [Dry Branches Medium 01](https://polyhaven.com/a/dry_branches_medium_01) | Rico Cilliers |
| `rock_09.glb` | [Rock 09](https://polyhaven.com/a/rock_09) | Jenelle van Heerden |
| `wooden_crate_02.glb` | [Wooden Crate 02](https://polyhaven.com/a/wooden_crate_02) | James Ray Cock, Jurita Burger |
| `painted_wooden_chair_01.glb` | [Painted Wooden Chair 01](https://polyhaven.com/a/painted_wooden_chair_01) | Kuutti Siitonen |
| `wooden_table_02.glb` | [Wooden Table 02](https://polyhaven.com/a/wooden_table_02) | Serhii Khromov |
| `wine_barrel_01.glb` | [Wine Barrel 01](https://polyhaven.com/a/wine_barrel_01) | James Ray Cock |
| `wooden_lantern_01.glb` | [Wooden Lantern 01](https://polyhaven.com/a/wooden_lantern_01) | James Ray Cock |

## Efeitos sonoros

Os arquivos Ogg Vorbis de [Estrada Sem Sinal](audio/MANIFEST.json) são distribuídos sob CC0 1.0. O manifesto lista autoria, fonte, data e SHA-256 de cada arquivo. A trilha e os efeitos originais foram sintetizados para o VAT Hunters; os efeitos abaixo do OpenGameArt foram preservados ou remasterizados.

| Arquivo | Asset e arquivo original | Autoria |
| --- | --- | --- |
| `audio/music_exploration.ogg`, `music_chase.ogg`, `music_banish.ogg`, `radio_am.ogg` | Trilha de guitarra e gravação de rádio AM originais; percussão na perseguição e no banimento | VAT Hunters |
| `audio/power_hum.ogg`, `owl.ogg`, `car_tick.ogg` | Zumbido da rede elétrica, coruja e estalos do sedã sintetizados | VAT Hunters |
| `audio/shotgun.ogg`, `iron.ogg`, `emf.ogg`, `emf_whistle.ogg` | Efeitos originais de espingarda de sal, barra de ferro e leitor EMF | VAT Hunters |
| `audio/wind.ogg` | [wind whoosh loop](https://opengameart.org/content/wind-whoosh-loop), `wind woosh loop.ogg`, remasterizado em estéreo | SketchMan3 |
| `audio/creak.ogg` | [Various Sound Effects](https://opengameart.org/content/various-sound-effects), `floor_creak2.wav`, remasterizado | laleksic |
| `audio/step_1.ogg` a `step_3.ogg` | [Footsteps](https://opengameart.org/content/footsteps-0), `01-footstep.ogg` a `03-footstep.ogg`, normalizados | GboxMikeFozzy |
| `audio/ghost.ogg` | [Ghost Breath](https://opengameart.org/content/ghost-breath), `ghostbreath.flac`, remasterizado | qubodup |
| `audio/fire.ogg` | [Fire Crackling](https://opengameart.org/content/fire-crackling), `fire-1_0.ogg` | AntumDeluge |
| `audio/rain.ogg` | [Amb. Rain Loop 1](https://opengameart.org/content/amb-rain-loop-1), `amb_rain_loop_1.ogg` | Kresiek The Furry |

O áudio de chuva está incluído, mas não é carregado nem reproduzido no caso piloto, que usa neblina sem chuva.
O drone grave é sintetizado pelo jogo; não é um asset de terceiros.

## Add-ons

[OpenGrass](https://github.com/javimosch/opengrass/tree/b68e4cc9bc8465e8f5e96a14c892b2fa7aeeb094), de javimosch, sob MIT (licença incluída em `game/addons/open_grass/LICENSE`). A versão local usa referências explícitas aos scripts para clones sem cache e oculta grama fora dos limites da máscara fornecida pela fazenda.

[godot-4-FPS-arms](https://github.com/gdquest-demos/godot-4-FPS-arms/tree/c76bc362b488e71c375837226eebdb15f5e4e5b2), de GDQuest: inércia angular amortecida de `arms_view.gd` adaptada sob MIT (aviso em `game/assets/GDQUEST-FPS-ARMS-LICENSE.txt`). O esqueleto, malhas, materiais e poses do VAT Hunters são próprios; nenhum arquivo artístico CC BY-NC-SA da demonstração foi importado. Os equipamentos reutilizam as texturas CC0 de madeira e metal já creditadas acima.
