extends Control
## Four Chairs side mode screen: the player coaches a team through blind auditions,
battles and steals, knockouts, live playoffs, an instant save and the finale.

var app: Node
var args: Dictionary = {}
var game: FourChairsGame


func _ready() -> void:
	UI.full_rect(self)
	if app.fc_game == null:
		app.fc_game = FourChairsGame.load_or_new()
	game = app.fc_game
	var page := UI.scaffold(app, Loc.t("four_chairs"), "title", "", "SIDE MODE  |  SEASON %d" % game.season_no)
	add_child(page.root)
	var c: VBoxContainer = page.content
	_build_header(gs_page(c), c)


func gs_page(_c: VBoxContainer) -> GameState:
	return app.game


func _build_header(_unused: GameState, c: VBoxContainer) -> void:
	var status := {"blind": "Blind Auditions", "battle_intro": "Battles", "battles": "Battles", "battle_steal": "Steal Window", "knockout_intro": "Knockouts", "knockouts": "Knockouts", "playoffs_intro": "Live Playoffs", "playoff_save": "Coach Save", "instant_save": "Instant Save", "finale_intro": "Finale", "done": "Season Complete"}
	var info := UI.panel(UI.SURFACE2, 20, Color(UI.PURPLE.r, UI.PURPLE.g, UI.PURPLE.b, 0.35), 1)
	var iv := UI.vbox(5)
	info.add_child(iv)
	var head := UI.hbox(8)
	head.add_child(UI.label(String(status.get(game.stage, game.stage)), 27, UI.GOLD, false))
	iv.add_child(head)
	iv.add_child(UI.label("You are %s. Build a team, survive the steals, and win the public vote." % game.coach_name, 20, UI.MUTED))
	iv.add_child(UI.label("Your team: %d/%d  |  Block left: %d  |  Steal left: %d  |  Champions: %d" % [game.teams["0"].size(), FourChairsGame.TEAM_CAP, int(game.blocks_left["0"]), int(game.steal_left["0"]), game.champions.size()], 19, UI.CYAN))
	c.add_child(info)
	match game.stage:
		"blind":
			_build_blind(c)
		"battle_intro":
			_build_battle_intro(c)
		"battles":
			_build_battle(c)
		"battle_steal":
			_build_steal(c)
		"knockout_intro":
			_build_knockout_intro(c)
		"knockouts":
			_build_knockout(c)
		"playoffs_intro":
			_build_playoffs_intro(c)
		"playoff_save":
			_build_playoff_save(c)
		"instant_save":
			_build_instant_save(c)
		"finale_intro":
			_build_finale_intro(c)
		"done":
			_build_done(c)
	_build_teams(c)
	_build_log(c)


func _finish_action() -> void:
	game.save()
	app.refresh_current()


func _artist_card(a: Dictionary, accent: Color = Color(0, 0, 0, 0)) -> PanelContainer:
	var card := UI.panel(UI.SURFACE, 18, accent, 1 if accent.a > 0.0 else 0)
	var v := UI.vbox(5)
	card.add_child(v)
	var h := UI.hbox(6)
	h.add_child(UI.label(String(a.name), 25, UI.GOLD, false))
	v.add_child(h)
	v.add_child(UI.label("%s  |  %s  |  %s  |  %s  |  %s fans" % [String(a.archetype), String(a.genre), String(a.voice_type), String(WorldData.REGIONS[a.region].name), Util.compact(float(a.fans))], 19, UI.CYAN))
	var st: Dictionary = a.stats
	v.add_child(UI.label("Vocal %d  |  Breath %d  |  Dance %d  |  Charisma %d  |  Nerve %d  |  Audition rating %d" % [int(st.vocal), int(st.breath), int(st.dance), int(st.charisma), int(st.nerve), int(round(float(a.blind_score)))], 19, UI.MUTED))
	v.add_child(UI.label(String(a.story), 20, UI.TEXT))
	v.add_child(UI.label("Goal: %s" % String(a.goal), 18, UI.MUTED))
	return card


