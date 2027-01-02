class_name UI
extends RefCounted
## Procedural UI kit: dark stage palette, big readable labels and thumb-friendly
## buttons. All styling is code-drawn; no bitmap UI assets are needed.

static var scale: float = 1.0

const BG := Color(0.031, 0.039, 0.086, 1.0)
const SURFACE := Color(0.078, 0.094, 0.169, 1.0)
const SURFACE2 := Color(0.118, 0.141, 0.251, 1.0)
const SURFACE3 := Color(0.169, 0.196, 0.329, 1.0)
const GOLD := Color(0.965, 0.769, 0.325, 1.0)
const PINK := Color(1.0, 0.302, 0.553, 1.0)
const CYAN := Color(0.278, 0.843, 0.910, 1.0)
const GREEN := Color(0.239, 0.863, 0.592, 1.0)
const RED := Color(1.0, 0.369, 0.424, 1.0)
const PURPLE := Color(0.545, 0.361, 0.965, 1.0)
const CAMERA_COLOR := Color(0.96, 0.85, 0.4, 1.0)
const TEXT := Color(0.961, 0.945, 0.910, 1.0)
const MUTED := Color(0.635, 0.655, 0.741, 1.0)
const DIM := Color(0.451, 0.475, 0.573, 1.0)
const INK := Color(0.043, 0.051, 0.102, 1.0)
# Touch targets: the 720-wide base viewport maps to about 400 dp on a phone,
# so 1 dp is about 1.8 viewport pixels. 48 dp = 87 px minimum.
const TOUCH_MIN := 87.0
static var safe_inset := Vector4.ZERO


static func fs(n: int) -> int:
	return int(round(float(n) * scale))


static func style(bg: Color, radius: int = 16, border: Color = Color(0, 0, 0, 0), bw: int = 0, pad_h: int = 16, pad_v: int = 12, shadow: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.border_color = border
	sb.border_width_left = bw
	sb.border_width_right = bw
	sb.border_width_top = bw
	sb.border_width_bottom = bw
	sb.content_margin_left = fs(pad_h)
	sb.content_margin_right = fs(pad_h)
	sb.content_margin_top = fs(pad_v)
	sb.content_margin_bottom = fs(pad_v)
	if shadow > 0:
		sb.shadow_color = Color(0, 0, 0, 0.35)
		sb.shadow_size = shadow
		sb.shadow_offset = Vector2(0, 4)
	return sb


static func label(text: String, size: int = 24, color: Color = TEXT, wrap: bool = true, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fs(size))
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	l.horizontal_alignment = align
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func rich(text: String, size: int = 23, color: Color = TEXT) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.add_theme_font_size_override("normal_font_size", fs(size))
	r.add_theme_font_size_override("bold_font_size", fs(size))
	r.add_theme_color_override("default_color", color)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.text = text
	return r


static func touch_min_height(min_h: float = 0.0) -> int:
	return int(round(maxf(min_h, TOUCH_MIN) * maxf(1.0, scale * 0.85)))


static func _autoload(node_name: String) -> Node:
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		return (loop as SceneTree).root.get_node_or_null(node_name)
	return null


static func _tr(key: String) -> String:
	var loc := _autoload("Loc")
	if loc != null:
		return String(loc.call("t", key))
	return key


static func setting(key: String, fallback: Variant = null) -> Variant:
	# Autoload-safe settings read (works in headless test scripts too).
	var loc := _autoload("Loc")
	if loc != null:
		return loc.get("settings").get(key, fallback)
	return fallback


static func _store_setting(key: String, value: Variant) -> void:
	var loc := _autoload("Loc")
	if loc != null:
		loc.get("settings")[key] = value
		loc.call("save_settings")


static func _sfx(sound: String) -> void:
	var au := _autoload("Audio")
	if au != null:
		au.call("play_sfx", sound)


static func haptics_on() -> bool:
	return bool(setting("haptics", true))


static func haptic(ms: int = 12) -> void:
	if haptics_on():
		Input.vibrate_handheld(ms)


static func button(text: String, variant: String = "primary", min_h: int = 58, font_size: int = 24) -> Button:
	var b := UIButton.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", fs(font_size))
	b.custom_minimum_size = Vector2(0, touch_min_height(float(min_h)))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bg := GOLD
	var fg := INK
	var border := Color(0, 0, 0, 0)
	var bw := 0
	match variant:
		"secondary":
			bg = SURFACE2
			fg = TEXT
			border = SURFACE3
			bw = 1
		"ghost":
			bg = Color(0.10, 0.12, 0.22, 0.55)
			fg = TEXT
			border = SURFACE3
			bw = 1
		"danger":
			bg = Color(0.25, 0.085, 0.12, 1.0)
			fg = Color(1.0, 0.72, 0.75, 1.0)
			border = Color(0.55, 0.20, 0.26, 1.0)
			bw = 1
		"good":
			bg = Color(0.055, 0.22, 0.17, 1.0)
			fg = Color(0.61, 0.97, 0.82, 1.0)
			border = Color(0.16, 0.48, 0.37, 1.0)
			bw = 1
		"pink":
			bg = PINK
			fg = INK
		"purple":
			bg = Color(0.26, 0.17, 0.48, 1.0)
			fg = TEXT
			border = PURPLE
			bw = 1
		"cyan":
			bg = CYAN
			fg = INK
	b.add_theme_stylebox_override("normal", style(bg, 16, border, bw, 14, 10))
	var hover := bg.lightened(0.10)
	b.add_theme_stylebox_override("hover", style(hover, 16, border, bw, 14, 10))
	b.add_theme_stylebox_override("pressed", style(bg.darkened(0.14), 16, border, bw, 14, 10))
	b.add_theme_stylebox_override("disabled", style(Color(0.10, 0.115, 0.19, 0.8), 16, SURFACE2, 1, 14, 10))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)
	b.add_theme_color_override("font_focus_color", fg)
	b.add_theme_color_override("font_disabled_color", DIM)
	return b


