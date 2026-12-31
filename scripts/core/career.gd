class_name Career
extends RefCounted
## Post-show and off-stage career: contracts, releases, tours, endorsements,
## manager and lawyer choices. Every action costs one daily action point.


static func _fail(msg: String) -> Dictionary:
	return {"ok": false, "msg": msg}


static func find_deal_offer(state: GameState, offer_id: String) -> Dictionary:
	for o in state.player.get("deal_offers", []):
		if o.id == offer_id:
			return o
	return {}


static func manager(state: GameState) -> Dictionary:
	var id := String(state.player.get("manager_id", ""))
	if id != "" and state.npcs.has(id):
		return state.npcs[id]
	return {}


static func manager_pct(state: GameState) -> float:
	return float(manager(state).get("pct", 0.0))


static func manager_skill(state: GameState) -> float:
	return float(manager(state).get("skill", 0.0))


static func royalty_pct(state: GameState) -> float:
	var deal: Dictionary = state.player.get("record_deal", {})
	if not deal.is_empty():
		return float(deal.get("royalty_pct", 20.0))
	return MoneyMath.INDIE_ROYALTY


static func refresh_endorsement_offers(state: GameState) -> void:
	var active_brands: Array = []
	for e in state.player.get("endorsements", []):
		active_brands.append(String(e.get("brand", "")))
	var declined: Array = state.player.get("declined_brands", [])
	var offers: Array = []
	for b in StoryData.ENDORSEMENT_BRANDS:
		if b.brand in active_brands or b.brand in declined:
			continue
		if MoneyMath.endorsement_eligible(b, float(state.player.fans), float(state.player.reputation)):
			offers.append(b.duplicate(true))
	offers.sort_custom(func(a, b): return int(a.payout) > int(b.payout))
	state.player["endorsement_offers"] = offers.slice(0, 5)


static func maybe_scout_offer(state: GameState) -> void:
	if not state.player.get("deal_offers", []).is_empty() or String(state.player.get("record_deal", {}).get("label", "")) != "":
		return
	if int(state.player.fans) < 10000:
		return
	var flag := "scout_offer_s%d" % int(state.season.number)
	if bool(state.flags.get(flag, false)):
		return
	state.flags[flag] = true
	var rng := Util.rng(state.seed_value, "scout_offer", int(state.season.number))
	var label: String = String(Util.pick(rng, PeopleData.LABELS))
	var advance := int((80000.0 + float(state.player.fans) * 2.0) / 1000.0) * 1000
	var offer := {"id": "scout_s%d" % int(state.season.number), "label": label, "suit": "Scout offer", "advance": advance, "royalty_pct": 24.0, "albums": 1, "term_years": 2, "buyout_fee": 140000, "clause_360": 5.0, "tour_commitment": 0, "season": int(state.season.number), "negotiated": false, "signed": false}
	state.player.deal_offers.append(offer)
	state.add_news("Label scouts circle %s after a surge in fans." % state.player.name, "signing")
	state.log_career("Scout offer received from %s." % label)


static func negotiate_offer(state: GameState, offer_id: String) -> Dictionary:
	if not bool(state.player.get("lawyer_retained", false)):
		return _fail("Retain a lawyer first. They know which clauses to push.")
	var offer := find_deal_offer(state, offer_id)
	if offer.is_empty():
		return _fail("That offer is no longer on the table.")
	if bool(offer.get("negotiated", false)):
		return _fail("Your lawyer already squeezed this offer once.")
	offer["royalty_pct"] = minf(40.0, float(offer.royalty_pct) + 4.0)
	offer["advance"] = int(float(offer.advance) * 1.10)
	offer["buyout_fee"] = int(float(offer.buyout_fee) * 0.75)
	offer["clause_360"] = maxf(0.0, float(offer.clause_360) - 3.0)
	offer["negotiated"] = true
	state.log_career("Lawyer negotiated %s's offer: +4%% royalty, +10%% advance, lower buyout." % String(offer.label))
	return {"ok": true, "msg": "Negotiated: royalty +4%, advance +10%, buyout -25%%, 360 clause -3%%."}


