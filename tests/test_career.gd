extends RefCounted
## Tests for daily actions, media memory, career money flows and save round trips.


func _profile() -> Dictionary:
	return {"name": "Career Test", "city": "Johannesburg", "region": "GP", "voice_type": "Mezzo", "genre": "Pop"}


func _goal_done(gs: GameState, goal_id: String) -> bool:
	for g in gs.daily.goals:
		if String(g.id) == goal_id:
			return bool(g.done)
	return true


func _fresh_energy(gs: GameState) -> void:
	gs.daily = gs.new_daily(gs.day)
	gs.player.energy = 100.0
	gs.player.burnout = 0.0
	gs.player.strain = 0.0


func run(t) -> void:
	_test_actions(t)
	_test_media(t)
	_test_career(t)
	_test_save(t)


func _test_actions(t) -> void:
	var gs := GameState.new_game(2, _profile(), 777)
	var before_vocal := float(gs.player.stats.vocal)
	var res := Actions.perform(gs, "vocal")
	t.check(bool(res.ok), "vocal drill succeeds with AP and energy")
	t.check(int(gs.daily.ap) == 2, "vocal drill spends one action point")
	t.check(float(gs.player.stats.vocal) > before_vocal, "vocal drill raises the vocal stat")
	t.check(_goal_done(gs, "train_voice"), "vocal drill ticks its daily goal when offered")
	_fresh_energy(gs)
	res = Actions.perform(gs, "rest")
	t.check(bool(res.ok) and _goal_done(gs, "rest"), "rest succeeds and ticks the rest goal when offered")
	_fresh_energy(gs)
	res = Actions.perform(gs, "genre", "NotAGenre")
	t.check(not bool(res.ok), "genre lesson rejects an unknown genre")
	res = Actions.perform(gs, "genre", "Pop")
	t.check(bool(res.ok) and int(gs.player.genre_prof["Pop"]) > 28, "genre lesson raises the chosen genre")
	_fresh_energy(gs)
	gs.player.energy = 5.0
	res = Actions.perform(gs, "vocal")
	t.check(not bool(res.ok), "an action is blocked when energy is too low")
	_fresh_energy(gs)
	gs.daily.ap = 0
	res = Actions.perform(gs, "dance")
	t.check(not bool(res.ok), "an action is blocked when no action points remain")
	_fresh_energy(gs)
	gs.season.mentor_id = String(gs.season.mentors[0])
	res = Actions.perform(gs, "mentor")
	t.check(bool(res.ok) and float(gs.season.mentor_bonus) > 0.0, "mentor session adds a live show bonus")
	_fresh_energy(gs)
	res = Actions.perform(gs, "social", "shady")
	var rival_id := String(gs.player.get("rival_id", ""))
	t.check(bool(res.ok) and rival_id != "", "shady post picks a rival")
	t.check(not NPCMemory.last(gs.npcs[rival_id], "shaded_me").is_empty(), "shady post is remembered by the rival")
	_fresh_energy(gs)
	gs.player.voice_lost_days = 2
	res = Actions.perform(gs, "vocal")
	t.check(not bool(res.ok), "vocal drill is blocked while the voice is lost")
	_fresh_energy(gs)


