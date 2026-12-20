class_name LHBalancePanel
extends Control
## HUD widget 8/8 — F1 LIVE BALANCE PANEL.
## Sandbox tuning overlay: ↑/↓ select a row, ←/→ change its value. The change
## is applied straight to the LHScarcityDirector's balance dictionary, so the
## next day preview and every following day use the new numbers immediately
## (nothing is written to saves).

signal balance_changed(path: String, value)

const PANEL_W := 292.0
const PANEL_H := 272.0
const HEADER_BASELINE := 17.0
const HEADER_DIVIDER_Y := 21.0
const SUBTITLE_BASELINE := 33.0
const ROWS_Y0 := 42.0
const ROW_H := 19.0
const ROW_GAP := 1.0
const FOOTER_DIVIDER_Y := 237.0
const FOOTER_BASELINE := 250.0
const BAR_Y := 258.0
const BAR_H := 5.0

const ROWS := [
	{"label": "Daily food / person", "path": "consumption.ration_per_person", "min": 0.4, "max": 2.0, "step": 0.1, "fmt": "%.1f"},
	{"label": "Daily water / person", "path": "consumption.water_per_person", "min": 0.2, "max": 1.6, "step": 0.1, "fmt": "%.1f"},
	{"label": "Spoilage rate", "path": "spoilage.base_decay_per_day", "min": 0.0, "max": 0.60, "step": 0.02, "fmt": "%.2f"},
	{"label": "Fridge slowdown", "path": "spoilage.fridge_multiplier", "min": 0.05, "max": 1.0, "step": 0.05, "fmt": "%.2f"},
	{"label": "Fair ration amount", "path": "ration_levels.fair.food_ratio", "min": 0.5, "max": 1.6, "step": 0.05, "fmt": "%.2f"},
	{"label": "Generous ration amount", "path": "ration_levels.generous.food_ratio", "min": 0.8, "max": 2.0, "step": 0.05, "fmt": "%.2f"},
	{"label": "Hunger health hit", "path": "shortage.hunger_health", "min": -25.0, "max": 0.0, "step": 1.0, "fmt": "%.0f"},
	{"label": "Migration morale line", "path": "thresholds.morale_migration", "min": 5.0, "max": 80.0, "step": 2.0, "fmt": "%.0f"},
	{"label": "Weather severity ×", "path": "weather_scale", "min": 0.0, "max": 2.5, "step": 0.1, "fmt": "%.1f"},
	{"label": "Water tank capacity", "path": "starting.water_capacity", "min": 30.0, "max": 140.0, "step": 4.0, "fmt": "%.0f"},
]

var target: Node = null
var selected: int = 0
var _open: bool = false
var _flash: float = 0.0
var _flash_row: int = -1


func _init() -> void:
	custom_minimum_size = Vector2(PANEL_W, PANEL_H)
	size = Vector2(PANEL_W, PANEL_H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func _ready() -> void:
	set_process(true)


func is_open() -> bool:
	return _open


func open_panel(director: Node) -> void:
	target = director
	_open = true
	visible = true
	selected = clampi(selected, 0, ROWS.size() - 1)
	queue_redraw()


func close_panel() -> void:
	_open = false
	visible = false


func toggle(director: Node) -> bool:
	if _open:
		close_panel()
	else:
		open_panel(director)
	return _open


func handle_key(event: InputEvent) -> bool:
	if not _open:
		return false
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.keycode
		if k == KEY_UP or k == KEY_W:
			selected = (selected - 1 + ROWS.size()) % ROWS.size()
			queue_redraw()
			return true
		if k == KEY_DOWN or k == KEY_S:
			selected = (selected + 1) % ROWS.size()
			queue_redraw()
			return true
		if k == KEY_LEFT or k == KEY_A or k == KEY_RIGHT or k == KEY_D:
			var row: Dictionary = ROWS[selected]
			var cur: float = float(target.get_balance_value(row["path"])) if target != null else 0.0
			var dirn: float = -1.0 if (k == KEY_LEFT or k == KEY_A) else 1.0
			var nv: float = clampf(cur + dirn * float(row["step"]), float(row["min"]), float(row["max"]))
			if target != null:
				target.set_balance_value(row["path"], nv)
				balance_changed.emit(row["path"], nv)
			_flash = 1.0
			_flash_row = selected
			queue_redraw()
			return true
	return false


func row_value_text(row: Dictionary) -> String:
	var v: String = "—"
	if target != null and target.has_method("get_balance_value"):
		var val = target.get_balance_value(row["path"])
		if val != null:
			v = (row["fmt"] as String) % float(val)
	return v


## Geometry facts used by the layout check in the smoke test.
func layout_info() -> Dictionary:
	return {
		"panel": Vector2(PANEL_W, PANEL_H),
		"header_divider_y": HEADER_DIVIDER_Y,
		"subtitle_baseline": SUBTITLE_BASELINE,
		"rows_y0": ROWS_Y0,
		"row_h": ROW_H,
		"rows_bottom": ROWS_Y0 + float(ROWS.size()) * ROW_H - ROW_GAP,
		"footer_divider_y": FOOTER_DIVIDER_Y,
		"footer_baseline": FOOTER_BASELINE,
		"bar_y": BAR_Y,
		"bar_bottom": BAR_Y + BAR_H,
		"row_count": ROWS.size(),
	}


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 3.0)
	if _open:
		queue_redraw()


