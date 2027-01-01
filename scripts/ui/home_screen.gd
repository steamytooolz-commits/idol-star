extends Control
## Home hub: artist card, today's agenda or next event, daily goals, streak and actions.

var app: Node
var args: Dictionary = {}


func _ready() -> void:
	UI.full_rect(self)
	var gs: GameState = app.game
	if gs == null:
		app.show_screen("title")
		return
	var page := UI.scaffold(app, Loc.t("home"), "", "home", "IDOL STAR  |  SEASON %d  |  DAY %d" % [int(gs.season.number), gs.day])
	add_child(page.root)
	var c: VBoxContainer = page.content
	_build_hero(gs, c)
	_build_event_card(gs, c)
	_build_goals(gs, c)
	_build_actions(gs, c)
	_build_life(gs, c)
	var footer := UI.hbox(8)
	var how := UI.small_button("How to Play", "ghost")
	how.pressed.connect(func(): app.show_how_to_play())
	footer.add_child(how)
	var menu := UI.small_button("Title Menu", "ghost")
	menu.pressed.connect(func():
		app.save_auto()
		app.show_screen("title"))
	footer.add_child(menu)
	c.add_child(footer)
	c.add_child(UI.label("Autosave runs after every action. All progress stays on this phone.", 18, UI.DIM))


func _build_hero(gs: GameState, c: VBoxContainer) -> void:
	var p: Dictionary = gs.player
	var card := UI.panel(UI.SURFACE, 22, Color(UI.GOLD.r, UI.GOLD.g, UI.GOLD.b, 0.22), 1, 16, 14)
	var v := UI.vbox(8)
	card.add_child(v)
	card.set_meta("tut", "home.hero")
	var top := UI.hbox(8)
	var name_col := UI.vbox(2)
	name_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_col.add_child(UI.label(String(p.name), 31, UI.TEXT, false))
	name_col.add_child(UI.label("%s  |  %s  |  %s" % [String(p.voice_type), String(p.genre), String(WorldData.REGIONS[p.region].name)], 20, UI.MUTED))
	top.add_child(name_col)
	var status_text := "CONTESTING"
	var status_color := UI.GREEN
	if bool(gs.season.get("over", false)):
		match String(gs.season.get("outcome", "")):
			"champion":
				status_text = "CHAMPION"
				status_color = UI.GOLD
			"runner_up":
				status_text = "RUNNER-UP"
				status_color = UI.CYAN
			"finalist":
				status_text = "FINALIST"
				status_color = UI.CYAN
			_:
				status_text = "OFF-SEASON"
				status_color = UI.MUTED
	top.add_child(UI.chip(status_text, status_color))
	v.add_child(top)
	var stats := UI.hbox(4)
	stats.add_child(UI.header_stat(Util.compact(float(p.fans)), Loc.t("fans"), UI.GOLD))
	stats.add_child(UI.header_stat(Util.money(int(p.money)), Loc.t("money"), UI.GREEN))
	stats.add_child(UI.header_stat(Util.signed(int(p.reputation)), Loc.t("reputation"), UI.CYAN))
	stats.add_child(UI.header_stat("%d" % int(p.likeability), Loc.t("likeability"), UI.PINK))
	v.add_child(stats)
	v.add_child(UI.bar("%s  |  %s %d" % [Loc.t("energy"), Loc.t("streak"), int(gs.streak.count)], float(p.energy), 100.0, UI.CYAN))
	if int(p.get("voice_lost_days", 0)) > 0:
		v.add_child(UI.label("VOICE LOST for %d more day(s). Rest now or sing hurt." % int(p.voice_lost_days), 20, UI.RED))
	if float(p.burnout) >= 65.0:
		v.add_child(UI.label("Burnout is high. Rest and vocal rest will protect your next performance.", 19, UI.GOLD))
	var trait_row: Array = []
	if int(p.get("wins", 0)) > 0:
		trait_row.append({"text": "%d WIN(S)" % int(p.wins), "color": UI.GOLD})
	for t in p.get("traits", []):
		trait_row.append({"text": String(t), "color": UI.MUTED})
	v.add_child(UI.chip_row(trait_row))
	c.add_child(card)


