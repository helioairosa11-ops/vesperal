# Vesperal (Godot): estado real e tarefas pendentes

Estado de referência: `main` em 18/12/2026, depois do commit `780ecf9` (vê `git log` para o último). Os testes automáticos `allrooms`, `traps`, `fight_ozias`, `ozias_entry`, `grasscheck` e `covcheck` correm sem erros de script.
**Ainda não foi feita uma partida completa do início ao fim** (nem no PC, nem no telemóvel).

---

## A. Estado real do desenvolvimento

### Concluído e funcional (verificado por autotest e capturas)
- Movimento completo da protagonista, combo, golpes no ar, para cima, para baixo e agachado, pesado carregado, esquiva, parry com riposta, guarda, cura, feitiço Centelha (lógica), queimadura, lava e espinhos.
- As 59 salas carregam (`--seq=allrooms`), com transições pelas bordas, portas, paredes falsas e altares.
- 16 chefes jogáveis com intro, fases, recompensa e música; padrões de esquiva; névoa à porta da arena; finais 1, 2 e 3; Nova Partida+; Torre das Provações.
- HUD, menu principal, pausa, inventário, mapa, diário, definições de PC (vídeo, áudio, teclas, idioma, acessibilidade), 3 ranhuras de gravação, 4 línguas.
- Armadilhas (`--seq=traps`), mundo vivo (`life/`), ambientes das arenas (`ambient/`).
- **Correções de 18/12:**
  - **Arena do Ozias:** a porta fechava com a protagonista dentro e ela ficava sem se mexer. Agora a luta só começa no chão da arena e a porta nunca fecha com o jogador no vão (`world.gd`: `boss_floor_y`, `_player_in_door`). Teste: `--seq=ozias_entry`.
  - **Partituras da arena do Ozias:** pareciam "quadrados de erro". Foram redesenhadas e reduzidas (`ambient/tex/page.png`, `ambient/ambient_ozias.tscn`).
  - **Nome da área** sempre que se entra numa área diferente, também ao voltar (`world.gd`, `last_area_key`).
  - **Inimigos** já não entram em lava nem em espinhos e sofrem dano se caírem (`enemy.gd`: `ledge_ahead`, `_safe_step`, `_hazard_at`, `_hazard_damage`).
  - **Relva bugada** ("^" de arame) nos Jardins Afogados: refeita em tufos de pixel art nos 8 `art/rooms/r4_*_tiles.png` (`tools/fix_r4_grass.py`). O shader `life/grass.gdshader` também foi melhorado (vento coerente, lâminas com base).
  - **Coveiro** passado à pixel art do jogo (`tools/pixelize_sheet.py en_b_coveiro` e `en_b_coveiro_p2`).
  - **Blocos por bioma:** os `art/rooms/*_tiles.png` das 59 salas foram repintados com um material próprio por região (cidade de calçada e cinza, santuário de arenito com cera, bastião de blocos com ferro, forja de chapas e tijolo em brasa, jardins de terra com raízes e fetos, torre de tijolo e vigas, catedral de mármore lavrado, paço de mármore negro e ouro, ossário de crânios). O material vem da folha `tools/art_src/biome_blocks_gemini.png` (na raiz do repositório) e o script é `tools/region_tiles.py`. Para reverter uma sala, usar o histórico do git. Teste: `--seq=biomes`.
  - **Sons dos ataques de luz** refeitos (`audio/sfx/light.ogg`, `audio/sfx/choir_hit.ogg`), sintetizados por `tools/sfx/gen_light_sfx.py` (na raiz do repositório). **Falta a aprovação do dono depois de os ouvir.**
  - **Blocos um pouco mais pixel art** (`PIX = 2.5` em `tools/region_tiles.py`).
  - **Atmosfera das salas comuns**: névoa rasteira com a cor da região e partículas próprias (cinza, brasas, esporos, pó de incenso...) — `world.gd` (`MOOD`, `_region_mood`).
  - **Menus**: textos longos já não saem das placas (encolhem para caber; `ui.gd` `_fit`), o título não passa por baixo do X, a lista de viagem entre altares mostra nome e região em duas linhas, e o letreiro da área deixa de ficar congelado atrás dos menus.
  - **Inventário**: ícones novos da Gemini para as 6 armas, consumíveis, chaves e as 15 relíquias + cálice (`tools/gemini_icons.py`, folhas em `tools/art_src/icons_gemini_*.png`); ícones maiores nas casas; os anéis das relíquias só aparecem no separador das relíquias e a descrição ganhou espaço e letra maior. Teste: `--seq=uishots`.
  - **Vento** das arenas do Sineiro e do Corvin muito mais discreto (`ambient/ambient_sineiro.tscn`, `ambient/ambient_corvin.tscn`: alfa ×0,35 e menos correntes).

