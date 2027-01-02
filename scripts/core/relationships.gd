class_name Relationships
extends RefCounted
## Interactive NPC relationships. Every named NPC has a relationship score (also
## mirrored to affinity_player so judges and the world sim react), a mood, a
## daily schedule and a memory. Players talk, hang out, train, ask advice,
## apologise, gift, argue, negotiate or romance (optional, tasteful). NPCs
## remember the history and treat the player differently because of it.

const ACTIONS := {
	"talk": {"label": "Talk", "ap": 1, "energy": 2, "desc": "A short chat about the week."},
	"hang_out": {"label": "Hang Out", "ap": 1, "energy": 6, "desc": "Spend free time together. Needs a neutral or better relationship."},
	"train": {"label": "Train Together", "ap": 1, "energy": 10, "desc": "Practise vocals or stagecraft together."},
	"advice": {"label": "Ask for Advice", "ap": 1, "energy": 4, "desc": "Get a tip that helps your next show."},
	"apologise": {"label": "Apologise", "ap": 0, "energy": 2, "desc": "Clear the air after a fight or a bad call."},
	"gift": {"label": "Give a Gift", "ap": 1, "energy": 2, "money": 800, "desc": "A small, sincere present (R800)."},
	"argue": {"label": "Argue", "ap": 0, "energy": 4, "desc": "Say what you really think. It will cost you."},
	"negotiate": {"label": "Negotiate", "ap": 1, "energy": 6, "desc": "Ask for a better deal. Works with managers, judges, producers and mentors who like you."},
	"romance": {"label": "Romance", "ap": 1, "energy": 4, "desc": "Tell them how you feel. Needs trust: score 45+, three meetings."},
}

const LINES := {
	"contestant": {
		"warm": ["You have been good to me this season. I don't forget that.", "Honestly? I am glad we are in this together.", "Between us, you are the one I worry about beating."],
		"neutral": ["Big week ahead. Keep your voice warm.", "I saw the rehearsal board. Tough theme for some of us.", "Still figuring out this stage. You too?"],
		"cold": ["I've got nothing to say to you.", "Save it for someone who is buying it.", "You should worry about your own songs."],
	},
	"judge": {
		"warm": ["I mean it when I say I am watching your growth.", "You have an instinct for the right song. Use it.", "Keep that honesty on stage. That is what I want from this season."],
		"neutral": ["Work hard and the scores follow.", "The panel expects more every round.", "You have a voice. Now give me a reason."],
		"cold": ["I remember the last thing you did. Prove me wrong.", "Talent is common. I am still waiting for respect.", "Do not mistake a good week for a career."],
	},
	"mentor": {
		"warm": ["You are starting to sing like you mean it.", "My door is open before any show.", "I told people to watch you. Do not make me a liar."],
		"neutral": ["Bring the song you are afraid of.", "Practice the ending. The ending is where winners are made.", "How is the breath holding up?"],
		"cold": ["You only come to me when you need something.", "I coach people who listen. Are you listening?", "I am busy today. Try the exercises."],
	},
	"producer": {
		"warm": ["You make good television. That is a compliment.", "Keep the running order clean and we will get along.", "The camera loves you. Keep it like that."],
		"neutral": ["Be ready at call time. That is half the job.", "The crew notices who says thank you.", "Learn the words before rehearsal, please."],
		"cold": ["Late, difficult or unprepared. None of those help you.", "We can edit a lot of things. Not attitude.", "Do not create problems on my show."],
	},
	"host": {
		"warm": ["You are my favourite kind of contestant: a professional.", "I gave you a big intro tonight. Earn it.", "Text me after the show. I have a feeling about you."],
		"neutral": ["Smile when the camera is on you. Even on the bad nights.", "Blue Steel for the wide shot. You're welcome.", "Big show tonight. No pressure."],
		"cold": ["Live television remembers. So does the audience.", "Give me something to work with out there.", "We go again tomorrow. With a better attitude, I hope."],
	},
	"manager": {
		"warm": ["I am finding you the good rooms. Trust me.", "Sign with me and I will keep the sharks away.", "You make my job easy when you sing like that."],
		"neutral": ["The offers are coming. Slowly, but they are coming.", "Keep your look sharp. Brands notice.", "Let us build your price up before we say yes."],
		"cold": ["I cannot sell a headache.", "Call me when you are ready to work.", "Loyalty matters. Remember that."],
	},
	"lawyer": {
		"warm": ["I only represent artists who respect the paperwork.", "Give me the contract first. Always.", "You are going to be fine."],
		"neutral": ["Read the 360 clause before you sign anything.", "My meter runs on clarity. Bring me clear questions.", "We should review the deal sheet."],
		"cold": ["I will need the retainer first.", "Every minute I spend on your case is billable.", "I do not do favours."],
	},
	"coach": {
		"warm": ["Your voice is opening up. I can hear it.", "Hydrate, sleep, repeat.", "The top note is yours. I can feel it."],
		"neutral": ["Scales first. Then the bridge. Then the song.", "Shoulders down. Ribs out.", "Breathe from the floor up."],
		"cold": ["You cancel sessions, I stop holding slots.", "Your technique is slipping.", "Warm up properly or you will hurt yourself."],
	},
	"stylist": {
		"warm": ["Wait until you see what I have for your next look.", "I am making you the best-dressed artist on that stage.", "Trust the process. Trust the fabric."],
		"neutral": ["Colour blocks on camera. Stripes do not.", "Let us find your look before the live shows.", "Loud and simple beats quiet and complicated."],
		"cold": ["I have other artists waiting.", "Fashion is not a last-minute favour.", "Wear whatever you like. See how the cameras treat you."],
	},
	"journalist": {
		"warm": ["Off the record? I am rooting for you.", "Give me the real story and I will tell it right.", "You are good copy for the right reasons."],
		"neutral": ["No quote means no story. Your choice.", "I am writing a piece on this season. Care to be in it?", "My editor wants a fresh face."],
		"cold": ["The public loves a fall from grace.", "I hear things about you. They are not flattering.", "No comment? Fine. I have other sources."],
	},
	"fanclub": {
		"warm": ["The fan club adores you. We are planning something big.", "You make us proud every week.", "Our phone bank voted all night. You are worth it."],
		"neutral": ["What should we put on the posters this week?", "We are ready when you are.", "Send the fans a message. They miss you."],
		"cold": ["Some members are unhappy. We need to talk.", "We do this because we love you. Please remember that.", "The comments sections are getting ugly."],
	},
	"default": {
		"warm": ["Good to see a friendly face.", "I owe you one.", "You are good people."],
		"neutral": ["Busy day. Busy week.", "That is showbiz.", "Keep your head up."],
		"cold": ["Not now.", "We are not friends.", "Skip the small talk."],
	},
}

