extends Control
## Settings: sound, volume, text size and core-menu language.

var app: Node
var args: Dictionary = {}


func _ready() -> void:
	UI.full_rect(self)
	var page := UI.scaffold(app, Loc.t("settings"), "title", "", "SETTINGS")
	add_child(page.root)
	var c: VBoxContainer = page.content

	c.add_child(UI.section(Loc.t("sound"), "Toggle audio. Music and effects are generated in code, so no extra downloads are needed."))
	var snd := UI.panel(UI.SURFACE, 20, Color(1, 1, 1, 0.06), 1)
	var sv := UI.vbox(10)
	snd.add_child(sv)
	sv.add_child(_toggle_row("Master sound", bool(Loc.settings.get("sound", true)), "sound"))
	sv.add_child(_toggle_row(Loc.t("music"), bool(Loc.settings.get("music", true)), "music"))
	sv.add_child(_toggle_row(Loc.t("sfx"), bool(Loc.settings.get("sfx", true)), "sfx"))
	c.add_child(snd)

	var mv := UI.slider_row("Music volume", "music_volume")
	c.add_child(mv)
	var fv := UI.slider_row("Effects volume", "sfx_volume")
	c.add_child(fv)

	c.add_child(UI.section(Loc.t("text_size"), "Use a bigger size if you read on a small phone in bright sun."))
	var sizes := [["Normal", 1.0], ["Large", 1.15], ["Extra Large", 1.3]]
	var size_row := UI.hbox(8)
	for s in sizes:
		var b := UI.button(String(s[0]), "primary" if absf(float(Loc.settings.get("text_size", 1.0)) - float(s[1])) < 0.01 else "secondary", 58, 21)
		b.pressed.connect(func():
			Loc.settings["text_size"] = float(s[1])
			Loc.save_settings()
			Loc.load_settings()
			UI.scale = Loc.text_scale
			app.refresh_current()
			app.toast("Text size: %s" % String(s[0])))
		size_row.add_child(b)
	c.add_child(size_row)

	c.add_child(UI.section("Performance and touch", "Tune the pitch-lane minigame and the way buttons feel in your hand."))
	var perf_panel := UI.panel(UI.SURFACE, 20, Color(1, 1, 1, 0.06), 1)
	var pv := UI.vbox(10)
	perf_panel.add_child(pv)
	pv.add_child(_toggle_row("Left-handed layout", bool(Loc.settings.get("left_handed", false)), "left_handed"))
	pv.add_child(UI.label("Moves the pitch-lane buttons to the left side for left thumbs.", 18, UI.DIM))
	pv.add_child(_toggle_row("Landscape pitch lane", bool(Loc.settings.get("pitch_landscape", true)), "pitch_landscape"))
	pv.add_child(UI.label("Asks the phone to turn sideways for the performance. A clear prompt appears if it stays portrait.", 18, UI.DIM))
	pv.add_child(_toggle_row("Button haptics", bool(Loc.settings.get("haptics", true)), "haptics"))
	pv.add_child(UI.label("Short vibration on button presses and perfect hits.", 18, UI.DIM))
	c.add_child(perf_panel)
	var speed_row := UI.hbox(8)
	for sp in [["Slow", 0.8], ["Normal", 1.0], ["Fast", 1.25]]:
		var b := UI.button(String(sp[0]), "primary" if absf(float(Loc.settings.get("note_speed", 1.0)) - float(sp[1])) < 0.01 else "secondary", 56, 20)
		b.pressed.connect(func():
			Loc.settings["note_speed"] = float(sp[1])
			Loc.save_settings()
			app.refresh_current()
			app.toast("Note speed: %s" % String(sp[0])))
		speed_row.add_child(b)
	c.add_child(UI.label("Note speed (scroll speed of the pitch lane)", 22, UI.MUTED, false))
	c.add_child(speed_row)

	c.add_child(UI.section("NPC learning (debug)", "Every important NPC plans its day, recalls memories and learns which social actions work on you. Weights are saved on this phone and carry across seasons."))
	var dbg := UI.button("Open NPC Learning Debug View", "secondary", 56, 22)
	dbg.pressed.connect(func(): _open_agent_debug())
	c.add_child(dbg)

	c.add_child(UI.section("On-device AI plug-in (optional)", "Off by default. When on, a local model on this phone may rephrase NPC lines. The game runs in plain code without it."))
	var ai_panel := UI.panel(UI.SURFACE, 20, Color(1, 1, 1, 0.06), 1)
	var av := UI.vbox(8)
	ai_panel.add_child(av)
	av.add_child(_toggle_row("Rephrase NPC lines with a local model", bool(Loc.settings.get("llm_enabled", false)), "llm_enabled"))
	var ep := LineEdit.new()
	ep.text = String(Loc.settings.get("llm_endpoint", "http://127.0.0.1:8080/completion"))
	ep.placeholder_text = "http://127.0.0.1:8080/completion"
	ep.custom_minimum_size = Vector2(0, UI.touch_min_height())
	ep.add_theme_font_size_override("font_size", UI.fs(20))
	ep.add_theme_stylebox_override("normal", UI.style(UI.SURFACE2, 12, UI.SURFACE3, 1, 14, 10))
	ep.add_theme_stylebox_override("focus", UI.style(UI.SURFACE3, 12, UI.GOLD, 1, 14, 10))
	av.add_child(ep)
	var save_ep := UI.button("Save Model Endpoint", "secondary", 54, 20)
	save_ep.pressed.connect(func():
		Loc.settings["llm_endpoint"] = ep.text.strip_edges()
		Loc.save_settings()
		app.toast("Model endpoint saved. It is used only when the toggle is on." if Loc.settings.get("llm_enabled", false) else "Endpoint saved. The plug-in is still off."))
	av.add_child(save_ep)
	av.add_child(UI.label("Any local HTTP endpoint that accepts a prompt works (llama.cpp, Ollama on localhost, or a phone AI runtime wrapper). Requests time out in 1.5 seconds and fall back to the written line.", 18, UI.DIM))
	c.add_child(ai_panel)

	c.add_child(UI.section(Loc.t("language"), "Core menus are translated. Story and commentary remain in English."))
	var lang_grid := UI.grid(2, 8, 8)
	for lang in Loc.LANGS:
		var code := String(lang[0])
		var b := UI.button(String(lang[1]), "primary" if Loc.lang == code else "secondary", 58, 23)
		b.pressed.connect(func():
			Loc.set_language(code)
			app.refresh_current()
			app.toast("Language: %s" % String(lang[1])))
		lang_grid.add_child(b)
	c.add_child(lang_grid)

	c.add_child(UI.spacer(4))
	var help := UI.button("How to Play", "ghost", 56, 23)
	help.pressed.connect(func(): app.show_how_to_play())
	c.add_child(help)
	var credits := UI.label("Idol Star 1.1.0  |  Godot 4.8  |  All songs are original or public-domain titles. No licensed recordings, show names or logos are used.", 18, UI.DIM)
	c.add_child(credits)


