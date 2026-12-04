extends RefCounted
## Folha de efeitos de ataque em pixel art (tools/gen_fx_atk.py): 1 píxel = 1 unidade do mundo.
## Camadas "slash", "burst", "orb", "ring" são brancas para tingir; "slashc" e "orbc" são o núcleo fixo.

const ROWS := {"slash": {"y": 0, "n": 6, "w": 96, "h": 96}, "slashc": {"y": 96, "n": 6, "w": 96, "h": 96}, "burst": {"y": 192, "n": 5, "w": 40, "h": 40}, "orb": {"y": 232, "n": 4, "w": 20, "h": 20}, "orbc": {"y": 252, "n": 4, "w": 20, "h": 20}, "ring": {"y": 272, "n": 5, "w": 96, "h": 24}, "glow": {"y": 296, "n": 1, "w": 32, "h": 32}, "cut": {"y": 328, "n": 4, "w": 56, "h": 16}, "cutc": {"y": 344, "n": 4, "w": 56, "h": 16}, "rock": {"y": 360, "n": 8, "w": 12, "h": 12}, "smoke": {"y": 372, "n": 6, "w": 32, "h": 32}}
static var tex: Texture2D
static var glow_tex: AtlasTexture

static func sheet() -> Texture2D:
	if tex == null:
		tex = load("res://art/sprites/fx_atk.png")
	return tex

## brilho em degraus com pontilhado (substitui o gradiente liso)
static func glow() -> Texture2D:
	if glow_tex == null:
		var g: Dictionary = ROWS["glow"]
		glow_tex = AtlasTexture.new()
		glow_tex.atlas = sheet(); glow_tex.region = Rect2(0, g["y"], g["w"], g["h"])
	return glow_tex

## desenha o quadro i da linha nm centrado em p (escala inteira ou meia, espelho em sx)
static func draw(ci: CanvasItem, nm: String, i: int, p: Vector2, sc: float, col: Color, sx := 1.0, rot := 0.0) -> void:
	var r: Dictionary = ROWS[nm]
	i = clampi(i, 0, int(r["n"]) - 1)
	var w: float = r["w"]; var h: float = r["h"]
	ci.draw_set_transform(p, rot, Vector2(sc * sx, sc))
	ci.draw_texture_rect_region(sheet(), Rect2(-w / 2.0, -h / 2.0, w, h), Rect2(i * w, r["y"], w, h), col)
	ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
