extends Control

const SCREENS := {
	"title": "res://scripts/ui/title_screen.gd",
	"create": "res://scripts/ui/create_screen.gd",
	"saves": "res://scripts/ui/saves_screen.gd",
	"settings": "res://scripts/ui/settings_screen.gd",
	"home": "res://scripts/ui/home_screen.gd",
	"calendar": "res://scripts/ui/calendar_screen.gd",
	"world": "res://scripts/ui/world_screen.gd",
	"career": "res://scripts/ui/career_screen.gd",
	"four_chairs": "res://scripts/ui/four_chairs_screen.gd",
	"performance": "res://scripts/ui/performance_screen.gd",
	"result": "res://scripts/ui/result_screen.gd",
	"phone": "res://scripts/ui/phone_screen.gd",
	"people": "res://scripts/ui/people_screen.gd",
	"store": "res://scripts/ui/store_screen.gd",
	"help": "res://scripts/ui/help_screen.gd",
	"studio": "res://scripts/ui/studio_screen.gd",
}

var game: GameState = null
var fc_game: FourChairsGame = null
var pending_event: Dictionary = {}
var pending_result: Dictionary = {}

var current_screen := ""
var current_args: Dictionary = {}
var _screen_root: Control
var _modal_layer: CanvasLayer
var _toast_layer: CanvasLayer
var _screen: Control = null
var _toast_panel: Control = null
var _loading_layer: CanvasLayer = null
var _save_slow := false
var _save_busy := false
var _back_tracking := false
var _back_start := Vector2.ZERO
var _back_usec := 0
const BACK_MAP := {"create": "title", "saves": "title", "settings": "title", "help": "settings", "phone": "home", "people": "home", "store": "home", "studio": "home", "career": "home", "world": "home", "calendar": "home", "four_chairs": "title"}

func _ready() -> void:
	UI.full_rect(self)
	UI.scale = Loc.text_scale
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StageBackground.new()
	UI.full_rect(bg)
	add_child(bg)
	_screen_root = Control.new()
	UI.full_rect(_screen_root)
	_screen_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_screen_root)
	_apply_safe_area()
	_modal_layer = CanvasLayer.new()
	_modal_layer.layer = 20
	add_child(_modal_layer)
	_toast_layer = CanvasLayer.new()
	_toast_layer.layer = 30
	add_child(_toast_layer)
	Audio.apply_settings()
	show_screen("title")
	ExpansionUI.attach(self)
	if SaveManager.any_save_exists():
		call_deferred("_greet_returning")

func _greet_returning() -> void:
	if current_screen == "title":
		toast("Welcome back. Tap Continue to pick up your autosave.")

func show_screen(screen_name: String, args: Dictionary = {}) -> void:
	if not SCREENS.has(screen_name):
		screen_name = "title"
	current_screen = screen_name
	current_args = args
	UI.scale = Loc.text_scale
	if _screen != null and is_instance_valid(_screen):
		_screen.queue_free()
	var script: Script = load(String(SCREENS[screen_name]))
	_screen = script.new()
	_screen.app = self
	_screen.args = args
	_screen_root.add_child(_screen)
	call_deferred("_after_screen", screen_name)

func _after_screen(screen_name: String) -> void:
	if current_screen == screen_name:
		ExpansionUI.on_screen(screen_name)

func refresh_current() -> void:
	show_screen(current_screen, current_args)

func toast(text: String) -> void:
	_clear_toast()
	var vw := get_viewport_rect().size.x
	var root := Control.new()
	UI.full_rect(root)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_layer.add_child(root)
	var margin := MarginContainer.new()
	UI.full_rect(margin)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 16 + int(UI.safe_inset.x))
	margin.add_theme_constant_override("margin_right", 16 + int(UI.safe_inset.z))
	margin.add_theme_constant_override("margin_bottom", 16 + int(UI.safe_inset.w))
	root.add_child(margin)
	var v := UI.vbox(0)
	v.alignment = BoxContainer.ALIGNMENT_END
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(v)
	var p := UI.panel(Color(0.06, 0.07, 0.14, 0.97), 18, Color(UI.GOLD.r, UI.GOLD.g, UI.GOLD.b, 0.55), 1, 16, 12, 10)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.custom_minimum_size.x = int(minf(vw * 0.9, 680.0 * UI.scale))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UI.label(text, 22, UI.TEXT, true, HORIZONTAL_ALIGNMENT_CENTER)
	p.add_child(l)
	v.add_child(p)
	_toast_panel = root
	var timer := get_tree().create_timer(2.6)
	timer.timeout.connect(_clear_toast.bind(root))

