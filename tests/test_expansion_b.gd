extends RefCounted
## Tests for DLC entitlements and billing hooks, the stage plan, daily events,
## media day, fan club, season arcs and twists, the community feed and cloud
## sync merge, DLC gameplay (tour, studio, duets, judges' rivalry, rewards)
## and a full expanded season run.


func _game(seed_value: int = 6060) -> GameState:
	var profile := {"name": "Bongi Test", "city": "Johannesburg", "region": "GP", "voice_type": "Mezzo", "genre": "Pop"}
	return GameState.new_game(1, profile, seed_value)


func _perf(total: float) -> Dictionary:
	var v := clampf(total / 100.0, 0.2, 0.99)
	return {"total": total, "skill": total, "components": {"pitch": v, "timing": v, "breath": v, "dance": v, "emotion": v}, "pitch": v, "timing": v, "breath": v, "dance": v, "emotion": v}


func _clean_dlc() -> void:
	for pid in DLC.pack_ids():
		DLC.revoke(pid)


func run(t) -> void:
	_test_dlc(t)
	_test_stage_plan(t)
	_test_day_events(t)
	_test_community(t)
	_test_arcs(t)
	_test_dlc_gameplay(t)
	_test_full_season(t)
	_clean_dlc()


func _test_dlc(t) -> void:
	_clean_dlc()
	t.check(DLC.PACKS.size() == 5, "the store lists five content packs")
	t.check(not DLC.owns("world_tour") and DLC.all_owned().is_empty(), "no pack is owned by default")
	t.check(DLC.extra_slots() == 0 and SaveManager.slot_count() == 3, "base game has three save slots")
	t.check(Billing.mode() == "test" and Billing.mode_label().contains("TEST MODE"), "billing reports test mode without a Play account")
	t.check(Billing.product_id("rewards") == "idolstar_pack_rewards", "billing maps packs to product ids")
	var bad := DLC.redeem_code("NOPE-123")
	t.check(not bool(bad.ok), "an invalid unlock code is rejected")
	var code := DLC.redeem_code("IDOL-WORLDTOUR-TEST")
	t.check(bool(code.ok) and DLC.owns("world_tour"), "a local test code unlocks its pack")
	t.check(DLC.is_test_unlock("world_tour"), "code unlocks are marked as test unlocks")
	var sale := DLC.pack("world_tour")
	t.check(not String(sale.title).is_empty() and sale.bullets.size() >= 3, "every pack has sales copy and a feature list")
	var rc := DLC.import_receipt_text("{\"pack_id\": \"rewards\", \"test\": true}")
	t.check(bool(rc.ok) and DLC.owns("rewards"), "a receipt file unlocks its pack")
	t.check(DLC.extra_slots() == 1 and SaveManager.slot_count() == 4, "the Rewards Pack adds a fourth save slot")
	var allc := DLC.redeem_code("IDOL-ALLACCESS-TEST")
	t.check(bool(allc.ok) and DLC.all_owned().size() == 5, "the all-access test code unlocks every pack")
	var bought := Billing.purchase("producer_songwriter")
	t.check(bool(bought.ok), "test-mode purchase succeeds")
	DLC.revoke("producer_songwriter")
	var buy2 := Billing.purchase("producer_songwriter")
	t.check(bool(buy2.ok) and bool(buy2.get("test_mode", false)), "a test-mode purchase is marked as test mode")
	var res := Billing.restore()
	t.check(res.size() == 5, "restore returns owned packs")
	# A base save made without packs loads after packs are owned and removed again.
	var gs := _game(111)
	var saved := var_to_str(gs.to_dict())
	_clean_dlc()
	var restored := GameState.from_dict(str_to_var(saved))
	t.check(int(restored.day) == 1 and String(restored.player.name) == "Bongi Test", "DLC changes never break a base save")
	# Full save with DLC state round trips with packs removed.
	var gs2 := _game(112)
	DLC.redeem_code("IDOL-DUETS-TEST")
	DLC.redeem_code("IDOL-PRODUCER-TEST")
	DLCGame.ensure(gs2)
	DLCGame.write_song(gs2, "Test Song", "Pop", "Joyful", "hook", "sing_it_back")
	var text := var_to_str(gs2.to_dict())
	_clean_dlc()
	var loaded := GameState.from_dict(str_to_var(text))
	t.check(loaded.player.studio_songs.size() == 1 and String(loaded.player.studio_songs[0].title) == "Test Song", "studio songs survive a save without the pack")
	t.check(not bool(DLCGame.write_song(loaded, "Locked Song", "Pop", "Joyful", "hook", "sing_it_back").ok), "locked pack features fail softly without the pack")
	_clean_dlc()


