extends SceneTree
## Headless UI smoke test: loads the main scene, walks every screen, opens
## event modals, runs one scripted performance and advances the Four Chairs flow.
## Run: godot --headless --path . --script res://tests/ui_smoke.gd


func _initialize() -> void:
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred(main)


func _run(main: Control) -> void:
	await process_frame
	await process_frame
	print("SMOKE title=", main.current_screen)
	for scr in ["saves", "settings", "four_chairs", "calendar", "world", "career", "title"]:
		main.show_screen(scr)
		await process_frame
	main.show_screen("create", {"slot": 2})
	await process_frame
	var cr = main._screen
	cr.name_edit.text = "Smoke Singer"
	cr._on_start()
	await process_frame
	print("SMOKE started day=", main.game.day, " screen=", main.current_screen)
	for tab in ["feed", "roster", "judges", "legacy"]:
		main.show_screen("world", {"tab": tab})
		await process_frame
	main.show_screen("home")
	await process_frame
	var home = main._screen
	home._open_genre()
	await process_frame
	main.close_modal()
	home._open_social()
	await process_frame
	main.close_modal()
	home._open_media()
	await process_frame
	main.close_modal()
	main.show_how_to_play()
	await process_frame
	main.close_modal()
	home._simple("vocal")
	await process_frame
	print("SMOKE action ap=", int(main.game.daily.ap), " vocal=", int(main.game.player.stats.vocal))

	var ev: Dictionary = Calendar.event_for_day(main.game.season.schedule, main.game.day)
	main.go_to_event(ev)
	await process_frame
	main.close_modal()
	main._open_song_pick(ev, true)
	await process_frame
	var sid := String(main.game.season.song_ids[0])
	main._pick_song(ev, sid)
	await process_frame
	main.close_modal()
	main._open_setup(ev, sid)
	await process_frame
	main._open_emotion(ev, sid, "Band")
	await process_frame
	main._launch_performance(ev, sid, "Band", "confident")
	await process_frame
	await process_frame
	var ps = main._screen
	ps._song_time = 1.0
	ps._process(0.016)
	ps._tap_lane(0)
	ps._set_hold(true)
	ps._set_hold(false)
	var notes_total: int = ps._tl.notes.size()
	var breath_total := 0
	var dance_total := 0
	for evt in ps._tl.events:
		if String(evt.type) == "breath":
			breath_total += 1
		elif String(evt.type) == "dance":
			dance_total += evt.dirs.size()
	ps._metrics = {"pitch_hits": notes_total, "pitch_total": notes_total, "timing_points": float(notes_total), "combo_max": notes_total, "breath_good": breath_total, "breath_total": breath_total, "dance_hits": dance_total, "dance_total": dance_total, "emotion_match": true, "emotion_choice": "confident"}
	for evt2 in ps._tl.events:
		evt2["done"] = true
		if String(evt2.type) == "dance":
			evt2["started"] = true
	for nt in ps._tl.notes:
		nt["done"] = true
	ps._song_time = float(ps._tl.duration) + 0.1
	ps._process(0.016)
	await process_frame
	await process_frame
	print("SMOKE after performance screen=", main.current_screen, " result_kind=", String(main.pending_result.get("kind", "")), " passed=", main.pending_result.get("passed", "n/a"))
	main.finish_event_flow()
	await process_frame
	await process_frame
	print("SMOKE after event flow screen=", main.current_screen, " day=", main.game.day, " over=", bool(main.game.season.over))

	# Results night preview (works even if the player is already out).
	if not bool(main.game.season.over):
		var rev: Dictionary = Calendar.event_by_id(main.game.season.schedule, "results_1")
		main.go_to_event(rev)
		await process_frame
		main.close_modal()
		main._reveal_results(rev)
		await process_frame
		print("SMOKE results screen=", main.current_screen, " kind=", String(main.pending_result.get("kind", "")))
		main.finish_event_flow()
		await process_frame

	# Career sheets
	main.show_screen("career")
	await process_frame
	var cs = main._screen
	cs._open_single_song_pick()
	await process_frame
	main.close_modal()
	cs._open_album()
	await process_frame
	main.close_modal()
	cs._open_tour()
	await process_frame
	main.close_modal()

	# Four Chairs: coach through the blind stage, battles and check screens render.
	main.fc_game = FourChairsGame.game_round(1, 999, "Smoke Coach")
	main.show_screen("four_chairs")
	await process_frame
	var fc: FourChairsGame = main.fc_game
	var guard := 0
	while fc.stage == "blind" and guard < 60:
		var action := "turn" if fc.team_of(0).size() < 4 and int(fc.blocks_left["0"]) < 0 else ("turn" if fc.team_of(0).size() < 4 else "pass")
		fc.submit_blind(action)
		guard += 1
	main.refresh_current()
	await process_frame
	print("SMOKE fc after blinds stage=", fc.stage, " guard=", guard, " team=", fc.team_of(0).size())
	fc.enter_battles()
	main.refresh_current()
	await process_frame
	guard = 0
	while fc.stage == "battles" and guard < 20:
		var cur: Dictionary = fc.current_battle()
		if cur.is_empty():
			break
		fc.submit_battle(String(cur.a.id))
		guard += 1
	main.refresh_current()
	await process_frame
	print("SMOKE fc after battles stage=", fc.stage, " guard=", guard)
	if fc.stage == "battle_steal":
		fc.choose_battle_steal("")
		main.refresh_current()
		await process_frame
		fc.enter_knockouts()
	main.refresh_current()
	await process_frame
	guard = 0
	while fc.stage == "knockouts" and guard < 20:
		var ck: Dictionary = fc.current_knockout()
		if ck.is_empty():
			break
		fc.submit_knockout(String(ck.a.id))
		guard += 1
	main.refresh_current()
	await process_frame
	fc.run_playoffs()
	main.refresh_current()
	await process_frame
	if fc.stage == "playoff_save":
		fc.submit_playoff_save(String(fc.pending_player_save_options[0]) if not fc.pending_player_save_options.is_empty() else "")
		main.refresh_current()
		await process_frame
	if fc.stage == "instant_save":
		fc.resolve_instant_save()
		main.refresh_current()
		await process_frame
	fc.run_finale()
	main.refresh_current()
	await process_frame
	print("SMOKE fc final stage=", fc.stage, " champion=", fc.champion_id != "")
	# Expansion screens: phone, people, store, community, help, studio.
	for pair in [["phone", {"tab": "threads"}], ["phone", {"tab": "email"}], ["phone", {"tab": "voicemail"}], ["phone", {"tab": "calls"}], ["phone", {"tab": "contacts"}], ["people", {}], ["store", {"tab": "store"}], ["store", {"tab": "community"}], ["help", {}], ["studio", {}]]:
		main.show_screen(String(pair[0]), pair[1])
		await process_frame
		await process_frame
	var gs2: GameState = main.game
	main.show_screen("people")
	await process_frame
	main._screen._open_actions(gs2, String(PhoneApp.contacts(gs2)[0].id))
	await process_frame
	main.close_modal()
	print("SMOKE expansion screens ok")
	DLC.revoke("rewards")
	DLC.revoke("world_tour")
	print("UI_SMOKE_DONE")
	main.game = null
	main.fc_game = null
	quit()