const ADVICE := {
	"judge": ["Choose the song that shows your voice, not the one that shows off. Judges hear showing off every week.", "Your biggest score gains are on timing and the ending. Stop leaning on the big note.", "Pick a genre you have studied. Viewers can hear when you do not know the language."],
	"mentor": ["Before the first line, find the person in the back row and sing to them.", "Plan your breath at the end of the bridge, not at the start. That is where the song holds.", "In a live show, spend rehearsal on your weakness, not on what already feels good."],
	"producer": ["Look at the camera on the second chorus. The red light, not the audience.", "Keep the stage plan simple and clean. Cameras love a clean picture.", "Do not clash with a rival's song unless you can sing it better than they can."],
	"contestant": ["Watch the judges' faces during the verse. You will know where to push.", "It is easier to win the public than to win the judges. Both count."],
	"coach": ["Vocal rest is training. Rest before a live show, not after.", "Your breath is worth more than your belt. Work the breath first."],
	"default": ["Pick the thing you can control: your preparation. The rest is noise.", "Read the critique closely. The judges tell you exactly what they score."],
}

const ROMANCE_LINES := [
	"After the show, away from the lights, the two of you talk like nobody is watching. This is real, for now.",
	"You catch them watching you during rehearsal and they do not look away. The week suddenly feels lighter.",
	"Backstage, they slip a note into your lyric sheet: 'Sing it for me tonight.' You think you will.",
	"The two of you share a quiet coffee before doors open. The industry is loud. This is not.",
	"They say you sing differently when you are happy. You are starting to believe it.",
]

