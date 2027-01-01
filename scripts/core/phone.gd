class_name PhoneApp
extends RefCounted
## The fictional in-game phone: contacts, ringing calls with real choices,
## voicemail, SMS threads with quick replies, email threads, call history and
## unread badges. NPC replies are queued and arrive over the next in-game days.
## All numbers, callers and messages are simulated. Nothing leaves the phone.

static func default_phone() -> Dictionary:
	return {"threads": {}, "emails": [], "voicemail": [], "calls": [], "ringing": [], "active": {}, "pending": [], "next_id": 1, "greeted": false, "answered_today": ""}


static func ensure(state: GameState) -> Dictionary:
	if not (state.player.get("phone", null) is Dictionary):
		state.player["phone"] = default_phone()
	var ph: Dictionary = state.player["phone"]
	var def := default_phone()
	for k in def.keys():
		if not ph.has(k) or ph[k] == null:
			ph[k] = def[k]
	if not bool(ph.get("greeted", false)):
		ph["greeted"] = true
		_welcome(state, ph)
	return ph


static func _welcome(state: GameState, ph: Dictionary) -> void:
	var host_id := String(state.season.get("host", ""))
	if host_id != "" and state.npcs.has(host_id):
		var host: Dictionary = state.npcs[host_id]
		npc_sms(state, host_id, "Welcome to Idol Star, %s! Quick tip from me: the early singers own the room. Any questions, just text back." % String(state.player.name), false)
		ph["threads"][host_id]["msgs"][0]["read"] = true
		_send_email(state, ph, host_id, "Welcome to the season", "You made the audition list. Doors open at 08:00. Bring your ID, your sheet music and your nerve. Reply if you need anything.")
	var prods: Array = state.season.get("producers", [])
	if not prods.is_empty() and state.npcs.has(String(prods[0])):
		var pid := String(prods[0])
		var pn: Dictionary = state.npcs[pid]
		_send_email(state, ph, pid, String(PhoneData.EMAILS["welcome"].subject), "Your producer audition is booked. Sing one song. Two yes votes from three producers earns a golden ticket. Reply below to confirm.", PhoneData.EMAILS["welcome"].options, pid)


static func number_for(npc_id: String) -> String:
	var h := absi(npc_id.hash())
	return "+27 8%d %03d %04d" % [h % 10, (h / 10) % 1000, (h / 10007) % 10000]


static func contact(state: GameState, npc_id: String) -> Dictionary:
	if state.npcs.has(npc_id):
		var npc: Dictionary = state.npcs[npc_id]
		var display := String(npc.get("name", npc_id))
		if npc.get("role", "") == "contestant" and int(npc.get("season", 0)) != int(state.season.get("number", 1)):
			display += " (alumni)"
		return {"id": npc_id, "name": display, "role": String(npc.get("role", "contact")), "number": number_for(npc_id), "affinity": Relationships.score(state, npc_id)}
	return {"id": npc_id, "name": "Unknown", "role": "contact", "number": number_for(npc_id), "affinity": 0}


static func contacts(state: GameState) -> Array:
	var ph := ensure(state)
	var ids: Array = []
	for id in state.season.get("active", []):
		ids.append(id)
	for key in ["judges", "mentors", "producers", "managers"]:
		for id in state.season.get(key, []):
			if not (id in ids) and state.npcs.has(id):
				ids.append(id)
	for key in ["host", "lawyer"]:
		if String(state.season.get(key, "")) != "" and not (state.season[key] in ids):
			ids.append(String(state.season[key]))
	for id in state.season.get("side_npcs", []):
		if not (id in ids) and state.npcs.has(id):
			ids.append(String(id))
	for id in ph.threads.keys():
		if not (id in ids):
			ids.append(id)
	var out: Array = []
	for id in ids:
		if state.npcs.has(id):
			out.append(contact(state, String(id)))
	out.sort_custom(func(a, b): return String(a.role) < String(b.role) if String(a.role) != String(b.role) else String(a.name) < String(b.name))
	return out