### Parcialmente implementado
- **Rework dos chefes ao nível da Vael** (`docs/rework_chefes.md`): só a Vael está ao nível pedido (a 2.ª fase ainda não tem arte própria dos 2 golpes). Os outros têm 2–10 quadros por golpe. Os andares de 8 quadros estão feitos para vários chefes (falta o Coveiro na fase 2).
- **Serpente das Catacumbas:** o nome já mudou nos textos (`boss_matilheira`), mas o script e a arte ainda são da Matilheira (mastim). Falta arte e golpes de serpente.
- **Armas:** a lógica das 6 armas funciona, mas falta o moveset próprio de cada uma ao estilo Souls, a animação de parry própria e a arte nova (o dono rejeitou a da Gemini; os ícones do inventário também têm de ser refeitos).
- **Feitiço Centelha (bola de fogo):** funciona, mas não tem animação da protagonista a lançá-lo.
- **Comando (gamepad):** mapeado em `settings.gd`, mas sem teste completo.
- **Exportação/publicação da versão Godot:** os presets existem (Windows e Web), mas não há versão Godot atualizada nas Releases nem no GitHub Pages desde estas correções.

### Ainda não desenvolvido
- Segunda passagem nos blocos por bioma: variações dentro da mesma região (por exemplo, salas interiores e exteriores) e protuberâncias por cima da superfície (velas, fetos, ossos a sair do bloco).
- Nova arte do Corvin (o "músico"): sprites e golpes rejeitados pelo dono.
- 2.ª fase própria para cada chefe (tabela em `docs/rework_chefes.md`).
- Fundo da área inicial (castelo com construções, à Blasphemous) e Santuário da Ione com fundo e animações próprios.
- Mais inimigos, bosses e sprites "para dar volume e imersão" (pedido do dono, com a Gemini).

### Problemas e bugs conhecidos
1. **Cura demasiado forte** ("OP"): cada frasco cura 45% da vida em 0,85 s (`player.gd`, `hp + round(max_hp * 0.45)` e `"dur": 0.85`).
2. **Efeitos sonoros dos ataques de luz**: `light` e `choir_hit` foram refeitos a 18/12; confirmar com o dono se ficaram bons e, se não, rever também `chime`, `glass`, `crescent` e `spirit_swing`.
3. **Corvin:** arte e ataques fracos (ver acima).
4. **Sprites com aspeto 2D/IA** em alguns objetos e adereços: ainda falta passá-los à pixel art (o Coveiro já foi). **Atenção:** a métrica automática de "alfa semitransparente" não serve para escolher quais. Testou-se `tools/pixelize_sheet.py` noutras folhas (Ozias, Corvin, Vael, gárgula…) e **ficaram piores**, por isso foram revertidas. Escolhe à vista, uma a uma, com o dono.
5. Os `.import` e `.godot/` não estão no repositório: a primeira abertura importa tudo (alguns minutos).

### Ícones ainda antigos (fazer numa próxima folha da Gemini)
`ember_1..6`, `ab_*` (habilidades), `letter_2`, `letter_3`, `hilde_hammer`, `teodoro_medal`, `ozias_testament`, `elowen_lullaby`, `lost_bell`, `candle_fragment`, `ash_heart`, `chalice_mended`, `look_*`, `relic_slot`. O `flask` mantém-se o círio de propósito (a cura do jogo são círios).

### Recursos temporários que precisam de substituição
- Folha da Matilheira (mastim) → Serpente das Catacumbas.
- Arte das armas e ícones do inventário.
- Folhas do Corvin.
- Tiles das salas com pedra demasiado uniforme entre regiões (`art/rooms/*_tiles.png`).

---

## B. Tarefas pendentes, por prioridade

### P0: urgente (bugs que estragam a partida)
1. **Partida completa de teste** do início ao fim, sala a sala, com cada chefe. Procurar outras arenas com o mesmo problema do Ozias (entrada por cima ou por um poço, com plataforma logo por baixo da porta). Usar `--seq=ozias_entry` como modelo e as entradas `"floor"` em `data/rooms.json`.
   Ficheiros: `scripts/autotest.gd`, `data/rooms.json` (acrescentar `"floor"` à entidade `boss` onde faltar), `scripts/world.gd` (só se aparecer outro caso).

