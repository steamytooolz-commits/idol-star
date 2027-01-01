class_name DayEvents
extends RefCounted
## Extra choice moments in the day: a morning dilemma, a three-question Media
## Day interview, and fan club decisions. Each gives real consequences for
## fans, likeability, reputation, scandal heat, money, energy and relationships.

const DILEMMAS := [
	{"id": "soundcheck", "title": "Soundcheck clash", "text": "Your soundcheck overlaps with a rival's. The stage manager asks who goes first.", "choices": [
		{"text": "Let them go first. I will wait.", "fx": {"like": 3, "rep": 1, "rel_role": "contestant", "rel": 3}, "result": "The crew appreciates the calm. Your rival notices too."},
		{"text": "I need the full slot. I go first.", "fx": {"rep": 1, "like": -2, "rel_role": "contestant", "rel": -3}, "result": "You get the stage, and a little frost from the other camp."},
		{"text": "Split it down the middle.", "fx": {"like": 1, "energy": -4, "rep": 1}, "result": "Half a soundcheck is better than none. It costs you a little energy."},
	]},
	{"id": "podcast", "title": "Late-night podcast", "text": "A popular podcast wants you on tonight. It is funny, loose and a little dangerous.", "choices": [
		{"text": "Go on and be myself.", "fx": {"fans": 500, "like": 2, "energy": -8, "scandal": 1}, "result": "The clip travels far. So does one cheeky answer."},
		{"text": "Go on, but keep it clean.", "fx": {"fans": 250, "like": 3, "energy": -6}, "result": "Safe, warm and likeable. Not viral, but good."},
		{"text": "Skip it. Sleep matters more.", "fx": {"energy": 10, "fans": -50}, "result": "You rest. A few fans wanted to hear you."},
	]},
	{"id": "fan_gift", "title": "A fan's handmade gift", "text": "A young fan waits by the stage door with a hand-painted poster and a letter.", "choices": [
		{"text": "Stop, sign it and pose for a photo.", "fx": {"like": 4, "fans": 180, "energy": -4}, "result": "The photo is shared all day. The fan will never forget it."},
		{"text": "Take the letter, promise to read it.", "fx": {"like": 2, "energy": -1}, "result": "A quiet, kind moment."},
		{"text": "Wave and hurry past.", "fx": {"like": -3, "rep": -1}, "result": "Someone films it. The comments are not kind."},
	]},
	{"id": "viral_dance", "title": "Dance trend invite", "text": "A dancer wants you to join a fifteen-second dance trend that is filling timelines.", "choices": [
		{"text": "Do it. All in.", "fx": {"fans": 700, "like": 1, "energy": -8, "scandal": 0}, "result": "The dance explodes online. Your mentions are chaos, in a good way."},
		{"text": "Sing over it instead.", "fx": {"fans": 350, "rep": 1, "like": 1}, "result": "A voice-first version. Industry people share it."},
		{"text": "No. Keep the mystery.", "fx": {"rep": 1}, "result": "You stay off the trend. Nothing lost."},
	]},
	{"id": "tabloid", "title": "Tabloid call", "text": "A gossip site offers money for a story about a rival. The fee is real. So is the backlash.", "choices": [
		{"text": "Sell the story.", "fx": {"money": 6000, "scandal": 3, "like": -5, "rep": -2}, "result": "The money clears. So does the trust of everyone backstage."},
		{"text": "No comment. Leave me out of it.", "fx": {"rep": 2, "like": 1}, "result": "Boring, professional, safe."},
		{"text": "Warn the rival instead.", "fx": {"like": 1, "rel_role": "contestant", "rel": 5}, "result": "You do the decent thing. Word spreads that you can be trusted."},
	]},
	{"id": "busker", "title": "Busker in the square", "text": "A street singer is busking near the studio and asks you to join one song.", "choices": [
		{"text": "Sing with them.", "fx": {"like": 4, "fans": 200, "energy": -6}, "result": "A crowd films it. No stage, no lights, just joy."},
		{"text": "Tip them and move on.", "fx": {"money": -100, "like": 1}, "result": "A small kindness. The singer waves."},
		{"text": "Not today.", "fx": {}, "result": "You keep walking. The song follows you anyway."},
	]},
	{"id": "voice_rest", "title": "A sore throat", "text": "You wake with a scratchy voice. Today matters.", "choices": [
		{"text": "Rest the voice all morning.", "fx": {"energy": 8, "strain": -12, "like": 0}, "result": "The scratch fades. You lose a little time."},
		{"text": "Push through with tea and honey.", "fx": {"nerve": 1, "strain": 5}, "result": "You keep going. Your throat keeps a note for later."},
	]},
]


