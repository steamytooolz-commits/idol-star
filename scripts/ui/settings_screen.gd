extends Control
## Settings: sound, volume, text size and core-menu language.

var app: Node
var args: Dictionary = {}


func _ready() -> void:
	UI.full_rect(self)
	var page := UI.scaffold(app, Loc.t("settings"), "title", "", "SETTINGS")
	add_child(page.root)
	var c: VBoxContainer = page.content

	c.add_child(UI.section(Loc.t("sound"), "Toggle audio. Music and effects are generated in code, so no extra downloads are needed."))
	var snd := UI.panel(UI.SURFACE, 20, Color(1, 1, 1, 0.06), 1)
	var sv := UI.vbox(10)
	snd.add_child(sv)
	sv.add_child(_toggle_row("Master sound", bool(Loc.settings.get("sound", true)), "sound"))
	sv.add_child(_toggle_row(Loc.t("music"), bool(Loc.settings.get("music", true)), "music"))
	sv.add_child(_toggle_row(Loc.t("sfx"), bool(Loc.settings.get("sfx", true)), "sfx"))
	c.add_child(snd)

	var mv := UI.slider_row("Music volume", "music_volume")
	c.add_child(mv)
	var fv := UI.slider_row("Effects volume", "sfx_volume")
	c.add_child(fv)

	c.add_child(UI.section(Loc.t("text_size"), "Use a bigger size if you read on a small phone in bright sun."))
	var sizes := [["Normal", 1.0], ["Large", 1.15], ["Extra Large", 1.3]]
	var size_row := UI.hbox(8)
	for s in sizes:
		var b := UI.button(String(s[0]), "primary" if absf(float(Loc.settings.get("text_size", 1.0)) - float(s[1])) < 0.01 else "secondary", 58, 21)
		b.pressed.connect(func():
			Loc.settings["text_size"] = float(s[1])
			Loc.save_settings()
			Loc.load_settings()
			UI.scale = Loc.text_scale
			app.refresh_current()
			app.toast("Text size: %s" % String(s[0])))
		size_row.add_child(b)
	c.add_child(size_row)

	c.add_child(UI.section(Loc.t("language"), "Core menus are translated. Story and commentary remain in English."))
	var lang_grid := UI.grid(2, 8, 8)
	for lang in Loc.LANGS:
		var code := String(lang[0])
		var b := UI.button(String(lang[1]), "primary" if Loc.lang == code else "secondary", 58, 23)
		b.pressed.connect(func():
			Loc.set_language(code)
			app.refresh_current()
			app.toast("Language: %s" % String(lang[1])))
		lang_grid.add_child(b)
	c.add_child(lang_grid)

	c.add_child(UI.spacer(4))
	var help := UI.button("How to Play", "ghost", 56, 23)
	help.pressed.connect(func(): app.show_how_to_play())
	c.add_child(help)
	var credits := UI.label("Idol Star 1.0.0  |  Godot 4  |  All songs are original or public-domain titles. No licensed recordings, show names or logos are used.", 18, UI.DIM)
	c.add_child(credits)


func _toggle_row(title: String, current: bool, key: String) -> HBoxContainer:
	var row := UI.hbox(8)
	row.add_child(UI.label(title, 24, UI.TEXT, false))
	var b := UI.button(Loc.t("on") if current else Loc.t("off"), "good" if current else "secondary", 52, 21)
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.custom_minimum_size.x = UI.fs(104)
	b.pressed.connect(func():
		Loc.settings[key] = not current
		Loc.save_settings()
		Audio.apply_settings()
		app.refresh_current()
		Audio.play_sfx("click"))
	row.add_child(b)
	return row
