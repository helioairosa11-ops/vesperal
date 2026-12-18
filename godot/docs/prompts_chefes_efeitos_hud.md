# Prompts para o GPT-6.3 Astra: chefes (um prompt por ataque), efeitos e HUD

> **Gerador: GPT-6.3 Astra (geração de imagem do ChatGPT).** Gera **uma imagem por mensagem** e mantém as referências anexadas na mesma conversa, para o chefe/arma ficar igual entre folhas. Se o GPT oferecer **fundo transparente**, pode usar-se em vez do verde #00FF00 (com fundo transparente salta-se o `key_sheet.py`, o PNG já vem recortado). Se o GPT mudar o tamanho do boneco entre quadros, pedir: "keep the exact same scale and baseline in every frame".

O objetivo é que cada chefe tenha **animação fluida e detalhada em cada ataque**, ao nível da Vael (ver `docs/rework_chefes.md`). Os prompts são **um por ataque**: o GPT-6.3 Astra dá mais qualidade com uma só ação por imagem.

## Como usar
1. **Anexar a referência do chefe** à conversa do GPT-6.3 Astra antes de cada prompt: o quadro parado do chefe, tirado de `art/sprites/en_b_<chefe>.png`. Assim o chefe sai igual em todos os quadros.
2. Colar o **CABEÇALHO DOS CHEFES** e depois o prompt do ataque.
3. Os **efeitos** (fogo, luz, ondas, pó) fazem-se numa folha à parte com o **CABEÇALHO DOS EFEITOS** (fundo preto, para mistura aditiva no Godot), nunca desenhados no sprite do chefe.
4. Montagem, com as ferramentas de `godot/tools/`:
   - recortar com `key_sheet.py` (fundo verde);
   - `build_enemy.py`, `replace_anim.py`, `anchor_head.py` e `measure_stride.py` (para os andares);
   - registar em `data/sprites.json`;
   - os tempos e as fases (`wind`/`act`/`rec`) ficam no script do chefe (`scripts/boss_<id>.gd`, dicionário `attacks`). **O quadro do impacto tem de cair no início da fase `act`.**
5. Os nomes entre aspas ("slam", "sweep"...) são os nomes dos ataques no código, para ligar cada folha ao ataque certo.

---

## CABEÇALHO DOS CHEFES (colar antes de cada prompt de ataque)

```
Create an image: a pixel art SPRITE SHEET of ONE boss attack for a 2D side-scrolling dark gothic metroidvania (Blasphemous / Hollow Knight style), for frame-by-frame animation.

BOSS: exactly the character in the attached reference image — same design, colors, proportions, clothing, weapon and details in EVERY frame. Facing RIGHT, side view, full body always visible.

LAYOUT: frames read left to right in a strict grid (one row, or two rows if more than 8 frames), all frames the same size, the boss at the same scale in every frame, feet on the same ground baseline (unless the attack leaves the ground), generous empty space so nothing is cut off (raised weapons, wings, tails).

ANIMATION: smooth, fluid and weighty, 10 to 14 frames: readable anticipation (the player must see the attack coming), a fast strike frame where the whole body commits, follow-through with inertia on cloth, hair, chains and capes, and a recovery back to the idle stance. Consistent volumes, no morphing of the face or body between frames.

STYLE: crisp detailed pixel art, dark muted palette matching the reference, 1-pixel dark outline, shading from the upper left.

DO NOT draw: slash trails, glows, fire, light beams, dust, particles, shockwaves, text, numbers, ground or shadows (effects are added separately in the game engine). Background: flat solid pure green #00FF00 everywhere.
```

## CABEÇALHO DOS EFEITOS (colar antes de cada prompt de efeito)

```
Create an image: a pixel art VISUAL EFFECT animation sheet for a 2D dark gothic metroidvania (Blasphemous style), frames read left to right in a strict grid, all frames the same size, the effect centered at the same anchor in every frame, 8 to 12 frames: birth, peak, dissipation. Crisp pixel art with a limited palette, bright core fading to darker edges, no characters, no text. Background: flat solid pure BLACK #000000 everywhere (it will be blended additively in the engine).
```