func _test_stage_plan(t) -> void:
	var gs := _game(222)
	gs.player.stats.vocal = 70.0
	gs.player.stats.breath = 70.0
	gs.player.stats.dance = 70.0
	gs.player.stats.charisma = 70.0
	gs.player.likeability = 70
	gs.player.fans = 6000
	gs.player.energy = 100.0
	var song := {"genre": "Gospel", "mood": "Tender", "diff": 3}
	var ctx := {"player": gs.player, "song": song, "energy": 100.0, "likeability": 70, "fans": 6000, "is_live": true, "day": gs.day}
	var good := {"arrangement": "Choir", "harmony": "rich", "crowd": "edge", "camera": "close", "props": "lantern", "risk": "bold", "vocals": 5, "dance": 3, "staging": 2}
	var ev_good := StagePlan.evaluate(good, ctx)
	t.check(float(ev_good.bonus) > 3.0 and float(ev_good.bonus) <= 4.5, "a well-matched stage plan gives a strong bounded bonus")
	t.check(ev_good.notes.size() >= 5, "stage plan explains each bonus and penalty")
	var bad := {"arrangement": "Choir", "harmony": "rich", "crowd": "edge", "camera": "chase", "props": "pyro", "risk": "gamble", "vocals": 0, "dance": 0, "staging": 10}
	var weak := gs.player.duplicate(true)
	weak.stats = {"vocal": 40.0, "breath": 40.0, "dance": 40.0, "charisma": 40.0, "nerve": 40.0}
	weak.fans = 100
	weak.likeability = 40
	var ctx_weak := {"player": weak, "song": {"genre": "Pop", "mood": "Upbeat", "diff": 3}, "energy": 30.0, "likeability": 40, "fans": 100, "is_live": true, "day": gs.day}
	var ev_bad := StagePlan.evaluate(bad, ctx_weak)
	t.check(float(ev_bad.bonus) <= 0.0, "a mismatched stage plan lowers the score")
	t.check(float(ev_bad.bonus) >= -2.5, "stage plan penalty is bounded")
	# Acoustic and Choir arrangement rules.
	t.check(float(StagePlan.arrangement_extra("Acoustic", gs.player, song)[0]) > 0.0, "Acoustic rewards good breath")
	t.check(float(StagePlan.arrangement_extra("Choir", gs.player, song)[0]) > 0.0, "Choir rewards good breath on a Gospel song")
	t.check(float(StagePlan.arrangement_extra("Choir", weak, {"genre": "Pop"})[0]) < 0.0, "Choir punishes a weak pop singer")
	t.check(StagePlan.ARRANGEMENTS.has("Acoustic") and StagePlan.ARRANGEMENTS.has("Choir"), "new arrangements exist")
	# Applying a plan changes a performance total once.
	var gs3 := _game(223)
	gs3.player.stats.vocal = 70.0
	gs3.player.stats.breath = 70.0
	gs3.player.stats.dance = 70.0
	gs3.player.stats.charisma = 70.0
	gs3.player.likeability = 70
	gs3.player.fans = 6000
	gs3.player.energy = 100.0
	var ev := Calendar.event_by_id(gs3.season.schedule, "live_1")
	gs3.season["stage_plan"] = {String(ev.id): good}
	var perf := _perf(60.0)
	var before := float(perf.total)
	var res := StagePlan.apply_to_perf(gs3, ev, perf, song)
	t.check(float(perf.total) > before and absf(float(perf.total) - (before + float(res.bonus))) < 0.001, "stage plan bonus is added to the performance")
	t.check(gs3.season.stage_result.has(String(ev.id)), "stage result is stored for feedback")
	var no_plan := _game(224)
	var perf2 := _perf(60.0)
	StagePlan.apply_to_perf(no_plan, Calendar.event_by_id(no_plan.season.schedule, "audition_producers"), perf2, SongLibrary.get_song("glass_mic"))
	t.check(absf(float(perf2.get("stage_bonus", 0.0))) < 0.001, "no stage plan means no bonus and no penalty")
	# Mentor advice bonus is applied on a live show and expires when stale.
	var gs4 := _game(225)
	gs4.flags["advice"] = {"npc_id": "x", "npc_name": "Coach", "text": "Breathe from the floor.", "day": gs4.day}
	var ctx_adv := {"player": gs4.player, "song": song, "energy": 100.0, "fans": 0, "is_live": true, "day": gs4.day, "advice": gs4.flags.advice}
	var ev_plain := StagePlan.evaluate({"arrangement": "Band", "harmony": "none", "crowd": "none", "camera": "none", "props": "none", "risk": "safe", "vocals": 4, "dance": 3, "staging": 3}, ctx_adv)
	ctx_adv["day"] = gs4.day + 5
	var ev_stale := StagePlan.evaluate({"arrangement": "Band", "harmony": "none", "crowd": "none", "camera": "none", "props": "none", "risk": "safe", "vocals": 4, "dance": 3, "staging": 3}, ctx_adv)
	t.check(float(ev_plain.bonus) > float(ev_stale.bonus), "fresh mentor advice adds a bonus and stale advice expires")