func _draw() -> void:
	if not _open:
		return
	var w: float = size.x
	var h: float = size.y
	LHUIKit.panel(self, Rect2(0, 0, w, h), "dark")
	LHUIKit.text(self, Vector2(10, HEADER_BASELINE), "F1 · LIVE BALANCE", 8, LHUIKit.C_GOLD_L, "bold")
	LHUIKit.text(self, Vector2(w - 10 - 150, HEADER_BASELINE), "SANDBOX · NOT SAVED", 8, LHUIKit.C_RED_L, "bold", HORIZONTAL_ALIGNMENT_RIGHT, 150.0)
	draw_rect(Rect2(10, HEADER_DIVIDER_Y, w - 20, 1), LHUIKit.C_WOOD)
	LHUIKit.text(self, Vector2(10, SUBTITLE_BASELINE), "UP/DOWN select · LEFT/RIGHT adjust · applies live", 10, LHUIKit.C_PARCH, "body")
	var y: float = ROWS_Y0
	for i in range(ROWS.size()):
		var row: Dictionary = ROWS[i]
		var r := Rect2(6, y, w - 12, ROW_H - ROW_GAP)
		if i == selected:
			draw_rect(r, LHUIKit.C_GOLD_D)
			draw_rect(r, LHUIKit.C_GOLD_L, false, 1.0)
			draw_rect(Rect2(r.position.x, r.position.y, 2, r.size.y), LHUIKit.C_GOLD_HL)
		elif i % 2 == 1:
			draw_rect(r, Color(LHUIKit.C_INK, 0.5))
		if i == _flash_row and _flash > 0.0:
			draw_rect(r, Color(LHUIKit.C_PARCH_HL, _flash * 0.35))
		var label_col: Color = LHUIKit.C_WHITE if i == selected else LHUIKit.C_PARCH
		LHUIKit.text(self, Vector2(13, y + 13), str(row["label"]), 10, label_col, "body")
		var val_txt: String = row_value_text(row)
		var tw: float = LHUIKit.text_width(val_txt, 8, "bold")
		var vx: float = w - 13.0
		LHUIKit.text(self, Vector2(vx - 60, y + 13), val_txt, 8, LHUIKit.C_GOLD_HL if i == selected else LHUIKit.C_GOLD_L, "bold", HORIZONTAL_ALIGNMENT_RIGHT, 60.0)
		if i == selected:
			LHUIKit.chevron(self, Vector2(vx - tw - 9, y + 5), false, LHUIKit.C_GOLD_HL)
			LHUIKit.chevron(self, Vector2(vx + 3, y + 5), true, LHUIKit.C_GOLD_HL)
		y += ROW_H
	# footer: divider, human-readable current value and range bar
	draw_rect(Rect2(10, FOOTER_DIVIDER_Y, w - 20, 1), LHUIKit.C_WOOD)
	var row_sel: Dictionary = ROWS[selected]
	var cur: float = float(target.get_balance_value(row_sel["path"])) if target != null and target.has_method("get_balance_value") else 0.0
	var span: float = float(row_sel["max"]) - float(row_sel["min"])
	var frac: float = clampf((cur - float(row_sel["min"])) / maxf(0.0001, span), 0.0, 1.0)
	var fmt: String = str(row_sel["fmt"])
	LHUIKit.text(self, Vector2(12, FOOTER_BASELINE), "%s: %s  (range %s - %s)" % [str(row_sel["label"]), fmt % cur, fmt % float(row_sel["min"]), fmt % float(row_sel["max"])], 10, LHUIKit.C_PARCH, "body", HORIZONTAL_ALIGNMENT_LEFT, w - 24.0)
	LHUIKit.bar(self, Rect2(12, BAR_Y, w - 24, BAR_H), frac, LHUIKit.C_GOLD_L)
	# caret marks on the range bar showing where the current value sits
	var cx: float = 12.0 + floor((w - 24.0) * frac)
	draw_rect(Rect2(clampf(cx - 1.0, 11.0, w - 14.0), BAR_Y - 2.0, 2, BAR_H + 4.0), LHUIKit.C_PARCH_HL)
