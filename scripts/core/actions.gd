class_name Actions
extends RefCounted
## Daily studio, social and media actions. Each action costs action points and
## energy; vocal overwork can cost the player their voice for a couple of days.

const COSTS := {"vocal": 18, "breath": 10, "dance": 20, "genre": 15, "rest": 0, "rehearse": 15, "mentor": 8, "social": 5, "media": 10, "side_gig": 25}
const LABELS := {
	"vocal": "Vocal Drill", "breath": "Breath Work", "dance": "Dance Class", "genre": "Genre Lesson", "rest": "Vocal Rest",
	"rehearse": "Rehearse Set", "mentor": "Mentor Session", "social": "Social Post", "media": "Media Moment", "side_gig": "Side Gig",
}


static func _fail(msg: String) -> Dictionary:
	return {"ok": false, "msg": msg}


static func _next_rng(state: GameState, tag: String) -> RandomNumberGenerator:
	state.flags["action_seq"] = int(state.flags.get("action_seq", 0)) + 1
	return Util.rng(state.seed_value, "action_%s_%s" % [tag, String(state.player.get("name", ""))], state.day * 1000 + int(state.flags.action_seq))


static func can_begin(state: GameState, energy_cost: float) -> Dictionary:
	if int(state.daily.get("ap", 0)) < 1:
		return _fail("No actions left today. End the day.")
	if float(state.player.energy) < energy_cost:
		return _fail("Not enough energy. Rest, or end the day.")
	return {"ok": true, "msg": ""}


static func _has_trait(state: GameState, names: Array) -> bool:
	for t in state.player.get("traits", []):
		if t in names:
			return true
	return false


static func _top_rival(state: GameState) -> Dictionary:
	var rid := String(state.player.get("rival_id", ""))
	if rid != "" and state.npcs.has(rid) and rid in state.season.get("active", []):
		return state.npcs[rid]
	var best: Dictionary = {}
	for npc in state.active_npcs():
		if best.is_empty() or int(npc.fans) > int(best.fans):
			best = npc
	return best


static func _after(state: GameState) -> void:
	Career.refresh_endorsement_offers(state)
	Career.maybe_scout_offer(state)


