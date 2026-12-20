class_name LHWellbeingWidget
extends Control
## HUD widget 5/8 — Morale & Health bars with people counter and animated
## floating deltas (+3 / -5) that drift up and fade.

var people: int = 12
var morale: float = 72.0
var health: float = 84.0
var _shown_morale: float = 72.0
var _shown_health: float = 84.0
var _pulse: float = 0.0
var _pops: Array = []      # {text, color, x, age}


func _init() -> void:
	custom_minimum_size = Vector2(214, 60)
	size = Vector2(214, 60)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_process(true)


func set_values(p: int, m: float, h: float, immediate: bool = false) -> void:
	people = p
	morale = clampf(m, 0.0, 100.0)
	health = clampf(h, 0.0, 100.0)
	if immediate:
		_shown_morale = morale
		_shown_health = health
	queue_redraw()


func pop_delta(morale_d: float, health_d: float) -> void:
	if absf(morale_d) >= 0.5:
		_pops.append({"text": "%+d" % int(round(morale_d)), "color": LHUIKit.C_GOLD_L if morale_d > 0 else LHUIKit.C_RED_L, "x": 78.0, "age": 0.0})
	if absf(health_d) >= 0.5:
		_pops.append({"text": "%+d" % int(round(health_d)), "color": LHUIKit.C_GREEN_L if health_d > 0 else LHUIKit.C_RED_L, "x": 190.0, "age": 0.0})
	queue_redraw()


var _acc: float = 0.0


func _process(delta: float) -> void:
	_pulse += delta
	_shown_morale = move_toward(_shown_morale, morale, maxf(8.0, absf(morale - _shown_morale)) * delta * 2.0)
	_shown_health = move_toward(_shown_health, health, maxf(8.0, absf(health - _shown_health)) * delta * 2.0)
	var i: int = 0
	while i < _pops.size():
		_pops[i]["age"] += delta
		if _pops[i]["age"] > 1.6:
			_pops.remove_at(i)
		else:
			i += 1
	_acc += delta
	if _acc >= 0.05:
		_acc = 0.0
		queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	LHUIKit.panel(self, Rect2(0, 0, w, h), "dark")
	# header + people counter
	LHUIKit.text(self, Vector2(10, 13), "THE PEOPLE", 8, LHUIKit.C_GOLD_L, "bold")
	LHUIKit.icon(self, "ico_people", Vector2(w - 58, 2))
	LHUIKit.text(self, Vector2(w - 40, 13), "x%d" % people, 8, LHUIKit.C_PARCH_HL, "bold")
	# morale row
	LHUIKit.icon(self, "ico_morale", Vector2(8, 18))
	LHUIKit.text(self, Vector2(27, 28), "Morale", 10, LHUIKit.C_PARCH, "body")
	var mr := Rect2(70, 22, 106, 8)
	LHUIKit.bar(self, mr, _shown_morale / 100.0, LHUIKit.color_for_level(_shown_morale / 100.0))
	LHUIKit.text(self, Vector2(182, 29), str(int(round(morale))), 8, LHUIKit.C_PARCH_HL, "bold", HORIZONTAL_ALIGNMENT_RIGHT, 25.0)
	# health row
	LHUIKit.icon(self, "ico_health", Vector2(8, 37))
	LHUIKit.text(self, Vector2(27, 47), "Health", 10, LHUIKit.C_PARCH, "body")
	var hr := Rect2(70, 41, 106, 8)
	LHUIKit.bar(self, hr, _shown_health / 100.0, LHUIKit.color_for_level(_shown_health / 100.0))
	LHUIKit.text(self, Vector2(182, 48), str(int(round(health))), 8, LHUIKit.C_PARCH_HL, "bold", HORIZONTAL_ALIGNMENT_RIGHT, 25.0)
	# critical pulsing warning
	if morale < 34.0 or health < 25.0:
		var a: float = 0.4 + 0.4 * sin(_pulse * 7.0)
		draw_rect(Rect2(1, 1, w - 2, h - 2), Color(LHUIKit.C_RED_L, a), false, 1.0)
	# floating deltas
	for p in _pops:
		var age: float = p["age"]
		var a2: float = clampf(1.0 - age / 1.6, 0.0, 1.0)
		var yy: float = 26.0 - age * 16.0
		LHUIKit.text(self, Vector2(p["x"] - 14, yy), p["text"], 8, Color(p["color"], a2), "bold", HORIZONTAL_ALIGNMENT_CENTER, 28.0, true)