static func _thread(ph: Dictionary, npc_id: String, name: String) -> Dictionary:
	if not ph.threads.has(npc_id) or not (ph.threads[npc_id] is Dictionary):
		ph.threads[npc_id] = {"npc_id": npc_id, "name": name, "msgs": []}
	var th: Dictionary = ph.threads[npc_id]
	if not th.has("msgs"):
		th["msgs"] = []
	return th


static func thread(state: GameState, npc_id: String) -> Dictionary:
	var ph := ensure(state)
	var c := contact(state, npc_id)
	return _thread(ph, npc_id, String(c.name))


static func open_thread(state: GameState, npc_id: String) -> void:
	var th := thread(state, npc_id)
	for m in th.msgs:
		m["read"] = true


static func npc_sms(state: GameState, npc_id: String, text: String, unread: bool = true) -> void:
	var ph := ensure(state)
	var c := contact(state, npc_id)
	var th := _thread(ph, npc_id, String(c.name))
	th.msgs.append({"from": "npc", "text": text, "day": state.day, "read": not unread})
	if th.msgs.size() > 40:
		th.msgs = th.msgs.slice(th.msgs.size() - 40)


static func sms_options(state: GameState, npc_id: String) -> Array:
	var role := "default"
	if state.npcs.has(npc_id):
		role = String(state.npcs[npc_id].get("role", "default"))
	var opts: Array = PhoneData.ROLE_SMS.get(role, PhoneData.ROLE_SMS["default"])
	return opts


static func send_sms(state: GameState, npc_id: String, option_idx: int) -> Dictionary:
	var ph := ensure(state)
	var opts := sms_options(state, npc_id)
	if option_idx < 0 or option_idx >= opts.size():
		return {"ok": false, "msg": "Pick a reply first."}
	var opt: Dictionary = opts[option_idx]
	var c := contact(state, npc_id)
	var th := _thread(ph, npc_id, String(c.name))
	open_thread(state, npc_id)
	th.msgs.append({"from": "you", "text": String(opt.text), "day": state.day, "read": true})
	apply_fx(state, npc_id, opt.fx)
	var rng := Util.rng(state.seed_value, "sms_reply", state.day * 13 + npc_id.hash())
	var due := state.day + rng.randi_range(1, 2)
	ph.pending.append({"kind": "sms", "due": due, "npc_id": npc_id, "text": _fill(String(opt.reply), state, npc_id)})
	return {"ok": true, "msg": "Message sent. A reply will arrive in the next day or two.", "due": due}


static func _fill(text: String, state: GameState, npc_id: String) -> String:
	var npc_name := String(state.npcs[npc_id].name) if state.npcs.has(npc_id) else "Someone"
	return text.replace("{player}", String(state.player.name)).replace("{npc}", npc_name)


static func unread_count(state: GameState) -> int:
	var ph := ensure(state)
	var n := 0
	for id in ph.threads.keys():
		for m in ph.threads[id].msgs:
			if String(m.from) == "npc" and not bool(m.read):
				n += 1
	for e in ph.emails:
		if not bool(e.get("read", false)):
			n += 1
	for v in ph.voicemail:
		if not bool(v.get("heard", false)):
			n += 1
	return n


static func missed_calls(state: GameState) -> int:
	var n := 0
	for c in ensure(state).calls:
		if String(c.get("outcome", "")) == "missed" and not bool(c.get("seen", false)):
			n += 1
	return n


static func apply_fx(state: GameState, npc_id: String, fx: Dictionary, reason: String = "Phone") -> void:
	if fx.has("rel") and npc_id != "":
		Relationships.adjust(state, npc_id, int(fx.rel), reason)
	if fx.has("fans"):
		state.add_fans(int(fx.fans))
	if fx.has("like"):
		state.add_like(int(fx.like))
	if fx.has("rep"):
		state.add_rep(int(fx.rep))
	if fx.has("money"):
		state.add_money(int(fx.money), "Phone: %s" % reason)
	if fx.has("scandal"):
		state.add_scandal(int(fx.scandal))
	if fx.has("energy"):
		state.change_stat("energy", float(fx.energy))