func _build_event_card(gs: GameState, c: VBoxContainer) -> void:
	var season: Dictionary = gs.season
	var card := UI.panel(UI.SURFACE2, 22, Color(1, 1, 1, 0.08), 1, 16, 14)
	var v := UI.vbox(8)
	card.add_child(v)
	if bool(season.get("over", false)):
		match String(season.get("outcome", "")):
			"champion":
				v.add_child(UI.label("YOU ARE IDOL STAR", 28, UI.GOLD, false))
				v.add_child(UI.label("Season %d is yours: the crown, R500 000, a car and record deal offers. Keep the career going in Career, then step back on stage when you are ready." % int(season.number), 21, UI.MUTED))
			"runner_up", "finalist":
				v.add_child(UI.label("YOUR SEASON IS COMPLETE", 26, UI.CYAN, false))
				var wn := String(gs.npcs[season.winner_id].name) if season.has("winner_id") and gs.npcs.has(season.winner_id) else (String(gs.player.name) if String(season.get("winner_id", "")) == "player" else "The champion")
				v.add_child(UI.label("You finished in the Top 5. %s took the crown. The industry is still watching: release music, tour, sign deals, then audition again next season." % wn, 21, UI.MUTED))
			_:
				v.add_child(UI.label("YOUR SEASON ENDED", 26, UI.MUTED, false))
				v.add_child(UI.label("You were cut at %s. The world kept moving. Train, release music independently and come back stronger next season." % String(season.get("eliminated_event", "the competition")), 21, UI.MUTED))
		var next_season := UI.button(Loc.t("start_next_season"), "primary", 62, 25)
		next_season.pressed.connect(func(): app.on_start_next_season())
		v.add_child(next_season)
		c.add_child(card)
		return
	var schedule: Array = season.schedule
	var completed: Array = season.completed
	var today_ev := Calendar.event_for_day(schedule, gs.day)
	var today_done: bool = today_ev.is_empty() or (today_ev.id in completed)
	if not today_done:
		var head := UI.hbox(8)
		head.add_child(UI.chip(String(today_ev.icon), UI.PINK))
		head.add_child(UI.label("TODAY'S MAIN EVENT", 19, UI.GOLD, false))
		v.add_child(head)
		v.add_child(UI.label(String(today_ev.title), 28, UI.TEXT))
		var meta := "Day %d  |  %s" % [int(today_ev.day), String(today_ev.city)]
		if String(today_ev.theme) != "":
			meta += "  |  Theme: %s" % String(today_ev.theme)
		v.add_child(UI.label(meta, 20, UI.MUTED))
		v.add_child(UI.label(_event_hint(String(today_ev.kind), gs), 20, UI.MUTED))
		var go := UI.button("%s  -  %s" % [Loc.t("go_to_event"), String(today_ev.title)], "primary", 66, 25)
		go.set_meta("tut", "home.event")
		go.pressed.connect(func(): app.go_to_event(today_ev))
		v.add_child(go)
		c.add_child(card)
		return
	var nxt := Calendar.next_event(schedule, completed, gs.day)
	var head2 := UI.hbox(8)
	head2.add_child(UI.label("NEXT MAIN EVENT", 19, UI.GOLD, false))
	v.add_child(head2)
	if nxt.is_empty():
		v.add_child(UI.label("No events left this season. End the day to move the world forward.", 22, UI.MUTED))
	else:
		var days_left := int(nxt.day) - gs.day
		v.add_child(UI.label(String(nxt.title), 27, UI.TEXT))
		var countdown := "Tomorrow" if days_left == 1 else ("In %d days" % days_left)
		var meta2 := "%s  |  Day %d  |  %s" % [countdown, int(nxt.day), String(nxt.city)]
		if String(nxt.theme) != "":
			meta2 += "  |  Theme: %s" % String(nxt.theme)
		v.add_child(UI.label(meta2, 20, UI.MUTED))
		v.add_child(UI.label(_event_hint(String(nxt.kind), gs), 20, UI.MUTED))
	var row := UI.hbox(8)
	var end_b := UI.button(Loc.t("end_day"), "primary", 62, 24)
	end_b.set_meta("tut", "home.end_day")
	end_b.pressed.connect(func():
		Audio.play_sfx("click")
		app.end_day_and_refresh(false))
	row.add_child(end_b)
	if not nxt.is_empty() and int(nxt.day) > gs.day + 1:
		var rest_b := UI.button(Loc.t("skip_to_event"), "secondary", 62, 22)
		rest_b.pressed.connect(func():
			Audio.play_sfx("click")
			app.rest_until_event())
		row.add_child(rest_b)
	v.add_child(row)
	c.add_child(card)


