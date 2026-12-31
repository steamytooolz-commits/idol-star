extends Control
## Career kit: record deals and fine print, releases, tours, endorsements, manager, lawyer, ledger.

var app: Node
var args: Dictionary = {}


func _ready() -> void:
	UI.full_rect(self)
	var gs: GameState = app.game
	if gs == null:
		app.show_screen("title")
		return
	var page := UI.scaffold(app, Loc.t("career"), "", "career", "SEASON %d  |  DAY %d" % [int(gs.season.number), gs.day])
	add_child(page.root)
	var c: VBoxContainer = page.content
	_build_summary(gs, c)
	_build_deals(gs, c)
	_build_releases(gs, c)
	_build_endorsements(gs, c)
	_build_team(gs, c)
	_build_ledger(gs, c)


func _build_summary(gs: GameState, c: VBoxContainer) -> void:
	var p: Dictionary = gs.player
	var card := UI.panel(UI.SURFACE, 20, Color(1, 1, 1, 0.06), 1)
	var v := UI.vbox(8)
	card.add_child(v)
	var h := UI.hbox(4)
	h.add_child(UI.header_stat(Util.money(int(p.money)), Loc.t("money"), UI.GREEN))
	h.add_child(UI.header_stat(Util.compact(float(p.fans)), Loc.t("fans"), UI.GOLD))
	h.add_child(UI.header_stat(Util.compact(float(p.streams)), "Streams", UI.CYAN))
	h.add_child(UI.header_stat(str(int(p.get("wins", 0))), "Crowns", UI.PINK))
	v.add_child(h)
	var mgr := Career.manager(gs)
	var mgr_txt := "none" if mgr.is_empty() else "%s (%d%%, skill %d%%)" % [String(mgr.name), int(round(float(mgr.pct) * 100.0)), int(round(float(mgr.skill) * 100.0))]
	var deal: Dictionary = p.get("record_deal", {})
	var deal_txt := "Independent" if deal.is_empty() else "%s (royalty %.1f%%)" % [String(deal.label), float(deal.royalty_pct)]
	v.add_child(UI.label("Manager: %s" % mgr_txt, 20, UI.MUTED))
	v.add_child(UI.label("Record deal: %s  |  Lawyer: %s" % [deal_txt, "on retainer" if bool(p.get("lawyer_retained", false)) else "none"], 20, UI.MUTED))
	c.add_child(card)


func _deal_card(d: Dictionary, is_active: bool) -> PanelContainer:
	var p := UI.panel(UI.SURFACE2 if is_active else UI.SURFACE, 18, Color(UI.GOLD.r, UI.GOLD.g, UI.GOLD.b, 0.28) if is_active else Color(1, 1, 1, 0.06), 1)
	var v := UI.vbox(6)
	p.add_child(v)
	v.add_child(UI.label(String(d.label), 25, UI.GOLD if is_active else UI.TEXT, false))
	v.add_child(UI.label("%s  |  %s" % [String(d.get("suit", "Record deal")), "SIGNED" if is_active else "OFFER"], 18, UI.CYAN, false))
	v.add_child(UI.label("Advance %s  |  Royalty %.1f%%  |  %d album(s) in %d year(s)" % [Util.money(int(d.advance)), float(d.royalty_pct), int(d.albums), int(d.term_years)], 21, UI.TEXT))
	v.add_child(UI.label("Walk-away buyout: %s  |  Tours required: %d" % [Util.money(int(d.buyout_fee)), int(d.tour_commitment)], 20, UI.MUTED))
	v.add_child(UI.label("FINE PRINT: 360 clause gives the label %.0f%% of tour, endorsement and merchandise income." % float(d.get("clause_360", 0.0)), 19, UI.PINK if float(d.get("clause_360", 0.0)) > 0.0 else UI.MUTED))
	if bool(d.get("negotiated", false)):
		v.add_child(UI.label("Lawyer-negotiated: +4% royalty, +10% advance, -25% buyout, -3% 360 clause.", 18, UI.GREEN))
	if not is_active:
		var est := MoneyMath.contract_quality(d)
		v.add_child(UI.label("Artist-friendliness: %d/100. Higher is better for you." % int(round(est * 100.0)), 18, UI.MUTED))
	return p