func _test_day_events(t) -> void:
	var gs := _game(333)
	var sc := DayEvents.dilemma_for(gs)
	t.check(not sc.is_empty() and sc.choices.size() >= 2, "every day has a morning dilemma with choices")
	t.check(not DayEvents.dilemma_done(gs), "dilemma starts open")
	var r := DayEvents.resolve_dilemma(gs, String(sc.id), 0)
	t.check(bool(r.ok), "a dilemma choice resolves")
	t.check(DayEvents.dilemma_done(gs), "dilemma closes after one choice")
	t.check(not bool(DayEvents.resolve_dilemma(gs, String(sc.id), 0).ok), "dilemma cannot be farmed twice")
	# Media Day: three questions, once per week.
	t.check(DayEvents.media_ready(gs), "Media Day is available in a new week")
	var ms := DayEvents.media_start(gs)
	t.check(bool(ms.ok) and int(gs.daily.ap) == 2, "Media Day costs one action point")
	t.check(not bool(DayEvents.media_start(gs).ok), "Media Day cannot start twice")
	var guard := 0
	var finished := false
	while guard < 5 and not finished:
		guard += 1
		var cur := DayEvents.media_current(gs)
		t.check(not cur.is_empty(), "a Media Day question is shown")
		var ans := DayEvents.media_answer(gs, 1)
		t.check(bool(ans.ok), "a Media Day answer resolves")
		finished = bool(ans.get("done", false))
	t.check(finished and DayEvents.media_ready(gs) == false, "Media Day completes after three questions and locks for the week")
	t.check(not bool(DayEvents.media_start(gs).ok), "Media Day is locked for the rest of the week")
	# Fan club: name, perk, weekly campaign, vote multiplier.
	var gs2 := _game(334)
	var fc := DayEvents.fanclub(gs2)
	t.check(not String(fc.name).is_empty() and int(fc.members) > 0, "a fan club starts with a name and members")
	t.check(not bool(DayEvents.fanclub_rename(gs2, "x").ok), "a too-short fan club name is rejected")
	t.check(bool(DayEvents.fanclub_rename(gs2, "The Bongi Brigade").ok) and String(DayEvents.fanclub(gs2).name) == "The Bongi Brigade", "the fan club can be renamed")
	var base_mult := DayEvents.fanclub_vote_mult(gs2)
	t.check(bool(DayEvents.fanclub_set_perk(gs2, "voting").ok) and DayEvents.fanclub_vote_mult(gs2) > base_mult, "the voting perk raises live vote share")
	var fans_before := int(gs2.player.fans)
	var camp := DayEvents.fanclub_campaign(gs2, "phone_bank")
	t.check(bool(camp.ok) and int(gs2.player.fans) > fans_before, "a fan club campaign adds fans")
	t.check(not bool(DayEvents.fanclub_campaign(gs2, "posters").ok), "only one fan club campaign per week")
	var money_before := int(gs2.player.money)
	gs2.player.money = 100
	gs2.day += 7
	t.check(not bool(DayEvents.fanclub_campaign(gs2, "billboard").ok), "a paid campaign fails when the club has no money")
	gs2.player.money = money_before
	t.check(DayEvents.fanclub_campaign_ready(gs2), "a new week opens a new campaign")


