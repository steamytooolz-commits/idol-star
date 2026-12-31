extends Control
## The living world: social feed and headlines, cast roster, judges and staff, legacy.

var app: Node
var args: Dictionary = {}


func _ready() -> void:
	UI.full_rect(self)
	var gs: GameState = app.game
	if gs == null:
		app.show_screen("title")
		return
	var tab := String(args.get("tab", "feed"))
	var page := UI.scaffold(app, Loc.t("world"), "", "world", "SEASON %d  |  DAY %d" % [int(gs.season.number), gs.day])
	add_child(page.root)
	var c: VBoxContainer = page.content
	var tabs := UI.hbox(5)
	for t in [["feed", Loc.t("feed")], ["roster", Loc.t("roster")], ["judges", Loc.t("judges")], ["legacy", Loc.t("legacy")]]:
		var b := UI.button(String(t[1]), "primary" if tab == t[0] else "secondary", 54, 20)
		b.pressed.connect(func(): app.show_screen("world", {"tab": t[0]}))
		tabs.add_child(b)
	c.add_child(tabs)
	match tab:
		"roster":
			_build_roster(gs, c)
		"judges":
			_build_judges(gs, c)
		"legacy":
			_build_legacy(gs, c)
		_:
			_build_feed(gs, c)


func _build_feed(gs: GameState, c: VBoxContainer) -> void:
	c.add_child(UI.section("Headlines", "Gossip, records, feuds and career moves from around the industry."))
	if gs.headlines.is_empty():
		c.add_child(UI.label("No headlines yet. The season is still warming up.", 21, UI.MUTED))
	for i in range(mini(7, gs.headlines.size())):
		var h: Dictionary = gs.headlines[i]
		var card := UI.panel(UI.SURFACE, 16, Color(1, 1, 1, 0.05), 1, 14, 9)
		var v := UI.vbox(4)
		card.add_child(v)
		v.add_child(UI.label("DAY %d  |  %s" % [int(h.day), String(h.kind).to_upper()], 16, UI.GOLD, false))
		v.add_child(UI.label(String(h.text), 21, UI.TEXT))
		c.add_child(card)
	c.add_child(UI.section("Social Feed", "Contestants, judges, the host and alumni post while you live your life."))
	if gs.feed.is_empty():
		c.add_child(UI.label("The feed is quiet. Advance a day or two.", 21, UI.MUTED))
	for i in range(mini(32, gs.feed.size())):
		var p: Dictionary = gs.feed[i]
		var mine := String(p.author_id) == "player"
		var card2 := UI.panel(UI.SURFACE2 if mine else UI.SURFACE, 16, Color(UI.GOLD.r, UI.GOLD.g, UI.GOLD.b, 0.25) if mine else Color(1, 1, 1, 0.05), 1, 14, 10)
		var pv := UI.vbox(4)
		card2.add_child(pv)
		var ph := UI.hbox(6)
		ph.add_child(UI.label(String(p.author), 21, UI.GOLD if mine else UI.CYAN, false))
		ph.add_child(UI.label(String(p.handle), 18, UI.DIM, false))
		pv.add_child(ph)
		pv.add_child(UI.label(String(p.text), 22, UI.TEXT))
		pv.add_child(UI.label("Day %d  |  %s  |  %s likes  |  %s replies" % [int(p.day), String(p.kind), Util.compact(float(p.likes)), Util.compact(float(p.comments))], 17, UI.DIM))
		c.add_child(card2)


func _build_roster(gs: GameState, c: VBoxContainer) -> void:
	var p: Dictionary = gs.player
	var me := UI.panel(UI.SURFACE2, 18, Color(UI.GOLD.r, UI.GOLD.g, UI.GOLD.b, 0.3), 1)
	var mv := UI.vbox(5)
	me.add_child(mv)
	mv.add_child(UI.label("YOU  -  %s" % String(p.name), 24, UI.GOLD, false))
	mv.add_child(UI.label("%s  |  %s  |  %s  |  %s fans" % [String(p.voice_type), String(p.genre), String(WorldData.REGIONS[p.region].name), Util.compact(float(p.fans))], 19, UI.MUTED))
	mv.add_child(UI.label("Vocal %d  |  Breath %d  |  Dance %d  |  Charisma %d  |  Nerve %d" % [int(p.stats.vocal), int(p.stats.breath), int(p.stats.dance), int(p.stats.charisma), int(p.stats.nerve)], 19, UI.MUTED))
	c.add_child(me)
	c.add_child(UI.section("Active Cast (%d)" % gs.season.active.size(), "Fans, public image, and what each rival remembers about you."))
	var list: Array = gs.active_npcs()
	list.sort_custom(func(a, b): return int(a.fans) > int(b.fans))
	for npc in list:
		var card := _npc_card(gs, npc)
		c.add_child(card)