static func decline_offer(state: GameState, offer_id: String) -> Dictionary:
	var offer := find_deal_offer(state, offer_id)
	if offer.is_empty():
		return _fail("Offer not found.")
	state.player.deal_offers.erase(offer)
	state.log_career("Walked away from %s's offer." % String(offer.label))
	return {"ok": true, "msg": "You walked away from %s. No penalty, no deal." % String(offer.label)}


static func sign_deal(state: GameState, offer_id: String) -> Dictionary:
	if String(state.player.get("record_deal", {}).get("label", "")) != "":
		return _fail("You already have a record deal. Buy it out before signing another.")
	var offer := find_deal_offer(state, offer_id)
	if offer.is_empty():
		return _fail("Offer not found.")
	var deal: Dictionary = offer.duplicate(true)
	deal["signed_day"] = state.day
	deal["season"] = int(state.season.number)
	state.player["record_deal"] = deal
	state.player.deal_offers.erase(offer)
	state.add_money(int(deal.advance), "Record deal advance: %s" % String(deal.label))
	state.log_career("Signed with %s. Advance R%s at %s%% royalty." % [String(deal.label), str(int(deal.advance)), str(snappedf(float(deal.royalty_pct), 0.1))])
	state.add_news("%s signs with %s." % [state.player.name, String(deal.label)], "signing")
	state.add_feed_post("player", state.player.name, NPCFactory.handle_for(state.player.name), "Signed the papers today. Somebody pinch me. New music is coming.", "signing", 12000, 1500)
	return {"ok": true, "msg": "Signed with %s. Advance %s paid." % [String(deal.label), Util.money(int(deal.advance))]}


static func walk_away_from_deal(state: GameState) -> Dictionary:
	var deal: Dictionary = state.player.get("record_deal", {})
	if deal.is_empty():
		return _fail("You have no record deal to leave.")
	var fee := MoneyMath.buyout_fee(deal)
	if int(state.player.money) < fee:
		return _fail("Buyout costs %s. You have %s. Release music until you can afford it." % [Util.money(fee), Util.money(int(state.player.money))])
	var label := String(deal.label)
	state.add_money(-fee, "Contract buyout: %s" % label)
	state.player["record_deal"] = {}
	state.log_career("Bought out of the %s contract for %s." % [label, Util.money(fee)])
	state.add_news("%s walks away from %s in a %s buyout." % [state.player.name, label, Util.money(fee)], "contract")
	return {"ok": true, "msg": "You walked away from %s and paid the %s buyout." % [label, Util.money(fee)]}


static func hire_lawyer(state: GameState) -> Dictionary:
	if bool(state.player.get("lawyer_retained", false)):
		return _fail("Your lawyer is already on retainer.")
	var lid := String(state.season.get("lawyer", ""))
	if not state.npcs.has(lid):
		return _fail("No lawyer is available this season.")
	var npc: Dictionary = state.npcs[lid]
	var fee := int(npc.get("fee", 1500))
	if int(state.player.money) < fee:
		return _fail("The retainer is %s. You do not have enough." % Util.money(fee))
	state.add_money(-fee, "Lawyer retainer")
	state.player["lawyer_retained"] = true
	state.player["lawyer_id"] = lid
	state.log_career("Retained %s (%s)." % [npc.name, String(npc.get("title", npc.get("archetype", "Lawyer")))])
	return {"ok": true, "msg": "%s is on retainer. You can negotiate every contract offer once." % npc.name}