func _build_deals(gs: GameState, c: VBoxContainer) -> void:
	c.add_child(UI.section("Record Deals", "Read the fine print. A big advance can come with a long leash. A lawyer can negotiate each offer once."))
	var deal: Dictionary = gs.player.get("record_deal", {})
	if not deal.is_empty():
		var card := _deal_card(deal, true)
		var v: VBoxContainer = card.get_child(0)
		var b := UI.button("Walk Away / Buy Out for %s" % Util.money(int(deal.buyout_fee)), "danger", 58, 23)
		b.pressed.connect(func():
			app.confirm("Walk away from %s?" % String(deal.label), "You must pay the %s buyout. You will become independent and keep your catalogue." % Util.money(int(deal.buyout_fee)), "Pay and walk away", func():
				var r := Career.walk_away_from_deal(gs)
				if bool(r.ok):
					app.career_done(String(r.msg), "You are independent again")
				else:
					app.toast(String(r.msg))))
		v.add_child(b)
		c.add_child(card)
		if not gs.player.deal_offers.is_empty():
			c.add_child(UI.section("Other Offers Waiting"))
			for o in gs.player.deal_offers:
				c.add_child(_offer_block(gs, o))
		return
	if gs.player.deal_offers.is_empty():
		var note := UI.panel(UI.SURFACE, 18, Color(1, 1, 1, 0.05), 1)
		var nv := UI.vbox(4)
		note.add_child(nv)
		nv.add_child(UI.label("No offer on the table right now.", 22, UI.TEXT))
		nv.add_child(UI.label("Win a season for three contract offers. Independent artists who reach 10 000 fans also attract a scout offer. Release singles to build your fanbase.", 20, UI.MUTED))
		c.add_child(note)
		return
	for o in gs.player.deal_offers:
		c.add_child(_offer_block(gs, o))


func _offer_block(gs: GameState, offer: Dictionary) -> PanelContainer:
	var card := _deal_card(offer, false)
	var v: VBoxContainer = card.get_child(0)
	var row := UI.hbox(8)
	var sign_b := UI.button(Loc.t("sign_deal"), "primary", 58, 23)
	sign_b.pressed.connect(func():
		var r := Career.sign_deal(gs, String(offer.id))
		if bool(r.ok):
			app.career_done(String(r.msg), "Contract signed")
		else:
			app.toast(String(r.msg)))
	row.add_child(sign_b)
	var neg := UI.button("Negotiate" if bool(gs.player.get("lawyer_retained", false)) else "Negotiate (needs lawyer)", "purple" if bool(gs.player.get("lawyer_retained", false)) else "secondary", 58, 21)
	neg.disabled = not bool(gs.player.get("lawyer_retained", false)) or bool(offer.get("negotiated", false))
	neg.pressed.connect(func():
		var r := Career.negotiate_offer(gs, String(offer.id))
		if bool(r.ok):
			app.career_done(String(r.msg), "Offer renegotiated")
		else:
			app.toast(String(r.msg)))
	row.add_child(neg)
	v.add_child(row)
	var walk := UI.button(Loc.t("walk_away"), "ghost", 52, 21)
	walk.pressed.connect(func():
		app.confirm("Walk away from %s?" % String(offer.label), "You decline this offer. There is no penalty, but the offer is gone.", "Walk away", func():
			var r := Career.decline_offer(gs, String(offer.id))
			if bool(r.ok):
				app.career_done(String(r.msg), "Offer declined")
			else:
				app.toast(String(r.msg))))
	v.add_child(walk)
	return card


func _build_releases(gs: GameState, c: VBoxContainer) -> void:
	c.add_child(UI.section("Releases and Tours", "Each action costs 1 action point and energy. Royalties are paid at your current split, after your manager's cut."))
	var row := UI.hbox(6)
	var sgl := UI.button("Release a Single", "primary", 64, 22)
	sgl.pressed.connect(_open_single_song_pick)
	row.add_child(sgl)
	var alb := UI.button("Release an Album", "secondary", 64, 22)
	alb.pressed.connect(_open_album)
	row.add_child(alb)
	c.add_child(row)
	var tour_b := UI.button("Book a Tour", "purple", 60, 23)
	tour_b.pressed.connect(_open_tour)
	c.add_child(tour_b)
	var p: Dictionary = gs.player
	if not p.releases.is_empty():
		c.add_child(UI.label("RECENT SINGLES", 18, UI.GOLD, false))
		for i in range(mini(4, p.releases.size())):
			var r: Dictionary = p.releases[i]
			c.add_child(UI.label("%s  -  %s streams  -  net %s  -  %s" % [String(r.title), Util.compact(float(r.streams)), Util.money(int(r.net)), "profit" if int(r.profit) > 0 else "loss"], 20, UI.MUTED))
	if not p.albums.is_empty():
		c.add_child(UI.label("ALBUMS", 18, UI.GOLD, false))
		for i in range(mini(3, p.albums.size())):
			var a: Dictionary = p.albums[i]
			c.add_child(UI.label("'%s'  -  %s streams  -  net %s" % [String(a.title), Util.compact(float(a.streams)), Util.money(int(a.net))], 20, UI.MUTED))
	if not p.tours.is_empty():
		c.add_child(UI.label("TOURS", 18, UI.GOLD, false))
		for i in range(mini(3, p.tours.size())):
			var t: Dictionary = p.tours[i]
			c.add_child(UI.label("%s  -  %s tickets  -  profit %s" % [String(t.key), Util.compact(float(t.attendance)), Util.money(int(t.profit))], 20, UI.MUTED))


