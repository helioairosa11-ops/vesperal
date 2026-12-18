# Vesperal: A Última Chama — Documento Mestre (versão Godot)

> Documento de transferência para o próximo assistente de desenvolvimento.
> Estado descrito: commit `7c4d30c` da branch `main` de `github.com/helioairosa11-ops/vesperal` (18/12/2026).
> Lê este documento, depois `REMAINING_TASKS.md` e `NEXT_ASSISTANT.md`, **antes** de mexer em qualquer ficheiro.

---

## 0. Em duas linhas

Metroidvania 2D de fantasia sombria, em pixel art, ao estilo **Blasphemous / Hollow Knight / Dark Souls**: o Desperto acorda numa fossa de cinza com uma pequena chama no peito e atravessa uma cidade morta até ao trono do Rei Aldric para recuperar as seis brasas da Última Chama.

O jogo nasceu como **jogo web em JavaScript** (raiz do repositório: `index.html`, `js/`, `css/`, `assets/`). Está a ser **portado e melhorado em Godot 4.7** (pasta `godot/`), e **a versão Godot é agora a versão principal**: é a que se desenvolve, se testa e se vai publicar no PC (Steam/itch.io).

Dono do projeto: Hélio (créditos do jogo: "Um jogo de Lourence Manuel"). Fala português de Angola/Portugal.

---

## 1. Conceito e visão

- **Género:** metroidvania 2D de ação, combate exigente (esquiva, parry, guarda, postura), exploração de um mapa único e interligado, chefes como ponto alto.
- **Referências declaradas pelo dono:** Blasphemous (ambiente barroco e penitente, pixel art), Hollow Knight (fundos vivos, animação fluida, mapa), Dark Souls / Elden Ring (movesets por arma, parry, névoa à porta do chefe, "a cinza perde-se ao morrer").
- **Tom:** fantasia sombria, católica-barroca, melancólica. Cidade em crepúsculo eterno há mil anos, mortos que não dormem, uma rainha que ardeu.
- **Plataformas alvo:** PC (Windows, Steam e itch.io; no itch.io só a versão PC) é o principal. Também há Web (GitHub Pages) e Android (versão web antiga, via Capacitor). Comando (gamepad) previsto e já parcialmente suportado.
- **Ambição do dono:** um jogo completo de PC, "ao nível de um jogo comercial": menu de opções completo de PC, fundos vivos que se mexem, cada inimigo com algo único e fluido, animação desenhada para cada golpe.

---

## 2. História e lore

### Abertura (texto da intro, `intro_1..5`)
> Há mil anos que Vesperal não vê a manhã.
> A rainha Seraphine ardeu para que a Última Chama não se apagasse. Mas o Lume partiu-se em seis brasas, e as brasas fugiram para quem ela amava.
> Desde então os mortos não dormem. Andam pelas ruas sem saber porquê, e a cidade apodrece à espera de um sol que não vem.
> No fundo da fossa de cinza, por baixo da cidade, algo pequeno e quente volta a arder.
> Acorda.

### O mundo
- **Vesperal**: um reino em crepúsculo eterno. A rainha **Seraphine** ardia para manter acesa a **Última Chama**. Enquanto ardia, os mortos dormiam.
- Numa noite sem lua, o **Lume** partiu-se em **seis brasas**. Cada brasa fugiu para alguém que Seraphine amava, e essas pessoas tornaram-se os guardiões/chefes que não descansam nem deixam descansar.
- **O Desperto** (a protagonista, encapuzada de vermelho, com máscara branca e uma brasa no peito) acorda na fossa de cinza. Não tem nome nem memória.

### As seis brasas (quem as guarda)
1. **Sir Caedmon, o Escudo da Rainha**: cavaleiro que jurou guardar a brasa até ao último sopro.
2. **Mestra Hilde, a Ferreira**: ensinou Seraphine a segurar um martelo.
3. **Ama Elowen**: a ama que cantava a Ione para dormir e "nunca soube deixar ninguém crescer".
4. **Corvin, o Menestrel**: tocava a Seraphine uma canção proibida.
5. **Bispo Ozias**: ensinou a rainha a ler. "Quem nos ensina a ler é quem mais nos mente". A sua brasa é fria.
6. **Rei Aldric**: o pai de Ione, viúvo de Seraphine, que "nunca soube largar nada". É o chefe final.

