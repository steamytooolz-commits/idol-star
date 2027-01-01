class_name PhoneData
extends RefCounted
## Hand-written content for the fictional in-game phone: call scripts with
## choices, quick text replies by role, emails and voicemail lines.

const CALL_TOPICS := {
	"check_in": [
		{"open": "{npc}: Hey {player}, it's {npc}. Big week. How is your head?", "choices": [
			{"text": "I'm ready. Let's do this.", "fx": {"rel": 2}, "reply": "That's what I wanted to hear. Stay sharp."},
			{"text": "Honestly? I'm nervous.", "fx": {"rel": 3, "energy": 2}, "reply": "Good. Nerves mean you care. Use it on the first note."},
			{"text": "I don't have time for this.", "fx": {"rel": -4}, "reply": "Fine. I'll leave you to it."},
		]},
		{"open": "{npc}: {player}! Quick one. Are we still on for rehearsal?", "choices": [
			{"text": "Yes. Same time, same studio.", "fx": {"rel": 3}, "reply": "Perfect. Bring water and your patience."},
			{"text": "I can't today. Rain check?", "fx": {"rel": -1}, "reply": "Rain check. But you owe me one."},
			{"text": "Only if you bring the good mic.", "fx": {"rel": 2, "energy": 1}, "reply": "Deal. The good mic is already in the bag."},
		]},
	],
	"help": [
		{"open": "{npc}: {player}, I need a favour. My backing track failed and my big song is tomorrow. Can you help me rehearse tonight?", "choices": [
			{"text": "Of course. I'll be there.", "fx": {"rel": 6, "energy": -8}, "reply": "Thank you. I won't forget this."},
			{"text": "I can lend you my spare track, but I can't stay.", "fx": {"rel": 2}, "reply": "The track alone might save me. Thanks."},
			{"text": "Sorry, I need to focus on me right now.", "fx": {"rel": -4}, "reply": "Right. Everyone for themselves. Got it."},
		]},
	],
	"advice": [
		{"open": "{npc}: {player}, it's {npc}. I watched your rehearsal footage. One thing will lift you: stop performing the big note and start meaning it.", "choices": [
			{"text": "Thank you. I'll work on that tonight.", "fx": {"rel": 3, "rep": 1}, "reply": "Good. And breathe from the floor, not the throat."},
			{"text": "With respect, I think my way is working.", "fx": {"rel": -2, "rep": 1}, "reply": "Then prove me wrong on stage."},
			{"text": "Can you show me what you mean before the show?", "fx": {"rel": 4, "energy": -4}, "reply": "Come to the rehearsal room at six. Bring the lyric sheet."},
		]},
	],
	"deal": [
		{"open": "{npc}: {player}, it's {npc}. A brand wants a five-hour shoot and a social post. The fee is R8 000. It is short notice, but it is good money and good exposure.", "choices": [
			{"text": "Book it. I'll be there.", "fx": {"rel": 3, "money": 8000, "energy": -12, "fans": 250}, "reply": "Done. I'll send the call sheet."},
			{"text": "I'll do it if they use my song in the ad.", "fx": {"rel": 1, "money": 5000, "fans": 400, "rep": 2}, "reply": "They agreed. Your song, your face. Nice negotiation."},
			{"text": "No. The show comes first.", "fx": {"rel": -1, "energy": 3}, "reply": "Understood. There will be others."},
		]},
	],
	"rumour": [
		{"open": "{npc}: {player}, I need to warn you. Someone has been telling people backstage that you are difficult to work with. It is not true, but it is spreading.", "choices": [
			{"text": "Let it go. My singing will answer it.", "fx": {"rel": 2, "rep": 1}, "reply": "That's the mature call. Stay above it."},
			{"text": "Who said it? I want a name.", "fx": {"rel": 1, "scandal": 1}, "reply": "Calm down. I only heard the whisper."},
			{"text": "Thanks for telling me. I'll clear the air myself.", "fx": {"rel": 3, "like": 2}, "reply": "Good. Do it on camera, with a smile."},
		]},
	],
	"outbound": [
		{"open": "{npc}: {player}! Good timing. I was just thinking about you.", "choices": [
			{"text": "Just checking in on you. How are you holding up?", "fx": {"rel": 3}, "reply": "Tired but hopeful. Same as everyone here."},
			{"text": "Can you help me with my next song?", "fx": {"rel": 2, "energy": -3, "rep": 1}, "reply": "Send me the title. I'll listen tonight."},
			{"text": "I wanted to say thank you for the support.", "fx": {"rel": 4, "like": 1}, "reply": "You're welcome, {player}. Now go and win."},
		]},
	],
}

