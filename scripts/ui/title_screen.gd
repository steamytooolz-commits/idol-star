extends Control
## Title menu with Continue, New Game, Save Slots, Four Chairs and Settings.

var app: Node
var args: Dictionary = {}


func _ready() -> void:
	UI.full_rect(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margin := MarginContainer.new()
	UI.full_rect(margin)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 16)
	add_child(margin)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)
	var col := UI.vbox(10)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)

	col.add_child(UI.spacer(22))
	col.add_child(UI.label("OFFLINE SINGING LIFE SIM", 18, UI.GOLD, false, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(UI.label("IDOL STAR", 64, UI.TEXT, false, HORIZONTAL_ALIGNMENT_CENTER))
	var line := ColorRect.new()
	line.color = UI.GOLD
	line.custom_minimum_size = Vector2(120, 4)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(line)
	col.add_child(UI.label(Loc.t("tagline"), 28, UI.GOLD, false, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(UI.label("Golden tickets. Real rivals. One crown. Then the whole industry starts watching.", 21, UI.MUTED, true, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(UI.spacer(14))

	var has_save := SaveManager.any_save_exists()
	var menu := UI.vbox(10)
	menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu.custom_minimum_size = Vector2(0, 0)
	col.add_child(menu)
	if has_save:
		var cont := UI.button(Loc.t("continue"), "primary", 66, 27)
		cont.pressed.connect(_on_continue)
		menu.add_child(cont)
	var new_b := UI.button(Loc.t("new_game"), "secondary" if has_save else "primary", 64, 26)
	new_b.pressed.connect(func(): app.show_screen("create", {"slot": _first_free_slot()}))
	menu.add_child(new_b)
	var slots := UI.button(Loc.t("save_slots"), "secondary", 60, 24)
	slots.pressed.connect(func(): app.show_screen("saves"))
	menu.add_child(slots)
	var chairs := UI.button(Loc.t("four_chairs") + "  -  side mode", "purple", 60, 24)
	chairs.pressed.connect(func(): app.show_screen("four_chairs"))
	menu.add_child(chairs)
	var settings := UI.button(Loc.t("settings"), "ghost", 56, 23)
	settings.pressed.connect(func(): app.show_screen("settings"))
	menu.add_child(settings)
	col.add_child(UI.spacer(8))

	var info := UI.panel(UI.SURFACE, 18, Color(1, 1, 1, 0.06), 1, 16, 12)
	var iv := UI.vbox(5)
	info.add_child(iv)
	iv.add_child(UI.label("HOW IT PLAYS", 19, UI.GOLD, false))
	iv.add_child(UI.label("Audition in five cities, survive theatre week and the Top 20 showcase, then fight through live shows to the Top 5 finale. Train, rest, handle the media, sign the right deal and keep going for as many seasons as you like.", 20, UI.MUTED, true))
	col.add_child(info)
	col.add_child(UI.spacer(6))
	col.add_child(UI.label("Version 1.0  |  Offline  |  Saves on this phone  |  No account needed", 17, UI.DIM, true, HORIZONTAL_ALIGNMENT_CENTER))


func _first_free_slot() -> int:
	for i in range(1, SaveManager.SLOT_COUNT + 1):
		if not bool(SaveManager.slot_info(i).exists):
			return i
	return 1


func _on_continue() -> void:
	var st := SaveManager.latest_state()
	if st == null:
		app.toast("No saved game could be loaded.")
		return
	app.game = st
	app.show_screen("home")
	app.toast("Welcome back, %s." % st.player.name)
