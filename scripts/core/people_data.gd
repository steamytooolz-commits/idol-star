class_name PeopleData
extends RefCounted
## Archetypes for contestants and the industry people around them.

const ARCHETYPES := [
	{"key": "gospel", "title": "The Gospel Powerhouse", "genre": "Gospel", "voice": ["Soprano", "Mezzo", "Tenor"], "mods": {"vocal": 12, "breath": 6, "dance": -8, "charisma": 4, "nerve": 2}, "fans": [120, 500], "traits": ["Disciplined", "Humble", "Perfectionist", "Grateful"], "group_bias": {"great": 0.62, "lazy": 0.22, "saboteur": 0.16},
		"bios": ["Raised in a {region_name} church choir, {name} learned to hold a note before they could hold a conversation.", "Sunday mornings built {name}. The choir loft in {city} is still the place where everything makes sense."],
		"goals": ["Sing a gospel song on national TV without crying. Then cry anyway.", "Turn every stage into a Sunday service.", "Prove that a choir voice can top the pop charts."]},
	{"key": "amapiano", "title": "The Amapiano Firecracker", "genre": "Amapiano", "voice": ["Alto", "Mezzo", "Tenor"], "mods": {"vocal": 0, "breath": 0, "dance": 14, "charisma": 8, "nerve": 2}, "fans": [300, 900], "traits": ["Fearless", "Restless", "Charismatic", "Impulsive"], "group_bias": {"great": 0.4, "lazy": 0.32, "saboteur": 0.28},
		"bios": ["{name} was discovered at a {city} groove, standing on a speaker because the floor was too full.", "Log drums are the first thing {name} plays every morning. The neighbours have stopped complaining."],
		"goals": ["Make the whole country move on a weekday.", "Get a dance challenge named after them.", "Own a stage before owning a record deal."]},
	{"key": "indie", "title": "The Indie Poet", "genre": "Pop", "voice": ["Mezzo", "Alto", "Tenor"], "mods": {"vocal": 4, "breath": 4, "dance": -6, "charisma": 10, "nerve": -6}, "fans": [150, 450], "traits": ["Shy", "Romantic", "Perfectionist", "Sarcastic"], "group_bias": {"great": 0.45, "lazy": 0.3, "saboteur": 0.25},
		"bios": ["{name} writes songs in the back of taxis and forgets to finish the second verse.", "A notebook of half-written songs has followed {name} from {city} to every open-mic night."],
		"goals": ["Get through one performance without apologising to the audience.", "Hear a stranger sing their lyrics back.", "Stay strange and make it work."]},
	{"key": "veteran", "title": "The Stage Veteran", "genre": "Rock", "voice": ["Tenor", "Baritone", "Alto"], "mods": {"vocal": 8, "breath": 6, "dance": 2, "charisma": 4, "nerve": 14}, "fans": [200, 700], "traits": ["Stubborn", "Loyal", "Disciplined", "Guarded"], "group_bias": {"great": 0.58, "lazy": 0.22, "saboteur": 0.2},
		"bios": ["Fifteen years in {city} cover bands taught {name} one thing: the show goes on.", "A broken van, a thousand gigs and a voice that has been through the wars. {name} is still here."],
		"goals": ["Show the young ones how a stage is held.", "Get one original song on radio before 40.", "Win this thing without a sob story."]},
	{"key": "dreamer", "title": "The Small-Town Dreamer", "genre": "Afro-Pop", "voice": ["Soprano", "Mezzo", "Tenor"], "mods": {"vocal": 4, "breath": 2, "dance": 2, "charisma": 6, "nerve": -2}, "fans": [100, 350], "traits": ["Optimist", "Grateful", "People-pleaser", "Stubborn"], "group_bias": {"great": 0.5, "lazy": 0.25, "saboteur": 0.25},
		"bios": ["{name} grew up outside {city}, where the nearest vocal coach was a two-taxi trip away.", "The whole street in {region_name} pooled money for {name}'s bus ticket to the audition."],
		"goals": ["Buy their mother a house with a proper roof.", "Put their hometown on the map.", "Never go back to working night shifts."]},
	{"key": "reality", "title": "The Reality Star", "genre": "Pop", "voice": ["Mezzo", "Alto", "Tenor"], "mods": {"vocal": -4, "breath": -2, "dance": 6, "charisma": 10, "nerve": 8}, "fans": [900, 1800], "traits": ["Dramatic", "Charismatic", "Impulsive", "Competitive"], "group_bias": {"great": 0.22, "lazy": 0.42, "saboteur": 0.36},
		"bios": ["{name} already has a million followers and a makeup line. What {name} does not have is a hit song.", "A messy break-up on a {city} reality show made {name} famous. The singing is the comeback."],
		"goals": ["Turn followers into fans who actually vote.", "Prove there is a voice under the ring light.", "Get a headline that has nothing to do with drama."]},
	{"key": "soul", "title": "The Soul Revivalist", "genre": "Soul", "voice": ["Alto", "Mezzo", "Tenor", "Baritone"], "mods": {"vocal": 10, "breath": 4, "dance": 0, "charisma": 6, "nerve": 0}, "fans": [180, 650], "traits": ["Empathetic", "Romantic", "Night owl", "Perfectionist"], "group_bias": {"great": 0.52, "lazy": 0.28, "saboteur": 0.2},
		"bios": ["Records bought at a {city} flea market taught {name} that a crackle can be a feature.", "Every heartbreak in {name}'s life has been converted into a bridge and a key change."],
		"goals": ["Bring real soul back to the charts.", "Make one judge cry on live television.", "Write a song that outlives the trend."]},
	{"key": "comeback", "title": "The Comeback Kid", "genre": "R&B", "voice": ["Mezzo", "Alto", "Tenor", "Baritone"], "mods": {"vocal": 6, "breath": 4, "dance": 2, "charisma": 2, "nerve": 10}, "fans": [250, 700], "traits": ["Resilient", "Strategic", "Guarded", "Loyal"], "group_bias": {"great": 0.55, "lazy": 0.25, "saboteur": 0.2},
		"bios": ["{name} made the live shows two seasons ago and froze on the big night. The return is personal.", "After a deal fell apart in {city}, {name} promised to come back through the front door."],
		"goals": ["Finish what was started two seasons ago.", "Turn the fear into fuel.", "Make the judges who cut them regret it."]},
	{"key": "influencer", "title": "The Timeline Famous", "genre": "Dance", "voice": ["Mezzo", "Alto", "Tenor"], "mods": {"vocal": -8, "breath": -2, "dance": 12, "charisma": 8, "nerve": 4}, "fans": [1100, 2200], "traits": ["Charismatic", "Restless", "Dramatic", "Competitive"], "group_bias": {"great": 0.3, "lazy": 0.42, "saboteur": 0.28},
		"bios": ["A fifteen-second dance clip made {name} famous overnight. The voice has been catching up since.", "Brands in {city} love {name}. Vocal coaches are less sure."],
		"goals": ["Prove the timeline famous can really sing.", "Get a standing ovation without a backing track.", "Keep the followers and earn the respect."]},
	{"key": "session", "title": "The Session Musician", "genre": "Rock", "voice": ["Tenor", "Baritone", "Alto"], "mods": {"vocal": 5, "breath": 8, "dance": 0, "charisma": -2, "nerve": 8}, "fans": [80, 300], "traits": ["Disciplined", "Sarcastic", "Guarded", "Strategic"], "group_bias": {"great": 0.7, "lazy": 0.18, "saboteur": 0.12},
		"bios": ["{name} has played on a hundred songs you have heard and never seen their name in lights.", "A session player from {city} with perfect time and a dry sense of humour."],
		"goals": ["Step out from behind the guitar.", "Get credit for one song of their own.", "Show that craft beats hype."]},
	{"key": "choir", "title": "The Choir Captain", "genre": "Gospel", "voice": ["Soprano", "Mezzo", "Alto", "Tenor"], "mods": {"vocal": 8, "breath": 10, "dance": -2, "charisma": 2, "nerve": 2}, "fans": [100, 400], "traits": ["Disciplined", "People-pleaser", "Loyal", "Perfectionist"], "group_bias": {"great": 0.72, "lazy": 0.18, "saboteur": 0.1},
		"bios": ["{name} conducts a 40-voice choir in {city} and has never once sung alone.", "Harmony is a family business for {name}. The whole family is watching."],
		"goals": ["Find out who they are without the choir behind them.", "Make the top 10 without a single harmony singer.", "Make their old choir proud."]},
	{"key": "wildcard", "title": "The Wildcard", "genre": "Afro-Pop", "voice": ["Mezzo", "Alto", "Tenor", "Baritone"], "mods": {"vocal": 2, "breath": 0, "dance": 4, "charisma": 4, "nerve": -4}, "fans": [150, 600], "traits": ["Chaotic", "Fearless", "Impulsive", "Optimist"], "group_bias": {"great": 0.28, "lazy": 0.34, "saboteur": 0.38},
		"bios": ["Nobody in {city} can predict what {name} will do next, including {name}.", "A wildcard entry from {region_name} with a voice that swings between brilliant and bonkers."],
		"goals": ["Be unforgettable, for better or worse.", "Turn chaos into a chorus.", "Make the judges laugh and vote yes."]},
	{"key": "heartthrob", "title": "The Heartthrob", "genre": "Pop", "voice": ["Tenor", "Baritone", "Mezzo"], "mods": {"vocal": 2, "breath": 0, "dance": 4, "charisma": 12, "nerve": 2}, "fans": [700, 1500], "traits": ["Charismatic", "Romantic", "People-pleaser", "Jealous"], "group_bias": {"great": 0.35, "lazy": 0.35, "saboteur": 0.3},
		"bios": ["{name} has a smile that sells out small venues in {city} and a voice that is still learning.", "Fan mail arrives in boxes. The vocal coach says the same thing every week: breathe."],
		"goals": ["Be taken seriously as a singer.", "Win over the judges who think a pretty face cannot sing.", "Keep the fans and lose the label."]},
	{"key": "underdog", "title": "The Underdog", "genre": "Afro-Pop", "voice": ["Alto", "Mezzo", "Tenor", "Baritone"], "mods": {"vocal": 0, "breath": 0, "dance": 0, "charisma": 6, "nerve": 4}, "fans": [60, 250], "traits": ["Grateful", "Optimist", "Stubborn", "Empathetic"], "group_bias": {"great": 0.6, "lazy": 0.2, "saboteur": 0.2},
		"bios": ["{name} has been rejected three times. The fourth audition is the one.", "No coach, no contacts, no plan B. Just {name}, a phone demo and a lot of nerve."],
		"goals": ["Shock everyone who did not pick them.", "Be the story people tell their kids about.", "Get one golden ticket and make it count."]},
]

