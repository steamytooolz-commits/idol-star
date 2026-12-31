class_name StoryData
extends RefCounted
## Media moments, social posts, endorsements and other narrative content.

const SCENARIOS := [
	{"id": "iv_audition", "type": "Interview", "trap": false, "target": "none", "title": "The clip goes viral",
		"prompt": "The host plays your audition clip again and asks: 'Did you expect that reaction?'",
		"options": [
			{"text": "I dreamed it. But I still have work to do.", "outcome": "The room nods. Humble and hungry is a good look.", "fans": 120, "like": 3, "rep": 3, "money": 0, "scandal": 0, "rival": 0, "judges": 1},
			{"text": "Honestly? I knew I was the best in that room.", "outcome": "A few cheers, a few eye rolls. The clip travels.", "fans": 220, "like": -2, "rep": -2, "money": 0, "scandal": 0, "rival": 0, "judges": -2},
			{"text": "Can I thank my choir first? They taught me everything.", "outcome": "Warm. Your old choir shares the clip before midnight.", "fans": 150, "like": 4, "rep": 1, "money": 0, "scandal": 0, "rival": 0, "judges": 0}]},
	{"id": "iv_difficult", "type": "Interview", "trap": true, "target": "rival", "title": "The diva rumour",
		"prompt": "A tabloid calls you 'difficult in rehearsals'. The host raises an eyebrow and waits.",
		"options": [
			{"text": "I hold myself to a high standard. That is all.", "outcome": "Calm and professional. The story loses oxygen.", "fans": 60, "like": 1, "rep": 4, "money": 0, "scandal": 0, "rival": 0, "judges": 1},
			{"text": "Difficult? I am a delight. Ask my mirror.", "outcome": "The audience laughs. The clip does numbers.", "fans": 180, "like": 4, "rep": 0, "money": 0, "scandal": 0, "rival": 0, "judges": 0},
			{"text": "Who told you that? Give me a name.", "outcome": "Too sharp. The headline writes itself.", "fans": 140, "like": -3, "rep": -4, "money": 0, "scandal": 1, "rival": 0, "judges": -1}]},
	{"id": "iv_rival", "type": "Interview", "trap": true, "target": "rival", "title": "A question about your rival",
		"prompt": "The host shows a photo of your biggest rival and asks: 'What do you make of their chances?'",
		"options": [
			{"text": "They are talented. May the best voice win.", "outcome": "Classy. Your rival's fans even share it.", "fans": 80, "like": 4, "rep": 3, "money": 0, "scandal": 0, "rival": 8, "judges": 1},
			{"text": "Who? Oh, the opening act.", "outcome": "The shade lands. So does the feud.", "fans": 260, "like": -1, "rep": -2, "money": 0, "scandal": 1, "rival": -18, "judges": -1},
			{"text": "I only compete with myself.", "outcome": "A tidy answer. The host moves on.", "fans": 70, "like": 2, "rep": 3, "money": 0, "scandal": 0, "rival": 0, "judges": 0}]},
	{"id": "iv_doubters", "type": "Interview", "trap": false, "target": "none", "title": "One sentence for the doubters",
		"prompt": "The interviewer leans in: 'You have one sentence for the people who did not believe in you.'",
		"options": [
			{"text": "Thank you for the fuel.", "outcome": "Short, sharp and shareable.", "fans": 170, "like": 2, "rep": 3, "money": 0, "scandal": 0, "rival": 0, "judges": 0},
			{"text": "I do not have time for doubters.", "outcome": "Cool. A little cold.", "fans": 130, "like": -2, "rep": 0, "money": 0, "scandal": 0, "rival": 0, "judges": 0},
			{"text": "Please watch me on Saturday.", "outcome": "Simple and sincere.", "fans": 90, "like": 3, "rep": 1, "money": 0, "scandal": 0, "rival": 0, "judges": 0}]},
	{"id": "ts_name_song", "type": "Talk show", "trap": false, "target": "none", "title": "Sing your name",
		"prompt": "The talk show host wants you to sing your own name to any tune you like. The band is already playing.",
		"options": [
			{"text": "Go for it. Full commitment.", "outcome": "Silly, confident and very online. The clip trends.", "fans": 420, "like": 4, "rep": 0, "money": 2500, "scandal": 0, "rival": 0, "judges": 0},
			{"text": "Let us keep it professional.", "outcome": "Safe. The host looks a little disappointed.", "fans": 40, "like": 0, "rep": 2, "money": 2500, "scandal": 0, "rival": 0, "judges": 1},
			{"text": "Only if you sing harmony.", "outcome": "The host cannot sing. The audience loves it anyway.", "fans": 300, "like": 5, "rep": 1, "money": 2500, "scandal": 0, "rival": 0, "judges": 0}]},
	{"id": "ts_school_photo", "type": "Talk show", "trap": false, "target": "none", "title": "The school photo",
		"prompt": "A giant school photo appears on the screen behind you. Everyone says 'aaah'.",
		"options": [
			{"text": "I was fabulous then too.", "outcome": "The audience laughs with you.", "fans": 190, "like": 3, "rep": 0, "money": 2500, "scandal": 0, "rival": 0, "judges": 0},
			{"text": "I was bullied for my voice. Look at me now.", "outcome": "The studio goes quiet, then roars. A real moment.", "fans": 480, "like": 5, "rep": 3, "money": 2500, "scandal": 0, "rival": 0, "judges": 1},
			{"text": "No comment.", "outcome": "Awkward television. The host fills the silence.", "fans": 20, "like": -2, "rep": 0, "money": 2500, "scandal": 0, "rival": 0, "judges": 0}]},
	{"id": "ts_roast", "type": "Talk show", "trap": true, "target": "judge", "title": "Roast a judge",
		"prompt": "The host points at the judges' table: 'Pick one. Give us your best impression.'",
		"options": [
			{"text": "Do a gentle impression of the harshest judge.", "outcome": "Even the harsh judge cracks a smile. The audience howls.", "fans": 330, "like": 4, "rep": 1, "money": 2500, "scandal": 0, "rival": -2, "judges": 0},
			{"text": "Roast yourself instead.", "outcome": "Self-aware and disarming. Nobody can be offended.", "fans": 240, "like": 4, "rep": 2, "money": 2500, "scandal": 0, "rival": 0, "judges": 2},
			{"text": "Poke fun at the judge who gave you the lowest score.", "outcome": "A direct hit. The judge's face is a meme by morning.", "fans": 500, "like": 1, "rep": -2, "money": 2500, "scandal": 1, "rival": -10, "judges": -3}]},
	{"id": "ts_secret", "type": "Talk show", "trap": true, "target": "rival", "title": "The R5,000 secret",
		"prompt": "The presenter slides an envelope across the desk. 'Five thousand rand for a backstage secret.'",
		"options": [
			{"text": "Tell a harmless, funny secret about yourself.", "outcome": "You once cried at a dog food advert. The audience melts.", "fans": 260, "like": 4, "rep": 1, "money": 5000, "scandal": 0, "rival": 0, "judges": 0},
			{"text": "Reveal a rival's diva meltdown.", "outcome": "It is everywhere by lunchtime. So is the word 'snake'.", "fans": 520, "like": -4, "rep": -5, "money": 8000, "scandal": 2, "rival": -22, "judges": -2},
			{"text": "Keep the secret. Keep the money on the table.", "outcome": "The audience applauds the integrity.", "fans": 130, "like": 3, "rep": 4, "money": 0, "scandal": 0, "rival": 2, "judges": 1}]},
	{"id": "fc_shy_fan", "type": "Fan club", "trap": false, "target": "none", "title": "The nervous fan",
		"prompt": "At the fan club meet, a young fan is too nervous to finish a sentence. The room is watching.",
		"options": [
			{"text": "Kneel down and let her finish.", "outcome": "A photo of the moment goes viral for all the right reasons.", "fans": 280, "like": 5, "rep": 3, "money": 0, "scandal": 0, "rival": 0, "judges": 1},
			{"text": "Wave and move to the next fan.", "outcome": "Someone films it. The internet is not kind.", "fans": -80, "like": -3, "rep": -2, "money": 0, "scandal": 1, "rival": 0, "judges": -1},
			{"text": "Ask her to sing with you.", "outcome": "She whispers the chorus. The whole room joins in.", "fans": 350, "like": 5, "rep": 2, "money": 0, "scandal": 0, "rival": 0, "judges": 0}]},
	{"id": "fc_petition", "type": "Fan club", "trap": true, "target": "judge", "title": "The petition",
		"prompt": "Fans have started a petition to change the voting rules. They want you to sign it.",
		"options": [
			{"text": "Sign it. The fans come first.", "outcome": "The fans are thrilled. The judges' table is less amused.", "fans": 300, "like": 3, "rep": 3, "money": 0, "scandal": 0, "rival": 0, "judges": -3},
			{"text": "Politely decline. Trust the process.", "outcome": "A mature answer. Some fans grumble.", "fans": -40, "like": 1, "rep": 4, "money": 0, "scandal": 0, "rival": 0, "judges": 2},
			{"text": "Joke that the only rigging is the judges' hairpieces.", "outcome": "It is a funny line. It is also now a headline.", "fans": 360, "like": 3, "rep": -1, "money": 0, "scandal": 1, "rival": 0, "judges": -2}]},
	{"id": "fc_parking_lot", "type": "Fan club", "trap": false, "target": "none", "title": "Parking lot concert",
		"prompt": "Fans follow you to the parking lot and beg for one verse, right now.",
		"options": [
			{"text": "Sing a verse a cappella.", "outcome": "Phone torches wave. It is rough, real and beautiful.", "fans": 380, "like": 4, "rep": 2, "money": 0, "scandal": 0, "rival": 0, "judges": 0},
			{"text": "Take a rain check. Save the voice.", "outcome": "Nobody films a viral moment, but your throat thanks you.", "fans": -30, "like": 0, "rep": 1, "money": 0, "scandal": 0, "rival": 0, "judges": 0},
			{"text": "Teach them the chorus instead.", "outcome": "They sing it at you down the street. Magic.", "fans": 300, "like": 5, "rep": 2, "money": 0, "scandal": 0, "rival": 0, "judges": 0}]},
	{"id": "fc_proposal", "type": "Fan club", "trap": false, "target": "none", "title": "A fan club proposal",
		"prompt": "A fan gets down on one knee, on behalf of the entire fan club.",
		"options": [
			{"text": "Say yes to the fan club.", "outcome": "The fan club changes its name to your surname.", "fans": 260, "like": 4, "rep": 1, "money": 0, "scandal": 0, "rival": 0, "judges": 0},
			{"text": "Blush and change the subject.", "outcome": "Endearing. The clip is everywhere.", "fans": 200, "like": 3, "rep": 0, "money": 0, "scandal": 0, "rival": 0, "judges": 0},
			{"text": "Say you are married to the music.", "outcome": "A groan, then a laugh. The music is a demanding spouse.", "fans": 150, "like": -1, "rep": 1, "money": 0, "scandal": 0, "rival": 0, "judges": 0}]},
]
const ENDORSEMENT_BRANDS := [
	{"brand": "Kasi Cola", "category": "Soft drink", "payout": 8000, "weeks": 4, "req_fans": 0, "req_rep": -100, "risk": 0, "blurb": "The taste of every corner shop fridge. Cheerful, loud and everywhere."},
	{"brand": "LumoTel", "category": "Mobile network", "payout": 16000, "weeks": 6, "req_fans": 600, "req_rep": 0, "risk": 0, "blurb": "Fast data, big billboards. A solid, respectable cheque."},
	{"brand": "Golden Thread Fashion", "category": "Streetwear", "payout": 12000, "weeks": 4, "req_fans": 400, "req_rep": 5, "risk": 5, "blurb": "Bold prints from young designers. Cool, if the fit lands."},
	{"brand": "ZipZap Energy", "category": "Energy drink", "payout": 18000, "weeks": 4, "req_fans": 1200, "req_rep": -10, "risk": 15, "blurb": "Taurine, taurine and a slogan about crashing. Big money, sharp edges."},
	{"brand": "Veld Skincare", "category": "Skincare", "payout": 10000, "weeks": 4, "req_fans": 300, "req_rep": 5, "risk": 2, "blurb": "Clean, simple and proudly local. Your face on a shelf near you."},
	{"brand": "Auntie's Kitchen", "category": "Food", "payout": 7000, "weeks": 4, "req_fans": 200, "req_rep": -100, "risk": 0, "blurb": "Hearty home cooking. The aunties already approve."},
	{"brand": "Mzansi Air", "category": "Airline", "payout": 32000, "weeks": 6, "req_fans": 4000, "req_rep": 15, "risk": 3, "blurb": "Nationwide flights and a glossy campaign. A real star's deal."},
	{"brand": "Sizwe Bank", "category": "Bank", "payout": 40000, "weeks": 8, "req_fans": 8000, "req_rep": 25, "risk": 6, "blurb": "Blue-chip and serious. They only call artists who have made it."},
]
const SOCIAL_REPLIES := [
	"my roommate and I just learnt the choreography in the kitchen", "not me crying at the bridge again", "VOTE. THAT IS THE WHOLE MESSAGE.", "the harmony in this house is unmatched", "I met my favourite singer at the taxi rank and I am still shaking", "who is cutting onions at the live show", "we need a studio version immediately", "the high note. THE HIGH NOTE.", "this season is too stressful for my heart", "I have watched that clip eleven times", "my whole family is voting from the farm", "that outfit deserves its own award", "please release this on streaming", "I knew them before the golden ticket", "the judges are wrong and I said what I said", "the way the whole crowd sang it back", "that key change should be illegal", "tickets please. I need to be in that audience."
]
const FEED_POSTS := {
	"rehearsal": ["Three hours on one bridge. My neighbours know the harmony better than I do.", "Rehearsal room, 06:30. The notes do not learn themselves.", "Today the choreographer made me do it twelve times. On the thirteenth, it clicked.", "My voice memo app has 47 takes of the same chorus. We are getting close."],
	"nerves": ["Tried to sleep. The ceiling has some very loud opinions about tomorrow.", "Counting breaths before the big night. Seven in, eight out.", "My hands are cold and my heart is doing a drum solo.", "I keep replaying the entrance in my head. Please let me remember the words."],
	"hype": ["The next stage is going to be special. I can feel it in my knees.", "To everyone who voted: I am not going to waste it.", "Wait until you hear this arrangement. WAIT.", "You have seen nothing yet. Trust me."],
	"shade": ["Funny how some people find the camera but lose the melody.", "I hear whispers. I bring receipts.", "Some singers need a backing track. Some need a personality.", "It is a competition, not a group project. Act like it."],
	"gratitude": ["I do not say this enough: thank you. Every single vote counts.", "From a small room to a big stage. I am still surprised every morning.", "My mother called after the show. She never calls. That is how I know it went well.", "To the fans who made posters: I see you. I am keeping one."],
	"dating": ["Coffee with someone who makes me laugh. That is all you are getting.", "There is a new person in my life. They make excellent toast.", "Date night, then vocal rest. Balance.", "They came to watch rehearsals and brought flowers for the whole band."],
	"signing": ["Signed the papers today. Somebody pinch me.", "New label, new music, same hunger.", "The ink is dry. Next stop: studio."],
	"release": ["New single is out at midnight. This one is for the late-night drivers.", "It is here. Turn it up and tell me what you think.", "Dropped a new song today. Streaming numbers are already making me dizzy.", "The song you have been asking for is finally out."],
	"flop": ["We do not talk about the streaming numbers. We talk about the art.", "New single. Tough crowd. We go again.", "The charts did not call. I am still proud of the song."],
	"throwback": ["Found an old video of my first performance. The confidence was unearned.", "Three seasons later and this show still gives me goosebumps.", "To the new cast: enjoy every second. It goes fast."],
	"feud": ["Some people talk. I rehearse.", "I hear there is a rivalry. News to me.", "The only contest I am entering is the one on Saturday."],
	"winner": ["Still processing. Thank you to every single person who voted.", "From golden ticket to this moment. None of it was solo.", "We did it. Now the real work starts."],
}
const HEADLINE_TEMPLATES := {
	"dating": "{a} and {b} spark dating rumours after a backstage coffee date.",
	"feud": "Cold war on Idol Star: {a} and {b} trade barbs online.",
	"signing": "{a} signs with {label} after impressing industry scouts.",
	"trend": "New single from {a}, '{song}', trends across local radio.",
	"flop": "Streaming shrugs at {a}'s new single '{song}'.",
	"eliminated": "{a} is cut from Idol Star as the field narrows.",
	"winner_season": "{a} wins Idol Star Season {season} and the recording contract.",
	"record": "New Idol Star record: {a} scores {score} with '{song}'.",
	"return": "Former champion {a} returns to Idol Star as a mentor.",
	"stolen_song": "Green room drama: {a} rehearsed '{song}' first and is not happy.",
	"save": "Judges use their one save on {a} after a tense sing-off.",
	"champion_career": "Champion {a} announces new music: '{title}'.",
}
