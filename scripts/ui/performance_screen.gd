extends Control
## Stage performance minigame. A scrolling pitch lane (slide or tap to follow
## the melody line), rhythm beat taps, breath hold and release, stage presence
## cues (swipe up = camera, hold = big note, double tap = dance), sweet-spot
## specials for high notes and ad-libs, a crowd energy meter and a combo
## multiplier. Song time comes from the monotonic clock, so timing stays in
## sync even when frames are slow. One pooled Stage node draws everything.

var app: Node
var args: Dictionary = {}
var _gs: GameState = null
var _event: Dictionary = {}
var _song: Dictionary = {}
var _song_id := ""
var _arrangement := "Band"
var _emotion := "confident"
var _singoff := false
var _round_kind := "solo"
var _plan: Dictionary = {}
var _chart: Dictionary = {}
var _run: Dictionary = {}
var _duration := 90.0
var _song_time := -2.0
var _base_time := -2.0
var _anchor_usec := 0
var _paused := false
var _done := false
var _shift := 0
# input
var _finger_down := false
var _finger_start := Vector2.ZERO
var _finger_pitch := 0.5
var _tap_pitch := 0.5
var _tap_pitch_until := -99.0
var _kb_pitch_until := -99.0
var _finger_down_usec := 0
var _finger_still_since := 0
var _swipe_fired := false
var _last_tap_usec := -1000000
var _last_tap_pos := Vector2.ZERO
var _touch_seen_usec := -1000000
var _holding_breath := false
var _big_btn_held := false
var _holding_big := false
var _camera_flash := 0.0
var _dance_flash := 0.0
var _breath_label_hold := false
# fc mode
var _fc_mode := ""
var _fc_artist_id := ""
# nodes
var _stage: Stage
var _score_label: Label
var _combo_label: Label
var _mult_label: Label
var _ctx_label: Label
var _breath_btn: Button
var _big_btn: Button
var _beat_btn: Button
var _cam_btn: Button
var _dance_btn: Button
var _progress: ProgressBar
var _breath_bar: ProgressBar
var _crowd_bar: ProgressBar
var _breath_caption: Label
var _crowd_caption: Label
var _pause_btn: Button
var _pause_overlay: Control
var _portrait_overlay: Control
var _side: PanelContainer
var _root_box: BoxContainer
var _hud_cache := ""
var _last_score := -1
var _plan_label: Label
var _plan_text := ""
var _countdown_cache := ""
var _beat_btn_label := "BEAT  (Space)"


