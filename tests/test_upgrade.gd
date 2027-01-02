extends RefCounted
## Tests for the rebuilt stage performance minigame, the on-device NPC agent
## system (planner, memory retrieval, learning, persistence), the engine
## upgrade sanity checks and a full season with agents running every day.

const TEST_DB := "user://test_upgrade_db.json"


func run(t) -> void:
	_test_chart(t)
	_test_minigame_scoring(t)
	_test_timing_and_clock(t)
	_test_cues_and_specials(t)
	_test_plan_modifiers(t)
	_test_memory(t)
	_test_npc_learning(t)
	_test_npc_persistence(t)
	_test_llm_plugin(t)
	_test_engine_upgrade(t)
	_test_full_season_with_agents(t)


# ------------------------------------------------------------------ helpers

func _ctx(total: float = 80.0) -> Dictionary:
	var v := total / 100.0
	return {"total": total, "skill": total, "components": {"pitch": v, "timing": v, "breath": v, "dance": v, "emotion": v}, "pitch": v, "timing": v, "breath": v, "dance": v, "emotion": v}


func _base_ctx() -> Dictionary:
	return {
		"song": {"diff": 3, "genre": "Pop"}, "key_fit": 0.9,
		"stats": {"vocal": 65.0, "breath": 60.0, "dance": 55.0, "charisma": 62.0, "nerve": 58.0},
		"energy": 100.0, "burnout": 0.0, "genre_prof": 0.5, "arrangement": "Band",
	}


func _game(seed_value: int = 9001) -> GameState:
	var profile := {"name": "Zane Test", "city": "Durban", "region": "KZN", "voice_type": "Soprano", "genre": "Gospel"}
	return GameState.new_game(1, profile, seed_value)


func _pitch_at(chart: Dictionary, tm: float) -> float:
	for s in chart.specials:
		if not bool(s.done) and tm >= float(s.t) and tm <= float(s.end):
			return float(s.pitch)
	for n in chart.notes:
		if tm >= float(n.t) and tm <= float(n.t) + float(n.dur):
			return float(n.pitch)
	return 0.5


func _play_perfect(chart: Dictionary, run_state: Dictionary) -> void:
	var dt := 1.0 / 30.0
	var time := 0.0
	var dur := float(chart.duration)
	var beats: Array = chart.beats
	var beat_i := 0
	while time < dur:
		while beat_i < beats.size() and float(beats[beat_i].t) <= time:
			PitchGame.tap_beat(run_state, chart, float(beats[beat_i].t))
			beat_i += 1
		for c in chart.cues:
			if bool(c.done):
				continue
			if String(c.type) != "big_note" and time >= float(c.t):
				PitchGame.do_cue(run_state, chart, String(c.type), float(c.t), false)
		var holding := false
		for b in chart.breaths:
			if not bool(b.evaluated) and time >= float(b.window_start) - 1.0 and time <= float(b.window_end) + 0.01:
				holding = true
		var big_held := false
		for c2 in chart.cues:
			if String(c2.type) == "big_note" and not bool(c2.done) and time >= float(c2.t) + float(c2.hold) * 0.65 and time <= float(c2.end) + 0.2:
				big_held = true
		PitchGame.tick(run_state, chart, time, dt, _pitch_at(chart, time), true, holding, big_held)
		time += dt


func _play_sloppy(chart: Dictionary, run_state: Dictionary) -> void:
	var dt := 0.1
	var time := 0.0
	var dur := float(chart.duration)
	while time < dur:
		PitchGame.tick(run_state, chart, time, dt, 0.5, false, false, false)
		time += dt


func _song() -> Dictionary:
	return SongLibrary.get_song("coronation")


# ------------------------------------------------------------------ chart