const SCHEDULES := {
	"contestant": {"morning": "Vocal rehearsal", "afternoon": "Studio B or lunch", "evening": "Resting the voice"},
	"judge": {"morning": "Radio interview", "afternoon": "Panel notes and rehearsals", "evening": "Show prep"},
	"mentor": {"morning": "Studio client", "afternoon": "Rehearsal rooms", "evening": "Off the clock"},
	"producer": {"morning": "Team meeting", "afternoon": "Rehearsal floor", "evening": "Editing and running order"},
	"host": {"morning": "Script read", "afternoon": "Camera blocking", "evening": "Voice-over booth"},
	"manager": {"morning": "Calls with labels", "afternoon": "Client meetings", "evening": "Industry dinners"},
	"lawyer": {"morning": "Contract review", "afternoon": "Court or boardroom", "evening": "Paperwork"},
	"coach": {"morning": "Vocal studio", "afternoon": "School lessons", "evening": "Private sessions"},
	"stylist": {"morning": "Fitting room", "afternoon": "Fabric shopping", "evening": "Look book"},
	"journalist": {"morning": "News meeting", "afternoon": "Interviews", "evening": "Writing up the story"},
	"fanclub": {"morning": "Poster run", "afternoon": "Phone bank", "evening": "Group chat"},
	"default": {"morning": "Working", "afternoon": "Working", "evening": "Free time"},
}


static func _default_rel(npc: Dictionary) -> Dictionary:
	return {"score": clampi(int(npc.get("affinity_player", 0)), -100, 100), "mood": 55, "met": 0, "last_day": 0, "romance": 0, "argued_day": 0, "gifted_day": 0, "negotiated_day": 0}


static func ensure(state: GameState) -> void:
	for id in state.npcs.keys():
		var npc: Dictionary = state.npcs[id]
		if not (npc.get("relationship", null) is Dictionary):
			npc["relationship"] = _default_rel(npc)
		else:
			var rel: Dictionary = npc["relationship"]
			var def := _default_rel(npc)
			for k in def.keys():
				if not rel.has(k):
					rel[k] = def[k]


static func rel(npc: Dictionary) -> Dictionary:
	if not (npc.get("relationship", null) is Dictionary):
		npc["relationship"] = _default_rel(npc)
	return npc["relationship"]


static func score(state: GameState, npc_id: String) -> int:
	if not state.npcs.has(npc_id):
		return 0
	var npc: Dictionary = state.npcs[npc_id]
	if npc.get("relationship", null) is Dictionary:
		return int(npc["relationship"].get("score", npc.get("affinity_player", 0)))
	return int(npc.get("affinity_player", 0))


static func mood(state: GameState, npc_id: String) -> int:
	if not state.npcs.has(npc_id):
		return 55
	return int(rel(state.npcs[npc_id]).get("mood", 55))


static func mood_text(v: int) -> String:
	if v >= 78:
		return "Glowing"
	if v >= 62:
		return "Happy"
	if v >= 45:
		return "Steady"
	if v >= 30:
		return "Irritable"
	return "Furious"


static func label(v: int) -> String:
	return NPCMemory.affinity_label(v)


static func adjust(state: GameState, npc_id: String, delta: int, reason: String = "") -> int:
	if not state.npcs.has(npc_id):
		return 0
	var npc: Dictionary = state.npcs[npc_id]
	var r := rel(npc)
	var before := int(r.score)
	r["score"] = clampi(before + delta, -100, 100)
	npc["affinity_player"] = int(r.score)
	r["mood"] = clampi(int(r.get("mood", 55)) + clampi(delta * 3, -18, 18), 0, 100)
	if delta >= 3 and reason != "":
		NPCMemory.record(state, npc_id, "kindness", reason, delta)
	elif delta <= -3 and reason != "":
		NPCMemory.record(state, npc_id, "conflict", reason, delta)
	# The memory record also adjusts affinity; keep the mirror exactly in sync.
	npc["affinity_player"] = int(r.score)
	if String(npc.get("role", "")) in ["judge", "producer"]:
		# Judges and producers carry their opinion into your scores.
		npc["mood"] = clampf(1.0 + float(int(r.score)) / 200.0, 0.82, 1.18)
	return int(r.score)