class Stage extends Control:
	var chart: Dictionary = {}
	var run: Dictionary = {}
	var song_time := 0.0
	var approach := 1.7
	var show_finger := false
	var finger_pitch := 0.5
	var holding_breath := false
	var flash_text := ""
	var flash_alpha := 0.0
	var flash_color := Color(1, 1, 1, 1)
	var camera_flash := 0.0
	var dance_flash := 0.0
	var hit_x := 88.0
	var lane_top := 18.0
	var lane_bottom := 200.0
	var px_per_sec := 160.0
	var tol := 0.08
	var count_text := ""

	func pitch_y(p: float) -> float:
		return lane_bottom - clampf(p, 0.0, 1.0) * (lane_bottom - lane_top)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var font := ThemeDB.fallback_font
		draw_rect(Rect2(0, 0, w, h), Color(0.024, 0.029, 0.068, 1.0))
		lane_top = 26.0
		lane_bottom = h - 60.0
		hit_x = 92.0 if w > 520.0 else 76.0
		px_per_sec = (w - hit_x - 20.0) / maxf(0.5, approach)
		var lane_h := lane_bottom - lane_top
		draw_rect(Rect2(10.0, lane_top - 6.0, w - 20.0, lane_h + 12.0), Color(0.055, 0.07, 0.14, 1.0))
		for i in range(1, 5):
			var gy := lane_bottom - lane_h * float(i) / 5.0
			draw_line(Vector2(10.0, gy), Vector2(w - 10.0, gy), Color(1, 1, 1, 0.05), 1.0)
		# beat strip
		var strip_y := h - 44.0
		draw_rect(Rect2(10.0, strip_y, w - 20.0, 34.0), Color(0.07, 0.085, 0.17, 0.95))
		draw_line(Vector2(hit_x, strip_y), Vector2(hit_x, strip_y + 34.0), Color(UI.GOLD.r, UI.GOLD.g, UI.GOLD.b, 0.9), 3.0)
		for b in chart.get("beats", []):
			if bool(b.done):
				continue
			var bx := hit_x + (float(b.t) - song_time) * px_per_sec
			if bx < 14.0 or bx > w - 14.0:
				continue
			draw_circle(Vector2(bx, strip_y + 17.0), 10.0, Color(0.545, 0.361, 0.965, 0.95))
			draw_circle(Vector2(bx, strip_y + 17.0), 4.0, Color(1, 1, 1, 0.85))
		# melody notes + sustain bars
		var tol_px := maxf(9.0, tol * lane_h)
		var has_prev := false
		var prev_pos := Vector2.ZERO
		for n in chart.get("notes", []):
			if bool(n.scored):
				continue
			var t0 := float(n.t)
			var t1 := t0 + float(n.dur)
			if t1 < song_time - 0.15 or t0 > song_time + approach + 0.15:
				continue
			var x0 := hit_x + (t0 - song_time) * px_per_sec
			var x1 := hit_x + (t1 - song_time) * px_per_sec
			var y := pitch_y(float(n.pitch))
			var col := UI.GOLD
			if bool(n.high):
				col = UI.PINK
			var active := song_time >= t0 and song_time <= t1
			draw_rect(Rect2(x0, y - tol_px * 0.5, maxf(6.0, x1 - x0), tol_px), Color(col.r, col.g, col.b, 0.42 if active else 0.2))
			draw_line(Vector2(x0, y), Vector2(x1, y), Color(col.r, col.g, col.b, 0.98), 4.0 if not bool(n.high) else 6.0)
			draw_circle(Vector2(x0, y), 7.0, col)
			if bool(n.high):
				draw_circle(Vector2(x0, y), 13.0, Color(col.r, col.g, col.b, 0.35), false, 2.0)
			if has_prev and prev_pos.x > 0.0 and x0 < w:
				draw_line(prev_pos, Vector2(x0, y), Color(1, 1, 1, 0.16), 2.0)
			prev_pos = Vector2(x1, y)
			has_prev = true
		# specials (high notes and ad-libs)
		for s in chart.get("specials", []):
			if bool(s.done):
				continue
			var st := float(s.t)
			var se := float(s.end)
			if se < song_time or st > song_time + approach:
				continue
			var sx0 := hit_x + (st - song_time) * px_per_sec
			var sx1 := hit_x + (se - song_time) * px_per_sec
			var sy := pitch_y(float(s.pitch))
			var in_win := song_time >= st and song_time <= se
			var scol := UI.CYAN if String(s.kind) == "adlib" else UI.PINK
			draw_rect(Rect2(sx0, sy - tol_px * 1.15, maxf(8.0, sx1 - sx0), tol_px * 2.3), Color(scol.r, scol.g, scol.b, 0.22 if in_win else 0.1))
			draw_rect(Rect2(sx0, sy - tol_px * 1.15, maxf(8.0, sx1 - sx0), tol_px * 2.3), Color(scol.r, scol.g, scol.b, 0.8 if in_win else 0.35), false, 2.0)
			if in_win:
				draw_circle(Vector2(hit_x, sy), 18.0 + 4.0 * sin(song_time * 12.0), Color(scol.r, scol.g, scol.b, 0.7), false, 3.0)
		# stage cue markers
		for c in chart.get("cues", []):
			if bool(c.done):
				continue
			var ct := float(c.t)
			var cx := hit_x + (ct - song_time) * px_per_sec
			if cx < 12.0 or cx > w - 12.0:
				continue
			var ctype := String(c.type)
			var ccol := UI.CAMERA_COLOR
			var tag := "CAM"
			if ctype == "big_note":
				ccol = UI.GOLD
				tag = "BIG"
			elif ctype == "dance":
				ccol = UI.PURPLE
				tag = "DANCE"
			var active_c := song_time >= ct and song_time <= float(c.end) + 0.5
			draw_circle(Vector2(cx, lane_top + 10.0), 6.0, ccol)
			draw_string(font, Vector2(cx - 26.0, lane_top + 26.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(ccol.r, ccol.g, ccol.b, 1.0 if active_c else 0.75))
		# play line
		draw_line(Vector2(hit_x, lane_top - 6.0), Vector2(hit_x, lane_bottom + 6.0), Color(1, 1, 1, 0.8), 3.0)
		# finger / tap pitch line
		if show_finger:
			var fy := pitch_y(finger_pitch)
			draw_line(Vector2(10.0, fy), Vector2(w - 10.0, fy), Color(UI.CYAN.r, UI.CYAN.g, UI.CYAN.b, 0.8), 3.0)
			draw_circle(Vector2(hit_x, fy), 11.0, Color(UI.CYAN.r, UI.CYAN.g, UI.CYAN.b, 0.95))
		# glitch window
		var glitch: Dictionary = chart.get("glitch", {})
		if not glitch.is_empty() and song_time >= float(glitch.start) and song_time <= float(glitch.end):
			var pulse := 0.5 + 0.5 * sin(song_time * 10.0)
			draw_rect(Rect2(10.0, lane_top - 6.0, w - 20.0, lane_h + 12.0), Color(1.0, 0.2, 0.25, 0.1 + 0.08 * pulse))
			draw_string(font, Vector2(14.0, lane_top + 48.0), "BACKING TRACK FAILURE - HOLD YOUR PITCH", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.0, 0.6, 0.62, 1.0))
		# camera / dance feedback frames
		if camera_flash > 0.0:
			draw_rect(Rect2(4.0, 4.0, w - 8.0, h - 8.0), Color(0.96, 0.85, 0.4, 0.75 * clampf(camera_flash, 0.0, 1.0)), false, 5.0)
		if dance_flash > 0.0:
			draw_rect(Rect2(10.0, 10.0, w - 20.0, h - 20.0), Color(UI.PURPLE.r, UI.PURPLE.g, UI.PURPLE.b, 0.7 * clampf(dance_flash, 0.0, 1.0)), false, 6.0)
		# countdown
		if song_time < 0.0:
			draw_rect(Rect2(0, 0, w, h), Color(0.02, 0.025, 0.06, 0.55))
			draw_string(font, Vector2(0, h * 0.42), "GET READY", HORIZONTAL_ALIGNMENT_CENTER, w, 34, UI.GOLD)
			draw_string(font, Vector2(0, h * 0.42 + 54.0), count_text, HORIZONTAL_ALIGNMENT_CENTER, w, 48, UI.TEXT)
		# judgment flash
		if flash_alpha > 0.0:
			var fc := flash_color
			fc.a = clampf(flash_alpha, 0.0, 1.0)
			draw_string(font, Vector2(0, lane_top + 82.0), flash_text, HORIZONTAL_ALIGNMENT_CENTER, w, 32, fc)