---

## 1. O Coveiro (`boss_coveiro.gd`), Cemitério
Referência: coveiro magro e curvado, careca, olheiras, avental/fato de trabalho escuro, pá grande. Fase 2 com folha própria em brasa (`en_b_coveiro_p2`).

- **"slam":** `ROW: the Gravedigger raises the shovel high above his head with both hands (slow, heavy anticipation, body arching back), brings it down vertically into the ground in front of him, back bent and EXPOSED for two frames (his weak spot), then pulls the shovel out of the ground and straightens up.`
- **"sweep":** `ROW: he crouches and swings the shovel low and horizontally across the ground in a wide arc, one foot stepping forward, the shovel blade scraping the ground, follow-through to the other side, recovery.`
- **"clods":** `ROW: he digs the shovel into the ground, scoops a load of earth and throws it forward low along the ground with a strong underarm fling, then shakes off the shovel.`
- **"burrow":** `TWO ROWS: row 1 — he jumps into a grave hole and sinks into the ground shovel-first until only the top of the head disappears; row 2 — he bursts up out of the ground swinging the shovel upward, earth falling off his body.`
- **Fase 2 (transformação):** `ROW: he drops to his knees, clutches his chest, his body cracks with glowing ember veins and his clothes start to smoulder, he rises taller with the shovel now glowing hot.` (com a referência `en_b_coveiro_p2` anexada)
- **Efeitos:** `torrões de terra a voar (8 quadros)` · `pó a levantar no impacto da pá (10)` · `terra a rebentar quando sai do chão (12)` · `brasas e fumo a sair do corpo na fase 2 (loop de 8)`.

## 2. A Serpente das Catacumbas (`boss_matilheira.gd`), Canil
Referência: serpente enorme de escamas cinzentas e osso, cabeça com cristas de espinhos, boca aberta com presas. (A folha `en_b_matilheira` já é a serpente; os golpes no script ainda têm os nomes da antiga Matilheira.)

- **"lunge":** `ROW: the serpent coils back, pulling the head low and back (anticipation), then strikes forward in a long straight lunge with the jaws wide open, the body uncoiling behind it, then pulls back into a coil.`
- **"bite":** `ROW: quick double snap of the jaws at mid height, head darting forward twice, tail rattling.`
- **"leap":** `TWO ROWS: the serpent springs into the air in an arc (coiled like a spring, then fully extended), and slams down head-first onto the ground, coiling again on landing.`
- **"rampage" (fase 2):** `TWO ROWS: the serpent races forward along the ground in a fast slithering S-motion with the head low, crashes into a wall (head recoiling), turns around and slithers back; ends panting with the head on the ground (vulnerable).`
- **"howl" (ponto fraco):** `ROW: the serpent rears up tall, exposing its pale belly scales, head thrown back hissing loudly, hood flaring, holds the pose, then drops back down.`
- **Novos, pedidos pelo dono em `rework_chefes.md`:** `"tail sweep" — a wide sweep with the tail along the ground` · `"burrow" — dives into the floor and erupts from the wall` · `"constrict" — wraps its coils in a circle and squeezes` · `fase 2 "shed skin" — sheds its old skin and comes out paler and faster`.
- **Efeitos:** `pó e pedras quando bate no chão (10)` · `gotas de veneno (8)` · `pedaços de pele a cair na muda (12)`.

## 3. Sir Caedmon, o Escudo da Rainha (`boss_caedmon.gd`), Bastião
Referência: cavaleiro de armadura completa, elmo fechado com pluma vermelha, capa azul-escura, escudo preto com chama, espada longa.