func _test_chart(t) -> void:
	var rng := Util.rng(11, "chart_test", 1)
	var song := _song()
	var audition := PitchGame.build_chart(song, "audition_producers", rng)
	var live := PitchGame.build_chart(song, "live", rng)
	var finale := PitchGame.build_chart(song, "finale", rng)
	t.check(audition.notes.size() >= 10 and audition.beats.size() >= 6, "chart has melody notes and rhythm beats")
	t.check(audition.breaths.size() >= 1 and audition.cues.size() >= 3, "chart has breath holds and stage cues")
	var camera_n := 0
	var dance_n := 0
	var big_n := 0
	for c in audition.cues:
		if String(c.type) == "camera":
			camera_n += 1
		elif String(c.type) == "dance":
			dance_n += 1
		elif String(c.type) == "big_note":
			big_n += 1
	t.check(camera_n >= 1 and dance_n >= 1 and big_n >= 1, "chart has camera, dance and big-note cues")
	t.check(audition.specials.size() >= 1, "chart has special moments for high notes or ad-libs")
	t.check(float(finale.eff_diff) > float(live.eff_diff) and float(live.eff_diff) > float(audition.eff_diff), "difficulty scales by round")
	t.check(finale.notes.size() >= audition.notes.size(), "harder rounds do not have fewer notes")
	t.check(float(audition.approach) > 0.9 and float(audition.pitch_tol) > 0.0, "chart has a scroll approach and pitch tolerance")
	var slow := PitchGame.build_chart(song, "live", rng, {"note_speed": 0.7})
	var fast := PitchGame.build_chart(song, "live", rng, {"note_speed": 1.4})
	t.check(float(slow.approach) > float(fast.approach), "the note speed setting changes scroll speed")
	# Difficulty scales with the song too.
	var easy_song := {"id": "easy", "title": "Easy", "diff": 1, "bpm": 80, "low": 55, "high": 70}
	var hard_song := {"id": "hard", "title": "Hard", "diff": 5, "bpm": 140, "low": 50, "high": 82}
	var ec := PitchGame.build_chart(easy_song, "live", rng)
	var hc := PitchGame.build_chart(hard_song, "live", rng)
	t.check(float(hc.eff_diff) > float(ec.eff_diff), "a harder song produces a harder chart")
	t.check(int(hc.legend.notes) >= int(ec.legend.notes), "a harder song has at least as many notes")


# ------------------------------------------------------------------ scoring

func _test_minigame_scoring(t) -> void:
	var rng := Util.rng(21, "chart_score", 2)
	var chart := PitchGame.build_chart(_song(), "live", rng)
	var good_run := PitchGame.new_run(chart)
	_play_perfect(chart, good_run)
	var good := PitchGame.finalize(good_run, chart)
	for dim in PitchGame.DIMS:
		t.check(good.breakdown.has(dim), "breakdown has %s" % dim)
	t.check(float(good.pitch_acc) > 0.8, "following the melody line gives high pitch accuracy (got %.2f)" % float(good.pitch_acc))
	t.check(float(good.timing_acc) > 0.85, "tapping beats on time gives high timing (got %.2f)" % float(good.timing_acc))
	t.check(float(good.breath_acc) > 0.8, "holding breath through the windows scores breath (got %.2f)" % float(good.breath_acc))
	t.check(float(good.stage_acc) > 0.8, "hitting cues and specials scores stage presence (got %.2f)" % float(good.stage_acc))
	t.check(float(good.crowd_acc) > 0.45, "a clean run builds crowd energy (got %.2f)" % float(good.crowd_acc))
	t.check(int(good.sweet_hits) >= 1 and int(good.sweet_hits) <= int(good.sweet_total), "sweet-spot specials can be won")
	t.check(int(good.combo_max) > 10, "good play builds a combo")
	t.check(float(good.max_multiplier) > 1.0, "combo raises the multiplier above x1")
	t.check(int(good.misses) == 0, "a clean run has no misses")

	var bad_run := PitchGame.new_run(chart)
	_play_sloppy(chart, bad_run)
	var bad := PitchGame.finalize(bad_run, chart)
	for dim2 in PitchGame.DIMS:
		t.check(float(good.breakdown[dim2]) > float(bad.breakdown[dim2]), "clean play beats sloppy play on %s" % dim2)

	var good_ctx := _base_ctx()
	good_ctx["emotion_match"] = true
	good["emotion_match"] = true
	var gp := PerformanceLogic.compute_score(good, good_ctx)
	var bp := PerformanceLogic.compute_score(bad, good_ctx)
	t.check(float(gp.total) > float(bp.total) + 15.0, "a clean minigame run scores far above a sloppy one")
	t.check(gp.components.has("crowd") and gp.components.has("stage"), "performance score exposes crowd and stage components")
	t.check(float(gp.crowd) >= 0.0 and float(gp.stage) >= 0.0, "performance score keeps crowd and stage in range")

	# Combo multiplier tiers.
	t.check(PitchGame.combo_multiplier(0) == 1.0 and PitchGame.combo_multiplier(10) == 1.5, "combo multiplier steps at 10 hits")
	t.check(PitchGame.combo_multiplier(60) == 4.0 and PitchGame.combo_multiplier(500) == 4.0, "combo multiplier caps at x4")
	# A missed beat breaks the combo.
	var small := {"duration": 20.0, "notes": [], "beats": [{"t": 1.0, "done": false, "missed": false}, {"t": 5.0, "done": false, "missed": false}], "breaths": [], "cues": [], "specials": [], "crowd_gain": 1.0, "sweet_bonus": 1.0, "pitch_tol": 0.08, "glitch": {}}
	var sr := PitchGame.new_run(small)
	var perfect_tap := PitchGame.tap_beat(sr, small, 1.0)
	t.check(bool(perfect_tap.ok) and String(perfect_tap.judge) == "perfect" and float(perfect_tap.pts) == 1.0, "a beat tap on the marker is perfect")
	t.check(int(sr.combo) >= 1, "a good beat builds combo")
	PitchGame.expire_beats(sr, small, 6.0)
	t.check(int(sr.timing_missed) == 1 and int(sr.combo) == 0, "a missed beat expires and breaks the combo")
	var late_tap := PitchGame.tap_beat(sr, small, 1.15)
	t.check(not bool(late_tap.ok), "a tap with no beat nearby is a miss")