func _apply_safe_area() -> void:
	# Keep every screen inside the notch and rounded-corner safe area.
	if not OS.has_feature("mobile"):
		UI.safe_inset = Vector4.ZERO
		return
	var win := DisplayServer.window_get_size()
	if win.x <= 0 or win.y <= 0:
		return
	var safe := DisplayServer.get_display_safe_area()
	var vp := get_viewport().get_visible_rect().size
	var sx := vp.x / float(win.x)
	var sy := vp.y / float(win.y)
	var l := clampf(float(safe.position.x), 0.0, float(win.x)) * sx
	var t := clampf(float(safe.position.y), 0.0, float(win.y)) * sy
	var r := clampf(float(win.x - safe.end.x), 0.0, float(win.x)) * sx
	var b := clampf(float(win.y - safe.end.y), 0.0, float(win.y)) * sy
	if l + r > vp.x * 0.45 or t + b > vp.y * 0.45:
		l = 0.0
		t = 0.0
		r = 0.0
		b = 0.0
	UI.safe_inset = Vector4(l, t, r, b)
	_screen_root.offset_left = l
	_screen_root.offset_top = t
	_screen_root.offset_right = -r
	_screen_root.offset_bottom = -b

func show_loading(text: String = "Loading...") -> void:
	hide_loading()
	_loading_layer = CanvasLayer.new()
	_loading_layer.layer = 40
	add_child(_loading_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.012, 0.03, 0.8)
	UI.full_rect(dim)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_loading_layer.add_child(dim)
	var center := CenterContainer.new()
	UI.full_rect(center)
	_loading_layer.add_child(center)
	var p := UI.panel(UI.SURFACE, 20, Color(UI.GOLD.r, UI.GOLD.g, UI.GOLD.b, 0.45), 1, 20, 16)
	p.custom_minimum_size.x = int(280 * maxf(1.0, UI.scale * 0.9))
	center.add_child(p)
	var v := UI.vbox(8)
	p.add_child(v)
	v.add_child(UI.label(text, 22, UI.TEXT, true, HORIZONTAL_ALIGNMENT_CENTER))
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.indeterminate = true
	bar.custom_minimum_size = Vector2(0, 10)
	bar.add_theme_stylebox_override("background", UI.style(Color(0.04, 0.05, 0.1, 0.9), 4, Color(0, 0, 0, 0), 0, 0, 0))
	bar.add_theme_stylebox_override("fill", UI.style(UI.GOLD, 4, Color(0, 0, 0, 0), 0, 0, 0))
	v.add_child(bar)

func hide_loading() -> void:
	if _loading_layer != null and is_instance_valid(_loading_layer):
		_loading_layer.queue_free()
	_loading_layer = null

func load_game_with_loading(slot: int, autosave_only: bool = false) -> void:
	show_loading("Loading your save...")
	await get_tree().process_frame
	await get_tree().process_frame
	var st: GameState = SaveManager.load_autosave() if autosave_only else SaveManager.load_slot(slot)
	hide_loading()
	if st == null:
		toast("That save could not be read." if not autosave_only else "Autosave could not be read.")
		return
	game = st
	show_screen("home")
	if autosave_only:
		toast("Autosave loaded.")
	else:
		toast("Loaded %s (Season %d, Day %d)." % [st.player.name, int(st.season.number), st.day])

func continue_game_with_loading() -> void:
	show_loading("Loading your save...")
	await get_tree().process_frame
	await get_tree().process_frame
	var st: GameState = SaveManager.latest_state()
	hide_loading()
	if st == null:
		toast("No saved game could be loaded.")
		return
	game = st
	show_screen("home")
	toast("Welcome back, %s." % st.player.name)

func _input(event: InputEvent) -> void:
	# Swipe in from the left edge (or Esc / Android back) goes back one screen.
	if current_screen == "performance":
		return
	if event is InputEventScreenTouch:
		if event.index != 0:
			return
		if event.pressed:
			_back_tracking = event.position.x <= 64.0
			_back_start = event.position
			_back_usec = Time.get_ticks_usec()
		else:
			if _back_tracking and event.position.x - _back_start.x > 110.0 and absf(event.position.y - _back_start.y) < 96.0 and Time.get_ticks_usec() - _back_usec < 700000:
				_back_tracking = false
				get_viewport().set_input_as_handled()
				go_back()
			_back_tracking = false
	elif event is InputEventScreenDrag and _back_tracking:
		if event.position.x - _back_start.x > 120.0 and absf(event.position.y - _back_start.y) < 96.0:
			_back_tracking = false
			get_viewport().set_input_as_handled()
			go_back()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if _modal_layer != null and _modal_layer.get_child_count() > 0:
			close_modal()
		else:
			go_back()
		get_viewport().set_input_as_handled()

func go_back() -> void:
	if _modal_layer != null and _modal_layer.get_child_count() > 0:
		close_modal()
		return
	if current_screen == "title" or current_screen == "performance":
		return
	var target := String(BACK_MAP.get(current_screen, "title"))
	Audio.play_sfx("click")
	show_screen(target)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if current_screen == "title":
			get_tree().quit()
		else:
			go_back()

func _clear_toast(which: Control = null) -> void:
	if which != null:
		if _toast_panel != which:
			return
	if _toast_panel != null and is_instance_valid(_toast_panel):
		_toast_panel.queue_free()
	_toast_panel = null

func close_modal() -> void:
	if _modal_layer == null:
		return
	for ch in _modal_layer.get_children():
		ch.queue_free()