static func hire_manager(state: GameState, manager_id: String) -> Dictionary:
	if not state.npcs.has(manager_id):
		return _fail("Manager not found.")
	var npc: Dictionary = state.npcs[manager_id]
	if npc.get("role", "") != "manager":
		return _fail("That person is not a manager.")
	if String(state.player.get("manager_id", "")) == manager_id:
		return _fail("%s already manages you." % npc.name)
	var fee := int(npc.get("signing_fee", 0))
	if int(state.player.money) < fee:
		return _fail("Signing fee is %s." % Util.money(fee))
	if fee > 0:
		state.add_money(-fee, "Manager signing fee: %s" % npc.name)
	if String(state.player.get("manager_id", "")) != "":
		state.log_career("Changed managers to %s." % npc.name)
	state.player["manager_id"] = manager_id
	state.log_career("Hired %s (%s): %d%% commission." % [npc.name, String(npc.get("title", npc.get("archetype", "Manager"))), int(round(float(npc.pct) * 100.0))])
	state.add_news("%s hires %s as manager." % [state.player.name, npc.name], "business")
	return {"ok": true, "msg": "%s is now your manager. Commission %d%%, booking skill +%d%%." % [npc.name, int(round(float(npc.pct) * 100.0)), int(round(float(npc.skill) * 100.0))]}


static func fire_manager(state: GameState) -> Dictionary:
	if String(state.player.get("manager_id", "")) == "":
		return _fail("You do not have a manager.")
	var old := manager(state)
	state.player["manager_id"] = ""
	state.log_career("Fired manager %s." % String(old.get("name", "Unknown")))
	return {"ok": true, "msg": "%s is off the team. You will save the commission and lose the bookings." % String(old.get("name", "Your manager"))}


static func career_song_ids(state: GameState) -> Array:
	var ids: Array = []
	if state.season.has("song_ids"):
		ids = state.season.song_ids.duplicate()
	else:
		ids = ["coronation"]
	if int(state.player.get("wins", 0)) > 0 and not ("coronation" in ids):
		ids.append("coronation")
	return ids


static func _release_quality(state: GameState, bonus: float = 0.0) -> float:
	var st: Dictionary = state.player.stats
	return clampf(0.32 + float(st.vocal) / 220.0 + float(st.charisma) / 260.0 + bonus, 0.2, 0.98)


static func release_single(state: GameState, song_id: String, tier: int = 1) -> Dictionary:
	if int(state.daily.ap) < 1:
		return _fail("No actions left today. End the day.")
	if float(state.player.energy) < 10.0:
		return _fail("Too tired to promote a single. Rest first.")
	var song := SongLibrary.get_song(song_id)
	var econ := MoneyMath.single_economics(float(state.player.fans), _release_quality(state), tier, royalty_pct(state), manager_pct(state))
	if int(state.player.money) < int(econ.cost):
		return _fail("This release costs %s. You have %s." % [Util.money(int(econ.cost)), Util.money(int(state.player.money))])
	state.spend_ap(1)
	state.change_stat("energy", -10.0)
	state.change_stat("burnout", 2.0)
	state.add_money(-int(econ.cost), "Single production: %s" % song.title)
	state.add_money(int(round(float(econ.net))), "Single royalties: %s" % song.title)
	state.player["streams"] = int(state.player.streams) + int(econ.streams)
	var gain := int(sqrt(float(econ.streams)) * 2.2) + 40
	if float(econ.profit) < 0.0:
		gain = int(gain / 2.0)
	gain += tier * 30
	state.add_fans(gain)
	if float(econ.profit) > 0.0:
		state.add_like(1)
	var rec := {"title": song.title, "song_id": song.id, "streams": int(econ.streams), "cost": int(econ.cost), "net": int(round(float(econ.net))), "profit": int(round(float(econ.profit))), "day": state.day, "season": int(state.season.number), "tier": tier}
	state.player.releases.push_front(rec)
	if state.player.releases.size() > 24:
		state.player.releases.pop_back()
	state.log_career("Released single '%s' (%s streams, net %s)." % [song.title, Util.compact(float(econ.streams)), Util.money(int(round(float(econ.net))))])
	state.add_feed_post("player", state.player.name, NPCFactory.handle_for(state.player.name), "New single '%s' is out now. Turn it up and tell me what you think." % song.title, "release", 800 + int(float(state.player.fans) * 0.3), 90 + gain / 4)
	var hkind := "trend" if float(econ.profit) > 0.0 else "flop"
	state.add_headline(StoryData.HEADLINE_TEMPLATES[hkind].format({"a": state.player.name, "song": song.title}), hkind)
	refresh_endorsement_offers(state)
	return {"ok": true, "msg": "Single released: %s streams, net %s, +%d fans." % [Util.compact(float(econ.streams)), Util.money(int(round(float(econ.net)))), gain], "econ": econ, "fans_gain": gain}