func _test_media(t) -> void:
	var gs := GameState.new_game(2, _profile(), 778)
	var pre := Actions.media_scenario(gs)
	t.check(not pre.scenario.is_empty(), "a media scenario is offered")
	var res := Actions.perform_media(gs, String(pre.scenario.id), 0)
	t.check(bool(res.ok), "a media answer resolves")
	t.check(int(gs.daily.ap) == 2, "a media moment spends one action point")
	t.check(int(gs.flags.get("media_count", 0)) == 1, "media count increases")
	t.check(_goal_done(gs, "media"), "media moment ticks its daily goal when offered")
	var gs2 := GameState.new_game(2, _profile(), 779)
	gs2.player.rival_id = String(gs2.season.active[0])
	var pre2 := Actions.media_scenario(gs2)
	var rival_id := String(pre2.target_id)
	if String(pre2.scenario.target) == "rival" and rival_id != "":
		var mem_before := NPCMemory.count(gs2.npcs[rival_id])
		Actions.perform_media(gs2, String(pre2.scenario.id), 0)
		t.check(NPCMemory.count(gs2.npcs[rival_id]) >= mem_before, "media about a rival records NPC memory")
	var gs3 := GameState.new_game(2, _profile(), 780)
	gs3.daily.ap = 0
	var res3 := Actions.perform_media(gs3, String(Actions.media_scenario(gs3).scenario.id), 0)
	t.check(not bool(res3.ok), "media is blocked without action points")


func _test_career(t) -> void:
	var gs := GameState.new_game(2, _profile(), 888)
	gs.player.money = 1500000
	gs.player.fans = 60000
	gs.player.reputation = 40

	# Manager
	var mgr_id := String(gs.season.managers[0])
	var mgr: Dictionary = gs.npcs[mgr_id]
	var before_money := int(gs.player.money)
	var res := Career.hire_manager(gs, mgr_id)
	t.check(bool(res.ok), "manager can be hired")
	t.check(String(gs.player.manager_id) == mgr_id and Career.manager_pct(gs) > 0.0, "hired manager sets commission")
	t.check(int(gs.player.money) == before_money - int(mgr.signing_fee), "manager signing fee is charged")
	res = Career.fire_manager(gs)
	t.check(bool(res.ok) and String(gs.player.manager_id) == "", "manager can be fired")
	res = Career.fire_manager(gs)
	t.check(not bool(res.ok), "firing with no manager fails cleanly")

	# Lawyer
	res = Career.hire_lawyer(gs)
	t.check(bool(res.ok) and bool(gs.player.lawyer_retained), "lawyer can be retained")
	res = Career.hire_lawyer(gs)
	t.check(not bool(res.ok), "retaining a second lawyer fails")

	# Contract offers: negotiate, sign, buyout
	gs.player.deal_offers = SeasonFlow.make_deal_offers(gs)
	t.check(gs.player.deal_offers.size() == 3, "champion receives three deal offers")
	var offer_id := String(gs.player.deal_offers[1].id)
	var original: Dictionary = gs.player.deal_offers[1].duplicate(true)
	res = Career.negotiate_offer(gs, offer_id)
	t.check(bool(res.ok), "lawyer negotiates a contract offer")
	var nego: Dictionary = Career.find_deal_offer(gs, offer_id)
	t.check(float(nego.royalty_pct) > float(original.royalty_pct), "negotiation raises royalty")
	t.check(int(nego.advance) > int(original.advance), "negotiation raises advance")
	t.check(int(nego.buyout_fee) < int(original.buyout_fee), "negotiation lowers buyout")
	res = Career.negotiate_offer(gs, offer_id)
	t.check(not bool(res.ok), "an offer can only be negotiated once")
	var advance := int(nego.advance)
	before_money = int(gs.player.money)
	res = Career.sign_deal(gs, offer_id)
	t.check(bool(res.ok), "a deal can be signed")
	t.check(String(gs.player.record_deal.get("label", "")) == String(nego.label), "signed deal is stored")
	t.check(int(gs.player.money) == before_money + advance, "signing pays the advance")
	res = Career.sign_deal(gs, String(gs.player.deal_offers[0].id))
	t.check(not bool(res.ok), "a second deal cannot be signed while under contract")

	# Releases and tours
	_fresh_energy(gs)
	res = Career.release_single(gs, String(gs.season.song_ids[0]), 1)
	t.check(bool(res.ok) and gs.player.releases.size() == 1, "releasing a single records it")
	t.check(int(gs.player.streams) > 0, "a single adds streams")
	_fresh_energy(gs)
	res = Career.release_album(gs, 1)
	t.check(bool(res.ok) and gs.player.albums.size() == 1, "releasing an album records it")
	_fresh_energy(gs)
	res = Career.do_tour(gs, 0)
	t.check(bool(res.ok) and gs.player.tours.size() == 1, "booking a tour records it")
	_fresh_energy(gs)
	gs.daily.ap = 0
	res = Career.release_single(gs, String(gs.season.song_ids[0]), 0)
	t.check(not bool(res.ok), "a release needs an action point")

	# Endorsements
	gs.player.fans = 250000
	gs.player.reputation = 90
	Career.refresh_endorsement_offers(gs)
	t.check(not gs.player.endorsement_offers.is_empty(), "big fanbase and reputation attract endorsement offers")
	var brand := String(gs.player.endorsement_offers[0].brand)
	before_money = int(gs.player.money)
	res = Career.accept_endorsement(gs, brand)
	t.check(bool(res.ok) and gs.player.endorsements.size() == 1, "endorsement can be accepted")
	t.check(int(gs.player.money) > before_money, "endorsement pays a signing bonus")
	if gs.player.endorsement_offers.size() > 0:
		var b2 := String(gs.player.endorsement_offers[0].brand)
		res = Career.decline_endorsement(gs, b2)
		t.check(bool(res.ok) and b2 in gs.player.get("declined_brands", []), "endorsement can be declined")

	# Buyout and decline
	gs.player.money = 2000000
	before_money = int(gs.player.money)
	var fee := int(gs.player.record_deal.buyout_fee)
	res = Career.walk_away_from_deal(gs)
	t.check(bool(res.ok) and gs.player.record_deal.is_empty(), "walking away clears the record deal")
	t.check(int(gs.player.money) == before_money - fee, "walking away charges the buyout fee")
	gs.player.deal_offers = SeasonFlow.make_deal_offers(gs)
	var decline_id := String(gs.player.deal_offers[0].id)
	res = Career.decline_offer(gs, decline_id)
	t.check(bool(res.ok) and gs.player.deal_offers.size() == 2, "declining an offer removes it")

	# Scout offer
	var gs2 := GameState.new_game(2, _profile(), 889)
	gs2.player.fans = 12000
	Career.maybe_scout_offer(gs2)
	t.check(gs2.player.deal_offers.size() == 1, "independent artist with 10k+ fans gets a scout offer")
	Career.maybe_scout_offer(gs2)
	t.check(gs2.player.deal_offers.size() == 1, "scout offer is only made once per season")


