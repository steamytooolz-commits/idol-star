extends Control
## The live performance minigame: scrolling 3-lane pitch notes, breath holds,
## dance button sequences, backing-track glitches and pre-show emotion.

const APPROACH := 1.55

var app: Node
var args: Dictionary = {}
var _gs: GameState
var _event: Dictionary = {}
var _song: Dictionary = {}
var _song_id := ""
var _arrangement := "Band"
var _emotion := "confident"
var _singoff := false
var _tl: Dictionary = {}
var _metrics: Dictionary = {}
var _song_time := -1.6
var _holding := false
var _combo := 0
var _shift := 0
var _glitch_happened := false
var _dance_active := false
var _dance_dirs: Array = []
var _dance_idx := 0
var _dance_ev: Dictionary = {}
var _done := false
var _stage: Stage
var _score_label: Label
var _combo_label: Label
var _ctx_label: Label
var _hold_btn: Button
var _dance_row: HBoxContainer
var _progress: ProgressBar
var _flash_text := ""
var _flash_alpha := 0.0
var _flash_color := Color(1, 1, 1, 1)


class Stage extends Control:
	var notes: Array = []
	var events: Array = []
	var song_time := 0.0
	var duration := 90.0
	var holding := false
	var flash_text := ""
	var flash_alpha := 0.0
	var flash_color := Color(1, 1, 1, 1)
	var lane_flash: Array = [0.0, 0.0, 0.0]
	var dance_active := false
	var dance_dirs: Array = []
	var dance_idx := 0
	var glitch: Dictionary = {}
	var active_breath: Dictionary = {}

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var font := ThemeDB.fallback_font
		draw_rect(Rect2(0, 0, w, h), Color(0.028, 0.033, 0.075, 1.0))
		var pad := 12.0
		var lane_w := (w - pad * 2.0) / 3.0
		var top_y := 96.0
		var hit_y := h - 86.0
		for i in range(3):
			var x := pad + lane_w * float(i)
			var bg := Color(0.075, 0.09, 0.17, 1.0) if i % 2 == 0 else Color(0.06, 0.075, 0.145, 1.0)
			draw_rect(Rect2(x, top_y, lane_w, hit_y - top_y), bg)
			if float(lane_flash[i]) > 0.0:
				draw_rect(Rect2(x, hit_y - 110.0, lane_w, 130.0), Color(0.965, 0.769, 0.325, 0.28 * float(lane_flash[i])))
			draw_line(Vector2(x, top_y), Vector2(x, hit_y + 14.0), Color(1, 1, 1, 0.09), 2.0)
		draw_line(Vector2(pad + lane_w * 3.0, top_y), Vector2(pad + lane_w * 3.0, hit_y + 14.0), Color(1, 1, 1, 0.09), 2.0)
		for i in range(3):
			var cx := pad + lane_w * (float(i) + 0.5)
			draw_rect(Rect2(cx - 42.0, hit_y - 9.0, 84.0, 18.0), Color(0.965, 0.769, 0.325, 0.9))
			draw_rect(Rect2(cx - 28.0, hit_y - 3.0, 56.0, 6.0), Color(0.04, 0.05, 0.1, 0.55))
			draw_string(font, Vector2(cx - 8.0, h - 24.0), ["A", "S", "D"][i], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.63, 0.65, 0.74, 0.9))
		# falling pitch notes
		for n in notes:
			if bool(n.done):
				continue
			var dt := float(n.t) - song_time
			if dt > APPROACH or dt < -0.3:
				continue
			var y := hit_y - (dt / APPROACH) * (hit_y - top_y + 22.0)
			var nx := pad + lane_w * (float(int(n.lane)) + 0.5)
			draw_circle(Vector2(nx, y), 30.0, Color(0.965, 0.769, 0.325, 0.22))
			draw_circle(Vector2(nx, y), 25.0, Color(0.965, 0.769, 0.325, 1.0))
			draw_circle(Vector2(nx, y), 10.0, Color(0.043, 0.051, 0.102, 1.0))
		# breath bar
		if not active_breath.is_empty():
			var ws := float(active_breath.window_start)
			var we := float(active_breath.window_end)
			var ratio := clampf((song_time - ws) / maxf(0.01, we - ws), 0.0, 1.0)
			draw_rect(Rect2(pad, 46.0, w - pad * 2.0, 38.0), Color(0.278, 0.843, 0.91, 0.2))
			draw_rect(Rect2(pad, 46.0, (w - pad * 2.0) * ratio, 38.0), Color(0.278, 0.843, 0.91, 0.92 if holding else 0.5))
			draw_rect(Rect2(pad + 6.0, 46.0, w - pad * 2.0 - 12.0, 38.0), Color(0, 0, 0, 0), false, 2.0)
			var bt := "HOLDING..." if holding else "HOLD BREATH!"
			draw_string(font, Vector2(pad + 16.0, 73.0), bt, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.04, 0.05, 0.1, 1.0) if holding else Color(0.88, 0.98, 1.0, 1.0))
		# dance sequence
		if dance_active:
			var labels := ["LEFT", "UP", "DOWN", "RIGHT"]
			for k in range(dance_dirs.size()):
				var bx := pad + 10.0 + float(k) * 78.0
				var col := Color(0.545, 0.361, 0.965, 0.95) if k < dance_idx else Color(0.2, 0.16, 0.4, 0.85)
				draw_rect(Rect2(bx, 46.0, 68.0, 44.0), col)
				if k == dance_idx:
					draw_rect(Rect2(bx, 46.0, 68.0, 44.0), Color(1, 1, 1, 0.85), false, 2.0)
				draw_string(font, Vector2(bx + 6.0, 74.0), String(labels[int(dance_dirs[k])]), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(1, 1, 1, 1.0))
		# glitch
		if not glitch.is_empty() and song_time >= float(glitch.start) and song_time <= float(glitch.end):
			draw_rect(Rect2(0, top_y, w, hit_y - top_y), Color(1.0, 0.2, 0.25, 0.14))
			draw_string(font, Vector2(0, top_y + 34.0), "BACKING TRACK FAILURE", HORIZONTAL_ALIGNMENT_CENTER, w, 28, Color(1.0, 0.55, 0.58, 1.0))
			draw_string(font, Vector2(0, top_y + 64.0), "Hold your pitch", HORIZONTAL_ALIGNMENT_CENTER, w, 22, Color(1.0, 0.8, 0.82, 0.95))
		# countdown
		if song_time < 0.0:
			draw_rect(Rect2(0, 0, w, h), Color(0.02, 0.025, 0.06, 0.55))
			draw_string(font, Vector2(0, h * 0.45), "GET READY", HORIZONTAL_ALIGNMENT_CENTER, w, 40, Color(0.965, 0.769, 0.325, 1.0))
			draw_string(font, Vector2(0, h * 0.45 + 52.0), str(int(ceil(-song_time))), HORIZONTAL_ALIGNMENT_CENTER, w, 46, Color(0.96, 0.945, 0.91, 1.0))
		# flash judgment
		if flash_alpha > 0.0:
			var fc := flash_color
			fc.a = clampf(flash_alpha, 0.0, 1.0)
			draw_string(font, Vector2(0, h * 0.36), flash_text, HORIZONTAL_ALIGNMENT_CENTER, w, 36, fc)


