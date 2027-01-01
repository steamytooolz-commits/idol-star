extends Control
## Store (paid DLC packs with a test-mode Play Billing hook) and the Community
## tab (offline feed, leaderboard and optional cloud sync, off by default).

var app: Node
var args: Dictionary = {}
var _code_edit: LineEdit
var _url_edit: LineEdit
var _key_edit: LineEdit
var _post_edit: LineEdit
var _tab := "store"
var _route: Array = []
var _syncing := false


func _ready() -> void:
	UI.full_rect(self)
	_tab = String(args.get("tab", "store"))
	var r: Variant = args.get("route", [])
	if r is Array:
		_route = (r as Array).duplicate()
	var page := UI.scaffold(app, "Store", "home", "home", "CONTENT PACKS  |  COMMUNITY")
	add_child(page.root)
	var c: VBoxContainer = page.content
	var tabs := UI.hbox(6)
	for t in [["store", "Packs"], ["community", "Community"]]:
		var b := UI.button(String(t[1]), "primary" if String(t[0]) == _tab else "secondary", 48, 21)
		b.pressed.connect(func():
			Audio.play_sfx("click")
			app.show_screen("store", {"tab": String(t[0])}))
		tabs.add_child(b)
	c.add_child(tabs)
	if _tab == "store":
		_build_store(c)
	else:
		_build_community(c)


func _go(tab: String) -> void:
	app.show_screen("store", {"tab": tab, "route": _route})


# ------------------------------------------------------------------- store

func _build_store(c: VBoxContainer) -> void:
	c.add_child(UI.label("Billing: %s. No real money is charged. Packs unlock on this device only and are stored in the on-device database, never in a save, so removing or adding packs never breaks a save." % Billing.mode_label(), 19, UI.CYAN, true))
	for pack in DLC.PACKS:
		var p: Dictionary = pack
		var pid := String(p.id)
		var owned := DLC.owns(pid)
		var card := UI.panel(UI.SURFACE, 18, Color(UI.GOLD.r, UI.GOLD.g, UI.GOLD.b, 0.45) if owned else Color(1, 1, 1, 0.06), 1, 14, 10)
		var v := UI.vbox(4)
		card.add_child(v)
		var head := UI.hbox(6)
		head.add_child(UI.label("%s  -  %s" % [String(p.title), String(p.price)], 23, UI.TEXT, false))
		if owned:
			head.add_child(UI.chip("OWNED" + ("  |  TEST UNLOCK" if DLC.is_test_unlock(pid) else ""), UI.GREEN))
		v.add_child(head)
		v.add_child(UI.label(String(p.tagline), 20, UI.GOLD, true))
		v.add_child(UI.label(String(p.desc), 19, UI.MUTED, true))
		for bl in p.bullets:
			v.add_child(UI.label("- " + String(bl), 19, UI.TEXT, true))
		if not owned:
			var buy := UI.button("Buy %s  (%s, test mode)" % [String(p.title), String(p.price)], "primary", 52, 21)
			buy.pressed.connect(func():
				var res := Billing.purchase(pid)
				Audio.play_sfx("good" if bool(res.ok) else "fail")
				app.toast(String(res.get("msg", "")))
				_go("store"))
			v.add_child(buy)
		c.add_child(card)
	# Test unlock codes and receipts.
	c.add_child(UI.section("Test unlock codes", "For testing only. These codes are marked as test unlocks in the database."))
	for code in DLC.test_code_list():
		var target_id := String(DLC.TEST_CODES[code])
		c.add_child(UI.label("%s  ->  %s" % [String(code), ("all packs" if target_id == "*" else String(DLC.pack(target_id).title))], 19, UI.MUTED, true))
	_code_edit = LineEdit.new()
	_code_edit.placeholder_text = "Enter unlock code, e.g. IDOL-WORLDTOUR-TEST"
	_code_edit.add_theme_font_size_override("font_size", UI.fs(21))
	_code_edit.custom_minimum_size.y = UI.fs(50)
	c.add_child(_code_edit)
	var row := UI.hbox(6)
	var redeem := UI.button("Redeem Code", "secondary", 48, 20)
	redeem.pressed.connect(func():
		var res := DLC.redeem_code(_code_edit.text)
		Audio.play_sfx("good" if bool(res.ok) else "fail")
		app.toast(String(res.get("msg", "")))
		_go("store"))
	row.add_child(redeem)
	var rec := UI.button("Load Receipt Files", "ghost", 48, 20)
	rec.pressed.connect(func():
		var n := DLC.scan_receipts()
		app.toast("Receipts loaded: %d" % n)
		_go("store"))
	row.add_child(rec)
	c.add_child(row)
	# World tour.
	if DLC.owns("world_tour"):
		_build_tour(c)
	# Duets.
	if DLC.owns("duets_groups"):
		c.add_child(UI.section("Duets & Groups", "Start the next season as a duo. Pick or be given a partner from the cast; a good partner and a strong relationship add to every performance."))
		var gs: GameState = app.game
		var is_next := String(gs.player.get("next_season_type", "")) == "duets"
		var db := UI.button("Next season: %s" % ("Duets season (tap to cancel)" if is_next else "set as a Duets season"), "primary" if is_next else "secondary", 50, 20)
		db.pressed.connect(func():
			gs.player["next_season_type"] = "" if is_next else "duets"
			app.save_auto()
			Audio.play_sfx("click")
			_go("store"))
		c.add_child(db)
		c.add_child(UI.label("The duets season starts when you tap Start Next Season on the career screen.", 18, UI.DIM))
	# Rewards.
	if DLC.owns("rewards"):
		c.add_child(UI.section("Rewards: exclusive outfits", "Equip one outfit for a small style bonus on every performance."))
		var gs2: GameState = app.game
		DLCGame.ensure(gs2)
		for o in DLCGame.OUTFITS:
			var od: Dictionary = o
			var cur := String(gs2.player.get("outfit", "")) == String(od.id)
			var ob := UI.button("%s%s\n%s  |  +%s style" % [String(od.name), "  [EQUIPPED]" if cur else "", String(od.desc), str(float(od.style))], "primary" if cur else "secondary", 56, 19)
			ob.pressed.connect(func():
				var res := DLCGame.equip_outfit(gs2, String(od.id))
				Audio.play_sfx("good" if bool(res.ok) else "fail")
				app.toast(String(res.get("msg", "")))
				_go("store"))
			c.add_child(ob)
		c.add_child(UI.label("Reward songs and the fourth save slot are active automatically.", 18, UI.DIM))