func _open_single_song_pick() -> void:
	var gs: GameState = app.game
	var body := UI.vbox(8)
	body.add_child(UI.label("Pick a song from your current songbook. Quality depends on your vocal and charisma.", 20, UI.MUTED))
	for sid in Career.career_song_ids(gs):
		var s := SongLibrary.get_song(String(sid))
		var b := UI.button("%s  -  %s  |  %s  |  diff %d" % [String(s.title), String(s.genre), String(s.mood), int(s.diff)], "secondary", 54, 21)
		b.pressed.connect(func(): _open_single_budget(String(sid)))
		body.add_child(b)
	app.open_modal("Release a Single", body, [{"text": Loc.t("cancel"), "variant": "ghost"}], {"body_height": 560})


func _open_single_budget(song_id: String) -> void:
	var gs: GameState = app.game
	var s := SongLibrary.get_song(song_id)
	var body := UI.vbox(8)
	body.add_child(UI.label("'%s'  -  %s" % [String(s.title), String(s.genre)], 25, UI.TEXT, false))
	body.add_child(UI.label("Pick a budget. Projection uses your %s fans and a quality of %d/100. A loss is possible; hits build fans." % [Util.compact(float(gs.player.fans)), int(round(Career._release_quality(gs) * 100.0))], 20, UI.MUTED))
	for t in range(3):
		var econ := MoneyMath.single_economics(float(gs.player.fans), Career._release_quality(gs), t, Career.royalty_pct(gs), Career.manager_pct(gs))
		var b := UI.button("%s  -  cost %s  -  ~%s streams  -  projected %s" % [String(MoneyMath.SINGLE_TIERS[t]), Util.money(int(econ.cost)), Util.compact(float(econ.streams)), Util.money(int(round(float(econ.net))))], "primary" if t == 1 else "secondary", 62, 21)
		b.pressed.connect(func():
			var r := Career.release_single(gs, song_id, t)
			if bool(r.ok):
				app.career_done(String(r.msg), "Single released")
			else:
				app.toast(String(r.msg)))
		body.add_child(b)
	app.open_modal("Single Budget", body, [{"text": Loc.t("cancel"), "variant": "ghost"}], {"body_height": 380})


func _open_album() -> void:
	var gs: GameState = app.game
	var body := UI.vbox(8)
	body.add_child(UI.label("Album title: '%s'. Needs at least 800 fans, 1 action point and 15 energy. Signed artists get a small production bonus." % Career.album_title(gs), 20, UI.MUTED))
	for t in range(3):
		var bonus := 0.08 if String(gs.player.get("record_deal", {}).get("label", "")) != "" else 0.0
		var econ := MoneyMath.album_economics(float(gs.player.fans), Career._release_quality(gs, bonus), t, Career.royalty_pct(gs), Career.manager_pct(gs))
		var b := UI.button("%s  -  cost %s  -  ~%s streams  -  projected %s" % [String(MoneyMath.ALBUM_TIERS[t]), Util.money(int(econ.cost)), Util.compact(float(econ.streams)), Util.money(int(round(float(econ.net))))], "primary" if t == 1 else "secondary", 62, 21)
		b.pressed.connect(func():
			var r := Career.release_album(gs, t)
			if bool(r.ok):
				app.career_done(String(r.msg), "Album released")
			else:
				app.toast(String(r.msg)))
		body.add_child(b)
	app.open_modal("Release an Album", body, [{"text": Loc.t("cancel"), "variant": "ghost"}], {"body_height": 420})