func _event_hint(kind: String, gs: GameState) -> String:
	match kind:
		"audition_producers":
			return "Sing for the producers. 2 of 3 yes votes earns a golden ticket. A quick nerve check comes first."
		"audition_judges":
			return "Sing for the four judges. 3 of 4 yes votes sends you to theatre week."
		"solo":
			return "Solo night. The judges score every artist and cut the field."
		"group":
			return "Group night. Pick a partner, rehearse a duet, and hope they are not a saboteur."
		"genre":
			return "Genre challenge. Show the judges you can sing outside your comfort zone."
		"showcase":
			return "Top 20 showcase. The judges cut the field down to ten live finalists."
		"live":
			return "Live show. Choose a mentor and a song, perform, then survive the overnight public vote."
		"results":
			return "Results night. The bottom group sings again. The judges have one save all season."
		"finale_theme":
			return "Grand Finale, part one: a theme song for the judges and the voters."
		"finale":
			return "Grand Finale, part two: sing your coronation song. Public vote plus judges decide the winner."
	if gs.season.get("mentor_id", "") == "" and kind in ["live", "finale_theme", "finale"]:
		return "Pick a mentor first."
	return ""


func _build_goals(gs: GameState, c: VBoxContainer) -> void:
	var card := UI.panel(UI.SURFACE, 22, Color(1, 1, 1, 0.06), 1, 16, 12)
	var v := UI.vbox(8)
	card.add_child(v)
	card.set_meta("tut", "home.goals")
	var head := UI.hbox(8)
	var t := UI.label(Loc.t("daily_goals"), 25, UI.GOLD, false)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(UI.chip("%s %d/%d" % [Loc.t("actions"), int(gs.daily.ap), int(gs.daily.ap_max)], UI.CYAN))
	head.add_child(UI.chip("%d/3 %s" % [gs.goals_done_count(), Loc.t("goals")], UI.GREEN if gs.goals_done_count() >= 2 else UI.MUTED))
	v.add_child(head)
	for g in gs.daily.goals:
		var row := UI.hbox(8)
		row.add_child(UI.chip("DONE" if bool(g.done) else "OPEN", UI.GREEN if bool(g.done) else UI.DIM))
		row.add_child(UI.label(String(g.label), 22, UI.TEXT if bool(g.done) else UI.MUTED, true))
		v.add_child(row)
	v.add_child(UI.label("Complete at least 2 goals to grow your streak. All 3 pays a R400 and 60-fan bonus at day end.", 18, UI.DIM))
	c.add_child(card)


