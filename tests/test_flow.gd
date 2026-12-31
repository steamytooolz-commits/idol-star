extends RefCounted
## Integration tests for a season, the finale, endless seasons, save round trips and the world tick.


func _perf(total: float) -> Dictionary:
	var v := clampf(total / 100.0, 0.2, 0.99)
	return {"total": total, "skill": total, "components": {"pitch": v, "timing": v, "breath": v, "dance": v, "emotion": v}, "pitch": v, "timing": v, "breath": v, "dance": v, "emotion": v}


func _drive_event(t, gs: GameState, ev: Dictionary, total: float) -> Dictionary:
	gs.day = int(ev.day)
	gs.daily = gs.new_daily(gs.day)
	var song_id := String(gs.season.song_ids[1])
	if ev.kind == "finale":
		song_id = "coronation"
	var song := SongLibrary.get_song(song_id)
	var perf := _perf(total)
	var result: Dictionary = {}
	match ev.kind:
		"audition_producers", "audition_judges":
			result = SeasonFlow.resolve_audition(gs, ev, perf, song, song_id, ev.kind == "audition_producers")
		"solo", "group", "genre", "showcase":
			result = SeasonFlow.advance_by_judges(gs, ev, perf, song, song_id)
		"live", "finale_theme":
			result = SeasonFlow.run_live_night(gs, ev, perf, song, song_id)
		"results":
			var preview := SeasonFlow.prepare_results(gs, ev)
			if "player" in preview.bottom:
				result = SeasonFlow.finalize_results(gs, ev, _perf(total))
			else:
				result = SeasonFlow.finalize_results(gs, ev)
		"finale":
			result = SeasonFlow.run_finale(gs, ev, perf, song, song_id)
	gs.season.completed.append(ev.id)
	return result


func run(t) -> void:
	_test_new_game_and_steal(t)
	_test_full_season_and_endless(t)
	_test_audition_failure_and_next_season(t)
	_test_daily_streak_and_week(t)
	_test_four_chairs(t)


func _profile() -> Dictionary:
	return {"name": "Thandi Test", "city": "Durban", "region": "KZN", "voice_type": "Soprano", "genre": "Gospel"}


func _test_new_game_and_steal(t) -> void:
	var gs := GameState.new_game(1, _profile(), 12345)
	t.check(gs.day == 1 and int(gs.season.number) == 1, "new game starts on day 1 of season 1")
	t.check(gs.season.active.size() == 39, "new season starts with 39 NPC contestants")
	t.check(gs.field_total() == 40, "the audition field has forty hopefuls")
	t.check(gs.judges().size() == 4, "four judges are seated each season")
	t.check(gs.season.producers.size() == 3, "three producers run the audition round")
	t.check(gs.mentors().size() == 4, "four mentors are available in a season")
	t.check(gs.season.schedule.size() == 14, "season schedule holds fourteen main events")
	t.check(gs.daily.goals.size() == 3 and int(gs.daily.ap) == 3, "a new day has three goals and three action points")
	var ids := {}
	for cid in gs.season.cast:
		ids[gs.npcs[cid].name] = true
	t.check(ids.size() == 39, "all NPC contestants have unique names")
	var has_backstory := true
	var has_memory_list := true
	for cid in gs.season.cast:
		var npc: Dictionary = gs.npcs[cid]
		if String(npc.backstory).length() < 20 or String(npc.goal).length() < 5:
			has_backstory = false
		if not npc.has("memory"):
			has_memory_list = false
	t.check(has_backstory, "every contestant has a backstory and a goal")
	t.check(has_memory_list, "every contestant has a memory list")
	t.check(gs.judges()[0].feuds.size() == 1, "judges have a feud")
	t.check(not gs.judges()[0].favorites.is_empty(), "judges start with favourites")

	# stealing a planned song creates NPC memory and a headline
	var live := Calendar.event_by_id(gs.season.schedule, "live_1")
	var first_npc_id = gs.season.active[0]
	var planned := SeasonFlow.planned_song(gs, live.id, first_npc_id)
	var rivals := SeasonFlow.planned_song_rivals(gs, live.id, planned)
	t.check(not rivals.is_empty(), "planned songs can be scouted before a show")
	var before := gs.headlines.size()
	SeasonFlow._steal_check(gs, live, planned)
	var npc: Dictionary = gs.npcs[first_npc_id]
	t.check(NPCMemory.remembers(npc, "stole_my_song"), "NPC remembers a stolen song")
	t.check(int(npc.affinity_player) <= -9, "stealing a song hurts affinity")
	t.check(gs.headlines.size() > before, "stealing a song creates a headline")
	t.check(gs.legacy.rivalries.size() >= 1, "stealing a song creates a recorded rivalry")


