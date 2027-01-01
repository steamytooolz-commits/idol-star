class_name ExpansionUI
extends RefCounted
## Shared UI for the expansion: the tutorial overlay (highlights real buttons
## and waits for the action), and the pre-show stage plan sheet. main.gd calls
## attach(), trigger() and open_stage_plan(); every screen is built by UI.

static var _app: Node = null
static var _layer: CanvasLayer = null
static var _marker: Control = null
static var _plan_draft: Dictionary = {}


static func _sfx(sound: String) -> void:
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		var au: Node = (loop as SceneTree).root.get_node_or_null("Audio")
		if au != null:
			au.call("play_sfx", sound)


static func _loc() -> Node:
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		return (loop as SceneTree).root.get_node_or_null("Loc")
	return null


static func attach(app: Node) -> void:
	_app = app
	if _layer == null or not is_instance_valid(_layer):
		_layer = CanvasLayer.new()
		_layer.layer = 28
		app.add_child(_layer)
	var loc: Variant = _loc()
	if loc != null:
		Tutorial.start_if_new(loc.settings)
		loc.save_settings()
	refresh()


static func trigger(token: String) -> void:
	if _app == null:
		return
	var loc: Variant = _loc()
	if loc != null and Tutorial.trigger(loc.settings, token):
		loc.save_settings()
		refresh()


static func skip() -> void:
	var loc: Variant = _loc()
	if loc == null:
		return
	Tutorial.skip(loc.settings)
	loc.save_settings()
	refresh()
	if _app != null:
		_app.toast("Tutorial skipped. Replay it any time from Help.")


static func replay() -> void:
	var loc: Variant = _loc()
	if loc == null:
		return
	Tutorial.restart(loc.settings)
	loc.save_settings()
	refresh()


static func on_screen(screen_name: String) -> void:
	var loc: Variant = _loc()
	if loc == null:
		return
	if Tutorial.is_active(Tutorial.load_state(loc.settings)):
		if screen_name == "phone":
			trigger("phone_opened")
		elif screen_name == "calendar":
			trigger("calendar_opened")
	refresh()


static func refresh() -> void:
	if _layer == null or not is_instance_valid(_layer):
		return
	for ch in _layer.get_children():
		ch.queue_free()
	_marker = null
	var loc: Variant = _loc()
	if loc == null:
		return
	var tut := Tutorial.load_state(loc.settings)
	if not Tutorial.is_active(tut):
		return
	var st := Tutorial.current(tut)
	if st.is_empty():
		return
	var idx := int(tut.step)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.style(Color(0.05, 0.06, 0.13, 0.98), 18, Color(UI.GOLD.r, UI.GOLD.g, UI.GOLD.b, 0.75), 2, 14, 10, 8))
	panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	panel.offset_left = 10
	panel.offset_right = -10
	panel.offset_top = 8
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_layer.add_child(panel)
	var v := UI.vbox(4)
	panel.add_child(v)
	var head := UI.hbox(6)
	head.add_child(UI.chip("TUTORIAL %d/%d" % [idx + 1, Tutorial.STEPS.size()], UI.GOLD))
	head.add_child(UI.label(String(st.title), 22, UI.TEXT, false))
	v.add_child(head)
	v.add_child(UI.label(String(st.text), 19, UI.TEXT, true))
	var row := UI.hbox(6)
	if Tutorial.needs_action(tut):
		row.add_child(UI.label("Do the action to continue.", 18, UI.CYAN, false))
	else:
		var nxt := UI.button("Next", "primary", 44, 20)
		nxt.pressed.connect(func():
			var l2: Variant = _loc()
			if l2 == null:
				return
			var t2 := Tutorial.load_state(l2.settings)
			Tutorial.store_state(l2.settings, Tutorial.next_step(t2))
			l2.save_settings()
			_sfx("click")
			refresh())
		row.add_child(nxt)
	var skip_b := UI.button("Skip tour", "ghost", 44, 19)
	skip_b.pressed.connect(func():
		_sfx("click")
		skip())
	row.add_child(skip_b)
	v.add_child(row)
	_place_marker(String(st.target), panel)


