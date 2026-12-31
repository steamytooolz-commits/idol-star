extends RefCounted
## Unit tests for voting, elimination, calendar, NPC memory, money and scoring.


func run(t) -> void:
	_test_voting(t)
	_test_elimination(t)
	_test_calendar(t)
	_test_memory(t)
	_test_money(t)
	_test_performance(t)


func _entrants() -> Array:
	return [
		Voting.entrant("A", "GP", "Pop", 1000, 70, 60, 0),
		Voting.entrant("B", "GP", "Pop", 1000, 70, 60, 0),
		Voting.entrant("C", "GP", "Pop", 1000, 70, 60, 0),
	]


func _test_voting(t) -> void:
	var shares := Voting.compute_shares(_entrants())
	var total := 0.0
	for id in shares.keys():
		total += float(shares[id])
	t.approx(total, 1.0, 0.000001, "voting shares sum to 1")
	t.approx(float(shares["A"]), 1.0 / 3.0, 0.000001, "identical entrants get equal shares")

	var better := _entrants()
	better[0]["performance"] = 95.0
	var s2 := Voting.compute_shares(better)
	t.check(float(s2["A"]) > float(s2["B"]), "better performance raises public vote share")

	var famous := _entrants()
	famous[0]["fans"] = 50000
	var s3 := Voting.compute_shares(famous)
	t.check(float(s3["A"]) > float(s3["B"]), "bigger fanbase raises public vote share")

	var clean := _entrants()
	clean[0]["scandal_heat"] = 4.0
	var s4 := Voting.compute_shares(clean)
	t.check(float(s4["A"]) < float(s4["B"]), "scandal heat lowers public vote share")

	var liked := _entrants()
	liked[0]["likeability"] = 95.0
	var s5 := Voting.compute_shares(liked)
	t.check(float(s5["A"]) > float(s5["B"]), "likeability raises public vote share")

	var regional_entrants := [
		Voting.entrant("A", "KZN", "Afro-Pop", 1000, 75, 60),
		Voting.entrant("B", "WC", "Rock", 1000, 75, 60),
	]
	var reg := Voting.compute_regional(regional_entrants)
	t.check(float(reg["KZN"]["A"]) > float(reg["KZN"]["B"]), "KZN favours the home Afro-Pop entrant")
	t.check(float(reg["WC"]["B"]) > float(reg["WC"]["A"]), "Western Cape favours the home Rock entrant")
	for rk in WorldData.REGION_KEYS:
		var rt := 0.0
		for id in reg[rk].keys():
			rt += float(reg[rk][id])
		t.approx(rt, 1.0, 0.000001, "regional shares sum to 1 in " + rk)
	var swing := Voting.compute_shares(regional_entrants, {"regional_swing": {"KZN:A": 1.1, "WC:B": 0.9}})
	t.check(swing.has("A") and swing.has("B"), "regional swing is applied without losing entrants")
	t.check(Voting.audience_mood(regional_entrants) > -1.0 and Voting.audience_mood(regional_entrants) < 1.0, "audience mood stays in range")


func _test_elimination(t) -> void:
	var shares := {"A": 0.10, "B": 0.20, "C": 0.30, "D": 0.40}
	var bottom := EliminationRules.bottom_group(shares, 1, true)
	t.check(bottom == ["A", "B"], "bottom group has one extra member when a save is available")
	var no_save_bottom := EliminationRules.bottom_group(shares, 1, false)
	t.check(no_save_bottom == ["A"], "bottom group size equals eliminations with no save")
	var res := EliminationRules.resolve(["A", "B"], shares, 1, "A", true)
	t.check(res.saved == ["A"], "judges' save protects the chosen contestant")
	t.check(res.eliminated == ["B"], "lowest remaining contestant is eliminated")
	t.check(res.save_used == true, "save is marked as used")
	var res2 := EliminationRules.resolve(["A", "B", "C"], shares, 2, "B", true)
	t.check(res2.saved == ["B"] and res2.eliminated == ["A", "C"], "with two cuts, the two lowest unsaved leave")
	t.check(res2.saved.size() + res2.eliminated.size() == 3, "everyone in the bottom group is saved or eliminated")
	var res3 := EliminationRules.resolve(["A", "B"], shares, 1, "A", false)
	t.check(res3.saved.is_empty() and res3.eliminated == ["A"], "no save is possible once the season save is spent")
	var res4 := EliminationRules.resolve(["A", "B"], shares, 2, "B", true)
	t.check(res4.eliminated == ["A"] and res4.survivors == [], "extra elimination slots are harmless")

	var pick := EliminationRules.judge_save_target(["A", "B"], shares, {"A": 90.0, "B": 50.0}, {"A": 0.0, "B": 5.0})
	t.check(pick == "A", "judges' save follows the sing-off performance")
	var finals := [
		{"id": "A", "share": 0.50, "judge": 5.0}, {"id": "B", "share": 0.30, "judge": 9.0}, {"id": "C", "share": 0.20, "judge": 7.0},
	]
	var win := EliminationRules.choose_winner(finals)
	t.check(win.winner == "A", "a clear public lead wins the finale")
	finals[0]["share"] = 0.30
	finals[1]["share"] = 0.40
	finals[2]["share"] = 0.30
	var win2 := EliminationRules.choose_winner(finals)
	t.check(win2.winner == "B", "judges and public together can lift another finalist")
	finals[0]["share"] = finals[1]["share"]
	finals[0]["judge"] = finals[1]["judge"]
	var win3 := EliminationRules.choose_winner(finals)
	t.check(win3.winner != "", "finale always returns a winner")