static func schedule_for(state: GameState, npc_id: String) -> Dictionary:
	var role := "default"
	if state.npcs.has(npc_id):
		role = String(state.npcs[npc_id].get("role", "default"))
	var base: Dictionary = SCHEDULES.get(role, SCHEDULES["default"])
	var rng := Util.rng(state.seed_value, "schedule_" + npc_id, state.day)
	var extra: Array = ["in the canteen", "in the hallway", "on the studio floor", "by the stage door", "at the coffee machine"]
	var out: Dictionary = base.duplicate()
	out["afternoon"] = String(base.afternoon) + ", " + String(Util.pick(rng, extra))
	return out


static func location_now(state: GameState, npc_id: String) -> String:
	var sch := schedule_for(state, npc_id)
	return String(sch.get("afternoon", "around"))


static func _used(state: GameState, key: String) -> bool:
	var u: Dictionary = state.flags.get("rel_used", {})
	return bool(u.get("%d|%s" % [state.day, key], false))


static func _mark_used(state: GameState, key: String) -> void:
	if not (state.flags.get("rel_used", null) is Dictionary):
		state.flags["rel_used"] = {}
	state.flags["rel_used"]["%d|%s" % [state.day, key]] = true


static func _log(state: GameState, text: String) -> void:
	if not (state.flags.get("rel_log", null) is Array):
		state.flags["rel_log"] = []
	var log: Array = state.flags["rel_log"]
	log.push_front({"day": state.day, "season": int(state.season.get("number", 1)), "text": text})
	while log.size() > 24:
		log.pop_back()


static func _tone(score_v: int) -> String:
	if score_v >= 25:
		return "warm"
	if score_v <= -15:
		return "cold"
	return "neutral"


static func line_for(state: GameState, npc_id: String, mood_key: String = "") -> String:
	var npc: Dictionary = state.npcs[npc_id]
	var role := String(npc.get("role", "default"))
	var bank: Dictionary = LINES.get(role, LINES["default"])
	var tone := _tone(score(state, npc_id)) if mood_key == "" else mood_key
	var pool: Array = bank.get(tone, bank["neutral"])
	var rng := Util.rng(state.seed_value, "line_%s_%s" % [npc_id, tone], state.day * 11 + int(state.flags.get("rel_seq", 0)))
	state.flags["rel_seq"] = int(state.flags.get("rel_seq", 0)) + 1
	return String(Util.pick(rng, pool))


static func _first_trait(npc: Dictionary) -> String:
	var tr: Array = npc.get("traits", [])
	if tr.is_empty():
		return ""
	return String(tr[0])


static func _has_trait(state: GameState, names: Array) -> bool:
	for t in state.player.get("traits", []):
		if t in names:
			return true
	return false


static func _fail(msg: String) -> Dictionary:
	return {"ok": false, "msg": msg}


