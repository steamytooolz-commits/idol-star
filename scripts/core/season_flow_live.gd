class_name SeasonFlowLive
extends RefCounted
## Live-night and adjudication calculations for the season engine.

static func npc_performance(npc: Dictionary, event: Dictionary, song: Dictionary, rng: RandomNumberGenerator) -> float:
	var st: Dictionary = npc.get("stats", {})
	var weighted := 0.36 * float(st.get("vocal", 55)) + 0.20 * float(st.get("breath", 55)) + 0.14 * float(st.get("dance", 55)) + 0.16 * float(st.get("charisma", 55)) + 0.14 * float(st.get("nerve", 55))
	var raw := 48.0 + 0.50 * weighted + rng.randf_range(-9.0, 9.0)
	if song.genre == npc.get("genre", ""):
		raw += 4.0
	if song.genre in SeasonFlow.theme_genres(String(event.get("theme", ""))):
		raw += 1.5
	if event.kind in ["live", "finale_theme"]:
		raw += 2.0
	elif event.kind == "finale":
		raw += 3.5
	return clampf(raw, 20.0, 98.0)


static func _fake_perf(total: float, rng: RandomNumberGenerator) -> Dictionary:
	var base := clampf(total / 100.0, 0.2, 0.98)
	var comps := {}
	for k in ["pitch", "timing", "breath", "dance", "emotion"]:
		comps[k] = clampf(base + rng.randf_range(-0.10, 0.08), 0.15, 1.0)
	return {"total": total, "components": comps, "pitch": comps.pitch, "timing": comps.timing, "breath": comps.breath, "dance": comps.dance, "emotion": comps.emotion}


static func eval_player_panel(state: GameState, panel_ids: Array, perf: Dictionary, song: Dictionary, ctx: Dictionary = {}) -> Array:
	var out: Array = []
	var c = ctx.duplicate(true)
	c["contestant_id"] = "player"
	for pid in panel_ids:
		if not state.npcs.has(pid):
			continue
		var judge: Dictionary = state.npcs[pid]
		var ev := PerformanceLogic.judge_eval(judge, perf, state.player, song, c)
		out.append({"judge_id": pid, "name": judge.name, "role": judge.role, "archetype": judge.archetype, "score": ev.score, "round_score": ev.round_score, "yes": ev.yes, "critique": PerformanceLogic.critique(judge, perf, song, state.player, c)})
	return out


static func panel_average_10(evals: Array) -> float:
	if evals.is_empty():
		return 0.0
	var total := 0.0
	for e in evals:
		total += float(e.score)
	return (total / float(evals.size())) / 10.0


static func panel_average_100(evals: Array) -> float:
	if evals.is_empty():
		return 0.0
	var total := 0.0
	for e in evals:
		total += float(e.score)
	return total / float(evals.size())


static func _npc_judge_100(state: GameState, npc: Dictionary, perf: Dictionary, song: Dictionary, event: Dictionary, rng: RandomNumberGenerator) -> float:
	var ctx := {"contestant_id": npc.id, "stole_song": false}
	var total := 0.0
	var count := 0
	for jid in state.season.judges:
		if not state.npcs.has(jid):
			continue
		var judge: Dictionary = state.npcs[jid]
		var c := ctx.duplicate(true)
		if event.kind in ["live", "finale_theme", "finale", "results"]:
			# small night-to-night mood drift for NPCs keeps live shows unpredictable
			c["contestant_id"] = npc.id
		var ev := PerformanceLogic.judge_eval(judge, perf, npc, song, c)
		total += float(ev.score)
		count += 1
	return (total / float(maxi(1, count)))


static func _fan_gain(base: int, score: float) -> int:
	var ratio := clampf(score / 100.0, 0.0, 1.1)
	return int(float(base) * ratio * ratio)


