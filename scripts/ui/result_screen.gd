extends Control
## Full-screen result card for any event: auditions, judge cuts, live shows,
## results nights, sing-offs and the grand finale.

var app: Node
var args: Dictionary = {}
var _ev: Dictionary = {}
var _res: Dictionary = {}


func _ready() -> void:
	UI.full_rect(self)
	_ev = app.pending_event
	_res = app.pending_result
	if _res.is_empty() or app.game == null:
		app.show_screen("home")
		return
	var page := UI.scaffold(app, String(_res.get("title", _ev.get("title", "Result"))), "", "", "RESULT")
	add_child(page.root)
	var c: VBoxContainer = page.content
	match String(_res.get("kind", "")):
		"audition":
			_build_audition(c)
		"judges_cut":
			_build_judges_cut(c)
		"live_night":
			_build_live_night(c)
		"results":
			_build_results(c)
		"finale":
			_build_finale(c)
		_:
			c.add_child(UI.label("The event is complete.", 24, UI.TEXT))
	var cont := UI.button("Continue", "primary", 66, 26)
	cont.pressed.connect(func():
		Audio.play_sfx("click")
		app.finish_event_flow())
	c.add_child(cont)


func _perf_details(perf: Dictionary) -> VBoxContainer:
	# Clean breakdown of the stage minigame: pitch, timing, breath, crowd, stage.
	var v := UI.vbox(5)
	var comp: Dictionary = perf.get("breakdown", {})
	if comp.is_empty():
		comp = {"pitch": perf.get("pitch", 0.0), "timing": perf.get("timing", 0.0), "breath": perf.get("breath", 0.0), "crowd": perf.get("crowd", perf.get("dance", 0.0)), "stage": perf.get("stage", perf.get("dance", 0.0))}
	var cols := {"pitch": UI.GOLD, "timing": UI.PURPLE, "breath": UI.CYAN, "crowd": UI.PINK, "stage": UI.GREEN}
	for k in PitchGame.DIMS:
		var val := clampf(float(comp.get(k, 0.0)), 0.0, 1.0) * 100.0
		v.add_child(UI.bar(String(PitchGame.DIM_LABELS[k]), val, 100.0, cols[k], "%d%%" % int(round(val))))
	var mg: Dictionary = perf.get("minigame", {})
	if not mg.is_empty():
		v.add_child(UI.label("Combo x%d  |  Max multiplier x%.1f  |  Sweet spots %d/%d  |  Round: %s" % [int(mg.get("combo_max", 0)), float(mg.get("max_multiplier", 1.0)), int(mg.get("sweet_hits", 0)), int(mg.get("sweet_total", 0)), String(mg.get("round", "")).replace("_", " ")], 19, UI.CYAN, true))
		var mods: Array = mg.get("mods", [])
		if not mods.is_empty():
			v.add_child(UI.label("Stage plan on the chart: " + " | ".join(mods), 17, UI.DIM, true))
	var notes: Array = perf.get("stage_notes", [])
	if not notes.is_empty():
		v.add_child(UI.label("Stage plan bonus %+.1f" % float(perf.get("stage_bonus", 0.0)), 18, UI.GREEN if float(perf.get("stage_bonus", 0.0)) >= 0.0 else UI.PINK))
	return v


func _judge_evals_box(evals: Array) -> VBoxContainer:
	var v := UI.vbox(8)
	for e in evals:
		var ev: Dictionary = e
		var p := UI.panel(UI.SURFACE2, 16, Color(1, 1, 1, 0.07), 1, 14, 10)
		var pv := UI.vbox(4)
		p.add_child(pv)
		var h := UI.hbox(8)
		h.add_child(UI.label("%s" % String(ev.name), 22, UI.TEXT, false))
		var free := UI.label("", 1, UI.TEXT, false)
		free.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(free)
		h.add_child(UI.chip("YES" if bool(ev.yes) else "NO", UI.GREEN if bool(ev.yes) else UI.RED))
		h.add_child(UI.chip("%d/10" % int(ev.round_score), UI.GOLD))
		pv.add_child(h)
		pv.add_child(UI.label("\"%s\"" % String(ev.critique), 20, UI.MUTED, true))
		v.add_child(p)
	return v


