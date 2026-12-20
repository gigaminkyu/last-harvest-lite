class_name LHWeatherBadge
extends Control
## HUD widget 6/8 — Weather badge: pixel weather icon, profile name and its
## one-line tagline. Flashes its rim and shakes briefly when the weather changes.

var weather_id: String = "clear"
var weather_name: String = "Clear Skies"
var tagline: String = "A kind morning. The valley is green."
var accent: Color = Color("8ec6e0")
var _flash: float = 0.0
var _shake: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(250, 42)
	size = Vector2(250, 42)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_process(true)


func set_weather(id: String, name_text: String, tag: String, color_hex: String = "#ffffff") -> void:
	if id != weather_id:
		_flash = 1.0
		_shake = 0.35
	weather_id = id
	weather_name = name_text
	tagline = tag
	accent = Color(color_hex)
	queue_redraw()


var _acc: float = 0.0


func _process(delta: float) -> void:
	if _flash > 0.0 or _shake > 0.0:
		_flash = maxf(0.0, _flash - delta * 1.6)
		_shake = maxf(0.0, _shake - delta)
		_acc += delta
		if _acc >= 0.05:
			_acc = 0.0
			queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var ox: float = 0.0
	if _shake > 0.0:
		ox = sin(_shake * 60.0) * 2.0 * (_shake / 0.35)
	var r := Rect2(ox, 0, w, h)
	LHUIKit.panel(self, r, "dark")
	# accent strip + icon plate
	draw_rect(Rect2(r.position.x + 4, 4, 32, 32), LHUIKit.C_TROUGH)
	draw_rect(Rect2(r.position.x + 4, 4, 32, 32), Color(accent, 0.85), false, 1.0)
	LHUIKit.icon(self, "wx_" + weather_id, Vector2(r.position.x + 12, 12), 1)
	LHUIKit.text(self, Vector2(r.position.x + 42, 17), weather_name.to_upper(), 8, LHUIKit.C_GOLD_L, "bold")
	# Taglines run 31–43 characters; step the body size down so the sentence
	# never gets clipped at the badge's right edge.
	var tag_x: float = r.position.x + 42.0
	var tag_w: float = w - 48.0
	var tag_size: int = LHUIKit.fit_size(tagline, tag_w, [11, 10, 9], "body")
	LHUIKit.text(self, Vector2(tag_x, 32), tagline, tag_size, LHUIKit.C_PARCH_L, "body", HORIZONTAL_ALIGNMENT_LEFT, tag_w)
	if _flash > 0.0:
		draw_rect(r.grow(1.0), Color(accent, _flash * 0.9), false, 1.0)