func _loc_setting(key: String, fallback: Variant) -> Variant:
	return Loc.settings.get(key, fallback)


func _mobile() -> bool:
	return OS.has_feature("mobile")


func _ready() -> void:
	UI.full_rect(self)
	_gs = app.game
	_fc_mode = String(args.get("fc_mode", ""))
	_fc_artist_id = String(args.get("artist_id", ""))
	if _fc_mode == "" and (_gs == null or not args.has("event")):
		app.show_screen("title")
		return
	if _fc_mode != "":
		_event = {"id": "fc_%s_%s" % [_fc_mode, _fc_artist_id], "title": "Four Chairs: %s" % _fc_mode.replace("_", " ").capitalize(), "kind": "four_chairs"}
	else:
		_event = args.event
	_song_id = String(args.get("song_id", "coronation"))
	_arrangement = String(args.get("arrangement", "Band"))
	_emotion = String(args.get("emotion", "confident"))
	_singoff = bool(args.get("singoff", false))
	_song = SongLibrary.get_song(_song_id)
	_round_kind = "four_chairs" if _fc_mode != "" else ("singoff" if _singoff else String(_event.get("kind", "solo")))
	_plan = _resolve_plan()
	if _fc_mode != "":
		_shift = PerformanceLogic.best_shift(_song, String(_fc_artist().get("voice_type", "Mezzo")))
	else:
		_shift = PerformanceLogic.best_shift(_song, String(_gs.player.voice_type))
	var seed_v := 7
	var day_v := 1
	var season_v := 1
	if _fc_mode != "" and app.fc_game != null:
		seed_v = int(app.fc_game.seed_value)
		day_v = int(app.fc_game.season_no)
		season_v = int(app.fc_game.season_no)
	elif _gs != null:
		seed_v = int(_gs.seed_value)
		day_v = int(_gs.day)
		season_v = int(_gs.season.get("number", 1))
	var rng := Util.rng(seed_v, "chart_%s_%s_%s" % [_song_id, _round_kind, String(_event.id)], day_v * 41 + season_v * 1000)
	var glitch_roll := rng.randf()
	_chart = PitchGame.build_chart(_song, _round_kind, rng, {
		"plan": _plan, "note_speed": float(_loc_setting("note_speed", 1.0)),
		"backing_glitch": glitch_roll < 0.14 and not _singoff, "song_id": _song_id,
	})
	_run = PitchGame.new_run(_chart)
	_duration = float(_chart.duration)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_apply_orientation()
	_build_ui()
	_song_time = -2.0
	_base_time = -2.0
	_anchor_usec = Time.get_ticks_usec()
	_plan_text = "Stage plan: " + ("  |  ".join(_chart.mods) if not _chart.mods.is_empty() else "default")
	_plan_label.text = _plan_text


func _resolve_plan() -> Dictionary:
	if _fc_mode != "":
		return {}
	if _singoff:
		return StagePlan.default_plan("Stripped")
	var plans: Dictionary = _gs.season.get("stage_plan", {})
	if plans.has(String(_event.id)) and plans[String(_event.id)] is Dictionary:
		return plans[String(_event.id)]
	return StagePlan.default_plan(_arrangement)


func _fc_artist() -> Dictionary:
	if app.fc_game == null:
		return {}
	if _fc_artist_id != "" and app.fc_game.artists.has(_fc_artist_id):
		return app.fc_game.artists[_fc_artist_id]
	return {}


func _apply_orientation() -> void:
	# Landscape is the natural shape for the pitch lane. The game asks for it on
	# phones; if the device stays portrait, a clear prompt explains the options.
	if not _mobile():
		return
	if bool(_loc_setting("pitch_landscape", true)):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE)