static func _make_swing(rng: RandomNumberGenerator, entrants: Array) -> Dictionary:
	var swing := {}
	for e in entrants:
		for rk in WorldData.REGION_KEYS:
			swing["%s:%s" % [rk, e.id]] = 1.0 + rng.randf_range(-0.12, 0.12)
	return swing


static func _build_entrants(state: GameState, perf_map: Dictionary, songs: Dictionary) -> Array:
	var out: Array = []
	for id in perf_map.keys():
		var sid := String(songs.get(id, ""))
		var genre := String(SongLibrary.get_song(sid).genre) if sid != "" else "Pop"
		if id == "player":
			out.append(Voting.entrant("player", state.player.region, genre, float(state.player.fans), float(perf_map[id]), float(state.player.likeability), float(state.player.scandal_heat), float(state.player.reputation)))
		elif state.npcs.has(id):
			var npc: Dictionary = state.npcs[id]
			out.append(Voting.entrant(id, npc.region, genre, float(npc.fans), float(perf_map[id]), float(npc.likeability), float(npc.get("scandal_heat", 0)), float(npc.reputation)))
	return out


static func _steal_check(state: GameState, event: Dictionary, song_id: String) -> void:
	var active: Array = state.season.active
	for cid in active:
		if SeasonFlow.planned_song(state, event.id, cid) == song_id and state.npcs.has(cid):
			var npc: Dictionary = state.npcs[cid]
			if NPCMemory.last(npc, "stole_my_song").get("season", 0) == int(state.season.number) and NPCMemory.last(npc, "stole_my_song").get("event", "") == event.id:
				continue
			NPCMemory.record(state, cid, "stole_my_song", "You took '%s' for %s after I had already rehearsed it." % [SongLibrary.get_song(song_id).title, event.title], -9)
			var last_mem: Dictionary = NPCMemory.last(npc, "stole_my_song")
			last_mem["event"] = event.id
			state.add_headline(StoryData.HEADLINE_TEMPLATES["stolen_song"].format({"a": npc.name, "song": SongLibrary.get_song(song_id).title}), "drama")
			if String(state.player.get("rival_id", "")) == "":
				state.player["rival_id"] = cid
			break


