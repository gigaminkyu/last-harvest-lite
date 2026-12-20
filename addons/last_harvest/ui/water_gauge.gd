class_name LHWaterGauge
extends Control
## HUD widget 4/8 — Well & tank gauge: sloshing pixel bar, units, daily need
## and a floating delta note ("+14 rain", "-3.5 heat").

var water: float = 0.0
var capacity: float = 1.0
var daily_demand: float = 0.0
var _shown: float = 0.0
var _pulse: float = 0.0
var _delta_text: String = ""
var _delta_color: Color = LHUIKit.C_BLUE_L
var _delta_age: float = 99.0
var _low_flash: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(182, 54)
	size = Vector2(182, 54)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_process(true)


func set_water(w: float, cap: float, demand: float = -1.0) -> void:
	if demand >= 0.0:
		daily_demand = demand
	if w < water * 0.6:
		_low_flash = 1.0
	water = w
	capacity = maxf(1.0, cap)
	queue_redraw()


func pop_delta(txt: String, col: Color = LHUIKit.C_BLUE_L) -> void:
	_delta_text = txt
	_delta_color = col
	_delta_age = 0.0


var _acc: float = 0.0


func _process(delta: float) -> void:
	_pulse += delta
	_shown = move_toward(_shown, water, maxf(0.5, absf(water - _shown) * 0.8) * delta * 3.0)
	_delta_age += delta
	_low_flash = maxf(0.0, _low_flash - delta * 1.2)
	_acc += delta
	if _acc >= 0.05:
		_acc = 0.0
		queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	LHUIKit.panel(self, Rect2(0, 0, w, h), "dark")
	LHUIKit.text(self, Vector2(10, 13), "WELL & TANK", 8, LHUIKit.C_GOLD_L, "bold")
	LHUIKit.icon(self, "ico_water", Vector2(9, 18))
	var bar_rect := Rect2(30, 24, w - 40, 9)
	var frac: float = clampf(_shown / maxf(1.0, capacity), 0.0, 1.0)
	LHUIKit.bar(self, bar_rect, frac, LHUIKit.C_BLUE_L.lerp(LHUIKit.C_BLUE, 0.4), LHUIKit.C_BLUE_D)
	# sloshing highlight dashes inside the fill
	var fw: float = floor(bar_rect.size.x * frac)
	var t: float = _pulse
	for i in range(int(fw / 9.0)):
		var dx: float = bar_rect.position.x + 3 + i * 9 + fmod(t * 8.0 + i * 3.0, 6.0)
		if dx < bar_rect.position.x + fw - 3:
			var yy: float = bar_rect.position.y + 2 + int(sin(t * 2.4 + i) * 1.5 + 1.5)
			draw_rect(Rect2(floor(dx), yy, 3, 1), Color(LHUIKit.C_BLUE_HL, 0.75))
	# low-water warning rim
	if frac < 0.22 or _low_flash > 0.0:
		var a: float = 0.5 + 0.5 * sin(_pulse * 6.0)
		draw_rect(Rect2(bar_rect.position.x - 2, bar_rect.position.y - 2, bar_rect.size.x + 4, bar_rect.size.y + 4), Color(LHUIKit.C_RED_L, a * 0.8), false, 1.0)
	LHUIKit.text(self, Vector2(30, 45), "%d/%d units" % [int(round(water)), int(round(capacity))], 8, LHUIKit.C_PARCH_HL, "bold")
	var need_col: Color = LHUIKit.C_PARCH if frac >= 0.22 else LHUIKit.C_RED_HL
	LHUIKit.text(self, Vector2(w - 8 - 66, 45), "need %.1f/day" % daily_demand, 10, need_col, "body", HORIZONTAL_ALIGNMENT_RIGHT, 66.0)
	if _delta_age < 1.8 and _delta_text != "":
		var a2: float = clampf(1.0 - _delta_age / 1.8, 0.0, 1.0)
		var yy2: float = 30.0 - _delta_age * 10.0
		LHUIKit.text(self, Vector2(w - 8 - 70, yy2), _delta_text, 8, Color(_delta_color, a2), "bold", HORIZONTAL_ALIGNMENT_RIGHT, 70.0)