func _ready() -> void:
	UI.full_rect(self)
	_gs = app.game
	if _gs == null or not args.has("event"):
		app.show_screen("title")
		return
	_event = args.event
	_song_id = String(args.get("song_id", "coronation"))
	_arrangement = String(args.get("arrangement", "Band"))
	_emotion = String(args.get("emotion", "confident"))
	_singoff = bool(args.get("singoff", false))
	_song = SongLibrary.get_song(_song_id)
	_shift = PerformanceLogic.best_shift(_song, String(_gs.player.voice_type))
	var rng := Util.rng(_gs.seed_value, "timeline_%s_%s" % [_song_id, String(_event.id)], _gs.day * 41 + int(_gs.season.number) * 1000)
	var glitch_roll := rng.randf()
	_tl = PerformanceLogic.build_timeline(_song, rng, glitch_roll < 0.16)
	_metrics = PerformanceLogic.empty_metrics()
	_metrics["pitch_total"] = _tl.notes.size()
	_metrics["emotion_choice"] = _emotion
	_metrics["emotion_match"] = _emotion_matches(_emotion, String(_song.mood))
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = UI.BG
	UI.full_rect(bg)
	add_child(bg)
	var margin := MarginContainer.new()
	UI.full_rect(margin)
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	add_child(margin)
	var root := UI.vbox(8)
	margin.add_child(root)

	# header
	var head := UI.panel(UI.SURFACE, 18, Color(UI.GOLD.r, UI.GOLD.g, UI.GOLD.b, 0.28), 1, 14, 10)
	var hv := UI.vbox(6)
	head.add_child(hv)
	var hrow := UI.hbox(8)
	var title_col := UI.vbox(1)
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_child(UI.label(String(_song.title), 27, UI.GOLD, false))
	title_col.add_child(UI.label("%s  |  %s  |  %s  |  %s" % [String(_event.title) if not _singoff else "Sing-off for survival", String(_song.genre), String(_song.mood), _arrangement], 18, UI.MUTED, true))
	hrow.add_child(title_col)
	hrow.add_child(UI.chip("SING-OFF" if _singoff else "LIVE", UI.PINK if _singoff else UI.GREEN))
	hv.add_child(hrow)
	_progress = ProgressBar.new()
	_progress.max_value = 100.0
	_progress.value = 0.0
	_progress.show_percentage = false
	_progress.custom_minimum_size = Vector2(0, int(12.0 * maxf(1.0, UI.scale)))
	_progress.add_theme_stylebox_override("background", UI.style(Color(0.04, 0.05, 0.1, 0.9), 6, Color(0, 0, 0, 0), 0, 0, 0))
	_progress.add_theme_stylebox_override("fill", UI.style(UI.GOLD, 6, Color(0, 0, 0, 0), 0, 0, 0))
	hv.add_child(_progress)
	var stats := UI.hbox(8)
	_score_label = UI.label("SCORE 0", 22, UI.TEXT, false)
	stats.add_child(_score_label)
	_combo_label = UI.label("COMBO x0", 22, UI.CYAN, false, HORIZONTAL_ALIGNMENT_RIGHT)
	stats.add_child(_combo_label)
	hv.add_child(stats)
	root.add_child(head)

	# stage
	_stage = Stage.new()
	_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.custom_minimum_size = Vector2(0, 300)
	_stage.clip_contents = true
	_stage.notes = _tl.notes
	_stage.events = _tl.events
	_stage.duration = float(_tl.duration)
	_stage.glitch = _tl.glitch
	_stage.gui_input.connect(_on_stage_input)
	root.add_child(_stage)

	# controls
	var ctrl := UI.panel(UI.SURFACE, 18, Color(1, 1, 1, 0.06), 1, 14, 10)
	var cv := UI.vbox(6)
	ctrl.add_child(cv)
	_ctx_label = UI.label("Tap a lane when a note reaches the gold line. Keys: A / S / D.", 20, UI.MUTED, true, HORIZONTAL_ALIGNMENT_CENTER)
	cv.add_child(_ctx_label)
	_hold_btn = UI.button("HOLD BREATH  (Space)", "cyan", 62, 24)
	_hold_btn.button_down.connect(func(): _set_hold(true))
	_hold_btn.button_up.connect(func(): _set_hold(false))
	cv.add_child(_hold_btn)
	_dance_row = UI.hbox(6)
	_dance_row.visible = false
	for d in range(4):
		var dir: int = d
		var b := UI.button(["LEFT", "UP", "DOWN", "RIGHT"][dir], "purple", 62, 20)
		b.pressed.connect(func(): _dance_input(dir))
		_dance_row.add_child(b)
	cv.add_child(_dance_row)
	root.add_child(ctrl)
	root.add_child(UI.label("Voice fit for this key: %d%%  |  Best key shift: %s semitones  |  Emotion: %s" % [int(round(PerformanceLogic.key_fit(_song, _shift, String(_gs.player.voice_type)) * 100.0)), Util.signed(_shift), _emotion.capitalize()], 18, UI.DIM, true, HORIZONTAL_ALIGNMENT_CENTER))