- **"cut":** `ROW: one-handed horizontal sword cut from behind the shield, shield kept up, step forward.`
- **"cut2a" / "cut2b":** `ROW: a two-hit combo — first a rising diagonal cut, then a descending diagonal cut, the shield arm swinging for balance.`
- **"feint":** `ROW: he starts a big overhead swing (exaggerated anticipation), stops halfway, then quickly thrusts low instead.`
- **"combo3a/b/c":** `TWO ROWS: three-hit combo — horizontal cut, backhand cut, and a final overhead slam with both hands on the sword (shield on the back), long recovery.`
- **"thrust":** `ROW: he crouches behind the shield, then lunges forward with a long straight sword thrust over the shield rim.`
- **"bash":** `ROW: he charges forward with the shield in front (shoulder behind it), slams it forward, then recovers.`
- **"volley" (chama os arqueiros):** `ROW: he raises the shield above his head and holds his sword up as a signal, crouching under the shield ("shields up").`
- **Novos (`rework_chefes.md`):** `"wall" — advances behind the shield and pushes the player against the wall` · `"royal thrust"` · `animated shield parry (the shield moves to block)` · `fase 2 — cracked shield, sword held in both hands`.
- **Efeitos:** `faíscas de metal no escudo (8)` · `chuva de flechas a cair (12, em fila)` · `pó do escudo a bater (10)`.

## 4. O Autómato do Fole (`boss_automato.gd`), Forjas
Referência: autómato redondo de cobre e ferro rebitado, fornalha a brilhar no peito, duas chaminés com chama, manómetro, punhos enormes.

- **"punch":** `ROW: the automaton pulls one huge fist back with a hiss of pistons (anticipation, body tilting), punches straight forward, the arm extending on telescopic pistons, then retracts.`
- **"crush":** `ROW: raises both fists above the head, slams them down together on the ground, body bending forward, recovery with steam venting.`
- **"bellows":** `ROW: it plants its feet, the chest furnace door opens and the bellows on its back pump in and out (blowing), body shaking.`
- **"vents":** `ROW: it stomps once and stands still while the chimneys puff (the floor vents fire on the engine side).`
- **Sobreaquecimento (ponto fraco):** `ROW: it staggers, red-hot glowing, steam bursting from joints, falls on one knee exposing the furnace on its back.`
- **Novos:** `"pistons" — a double advancing punch` · `"open furnace" — cone of fire from the chest` · `fase 2 — the armour plates pop off, exposed furnace, moves on steam`.
- **Efeitos:** `jatos de vapor (10)` · `cone de fogo da fornalha (12)` · `fogo a sair das grelhas do chão (coluna, 10)` · `faíscas de rebites (8)`.

## 5. Mestra Hilde, a Ferreira (`boss_hilde.gd`), Forjas
Referência: ferreira musculada, trança ruiva, avental de couro, tenaz à cintura, malho de forja ao ombro.

- **"hammer":** `ROW: she swings the forge hammer from her shoulder in a big overhead arc onto the ground in front, knees bent, braid flying.`
- **"sweep":** `ROW: a low horizontal hammer swing at knee height, spinning her torso, follow-through.`
- **"ingots":** `ROW: she picks red-hot ingots from her apron with tongs and throws them forward in an arc, one after another (3 throws).`
- **"anvil":** `ROW: she points the hammer up at the ceiling and yanks a chain (summoning a falling anvil), then steps back.`
- **"eruption" (fase 2):** `ROW: she slams the hammer into the forge floor with both hands and holds it there while the ground erupts.`
- **"overheat" (ponto fraco):** `ROW: the hammer handle burns her hands, she drops it, shakes her hands in pain and stands exposed.`
- **Tenaz (agarrar):** `ROW: she throws the red-hot tongs on a chain forward, catches something, and pulls it back toward her.`
- **Novos:** `"living forge" — drags the glowing hammer along the ground` · `"tempering" — dunks it and splashes` · `fase 2 — incandescent hammer, apron on fire`.
- **Efeitos:** `colunas de fogo da erupção (12)` · `faíscas do martelo no chão (8)` · `lingote em brasa a rodar (loop 6)` · `bigorna a cair com rasto (8)`.

