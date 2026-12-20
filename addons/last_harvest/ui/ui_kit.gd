class_name LHUIKit
extends RefCounted
## Shared pixel-UI helpers for the Last Harvest HUD widgets (58-colour palette).

const C_OUTLINE := Color("211408")
const C_INK := Color("3b2a1a")
const C_TROUGH := Color("28190e")
const C_WOOD_D := Color("4a2f1e")
const C_WOOD := Color("7c4e2f")
const C_WOOD_L := Color("925e38")
const C_WOOD_HL := Color("b07a4a")
const C_PARCH_D := Color("b79868")
const C_PARCH := Color("e2cea6")
const C_PARCH_L := Color("f1e3c2")
const C_PARCH_HL := Color("faf2da")
const C_GOLD_D := Color("9a681a")
const C_GOLD := Color("ce9c34")
const C_GOLD_L := Color("eec45c")
const C_GOLD_HL := Color("fce296")
const C_RED_D := Color("681c1c")
const C_RED := Color("a2302c")
const C_RED_L := Color("ce4e44")
const C_RED_HL := Color("e87a68")
const C_GREEN_D := Color("2e4e22")
const C_GREEN := Color("548038")
const C_GREEN_L := Color("80aa56")
const C_GREEN_HL := Color("accc7a")
const C_BLUE_D := Color("223f66")
const C_BLUE := Color("3a689e")
const C_BLUE_L := Color("6294c8")
const C_BLUE_HL := Color("92bcea")
const C_STEEL_D := Color("424854")
const C_STEEL := Color("6e7886")
const C_STEEL_L := Color("a0aab8")
const C_GREY_D := Color("3a342e")
const C_GREY := Color("686056")
const C_GREY_L := Color("8e867a")
const C_CREAM := Color("faf4e0")
const C_WHITE := Color("fffdf6")
const C_FIRE := Color("e88028")
const C_FIRE_L := Color("fcc860")
const C_ASH := Color("463f40")
const C_ASH_L := Color("6a6362")
const C_BLIGHT := Color("625c28")
const C_BLIGHT_L := Color("8c823a")
const C_FROST := Color("a0bed6")

const ART_DIR := "res://addons/last_harvest/ui/art/"
const FONT_BOLD_PATH := "res://addons/last_harvest/ui/art/Silkscreen-Bold.ttf"
const FONT_REG_PATH := "res://addons/last_harvest/ui/art/Silkscreen-Regular.ttf"
const FONT_BODY_PATH := "res://addons/last_harvest/ui/art/pixelify.ttf"

static var _cache: Dictionary = {}


static func tex(path: String) -> Texture2D:
	if _cache.has(path):
		return _cache[path]
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		t = load(path)
	_cache[path] = t
	return t


static func font(kind: String = "bold") -> Font:
	var path: String = FONT_BOLD_PATH
	if kind == "reg":
		path = FONT_REG_PATH
	elif kind == "body":
		path = FONT_BODY_PATH
	var cache_key: String = path if kind != "body" else path + "#noliga"
	if _cache.has(cache_key):
		return _cache[cache_key]
	var f: Font = null
	if ResourceLoader.exists(path):
		f = load(path)
		if f is FontFile:
			var ff: FontFile = f
			if kind == "body":
				# Pixelify Sans: keep grayscale AA so lowercase glyphs stay legible
				ff.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
				ff.hinting = TextServer.HINTING_LIGHT
				ff.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
				ff.force_autohinter = false
			else:
				# Silkscreen (8px grid): crisp no-AA bitmap look
				ff.antialiasing = TextServer.FONT_ANTIALIASING_NONE
				ff.hinting = TextServer.HINTING_NONE
				ff.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
				ff.force_autohinter = false
			ff.generate_mipmaps = false
			ff.clear_cache()
		if kind == "body":
			# Pixelify's built-in "fi" ligature glyph reads like a capital A at UI sizes
			# ("field" -> "Aeld", "finally" -> "Anally"). FontVariation.opentype_features
			# is not forwarded by CanvasItem.draw_string in Godot 4.3, so switch the
			# ligature features off directly on the font RID owned by TextServer.
			var ts: TextServer = TextServerManager.get_primary_interface()
			if ts != null:
				var rids: Array[RID] = f.get_rids()
				if rids.size() > 0:
					ts.font_set_opentype_feature_overrides(rids[0], {ts.name_to_tag("liga"): 0, ts.name_to_tag("dlig"): 0})
	_cache[cache_key] = f
	return f