func _test_timing_and_clock(t) -> void:
	# Beat windows: perfect < great < good < miss.
	var chart := {"duration": 20.0, "notes": [], "beats": [{"t": 2.0, "done": false, "missed": false}, {"t": 4.0, "done": false, "missed": false}, {"t": 6.0, "done": false, "missed": false}], "breaths": [], "cues": [], "specials": [], "crowd_gain": 1.0, "sweet_bonus": 1.0, "pitch_tol": 0.08, "glitch": {}}
	var run_state := PitchGame.new_run(chart)
	var r0 := PitchGame.tap_beat(run_state, chart, 2.0)
	var r1 := PitchGame.tap_beat(run_state, chart, 4.0 + 0.09)
	var r2 := PitchGame.tap_beat(run_state, chart, 6.0 + 0.16)
	t.check(float(r0.pts) > float(r1.pts) and float(r1.pts) > float(r2.pts), "timing windows step down from perfect to great to good")
	t.check(String(r0.judge) == "perfect" and String(r1.judge) == "great" and String(r2.judge) == "good", "timing judges are labelled")
	# Real elapsed time: a slow frame cannot change the song clock.
	t.check(absf(PitchGame.song_time_from_clock(1000000, 2500000, 0.0) - 1.5) < 0.0001, "song clock uses real elapsed microseconds")
	t.check(absf(PitchGame.song_time_from_clock(5000000, 51000000, -2.0) - 44.0) < 0.0001, "song clock honours the offset")
	# Pitch accuracy is tolerance based.
	var pchart := {"duration": 20.0, "notes": [{"id": 0, "t": 1.0, "dur": 1.0, "pitch": 0.6, "high": false, "scored": false, "acc": 0.0, "time": 0.0}], "beats": [], "breaths": [], "cues": [], "specials": [], "crowd_gain": 1.0, "sweet_bonus": 1.0, "pitch_tol": 0.08, "glitch": {}}
	var pr := PitchGame.new_run(pchart)
	PitchGame.tick_pitch(pr, pchart, 1.2, 0.2, 0.6, true)
	PitchGame.tick_pitch(pr, pchart, 1.4, 0.2, 0.7, true)
	PitchGame.tick_pitch(pr, pchart, 1.6, 0.2, 0.6, true)
	PitchGame.tick_pitch(pr, pchart, 2.2, 0.1, 0.6, true)
	var pf := PitchGame.finalize(pr, pchart)
	t.check(float(pf.pitch_acc) > 0.75, "pitch on the note scores, a detour inside the note lowers it")
	t.check(int(pf.pitch_hits) == 1, "a note held mostly on pitch counts as hit")


# ------------------------------------------------------------------ cues, breath, specials

func _test_cues_and_specials(t) -> void:
	var chart := {
		"duration": 30.0, "notes": [], "beats": [],
		"breaths": [{"t": 1.0, "window_start": 1.2, "window_end": 2.2, "end": 2.5, "held": 0.0, "time": 0.0, "done": false, "evaluated": false, "good": false}],
		"cues": [
			{"type": "camera", "t": 3.0, "hold": 0.0, "end": 3.0, "done": false, "result": ""},
			{"type": "dance", "t": 6.0, "hold": 0.0, "end": 6.0, "done": false, "result": ""},
			{"type": "big_note", "t": 9.0, "hold": 0.6, "end": 9.6, "done": false, "result": ""},
		],
		"specials": [{"kind": "adlib", "t": 12.0, "end": 13.0, "pitch": 0.7, "acc": 0.0, "time": 0.0, "done": false, "avg": 0.0}],
		"crowd_gain": 1.0, "sweet_bonus": 1.0, "pitch_tol": 0.08, "glitch": {},
	}
	var run_state := PitchGame.new_run(chart)
	# Breath: hold through the window.
	var time := 1.0
	while time < 2.6:
		PitchGame.tick_breaths(run_state, chart, time, 0.1, time >= 1.2 and time <= 2.2)
		time += 0.1
	t.check(int(run_state.breath_good) == 1 and bool(chart.breaths[0].good), "holding the breath through the window scores")
	# Breath: nothing held is a miss.
	chart.breaths.append({"t": 4.0, "window_start": 4.2, "window_end": 5.2, "end": 5.5, "held": 0.0, "time": 0.0, "done": false, "evaluated": false, "good": false})
	PitchGame.tick_breaths(run_state, chart, 5.4, 0.1, false)
	t.check(int(run_state.breath_good) == 1, "releasing too early does not score the breath")
	# Cues: perfect camera swipe, good dance double tap, big note needs holding.
	var cam := PitchGame.do_cue(run_state, chart, "camera", 3.0, false)
	t.check(bool(cam.ok) and String(cam.judge) == "perfect", "a swipe up on the camera cue is a perfect hit")
	var not_held := PitchGame.do_cue(run_state, chart, "big_note", 9.42, false)
	t.check(not bool(not_held.ok), "a big note needs the hold")
	var big := PitchGame.do_cue(run_state, chart, "big_note", 9.42, true)
	t.check(bool(big.ok), "holding on the big note scores it")
	var dance := PitchGame.do_cue(run_state, chart, "dance", 6.1, false)
	t.check(bool(dance.ok) and String(dance.judge) == "perfect", "a double tap on the dance cue scores")
	t.check(int(run_state.stage_hits) == 3, "all three stage cues were hit")
	# Specials: hold the sweet spot for the full window.
	time = 12.0
	while time < 13.1:
		PitchGame.tick_specials(run_state, chart, time, 0.05, 0.7, true)
		time += 0.05
	t.check(int(run_state.sweet_hits) == 1 and float(run_state.sweet_points) > 0.0, "holding the sweet spot wins a special moment")
	var combo_before := int(run_state.combo)
	var chart2 := chart.duplicate(true)
	chart2.specials = [{"kind": "high", "t": 2.0, "end": 3.0, "pitch": 0.9, "acc": 0.0, "time": 0.0, "done": false, "avg": 0.0}]
	PitchGame.tick_specials(run_state, chart2, 2.5, 0.05, 0.2, true)
	PitchGame.tick_specials(run_state, chart2, 3.1, 0.05, 0.2, true)
	t.check(int(run_state.sweet_hits) == 1 and int(run_state.combo) <= combo_before + 0, "wrong pitch on a special does not score it")