static func interact(state: GameState, npc_id: String, action: String, arg: Variant = null) -> Dictionary:
	ensure(state)
	if not state.npcs.has(npc_id):
		return _fail("That person is not around.")
	if not ACTIONS.has(action):
		return _fail("Unknown action.")
	var npc: Dictionary = state.npcs[npc_id]
	var r := rel(npc)
	var spec: Dictionary = ACTIONS[action]
	var cost_ap := int(spec.ap)
	var cost_en := float(spec.energy)
	var cost_money := int(spec.get("money", 0))
	if _used(state, "%s|%s" % [npc_id, action]):
		return _fail("You already did that with %s today." % String(npc.name))
	if cost_ap > 0 and int(state.daily.get("ap", 0)) < cost_ap:
		return _fail("No actions left today. End the day.")
	if float(state.player.energy) < cost_en:
		return _fail("Not enough energy. Rest first.")
	if cost_money > 0 and int(state.player.money) < cost_money:
		return _fail("A gift costs %s. You do not have enough." % Util.money(cost_money))
	var before := int(r.score)
	var msg := ""
	var delta := 0
	var extra := ""
	var role := String(npc.get("role", "contestant"))
	match action:
		"talk":
			var warm := _has_trait(state, ["Charismatic", "People-pleaser", "Empathetic"])
			delta = 2 + (1 if before >= 30 or warm else 0)
			if before <= -30:
				delta = 1
			msg = "%s: \"%s\"" % [String(npc.name), line_for(state, npc_id)]
		"hang_out":
			if before < -15:
				delta = -1
				msg = "%s brushes you off: \"%s\"" % [String(npc.name), line_for(state, npc_id, "cold")]
			else:
				delta = 5 + (1 if role in ["contestant", "host", "stylist", "coach", "mentor"] else 0)
				r["met"] = int(r.get("met", 0)) + 1
				msg = "%s: \"%s\" (%s)" % [String(npc.name), line_for(state, npc_id), location_now(state, npc_id)]
		"train":
			delta = 3
			var st: Dictionary = state.player.stats
			var lowest := "vocal"
			for k in ["vocal", "breath", "dance", "charisma", "nerve"]:
				if float(st[k]) < float(st[lowest]):
					lowest = k
			state.change_stat(lowest, 2.0)
			if role in ["coach", "mentor", "contestant"]:
				delta += 1
			msg = "You train with %s. %s +2. Relationship +%d." % [String(npc.name), String(lowest).capitalize(), delta]
		"advice":
			if before < 0:
				delta = -1
				msg = "%s is not in the mood to help: \"%s\"" % [String(npc.name), line_for(state, npc_id, "cold")]
			else:
				delta = 3
				var bank: Array = ADVICE.get(role, ADVICE["default"])
				var rng := Util.rng(state.seed_value, "advice_" + npc_id, state.day * 5 + before)
				var tip := String(Util.pick(rng, bank))
				state.add_rep(1)
				state.flags["advice"] = {"npc_id": npc_id, "npc_name": String(npc.name), "text": tip, "day": state.day}
				extra = " Advice saved: \"%s\"" % tip
				msg = "%s gives you notes.%s" % [String(npc.name), extra]
		"apologise":
			var had_conflict := NPCMemory.remembers(npc, "argued") or NPCMemory.remembers(npc, "conflict") or NPCMemory.remembers(npc, "declined_me")
			if had_conflict or before < 0:
				delta = 8
				if _first_trait(npc) in ["Stubborn", "Guarded"]:
					delta = 5
				if _has_trait(state, ["Empathetic", "People-pleaser"]):
					delta += 2
				r["mood"] = clampi(int(r.mood) + 10, 0, 100)
				for m in npc.get("memory", []):
					if m.type in ["argued", "conflict", "declined_me"]:
						m["weight"] = 0
				msg = "You apologise to %s. \"%s\"" % [String(npc.name), line_for(state, npc_id)]
			else:
				delta = 1
				msg = "%s laughs: \"There is nothing to apologise for.\"" % String(npc.name)
		"gift":
			if before < -50:
				delta = 2
				msg = "%s takes the gift but stays cold." % String(npc.name)
			elif role in ["judge", "producer"]:
				delta = 3
				state.add_rep(-1)
				if NPCMemory.remembers(npc, "accepted_gift"):
					state.add_scandal(1)
				msg = "%s accepts the gift, but warns you: people talk. Relationship +3, reputation -1." % String(npc.name)
			else:
				delta = 6 + (2 if before >= 20 else 0)
				if _first_trait(npc) in ["Guarded", "Stubborn"]:
					delta -= 2
				msg = "%s loves the gift. \"%s\"" % [String(npc.name), line_for(state, npc_id)]
			r["gifted_day"] = state.day
			NPCMemory.record(state, npc_id, "accepted_gift", "Gave me a gift.", 2)
		"argue":
			delta = -9
			if role in ["judge", "producer", "host"]:
				delta = -11
				state.add_scandal(1)
			if _has_trait(state, ["Dramatic", "Fearless", "Competitive"]):
				state.add_fans(80)
				delta -= 2
			r["argued_day"] = state.day
			r["mood"] = clampi(int(r.mood) - 15, 0, 100)
			state.change_stat("nerve", 1.0)
			NPCMemory.record(state, npc_id, "argued", "We argued backstage.", delta)
			msg = "You argue with %s. The room goes quiet. Relationship %s." % [String(npc.name), Util.signed(delta)]
			if state.player.get("rival_id", "") == "" and role == "contestant":
				state.player["rival_id"] = npc_id
		"negotiate":
			if before < 15:
				delta = -1
				msg = "%s will not negotiate with you yet. Build trust first." % String(npc.name)
			elif role == "manager":
				var gain := 600 + before * 12
				state.add_money(gain, "Negotiated booking: %s" % String(npc.name))
				delta = 2
				msg = "%s finds you a better-paid booking: +%s." % [String(npc.name), Util.money(gain)]
			elif role in ["judge", "producer"]:
				delta = 2
				var tip := String(ADVICE.get(role, ADVICE["default"])[0])
				state.flags["advice"] = {"npc_id": npc_id, "npc_name": String(npc.name), "text": tip, "day": state.day}
				state.add_rep(1)
				msg = "%s tells you what they really score: \"%s\"" % [String(npc.name), tip]
			else:
				delta = 2
				state.add_rep(1)
				msg = "%s agrees to hear you out properly. Reputation +1." % String(npc.name)
			r["negotiated_day"] = state.day
		"romance":
			if int(r.get("romance", 0)) == 1:
				delta = 2
				msg = "You and %s are already close. A quiet moment together is enough." % String(npc.name)
			elif before < 45 or int(r.get("met", 0)) < 3:
				return _fail("%s smiles but keeps a friendly distance. Trust comes first: relationship 45+ and three meetings." % String(npc.name))
			elif String(npc.get("partner_id", "")) != "" or not (role in ["contestant", "mentor", "host", "manager", "coach", "stylist"]):
				return _fail("%s is not open to that. Keep it professional." % String(npc.name))
			else:
				r["romance"] = 1
				r["mood"] = clampi(int(r.mood) + 15, 0, 100)
				delta = 8
				state.player["romance_id"] = npc_id
				state.player["romance_name"] = String(npc.name)
				var rng2 := Util.rng(state.seed_value, "romance_" + npc_id, state.day + before)
				msg = String(Util.pick(rng2, ROMANCE_LINES))
				state.add_feed_post(npc_id, String(npc.name), String(npc.handle), "Some weeks the show gives you more than a stage.", "dating", 900 + rng2.randi_range(0, 800), 120)
				state.add_headline("Backstage whispers about %s and %s." % [String(state.player.name), String(npc.name)], "dating")
	if cost_ap > 0:
		state.spend_ap(cost_ap)
	if cost_en > 0.0:
		state.change_stat("energy", -cost_en)
	if cost_money > 0:
		state.add_money(-cost_money, "Gift for %s" % String(npc.name))
	if delta != 0:
		adjust(state, npc_id, delta, "%s with %s" % [String(spec.label), String(npc.name)])
		NPCAgent.on_player_action(state, npc_id, action, delta)
	_mark_used(state, "%s|%s" % [npc_id, action])
	if delta > 0:
		r["mood"] = clampi(int(r.mood) + 2, 0, 100)
	_log(state, "%s: %s (%s)" % [String(npc.name), action, Util.signed(delta)])
	return {"ok": true, "msg": msg, "delta": delta, "score": int(r.score), "score_before": before, "mood": int(r.mood), "npc_id": npc_id, "action": action, "advice": String(state.flags.get("advice", {}).get("text", "")) if action in ["advice", "negotiate"] else ""}