static func text(ci: CanvasItem, pos: Vector2, txt: String, size: int = 8, color: Color = C_CREAM,
		kind: String = "bold", align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0,
		outline: bool = false, outline_color: Color = C_OUTLINE) -> void:
	var f: Font = font(kind)
	if f == null:
		return
	if outline:
		for off in [Vector2(1, 1), Vector2(0, 1), Vector2(1, 0)]:
			ci.draw_string(f, pos + off, txt, align, width, size, outline_color)
	ci.draw_string(f, pos, txt, align, width, size, color)


static func text_width(txt: String, size: int = 8, kind: String = "bold") -> float:
	var f: Font = font(kind)
	if f == null:
		return 0.0
	return f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## Largest size from `sizes` at which `txt` fits inside `max_w` (last size if none fit).
static func fit_size(txt: String, max_w: float, sizes: Array, kind: String = "body") -> int:
	for s in sizes:
		if text_width(txt, int(s), kind) <= max_w:
			return int(s)
	return int(sizes[sizes.size() - 1])


static func line_height(size: int = 8, kind: String = "bold") -> float:
	var f: Font = font(kind)
	if f == null:
		return float(size)
	return f.get_height(size)


## Height in pixels that `multiline` will occupy for `txt` at `width`.
static func multiline_height(txt: String, width: float, size: int = 10, kind: String = "body", max_lines: int = -1) -> float:
	var f: Font = font(kind)
	if f == null:
		return 0.0
	return f.get_multiline_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, width, size, max_lines).y


## Small pixel triangle (4x7 px) used for selection arrows.
static func chevron(ci: CanvasItem, pos: Vector2, right: bool, color: Color = C_GOLD_HL) -> void:
	var x: float = pos.x
	var y: float = pos.y
	for i in range(4):
		var w: int = 7 - i * 2
		if w <= 0:
			continue
		var px: float = x + (i if right else 3 - i)
		ci.draw_rect(Rect2(px, y + i, 1, w), color)