func _test_community(t) -> void:
	var cfg := Community.config()
	t.check(bool(cfg.enabled) == false and String(cfg.url) == "", "cloud sync is off by default with no backend")
	t.check(not Community.sync_enabled(), "sync is disabled by default")
	var bad := Community.set_config(true, "", "")
	t.check(not bool(bad.ok) and not Community.sync_enabled(), "enabling sync without a URL and key is refused")
	var bad2 := Community.set_config(true, "ftp://nope", "key")
	t.check(not bool(bad2.ok), "a bad backend URL is refused")
	var ok := Community.set_config(true, "https://example.supabase.co/", "anon-key")
	t.check(bool(ok.ok) and Community.sync_enabled(), "sync can be enabled with a URL and key")
	var on_cfg := Community.config()
	t.check(String(on_cfg.url) == "https://example.supabase.co", "backend URL is normalised")
	t.check(String(Community.sync_headers(on_cfg).apikey) == "anon-key", "sync headers carry the anon key")
	t.check(Community.supabase_url(on_cfg, "idolstar_scores") == "https://example.supabase.co/rest/v1/idolstar_scores", "sync builds table URLs")
	Community.set_config(false, "", "")
	t.check(not Community.sync_enabled(), "sync can be switched off again and clears the key")
	var gs := _game(444)
	var c := Community.ensure(gs)
	t.check(c.posts.size() >= 4 and c.scores.size() >= 3, "offline community feed and leaderboard are seeded locally")
	var p1 := Community.share_post(gs, "First show tonight. Wish me luck!")
	t.check(bool(p1.ok), "the player can post to the community feed")
	t.check(not bool(Community.share_post(gs, "x").ok), "too-short community posts are rejected")
	var likes_before := 0
	for p in Community.ensure(gs).posts:
		if bool(p.get("is_player", false)) and String(p.text) == "First show tonight. Wish me luck!":
			likes_before = int(p.likes)
	gs.day += 1
	Community.tick(gs)
	Community.tick(gs)
	var likes_after := 0
	for p in Community.ensure(gs).posts:
		if bool(p.get("is_player", false)) and String(p.text) == "First show tonight. Wish me luck!":
			likes_after = int(p.likes)
	t.check(likes_after > likes_before, "community posts gain likes as days pass")
	gs.player["best_score"] = 88.0
	Community.record_score(gs)
	var board := Community.leaderboard(gs)
	var sorted_ok := true
	for i in range(1, board.size()):
		if int(board[i - 1].score) < int(board[i].score):
			sorted_ok = false
	t.check(sorted_ok, "leaderboard is sorted by score")
	t.check(Community.player_rank(gs) >= 1 and Community.player_rank(gs) <= board.size(), "player rank is within the board")
	var payload := Community.remote_payload(gs)
	t.check(payload.scores.size() <= 20 and payload.posts.size() <= 10, "sync payload is capped")
	var remote := {"scores": [{"player_name": "Remote Rival", "city": "Cape Town", "score": 95, "season": 1}, {"player_name": "Remote Rival", "city": "Cape Town", "score": 95, "season": 1}], "posts": [{"post_id": "r1", "author": "Remote Fan", "text": "Hello from the backend", "likes": 7, "day": 3}]}
	var added := Community.merge_remote(gs, remote)
	t.check(added == 2, "remote rows merge once and duplicates are skipped")
	t.check(Community.merge_remote(gs, remote) == 0, "merging the same remote rows again adds nothing")
	var rows := Community.leaderboard(gs)
	t.check(String(rows[0].name) == "Remote Rival", "merged remote scores join the global leaderboard")
	var text := var_to_str(gs.to_dict())
	var loaded := GameState.from_dict(str_to_var(text))
	t.check(Community.leaderboard(loaded).size() == rows.size(), "community data survives save and load")