### P1: alta (pedidos diretos do dono, sem arte nova)
0. **Inventário e menu de pausa mais limpos — PEDIDO MAIS RECENTE DO DONO (18/12, 08:15).** O dono não gosta da moldura oval ("os círculos à volta") do retrato do objeto escolhido no inventário: acha exagerada, com demasiada informação no painel. Quer uma interface mais limpa e bonita no inventário e no menu de pausa.
   - Tirar a moldura oval (`tex("oval")`) e o brilho à volta em `scripts/ui.gd` → `_draw_inv`; mostrar o ícone grande sem moldura (ou numa moldura simples e discreta) e dar o espaço ao nome e à descrição.
   - Reduzir a informação: descrição curta; números (golpe, golpe pesado) numa linha pequena e discreta em vez de parágrafo; tirar textos repetidos.
   - Menu de pausa (`open_pause` e `_draw_list` em `ui.gd`) e menus do altar: mais leves, sem espaço vazio grande no fundo da moldura.
   - Mostrar o resultado ao dono com capturas (`--seq=uishots`, que tira altar, viagem, pausa e as 5 abas do inventário) antes de continuar.
   - Se for preciso arte nova (molduras/painéis), gerar na Gemini e mostrar primeiro ao dono.
2. **Equilíbrio da cura:** baixar de 45% para cerca de 30% por frasco e alongar a animação para cerca de 1,1 s. Confirmar o valor com o dono. Ficheiro: `scripts/player.gd`.
3. **Blocos por bioma (feito em 18/12; falta afinar com o dono):** cada região já tem material próprio (`tools/region_tiles.py`). Próximos passos: variações dentro da mesma região e mais detalhe na superfície. Pode gerar-se uma folha nova na Gemini e voltar a correr o script. Os parâmetros estão no topo do script (`REG`: painel e faixa de topo por região; `SCALE`).
4. **Publicar uma versão jogável** depois de cada etapa (pedido permanente do dono): exportar Windows (`Vesperal.exe`) e Web, e pôr nas Releases e/ou GitHub Pages (`gh-pages`, pasta `godot/`).

### P2: quando a Gemini tiver imagens disponíveis (limite diário)
5. Arte nova do **Corvin**: sprites, golpes e 2.ª fase (alaúde partido, braço do alaúde como lança).
6. **Armas**: arte nova única para as 6, ícones do inventário, moveset Souls e parry próprio por arma (`scripts/weapons.gd`, `scripts/player.gd`, `art/weapons/`, `art/icons/`).
7. **Serpente das Catacumbas**: folha nova e golpes (sai das paredes e do chão, morde, varre com a cauda, enrola-se; troca de pele na 2.ª fase). Ficheiro: `scripts/boss_matilheira.gd`, ou um novo `boss_serpente.gd` registado em `world.gd`.
8. **Rework dos chefes** ao nível da Vael, pela ordem de `docs/rework_chefes.md` (Caedmon → Gémeos → Hilde → Autómato → Corvin → Sineiro → Coveiro → Aldric).
9. **Mais inimigos e sprites** para dar volume e imersão.
10. **Animação da Centelha** (protagonista a lançar a bola de fogo).

### P3: depois
11. Rever os sons dos ataques de luz depois da opinião do dono.
12. Fundos: área inicial (castelo, à Blasphemous), Santuário da Ione e revisão de todas as zonas.
13. Armadilhas em pixel art (sino, lâmina, incensário, espinhos, ossos).
14. Teste completo com comando e no telemóvel; afinar dificuldade e fluidez.
15. Steam e itch.io (só PC no itch.io), com página e wishlist.

### Dependências
- 5, 6, 7, 8, 9 e 10 dependem da Gemini (limite diário de imagens) e das ferramentas de `tools/`.
- 4 depende de 1 (não publicar antes da partida de teste) e dos modelos de exportação do Godot 4.7.2.
- 8 deve seguir a ordem do dono em `docs/rework_chefes.md`.

---

## C. Próxima tarefa exata

**Tarefa 0 (P1, pedida agora pelo dono): inventário e menu de pausa mais limpos** — ver P1, ponto 0. Ficheiro: `scripts/ui.gd` (`_draw_inv`, `_draw_list`, `open_pause`). Teste: `--seq=uishots`. Mostrar capturas ao dono.

Depois:

**Tarefa 1 (P0): partida de teste e verificação das entradas das arenas.**
1. Para cada chefe em `BOSS_ROOMS` (`scripts/autotest.gd`), ler a entidade `boss` em `data/rooms.json` e ver por onde se entra na sala (porta `bossgate`, buraco no teto ou lado).
2. Criar uma sequência `arena_entries` em `scripts/autotest.gd`, copiando `ozias_entry`, que entre por esse sítio, espere 3–4 s e registe `STATE` (chão, `boss_active`, porta fechada, preso na porta) e uma captura.
3. Onde o jogador ficar preso, ou o combate começar antes de chegar ao chão, acrescentar `"floor": <linha do chão>` à entidade `boss` em `data/rooms.json`. Não mudar a lógica de `world.gd`, que já trata disso.
4. Correr também `--seq=allrooms` e `--seq=traps` e confirmar que não há `SCRIPT ERROR`.

Ficheiros a modificar: `scripts/autotest.gd`, `data/rooms.json` (e só em último caso `scripts/world.gd`).