func _build_actions(gs: GameState, c: VBoxContainer) -> void:
	c.add_child(UI.section("Today's Actions", "Each action costs 1 action point and the energy shown. Rest or end the day to recover."))
	var grid := UI.grid(2, 10, 10)
	c.add_child(grid)
	_action(grid, "vocal", "Vocal Drill", "18 EN", func(): _simple("vocal"))
	(grid.get_child(0) as Control).set_meta("tut", "home.actions")
	_action(grid, "breath", "Breath Work", "10 EN", func(): _simple("breath"))
	_action(grid, "dance", "Dance Class", "20 EN", func(): _simple("dance"))
	_action(grid, "rest", "Vocal Rest", "+energy", func(): _simple("rest"))
	_action(grid, "genre", "Genre Lesson", "15 EN", _open_genre)
	_action(grid, "rehearse", "Rehearse Set", "15 EN", func(): _simple("rehearse"))
	_action(grid, "mentor", "Mentor Session", "8 EN", func(): _simple("mentor"))
	_action(grid, "social", "Social Post", "5 EN", _open_social)
	_action(grid, "media", "Media Moment", "10 EN", _open_media)
	_action(grid, "side_gig", "Side Gig", "25 EN", func(): _simple("side_gig"))


func _action(grid: GridContainer, _id: String, title: String, cost: String, cb: Callable) -> void:
	var b := UI.button("%s\n%s" % [title, cost], "secondary", 66, 22)
	b.pressed.connect(cb)
	grid.add_child(b)


func _simple(action_id: String) -> void:
	Audio.play_sfx("click")
	var res := Actions.perform(app.game, action_id)
	app.after_action(res)


func _open_genre() -> void:
	Audio.play_sfx("click")
	var body := UI.vbox(8)
	body.add_child(UI.label("Choose a style to study. Proficiencies are shown on each button.", 21, UI.MUTED))
	for g in WorldData.GENRES:
		var prof := int(app.game.player.genre_prof.get(g, 12))
		var b := UI.button("%s  (%d)" % [g, prof], "secondary", 56, 23)
		b.pressed.connect(func():
			Audio.play_sfx("click")
			var res := Actions.perform(app.game, "genre", g)
			app.after_action(res))
		body.add_child(b)
	app.open_modal("Genre Lesson", body, [{"text": Loc.t("cancel"), "variant": "ghost"}], {"body_height": 540})


func _open_social() -> void:
	Audio.play_sfx("click")
	var body := UI.vbox(10)
	body.add_child(UI.label("Pick a voice. Fans react, and so do rivals and judges.", 21, UI.MUTED))
	for key in ["humble", "funny", "hype", "shady"]:
		var tone: Dictionary = WorldData.SOCIAL_TONES[key]
		var card := UI.panel(UI.SURFACE2, 16, Color(1, 1, 1, 0.06), 1, 14, 10)
		var v := UI.vbox(5)
		card.add_child(v)
		v.add_child(UI.label(String(tone.label).to_upper(), 19, UI.GOLD, false))
		v.add_child(UI.label("\"%s\"" % String(tone.text), 22, UI.TEXT))
		v.add_child(UI.label("+%d fans  |  Like %s  |  Rep %s  |  Scandal +%d" % [int(tone.fans), Util.signed(int(tone.like)), Util.signed(int(tone.rep)), int(tone.scandal)], 18, UI.MUTED))
		var b := UI.button("Post: %s" % String(tone.label), "primary" if key == "humble" else "secondary", 52, 22)
		b.pressed.connect(func():
			Audio.play_sfx("click")
			var res := Actions.perform(app.game, "social", key)
			app.after_action(res))
		v.add_child(b)
		body.add_child(card)
	app.open_modal("Social Post", body, [{"text": Loc.t("cancel"), "variant": "ghost"}], {"body_height": 560})