static func _find_target(node: Node, target: String) -> Control:
	if node is Control and node.has_meta("tut") and String(node.get_meta("tut")) == target:
		return node as Control
	for ch in node.get_children():
		var found := _find_target(ch, target)
		if found != null:
			return found
	return null


static func _place_marker(target: String, panel: Control) -> void:
	if target == "" or _app == null:
		return
	var screen: Variant = _app.get("_screen")
	if not (screen is Control):
		return
	var ctrl := _find_target(screen as Node, target)
	if ctrl == null:
		return
	var r := ctrl.get_global_rect()
	var tag := Label.new()
	tag.text = "  ▼ DO THIS  "
	tag.add_theme_font_size_override("font_size", UI.fs(19))
	tag.add_theme_color_override("font_color", UI.INK)
	var sb := StyleBoxFlat.new()
	sb.bg_color = UI.GOLD
	sb.set_corner_radius_all(8)
	sb.content_margin_left = UI.fs(8)
	sb.content_margin_right = UI.fs(8)
	sb.content_margin_top = UI.fs(3)
	sb.content_margin_bottom = UI.fs(3)
	tag.add_theme_stylebox_override("normal", sb)
	var panel_rect := Rect2(0, 0, 720, float(panel.size.y) + 8)
	var y := r.position.y - float(UI.fs(34))
	if y < panel_rect.position.y + panel_rect.size.y:
		y = r.position.y + r.size.y + 2.0
	tag.position = Vector2(clampf(r.position.x, 8.0, 620.0), y)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(tag)
	_marker = tag


# ------------------------------------------------------------------ stage plan