static func week_of(state: GameState) -> int:
	return int((state.day - 1) / 7)


static func dilemma_for(state: GameState) -> Dictionary:
	var idx := absi(state.seed_value + int(state.season.get("number", 1)) * 37 + state.day * 13) % DILEMMAS.size()
	return DILEMMAS[idx]


static func dilemma_done(state: GameState) -> bool:
	return int(state.flags.get("dilemma_day", -1)) == state.day


static func resolve_dilemma(state: GameState, event_id: String, choice_idx: int) -> Dictionary:
	if dilemma_done(state):
		return {"ok": false, "msg": "Today's dilemma is already settled."}
	var sc: Dictionary = {}
	for d in DILEMMAS:
		if String(d.id) == event_id:
			sc = d
			break
	if sc.is_empty() or choice_idx < 0 or choice_idx >= sc.choices.size():
		return {"ok": false, "msg": "Pick a choice first."}
	var opt: Dictionary = sc.choices[choice_idx]
	apply_fx(state, opt.fx)
	state.flags["dilemma_day"] = state.day
	var msg := String(opt.result) + " " + fx_text(opt.fx)
	state.log_career("Dilemma (%s): %s" % [String(sc.title), String(opt.text)])
	return {"ok": true, "msg": msg.strip_edges(), "fx": opt.fx}


static func apply_fx(state: GameState, fx: Dictionary) -> void:
	if fx.has("fans"):
		state.add_fans(int(fx.fans))
	if fx.has("like"):
		state.add_like(int(fx.like))
	if fx.has("rep"):
		state.add_rep(int(fx.rep))
	if fx.has("money"):
		state.add_money(int(fx.money), "Daily event")
	if fx.has("scandal"):
		state.add_scandal(int(fx.scandal))
	if fx.has("energy"):
		state.change_stat("energy", float(fx.energy))
	if fx.has("strain"):
		state.change_stat("strain", float(fx.strain))
	if fx.has("nerve"):
		state.change_stat("nerve", float(fx.nerve))
	if fx.has("rel_role"):
		var role := String(fx.rel_role)
		var rng := Util.rng(state.seed_value, "dilemma_rel", state.day)
		var pool: Array = []
		for id in state.season.get("active", []):
			if state.npcs.has(id):
				pool.append(id)
		if not pool.is_empty() and role == "contestant":
			var pick_id := String(Util.pick(rng, pool))
			Relationships.adjust(state, pick_id, int(fx.get("rel", 0)), "Daily event")


static func fx_text(fx: Dictionary) -> String:
	var bits: Array = []
	if fx.has("fans"):
		bits.append("Fans %s" % Util.signed(int(fx.fans)))
	if fx.has("like"):
		bits.append("Likeability %s" % Util.signed(int(fx.like)))
	if fx.has("rep"):
		bits.append("Reputation %s" % Util.signed(int(fx.rep)))
	if fx.has("money"):
		bits.append("Money %s" % Util.signed(int(fx.money)))
	if fx.has("scandal"):
		bits.append("Scandal heat +%d" % int(fx.scandal))
	if fx.has("energy"):
		bits.append("Energy %s" % Util.signed(int(fx.energy)))
	if fx.has("rel"):
		bits.append("Relationship %s" % Util.signed(int(fx.rel)))
	return " | ".join(bits)