func _open_agent_debug() -> void:
	var gs: GameState = app.game
	var body := UI.vbox(8)
	if gs == null:
		body.add_child(UI.label("Start or load a season to see NPCs learn. The debug view shows each NPC's day focus, memory recall, learned action values and exploration rate.", 20, UI.MUTED, true))
	else:
		body.add_child(UI.label("Each NPC keeps a Q-table per situation (relationship + mood). Higher values mean the action earned better outcomes. Epsilon is how often the NPC still tries something new.", 18, UI.MUTED, true))
		var rows := NPCAgent.debug_rows(gs, 8)
		if rows.is_empty():
			body.add_child(UI.label("No agents have acted yet. End a day and come back.", 20, UI.MUTED, true))
		for r in rows:
			var p := UI.panel(UI.SURFACE2, 14, Color(1, 1, 1, 0.06), 1, 12, 8)
			var v := UI.vbox(3)
			p.add_child(v)
			v.add_child(UI.label("%s  (%s)" % [String(r.name), String(r.role)], 21, UI.GOLD, false))
			v.add_child(UI.label("Focus: %s  |  Last: %s  (%+.2f)  |  Best: %s" % [String(r.focus), String(r.last_action), float(r.last_reward), String(r.best_action)], 18, UI.TEXT))
			v.add_child(UI.label("State %s  |  epsilon %.2f  |  updates %d" % [String(r.state), float(r.epsilon), int(r.updates)], 17, UI.CYAN))
			var q: Dictionary = r.q
			var q_parts: Array = []
			for a in NPCAgent.ACTIONS:
				q_parts.append("%s %+.2f" % [String(NPCAgent.ACTION_LABELS.get(a, a)), float(q.get(a, 0.0))])
			v.add_child(UI.label("  ".join(q_parts), 16, UI.MUTED, true))
			v.add_child(UI.label("Recalls: %s" % String(r.recalled), 16, UI.DIM, true))
			body.add_child(p)
		var log: Array = gs.flags.get("agent_log", [])
		if log is Array and not log.is_empty():
			body.add_child(UI.label("Latest NPC moves", 20, UI.GOLD, false))
			for i in range(mini(6, log.size())):
				var e: Dictionary = log[i]
				body.add_child(UI.label("Day %d  %s" % [int(e.get("day", 0)), String(e.get("text", ""))], 17, UI.MUTED, true))
	app.open_modal("NPC Learning (debug)", body, [{"text": Loc.t("close"), "variant": "ghost"}], {"body_height": 560})


func _toggle_row(title: String, current: bool, key: String) -> HBoxContainer:
	var row := UI.hbox(8)
	row.add_child(UI.label(title, 24, UI.TEXT, false))
	var b := UI.button(Loc.t("on") if current else Loc.t("off"), "good" if current else "secondary", 52, 21)
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.custom_minimum_size.x = UI.fs(104)
	b.pressed.connect(func():
		Loc.settings[key] = not current
		Loc.save_settings()
		Audio.apply_settings()
		app.refresh_current()
		Audio.play_sfx("click"))
	row.add_child(b)
	return row
