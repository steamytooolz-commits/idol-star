extends Control
## The in-game phone: incoming calls with accept/decline, call dialogue with
## real choices, SMS threads with quick replies, email threads, voicemail and
## call history. Everything is fictional and simulated on the device.

var app: Node
var args: Dictionary = {}
var _tab := "threads"
var _npc := ""
var _mail := -1


func _ready() -> void:
	UI.full_rect(self)
	var gs: GameState = app.game
	if gs == null:
		app.show_screen("title")
		return
	_tab = String(args.get("tab", "threads"))
	_npc = String(args.get("npc", ""))
	_mail = int(args.get("mail", -1))
	var ph := PhoneApp.ensure(gs)
	var page := UI.scaffold(app, "Phone", "home", "", "SIMULATED PHONE  |  OFFLINE  |  NO REAL CALLS OR MESSAGES")
	add_child(page.root)
	var c: VBoxContainer = page.content
	if not ph.ringing.is_empty():
		_build_ringing(gs, c)
		return
	if not ph.active.is_empty():
		_build_call(gs, c)
		return
	# Tabs with badges.
	var tabs := [
		["threads", "Messages", _unread_threads(gs)], ["email", "Email", _unread_emails(gs)],
		["voicemail", "Voicemail", _unheard(gs)], ["calls", "Calls", PhoneApp.missed_calls(gs)], ["contacts", "Contacts", 0],
	]
	var row := UI.hbox(4)
	for t in tabs:
		var label := String(t[1])
		if int(t[2]) > 0:
			label += " (%d)" % int(t[2])
		var b := UI.button(label, "primary" if String(t[0]) == _tab else "secondary", 50, 17)
		b.pressed.connect(func(): _go(String(t[0])))
		row.add_child(b)
	c.add_child(row)
	match _tab:
		"threads":
			_build_threads(gs, c)
		"email":
			_build_email(gs, c)
		"voicemail":
			_build_voicemail(gs, c)
		"calls":
			_build_calls(gs, c)
		_:
			_build_contacts(gs, c)


func _go(tab: String, npc: String = "", mail: int = -1) -> void:
	app.show_screen("phone", {"tab": tab, "npc": npc, "mail": mail})


func _unread_threads(gs: GameState) -> int:
	var n := 0
	for id in PhoneApp.ensure(gs).threads.keys():
		for m in PhoneApp.ensure(gs).threads[id].msgs:
			if String(m.from) == "npc" and not bool(m.read):
				n += 1
	return n


func _unread_emails(gs: GameState) -> int:
	var n := 0
	for e in PhoneApp.ensure(gs).emails:
		if not bool(e.get("read", false)):
			n += 1
	return n


func _unheard(gs: GameState) -> int:
	var n := 0
	for v in PhoneApp.ensure(gs).voicemail:
		if not bool(v.get("heard", false)):
			n += 1
	return n


func _build_ringing(gs: GameState, c: VBoxContainer) -> void:
	var r: Dictionary = PhoneApp.ringing(gs)[0]
	var card := UI.panel(UI.SURFACE2, 22, UI.GOLD, 2, 16, 16)
	var v := UI.vbox(8)
	card.add_child(v)
	v.add_child(UI.chip("INCOMING CALL", UI.GOLD))
	v.add_child(UI.label(String(r.name), 32, UI.TEXT, false))
	v.add_child(UI.label("%s  |  %s" % [String(PhoneApp.contact(gs, String(r.npc_id)).number), String(PhoneApp.contact(gs, String(r.npc_id)).role).capitalize()], 20, UI.MUTED, false))
	v.add_child(UI.label("Your phone is ringing. Answer to hear them out, or decline. A declined or missed call lowers the relationship and usually leaves a voicemail.", 20, UI.MUTED, true))
	var row := UI.hbox(8)
	var dec := UI.button("Decline", "danger", 60, 23)
	dec.pressed.connect(func():
		var res := PhoneApp.decline_call(gs)
		app.save_auto()
		Audio.play_sfx("fail")
		app.toast(String(res.get("msg", "")))
		_go(String(_tab)))
	row.add_child(dec)
	var acc := UI.button("Accept", "primary", 60, 24)
	acc.pressed.connect(func():
		var res := PhoneApp.answer_call(gs)
		Audio.play_sfx("click")
		if not bool(res.ok):
			app.toast(String(res.get("msg", "")))
		_go(String(_tab)))
	row.add_child(acc)
	v.add_child(row)
	c.add_child(card)


