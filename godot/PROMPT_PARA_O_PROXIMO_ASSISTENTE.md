# Prompt para colar no próximo assistente

Copia tudo o que está abaixo da linha e cola na conversa nova.

---

Vais continuar o desenvolvimento do meu jogo **Vesperal: A Última Chama**, um metroidvania 2D em pixel art, sombrio e barroco (estilo Blasphemous / Hollow Knight / Dark Souls), feito em **Godot 4.7.2**.

- Repositório: https://github.com/helioairosa11-ops/vesperal (branch `main`). O projeto Godot está na pasta `godot/`. A raiz tem a versão web antiga em JavaScript, que só serve de referência.
- **Antes de mexer em qualquer ficheiro, lê por esta ordem:**
  1. `godot/GAME_MASTER_DOCUMENT.md` — história, personagens, chefes, zonas, mecânicas, direção artística, estrutura técnica e as minhas decisões.
  2. `godot/REMAINING_TASKS.md` — o que está mesmo feito, o que está a meio, os bugs conhecidos e as tarefas por prioridade, com a próxima tarefa exata.
  3. `godot/NEXT_ASSISTANT.md` — como abrir, correr e testar, e as regras para não estragar o que existe.
  4. `godot/docs/rework_chefes.md` — plano dos chefes.

Regras importantes:
- Não reescrevas sistemas que já funcionam; faz mudanças pequenas e ligadas à arquitetura que existe (`world.gd`, `room.gd`, `player.gd`, `enemy.gd`, `boss.gd`, `ui.gd`).
- Não troques arte, música ou decisões artísticas sem me perguntar. Tudo em **pixel art** coerente com a protagonista. A arte nova é gerada na **Gemini** e montada com as ferramentas de `godot/tools/`.
- Testa sempre com os testes automáticos (`godot --path godot -- --autotest --seq=...`) e mostra-me **capturas do jogo** antes de dizeres que está feito.
- Commits em português, **sem qualquer menção a IA** (nem Claude, nem GPT, nem co-autores), nem créditos a IA no jogo ou no README.
- Fala comigo em português, com frases curtas e simples.

**Primeira tarefa:** deixar o **inventário e o menu de pausa mais limpos e bonitos**. Não gosto da moldura oval à volta do retrato do objeto (é exagerada) e o painel tem informação a mais. Os detalhes estão em `REMAINING_TASKS.md`, P1 ponto 0. Depois segue a ordem de `REMAINING_TASKS.md`.
