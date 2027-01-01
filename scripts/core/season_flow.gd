class_name SeasonFlow
extends RefCounted
## Season engine: cast creation, judge cuts, live shows, voting, sing-offs, finale,
## season archive and the start of the next endless season.

const PERFORM_EVENTS := ["audition_producers", "audition_judges", "solo", "group", "genre", "showcase", "live", "finale_theme", "finale"]
const FAN_BASE := {"audition_producers": 300, "audition_judges": 400, "solo": 500, "group": 500, "genre": 550, "showcase": 900, "live": 2200, "finale_theme": 2800, "finale": 4500}


static func field_target_after(schedule: Array, event_id: String) -> int:
	var total := GameState.START_FIELD
	for ev in schedule:
		total -= int(ev.eliminations)
		if ev.id == event_id:
			return total
	return total


static func theme_genres(theme_name: String) -> Array:
	if theme_name == "Coronation Song":
		return ["Pop"]
	if theme_name == "Genre Challenge":
		return WorldData.GENRES.duplicate()
	for t in WorldData.THEMES:
		if t.name == theme_name:
			return t.genres
	return WorldData.GENRES.duplicate()


static func start_season(state: GameState, season_no: int, start_day: int, city: String = "", first_season: bool = false) -> void:
	if city == "":
		city = String(state.player.get("city", "Johannesburg"))
	var rng := Util.rng(state.seed_value, "season", season_no)
	state.day = start_day
	var used_names := {}
	for id in state.npcs.keys():
		used_names[state.npcs[id].name] = true
	var themes := Util.pick_unique(rng, WorldData.THEMES, 4)
	var theme_names: Array = []
	for t in themes:
		theme_names.append(t.name)
	var song_ids := SongLibrary.for_season(season_no, state.seed_value, 20)
	var schedule := Calendar.build_schedule(start_day, themes, city)
	var cast: Array = []
	for i in range(GameState.START_FIELD - 1):
		var c: Dictionary = Arcs.make_contestant(rng, used_names, i, season_no) if i % 4 == 3 else NPCFactory.make_contestant(rng, used_names, i, season_no)
		state.npcs[c.id] = c
		cast.append(c.id)
	var judge_pool: Array = PeopleData.JUDGE_ARCHETYPES.duplicate()
	if DLC.owns("judges_feuds"):
		judge_pool.append_array(Arcs.EXTRA_JUDGES)
	var judge_arches := Util.pick_unique(rng, judge_pool, 4)
	var judge_ids: Array = []
	for i in range(judge_arches.size()):
		var j := NPCFactory.make_judge(rng, used_names, i, season_no, judge_arches[i])
		state.npcs[j.id] = j
		judge_ids.append(j.id)
	for i in range(judge_ids.size()):
		var partner_idx := i + 1 if i % 2 == 0 else i - 1
		state.npcs[judge_ids[i]]["feuds"] = [judge_ids[partner_idx]]
	for jid in judge_ids:
		var judge: Dictionary = state.npcs[jid]
		var prefs: Array = []
		for cid in cast:
			var c: Dictionary = state.npcs[cid]
			var sc := float(judge.tastes.get(c.genre, 0.0)) * 2.0 + (2.0 if c.region == judge.region_pref else 0.0) + rng.randf_range(-1.2, 1.2)
			prefs.append({"id": cid, "score": sc})
		prefs.sort_custom(func(a, b): return float(a.score) > float(b.score))
		for k in range(mini(2, prefs.size())):
			judge.favorites[prefs[k].id] = true
	var producer_ids: Array = []
	for i in range(PeopleData.PRODUCER_TEMPLATES.size()):
		var p := NPCFactory.make_producer(rng, used_names, i, season_no, PeopleData.PRODUCER_TEMPLATES[i])
		state.npcs[p.id] = p
		producer_ids.append(p.id)
	var host := NPCFactory.make_host(rng, used_names, season_no)
	state.npcs[host.id] = host
	var mentor_ids: Array = []
	var mentor_pool: Array = PeopleData.MENTOR_TEMPLATES.duplicate()
	mentor_pool.append_array(Arcs.EXTRA_MENTORS)
	var mentor_tpls := Util.pick_unique(rng, mentor_pool, 4)
	var winners: Array = state.legacy.get("winners", [])
	var legend: Dictionary = {}
	if not winners.is_empty():
		var w: Dictionary = winners[winners.size() - 1]
		var wd: Dictionary = {}
		if bool(w.get("is_player", false)):
			wd = {"id": "player", "name": state.player.name, "genre": state.player.genre, "traits": state.player.traits.duplicate(), "region": state.player.region, "voice_type": state.player.voice_type, "won_season": int(w.season), "fans": int(state.player.fans)}
		elif state.npcs.has(w.npc_id):
			wd = state.npcs[w.npc_id].duplicate(true)
			wd["won_season"] = int(w.season)
		if not wd.is_empty():
			legend = NPCFactory.make_legend_mentor(wd, season_no, 0, mentor_tpls[0])
			state.npcs[legend.id] = legend
			mentor_ids.append(legend.id)
			mentor_tpls.remove_at(0)
	for i in range(mentor_tpls.size()):
		var m := NPCFactory.make_mentor(rng, used_names, i + (1 if not legend.is_empty() else 0), season_no, mentor_tpls[i])
		state.npcs[m.id] = m
		mentor_ids.append(m.id)
	var manager_ids: Array = []
	for i in range(WorldData.MANAGER_TEMPLATES.size()):
		var mg: Dictionary = NPCFactory.make_manager(rng, used_names, i, season_no, WorldData.MANAGER_TEMPLATES[i])
		state.npcs[mg.id] = mg
		manager_ids.append(mg.id)
	var lawyer: Dictionary = NPCFactory.make_lawyer(rng, used_names, season_no, WorldData.LAWYER_TEMPLATE)
	state.npcs[lawyer.id] = lawyer
	var song_plans := {}
	for ev in schedule:
		if not (ev.kind in PERFORM_EVENTS):
			continue
		var plan := {}
		var taken := {}
		for cid in cast:
			var sid := _choose_plan_song(state.npcs[cid], song_ids, ev, rng, taken)
			plan[cid] = sid
			taken[sid] = true
		song_plans[ev.id] = plan
	state.season = {
		"number": season_no, "start_day": start_day, "schedule": schedule, "cast": cast,
		"judges": judge_ids, "producers": producer_ids, "host": host.id, "mentors": mentor_ids,
		"managers": manager_ids, "lawyer": lawyer.id, "themes": theme_names, "song_ids": song_ids,
		"completed": [], "active": cast.duplicate(), "eliminated": [], "save_used": false,
		"mentor_id": "", "mentor_bonus": 0.0, "mentor_lessons": 0, "rehearsal_bonus": 0.0,
		"group_partner_id": "", "group_partner_style": "", "pending_vote": {}, "results_preview": {},
		"last_result": {}, "over": false, "outcome": "", "winner_id": "", "archived": false,
		"npc_song_plan": song_plans, "highlights": [], "player_scores": {}, "player_judge_avgs": {},
		"finalists": [], "started_day": start_day,
	}
	state.daily = state.new_daily(start_day)
	state.player["status"] = "contesting"
	var host_npc: Dictionary = state.npcs[host.id]
	state.add_news("Idol Star Season %d: auditions open in %s. %d hopefuls. One crown." % [season_no, city, GameState.START_FIELD], "season")
	state.add_feed_post(host.id, host.name, host.handle, "%s is back! Season %d starts right here in %s. Bring your golden tickets, bring your voices." % [host_npc.catchphrase, season_no, city], "hype", 1800, 240)
	if not legend.is_empty():
		state.add_headline(StoryData.HEADLINE_TEMPLATES["return"].format({"a": legend.name}), "return")
	Career.refresh_endorsement_offers(state)
	Arcs.apply(state)
	DLCGame.on_season_start(state)