func _build_call(gs: GameState, c: VBoxContainer) -> void:
	var act: Dictionary = PhoneApp.ensure(gs).active
	var card := UI.panel(UI.SURFACE, 22, Color(UI.CYAN.r, UI.CYAN.g, UI.CYAN.b, 0.4), 1, 16, 14)
	var v := UI.vbox(8)
	card.add_child(v)
	v.add_child(UI.chip("ON A CALL  |  %s" % String(act.get("topic", "chat")).replace("_", " ").to_upper(), UI.CYAN))
	v.add_child(UI.label(String(act.name), 26, UI.TEXT, false))
	for line in act.lines:
		var who := String(line.who)
		var prefix := "You: " if who == "you" else "%s: " % String(act.name)
		var p := UI.panel(UI.SURFACE2 if who == "npc" else Color(0.10, 0.20, 0.25, 1.0), 14, Color(0, 0, 0, 0), 0, 12, 8)
		p.add_child(UI.label(prefix + String(line.text), 20, UI.TEXT, true))
		v.add_child(p)
	if int(act.get("chosen", -1)) < 0:
		v.add_child(UI.label("What do you say?", 19, UI.GOLD, false))
		var choices: Array = act.get("choices", [])
		for i in range(choices.size()):
			var ch: Dictionary = choices[i]
			var b := UI.button("\"%s\"" % String(ch.text), "secondary", 54, 20)
			b.pressed.connect(func():
				var res := PhoneApp.choose_call(gs, i)
				app.save_auto()
				Audio.play_sfx("good" if bool(res.ok) else "fail")
				app.toast(String(res.get("reply", res.get("msg", ""))))
				_go(String(_tab)))
			v.add_child(b)
	else:
		var end_b := UI.button("End Call", "primary", 58, 23)
		end_b.pressed.connect(func():
			var res := PhoneApp.end_call(gs)
			app.save_auto()
			Audio.play_sfx("click")
			app.toast(String(res.get("msg", "Call ended.")))
			_go(String(_tab)))
		v.add_child(end_b)
	c.add_child(card)


func _build_threads(gs: GameState, c: VBoxContainer) -> void:
	if _npc != "" and gs.npcs.has(_npc):
		PhoneApp.open_thread(gs, _npc)
		var th := PhoneApp.thread(gs, _npc)
		var ct := PhoneApp.contact(gs, _npc)
		c.add_child(UI.section(String(ct.name), "%s  |  %s  |  %s (%d)" % [String(ct.role).capitalize(), String(ct.number), Relationships.label(int(ct.affinity)), int(ct.affinity)]))
		var back := UI.small_button("All messages", "ghost")
		back.pressed.connect(func(): _go("threads"))
		c.add_child(back)
		for m in th.msgs:
			var mine := String(m.from) == "you"
			var p := UI.panel(Color(0.10, 0.18, 0.27, 1.0) if mine else UI.SURFACE2, 14, Color(0, 0, 0, 0), 0, 12, 8)
			p.add_child(UI.label(("You: " if mine else "") + String(m.text), 20, UI.TEXT, true))
			c.add_child(p)
		c.add_child(UI.label("Quick replies (a reply arrives in the next day or two):", 19, UI.GOLD, false))
		var opts := PhoneApp.sms_options(gs, _npc)
		for i in range(opts.size()):
			var opt: Dictionary = opts[i]
			var b := UI.button("\"%s\"" % String(opt.text), "secondary", 52, 19)
			b.pressed.connect(func():
				var res := PhoneApp.send_sms(gs, _npc, i)
				app.save_auto()
				Audio.play_sfx("good" if bool(res.ok) else "fail")
				app.toast(String(res.get("msg", "")))
				_go("threads", _npc))
			c.add_child(b)
		return
	var ids: Array = PhoneApp.ensure(gs).threads.keys()
	if ids.is_empty():
		c.add_child(UI.label("No messages yet. Open Contacts to text someone new.", 21, UI.MUTED))
		return
	for id in ids:
		var th: Dictionary = PhoneApp.ensure(gs).threads[id]
		var unread := 0
		for m in th.msgs:
			if String(m.from) == "npc" and not bool(m.read):
				unread += 1
		var last_text := ""
		if not th.msgs.is_empty():
			last_text = String(th.msgs[th.msgs.size() - 1].text)
		var b2 := UI.button("%s%s\n%s" % [String(th.name), ("  [%d NEW]" % unread) if unread > 0 else "", last_text.substr(0, 80)], "secondary", 62, 19)
		b2.pressed.connect(func():
			Audio.play_sfx("click")
			_go("threads", String(id)))
		c.add_child(b2)