const ROLE_SMS := {
	"contestant": [
		{"text": "Good luck in the next show. Sing it clean.", "fx": {"rel": 2}, "reply": "You too. Keep your nerves steady and I'll keep mine."},
		{"text": "Want to rehearse together this week?", "fx": {"rel": 3, "energy": -4}, "reply": "Yes! Studio B, after lunch. I'll book it."},
		{"text": "Not your business what I do backstage.", "fx": {"rel": -3, "fans": 40, "scandal": 1}, "reply": "Wow. Okay. Headline tomorrow then."},
	],
	"judge": [
		{"text": "Thank you for the honest notes.", "fx": {"rel": 2, "rep": 1}, "reply": "Honesty is free. Using the notes is what counts."},
		{"text": "I did not agree with your score.", "fx": {"rel": -3, "rep": 1, "like": -1}, "reply": "Then bring me a performance I cannot argue with."},
	],
	"mentor": [
		{"text": "Can I book a session before the show?", "fx": {"rel": 2, "energy": -5}, "reply": "Come early. Bring the song you are afraid of."},
		{"text": "I'm struggling with the bridge. Any advice?", "fx": {"rel": 1}, "reply": "Say it slower than feels right. Let the silence work."},
	],
	"host": [
		{"text": "Thanks for the warm welcome on stage.", "fx": {"rel": 2, "fans": 60}, "reply": "My pleasure. Give me a line I can quote on air."},
		{"text": "Please don't joke about me in the intro.", "fx": {"rel": -1}, "reply": "No promises. Signed, the host."},
	],
	"producer": [
		{"text": "Is there anything I should prepare for the next round?", "fx": {"rel": 2, "rep": 1}, "reply": "Learn the words. All of them. We will check."},
	],
	"manager": [
		{"text": "Any paid work coming up?", "fx": {"rel": 1, "money": 1500}, "reply": "A small gig this weekend. It's yours. Pay is in your account."},
		{"text": "I need a rest week. No bookings.", "fx": {"rel": 1, "energy": 6}, "reply": "Understood. Rest is work too."},
	],
	"lawyer": [
		{"text": "Can you read my latest contract?", "fx": {"rel": 2, "money": -600, "rep": 1}, "reply": "Send it over. The 360 clause needs work."},
	],
	"fanclub": [
		{"text": "What should the fan club plan this week?", "fx": {"like": 3, "fans": 220, "rel": 3}, "reply": "We are on it! Voting teams, posters and a sing-along outside the studio."},
		{"text": "Ask the fans to stay kind online.", "fx": {"like": 4, "rep": 2, "rel": 2}, "reply": "Done. No drama, only support."},
	],
	"journalist": [
		{"text": "No comment on the rumour.", "fx": {"rel": -1, "scandal": 1}, "reply": "No comment is still a story. Page one."},
		{"text": "I'll give you the first interview after the show.", "fx": {"rel": 2, "like": 2}, "reply": "Now you're talking. I'll hold the front page."},
	],
	"coach": [
		{"text": "Can we fit in an extra vocal session?", "fx": {"rel": 2, "energy": -6}, "reply": "Six in the morning. Scales, then the bridge."},
	],
	"stylist": [
		{"text": "What look do you suggest for the live show?", "fx": {"rel": 2, "like": 1}, "reply": "Sharp shoulders, bold colour. Trust me."},
	],
	"default": [
		{"text": "Just checking in. How are you?", "fx": {"rel": 2}, "reply": "Surviving and singing. Same as you."},
	],
}

const EMAILS := {
	"welcome": {"subject": "Your Idol Star audition details", "from_role": "producer", "options": [
		{"text": "Thank you. I will be there early.", "fx": {"rep": 1, "rel": 2}, "reply": "That is the right answer. Early singers get the room on their side."},
		{"text": "Can I change my audition time?", "fx": {"rel": -1, "energy": 2}, "reply": "We can move you to the afternoon. Do not make a habit of it."},
	]},
	"notes": {"subject": "Audition notes from the panel", "from_role": "judge", "options": [
		{"text": "I will work on the breath control.", "fx": {"rel": 3, "rep": 1}, "reply": "Do that and the top notes will stop scaring you."},
		{"text": "I think the panel was too harsh.", "fx": {"rel": -2, "rep": 1}, "reply": "Noted. Bring a performance that leaves us no choice."},
	]},
	"interview": {"subject": "Interview request: The Sunday Voice", "from_role": "journalist", "options": [
		{"text": "Yes. Let's do the interview.", "fx": {"fans": 500, "like": 2, "energy": -6, "rel": 2}, "reply": "Brilliant. The photographer will love you."},
		{"text": "Only written questions, no photographer.", "fx": {"fans": 200, "rep": 2, "rel": 1}, "reply": "Agreed. A serious piece, then."},
		{"text": "No interviews right now.", "fx": {"rel": -1}, "reply": "Understood. The offer stands until the next round."},
	]},
	"fan_club": {"subject": "Fan club needs a decision", "from_role": "fanclub", "options": [
		{"text": "Buy a billboard near the venue.", "fx": {"money": -2500, "fans": 900, "like": 2, "rel": 2}, "reply": "The billboard is booked. Drivers will see your face all week."},
		{"text": "Keep it free: posters, flyers, phone banks.", "fx": {"fans": 350, "like": 3, "rel": 2}, "reply": "We have forty volunteers and a printer. This will work."},
		{"text": "Save the money. We might need it.", "fx": {"rel": -1}, "reply": "Smart. Quietly smart."},
	]},
}

const VOICEMAILS := {
	"help": "{npc}: {player}, pick up. I really needed that rehearsal. Call me back when you can.",
	"deal": "{npc}: It's {npc}. I had a paid booking for you and you did not pick up. The client found someone else. Call me.",
	"advice": "{npc}: It's {npc}. Listen to my notes before the show. Do not perform the note. Mean it. Good luck.",
	"check_in": "{npc}: Hey {player}, it's {npc}. Just checking in. Call me when you get a moment.",
	"rumour": "{npc}: {player}, call me back. There is a story going round and you should hear it from me first.",
}

const AUTO_TOPICS_BY_ROLE := {
	"contestant": ["check_in", "check_in", "help", "rumour"],
	"judge": ["advice"], "mentor": ["advice"], "producer": ["advice"],
	"manager": ["deal"], "host": ["check_in"], "lawyer": ["check_in"],
	"fanclub": ["check_in"], "journalist": ["rumour"], "coach": ["advice"], "stylist": ["check_in"],
}