static func _pre_show(state: GameState, event: Dictionary, perf: Dictionary, song: Dictionary) -> void:
	# Applies the stage plan, the season twist and DLC bonuses to a player
	# performance before judges score it. Safe no-op for empty performances.
	if perf.is_empty() or song.is_empty():
		return
	StagePlan.apply_to_perf(state, event, perf, song)
	var tw := Arcs.twist_bonus(state, event, song)
	if float(tw[0]) != 0.0:
		perf["total"] = clampf(float(perf.get("total", 50.0)) + float(tw[0]), 0.0, 100.0)
		perf["twist_bonus"] = float(tw[0])
		if not (perf.get("stage_notes", null) is Array):
			perf["stage_notes"] = []
		perf.stage_notes.append(String(tw[1]))
	DLCGame.on_player_perf(state, event, perf, song)


static func _choose_plan_song(npc: Dictionary, song_ids: Array, event: Dictionary, rng: RandomNumberGenerator, taken: Dictionary) -> String:
	var theme := theme_genres(String(event.get("theme", "")))
	var own: Array = []
	var themed: Array = []
	for sid in song_ids:
		if sid == "coronation" and event.kind != "finale":
			continue
		var s := SongLibrary.get_song(sid)
		if s.genre == npc.genre:
			own.append(sid)
		if s.genre in theme:
			themed.append(sid)
	var base_pool: Array = own if not own.is_empty() else (themed if not themed.is_empty() else song_ids)
	var free: Array = []
	for sid in base_pool:
		if not taken.has(sid):
			free.append(sid)
	if free.is_empty():
		free = base_pool
	return String(Util.pick(rng, free))


