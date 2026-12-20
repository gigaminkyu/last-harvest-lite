extends Control
## Bottom hint + weather readout + upgrade strip for the Lite demo.

const UPGRADE_LINE := "LITE (MIT)  ·  FULL KIT adds Scarcity Systems, 7-day demo, 10 profiles  ·  press U"

var weather_name: String = "Clear Skies"
var tagline: String = "A kind morning. The valley is green."


func _init() -> void:
	size = Vector2(640, 360)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	for i in range(8):
		draw_rect(Rect2(0, 322 + i * 5, 640, 5), Color(0.05, 0.03, 0.03, 0.30 + 0.07 * i))
	LHUIKit.text(self, Vector2(0, 340), "%s  ·  %s" % [weather_name.to_upper(), tagline], 11, LHUIKit.C_PARCH_HL, "body", HORIZONTAL_ALIGNMENT_CENTER, 640.0, true)
	LHUIKit.text(self, Vector2(0, 350), "1-7 switch weather  ·  F1 live balance panel  ·  UP/DOWN + LEFT/RIGHT tune", 8, Color(LHUIKit.C_GOLD_L, 0.92), "body", HORIZONTAL_ALIGNMENT_CENTER, 640.0, true)
	LHUIKit.text(self, Vector2(0, 359), UPGRADE_LINE, 8, Color(LHUIKit.C_GOLD_HL, 0.95), "body", HORIZONTAL_ALIGNMENT_CENTER, 640.0, true)
