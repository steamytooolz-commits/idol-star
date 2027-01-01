class_name SongLibrary
extends RefCounted
## Original songs written for Idol Star plus public-domain traditional songs.
## No licensed recordings or lyrics are included. Only titles, short original hooks
## and gameplay data are stored here.

const PD_SONGS := [
	{"id": "amazing_grace", "title": "Amazing Grace", "credit": "Traditional (John Newton, 1779)", "genre": "Gospel", "mood": "Tender", "diff": 2, "bpm": 72, "low": 60, "high": 74, "pd": true, "lyric": "Amazing grace, how sweet the sound."},
	{"id": "swing_low", "title": "Swing Low, Sweet Chariot", "credit": "Traditional spiritual", "genre": "Gospel", "mood": "Tender", "diff": 2, "bpm": 84, "low": 58, "high": 72, "pd": true, "lyric": "Swing low, sweet chariot, coming for to carry me home."},
	{"id": "down_riverside", "title": "Down by the Riverside", "credit": "Traditional spiritual", "genre": "Gospel", "mood": "Joyful", "diff": 2, "bpm": 108, "low": 60, "high": 72, "pd": true, "lyric": "I ain't gonna study war no more."},
	{"id": "wade_water", "title": "Wade in the Water", "credit": "Traditional spiritual", "genre": "Soul", "mood": "Fierce", "diff": 3, "bpm": 96, "low": 57, "high": 73, "pd": true, "lyric": "Wade in the water, children."},
	{"id": "whole_world", "title": "He's Got the Whole World", "credit": "Traditional spiritual", "genre": "Gospel", "mood": "Joyful", "diff": 1, "bpm": 100, "low": 60, "high": 72, "pd": true, "lyric": "He's got the whole world in His hands."},
	{"id": "michael_row", "title": "Michael Row the Boat Ashore", "credit": "Traditional", "genre": "Pop", "mood": "Joyful", "diff": 1, "bpm": 104, "low": 60, "high": 72, "pd": true, "lyric": "Michael row the boat ashore, hallelujah."},
	{"id": "saints", "title": "When the Saints Go Marching In", "credit": "Traditional spiritual", "genre": "Gospel", "mood": "Joyful", "diff": 2, "bpm": 120, "low": 60, "high": 74, "pd": true, "lyric": "Oh when the saints go marching in."},
	{"id": "scarborough", "title": "Scarborough Fair", "credit": "Traditional English ballad", "genre": "Pop", "mood": "Heartbroken", "diff": 3, "bpm": 88, "low": 57, "high": 74, "pd": true, "lyric": "Parsley, sage, rosemary and thyme."},
	{"id": "greensleeves", "title": "Greensleeves", "credit": "Traditional English folk song", "genre": "Soul", "mood": "Heartbroken", "diff": 3, "bpm": 80, "low": 55, "high": 72, "pd": true, "lyric": "Alas, my love, you do me wrong."},
	{"id": "rising_sun", "title": "The House of the Rising Sun", "credit": "Traditional folk song", "genre": "Rock", "mood": "Heartbroken", "diff": 4, "bpm": 76, "low": 57, "high": 74, "pd": true, "lyric": "And it's been the ruin of many a poor boy."},
	{"id": "kumbaya", "title": "Kumbaya", "credit": "Traditional spiritual", "genre": "Soul", "mood": "Tender", "diff": 1, "bpm": 76, "low": 60, "high": 72, "pd": true, "lyric": "Kumbaya, my Lord, kumbaya."},
	{"id": "sarie", "title": "My Sarie Marais", "credit": "Traditional Afrikaans folk song", "genre": "Pop", "mood": "Tender", "diff": 2, "bpm": 92, "low": 60, "high": 72, "pd": true, "lyric": "My Sarie Marais is so ver van my hart."},
	{"id": "shosholoza", "title": "Shosholoza", "credit": "Traditional South African work song", "genre": "Afro-Pop", "mood": "Fierce", "diff": 3, "bpm": 126, "low": 57, "high": 74, "pd": true, "lyric": "Shosholoza, moving through the storm."},
	{"id": "thula_sana", "title": "Thula Sana", "credit": "Traditional South African lullaby", "genre": "Soul", "mood": "Tender", "diff": 2, "bpm": 70, "low": 60, "high": 72, "pd": true, "lyric": "Thula sana, sleep while the night is still."},
]
const ORIG_SONGS_A := [
	{"id": "coronation", "title": "Coronation", "credit": "Idol Star Originals", "genre": "Pop", "mood": "Fierce", "diff": 5, "bpm": 118, "low": 60, "high": 83, "pd": false, "lyric": "Put the crown on the dreamer, let the whole world see."},
	{"id": "neon_crown", "title": "Neon Crown", "credit": "Idol Star Originals", "genre": "Pop", "mood": "Fierce", "diff": 4, "bpm": 124, "low": 60, "high": 81, "pd": false, "lyric": "They can dim the city lights, I was born to burn through the night."},
	{"id": "gold_table", "title": "Gold on the Table", "credit": "Idol Star Originals", "genre": "Afro-Pop", "mood": "Joyful", "diff": 3, "bpm": 112, "low": 60, "high": 76, "pd": false, "lyric": "Put the gold on the table, let the music pay the rent."},
	{"id": "mamas_kitchen", "title": "Mama's Kitchen", "credit": "Idol Star Originals", "genre": "Soul", "mood": "Tender", "diff": 2, "bpm": 82, "low": 57, "high": 72, "pd": false, "lyric": "The pot still sings on Sunday, and Mama still knows best."},
	{"id": "taxi_stars", "title": "Taxi to the Stars", "credit": "Idol Star Originals", "genre": "Amapiano", "mood": "Joyful", "diff": 3, "bpm": 118, "low": 57, "high": 74, "pd": false, "lyric": "Fifteen rand and a window seat, taxi to the stars."},
	{"id": "borrowed_time", "title": "Borrowed Time", "credit": "Idol Star Originals", "genre": "R&B", "mood": "Heartbroken", "diff": 4, "bpm": 92, "low": 58, "high": 77, "pd": false, "lyric": "We spent the summer on borrowed time, and winter came too soon."},
	{"id": "thunder_heels", "title": "Thunder in My Heels", "credit": "Idol Star Originals", "genre": "Dance", "mood": "Fierce", "diff": 4, "bpm": 128, "low": 60, "high": 79, "pd": false, "lyric": "Every step a warning, thunder in my heels."},
	{"id": "small_town", "title": "Small Town, Big Voice", "credit": "Idol Star Originals", "genre": "Afro-Pop", "mood": "Joyful", "diff": 3, "bpm": 116, "low": 60, "high": 76, "pd": false, "lyric": "Small town, big voice, fill the sky with noise."},
	{"id": "sunday_hallelujah", "title": "Sunday Morning Hallelujah", "credit": "Idol Star Originals", "genre": "Gospel", "mood": "Joyful", "diff": 3, "bpm": 98, "low": 60, "high": 79, "pd": false, "lyric": "Sunday morning hallelujah, let the whole street hear."},
	{"id": "paper_crown", "title": "Paper Crown", "credit": "Idol Star Originals", "genre": "Pop", "mood": "Heartbroken", "diff": 3, "bpm": 86, "low": 58, "high": 76, "pd": false, "lyric": "You gave me a paper crown and called it forever."},
	{"id": "fire_escape", "title": "Fire Escape", "credit": "Idol Star Originals", "genre": "Rock", "mood": "Fierce", "diff": 4, "bpm": 132, "low": 57, "high": 79, "pd": false, "lyric": "Meet me on the fire escape, where the city learns our name."},
	{"id": "slow_soweto", "title": "Slow Dance in Soweto", "credit": "Idol Star Originals", "genre": "R&B", "mood": "Tender", "diff": 2, "bpm": 84, "low": 57, "high": 72, "pd": false, "lyric": "Slow dance in Soweto, let the streetlights keep the time."},
	{"id": "kalahari_sky", "title": "Kalahari Sky", "credit": "Idol Star Originals", "genre": "Pop", "mood": "Tender", "diff": 3, "bpm": 90, "low": 60, "high": 79, "pd": false, "lyric": "Under the Kalahari sky, I learnt to be small and brave."},
]
const ORIG_SONGS_B := [
	{"id": "no_signal", "title": "No Signal", "credit": "Idol Star Originals", "genre": "Amapiano", "mood": "Heartbroken", "diff": 3, "bpm": 114, "low": 57, "high": 74, "pd": false, "lyric": "You left me on read, now my heart has no signal."},
	{"id": "younger_yesterday", "title": "Younger Than Yesterday", "credit": "Idol Star Originals", "genre": "Pop", "mood": "Joyful", "diff": 3, "bpm": 120, "low": 60, "high": 77, "pd": false, "lyric": "We were younger than yesterday, dancing like tomorrow was late."},
	{"id": "salt_honey", "title": "Salt and Honey", "credit": "Idol Star Originals", "genre": "Soul", "mood": "Tender", "diff": 3, "bpm": 78, "low": 55, "high": 74, "pd": false, "lyric": "You are salt and honey, all at once."},
	{"id": "run_night", "title": "Run the Night", "credit": "Idol Star Originals", "genre": "Dance", "mood": "Fierce", "diff": 5, "bpm": 134, "low": 60, "high": 81, "pd": false, "lyric": "Run the night, do not look back, the whole city is ours."},
	{"id": "letters_father", "title": "Letters to My Father", "credit": "Idol Star Originals", "genre": "Gospel", "mood": "Heartbroken", "diff": 4, "bpm": 76, "low": 57, "high": 77, "pd": false, "lyric": "I wrote you letters that I never sent, and sang them to the sky."},
	{"id": "umoya", "title": "Umoya", "credit": "Idol Star Originals", "genre": "Afro-Pop", "mood": "Joyful", "diff": 4, "bpm": 122, "low": 60, "high": 79, "pd": false, "lyric": "Umoya wami, lift me like the wind."},
	{"id": "concrete_rose", "title": "Concrete Rose", "credit": "Idol Star Originals", "genre": "R&B", "mood": "Fierce", "diff": 4, "bpm": 100, "low": 58, "high": 79, "pd": false, "lyric": "A concrete rose does not ask for permission to grow."},
	{"id": "glass_mic", "title": "Glass Microphone", "credit": "Idol Star Originals", "genre": "Pop", "mood": "Heartbroken", "diff": 2, "bpm": 96, "low": 60, "high": 74, "pd": false, "lyric": "I held the glass microphone and heard my own voice break."},
	{"id": "backseat", "title": "Backseat Anthem", "credit": "Idol Star Originals", "genre": "Rock", "mood": "Joyful", "diff": 3, "bpm": 126, "low": 57, "high": 76, "pd": false, "lyric": "Turn it up in the backseat, let the windows shake."},
	{"id": "lobola", "title": "Lobola of Love", "credit": "Idol Star Originals", "genre": "Afro-Pop", "mood": "Tender", "diff": 3, "bpm": 104, "low": 60, "high": 76, "pd": false, "lyric": "No cattle, no gold, just a lobola of love."},
	{"id": "starlight_republic", "title": "Starlight Republic", "credit": "Idol Star Originals", "genre": "Dance", "mood": "Joyful", "diff": 4, "bpm": 130, "low": 60, "high": 81, "pd": false, "lyric": "Welcome to the starlight republic, everybody is a star."},
	{"id": "hometown_hero", "title": "Hometown Hero", "credit": "Idol Star Originals", "genre": "Afro-Pop", "mood": "Joyful", "diff": 4, "bpm": 120, "low": 60, "high": 79, "pd": false, "lyric": "Hometown hero, loud and clear, every street is cheering."},
	{"id": "brave_enough", "title": "Brave Enough", "credit": "Idol Star Originals", "genre": "Pop", "mood": "Tender", "diff": 3, "bpm": 84, "low": 58, "high": 76, "pd": false, "lyric": "I was not born fearless, I was brave enough to start."},
	{"id": "velvet_riot", "title": "Velvet Riot", "credit": "Idol Star Originals", "genre": "Rock", "mood": "Fierce", "diff": 5, "bpm": 138, "low": 57, "high": 81, "pd": false, "lyric": "Soft as velvet, loud as a riot, here we come."},
]
const ALL := PD_SONGS + ORIG_SONGS_A + ORIG_SONGS_B


static func get_song(song_id: String) -> Dictionary:
	for s in ALL:
		if s.id == song_id:
			return s
	var extra := DLCGame.reward_song(song_id)
	if not extra.is_empty():
		return extra
	return ALL[0]


static func duration_for(song: Dictionary) -> float:
	return 28.0 + float(song.diff) * 3.0


static func for_season(season_no: int, seed_value: int, count: int = 20) -> Array:
	var r := Util.rng(seed_value, "songs", season_no)
	var pd_ids: Array = []
	for s in PD_SONGS:
		pd_ids.append(s.id)
	var orig_ids: Array = []
	for s in ORIG_SONGS_A + ORIG_SONGS_B:
		if s.id != "coronation":
			orig_ids.append(s.id)
	var pd_pick: Array = Util.pick_unique(r, pd_ids, 7)
	var orig_pick: Array = Util.pick_unique(r, orig_ids, maxi(0, count - 8))
	var out: Array = ["coronation"] + pd_pick + orig_pick
	return Util.shuffle(r, out)