static func label_shadow(ci: CanvasItem, pos: Vector2, txt: String, size: int = 8, color: Color = C_CREAM, kind: String = "bold", align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	var f: Font = font(kind)
	if f == null:
		return
	ci.draw_string(f, pos + Vector2(1, 1), txt, align, width, size, Color(C_OUTLINE, 0.9))
	ci.draw_string(f, pos, txt, align, width, size, color)


static func nine(ci: CanvasItem, tex_path: String, rect: Rect2, margin: int = 8) -> void:
	var t: Texture2D = tex(tex_path)
	if t == null:
		ci.draw_rect(rect, C_INK)
		ci.draw_rect(rect, C_OUTLINE, false, 1.0)
		return
	var tw: float = t.get_width()
	var th: float = t.get_height()
	var m: float = float(margin)
	var src_m: float = m
	var dst_m: float = m
	var xs: Array = [[0.0, src_m, rect.position.x, dst_m],
		[src_m, tw - src_m * 2.0, rect.position.x + dst_m, rect.size.x - dst_m * 2.0],
		[tw - src_m, src_m, rect.end.x - dst_m, dst_m]]
	var ys: Array = [[0.0, src_m, rect.position.y, dst_m],
		[src_m, th - src_m * 2.0, rect.position.y + dst_m, rect.size.y - dst_m * 2.0],
		[th - src_m, src_m, rect.end.y - dst_m, dst_m]]
	for xi in range(3):
		for yi in range(3):
			var sx: float = xs[xi][0]; var sw: float = xs[xi][1]
			var dx: float = xs[xi][2]; var dw: float = xs[xi][3]
			var sy: float = ys[yi][0]; var sh: float = ys[yi][1]
			var dy: float = ys[yi][2]; var dh: float = ys[yi][3]
			if dw <= 0.0 or dh <= 0.0 or sw <= 0.0 or sh <= 0.0:
				continue
			ci.draw_texture_rect_region(t, Rect2(dx, dy, dw, dh), Rect2(sx, sy, sw, sh))


static func panel(ci: CanvasItem, rect: Rect2, style: String = "dark", margin: int = 8) -> void:
	if style == "parchment":
		nine(ci, ART_DIR + "panel_parchment.png", rect, margin)
	elif style == "button":
		nine(ci, ART_DIR + "btn_normal.png", rect, 6)
	elif style == "button_hover":
		nine(ci, ART_DIR + "btn_hover.png", rect, 6)
	elif style == "button_pressed":
		nine(ci, ART_DIR + "btn_pressed.png", rect, 6)
	elif style == "button_disabled":
		nine(ci, ART_DIR + "btn_disabled.png", rect, 6)
	else:
		nine(ci, ART_DIR + "panel_dark.png", rect, margin)


static func icon(ci: CanvasItem, icon_name: String, pos: Vector2, scale_xy: int = 1, modulate: Color = Color.WHITE) -> void:
	var path: String = ART_DIR + "icons/%s.png" % icon_name
	var t: Texture2D = tex(path)
	if t == null:
		return
	if scale_xy == 1:
		ci.draw_texture(t, pos, modulate)
	else:
		ci.draw_texture_rect(t, Rect2(pos, Vector2(t.get_width() * scale_xy, t.get_height() * scale_xy)), false, modulate)


static func bar(ci: CanvasItem, rect: Rect2, frac: float, fill: Color, back: Color = C_TROUGH, border: Color = C_OUTLINE, hi: Color = Color(1, 1, 1, 0.22)) -> void:
	ci.draw_rect(Rect2(rect.position.x - 1, rect.position.y - 1, rect.size.x + 2, rect.size.y + 2), border)
	ci.draw_rect(rect, back)
	var f: float = clampf(frac, 0.0, 1.0)
	var fw: float = floor(rect.size.x * f)
	if fw >= 1.0:
		ci.draw_rect(Rect2(rect.position.x, rect.position.y, fw, rect.size.y), fill)
		if rect.size.y >= 3.0:
			ci.draw_rect(Rect2(rect.position.x, rect.position.y, fw, 1), Color(hi.r, hi.g, hi.b, 0.35))
			ci.draw_rect(Rect2(rect.position.x, rect.end.y - 1, fw, 1), Color(0, 0, 0, 0.25))
	# tick marks every 25%
	for i in range(1, 4):
		var tx: float = rect.position.x + floor(rect.size.x * i / 4.0)
		ci.draw_rect(Rect2(tx, rect.position.y, 1, rect.size.y), Color(C_OUTLINE, 0.25))


static func multiline(ci: CanvasItem, pos: Vector2, txt: String, width: float, size: int = 10, color: Color = C_PARCH_L,
		kind: String = "body", align: int = HORIZONTAL_ALIGNMENT_LEFT, max_lines: int = -1, outline: bool = false,
		outline_color: Color = C_OUTLINE) -> void:
	var f: Font = font(kind)
	if f == null:
		return
	if outline:
		for off in [Vector2(1, 1), Vector2(0, 1), Vector2(1, 0)]:
			ci.draw_multiline_string(f, pos + off, txt, align, width, size, max_lines, outline_color)
	ci.draw_multiline_string(f, pos, txt, align, width, size, max_lines, color)


static func keycap(ci: CanvasItem, pos: Vector2, txt: String, size: int = 8, min_w: float = 16.0) -> float:
	var tw: float = maxf(min_w, text_width(txt, size, "bold") + 8.0)
	var r := Rect2(pos.x, pos.y, tw, size + 8.0)
	ci.draw_rect(r, C_PARCH_HL)
	ci.draw_rect(r, C_OUTLINE, false, 1.0)
	ci.draw_rect(Rect2(r.position.x + 1, r.end.y - 2, r.size.x - 2, 2), C_PARCH_D)
	ci.draw_rect(Rect2(r.position.x + 1, r.end.y - 1, r.size.x - 2, 1), C_OUTLINE)
	text(ci, Vector2(r.position.x, r.position.y + size + 1), txt, size, C_INK, "bold", HORIZONTAL_ALIGNMENT_CENTER, tw)
	return tw


static func color_for_freshness(f: float) -> Color:
	if f > 0.65:
		return C_GREEN_L.lerp(C_GREEN_HL, (f - 0.65) / 0.35)
	if f > 0.35:
		return C_GOLD_L.lerp(C_GREEN_L, (f - 0.35) / 0.30)
	return C_RED_L.lerp(C_GOLD_L, clampf(f / 0.35, 0.0, 1.0))


static func color_for_level(frac: float, invert: bool = false) -> Color:
	var f: float = clampf(frac, 0.0, 1.0)
	if invert:
		f = 1.0 - f
	if f > 0.6:
		return C_GREEN_L
	if f > 0.3:
		return C_GOLD_L
	return C_RED_L