const JUDGE_ARCHETYPES := [
	{"key": "pop_mogul", "title": "The Pop Mogul", "tastes": {"Pop": 3, "Dance": 2, "R&B": 2, "Amapiano": 1, "Afro-Pop": 1, "Soul": 0, "Gospel": -1, "Rock": -2}, "harshness": 0.62, "focus": "emotion", "voice_pref": "Mezzo", "region_pref": "GP", "catchphrase": "Hits are built, not born.", "bias": "Rewards star power and a big fanbase. Sniffs at niche choices."},
	{"key": "soul_diva", "title": "The Soul Diva", "tastes": {"Soul": 3, "Gospel": 3, "R&B": 2, "Pop": 0, "Afro-Pop": 0, "Dance": -1, "Amapiano": -1, "Rock": -2}, "harshness": 0.46, "focus": "pitch", "voice_pref": "Alto", "region_pref": "EC", "catchphrase": "Sing it like you paid for the note.", "bias": "Loves a big voice. Distrusts dancers who cannot really sing."},
	{"key": "amapiano", "title": "The Amapiano Hitmaker", "tastes": {"Amapiano": 3, "Dance": 3, "Afro-Pop": 2, "Pop": 1, "R&B": 0, "Soul": -1, "Gospel": -1, "Rock": -2}, "harshness": 0.42, "focus": "dance", "voice_pref": "Alto", "region_pref": "GP", "catchphrase": "If the floor is still, the song is dead.", "bias": "Rewards groove and Likability. Wants a beat that moves."},
	{"key": "rock_purist", "title": "The Rock Purist", "tastes": {"Rock": 3, "Soul": 1, "Pop": -1, "R&B": -1, "Dance": -2, "Gospel": -2, "Afro-Pop": 0, "Amapiano": -3}, "harshness": 0.72, "focus": "breath", "voice_pref": "Tenor", "region_pref": "WC", "catchphrase": "Turn it up or turn it off.", "bias": "Rewards raw live vocals. Hates backing tracks and dance trends."},
	{"key": "gospel_elder", "title": "The Gospel Elder", "tastes": {"Gospel": 3, "Soul": 2, "Afro-Pop": 1, "R&B": 0, "Pop": 0, "Rock": -1, "Dance": -2, "Amapiano": -3}, "harshness": 0.56, "focus": "breath", "voice_pref": "Soprano", "region_pref": "EC", "catchphrase": "The breath carries the blessing.", "bias": "Rewards humility and breath control. Punishes arrogance."},
	{"key": "coast_style", "title": "The West Coast Style Icon", "tastes": {"R&B": 3, "Pop": 2, "Afro-Pop": 2, "Dance": 1, "Soul": 1, "Amapiano": 0, "Rock": 0, "Gospel": -1}, "harshness": 0.5, "focus": "emotion", "voice_pref": "Mezzo", "region_pref": "WC", "catchphrase": "Make it fashion, then make it true.", "bias": "Rewards charisma and a point of view. Loves a Cape Town crowd."},
	{"key": "radio_queen", "title": "The Radio Queen", "tastes": {"Pop": 3, "Afro-Pop": 3, "R&B": 2, "Dance": 1, "Amapiano": 1, "Soul": 1, "Gospel": 0, "Rock": -2}, "harshness": 0.36, "focus": "timing", "voice_pref": "Soprano", "region_pref": "KZN", "catchphrase": "I need to hear it once and remember it forever.", "bias": "Warm and generous. Rewards a radio-ready hook and a likeable story."},
	{"key": "producer", "title": "The Producer's Producer", "tastes": {"Amapiano": 2, "Gospel": 2, "Soul": 2, "Rock": 1, "R&B": 1, "Pop": 1, "Afro-Pop": 1, "Dance": 1}, "harshness": 0.58, "focus": "timing", "voice_pref": "Tenor", "region_pref": "Other", "catchphrase": "I am listening to what you do when the beat drops.", "bias": "Judges craft over hype. Notices a missed entry or a lazy ending."},
]
const JUDGE_BIO_TEMPLATES := [
	"{name} has sold out arenas on three continents and still remembers every wrong note in a demo.",
	"{name} built a career from one mixtape and a very stubborn manager. Now artists fear and love their honest ear.",
	"{name} is a chart veteran, a weekday radio voice and the reason a generation of singers practises scales in the shower.",
	"Before the awards and the magazine covers, {name} sang in small halls across {region_name}. The hunger never left.",
]
const JUDGE_GOAL_TEMPLATES := ["Find a voice the industry has not heard yet.", "Prove that this season has a worthy winner.", "Find the one artist worth staking their reputation on."]
const HOST_TEMPLATES := [
	{"key": "warm", "title": "The Warm Veteran", "bio": "Has hosted every big Saturday night show in the country. Knows when to hold the microphone and when to hand it over."},
	{"key": "witty", "title": "The Witty Provocateur", "bio": "Sharp, fast and a little dangerous. Loves a live crowd and a contestant who can take a joke."},
	{"key": "newcomer", "title": "The Bright Newcomer", "bio": "Young, electric and always one sentence away from a viral clip. The audience adores them."},
]
const MENTOR_TEMPLATES := [
	{"key": "pop", "genre": "Pop", "title": "Pop Performance Coach", "style": "Big choruses, bigger eye contact.", "bio": "Turned a bedroom demo into a radio staple. Teaches the art of the chorus that sticks.", "advice": "Find the one person in the balcony and sing the whole song to them."},
	{"key": "soul", "genre": "Soul", "title": "Soul Vocal Mentor", "style": "Less spray, more truth.", "bio": "A velvet voice from the old school who has duetted with everyone worth duetting with.", "advice": "Do not decorate every note. Let one note sit still and mean it."},
	{"key": "gospel", "genre": "Gospel", "title": "Gospel Choir Master", "style": "Breath, blend and belief.", "bio": "Led a choir from a church hall to international stages. Can hear a weak breath from across the room.", "advice": "Breathe from the floor. The note is the last thing that happens, not the first."},
	{"key": "amapiano", "genre": "Amapiano", "title": "Amapiano Groove Mentor", "style": "Lock the log drum. Then lock the crowd.", "bio": "Produced the song that played at every taxi rank for a year. Knows where the groove should breathe.", "advice": "Wait for the log drum before you move. Let the beat come and fetch you."},
	{"key": "afro", "genre": "Afro-Pop", "title": "Afro-Pop Star Mentor", "style": "Joy is technique.", "bio": "Sold out stadiums from Lagos to Johannesburg. Says a smile can carry a whole chorus.", "advice": "If you are having fun, the crowd will forgive the hard note. Give them your joy."},
	{"key": "rock", "genre": "Rock", "title": "Rock Stage Mentor", "style": "No hiding behind the band.", "bio": "Frontwoman of a beloved touring band. Believes a live show should feel like a dare.", "advice": "Plant your feet and take up space. You are not a guest on that stage."},
	{"key": "rnb", "genre": "R&B", "title": "R&B Arrangement Mentor", "style": "Space is a colour.", "bio": "Grammy-shortlisted writer and producer who builds quiet storms out of three chords.", "advice": "Leave room between the lines. Silence makes the listener lean in."},
	{"key": "dance", "genre": "Dance", "title": "Choreography Director", "style": "Hit every count like it owes you money.", "bio": "Toured the world as a lead dancer before becoming the person pop stars call for a rescue.", "advice": "Finish every move. Dancers who finish make the cameras follow them."},
]
const PRODUCER_TEMPLATES := [
	{"key": "tv_vet", "title": "Showrunner", "focus": "timing", "harshness": 0.55, "tastes": {"Pop": 1, "Soul": 0, "Gospel": 1, "Afro-Pop": 1, "Amapiano": 1, "R&B": 0, "Dance": 1, "Rock": 0}, "bio": "Has cut twenty seasons of live television. Thinks in running order and knows who watches at 19:30."},
	{"key": "music_booker", "title": "Music Booker", "focus": "pitch", "harshness": 0.6, "tastes": {"Pop": 2, "Soul": 2, "Gospel": 2, "Afro-Pop": 1, "Amapiano": 1, "R&B": 1, "Dance": 0, "Rock": 1}, "bio": "Books the live band and the session singers. Can tell from the first line whether a performance will survive rehearsal."},
	{"key": "story_editor", "title": "Story Producer", "focus": "emotion", "harshness": 0.48, "tastes": {"Pop": 1, "Soul": 2, "Gospel": 2, "Afro-Pop": 2, "Amapiano": 0, "R&B": 2, "Dance": 0, "Rock": 0}, "bio": "Finds the human story behind every audition. Cries at the good bits and edits the great ones."},
]
const LABELS := ["Goldnote Records", "Umoya Music Group", "Kasi Sound Collective", "Cape Town Tape Club", "Highveld Hits"]
const ALBUM_PREFIX := ["Gold", "Velvet", "Electric", "Midnight", "Homegrown", "Paper", "Wildfire", "Crown", "Neon", "Open Road", "Starlight", "Sunday"]
const ALBUM_NOUN := ["Heart", "Season", "Anthem", "Confession", "Runway", "Parade", "Chapter", "Halo", "Fire", "Letters", "Skyline", "Theatre"]