# ------------------------------------------------------------------ calls

static func topic_for_role(state: GameState, npc_id: String, rng: RandomNumberGenerator) -> String:
	if not state.npcs.has(npc_id):
		return "check_in"
	var role := String(state.npcs[npc_id].get("role", "contestant"))
	var pool: Array = PhoneData.AUTO_TOPICS_BY_ROLE.get(role, ["check_in"])
	return String(Util.pick(rng, pool))


static func schedule_call(state: GameState, npc_id: String, day_offset: int, topic: String = "") -> void:
	if not state.npcs.has(npc_id):
		return
	var ph := ensure(state)
	var rng := Util.rng(state.seed_value, "sched_call", state.day * 7 + npc_id.hash() + day_offset)
	var t := topic if topic != "" else topic_for_role(state, npc_id, rng)
	ph.pending.append({"kind": "call", "due": state.day + maxi(0, day_offset), "npc_id": npc_id, "topic": t})


static func build_call(state: GameState, npc_id: String, topic: String, seed_n: int = 0) -> Dictionary:
	var c := contact(state, npc_id)
	var bank: Array = PhoneData.CALL_TOPICS.get(topic, PhoneData.CALL_TOPICS["check_in"])
	var tpl: Dictionary = bank[absi(seed_n) % bank.size()]
	var choices: Array = []
	for ch in tpl.choices:
		var fx: Dictionary = ch.fx
		choices.append({"text": _fill(String(ch.text), state, npc_id), "fx": fx.duplicate(true), "reply": _fill(String(ch.reply), state, npc_id)})
	return {"npc_id": npc_id, "name": String(c.name), "role": String(c.role), "topic": topic, "open": _fill(String(tpl.open), state, npc_id), "lines": [{"who": "npc", "text": _fill(String(tpl.open), state, npc_id)}], "choices": choices, "chosen": -1}


static func ringing(state: GameState) -> Array:
	return ensure(state).ringing


static func answer_call(state: GameState) -> Dictionary:
	var ph := ensure(state)
	if ph.ringing.is_empty():
		return {"ok": false, "msg": "No incoming call."}
	var r: Dictionary = ph.ringing[0]
	ph.ringing.remove_at(0)
	var scene := build_call(state, String(r.npc_id), String(r.topic), int(r.seed))
	scene["day"] = state.day
	ph["active"] = scene
	ph.calls.append({"npc_id": String(r.npc_id), "name": String(scene.name), "day": state.day, "direction": "in", "outcome": "answered", "topic": String(r.topic), "seen": true})
	if ph.calls.size() > 50:
		ph.calls = ph.calls.slice(ph.calls.size() - 50)
	return {"ok": true, "scene": scene}


static func decline_call(state: GameState) -> Dictionary:
	var ph := ensure(state)
	if ph.ringing.is_empty():
		return {"ok": false, "msg": "No incoming call."}
	var r: Dictionary = ph.ringing[0]
	ph.ringing.remove_at(0)
	var c := contact(state, String(r.npc_id))
	ph.calls.append({"npc_id": String(r.npc_id), "name": String(c.name), "day": state.day, "direction": "in", "outcome": "declined", "topic": String(r.topic), "seen": true})
	Relationships.adjust(state, String(r.npc_id), -3, "Declined my call")
	if String(r.topic) in PhoneData.VOICEMAILS:
		_leave_voicemail(state, ph, String(r.npc_id), String(r.topic))
	return {"ok": true, "msg": "Call declined. %s will remember that." % String(c.name)}