func _table_box(rows: Array) -> VBoxContainer:
	var v := UI.vbox(6)
	for row in rows:
		var r: Dictionary = row
		var line := "#%d  %s" % [int(r.get("rank", 0)), String(r.get("name", ""))]
		if r.has("score"):
			if r.has("perf"):
				line += "  -  judges %.1f  |  stage %.1f" % [float(r.score), float(r.perf)]
			else:
				line += "  -  judges %.1f" % float(r.score)
		if r.has("share"):
			line += "  -  %.1f%%" % (float(r.share) * 100.0)
		var tags: Array = []
		if bool(r.get("is_player", false)):
			tags.append("YOU")
		if bool(r.get("advanced", false)):
			tags.append("THROUGH")
		if bool(r.get("saved", false)):
			tags.append("JUDGES' SAVE")
		if bool(r.get("eliminated", false)):
			tags.append("CUT")
		if bool(r.get("is_winner", false)):
			tags.append("WINNER")
		if bool(r.get("in_bottom", false)) and not bool(r.get("eliminated", false)) and not bool(r.get("saved", false)):
			tags.append("BOTTOM")
		if not tags.is_empty():
			line += "  [" + ", ".join(tags) + "]"
		var mine := bool(r.get("is_player", false))
		var accent := UI.GOLD if mine else (UI.GREEN if bool(r.get("advanced", false)) or bool(r.get("saved", false)) or bool(r.get("is_winner", false)) else (UI.RED if bool(r.get("eliminated", false)) else Color(1, 1, 1, 0.05)))
		var p := UI.panel(UI.SURFACE2 if mine else UI.SURFACE, 12, Color(accent.r, accent.g, accent.b, 0.3) if accent.a >= 0.2 else accent, 1, 12, 7)
		p.add_child(UI.label(line, 19, UI.TEXT if mine or bool(r.get("advanced", false)) or bool(r.get("saved", false)) or bool(r.get("is_winner", false)) else UI.MUTED))
		v.add_child(p)
	return v


func _player_rank_in_table(table: Array) -> int:
	for row in table:
		if bool(row.get("is_player", false)):
			return int(row.get("rank", 0))
	return 0


func _build_audition(c: VBoxContainer) -> void:
	var gs: GameState = app.game
	var passed := bool(_res.get("passed", false))
	var banner := UI.panel(UI.SURFACE2, 22, Color(UI.GOLD.r, UI.GOLD.g, UI.GOLD.b, 0.45) if passed else Color(UI.RED.r, UI.RED.g, UI.RED.b, 0.4), 2, 16, 14)
	var bv := UI.vbox(6)
	banner.add_child(bv)
	if passed:
		bv.add_child(UI.label("GOLDEN TICKET", 30, UI.GOLD, false))
		bv.add_child(UI.label("You earned a golden ticket to the next round. %d of %d judges said YES." % [int(_res.get("yes_count", 0)), int(_res.get("yes_needed", 2))], 22, UI.TEXT))
	else:
		bv.add_child(UI.label("NOT THIS TIME", 30, UI.RED, false))
		bv.add_child(UI.label("Only %d of the %d YES votes you needed. Your Idol Star journey ends here for this season." % [int(_res.get("yes_count", 0)), int(_res.get("yes_needed", 2))], 22, UI.TEXT))
	c.add_child(banner)
	var perf: Dictionary = _res.get("player_perf", {})
	var p := UI.panel(UI.SURFACE, 18, Color(1, 1, 1, 0.06), 1)
	var pv := UI.vbox(5)
	p.add_child(pv)
	pv.add_child(UI.label("Your performance: %d / 100  -  %s" % [int(round(float(perf.get("total", 0.0)))), PerformanceLogic.verdict_label(float(perf.get("total", 0.0)))], 26, UI.GOLD, false))
	pv.add_child(UI.label("Pitch %d%%  |  Timing %d%%  |  Breath %d%%  |  Crowd %d%%  |  Stage %d%%  |  Emotion %d%%" % [int(round(float(perf.get("pitch", 0.0)) * 100.0)), int(round(float(perf.get("timing", 0.0)) * 100.0)), int(round(float(perf.get("breath", 0.0)) * 100.0)), int(round(float(perf.get("crowd", 0.0)) * 100.0)), int(round(float(perf.get("stage", 0.0)) * 100.0)), int(round(float(perf.get("emotion", 0.0)) * 100.0))], 20, UI.MUTED))
	pv.add_child(_perf_details(perf))
	c.add_child(p)
	c.add_child(UI.section("What the panel said"))
	c.add_child(_judge_evals_box(_res.get("judge_evals", [])))
	var cut: Array = _res.get("cut", [])
	if not cut.is_empty():
		var names: Array = []
		for x in cut:
			names.append(String(x.name))
		c.add_child(UI.section("Also cut from the audition room (%d)" % cut.size()))
		c.add_child(UI.label(", ".join(names), 21, UI.MUTED))