func _build_tour(c: VBoxContainer) -> void:
	var gs: GameState = app.game
	DLCGame.ensure(gs)
	var wt: Dictionary = DLCGame.tour_status(gs)
	c.add_child(UI.section("World Tour", "Pick up to 8 cities. Each stop plays the next day and pays ticket money. A route costs %s deposit." % Util.money(DLCGame.ROUTE_FEE)))
	var route_arr: Array = wt.get("route", [])
	var active: bool = not wt.is_empty() and int(wt.get("index", 0)) < route_arr.size()
	if active:
		c.add_child(UI.label("Tour running: stop %d of %d. Next city: %s." % [int(wt.index) + 1, wt.route.size(), String(DLCGame.city(String(wt.route[int(wt.index)])).get("city", ""))], 20, UI.CYAN, true))
	else:
		var g := UI.grid(2, 5, 5)
		for city in DLCGame.TOUR_CITIES:
			var cd: Dictionary = city
			var cid := String(cd.id)
			var sel := cid in _route
			var cb := UI.small_button("%s  (%s%s)" % [String(cd.city), String(cd.country), "" if not bool(cd.intl) else ", intl"], "primary" if sel else "secondary")
			cb.pressed.connect(func():
				var r2 := _route.duplicate()
				if cid in r2:
					r2.erase(cid)
				elif r2.size() < 8:
					r2.append(cid)
				Audio.play_sfx("click")
				app.show_screen("store", {"tab": "store", "route": r2}))
			g.add_child(cb)
		c.add_child(g)
		var book := UI.button("Book Route  (%d selected, %s deposit)" % [_route.size(), Util.money(DLCGame.ROUTE_FEE)], "primary" if not _route.is_empty() else "secondary", 52, 21)
		book.disabled = _route.is_empty()
		book.pressed.connect(func():
			var res := DLCGame.book_route(gs, _route)
			if bool(res.ok):
				app.save_auto()
				Audio.play_sfx("good")
			app.toast(String(res.get("msg", "")))
			app.show_screen("store", {"tab": "store"}))
		c.add_child(book)
	var results: Array = wt.get("results", [])
	if not results.is_empty():
		for res in results:
			var rd: Dictionary = res
			c.add_child(UI.label("%s  |  %s  |  %d in the room  |  %s  |  +%d fans" % [String(rd.get("city", "")), String(rd.venue), int(rd.attendance), Util.money(int(rd.revenue)), int(rd.fans_gain)], 19, UI.TEXT, true))


