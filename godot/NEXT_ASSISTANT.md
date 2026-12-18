# Instruções para o próximo assistente (Vesperal, versão Godot)

Lê por esta ordem: `GAME_MASTER_DOCUMENT.md` → `REMAINING_TASKS.md` → `docs/rework_chefes.md` → este ficheiro.

## 1. Obter, abrir e executar
1. Clonar o repositório: `git clone https://github.com/helioairosa11-ops/vesperal` (branch `main`). O projeto Godot está em `vesperal/godot/`.
2. Instalar o **Godot 4.7.2 stable** (a mesma versão; não atualizar o projeto para outra versão sem autorização).
3. Abrir `godot/project.godot` no editor. Da primeira vez o Godot importa cerca de 350 MB de recursos; é normal demorar alguns minutos.
   Sem editor: `godot --headless --path godot --import`.
4. Correr: **F5** no editor, ou `godot --path godot`.
5. Teclado: A/D ou setas (andar), Espaço/Z (saltar), J/X (atacar), K/V (pesado), L/Shift/C (esquiva), I/B (parry), F (curar), Q (feitiço), E (interagir), Tab, M e Esc (inventário, mapa e pausa).

## 2. Testar (obrigatório antes de cada entrega)
- Testes automáticos: `godot --path godot -- --autotest --seq=<sequência>`. Em Linux sem ecrã, usar `xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot --rendering-driver opengl3 -- --autotest --seq=<sequência>`.
  - A variável `SHOTS=<pasta>` define onde ficam as capturas e o `log.txt`.
  - Sequências úteis: `allrooms` (todas as salas), `traps`, `fight_<chefe>`, `ozias_entry`, `grasscheck`, `covcheck`, `moves`, `weapon`, `arenas`.
  - Procurar no output `SCRIPT ERROR`, `Parse Error` e `Invalid`. **Uma entrega só está pronta com zero erros de script.**
- Ver sempre as capturas antes de dizer que uma mudança visual está boa. O dono julga pela imagem.
- Para algo novo, acrescentar uma sequência em `scripts/autotest.gd` (no bloco `if seq == ... elif ...`), em vez de testar só "a olho".

## 3. Como desenvolver sem estragar o que existe
- **Não reescrever sistemas que já existem.** `world.gd`, `room.gd`, `enemy.gd`, `player.gd`, `boss.gd` e `ui.gd` concentram muita lógica afinada (muitas vezes portada 1:1 do jogo web). Faz alterações pequenas e localizadas, e lê a função inteira e quem a chama antes de mudar.
- **Ligar tudo à arquitetura existente:**
  - um inimigo novo é um `kind` em `ENEMY_KINDS` (`world.gd`) com `_think_<kind>` em `enemy.gd` e folha em `data/sprites.json`;
  - um chefe novo é `scripts/boss_<id>.gd` (estende `boss.gd`) e uma entidade `{"t":"boss","boss":"<id>","trigger":..,"floor":..}` em `data/rooms.json`;
  - um texto novo é uma chave nos 4 ficheiros `data/lang_*.json` (ou `lang_extra_*`), usada com `Data.t()`;
  - um som novo é um ficheiro em `audio/sfx` mais `Audio.sfx()`, com o crédito acrescentado ao `README.md` da raiz.
- **Dados:** `data/*.json` foram gerados do jogo web por `tools/export_godot_data.py` (na raiz), mas **já foram editados à mão no Godot**. **Não voltes a gerá-los**, ou perdes as alterações.
- **Arte:**
  - Não substituir assets originais sem autorização do dono. Antes de mudar uma folha ou pintura, guardar uma cópia, mostrar o antes e o depois, e só depois fazer commit.
  - Tudo em pixel art coerente com a protagonista (`art/sprites/hero2*.png`). Arte nova vem da **Gemini** (folhas com fundo verde ou magenta). A montagem usa `tools/key_sheet.py`, `tools/build_enemy.py`, `tools/replace_anim.py`, `tools/anchor_head.py`, `tools/measure_stride.py` e `tools/compact_sheet.py`; os frames, a escala e as âncoras vão para `data/sprites.json`.
  - Efeitos e ambiente com nós do Godot (partículas, shaders, AnimationPlayer, tweens), não com formas desenhadas em `_draw()`.
  - Luzes de fundo estáveis (sem piscar).
  - `tools/pixelize_sheet.py` só funcionou bem no Coveiro. Noutras folhas estragou cores e detalhe; não o uses em massa.
- **Decisões fixas** (ver o documento mestre, §10): protagonista com as animações antigas, Carpideira com máscara de porcelana e coroa de velas, Serpente em vez da Matilheira, sem créditos a IA.
- **Git:** commits em português, descritivos, **sem qualquer menção a Claude, GPT ou IA** (nem em co-autores). Autor: `helioairosa11-ops <342433293+helioairosa11-ops@users.noreply.github.com>`. O dono trabalha na `main` e quer uma versão jogável publicada depois de cada etapa.
- **Arquivos grandes:** o GitHub não aceita ficheiros acima de 100 MB. A exportação Web serve as músicas à parte, na pasta `music/` ao lado da página.

## 4. Como falar com o dono
- Português. Frases curtas, sem jargão.
- Mostrar sempre imagens do resultado (capturas do jogo) e dizer honestamente o que ainda está mal.
- Quando pedir várias coisas de uma vez, fazer primeiro os bugs que impedem de jogar e depois o resto, pela ordem de `REMAINING_TASKS.md`.
- Não dizer que algo está feito sem ter testado.

## 5. Verificação feita nesta entrega (18/12/2026)
- O projeto abre e importa no Godot 4.7.2 (importação headless completa, sem erros).
- `allrooms`, `traps`, `fight_ozias`, `ozias_entry`, `grasscheck` e `covcheck` correram sem `SCRIPT ERROR`.
- As referências `res://` em `.tscn`, `.gd`, `.tres` e `project.godot` existem todas (as 7 aparentes faltas são caminhos montados em código, como `res://scripts/boss_%s.gd`).
- Erros por resolver: ver `REMAINING_TASKS.md`, secção A, "Problemas e bugs conhecidos".