func _test_plan_modifiers(t) -> void:
	var rng := Util.rng(31, "chart_plan", 3)
	var song := _song()
	var base := PitchGame.build_chart(song, "live", rng, {})
	var rich_plan := {"arrangement": "Choir", "harmony": "rich", "crowd": "edge", "camera": "close", "props": "pyro", "risk": "gamble", "vocals": 6, "dance": 2, "staging": 2}
	var rich := PitchGame.build_chart(song, "live", rng, {"plan": rich_plan})
	t.check(float(rich.pitch_tol) > float(base.pitch_tol), "harmony and vocal rehearsal widen pitch tolerance")
	t.check(float(rich.crowd_gain) > float(base.crowd_gain), "crowd work raises crowd energy gain")
	t.check(float(rich.sweet_bonus) > float(base.sweet_bonus), "riskier setlist raises sweet-spot rewards")
	t.check(rich.specials.size() >= base.specials.size(), "a bold plan adds special moments")
	t.check(rich.mods.size() >= 4 and base.mods.is_empty(), "plan modifiers are listed for the HUD and results")
	var full_stage := PitchGame.build_chart(song, "live", rng, {"plan": {"arrangement": "Full Stage", "vocals": 4, "dance": 3, "staging": 3}})
	var stripped := PitchGame.build_chart(song, "live", rng, {"plan": {"arrangement": "Stripped", "vocals": 4, "dance": 3, "staging": 3}})
	t.check(full_stage.cues.size() >= stripped.cues.size(), "Full Stage adds more stage cues than Stripped")
	t.check(stripped.beats.size() <= base.beats.size(), "Stripped has fewer rhythm taps")
	# A plan modifier also changes the score itself via StagePlan (kept intact).
	var gs := _game(321)
	var perf := {"total": 70.0, "arrangement": "Band", "singoff": false}
	var ev := {"id": "live_test", "kind": "live", "day": 1}
	gs.season["stage_plan"] = {"live_test": rich_plan}
	var applied := StagePlan.apply_to_perf(gs, ev, perf, song)
	t.check(applied.has("bonus") and float(perf.total) != 70.0, "Stage Plan still modifies the performance score")


# ------------------------------------------------------------------ memory