func _test_calendar(t) -> void:
	var themes := Util.pick_unique(Util.rng(1, "themes"), WorldData.THEMES, 4)
	var sch := Calendar.build_schedule(10, themes, "Durban")
	t.check(sch.size() == 14, "calendar has fourteen main events")
	var last_day := -1
	var good_order := true
	for ev in sch:
		if int(ev.day) <= last_day:
			good_order = false
		last_day = int(ev.day)
	t.check(good_order, "calendar days are strictly increasing")
	t.check(Calendar.event_for_day(sch, 10).id == "audition_producers", "audition opens on start day")
	t.check(Calendar.event_by_id(sch, "live_1").day == 17, "first live show is seven days after auditions")
	t.check(Calendar.event_by_id(sch, "finale").day == 27, "finale is seventeen days after auditions")
	t.check(String(Calendar.event_by_id(sch, "live_2").theme) == String(themes[1].name), "live show uses the season theme")
	t.check(Calendar.days_until(sch, [], 10) == 0, "today's event has zero days until")
	var completed := ["audition_producers", "audition_judges"]
	var nxt := Calendar.next_event(sch, completed, 11)
	t.check(nxt.id == "solo", "next_event skips completed events")
	t.check(Calendar.days_until(sch, completed, 11) == 1, "days until next event is counted from today")
	t.check(Calendar.next_event(sch, ["x"], 200).is_empty(), "no next event after the season")
	var total_after_live3 := 0
	for ev in sch:
		total_after_live3 -= 0
	t.check(SeasonFlow.field_target_after(sch, "audition_judges") == 36, "judges' auditions cut the field to 36")
	t.check(SeasonFlow.field_target_after(sch, "showcase") == 10, "Top 20 showcase cuts to ten live finalists")
	t.check(SeasonFlow.field_target_after(sch, "results_1") == 8, "first results night cuts to eight")
	t.check(SeasonFlow.field_target_after(sch, "results_2") == 6, "second results night cuts to six")
	t.check(SeasonFlow.field_target_after(sch, "results_3") == 5, "third results night cuts to the top five")


func _test_memory(t) -> void:
	var npc := {"id": "c1", "name": "Test Star", "role": "contestant", "memory": [], "affinity_player": 0}
	NPCMemory.remember(npc, "praised", "Liked my rehearsal.", 5, 3, 1)
	t.check(NPCMemory.count(npc) == 1, "NPC remembers one event")
	t.check(int(npc.affinity_player) == 5, "positive memory raises affinity")
	t.check(NPCMemory.remembers(npc, "praised"), "NPC remembers the event type")
	for i in range(60):
		NPCMemory.remember(npc, "small", "Event %d" % i, 0, i, 1)
	t.check(NPCMemory.count(npc) <= NPCMemory.MAX_MEMORY, "memory list is capped")
	var st := GameState.new()
	st.npcs = {"c1": npc}
	st.season = {"number": 2}
	st.day = 9
	st.legacy = {"rivalries": []}
	NPCMemory.record(st, "c1", "stole_my_song", "Stole my song.", -12)
	NPCMemory.record(st, "c1", "song_stolen_again", "Same song again.", -3)
	t.check(int(npc.affinity_player) < 0, "negative memory lowers affinity")
	t.check(st.legacy.rivalries.size() == 1, "rivalry is recorded once per season")
	t.check(String(NPCMemory.summary(npc, 2)[0]).begins_with("Same song again"), "summary returns newest memory first")
	t.check(NPCMemory.affinity_label(50) == "Champion" and NPCMemory.affinity_label(-60) == "Nemesis", "affinity labels cover the range")