### Personagens principais (NPC)
- **Ione**: filha cega de Seraphine e Aldric. Vive no Santuário da Última Chama e pede-te as seis brasas. Comenta cada brasa que lhe trazes. Na cena final vem ao trono e a escolha fica nas mãos do jogador.
- **Hrolf**: ferreiro. Tempera a Lâmina do Desperto (`GameState.blade`) e remenda o cálice.
- **Maren**: NPC com missão própria.
- **Teodoro**: NPC com missão própria (medalha do Teodoro).
- **A Voz da Torre das Provações** (`voice.gd`): um olho de luz que lança os padrões de esquiva.

### Escolha a meio do jogo (depois do Ozias)
Ao vencer o Bispo Ozias encontra-se o **Cálice**: **guardar** (`chalice`) ou **partir** (dá a relíquia `r_chalice_shard`). Afeta os finais.

### Três finais (`ending.gd`)
1. **A Nova Chama**: dás as brasas a Ione. Ela reacende a Chama e torna-se rainha, e os mortos dormem.
2. **O Cálice de Cinza**: bebes as brasas pelo cálice remendado e ficas no trono, eterno, a carregar o fardo.
3. **Aurora**: tu e Ione libertam as brasas para o céu e, pela primeira vez, amanhece. Passa pelo chefe secreto **Eco de Seraphine**.

Todos os textos estão em `godot/data/lang_*.json` e `lang_extra_*.json` (pt, en, es, fr). **Não reescrevas a história. A fonte da verdade são estes ficheiros.**

---

## 3. Personagens jogáveis e chefes

### Protagonista: "O Desperto" (`scripts/player.gd`, folhas `art/sprites/hero2*.png`)
- Correr, salto com coyote time e memória do botão, salto duplo (Asas da Mariposa), parede (Garra do Sentinela), esquiva e investida no ar (Passo de Cinza).
- Combo de 3 golpes, golpe no ar (2), golpes para cima, para baixo (ressalto/pogo) e agachado, e golpe pesado carregável (Golpe de Forja, que parte pedra rachada).
- **Parry** com riposta (Contra-Luz solta um crescente de luz) e **guarda**.
- Cura nos círios/frascos (`flasks`), feitiço **Centelha** (bola de fogo, gasta Lume, que enche ao golpear e com parry), queimadura, i-frames e Instinto (esquiva perfeita abranda o mundo).
- Lava: devolve ao último chão seguro (`lava_safe`). Espinhos fazem 20 de dano.
- **Decisão do dono:** a protagonista voltou às **animações antigas** (não usar as novas da Gemini para ela).

### Armas (`scripts/weapons.gd`; cada uma com classe de golpes, ritmo, dano, sons e alcance)
| id | classe | papel |
|---|---|---|
| `desperto` | espada | equilibrada (arma inicial, temperável no Hrolf) |
| `navalhas` | facas (duas) | rápida, curta, fraca contra armadura |
| `malho` | malho | pesada, parte armaduras |
| `alabarda` | haste | longa |
| `espirito` | espírito | fere espectros |
| `montante` | montante | muito pesada, parte armaduras |

**Decisão do dono:** cada arma deve ter **moveset próprio ao estilo Dark Souls / Elden Ring** e **animação de parry própria**. O dono **não gostou da arte nova das armas feita na Gemini**: as armas (e os ícones do inventário) têm de ser redesenhadas para parecerem únicas.

### Habilidades (`GameState.abilities`, textos `tut_*`)
`dash` (Passo de Cinza), `spell` (Centelha), `wall` (Garra do Sentinela), `forge` (Golpe de Forja), `double` (Asas da Mariposa), `veil` (Véu Desfeito, que atravessa véus espectrais), `dashstrike` (Investida Cortante), `counter` (Contra-Luz), `instinct` (Instinto).