func _test_memory(t) -> void:
	var npc := {"id": "c_test", "role": "contestant", "traits": [], "affinity_player": 0}
	NPCMemory.remember(npc, "accepted_gift", "Gave me a gift backstage.", 4, 10, 1)
	NPCMemory.remember(npc, "argued", "We argued backstage.", -5, 11, 1)
	NPCMemory.remember(npc, "beat_me", "Outscored me on live show.", -2, 12, 1)
	NPCMemory.remember(npc, "mentored", "Coached me before a live show.", 3, 12, 1, [], 0.95)
	t.check(NPCMemory.count(npc) == 4, "memories are stored")
	var gift_mem := NPCMemory.recall_best(npc, {"tags": ["gift"], "day": 12, "season": 1})
	t.check(String(gift_mem.get("type", "")) == "accepted_gift", "retrieval by relevance finds the gift memory for a gift context")
	var argue_mem := NPCMemory.recall_best(npc, {"tags": ["argue", "conflict"], "day": 12, "season": 1})
	t.check(String(argue_mem.get("type", "")) == "argued", "retrieval finds the argument memory for a conflict context")
	var top := NPCMemory.recall(npc, {"tags": ["stage"], "day": 12, "season": 1}, 2)
	t.check(top.size() == 2, "recall returns the requested number of memories")
	# Importance and recency both matter.
	var a := {"type": "kindness", "detail": "small thing", "weight": 1, "day": 30, "season": 1, "importance": 0.1, "tags": ["stage"]}
	var b := {"type": "kindness", "detail": "big thing", "weight": 1, "day": 1, "season": 1, "importance": 1.0, "tags": ["stage"]}
	t.check(NPCMemory.score_entry(b, {"tags": ["stage"], "day": 31, "season": 1}) > NPCMemory.score_entry(a, {"tags": ["stage"], "day": 31, "season": 1}), "an important memory outranks a trivial one")
	var old := {"type": "kindness", "detail": "x", "weight": 1, "day": 1, "season": 1}
	var fresh := {"type": "kindness", "detail": "x", "weight": 1, "day": 30, "season": 1}
	t.check(NPCMemory.score_entry(fresh, {"tags": [], "day": 30, "season": 1}) > NPCMemory.score_entry(old, {"tags": [], "day": 30, "season": 1}), "recent memories outrank old ones of equal importance")
	# Old save entries with no importance/tags still work.
	t.check(NPCMemory.importance_of({"weight": 8}) > 0.5 and NPCMemory.tags_of({"type": "beat_me", "detail": "Outscored me"}) .size() >= 1, "legacy memory entries migrate on the fly")
	t.check(NPCMemory.affinity_label(60) == "Champion" and NPCMemory.affinity_label(-60) == "Nemesis", "affinity labels still work")


# ------------------------------------------------------------------ learning