func open_modal(title: String, body: Variant, buttons: Array = [], opts: Dictionary = {}) -> void:
	close_modal()
	var vw := get_viewport_rect().size.x
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.012, 0.03, 0.78)
	UI.full_rect(dim)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_layer.add_child(dim)
	var center := CenterContainer.new()
	UI.full_rect(center)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modal_layer.add_child(center)
	var panel := UI.panel(UI.SURFACE, 24, Color(UI.GOLD.r, UI.GOLD.g, UI.GOLD.b, 0.32), 1, 18, 16, 18)
	panel.custom_minimum_size.x = int(minf(vw * 0.92, 700.0 * UI.scale))
	center.add_child(panel)
	var v := UI.vbox(10)
	panel.add_child(v)
	v.add_child(UI.label(title, 28, UI.GOLD, false))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, int(opts.get("body_height", 320)))
	v.add_child(scroll)
	var body_ctrl: Control
	if body is String:
		body_ctrl = UI.label(String(body), 23, UI.TEXT, true)
	else:
		body_ctrl = body as Control
	body_ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body_ctrl)
	var btn_list: Array = []
	if buttons.is_empty():
		btn_list = [{"text": Loc.t("close"), "variant": "primary"}]
	else:
		btn_list = buttons
	for b in btn_list:
		var variant := String(b.get("variant", "secondary"))
		var btn := UI.button(String(b.get("text", "OK")), variant, 58, 23)
		btn.pressed.connect(_on_modal_button.bind(b))
		v.add_child(btn)

func _on_modal_button(b: Dictionary) -> void:
	var cb = b.get("cb", null)
	Audio.play_sfx("click")
	close_modal()
	if cb is Callable and cb.is_valid():
		cb.call()

func confirm(title: String, body: String, yes_text: String, on_yes: Callable) -> void:
	open_modal(title, UI.label(body, 23, UI.TEXT, true), [
		{"text": Loc.t("cancel"), "variant": "ghost"},
		{"text": yes_text, "variant": "danger", "cb": on_yes},
	], {"body_height": 180})

func show_how_to_play() -> void:
	var body := UI.vbox(12)
	var sections := [
		["Your goal", "Win Idol Star, or go as far as you can. Forty hopefuls start each season. Survive auditions and theatre week, make the Top 20, the Top 10 live shows and the Top 5 finale, then take the crown. After that, keep going: endless seasons, releases, tours, deals and endorsements await."],
		["Daily rhythm", "Each day gives you 3 action points and three daily goals. Actions cost energy. When you finish your main event, the day ends and the world moves: rivals train, alumni release music, gossip spreads, and living costs bite every seven days."],
		["Training", "Vocal Drill, Breath Work, Dance Class and Genre Lesson raise your stats. Rehearse Set adds up to +12 to your next performance. Vocal Rest restores energy, strain and burnout. Side Gig pays cash. Too much vocal strain can cost you your voice for two days."],
		["Main events", "Go to Event opens today's show. Pick a song, an arrangement (Band, Stripped, Full Stage, Acoustic or Choir) and an emotion. Then plan the stage, then play the stage performance: slide or tap in the scrolling pitch lane to follow the melody, tap BEAT on the purple markers, hold BREATH when the meter asks, swipe up for a camera cue, hold for a big note and double tap for a dance hit. High notes and ad-libs pay big in the sweet spot. The Stage Plan changes the chart as well as the score."],
		["Auditions", "Producers panel: 2 of 3 YES earns a golden ticket. Judges panel: 3 of 4 YES sends you to theatre week. Singing a song a rival has planned steals it: you may gain an edge, but the rival remembers it."],
		["Live shows and results", "Solo, group, genre and showcase nights are scored by the judges. Live nights add a regional public vote. On Results Night the bottom group sings again. The judges have one save for the whole season. Player in the bottom must win a sing-off performance."],
		["The finale", "Five finalists sing a theme song, then a coronation song. That night is 40% of your final performance, coronation 60%. The winner is 65% public vote and 35% judges' combined score. The champion gets R500 000, a car, a trophy, 25 000 fans and three contract offers."],
		["Rivals and the world", "Contestants, judges, mentors and the host remember what you do. Shade rivals, praise or insult judges, steal songs or beat them on stage, and their opinion of you changes. Their scores and votes can change too. Watch the World tab."],
		["Career", "After the show (or whenever you have fans) you can release singles and albums, book tours and sign endorsements. Read contract fine print: advances, royalty rates, buyouts and the 360 clause matter. Hire a manager for better bookings and a lawyer to negotiate each offer once."],
		["Four Chairs", "A side mode where you are a coach. Build a team of up to six in blind auditions (one block per stage), pick winners in battles and steal one losing artist, survive knockouts, then take your team through live playoffs. The public decides the instant save and the finale. Your progress is saved separately."],
		["Controls", "Touch or click everything. Swipe in from the left edge (or press Esc / Android back) to go back. In the performance minigame: drag or tap the pitch lane, tap BEAT (Space), hold HOLD BREATH (H), hold BIG NOTE (B), CAMERA (C) or swipe up, DANCE (V) or double tap. Keyboard pitch keys are Up / Down. Settings has left-handed layout, note speed, landscape pitch lane and haptics. Everything is offline and autosaves after every action."],
	]
	for s in sections:
		var p := UI.panel(UI.SURFACE2, 16, Color(1, 1, 1, 0.06), 1, 14, 10)
		var pv := UI.vbox(4)
		p.add_child(pv)
		pv.add_child(UI.label(String(s[0]), 23, UI.GOLD, false))
		pv.add_child(UI.label(String(s[1]), 21, UI.MUTED, true))
		body.add_child(p)
	open_modal("How to Play", body, [{"text": Loc.t("close"), "variant": "primary"}], {"body_height": 600})