func _open_tour() -> void:
	var gs: GameState = app.game
	var body := UI.vbox(8)
	body.add_child(UI.label("Tours pay upfront costs, then ticket revenue. A weak fanbase can mean a loss. Your manager's skill lowers costs and lifts the fill rate.", 20, UI.MUTED))
	for t in range(MoneyMath.TOUR_TIERS.size()):
		var info: Dictionary = MoneyMath.TOUR_TIERS[t]
		var econ := MoneyMath.tour_economics(t, float(gs.player.fans), float(gs.player.reputation), Career.manager_skill(gs))
		var b := UI.button("%s  -  cost %s  -  fill %d%%  -  %s tickets  -  projected %s" % [String(info.key), Util.money(int(econ.cost)), int(round(float(econ.fill) * 100.0)), Util.compact(float(econ.attendance)), Util.money(int(econ.profit))], "primary" if int(econ.profit) > 0 else "secondary", 66, 21)
		b.pressed.connect(func():
			var r := Career.do_tour(gs, t)
			if bool(r.ok):
				app.career_done(String(r.msg), "Tour complete")
			else:
				app.toast(String(r.msg)))
		body.add_child(b)
		body.add_child(UI.label(String(info.blurb), 18, UI.DIM))
	app.open_modal("Book a Tour", body, [{"text": Loc.t("cancel"), "variant": "ghost"}], {"body_height": 480})


func _build_endorsements(gs: GameState, c: VBoxContainer) -> void:
	c.add_child(UI.section("Endorsements", "Brands pay a signing bonus now and weekly instalments. Risky brands can hurt your image if scandal finds you."))
	var p: Dictionary = gs.player
	if not p.endorsements.is_empty():
		for e in p.endorsements:
			var card := UI.panel(UI.SURFACE2, 16, Color(UI.GREEN.r, UI.GREEN.g, UI.GREEN.b, 0.25), 1)
			var v := UI.vbox(3)
			card.add_child(v)
			v.add_child(UI.label("%s  -  %s" % [String(e.brand), String(e.category)], 22, UI.GREEN, false))
			v.add_child(UI.label("Active: %d week(s) left  |  %s this week  |  total %s" % [int(e.weeks_left), Util.money(int(e.weekly) if int(e.weeks_left) > 1 else int(e.last_week)), Util.money(int(e.total))], 19, UI.MUTED))
			c.add_child(card)
	var offers: Array = p.get("endorsement_offers", [])
	if offers.is_empty():
		c.add_child(UI.label("No endorsement offers right now. Grow fans and reputation to attract brands.", 20, UI.MUTED))
	for offer in offers:
		var o: Dictionary = offer
		var sch := MoneyMath.endorsement_schedule(int(o.payout), int(o.weeks))
		var card2 := UI.panel(UI.SURFACE, 18, Color(1, 1, 1, 0.06), 1)
		var v2 := UI.vbox(5)
		card2.add_child(v2)
		v2.add_child(UI.label("%s  -  %s" % [String(o.brand), String(o.category)], 23, UI.TEXT, false))
		v2.add_child(UI.label("%s" % String(o.blurb), 19, UI.MUTED))
		v2.add_child(UI.label("Total %s: %s signing + %s/week for %d weeks  |  Needs %s fans and rep %d" % [Util.money(int(o.payout)), Util.money(int(sch.signing_bonus)), Util.money(int(sch.weekly)), int(sch.weeks), Util.compact(float(o.req_fans)), int(o.req_rep)], 19, UI.CYAN))
		var row := UI.hbox(8)
		var acc := UI.button("Accept", "primary", 54, 22)
		acc.pressed.connect(func():
			var r := Career.accept_endorsement(gs, String(o.brand))
			if bool(r.ok):
				app.career_done(String(r.msg), "Endorsement signed")
			else:
				app.toast(String(r.msg)))
		row.add_child(acc)
		var dec := UI.button("Decline", "ghost", 54, 22)
		dec.pressed.connect(func():
			Career.decline_endorsement(gs, String(o.brand))
			app.toast("Declined %s." % String(o.brand))
			app.save_auto()
			app.refresh_current())
		row.add_child(dec)
		v2.add_child(row)
		c.add_child(card2)


