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
	# Touch hitbox / gesture checks on the rebuilt pitch-lane minigame, driven
	# through the real stage input handler with screen touch and drag events.
	ps.set_time_for_test(1.0)
	ps._process(0.016)
	print("SMOKE perf layout stage=", ps._stage.size, " beat_btn_h=", int(ps._beat_btn.custom_minimum_size.y), " lane_top=", ps._stage.lane_top)
	var cam_t := -1.0
	var dance_t := -1.0
	for c in ps._chart.cues:
		if String(c.type) == "camera" and cam_t < 0.0:
			cam_t = float(c.t)
		if String(c.type) == "dance" and dance_t < 0.0:
			dance_t = float(c.t)
	var beat_t := float(ps._chart.beats[0].t) if not ps._chart.beats.is_empty() else 1.0
	# Rhythm beat hitbox: tap on the beat marker time scores timing.
	ps.set_time_for_test(beat_t)
	ps._tap_beat()
	var timing_after_beat := float(ps._run.timing_points)
	# Drag in the pitch lane through a real InputEventScreenDrag.
	ps.set_time_for_test(float(ps._chart.notes[0].t) + 0.05 if not ps._chart.notes.is_empty() else 1.0)
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = true
	touch.position = Vector2(140.0, ps._stage.pitch_y(0.4))
	ps._on_stage_input(touch)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Vector2(140.0, ps._stage.pitch_y(0.8))
	ps._on_stage_input(drag)
	var pitch_from_drag: float = ps._finger_pitch
	var release := InputEventScreenTouch.new()
	release.index = 0
	release.pressed = false
	release.position = drag.position
	ps._on_stage_input(release)
	# Swipe up = camera cue, double tap = dance cue.
	ps._last_tap_usec = -1000000
	if cam_t > 0.0:
		ps.set_time_for_test(cam_t)
		var down := InputEventScreenTouch.new()
		down.index = 0
		down.pressed = true
		down.position = Vector2(140.0, ps._stage.pitch_y(0.5))
		ps._on_stage_input(down)
		var up_drag := InputEventScreenDrag.new()
		up_drag.index = 0
		up_drag.position = Vector2(140.0, ps._stage.pitch_y(0.5) - 90.0)
		ps._on_stage_input(up_drag)
		var up := InputEventScreenTouch.new()
		up.index = 0
		up.pressed = false
		up.position = up_drag.position
		ps._on_stage_input(up)
	var hits_after_swipe := int(ps._run.stage_hits)
	ps._last_tap_usec = -1000000
	if dance_t > 0.0:
		ps.set_time_for_test(dance_t)
		for k in range(2):
			var dtap := InputEventScreenTouch.new()
			dtap.index = 0
			dtap.pressed = true
			dtap.position = Vector2(160.0, ps._stage.pitch_y(0.6))
			ps._on_stage_input(dtap)
			var tup := InputEventScreenTouch.new()
			tup.index = 0
			tup.pressed = false
			tup.position = dtap.position
			ps._on_stage_input(tup)
	print("SMOKE perf beat_pts=", timing_after_beat, " drag_pitch=", snappedf(pitch_from_drag, 0.01), " swipe_hit=", hits_after_swipe, " double_tap_cues=", int(ps._run.stage_hits) - hits_after_swipe)
	ps._set_breath(true)
	ps._set_breath(false)
	ps._big_btn_held = true
	ps._process(0.016)
	ps._big_btn_held = false
	# Fast-forward with a clean run state so the result screen path is checked.
	ps._run = PitchGame.new_run(ps._chart)
	for c in ps._chart.cues:
		c["done"] = true
	for b in ps._chart.beats:
		b["done"] = true
	for br in ps._chart.breaths:
		br["evaluated"] = true
		br["done"] = true
		br["good"] = true
	for s in ps._chart.specials:
		s["done"] = true
		s["hit"] = true
	for nt in ps._chart.notes:
		nt["scored"] = true
		nt["hit"] = true
		nt["avg"] = 0.9
	ps._run.pitch_hits = ps._chart.notes.size()
	ps._run.pitch_total = ps._chart.notes.size()
	ps._run.pitch_sum = 30.0
	ps._run.pitch_time = 33.0
	ps._run.timing_points = float(ps._chart.beats.size())
	ps._run.timing_hits = ps._chart.beats.size()
	ps._run.timing_total = ps._chart.beats.size()
	ps._run.combo_max = 20
	ps._run.combo = 5
	ps._run.breath_good = ps._chart.breaths.size()
	ps._run.breath_total = ps._chart.breaths.size()
	ps._run.stage_hits = ps._chart.cues.size()
	ps._run.sweet_hits = ps._chart.specials.size()
	ps._run.crowd = 85.0
	ps._run.crowd_sum = 850.0
	ps._run.crowd_time = 10.0
	ps.set_time_for_test(float(ps._duration) + 0.2)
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
	# Settings: performance toggles, debug view and swipe-back / loading helpers.
	main.show_screen("settings")
	await process_frame
	await process_frame
	main._screen._open_agent_debug()
	await process_frame
	main.close_modal()
	print("SMOKE settings debug ok, back map has settings=", main.BACK_MAP.has("settings"), " touch_min=", UI.touch_min_height())
	main.show_screen("settings")
	await process_frame
	main.go_back()
	await process_frame
	print("SMOKE go_back screen=", main.current_screen)
	main.show_loading("Saving your progress...")
	await process_frame
	main.hide_loading()
	print("SMOKE expansion screens ok")
	DLC.revoke("rewards")
	DLC.revoke("world_tour")
	print("UI_SMOKE_DONE")
	main.game = null
	main.fc_game = null
	quit()