func _exit_tree() -> void:
	if _mobile():
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT)


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = UI.BG
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full_rect(bg)
	add_child(bg)
	var margin := MarginContainer.new()
	UI.full_rect(margin)
	var si := UI.safe_inset
	margin.add_theme_constant_override("margin_left", 10 + int(si.x))
	margin.add_theme_constant_override("margin_right", 10 + int(si.z))
	margin.add_theme_constant_override("margin_top", 8 + int(si.y))
	margin.add_theme_constant_override("margin_bottom", 8 + int(si.w))
	add_child(margin)
	var outer := UI.vbox(6)
	margin.add_child(outer)

	# header
	var head := UI.hbox(8)
	_beat_btn_label = "BEAT (Space)"
	var title_col := UI.vbox(0)
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_child(UI.label(String(_song.title), 24, UI.GOLD, false))
	title_col.add_child(UI.label("%s  |  %s  |  %s  |  %s  |  diff %.1f" % [String(_event.get("title", "Performance")), String(_song.genre), _arrangement, _round_kind.replace("_", " "), float(_chart.eff_diff)], 17, UI.MUTED, true))
	head.add_child(title_col)
	_score_label = UI.label("SCORE 0", 21, UI.TEXT, false)
	_score_label.size_flags_horizontal = Control.SIZE_SHRINK_END
	head.add_child(_score_label)
	_mult_label = UI.label("x1.0", 21, UI.PINK, false)
	_mult_label.size_flags_horizontal = Control.SIZE_SHRINK_END
	head.add_child(_mult_label)
	_pause_btn = UI.small_button("II", "ghost")
	_pause_btn.custom_minimum_size.x = UI.fs(66)
	_pause_btn.pressed.connect(_toggle_pause)
	head.add_child(_pause_btn)
	outer.add_child(head)
	_progress = ProgressBar.new()
	_progress.max_value = 100.0
	_progress.show_percentage = false
	_progress.custom_minimum_size = Vector2(0, 8)
	_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress.add_theme_stylebox_override("background", UI.style(Color(0.04, 0.05, 0.1, 0.9), 4, Color(0, 0, 0, 0), 0, 0, 0))
	_progress.add_theme_stylebox_override("fill", UI.style(UI.GOLD, 4, Color(0, 0, 0, 0), 0, 0, 0))
	outer.add_child(_progress)

	# main row: stage + control side (order flips for left-handed players)
	_root_box = UI.hbox(8)
	_root_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(_root_box)
	_stage = Stage.new()
	_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.custom_minimum_size = Vector2(260, 240)
	_stage.clip_contents = true
	_stage.chart = _chart
	_stage.run = _run
	_stage.approach = float(_chart.approach)
	_stage.tol = float(_chart.pitch_tol)
	_stage.gui_input.connect(_on_stage_input)
	_side = UI.panel(UI.SURFACE, 18, Color(1, 1, 1, 0.06), 1, 10, 8)
	_side.custom_minimum_size.x = int(212 * maxf(1.0, UI.scale * 0.9))
	_side.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_build_side()
	var left_handed := bool(_loc_setting("left_handed", false))
	if left_handed:
		_root_box.add_child(_side)
		_root_box.add_child(_stage)
	else:
		_root_box.add_child(_stage)
		_root_box.add_child(_side)
	outer.add_child(UI.label("Slide or tap in the lane to follow the melody. Tap BEAT on purple markers. Swipe up = camera, hold = big note, double tap = dance.", 16, UI.DIM, true, HORIZONTAL_ALIGNMENT_CENTER))
	if _mobile() and bool(_loc_setting("pitch_landscape", true)):
		call_deferred("_maybe_show_rotate_prompt")


