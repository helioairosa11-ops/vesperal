# Prompts para o GPT-6.3 Astra: moveset de cada arma (folhas de sprites da protagonista)

> **Gerador: GPT-6.3 Astra (geração de imagem do ChatGPT).** Gera **uma imagem por mensagem** e mantém as referências anexadas na mesma conversa, para o chefe/arma ficar igual entre folhas. Se o GPT oferecer **fundo transparente**, pode usar-se em vez do verde #00FF00 (com fundo transparente salta-se o `key_sheet.py`, o PNG já vem recortado). Se o GPT mudar o tamanho do boneco entre quadros, pedir: "keep the exact same scale and baseline in every frame".

Para gerar, no GPT-6.3 Astra, as animações de ataque do Desperto com cada uma das 6 armas, **seguindo o desenho dos ícones do inventário** (`art/icons/w_*.png`, folha original em `tools/art_src/icons_gemini_1.png`).

## Como usar
1. **Uma imagem por prompt.** Cada prompt pede no máximo 3 filas (3 golpes), para o GPT-6.3 Astra não perder qualidade.
2. **Anexar sempre duas referências** à conversa do GPT-6.3 Astra antes do prompt:
   - a folha da protagonista (`art/sprites/hero2.png`, ou uma captura dela parada);
   - o ícone da arma (`art/icons/w_<arma>.png`).
   Com as duas imagens anexadas, a cara, a capa e a arma saem iguais em todos os quadros.
3. Colar o **CABEÇALHO COMUM** e, logo a seguir, o prompt da imagem (estão em inglês porque o GPT-6.3 Astra segue melhor).
4. Depois de gerar, passar pelo pipeline de sempre:
   - recortar a folha com `tools/key_sheet.py` (fundo verde);
   - montar com `tools/replace_anim.py` e `tools/anchor_head.py`, com a cabeça e os pés alinhados entre quadros;
   - registar no `data/sprites.json` (folha `hero2_<arma>`);
   - acertar os tempos em `scripts/weapons.gd` (`MOVES`): o quadro do impacto tem de cair na fase `act`.
5. **Os efeitos (rasto do golpe, faíscas, onda) não vão no sprite:** fazem-se no Godot (`vfx/slash_vfx.tscn`, `vfx/spirit_wave.tscn`). Os prompts pedem sprites limpos.

Fluidez: cada golpe tem **6 a 9 quadros** com antecipação, golpe, seguimento e recuperação, que é o que dá o aspeto de Blasphemous/Hollow Knight. Hoje os golpes têm 2–4 quadros.

---

## CABEÇALHO COMUM (colar antes de cada prompt)

```
Create an image: a pixel art SPRITE SHEET for a 2D side-scrolling dark gothic metroidvania (Blasphemous / Hollow Knight style), for frame-by-frame animation.

CHARACTER (identical in every frame, use the attached character reference): "The Awakened", a slim adult hooded warrior, realistic proportions (not chibi), deep crimson hooded cloak with a frayed hem that trails behind and reacts to movement, a smooth white porcelain mask with dark eye slits under the hood, a small glowing orange ember heart on the chest, dark brown leather armor with straps and a wrapped waist sash, dark leather gloves and boots.

WEAPON: exactly the weapon in the attached weapon icon, same shape, colors and details, drawn at the correct scale in the hands.

LAYOUT: each ROW is ONE attack, frames read left to right, all frames the same size in a strict grid, character facing RIGHT, side view, full body always visible, feet on the same ground baseline in every frame (except jumping attacks), same character scale in every frame (about 96 pixels tall), generous empty space around the character so the weapon is never cut off.

ANIMATION QUALITY: smooth, fluid, weighty animation with clear key poses: anticipation (wind-up), strike (fastest frame, body fully committed), follow-through (weapon continues past the target, cloak and sash swing with inertia), recovery (back toward a guard stance). Use overlapping motion on the cloak, hood and sash. Consistent volumes between frames, no morphing of the face or body.

STYLE: crisp pixel art, limited dark palette (crimson, bone white, rusty brown, iron grey, ember orange), dark 1-pixel outline, soft shading from the upper left.

DO NOT draw: slash trails, motion lines, sparks, glow effects, text, numbers, labels, ground, shadows. Background: flat solid pure green #00FF00 everywhere.
```

---

## 1. Lâmina do Desperto (`desperto`): espada equilibrada
Ícone: espada longa e fina, antiga, punho de couro gasto, runas em brasa na lâmina, guarda simples e pomo em argola. **Uma mão**, ritmo médio.

