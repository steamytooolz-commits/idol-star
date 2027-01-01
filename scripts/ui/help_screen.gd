extends Control
## Help: every round rule, the full rules reference and tutorial replay.

var app: Node
var args: Dictionary = {}


func _ready() -> void:
	UI.full_rect(self)
	var page := UI.scaffold(app, "Help", "home", "settings", "RULES REFERENCE  |  EVERY ROUND EXPLAINED")
	add_child(page.root)
	var c: VBoxContainer = page.content
	var tut := Tutorial.load_state(Loc.settings)
	var row := UI.hbox(8)
	var replay := UI.button("Replay Tutorial", "primary", 52, 21)
	replay.pressed.connect(func():
		Audio.play_sfx("click")
		ExpansionUI.replay()
		app.show_screen("home"))
	row.add_child(replay)
	if Tutorial.is_active(tut):
		var stop := UI.button("Stop Tutorial", "ghost", 52, 21)
		stop.pressed.connect(func():
			Audio.play_sfx("click")
			ExpansionUI.skip()
			app.show_screen("home"))
		row.add_child(stop)
	c.add_child(row)
	c.add_child(UI.label("The tutorial shows the real buttons and waits for you to use them. It can be skipped at any time and replayed here.", 19, UI.MUTED, true))
	for sec in Tutorial.HELP_SECTIONS:
		var card := UI.panel(UI.SURFACE, 16, Color(1, 1, 1, 0.06), 1, 14, 10)
		var v := UI.vbox(4)
		card.add_child(v)
		v.add_child(UI.label(String(sec[0]), 23, UI.GOLD, false))
		v.add_child(UI.label(String(sec[1]), 20, UI.TEXT, true))
		c.add_child(card)
	c.add_child(UI.section("Scoring in one line"))
	c.add_child(UI.label("Judges score each performance out of 10 on pitch, timing, breath, dance and emotion, then add their taste and their relationship with you. Live shows add the public vote: fanbase, score, likeability, region and their fan club's voter perk. The finale is 65% public vote and 35% judges.", 20, UI.TEXT, true))