static func perform(state: GameState, action_id: String, arg: Variant = null) -> Dictionary:
	if not COSTS.has(action_id):
		return _fail("Unknown action.")
	if action_id == "genre" and not (String(arg) in WorldData.GENRES):
		return _fail("Pick a genre first.")
	if action_id == "social" and not WorldData.SOCIAL_TONES.has(String(arg)):
		return _fail("Pick a post style first.")
	if action_id == "rehearse" and bool(state.season.get("over", false)):
		return _fail("There is no next show to rehearse for.")
	if action_id == "mentor":
		if String(state.season.get("mentor_id", "")) == "":
			return _fail("Choose a mentor at your first live show first.")
		if int(state.season.get("mentor_lessons", 0)) >= 3:
			return _fail("You already used all three mentor sessions this season.")
		if not state.npcs.has(String(state.season.get("mentor_id", ""))):
			return _fail("Your mentor is not available.")
	if action_id == "vocal" and int(state.player.get("voice_lost_days", 0)) > 0:
		return _fail("Your voice is gone. Rest it before another vocal drill.")
	var pre := can_begin(state, float(COSTS[action_id]))
	if not pre.ok:
		return pre
	var rng := _next_rng(state, action_id)
	var msg := ""
	var extra := {}

	match action_id:
		"vocal":
			state.spend_ap(1)
			state.change_stat("energy", -18.0)
			var gain := rng.randi_range(2, 4) + (1 if _has_trait(state, ["Disciplined", "Perfectionist"]) else 0)
			state.change_stat("vocal", float(gain))
			state.change_stat("breath", 1.0)
			state.change_stat("strain", 12.0)
			state.change_stat("burnout", 5.0)
			state.mark_goal("train_voice")
			msg = "Vocal drill: +%d vocal, +1 breath. Strain is rising." % gain
			var lost_chance := 0.35 if float(state.player.strain) >= 65.0 else 0.08
			if float(state.player.strain) >= 86.0 or rng.randf() < lost_chance:
				state.player["voice_lost_days"] = 2
				state.player["strain"] = minf(72.0, float(state.player.strain))
				state.add_headline("Voice scare for %s. Doctors order two days of vocal rest." % state.player.name, "health")
				msg = "Your voice cracked on the top note. Lost voice: 2 days. Rest and recover."
				extra["voice_lost"] = true
		"breath":
			state.spend_ap(1)
			state.change_stat("energy", -10.0)
			var g := rng.randi_range(2, 4) + (1 if _has_trait(state, ["Disciplined", "Perfectionist"]) else 0)
			state.change_stat("breath", float(g))
			state.change_stat("vocal", 1.0)
			state.change_stat("strain", 3.0)
			state.change_stat("burnout", 2.0)
			state.mark_goal("train_body")
			msg = "Breath work: +%d breath, +1 vocal." % g
		"dance":
			state.spend_ap(1)
			state.change_stat("energy", -20.0)
			var g2 := rng.randi_range(2, 4) + (1 if _has_trait(state, ["Disciplined", "Perfectionist"]) else 0)
			state.change_stat("dance", float(g2))
			state.change_stat("breath", 1.0)
			state.change_stat("burnout", 4.0)
			state.mark_goal("train_body")
			msg = "Dance class: +%d dance, +1 breath." % g2
		"genre":
			state.spend_ap(1)
			state.change_stat("energy", -15.0)
			var prof: Dictionary = state.player.genre_prof
			var before := int(prof.get(String(arg), 12))
			var g3 := rng.randi_range(8, 12) + (2 if _has_trait(state, ["Disciplined", "Perfectionist"]) else 0)
			prof[String(arg)] = mini(100, before + g3)
			state.change_stat("burnout", 3.0)
			state.mark_goal("learn_genre")
			msg = "Genre lesson (%s): %d -> %d." % [String(arg), before, int(prof[String(arg)])]
		"rest":
			state.spend_ap(1)
			state.change_stat("energy", 25.0)
			state.change_stat("strain", -25.0)
			state.change_stat("burnout", -12.0)
			state.player["voice_lost_days"] = maxi(0, int(state.player.get("voice_lost_days", 0)) - 1)
			state.mark_goal("rest")
			msg = "Vocal rest: +25 energy, strain and burnout down."
		"rehearse":
			state.spend_ap(1)
			state.change_stat("energy", -15.0)
			state.change_stat("burnout", 3.0)
			var before2 := float(state.season.get("rehearsal_bonus", 0.0))
			state.season["rehearsal_bonus"] = minf(12.0, before2 + 4.0 + (1.0 if _has_trait(state, ["Disciplined", "Perfectionist"]) else 0.0))
			state.mark_goal("rehearse")
			msg = "Set rehearsal: next performance bonus %s -> %s." % [str(before2), str(float(state.season.rehearsal_bonus))]
		"mentor":
			state.spend_ap(1)
			state.change_stat("energy", -8.0)
			var mid := String(state.season.mentor_id)
			var mentor: Dictionary = state.npcs[mid]
			state.season["mentor_bonus"] = minf(8.0, float(state.season.get("mentor_bonus", 0.0)) + 2.0)
			state.season["mentor_lessons"] = int(state.season.get("mentor_lessons", 0)) + 1
			state.mark_goal("mentor")
			NPCMemory.record(state, mid, "mentored", "I coached %s before a live show." % state.player.name, 3)
			msg = "%s: \"%s\" Live performance bonus is now +%s." % [mentor.name, String(mentor.get("advice", "Breathe.")), str(float(state.season.mentor_bonus))]
		"social":
			state.spend_ap(1)
			state.change_stat("energy", -5.0)
			var tone: Dictionary = WorldData.SOCIAL_TONES[String(arg)]
			var fan_mult := 1.15 if _has_trait(state, ["Charismatic", "People-pleaser"]) else 1.0
			var fans_gain := int(float(tone.fans) * fan_mult)
			state.add_fans(fans_gain)
			state.add_like(int(tone.like))
			state.add_rep(int(tone.rep))
			state.add_scandal(int(tone.scandal))
			var target := _top_rival(state)
			if String(arg) == "shady" and not target.is_empty():
				state.player["rival_id"] = target.id
				NPCMemory.record(state, target.id, "shaded_me", "Took a shady swipe at me on the feed.", -6)
			var likes := 80 + int(float(state.player.fans) * 0.25) + rng.randi_range(0, 200)
			state.add_feed_post("player", state.player.name, NPCFactory.handle_for(state.player.name), String(tone.text), String(arg), likes, 12 + likes / 16)
			state.mark_goal("post")
			msg = "%s post published: +%d fans, likeability %s, reputation %s." % [String(tone.label), fans_gain, Util.signed(int(tone.like)), Util.signed(int(tone.rep))]
		"side_gig":
			state.spend_ap(1)
			state.change_stat("energy", -25.0)
			state.change_stat("burnout", 3.0)
			var pay := rng.randi_range(450, 900) + int(minf(300.0, float(state.player.fans) * 0.02))
			state.add_money(pay, "Side gig")
			msg = "Side gig done: +%s. Tired feet, fuller wallet." % Util.money(pay)
		"media":
			return _fail("Choose a media option first.")
	_after(state)
	return {"ok": true, "msg": msg, "extra": extra}