### Chefes (16; um script `scripts/boss_<id>.gd` cada, base em `scripts/boss.gd`)
| id | nome | sala | região |
|---|---|---|---|
| coveiro | O Coveiro (2 fases) | r1_coveiro | Cidade Cinzenta |
| caedmon | Sir Caedmon, o Escudo da Rainha | r2_watch | Bastião |
| matilheira | **A Serpente das Catacumbas** (substitui a antiga Matilheira/cão; o script mantém o id) | r2_kennels | Bastião |
| automato | O Autómato do Fole | r3_bellows | Forjas |
| hilde | Mestra Hilde, a Ferreira | r3_hilde | Forjas |
| mariposa | A Mãe-Mariposa | r4_moth | Jardins |
| elowen | Ama Elowen | r4_elowen | Jardins |
| sineiro | O Sineiro | r5_sineiro | Torre dos Sinos |
| corvin | Corvin, o Menestrel (ataca ao ritmo da música, 120 BPM) | r5_crown | Torre dos Sinos |
| vael | Inquisidora Vael (a referência de qualidade de animação) | r6_vael | Catedral |
| custodio | O Custódio de Ouro (opcional; só o parry o fere) | r6_dome | Cúpula |
| ozias | Bispo Ozias (2.ª fase Mitra Partida, Cálice Derramado, Excomunhão) | r6_ozias | Catedral |
| gemeos (+ `boss_gemeos_fused`) | Os Gémeos da Guarda → Gémeo Fundido | r7_twins | Paço Real |
| aldric | Rei Aldric (final, 3 barras de vida) | r7_throne | Paço Real |
| seraphine | O Eco de Seraphine (secreto, final 3) | — | — |
| carpideira | A Carpideira (errante: aparece em salas ao acaso, `world.gd/_wanderer`) | várias | — |

**Decisões do dono sobre chefes:**
- **Carpideira:** mantém o design do jogo (máscara de porcelana branca e coroa de velas), não o fantasma escuro de cabelo comprido.
- Cada arena tem fundo próprio, único e detalhado; o do chefe final é o mais detalhado.
- Os chefes devem chegar ao nível da Vael (ver `docs/rework_chefes.md`): 12–16 quadros por golpe, segunda fase a sério e golpes novos.
- Sprites 100% limpos, sem partes cortadas (por exemplo, armas erguidas).
- **Corvin (o "músico"):** o dono **não gosta** da arte, dos sprites nem dos ataques atuais. Vai ser refeito.

### Inimigos comuns (`scripts/enemy.gd`, `ENEMY_KINDS` em `world.gd`)
`husk, crawler, wisp, sexton, husk_big, sentinel, crossbow, hound, thrall, slag, smelter, thornmaid, drowned, moth, gargoyle, acolyte, raven, penitent, vitrail, choir, royalguard, courtier, torch` e as versões gigantes `*_big` (uma por região). Cada um tem `_think_<kind>()` em `enemy.gd`. Os cães da Muralha foram trocados por corvos.

---

## 4. Áreas e cenários

59 salas em `data/rooms.json` (convertidas do jogo web; mapa em ASCII: `#` sólido, `=` plataforma, `^` espinhos, `L` lava, `~` água, `C` parede rachada).

| região | nome | salas |
|---|---|---|
| r1 | Cidade Cinzenta | 9 |
| sanct | Santuário da Última Chama (Ione, Altar) | 3 |
| crypt | Ossário | 1 |
| r2 | Bastião das Vigias | 9 |
| r3 | Forjas Submersas | 7 |
| r4 | Jardins Afogados | 8 |
| r5 | Torre dos Sinos | 6 |
| r6 | Catedral do Crepúsculo (+ A Cúpula, sala `r6_dome`) | 8 |
| r7 | Paço Real | 8 |
| — | Torre das Provações (portal no Santuário) | `r1_trials` |

- Cada sala tem `art/rooms/<sala>_back.png` (fundo pintado), `<sala>_tiles.png` (pedra/terreno pintado, **50 px por tile = 20 unidades × 2,5**) e `<sala>.json` (luzes, camadas, região).
- As arenas têm pinturas próprias em `art/bg/*.jpg` (mapa `BOSS_BG` e `BG_ROOM` em `world.gd`) e cenas de ambiente em `ambient/ambient_<chefe>.tscn` (partículas, névoa, raios de luz, corvos).
- **Mundo vivo:** `life/` (chamas, erva com shader, corvos que fogem, correntes e trepadeiras, lava, espinhos, elevadores), `ambient/` e `backdrop.gd` (paralaxe por região).
- **Nome da área:** aparece um letreiro sempre que se entra numa área diferente da anterior, também ao voltar a ela (`world.gd`, `last_area_key`).

---

## 5. Mecânicas e sistemas