func _build_side() -> void:
	var v := UI.vbox(6)
	_side.add_child(v)
	_combo_label = UI.label("COMBO 0", 20, UI.CYAN, false, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_combo_label)
	_breath_caption = UI.label("BREATH", 15, UI.MUTED, false)
	v.add_child(_breath_caption)
	_breath_bar = _make_meter(UI.CYAN)
	v.add_child(_breath_bar)
	_crowd_caption = UI.label("CROWD 35%", 15, UI.MUTED, false)
	v.add_child(_crowd_caption)
	_crowd_bar = _make_meter(UI.PINK)
	v.add_child(_crowd_bar)
	_ctx_label = UI.label("Get ready.", 17, UI.MUTED, true, HORIZONTAL_ALIGNMENT_CENTER)
	_ctx_label.custom_minimum_size.y = UI.fs(46)
	v.add_child(_ctx_label)
	_beat_btn = UI.button(_beat_btn_label, "purple", 60, 19)
	_beat_btn.pressed.connect(_tap_beat)
	v.add_child(_beat_btn)
	_breath_btn = UI.button("HOLD BREATH (H)", "cyan", 56, 18)
	_breath_btn.button_down.connect(func(): _set_breath(true))
	_breath_btn.button_up.connect(func(): _set_breath(false))
	v.add_child(_breath_btn)
	_big_btn = UI.button("BIG NOTE (hold, B)", "primary", 56, 18)
	_big_btn.button_down.connect(func(): _big_btn_held = true)
	_big_btn.button_up.connect(func(): _big_btn_held = false)
	v.add_child(_big_btn)
	var row := UI.hbox(6)
	_cam_btn = UI.button("CAMERA (C)", "secondary", 54, 16)
	_cam_btn.pressed.connect(func(): _do_cue("camera"))
	row.add_child(_cam_btn)
	_dance_btn = UI.button("DANCE (V)", "secondary", 54, 16)
	_dance_btn.pressed.connect(func(): _do_cue("dance"))
	row.add_child(_dance_btn)
	v.add_child(row)
	_plan_label = UI.label("", 14, UI.DIM, true, HORIZONTAL_ALIGNMENT_CENTER)
	_plan_label.custom_minimum_size.y = UI.fs(28)
	v.add_child(_plan_label)
	_pause_overlay = Control.new()
	UI.full_rect(_pause_overlay)
	_pause_overlay.visible = false
	_pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_pause_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.012, 0.03, 0.82)
	UI.full_rect(dim)
	_pause_overlay.add_child(dim)
	var center := CenterContainer.new()
	UI.full_rect(center)
	_pause_overlay.add_child(center)
	var pp := UI.panel(UI.SURFACE, 22, Color(UI.GOLD.r, UI.GOLD.g, UI.GOLD.b, 0.4), 1, 18, 16)
	pp.custom_minimum_size.x = int(300 * maxf(1.0, UI.scale * 0.9))
	center.add_child(pp)
	var pv := UI.vbox(8)
	pp.add_child(pv)
	pv.add_child(UI.label("PAUSED", 26, UI.GOLD, false, HORIZONTAL_ALIGNMENT_CENTER))
	pv.add_child(UI.label("The song clock is frozen. Resume when you are ready.", 18, UI.MUTED, true, HORIZONTAL_ALIGNMENT_CENTER))
	var resume := UI.button("Resume", "primary", 58, 22)
	resume.pressed.connect(_toggle_pause)
	pv.add_child(resume)
	var restart := UI.button("Restart Song", "secondary", 54, 20)
	restart.pressed.connect(func(): app.show_screen("performance", args))
	pv.add_child(restart)


func _make_meter(col: Color) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.max_value = 100.0
	pb.value = 0.0
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, 12)
	pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pb.add_theme_stylebox_override("background", UI.style(Color(0.04, 0.05, 0.1, 0.9), 5, Color(0, 0, 0, 0), 0, 0, 0))
	pb.add_theme_stylebox_override("fill", UI.style(col, 5, Color(0, 0, 0, 0), 0, 0, 0))
	return pb