# --------------------------------------------------------------- community

func _build_community(c: VBoxContainer) -> void:
	var gs: GameState = app.game
	if gs == null:
		c.add_child(UI.label("Start a career to join the community.", 21, UI.MUTED))
		return
	Community.ensure(gs)
	c.add_child(UI.label("The feed and leaderboard work offline against local bots. Cloud sync is optional, off by default, and only runs when you enter your own backend URL and key. No account or personal data is sent.", 19, UI.MUTED, true))
	# Sync settings.
	var cfg := Community.config()
	var card := UI.panel(UI.SURFACE, 16, Color(1, 1, 1, 0.06), 1, 14, 10)
	var sv := UI.vbox(5)
	card.add_child(sv)
	sv.add_child(UI.label("Cloud sync: %s  |  Last: %s" % ["ON" if Community.sync_enabled() else "OFF (offline only)", String(cfg.get("last_sync", "never"))], 20, UI.CYAN, true))
	_url_edit = LineEdit.new()
	_url_edit.placeholder_text = "Backend URL, e.g. https://your-project.supabase.co"
	_url_edit.text = String(cfg.get("url", ""))
	_url_edit.add_theme_font_size_override("font_size", UI.fs(19))
	sv.add_child(_url_edit)
	_key_edit = LineEdit.new()
	_key_edit.placeholder_text = "Anon key (kept on this device only)"
	_key_edit.text = String(cfg.get("key", ""))
	_key_edit.add_theme_font_size_override("font_size", UI.fs(19))
	sv.add_child(_key_edit)
	var srow := UI.hbox(6)
	var save_b := UI.button("Enable Sync" if not Community.sync_enabled() else "Update Sync", "secondary", 46, 19)
	save_b.pressed.connect(func():
		var res := Community.set_config(true, _url_edit.text, _key_edit.text)
		app.toast(String(res.get("msg", "")))
		app.show_screen("store", {"tab": "community"}))
	srow.add_child(save_b)
	var off_b := UI.button("Turn Off", "ghost", 46, 19)
	off_b.pressed.connect(func():
		Community.set_config(false, "", "")
		app.toast("Cloud sync is off. The feed and leaderboard still work offline.")
		app.show_screen("store", {"tab": "community"}))
	srow.add_child(off_b)
	var sync_b := UI.button("Syncing..." if _syncing else "Sync Now", "primary", 46, 19)
	sync_b.disabled = _syncing or not Community.sync_enabled()
	sync_b.pressed.connect(func():
		_do_sync())
	srow.add_child(sync_b)
	sv.add_child(srow)
	c.add_child(card)
	# Post box.
	_post_edit = LineEdit.new()
	_post_edit.placeholder_text = "Share something with your fans..."
	_post_edit.max_length = 140
	_post_edit.add_theme_font_size_override("font_size", UI.fs(20))
	_post_edit.custom_minimum_size.y = UI.fs(48)
	c.add_child(_post_edit)
	var post_b := UI.button("Post to Feed", "secondary", 46, 20)
	post_b.pressed.connect(func():
		var res := Community.share_post(gs, _post_edit.text)
		Audio.play_sfx("good" if bool(res.ok) else "fail")
		app.toast(String(res.get("msg", "")))
		app.show_screen("store", {"tab": "community"}))
	c.add_child(post_b)
	# Leaderboard.
	c.add_child(UI.section("Global leaderboard", "Your best season score: %s  |  Your rank: #%d" % [str(float(gs.player.get("best_score", 0.0))), Community.player_rank(gs)]))
	var rank := 0
	for row in Community.leaderboard(gs):
		rank += 1
		var rd: Dictionary = row
		var col := UI.GOLD if bool(rd.get("is_player", false)) else UI.TEXT
		c.add_child(UI.label("#%d  %s  (%s)  -  %d pts  |  S%d" % [rank, String(rd.get("name", "")), String(rd.get("city", "")), int(rd.get("score", 0)), int(rd.get("season", 1))], 20, col, true))
	# Feed.
	c.add_child(UI.section("Community feed", "Bots react to your posts and to the season's headlines."))
	for p in Community.ensure(gs).posts:
		var pd: Dictionary = p
		var mine := bool(pd.get("is_player", false))
		var pc := UI.panel(Color(0.10, 0.18, 0.27, 1.0) if mine else UI.SURFACE2, 14, Color(0, 0, 0, 0), 0, 12, 8)
		var pv := UI.vbox(2)
		pc.add_child(pv)
		var meta := "%s  -  %s  -  Day %d" % [String(pd.get("author", "")), String(pd.get("city", "")), int(pd.get("day", 1))]
		if not String(pd.get("kind", "")).is_empty() and String(pd.get("kind", "")) != "fan":
			meta += "  |  #%s" % String(pd.kind)
		pv.add_child(UI.label(meta, 17, UI.GOLD, true))
		pv.add_child(UI.label(String(pd.get("text", "")), 20, UI.TEXT, true))
		pv.add_child(UI.label("Likes: %d" % int(pd.get("likes", 0)), 17, UI.DIM, true))
		c.add_child(pc)