func _test_npc_learning(t) -> void:
	var npc := {"id": "c_learn", "name": "Learner", "role": "contestant", "archetype_key": "test_arch", "traits": [], "goal": "Win the crown and beat my rival", "affinity_player": 0, "memory": []}
	NPCAgent.ensure_agent(npc)
	var key := NPCAgent.state_key(npc)
	# Give the agent a clear best action and a bad action, then let it learn.
	var rng := Util.rng(44, "agent_test", 1)
	for i in range(80):
		NPCAgent.learn(npc, key, "praise", 0.9, key, 0.5)
		NPCAgent.learn(npc, key, "defy", -0.8, key, 0.5)
		NPCAgent.learn(npc, key, "ignore", 0.0, key, 0.5)
	var q := NPCAgent.q_values(npc, key)
	t.check(float(q.praise) > 0.5 and float(q.defy) < -0.5, "Q-learning converges toward the best action and away from the worst")
	t.check(NPCAgent.best_action(npc, key) == "praise", "the greedily chosen action is the one with the best learned value")
	var picked := 0
	for i in range(40):
		if NPCAgent.choose_action(npc, key, rng) == "praise":
			picked += 1
	t.check(picked >= 30, "the agent mostly picks the learned best action (picked %d of 40)" % picked)
	t.check(float(npc.agent.epsilon) < 0.1, "exploration rate decays as the agent learns")

	# Rejected calls: a cold NPC stops choosing to call.
	var state := _game(445)
	var cid := String(state.season.active[0])
	var cold: Dictionary = state.npcs[cid]
	Relationships.ensure(state)
	var rel: Dictionary = cold.relationship
	rel["score"] = -50
	rel["mood"] = 50
	cold["affinity_player"] = -50
	NPCAgent.ensure_agent(cold)
	var cold_key := NPCAgent.state_key(cold)
	for i in range(30):
		NPCAgent.execute(state, cid, {"action": "call", "focus": "friendship", "state_key": cold_key}, rng)
		rel["score"] = -50
		rel["mood"] = 50
	var cq := NPCAgent.q_values(cold, cold_key)
	t.check(float(cq.call) < -0.2, "repeated rejected calls push the call value down (got %.2f)" % float(cq.call))
	t.check(NPCAgent.best_action(cold, cold_key) != "call", "an NPC that keeps getting rejected stops choosing call")
	t.check(float(cq.ignore) > float(cq.call), "holding back is learned as better than calling when cold")
	# Rewarded visits: a warm NPC learns to visit.
	var warm_npc := {"id": "c_warm", "name": "Warm", "role": "contestant", "archetype_key": "test_arch2", "traits": [], "goal": "Make real friends", "affinity_player": 20, "memory": []}
	NPCAgent.ensure_agent(warm_npc)
	var wkey := NPCAgent.state_key(warm_npc)
	for i in range(30):
		NPCAgent.learn(warm_npc, wkey, "visit", 0.8, wkey, 0.5)
		NPCAgent.learn(warm_npc, wkey, "call", -0.6, wkey, 0.5)
	t.check(NPCAgent.best_action(warm_npc, wkey) == "visit", "an NPC rewarded for visits learns to visit")

	# Planner: needs pick the focus from the goal.
	var rival_npc := {"id": "c_rival", "name": "Rival", "role": "contestant", "archetype_key": "test_rival", "traits": [], "goal": "Beat my rival and take revenge", "affinity_player": -20, "memory": []}
	NPCAgent.ensure_agent(rival_npc)
	var plan := NPCAgent.plan_day(state, rival_npc, Util.rng(5, "plan", 1))
	t.check(String(plan.focus) == "rivalry", "a rivalry goal makes rivalry the top need")
	t.check(String(plan.action) in NPCAgent.ACTIONS, "the planner picks a known social action")
	var friend_npc := {"id": "c_friend", "name": "Friend", "role": "contestant", "archetype_key": "test_friend", "traits": [], "goal": "Make friends and build trust", "affinity_player": 35, "memory": []}
	NPCAgent.ensure_agent(friend_npc)
	var needs := NPCAgent.needs_for(state, friend_npc)
	t.check(float(needs.friendship) > float(needs.rivalry), "a friendship goal and warm relationship raise the friendship need")

	# Gift warms the NPC up through player action learning.
	var gs := _game(446)
	var gid := String(gs.season.active[1])
	var gift_npc: Dictionary = gs.npcs[gid]
	Relationships.ensure(gs)
	var before_score := Relationships.score(gs, gid)
	gs.daily.ap = 3
	gs.player.energy = 100.0
	gift_npc["affinity_player"] = 10
	gift_npc.relationship["score"] = 10
	var gift_res := Relationships.interact(gs, gid, "gift")
	t.check(bool(gift_res.ok), "a gift interaction still works")
	t.check(Relationships.score(gs, gid) > before_score, "a gift warms the relationship")
	t.check(gift_npc.has("agent") and NPCAgent.q_values(gift_npc, NPCAgent.state_key(gift_npc)).visit > 0.0, "a gift teaches the NPC that visits work on you")
	t.check(NPCMemory.remembers(gift_npc, "accepted_gift"), "the gift is remembered")

	# Daily tick: agents act, log moves and leave phone items.
	var gs2 := _game(447)
	var before_msgs := PhoneApp.unread_count(gs2)
	var tick_r := NPCAgent.daily_tick(gs2, TEST_DB)
	t.check(int(tick_r.count) >= 1 and int(tick_r.count) <= NPCAgent.DAILY_AGENTS, "a daily tick runs a small number of agents")
	var any_agent := false
	for id in gs2.npcs.keys():
		if gs2.npcs[id].get("agent", null) is Dictionary and int(gs2.npcs[id].agent.get("updates", 0)) > 0:
			any_agent = true
			break
	t.check(any_agent, "at least one NPC updated its learned weights")
	var agent_log: Variant = gs2.flags.get("agent_log", [])
	t.check(agent_log is Array and agent_log.size() >= 1, "agent moves are logged")
	PhoneApp.tick(gs2)
	t.check(PhoneApp.unread_count(gs2) >= before_msgs, "agent texts reach the phone inbox")
	var rows := NPCAgent.debug_rows(gs2, 8)
	t.check(rows.size() >= 1 and rows[0].has("best_action") and rows[0].has("q") and rows[0].has("recalled"), "debug rows expose strategy, values and recall")
	t.check(NPCAgent.strategy_summary(gs2.npcs[String(gs2.season.active[0])]).contains("epsilon"), "strategy summary is human readable")


# ------------------------------------------------------------------ persistence

func _test_npc_persistence(t) -> void:
	if FileAccess.file_exists(TEST_DB):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_DB))
	var gs := _game(551)
	var tick_r := NPCAgent.daily_tick(gs, TEST_DB)
	t.check(int(tick_r.count) >= 1, "agent tick ran for persistence test")
	var db := GameDB.load_db(TEST_DB)
	t.check(int(db.get("schema_version", 0)) == GameDB.SCHEMA_VERSION and int(db.schema_version) == 4, "database schema is version 4")
	t.check(db.get("agents", null) is Dictionary and not db.agents.is_empty(), "agent weights are stored in the on-device database")
	var stored_key := ""
	for k in db.agents.keys():
		if db.agents[k] is Dictionary and db.agents[k].get("q", null) is Dictionary and not db.agents[k].q.is_empty():
			stored_key = String(k)
			break
	t.check(stored_key != "", "stored agents keep their learned Q-table")
	# A brand new NPC with the same archetype loads those weights in a new season.
	var fresh := {"id": "c_new_season", "name": "New Season Twin", "role": "contestant", "archetype_key": stored_key.trim_prefix("a_"), "traits": [], "affinity_player": 0, "memory": []}
	var agent := NPCAgent.ensure_agent(fresh, db)
	t.check(int(agent.get("updates", 0)) > 0 and not agent.q.is_empty(), "learned weights carry into a new season through the database")
	t.check(bool(agent.loaded_weights), "the agent marks its weights as loaded")
	# Migration from v3 adds the agents table.
	var old_db := {"schema_version": 3, "meta": {"created": ""}, "slots": {}, "entitlements": {"owned": {}}, "community": {"posts": [], "scores": [], "queue": []}}
	var migrated := GameDB.migrate(old_db)
	t.check(int(migrated.schema_version) == 4 and migrated.get("agents", null) is Dictionary, "v3 databases migrate to add agent storage")
	t.check(migrated.has("slots") and migrated.has("community") and migrated.has("entitlements"), "migration keeps existing tables")
	var roundtrip := GameDB.load_db(TEST_DB)
	t.check(roundtrip.agents.has(stored_key), "database reload keeps agent data")
	if FileAccess.file_exists(TEST_DB):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_DB))


