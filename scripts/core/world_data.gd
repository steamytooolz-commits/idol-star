class_name WorldData
extends RefCounted
## Static world facts: regions, genres, voices, cities, themes, traits and names.

const GENRES := ["Pop", "Soul", "Gospel", "Afro-Pop", "Amapiano", "R&B", "Dance", "Rock"]
const MOODS := ["Tender", "Fierce", "Joyful", "Heartbroken"]
const REGION_KEYS := ["GP", "KZN", "WC", "EC", "Other"]
const REGIONS := {
	"GP": {"name": "Gauteng", "weight": 0.30, "genre_bonus": {"Amapiano": 0.18, "Dance": 0.12, "Pop": 0.06, "Rock": -0.08}},
	"KZN": {"name": "KwaZulu-Natal", "weight": 0.20, "genre_bonus": {"Afro-Pop": 0.16, "Gospel": 0.14, "Soul": 0.08, "Rock": -0.05}},
	"WC": {"name": "Western Cape", "weight": 0.16, "genre_bonus": {"Pop": 0.16, "R&B": 0.12, "Rock": 0.10, "Amapiano": -0.06}},
	"EC": {"name": "Eastern Cape", "weight": 0.11, "genre_bonus": {"Gospel": 0.18, "Soul": 0.14, "Afro-Pop": 0.08, "Dance": -0.05}},
	"Other": {"name": "Free State & North", "weight": 0.23, "genre_bonus": {"Gospel": 0.12, "Afro-Pop": 0.10, "Pop": 0.06, "Dance": -0.03}},
}
const CITIES := ["Johannesburg", "Durban", "Cape Town", "Pretoria", "Port Elizabeth"]
const CITY_REGION := {"Johannesburg": "GP", "Durban": "KZN", "Cape Town": "WC", "Pretoria": "GP", "Port Elizabeth": "EC"}
const VOICE_ORDER := ["Soprano", "Mezzo", "Alto", "Tenor", "Baritone", "Bass"]
const VOICE_TYPES := {"Soprano": [60, 81], "Mezzo": [57, 77], "Alto": [53, 74], "Tenor": [48, 69], "Baritone": [43, 64], "Bass": [38, 59]}
const VOICE_DESC := {
	"Soprano": "Bright top notes. Lives above the staff.",
	"Mezzo": "Warm middle. Moves easily into the high register.",
	"Alto": "Rich low-middle tone. Sits well in soul and pop.",
	"Tenor": "Clear stage voice. Strong around the passaggio.",
	"Baritone": "Deep, steady tone. Owns the lower register.",
	"Bass": "Low anchor. Rumble and resonance.",
}
const TEMPOS := ["Slow", "Mid", "Fast"]
const ARRANGEMENTS := ["Stripped", "Band", "Full Stage"]
const THEMES := [
	{"name": "My Roots", "blurb": "Tell the story of where you come from.", "genres": ["Afro-Pop", "Gospel", "Soul"]},
	{"name": "Amapiano Heat", "blurb": "Log drums, groove and a dance floor that will not sit down.", "genres": ["Amapiano", "Dance"]},
	{"name": "Soul & Gospel Night", "blurb": "Big voices, bigger feelings.", "genres": ["Soul", "Gospel", "R&B"]},
	{"name": "Unplugged", "blurb": "No safety net. Voice, breath and truth.", "genres": ["Pop", "Soul", "Afro-Pop"]},
	{"name": "Throwback Radio", "blurb": "Songs that sound like a borrowed car radio.", "genres": ["Pop", "R&B", "Rock"]},
	{"name": "Love Letters", "blurb": "For someone you lost, or someone you are still chasing.", "genres": ["R&B", "Soul", "Pop"]},
	{"name": "Rock the Stadium", "blurb": "Turn the volume up and the doubters down.", "genres": ["Rock", "Pop", "Dance"]},
	{"name": "Global Pop", "blurb": "Hooks built for every timeline on the planet.", "genres": ["Pop", "Dance", "Afro-Pop"]},
	{"name": "Homecoming", "blurb": "Sing for the street that raised you.", "genres": ["Afro-Pop", "Gospel", "Amapiano"]},
	{"name": "Dance Floor Fever", "blurb": "If your feet are still, you are not working hard enough.", "genres": ["Dance", "Amapiano", "Pop"]},
	{"name": "Heartbreak Hotel", "blurb": "The saddest songs make the loudest crowds.", "genres": ["R&B", "Pop", "Soul"]},
	{"name": "Anthems Only", "blurb": "Songs that make a room sing back.", "genres": ["Rock", "Gospel", "Afro-Pop"]},
]
const REGION_INTRO := {
	"GP": "The city never sleeps and neither do the voters.",
	"KZN": "Warm crowds, deep harmony and a soft spot for a homegrown voice.",
	"WC": "Style, taste and a crowd that rewards a brave song choice.",
	"EC": "Big hearts, bigger voices. Loyalty matters here.",
	"Other": "Small towns tune in together. One story can carry a whole province.",
}
const TRAITS := ["Fearless", "Perfectionist", "People-pleaser", "Hot-headed", "Empathetic", "Competitive", "Shy", "Charismatic", "Disciplined", "Impulsive", "Sarcastic", "Loyal", "Jealous", "Night owl", "Grateful", "Stubborn", "Romantic", "Guarded", "Optimist", "Dramatic", "Humble", "Restless", "Strategic", "Chaotic"]
const FIRST_NAMES := ["Thandiwe", "Sipho", "Nomsa", "Bongani", "Lerato", "Kagiso", "Zanele", "Siyabonga", "Mpho", "Refilwe", "Tshepo", "Ayanda", "Nandi", "Lungile", "Katlego", "Palesa", "Mandla", "Nosipho", "Karabo", "Dineo", "Lwazi", "Busisiwe", "Themba", "Zinhle", "Neo", "Masego", "Ruan", "Anika", "Willem", "Chanel", "Ashwin", "Priya", "Fatima", "Riaan", "Megan", "Kyle", "Jayden", "Zoe", "Daniel", "Naledi", "Vusi", "Precious", "Keabetswe", "Tristan", "Bianca", "Sibusiso", "Amahle", "Ofentse", "Cayla", "Sizwe"]
const LAST_NAMES := ["Mokoena", "Ndlovu", "Dlamini", "Khumalo", "Mahlangu", "Molefe", "Mthembu", "Naidoo", "Pillay", "van der Merwe", "Botha", "Jacobs", "Abrahams", "Daniels", "Sithole", "Maseko", "Motaung", "Mabaso", "Ngcobo", "Radebe", "Mofokeng", "Modise", "Tau", "Booysen", "September", "Adams", "Petersen", "Fourie", "Pretorius", "Naude", "Govender", "Chetty", "Maharaj", "Mbatha", "Zulu", "Xaba", "Mnguni", "Lekota", "Tshabalala", "Mabena", "Ngwenya", "Moyo", "Mokwena", "Sekgala"]
const GROUP_STYLES := {
	"great": {"label": "Great partner", "mod": 6.0, "desc": "Arrives early. Knows the harmony stack cold.", "notes": ["Scouting note: first in the rehearsal room, last to leave.", "Scouting note: already has the harmony stack marked in red pen."]},
	"lazy": {"label": "Lazy partner", "mod": -4.0, "desc": "Has not opened the harmony sheet. Was at a brand shoot until late.", "notes": ["Scouting note: arrived 40 minutes late with an iced coffee.", "Scouting note: asked which camera shows their good side."]},
	"saboteur": {"label": "Saboteur", "mod": -8.0, "desc": "Smiled at your verse. Then asked the musical director to lower your mic.", "notes": ["Scouting note: very sweet. Also very interested in your mic settings.", "Scouting note: keeps pitching your harmony down an octave 'by accident'."]},
}
const SOCIAL_TONES := {
	"humble": {"label": "Humble", "text": "Back in the rehearsal room. Thank you for every vote.", "fans": 15, "like": 2, "rep": 2, "scandal": 0},
	"funny": {"label": "Funny", "text": "My dance coach says I have two left feet. Bold of her to assume I have rhythm at all.", "fans": 30, "like": 3, "rep": 0, "scandal": 0},
	"hype": {"label": "Hype", "text": "They said dream small. Look at us now. The next stage is ours.", "fans": 40, "like": -1, "rep": -1, "scandal": 0},
	"shady": {"label": "Shady", "text": "Some people rehearse. Others tweet. See you on stage.", "fans": 55, "like": -3, "rep": -3, "scandal": 1},
}
const DAILY_GOALS := ["train_voice", "rest", "post", "media", "rehearse", "learn_genre", "mentor", "train_body"]
const GOAL_LABELS := {
	"train_voice": "Do one studio session",
	"rest": "Rest your voice",
	"post": "Post to your fans",
	"media": "Do a media moment",
	"rehearse": "Rehearse your set",
	"learn_genre": "Take a genre lesson",
	"mentor": "See your mentor",
	"train_body": "Train breath or dance",
}
const MANAGER_TEMPLATES := [
	{"key": "hustler", "title": "Hungry Hustler", "pct": 0.12, "skill": 0.16, "signing_fee": 500, "bio": "Books everything that moves. Answers messages at 02:00. Will hustle for a percentage."},
	{"key": "veteran", "title": "Industry Veteran", "pct": 0.18, "skill": 0.30, "signing_fee": 2500, "bio": "Twenty years of favours and grudges. Opens doors, but takes a proper slice."},
	{"key": "friend", "title": "Loyal Friend", "pct": 0.08, "skill": 0.06, "signing_fee": 0, "bio": "Believes in you before the numbers do. Learning the business as they go."},
]
const LAWYER_TEMPLATE := {"title": "Entertainment Lawyer", "fee": 1500, "review_fee": 600, "bio": "Reads the fine print so you do not sign away your grandmother's piano."}