func _emotion_matches(emotion: String, mood: String) -> bool:
	match emotion:
		"confident":
			return mood in ["Fierce", "Anthemic", "Defiant", "Bold", "Empowering"]
		"vulnerable":
			return mood in ["Tender", "Brooding", "Heartbreak", "Sad", "Yearning"]
		_:
			return mood in ["Joyful", "Playful", "Cheeky", "Upbeat", "Fun"]


func _ctx(for_score: bool = true) -> Dictionary:
	var season: Dictionary = _gs.season
	var theme_fit := false
	var has_theme := String(_event.get("theme", "")) != "" and not _singoff and String(_event.get("kind", "")) != "results"
	if has_theme:
		theme_fit = String(_song.genre) in SeasonFlow.theme_genres(String(_event.theme))
	var partner_mod := 0.0
	if String(_event.get("kind", "")) == "group" and String(season.get("group_partner_style", "")) != "":
		partner_mod = float(WorldData.GROUP_STYLES[String(season.group_partner_style)].mod)
	var prof := float(int(_gs.player.genre_prof.get(String(_song.genre), 12))) / 100.0
	var ctx := {
		"stats": _gs.player.stats, "song": _song, "key_fit": PerformanceLogic.key_fit(_song, _shift, String(_gs.player.voice_type)),
		"energy": float(_gs.player.energy), "burnout": float(_gs.player.burnout), "voice_lost_days": int(_gs.player.get("voice_lost_days", 0)),
		"genre_prof": prof, "arrangement": _arrangement, "rehearsal_bonus": 0.0 if _singoff else float(season.get("rehearsal_bonus", 0.0)),
		"mentor_bonus": 0.0 if _singoff else float(season.get("mentor_bonus", 0.0)), "partner_mod": partner_mod, "is_singoff": _singoff,
		"backing_glitch": _glitch_happened,
	}
	if has_theme:
		ctx["theme_fit"] = theme_fit
	return ctx