func _build_blind(c: VBoxContainer) -> void:
	var a := game.blind_current()
	if a.is_empty():
		c.add_child(UI.label("Blind auditions are complete.", 22, UI.MUTED))
		return
	c.add_child(UI.label("ARTIST %d OF %d" % [game.pool_idx + 1, game.pool.size()], 18, UI.GOLD, false))
	c.add_child(_artist_card(a, Color(UI.PINK.r, UI.PINK.g, UI.PINK.b, 0.35)))
	var full: bool = game.teams["0"].size() >= FourChairsGame.TEAM_CAP
	if full:
		c.add_child(UI.label("Your team is full (6/6). You can only pass now.", 21, UI.RED))
	var pass_b := UI.button("Pass  -  do not turn", "secondary", 60, 24)
	pass_b.pressed.connect(func():
		Audio.play_sfx("click")
		var r := game.submit_blind("pass")
		app.toast(String(r.msg))
		_finish_action())
	c.add_child(pass_b)
	if not full:
		var turn_b := UI.button("TURN CHAIR", "primary", 68, 28)
		turn_b.pressed.connect(func():
			Audio.play_sfx("success")
			var r := game.submit_blind("turn")
			app.toast(String(r.msg))
			_finish_action())
		c.add_child(turn_b)
		var block_b := UI.button("TURN + BLOCK a rival coach", "purple", 60, 23)
		block_b.disabled = int(game.blocks_left["0"]) <= 0
		block_b.pressed.connect(func():
			Audio.play_sfx("click")
			_open_block_choice())
		c.add_child(block_b)
		c.add_child(UI.label("A block stops one rival coach from recruiting this artist. You get one block for the whole blind stage.", 18, UI.DIM))
	else:
		c.add_child(UI.label("Turn and block are locked while your team is full.", 18, UI.DIM))


func _open_block_choice() -> void:
	var body := UI.vbox(8)
	body.add_child(UI.label("Who do you want to block for this audition?", 21, UI.MUTED))
	for cid in [1, 2, 3]:
		var coach: Dictionary = game.coaches[cid]
		var b := UI.button("Block %s (%s)" % [String(coach.name), String(coach.title)], "purple", 60, 23)
		b.pressed.connect(func():
			Audio.play_sfx("click")
			var r := game.submit_blind("block", cid)
			if bool(r.ok):
				app.toast(String(r.msg))
				_finish_action()
			else:
				app.toast(String(r.msg)))
		body.add_child(b)
	app.open_modal("Use your block", body, [{"text": Loc.t("cancel"), "variant": "ghost"}], {"body_height": 300})


func _build_battle_intro(c: VBoxContainer) -> void:
	var card := UI.panel(UI.SURFACE, 18, Color(1, 1, 1, 0.06), 1)
	var v := UI.vbox(6)
	card.add_child(v)
	v.add_child(UI.label("BATTLES", 25, UI.GOLD, false))
	v.add_child(UI.label("Artists sing in pairs inside each team. You pick the winner of each of your battles. Rival coaches can steal a losing artist, and you can steal one losing artist from their battles.", 21, UI.MUTED))
	c.add_child(card)
	var b := UI.button("Start Battles", "primary", 64, 26)
	b.pressed.connect(func():
		Audio.play_sfx("click")
		var r := game.enter_battles()
		app.toast(String(r.msg))
		_finish_action())
	c.add_child(b)


func _build_battle(c: VBoxContainer) -> void:
	var cur := game.current_battle()
	if cur.is_empty():
		return
	c.add_child(UI.label("YOUR BATTLE %d OF %d" % [int(cur.index) + 1, int(cur.total)], 18, UI.GOLD, false))
	var a: Dictionary = cur.a
	var b: Dictionary = cur.b
	c.add_child(_artist_card(a, Color(UI.CYAN.r, UI.CYAN.g, UI.CYAN.b, 0.25)))
	var vs := UI.label("VS", 24, UI.PINK, false, HORIZONTAL_ALIGNMENT_CENTER)
	c.add_child(vs)
	c.add_child(_artist_card(b, Color(UI.PINK.r, UI.PINK.g, UI.PINK.b, 0.25)))
	var row := UI.hbox(8)
	var ba := UI.button("Pick %s" % String(a.name), "primary", 66, 23)
	ba.pressed.connect(func(): _battle_pick(String(a.id)))
	row.add_child(ba)
	var bb := UI.button("Pick %s" % String(b.name), "primary", 66, 23)
	bb.pressed.connect(func(): _battle_pick(String(b.id)))
	row.add_child(bb)
	c.add_child(row)


func _battle_pick(id: String) -> void:
	Audio.play_sfx("click")
	var r := game.submit_battle(id)
	app.toast(String(r.msg))
	_finish_action()


