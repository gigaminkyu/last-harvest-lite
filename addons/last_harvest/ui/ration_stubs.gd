class_name LHRationStubs
extends Control
## HUD widget 1/8 — Ration stubs: a 7-day strip of tear-off tickets. Past days
## are stamped, the current day pulses gold, future days are dim.

var total_days: int = 7
var current_day: int = 1
var flash: float = 0.0
var _pulse: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(196, 46)
	size = Vector2(196, 46)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_process(true)


func set_progress(day: int, total: int = -1) -> void:
	if total > 0:
		total_days = total
	if day != current_day:
		flash = 1.0
	current_day = day
	queue_redraw()


var _acc: float = 0.0


func _process(delta: float) -> void:
	_pulse += delta
	if flash > 0.0:
		flash = maxf(0.0, flash - delta * 2.2)
	_acc += delta
	if _acc >= 0.05:
		_acc = 0.0
		queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	LHUIKit.panel(self, Rect2(0, 0, w, h), "dark")
	LHUIKit.text(self, Vector2(10, 13), "RATION STUBS", 8, LHUIKit.C_GOLD_L, "bold")
	LHUIKit.text(self, Vector2(w - 10 - 86, 13), "DAY %d / %d" % [min(current_day, total_days), total_days], 8, LHUIKit.C_PARCH, "bold", HORIZONTAL_ALIGNMENT_RIGHT, 86.0)
	var n: int = total_days
	var gap: float = 4.0
	var sw: float = minf(22.0, (w - 20.0 - gap * (n - 1)) / float(max(1, n)))
	var x0: float = (w - (sw * n + gap * (n - 1))) * 0.5
	var y0: float = 19.0
	var sh: float = 21.0
	for i in range(n):
		var day_num: int = i + 1
		var r := Rect2(x0 + i * (sw + gap), y0, sw, sh)
		if day_num < current_day:
			# used / stamped stub
			draw_rect(r, LHUIKit.C_PARCH_D.darkened(0.25))
			draw_rect(r, LHUIKit.C_OUTLINE, false, 1.0)
			LHUIKit.text(self, Vector2(r.position.x, r.position.y + 14), str(day_num), 8, LHUIKit.C_OUTLINE, "bold", HORIZONTAL_ALIGNMENT_CENTER, sw)
			var s: Color = Color(LHUIKit.C_RED, 0.9)
			draw_line(Vector2(r.position.x + 3, r.position.y + 3), Vector2(r.end.x - 3, r.end.y - 3), s, 1.0)
			draw_line(Vector2(r.end.x - 3, r.position.y + 3), Vector2(r.position.x + 3, r.end.y - 3), s, 1.0)
		elif day_num == current_day:
			var glow: float = 0.5 + 0.5 * sin(_pulse * 4.0)
			draw_rect(r.grow(1.0), LHUIKit.C_GOLD.lerp(LHUIKit.C_GOLD_HL, glow))
			draw_rect(r, LHUIKit.C_PARCH_L)
			draw_rect(r, LHUIKit.C_OUTLINE, false, 1.0)
			LHUIKit.text(self, Vector2(r.position.x, r.position.y + 14), str(day_num), 8, LHUIKit.C_OUTLINE, "bold", HORIZONTAL_ALIGNMENT_CENTER, sw)
			# perforation dots
			for k in range(3):
				draw_rect(Rect2(r.position.x + 3 + k * 7, r.position.y + 2, 1, 1), LHUIKit.C_OUTLINE)
		else:
			draw_rect(r, LHUIKit.C_TROUGH)
			draw_rect(r, Color(LHUIKit.C_GREY, 0.7), false, 1.0)
			LHUIKit.text(self, Vector2(r.position.x, r.position.y + 14), str(day_num), 8, Color(LHUIKit.C_GREY_L, 0.7), "bold", HORIZONTAL_ALIGNMENT_CENTER, sw)
			for k in range(3):
				draw_rect(Rect2(r.position.x + 3 + k * 7, r.position.y + 2, 1, 1), LHUIKit.C_GREY_D)