func _flash(text: String, color: Color) -> void:
	_flash_text = text
	_flash_color = color
	_flash_alpha = 1.0
	_stage.flash_text = text
	_stage.flash_color = color
	_stage.flash_alpha = 1.0


func _set_hold(value: bool) -> void:
	if _done or _song_time < 0.0:
		_holding = false
		return
	_holding = value


func _on_stage_input(event: InputEvent) -> void:
	if _done:
		return
	var pressed := false
	var pos := Vector2.ZERO
	if event is InputEventScreenTouch and event.pressed:
		pressed = true
		pos = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		pressed = true
		pos = event.position
	if not pressed or _song_time < 0.0 or _dance_active:
		return
	var pad := 12.0
	var lane_w := (_stage.size.x - pad * 2.0) / 3.0
	var lane := clampi(int((pos.x - pad) / lane_w), 0, 2)
	_tap_lane(lane)


func _tap_lane(lane: int) -> void:
	if _done or _song_time < 0.0 or _dance_active:
		return
	var best_i := -1
	var best_dt := 0.24
	var notes: Array = _tl.notes
	for i in range(notes.size()):
		var n: Dictionary = notes[i]
		if bool(n.done) or int(n.lane) != lane:
			continue
		var dt := absf(float(n.t) - _song_time)
		if dt <= best_dt:
			best_dt = dt
			best_i = i
	if best_i >= 0:
		var hit: Dictionary = notes[best_i]
		hit["done"] = true
		_metrics.pitch_hits = int(_metrics.pitch_hits) + 1
		_combo += 1
		_metrics.combo_max = maxi(int(_metrics.combo_max), _combo)
		var pts := 0.35
		if best_dt <= 0.07:
			pts = 1.0
			_flash("PERFECT", UI.GOLD)
		elif best_dt <= 0.14:
			pts = 0.7
			_flash("GREAT", UI.GREEN)
		else:
			_flash("GOOD", UI.CYAN)
		_metrics.timing_points = float(_metrics.timing_points) + pts
		_stage.lane_flash[lane] = 1.0
		Audio.play_sfx("note")
	else:
		_combo = 0
		_flash("MISS", UI.RED)
		Audio.play_sfx("miss")


func _dance_input(dir: int) -> void:
	if _done or not _dance_active or _dance_dirs.is_empty():
		return
	if int(_dance_dirs[_dance_idx]) == dir:
		_dance_idx += 1
		Audio.play_sfx("note")
		if _dance_idx >= _dance_dirs.size():
			_metrics.dance_hits = int(_metrics.dance_hits) + _dance_dirs.size()
			_metrics.dance_total = int(_metrics.dance_total) + _dance_dirs.size()
			_combo += _dance_dirs.size()
			_metrics.combo_max = maxi(int(_metrics.combo_max), _combo)
			if not _dance_ev.is_empty():
				_dance_ev["done"] = true
			_dance_active = false
			_dance_dirs = []
			_dance_row.visible = false
			_hold_btn.visible = true
			_flash("CLEAN DANCE", UI.PURPLE)
	else:
		_combo = 0
		_flash("WRONG STEP", UI.RED)