# ------------------------------------------------------------------ Media Day

const MEDIA_SCENES := [
	{"id": "red_carpet", "prompt": "Red carpet. A reporter asks: 'Some say you are the dark horse of this season. Are you?'", "choices": [
		{"text": "I am here to win, not to be a story.", "fx": {"fans": 200, "rep": 2, "like": 1}, "result": "Confident and clean."},
		{"text": "The horses are still running. Watch me.", "fx": {"fans": 450, "like": 2, "scandal": 1}, "result": "A quotable line. It travels."},
		{"text": "I don't read predictions.", "fx": {"rep": 1}, "result": "Short and safe."},
	]},
	{"id": "judge_question", "prompt": "A presenter asks about the harshest judge: 'Do they have it in for you?'", "choices": [
		{"text": "They push me because they see something.", "fx": {"rep": 2, "rel_role": "judge", "rel": 4, "like": 1}, "result": "The judge hears about it and approves."},
		{"text": "You said it, not me.", "fx": {"fans": 300, "scandal": 1, "rel_role": "judge", "rel": -3}, "result": "A cheeky line. The judges' table goes cold."},
		{"text": "Next question.", "fx": {}, "result": "You move the interview on."},
	]},
	{"id": "rival", "prompt": "A rival's name comes up. 'What do you think of their chances?'", "choices": [
		{"text": "They are brilliant. I am glad I don't have to sing after them.", "fx": {"like": 3, "rep": 1, "rel_role": "contestant", "rel": 3}, "result": "Classy. The clip is shared widely."},
		{"text": "I only watch my own lane.", "fx": {"rep": 1, "like": -1}, "result": "A cool answer. Some call it cold."},
		{"text": "Ask me after the results.", "fx": {"like": 1}, "result": "A neat sidestep."},
	]},
	{"id": "charity", "prompt": "A children's music charity asks for a photo op and a donation.", "choices": [
		{"text": "Donate R1 000 and stay for photos.", "fx": {"money": -1000, "like": 5, "rep": 2, "fans": 150}, "result": "The photos are warm and real."},
		{"text": "Visit, but no donation today.", "fx": {"like": 2, "fans": 60}, "result": "You give your time."},
		{"text": "Politely decline.", "fx": {"like": -1}, "result": "Another artist fills the slot."},
	]},
	{"id": "social_qa", "prompt": "A fan Q&A goes wrong when someone asks about your worst moment on stage.", "choices": [
		{"text": "Tell the story honestly.", "fx": {"like": 4, "fans": 250, "rep": 1}, "result": "People love the honesty."},
		{"text": "Turn it into a joke.", "fx": {"fans": 350, "like": 2}, "result": "The joke lands."},
		{"text": "Ignore the question.", "fx": {"like": -1}, "result": "Screenshots of the silence circulate."},
	]},
	{"id": "style", "prompt": "A fashion writer asks who you are wearing and where your style is going.", "choices": [
		{"text": "Crediting a local designer with a story.", "fx": {"like": 3, "rep": 2, "fans": 180}, "result": "A lovely, generous answer."},
		{"text": "Mention the designer you actually wore.", "fx": {"rep": 1}, "result": "Tidy and professional."},
		{"text": "Say you don't care about fashion.", "fx": {"like": -1, "scandal": 1}, "result": "The style pages notice the snub."},
	]},
]


static func media_ready(state: GameState) -> bool:
	return int(state.player.get("media_week_done", -1)) != week_of(state)