## 6. A Mãe-Mariposa (`boss_mariposa.gd`), Jardins
Referência: mariposa gigante de asas cinza-violeta rasgadas, corpo peludo escuro, olhos laranja.

- **"dive":** `ROW: the moth folds its wings back and dives diagonally downward at high speed, then flaps hard to pull up.`
- **"swarm":** `ROW: it hovers in place beating its wings rapidly, abdomen pulsing (calling a swarm of small moths).`
- **"dust":** `TWO ROWS: it flies high and shakes its wings violently, then (row 2) lands exhausted on the ground with wings drooping, breathing heavily (vulnerable).`
- **"gust":** `ROW: a single huge wing beat forward, body pushed back by the force.`
- **Voo (loop):** `ROW: 8-frame hovering flight loop, wings in full flap cycle.`
- **Novos:** `"spiral" — flies in a circle dropping dust` · `"cocoon" — wraps itself in silk and bursts out` · `fase 2 — torn wings, erratic flight`.
- **Efeitos:** `nuvem de pó de asas (12)` · `rajada de vento (10)` · `pequenas mariposas (loop 6)`.

## 7. Ama Elowen (`boss_elowen.gd`), Jardins
Referência: ama pálida de cabelo preto comprido e molhado, vestido cinzento esfarrapado com avental, silvas a crescer dos pés.

- **"burrow":** `TWO ROWS: she sinks into the ground among thorny vines (row 1), then bursts out of the ground underneath with arms raised and vines exploding around her (row 2).`
- **"rootwave":** `ROW: she slams both palms on the ground, body bowing forward, hair falling over her face.`
- **"thornring":** `ROW: she spreads her arms wide and spins slowly, dress flaring, thorns rising in a ring around her.`
- **"whip" / "whip2":** `ROW: she lashes a long thorny vine from her arm forward like a whip (two lashes, forehand and backhand).`
- **"vinedash":** `ROW: she dashes forward low across the ground, carried by vines under her feet, arms trailing.`
- **"spores":** `ROW: she cups her hands and blows seeds forward that will burst into dust.`
- **"lullaby":** `ROW: she cradles empty arms as if holding a baby and sways, singing, eyes closed (loopable).`
- **Novos:** `"cradle" — swings a cradle made of brambles` · `"mother roots" — roots grab and pull` · `fase 2 — the brambles bloom, flowers bursting into pollen`.
- **Efeitos:** `onda de raízes a correr pelo chão (12)` · `anel de espinhos a sair do chão (10)` · `sementes a rebentar em pó (10)` · `notas/ar da canção (loop 8, subtil)`.

## 8. O Sineiro (`boss_sineiro.gd`), Torre dos Sinos
Referência: sineiro enorme e encapuzado de roxo, sem cara (só escuridão e olhos), braços enfaixados, sino de bronze verde preso a uma corrente.

- **"swing":** `ROW: he swings the huge bell on its chain in a wide horizontal arc around him, his body leaning against the weight (parrying it makes the bell hit his own head).`
- **"ring":** `ROW: he lifts the bell by the chain and slams it on the ground mouth-down, then strikes it with his fist (the bell rings).`
- **"stomp":** `ROW: he raises one leg high and stomps the ground hard, the whole body shaking.`
- **"charge":** `ROW: he drags the bell behind him and charges forward head-down.`
- **Atordoado:** `ROW: the bell hits his head, he staggers, dizzy, swaying (loopable).`
- **Novos:** `"double toll"` · `"broken rope" — the chain snaps and the bell rolls` · `fase 2 — the bell cracks, wider waves`.
- **Efeitos:** `ondas sonoras do sino (anéis, 10)` · `destroços a cair do teto (8)` · `pó do pisão (10)`.

## 9. Corvin, o Menestrel (`boss_corvin.gd`), Torre dos Sinos — **arte a refazer (o dono não gosta)**
Referência atual: esqueleto de bobo com chapéu de guizos, peito em brasa, alaúde. **Antes de gerar, pedir ao dono como quer o novo Corvin**, para gerar primeiro uma folha de referência nova (pose parada e andar). Os ataques abaixo valem para o desenho novo.