func _test_arcs(t) -> void:
	var gs := _game(555)
	t.check(gs.season.get("side_npcs", []).size() == 4, "four side NPCs (coach, stylist, journalist, fan club) join each season")
	var roles := {}
	for id in gs.season.side_npcs:
		roles[String(gs.npcs[id].role)] = true
	t.check(roles.has("coach") and roles.has("stylist") and roles.has("journalist") and roles.has("fanclub"), "side NPCs cover coach, stylist, journalist and fan club")
	t.check(gs.season.get("arcs", {}).size() >= 30, "active contestants get story arcs")
	t.check(String(gs.season.get("twist", "")) in ["callback", "focus_group", "judges_song"], "each season has a twist")
	var arc_set := {}
	for cid in gs.season.arcs.keys():
		arc_set[String(gs.season.arcs[cid])] = true
	t.check(arc_set.size() >= 3, "arcs vary across the cast")
	var extra_used := false
	for cid in gs.season.cast:
		if String(gs.npcs[cid].archetype_key) in ["jazz", "punk", "lullaby", "hustler"]:
			extra_used = true
	t.check(extra_used, "new contestant archetypes appear in the cast")
	# Side NPCs are phone contacts and relationship targets.
	var contact_ids := {}
	for c in PhoneApp.contacts(gs):
		contact_ids[String(c.id)] = true
	var side_ok := true
	for id in gs.season.side_npcs:
		if not contact_ids.has(String(id)):
			side_ok = false
	t.check(side_ok, "side NPCs are contacts in the phone")
	var first_side := String(gs.season.side_npcs[0])
	var r := Relationships.interact(gs, first_side, "talk")
	t.check(bool(r.ok), "the player can talk to a side NPC")
	# Twists give their bonus on the right round.
	var gs_cb := _game(556)
	gs_cb.season["twist"] = "callback"
	var aud := Calendar.event_by_id(gs_cb.season.schedule, "audition_producers")
	t.check(float(Arcs.twist_bonus(gs_cb, aud, SongLibrary.get_song("glass_mic"))[0]) > 0.0, "Callback twist gives a bonus on auditions")
	gs_cb.season["twist"] = "focus_group"
	var live := Calendar.event_by_id(gs_cb.season.schedule, "live_1")
	t.check(float(Arcs.twist_bonus(gs_cb, live, SongLibrary.get_song("glass_mic"))[0]) > 0.0, "Focus Group twist gives a bonus on live shows")
	# Two seasons differ in cast, arcs and twist.
	var gs2 := _game(556)
	gs2.season["over"] = true
	gs2.season["winner_id"] = String(gs2.season.active[0])
	SeasonFlow.start_next_season(gs2)
	t.check(int(gs2.season.number) == 2 and gs2.season.get("side_npcs", []).size() == 4, "the next season gets its own side NPCs")
	var diff := 0
	for i in range(mini(gs.season.cast.size(), gs2.season.cast.size())):
		if gs.season.arcs.get(gs.season.cast[i], "") != gs2.season.arcs.get(gs2.season.cast[i], ""):
			diff += 1
	t.check(diff > 10, "arcs differ between seasons")
	for i in range(5):
		gs.day += 1
		Arcs.tick(gs)
	t.check(gs.headlines.size() > 0, "arc beats write headlines and feed posts")


