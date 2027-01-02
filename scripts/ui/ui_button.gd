class_name UIButton
extends Button
## Touch-friendly button. Enforces a 48 dp minimum target in UI.button, gives
## press feedback (scale pop) and light haptics, and swallows duplicate taps
## that land within the debounce window so a double tap never triggers twice.

var debounce_ms := 240
var _last_press_ms := -100000
var _tween: Tween = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	button_down.connect(_on_down)
	button_up.connect(_on_up)
	resized.connect(_recenter)
	_recenter()


func _recenter() -> void:
	pivot_offset = size * 0.5


func _input(event: InputEvent) -> void:
	# Runs before GUI input: a second tap on this button inside the debounce
	# window is consumed here, so accidental double taps do nothing.
	if disabled or not is_visible_in_tree():
		return
	var pos := Vector2.INF
	if event is InputEventScreenTouch and event.pressed:
		pos = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		pos = event.position
	if pos == Vector2.INF:
		return
	if not get_global_rect().has_point(pos):
		return
	var now := Time.get_ticks_msec()
	if now - _last_press_ms < debounce_ms:
		get_viewport().set_input_as_handled()
		return
	_last_press_ms = now


func _on_down() -> void:
	_pop(0.96)
	UI.haptic(10)


func _on_up() -> void:
	_pop(1.0)


func _pop(to_scale: float) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if not is_inside_tree():
		return
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2(to_scale, to_scale), 0.06)
