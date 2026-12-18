# Vesperal (Godot): estado real e tarefas pendentes

Estado de referência: commit `7c4d30c` (`main`, 18/12/2026). Os testes automáticos `allrooms`, `traps`, `fight_ozias`, `ozias_entry`, `grasscheck` e `covcheck` correm sem erros de script.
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

### Parcialmente implementado
- **Rework dos chefes ao nível da Vael** (`docs/rework_chefes.md`): só a Vael está ao nível pedido (a 2.ª fase ainda não tem arte própria dos 2 golpes). Os outros têm 2–10 quadros por golpe. Os andares de 8 quadros estão feitos para vários chefes (falta o Coveiro na fase 2).
- **Serpente das Catacumbas:** o nome já mudou nos textos (`boss_matilheira`), mas o script e a arte ainda são da Matilheira (mastim). Falta arte e golpes de serpente.
- **Armas:** a lógica das 6 armas funciona, mas falta o moveset próprio de cada uma ao estilo Souls, a animação de parry própria e a arte nova (o dono rejeitou a da Gemini; os ícones do inventário também têm de ser refeitos).
- **Feitiço Centelha (bola de fogo):** funciona, mas não tem animação da protagonista a lançá-lo.
- **Comando (gamepad):** mapeado em `settings.gd`, mas sem teste completo.
- **Exportação/publicação da versão Godot:** os presets existem (Windows e Web), mas não há versão Godot atualizada nas Releases nem no GitHub Pages desde estas correções.

### Ainda não desenvolvido
- Blocos/estruturas de pedra do mapa com ambientação própria por zona (hoje são demasiado parecidos do início ao fim).
- Nova arte do Corvin (o "músico"): sprites e golpes rejeitados pelo dono.
- 2.ª fase própria para cada chefe (tabela em `docs/rework_chefes.md`).
- Fundo da área inicial (castelo com construções, à Blasphemous) e Santuário da Ione com fundo e animações próprios.
- Mais inimigos, bosses e sprites "para dar volume e imersão" (pedido do dono, com a Gemini).

### Problemas e bugs conhecidos
1. **Cura demasiado forte** ("OP"): cada frasco cura 45% da vida em 0,85 s (`player.gd`, `hp + round(max_hp * 0.45)` e `"dur": 0.85`).
2. **Efeitos sonoros dos ataques de luz** soam "acústicos" e pouco convincentes (sons `spirit_swing`, `hit_spirit` e Contra-Luz, em `audio/sfx`).
3. **Corvin:** arte e ataques fracos (ver acima).
4. **Sprites com aspeto 2D/IA** em alguns objetos e adereços: ainda falta passá-los à pixel art (o Coveiro já foi). **Atenção:** a métrica automática de "alfa semitransparente" não serve para escolher quais. Testou-se `tools/pixelize_sheet.py` noutras folhas (Ozias, Corvin, Vael, gárgula…) e **ficaram piores**, por isso foram revertidas. Escolhe à vista, uma a uma, com o dono.
5. Os `.import` e `.godot/` não estão no repositório: a primeira abertura importa tudo (alguns minutos).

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
2. **Equilíbrio da cura:** baixar de 45% para cerca de 30% por frasco e alongar a animação para cerca de 1,1 s. Confirmar o valor com o dono. Ficheiro: `scripts/player.gd`.
3. **Blocos por zona:** dar a cada região uma pedra, uma cor e um acabamento próprios nos tiles. Opções: (a) arte nova na Gemini por região, ou (b) recolorir e retexturizar por região os `art/rooms/<sala>_tiles.png`, com um script do género de `tools/fix_r4_grass.py`. Ver as cores de cada região em `data/regions.json` (`stone`, `stoneLight`, `stoneDark`, `top`, `topAccent`).
   Ficheiros: `art/rooms/*_tiles.png` e um novo `tools/region_tiles.py`.
4. **Publicar uma versão jogável** depois de cada etapa (pedido permanente do dono): exportar Windows (`Vesperal.exe`) e Web, e pôr nas Releases e/ou GitHub Pages (`gh-pages`, pasta `godot/`).

### P2: quando a Gemini tiver imagens disponíveis (limite diário)
5. Arte nova do **Corvin**: sprites, golpes e 2.ª fase (alaúde partido, braço do alaúde como lança).
6. **Armas**: arte nova única para as 6, ícones do inventário, moveset Souls e parry próprio por arma (`scripts/weapons.gd`, `scripts/player.gd`, `art/weapons/`, `art/icons/`).
7. **Serpente das Catacumbas**: folha nova e golpes (sai das paredes e do chão, morde, varre com a cauda, enrola-se; troca de pele na 2.ª fase). Ficheiro: `scripts/boss_matilheira.gd`, ou um novo `boss_serpente.gd` registado em `world.gd`.
8. **Rework dos chefes** ao nível da Vael, pela ordem de `docs/rework_chefes.md` (Caedmon → Gémeos → Hilde → Autómato → Corvin → Sineiro → Coveiro → Aldric).
9. **Mais inimigos e sprites** para dar volume e imersão.
10. **Animação da Centelha** (protagonista a lançar a bola de fogo).

### P3: depois
11. Trocar os sons dos ataques de luz.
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

**Tarefa 1 (P0): partida de teste e verificação das entradas das arenas.**
1. Para cada chefe em `BOSS_ROOMS` (`scripts/autotest.gd`), ler a entidade `boss` em `data/rooms.json` e ver por onde se entra na sala (porta `bossgate`, buraco no teto ou lado).
2. Criar uma sequência `arena_entries` em `scripts/autotest.gd`, copiando `ozias_entry`, que entre por esse sítio, espere 3–4 s e registe `STATE` (chão, `boss_active`, porta fechada, preso na porta) e uma captura.
3. Onde o jogador ficar preso, ou o combate começar antes de chegar ao chão, acrescentar `"floor": <linha do chão>` à entidade `boss` em `data/rooms.json`. Não mudar a lógica de `world.gd`, que já trata disso.
4. Correr também `--seq=allrooms` e `--seq=traps` e confirmar que não há `SCRIPT ERROR`.

Ficheiros a modificar: `scripts/autotest.gd`, `data/rooms.json` (e só em último caso `scripts/world.gd`).