static func advance_by_judges(state: GameState, event: Dictionary, player_perf: Dictionary, song: Dictionary, song_id: String = "") -> Dictionary:
	var season: Dictionary = state.season
	var target_total := SeasonFlow.field_target_after(season.schedule, event.id)
	var active := state.active_npcs()
	var rng := Util.rng(state.seed_value, "judges_" + String(event.id), int(season.number) * 1000 + int(state.day))
	var c := {"contestant_id": "player", "stole_song": false}
	var evals := eval_player_panel(state, season.judges, player_perf, song, c)
	var player_j100 := panel_average_100(evals)
	var entries: Array = []
	for npc in active:
		var sid := SeasonFlow.planned_song(state, event.id, npc.id)
		var s := SongLibrary.get_song(sid)
		var np := npc_performance(npc, event, s, rng)
		var fake := _fake_perf(np, rng)
		var j100 := _npc_judge_100(state, npc, fake, s, event, rng)
		entries.append({"id": npc.id, "name": npc.name, "is_player": false, "score": j100, "perf": np, "fans": int(npc.fans)})
	entries.append({"id": "player", "name": state.player.name, "is_player": true, "score": player_j100, "perf": float(player_perf.total), "fans": int(state.player.fans)})
	entries.sort_custom(func(a, b):
		if absf(float(a.score) - float(b.score)) < 0.0001:
			return int(a.fans) > int(b.fans)
		return float(a.score) > float(b.score))
	var top_ids: Array = []
	for i in range(mini(target_total, entries.size())):
		top_ids.append(entries[i].id)
	var player_survived := "player" in top_ids
	var player_rank := 1
	for i in range(entries.size()):
		if entries[i].id == "player":
			player_rank = i + 1
	var base := int(SeasonFlow.FAN_BASE.get(event.kind, 400))
	# fan growth for all performers
	state.add_fans(_fan_gain(base, float(player_perf.total)))
	for npc in active:
		var e_score := 65.0
		for e in entries:
			if e.id == npc.id:
				e_score = float(e.perf)
				break
		npc["fans"] = maxi(0, int(npc.fans) + _fan_gain(base, e_score))
	var eliminated: Array = []
	for e in entries:
		if e.is_player:
			continue
		if not (e.id in top_ids):
			_eliminate(state, String(e.id), event, "judges_cut")
			eliminated.append({"id": e.id, "name": e.name})
	if not player_survived:
		_eliminate(state, "player", event, "judges_cut")
	if player_survived:
		var beat_candidates: Array = []
		for e in entries:
			if not e.is_player and e.id in season.active and float(e.score) < player_j100:
				beat_candidates.append(e)
		beat_candidates.sort_custom(func(a, b): return int(a.fans) > int(b.fans))
		for k in range(mini(2, beat_candidates.size())):
			NPCMemory.record(state, String(beat_candidates[k].id), "beat_me", "Outscored me on %s." % String(event.title), -2)
	var table: Array = []
	for i in range(entries.size()):
		var e: Dictionary = entries[i]
		table.append({"id": e.id, "name": e.name, "is_player": e.is_player, "score": float(e.score), "perf": float(e.perf), "rank": i + 1, "advanced": e.id in top_ids, "eliminated": not (e.id in top_ids)})
	state.season.player_scores[event.id] = float(player_perf.total)
	state.season.player_judge_avgs[event.id] = player_j100 / 10.0
	state.player.events_done = int(state.player.events_done) + 1
	var was_record := state.record_score(float(player_perf.total), song.title)
	if was_record:
		state.add_headline(StoryData.HEADLINE_TEMPLATES["record"].format({"a": state.player.name, "score": int(round(float(player_perf.total))), "song": song.title}), "record")
	var result := {
		"kind": "judges_cut", "event_id": event.id, "title": event.title, "target_total": target_total,
		"player_survived": player_survived, "player_out": not player_survived, "player_rank": player_rank,
		"judge_evals": evals, "player_judge_100": player_j100, "player_judge_10": player_j100 / 10.0,
		"player_perf": player_perf, "table": table, "eliminated": eliminated, "field_after": target_total,
		"performance": float(player_perf.total),
	}
	state.season.last_result = result
	return result


static func resolve_audition(state: GameState, event: Dictionary, player_perf: Dictionary, song: Dictionary, song_id: String, producer_round: bool = true) -> Dictionary:
	var season: Dictionary = state.season
	if song_id != "":
		_steal_check(state, event, song_id)
	var panel_ids: Array = season.producers if producer_round else season.judges
	var yes_needed := 2 if producer_round else 3
	var evals := eval_player_panel(state, panel_ids, player_perf, song, {"contestant_id": "player"})
	var yes_count := 0
	for e in evals:
		if bool(e.yes):
			yes_count += 1
	var passed := yes_count >= yes_needed
	var base := int(SeasonFlow.FAN_BASE.get(event.kind, 350))
	state.add_fans(_fan_gain(base, float(player_perf.total)))
	season.player_scores[event.id] = float(player_perf.total)
	season.player_judge_avgs[event.id] = panel_average_10(evals)
	state.player.events_done = int(state.player.events_done) + 1
	if state.record_score(float(player_perf.total), song.title):
		state.add_headline(StoryData.HEADLINE_TEMPLATES["record"].format({"a": state.player.name, "score": int(round(float(player_perf.total))), "song": song.title}), "record")
	var cut: Array = []
	if not passed:
		_eliminate(state, "player", event, "audition")
	elif not producer_round:
		cut = _cut_npcs_to_target(state, event, true)
	var result := {
		"kind": "audition", "event_id": event.id, "title": event.title, "producer_round": producer_round,
		"passed": passed, "golden_ticket": passed, "player_out": not passed, "yes_count": yes_count, "yes_needed": yes_needed,
		"judge_evals": evals, "player_perf": player_perf, "player_judge_10": panel_average_10(evals), "cut": cut,
	}
	season.last_result = result
	return result