func _test_full_season_and_endless(t) -> void:
	var gs := GameState.new_game(2, _profile(), 2027)
	var first_judges: Array = gs.season.judges.duplicate()
	var first_cast: Array = gs.season.cast.duplicate()
	var player_won := false
	var finale_result: Dictionary = {}
	for ev in gs.season.schedule:
		if gs.season.over:
			break
		var res := _drive_event(t, gs, ev, 97.0)
		if ev.kind == "finale":
			finale_result = res
			player_won = bool(res.player_won)
		if ev.kind == "audition_judges":
			t.check(bool(res.passed), "a strong audition passes the judges")
			t.check(gs.season.active.size() == 35, "judges' round cuts four NPCs (35 NPCs plus the player remain)")
		if ev.kind == "showcase":
			t.check(gs.season.active.size() == 9, "showcase leaves nine NPCs plus the player")
		if ev.kind == "results":
			t.check(res.has("table") and res.has("eliminated"), "results night returns a table and eliminations")
			if not bool(res.player_eliminated):
				t.check(gs.is_player_active(), "player remains active after surviving results")
	t.check(bool(gs.season.over), "season ends after the finale")
	t.check(not finale_result.is_empty(), "finale returns a result")
	t.check(String(gs.season.winner_id) != "", "a season winner is recorded")
	t.check(gs.season.finalists.size() == 5, "the finale has five finalists")
	t.check(gs.history.size() == 1, "season summary is archived")
	t.check(gs.legacy.winners.size() == 1, "legacy remembers the winner")
	t.check(int(gs.season.number) == 1, "season number does not change until next season starts")
	if player_won:
		t.check(bool(gs.season.last_result.player_won), "player won the finale")
		t.check(int(gs.player.wins) == 1, "champion win is counted")
		t.check(gs.player.deal_offers.size() == 3, "champion receives three contract offers")
		t.check(gs.player.cars.size() == 1, "champion wins a car")
		t.check(gs.player.trophies.size() == 1, "champion wins a trophy")
		t.check(int(gs.player.fans) > 10000, "champion gains a large fanbase")
	else:
		t.check(bool(gs.season.outcome in ["runner_up", "finalist"]), "non-winning finalist gets a placing")
	t.check(String(gs.season.outcome) != "", "season outcome is stored")
	# one more day and next season
	var old_winners: int = gs.legacy.winners.size()
	gs.daily.ap = 0
	SeasonFlow.end_day(gs, false)
	t.check(gs.day == 19, "day advances after the finale day")
	var started := SeasonFlow.start_next_season(gs)
	t.check(started, "next season can start after a completed season")
	t.check(int(gs.season.number) == 2, "endless seasons increment the season number")
	t.check(gs.season.active.size() == 39, "next season has a fresh cast")
	t.check(gs.season.judges != first_judges, "next season seats new judges")
	var overlap := 0
	for cid in gs.season.cast:
		if cid in first_cast:
			overlap += 1
	t.check(overlap == 0, "next season cast is new")
	t.check(gs.history.size() == 1 and gs.legacy.winners.size() == old_winners, "past season stays in history")
	t.check(gs.day == 20 and int(gs.season.schedule[0].day) == 20, "new season auditions start the day after rest day")
	t.check(gs.player.status == "contesting", "player returns as a contestant")
	var has_legend := false
	for m in gs.mentors():
		if bool(m.get("is_legend", false)):
			has_legend = true
			t.check(String(m.name) == String(gs.legacy.winners[0].name), "past winner returns as a legend mentor")
	t.check(has_legend, "a past winner returns as a mentor in the next season")
	# save round-trip
	var text := var_to_str(gs.to_dict())
	var loaded := GameState.from_dict(str_to_var(text))
	t.check(int(loaded.season.number) == 2 and int(loaded.day) == gs.day, "save round trip keeps season and day")
	t.check(String(loaded.player.name) == "Thandi Test", "save round trip keeps the player")
	t.check(loaded.npcs.size() == gs.npcs.size(), "save round trip keeps every NPC")
	t.check(loaded.season.schedule.size() == 14, "save round trip keeps the calendar")
	t.check(loaded.legacy.winners.size() == gs.legacy.winners.size(), "save round trip keeps legacy records")
	t.check(Calendar.event_by_id(loaded.season.schedule, "finale").day == 38 or Calendar.event_by_id(loaded.season.schedule, "finale").day > 0, "loaded calendar still resolves events")
	t.check(not loaded.active_npcs().is_empty(), "loaded save can still list active contestants")
	t.check(loaded.new_daily(int(loaded.day)).goals.size() == 3, "loaded save can create daily goals")