func _build_judges_cut(c: VBoxContainer) -> void:
	var survived := bool(_res.get("player_survived", false))
	var banner := UI.panel(UI.SURFACE2, 22, Color(UI.GREEN.r, UI.GREEN.g, UI.GREEN.b, 0.4) if survived else Color(UI.RED.r, UI.RED.g, UI.RED.b, 0.4), 2, 16, 14)
	var bv := UI.vbox(6)
	banner.add_child(bv)
	if survived:
		bv.add_child(UI.label("YOU ARE THROUGH", 30, UI.GREEN, false))
		bv.add_child(UI.label("You placed #%d this round. The field is now %d artists." % [int(_res.get("player_rank", 0)), int(_res.get("field_after", 0))], 22, UI.TEXT))
	else:
		bv.add_child(UI.label("YOUR SEASON ENDS HERE", 29, UI.RED, false))
		bv.add_child(UI.label("You placed #%d this round and missed the cut to %d artists." % [int(_res.get("player_rank", 0)), int(_res.get("field_after", 0))], 22, UI.TEXT))
	c.add_child(banner)
	var perf: Dictionary = _res.get("player_perf", {})
	c.add_child(UI.label("Stage score %d / 100  -  %s  |  Judges' average %.1f / 100" % [int(round(float(perf.get("total", 0.0)))), PerformanceLogic.verdict_label(float(perf.get("total", 0.0))), float(_res.get("player_judge_100", 0.0))], 22, UI.GOLD, true))
	c.add_child(UI.section("Judges on your performance"))
	c.add_child(_judge_evals_box(_res.get("judge_evals", [])))
	var table: Array = _res.get("table", [])
	var rows: Array = []
	for i in range(mini(10, table.size())):
		rows.append(table[i])
	if int(_res.get("player_rank", 0)) > 10:
		for row in table:
			if bool(row.get("is_player", false)):
				rows.append(row)
				break
	c.add_child(UI.section("Round table", "Top 10 shown, plus you."))
	c.add_child(_table_box(rows))
	var cut_names: Array = []
	for x in _res.get("eliminated", []):
		cut_names.append(String(x.name))
	if not cut_names.is_empty():
		c.add_child(UI.label("Cut this round (%d): %s" % [cut_names.size(), ", ".join(cut_names)], 19, UI.DIM))


func _build_live_night(c: VBoxContainer) -> void:
	var perf: Dictionary = _res.get("player_perf", {})
	var card := UI.panel(UI.SURFACE2, 22, Color(UI.GOLD.r, UI.GOLD.g, UI.GOLD.b, 0.35), 1)
	var v := UI.vbox(6)
	card.add_child(v)
	v.add_child(UI.label("THAT WAS YOUR SHOW", 22, UI.GOLD, false))
	v.add_child(UI.label("Stage score %d / 100  -  %s" % [int(round(float(perf.get("total", 0.0)))), PerformanceLogic.verdict_label(float(perf.get("total", 0.0)))], 28, UI.TEXT, false))
	v.add_child(UI.label("You earned %s fans from that performance." % Util.compact(float(SeasonFlow._fan_gain(int(SeasonFlow.FAN_BASE.get(String(_ev.get("kind", "live")), 1500)), float(perf.get("total", 0.0))))), 21, UI.MUTED))
	v.add_child(_perf_details(perf))
	c.add_child(card)
	c.add_child(UI.section("Judges on your performance"))
	c.add_child(_judge_evals_box(_res.get("player_evals", [])))
	var note := UI.panel(UI.SURFACE, 18, Color(1, 1, 1, 0.06), 1)
	var nv := UI.vbox(4)
	note.add_child(nv)
	nv.add_child(UI.label("Overnight public vote", 24, UI.CYAN, false))
	nv.add_child(UI.label("The lines are open. On Results Night you will see the public vote shares, the bottom group, and whether the judges use their one save of the season.", 21, UI.MUTED))
	c.add_child(note)


