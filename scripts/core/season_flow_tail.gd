class_name SeasonFlowTail
extends RefCounted
## Deals, season archive and day-end bookkeeping for the season engine.

static func make_deal_offers(state: GameState) -> Array:
	var rng := Util.rng(state.seed_value, "deals", int(state.season.number))
	var labels := Util.shuffle(rng, PeopleData.LABELS).slice(0, 3)
	var templates := [
		{"advance": 350000, "royalty_pct": 16.0, "albums": 3, "term_years": 5, "buyout_fee": 600000, "clause_360": 15.0, "tour_commitment": 2, "suit": "Major label machine"},
		{"advance": 180000, "royalty_pct": 22.0, "albums": 2, "term_years": 3, "buyout_fee": 260000, "clause_360": 8.0, "tour_commitment": 1, "suit": "Artist-friendly indie"},
		{"advance": 40000, "royalty_pct": 35.0, "albums": 1, "term_years": 2, "buyout_fee": 60000, "clause_360": 0.0, "tour_commitment": 0, "suit": "Distribution deal"},
	]
	var offers: Array = []
	for i in range(templates.size()):
		var t: Dictionary = templates[i]
		var adv := int(float(t.advance) * rng.randf_range(0.92, 1.08) / 1000.0) * 1000
		var roy := clampf(float(t.royalty_pct) + rng.randf_range(-1.0, 1.0), 8.0, 40.0)
		offers.append({
			"id": "deal_s%d_%d" % [int(state.season.number), i], "label": labels[i], "suit": t.suit,
			"advance": adv, "royalty_pct": roy, "albums": int(t.albums), "term_years": int(t.term_years),
			"buyout_fee": int(t.buyout_fee), "clause_360": float(t.clause_360), "tour_commitment": int(t.tour_commitment),
			"season": int(state.season.number), "negotiated": false, "signed": false,
		})
	return offers


static func archive_season(state: GameState) -> void:
	var season: Dictionary = state.season
	if bool(season.get("archived", false)):
		return
	var winner_id := String(season.get("winner_id", ""))
	var winner_name := ""
	if winner_id == "player":
		winner_name = String(state.player.name)
	elif state.npcs.has(winner_id):
		var wn: Dictionary = state.npcs[winner_id]
		winner_name = String(wn.name)
		wn["status"] = "winner"
		wn["won_season"] = int(season.number)
		var active: Array = season.active
		active.erase(winner_id)
	if winner_id == "":
		return
	var summary := {
		"season": int(season.number), "winner_id": winner_id, "winner_name": winner_name,
		"is_player_winner": winner_id == "player", "player_outcome": String(season.get("outcome", "")),
		"player_placement": int(season.get("placement", 1)), "finalists": season.get("finalists", []).duplicate(),
		"day": state.day, "themes": season.get("themes", []).duplicate(), "best_score": float(state.player.get("best_score", 0.0)),
	}
	state.history.append(summary)
	var exists := false
	for w in state.legacy.winners:
		if int(w.season) == int(season.number):
			exists = true
			break
	if not exists:
		var genre := String(state.player.genre) if winner_id == "player" else String(state.npcs[winner_id].genre)
		var fans := int(state.player.fans) if winner_id == "player" else int(state.npcs[winner_id].fans)
		state.legacy.winners.append({"season": int(season.number), "npc_id": winner_id, "name": winner_name, "is_player": winner_id == "player", "genre": genre, "fans": fans, "day": state.day})
	season["archived"] = true