- **"strike" / "strike2":** `ROW: he swings the lute like a club in a horizontal arc, then a backhand swing.`
- **"dive":** `ROW: from a balcony he leaps down in an arc with the lute raised and slams it into the ground on landing (then he is dizzy).`
- **"spin":** `ROW: he spins on one foot with the lute held out, like a whirling dancer.`
- **"fan":** `ROW: he strums the lute hard with a wide arm motion (releasing a fan of notes).`
- **"dance" / "dance2" / "dance3" (Dança do Corvo):** `TWO ROWS: three hopping jumps forward, each one ending with a slicing kick or a cut with the lute neck.`
- **"ballad" (Balada Fúnebre):** `ROW: he plays slowly and sadly, swaying, eyes closed (a string that binds the floor).`
- **"transform" (fase 2):** `ROW: he smashes the lute over his knee, the body of the lute shatters and he keeps the long neck like a spear.`
- **"lance" (fase 2):** `ROW: he thrusts the lute neck forward like a spear in a long lunge.`
- **Efeitos:** `notas musicais em leque (projéteis, 8)` · `onda de som rente ao chão (10)` · `corda luminosa que prende o chão (12)` · `estilhaços de madeira do alaúde (10)`.

## 10. Inquisidora Vael (`boss_vael.gd`), Catedral — referência de qualidade
Referência: inquisidora de armadura com capuz vermelho e máscara de porcelana, candelabro aceso numa mão, arma na outra.

- **"flail" / "flail2":** `ROW: she whirls the flail over her head and brings it down in front (flail2 = second blow, the flail head sinks into the floor).`
- **"stuck":** `ROW: she pulls the flail stuck in the ground with both hands, straining (vulnerable).`
- **"plunge":** `ROW: she leaps up and slams down with the weapon point-first.`
- **"procession" (x3):** `ROW: she walks forward in a solemn ritual stride holding the candelabra high, each step a strike.`
- **"autodafe":** `ROW: she raises the candelabra and points it down at the ground in front, as if lighting a pyre.`
- **"pillars" / "smoke" / "censer":** `ROW: she swings a censer on a chain in a circle, smoke trailing.`
- **"transform" (Rito do Fogo):** `ROW: she kneels, the candelabra flames grow and engulf her cloak, she rises burning.` (**falta arte própria dos 2 golpes da fase 2 e do andar em chamas**)
- **Efeitos:** `muros de fogo a fecharem-se (12)` · `coluna de fogo (10)` · `fumo de incenso (loop 8)`.

## 11. O Custódio de Ouro (`boss_custodio.gd`), Cúpula
Referência: custódia/ostensório dourado vivo, com um olho no centro do sol de raios.

- **"rays":** `ROW: the monstrance slowly rotates its sunburst, the central eye glowing wider, then holds.`
- **"blades":** `ROW: it tilts and flings golden blades from its rays (body recoil).`
- **"smite":** `ROW: it vanishes in light and reappears close, swinging its whole body down like a blade.`
- **"pillars":** `ROW: it rises up and the eye looks down.`
- **"burst":** `ROW: it contracts its rays inward, then expands them violently.`
- **"eclipse":** `ROW: the eye closes and the gold dims to dark bronze (eclipse), only the outline lit.`
- **"blink":** `ROW: it fades out into gold dust and reforms in another place (8 frames).`
- **Novos:** `"ostensory" — cross-shaped beam` · `"crown of light"` · `fase 2 — light cracks, core exposed`.
- **Efeitos:** `raios de sol a girar (12)` · `lâmina de ouro (loop 6)` · `coluna de luz (10)` · `esferas de luz a rebentar (10)` · `pó dourado do teletransporte (10)`.

## 12. Bispo Ozias (`boss_ozias.gd`), Catedral
Referência: bispo morto-vivo de pele azulada, mitra dourada, vestes cor de marfim e ouro em farrapos, báculo, chama azul na mão.

