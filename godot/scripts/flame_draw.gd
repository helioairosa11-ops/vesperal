extends RefCounted
## Fogo vivo em pixel art desenhado ao vivo (sem imagem colada): línguas de chama feitas de linhas de 1 unidade,
## cada uma com o seu ritmo, a ondular, mais quentes no meio, coladas ao chão. Usado no fogo no chão,
## nas ondas de fogo e nos muros da pira.

const C_EDGE := Color(0.55, 0.08, 0.04)    # vermelho escuro da orla
const C_BODY := Color(0.93, 0.33, 0.07)    # laranja
const C_HOT := Color(1.0, 0.66, 0.16)      # amarelo-laranja
const C_CORE := Color(1.0, 0.93, 0.62)     # núcleo quase branco

## uma língua de chama: base em (x, y) no chão, largura w, altura h; ph = fase própria
static func tongue(ci: CanvasItem, x: float, y: float, w: float, h: float, t: float, ph: float, a := 1.0) -> void:
	if h < 1.0 or w < 1.0:
		return
	var rows := int(ceil(h))
	# a ponta oscila e a chama "respira"
	var lick := sin(t * 9.0 + ph * 3.1) * 0.5 + sin(t * 15.0 + ph * 7.3) * 0.25
	for r in rows:
		var k := float(r) / float(rows)            # 0 = base, 1 = ponta
		# perfil de chama: barriga em baixo e ponta fina e curva
		var hw := w * 0.5 * pow(1.0 - k, 1.15) * (1.0 + 0.35 * sin(k * PI)) * (1.0 + 0.1 * sin(t * 11.0 + ph + k * 5.0))
		if hw < 0.5:
			continue
		var sway := (lick * 2.6 + sin(t * 6.0 + ph * 2.0 + k * 3.0) * 1.4) * k * k
		var cx := roundf(x + sway)
		var yy := roundf(y - r - 1)
		var fa := a * (1.0 - pow(k, 3.0) * 0.6)
		# orla: laranja em baixo, vermelho escuro a subir
		var outer := C_BODY.lerp(C_EDGE, clampf(k * 1.3, 0.0, 1.0))
		var ow := maxf(1.0, roundf(hw * 2.0))
		ci.draw_rect(Rect2(cx - floorf(ow / 2.0), yy, ow, 1.0), Color(outer, fa))
		# meio quente só na parte de baixo
		var mw := roundf(hw * 1.15)
		if mw >= 1.0 and k < 0.6:
			ci.draw_rect(Rect2(cx - floorf(mw / 2.0), yy, mw, 1.0), Color(C_BODY.lerp(C_HOT, 1.0 - k / 0.6), fa))
		var cw := roundf(hw * 0.55)
		if cw >= 1.0 and k < 0.32:
			ci.draw_rect(Rect2(cx - floorf(cw / 2.0), yy, cw, 1.0), Color(C_HOT.lerp(C_CORE, 1.0 - k / 0.32), fa))

## fogo rasteiro num retângulo (largura w a partir de x0, chão em y); grow 0..1 faz nascer/apagar
static func floor_fire(ci: CanvasItem, x0: float, y: float, w: float, hmax: float, t: float, seed_v: float, grow := 1.0) -> void:
	var n := maxi(2, int(w / 8.0))
	# brasa no chão por baixo das chamas
	ci.draw_rect(Rect2(roundf(x0), roundf(y - 1), roundf(w), 1.0), Color(1.0, 0.45, 0.1, 0.85 * grow))
	ci.draw_rect(Rect2(roundf(x0 + 1), roundf(y - 2), roundf(w - 2), 1.0), Color(0.75, 0.16, 0.05, 0.6 * grow))
	for i in n:
		var ph := seed_v * 13.7 + i * 2.39
		var fx := x0 + (i + 0.5) * w / n + sin(ph * 5.1) * 1.5
		# cada língua cresce e encolhe no seu tempo; as do meio são mais altas
		var mid := 1.0 - absf((i + 0.5) / n - 0.5) * 1.1
		var hh := hmax * (0.45 + 0.55 * (0.5 + 0.5 * sin(t * (3.0 + fmod(ph, 2.0)) + ph))) * (0.55 + 0.45 * mid) * grow
		tongue(ci, fx, y - 1, 8.0 + 3.0 * mid, hh, t, ph)