func _build_steal(c: VBoxContainer) -> void:
	var card := UI.panel(UI.SURFACE, 18, Color(1, 1, 1, 0.06), 1)
	var v := UI.vbox(6)
	card.add_child(v)
	v.add_child(UI.label("STEAL WINDOW", 25, UI.GOLD, false))
	v.add_child(UI.label("You have one steal. Pick one losing artist from the other coaches' battles, or save the steal.", 21, UI.MUTED))
	c.add_child(card)
	for a in game.battle_steal_options():
		var ac := _artist_card(a, Color(UI.PURPLE.r, UI.PURPLE.g, UI.PURPLE.b, 0.3))
		var ab := UI.button("Steal %s" % String(a.name), "purple", 60, 24)
		ab.pressed.connect(func():
			Audio.play_sfx("success")
			var r := game.choose_battle_steal(String(a.id))
			app.toast(String(r.msg))
			_finish_action())
		ac.get_child(0).add_child(ab)
		c.add_child(ac)
	var skip := UI.button("Save my steal", "secondary", 58, 23)
	skip.pressed.connect(func():
		var r := game.choose_battle_steal("")
		app.toast(String(r.msg))
		_finish_action())
	c.add_child(skip)


func _build_knockout_intro(c: VBoxContainer) -> void:
	var card := UI.panel(UI.SURFACE, 18, Color(1, 1, 1, 0.06), 1)
	var v := UI.vbox(6)
	card.add_child(v)
	v.add_child(UI.label("KNOCKOUTS", 25, UI.GOLD, false))
	v.add_child(UI.label("One more head-to-head inside each team. Winners go to the live playoffs. No steals this time.", 21, UI.MUTED))
	c.add_child(card)
	var b := UI.button("Start Knockouts", "primary", 64, 26)
	b.pressed.connect(func():
		Audio.play_sfx("click")
		var r := game.enter_knockouts()
		app.toast(String(r.msg))
		_finish_action())
	c.add_child(b)


func _build_knockout(c: VBoxContainer) -> void:
	var cur := game.current_knockout()
	if cur.is_empty():
		return
	c.add_child(UI.label("YOUR KNOCKOUT %d OF %d" % [int(cur.index) + 1, int(cur.total)], 18, UI.GOLD, false))
	var a: Dictionary = cur.a
	var b: Dictionary = cur.b
	c.add_child(_artist_card(a, Color(UI.CYAN.r, UI.CYAN.g, UI.CYAN.b, 0.25)))
	c.add_child(UI.label("VS", 24, UI.PINK, false, HORIZONTAL_ALIGNMENT_CENTER))
	c.add_child(_artist_card(b, Color(UI.PINK.r, UI.PINK.g, UI.PINK.b, 0.25)))
	var row := UI.hbox(8)
	var ba := UI.button("Send %s through" % String(a.name), "primary", 66, 23)
	ba.pressed.connect(func(): _knockout_pick(String(a.id)))
	row.add_child(ba)
	var bb := UI.button("Send %s through" % String(b.name), "primary", 66, 23)
	bb.pressed.connect(func(): _knockout_pick(String(b.id)))
	row.add_child(bb)
	c.add_child(row)


func _knockout_pick(id: String) -> void:
	Audio.play_sfx("click")
	var r := game.submit_knockout(id)
	app.toast(String(r.msg))
	_finish_action()


func _result_table(rows: Array, columns: Array, id_key: String = "id") -> VBoxContainer:
	var v := UI.vbox(5)
	for row in rows:
		var r: Dictionary = row
		var line := ""
		for col in columns:
			var val: Variant = r.get(col[0], "")
			if col[1] == "pct":
				val = "%.1f%%" % (float(val) * 100.0)
			elif col[1] == "int":
				val = str(int(val))
			elif col[1] == "round":
				val = "%.1f" % float(val)
			else:
				val = str(val)
			if line != "":
				line += "  |  "
			line += val
		var bg := UI.SURFACE2 if String(r.get("status", "")) != "" or bool(r.get("champion", false)) else UI.SURFACE
		var p := UI.panel(bg, 12, Color(1, 1, 1, 0.05), 1, 12, 7)
		p.add_child(UI.label(line, 19, UI.TEXT if bool(r.get("champion", false)) or String(r.get("status", "")) in ["auto", "coach_save", "instant_save"] else UI.MUTED))
		v.add_child(p)
	return v