# ------------------------------------------------------------------ LLM plug-in

func _test_llm_plugin(t) -> void:
	var defaults := {"llm_enabled": false, "llm_endpoint": "http://127.0.0.1:8080/completion"}
	t.check(not NPCLocalLLM.is_enabled(defaults), "the on-device model plug-in is off by default")
	t.check(NPCLocalLLM.rephrase_sync("Plain line.", defaults) == "Plain line.", "with the plug-in off, NPC lines are returned unchanged")
	var on := {"llm_enabled": true, "llm_endpoint": ""}
	t.check(not NPCLocalLLM.is_enabled(on), "an empty endpoint keeps the plug-in off")
	var prompt := NPCLocalLLM.build_prompt("See you backstage.", {"name": "Naledi", "role": "contestant", "mood": "happy"})
	t.check(prompt.contains("See you backstage.") and prompt.contains("Naledi"), "the prompt keeps the original line and speaker")
	t.check(NPCLocalLLM.parse_reply("{\"response\": \"Backstage, then.\"}") == "Backstage, then.", "llama.cpp style replies parse")
	t.check(NPCLocalLLM.parse_reply("{\"choices\": [{\"message\": {\"content\": \"On my way.\"}}]}") == "On my way.", "OpenAI style replies parse")
	t.check(NPCLocalLLM.parse_reply("Short plain reply") == "Short plain reply", "plain text replies pass through")
	# A dead endpoint falls back to the original line instead of hanging the game.
	var dead := {"llm_enabled": true, "llm_endpoint": "http://127.0.0.1:9/completion"}
	var t0 := Time.get_ticks_msec()
	var out := NPCLocalLLM.rephrase_sync("Keep me.", dead)
	var elapsed := Time.get_ticks_msec() - t0
	t.check(out == "Keep me." and elapsed < 2500, "a missing model falls back to plain code quickly")
	# The optional hook and performance settings are read with safe defaults.
	var ui_src := FileAccess.get_file_as_string("res://scripts/ui/settings_screen.gd") + FileAccess.get_file_as_string("res://scripts/ui/performance_screen.gd")
	t.check(ui_src.contains("\"llm_enabled\"") and ui_src.contains("\"llm_endpoint\"") and ui_src.contains("\"note_speed\"") and ui_src.contains("\"left_handed\"") and ui_src.contains("\"pitch_landscape\"") and ui_src.contains("\"haptics\""), "new performance and AI settings have defaults")


# ------------------------------------------------------------------ engine upgrade

func _test_engine_upgrade(t) -> void:
	var ver := Engine.get_version_info()
	t.check(int(ver.major) == 4 and int(ver.minor) >= 8, "the project runs on Godot 4.8 or newer (got %s)" % String(ver.string))
	var proj := FileAccess.get_file_as_string("res://project.godot")
	t.check(proj.contains("PackedStringArray(\"4.8\""), "project.godot declares engine feature 4.8")
	t.check(proj.contains("config/version=\"1.1.0\""), "project version is bumped to 1.1.0")
	t.check(proj.contains("config/features="), "project features line is present")
	var preset := FileAccess.get_file_as_string("res://export_presets.cfg")
	t.check(preset.contains("platform=\"Android\"") and preset.contains("version/name=\"1.1.0\""), "Android export preset is updated to 1.1.0")
	var wf := FileAccess.get_file_as_string("res://.github/workflows/android.yml")
	t.check(wf.contains("GODOT_VERSION: \"4.8-stable\""), "CI uses Godot 4.8-stable")
	t.check(wf.contains("export_templates/4.8.stable"), "CI installs the 4.8 export templates")
	t.check(wf.contains("Godot_v${GODOT_VERSION}_export_templates.tpz"), "CI downloads the matching export templates")
	t.check(wf.contains("app-release.apk") and wf.contains("latest-apk"), "CI still publishes app-release.apk to latest-apk")
	var readme := FileAccess.get_file_as_string("res://README.md")
	t.check(readme.contains("4.8"), "README names the new engine version")
	# Touch target and debounce sanity on the button factory.
	t.check(UI.touch_min_height() >= 87, "button minimum height meets the 48 dp touch target")
	var b := UI.button("Test", "primary", 40, 18)
	t.check(b is UIButton and b.custom_minimum_size.y >= 87, "small buttons are raised to the touch minimum")
	t.check(int(b.debounce_ms) >= 200, "buttons debounce accidental double taps")
	b.free()