**Imagem 1/4: combo no chão (l1, l2, l3)**
```
ROW 1 (8 frames) — "l1": quick horizontal slash. Starts in guard stance (sword held low in the right hand, left hand forward), small step forward, draws the sword back to the left hip, sweeps it horizontally across chest height to the right, blade ends extended past the body, short recovery back to guard.
ROW 2 (8 frames) — "l2": rising diagonal backhand slash continuing from l1: the sword starts low behind, the hero twists the torso and cuts upward diagonally from low-front to high-back, cloak swirls around the legs, recovery with the sword resting on the shoulder.
ROW 3 (9 frames) — "l3" finisher: big committed overhead cut. Long anticipation (sword raised high behind the head with both hands, body leaning back), a lunging step forward, the blade comes down in a full arc to the ground in front, knees bent, cloak flying forward, hold the impact pose for one frame, slow recovery standing up.
```

**Imagem 2/4: golpes no ar e direcionais (air, up, down)**
```
ROW 1 (7 frames) — "air": jumping horizontal slash in mid-air, legs tucked, cloak floating upward, sword sweeps in front of the body from back to front.
ROW 2 (7 frames) — "up": upward slash from the ground: crouches slightly, then swings the sword in an arc straight above the head, body stretched upward on the toes, recovery.
ROW 3 (7 frames) — "down" (pogo, in the air): blade pointed straight down below the feet, hero curled above it, stab downward, slight bounce pose at the end.
```

**Imagem 3/4: pesado, agachado e queda (heavy, crouch, plunge)**
```
ROW 1 (9 frames) — "heavy" charged attack: deep stance, sword dragged behind and low, body trembling with tension (3 charge frames with the ember heart glowing brighter), then an explosive wide horizontal cleave with a big forward lunge, long follow-through spinning half around, recovery.
ROW 2 (6 frames) — "crouch": low crouching thrust/slash at ankle height, one knee almost on the ground.
ROW 3 (7 frames) — "plunge": falling attack from high: sword held in both hands pointing down, body vertical, lands with knees bent and blade driven into the ground.
```

**Imagem 4/4: defesa e contra-ataque (parry, guard, riposte)**
```
ROW 1 (6 frames) — "parry": fast deflection: sword snaps up diagonally in front of the face, body leans slightly back, then a small rebound pose (this is the moment of a perfect parry).
ROW 2 (4 frames) — "guard": holding guard, sword raised across the body, small breathing motion, cloak moving slightly (loopable).
ROW 3 (9 frames) — "riposte": after a parry, a lightning-fast lunge forward with a deep thrust straight through the target at chest height, then the sword is pulled back with a turning slash, recovery.
```

---

## 2. Navalhas (`navalhas`): duas adagas curvas, muito rápidas
Ícone: duas adagas curvas cruzadas, punhos de couro enrolado com fitas de pano. **Uma em cada mão**, combo de 4 golpes muito rápidos e golpe final duplo. Pouco alcance, muito movimento de corpo.

**Imagem 1/3: combo (l1, l2, l3, l4)**
```
Use the attached twin curved daggers: one dagger in EACH hand.
ROW 1 (6 frames) — "l1": fast right-hand horizontal slash, light body twist, very short anticipation.
ROW 2 (6 frames) — "l2": immediate left-hand horizontal slash in the opposite direction, body spins the other way, ribbons on the grips trailing.
ROW 3 (9 frames) — "l3 + l4": "l3" a quick right-hand upward cut (3 frames), then "l4" the finisher: hero dashes forward low and performs a double cross slash with both daggers at once (arms crossing in an X in front of the chest, then opening wide), cloak whipping behind, recovery crouched.
```

**Imagem 2/3: no ar e direcionais (air, air2, up, down)**
```
Use the attached twin curved daggers: one dagger in EACH hand.
ROW 1 (8 frames) — "air" + "air2": in mid-air, a spinning slash with the right dagger (4 frames) followed by a spinning slash with the left dagger (4 frames), body rotating like a top, cloak wrapping around.
ROW 2 (6 frames) — "up": both daggers slash upward over the head in a V shape.
ROW 3 (6 frames) — "down": in the air, both daggers pointed down, hero dives feet-first stabbing below.
```

**Imagem 3/3: defesa e contra-ataque (parry, guard, riposte)**
```
Use the attached twin curved daggers: one dagger in EACH hand.
ROW 1 (5 frames) — "parry": both daggers crossed in an X in front of the face to catch a blow, small push-back.
ROW 2 (4 frames) — "guard": low agile stance, daggers held reverse-grip, light bouncing on the toes (loopable).
ROW 3 (9 frames) — "riposte": three lightning stabs in sequence while dashing forward (right, left, right), ending with both daggers pulled back to the sides.
```