static func _cut_npcs_to_target(state: GameState, event: Dictionary, player_alive: bool) -> Array:
	var season: Dictionary = state.season
	var target_total := SeasonFlow.field_target_after(season.schedule, event.id)
	var target_npcs := target_total - (1 if player_alive else 0)
	var active := state.active_npcs()
	var cut_count := active.size() - target_npcs
	if cut_count <= 0:
		return []
	var rng := Util.rng(state.seed_value, "audition_cut_" + String(event.id), int(season.number) * 1000 + int(state.day))
	var scored: Array = []
	for npc in active:
		var s := SongLibrary.get_song(SeasonFlow.planned_song(state, event.id, npc.id))
		var p := npc_performance(npc, event, s, rng)
		var fake := _fake_perf(p, rng)
		var j100 := _npc_judge_100(state, npc, fake, s, event, rng)
		scored.append({"id": npc.id, "name": npc.name, "score": j100})
	scored.sort_custom(func(a, b):
		if absf(float(a.score) - float(b.score)) < 0.0001:
			return String(a.name) > String(b.name)
		return float(a.score) < float(b.score))
	var cut: Array = []
	for i in range(mini(cut_count, scored.size())):
		_eliminate(state, String(scored[i].id), event, "audition_cut")
		cut.append({"id": scored[i].id, "name": scored[i].name})
	return cut


static func run_live_night(state: GameState, event: Dictionary, player_perf: Dictionary, song: Dictionary, song_id: String) -> Dictionary:
	var season: Dictionary = state.season
	if song_id != "":
		_steal_check(state, event, song_id)
	var rng := Util.rng(state.seed_value, "livenight_" + String(event.id), int(season.number) * 1000 + int(state.day))
	var active := state.active_npcs()
	var ctx := {"contestant_id": "player", "stole_song": NPCMemory.last(_first_npc_by_id(state, state.player.get("rival_id", "")), "stole_my_song").size() > 0}
	var evals := eval_player_panel(state, season.judges, player_perf, song, ctx)
	var player_judge_avg := panel_average_10(evals)
	var perf_map := {"player": float(player_perf.total)}
	var judge_map := {"player": player_judge_avg}
	var songs := {"player": song_id}
	for npc in active:
		var sid := SeasonFlow.planned_song(state, event.id, npc.id)
		var s := SongLibrary.get_song(sid)
		var ps := npc_performance(npc, event, s, rng)
		var fake := _fake_perf(ps, rng)
		var j100 := _npc_judge_100(state, npc, fake, s, event, rng)
		perf_map[npc.id] = ps
		judge_map[npc.id] = j100 / 10.0
		songs[npc.id] = sid
	var base := int(SeasonFlow.FAN_BASE.get(event.kind, 1500))
	state.add_fans(_fan_gain(base, float(player_perf.total)))
	for npc in active:
		npc["fans"] = maxi(0, int(npc.fans) + _fan_gain(base, float(perf_map[npc.id])))
		npc["likeability"] = clampi(int(npc.likeability) + (1 if float(perf_map[npc.id]) >= 75.0 else (-1 if float(perf_map[npc.id]) < 58.0 else 0)), 0, 100)
	var entrants := _build_entrants(state, perf_map, songs)
	var shares := Voting.compute_shares(entrants, {"regional_swing": _make_swing(rng, entrants)})
	var mood := Voting.audience_mood(entrants)
	for id in shares.keys():
		var nm: String = state.player.name if id == "player" else String(state.npcs[id].name)
		state.record_vote_share(float(shares[id]), nm, id)
	var pending := {
		"event_id": event.id, "event_kind": event.kind, "event_title": event.title, "theme": event.theme,
		"perf": perf_map, "judge": judge_map, "songs": songs, "shares": shares, "mood": mood,
		"player_evals": evals, "player_judge_avg": player_judge_avg, "player_song": song_id,
	}
	state.season.pending_vote = pending
	state.season.player_scores[event.id] = float(player_perf.total)
	state.season.player_judge_avgs[event.id] = player_judge_avg
	state.player.events_done = int(state.player.events_done) + 1
	var was_record := state.record_score(float(player_perf.total), song.title)
	if was_record:
		state.add_headline(StoryData.HEADLINE_TEMPLATES["record"].format({"a": state.player.name, "score": int(round(float(player_perf.total))), "song": song.title}), "record")
	return pending