static func small_button(text: String, variant: String = "secondary") -> Button:
	var b := button(text, variant, 48, 20)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return b


static func option(items: Array, selected: int = 0) -> OptionButton:
	var o := OptionButton.new()
	o.focus_mode = Control.FOCUS_NONE
	o.add_theme_font_size_override("font_size", fs(24))
	o.add_theme_color_override("font_color", TEXT)
	o.add_theme_color_override("font_hover_color", TEXT)
	o.add_theme_color_override("font_pressed_color", TEXT)
	o.add_theme_stylebox_override("normal", style(SURFACE2, 14, SURFACE3, 1, 16, 12))
	o.add_theme_stylebox_override("hover", style(SURFACE3, 14, SURFACE3, 1, 16, 12))
	o.add_theme_stylebox_override("pressed", style(SURFACE3, 14, GOLD, 1, 16, 12))
	o.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	o.custom_minimum_size = Vector2(0, touch_min_height(60.0))
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for it in items:
		o.add_item(String(it))
	if selected >= 0 and selected < items.size():
		o.select(selected)
	return o


static func linked_option(items: Array, selected: int = 0) -> OptionButton:
	# OptionButton in Godot opens its popup in a separate window. For touch screens
	# we prefer modal choice sheets, so screens mostly use buttons, not this.
	return option(items, selected)


static func hbox(sep: int = 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", fs(sep))
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return h


static func vbox(sep: int = 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", fs(sep))
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return v


static func grid(cols: int = 2, sep_h: int = 10, sep_v: int = 10) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", fs(sep_h))
	g.add_theme_constant_override("v_separation", fs(sep_v))
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return g


static func spacer(h: int = 8) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, fs(h))
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func panel(bg: Color = SURFACE, radius: int = 20, border: Color = Color(0, 0, 0, 0), bw: int = 0, pad_h: int = 16, pad_v: int = 14, shadow: int = 0) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style(bg, radius, border, bw, pad_h, pad_v, shadow))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return p


static func card_panel(content: Control, accent: Color = Color(0, 0, 0, 0), bg: Color = SURFACE, pad_h: int = 16, pad_v: int = 14) -> PanelContainer:
	var p := panel(bg, 20, accent if accent.a > 0.0 else Color(0, 0, 0, 0), 1 if accent.a > 0.0 else 0, pad_h, pad_v)
	p.add_child(content)
	return p


static func chip(text: String, color: Color = GOLD, bg: Color = Color(0, 0, 0, 0)) -> PanelContainer:
	var p := PanelContainer.new()
	var back := bg if bg.a > 0.0 else Color(color.r, color.g, color.b, 0.14)
	var sb := style(back, 999, Color(color.r, color.g, color.b, 0.35), 1, 10, 4)
	p.add_theme_stylebox_override("panel", sb)
	var l := label(text, 18, color, false)
	l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p.add_child(l)
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func chip_row(items: Array) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", fs(6))
	flow.add_theme_constant_override("v_separation", fs(6))
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for item in items:
		if item is Dictionary:
			flow.add_child(chip(String(item.get("text", "")), item.get("color", GOLD)))
	return flow


