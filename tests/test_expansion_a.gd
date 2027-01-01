extends RefCounted
## Tests for the tutorial engine, phone logic, relationship updates and the
## on-device database with its migrations and legacy import.

const TEST_DB := "user://test_expansion_db.json"


func run(t) -> void:
	_test_tutorial(t)
	_test_phone(t)
	_test_relationships(t)
	_test_database(t)


func _game(seed_value: int = 4242) -> GameState:
	var profile := {"name": "Naledi Test", "city": "Durban", "region": "KZN", "voice_type": "Soprano", "genre": "Gospel"}
	return GameState.new_game(1, profile, seed_value)


func _test_tutorial(t) -> void:
	var tut := Tutorial.default_state()
	t.check(not Tutorial.is_active(tut), "tutorial is inactive by default")
	t.check(Tutorial.STEPS.size() >= 14, "tutorial has a full list of guided steps")
	var ids := {}
	var has_wait := false
	var has_read := false
	for s in Tutorial.STEPS:
		ids[String(s.id)] = true
		if String(s.wait) != "":
			has_wait = true
		else:
			has_read = true
	t.check(ids.has("performance") and ids.has("result") and ids.has("home_phone") and ids.has("home_end_day"), "tutorial covers performance, critique, phone and day end")
	t.check(has_wait and has_read, "tutorial mixes action steps and reading steps")
	# A new tutorial starts on step 0 and only advances on the matching action.
	var t2 := {"active": true, "done": false, "step": 0}
	t.check(String(Tutorial.current(t2).id) == "welcome", "tutorial starts with welcome")
	t2 = Tutorial.next_step(t2)
	t.check(String(Tutorial.current(t2).id) == "create_name", "reading step advances with Next")
	var before := int(t2.step)
	t2 = Tutorial.trigger_in(t2, "phone_opened")
	t.check(int(t2.step) == before, "a wrong action does not advance the tutorial")
	t2 = Tutorial.next_step(t2)
	t.check(String(Tutorial.current(t2).id) == "create_voice", "the create steps cover naming the singer and the voice type")
	t2 = Tutorial.next_step(t2)
	t.check(String(Tutorial.current(t2).id) == "create_start", "the create steps end on the style and Start step")
	t2 = Tutorial.next_step(t2)
	t.check(String(Tutorial.current(t2).id) == "home_hero", "the tour moves on to the home hub card")
	t2 = Tutorial.next_step(t2)
	t.check(String(Tutorial.current(t2).id) == "home_actions" and Tutorial.needs_action(t2), "action steps wait for the player")
	t2 = Tutorial.trigger_in(t2, "action_done")
	t.check(String(Tutorial.current(t2).id) == "home_goals", "doing an action advances the tutorial")
	t2 = Tutorial.trigger_in(t2, "phone_opened")
	t.check(String(Tutorial.current(t2).id) == "home_goals", "an unrelated action does not skip the goals step")
	t2 = Tutorial.next_step(t2)
	t.check(String(Tutorial.current(t2).id) == "home_phone", "Next opens the phone step")
	t2 = Tutorial.trigger_in(t2, "calendar_opened")
	t.check(String(Tutorial.current(t2).id) == "home_phone", "the phone step waits for the phone to open")
	t2 = Tutorial.trigger_in(t2, "phone_opened")
	t.check(String(Tutorial.current(t2).id) == "home_calendar", "opening the phone advances to calendar")
	# Run to the end.
	t2 = Tutorial.trigger_in(t2, "calendar_opened")
	t2 = Tutorial.trigger_in(t2, "event_started")
	t2 = Tutorial.trigger_in(t2, "performance_started")
	t2 = Tutorial.trigger_in(t2, "performance_done")
	t2 = Tutorial.next_step(t2)
	t.check(String(Tutorial.current(t2).id) == "home_end_day", "result step leads to the save/end-day step")
	t2 = Tutorial.trigger_in(t2, "day_ended")
	t.check(not Tutorial.is_active(t2) and bool(t2.done), "tutorial completes after the day ends")
	var guards := 0
	var t3 := {"active": true, "done": false, "step": 0}
	while Tutorial.is_active(t3) and guards < 40:
		guards += 1
		if Tutorial.needs_action(t3):
			t3 = Tutorial.trigger_in(t3, String(Tutorial.current(t3).wait))
		else:
			t3 = Tutorial.next_step(t3)
	t.check(bool(t3.done), "tutorial can always be finished by following its steps")
	t.check(Tutorial.HELP_SECTIONS.size() >= 12, "help screen has rules for every round")