static func album_title(state: GameState) -> String:
	var rng := Util.rng(state.seed_value, "album_title", state.day + state.player.albums.size() * 17)
	return "%s %s" % [String(Util.pick(rng, PeopleData.ALBUM_PREFIX)), String(Util.pick(rng, PeopleData.ALBUM_NOUN))]


static func release_album(state: GameState, tier: int = 1, title: String = "") -> Dictionary:
	if int(state.daily.ap) < 1:
		return _fail("No actions left today. End the day.")
	if float(state.player.energy) < 15.0:
		return _fail("Too tired to make an album. Rest first.")
	if int(state.player.fans) < 800:
		return _fail("You need at least 800 fans before an album makes sense.")
	if title == "":
		title = album_title(state)
	var bonus := 0.08 if String(state.player.get("record_deal", {}).get("label", "")) != "" else 0.0
	var econ := MoneyMath.album_economics(float(state.player.fans), _release_quality(state, bonus), tier, royalty_pct(state), manager_pct(state))
	if int(state.player.money) < int(econ.cost):
		return _fail("This album costs %s. You have %s." % [Util.money(int(econ.cost)), Util.money(int(state.player.money))])
	state.spend_ap(1)
	state.change_stat("energy", -15.0)
	state.change_stat("burnout", 4.0)
	state.add_money(-int(econ.cost), "Album production: %s" % title)
	state.add_money(int(round(float(econ.net))), "Album royalties: %s" % title)
	state.player["streams"] = int(state.player.streams) + int(econ.streams)
	var gain := int(sqrt(float(econ.streams)) * 3.0) + 60
	state.add_fans(gain)
	state.add_rep(2 if float(econ.profit) > 0.0 else 0)
	var rec := {"title": title, "streams": int(econ.streams), "cost": int(econ.cost), "net": int(round(float(econ.net))), "profit": int(round(float(econ.profit))), "day": state.day, "season": int(state.season.number), "tier": tier}
	state.player.albums.push_front(rec)
	if state.player.albums.size() > 12:
		state.player.albums.pop_back()
	state.log_career("Released album '%s' (%s streams, net %s)." % [title, Util.compact(float(econ.streams)), Util.money(int(round(float(econ.net))))])
	state.add_news("Champion or not, %s releases new album '%s'." % [state.player.name, title], "release")
	state.add_feed_post("player", state.player.name, NPCFactory.handle_for(state.player.name), "%s is out now. A whole body of work. I am nervous and proud." % title, "release", 1500 + int(float(state.player.fans) * 0.4), 160 + gain / 3)
	refresh_endorsement_offers(state)
	return {"ok": true, "msg": "Album '%s' released: %s streams, net %s, +%d fans." % [title, Util.compact(float(econ.streams)), Util.money(int(round(float(econ.net)))), gain], "econ": econ, "fans_gain": gain, "title": title}