func start_new_game(profile: Dictionary, slot: int) -> void:
	game = GameState.new_game(slot, profile)
	pending_event = {}
	pending_result = {}
	SaveManager.save_slot(game, slot)
	Audio.play_sfx("success")
	show_screen("home")
	toast("Season 1 begins in %s. Train, then go to your first audition." % String(profile.get("city", "your city")))

func save_auto() -> void:
	if game == null:
		return
	if _save_slow and not _save_busy and is_inside_tree():
		# The last save was slow: show a real loading state around this one.
		_save_busy = true
		show_loading("Saving your progress...")
		await get_tree().process_frame
		SaveManager.autosave(game)
		hide_loading()
		_save_busy = false
		return
	var t0 := Time.get_ticks_usec()
	SaveManager.autosave(game)
	var ms := float(Time.get_ticks_usec() - t0) / 1000.0
	_save_slow = ms > 80.0

func after_action(res: Dictionary) -> void:
	if not bool(res.get("ok", false)):
		Audio.play_sfx("fail")
		toast(String(res.get("msg", "")))
		return
	save_auto()
	Audio.play_sfx("success")
	toast(String(res.get("msg", "Done.")))
	ExpansionUI.trigger("action_done")
	refresh_current()

func career_done(msg: String, title: String) -> void:
	save_auto()
	Audio.play_sfx("cash")
	refresh_current()
	var body := UI.vbox(6)
	body.add_child(UI.label(msg, 23, UI.TEXT, true))
	open_modal(title, body, [{"text": "Continue", "variant": "primary"}], {"body_height": 150})

func end_day_and_refresh(skipped: bool) -> void:
	if game == null:
		return
	if bool(game.season.get("over", false)):
		refresh_current()
		return
	SeasonFlow.end_day(game, skipped)
	save_auto()
	ExpansionUI.trigger("day_ended")
	refresh_current()
	toast("Day %d begins. %s energy, %d actions." % [game.day, str(int(round(float(game.player.energy)))), int(game.daily.ap)])

func rest_until_event() -> void:
	if game == null or bool(game.season.get("over", false)):
		return
	var nxt := Calendar.next_event(game.season.schedule, game.season.completed, game.day)
	if nxt.is_empty():
		return
	var guard := 0
	while game.day < int(nxt.day) and not bool(game.season.get("over", false)) and guard < 40:
		SeasonFlow.end_day(game, true)
		guard += 1
	save_auto()
	refresh_current()
	toast("You rested until %s (Day %d)." % [String(nxt.title), int(nxt.day)])

func on_start_next_season() -> void:
	if game == null:
		return
	if SeasonFlow.start_next_season(game):
		pending_event = {}
		pending_result = {}
		save_auto()
		Audio.play_sfx("success")
		show_screen("home")
		toast("Season %d begins! The field is reset to 40 hopefuls." % int(game.season.number))
	else:
		toast("Finish the current season first.")

func go_to_event(ev: Dictionary) -> void:
	if game == null:
		return
	pending_event = ev
	ExpansionUI.trigger("event_started")
	match String(ev.kind):
		"results":
			_open_results_preview(ev)
		"audition_producers":
			_intro_audition(ev, true)
		"audition_judges":
			_intro_audition(ev, false)
		"group":
			_open_group_pick(ev)
		"live", "finale_theme", "finale":
			if String(game.season.get("mentor_id", "")) == "":
				_open_mentor_pick(ev)
			else:
				_open_song_pick(ev, false)
		_:
			_open_song_pick(ev, false)

func _intro_audition(ev: Dictionary, producers: bool) -> void:
	var body := UI.vbox(8)
	if producers:
		body.add_child(UI.label("%s  |  %s" % [String(ev.title), String(ev.city)], 23, UI.GOLD, false))
		body.add_child(UI.label("Three producers sit behind a long desk. Sing one song and earn at least 2 YES votes out of 3 to take the golden ticket.", 22, UI.MUTED, true))
		body.add_child(UI.label("They care about running order, rehearsal time and whether the room leans in. First, a quick nerve check: pick your song and step up.", 22, UI.MUTED, true))
	else:
		body.add_child(UI.label("%s  |  %s" % [String(ev.title), String(ev.city)], 23, UI.GOLD, false))
		body.add_child(UI.label("The four judges are seated. You need at least 3 YES votes out of 4 to reach theatre week. Each judge has a favourite style, a harsh streak and a memory.", 22, UI.MUTED, true))
		body.add_child(UI.label("Pick a song that suits your voice. If a rival planned the same song, you can steal it.", 22, UI.MUTED, true))
	open_modal("Audition Room", body, [
		{"text": Loc.t("cancel"), "variant": "ghost"},
		{"text": "Choose a Song", "variant": "primary", "cb": func(): _open_song_pick(ev, producers)},
	], {"body_height": 240})