static func start_outbound_call(state: GameState, npc_id: String) -> Dictionary:
	if not state.npcs.has(npc_id):
		return {"ok": false, "msg": "No number for this contact."}
	var ph := ensure(state)
	if not ph.active.is_empty():
		return {"ok": false, "msg": "Finish the current call first."}
	var scene := build_call(state, npc_id, "outbound", state.day + npc_id.hash())
	scene["day"] = state.day
	ph["active"] = scene
	ph.calls.append({"npc_id": npc_id, "name": String(scene.name), "day": state.day, "direction": "out", "outcome": "answered", "topic": "outbound", "seen": true})
	Relationships.adjust(state, npc_id, 1, "Called me")
	return {"ok": true, "scene": scene}


static func choose_call(state: GameState, idx: int) -> Dictionary:
	var ph := ensure(state)
	var active: Dictionary = ph.get("active", {})
	if active.is_empty():
		return {"ok": false, "msg": "No active call."}
	var choices: Array = active.get("choices", [])
	if idx < 0 or idx >= choices.size() or int(active.get("chosen", -1)) >= 0:
		return {"ok": false, "msg": "Pick one answer."}
	var opt: Dictionary = choices[idx]
	active["chosen"] = idx
	active.lines.append({"who": "you", "text": String(opt.text)})
	active.lines.append({"who": "npc", "text": String(opt.reply)})
	active["result"] = opt.fx.duplicate(true)
	apply_fx(state, String(active.npc_id), opt.fx, "Call about %s" % String(active.topic))
	return {"ok": true, "reply": String(opt.reply), "fx": opt.fx}


static func end_call(state: GameState) -> Dictionary:
	var ph := ensure(state)
	var active: Dictionary = ph.get("active", {})
	var res: Dictionary = active.get("result", {})
	ph["active"] = {}
	if res.is_empty():
		return {"ok": true, "msg": "Call ended. Nothing was decided."}
	return {"ok": true, "msg": "Call ended. %s" % _fx_text(res), "fx": res}


static func _fx_text(fx: Dictionary) -> String:
	var bits: Array = []
	if fx.has("rel"):
		bits.append("Relationship %s" % Util.signed(int(fx.rel)))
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
	return ", ".join(bits) if not bits.is_empty() else "No change."


static func _leave_voicemail(state: GameState, ph: Dictionary, npc_id: String, topic: String) -> void:
	var c := contact(state, npc_id)
	var tpl := String(PhoneData.VOICEMAILS.get(topic, PhoneData.VOICEMAILS["check_in"]))
	ph.voicemail.append({"id": int(ph.next_id), "npc_id": npc_id, "from_name": String(c.name), "topic": topic, "text": _fill(tpl, state, npc_id), "day": state.day, "heard": false})
	ph["next_id"] = int(ph.next_id) + 1
	if ph.voicemail.size() > 30:
		ph.voicemail.pop_front()


static func hear_voicemail(state: GameState, vm_id: int) -> void:
	for v in ensure(state).voicemail:
		if int(v.id) == vm_id:
			v["heard"] = true
			break


# ------------------------------------------------------------------ email

static func _send_email(state: GameState, ph: Dictionary, from_id: String, subject: String, body: String, options: Array = [], template: String = "") -> Dictionary:
	var c := contact(state, from_id)
	var mail := {"id": int(ph.next_id), "from_id": from_id, "from_name": String(c.name), "subject": subject, "body": _fill(body, state, from_id), "day": state.day, "read": false, "options": options.duplicate(true) if not options.is_empty() else PhoneData.EMAILS.get(template, {}).get("options", []).duplicate(true), "template": template, "replied": -1, "thread": []}
	if mail.options.is_empty():
		mail.options = PhoneData.EMAILS["welcome"].options.duplicate(true)
	ph.emails.push_front(mail)
	ph["next_id"] = int(ph.next_id) + 1
	if ph.emails.size() > 24:
		ph.emails.pop_back()
	return mail


static func read_email(state: GameState, email_id: int) -> Dictionary:
	for e in ensure(state).emails:
		if int(e.id) == email_id:
			e["read"] = true
			return e
	return {}