func _open_media() -> void:
	Audio.play_sfx("click")
	var pre := Actions.media_scenario(app.game)
	var sc: Dictionary = pre.scenario
	var body := UI.vbox(10)
	var chips: Array = [{"text": String(sc.type).to_upper(), "color": UI.CYAN}]
	if bool(sc.get("trap", false)):
		chips.append({"text": "INTERVIEWER TRAP", "color": UI.PINK})
	body.add_child(UI.chip_row(chips))
	body.add_child(UI.label(String(sc.title), 27, UI.TEXT, false))
	body.add_child(UI.label(String(sc.prompt), 23, UI.TEXT))
	if String(pre.target_name) != "":
		body.add_child(UI.label("In the hot seat: %s" % String(pre.target_name), 20, UI.GOLD))
	body.add_child(UI.label("Choose your answer:", 19, UI.MUTED))
	for i in range(sc.options.size()):
		var opt: Dictionary = sc.options[i]
		var b := UI.button("\"%s\"" % String(opt.text), "secondary", 58, 22)
		b.pressed.connect(func(): _answer_media(String(sc.id), i))
		body.add_child(b)
	app.open_modal("Media Moment", body, [{"text": Loc.t("cancel"), "variant": "ghost"}], {"body_height": 560})


func _answer_media(scenario_id: String, option_idx: int) -> void:
	Audio.play_sfx("click")
	var res := Actions.perform_media(app.game, scenario_id, option_idx)
	if not bool(res.ok):
		app.toast(String(res.msg))
		return
	app.save_auto()
	app.refresh_current()
	var bits: Array = []
	bits.append("Fans %s" % Util.signed(int(res.fans_gain)))
	bits.append("Like %s" % Util.signed(int(res.like)))
	bits.append("Rep %s" % Util.signed(int(res.rep)))
	if int(res.money) > 0:
		bits.append("Fee +%s" % Util.money(int(res.money)))
	if int(res.scandal) > 0:
		bits.append("Scandal heat +%d" % int(res.scandal))
	var body := UI.vbox(8)
	body.add_child(UI.label(String(res.msg), 23, UI.TEXT))
	body.add_child(UI.label("  |  ".join(bits), 20, UI.GOLD))
	app.open_modal("Media Moment", body, [{"text": "Continue", "variant": "primary"}], {"body_height": 240})


func _life_btn(grid: GridContainer, text: String, cb: Callable) -> void:
	var b := UI.button(text, "secondary", 62, 21)
	b.pressed.connect(func():
		Audio.play_sfx("click")
		cb.call())
	grid.add_child(b)


