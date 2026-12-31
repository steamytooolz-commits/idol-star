extends Node
## Core-menu localisation (English, isiZulu, Sesotho, Afrikaans) and settings.

const LANGS := [["en", "English"], ["zu", "isiZulu"], ["st", "Sesotho"], ["af", "Afrikaans"]]
const STR := {
	"en": {
		"app_name": "Idol Star", "tagline": "Sing. Survive. Shine.", "continue": "Continue", "new_game": "New Game", "save_slots": "Save Slots",
		"four_chairs": "Four Chairs", "settings": "Settings", "back": "Back", "home": "Home", "calendar": "Calendar", "world": "World",
		"career": "Career", "studio": "Studio", "feed": "Feed", "roster": "Roster", "legacy": "Legacy", "judges": "Judges", "save": "Save",
		"load": "Load", "delete": "Delete", "close": "Close", "next": "Next", "cancel": "Cancel", "confirm": "Confirm", "yes": "Yes",
		"no": "No", "start": "Start", "day": "Day", "season": "Season", "energy": "Energy", "fans": "Fans", "money": "Money",
		"reputation": "Reputation", "likeability": "Likeability", "daily_goals": "Daily Goals", "end_day": "End Day",
		"next_event": "Next Event", "go_to_event": "Go to Event", "start_next_season": "Start Next Season", "skip_to_event": "Rest Until Next Event",
		"autosave": "Autosave", "saved": "Saved", "sound": "Sound", "music": "Music", "sfx": "Sound Effects", "text_size": "Text Size",
		"language": "Language", "on": "On", "off": "Off", "play": "Play", "music_volume": "Music Volume", "sfx_volume": "SFX Volume",
		"name": "Name", "city": "City", "voice": "Voice Type", "genre": "Style", "new_season": "New Season", "streak": "Streak",
		"autosave_on": "Autosave on", "actions": "Actions left", "goals": "goals", "sign_deal": "Sign Deal", "walk_away": "Walk Away",
		"not_enough": "Not enough energy", "no_actions": "No actions left today. End the day.", "rest": "Rest", "title_home": "Home",
		"title_keys": "More Music", "title_set": "Career Kit", "title_news": "Headlines",
	},
	"zu": {
		"app_name": "Idol Star", "tagline": "Cula. Phumelela. Khazimula.", "continue": "Qhubeka", "new_game": "Umdlalo Omusha", "save_slots": "Izikhala Zokugcina",
		"four_chairs": "Izihlalo Ezine", "settings": "Izilungiselelo", "back": "Emuva", "home": "Ikhaya", "calendar": "Ikhalenda", "world": "Umhlaba",
		"career": "Umsebenzi", "studio": "Isitudiyo", "feed": "Okwabelwana", "roster": "Uhlu", "legacy": "Amagugu", "judges": "Amajaji", "save": "Gcina",
		"load": "Layisha", "delete": "Sula", "close": "Vala", "next": "Okulandelayo", "cancel": "Khansela", "confirm": "Qinisekisa", "yes": "Yebo",
		"no": "Cha", "start": "Qala", "day": "Usuku", "season": "Isizini", "energy": "Amandla", "fans": "Abalandeli", "money": "Imali",
		"reputation": "Idumela", "likeability": "Ukuthandeka", "daily_goals": "Imigomo Yansuku", "end_day": "Qeda Usuku",
		"next_event": "Umcimbi Olandelayo", "go_to_event": "Iya Kumcimbi", "start_next_season": "Qala Isizini Entsha", "skip_to_event": "Phumula Kuze Kufike Umcimbi",
		"autosave": "Ukugcina Okuzenzakalelayo", "saved": "Kugciniwe", "sound": "Umsindo", "music": "Umculo", "sfx": "Imisindo", "text_size": "Usayizi Wombhalo",
		"language": "Ulimi", "on": "Kuvuliwe", "off": "Kuvaliwe", "play": "Dlala", "music_volume": "Ivolumu Yomculo", "sfx_volume": "Ivolumu Yemisindo",
		"name": "Igama", "city": "Idolobha", "voice": "Uhlobo Lwephimbo", "genre": "Uhlobo Lomculo", "new_season": "Isizini Entsha", "streak": "Uchungechunge",
		"autosave_on": "Ukugcina okuzenzakalelayo kuvuliwe", "actions": "Izinyathelo ezisele", "goals": "imigomo", "sign_deal": "Saina Isivumelwano", "walk_away": "Suka",
		"not_enough": "Amandla awanele", "no_actions": "Awusekho izinyathelo namuhla. Qeda usuku.", "rest": "Phumula", "title_home": "Ikhaya",
		"title_keys": "Omnye Umculo", "title_set": "Ikhithi Yomsebenzi", "title_news": "Izindaba",
	},
	"st": {
		"app_name": "Idol Star", "tagline": "Bina. Hlola. Khalima.", "continue": "Tswela pele", "new_game": "Papadi e Ntjha", "save_slots": "Dibaka tsa ho Boloka",
		"four_chairs": "Ditulo tse Nne", "settings": "Di-setting", "back": "Morao", "home": "Lehae", "calendar": "Khalendara", "world": "Lefatshe",
		"career": "Mosebetsi", "studio": "Setudio", "feed": "Phepelo", "roster": "Lethathamo", "legacy": "Moaho", "judges": "Baahloli", "save": "Boloka",
		"load": "Khoasolla", "delete": "Hlakola", "close": "Koala", "next": "E latelang", "cancel": "Hlakola", "confirm": "Netefatsa", "yes": "Ee",
		"no": "Tjhe", "start": "Qala", "day": "Letsatsi", "season": "Sehla", "energy": "Matla", "fans": "Balateli", "money": "Chelete",
		"reputation": "Botumo", "likeability": "Ho rateha", "daily_goals": "Diphulo tsa Letsatsi", "end_day": "Qetella Letsatsi",
		"next_event": "Ketsahalo e Latelang", "go_to_event": "Eya Ketsahalong", "start_next_season": "Qala Sehla se Setjha", "skip_to_event": "Phomola ho fihlela Ketsahalo",
		"autosave": "Ho boloka ka boiketsetso", "saved": "E bolokilwe", "sound": "Modumo", "music": "Mmino", "sfx": "Medumo", "text_size": "Bogolo ba Mongolo",
		"language": "Puo", "on": "E buletsoe", "off": "E koetsoe", "play": "Bapala", "music_volume": "Boholo ba Mmino", "sfx_volume": "Boholo ba Medumo",
		"name": "Leina", "city": "Toropo", "voice": "Lentswe", "genre": "Mofuta wa Mmino", "new_season": "Sehla se Setjha", "streak": "Letoto",
		"autosave_on": "Ho boloka ka boiketsetso ho buletsoe", "actions": "Mehato e setseng", "goals": "diphulo", "sign_deal": "Saena Tumellano", "walk_away": "Tsamaya",
		"not_enough": "Matla a fokola", "no_actions": "Ha ho mehato e setseng kajeno. Qetella letsatsi.", "rest": "Phomola", "title_home": "Lehae",
		"title_keys": "Mmino o Mong", "title_set": "Sete ya Mosebetsi", "title_news": "Ditaba",
	},
	"af": {
		"app_name": "Idol Star", "tagline": "Sing. Oorleef. Skitter.", "continue": "Gaan voort", "new_game": "Nuwe Speletjie", "save_slots": "Bergingsgleuwe",
		"four_chairs": "Vier Stoele", "settings": "Instellings", "back": "Terug", "home": "Tuis", "calendar": "Kalender", "world": "Wereld",
		"career": "Loopbaan", "studio": "Ateljee", "feed": "Voer", "roster": "Roeoster", "legacy": "Erfenis", "judges": "Beoordelaars", "save": "Stoor",
		"load": "Laai", "delete": "Vee uit", "close": "Maak toe", "next": "Volgende", "cancel": "Kanselleer", "confirm": "Bevestig", "yes": "Ja",
		"no": "Nee", "start": "Begin", "day": "Dag", "season": "Seisoen", "energy": "Energie", "fans": "Aanhangers", "money": "Geld",
		"reputation": "Reputasie", "likeability": "Gewildheid", "daily_goals": "Daaglikse Doelwitte", "end_day": "Eindig Dag",
		"next_event": "Volgende Geleentheid", "go_to_event": "Gaan na Geleentheid", "start_next_season": "Begin Volgende Seisoen", "skip_to_event": "Rus tot Volgende Geleentheid",
		"autosave": "Outoberging", "saved": "Gestoor", "sound": "Klank", "music": "Musiek", "sfx": "Klankeffekte", "text_size": "Teksgrootte",
		"language": "Taal", "on": "Aan", "off": "Af", "play": "Speel", "music_volume": "Musiekvolume", "sfx_volume": "Effekvolume",
		"name": "Naam", "city": "Stad", "voice": "Stemtipe", "genre": "Styl", "new_season": "Nuwe Seisoen", "streak": "Reeks",
		"autosave_on": "Outoberging is aan", "actions": "Aksies oor", "goals": "doelwitte", "sign_deal": "Teken Kontrak", "walk_away": "Stap Weg",
		"not_enough": "Nie genoeg energie nie", "no_actions": "Geen aksies oor vandag nie. Eindig die dag.", "rest": "Rus", "title_home": "Tuis",
		"title_keys": "Meer Musiek", "title_set": "Loopbaanstel", "title_news": "Koppe",
	},
}
var lang: String = "en"
var settings: Dictionary = {"sound": true, "music": true, "sfx": true, "music_volume": 0.55, "sfx_volume": 0.8, "text_size": 1.0, "language": "en"}
var text_scale: float = 1.0
const SETTINGS_PATH := "user://settings.json"


func _ready() -> void:
	load_settings()


func t(key: String) -> String:
	if STR.has(lang) and STR[lang].has(key):
		return String(STR[lang][key])
	if STR["en"].has(key):
		return String(STR["en"][key])
	return key


func load_settings() -> void:
	if FileAccess.file_exists(SETTINGS_PATH):
		var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				for k in parsed.keys():
					settings[k] = parsed[k]
	lang = String(settings.get("language", "en"))
	if not STR.has(lang):
		lang = "en"
	text_scale = clampf(float(settings.get("text_size", 1.0)), 0.9, 1.3)


func save_settings() -> void:
	settings["language"] = lang
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(settings, "\t"))


func set_language(code: String) -> void:
	if STR.has(code):
		lang = code
		settings["language"] = code
		save_settings()


func cycle_language() -> String:
	var idx := 0
	for i in range(LANGS.size()):
		if LANGS[i][0] == lang:
			idx = i
	set_language(String(LANGS[(idx + 1) % LANGS.size()][0]))
	return lang