- **Combate:** golpes por fases (antecipação → golpe → recuperação), hitbox/hurtbox AABB (`actor.gd`), postura e atordoamento, parry com janela (`C.PARRY`, `C.PARRY_LATE`), riposta, hitstop e tremor, resistências e fraquezas por material e por arma (`weapons.gd → vs()`), visíveis no Diário.
- **Chefes:** introdução com título, rugido, música e falas; fases por vida; aceleram ao perder vida; onda de choque se forem atacados sem parar; atordoamento por aparos; padrões bullet-hell (`pattern.gd`); névoa à porta depois da primeira morte (`fog_gate.gd`); recompensa com letreiro dourado (`requiem.gd`) e golpe final em câmara lenta (`kill_freeze.gd`).
- **Porta da arena (`bossgate`):** fecha quando o combate começa. O combate só começa com a protagonista no chão da arena (`floor` na entidade do chefe), e a porta **nunca fecha com ela dentro do vão** (correção de 18/12).
- **Exploração:** paredes falsas e rachadas, passagens secretas, altares de brasas (gravar, descansar, respawn), Sinos Perdidos (6 salas secretas), chaves (`ossuary_key`, `bastion_key`, `palace_seal`).
- **Economia:** cinza (`ash`, perde-se ao morrer, à Dark Souls), Lume (feitiço), frascos de cura, relíquias com ranhuras (`relic_slots`), itens consumíveis (`oil`: golpes +30%; `incense`: dano recebido −30%; `salt`, `feather`).
- **Inimigos e perigos:** os inimigos evitam espinhos e lava (contam como precipício) e, se caírem lá, sofrem dano (correção de 18/12, `enemy.gd`: `_hazard_at`, `_hazard_damage`).
- **Torre das Provações:** provas de esquiva em 3 níveis e Ecos dos Guardiões; morrer lá não custa cinza.
- **Nova Partida+** depois de um final.
- **Gravação:** 3 ranhuras, `user://save_<n>.json` (`game_state.gd`). Definições em `user://settings.json` (`settings.gd`) e meta do menu em `user://meta.cfg`.

---

## 6. Interface, menus e HUD

- **Menu principal** (`menu.gd`): escuridão, névoa e a Última Chama em pixel art ao centro (gerada por `tools/gen_menu_flame.py`, na raiz). Sinais `start_new(slot, fresh)` e `continue_game`.
- **UI** (`ui.gd`, autoload): pausa, inventário, mapa, diário, definições de PC completas (idioma, câmara, texto, vídeo com qualidade, FPS e partículas, áudio, teclas remapeáveis, acessibilidade) e ecrã de memórias (ranhuras). Arte em `art/ui` (moldura das velas).
- **HUD** (`hud.gd`): medalhão da chama, barra de vida com moldura, círios de cura, cinza, barra do chefe com nome, letreiros (`banner()`), diálogos com escolhas (`dialogue()`), toasts e recolha de itens (`item_get`).
- **Línguas:** pt, en, es, fr (`Settings.LANGS`); textos via `Data.t(key)`.
- **Controlos:** ver `settings.gd` (`REMAPPABLE`, teclado e comando).

---

## 7. Direção artística (regras fixas do dono)

1. **Pixel art em tudo**, coerente com a protagonista. Nada de arte 2D lisa com cara de IA ("muito desenhada", "HD"). Pixelizar, **mas sem exagerar**.
2. **Estilo Blasphemous**: barroco, penitente, católico, sombrio, com fundos pintados em paralaxe e "mundo vivo".
3. **Arte nova é gerada na Gemini** (gemini.google.com no browser, conta do dono), em folhas com fundo verde ou magenta. Depois é recortada e montada com as ferramentas de `godot/tools/` (`key_sheet.py`, `build_enemy.py`, `replace_anim.py`, `anchor_head.py`, `measure_stride.py`). A Gemini tem limite diário de imagens.
4. Edição manual de pixel art no **Pixelorama** (instalado no PC do dono), em vez de só scripts.
5. **Efeitos, ambiente e animação com ferramentas do Godot** (cenas, nós, shaders, partículas, AnimationPlayer, tweens), e não formas desenhadas à mão em código ("slop").
6. **Luzes de fundo estáveis**: o dono não gosta de luzes a piscar ou tremeluzir nos fundos.
7. Cada região com identidade própria. **Os blocos de pedra/estruturas do mapa devem mudar de ambientação em cada zona** (hoje são demasiado iguais do início ao fim; tarefa pendente).
8. Plataformas sempre presas a alguma coisa (mísulas, correntes, cordas ou prumos).
9. Fontes: Cinzel e IM Fell English SC (OFL), em `art/fonts`.