func _test_dlc_gameplay(t) -> void:
	_clean_dlc()
	var gs := _game(666)
	# Without packs all DLC gameplay fails softly.
	t.check(not bool(DLCGame.book_route(gs, ["jhb", "cpt"]).ok), "world tour needs its pack")
	t.check(not bool(DLCGame.release_song(gs, 0).ok), "studio release needs its pack")
	t.check(not bool(DLCGame.start_duet_season(gs).ok), "duet season needs its pack")
	t.check(DLCGame.reward_song("dlc_golden_hour").is_empty(), "reward songs are locked without the pack")
	# World tour.
	DLC.redeem_code("IDOL-WORLDTOUR-TEST")
	t.check(DLCGame.TOUR_CITIES.size() == 12, "twelve tour cities are listed")
	var za_count := 0
	var intl_count := 0
	for c in DLCGame.TOUR_CITIES:
		if bool(c.intl):
			intl_count += 1
		else:
			za_count += 1
	t.check(za_count >= 4 and intl_count >= 4, "tour visits South Africa and the world")
	gs.player.money = 30000
	gs.player.fans = 20000
	gs.player.energy = 100.0
	var money_before := int(gs.player.money)
	var book := DLCGame.book_route(gs, ["jhb", "lon"])
	t.check(bool(book.ok) and int(gs.player.money) == money_before - DLCGame.ROUTE_FEE, "booking a route costs the deposit")
	t.check(not bool(DLCGame.book_route(gs, ["cpt"]).ok), "a second route cannot start while one runs")
	gs.day += 1
	DLCGame.world_tour_tick(gs)
	var wt := DLCGame.tour_status(gs)
	t.check(int(wt.results.size()) == 1 and String(wt.results[0].city) == "Johannesburg", "the first city plays on the next day")
	t.check(int(wt.results[0].attendance) > 0 and int(gs.player.money) > money_before - DLCGame.ROUTE_FEE, "a tour stop earns ticket money")
	gs.day += 1
	DLCGame.world_tour_tick(gs)
	wt = DLCGame.tour_status(gs)
	t.check(int(wt.results.size()) == 2 and bool(wt.active) == false, "the route finishes after its last city")
	t.check(String(wt.results[1].city) == "London" and int(wt.results[1].revenue) > 0, "the international stop plays and earns")
	# Studio pack.
	DLC.redeem_code("IDOL-PRODUCER-TEST")
	DLCGame.ensure(gs)
	gs.daily.ap = 3
	gs.player.money = 20000
	gs.player.energy = 100.0
	var ws := DLCGame.write_song(gs, "Kasi Lights", "Afro-Pop", "Joyful", "hook", "watch_me_rise")
	t.check(bool(ws.ok) and gs.player.studio_songs.size() == 1, "a song can be written in the studio")
	t.check(not bool(DLCGame.write_song(gs, "", "Pop", "Joyful", "hook", "sing_it_back").ok), "a song needs a title")
	var s_index := int(ws.index)
	t.check(not bool(DLCGame.release_song(gs, s_index).ok), "a demo cannot be released before production")
	for i in range(4):
		gs.daily.ap = 3
		gs.player.money = 20000
		gs.player.energy = 100.0
		var pr := DLCGame.produce(gs, s_index)
		t.check(bool(pr.ok), "production step %d works" % (i + 1))
	t.check(bool(gs.player.studio_songs[s_index].ready), "four production steps master the song")
	var q1 := float(gs.player.studio_songs[s_index].quality)
	t.check(q1 > 40.0 and q1 <= 100.0, "finished song quality is in range")
	gs.player.fans = 12000
	var rel := DLCGame.release_song(gs, s_index)
	t.check(bool(rel.ok) and int(rel.position) >= 1, "a mastered song can be released and charts")
	t.check(not bool(DLCGame.release_song(gs, s_index).ok), "a song cannot be released twice")
	t.check(DLCGame.chart(gs).size() >= 1, "releasing a song fills the chart")
	var streams_before := int(gs.player.studio_songs[s_index].streams)
	var days := 0
	while days < 14:
		gs.day += 1
		DLCGame.studio_tick(gs)
		days += 1
	t.check(int(gs.player.studio_songs[s_index].streams) > streams_before, "a released song earns streams as days pass")
	t.check(int(gs.player.studio_songs[s_index].royalties) > 0, "weekly royalties are paid on streams")
	# Duets & Groups.
	DLC.redeem_code("IDOL-DUETS-TEST")
	var gs_duet := _game(667)
	var duet := DLCGame.start_duet_season(gs_duet)
	t.check(bool(duet.ok) and String(gs_duet.season.get("season_type", "")) == "duets", "a duets season starts")
	t.check(String(gs_duet.season.get("duet_partner_id", "")) != "" and not String(gs_duet.season.get("group_name", "")).is_empty(), "a duet partner and group name are chosen")
	var live_ev := Calendar.event_by_id(gs_duet.season.schedule, "live_1")
	var pb := DLCGame.partner_bonus(gs_duet, live_ev)
	t.check(float(pb[0]) > 0.0 and String(pb[1]) != "", "a duet partner adds a pair-performance bonus")
	var perf_d := _perf(60.0)
	DLCGame.on_player_perf(gs_duet, live_ev, perf_d, SongLibrary.get_song("glass_mic"))
	t.check(float(perf_d.total) > 60.0, "the duet bonus is added to a performance")
	var gs_next := _game(668)
	gs_next.season["over"] = true
	gs_next.season["winner_id"] = String(gs_next.season.active[0])
	DLC.redeem_code("IDOL-DUETS-TEST")
	gs_next.player["next_season_type"] = "duets"
	SeasonFlow.start_next_season(gs_next)
	t.check(String(gs_next.season.get("season_type", "")) == "duets" and String(gs_next.season.get("duet_partner_id", "")) != "", "the next season starts as a duets season when requested")
	# Judges & Feuds.
	var gs_j := _game(669)
	t.check(not (gs_j.season.get("judge_rivalry", null) is Dictionary), "judges' rivalry is off without the pack")
	DLC.redeem_code("IDOL-JUDGES-TEST")
	var gs_j2 := GameState.new_game(1, {"name": "Judge Test", "city": "Durban", "region": "KZN", "voice_type": "Soprano", "genre": "Gospel"}, 670)
	SeasonFlow.start_season(gs_j2, 1, 1, "Durban", true)
	t.check(gs_j2.judges().size() == 4, "four judges are still seated with the pack")
	t.check(gs_j2.season.get("judge_rivalry", null) is Dictionary, "the judges' rivalry starts with the pack")
	gs_j2.day = 7
	DLCGame.judge_rivalry_tick(gs_j2)
	var scores := DLCGame.rivalry_scores(gs_j2)
	t.check(scores.size() == 4 and int(scores[0].points) > 0, "judges earn rivalry points each week")
	t.check(String(gs_j2.season.judge_rivalry.get("leader", "")) != "", "a rivalry leader is named")
	# Rewards pack.
	DLC.redeem_code("IDOL-REWARDS-TEST")
	t.check(DLCGame.OUTFITS.size() == 6, "six exclusive outfits exist")
	t.check(not DLCGame.reward_song("dlc_golden_hour").is_empty(), "reward songs unlock with the pack")
	t.check(String(SongLibrary.get_song("dlc_golden_hour").title) == "Golden Hour", "reward songs resolve through the song library")
	var eq := DLCGame.equip_outfit(gs, "stage_royalty")
	t.check(bool(eq.ok) and DLCGame.style_bonus(gs) > 0.0, "equipping an outfit gives a small style bonus")
	t.check(not bool(DLCGame.equip_outfit(gs, "nope").ok), "unknown outfits are rejected")
	_clean_dlc()
	t.check(DLCGame.style_bonus(gs) == 0.0, "style bonus disappears when the pack is gone")
	t.check(String(SongLibrary.get_song("dlc_golden_hour").id) != "dlc_golden_hour", "reward songs fall back safely when locked")


