class_name StageBackground
extends Control
## Code-drawn dark stage: spotlight beams, warm floor glow, drifting light specks.

var _t: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	offset_left = 0
	offset_top = 0
	offset_right = 0
	offset_bottom = 0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 0.0 or h <= 0.0:
		return
	draw_rect(Rect2(0, 0, w, h), UI.BG)
	# deep gradient bands (drawn as translucent rounded rectangles)
	draw_circle(Vector2(w * 0.12, h * 0.04), w * 0.85, Color(0.24, 0.10, 0.36, 0.22))
	draw_circle(Vector2(w * 0.95, h * 0.24), w * 0.78, Color(0.05, 0.22, 0.32, 0.20))
	draw_circle(Vector2(w * 0.45, h * 1.02), w * 0.95, Color(0.22, 0.09, 0.24, 0.28))
	# spotlight beams from the top corners
	var sway := sin(_t * 0.35) * w * 0.035
	_poly(Vector2(w * 0.02, 0), Vector2(w * 0.20, 0), Vector2(w * 0.54 + sway, h), Vector2(w * 0.20 + sway, h), Color(1.0, 0.30, 0.55, 0.10))
	_poly(Vector2(w * 0.82, 0), Vector2(w * 0.98, 0), Vector2(w * 0.78 + sway, h), Vector2(w * 0.46 + sway, h), Color(0.28, 0.843, 0.91, 0.09))
	_poly(Vector2(w * 0.44, 0), Vector2(w * 0.56, 0), Vector2(w * 0.70 - sway, h), Vector2(w * 0.32 - sway, h), Color(0.96, 0.77, 0.33, 0.045))
	# floor line and stage arcs
	var floor_y := h * 0.90
	draw_line(Vector2(0, floor_y), Vector2(w, floor_y), Color(0.96, 0.77, 0.33, 0.07), 1.5)
	for i in range(4):
		var y := h + float(i) * -26.0
		draw_arc(Vector2(w * 0.5, y + 80.0), w * (0.55 - 0.08 * float(i)), PI + 0.15, TAU - 0.15, 40, Color(0.96, 0.77, 0.33, 0.07), 2.0)
	# specks of light
	for i in range(26):
		var fx := fmod(float(i) * 173.13 + _t * (4.0 + float(i % 5) * 2.0), w)
		var fy := fmod(float(i) * 97.71 + float(i * i) * 13.0, h * 0.85)
		var radius := 1.2 + float(i % 3) * 0.8
		var alpha := 0.10 + 0.10 * sin(_t * 1.2 + float(i))
		draw_circle(Vector2(fx, fy), radius, Color(0.96, 0.85, 0.65, maxf(0.0, alpha)))


func _poly(a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([a, b, c, d]), color)