---

## 8. Música, sons e ambiente

- **Autoload `Audio`** (`audio.gd`): efeitos (`sfx(name, vol)`), música (`play_music(id, fade)`) com faixas A/B e crossfade, e ambiente por região (`set_ambience`). Índice em `audio/audio.json`.
- Música em `audio/music/*.ogg`: uma por região (`r1..r7`), uma por chefe (`b_*`), `menu`, `intro`, `event`, `end1..3`, `credits`. Ambientes em `audio/amb`, efeitos em `audio/sfx`.
- Créditos e licenças de todas as faixas e efeitos: `README.md` na raiz. As músicas dos chefes vêm do OpenGameArt (CC-BY/CC0) e os impactos de gravações CC0. **Mantém os créditos atualizados quando juntares sons.**
- **Pedido do dono (para mais tarde):** trocar os efeitos sonoros dos **ataques de luz**, que soam "acústicos" e pouco convincentes.
- **Não pôr créditos ao Claude/IA** no jogo, no README nem nos commits (pedido explícito do dono).

---

## 9. Estado técnico

### Motor e configuração
- **Godot 4.7.2 stable**, renderer **GL Compatibility** (também no mobile), viewport 1920×1080 com janela de 1600×900, `run/main_scene = res://scenes/main.tscn`.
- **Autoloads** (por esta ordem): `Data` (`scripts/data.gd`), `Settings` (`scripts/settings.gd`), `GameState` (`scripts/game_state.gd`), `Audio` (`scripts/audio.gd`), `UI` (`scripts/ui.gd`).
- **Exportações** (`export_presets.cfg`): "Windows Desktop" → `../build/Vesperal.exe`; "Web" → `../build/web/index.html`. Os modelos de exportação 4.7.2 estão no PC do dono.
- O `.gitignore` exclui `.godot/` e `*.import`: num clone novo, **abre primeiro no editor** (ou `godot --headless --path godot --import`) para importar os recursos (demora alguns minutos; o projeto tem cerca de 350 MB).

### Pastas (`godot/`)
| pasta | conteúdo |
|---|---|
| `scenes/main.tscn` | cena principal (só o nó raiz com `main.gd`; o resto é criado por código) |
| `scripts/` | todo o código de jogo (ver tabela abaixo) |
| `data/` | JSON convertidos do jogo web: `rooms.json`, `sprites.json` (frames, escala, âncoras), `regions.json`, `props.json`, `structs.json`, `platforms.json`, `cloths.json`, `consts.json`, `items.json`, `lang_*.json` |
| `art/` | `sprites/` (folhas `en_*`, `en_b_*` dos chefes, `hero2*`, `npc_*`, `fx_*`), `rooms/` (fundos e tiles por sala), `bg/` e `bglayers/` (pinturas e paralaxe), `tiles/` (plataformas por material), `ui/`, `icons/`, `portraits/`, `weapons/`, `fonts/` |
| `audio/` | `music/`, `sfx/`, `amb/`, `audio.json` |
| `ambient/` | cenas de ambiente por arena, shaders `fog`, `clouds`, `godrays`, `wind`, `noise.gdshaderinc`, `crowflock.gd`, texturas de partículas em `tex/` |
| `life/` | cenas e scripts de "vida" da sala (chama, erva, corvo, pendurados, lava, espinhos, elevador) |
| `vfx/` | efeitos de ataque (`slash`, `impact`, `slam`, `spirit_wave`) e de chefes (`vfx/boss/*`) |
| `props_godot/` | `banners.tscn` (estandartes com física de pano) |
| `weapons_godot/` | `desperto.tscn` (arma montada no Godot) |
| `tools/` | Python e GDScript do pipeline de arte (ver §7) |
| `docs/rework_chefes.md` | plano de rework dos chefes, com o estado de cada um |