func _process(delta: float) -> void:
	if _done or _stage == null:
		return
	_song_time += delta
	_flash_alpha = maxf(0.0, _flash_alpha - delta * 2.2)
	for i in range(3):
		_stage.lane_flash[i] = maxf(0.0, float(_stage.lane_flash[i]) - delta * 2.8)
	# missed pitch notes
	var notes: Array = _tl.notes
	for n in notes:
		if not bool(n.done) and float(n.t) < _song_time - 0.24:
			n["done"] = true
			n["late_missed"] = true
			_combo = 0
			if _flash_alpha <= 0.15:
				_flash("MISSED", UI.RED)
	# breath events
	var active_breath: Dictionary = {}
	for ev in _tl.events:
		var kind := String(ev.type)
		if kind == "breath":
			if bool(ev.get("done", false)):
				continue
			if _song_time >= float(ev.window_start) and _song_time <= float(ev.window_end) and _holding:
				ev["done"] = true
				_metrics.breath_good = int(_metrics.breath_good) + 1
				_metrics.breath_total = int(_metrics.breath_total) + 1
				_combo += 1
				_metrics.combo_max = maxi(int(_metrics.combo_max), _combo)
				_flash("BREATH HELD", UI.CYAN)
			elif _song_time > float(ev.window_end):
				ev["done"] = true
				_metrics.breath_total = int(_metrics.breath_total) + 1
				_combo = 0
				_flash("OUT OF BREATH", UI.RED)
			elif _song_time >= float(ev.t) - 0.35:
				active_breath = ev
		elif kind == "dance":
			if bool(ev.get("done", false)):
				continue
			if not bool(ev.get("started", false)) and _song_time >= float(ev.t) - 0.45:
				ev["started"] = true
				_dance_ev = ev
				_dance_dirs = ev.dirs
				_dance_idx = 0
				_dance_active = true
				_dance_row.visible = true
				_hold_btn.visible = false
			if bool(ev.get("started", false)) and not bool(ev.get("done", false)) and _song_time > float(ev.end):
				ev["done"] = true
				_metrics.dance_total = int(_metrics.dance_total) + ev.dirs.size()
				_combo = 0
				_dance_active = false
				_dance_dirs = []
				_dance_row.visible = false
				_hold_btn.visible = true
				_flash("DANCE MISSED", UI.RED)
	# glitch window
	var glitch: Dictionary = _tl.glitch
	if not glitch.is_empty() and _song_time >= float(glitch.start) and _song_time <= float(glitch.end):
		_glitch_happened = true
	# HUD
	var pct := clampf(_song_time / maxf(1.0, float(_tl.duration)), 0.0, 1.0) * 100.0
	_progress.value = pct
	if not _dance_active:
		if not active_breath.is_empty():
			_ctx_label.text = "HOLD the breath button until the cyan bar fills!" if not _holding else "Holding... release when the bar is full."
		elif _song_time < 0.0:
			_ctx_label.text = "Get ready. Tap a lane when a note reaches the gold line."
		else:
			_ctx_label.text = "Tap a lane (or press A / S / D) when a note reaches the gold line."
	else:
		_ctx_label.text = "DANCE BREAK: tap the arrows in the order shown!"
	if _song_time >= 0.0:
		var preview := PerformanceLogic.compute_score(_metrics, _ctx())
		_score_label.text = "SCORE %d  -  %s" % [int(round(float(preview.total))), PerformanceLogic.verdict_label(float(preview.total))]
		_combo_label.text = "COMBO x%d" % _combo
	# sync stage
	_stage.notes = notes
	_stage.song_time = _song_time
	_stage.holding = _holding
	_stage.flash_text = _flash_text
	_stage.flash_color = _flash_color
	_stage.flash_alpha = _flash_alpha
	_stage.dance_active = _dance_active
	_stage.dance_dirs = _dance_dirs
	_stage.dance_idx = _dance_idx
	_stage.active_breath = active_breath
	_stage.queue_redraw()
	if _song_time >= float(_tl.duration):
		_finish()


func _unhandled_input(event: InputEvent) -> void:
	if _done or not (event is InputEventKey):
		return
	var key: int = event.keycode
	if key == KEY_SPACE:
		_set_hold(event.pressed)
		get_viewport().set_input_as_handled()
		return
	if not event.pressed or event.echo:
		return
	if _dance_active:
		match key:
			KEY_LEFT:
				_dance_input(0)
			KEY_UP:
				_dance_input(1)
			KEY_DOWN:
				_dance_input(2)
			KEY_RIGHT:
				_dance_input(3)
	else:
		match key:
			KEY_A, KEY_LEFT:
				_tap_lane(0)
			KEY_S, KEY_UP:
				_tap_lane(1)
			KEY_D, KEY_RIGHT:
				_tap_lane(2)


func _finish() -> void:
	if _done:
		return
	_done = true
	_holding = false
	_dance_active = false
	var perf := PerformanceLogic.compute_score(_metrics, _ctx())
	perf["song_id"] = _song_id
	perf["song_title"] = String(_song.title)
	perf["arrangement"] = _arrangement
	perf["emotion"] = _emotion
	perf["shift"] = _shift
	perf["metrics"] = _metrics
	if _singoff:
		app.complete_singoff(perf)
	else:
		app.complete_performance(perf)