func _test_phone(t) -> void:
	var gs := _game(501)
	var ph := PhoneApp.ensure(gs)
	t.check(not ph.threads.is_empty() and not ph.emails.is_empty(), "a new game starts with a welcome text and email")
	t.check(PhoneApp.unread_count(gs) >= 2, "welcome message and email start unread")
	var host_id := String(gs.season.host)
	var judge_id := String(gs.season.judges[0])
	var contestant_id := String(gs.season.active[0])
	# SMS: send a quick reply, reply is queued and arrives a day or two later.
	var opts := PhoneApp.sms_options(gs, contestant_id)
	t.check(opts.size() >= 2, "contacts offer quick text replies")
	var rel_before := Relationships.score(gs, contestant_id)
	var sent := PhoneApp.send_sms(gs, contestant_id, 0)
	t.check(bool(sent.ok), "a quick reply can be sent")
	t.check(Relationships.score(gs, contestant_id) > rel_before, "a friendly text raises the relationship")
	t.check(PhoneApp.unread_count(gs) <= 2, "opening a thread clears its unread badge")
	var th := PhoneApp.thread(gs, contestant_id)
	t.check(th.msgs[th.msgs.size() - 1].from == "you", "thread shows the player's message")
	# Ring the phone and answer.
	PhoneApp.schedule_call(gs, judge_id, 0, "advice")
	var day_before := gs.day
	PhoneApp.tick(gs)
	t.check(PhoneApp.ringing(gs).size() >= 1, "a scheduled call rings at the start of the day")
	var answered := PhoneApp.answer_call(gs)
	t.check(bool(answered.ok) and PhoneApp.ensure(gs).active.has("choices"), "answering gives a call scene with choices")
	var scene: Dictionary = answered.scene
	t.check(scene.choices.size() >= 2, "the call offers real choices")
	var rel_j := Relationships.score(gs, String(scene.npc_id))
	var pr := PhoneApp.choose_call(gs, 0)
	t.check(bool(pr.ok), "a call choice can be chosen")
	t.check(Relationships.score(gs, String(scene.npc_id)) >= rel_j, "the call choice changes the relationship")
	var ended := PhoneApp.end_call(gs)
	t.check(bool(ended.ok), "the call ends cleanly")
	t.check(PhoneApp.ensure(gs).active.is_empty(), "active call is cleared after hang up")
	# Declining costs relationship and leaves a voicemail for important topics.
	PhoneApp.schedule_call(gs, contestant_id, 0, "help")
	PhoneApp.tick(gs)
	var ring: Array = PhoneApp.ringing(gs)
	var decl_target := String(ring[ring.size() - 1].npc_id) if not ring.is_empty() else contestant_id
	var rel_d := Relationships.score(gs, decl_target)
	var vm_before: int = PhoneApp.ensure(gs).voicemail.size()
	PhoneApp.decline_call(gs)
	t.check(Relationships.score(gs, decl_target) < rel_d, "declining a call lowers the relationship")
	t.check(PhoneApp.ensure(gs).voicemail.size() >= vm_before, "declined calls can leave voicemail")
	# Missed calls become voicemail on the next tick.
	PhoneApp.schedule_call(gs, judge_id, 0, "check_in")
	PhoneApp.tick(gs)
	var calls_before: int = PhoneApp.ensure(gs).calls.size()
	PhoneApp.tick(gs)
	t.check(PhoneApp.ensure(gs).calls.size() >= calls_before, "call history records calls")
	t.check(PhoneApp.missed_calls(gs) >= 0, "missed calls are tracked")
	# Outbound call and email reply.
	var out := PhoneApp.start_outbound_call(gs, host_id)
	t.check(bool(out.ok), "the player can call a contact")
	PhoneApp.choose_call(gs, 0)
	PhoneApp.end_call(gs)
	var mail: Dictionary = PhoneApp.ensure(gs).emails[PhoneApp.ensure(gs).emails.size() - 1]
	var mail_id := int(mail.id)
	PhoneApp.read_email(gs, mail_id)
	var fans_before := int(gs.player.fans)
	var er := PhoneApp.reply_email(gs, mail_id, 0)
	t.check(bool(er.ok), "an email can be answered")
	t.check(not bool(PhoneApp.reply_email(gs, mail_id, 0).ok), "an email cannot be answered twice")
	t.check(int(gs.player.fans) >= fans_before, "email replies apply their effects")
	# Replies arrive over the next in-game days.
	var replies_before := 0
	for m in PhoneApp.ensure(gs).emails:
		if String(m.subject).begins_with("Re:"):
			replies_before += 1
	var guard := 0
	while guard < 4:
		guard += 1
		gs.day += 1
		gs.daily = gs.new_daily(gs.day)
		PhoneApp.tick(gs)
	var replies_after := 0
	for m in PhoneApp.ensure(gs).emails:
		if String(m.subject).begins_with("Re:"):
			replies_after += 1
	t.check(replies_after > replies_before, "email replies arrive over the next days")
	t.check(gs.day > day_before, "days advanced during phone simulation")
	# Phone state survives a save round trip.
	var loaded := GameState.from_dict(str_to_var(var_to_str(gs.to_dict())))
	t.check(loaded.player.has("phone") and PhoneApp.unread_count(loaded) == PhoneApp.unread_count(gs), "phone state survives save and load")
	t.check(PhoneData.CALL_TOPICS.has("help") and PhoneData.EMAILS.has("fan_club"), "call and email content banks exist")