func _drive(t, gs: GameState, ev: Dictionary, total: float) -> Dictionary:
	gs.day = int(ev.day)
	gs.daily = gs.new_daily(gs.day)
	gs.player.energy = 100.0
	var song_id := String(gs.season.song_ids[1])
	if ev.kind == "finale":
		song_id = "coronation"
	var song := SongLibrary.get_song(song_id)
	var perf := _perf(total)
	var result: Dictionary = {}
	match ev.kind:
		"audition_producers", "audition_judges":
			result = SeasonFlow.resolve_audition(gs, ev, perf, song, song_id, ev.kind == "audition_producers")
		"solo", "group", "genre", "showcase":
			result = SeasonFlow.advance_by_judges(gs, ev, perf, song, song_id)
		"live", "finale_theme":
			result = SeasonFlow.run_live_night(gs, ev, perf, song, song_id)
		"results":
			var preview := SeasonFlow.prepare_results(gs, ev)
			if "player" in preview.bottom:
				result = SeasonFlow.finalize_results(gs, ev, _perf(total))
			else:
				result = SeasonFlow.finalize_results(gs, ev)
		"finale":
			result = SeasonFlow.run_finale(gs, ev, perf, song, song_id)
	gs.season.completed.append(ev.id)
	return result


func _test_full_season(t) -> void:
	# A full base season with the expanded day tick running every day.
	var gs := _game(777)
	_clean_dlc()
	var won := false
	for ev in gs.season.schedule:
		if bool(gs.season.over):
			break
		var res := _drive(t, gs, ev, 97.0)
		if ev.kind == "finale":
			won = bool(res.player_won)
	t.check(bool(gs.season.over) and String(gs.season.winner_id) != "", "expanded rules still finish a full base season")
	if won:
		t.check(bool(gs.season.last_result.player_won), "a strong player can still win the crown")
	t.check(gs.history.size() == 1, "expanded season is archived")
	gs.daily.ap = 0
	gs.player.energy = 80.0
	SeasonFlow.end_day(gs, false)
	t.check(gs.day == 19, "end day still advances after a finished season")
	t.check(gs.player.has("phone") and gs.player.has("community") and gs.player.has("fanclub"), "day end initialises phone, community and fan club")
	# A full season with every DLC owned works too.
	for pid in DLC.pack_ids():
		DLC.grant(pid, "test_code", true, "season test")
	var gs2 := _game(778)
	t.check(gs2.season.get("side_npcs", []).size() == 4 and gs2.season.get("judge_rivalry", null) is Dictionary, "DLC season has side NPCs and the judges' rivalry")
	t.check(String(gs2.season.get("twist", "")) != "", "DLC season has a twist")
	var guard := 0
	for ev in gs2.season.schedule:
		if bool(gs2.season.over) or guard > 20:
			break
		guard += 1
		_drive(t, gs2, ev, 95.0)
		if not bool(gs2.season.over):
			gs2.daily.ap = 0
			gs2.player.energy = 90.0
			SeasonFlow.end_day(gs2, false)
	t.check(bool(gs2.season.over), "a full season with all packs completes")
	var text := var_to_str(gs2.to_dict())
	var loaded := GameState.from_dict(str_to_var(text))
	t.check(String(loaded.player.name) == "Bongi Test" and loaded.player.has("phone"), "DLC season save round trips")
	_clean_dlc()
	var loaded2 := GameState.from_dict(str_to_var(text))
	t.check(int(loaded2.day) == int(gs2.day) and int(loaded2.season.number) == int(gs2.season.number), "the same save loads with packs removed")