- **"pillars":** `ROW: floating, he raises the crozier high and the blue flame in his hand flares (summoning halos of light).`
- **"shards":** `ROW: he sweeps his free hand in a fan motion, throwing stained-glass shards.`
- **"orb":** `ROW: he cups the blue flame and pushes it forward like an offering (the chalice orb).`
- **"sweep":** `ROW: he lowers the crozier horizontally and sweeps it across (a beam of light at ground or chest height).`
- **"blink":** `ROW: he dissolves into light and reappears.`
- **"excom" (Excomunhão):** `TWO ROWS: he reaches out with a claw-like hand, grabs (invisible) and lifts upward, then throws down.`
- **"transform" (Mitra Partida):** `TWO ROWS: his mitre cracks and splits, stained-glass wings grow from his back, he flies lower and faster.`
- **"chalice" (Cálice Derramado):** `ROW: he tips an invisible chalice forward, pouring light in a fan.`
- **Efeitos:** `auréola de luz a fechar-se (12)` · `cacos de vitral (8)` · `orbe do cálice (loop 6)` · `feixe de luz rente ao chão (10)` · `chuva de luz em leque (12)`.

## 13. Os Gémeos da Guarda (`boss_gemeos.gd`, `boss_gemeos_fused.gd`), Paço Real
Referências: dois guardas de armadura de placas com sobretudo castanho; o A com espada longa, o B com maça de guerra; o Fundido com duas cabeças/elmos, espada à esquerda e maça à direita, fissuras em brasa.

- **Gémeo A (espada):** `"cut"` corte horizontal rápido · `"thrust"` estocada · combo de 2 cortes cruzados.
- **Gémeo B (maça), "maul":** `ROW: overhead mace smash into the ground, slow and heavy.`
- **Gémeo B, "sweep":** `ROW: wide low mace swing.`
- **"charge":** `ROW: shoulder charge forward in armour.`
- **Novos:** `"scissors" — both cross their blows (sheet with the two together)` · `"trample" — B throws A forward`.
- **Fundido, "cut", "slam", "whirl", "charge":** `whirl — spins with both weapons extended like a top`.
- **Fundido, fusão:** `TWO ROWS: the two brothers stagger into each other, armour plates merging, glowing cracks, becoming one two-headed giant (invulnerable animation).`
- **Efeitos:** `racha no chão da martelada (12)` · `pó do remoinho (10)` · `brasas das fissuras (loop 8)`.

## 14. Rei Aldric (`boss_aldric.gd`), Paço Real — chefe final, o mais detalhado
Referência: rei de armadura negra, coroa de ferro, manto de pele, olhos e fissuras em brasa, espadão comprido.

- **"sweep" / "sweep2":** `ROW: two-handed horizontal greatsword sweep, then a reverse sweep, the fur mantle swirling.`
- **"overhead":** `ROW: the king raises the greatsword above the crown and brings it down with crushing force.`
- **"grab":** `ROW: he lunges and grabs with his free gauntlet, lifts and crushes.`
- **"leap":** `TWO ROWS: he leaps high and comes down with the sword plunging into the ground.`
- **"charge":** `TWO ROWS: he charges forward with the sword low; row 2 — he slams into a wall, falls on his back, struggles to rise (vulnerable).`
- **"judgement" (Juízo do Rei):** `ROW: he drives the sword into the ground with both hands and raises his head (deadly waves).`
- **"blink":** `ROW: he dissolves into ash and reforms.`
- **"bloodchain" (Sangria Real):** `ROW: he points his gauntlet forward, a chain shoots out, and he pulls it back, drinking.`
- **"communion":** `ROW: he kneels and prays with the sword before him, healing (loopable, interruptible).`
- **"echo_*" (ecos dos guardiões):** um só prompt — `ROW: he raises his free hand, which burns with the stolen flame of a fallen guardian, and releases it.` (o efeito de cada eco é o padrão do guardião, no Godot).
- **Efeitos:** `ondas do Juízo (12)` · `corrente de sangue (loop 8)` · `cinza do teletransporte (10)` · `aura de cura da comunhão (loop 8)` · `chamas roubadas na mão (loop 6, uma cor por guardião)`.