func _build_playoffs_intro(c: VBoxContainer) -> void:
	var card := UI.panel(UI.SURFACE, 18, Color(1, 1, 1, 0.06), 1)
	var v := UI.vbox(6)
	card.add_child(v)
	v.add_child(UI.label("LIVE PLAYOFFS", 25, UI.GOLD, false))
	v.add_child(UI.label("Every remaining artist performs. 60%% public vote, 40%% performance decides the live playoff table. The top group goes straight through. Each coach saves one artist. Then the public instant save adds one more finalist.", 21, UI.MUTED))
	c.add_child(card)
	var my_ids := game.player_alive_ids()
	var lead_id := String(my_ids[0]) if not my_ids.is_empty() else ""
	if lead_id != "":
		c.add_child(UI.label("Your artist %s will sing on the stage pitch lane. A strong show lifts their live playoff score." % String(game.artists[lead_id].name), 19, UI.CYAN, true))
	var b := UI.button(("Sing Live Playoffs with %s" % String(game.artists[lead_id].name)) if lead_id != "" else "Run Live Playoffs", "primary", 64, 26)
	b.pressed.connect(func():
		Audio.play_sfx("click")
		if lead_id != "":
			_launch_fc_sing("playoffs", lead_id)
			return
		var r := game.run_playoffs()
		if bool(r.ok):
			app.toast("Live playoffs complete. %s" % ("You have a coach save to make." if bool(r.need_save) else "Coach saves are locked."))
		else:
			app.toast(String(r.msg))
		_finish_action())
	c.add_child(b)
	var roster := game._alive_artists()
	if not roster.is_empty():
		c.add_child(UI.section("Still in the running (%d)" % roster.size()))
		for a in roster:
			c.add_child(UI.label("%s  -  %s  -  %s  -  %s fans" % [String(a.name), String(a.genre), game._coach_of(a), Util.compact(float(a.fans))], 20, UI.MUTED))


func _build_playoff_save(c: VBoxContainer) -> void:
	c.add_child(UI.section("Coach Save", "The top group is already through. Pick ONE of your remaining artists to join them in the finale."))
	c.add_child(_result_table(game.playoff_table, [["rank", "int"], ["name", "str"], ["coach", "str"], ["public", "pct"], ["combined", "pct"], ["status", "str"]]))
	for id in game.pending_player_save_options:
		var a: Dictionary = game.artists[id]
		var b := UI.button("Save %s" % String(a.name), "primary", 62, 24)
		b.pressed.connect(func():
			Audio.play_sfx("success")
			var r := game.submit_playoff_save(String(id))
			app.toast("Coach save locked." if bool(r.ok) else String(r.msg))
			_finish_action())
		c.add_child(b)
	var none := UI.button("Keep the save / save nobody", "secondary", 56, 22)
	none.pressed.connect(func():
		game.submit_playoff_save("")
		_finish_action())
	c.add_child(none)


func _fc_song_for(a: Dictionary) -> String:
	for s in SongLibrary.ALL:
		if String(s.genre) == String(a.get("genre", "")) and String(s.id) != "coronation":
			return String(s.id)
	return "coronation"


func _launch_fc_sing(mode: String, artist_id: String) -> void:
	var a: Dictionary = game.artists.get(artist_id, {})
	app.show_screen("performance", {"fc_mode": mode, "artist_id": artist_id, "song_id": _fc_song_for(a), "arrangement": "Band", "emotion": "confident"})


func _build_instant_save(c: VBoxContainer) -> void:
	c.add_child(UI.section("Instant Save", "These artists sing again. The public vote saves ONE of them for the finale."))
	var opts := game.instant_save_options()
	for a in opts:
		c.add_child(_artist_card(a, Color(UI.CYAN.r, UI.CYAN.g, UI.CYAN.b, 0.25)))
	var my_save_id := ""
	for a2 in opts:
		if int(a2.get("team", -1)) == 0:
			my_save_id = String(a2.id)
			break
	if my_save_id != "":
		c.add_child(UI.label("%s sings for the save on the stage pitch lane." % String(game.artists[my_save_id].name), 19, UI.CYAN, true))
	var b := UI.button(("Sing for the Save with %s" % String(game.artists[my_save_id].name)) if my_save_id != "" else "Call the Instant Save Vote", "pink", 64, 26)
	b.pressed.connect(func():
		Audio.play_sfx("vote")
		if my_save_id != "":
			_launch_fc_sing("instant_save", my_save_id)
			return
		var r := game.resolve_instant_save()
		app.toast(String(r.msg))
		_finish_action())
	c.add_child(b)