static func open_stage_plan(app: Node, ev: Dictionary, song_id: String, arrangement: String, emotion: String) -> void:
	_app = app
	app.close_modal()
	var gs: GameState = app.game
	var song := SongLibrary.get_song(song_id)
	if _plan_draft.is_empty() or String(_plan_draft.get("arrangement", "")) != arrangement or String(_plan_draft.get("event_id", "")) != String(ev.id):
		_plan_draft = StagePlan.default_plan(arrangement)
		_plan_draft["event_id"] = String(ev.id)
		_plan_draft["emotion"] = emotion
	_plan_draft["song_id"] = song_id
	var is_live := String(ev.get("kind", "")) in ["live", "finale_theme", "finale"]
	var body := UI.vbox(8)
	body.add_child(UI.label("%s  |  %s  |  %s  |  %s" % [String(song.title), String(song.genre), arrangement, emotion.capitalize()], 20, UI.GOLD, true))
	body.add_child(UI.label("Plan the stage. Every choice adds or subtracts a small score bonus. Blue items are risky and only pay off when your stats are ready. Your current bonuses are applied before judges score you.", 19, UI.MUTED, true))
	_choice_group(body, "Arrangement", StagePlan.ARRANGEMENTS.keys().map(func(k): return {"id": k, "label": k, "desc": String(StagePlan.ARRANGEMENTS[k].desc)}), "arrangement")
	_choice_group(body, "Harmony", StagePlan.HARMONY, "harmony")
	_choice_group(body, "Crowd work", StagePlan.CROWD, "crowd")
	_choice_group(body, "Camera cues", StagePlan.CAMERA, "camera")
	_choice_group(body, "Stage props", StagePlan.PROPS, "props")
	if is_live:
		var splits := [
			{"id": "bal", "label": "Balanced 4 / 3 / 3", "set": [4, 3, 3]},
			{"id": "voc", "label": "Vocal focus 6 / 2 / 2", "set": [6, 2, 2]},
			{"id": "dan", "label": "Dance focus 2 / 6 / 2", "set": [2, 6, 2]},
			{"id": "stg", "label": "Staging focus 2 / 2 / 6", "set": [2, 2, 6]},
		]
		var cur_split := "%d%d%d" % [clampi(int(_plan_draft.get("vocals", 4)), 0, 9), clampi(int(_plan_draft.get("dance", 3)), 0, 9), clampi(int(_plan_draft.get("staging", 3)), 0, 9)]
		var row := UI.hbox(6)
		row.add_child(UI.label("Rehearsal split", 20, UI.MUTED, false))
		body.add_child(row)
		var grid := UI.grid(2, 6, 6)
		for sp in splits:
			var set_arr: Array = sp.set
			var key := "%d%d%d" % [int(set_arr[0]), int(set_arr[1]), int(set_arr[2])]
			var b := UI.button(String(sp.label), "primary" if key == cur_split else "secondary", 48, 19)
			b.pressed.connect(func():
				_plan_draft["vocals"] = int(set_arr[0])
				_plan_draft["dance"] = int(set_arr[1])
				_plan_draft["staging"] = int(set_arr[2])
				open_stage_plan(app, ev, song_id, arrangement, emotion))
			grid.add_child(b)
		body.add_child(grid)
		_choice_group(body, "Setlist risk", StagePlan.RISKS, "risk")
		var adv: Dictionary = gs.flags.get("advice", {})
		if not adv.is_empty() and int(adv.get("day", -99)) >= gs.day - 2:
			body.add_child(UI.label("Mentor advice ready (+0.8): \"%s\" - %s" % [String(adv.get("text", "")), String(adv.get("npc_name", "Coach"))], 19, UI.CYAN, true))
		else:
			body.add_child(UI.label("No fresh advice. Ask a judge, mentor or coach in People, or book a Mentor Session, to add +0.8 on live shows.", 19, UI.DIM, true))
	var ev_now := StagePlan.evaluate(_plan_draft, {"player": gs.player, "song": song, "energy": float(gs.player.energy), "likeability": int(gs.player.likeability), "fans": int(gs.player.fans), "is_live": is_live, "is_singoff": false, "advice": gs.flags.get("advice", {}), "day": gs.day, "style_bonus": DLCGame.style_bonus(gs)})
	body.add_child(UI.label("Projected stage bonus: %s" % (("+%s" % str(float(ev_now.bonus))) if float(ev_now.bonus) >= 0.0 else str(float(ev_now.bonus))), 21, UI.GREEN if float(ev_now.bonus) >= 0.0 else UI.PINK, false))
	for n in ev_now.notes:
		body.add_child(UI.label("  - " + String(n), 18, UI.MUTED, true))
	app.open_modal("Stage Plan", body, [
		{"text": "Cancel", "variant": "ghost"},
		{"text": "Lock In and Sing", "variant": "primary", "cb": func():
			if not (gs.season.get("stage_plan", null) is Dictionary):
				gs.season["stage_plan"] = {}
			var final_plan: Dictionary = _plan_draft.duplicate(true)
			final_plan.erase("event_id")
			final_plan.erase("emotion")
			gs.season["stage_plan"][String(ev.id)] = final_plan
			_plan_draft = {}
			app.save_auto()
			app._launch_performance(ev, song_id, arrangement, emotion)},
	], {"body_height": 560})


static func _choice_group(body: VBoxContainer, title: String, options: Array, key: String) -> void:
	body.add_child(UI.label(title, 21, UI.GOLD, false))
	var grid := UI.grid(2, 6, 6)
	var cur := String(_plan_draft.get(key, ""))
	for o in options:
		var opt: Dictionary = o
		var oid := String(opt.id)
		var b := UI.button("%s\n%s" % [String(opt.label), String(opt.desc)], "primary" if oid == cur else "secondary", 54, 18)
		b.pressed.connect(func():
			_plan_draft[key] = oid
			_refresh_plan_modal())
		grid.add_child(b)
	body.add_child(grid)


static func _refresh_plan_modal() -> void:
	if _app == null or _plan_draft.is_empty():
		return
	# Re-open with the same arguments kept on the draft.
	open_stage_plan(_app, _current_event(), String(_plan_draft.get("song_id", "")), String(_plan_draft.get("arrangement", "Band")), String(_plan_draft.get("emotion", "confident")))


static func _current_event() -> Dictionary:
	if _app == null:
		return {}
	var ev: Variant = _app.get("pending_event")
	if ev is Dictionary:
		return ev
	return {}


static func remember_song(song_id: String) -> void:
	_plan_draft["song_id"] = song_id