func _open_group_pick(ev: Dictionary) -> void:
	var gs: GameState = game
	var rng := Util.rng(gs.seed_value, "group_pick", int(gs.season.number) * 100 + gs.day)
	var active: Array = gs.active_npcs().duplicate()
	rng.shuffle(active)
	var picks: Array = active.slice(0, mini(3, active.size()))
	if picks.is_empty():
		_open_song_pick(ev, false)
		return
	var body := UI.vbox(8)
	body.add_child(UI.label("Group night: you sing a duet. Pick a partner from the scouting notes. Great partners lift your score, lazy partners drag it, and saboteurs can sink it.", 21, UI.MUTED, true))
	for npc in picks:
		var style := String(npc.group_style)
		var st: Dictionary = WorldData.GROUP_STYLES[style]
		var card := UI.panel(UI.SURFACE2, 16, Color(1, 1, 1, 0.07), 1, 14, 10)
		var cv := UI.vbox(4)
		card.add_child(cv)
		cv.add_child(UI.label("%s  -  %s  -  %s" % [String(npc.name), String(npc.genre), String(st.label)], 22, UI.GOLD, false))
		cv.add_child(UI.label("%s  |  %s fans" % [String(npc.voice_type), Util.compact(float(npc.fans))], 18, UI.CYAN))
		cv.add_child(UI.label(String(st.desc), 20, UI.TEXT, true))
		cv.add_child(UI.label(String(Util.pick(rng, st.notes)), 19, UI.MUTED, true))
		var b := UI.button("Partner with %s" % String(npc.name), "secondary", 54, 21)
		b.pressed.connect(func(): _choose_group_partner(ev, String(npc.id)))
		cv.add_child(b)
		body.add_child(card)
	open_modal("Pick Your Group Partner", body, [{"text": Loc.t("cancel"), "variant": "ghost"}], {"body_height": 540})

func _choose_group_partner(ev: Dictionary, npc_id: String) -> void:
	var npc: Dictionary = game.npcs[npc_id]
	game.season["group_partner_id"] = npc_id
	game.season["group_partner_style"] = String(npc.group_style)
	save_auto()
	_open_song_pick(ev, false)

func _open_mentor_pick(ev: Dictionary) -> void:
	var gs: GameState = game
	var body := UI.vbox(8)
	body.add_child(UI.label("Before your first live show, choose a mentor for the rest of the season. Mentor sessions add +2 each (up to +8) to live performance scores, and good ones remember you.", 21, UI.MUTED, true))
	for mid in gs.season.mentors:
		if not gs.npcs.has(mid):
			continue
		var m: Dictionary = gs.npcs[mid]
		var card := UI.panel(UI.SURFACE2, 16, Color(1, 1, 1, 0.07), 1, 14, 10)
		var cv := UI.vbox(4)
		card.add_child(cv)
		cv.add_child(UI.label("%s  -  %s" % [String(m.name), String(m.archetype)], 23, UI.GOLD, false))
		cv.add_child(UI.label("%s" % String(m.backstory), 20, UI.MUTED, true))
		cv.add_child(UI.label("Advice: \"%s\"" % String(m.get("advice", "Breathe.")), 20, UI.TEXT, true))
		var b := UI.button("Choose %s" % String(m.name), "primary" if String(m.archetype).to_lower().contains("legend") else "secondary", 54, 22)
		b.pressed.connect(func(): _choose_mentor(ev, mid))
		cv.add_child(b)
		body.add_child(card)
	open_modal("Choose Your Mentor", body, [{"text": Loc.t("cancel"), "variant": "ghost"}], {"body_height": 560})

func _choose_mentor(ev: Dictionary, mid: String) -> void:
	game.season["mentor_id"] = mid
	save_auto()
	_open_song_pick(ev, false)

func _open_song_pick(ev: Dictionary, producers: bool) -> void:
	close_modal()
	var gs: GameState = game
	var body := UI.vbox(8)
	var forced_coronation := String(ev.kind) == "finale"
	if forced_coronation:
		body.add_child(UI.label("Grand Finale, part two. Every finalist sings 'Coronation', an original anthem written for this moment. Fit it to your voice, pick your arrangement and emotion, then deliver.", 21, UI.MUTED, true))
	else:
		var hint := "Pick your song. Fit %% is how well the key suits your %s voice with the best shift. A 'RIVAL' tag means an active contestant planned the same song: singing it steals it and they will remember." % String(gs.player.voice_type)
		body.add_child(UI.label(hint, 20, UI.MUTED, true))
	var candidates: Array = ["coronation"] if forced_coronation else gs.season.song_ids
	for sid in candidates:
		var s := SongLibrary.get_song(String(sid))
		var fit := PerformanceLogic.key_fit(s, PerformanceLogic.best_shift(s, String(gs.player.voice_type)), String(gs.player.voice_type))
		var rivals := SeasonFlow.planned_song_rivals(gs, String(ev.id), String(sid))
		var label := "%s  |  %s  |  %s  |  diff %d  |  fit %d%%" % [String(s.title), String(s.genre), String(s.mood), int(s.diff), int(round(fit * 100.0))]
		if not rivals.is_empty():
			label += "  |  RIVAL: %s" % String(rivals[0].name)
		var b := UI.button(label, "primary" if forced_coronation else "secondary", 54, 20)
		b.pressed.connect(func(): _pick_song(ev, String(sid)))
		body.add_child(b)
	open_modal(Loc.t("choose_song") if Loc.t("choose_song") != "choose_song" else "Choose Your Song", body, [{"text": Loc.t("cancel"), "variant": "ghost"}], {"body_height": 580})