func _build_email(gs: GameState, c: VBoxContainer) -> void:
	var emails: Array = PhoneApp.ensure(gs).emails
	if _mail >= 0:
		var mail := PhoneApp.read_email(gs, _mail)
		if mail.is_empty():
			_mail = -1
		else:
			var back := UI.small_button("Inbox", "ghost")
			back.pressed.connect(func(): _go("email"))
			c.add_child(back)
			c.add_child(UI.section(String(mail.subject), "From %s  |  Day %d" % [String(mail.from_name), int(mail.day)]))
			var body := UI.panel(UI.SURFACE, 16, Color(1, 1, 1, 0.06), 1, 14, 10)
			body.add_child(UI.label(String(mail.body), 21, UI.TEXT, true))
			c.add_child(body)
			for t in mail.get("thread", []):
				var p := UI.panel(Color(0.10, 0.18, 0.27, 1.0), 14, Color(0, 0, 0, 0), 0, 12, 8)
				p.add_child(UI.label("You: " + String(t.text), 20, UI.TEXT, true))
				c.add_child(p)
			if int(mail.get("replied", -1)) < 0:
				c.add_child(UI.label("Reply:", 19, UI.GOLD, false))
				var opts: Array = mail.get("options", [])
				for i in range(opts.size()):
					var opt: Dictionary = opts[i]
					var b := UI.button("\"%s\"" % String(opt.text), "secondary", 52, 19)
					b.pressed.connect(func():
						var res := PhoneApp.reply_email(gs, _mail, i)
						app.save_auto()
						Audio.play_sfx("good" if bool(res.ok) else "fail")
						app.toast(String(res.get("msg", "")))
						_go("email", "", _mail))
					c.add_child(b)
			else:
				c.add_child(UI.label("You replied. A follow-up may arrive in the next day or two.", 19, UI.DIM))
			return
	if emails.is_empty():
		c.add_child(UI.label("Inbox is empty.", 21, UI.MUTED))
		return
	for e in emails:
		var unread := not bool(e.get("read", false))
		var b2 := UI.button("%s%s\n%s  |  Day %d" % [("[NEW] " if unread else ""), String(e.subject), String(e.from_name), int(e.day)], "secondary", 60, 19)
		b2.pressed.connect(func():
			Audio.play_sfx("click")
			_go("email", "", int(e.id)))
		c.add_child(b2)


func _build_voicemail(gs: GameState, c: VBoxContainer) -> void:
	var vms: Array = PhoneApp.ensure(gs).voicemail
	if vms.is_empty():
		c.add_child(UI.label("No voicemail. If a call rings out or you decline it, the message lands here.", 21, UI.MUTED))
		return
	for vm in vms:
		if not bool(vm.get("heard", false)):
			PhoneApp.hear_voicemail(gs, int(vm.id))
		var p := UI.panel(UI.SURFACE, 16, Color(1, 1, 1, 0.06), 1, 14, 10)
		var pv := UI.vbox(4)
		p.add_child(pv)
		pv.add_child(UI.label("%s  |  Day %d" % [String(vm.from_name), int(vm.day)], 20, UI.GOLD, false))
		pv.add_child(UI.label(String(vm.text), 20, UI.TEXT, true))
		c.add_child(p)


func _build_calls(gs: GameState, c: VBoxContainer) -> void:
	var calls: Array = PhoneApp.ensure(gs).calls
	if calls.is_empty():
		c.add_child(UI.label("No calls yet.", 21, UI.MUTED))
		return
	for i in range(calls.size() - 1, -1, -1):
		var call: Dictionary = calls[i]
		var line := "%s  |  %s  |  Day %d  |  %s" % [String(call.name), String(call.direction).to_upper(), int(call.day), String(call.outcome).capitalize()]
		var color := UI.GREEN if String(call.outcome) == "answered" else (UI.PINK if String(call.outcome) == "declined" else UI.MUTED)
		c.add_child(UI.label(line, 20, color, true))


func _build_contacts(gs: GameState, c: VBoxContainer) -> void:
	c.add_child(UI.label("Tap Call to ring someone, or Text to open a thread. You get 1 relationship point for calling, and declining or missing a call costs 3.", 19, UI.MUTED, true))
	for ct in PhoneApp.contacts(gs):
		var id := String(ct.id)
		var card := UI.panel(UI.SURFACE, 16, Color(1, 1, 1, 0.06), 1, 12, 8)
		var cv := UI.vbox(4)
		card.add_child(cv)
		cv.add_child(UI.label("%s  -  %s" % [String(ct.name), String(ct.role).capitalize()], 21, UI.TEXT, false))
		cv.add_child(UI.label("%s  |  %s (%d)" % [String(ct.number), Relationships.label(int(ct.affinity)), int(ct.affinity)], 18, UI.MUTED, false))
		var row := UI.hbox(6)
		var call_b := UI.button("Call", "secondary", 46, 19)
		call_b.pressed.connect(func():
			var res := PhoneApp.start_outbound_call(gs, id)
			Audio.play_sfx("click")
			if not bool(res.ok):
				app.toast(String(res.get("msg", "")))
			_go("contacts"))
		row.add_child(call_b)
		var text_b := UI.button("Text", "secondary", 46, 19)
		text_b.pressed.connect(func():
			Audio.play_sfx("click")
			_go("threads", id))
		row.add_child(text_b)
		cv.add_child(row)
		c.add_child(card)