static func finalize_abandoned_season(state: GameState) -> void:
	var season: Dictionary = state.season
	if bool(season.get("archived", false)):
		return
	if String(season.get("winner_id", "")) == "":
		var candidates: Array = state.active_npcs()
		if candidates.is_empty():
			for cid in season.get("cast", []):
				if state.npcs.has(cid):
					candidates.append(state.npcs[cid])
		var best: Dictionary = {}
		var best_score := -1.0
		for npc in candidates:
			var st: Dictionary = npc.get("stats", {})
			var sc := float(npc.get("fans", 0)) * 0.001 + float(st.get("vocal", 50)) + float(st.get("charisma", 50)) * 0.5 + float(npc.get("likeability", 50)) * 0.3
			if sc > best_score:
				best_score = sc
				best = npc
		if best.is_empty():
			return
		season["winner_id"] = best.id
		best["status"] = "winner"
		best["won_season"] = int(season.number)
		season["finalists"] = [best.id]
		season["outcome"] = String(season.get("outcome", "")) if String(season.get("outcome", "")) != "" else "abandoned"
		season["over"] = true
		state.add_headline(StoryData.HEADLINE_TEMPLATES["winner_season"].format({"a": best.name, "season": int(season.number)}), "winner")
	state.season["archived"] = false
	archive_season(state)


static func start_next_season(state: GameState) -> bool:
	if not bool(state.season.get("over", false)):
		return false
	finalize_abandoned_season(state)
	var new_no := int(state.season.number) + 1
	var start_day := state.day + 1
	state.player["status"] = "contesting"
	state.change_stat("energy", 35.0)
	state.change_stat("burnout", -25.0)
	state.change_stat("strain", -30.0)
	state.player["voice_lost_days"] = 0
	SeasonFlow.start_season(state, new_no, start_day, String(state.player.get("city", "Johannesburg")), false)
	return true


static func end_day(state: GameState, skipped: bool = false) -> void:
	var s: Dictionary = state.streak
	var done := state.goals_done_count()
	var all_three := state.all_goals_done()
	if skipped:
		s["count"] = 0
	else:
		if done >= 2:
			if int(s.get("last_day", 0)) == state.day - 1:
				s["count"] = int(s.get("count", 0)) + 1
			else:
				s["count"] = 1
			s["last_day"] = state.day
			s["best"] = maxi(int(s.get("best", 0)), int(s.count))
		else:
			s["count"] = 0
		if all_three and not bool(state.daily.get("bonus_claimed", false)):
			state.daily["bonus_claimed"] = true
			state.add_money(400, "Daily goals bonus")
			state.add_fans(60)
			state.log_career("Completed all daily goals. Bonus R400 and 60 fans.")
	var gain := 40.0 if skipped else 30.0
	if float(state.player.get("burnout", 0.0)) > 75.0:
		gain *= 0.5
	state.change_stat("energy", gain)
	state.change_stat("burnout", -8.0 if skipped else -6.0)
	state.change_stat("strain", -10.0)
	state.player["voice_lost_days"] = maxi(0, int(state.player.get("voice_lost_days", 0)) - 1)
	state.player["scandal_heat"] = maxi(0, int(state.player.get("scandal_heat", 0)) - 1)
	if state.day % 7 == 0:
		state.add_money(-MoneyMath.WEEKLY_LIVING_COST, "Weekly living costs")
		var keep: Array = []
		for e in state.player.get("endorsements", []):
			var left := int(e.get("weeks_left", 0))
			if left > 0:
				var pay := int(e.get("last_week", 0)) if left <= 1 else int(e.get("weekly", 0))
				if pay != 0:
					state.add_money(pay, "Endorsement: %s" % String(e.get("brand", "brand")))
				e["weeks_left"] = left - 1
				if int(e.weeks_left) > 0:
					keep.append(e)
				else:
					state.log_career("Finished endorsement campaign with %s." % String(e.get("brand", "brand")))
		state.player["endorsements"] = keep
	state.day += 1
	state.daily = state.new_daily(state.day)
	Relationships.tick(state)
	NPCAgent.daily_tick(state)
	PhoneApp.tick(state)
	DayEvents.tick(state)
	DLCGame.tick(state)
	Community.tick(state)
	Arcs.tick(state)
	WorldSim.tick(state, skipped)
	Career.refresh_endorsement_offers(state)
	Career.maybe_scout_offer(state)
