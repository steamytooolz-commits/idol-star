extends Control
## Studio (Producer & Songwriter Pack): write, produce, release and chart songs.

var app: Node
var args: Dictionary = {}
var _title_edit: LineEdit
var _genre := "Pop"
var _mood := "Joyful"
var _structure := "hook"
var _hook := "sing_it_back"


func _ready() -> void:
	UI.full_rect(self)
	var gs: GameState = app.game
	if gs == null:
		app.show_screen("title")
		return
	_genre = String(args.get("genre", _genre))
	_mood = String(args.get("mood", _mood))
	_structure = String(args.get("structure", _structure))
	_hook = String(args.get("hook", _hook))
	var page := UI.scaffold(app, "Studio", "home", "home", "PRODUCER & SONGWRITER STUDIO")
	add_child(page.root)
	var c: VBoxContainer = page.content
	if not DLC.owns("producer_songwriter"):
		c.add_child(UI.label("The studio is part of the Producer & Songwriter Pack. Write your own songs, produce them over four steps, release them to the charts and earn streams and royalties all season.", 21, UI.MUTED, true))
		var go := UI.button("Open Store", "primary", 54, 22)
		go.pressed.connect(func(): app.show_screen("store"))
		c.add_child(go)
		return
	DLCGame.ensure(gs)
	c.add_child(UI.label("Action points: %d  |  Energy: %d  |  Money: %s. Writing costs %s and 1 AP. Each production step costs %s and 1 AP." % [int(gs.daily.get("ap", 0)), int(round(float(gs.player.energy))), Util.money(int(gs.player.money)), Util.money(DLCGame.WRITE_COST), Util.money(DLCGame.PROD_COST)], 19, UI.MUTED, true))
	# --- Write
	c.add_child(UI.section("Write a song", "Your style, stats and luck set the starting quality. Four production steps raise it."))
	_title_edit = LineEdit.new()
	_title_edit.placeholder_text = "Song title"
	_title_edit.text = String(args.get("title", ""))
	_title_edit.add_theme_font_size_override("font_size", UI.fs(21))
	_title_edit.custom_minimum_size.y = UI.fs(50)
	_title_edit.text_changed.connect(func(t): _title_now = t)
	c.add_child(_title_edit)
	c.add_child(UI.label("Genre", 19, UI.GOLD, false))
	var g := UI.grid(4, 5, 5)
	for it in DLCGame.STUDIO_GENRES:
		var b := UI.small_button(String(it), "primary" if String(it) == _genre else "secondary")
		b.pressed.connect(func(): _reopen("genre", String(it)))
		g.add_child(b)
	c.add_child(g)
	c.add_child(UI.label("Mood", 19, UI.GOLD, false))
	var m := UI.grid(3, 5, 5)
	for it in DLCGame.STUDIO_MOODS:
		var b2 := UI.small_button(String(it), "primary" if String(it) == _mood else "secondary")
		b2.pressed.connect(func(): _reopen("mood", String(it)))
		m.add_child(b2)
	c.add_child(m)
	c.add_child(UI.label("Structure", 19, UI.GOLD, false))
	for st in DLCGame.STRUCTURES:
		var b3 := UI.small_button("%s  -  %s" % [String(st.label), String(st.desc)], "primary" if String(st.id) == _structure else "secondary")
		b3.pressed.connect(func(): _reopen("structure", String(st.id)))
		c.add_child(b3)
	c.add_child(UI.label("Hook", 19, UI.GOLD, false))
	var h := UI.grid(2, 5, 5)
	for hk in DLCGame.HOOKS:
		var b4 := UI.small_button(String(hk.label), "primary" if String(hk.id) == _hook else "secondary")
		b4.pressed.connect(func(): _reopen("hook", String(hk.id)))
		h.add_child(b4)
	c.add_child(h)
	var write_b := UI.button("Write Song  (%s)" % Util.money(DLCGame.WRITE_COST), "primary", 54, 22)
	write_b.pressed.connect(func():
		var res := DLCGame.write_song(gs, _title_edit.text.strip_edges(), _genre, _mood, _structure, _hook)
		if bool(res.ok):
			_title_edit.text = ""
			_title_now = ""
			app.save_auto()
			app.toast(String(res.msg))
		else:
			app.toast(String(res.msg))
		_go())
	c.add_child(write_b)
	# --- My songs
	c.add_child(UI.section("My songs", "Produce a demo step by step, then release it when it is mastered."))
	var songs: Array = gs.player.studio_songs
	if songs.is_empty():
		c.add_child(UI.label("No songs yet.", 20, UI.MUTED))
	for i in range(songs.size()):
		var s: Dictionary = songs[i]
		var idx := i
		var card := UI.panel(UI.SURFACE, 16, Color(1, 1, 1, 0.06), 1, 14, 10)
		var v := UI.vbox(4)
		card.add_child(v)
		var status := "Mastered" if bool(s.get("ready", false)) else "Step %d/%d: %s next" % [int(s.get("step", 0)), DLCGame.PROD_STEPS.size(), String(DLCGame.PROD_STEPS[mini(int(s.get("step", 0)), DLCGame.PROD_STEPS.size() - 1)])]
		if int(s.get("released_day", -1)) >= 0:
			status = "Released  |  peak #%d  |  %d streams  |  %s royalties" % [int(s.get("peak", 0)), int(s.get("streams", 0)), Util.money(int(s.get("royalties", 0)))]
		v.add_child(UI.label("%s  -  %s / %s" % [String(s.get("title", "")), String(s.get("genre", "")), String(s.get("mood", ""))], 22, UI.TEXT, false))
		v.add_child(UI.label("Quality %d/100  |  %s" % [int(round(float(s.get("quality", 0.0)))), status], 19, UI.MUTED, true))
		if not bool(s.get("ready", false)):
			var pb := UI.button("Produce next step  (%s)" % Util.money(DLCGame.PROD_COST), "secondary", 50, 20)
			pb.pressed.connect(func():
				var res := DLCGame.produce(gs, idx)
				if bool(res.ok):
					app.save_auto()
					app.toast(String(res.msg))
				else:
					app.toast(String(res.msg))
				_go())
			v.add_child(pb)
		elif int(s.get("released_day", -1)) < 0:
			var rb := UI.button("Release to the charts", "primary", 50, 20)
			rb.pressed.connect(func():
				var res := DLCGame.release_song(gs, idx)
				if bool(res.ok):
					app.save_auto()
					Audio.play_sfx("good")
					app.toast(String(res.msg))
				else:
					app.toast(String(res.msg))
				_go())
			v.add_child(rb)
		c.add_child(card)
	# --- Chart
	var ch: Array = DLCGame.chart(gs)
	if not ch.is_empty():
		c.add_child(UI.section("Top 10 chart", "Released songs move with streams, fans and weeks on release."))
		for row in ch:
			var rc: Dictionary = row
			var mark := "  (YOU)" if bool(rc.get("is_player", false)) else ""
			c.add_child(UI.label("#%d  %s  -  %s%s  (peak #%d)" % [int(rc.get("pos", 0)), String(rc.get("title", "")), String(rc.get("artist", "")), mark, int(rc.get("peak", 0))], 20, UI.TEXT, true))


var _title_now := ""


func _go() -> void:
	app.show_screen("studio", {"genre": _genre, "mood": _mood, "structure": _structure, "hook": _hook, "title": _title_now})


func _reopen(key: String, val: String) -> void:
	Audio.play_sfx("click")
	_title_now = _title_edit.text if _title_edit != null else _title_now
	match key:
		"genre":
			_genre = val
		"mood":
			_mood = val
		"structure":
			_structure = val
		"hook":
			_hook = val
	_go()