func _npc_card(gs: GameState, npc: Dictionary) -> PanelContainer:
	var card := UI.panel(UI.SURFACE, 16, Color(1, 1, 1, 0.06), 1, 14, 10)
	var v := UI.vbox(5)
	card.add_child(v)
	var h := UI.hbox(6)
	h.add_child(UI.label(String(npc.name), 23, UI.TEXT, false))
	var free := UI.label("", 1, UI.TEXT, false)
	free.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(free)
	var rid := String(gs.player.get("rival_id", ""))
	h.add_child(UI.chip("%s fans" % Util.compact(float(npc.fans)), UI.GOLD))
	if String(npc.id) == rid:
		h.add_child(UI.chip("YOUR RIVAL", UI.PINK))
	v.add_child(h)
	v.add_child(UI.label("%s  |  %s  |  %s  |  %s  |  age %d" % [String(npc.archetype), String(WorldData.REGIONS[npc.region].name), String(npc.voice_type), String(npc.genre), int(npc.age)], 18, UI.MUTED))
	v.add_child(UI.label("Traits: %s" % ", ".join(npc.traits), 18, UI.CYAN))
	var aff := int(npc.get("affinity_player", 0))
	var mem_text := "No shared history yet."
	if NPCMemory.count(npc) > 0:
		mem_text = String(NPCMemory.summary(npc, 2)[0])
	var mem := UI.label("Thinks of you: %s  |  %s" % [NPCMemory.affinity_label(aff), mem_text], 18, UI.GOLD if aff >= 15 else (UI.RED if aff <= -15 else UI.MUTED))
	v.add_child(mem)
	return card


func _build_judges(gs: GameState, c: VBoxContainer) -> void:
	c.add_child(UI.section("The Judges", "Each judge has a taste, a focus, a favourite, a feud and a memory."))
	for j in gs.judges():
		var card := UI.panel(UI.SURFACE, 18, Color(1, 1, 1, 0.06), 1)
		var v := UI.vbox(5)
		card.add_child(v)
		var h := UI.hbox(6)
		h.add_child(UI.label(String(j.name), 24, UI.GOLD, false))
		v.add_child(h)
		v.add_child(UI.label("%s  |  focus: %s  |  harshness %d%%  |  mood %d%%" % [String(j.archetype), String(j.focus), int(round(float(j.harshness) * 100.0)), int(round(float(j.mood) * 100.0))], 19, UI.MUTED))
		var liked: Array = []
		var disliked: Array = []
		for g in WorldData.GENRES:
			var t := float(j.tastes.get(g, 0))
			if t >= 2:
				liked.append(g)
			elif t <= -2:
				disliked.append(g)
		v.add_child(UI.label("Loves: %s.  Dislikes: %s." % [", ".join(liked) if not liked.is_empty() else "nothing loudly", ", ".join(disliked) if not disliked.is_empty() else "little"], 19, UI.TEXT))
		v.add_child(UI.label(String(j.bias), 19, UI.MUTED))
		var fav_names: Array = []
		for cid in j.favorites.keys():
			if gs.npcs.has(cid):
				var fn: Dictionary = gs.npcs[cid]
				fav_names.append(String(fn.name) + (" (out)" if fn.status == "eliminated" else ""))
		v.add_child(UI.label("Favourites: %s" % (", ".join(fav_names) if not fav_names.is_empty() else "none"), 18, UI.CYAN))
		var feud_name := "none"
		if not j.feuds.is_empty() and gs.npcs.has(String(j.feuds[0])):
			feud_name = String(gs.npcs[String(j.feuds[0])].name)
		v.add_child(UI.label("Feud: %s  |  Catchphrase: \"%s\"" % [feud_name, String(j.catchphrase)], 18, UI.MUTED))
		v.add_child(UI.label("Remembers you: %s (%s)" % [NPCMemory.affinity_label(int(j.affinity_player)), String(NPCMemory.summary(j, 1)[0]) if NPCMemory.count(j) > 0 else "nothing yet"], 18, UI.GOLD if int(j.affinity_player) >= 15 else (UI.RED if int(j.affinity_player) <= -15 else UI.DIM)))
		c.add_child(card)
	c.add_child(UI.section("Host, Mentors and Backstage Team", "The people who keep the show and your career moving."))
	var staff: Array = []
	if gs.npcs.has(String(gs.season.host)):
		staff.append(gs.npcs[String(gs.season.host)])
	for id in gs.season.get("mentors", []):
		if gs.npcs.has(id):
			staff.append(gs.npcs[id])
	for id in gs.season.get("producer_ids", gs.season.get("producers", [])):
		if gs.npcs.has(id):
			staff.append(gs.npcs[id])
	for id in gs.season.get("manager_ids", gs.season.get("managers", [])):
		if gs.npcs.has(id):
			staff.append(gs.npcs[id])
	if gs.npcs.has(String(gs.season.get("lawyer", ""))):
		staff.append(gs.npcs[String(gs.season.get("lawyer", ""))])
	for s in staff:
		var sc := UI.panel(UI.SURFACE, 16, Color(1, 1, 1, 0.05), 1, 14, 9)
		var sv := UI.vbox(4)
		sc.add_child(sv)
		sv.add_child(UI.label("%s  -  %s (%s)" % [String(s.name), String(s.archetype), String(s.role).to_upper()], 21, UI.CYAN))
		sv.add_child(UI.label(String(s.backstory), 19, UI.MUTED))
		c.add_child(sc)