func _build_finale_intro(c: VBoxContainer) -> void:
	c.add_child(UI.section("Grand Finale", "The finalists sing one last time. The public vote decides the champion."))
	c.add_child(UI.label("Finalists: %s" % ", ".join(game._names_for(game.finalists)), 22, UI.CYAN))
	var my_finalist := ""
	for fid in game.finalists:
		if game.artists.has(fid) and int(game.artists[fid].team) == 0:
			my_finalist = String(fid)
			break
	if my_finalist != "":
		c.add_child(UI.label("Your finalist %s sings on the stage pitch lane. A big moment can swing the finale." % String(game.artists[my_finalist].name), 19, UI.CYAN, true))
	var b := UI.button(("Sing the Finale with %s" % String(game.artists[my_finalist].name)) if my_finalist != "" else "Run the Finale", "primary", 66, 27)
	b.pressed.connect(func():
		Audio.play_sfx("success")
		if my_finalist != "":
			_launch_fc_sing("finale", my_finalist)
			return
		var r := game.run_finale()
		app.toast(String(r.msg))
		_finish_action())
	c.add_child(b)


func _build_done(c: VBoxContainer) -> void:
	var a: Dictionary = game.artists.get(game.champion_id, {})
	var card := UI.panel(UI.SURFACE2, 20, Color(UI.GOLD.r, UI.GOLD.g, UI.GOLD.b, 0.4), 1)
	var v := UI.vbox(6)
	card.add_child(v)
	v.add_child(UI.label("FOUR CHAIRS CHAMPION", 20, UI.GOLD, false))
	v.add_child(UI.label(String(a.get("name", "Champion")), 32, UI.TEXT))
	v.add_child(UI.label("%s  |  %s  |  coached by %s" % [String(a.get("genre", "")), String(a.get("archetype", "")), game._coach_of(a)], 21, UI.MUTED))
	c.add_child(card)
	c.add_child(_result_table(game.finale_table, [["rank", "int"], ["name", "str"], ["coach", "str"], ["public", "pct"]], "id"))
	var next_b := UI.button("Start Next Side Season", "primary", 64, 26)
	next_b.pressed.connect(func():
		app.fc_game = game.new_season(game.coach_name)
		app.fc_game.save()
		app.refresh_current()
		app.toast("Four Chairs Season %d begins." % app.fc_game.season_no))
	c.add_child(next_b)
	var back := UI.button("Back to Title", "secondary", 58, 23)
	back.pressed.connect(func():
		app.fc_game.save()
		app.show_screen("title"))
	c.add_child(back)


func _build_teams(c: VBoxContainer) -> void:
	c.add_child(UI.section("The Teams", "Your team is highlighted."))
	for cid in [0, 1, 2, 3]:
		var coach: Dictionary = game.coaches[cid]
		var team := game.team_of(cid)
		var p := UI.panel(UI.SURFACE2 if cid == 0 else UI.SURFACE, 16, Color(UI.GOLD.r, UI.GOLD.g, UI.GOLD.b, 0.25) if cid == 0 else Color(1, 1, 1, 0.05), 1, 14, 9)
		var v := UI.vbox(4)
		p.add_child(v)
		var names: Array = []
		for a in team:
			names.append("%s (%s)" % [String(a.name), String(a.genre)])
		v.add_child(UI.label("%s  -  %s (%d/%d)" % [String(coach.name), String(coach.title), team.size(), FourChairsGame.TEAM_CAP], 21, UI.GOLD if cid == 0 else UI.CYAN, false))
		v.add_child(UI.label(", ".join(names) if not names.is_empty() else "No artists left.", 19, UI.MUTED))
		c.add_child(p)


func _build_log(c: VBoxContainer) -> void:
	if game.log.is_empty():
		return
	c.add_child(UI.section("Four Chairs Diary"))
	var p := UI.panel(UI.SURFACE, 16, Color(1, 1, 1, 0.05), 1, 14, 9)
	var v := UI.vbox(4)
	p.add_child(v)
	var start := maxi(0, game.log.size() - 10)
	for i in range(game.log.size() - 1, start - 1, -1):
		v.add_child(UI.label(String(game.log[i]), 19, UI.MUTED))
	c.add_child(p)