func _do_sync() -> void:
	if _syncing or not Community.sync_enabled():
		return
	var gs: GameState = app.game
	_syncing = true
	app.show_screen("store", {"tab": "community"})
	var cfg := Community.config()
	var key := String(cfg.get("key", ""))
	var headers := ["apikey: " + key, "Authorization: Bearer " + key, "Content-Type: application/json", "Prefer: resolution=merge-duplicates"]
	var payload := Community.remote_payload(gs)
	var pushed := true
	for pair in [["idolstar_scores", payload.scores], ["idolstar_posts", payload.posts]]:
		var http := HTTPRequest.new()
		add_child(http)
		http.timeout = 15.0
		http.request(Community.supabase_url(cfg, String(pair[0])), headers, HTTPClient.METHOD_POST, JSON.stringify(pair[1]))
		var res: Array = await http.request_completed
		http.queue_free()
		if int(res[1]) < 200 or int(res[1]) >= 300:
			pushed = false
	var merged := 0
	for table in ["idolstar_scores", "idolstar_posts"]:
		var http2 := HTTPRequest.new()
		add_child(http2)
		http2.timeout = 15.0
		http2.request(Community.supabase_url(cfg, table) + "?select=*&limit=50", ["apikey: " + key, "Authorization: Bearer " + key], HTTPClient.METHOD_GET)
		var res2: Array = await http2.request_completed
		http2.queue_free()
		if int(res2[1]) == 200:
			var parsed: Variant = JSON.parse_string((res2[3] as PackedByteArray).get_string_from_utf8())
			if parsed is Array:
				var remote := {"scores": [], "posts": []}
				remote["scores" if table == "idolstar_scores" else "posts"] = parsed
				merged += Community.merge_remote(gs, remote)
	Community.note_sync(("Synced. " if pushed else "Push failed. ") + "Remote rows merged: %d." % merged)
	app.save_auto()
	_syncing = false
	app.toast(String(Community.config().get("status", "Sync finished.")))
	app.show_screen("store", {"tab": "community"})