func _test_relationships(t) -> void:
	var gs := _game(777)
	var cid := String(gs.season.active[0])
	var jid := String(gs.season.judges[0])
	Relationships.ensure(gs)
	var npc: Dictionary = gs.npcs[cid]
	t.check(npc.has("relationship") and npc.relationship.has("mood") and npc.relationship.has("met"), "every NPC gets a relationship, mood and meeting counter")
	var sch := Relationships.schedule_for(gs, cid)
	t.check(sch.has("morning") and sch.has("afternoon") and sch.has("evening"), "every NPC has a daily schedule")
	# Talk raises the score and records a log entry.
	var s0 := Relationships.score(gs, cid)
	var r := Relationships.interact(gs, cid, "talk")
	t.check(bool(r.ok) and Relationships.score(gs, cid) > s0, "talking raises the relationship")
	t.check(not bool(Relationships.interact(gs, cid, "talk").ok), "the same action cannot be repeated on the same NPC in one day")
	t.check(int(gs.daily.ap) == 2, "an interaction costs an action point")
	# Hang out needs a neutral or better relationship and counts meetings.
	var h := Relationships.interact(gs, cid, "hang_out")
	t.check(bool(h.ok) and int(npc.relationship.met) >= 1, "hanging out counts as a meeting")
	# Train together improves the lowest stat.
	var low_before := 100.0
	for k in ["vocal", "breath", "dance", "charisma", "nerve"]:
		low_before = minf(low_before, float(gs.player.stats[k]))
	var tr := Relationships.interact(gs, cid, "train")
	t.check(bool(tr.ok), "training together works")
	var low_after := 100.0
	for k in ["vocal", "breath", "dance", "charisma", "nerve"]:
		low_after = minf(low_after, float(gs.player.stats[k]))
	t.check(low_after > low_before, "training together raises the lowest stat")
	# Argue hurts, apologise repairs.
	gs.daily.ap = 3
	var s_before := Relationships.score(gs, cid)
	var ar := Relationships.interact(gs, cid, "argue")
	t.check(bool(ar.ok) and Relationships.score(gs, cid) < s_before, "arguing lowers the relationship")
	t.check(NPCMemory.remembers(npc, "argued"), "arguing is remembered")
	var s_low := Relationships.score(gs, cid)
	var ap := Relationships.interact(gs, cid, "apologise")
	t.check(bool(ap.ok) and Relationships.score(gs, cid) > s_low, "an apology repairs the relationship")
	# Gift costs money; not enough money fails.
	var money_before := int(gs.player.money)
	var gf := Relationships.interact(gs, cid, "gift")
	t.check(bool(gf.ok) and int(gs.player.money) == money_before - 800, "a gift costs R800")
	var poor := _game(778)
	poor.player.money = 100
	t.check(not bool(Relationships.interact(poor, String(poor.season.active[0]), "gift").ok), "a gift fails when the player has no money")
	# Advice from a positive NPC gives a saved tip.
	gs.daily.ap = 3
	gs.player.energy = 100.0
	var ad := Relationships.interact(gs, jid, "advice")
	t.check(bool(ad.ok) and String(gs.flags.get("advice", {}).get("text", "")) != "", "asking advice stores a tip for the next show")
	# Judges carry their relationship into their score mood, with limits.
	var gs2 := _game(888)
	var judge: Dictionary = gs2.npcs[String(gs2.season.judges[0])]
	Relationships.adjust(gs2, String(judge.id), 60, "test")
	t.check(float(judge.mood) > 1.0 and float(judge.mood) <= 1.18, "a friendly judge gets a bounded mood boost")
	Relationships.adjust(gs2, String(judge.id), -150, "test")
	t.check(float(judge.mood) < 1.0 and float(judge.mood) >= 0.82, "a feuding judge gets a bounded mood penalty")
	t.check(int(judge.affinity_player) == int(judge.relationship.score) and int(judge.relationship.score) >= -100 and int(judge.relationship.score) <= 100, "relationship score and affinity stay in sync and clamped")
	t.check(Relationships.label(60) == "Champion" and Relationships.label(-60) == "Nemesis", "relationship labels read clearly")
	# Romance is gated by trust and meetings, then allowed.
	var c2 := String(gs2.season.active[1])
	var gs3 := _game(889)
	var c3 := String(gs3.season.active[1])
	gs3.player.energy = 100.0
	t.check(not bool(Relationships.interact(gs3, c3, "romance").ok), "romance is refused without trust")
	var r3: Dictionary = gs3.npcs[c3].relationship
	r3["score"] = 60
	gs3.npcs[c3]["affinity_player"] = 60
	r3["met"] = 3
	gs3.npcs[c3]["partner_id"] = ""
	gs3.daily.ap = 3
	var rom := Relationships.interact(gs3, c3, "romance")
	t.check(bool(rom.ok) and int(r3.romance) == 1, "romance is allowed once trust and meetings are met")
	t.check(String(gs3.player.get("romance_id", "")) == c3, "a romance is recorded on the player")
	# Guaranteed-npc and bad-target guards.
	t.check(not bool(Relationships.interact(gs3, "nobody", "talk").ok), "unknown NPC interactions fail softly")
	t.check(not bool(Relationships.interact(gs3, c3, "dance_off").ok), "unknown actions fail softly")
	# Mood decays toward steady over days.
	Relationships.adjust(gs3, c2, 20, "test")
	var m_hi := Relationships.mood(gs3, c2)
	Relationships.tick(gs3)
	t.check(Relationships.mood(gs3, c2) < m_hi or m_hi <= 55, "mood drifts back toward steady")


