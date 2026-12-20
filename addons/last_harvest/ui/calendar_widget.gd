class_name LHCalendarWidget
extends Control
## HUD widget 2/8 — Calendar page: day number, weekday strip, weather icon and
## the weather's name, drawn as a torn parchment leaf.

var day: int = 1
var total_days: int = 7
var weather_id: String = "clear"
var weather_name: String = "Clear"
var _flash: float = 0.0
const WEEKDAYS := ["MON", "TUE", "WED", "THU", "FRI", "SAT", "SUN"]


func _init() -> void:
	custom_minimum_size = Vector2(156, 46)
	size = Vector2(156, 46)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_process(true)


func set_day(d: int, total: int, w_id: String, w_name: String) -> void:
	if w_id != weather_id:
		_flash = 1.0
	day = d
	total_days = total
	weather_id = w_id
	weather_name = w_name
	queue_redraw()


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 2.0)
		if int(_flash * 12.0) != int((_flash + delta * 2.0) * 12.0):
			queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	LHUIKit.panel(self, Rect2(0, 0, w, h), "parchment")
	# red header band
	draw_rect(Rect2(3, 3, 52, 9), LHUIKit.C_RED)
	LHUIKit.text(self, Vector2(4, 10), "DAY %d" % day, 8, LHUIKit.C_PARCH_HL, "bold", HORIZONTAL_ALIGNMENT_CENTER, 50.0)
	# big number
	LHUIKit.text(self, Vector2(4, 36), str(day), 24, LHUIKit.C_INK, "bold", HORIZONTAL_ALIGNMENT_CENTER, 50.0)
	# divider
	draw_rect(Rect2(58, 5, 2, h - 10), LHUIKit.C_PARCH_D)
	draw_rect(Rect2(60, 5, 1, h - 10), LHUIKit.C_PARCH_L)
	# weather icon + name + weekday
	var ox: float = 64.0
	if _flash > 0.0:
		draw_rect(Rect2(ox - 2, 5, 16, 16), Color(LHUIKit.C_GOLD_HL, _flash * 0.7))
	LHUIKit.icon(self, "wx_" + weather_id, Vector2(ox, 5), 1)
	# Weather names vary in length ("Thunderstorm" is the longest); shrink the
	# text a step and clip to the parchment edge so nothing pokes out of the leaf.
	var name_x: float = ox + 17.0
	var name_w: float = w - name_x - 3.0
	var name_size: int = LHUIKit.fit_size(weather_name, name_w, [11, 10, 9], "body")
	LHUIKit.text(self, Vector2(name_x, 14), weather_name, name_size, LHUIKit.C_INK, "body", HORIZONTAL_ALIGNMENT_LEFT, name_w)
	LHUIKit.text(self, Vector2(ox + 1, 29), "%s · %d/%d" % [WEEKDAYS[(day - 1) % 7], day, total_days], 9, LHUIKit.C_WOOD_D, "body")
	LHUIKit.text(self, Vector2(ox + 1, 39), "Last Harvest", 9, LHUIKit.C_GOLD_D, "body")