### Scripts (responsabilidades)
| script | linhas | responsabilidade |
|---|---|---|
| `main.gd` | 115 | arranque: teclas, menu principal e mundo; lança o autotest com `--autotest` |
| `world.gd` | ~1530 | **o núcleo**: carrega salas, entidades, portas, chefes (gatilho, portas da arena, recompensas, pós-chefe), câmara, luz, HUD, transições, finais, nome da área, Carpideira errante |
| `room.gd` | 440 | grelha de tiles, colisões (`is_solid_tile`, `is_hazard`, `floor_below`, `rect_solid`), desenho da pedra e das plataformas |
| `actor.gd` | 74 | base de tudo o que se mexe (AABB, vel, vida, golpes) |
| `player.gd` | 978 | a protagonista |
| `enemy.gd` | ~1620 | inimigos comuns com IA própria por tipo (`_think_*`); base também dos chefes |
| `boss.gd` | 601 | base dos chefes (intro, fases, recompensa) |
| `boss_*.gd` | — | um por chefe (ver §3) |
| `pattern.gd` | 316 | padrões de esquiva (bullet hell) |
| `projectile.gd` | 219 | projéteis inimigos |
| `trap.gd` | 218 | armadilhas (sinos, incensários, ossos, seteiras, grade, prensas, lanças) |
| `npc.gd` | 310 | NPC e diálogos |
| `hud.gd` | 477 | HUD |
| `ui.gd` | 1164 | menus em jogo, inventário, definições |
| `menu.gd` | 460 | menu principal |
| `intro.gd`, `ending.gd`, `requiem.gd`, `kill_freeze.gd` | — | intro, finais, letreiro pós-chefe, golpe final |
| `fx.gd`, `vfx_atk.gd`, `anim_fx.gd`, `flame_draw.gd` | — | partículas e efeitos |
| `backdrop.gd`, `front.gd`, `banner_cloth.gd`, `fog_gate.gd` | — | fundo em paralaxe, primeiro plano, panos, névoa da arena |
| `data.gd` | 194 | autoload: dados, texturas (`Data.tex`), folhas (`Data.sheet`), textos (`Data.t`), cores |
| `settings.gd` | 206 | autoload: definições e mapa de teclas |
| `game_state.gd` | 181 | autoload: estado e gravação |
| `audio.gd` | 190 | autoload: som |
| `weapons.gd` | 247 | arsenal |
| `voice.gd` | 65 | a Voz da Torre das Provações |
| `autotest.gd` | ~1000 | testes automáticos por sequências (`--seq=`) |

### Comunicação
- A maior parte é por referência direta (`world` é passado a cada actor: `en.world = self`) e por chamadas (`world.boss_down`, `world.boss_reward_flow`, `hud.banner`).
- Sinais existentes: `World.quit_to_menu`, `Ending.finished`, `Settings.device_changed`, `Data.lang_changed`, `UI.closed_all`, `Menu.start_new(slot, fresh)`, `Menu.continue_game`.

### Shaders
`ambient/{fog,clouds,godrays,wind}.gdshader`, `life/{flame,grass,hang,lava,spike_glint}.gdshader`, `vfx/{shockwave,slash,spiritwave}.gdshader`, além dos shaders criados em código em `anim_fx.gd`.

### Testes automáticos
`godot --path godot -- --autotest --seq=<nome>` (com `xvfb-run` em Linux). As capturas vão para `$SHOTS` (ou `user://shots`) e o registo para `log.txt`. Há dezenas de sequências: `allrooms`, `traps`, `fight_<chefe>`, `ozias_entry`, `grasscheck`, `covcheck`, `arenas`, `moves`, `weapon`, `spikes`, etc. Ver o `match`/`elif seq ==` em `autotest.gd`.

---

## 10. Decisões de design já tomadas (não reverter sem autorização)

- A versão Godot é a principal; a versão web/JS fica como referência de comportamento (os scripts dizem "porte de js/...").
- A protagonista mantém as animações antigas.
- A Matilheira foi substituída pela **Serpente das Catacumbas** (o id interno continua `matilheira`).
- A Carpideira mantém a máscara de porcelana e a coroa de velas.
- Luzes de fundo fixas, sem piscar.
- Tudo em pixel art coerente com a protagonista.
- Efeitos com nós do Godot, não com desenho à mão em código.
- Português como língua base; pt, en, es e fr suportados.
- Sem créditos ao Claude ou a outra IA em lado nenhum.
- O dono quer uma **versão jogável publicada depois de cada etapa** (Releases, GitHub Pages e/ou itch.io).