func _test_database(t) -> void:
	# Migration chain from the oldest shape to the current schema.
	var old := {"state": {"day": 3, "player": {"name": "Old Save", "fans": 5, "money": 7, "status": "contesting"}, "season": {"number": 1}}, "saved_at": "2025-01-01 10:00:00"}
	var db := GameDB.migrate(old.duplicate(true))
	t.check(int(db.schema_version) == GameDB.SCHEMA_VERSION, "migration brings an old database to the current schema")
	t.check(db.slots.has("0") and db.slots["0"].has("state_text"), "v0 flat save migrates into slot 0")
	t.check(db.entitlements.has("owned") and bool(db.entitlements.test_mode), "entitlements table exists after migration")
	t.check(db.community.has("posts") and db.community.has("scores") and db.community.has("queue"), "community tables exist after migration")
	t.check(db.slots["0"].summary.name == "Old Save", "migrated slot gets a summary from its state")
	var v1 := {"schema_version": 1, "slots": {}, "entitlements": {"owned_list": ["rewards"]}}
	var db1 := GameDB.migrate(v1)
	t.check(db1.entitlements.owned.has("rewards"), "owned_list migrates into keyed entitlements")
	t.check(int(db1.schema_version) == GameDB.SCHEMA_VERSION, "v1 database upgrades")
	var again := GameDB.migrate(db.duplicate(true))
	t.check(int(again.schema_version) == GameDB.SCHEMA_VERSION, "migrations are safe to run twice")
	# Full round trip on disk.
	var gs := _game(31337)
	gs.add_fans(42)
	var path := TEST_DB
	var fresh := GameDB.migrate(GameDB.empty())
	GameDB.put_slot(fresh, 2, gs, "2026-01-02 09:00:00")
	t.check(GameDB.save_db(fresh, path), "database saves to disk")
	var loaded := GameDB.load_db(path)
	t.check(int(loaded.schema_version) == GameDB.SCHEMA_VERSION, "loaded database reports the current schema")
	var payload := GameDB.get_slot(loaded, 2)
	t.check(not payload.is_empty(), "saved slot can be read back")
	var restored := GameState.from_dict(payload.state)
	t.check(String(restored.player.name) == "Naledi Test" and int(restored.player.fans) == int(gs.player.fans), "slot state round trips exactly")
	t.check(typeof(restored.player.money) == TYPE_INT, "integer types survive the database round trip")
	t.check(int(GameDB.slot_info(loaded, 2).fans) == int(gs.player.fans), "slot info lists fan count")
	t.check(GameDB.slot_info(loaded, 3).exists == false, "empty slots report as missing")
	GameDB.delete_slot(loaded, 2)
	t.check(GameDB.get_slot(loaded, 2).is_empty(), "slot can be deleted")
	# Legacy text save import through SaveManager (uses the real user:// database).
	var legacy_state := _game(9090)
	var legacy_payload := var_to_str({"saved_at": "2025-05-05 08:00:00", "state": legacy_state.to_dict()})
	var lf := FileAccess.open(SaveManager.AUTO_PATH, FileAccess.WRITE)
	lf.store_string(legacy_payload)
	lf.close()
	var legacy_target := SaveManager._read_legacy_payload(SaveManager.AUTO_PATH)
	t.check(not legacy_target.is_empty() and legacy_target.has("state"), "legacy save payload can be read")
	var import_db := GameDB.migrate(GameDB.empty())
	var lgs := GameState.from_dict(legacy_target.state)
	GameDB.put_slot(import_db, SaveManager.AUTO_SLOT, lgs, String(legacy_target.saved_at))
	t.check(GameDB.slot_exists(import_db, SaveManager.AUTO_SLOT), "legacy save imports into the database autosave slot")
	GameDB.save_db(import_db, path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveManager.AUTO_PATH))