func _test_audition_failure_and_next_season(t) -> void:
	var gs := GameState.new_game(3, _profile(), 777)
	var ev := Calendar.event_by_id(gs.season.schedule, "audition_producers")
	var song := SongLibrary.get_song("glass_mic")
	var perf := _perf(22.0)
	var res := SeasonFlow.resolve_audition(gs, ev, perf, song, song.id, true)
	t.check(not bool(res.passed), "a careless audition fails the producers round")
	t.check(bool(gs.season.over), "failed audition ends the season for the player")
	t.check(gs.player.status == "eliminated", "failed audition eliminates the player")
	var started := SeasonFlow.start_next_season(gs)
	t.check(started, "an eliminated player can enter the next season")
	t.check(gs.history.size() >= 1, "abandoned season still crowns and archives a winner")
	t.check(gs.legacy.winners.size() >= 1, "abandoned season still adds a legacy winner")
	t.check(int(gs.season.number) == 2, "eliminated player moves to season 2")
	t.check(gs.is_player_active(), "eliminated player is active again in the new season")
	t.check(gs.feed.size() > 0, "feed survives into the next season")


func _test_four_chairs(t) -> void:
	var g := FourChairsGame.game_round(1, 555, "Test Coach")
	t.check(g.artists.size() == 28 and g.teams["0"].is_empty(), "four chairs starts with 28 artists and empty teams")
	var guard := 0
	while g.stage == "blind" and guard < 60:
		guard += 1
		var cur := g.blind_current()
		if g.teams["0"].size() >= FourChairsGame.TEAM_CAP:
			g.submit_blind("pass")
		else:
			g.submit_blind("turn")
	t.check(g.stage == "battle_intro", "blind auditions end after every artist has sung")
	t.check(g.teams["0"].size() >= 2, "player team has at least two artists for battles")
	g.enter_battles()
	guard = 0
	while g.stage == "battles" and guard < 20:
		guard += 1
		var b := g.current_battle()
		var pick_who: String = b.a.id if float(b.a.blind_score) >= float(b.b.blind_score) else b.b.id
		g.submit_battle(pick_who)
	t.check(g.stage == "battle_steal" or g.stage == "knockout_intro", "player battles resolve into a steal window or knockouts")
	if g.stage == "battle_steal":
		var opts := g.battle_steal_options()
		g.choose_battle_steal(opts[0].id if not opts.is_empty() else "")
	t.check(g.stage == "knockout_intro", "steal window closes into knockouts")
	g.enter_knockouts()
	guard = 0
	while g.stage == "knockouts" and guard < 20:
		guard += 1
		var k := g.current_knockout()
		g.submit_knockout(k.a.id if float(k.a.blind_score) >= float(k.b.blind_score) else k.b.id)
	t.check(g.stage == "playoffs_intro", "knockouts lead to the live playoffs")
	for cid in [0, 1, 2, 3]:
		t.check(g.teams[str(cid)].size() <= FourChairsGame.TEAM_CAP, "team %d never exceeds the cap" % cid)
	var pr := g.run_playoffs()
	if g.stage == "playoff_save":
		var save_pick: String = g.pending_player_save_options[0] if not g.pending_player_save_options.is_empty() else ""
		g.submit_playoff_save(save_pick)
	t.check(g.stage == "instant_save" or g.stage == "finale_intro", "live playoffs produce an instant save or go straight to the finale")
	if g.stage == "instant_save":
		var ir := g.resolve_instant_save()
		t.check(bool(ir.ok) and g.instant_winner != "", "instant save is decided by public vote")
	t.check(g.stage == "finale_intro", "finale is ready after the instant save")
	var fr := g.run_finale()
	t.check(bool(fr.ok) and g.stage == "done" and g.champion_id != "", "finale produces a Four Chairs champion")
	t.check(g.finale_table.size() >= 2, "finale table lists the finalists")
	t.check(g.champions.size() == 1 and g.history.size() == 1, "side season is archived")
	var copy := FourChairsGame.from_dict(str_to_var(var_to_str(g.to_dict())))
	t.check(copy.stage == "done" and copy.champion_id == g.champion_id, "Four Chairs state survives a save round trip")
	var g2 := g.new_season("Test Coach")
	t.check(g2.season_no == 2 and g2.stage == "blind" and g2.teams["0"].is_empty(), "Four Chairs endless next season resets teams")
	t.check(g2.champions.size() == 1 and g2.artists.size() == 28, "Four Chairs keeps champions and builds a new cast")