func _build_team(gs: GameState, c: VBoxContainer) -> void:
	c.add_child(UI.section("Manager and Lawyer", "A manager takes a cut of royalties but improves bookings and tours. Fire a manager at any time. A lawyer negotiates contract offers."))
	var current_mgr := Career.manager(gs)
	for id in gs.season.get("manager_ids", gs.season.get("managers", [])):
		if not gs.npcs.has(id):
			continue
		var m: Dictionary = gs.npcs[id]
		var is_cur := String(gs.player.get("manager_id", "")) == String(id)
		var card := UI.panel(UI.SURFACE2 if is_cur else UI.SURFACE, 16, Color(UI.GOLD.r, UI.GOLD.g, UI.GOLD.b, 0.25) if is_cur else Color(1, 1, 1, 0.05), 1)
		var v := UI.vbox(4)
		card.add_child(v)
		v.add_child(UI.label("%s  -  %s%s" % [String(m.name), String(m.get("title", m.get("archetype", "Manager"))), "  (YOUR MANAGER)" if is_cur else ""], 22, UI.GOLD if is_cur else UI.TEXT, false))
		v.add_child(UI.label("%s" % String(m.backstory), 19, UI.MUTED))
		v.add_child(UI.label("Commission %d%%  |  Booking skill +%d%%  |  Signing fee %s" % [int(round(float(m.pct) * 100.0)), int(round(float(m.skill) * 100.0)), Util.money(int(m.signing_fee))], 19, UI.CYAN))
		if is_cur:
			var fire := UI.button("Fire %s" % String(m.name), "danger", 52, 21)
			fire.pressed.connect(func():
				app.confirm("Fire your manager?", "You lose the booking bonus and keep the commission, but %s may not take your calls." % String(m.name), "Fire", func():
					var r := Career.fire_manager(gs)
					if bool(r.ok):
						app.career_done(String(r.msg), "Manager fired")
					else:
						app.toast(String(r.msg))))
			v.add_child(fire)
		else:
			var hire := UI.button("Hire %s" % String(m.name), "secondary", 52, 21)
			hire.pressed.connect(func():
				var r := Career.hire_manager(gs, String(id))
				if bool(r.ok):
					app.career_done(String(r.msg), "Manager hired")
				else:
					app.toast(String(r.msg)))
			v.add_child(hire)
		c.add_child(card)
	if not current_mgr.is_empty():
		c.add_child(UI.label("Current manager: %s." % String(current_mgr.name), 19, UI.DIM))
	var lid := String(gs.season.get("lawyer", ""))
	if gs.npcs.has(lid):
		var lw: Dictionary = gs.npcs[lid]
		var retained := bool(gs.player.get("lawyer_retained", false))
		var card2 := UI.panel(UI.SURFACE, 16, Color(1, 1, 1, 0.06), 1)
		var v2 := UI.vbox(4)
		card2.add_child(v2)
		v2.add_child(UI.label("%s  -  %s%s" % [String(lw.name), String(lw.get("title", lw.get("archetype", "Lawyer"))), "  (RETAINED)" if retained else ""], 22, UI.GOLD if retained else UI.TEXT, false))
		v2.add_child(UI.label(String(lw.backstory), 19, UI.MUTED))
		v2.add_child(UI.label("Retainer %s. Each contract offer can be negotiated once: +4%% royalty, +10%% advance, -25%% buyout, -3%% 360 clause." % Util.money(int(lw.fee)), 19, UI.CYAN))
		if not retained:
			var ret := UI.button("Retain Lawyer for %s" % Util.money(int(lw.fee)), "secondary", 54, 22)
			ret.pressed.connect(func():
				var r := Career.hire_lawyer(gs)
				if bool(r.ok):
					app.career_done(String(r.msg), "Lawyer retained")
				else:
					app.toast(String(r.msg)))
			v2.add_child(ret)
		c.add_child(card2)


func _build_ledger(gs: GameState, c: VBoxContainer) -> void:
	c.add_child(UI.section("Money Ledger", "Every income and expense is recorded."))
	var ledger: Array = gs.player.get("ledger", [])
	if ledger.is_empty():
		c.add_child(UI.label("No transactions yet.", 20, UI.MUTED))
		return
	var card := UI.panel(UI.SURFACE, 16, Color(1, 1, 1, 0.05), 1)
	var v := UI.vbox(4)
	card.add_child(v)
	var start := maxi(0, ledger.size() - 12)
	for i in range(ledger.size() - 1, start - 1, -1):
		var t: Dictionary = ledger[i]
		var amt := int(t.amount)
		v.add_child(UI.label("Day %d  |  %s%s  |  %s" % [int(t.day), "+" if amt >= 0 else "", Util.money(amt), String(t.reason)], 18, UI.GREEN if amt >= 0 else UI.RED))
	c.add_child(card)