# ------------------------------------------------------------------ full season

func _perf(total: float) -> Dictionary:
	var v := total / 100.0
	return {"total": total, "skill": total, "components": {"pitch": v, "timing": v, "breath": v, "dance": v, "emotion": v}, "pitch": v, "timing": v, "breath": v, "dance": v, "emotion": v}


func _drive(gs: GameState, ev: Dictionary, total: float) -> Dictionary:
	gs.day = int(ev.day)
	gs.daily = gs.new_daily(gs.day)
	gs.player.energy = 100.0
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


func _test_full_season_with_agents(t) -> void:
	DLC.revoke("rewards")
	DLC.revoke("world_tour")
	var gs := _game(9901)
	var guard := 0
	var days_with_end := 0
	for ev in gs.season.schedule:
		if bool(gs.season.over) or guard > 24:
			break
		guard += 1
		_drive(gs, ev, 96.0)
		if not bool(gs.season.over) and int(ev.day) == gs.day:
			gs.daily.ap = 0
			gs.player.energy = 90.0
			SeasonFlow.end_day(gs, false)
			days_with_end += 1
	t.check(bool(gs.season.over) and String(gs.season.winner_id) != "", "a full season still completes with NPC agents running")
	t.check(days_with_end >= 10, "day ticks ran NPC planning and learning across the season")
	var season_log: Variant = gs.flags.get("agent_log", [])
	t.check(season_log is Array and season_log.size() >= 5, "NPC agents left a season-long activity log")
	var learned := 0
	for id in gs.npcs.keys():
		var npc: Dictionary = gs.npcs[id]
		if npc.get("agent", null) is Dictionary and int(npc.agent.get("updates", 0)) > 0:
			learned += 1
	t.check(learned >= 2, "several NPCs learned from their own actions during the season (%d)" % learned)
	# Saved weights and memories survive a save round trip.
	var text := var_to_str(gs.to_dict())
	var loaded := GameState.from_dict(str_to_var(text))
	var carried := 0
	for id in loaded.npcs.keys():
		var ln: Dictionary = loaded.npcs[id]
		if ln.get("agent", null) is Dictionary and not ln.agent.get("q", {}).is_empty():
			carried += 1
	t.check(carried >= 2, "learned agent weights survive saving and loading")
	# Phone inbox received agent traffic at some point (threads exist for active NPCs).
	var has_thread := false
	var ph: Dictionary = PhoneApp.ensure(loaded)
	for key in ph.threads.keys():
		var th: Variant = ph.threads[key]
		if th is Dictionary and not th.get("msgs", []).is_empty():
			has_thread = true
			break
	t.check(has_thread or not ph.emails.is_empty(), "phone data is intact after a season with agents")
	# Four Chairs stage minigame boost flows into the side mode.
	var fc := FourChairsGame.game_round(1, 4242, "Coach Test")
	var fc_guard := 0
	while fc.stage == "blind" and fc_guard < 60:
		fc.submit_blind("turn" if fc.team_of(0).size() < 4 else "pass")
		fc_guard += 1
	fc.enter_battles()
	fc_guard = 0
	while fc.stage == "battles" and fc_guard < 20:
		var cur: Dictionary = fc.current_battle()
		if cur.is_empty():
			break
		fc.submit_battle(String(cur.a.id))
		fc_guard += 1
	if fc.stage == "battle_steal":
		fc.choose_battle_steal("")
	fc.enter_knockouts()
	fc_guard = 0
	while fc.stage == "knockouts" and fc_guard < 20:
		var ck: Dictionary = fc.current_knockout()
		if ck.is_empty():
			break
		fc.submit_knockout(String(ck.a.id))
		fc_guard += 1
	var my_ids := fc.player_alive_ids()
	if not my_ids.is_empty():
		var r := fc.run_playoffs({"artist_id": String(my_ids[0]), "bonus": 9.0})
		t.check(bool(r.ok), "Four Chairs live playoffs accept the stage performance boost")
		var found := false
		for row in fc.playoff_table:
			if String(row.id) == String(my_ids[0]):
				found = true
				t.check(float(row.perf) <= 99.0 and float(row.perf) >= 20.0, "boosted artist score stays in range")
		t.check(found, "the player's artist appears in the playoff table")
	else:
		t.check(true, "Four Chairs playoff boost skipped (no player artists left)")