static func media_scene_ids(state: GameState) -> Array:
	var rng := Util.rng(state.seed_value, "media_day", int(state.season.get("number", 1)) * 100 + week_of(state))
	var pool: Array = MEDIA_SCENES.duplicate()
	var out: Array = []
	for i in range(3):
		var idx := rng.randi_range(0, pool.size() - 1)
		out.append(String(pool[idx].id))
		pool.remove_at(idx)
	return out


static func media_start(state: GameState) -> Dictionary:
	if not media_ready(state):
		return {"ok": false, "msg": "Media Day is done for this week. Come back next week."}
	if state.flags.get("media_day", null) is Dictionary:
		return {"ok": false, "msg": "Finish the current Media Day first."}
	if int(state.daily.get("ap", 0)) < 1:
		return {"ok": false, "msg": "No actions left today. End the day."}
	if float(state.player.energy) < 10.0:
		return {"ok": false, "msg": "Too tired for Media Day. Rest first."}
	state.spend_ap(1)
	state.change_stat("energy", -10.0)
	state.flags["media_day"] = {"week": week_of(state), "scenes": media_scene_ids(state), "step": 0, "answers": [], "totals": {}}
	state.mark_goal("media")
	return {"ok": true, "msg": "Media Day begins. Three questions. Answer carefully."}


static func media_current(state: GameState) -> Dictionary:
	var md: Dictionary = state.flags.get("media_day", {})
	if md.is_empty():
		return {}
	var scenes: Array = md.get("scenes", [])
	var step := int(md.get("step", 0))
	if step < 0 or step >= scenes.size():
		return {}
	for s in MEDIA_SCENES:
		if String(s.id) == String(scenes[step]):
			return s
	return {}


static func media_answer(state: GameState, choice_idx: int) -> Dictionary:
	var md: Dictionary = state.flags.get("media_day", {})
	if md.is_empty():
		return {"ok": false, "msg": "No Media Day in progress."}
	var sc := media_current(state)
	if sc.is_empty() or choice_idx < 0 or choice_idx >= sc.choices.size():
		return {"ok": false, "msg": "Pick an answer first."}
	var opt: Dictionary = sc.choices[choice_idx]
	apply_fx(state, opt.fx)
	var totals: Dictionary = md.get("totals", {})
	for k in opt.fx.keys():
		if k == "rel_role":
			continue
		totals[k] = int(totals.get(k, 0)) + int(opt.fx[k])
	md["totals"] = totals
	md.answers.append(choice_idx)
	md["step"] = int(md.step) + 1
	state.flags["media_day"] = md
	var done: bool = int(md.step) >= md.scenes.size()
	var msg := String(opt.result)
	if done:
		state.player["media_week_done"] = week_of(state)
		state.flags.erase("media_day")
		state.log_career("Media Day (week %d): %s" % [week_of(state) + 1, fx_text(totals)])
		return {"ok": true, "msg": msg, "done": true, "totals": totals, "summary": fx_text(totals)}
	state.player["media_week_done"] = week_of(state)
	return {"ok": true, "msg": msg, "done": false, "summary": fx_text(opt.fx)}


# ------------------------------------------------------------------ Fan Club

const FC_PERKS := [
	{"id": "voting", "label": "Voting squads", "desc": "Vote teams on every platform. +6% live vote share while active.", "cost": 0},
	{"id": "streams", "label": "Streaming parties", "desc": "Weekly listening parties. +15% release royalties.", "cost": 0},
	{"id": "charity", "label": "Goodwill crew", "desc": "Charity drives in your name. Likeability drifts up each week.", "cost": 0},
]
const FC_CAMPAIGNS := [
	{"id": "billboard", "label": "Billboard near the venue", "desc": "Spend R2 000. +900 fans, +2 likeability.", "fx": {"money": -2000, "fans": 900, "like": 2}},
	{"id": "phone_bank", "label": "Phone bank weekend", "desc": "Free for you. +350 fans, +3 likeability.", "fx": {"fans": 350, "like": 3}},
	{"id": "posters", "label": "Poster run at taxi ranks", "desc": "Free for you. +250 fans, +1 reputation.", "fx": {"fans": 250, "rep": 1}},
	{"id": "charity", "label": "Charity single night", "desc": "Spend R1 000. +5 likeability, +3 reputation, +200 fans.", "fx": {"money": -1000, "like": 5, "rep": 3, "fans": 200}},
]