func _pick_song(ev: Dictionary, song_id: String) -> void:
	close_modal()
	var rivals := SeasonFlow.planned_song_rivals(game, String(ev.id), song_id)
	if not rivals.is_empty():
		var body := UI.vbox(8)
		body.add_child(UI.label("%s also planned '%s' for this show." % [String(rivals[0].name), String(SongLibrary.get_song(song_id).title)], 23, UI.TEXT, true))
		body.add_child(UI.label("Sing it anyway and you steal the song: %s loses their rehearsal edge and remembers what you did. You also lose the element of surprise if they sing it after you." % String(rivals[0].name), 21, UI.MUTED, true))
		open_modal("Song Clash", body, [
			{"text": Loc.t("cancel"), "variant": "ghost"},
			{"text": "Sing it anyway", "variant": "primary", "cb": func(): _open_setup(ev, song_id)},
		], {"body_height": 240})
		return
	_open_setup(ev, song_id)

func _open_setup(ev: Dictionary, song_id: String) -> void:
	var gs: GameState = game
	var s := SongLibrary.get_song(song_id)
	var voice := String(gs.player.voice_type)
	var shift := PerformanceLogic.best_shift(s, voice)
	var fit := PerformanceLogic.key_fit(s, shift, voice)
	var body := UI.vbox(10)
	body.add_child(UI.label("%s  -  %s" % [String(s.title), String(s.credit)], 23, UI.GOLD, true))
	body.add_child(UI.label("%s  |  %s  |  diff %d  |  %d bpm  |  range %d-%d" % [String(s.genre), String(s.mood), int(s.diff), int(s.bpm), int(s.low), int(s.high)], 20, UI.MUTED, true))
	body.add_child(UI.label("Best key shift: %s semitones gives %d%% fit for your %s voice." % [Util.signed(shift), int(round(fit * 100.0)), voice], 21, UI.CYAN, true))
	var has_theme := String(ev.get("theme", "")) != ""
	if has_theme:
		var theme_ok := String(s.genre) in SeasonFlow.theme_genres(String(ev.theme))
		body.add_child(UI.label("Theme: %s. This song %s the theme (%s)." % [String(ev.theme), "fits" if theme_ok else "does not fit", "+2 bonus" if theme_ok else "-1.5 penalty"], 21, UI.GREEN if theme_ok else UI.PINK, true))
	var rivals := SeasonFlow.planned_song_rivals(gs, String(ev.id), song_id)
	if not rivals.is_empty():
		body.add_child(UI.label("Warning: %s has this song in their plan too. You will steal it if you go ahead." % String(rivals[0].name), 20, UI.PINK, true))
	body.add_child(UI.label("Pick an arrangement. Stripped rewards Vocal 65+ (+2) and punishes weak vocals (-1.5). Full Stage rewards Dance 65+ and energy 50+ (+2.5) and punishes otherwise (-2). Band is a safe +1.", 20, UI.MUTED, true))
	for arr in [["Band", "Safe +1. Band, backing singers and a live rhythm section."], ["Stripped", "Just you and a piano. Rewards strong vocals."], ["Full Stage", "Dancers, pyro and a big production. Rewards strong dance and energy."], ["Acoustic", "Guitar and voice. Rewards good breath (62+)."], ["Choir", "Gospel choir behind you. Rewards good breath on a Gospel or Soul song."]]:
		var b := UI.button("%s  -  %s" % [String(arr[0]), String(arr[1])], "primary" if String(arr[0]) == "Band" else "secondary", 60, 22)
		b.pressed.connect(func():
			close_modal()
			_open_emotion(ev, song_id, String(arr[0])))
		body.add_child(b)
	open_modal("Set the Stage", body, [{"text": Loc.t("cancel"), "variant": "ghost"}], {"body_height": 540})

func _open_emotion(ev: Dictionary, song_id: String, arrangement: String) -> void:
	var s := SongLibrary.get_song(song_id)
	var body := UI.vbox(10)
	body.add_child(UI.label("'%s' is a %s song. Pick the emotion you will play. Matching the mood of the song earns a full emotion score; a mismatch only gets a small charisma-based share." % [String(s.title), String(s.mood).to_lower()], 21, UI.MUTED, true))
	var emos := [
		["confident", "Confident", "Own the room. Big notes, direct eye contact."],
		["vulnerable", "Vulnerable", "Strip it back. Let the lyric carry the weight."],
		["playful", "Playful", "Win them with charm, wit and a wink."],
	]
	for e in emos:
		var b := UI.button("%s  -  %s" % [String(e[1]), String(e[2])], "primary" if String(e[0]) == "confident" else "secondary", 62, 23)
		b.pressed.connect(func():
			ExpansionUI.open_stage_plan(self, ev, song_id, arrangement, String(e[0])))
		body.add_child(b)
	open_modal("Set the Emotion", body, [{"text": Loc.t("cancel"), "variant": "ghost"}], {"body_height": 360})

