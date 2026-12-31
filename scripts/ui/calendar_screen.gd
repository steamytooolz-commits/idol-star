extends Control
## Season calendar: every main event, past, today and upcoming.

var app: Node
var args: Dictionary = {}


func _ready() -> void:
	UI.full_rect(self)
	var gs: GameState = app.game
	if gs == null:
		app.show_screen("title")
		return
	var page := UI.scaffold(app, Loc.t("calendar"), "", "calendar", "SEASON %d  |  %s" % [int(gs.season.number), String(gs.player.city)])
	add_child(page.root)
	var c: VBoxContainer = page.content
	var s: Dictionary = gs.season
	var top := UI.panel(UI.SURFACE, 20, Color(1, 1, 1, 0.06), 1)
	var tv := UI.vbox(6)
	top.add_child(tv)
	tv.add_child(UI.label("The road to the crown", 26, UI.GOLD, false))
	tv.add_child(UI.label("40 hopefuls  ->  Theatre Week  ->  Top 20  ->  Top 10 live shows  ->  Top 5 finale  ->  one winner.", 20, UI.MUTED))
	tv.add_child(UI.label("%d events done  |  %d hopefuls still in  |  %d save left" % [Calendar.done_count(s.schedule, s.completed), gs.field_total(), 0 if bool(s.get("save_used", false)) else 1], 20, UI.MUTED))
	c.add_child(top)
	for ev in s.schedule:
		var done: bool = ev.id in s.completed
		var is_today: bool = int(ev.day) == gs.day and not done and not bool(s.get("over", false))
		var accent := Color(0, 0, 0, 0) if done else (UI.GOLD if is_today else Color(1, 1, 1, 0.07))
		var card := UI.panel(UI.SURFACE if not is_today else UI.SURFACE2, 18, accent, 1 if accent.a > 0.0 else 0, 14, 10)
		var v := UI.vbox(5)
		card.add_child(v)
		var h := UI.hbox(8)
		h.add_child(UI.chip("DAY %d" % int(ev.day), UI.GOLD if is_today else (UI.DIM if done else UI.CYAN)))
		h.add_child(UI.label(String(ev.title), 23, UI.MUTED if done else UI.TEXT))
		v.add_child(h)
		var meta := String(ev.city)
		if String(ev.theme) != "":
			meta += "  |  %s" % String(ev.theme)
		if int(ev.eliminations) > 0:
			meta += "  |  %d cut" % int(ev.eliminations)
		var status := "DONE" if done else ("TODAY" if is_today else "UPCOMING")
		v.add_child(UI.label("%s  |  %s" % [meta, status], 18, UI.DIM if done else UI.MUTED))
		c.add_child(card)