static func fanclub(state: GameState) -> Dictionary:
	if not (state.player.get("fanclub", null) is Dictionary):
		var first := String(state.player.name).split(" ")[0]
		state.player["fanclub"] = {"name": "%s's Starlights" % first, "members": 40 + int(int(state.player.get("fans", 0)) / 40), "perk": "", "last_campaign_week": -1, "fund": 0}
	var fc: Dictionary = state.player["fanclub"]
	for k in ["name", "members", "perk", "last_campaign_week", "fund"]:
		if not fc.has(k):
			fc[k] = {"name": "Fan Club", "members": 40, "perk": "", "last_campaign_week": -1, "fund": 0}[k]
	return fc


static func fanclub_rename(state: GameState, new_name: String) -> Dictionary:
	var clean := new_name.strip_edges()
	if clean.length() < 3 or clean.length() > 28:
		return {"ok": false, "msg": "Fan club name must be 3 to 28 characters."}
	fanclub(state)["name"] = clean
	return {"ok": true, "msg": "Fan club renamed to %s." % clean}


static func fanclub_set_perk(state: GameState, perk_id: String) -> Dictionary:
	for p in FC_PERKS:
		if String(p.id) == perk_id:
			fanclub(state)["perk"] = perk_id
			return {"ok": true, "msg": "Fan club perk set: %s." % String(p.label)}
	return {"ok": false, "msg": "Unknown perk."}


static func fanclub_campaign_ready(state: GameState) -> bool:
	return int(fanclub(state).get("last_campaign_week", -1)) != week_of(state)


static func fanclub_campaign(state: GameState, campaign_id: String) -> Dictionary:
	if not fanclub_campaign_ready(state):
		return {"ok": false, "msg": "The fan club already ran a campaign this week."}
	var camp: Dictionary = {}
	for c in FC_CAMPAIGNS:
		if String(c.id) == campaign_id:
			camp = c
			break
	if camp.is_empty():
		return {"ok": false, "msg": "Pick a campaign first."}
	var fx: Dictionary = camp.fx
	if fx.has("money") and int(state.player.money) + int(fx.money) < 0:
		return {"ok": false, "msg": "Not enough money for that campaign."}
	apply_fx(state, fx)
	var fc := fanclub(state)
	fc["last_campaign_week"] = week_of(state)
	var gain := maxi(10, int(int(state.player.get("fans", 0)) / 60))
	fc["members"] = int(fc.members) + gain
	return {"ok": true, "msg": "Fan club campaign: %s. %s" % [String(camp.label), fx_text(fx)]}


static func fanclub_vote_mult(state: GameState) -> float:
	var fc := fanclub(state)
	var m := 1.0 + clampf(float(int(fc.get("members", 0))) / 6000.0, 0.0, 0.20)
	if String(fc.get("perk", "")) == "voting":
		m += 0.06
	return m


static func tick(state: GameState) -> void:
	var fc := fanclub(state)
	var week := week_of(state)
	# Weekly: members grow with fans, charity perk lifts likeability, fund fills.
	if state.day % 7 == 0:
		var grow := maxi(5, int(int(state.player.get("fans", 0)) / 80))
		fc["members"] = int(fc.members) + grow
		fc["fund"] = int(fc.fund) + 100 + grow * 2
		if String(fc.get("perk", "")) == "charity":
			state.add_like(1)
	if int(fc.get("last_campaign_week", -1)) < week - 1:
		fc["last_campaign_week"] = -1
	if int(state.player.get("media_week_done", -1)) < week - 1:
		state.player["media_week_done"] = -1