func _launch_performance(ev: Dictionary, song_id: String, arrangement: String, emotion: String) -> void:
	pending_event = ev
	ExpansionUI.trigger("performance_started")
	Audio.play_sfx("vote")
	show_screen("performance", {"event": ev, "song_id": song_id, "arrangement": arrangement, "emotion": emotion})

func complete_performance(perf: Dictionary) -> void:
	if game == null or pending_event.is_empty():
		show_screen("home")
		return
	var gs: GameState = game
	var ev: Dictionary = pending_event
	var song_id := String(perf.get("song_id", ""))
	var song := SongLibrary.get_song(song_id)
	var res: Dictionary = {}
	match String(ev.kind):
		"audition_producers", "audition_judges":
			res = SeasonFlow.resolve_audition(gs, ev, perf, song, song_id, String(ev.kind) == "audition_producers")
		"solo", "group", "genre", "showcase":
			res = SeasonFlow.advance_by_judges(gs, ev, perf, song, song_id)
		"live", "finale_theme":
			var pending := SeasonFlow.run_live_night(gs, ev, perf, song, song_id)
			res = {"kind": "live_night", "event_id": ev.id, "title": ev.title, "pending": pending}
			res["player_perf"] = perf
			res["player_evals"] = pending.get("player_evals", [])
			res["player_judge_10"] = pending.get("player_judge_avg", 0.0)
		"finale":
			res = SeasonFlow.run_finale(gs, ev, perf, song, song_id)
		_:
			res = {"kind": "unknown", "title": ev.title}
	if not (ev.id in gs.season.completed):
		gs.season.completed.append(ev.id)
	pending_result = res
	save_auto()
	ExpansionUI.trigger("performance_done")
	if bool(res.get("player_out", false)) or bool(res.get("player_eliminated", false)):
		Audio.play_sfx("fail")
	elif bool(res.get("player_won", false)) or bool(res.get("passed", false)) or bool(res.get("player_survived", false)):
		Audio.play_sfx("success")
	else:
		Audio.play_sfx("good")
	show_screen("result")

func complete_fc_performance(perf: Dictionary, mode: String, artist_id: String) -> void:
	# Four Chairs: the player's artist performs on the pitch lane before the
	# live playoffs, instant save or finale resolves.
	if fc_game == null:
		show_screen("four_chairs")
		return
	var total := float(perf.get("total", 50.0))
	var bonus := clampf((total - 52.0) * 0.16, -6.0, 8.0)
	var boost := {"artist_id": artist_id, "bonus": bonus}
	match mode:
		"playoffs":
			fc_game.run_playoffs(boost)
		"instant_save":
			fc_game.resolve_instant_save(boost)
		"finale":
			fc_game.run_finale(boost)
	fc_game.save()
	show_screen("four_chairs")
	var an := String(fc_game.artists.get(artist_id, {}).get("name", "Your artist"))
	toast("%s scored %d / 100 on stage (%s). Artist bonus %+.1f." % [an, int(round(total)), PerformanceLogic.verdict_label(total), bonus])

func complete_singoff(perf: Dictionary) -> void:
	if game == null or pending_event.is_empty():
		show_screen("home")
		return
	var gs: GameState = game
	var ev: Dictionary = pending_event
	var res := SeasonFlow.finalize_results(gs, ev, perf)
	if not (ev.id in gs.season.completed):
		gs.season.completed.append(ev.id)
	pending_result = res
	save_auto()
	Audio.play_sfx("fail" if bool(res.get("player_eliminated", false)) else "success")
	show_screen("result")

func _open_results_preview(ev: Dictionary) -> void:
	var gs: GameState = game
	var preview := SeasonFlow.prepare_results(gs, ev)
	var body := UI.vbox(10)
	var table: Array = []
	var shares: Dictionary = preview.shares
	for id in shares.keys():
		var nm: String = String(gs.player.name) if String(id) == "player" else (String(gs.npcs[id].name) if gs.npcs.has(id) else String(id))
		table.append({"id": id, "name": nm, "share": float(shares[id])})
	table.sort_custom(func(a, b): return float(a.share) > float(b.share))
	body.add_child(UI.label("%s. The public vote is in. Top shares are shown below; the bottom group will sing again." % String(ev.title), 21, UI.MUTED, true))
	for i in range(table.size()):
		var row: Dictionary = table[i]
		var in_bottom: bool = String(row.id) in preview.bottom
		var line := "#%d  %s  -  %.1f%%" % [i + 1, String(row.name), float(row.share) * 100.0]
		if String(row.id) == "player":
			line += "  [YOU]"
		if in_bottom:
			line += "  [BOTTOM]"
		var accent := UI.PINK if in_bottom else (UI.GOLD if String(row.id) == "player" else Color(1, 1, 1, 0.05))
		var p := UI.panel(UI.SURFACE2 if String(row.id) == "player" else UI.SURFACE, 12, headline_border(accent), 1, 12, 7)
		p.add_child(UI.label(line, 19, UI.TEXT if in_bottom or String(row.id) == "player" else UI.MUTED))
		body.add_child(p)
	var player_bottom: bool = "player" in preview.bottom
	var btns: Array = [{"text": Loc.t("cancel"), "variant": "ghost"}]
	if bool(preview.get("missing_vote", false)):
		body.add_child(UI.label("No live-show public vote was on record (for example after a reload). This table falls back to fanbase.", 19, UI.DIM, true))
	if player_bottom:
		body.add_child(UI.label("You are in the bottom group. You must sing for your life. A strong sing-off can still save you; the judges also have %s." % ("one save left" if bool(preview.save_available) else "already used their save"), 21, UI.PINK, true))
		btns.append({"text": "Sing for Your Life", "variant": "pink", "cb": func(): _start_singoff(ev)})
	else:
		var nb: Array = []
		for id in preview.bottom:
			nb.append(String(gs.npcs[id].name) if gs.npcs.has(id) else String(id))
		body.add_child(UI.label("Bottom group: %s. You are safe from the bottom and cannot be eliminated tonight." % ", ".join(nb), 21, UI.TEXT, true))
		btns.append({"text": "Reveal the Results", "variant": "primary", "cb": func(): _reveal_results(ev)})
	open_modal("Results Night", body, btns, {"body_height": 560})

