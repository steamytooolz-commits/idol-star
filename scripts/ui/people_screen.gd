extends Control
## People: every named NPC with relationship score, mood, schedule and memory.
## Talk, hang out, train, ask advice, apologise, gift, argue, negotiate or
## romance. NPCs react to your history and the week's events.

var app: Node
var args: Dictionary = {}


func _ready() -> void:
	UI.full_rect(self)
	var gs: GameState = app.game
	if gs == null:
		app.show_screen("title")
		return
	Relationships.ensure(gs)
	var page := UI.scaffold(app, "People", "home", "", "NPC RELATIONSHIPS  |  MEMORY, MOOD AND SCHEDULE")
	add_child(page.root)
	var c: VBoxContainer = page.content
	c.add_child(UI.label("Every person remembers. Judges and producers carry their opinion of you into your scores (+ up to 4.5, - down to -4.5). Each interaction costs 1 action point and energy unless shown otherwise.", 19, UI.MUTED, true))
	var filter := String(args.get("filter", "all"))
	var row := UI.hbox(6)
	for f in [["all", "Everyone"], ["contestant", "Contestants"], ["judges", "Judges"], ["mentors", "Mentors"], ["industry", "Industry"]]:
		var b := UI.button(String(f[1]), "primary" if String(f[0]) == filter else "secondary", 46, 18)
		b.pressed.connect(func():
			Audio.play_sfx("click")
			app.show_screen("people", {"filter": String(f[0])}))
		row.add_child(b)
	c.add_child(row)
	var shown := 0
	for ct in PhoneApp.contacts(gs):
		var id := String(ct.id)
		if not gs.npcs.has(id):
			continue
		var role := String(ct.role)
		if filter == "contestant" and role != "contestant":
			continue
		if filter == "judges" and role not in ["judge", "producer"]:
			continue
		if filter == "mentors" and role != "mentor":
			continue
		if filter == "industry" and role in ["contestant", "judge", "producer", "mentor"]:
			continue
		if shown >= 28 and filter == "all":
			break
		shown += 1
		_npc_card(gs, String(id), c)
	if shown == 0:
		c.add_child(UI.label("Nobody in this group yet. Side NPCs (coach, stylist, journalist, fan club) arrive with each new season.", 21, UI.MUTED))


func _npc_card(gs: GameState, id: String, c: VBoxContainer) -> void:
	var npc: Dictionary = gs.npcs[id]
	var r := Relationships.rel(npc)
	var sc := int(r.score)
	var color := UI.GREEN if sc >= 15 else (UI.PINK if sc <= -15 else UI.CYAN)
	var card := UI.panel(UI.SURFACE, 18, Color(color.r, color.g, color.b, 0.25), 1, 14, 10)
	var v := UI.vbox(4)
	card.add_child(v)
	var top := UI.hbox(6)
	var nm := String(npc.name)
	if String(npc.get("role", "")) == "contestant" and int(npc.get("season", 0)) != int(gs.season.get("number", 1)):
		nm += " (alumni)"
	top.add_child(UI.label(nm, 23, UI.TEXT, false))
	top.add_child(UI.chip("%s %s (%d)" % [Relationships.label(sc), "", sc], color))
	v.add_child(top)
	var sub := "%s" % String(npc.get("archetype", String(npc.get("role", "")))).capitalize()
	if String(npc.get("arc_label", "")) != "":
		sub += "  |  Arc: %s" % String(npc.arc_label)
	v.add_child(UI.label(sub, 18, UI.GOLD, true))
	var mood_v := Relationships.mood(gs, id)
	v.add_child(UI.label("Mood: %s  |  Met %d time(s)" % [Relationships.mood_text(mood_v), int(r.get("met", 0))], 18, UI.MUTED, true))
	var sch := Relationships.schedule_for(gs, id)
	v.add_child(UI.label("Today: %s  |  %s  |  %s" % [String(sch.morning), String(sch.afternoon), String(sch.evening)], 18, UI.MUTED, true))
	var mem: Array = npc.get("memory", [])
	if not mem.is_empty():
		var last: Dictionary = mem[mem.size() - 1]
		v.add_child(UI.label("Remembers: %s (day %d)" % [String(last.detail), int(last.day)], 18, UI.DIM, true))
	var b := UI.button("Interact with %s" % String(npc.name), "secondary", 48, 20)
	b.pressed.connect(func():
		Audio.play_sfx("click")
		_open_actions(gs, id))
	v.add_child(b)
	c.add_child(card)


func _open_actions(gs: GameState, id: String) -> void:
	var npc: Dictionary = gs.npcs[id]
	var r := Relationships.rel(npc)
	var body := UI.vbox(8)
	body.add_child(UI.label("%s  |  %s (%d)  |  Mood: %s" % [String(npc.name), Relationships.label(int(r.score)), int(r.score), Relationships.mood_text(Relationships.mood(gs, id))], 21, UI.GOLD, true))
	body.add_child(UI.label("%s" % String(npc.get("backstory", "")), 19, UI.MUTED, true))
	if npc.has("goal"):
		body.add_child(UI.label("Goal: %s" % String(npc.goal), 19, UI.MUTED, true))
	body.add_child(UI.label("Action points left today: %d  |  Energy: %d  |  Money: %s" % [int(gs.daily.get("ap", 0)), int(round(float(gs.player.energy))), Util.money(int(gs.player.money))], 18, UI.CYAN, true))
	for key in ["talk", "hang_out", "train", "advice", "apologise", "gift", "argue", "negotiate", "romance"]:
		var spec: Dictionary = Relationships.ACTIONS[key]
		var can := Relationships.can_interact(gs, id, key)
		var cost := []
		if int(spec.ap) > 0:
			cost.append("%d AP" % int(spec.ap))
		if float(spec.energy) > 0.0:
			cost.append("%d EN" % int(spec.energy))
		if int(spec.get("money", 0)) > 0:
			cost.append(Util.money(int(spec.money)))
		var label := "%s  (%s)" % [String(spec.label), " + ".join(cost) if not cost.is_empty() else "free"]
		var b := UI.button(label + "\n" + String(spec.desc), "primary" if bool(can.ok) else "secondary", 58, 18)
		b.disabled = not bool(can.ok)
		if not bool(can.ok):
			b.text = "%s  -  %s" % [String(spec.label), String(can.why)]
		b.pressed.connect(func():
			var res := Relationships.interact(gs, id, key)
			app.close_modal()
			app.after_action(res)
			if bool(res.get("ok", false)):
				app.toast(String(res.msg)))
		body.add_child(b)
	body.add_child(UI.label("Romance is optional and always tasteful. It needs relationship 45+ and three meetings. Argue and apologise are free but once per day.", 18, UI.DIM, true))
	app.open_modal("Interact", body, [{"text": Loc.t("close"), "variant": "ghost"}], {"body_height": 560})