static func planned_song(state: GameState, event_id: String, npc_id: String) -> String:
	var plan: Dictionary = state.season.get("npc_song_plan", {}).get(event_id, {})
	if plan.has(npc_id):
		return String(plan[npc_id])
	var ids: Array = state.season.get("song_ids", ["coronation"])
	return String(ids[0])


static func planned_song_rivals(state: GameState, event_id: String, song_id: String) -> Array:
	var out: Array = []
	var active: Array = state.season.get("active", [])
	for cid in active:
		if planned_song(state, event_id, cid) == song_id and state.npcs.has(cid):
			var npc: Dictionary = state.npcs[cid]
			out.append({"id": cid, "name": npc.name, "fans": int(npc.fans)})
	out.sort_custom(func(a, b): return int(a.fans) > int(b.fans))
	return out


static func npc_performance(npc: Dictionary, event: Dictionary, song: Dictionary, rng: RandomNumberGenerator) -> float:
	return SeasonFlowLive.npc_performance(npc, event, song, rng)


static func eval_player_panel(state: GameState, panel_ids: Array, perf: Dictionary, song: Dictionary, ctx: Dictionary = {}) -> Array:
	return SeasonFlowLive.eval_player_panel(state, panel_ids, perf, song, ctx)


static func panel_average_10(evals: Array) -> float:
	return SeasonFlowLive.panel_average_10(evals)


static func panel_average_100(evals: Array) -> float:
	return SeasonFlowLive.panel_average_100(evals)


static func _fan_gain(base: int, score: float) -> int:
	return SeasonFlowLive._fan_gain(base, score)


static func _steal_check(state: GameState, event: Dictionary, song_id: String) -> void:
	SeasonFlowLive._steal_check(state, event, song_id)


static func advance_by_judges(state: GameState, event: Dictionary, player_perf: Dictionary, song: Dictionary, song_id: String = "") -> Dictionary:
	_pre_show(state, event, player_perf, song)
	return SeasonFlowLive.advance_by_judges(state, event, player_perf, song, song_id)


static func resolve_audition(state: GameState, event: Dictionary, player_perf: Dictionary, song: Dictionary, song_id: String, producer_round: bool = true) -> Dictionary:
	_pre_show(state, event, player_perf, song)
	return SeasonFlowLive.resolve_audition(state, event, player_perf, song, song_id, producer_round)


static func run_live_night(state: GameState, event: Dictionary, player_perf: Dictionary, song: Dictionary, song_id: String) -> Dictionary:
	_pre_show(state, event, player_perf, song)
	return SeasonFlowLive.run_live_night(state, event, player_perf, song, song_id)


static func prepare_results(state: GameState, event: Dictionary) -> Dictionary:
	return SeasonFlowLive.prepare_results(state, event)


static func finalize_results(state: GameState, event: Dictionary, player_singoff_perf: Dictionary = {}) -> Dictionary:
	return SeasonFlowLive.finalize_results(state, event, player_singoff_perf)


static func run_finale(state: GameState, event: Dictionary, player_perf: Dictionary, song: Dictionary, song_id: String) -> Dictionary:
	_pre_show(state, event, player_perf, song)
	return SeasonFlowLive.run_finale(state, event, player_perf, song, song_id)


static func make_deal_offers(state: GameState) -> Array:
	return SeasonFlowTail.make_deal_offers(state)


static func archive_season(state: GameState) -> void:
	SeasonFlowTail.archive_season(state)


static func finalize_abandoned_season(state: GameState) -> void:
	SeasonFlowTail.finalize_abandoned_season(state)


static func start_next_season(state: GameState) -> bool:
	return SeasonFlowTail.start_next_season(state)


static func end_day(state: GameState, skipped: bool = false) -> void:
	SeasonFlowTail.end_day(state, skipped)
