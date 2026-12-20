class_name LHWarningToast
extends Control
## HUD widget 7/8 — Warning toast queue. Pushes slide in from above, stack up
## to three, then fade out. Push any text with push("WATER SHORT").

const MAX_VISIBLE := 2
const LIFE := 3.0
const SLIDE := 0.22

var toasts: Array = []     # {text, age, kind}
var _queue: Array = []     # pending texts


func _init() -> void:
	custom_minimum_size = Vector2(300, 92)
	size = Vector2(300, 92)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_process(true)


func push(text: String, kind: String = "warn") -> void:
	if text.strip_edges() == "":
		return
	_queue.append({"text": text, "kind": kind})
	queue_redraw()


func clear() -> void:
	toasts.clear()
	_queue.clear()
	queue_redraw()


func visible_texts() -> Array:
	var out: Array = []
	for t in toasts:
		out.append(t["text"])
	return out


func _process(delta: float) -> void:
	while toasts.size() < MAX_VISIBLE and _queue.size() > 0:
		var item: Dictionary = _queue.pop_front()
		toasts.append({"text": item["text"], "kind": item["kind"], "age": 0.0})
		toasts[toasts.size() - 1]["age"] = -0.001 * toasts.size()   # stagger
	var i: int = 0
	while i < toasts.size():
		toasts[i]["age"] += delta
		if toasts[i]["age"] > LIFE:
			toasts.remove_at(i)
		else:
			i += 1
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var n: int = toasts.size()
	for idx in range(n):
		var t: Dictionary = toasts[idx]
		var age: float = float(t["age"])
		var text: String = str(t["text"])
		var kind: String = str(t["kind"])
		var warn_col: Color = LHUIKit.C_RED_L if kind == "danger" else LHUIKit.C_GOLD_L
		var avail_w: float = w - 40.0
		var fsize: int = LHUIKit.fit_size(text, avail_w, [11, 10, 9], "body")
		var tw: float = LHUIKit.text_width(text, fsize, "body") + 40.0
		var bw: float = minf(w, maxf(150.0, tw))
		var slide: float = clampf(age / SLIDE, 0.0, 1.0)
		var ease: float = 1.0 - pow(1.0 - slide, 3.0)
		var alpha: float = ease * clampf((LIFE - age) / 0.4, 0.0, 1.0)
		# stack is anchored to the bottom edge: newest toast at the bottom, older ones pushed up
		var from_bottom: int = n - 1 - idx
		var oy: float = (1.0 - ease) * 12.0
		var x: float = (w - bw) * 0.5
		var y: float = size.y - 22.0 - float(from_bottom) * 25.0 + oy
		var r := Rect2(x, y, bw, 22)
		draw_rect(Rect2(r.position.x + 2, r.position.y + 3, bw, 22), Color(0.02, 0.01, 0.01, 0.45 * alpha))
		LHUIKit.panel(self, r, "dark")
		draw_rect(Rect2(r.position.x + 2, r.position.y + 2, 3, 18), Color(warn_col, alpha))
		draw_rect(r.grow(1.0), Color(warn_col, 0.55 * alpha), false, 1.0)
		LHUIKit.icon(self, "ico_warning", Vector2(r.position.x + 9, r.position.y + 3), 1, Color(1, 1, 1, alpha))
		LHUIKit.text(self, Vector2(r.position.x + 29, r.position.y + 15), text, fsize, Color(LHUIKit.C_CREAM, alpha), "body", HORIZONTAL_ALIGNMENT_LEFT, bw - 34.0, true, Color(LHUIKit.C_OUTLINE, alpha))