func _build_life(gs: GameState, c: VBoxContainer) -> void:
	PhoneApp.ensure(gs)
	Relationships.ensure(gs)
	Community.ensure(gs)
	DayEvents.fanclub(gs)
	if not PhoneApp.ringing(gs).is_empty():
		var r: Dictionary = PhoneApp.ringing(gs)[0]
		var ring := UI.button("INCOMING CALL from %s  -  Open Phone" % String(r.name), "primary", 62, 24)
		ring.pressed.connect(func():
			Audio.play_sfx("click")
			app.show_screen("phone"))
		c.add_child(ring)
	c.add_child(UI.section("Life", "Your phone, the people around you, today's dilemma, press and the fan club."))
	var grid := UI.grid(2, 10, 10)
	c.add_child(grid)
	var unread := PhoneApp.unread_count(gs)
	var phone_b := UI.button("Phone%s\nCalls, texts, email, voicemail" % (("  [%d NEW]" % unread) if unread > 0 else ""), "primary" if unread > 0 else "secondary", 62, 21)
	phone_b.set_meta("tut", "home.phone")
	phone_b.pressed.connect(func():
		Audio.play_sfx("click")
		app.show_screen("phone"))
	grid.add_child(phone_b)
	var cal_b := UI.button("Calendar\nSee the season road ahead", "secondary", 62, 21)
	cal_b.set_meta("tut", "home.calendar")
	cal_b.pressed.connect(func():
		Audio.play_sfx("click")
		app.show_screen("calendar"))
	grid.add_child(cal_b)
	_life_btn(grid, "People\nRelationships, moods, NPCs", func(): app.show_screen("people"))
	_life_btn(grid, "Studio\nWrite and release songs", func(): app.show_screen("studio"))
	_life_btn(grid, "Store & Community\nPacks, feed, leaderboard", func(): app.show_screen("store"))
	_life_btn(grid, "Help\nRules for every round", func(): app.show_screen("help"))
	if not DayEvents.dilemma_done(gs):
		var sc := DayEvents.dilemma_for(gs)
		var card := UI.panel(UI.SURFACE, 20, Color(UI.CYAN.r, UI.CYAN.g, UI.CYAN.b, 0.3), 1, 14, 10)
		var v := UI.vbox(6)
		card.add_child(v)
		v.add_child(UI.chip("TODAY'S DILEMMA", UI.CYAN))
		v.add_child(UI.label(String(sc.title), 24, UI.TEXT, false))
		v.add_child(UI.label(String(sc.text), 20, UI.MUTED, true))
		for i in range(sc.choices.size()):
			var ch: Dictionary = sc.choices[i]
			var b := UI.button(String(ch.text), "secondary", 50, 20)
			b.pressed.connect(func():
				var res := DayEvents.resolve_dilemma(gs, String(sc.id), i)
				app.after_action(res))
			v.add_child(b)
		c.add_child(card)
	var md: Dictionary = gs.flags.get("media_day", {})
	if DayEvents.media_ready(gs) or not md.is_empty():
		var mcard := UI.panel(UI.SURFACE, 20, Color(UI.PINK.r, UI.PINK.g, UI.PINK.b, 0.25), 1, 14, 10)
		var mv := UI.vbox(6)
		mcard.add_child(mv)
		mv.add_child(UI.chip("MEDIA DAY", UI.PINK))
		if not md.is_empty():
			mv.add_child(UI.label("Interview in progress: question %d of 3." % (int(md.get("step", 0)) + 1), 21, UI.TEXT, true))
			var cont := UI.button("Continue Media Day", "primary", 52, 22)
			cont.pressed.connect(func(): _open_media_day())
			mv.add_child(cont)
		else:
			mv.add_child(UI.label("Three press questions. Real effects on fans, likeability, reputation, scandal heat and relationships. Costs 1 action point and 10 energy. Once per game week.", 20, UI.MUTED, true))
			var start_b := UI.button("Start Media Day  (1 AP, 10 EN)", "primary", 52, 22)
			start_b.pressed.connect(func():
				Audio.play_sfx("click")
				var res := DayEvents.media_start(gs)
				if not bool(res.ok):
					app.toast(String(res.get("msg", "")))
					return
				app.save_auto()
				app.refresh_current()
				_open_media_day())
			mv.add_child(start_b)
		c.add_child(mcard)
	var fc := DayEvents.fanclub(gs)
	var fcard := UI.panel(UI.SURFACE, 20, Color(UI.GOLD.r, UI.GOLD.g, UI.GOLD.b, 0.25), 1, 14, 10)
	var fv := UI.vbox(6)
	fcard.add_child(fv)
	fv.add_child(UI.chip("FAN CLUB", UI.GOLD))
	fv.add_child(UI.label("%s  |  %d members  |  Perk: %s" % [String(fc.name), int(fc.members), "none" if String(fc.perk) == "" else String(StagePlan.option_label(DayEvents.FC_PERKS, String(fc.perk)))], 21, UI.TEXT, true))
	var ready := DayEvents.fanclub_campaign_ready(gs)
	fv.add_child(UI.label(("This week's campaign is done. " if not ready else "One campaign per week. ") + "Live vote multiplier from the fan club: x%s." % str(snappedf(DayEvents.fanclub_vote_mult(gs), 0.01)), 19, UI.MUTED, true))
	var fb := UI.button("Open Fan Club", "secondary", 50, 21)
	fb.pressed.connect(func(): _open_fanclub())
	fv.add_child(fb)
	c.add_child(fcard)


