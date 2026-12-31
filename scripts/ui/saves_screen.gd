extends Control
## Save slots: three manual slots plus the rolling autosave.

var app: Node
var args: Dictionary = {}


func _ready() -> void:
	UI.full_rect(self)
	var page := UI.scaffold(app, Loc.t("save_slots"), "title", "", "OFFLINE SAVES")
	add_child(page.root)
	var c: VBoxContainer = page.content

	var auto_note := UI.panel(UI.SURFACE, 20, Color(1, 1, 1, 0.06), 1)
	var av := UI.vbox(6)
	auto_note.add_child(av)
	av.add_child(UI.label("Autosave", 25, UI.GOLD, false))
	var auto_state := SaveManager.load_autosave()
	if auto_state == null:
		av.add_child(UI.label("No autosave yet. Autosave runs after every action, event and day.", 21, UI.MUTED))
	else:
		av.add_child(UI.label("%s  |  Season %d, Day %d  |  %s fans  |  %s" % [auto_state.player.name, int(auto_state.season.number), auto_state.day, Util.compact(float(auto_state.player.fans)), Util.money(int(auto_state.player.money))], 21, UI.MUTED))
		var load_auto_btn := UI.button("Load Autosave", "secondary", 56, 23)
		load_auto_btn.pressed.connect(func():
			var st := SaveManager.load_autosave()
			if st == null:
				app.toast("Autosave could not be read.")
			else:
				app.game = st
				app.show_screen("home")
				app.toast("Autosave loaded."))
		av.add_child(load_auto_btn)
	c.add_child(auto_note)

	for i in range(1, SaveManager.SLOT_COUNT + 1):
		var info := SaveManager.slot_info(i)
		var card := UI.panel(UI.SURFACE if not bool(info.exists) else UI.SURFACE2, 20, Color(1, 1, 1, 0.07), 1)
		var v := UI.vbox(8)
		card.add_child(v)
		var head := UI.hbox(8)
		head.add_child(UI.label("Slot %d" % i, 26, UI.GOLD, false))
		v.add_child(head)
		if bool(info.exists):
			v.add_child(UI.label("%s  |  Season %d, Day %d" % [String(info.name), int(info.season), int(info.day)], 23, UI.TEXT))
			var status := String(info.status).capitalize()
			if String(info.outcome) != "":
				status += " - " + String(info.outcome).replace("_", " ").capitalize()
			v.add_child(UI.label("%s fans  |  %s  |  %s" % [Util.compact(float(info.fans)), Util.money(int(info.money)), status], 20, UI.MUTED))
			v.add_child(UI.label("Saved: %s" % String(info.saved_at), 17, UI.DIM))
		else:
			v.add_child(UI.label("Empty slot.", 22, UI.MUTED))
		var row := UI.hbox(8)
		v.add_child(row)
		var load_b := UI.button(Loc.t("load"), "primary", 56, 22)
		load_b.disabled = not bool(info.exists)
		load_b.pressed.connect(func():
			var st := SaveManager.load_slot(i)
			if st == null:
				app.toast("That slot could not be read.")
			else:
				app.game = st
				app.show_screen("home")
				app.toast("Loaded %s (Season %d, Day %d)." % [st.player.name, int(st.season.number), st.day]))
		row.add_child(load_b)
		var save_b := UI.button(Loc.t("save"), "secondary", 56, 22)
		save_b.disabled = app.game == null
		save_b.pressed.connect(func():
			if app.game == null:
				app.toast("Start or load a game first.")
				return
			if SaveManager.save_slot(app.game, i):
				app.toast("Saved to slot %d." % i)
			else:
				app.toast("Save failed. Check phone storage.")
			app.refresh_current())
		row.add_child(save_b)
		var del_b := UI.button(Loc.t("delete"), "danger", 56, 22)
		del_b.disabled = not bool(info.exists)
		del_b.pressed.connect(func():
			app.confirm("Delete slot %d?" % i, "This cannot be undone.", "Delete", func():
				SaveManager.delete_slot(i)
				app.toast("Slot %d deleted." % i)
				app.refresh_current()))
		row.add_child(del_b)
		c.add_child(card)
	c.add_child(UI.label("Saves live in this app's private storage on your phone. Nothing is uploaded.", 19, UI.DIM))