## 15. O Eco de Seraphine (`boss_seraphine.gd`), secreto, final 3
Referência: rainha fantasma de branco e prata, coroa, véu, rodeada de chamas douradas.

- **"burst":** `ROW: she opens her arms and releases light.`
- **"lance":** `ROW: she forms a spear of light and throws it.`
- **"embrace":** `ROW: she glides forward with open arms to embrace.`
- **"beams":** `ROW: she raises her hands to the sky.`
- **"stoptime":** `ROW: she claps her hands slowly and everything freezes; she remains still, only her veil moving.`
- **"rewind":** `ROW: she moves backward through her previous poses with a ghostly afterimage.`
- **Efeitos:** `lanças de luz suspensas (loop 6)` · `raios do céu (10)` · `ondas de tempo, anel cinzento (12)` · `chamas douradas do corpo (loop 8)`.

## 16. A Carpideira (`boss_carpideira.gd`), errante
Referência (manter, decisão do dono): carpideira de preto com **máscara de porcelana branca e coroa de velas**, braços longos e pálidos, coração vermelho com alfinetes.

- **"scream":** `ROW: she throws her head back and screams, arms wide, body trembling, candles on her crown flaring.`
- **"tears":** `ROW: she bows her head and weeps, wax tears dripping from the mask.`
- **"grab":** `ROW: her long arms shoot forward to embrace and pull back.`
- **"rosary":** `ROW: she swings a long rosary low along the ground like a whip.`
- **Novos:** `"veil" — vanishes and reappears screaming` · `"candle procession"`.
- **Efeitos:** `anéis do grito (12)` · `lágrimas de cera a cair e a queimar (8)` · `chamas das velas da coroa (loop 6)`.

---

## HUD: medalhão do Lume e ícone da cinza (pedido do dono: "não parecem nada com a arte do jogo")

O que se troca:
- o **medalhão de fogo** fixo ao lado da barra de vida, em cima à esquerda (`hud.gd`, arte em `art/ui/hud_*`);
- o **jarro/urna** que mostra a cinza, que é o dinheiro do jogo.

Têm de ficar em **pixel art, no mesmo estilo da barra de vida e dos círios**.

**Medalhão do Lume**, que mostra o Lume do feitiço, de vazio a cheio:
```
Create an image: pixel art HUD element for a dark gothic metroidvania (Blasphemous style), crisp pixels, 1-pixel dark outline, muted dark palette with ember orange. A round ornate wrought-iron reliquary medallion with thorny spikes around the rim and a small gothic cross on top, holding a sacred flame inside a dark glass window. Show 5 versions side by side in a row, same size and position: (1) empty — cold dark glass with a tiny dying ember, (2) a small flame, (3) a medium flame, (4) a large flame, (5) full — a bright flame filling the glass with warm light on the iron. No text. Flat solid pure green #00FF00 background.
```

**Ícone da cinza (dinheiro)**:
```
Create an image: pixel art HUD currency icon for a dark gothic metroidvania (Blasphemous style), crisp pixels, 1-pixel dark outline, small and readable at 32 pixels. A small bone-and-iron reliquary box with its lid slightly open, a handful of grey ash with a few glowing ember sparks inside, faint smoke rising. Show 3 versions in a row: closed, half open with embers, open with bright embers (used when ash is gained). No text. Flat solid pure green #00FF00 background.
```

Depois de gerar:
- recortar com `tools/key_sheet.py`;
- substituir os ficheiros em `art/ui/` que o `hud.gd` usa (procurar `hud_` em `hud.gd`), guardando cópia dos antigos;
- o Lume cheio/vazio escolhe o quadro pelo valor de `GameState.lume`;
- mostrar capturas ao dono antes de fazer commit.