static func _first_npc_by_id(state: GameState, id: String) -> Dictionary:
	if id != "" and state.npcs.has(id):
		return state.npcs[id]
	return {}


static func _judge_pref_for_bottom(state: GameState, preview: Dictionary, bottom: Array) -> Dictionary:
	var pref := {}
	var pending: Dictionary = preview.get("pending", {})
	for id in bottom:
		var val := float(pending.get("judge", {}).get(id, 5.0)) * 3.0 + float(preview.shares.get(id, 0.0)) * 100.0 * 0.4
		for jid in state.season.judges:
			if not state.npcs.has(jid):
				continue
			var judge: Dictionary = state.npcs[jid]
			if id == "player":
				val += clampf(float(judge.get("affinity_player", 0.0)) / 30.0, -2.0, 2.0)
			elif bool(judge.get("favorites", {}).get(id, false)):
				val += 3.0
		pref[id] = val
	return pref


static func prepare_results(state: GameState, event: Dictionary) -> Dictionary:
	var season: Dictionary = state.season
	var pending: Dictionary = season.get("pending_vote", {})
	var preview := {"event_id": event.id, "shares": {}, "bottom": [], "save_available": false, "eliminations": int(event.eliminations), "singoff": {}, "mood": 0.0, "pending": pending, "missing_vote": pending.is_empty()}
	if pending.is_empty():
		# safety fallback: the highest fanbase holds the most votes
		var shares := {}
		var total := float(state.player.fans + 1)
		shares["player"] = float(state.player.fans)
		for cid in season.active:
			shares[cid] = float(state.npcs[cid].fans)
			total += float(state.npcs[cid].fans)
		for id in shares.keys():
			shares[id] = shares[id] / total
		preview.shares = shares
		preview.bottom = EliminationRules.bottom_group(shares, int(event.eliminations), not bool(season.save_used))
		preview.save_available = not bool(season.save_used)
		season.results_preview = preview
		return preview
	var rng := Util.rng(state.seed_value, "results_swing_" + String(event.id), int(season.number) * 1000 + int(state.day))
	var entrants := _build_entrants(state, pending.perf, pending.songs)
	var shares := Voting.compute_shares(entrants, {"regional_swing": _make_swing(rng, entrants)})
	var mood := Voting.audience_mood(entrants)
	var save_avail := not bool(season.save_used)
	var bottom := EliminationRules.bottom_group(shares, int(event.eliminations), save_avail)
	var singoff := {}
	for id in bottom:
		if id == "player":
			continue
		var npc: Dictionary = state.npcs[id]
		var s := SongLibrary.get_song(String(pending.songs.get(id, "")))
		var ps := clampf(float(pending.perf.get(id, 60.0)) + rng.randf_range(-5.0, 5.0) + 2.0, 20.0, 99.0)
		singoff[id] = ps
	preview = {"event_id": event.id, "shares": shares, "bottom": bottom, "save_available": save_avail, "eliminations": int(event.eliminations), "singoff": singoff, "mood": mood, "pending": pending, "missing_vote": false}
	season.results_preview = preview
	return preview