static func reply_email(state: GameState, email_id: int, option_idx: int) -> Dictionary:
	var ph := ensure(state)
	var mail: Dictionary = {}
	for e in ph.emails:
		if int(e.id) == email_id:
			mail = e
			break
	if mail.is_empty():
		return {"ok": false, "msg": "Email not found."}
	if int(mail.get("replied", -1)) >= 0:
		return {"ok": false, "msg": "You already replied to this email."}
	var opts: Array = mail.get("options", [])
	if option_idx < 0 or option_idx >= opts.size():
		return {"ok": false, "msg": "Pick a reply first."}
	var opt: Dictionary = opts[option_idx]
	mail["read"] = true
	mail["replied"] = option_idx
	var from_id := String(mail.from_id)
	mail.thread.append({"from": "you", "text": String(opt.text), "day": state.day})
	apply_fx(state, from_id, opt.fx, "Email: %s" % String(mail.subject))
	var rng := Util.rng(state.seed_value, "email_reply", state.day * 17 + int(mail.id))
	ph.pending.append({"kind": "email", "due": state.day + rng.randi_range(1, 2), "npc_id": from_id, "subject": "Re: " + String(mail.subject), "text": _fill(String(opt.reply), state, from_id)})
	return {"ok": true, "msg": "Reply sent. %s" % _fx_text(opt.fx), "fx": opt.fx, "due": int(ph.pending[ph.pending.size() - 1].due)}


# ------------------------------------------------------------------ daily tick

static func tick(state: GameState) -> void:
	var ph := ensure(state)
	var rng := Util.rng(state.seed_value, "phone_tick", state.day * 31 + int(state.season.number) * 7)
	# Any call still ringing at day end is a missed call with a voicemail.
	for r in ph.ringing:
		var c := contact(state, String(r.npc_id))
		ph.calls.append({"npc_id": String(r.npc_id), "name": String(c.name), "day": state.day, "direction": "in", "outcome": "missed", "topic": String(r.topic), "seen": false})
		_leave_voicemail(state, ph, String(r.npc_id), String(r.topic))
		Relationships.adjust(state, String(r.npc_id), -1, "Missed my call")
	ph["ringing"] = []
	# Deliver anything that was due: NPC replies, emails, scheduled calls.
	var keep: Array = []
	for p in ph.pending:
		if int(p.due) <= state.day:
			_deliver(state, ph, p, rng, keep)
		else:
			keep.append(p)
	ph["pending"] = keep
	# NPCs reach out on their own: calls, texts, emails, rumours, defence.
	_auto_outreach(state, ph, rng)


static func _deliver(state: GameState, ph: Dictionary, p: Dictionary, rng: RandomNumberGenerator, keep: Array) -> void:
	match String(p.kind):
		"sms":
			npc_sms(state, String(p.npc_id), String(p.text))
		"email":
			var tmpl := String(p.get("template", ""))
			var eopts: Array = PhoneData.EMAILS.get(tmpl, {}).get("options", [])
			_send_email(state, ph, String(p.npc_id), String(p.subject), String(p.text), eopts, tmpl)
		"call":
			ph.ringing.append({"npc_id": String(p.npc_id), "name": String(contact(state, String(p.npc_id)).name), "topic": String(p.topic), "seed": int(p.get("seed", rng.randi_range(0, 999)))})