func _open_media_day() -> void:
	var gs: GameState = app.game
	var sc := DayEvents.media_current(gs)
	if sc.is_empty():
		app.refresh_current()
		return
	var md: Dictionary = gs.flags.get("media_day", {})
	var body := UI.vbox(8)
	body.add_child(UI.chip("MEDIA DAY  |  QUESTION %d OF 3" % (int(md.get("step", 0)) + 1), UI.PINK))
	body.add_child(UI.label("Press room. Every answer is quoted.", 19, UI.MUTED, true))
	body.add_child(UI.label(String(sc.prompt), 23, UI.TEXT, true))
	for i in range(sc.choices.size()):
		var ch: Dictionary = sc.choices[i]
		var b := UI.button("\"%s\"" % String(ch.text), "secondary", 56, 21)
		b.pressed.connect(func():
			var res := DayEvents.media_answer(gs, i)
			app.close_modal()
			if not bool(res.ok):
				app.toast(String(res.get("msg", "")))
				return
			app.save_auto()
			app.refresh_current()
			Audio.play_sfx("good")
			if bool(res.get("done", false)):
				var b2 := UI.vbox(8)
				b2.add_child(UI.label(String(res.msg), 22, UI.TEXT, true))
				b2.add_child(UI.label("Media Day complete. " + String(res.get("summary", "")), 21, UI.GOLD, true))
				app.open_modal("Media Day", b2, [{"text": "Continue", "variant": "primary"}], {"body_height": 220})
			else:
				app.toast(String(res.msg))
				_open_media_day())
		body.add_child(b)
	app.open_modal("Media Day", body, [{"text": Loc.t("close"), "variant": "ghost"}], {"body_height": 420})


func _open_fanclub() -> void:
	Audio.play_sfx("click")
	var gs: GameState = app.game
	var fc := DayEvents.fanclub(gs)
	var body := UI.vbox(8)
	body.add_child(UI.label("%s  |  %d members" % [String(fc.name), int(fc.members)], 23, UI.GOLD, true))
	body.add_child(UI.label("Pick one perk:", 20, UI.MUTED, false))
	for p in DayEvents.FC_PERKS:
		var b := UI.button("%s%s\n%s" % [String(p.label), "  [ACTIVE]" if String(fc.perk) == String(p.id) else "", String(p.desc)], "primary" if String(fc.perk) == String(p.id) else "secondary", 54, 19)
		b.pressed.connect(func():
			var res := DayEvents.fanclub_set_perk(gs, String(p.id))
			app.save_auto()
			app.toast(String(res.get("msg", "")))
			app.refresh_current()
			_open_fanclub())
		body.add_child(b)
	body.add_child(UI.label("Run a campaign (one per week):", 20, UI.MUTED, false))
	for cp in DayEvents.FC_CAMPAIGNS:
		var b2 := UI.button("%s\n%s" % [String(cp.label), String(cp.desc)], "secondary", 54, 19)
		b2.pressed.connect(func():
			var res := DayEvents.fanclub_campaign(gs, String(cp.id))
			Audio.play_sfx("good" if bool(res.ok) else "fail")
			app.toast(String(res.get("msg", "")))
			if bool(res.ok):
				app.save_auto()
				app.refresh_current()
			_open_fanclub())
		body.add_child(b2)
	var edit := LineEdit.new()
	edit.text = String(fc.name)
	edit.placeholder_text = "Fan club name (3-28 characters)"
	edit.add_theme_font_size_override("font_size", UI.fs(20))
	body.add_child(edit)
	var rb := UI.button("Rename Fan Club", "ghost", 46, 19)
	rb.pressed.connect(func():
		var res := DayEvents.fanclub_rename(gs, edit.text)
		app.toast(String(res.get("msg", "")))
		if bool(res.ok):
			app.save_auto()
			app.refresh_current()
			_open_fanclub())
	body.add_child(rb)
	app.open_modal("Fan Club", body, [{"text": Loc.t("close"), "variant": "ghost"}], {"body_height": 560})