static func finalize_results(state: GameState, event: Dictionary, player_singoff_perf: Dictionary = {}) -> Dictionary:
	var season: Dictionary = state.season
	var preview: Dictionary = season.get("results_preview", {})
	if preview.is_empty() or preview.get("event_id", "") != event.id:
		preview = prepare_results(state, event)
	var pending: Dictionary = preview.get("pending", {})
	var shares: Dictionary = preview.shares
	var bottom: Array = preview.bottom
	var save_avail := bool(preview.save_available)
	var elim_count := int(preview.eliminations)
	var singoff: Dictionary = preview.singoff.duplicate(true)
	var player_in_bottom := "player" in bottom
	if player_in_bottom:
		singoff["player"] = float(player_singoff_perf.get("total", 40.0)) if not player_singoff_perf.is_empty() else 40.0
	var save_target := ""
	if save_avail and not bottom.is_empty():
		save_target = EliminationRules.judge_save_target(bottom, shares, singoff, _judge_pref_for_bottom(state, preview, bottom))
	var res := EliminationRules.resolve(bottom, shares, elim_count, save_target, save_avail)
	var saved: Array = res.saved
	var eliminated: Array = res.eliminated
	if save_avail and not saved.is_empty():
		season.save_used = true
		var saved_id := String(saved[0])
		var saved_name: String = state.player.name if saved_id == "player" else String(state.npcs[saved_id].name)
		state.add_headline(StoryData.HEADLINE_TEMPLATES["save"].format({"a": saved_name}), "save")
		state.add_feed_post("idolstar", "Idol Star", "@idolstar", "The judges use their one save of the season on %s. The arena erupts." % saved_name, "save", 2600, 310)
		if saved_id == "player":
			state.add_fans(300)
			state.add_like(2)
	for id in eliminated:
		_eliminate(state, String(id), event, "results")
	var table: Array = []
	var ordered := Voting.ranked(shares)
	for i in range(ordered.size()):
		var id: String = ordered[i]
		var nm: String = state.player.name if id == "player" else (String(state.npcs[id].name) if state.npcs.has(id) else id)
		table.append({
			"id": id, "name": nm, "is_player": id == "player", "share": float(shares[id]), "rank": i + 1,
			"in_bottom": id in bottom, "saved": id in saved, "eliminated": id in eliminated,
			"judge": float(pending.get("judge", {}).get(id, 0.0)),
		})
	for id in shares.keys():
		var nm2: String = state.player.name if id == "player" else (String(state.npcs[id].name) if state.npcs.has(id) else id)
		state.record_vote_share(float(shares[id]), nm2, id)
	var names_elim: Array = []
	for id in eliminated:
		names_elim.append(state.player.name if id == "player" else String(state.npcs[id].name))
	var result := {
		"kind": "results", "event_id": event.id, "title": event.title, "shares": shares, "mood": float(preview.mood),
		"bottom": bottom, "saved": saved, "eliminated": eliminated, "eliminated_names": names_elim,
		"save_available": save_avail, "save_target": save_target, "save_used": save_avail and not saved.is_empty(),
		"table": table, "player_in_bottom": player_in_bottom, "player_saved": "player" in saved,
		"player_eliminated": "player" in eliminated, "player_judge_evals": pending.get("player_evals", []),
		"player_perf": pending.get("perf", {}).get("player", 0.0), "singoff": singoff,
	}
	if player_in_bottom and not ("player" in eliminated) and not player_singoff_perf.is_empty():
		state.add_fans(int(maxf(0.0, float(player_singoff_perf.get("total", 0.0)) * 3.0)))
	season.last_result = result
	season.pending_vote = {}
	season.results_preview = {}
	return result


