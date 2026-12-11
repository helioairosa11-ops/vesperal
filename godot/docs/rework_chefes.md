# Rework dos chefes — ao nível da Vael

Objetivo por chefe (o que a Vael já tem):
- pose parada (6), andar com passo completo (8, pesos por distância do pé) e reações (recuar, atordoado);
- cada golpe com 12–16 quadros: preparação legível → golpe com rasto desenhado à mão → seguimento → recuperação;
- golpes novos com coreografia própria e o impacto no quadro certo (pedras, faíscas, tremor, paragem);
- segunda fase a sério: transformação animada (invulnerável), aspeto novo e 2 golpes só dessa fase;
- efeitos vivos (fogo/luz/pó) desenhados ao vivo, nada de imagens coladas;
- teste completo (autotest), vídeo antes/depois.

Processo: folhas no Gemini (fundo verde, 2–3 linhas) → tools/key_sheet.py → tools/build_enemy.py (baseline) →
fases/tempos no script do chefe → autotest → vídeo. ~8–10 imagens por chefe; o Gemini dá ~7 por janela.

Ordem (pedido do Hélio: Gémeos e Caedmon logo a seguir ao Ozias; o cão sai e entra a serpente):

| # | Chefe | Hoje (quadros por golpe) | Golpes novos | 2.ª fase |
|---|-------|--------------------------|--------------|----------|
| 1 | Vael | feito | Procissão, Auto-de-fé | Rito do Fogo (falta arte própria dos 2 golpes e andar em chamas) |
| 2 | Ozias | 3–4 | Cálice Derramado (chuva de luz em leque), Excomunhão (agarra e ergue no ar) | a mitra parte-se, asas de vitral; voa mais baixo e mais depressa |
| 5 | Corvin | 2–4 (lógica nova já feita) | Balada Fúnebre (corda que prende o chão), Dança do Corvo (3 saltos com corte) | parte o alaúde e luta com o braço do alaúde como lança |
| 3 | Gémeos A/B + Fundido | 3–4 (o A anda torto e tem duas espadas) | Tesoura (os dois cruzam golpes), Atropelo (B arremessa A) | o Fundido ganha golpes desenhados |
| 5 | Autómato | 4 | Pistões (golpe duplo a avançar), Fornalha Aberta (sopro em cone) | a couraça salta, fornalha exposta, anda a vapor |
| 6 | Hilde | 3–6 | Forja Viva (arrasta o malho em brasa pelo chão), Têmpera (mergulha-o e salpica) | malho incandescente, avental em chamas |
| 7 | Elowen | 4–6 | Embalo (balança o berço de silvas), Raízes-Mãe (prende e puxa) | as silvas florescem, flores que rebentam em pólen |
| 4 | Caedmon | 3–6 (quadros com duas espadas; o escudo nunca se mexe) | Muralha (avança com o escudo e esmaga contra a parede), Estocada Real; aparar com o escudo animado | escudo rachado, espada a duas mãos |
| 9 | Serpente das Catacumbas (substitui a Matilheira) | nova | sai das paredes e do chão, morde, varre com a cauda, enrola-se | troca de pele, mais rápida |
| 10 | Coveiro | 4–7 | Cova Aberta (o chão abre-se), Pá ao Ombro | já tem folha de fase 2 — redesenhar ao mesmo nível |
| 11 | Mariposa | 5–7 | Espiral (voa em círculo a largar pó), Casulo | asas rasgadas, voo errático |
| 12 | Custódio | 6–8 | Ostensório (raio em cruz), Coroa de Luz | a luz racha-o, núcleo exposto |
| 13 | Sineiro | 8–10 | Badalada Dupla, Corda Partida | o sino racha, ondas mais largas |
| 14 | Carpideira | 8–10 | Véu (some e reaparece a gritar), Procissão de Velas | — |
| 15 | Seraphine | 8 | — (rever quadros e impactos) | — |
| 16 | Aldric | 8–12 | — (rever quadros e impactos das 3 barras) | — |

Pendentes de cenário que entram entre chefes: armadilhas (sino, lâmina, incensário, erupções do chão),
fundo da área inicial (castelo com construções), santuário da Ione (fundo e animações), andar dos zombies magros.

Inimigos: os cães da Muralha foram trocados por corvos (feito).

## Andares novos (feito, 11/12)
Gémeos A/B, Hilde, Caedmon (uma espada), Corvin, Autómato, Sineiro, Aldric e Coveiro: andar de 8 quadros de lado
(contacto, apoio, passagem, impulso) com o desenho do chefe como referência no Gemini; tools/replace_anim.py,
tools/anchor_head.py e tools/measure_stride.py --weights. Falta: Coveiro fase 2 (a arder).

## Lista do Hélio (11/12) — a fazer quando o Gemini renovar
1. Golpes desenhados de todos os chefes, ao nível da Vael (animações de golpe, não só o andar): começar pelo Caedmon
   (uma espada, escudo animado a aparar/empurrar), depois Gémeos, Hilde, Autómato, Corvin, Sineiro, Coveiro, Aldric.
2. Fases: cada chefe com 2.ª fase própria (ver tabela acima).
3. Cenários de fundo: área inicial (castelo com construções, como no Blasphemous) — hoje não combina nada;
   santuário da Ione; rever os fundos de todas as zonas.
4. Rever o jogo todo à procura de objetos/adereços que não são pixel art e trocá-los por pixel art.
5. Armadilhas em pixel art (sino, lâmina, incensário, espinhos, ossos).