static func can_interact(state: GameState, npc_id: String, action: String) -> Dictionary:
	if not state.npcs.has(npc_id) or not ACTIONS.has(action):
		return {"ok": false, "why": "Unavailable"}
	if _used(state, "%s|%s" % [npc_id, action]):
		return {"ok": false, "why": "Done today"}
	var spec: Dictionary = ACTIONS[action]
	if int(spec.ap) > int(state.daily.get("ap", 0)):
		return {"ok": false, "why": "No AP"}
	if float(state.player.energy) < float(spec.energy):
		return {"ok": false, "why": "Too tired"}
	if int(spec.get("money", 0)) > int(state.player.money):
		return {"ok": false, "why": "No money"}
	if action == "romance":
		var r := rel(state.npcs[npc_id])
		if int(r.get("romance", 0)) == 0 and (int(r.score) < 45 or int(r.get("met", 0)) < 3):
			return {"ok": false, "why": "Needs trust"}
	return {"ok": true, "why": ""}


static func tick(state: GameState) -> void:
	# Mood drifts back toward steady, and stale daily records are pruned.
	ensure(state)
	for id in state.npcs.keys():
		var r := rel(state.npcs[id])
		var m := int(r.get("mood", 55))
		if m < 55:
			r["mood"] = mini(55, m + 3)
		elif m > 55:
			r["mood"] = maxi(55, m - 2)
	if state.flags.get("rel_used", null) is Dictionary and state.flags["rel_used"].size() > 160:
		state.flags["rel_used"] = {}