static func media_scenario(state: GameState) -> Dictionary:
	var count := int(state.flags.get("media_count", 0))
	var idx := (state.seed_value + state.day * 7 + count * 5) % StoryData.SCENARIOS.size()
	if idx < 0:
		idx += StoryData.SCENARIOS.size()
	var sc: Dictionary = StoryData.SCENARIOS[idx].duplicate(true)
	var target_name := ""
	var target_id := ""
	if sc.target == "rival":
		var rival := _top_rival(state)
		if not rival.is_empty():
			target_id = rival.id
			target_name = rival.name
		else:
			sc["target"] = "none"
	elif sc.target == "judge":
		var harshest: Dictionary = {}
		for j in state.judges():
			if harshest.is_empty() or float(j.harshness) > float(harshest.harshness):
				harshest = j
		if not harshest.is_empty():
			target_id = harshest.id
			target_name = harshest.name
		else:
			sc["target"] = "none"
	return {"scenario": sc, "target_id": target_id, "target_name": target_name}


static func perform_media(state: GameState, scenario_id: String, option_idx: int) -> Dictionary:
	if int(state.daily.get("ap", 0)) < 1:
		return _fail("No actions left today. End the day.")
	if float(state.player.energy) < 10.0:
		return _fail("Not enough energy for a media appearance. Rest first.")
	var sc: Dictionary = {}
	for s in StoryData.SCENARIOS:
		if s.id == scenario_id:
			sc = s
			break
	if sc.is_empty() or option_idx < 0 or option_idx >= sc.options.size():
		return _fail("Pick an answer first.")
	var opt: Dictionary = sc.options[option_idx]
	state.spend_ap(1)
	state.change_stat("energy", -10.0)
	var fans_gain := int(opt.fans)
	if fans_gain > 0:
		state.add_fans(fans_gain)
	else:
		state.add_fans(fans_gain)
	state.add_like(int(opt.like))
	state.add_rep(int(opt.rep))
	state.add_scandal(int(opt.scandal))
	if int(opt.money) != 0:
		state.add_money(int(opt.money), "Media appearance fee")
	var target_note := ""
	if sc.target == "rival":
		var rival := _top_rival(state)
		if not rival.is_empty():
			var delta := int(opt.rival)
			if delta != 0:
				NPCMemory.record(state, rival.id, "shaded_me" if delta < 0 else "praised_me", "On camera: %s" % String(sc.title), clampi(delta, -20, 20))
				if delta < 0:
					state.player["rival_id"] = rival.id
			target_note = " %s will remember that." % rival.name
	elif sc.target == "judge":
		for judge in state.judges():
			var jd := clampi(int(opt.judges), -3, 3)
			if jd != 0:
				NPCMemory.record(state, judge.id, "shaded_judge" if jd < 0 else "praised_judge", "On camera: %s" % String(sc.title), jd)
		var harshest2: Dictionary = {}
		for j in state.judges():
			if harshest2.is_empty() or float(j.harshness) > float(harshest2.harshness):
				harshest2 = j
		if not harshest2.is_empty():
			target_note = " The judges' table noticed."
	state.flags["media_count"] = int(state.flags.get("media_count", 0)) + 1
	state.mark_goal("media")
	state.log_career("Media (%s): %s" % [String(sc.type), String(opt.outcome)])
	if int(opt.scandal) >= 2:
		state.add_headline("Media storm after %s's %s appearance." % [state.player.name, String(sc.type).to_lower()], "gossip")
	elif int(opt.like) >= 4:
		state.add_headline("Likeable moment: %s wins over the %s audience." % [state.player.name, String(sc.type).to_lower()], "goodwill")
	_after(state)
	return {"ok": true, "msg": "%s%s" % [String(opt.outcome), target_note], "fans_gain": fans_gain, "like": int(opt.like), "rep": int(opt.rep), "money": int(opt.money), "scandal": int(opt.scandal)}