static func _eliminate(state: GameState, id: String, event: Dictionary, how: String) -> void:
	var season: Dictionary = state.season
	if id == "player":
		if bool(season.over):
			return
		season.over = true
		season.outcome = "eliminated"
		season.eliminated_event = event.id
		season.eliminated_day = state.day
		season.placement = state.field_total()
		state.player.status = "eliminated"
		state.player["out_event"] = event.title
		state.add_headline("%s is eliminated from Idol Star at %s." % [state.player.name, event.title], "eliminated")
		state.log_career("Cut at %s (Season %d)." % [event.title, int(season.number)])
		return
	if not state.npcs.has(id):
		return
	var npc: Dictionary = state.npcs[id]
	if npc.status == "eliminated":
		return
	npc["status"] = "eliminated"
	npc["eliminated_day"] = state.day
	npc["eliminated_event"] = event.id
	npc["season_out"] = int(season.number)
	var active: Array = season.active
	active.erase(id)
	season["eliminated"].append(id)
	state.add_news(StoryData.HEADLINE_TEMPLATES["eliminated"].format({"a": npc.name}), "eliminated")
	state.add_feed_post(id, npc.name, npc.handle, "That was my chapter on Idol Star. Thank you to everyone who sang with me. The story is not over.", "gratitude", 480 + int(npc.fans / 20), 66)