func _test_money(t) -> void:
	var pay := MoneyMath.royalty_payout(100000, 0.08, 20.0, 10.0)
	t.approx(pay.gross, 8000.0, 0.001, "royalty gross uses streams times rate")
	t.approx(pay.royalty, 1600.0, 0.001, "royalty split applies the artist percentage")
	t.approx(pay.manager_cut, 160.0, 0.001, "manager commission comes out of the royalty")
	t.approx(pay.net, 1440.0, 0.001, "artist keeps royalty after manager cut")

	var low := MoneyMath.single_economics(5000, 0.5, 1, 20.0)
	var high_q := MoneyMath.single_economics(5000, 0.9, 1, 20.0)
	t.check(high_q.streams > low.streams, "better release quality earns more streams")
	var bigger := MoneyMath.single_economics(50000, 0.7, 1, 20.0)
	var smaller := MoneyMath.single_economics(500, 0.7, 1, 20.0)
	t.check(bigger.streams > smaller.streams, "bigger fanbase earns more streams")
	var indie := MoneyMath.single_economics(50000, 0.7, 1, 85.0)
	var major := MoneyMath.single_economics(50000, 0.7, 1, 20.0)
	t.check(indie.net > major.net, "a higher royalty percentage pays the artist more")
	t.check(int(bigger.cost) == int(MoneyMath.SINGLE_BUDGETS[1]), "release cost follows the budget tier")

	var small_tour := MoneyMath.tour_economics(0, 5000, 20, 0.2)
	var big_tour := MoneyMath.tour_economics(1, 50000, 40, 0.2)
	t.check(int(big_tour.profit) > int(small_tour.profit), "bigger fanbase makes theatre touring more profitable")
	var arena_low := MoneyMath.tour_economics(2, 500, -10, 0.0)
	t.check(int(arena_low.profit) < 0, "an arena tour with no fanbase loses money")
	var arena_good := MoneyMath.tour_economics(2, 120000, 60, 0.3)
	t.check(int(arena_good.profit) > int(arena_low.profit), "manager skill and fans improve tour profit")
	t.check(int(arena_good.attendance) <= 12000 * 3, "attendance never exceeds capacity times shows")
	t.check(int(arena_good.cost) < int(MoneyMath.TOUR_TIERS[2].base_cost), "a good manager cuts tour costs")

	for total in [10000, 10001, 7500, 33333]:
		for weeks in [1, 2, 3, 4, 6]:
			var sch := MoneyMath.endorsement_schedule(total, weeks)
			var sum := int(sch.signing_bonus) + int(sch.weekly) * (int(sch.weeks) - 1) + int(sch.last_week)
			t.check(sum == total, "endorsement schedule pays exactly the total (%d over %d weeks)" % [total, weeks])
	t.check(MoneyMath.endorsement_eligible({"req_fans": 1000, "req_rep": 5}, 1000, 5), "endorsement requirements are inclusive")
	t.check(not MoneyMath.endorsement_eligible({"req_fans": 1000, "req_rep": 5}, 999, 50), "low fanbase blocks an endorsement")
	t.check(not MoneyMath.endorsement_eligible({"req_fans": 1000, "req_rep": 5}, 5000, 4), "low reputation blocks an endorsement")


func _ctx() -> Dictionary:
	return {
		"song": {"diff": 3, "genre": "Pop"}, "key_fit": 0.9, "stats": {"vocal": 65.0, "breath": 60.0, "dance": 55.0, "charisma": 62.0, "nerve": 58.0},
		"energy": 90.0, "burnout": 10.0, "voice_lost_days": 0, "genre_prof": 0.6, "arrangement": "Band", "rehearsal_bonus": 4.0, "mentor_bonus": 2.0,
	}