---

## 3. Malho (`malho`): malho de guerra enorme, lento e esmagador
Ícone: martelo de guerra de ferro, cabeça com espigões, cabo longo enrolado em couro. **Duas mãos**, dois golpes lentos e pesados com onda de choque. O peso tem de se ver em todo o corpo.

**Imagem 1/3: combo (l1, l2)**
```
Use the attached spiked iron war maul, held with BOTH hands. Show its heavy weight in the whole body.
ROW 1 (9 frames) — "l1": slow heavy side swing: the hero drags the maul back with effort (body leaning back, knees bent), then swings it around horizontally at waist height with the whole body rotating, follow-through pulling the hero half a step forward, the maul head dropping toward the ground at the end, slow recovery lifting it.
ROW 2 (9 frames) — "l2": overhead smash: the hero heaves the maul up over the head (2 slow frames, arms shaking), leaps slightly, slams it straight down into the ground in front, knees deeply bent, cloak flying up from the impact, hold the impact frame, recovery pulling the maul out of the ground.
```

**Imagem 2/3: no ar, pesado e queda (air, heavy, plunge)**
```
Use the attached spiked iron war maul, held with BOTH hands.
ROW 1 (7 frames) — "air": in mid-air, the hero swings the maul downward in a big vertical arc in front of the body.
ROW 2 (9 frames) — "heavy" charged: the hero spins once completely around with the maul extended (whirlwind), the momentum lifting the cloak, ending in a ground slam.
ROW 3 (7 frames) — "plunge": falling from above with the maul raised overhead, smashing into the ground on landing, crouched impact pose.
```

**Imagem 3/3: defesa e contra-ataque (parry, guard, riposte)**
```
Use the attached spiked iron war maul, held with BOTH hands.
ROW 1 (6 frames) — "parry": the hero lifts the maul's haft horizontally to block above the head, absorbing the blow, then shoves it forward.
ROW 2 (4 frames) — "guard": maul resting diagonally in front of the body, head on the ground, hero leaning on it (loopable).
ROW 3 (9 frames) — "riposte": a brutal upward uppercut swing with the maul from the ground to above the head, lifting the hero onto the toes, then the weight pulls the maul back down behind.
```

---

## 4. Alabarda (`alabarda`): haste longa, estocadas e varridas
Ícone: alabarda alta, lâmina de machado ornamentada com ponta de lança, cabo escuro de madeira com anéis de ferro. **Duas mãos**, alcance muito longo: estocadas a direito e varridas largas.

**Imagem 1/3: combo (l1, l2, l3)**
```
Use the attached ornate halberd, held with BOTH hands, long reach.
ROW 1 (7 frames) — "l1": straight long thrust forward with the spear point, front foot stepping in, the shaft sliding through the hands, quick pull back.
ROW 2 (8 frames) — "l2": second thrust slightly higher, then a twist of the wrists turning the axe blade outward.
ROW 3 (9 frames) — "l3": wide sweeping arc: the hero turns the hips and swings the axe blade in a huge horizontal half-circle at chest height, the shaft fully extended, cloak spinning, recovery bringing the halberd back upright.
```

**Imagem 2/3: no ar e direcionais (air, up, down)**
```
Use the attached ornate halberd, held with BOTH hands.
ROW 1 (7 frames) — "air": in mid-air, a downward diagonal chop with the axe blade.
ROW 2 (7 frames) — "up": thrust straight upward with the spear point above the head, body stretched.
ROW 3 (6 frames) — "down": in the air, spear point aimed straight down below the feet, hero riding on top of the shaft.
```

**Imagem 3/3: pesado e defesa (heavy, parry, riposte)**
```
Use the attached ornate halberd, held with BOTH hands.
ROW 1 (9 frames) — "heavy" charged: the hero plants the back foot, pulls the halberd far back, then lunges forward with a very long running thrust, body almost horizontal, recovery.
ROW 2 (6 frames) — "parry": the shaft rotated vertically in front of the body to deflect, small push.
ROW 3 (9 frames) — "riposte": hook the target with the axe blade and pull toward the hero, then a spinning thrust forward.
```

---

## 5. Lâmina do Espírito (`espirito`): espada fantasma, golpes fluidos
Ícone: espada translúcida azul-pálida, com fiapos de luz à volta. **Uma mão.** Os golpes são suaves e "a flutuar", e o terceiro solta uma onda (a onda é do Godot, `vfx/spirit_wave.tscn`, não vai no sprite).