static func run_finale(state: GameState, event: Dictionary, player_perf: Dictionary, song: Dictionary, song_id: String) -> Dictionary:
	var season: Dictionary = state.season
	_steal_check(state, event, song_id)
	var theme_pending: Dictionary = season.get("pending_vote", {})
	var active := state.active_npcs()
	var rng := Util.rng(state.seed_value, "finale_" + String(event.id), int(season.number) * 1000 + int(state.day))
	var ctx := {"contestant_id": "player", "stole_song": false}
	var evals := eval_player_panel(state, season.judges, player_perf, song, ctx)
	var player_avg := panel_average_10(evals)
	var theme_perf: Dictionary = theme_pending.get("perf", {})
	var theme_judge: Dictionary = theme_pending.get("judge", {})
	var combined_perf := {"player": 0.4 * float(theme_perf.get("player", player_perf.total)) + 0.6 * float(player_perf.total)}
	var combined_judge := {"player": 0.4 * float(theme_judge.get("player", player_avg)) + 0.6 * player_avg}
	var combined_songs := {"player": song_id}
	var npc_details := {}
	for npc in active:
		var sid := SeasonFlow.planned_song(state, event.id, npc.id)
		var s := SongLibrary.get_song(sid)
		var ps := npc_performance(npc, event, s, rng)
		var fake := _fake_perf(ps, rng)
		var j100 := _npc_judge_100(state, npc, fake, s, event, rng)
		combined_perf[npc.id] = 0.4 * float(theme_perf.get(npc.id, ps)) + 0.6 * ps
		combined_judge[npc.id] = 0.4 * float(theme_judge.get(npc.id, j100 / 10.0)) + 0.6 * (j100 / 10.0)
		combined_songs[npc.id] = sid
		npc_details[npc.id] = {"perf": ps, "judge_10": j100 / 10.0, "song": sid}
	state.add_fans(_fan_gain(int(SeasonFlow.FAN_BASE.finale), float(player_perf.total)))
	for npc in active:
		npc["fans"] = maxi(0, int(npc.fans) + _fan_gain(int(SeasonFlow.FAN_BASE.finale), float(npc_details[npc.id].perf)))
	var entrants := _build_entrants(state, combined_perf, combined_songs)
	var shares := Voting.compute_shares(entrants, {"regional_swing": _make_swing(rng, entrants)})
	var mood := Voting.audience_mood(entrants)
	var finals: Array = []
	for id in shares.keys():
		var nm: String = state.player.name if id == "player" else String(state.npcs[id].name)
		finals.append({"id": id, "name": nm, "share": float(shares[id]), "judge": float(combined_judge.get(id, 0.0))})
		state.record_vote_share(float(shares[id]), nm, id)
	finals.sort_custom(func(a, b): return String(a.name) < String(b.name))
	var decision := EliminationRules.choose_winner(finals)
	var winner := String(decision.winner)
	var index_by_id := {}
	for row in decision.table:
		index_by_id[row.id] = float(row.index)
	finals.sort_custom(func(a, b):
		if absf(float(index_by_id[a.id]) - float(index_by_id[b.id])) < 0.000001:
			return float(a.judge) > float(b.judge)
		return float(index_by_id[a.id]) > float(index_by_id[b.id]))
	var table: Array = []
	for i in range(finals.size()):
		var f: Dictionary = finals[i]
		table.append({"id": f.id, "name": f.name, "is_player": f.id == "player", "share": float(f.share), "judge": float(f.judge), "index": float(index_by_id[f.id]), "rank": i + 1, "is_winner": f.id == winner})
	var player_rank := 1
	for i in range(table.size()):
		if bool(table[i].is_player):
			player_rank = i + 1
	season.finalists = []
	for f in finals:
		season.finalists.append(f.id)
	season.winner_id = winner
	season.over = true
	season.archived = false
	state.player["events_done"] = int(state.player.events_done) + 1
	state.season.player_scores[event.id] = float(player_perf.total)
	state.season.player_judge_avgs[event.id] = player_avg
	var was_record := state.record_score(float(player_perf.total), song.title)
	if was_record:
		state.add_headline(StoryData.HEADLINE_TEMPLATES["record"].format({"a": state.player.name, "score": int(round(float(player_perf.total))), "song": song.title}), "record")
	if winner == "player":
		season.outcome = "champion"
		state.player.status = "champion"
		state.player["wins"] = int(state.player.get("wins", 0)) + 1
		state.player["season_titles"].append("Idol Star Season %d" % int(season.number))
		state.player["trophies"].append("Idol Star crown (Season %d)" % int(season.number))
		state.player["cars"].append({"name": "Idol Star Edition SUV", "value": 420000, "season": int(season.number)})
		state.add_money(500000, "Idol Star winner prize")
		state.add_fans(25000)
		state.add_rep(20)
		state.add_like(5)
		state.player["deal_offers"] = SeasonFlowTail.make_deal_offers(state)
		state.log_career("WON Idol Star Season %d. Prize money, a car and a recording contract offer." % int(season.number))
		state.add_headline(StoryData.HEADLINE_TEMPLATES["winner_season"].format({"a": state.player.name, "season": int(season.number)}), "winner")
		state.add_feed_post("player", state.player.name, NPCFactory.handle_for(state.player.name), "We did it. From a golden ticket to the crown. Thank you for every single vote. Now the real work starts.", "winner", 45000, 6200)
	else:
		state.player.status = "finalist" if player_rank > 2 else "runner_up"
		season.outcome = "runner_up" if player_rank == 2 else "finalist"
		var w: Dictionary = state.npcs[winner]
		w["status"] = "winner"
		w["won_season"] = int(season.number)
		w["fans"] = int(w.fans) + 12000
		state.add_headline(StoryData.HEADLINE_TEMPLATES["winner_season"].format({"a": w.name, "season": int(season.number)}), "winner")
		state.add_feed_post(winner, w.name, w.handle, "Crowned. I am speechless, and that never happens. Thank you, South Africa.", "winner", 32000, 4100)
		state.log_career("Finished #%d in the Idol Star Season %d finale." % [player_rank, int(season.number)])
	SeasonFlowTail.archive_season(state)
	var result := {
		"kind": "finale", "event_id": event.id, "title": event.title, "winner": winner,
		"winner_name": state.player.name if winner == "player" else String(state.npcs[winner].name),
		"player_won": winner == "player", "player_rank": player_rank, "table": table, "shares": shares,
		"mood": mood, "judge_evals": evals, "player_perf": player_perf, "player_judge_10": player_avg,
		"outcome": season.outcome,
	}
	season.last_result = result
	return result