func headline_border(c: Color) -> Color:
	if c.a < 0.2:
		return c
	return Color(c.r, c.g, c.b, 0.35)

func _reveal_results(ev: Dictionary) -> void:
	var gs: GameState = game
	var res := SeasonFlow.finalize_results(gs, ev)
	if not (ev.id in gs.season.completed):
		gs.season.completed.append(ev.id)
	pending_result = res
	save_auto()
	Audio.play_sfx("fail" if bool(res.get("player_eliminated", false)) else "success")
	show_screen("result")

func _start_singoff(ev: Dictionary) -> void:
	var gs: GameState = game
	pending_event = ev
	var best_id := String(gs.season.song_ids[0])
	var best_val := -1.0
	for sid in gs.season.song_ids:
		if String(sid) == "coronation":
			continue
		var s := SongLibrary.get_song(String(sid))
		var fit := PerformanceLogic.key_fit(s, PerformanceLogic.best_shift(s, String(gs.player.voice_type)), String(gs.player.voice_type))
		var val := fit * 60.0 + float(s.diff) * 4.0 + (8.0 if s.genre == String(gs.player.genre) else 0.0)
		if val > best_val:
			best_val = val
			best_id = String(sid)
	var s2 := SongLibrary.get_song(best_id)
	var mood := String(s2.mood)
	var emo := "confident"
	if mood in ["Tender", "Brooding", "Heartbreak", "Sad", "Yearning"]:
		emo = "vulnerable"
	elif mood in ["Joyful", "Playful", "Cheeky", "Upbeat", "Fun"]:
		emo = "playful"
	var body := UI.vbox(8)
	body.add_child(UI.label("The bottom group sings for survival. You will perform '%s' (%s) with a Stripped arrangement. Tap the notes clean, hold your breath and finish strong." % [String(s2.title), mood], 22, UI.TEXT, true))
	body.add_child(UI.label("The judges' scores and the live vote from tonight decide whether you survive. The judges' save, if still unused, may rescue you.", 21, UI.MUTED, true))
	open_modal("Sing for Your Life", body, [
		{"text": "Back", "variant": "ghost", "cb": func(): _open_results_preview(ev)},
		{"text": "Step Up to the Mic", "variant": "pink", "cb": func(): _launch_singoff(ev, best_id, "Stripped", emo)},
	], {"body_height": 230})

func _launch_singoff(ev: Dictionary, song_id: String, arrangement: String, emotion: String) -> void:
	pending_event = ev
	Audio.play_sfx("vote")
	show_screen("performance", {"event": ev, "song_id": song_id, "arrangement": arrangement, "emotion": emotion, "singoff": true})

func finish_event_flow() -> void:
	if game == null:
		show_screen("title")
		return
	var gs: GameState = game
	var ev: Dictionary = pending_event
	close_modal()
	pending_event = {}
	pending_result = {}
	if bool(gs.season.get("over", false)):
		save_auto()
		show_screen("home")
		var out := String(gs.season.get("outcome", ""))
		if out == "champion":
			toast("Champion! Check Career for your record deal offers, then start the next season when ready.")
		elif out == "eliminated":
			toast("Your season is over. Your career keeps going in Career, and you can audition again next season.")
		else:
			toast("Finale complete. Your career keeps going, and the next season is waiting.")
		return
	if not ev.is_empty() and int(ev.get("day", -1)) == gs.day and gs.day == int(ev.day):
		SeasonFlow.end_day(gs, false)
	save_auto()
	show_screen("home")
	toast("Day %d. %s" % [gs.day, "Next up: " + _next_event_name()])

func _next_event_name() -> String:
	var nxt := Calendar.next_event(game.season.schedule, game.season.completed, game.day)
	if nxt.is_empty():
		return "no events left this season."
	return "%s (Day %d)." % [String(nxt.title), int(nxt.day)]
