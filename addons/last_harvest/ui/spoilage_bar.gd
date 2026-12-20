class_name LHSpoilageBar
extends Control
## HUD widget 3/8 — Spoilage bars: one row per food lot with a freshness bar
## that shifts green → gold → red and animates toward the real value.

var rows: Array = []            # from LHFoodStore.summary()
var _shown: Dictionary = {}     # food_id -> displayed freshness
var _pulse: float = 0.0
var _spoil_flash: Dictionary = {}

const PANEL_W := 206.0
const HEADER_H := 21.0
const ROW_H := 16.0
const FOOT_H := 6.0
const NAME_X := 20.0
const NAME_MAX_W := 73.0
const DOT_X := 95.0
const BAR_X := 101.0
const BAR_W := 44.0
const COUNT_X := 150.0


func _init() -> void:
	custom_minimum_size = Vector2(PANEL_W, row_panel_height(0))
	size = Vector2(PANEL_W, row_panel_height(0))
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_process(true)


## Panel height for `n` visible food rows — the panel shrinks to fit so two
## rows on the last day don't leave a big empty box over the diorama.
func row_panel_height(n: int) -> float:
	return HEADER_H + ROW_H * float(clampi(n, 1, 7)) + FOOT_H


func set_rows(new_rows: Array) -> void:
	rows = new_rows
	for r in rows:
		var fid: String = str(r["food_id"])
		if not _shown.has(fid):
			_shown[fid] = float(r["freshness"])
		if float(r["freshness"]) <= 0.0 and not _spoil_flash.has(fid):
			_spoil_flash[fid] = 1.0
	var h: float = row_panel_height(rows.size())
	custom_minimum_size = Vector2(PANEL_W, h)
	size = Vector2(PANEL_W, h)
	queue_redraw()


var _acc: float = 0.0


func _process(delta: float) -> void:
	_pulse += delta
	for r in rows:
		var fid: String = str(r["food_id"])
		var target: float = float(r["freshness"])
		var cur: float = float(_shown.get(fid, target))
		_shown[fid] = move_toward(cur, target, delta * 0.55)
	for k in _spoil_flash.keys():
		_spoil_flash[k] = float(_spoil_flash[k]) - delta * 1.4
		if _spoil_flash[k] <= 0.0:
			_spoil_flash.erase(k)
	_acc += delta
	if _acc >= 0.05:
		_acc = 0.0
		queue_redraw()


func _draw() -> void:
	var w: float = PANEL_W
	var h: float = size.y
	LHUIKit.panel(self, Rect2(0, 0, w, h), "dark")
	LHUIKit.text(self, Vector2(10, 13), "SPOILAGE", 8, LHUIKit.C_GOLD_L, "bold")
	LHUIKit.text(self, Vector2(w - 10 - 60, 13), "freshness", 9, LHUIKit.C_PARCH_D, "body", HORIZONTAL_ALIGNMENT_RIGHT, 60.0)
	var y: float = 18.0
	var row_h: float = ROW_H
	var max_rows: int = 7
	var shown_count: int = 0
	for r in rows:
		if shown_count >= max_rows:
			break
		var fid: String = str(r["food_id"])
		var fresh: float = clampf(float(_shown.get(fid, r["freshness"])), 0.0, 1.0)
		var spoiled: bool = float(r["freshness"]) <= 0.0
		var icon_name: String = str(r.get("icon", "ico_bread"))
		LHUIKit.icon(self, icon_name, Vector2(3, y))
		var nm: String = str(r["name"])
		var nm_size: int = LHUIKit.fit_size(nm, NAME_MAX_W, [11, 10], "body")
		LHUIKit.text(self, Vector2(NAME_X, y + 11), nm, nm_size, LHUIKit.C_PARCH if not spoiled else LHUIKit.C_GREY_L, "body")
		var bar_rect := Rect2(BAR_X, y + 5, BAR_W, 7)
		# storage tag (fridge = blue snow dot, pantry = brown dot)
		var store_col: Color = LHUIKit.C_BLUE_L if str(r["storage"]) == "fridge" else LHUIKit.C_WOOD_HL
		draw_rect(Rect2(DOT_X, y + 7, 3, 3), store_col)
		if spoiled:
			LHUIKit.bar(self, bar_rect, 0.0, LHUIKit.C_RED)
			var blink: float = 0.6 + 0.4 * sin(_pulse * 6.0)
			LHUIKit.text(self, Vector2(COUNT_X, y + 11), "SPOILED", 8, Color(LHUIKit.C_RED_L, blink), "bold", HORIZONTAL_ALIGNMENT_LEFT, w - COUNT_X - 8.0)
		else:
			var col: Color = LHUIKit.color_for_freshness(fresh)
			LHUIKit.bar(self, bar_rect, fresh, col)
			# low freshness warning tick
			if fresh < 0.3 and int(_pulse * 3.0) % 2 == 0:
				draw_rect(Rect2(bar_rect.position.x - 2, bar_rect.position.y + 2, 1, 3), LHUIKit.C_RED_L)
			LHUIKit.text(self, Vector2(COUNT_X, y + 11), "%dr" % int(round(float(r["rations"]))), 8, LHUIKit.C_PARCH_L, "bold")
		if _spoil_flash.has(fid):
			var a: float = clampf(float(_spoil_flash[fid]), 0.0, 1.0)
			draw_rect(Rect2(3, y, w - 6, row_h - 1), Color(LHUIKit.C_RED, a * 0.3))
		y += row_h
		shown_count += 1
	if rows.is_empty():
		LHUIKit.text(self, Vector2(10, 36), "The pantry is empty.", 10, LHUIKit.C_GREY_L, "body")
