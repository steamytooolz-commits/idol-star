extends Control
## New-game character creation: stage name, home city, voice type, style, save slot.

var app: Node
var args: Dictionary = {}
var name_edit: LineEdit
var city_opt: OptionButton
var voice_opt: OptionButton
var genre_opt: OptionButton
var slot_opt: OptionButton
var voice_desc: Label


func _ready() -> void:
	UI.full_rect(self)
	var page := UI.scaffold(app, "Create Your Star", "title", "", "NEW GAME")
	add_child(page.root)
	var c: VBoxContainer = page.content

	var intro := UI.panel(UI.SURFACE, 20, Color(1, 1, 1, 0.06), 1)
	var iv := UI.vbox(6)
	intro.add_child(iv)
	iv.add_child(UI.label("From a golden ticket to the crown", 25, UI.GOLD, false))
	iv.add_child(UI.label("You start with R1 500, 300 fans and a voice. Every choice in the next weeks changes who remembers you.", 21, UI.MUTED))
	c.add_child(intro)

	c.add_child(UI.label(Loc.t("name"), 20, UI.GOLD, false))
	name_edit = LineEdit.new()
	name_edit.placeholder_text = "Your stage name"
	name_edit.max_length = 22
	name_edit.add_theme_font_size_override("font_size", UI.fs(26))
	name_edit.add_theme_color_override("font_color", UI.TEXT)
	name_edit.add_theme_color_override("font_placeholder_color", UI.DIM)
	name_edit.add_theme_stylebox_override("normal", UI.style(UI.SURFACE2, 14, UI.SURFACE3, 1, 16, 14))
	name_edit.add_theme_stylebox_override("focus", UI.style(UI.SURFACE2, 14, UI.GOLD, 2, 16, 14))
	name_edit.custom_minimum_size.y = UI.fs(64)
	c.add_child(name_edit)

	c.add_child(UI.label(Loc.t("city") + " (audition city)", 20, UI.GOLD, false))
	city_opt = UI.option(WorldData.CITIES, 0)
	c.add_child(city_opt)
	var city_note := UI.label("", 19, UI.MUTED)
	c.add_child(city_note)
	var city_update := func():
		var city: String = String(WorldData.CITIES[city_opt.selected])
		var region: String = String(WorldData.CITY_REGION[city])
		city_note.text = "%s: %s" % [String(WorldData.REGIONS[region].name), String(WorldData.REGION_INTRO[region])]
	city_opt.item_selected.connect(func(_i): city_update.call())
	city_update.call()

	c.add_child(UI.label(Loc.t("voice"), 20, UI.GOLD, false))
	voice_opt = UI.option(WorldData.VOICE_ORDER, 1)
	c.add_child(voice_opt)
	voice_desc = UI.label("", 19, UI.MUTED)
	c.add_child(voice_desc)
	var voice_update := func():
		var vt: String = String(WorldData.VOICE_ORDER[voice_opt.selected])
		voice_desc.text = WorldData.VOICE_DESC[vt]
	voice_opt.item_selected.connect(func(_i): voice_update.call())
	voice_update.call()

	c.add_child(UI.label("Style", 20, UI.GOLD, false))
	genre_opt = UI.option(WorldData.GENRES, 0)
	c.add_child(genre_opt)
	c.add_child(UI.label("Your style starts at 28 proficiency. Other styles start at 12. Genre lessons raise them.", 19, UI.MUTED))

	c.add_child(UI.label("Save in slot", 20, UI.GOLD, false))
	var slot_items: Array = []
	for i in range(1, SaveManager.SLOT_COUNT + 1):
		slot_items.append("Slot %d" % i)
	slot_opt = UI.option(slot_items, clampi(int(args.get("slot", 1)) - 1, 0, 2))
	c.add_child(slot_opt)

	c.add_child(UI.spacer(4))
	var start := UI.button("Start the Journey", "primary", 66, 27)
	start.pressed.connect(_on_start)
	c.add_child(start)
	var note := UI.label("A new game overwrites the chosen slot. The autosave also moves to the new game.", 18, UI.DIM)
	c.add_child(note)


func _on_start() -> void:
	var nm := name_edit.text.strip_edges()
	if nm.length() < 2:
		app.toast("Enter a stage name (at least 2 characters).")
		return
	if nm.length() > 22:
		nm = nm.left(22)
	var city: String = String(WorldData.CITIES[city_opt.selected])
	var profile := {
		"name": nm, "city": city, "region": String(WorldData.CITY_REGION[city]),
		"voice_type": String(WorldData.VOICE_ORDER[voice_opt.selected]), "genre": String(WorldData.GENRES[genre_opt.selected]),
	}
	app.start_new_game(profile, slot_opt.selected + 1)