**Imagem 1/3: combo (l1, l2, l3)**
```
Use the attached ghostly translucent pale-blue spirit sword (keep it translucent pale blue in every frame, but draw NO glow effects or trails around it).
ROW 1 (8 frames) — "l1": graceful flowing horizontal slash, the hero's movements are smooth and weightless, cloak floating slowly as if underwater.
ROW 2 (8 frames) — "l2": elegant spinning backhand slash, the hero turns fully around in place, cloak flowing in a spiral.
ROW 3 (9 frames) — "l3": the hero raises the spirit sword vertically in front of the face as if praying (2 frames, the ember heart glowing), then sweeps it forward in a wide arc and holds the arm extended toward the target (this is when the spirit wave is released), slow recovery.
```

**Imagem 2/3: no ar e direcionais (air, up, down)**
```
Use the attached translucent pale-blue spirit sword (no glow effects).
ROW 1 (7 frames) — "air": floating mid-air slash, legs trailing, cloak flowing upward.
ROW 2 (7 frames) — "up": upward crescent cut over the head.
ROW 3 (6 frames) — "down": in the air, the sword held point-down below the feet.
```

**Imagem 3/3: defesa e contra-ataque (parry, guard, riposte)**
```
Use the attached translucent pale-blue spirit sword (no glow effects).
ROW 1 (6 frames) — "parry": the sword flicks up in front of the body, the hero leans back gracefully.
ROW 2 (4 frames) — "guard": calm stance, sword held vertically in front of the mask, cloak floating slowly (loopable).
ROW 3 (9 frames) — "riposte": a gliding dash forward with a long straight thrust, the hero almost floating above the ground, then a turning slash.
```

---

## 6. Montante (`montante`): espadão real a duas mãos, golpes largos e pesados
Ícone: espadão real, lâmina longa, guarda dourada, gema vermelha. **Duas mãos**, golpes largos e lentos com grande alcance. O peso nota-se, mas é mais elegante do que o malho.

**Imagem 1/3: combo (l1, l2, l3)**
```
Use the attached royal two-handed greatsword (gold crossguard, red gem), held with BOTH hands, long heavy blade.
ROW 1 (9 frames) — "l1": wide horizontal cleave: blade carried low behind the right hip, the hero rotates the whole torso and sweeps it across in a huge arc at waist height, follow-through to the left shoulder, recovery.
ROW 2 (9 frames) — "l2": reverse diagonal cleave rising from low-left to high-right, the weight carrying the hero a step forward, cloak and sash whipping.
ROW 3 (9 frames) — "l3" finisher: the greatsword lifted high above the head with both hands (long anticipation), a jump forward and a crushing vertical cleave down to the ground, deep lunge pose, hold the impact frame, slow recovery dragging the blade back.
```

**Imagem 2/3: no ar, pesado e queda (air, heavy, plunge)**
```
Use the attached royal two-handed greatsword, held with BOTH hands.
ROW 1 (7 frames) — "air": mid-air wide horizontal cleave, the blade's weight turning the body.
ROW 2 (9 frames) — "heavy" charged: the hero holds the greatsword vertically in front of the body (charge frames, ember heart glowing), then a 360-degree spinning cleave with the blade fully extended, ending with the point resting on the ground.
ROW 3 (7 frames) — "plunge": falling with the greatsword point-down held in both hands, driving it into the ground on landing.
```

**Imagem 3/3: defesa e contra-ataque (parry, guard, riposte)**
```
Use the attached royal two-handed greatsword, held with BOTH hands.
ROW 1 (6 frames) — "parry": the flat of the blade raised diagonally across the body to deflect, hero bracing with the back leg.
ROW 2 (4 frames) — "guard": the greatsword held upright in front of the body, point up, cloak moving slightly (loopable).
ROW 3 (9 frames) — "riposte": a powerful thrust forward with both hands, then lifting the blade and cutting down in a heavy diagonal.
```

---

## Verificação de cada folha (antes de usar no jogo)
- A cara (máscara branca), a capa vermelha e a brasa no peito são iguais em todos os quadros.
- A arma é igual ao ícone do inventário e tem sempre o mesmo tamanho.
- Os pés ficam na mesma linha (menos nos golpes no ar) e nada está cortado nas bordas.
- O quadro do impacto é claro (corpo todo comprometido) e há quadros de seguimento e recuperação.
- Se o GPT-6.3 Astra juntar efeitos (rastos, brilho), pedir de novo com "no slash trails, no glow".