func _test_performance(t) -> void:
	var song := SongLibrary.get_song("neon_crown")
	t.check(PerformanceLogic.key_fit(song, 0, "Soprano") > PerformanceLogic.key_fit(song, 0, "Bass"), "soprano fits a high song better than a bass")
	t.check(PerformanceLogic.key_fit(song, 0, "Bass") < 0.2, "bass barely fits an unshifted soprano-range song")
	var low_song := SongLibrary.get_song("kumbaya")
	t.check(PerformanceLogic.key_fit(low_song, 3, "Soprano") > PerformanceLogic.key_fit(low_song, 0, "Soprano"), "raising the key helps a soprano on a low song")
	var rng := Util.rng(7, "timeline")
	var tl := PerformanceLogic.build_timeline(song, rng, true)
	t.check(tl.notes.size() >= 12, "timeline has playable notes")
	var breath_n := 0
	var dance_n := 0
	var last_t := -1.0
	var sorted_ok := true
	for n in tl.notes:
		if float(n.t) <= last_t:
			sorted_ok = false
		last_t = float(n.t)
	for e in tl.events:
		if e.type == "breath":
			breath_n += 1
		elif e.type == "dance":
			dance_n += 1
	t.check(breath_n >= 1 and dance_n >= 1, "timeline includes breath and dance events")
	t.check(sorted_ok, "notes are in chronological order")
	t.check(not tl.glitch.is_empty(), "backing track failure adds a glitch window")
	var perfect := PerformanceLogic.perfect_metrics({"pitch_total": 30, "breath_total": 3, "dance_total": 9, "emotion_match": true})
	var careless := {"pitch_hits": 14, "pitch_total": 30, "timing_points": 8.5, "combo_max": 6, "breath_good": 1, "breath_total": 3, "dance_hits": 3, "dance_total": 9, "emotion_match": false}
	var sp := PerformanceLogic.compute_score(perfect, _ctx())
	var sc = PerformanceLogic.compute_score(careless, _ctx())
	t.check(float(sp.total) > 85.0, "near-perfect play with good stats scores highly")
	t.check(float(sc.total) < 55.0, "careless play scores poorly")
	t.check(float(sp.total) > float(sc.total) + 25.0, "skill gap is large enough to matter")
	var weak_stats := _ctx()
	weak_stats.stats = {"vocal": 35.0, "breath": 35.0, "dance": 35.0, "charisma": 35.0, "nerve": 35.0}
	t.check(PerformanceLogic.compute_score(perfect, _ctx()).total > PerformanceLogic.compute_score(perfect, weak_stats).total, "better stats raise the same performance")
	var tired := _ctx()
	tired.energy = 10.0
	tired.burnout = 85.0
	t.check(PerformanceLogic.compute_score(perfect, _ctx()).total > PerformanceLogic.compute_score(perfect, tired).total, "low energy and burnout lower the score")
	var lost := _ctx()
	lost.voice_lost_days = 2
	t.check(PerformanceLogic.compute_score(perfect, _ctx()).total > PerformanceLogic.compute_score(perfect, lost).total, "a lost voice lowers the score")
	var bad_fit := _ctx()
	bad_fit.key_fit = 0.05
	t.check(PerformanceLogic.compute_score(perfect, _ctx()).total > PerformanceLogic.compute_score(perfect, bad_fit).total, "bad key fit lowers the score")
	var harder := _ctx()
	harder.song = {"diff": 5, "genre": "Pop"}
	t.check(PerformanceLogic.compute_score(perfect, harder).total >= PerformanceLogic.compute_score(perfect, _ctx()).total, "harder songs reward a clean performance")
	var lower := _ctx()
	lower.rehearsal_bonus = 0.0
	lower.mentor_bonus = 0.0
	var glitch: Dictionary = _ctx()
	glitch.rehearsal_bonus = 0.0
	glitch.mentor_bonus = 0.0
	glitch.backing_glitch = true
	var almost := {"pitch_hits": 27, "pitch_total": 30, "timing_points": 24.0, "combo_max": 12, "breath_good": 3, "breath_total": 3, "dance_hits": 8, "dance_total": 9, "emotion_match": true}
	t.check(PerformanceLogic.compute_score(almost, lower).total > PerformanceLogic.compute_score(almost, glitch).total, "backing track failure lowers the score")

	var player := {"voice_type": "Soprano", "region": "GP"}
	var pop_judge := {"tastes": {"Pop": 3, "Rock": -3}, "harshness": 0.5, "focus": "emotion", "mood": 1.0, "voice_pref": "Mezzo", "region_pref": "WC", "favorites": {}, "role": "judge", "affinity_player": 0}
	var rock_judge := pop_judge.duplicate(true)
	rock_judge.tastes = {"Pop": -3, "Rock": 3}
	var ev_pop := PerformanceLogic.judge_eval(pop_judge, sp, player, song, {"contestant_id": "player"})
	var ev_rock := PerformanceLogic.judge_eval(rock_judge, sp, player, song, {"contestant_id": "player"})
	t.check(float(ev_pop.score) > float(ev_rock.score), "judge taste biases the score for the same performance")
	var ev_crit := PerformanceLogic.critique(rock_judge, sp, song, player, {"contestant_id": "player"})
	t.check(ev_crit.contains("Pop") and ev_crit.length() > 40, "critique names the genre and gives detail")
	t.check(PerformanceLogic.verdict_label(95.0) == "Legendary" and PerformanceLogic.verdict_label(20.0) == "Off-key", "verdict labels map to score bands")