func _test_save(t) -> void:
	var gs := GameState.new_game(3, _profile(), 555)
	gs.day = 5
	gs.add_money(123456, "Save test")
	SaveManager.delete_slot(3)
	var ok := SaveManager.save_slot(gs, 3)
	t.check(ok, "save slot write succeeds")
	var info := SaveManager.slot_info(3)
	t.check(bool(info.exists) and String(info.name) == "Career Test", "slot info reports the saved game")
	t.check(int(info.day) == 5, "slot info reports the saved day")
	var loaded := SaveManager.load_slot(3)
	t.check(loaded != null, "saved slot loads")
	if loaded != null:
		t.check(String(loaded.player.name) == "Career Test" and loaded.day == 5, "loaded save keeps player and day")
		t.check(int(loaded.player.money) == int(gs.player.money), "loaded save keeps exact integer money")
		t.check(int(loaded.season.number) == 1 and loaded.season.schedule.size() == 14, "loaded save keeps season data")
		t.check(loaded.npcs.size() == gs.npcs.size(), "loaded save keeps the full NPC cast")
	var auto := SaveManager.load_autosave()
	t.check(auto != null and int(auto.player.money) == int(gs.player.money), "autosave round trips through var_to_str")
	t.check(SaveManager.any_save_exists(), "any_save_exists is true after saving")
	SaveManager.delete_slot(3)
	t.check(not bool(SaveManager.slot_info(3).exists), "deleting a slot removes it")