static func do_tour(state: GameState, tier: int = 0) -> Dictionary:
	if int(state.daily.ap) < 1:
		return _fail("No actions left today. End the day.")
	if float(state.player.energy) < 25.0:
		return _fail("Too tired to tour. Rest first.")
	var econ := MoneyMath.tour_economics(tier, float(state.player.fans), float(state.player.reputation), manager_skill(state))
	if int(state.player.money) < int(econ.cost):
		return _fail("This tour needs %s upfront. You have %s." % [Util.money(int(econ.cost)), Util.money(int(state.player.money))])
	state.spend_ap(1)
	state.change_stat("energy", -25.0)
	state.change_stat("burnout", 6.0)
	state.add_money(-int(econ.cost), "Tour costs: %s" % String(econ.key))
	state.add_money(int(econ.revenue), "Tour revenue: %s" % String(econ.key))
	state.add_fans(int(econ.fans_gain))
	state.add_rep(3 if int(econ.profit) > 0 else -1)
	var rec := {"tier": tier, "key": econ.key, "attendance": int(econ.attendance), "revenue": int(econ.revenue), "cost": int(econ.cost), "profit": int(econ.profit), "fans_gain": int(econ.fans_gain), "day": state.day, "season": int(state.season.number)}
	state.player.tours.push_front(rec)
	if state.player.tours.size() > 12:
		state.player.tours.pop_back()
	state.log_career("%s: %d tickets, profit %s." % [String(econ.key), int(econ.attendance), Util.money(int(econ.profit))])
	if int(econ.profit) > 0:
		state.add_news("%s's %s plays to %s fans." % [state.player.name, String(econ.key), Util.compact(float(econ.attendance))], "tour")
		state.add_feed_post("player", state.player.name, NPCFactory.handle_for(state.player.name), "Thank you to every single person who came out to %s. You were louder than my nerves." % String(econ.key), "gratitude", 2200 + int(econ.attendance), 280)
	else:
		state.add_headline("%s's %s fails to fill seats." % [state.player.name, String(econ.key)], "flop")
	refresh_endorsement_offers(state)
	return {"ok": true, "msg": "%s: %d tickets, profit %s, +%d fans." % [String(econ.key), int(econ.attendance), Util.money(int(econ.profit)), int(econ.fans_gain)], "econ": econ}


static func accept_endorsement(state: GameState, brand: String) -> Dictionary:
	var offer: Dictionary = {}
	for b in state.player.get("endorsement_offers", []):
		if b.brand == brand:
			offer = b
			break
	if offer.is_empty():
		return _fail("That endorsement is not available.")
	if not MoneyMath.endorsement_eligible(offer, float(state.player.fans), float(state.player.reputation)):
		return _fail("You no longer meet the requirements for %s." % brand)
	var sch := MoneyMath.endorsement_schedule(int(offer.payout), int(offer.weeks))
	state.add_money(int(sch.signing_bonus), "Endorsement signing bonus: %s" % brand)
	var active_entry := {"brand": brand, "category": offer.category, "weekly": int(sch.weekly), "last_week": int(sch.last_week), "weeks_left": int(sch.weeks), "risk": int(offer.risk), "total": int(offer.payout)}
	var active: Array = state.player.get("endorsements", [])
	active.append(active_entry)
	state.player["endorsements"] = active
	state.add_fans(int(sqrt(float(offer.payout)) * 8.0))
	state.add_like(1)
	state.log_career("Signed endorsement with %s (%s over %d weeks)." % [brand, Util.money(int(offer.payout)), int(offer.weeks)])
	state.add_feed_post("player", state.player.name, NPCFactory.handle_for(state.player.name), "Proud to partner with %s. More soon." % brand, "signing", 900 + int(float(state.player.fans) * 0.1), 90)
	refresh_endorsement_offers(state)
	return {"ok": true, "msg": "%s signed. %s now, then %s a week for %d weeks." % [brand, Util.money(int(sch.signing_bonus)), Util.money(int(sch.weekly)), int(sch.weeks)]}


static func decline_endorsement(state: GameState, brand: String) -> Dictionary:
	var declined: Array = state.player.get("declined_brands", [])
	if not (brand in declined):
		declined.append(brand)
	state.player["declined_brands"] = declined
	refresh_endorsement_offers(state)
	return {"ok": true, "msg": "You passed on %s." % brand}