static func _auto_outreach(state: GameState, ph: Dictionary, rng: RandomNumberGenerator) -> void:
	if state.npcs.is_empty():
		return
	var pool: Array = []
	for c in contacts(state):
		if String(c.role) in ["contestant", "judge", "mentor", "host", "manager", "producer", "lawyer"]:
			pool.append(String(c.id))
	if pool.is_empty():
		return
	var count := 1 + (1 if rng.randf() < 0.45 else 0)
	var picked := Util.pick_unique(rng, pool, count)
	for npc_id in picked:
		var id := String(npc_id)
		if not state.npcs.has(id):
			continue
		var npc: Dictionary = state.npcs[id]
		var role := String(npc.get("role", "contestant"))
		var rel := Relationships.score(state, id)
		var roll := rng.randf()
		# Strong feelings produce drama or loyalty, not small talk.
		if rel <= -20 and role == "contestant" and roll < 0.5:
			_spread_rumour(state, ph, npc, rng)
			continue
		if rel >= 30 and roll < 0.4:
			_defend_player(state, npc, rng)
			continue
		var topic := topic_for_role(state, id, rng)
		var kind_roll := rng.randf()
		if kind_roll < 0.40:
			# A text arrives today or tomorrow.
			var opts: Array = PhoneData.ROLE_SMS.get(role, PhoneData.ROLE_SMS["default"])
			var tmpl: Dictionary = Util.pick(rng, opts)
			ph.pending.append({"kind": "sms", "due": state.day + rng.randi_range(0, 1), "npc_id": id, "text": _fill(String(tmpl.text), state, id)})
		elif kind_roll < 0.68:
			# A call rings today (or tomorrow), with a voicemail if missed.
			ph.pending.append({"kind": "call", "due": state.day + rng.randi_range(0, 1), "npc_id": id, "topic": topic, "seed": rng.randi_range(0, 999)})
		elif kind_roll < 0.90:
			var tmpl_key := "notes"
			if role in ["journalist", "host"]:
				tmpl_key = "interview"
			elif role == "fanclub":
				tmpl_key = "fan_club"
			elif role in ["manager", "producer", "lawyer"]:
				tmpl_key = "welcome"
			var ebody := "You have a new message from %s. Reply below." % String(npc.name)
			if tmpl_key == "interview":
				ebody = "The Sunday Voice would like an interview before the next live show. We can send a photographer and run a full page. Are you in?"
			elif tmpl_key == "fan_club":
				ebody = "The fan club has saved some money and wants a decision on how to spend it this week."
			elif tmpl_key == "notes":
				ebody = "I went back over your last performance. There is one fix that will lift your next score. Reply and I will send details."
			ph.pending.append({"kind": "email", "due": state.day + rng.randi_range(0, 2), "npc_id": id, "subject": String(PhoneData.EMAILS[tmpl_key].subject), "text": ebody, "template": tmpl_key})


static func _spread_rumour(state: GameState, ph: Dictionary, npc: Dictionary, rng: RandomNumberGenerator) -> void:
	var lines := ["Sources say %s is 'difficult' backstage.", "Rumour mill: %s thinks the show owes them everything.", "Insiders claim %s refused to thank the band."]
	state.add_headline(String(Util.pick(rng, lines)) % String(state.player.name), "gossip")
	state.add_scandal(1)
	state.add_like(-1)
	state.add_feed_post(String(npc.id), String(npc.name), String(npc.handle), "Some people forget where they came from. I said what I said.", "shade", 400 + rng.randi_range(0, 500), 80)
	ph.pending.append({"kind": "sms", "due": state.day + 1, "npc_id": String(npc.id), "text": "No hard feelings about what I said. It's just the truth."})


static func _defend_player(state: GameState, npc: Dictionary, rng: RandomNumberGenerator) -> void:
	state.add_feed_post(String(npc.id), String(npc.name), String(npc.handle), "I will not hear a bad word about %s. They work harder than anyone in this building." % String(state.player.name), "gratitude", 600 + rng.randi_range(0, 600), 90)
	state.add_like(1)
	state.add_headline("%s publicly defends %s." % [String(npc.name), String(state.player.name)], "goodwill")
	phone_pending_sms(state, String(npc.id), "I set the record straight for you today. You don't owe me anything.")


static func phone_pending_sms(state: GameState, npc_id: String, text: String) -> void:
	# Queue an SMS for the next day (helper shared by autonomous NPC actions).
	var ph := ensure(state)
	ph.pending.append({"kind": "sms", "due": state.day + 1, "npc_id": npc_id, "text": text})