func _test_daily_streak_and_week(t) -> void:
	var gs := GameState.new_game(4, _profile(), 999)
	gs.mark_goal(String(gs.daily.goals[0].id))
	gs.mark_goal(String(gs.daily.goals[1].id))
	gs.player.energy = 20.0
	var day0 := gs.day
	SeasonFlow.end_day(gs, false)
	t.check(gs.day == day0 + 1, "end day advances the world day")
	t.check(int(gs.streak.count) == 1, "completing two daily goals starts a streak")
	t.check(float(gs.player.energy) > 20.0, "a night's sleep restores energy")
	gs.mark_goal(String(gs.daily.goals[0].id))
	gs.mark_goal(String(gs.daily.goals[1].id))
	SeasonFlow.end_day(gs, false)
	t.check(int(gs.streak.count) == 2, "consecutive days grow the streak")
	gs.mark_goal(String(gs.daily.goals[0].id))
	SeasonFlow.end_day(gs, false)
	t.check(int(gs.streak.count) == 0, "missing daily goals breaks the streak")
	gs.mark_goal(String(gs.daily.goals[0].id))
	gs.mark_goal(String(gs.daily.goals[1].id))
	gs.mark_goal(String(gs.daily.goals[2].id))
	var money_before := int(gs.player.money)
	SeasonFlow.end_day(gs, false)
	t.check(gs.daily.get("bonus_claimed", false) == false, "new day resets the daily bonus flag")
	t.check(int(gs.player.money) >= money_before + 400 - MoneyMath.WEEKLY_LIVING_COST, "all three goals pay the daily bonus")
	var feed_before := gs.feed.size()
	SeasonFlow.end_day(gs, true)
	t.check(int(gs.streak.count) == 0, "skipping a day via rest breaks the streak")
	t.check(gs.feed.size() >= feed_before, "world feed keeps moving while days pass")