func _build_legacy(gs: GameState, c: VBoxContainer) -> void:
	c.add_child(UI.section("Hall of Winners", "Every season leaves a name behind. Champions return as mentors."))
	if gs.legacy.winners.is_empty():
		c.add_child(UI.label("No champion yet. Season 1 is still writing its story.", 21, UI.MUTED))
	for i in range(gs.legacy.winners.size() - 1, -1, -1):
		var w: Dictionary = gs.legacy.winners[i]
		var card := UI.panel(UI.SURFACE2 if bool(w.is_player) else UI.SURFACE, 16, Color(UI.GOLD.r, UI.GOLD.g, UI.GOLD.b, 0.3) if bool(w.is_player) else Color(1, 1, 1, 0.06), 1)
		var v := UI.vbox(3)
		card.add_child(v)
		v.add_child(UI.label("SEASON %d  -  %s%s" % [int(w.season), String(w.name), "  (YOU)" if bool(w.is_player) else ""], 23, UI.GOLD if bool(w.is_player) else UI.TEXT, false))
		v.add_child(UI.label("%s  |  %s fans at the final" % [String(w.genre), Util.compact(float(w.fans))], 19, UI.MUTED))
		c.add_child(card)
	c.add_child(UI.section("Records"))
	var rec: Dictionary = gs.legacy.records
	var rec_card := UI.panel(UI.SURFACE, 18, Color(1, 1, 1, 0.06), 1)
	var rv := UI.vbox(5)
	rec_card.add_child(rv)
	var hs: Dictionary = rec.get("highest_score", {})
	rv.add_child(UI.label("Highest performance score: %s" % ("%s - %d with \"%s\" (S%d)" % [String(hs.name), int(round(float(hs.value))), String(hs.get("song", "")), int(hs.get("season", 0))] if not hs.is_empty() else "not set yet"), 21, UI.TEXT))
	var hv: Dictionary = rec.get("highest_vote_share", {})
	rv.add_child(UI.label("Highest vote share: %s" % ("%s - %.1f%% (S%d)" % [String(hv.name), float(hv.value) * 100.0, int(hv.get("season", 0))] if not hv.is_empty() else "not set yet"), 21, UI.TEXT))
	var hf: Dictionary = rec.get("biggest_fanbase", {})
	rv.add_child(UI.label("Biggest fanbase: %s" % ("%s - %s fans" % [String(hf.name), Util.compact(float(hf.value))] if not hf.is_empty() else "not set yet"), 21, UI.TEXT))
	c.add_child(rec_card)
	c.add_child(UI.section("Rivalries", "People who remember exactly what you did."))
	if gs.legacy.rivalries.is_empty():
		c.add_child(UI.label("No rivalries yet. Steal a song, shade someone, or beat them when it counts.", 21, UI.MUTED))
	for i in range(gs.legacy.rivalries.size() - 1, -1, -1):
		var r: Dictionary = gs.legacy.rivalries[i]
		c.add_child(UI.label("Season %d, day %d  |  %s  -  %s" % [int(r.season), int(r.day), String(r.name), String(r.reason)], 20, UI.MUTED))
	c.add_child(UI.section("Season History"))
	if gs.history.is_empty():
		c.add_child(UI.label("No finished seasons yet.", 21, UI.MUTED))
	for i in range(gs.history.size() - 1, -1, -1):
		var h: Dictionary = gs.history[i]
		c.add_child(UI.label("Season %d: %s won. Your outcome: %s." % [int(h.season), String(h.winner_name), String(h.get("player_outcome", "unknown")).replace("_", " ")], 20, UI.MUTED))