func _maybe_show_rotate_prompt() -> void:
	if _done or _portrait_overlay != null:
		return
	var vp := get_viewport_rect().size
	if vp.x >= vp.y:
		return
	# Still portrait: explain clearly and let the player choose.
	_apply_orientation()
	_portrait_overlay = Control.new()
	UI.full_rect(_portrait_overlay)
	_portrait_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_portrait_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.012, 0.03, 0.9)
	UI.full_rect(dim)
	_portrait_overlay.add_child(dim)
	var center := CenterContainer.new()
	UI.full_rect(center)
	_portrait_overlay.add_child(center)
	var p := UI.panel(UI.SURFACE, 22, Color(UI.GOLD.r, UI.GOLD.g, UI.GOLD.b, 0.45), 2, 18, 16)
	p.custom_minimum_size.x = int(320 * maxf(1.0, UI.scale * 0.9))
	center.add_child(p)
	var v := UI.vbox(8)
	p.add_child(v)
	v.add_child(UI.label("TURN YOUR PHONE SIDEWAYS", 24, UI.GOLD, false, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.label("The pitch lane is wider in landscape. Rotate your phone, or keep portrait to continue. You can change this in Settings.", 19, UI.TEXT, true, HORIZONTAL_ALIGNMENT_CENTER))
	var go := UI.button("Keep Playing in Portrait", "secondary", 56, 20)
	go.pressed.connect(func(): _dismiss_rotate_prompt())
	v.add_child(go)


func _dismiss_rotate_prompt() -> void:
	if _portrait_overlay != null and is_instance_valid(_portrait_overlay):
		_portrait_overlay.queue_free()
	_portrait_overlay = null
	_anchor_usec = Time.get_ticks_usec()


func _emotion_matches(emotion: String, mood: String) -> bool:
	match emotion:
		"confident":
			return mood in ["Fierce", "Anthemic", "Defiant", "Bold", "Empowering"]
		"vulnerable":
			return mood in ["Tender", "Brooding", "Heartbreak", "Sad", "Yearning"]
		_:
			return mood in ["Joyful", "Playful", "Cheeky", "Upbeat", "Fun"]


func _ctx() -> Dictionary:
	if _fc_mode != "":
		var a := _fc_artist()
		var st: Dictionary = a.get("stats", {})
		return {
			"stats": {"vocal": float(st.get("vocal", 55)), "breath": float(st.get("breath", 55)), "dance": float(st.get("dance", 55)), "charisma": float(st.get("charisma", 55)), "nerve": float(st.get("nerve", 55))},
			"song": _song, "key_fit": PerformanceLogic.key_fit(_song, _shift, String(a.get("voice_type", "Mezzo"))),
			"energy": 85.0, "burnout": 0.0, "voice_lost_days": 0, "genre_prof": 0.4, "arrangement": "Band",
			"rehearsal_bonus": 0.0, "mentor_bonus": 0.0, "partner_mod": 0.0, "is_singoff": false, "backing_glitch": false,
		}
	var season: Dictionary = _gs.season
	var theme_fit := false
	var has_theme := String(_event.get("theme", "")) != "" and not _singoff and String(_event.get("kind", "")) != "results"
	if has_theme:
		theme_fit = String(_song.genre) in SeasonFlow.theme_genres(String(_event.theme))
	var partner_mod := 0.0
	if String(_event.get("kind", "")) == "group" and String(season.get("group_partner_style", "")) != "":
		partner_mod = float(WorldData.GROUP_STYLES[String(season.group_partner_style)].mod)
	var prof := float(int(_gs.player.genre_prof.get(String(_song.genre), 12))) / 100.0
	var glitch: Dictionary = _chart.get("glitch", {})
	var glitch_hit: bool = not glitch.is_empty() and _song_time >= float(glitch.start) and _song_time <= float(glitch.end)
	var ctx := {
		"stats": _gs.player.stats, "song": _song, "key_fit": PerformanceLogic.key_fit(_song, _shift, String(_gs.player.voice_type)),
		"energy": float(_gs.player.energy), "burnout": float(_gs.player.burnout), "voice_lost_days": int(_gs.player.get("voice_lost_days", 0)),
		"genre_prof": prof, "arrangement": _arrangement, "rehearsal_bonus": 0.0 if _singoff else float(season.get("rehearsal_bonus", 0.0)),
		"mentor_bonus": 0.0 if _singoff else float(season.get("mentor_bonus", 0.0)), "partner_mod": partner_mod, "is_singoff": _singoff,
		"backing_glitch": glitch_hit,
	}
	if has_theme:
		ctx["theme_fit"] = theme_fit
	return ctx


# ------------------------------------------------------------------ input

func _pitch_at_y(y: float) -> float:
	var span := maxf(1.0, _stage.lane_bottom - _stage.lane_top)
	return clampf((_stage.lane_bottom - y) / span, 0.0, 1.0)


func _current_pitch() -> float:
	if _finger_down:
		return _finger_pitch
	return _tap_pitch


func _pitch_active() -> bool:
	return _finger_down or _song_time <= _tap_pitch_until or _song_time <= _kb_pitch_until


func _on_stage_input(event: InputEvent) -> void:
	if _done or _paused or _song_time < -0.05:
		return
	var now_usec := Time.get_ticks_usec()
	if event is InputEventScreenTouch:
		_touch_seen_usec = now_usec
		if event.index != 0:
			return
		_handle_touch(event.pressed, event.position, now_usec)
	elif event is InputEventScreenDrag:
		_touch_seen_usec = now_usec
		if event.index != 0 or not _finger_down:
			return
		_handle_drag(event.position, now_usec)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if now_usec - _touch_seen_usec < 250000:
			return
		_handle_touch(event.pressed, event.position, now_usec)
	elif event is InputEventMouseMotion:
		if now_usec - _touch_seen_usec < 250000:
			return
		if _finger_down:
			_handle_drag(event.position, now_usec)


func _handle_touch(pressed: bool, pos: Vector2, now_usec: int) -> void:
	if pressed:
		_finger_down = true
		_finger_start = pos
		_finger_down_usec = now_usec
		_finger_still_since = now_usec
		_swipe_fired = false
		_finger_pitch = _pitch_at_y(pos.y)
		_tap_pitch = _finger_pitch
		_tap_pitch_until = _song_time + 0.1
		if now_usec - _last_tap_usec < 280000 and pos.distance_to(_last_tap_pos) < 84.0 * maxf(1.0, UI.scale):
			_last_tap_usec = -1000000
			_do_cue("dance")
		else:
			_last_tap_usec = now_usec
			_last_tap_pos = pos
	else:
		if _finger_down:
			_tap_pitch = _finger_pitch
			_tap_pitch_until = _song_time + 0.16
		_finger_down = false
		_swipe_fired = false


func _handle_drag(pos: Vector2, now_usec: int) -> void:
	_finger_pitch = _pitch_at_y(pos.y)
	_tap_pitch = _finger_pitch
	if pos.distance_to(_finger_start) > 18.0 * maxf(1.0, UI.scale * 0.8):
		_finger_still_since = now_usec
	if not _swipe_fired and (_finger_start.y - pos.y) > 62.0 and absf(pos.x - _finger_start.x) < 110.0 and now_usec - _finger_down_usec < 500000:
		_swipe_fired = true
		_do_cue("camera")


func _set_breath(value: bool) -> void:
	_holding_breath = value and not _done and not _paused and _song_time >= -0.05


func _flash(text: String, color: Color) -> void:
	_stage.flash_text = text
	_stage.flash_color = color
	_stage.flash_alpha = 1.0


func _tap_beat() -> void:
	if _done or _paused or _song_time < 0.0:
		return
	var res := PitchGame.tap_beat(_run, _chart, _song_time)
	if bool(res.ok):
		var judge := String(res.judge)
		if judge == "perfect":
			_flash("PERFECT BEAT", UI.GOLD)
			Audio.play_sfx("note")
			UI.haptic(10)
		elif judge == "great":
			_flash("GREAT BEAT", UI.GREEN)
			Audio.play_sfx("note")
		else:
			_flash("GOOD BEAT", UI.CYAN)
			Audio.play_sfx("note")
	else:
		Audio.play_sfx("miss")


func _do_cue(kind: String) -> void:
	if _done or _paused or _song_time < 0.0:
		return
	var res := PitchGame.do_cue(_run, _chart, kind, _song_time, _holding_big)
	if bool(res.ok):
		var label := "CAMERA" if kind == "camera" else ("BIG NOTE" if kind == "big_note" else "DANCE HIT")
		_flash("%s %s" % [String(res.judge).to_upper(), label], UI.GOLD if kind == "big_note" else (UI.CYAN if kind == "camera" else UI.PURPLE))
		Audio.play_sfx("success" if String(res.judge) == "perfect" else "note")
		UI.haptic(12)
		if kind == "camera":
			_camera_flash = 1.0
		elif kind == "dance":
			_dance_flash = 1.0
	else:
		_flash("MISSED " + kind.to_upper().replace("_", " "), UI.RED)
		Audio.play_sfx("miss")


func _unhandled_input(event: InputEvent) -> void:
	if _done or not (event is InputEventKey):
		return
	var key: int = event.keycode
	if key == KEY_ESCAPE or key == KEY_P:
		if event.pressed and not event.echo:
			_toggle_pause()
		get_viewport().set_input_as_handled()
		return
	if _paused:
		return
	if key == KEY_H:
		_set_breath(event.pressed)
		get_viewport().set_input_as_handled()
		return
	if key == KEY_B:
		_big_btn_held = event.pressed
		get_viewport().set_input_as_handled()
		return
	if key == KEY_UP or key == KEY_W or key == KEY_DOWN or key == KEY_S:
		if event.pressed:
			var step := 0.05 if (key == KEY_UP or key == KEY_W) else -0.05
			_tap_pitch = clampf(_tap_pitch + step, 0.0, 1.0)
			_kb_pitch_until = _song_time + 0.4
		get_viewport().set_input_as_handled()
		return
	if not event.pressed or event.echo:
		return
	match key:
		KEY_SPACE:
			_tap_beat()
		KEY_C:
			_do_cue("camera")
		KEY_V, KEY_X:
			_do_cue("dance")


# ------------------------------------------------------------------ loop

func _toggle_pause() -> void:
	if _done:
		return
	_paused = not _paused
	if _paused:
		_base_time = _song_time
		_anchor_usec = Time.get_ticks_usec()
		_holding_breath = false
		_big_btn_held = false
		_finger_down = false
	else:
		_anchor_usec = Time.get_ticks_usec()
	if _pause_overlay != null:
		_pause_overlay.visible = _paused
	Audio.play_sfx("click")


func set_time_for_test(t: float) -> void:
	# Headless smoke helper: keep the real clock but re-anchor to song time t.
	_base_time = t
	_anchor_usec = Time.get_ticks_usec()
	_song_time = t
	_tap_pitch_until = -99.0
	_kb_pitch_until = -99.0


func _process(_delta: float) -> void:
	if _done or _stage == null:
		return
	if _paused:
		return
	var now_usec := Time.get_ticks_usec()
	var prev_time := _song_time
	_song_time = PitchGame.song_time_from_clock(_anchor_usec, now_usec, _base_time)
	var dt := clampf(_song_time - prev_time, 0.0, 0.25)
	# Finger held still = big note hold.
	var finger_big := _finger_down and _song_time >= 0.0 and now_usec - _finger_still_since >= 420000
	_holding_big = _big_btn_held or finger_big
	_camera_flash = maxf(0.0, _camera_flash - dt * 2.4)
	_dance_flash = maxf(0.0, _dance_flash - dt * 2.4)
	_stage.flash_alpha = maxf(0.0, float(_stage.flash_alpha) - dt * 2.2)
	if _song_time >= 0.0:
		var pitch := _current_pitch()
		PitchGame.tick(_run, _chart, _song_time, dt, pitch, _pitch_active(), _holding_breath, _holding_big)
	# stage sync
	_stage.song_time = _song_time
	_stage.show_finger = _pitch_active()
	_stage.finger_pitch = _current_pitch()
	_stage.holding_breath = _holding_breath
	_stage.camera_flash = _camera_flash
	_stage.dance_flash = _dance_flash
	var count_now := ""
	if _song_time < 0.0:
		count_now = str(int(ceil(-_song_time)))
		if count_now == "0":
			count_now = "GO"
	if count_now != _countdown_cache:
		_countdown_cache = count_now
		_stage.count_text = count_now
	_stage.queue_redraw()
	_update_hud()
	if _song_time >= _duration:
		_finish()


func _update_hud() -> void:
	_progress.value = clampf(_song_time / maxf(1.0, _duration), 0.0, 1.0) * 100.0
	# breath meter: active breath window progress, or general readiness.
	var bval := 100.0
	var btext := "BREATH"
	var holding_window := false
	for b in _chart.breaths:
		if bool(b.evaluated):
			continue
		var ws := float(b.window_start)
		var we := float(b.window_end)
		if _song_time >= ws - 0.55 and _song_time <= we:
			var ratio := clampf(float(b.held) / maxf(0.001, we - ws), 0.0, 1.0) + (0.0 if not _holding_breath else clampf((_song_time - maxf(ws, _song_time - 0.05)) / maxf(0.001, we - ws), 0.0, 1.0))
			bval = clampf(ratio, 0.0, 1.0) * 100.0
			holding_window = true
			btext = "HOLD BREATH!" if not _holding_breath else "HOLDING"
			break
		elif _song_time < ws - 0.55:
			break
	if not holding_window:
		bval = 100.0 if not _holding_breath else 70.0
		btext = "BREATH READY"
	_breath_bar.value = bval
	_crowd_bar.value = clampf(float(_run.crowd), 0.0, 100.0)
	var combo := int(_run.combo)
	var mult := PitchGame.combo_multiplier(combo)
	# live estimate, no allocations in the common case
	var pitch_est := float(_run.pitch_sum) / maxf(0.001, float(_run.pitch_time)) if float(_run.pitch_time) > 0.05 else 0.5
	var timing_est := 1.0 if int(_run.timing_total) == 0 else float(_run.timing_points) / float(_run.timing_total)
	var skill := 100.0 * (0.34 * pitch_est + 0.22 * timing_est + 0.14 * 0.8 + 0.10 * (0.7 * 0.7 + 0.3 * (float(_run.crowd) / 100.0)) + 0.10 * clampf(float(_run.combo_max) / 12.0, 0.0, 1.0))
	var score_now := int(round(clampf(skill, 0.0, 100.0)))
	var hud := "%d|%d|%d|%d|%d" % [score_now, combo, int(mult * 10.0), int(bval), int(float(_run.crowd))]
	if hud != _hud_cache:
		_hud_cache = hud
		if score_now != _last_score:
			_last_score = score_now
			_score_label.text = "SCORE %d" % score_now
		_combo_label.text = "COMBO %d" % combo
		_mult_label.text = "x%.1f" % mult
		_breath_caption.text = btext
		_crowd_caption.text = "CROWD %d%%" % int(float(_run.crowd))
	if _song_time < 0.0:
		_ctx_label.text = "Get ready. Follow the melody line with your finger."
	elif _holding_big:
		_ctx_label.text = "Big note held! Keep the pitch steady."
	elif holding_window:
		_ctx_label.text = "HOLD BREATH until the bar fills, then release."
	else:
		_ctx_label.text = "Follow the melody line. Tap BEAT, swipe up, hold or double tap."


func _finish() -> void:
	if _done:
		return
	_done = true
	_holding_breath = false
	_holding_big = false
	var m := PitchGame.finalize(_run, _chart)
	m["emotion_choice"] = _emotion
	m["emotion_match"] = _emotion_matches(_emotion, String(_song.mood))
	var perf := PerformanceLogic.compute_score(m, _ctx())
	perf["song_id"] = _song_id
	perf["song_title"] = String(_song.title)
	perf["arrangement"] = _arrangement
	perf["emotion"] = _emotion
	perf["shift"] = _shift
	perf["metrics"] = m
	perf["breakdown"] = m.breakdown
	perf["stage_bonus"] = 0.0
	perf["minigame"] = {
		"round": _round_kind, "combo_max": int(m.combo_max), "max_multiplier": float(m.max_multiplier),
		"sweet_hits": int(m.sweet_hits), "sweet_total": int(m.sweet_total), "judgments": m.judgments,
		"mods": _chart.mods, "plan": _chart.get("plan", {}),
	}
	if _fc_mode != "":
		app.complete_fc_performance(perf, _fc_mode, _fc_artist_id)
	elif _singoff:
		app.complete_singoff(perf)
	else:
		app.complete_performance(perf)