func _build_results(c: VBoxContainer) -> void:
	var gs: GameState = app.game
	var eliminated := bool(_res.get("player_eliminated", false))
	var bottom := bool(_res.get("player_in_bottom", false))
	var saved := bool(_res.get("player_saved", false))
	var banner := UI.panel(UI.SURFACE2, 22, Color(UI.GREEN.r, UI.GREEN.g, UI.GREEN.b, 0.4) if not eliminated else Color(UI.RED.r, UI.RED.g, UI.RED.b, 0.42), 2, 16, 14)
	var bv := UI.vbox(6)
	banner.add_child(bv)
	if eliminated:
		bv.add_child(UI.label("SENT HOME", 30, UI.RED, false))
		bv.add_child(UI.label("The vote did not fall your way. You are eliminated at %s. Your fans, money, music and career stay with you." % String(_res.get("title", "Results Night")), 22, UI.TEXT))
	elif saved:
		bv.add_child(UI.label("SAVED BY THE JUDGES", 30, UI.GOLD, false))
		bv.add_child(UI.label("You were in the bottom group. The judges used their one save of the season on YOU. You live to sing again.", 22, UI.TEXT))
	elif bottom:
		bv.add_child(UI.label("YOU SURVIVED THE SING-OFF", 29, UI.CYAN, false))
		bv.add_child(UI.label("You sang for your life and the judges kept you out of the bottom. The field is now %d." % int(gs.field_total()), 22, UI.TEXT))
	else:
		bv.add_child(UI.label("SAFE THIS WEEK", 30, UI.GREEN, false))
		bv.add_child(UI.label("You were not in the bottom group. The field is now %d artists." % int(gs.field_total()), 22, UI.TEXT))
	c.add_child(banner)
	var table: Array = _res.get("table", [])
	var rows: Array = []
	for row in table:
		rows.append(row)
	c.add_child(UI.section("Public vote table", "Public shares and the judges' scores from the live show."))
	c.add_child(_table_box(rows))
	if bool(_res.get("save_used", false)) and not bool(_res.get("save_available", true)):
		var saved_names: Array = []
		for id in _res.get("saved", []):
			saved_names.append(gs.player.name if String(id) == "player" else (String(gs.npcs[id].name) if gs.npcs.has(id) else String(id)))
		c.add_child(UI.label("Judges' save used on: %s. No save remains this season." % ", ".join(saved_names), 21, UI.GOLD))
	var elim_names: Array = _res.get("eliminated_names", [])
	if not elim_names.is_empty():
		c.add_child(UI.label("Eliminated: %s." % ", ".join(elim_names), 21, UI.RED))
	if bool(_res.get("missing_vote", false)):
		c.add_child(UI.label("Note: no live-show vote was on record, so this table uses fanbase as a fallback.", 19, UI.DIM))


func _build_finale(c: VBoxContainer) -> void:
	var won := bool(_res.get("player_won", false))
	var rank := int(_res.get("player_rank", 0))
	var banner := UI.panel(UI.SURFACE2, 24, Color(UI.GOLD.r, UI.GOLD.g, UI.GOLD.b, 0.55) if won else Color(UI.CYAN.r, UI.CYAN.g, UI.CYAN.b, 0.35), 2, 16, 16)
	var bv := UI.vbox(6)
	banner.add_child(bv)
	if won:
		bv.add_child(UI.label("YOU ARE IDOL STAR", 34, UI.GOLD, false))
		bv.add_child(UI.label("Season %d champion. The confetti falls for you." % int(_ev.get("season_no", app.game.season.number)), 23, UI.TEXT))
		bv.add_child(UI.label("Prize: R500 000, an Idol Star Edition SUV, a trophy, 25 000 new fans, and three record deal offers waiting in Career.", 21, UI.TEXT))
	else:
		bv.add_child(UI.label("YOUR FINALE IS DONE", 32, UI.CYAN, false))
		bv.add_child(UI.label("%s is crowned Idol Star. You finished #%d in the Top 5, in front of the whole country." % [String(_res.get("winner_name", "")), rank], 23, UI.TEXT))
		bv.add_child(UI.label("Your career keeps going: release music, sign a deal, tour, and return next season.", 21, UI.MUTED))
	c.add_child(banner)
	var perf: Dictionary = _res.get("player_perf", {})
	c.add_child(UI.label("Coronation song score: %d / 100  -  %s  |  Final judges' average %.1f / 10" % [int(round(float(perf.get("total", 0.0)))), PerformanceLogic.verdict_label(float(perf.get("total", 0.0))), float(_res.get("player_judge_10", 0.0))], 22, UI.GOLD))
	c.add_child(_perf_details(perf))
	c.add_child(UI.section("Final countdown", "Final placing uses 65% public vote and 35% judges' combined score across both finale nights."))
	c.add_child(_table_box(_res.get("table", [])))
	c.add_child(UI.section("Judges on your coronation song"))
	c.add_child(_judge_evals_box(_res.get("judge_evals", [])))
	if won:
		var deal_note := UI.label("Open Career to review your three contract offers. Read the fine print before you sign.", 22, UI.TEXT)
		c.add_child(deal_note)