static func bar(label_text: String, value: float, max_value: float, color: Color = GOLD, value_text: String = "") -> VBoxContainer:
	var v := vbox(4)
	var h := hbox(8)
	h.add_child(label(label_text, 20, MUTED, false))
	var vl := label(value_text if value_text != "" else str(int(round(value))), 20, color, false, HORIZONTAL_ALIGNMENT_RIGHT)
	vl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(vl)
	v.add_child(h)
	var pb := ProgressBar.new()
	pb.max_value = max_value
	pb.value = clampf(value, 0.0, max_value)
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, int(round(12.0 * scale)))
	pb.add_theme_stylebox_override("background", style(Color(0.04, 0.05, 0.10, 0.9), 6, Color(0, 0, 0, 0), 0, 0, 0))
	pb.add_theme_stylebox_override("fill", style(color, 6, Color(0, 0, 0, 0), 0, 0, 0))
	v.add_child(pb)
	return v


static func section(title: String, subtitle: String = "") -> VBoxContainer:
	var v := vbox(3)
	v.add_child(label(title, 27, TEXT, false))
	if subtitle != "":
		v.add_child(label(subtitle, 20, MUTED, true))
	return v


static func divider() -> ColorRect:
	var c := ColorRect.new()
	c.color = Color(1, 1, 1, 0.07)
	c.custom_minimum_size = Vector2(0, 1)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func full_rect(c: Control) -> void:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.offset_left = 0
	c.offset_top = 0
	c.offset_right = 0
	c.offset_bottom = 0


static func scaffold(app: Node, title: String, back_target: String = "", active_nav: String = "", kicker: String = "") -> Dictionary:
	var root := Control.new()
	full_rect(root)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margin := MarginContainer.new()
	full_rect(margin)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 10)
	root.add_child(margin)
	var outer := vbox(8)
	margin.add_child(outer)
	var header := hbox(8)
	outer.add_child(header)
	if back_target != "":
		var back := small_button(_tr("back"), "ghost")
		back.custom_minimum_size.x = fs(100)
		back.custom_minimum_size.y = touch_min_height()
		back.pressed.connect(func(): app.show_screen(back_target))
		header.add_child(back)
	var title_box := vbox(0)
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if kicker != "":
		title_box.add_child(label(kicker.to_upper(), 17, GOLD, false))
	title_box.add_child(label(title, 32, TEXT, false))
	header.add_child(title_box)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	outer.add_child(scroll)
	var content := vbox(14)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", fs(14))
	scroll.add_child(content)
	if active_nav != "":
		outer.add_child(_bottom_nav(app, active_nav))
	return {"root": root, "content": content, "scroll": scroll, "header": header}


static func _bottom_nav(app: Node, active: String) -> HBoxContainer:
	var nav := hbox(6)
	nav.size_flags_vertical = Control.SIZE_SHRINK_END
	var items := [["home", "home"], ["calendar", "calendar"], ["world", "world"], ["career", "career"]]
	for it in items:
		var b := button(_tr(String(it[1])), "primary" if it[0] == active else "secondary", 56, 20)
		b.pressed.connect(func(): app.show_screen(String(it[0])))
		nav.add_child(b)
	return nav


static func _apply_audio_settings() -> void:
	var au := _autoload("Audio")
	if au != null:
		au.call("apply_settings")


static func slider_row(title_text: String, key: String) -> VBoxContainer:
	var v := vbox(4)
	var h := hbox(8)
	h.add_child(label(title_text, 22, MUTED, false))
	var val := label("%d%%" % int(round(float(setting(key, 0.5)) * 100.0)), 22, GOLD, false, HORIZONTAL_ALIGNMENT_RIGHT)
	val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(val)
	v.add_child(h)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = float(setting(key, 0.5))
	s.custom_minimum_size = Vector2(0, touch_min_height(72.0))
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_theme_stylebox_override("slider", style(Color(0.05, 0.06, 0.12, 0.9), 4, Color(0, 0, 0, 0), 0, 0, 4))
	s.add_theme_stylebox_override("grabber_area", style(GOLD, 4, Color(0, 0, 0, 0), 0, 0, 4))
	s.add_theme_stylebox_override("grabber_area_highlight", style(GOLD.lightened(0.15), 4, Color(0, 0, 0, 0), 0, 0, 4))
	s.value_changed.connect(func(x: float):
		_store_setting(key, x)
		val.text = "%d%%" % int(round(x * 100.0))
		_apply_audio_settings())
	s.drag_ended.connect(func(_changed: bool): _sfx("click"))
	v.add_child(s)
	return v


static func header_stat(value: String, caption: String, color: Color = TEXT) -> VBoxContainer:
	var v := vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l1 := label(value, 24, color, false, HORIZONTAL_ALIGNMENT_CENTER)
	var l2 := label(caption.to_upper(), 15, MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(l1)
	v.add_child(l2)
	return v
