extends RefCounted
## BOSS TAUNTS: what each boss spits at you.
##   "meet" - when you first walk up to him
##   "kill" - over your corpse (also quoted on the death screen)
## Switch them off in Settings ("Boss taunts").

const LINES: Dictionary = {
	"warden": {
		"meet": [
			"Another soft little shit for the forge.",
			"I've melted down better men than you for horseshoes.",
			"Walk closer, maggot. I want to hear you squeal.",
		],
		"kill": [
			"Pathetic. You'll make a shit horseshoe.",
			"That's it? I've had harder shits than you.",
			"Sweep that up. It used to be a hero.",
			"Your mother should've swallowed.",
		],
	},
	"jailer": {
		"meet": [
			"Fresh meat. Ohh, you'll scream so pretty.",
			"Your cell's ready. It still smells like the last idiot.",
			"Come here, sweet thing. Daddy's got chains.",
		],
		"kill": [
			"Hang it up with the others. Let the rats have the eyes.",
			"You died like you lived: on your knees.",
			"I've had prisoners piss themselves with more dignity.",
			"Shhh. Nobody's coming for you. Nobody ever liked you.",
		],
	},
	"rhino": {
		"meet": [
			"(It looks at you. It takes a huge, steaming shit. It's not afraid.)",
			"(It snorts. You smell like prey and piss.)",
			"(It scrapes the stone. It's going to wear you as a hat.)",
		],
		"kill": [
			"(It sits on what's left of you. Comfortably.)",
			"(It sniffs your corpse, and pisses on it.)",
			"(It's already forgotten you. You were that forgettable.)",
			"(It rolls in you. You're its perfume now.)",
		],
	},
	"archer": {
		"meet": [
			"Stand still, fuckwit. It's kinder that way.",
			"I could hit you blindfolded. Drunk. From the next valley.",
			"Run. Go on. I love a moving shit-stain.",
		],
		"kill": [
			"One arrow. You weren't even worth two.",
			"I've shot rabbits that put up more of a fight. Ugly rabbits.",
			"Bullseye, you dumb sack of meat.",
			"Lie there and think about how shit you are.",
		],
	},
	"duelist": {
		"meet": [
			"Ah. A peasant who found a sword. Adorable.",
			"En garde, you clumsy cunt.",
			"Please, try to be less disappointing than your parents expected.",
		],
		"kill": [
			"You fence like a drunk fucks: badly, and over too fast.",
			"I've seen corpses with better footwork. Yours, now.",
			"Exquisite. An exquisite waste of my afternoon.",
			"Next time, bring someone who knows how to hold a blade.",
		],
	},
	"monk": {
		"meet": [
			"I have meditated for forty years on how to break you, worm.",
			"Peace be with you. My fist will be in you.",
			"Kneel, and I'll only shatter half your teeth.",
		],
		"kill": [
			"Enlightenment is seeing what a worthless bag of shit you were.",
			"Your soul left your body screaming like a little bitch.",
			"I will pray for you. I will pray that you stay dead.",
			"Even your blood is weak. Look at it. Pale, fucking pathetic.",
		],
	},
	"widow": {
		"meet": [
			"Oh, look. Another husband. They never last.",
			"Come warm me up, darling. You'll freeze from the inside.",
			"My last lover lasted longer than you will. He's in the ice.",
		],
		"kill": [
			"There. Now you're finally pretty.",
			"Frozen with your mouth open. How fucking fitting.",
			"I'll put you on the shelf with the other disappointments.",
			"You were cold in bed anyway.",
		],
	},
	"shaman": {
		"meet": [
			"The spirits laugh at you. They're laughing right now. Hear them?",
			"I see your future, worm. It's short and it's full of shit.",
			"The storm wants a toy. Hello, toy.",
		],
		"kill": [
			"The spirits are fighting over who has to keep your useless soul.",
			"Cooked. You smell like burnt pork and failure.",
			"Your ancestors just turned away from you in shame.",
			"I'll grind your bones for snuff. Bad snuff.",
		],
	},
	"reaper": {
		"meet": [
			"I've had your name on my list since the day you shat yourself at birth.",
			"Every soul I take begs. You'll beg the loudest.",
			"Don't worry. Nobody will miss you.",
		],
		"kill": [
			"Another worthless soul. I'll use you to scrub the floor.",
			"Even death is embarrassed to take you.",
			"Your funeral will be empty. I checked.",
			"Weep, little ghost. Forever. Nobody's listening.",
		],
	},
	"fox": {
		"meet": [
			"Hiii, dumbass. Behind you. No, the other behind.",
			"You're so slow I could fuck your sword and you'd never notice.",
			"Oh, you're the hero? Shit, I'm scared. Not really.",
		],
		"kill": [
			"Behind you, idiot. Again. Every single fucking time.",
			"I'll wear your hat. It's the only good thing about you.",
			"Hahaha! You died! Of course you died. Look at you.",
			"Go cry to the menu, sweetheart.",
		],
	},
	"toller": {
		"meet": [
			"The bell tolls for you, you miserable little turd.",
			"Every toll is a corpse. You'll be a quiet one.",
			"Kneel under the bell. It's the last music you'll hear.",
		],
		"kill": [
			"Ring it once for the dead. Twice for how shit he was.",
			"Your skull will make a fine clapper.",
			"The town won't even look up. That's how little you mattered.",
			"Silence. Finally. You talked too much for a corpse.",
		],
	},
	"ronin": {
		"meet": [
			"Look at me. This is what you are under the hat: nothing.",
			"Every mistake you ever made, I learned from. Every one.",
			"I'm you without the cowardice. Let's see which one walks away.",
		],
		"kill": [
			"I always knew you were the weak half.",
			"You died exactly like I knew you would. Predictable piece of shit.",
			"Stay down. You were only ever my rough draft.",
			"Go home. Oh wait. You don't have one. You never did.",
		],
	},
}


## "again": a boss that REMEMBERS you (he learned from your last fight).
const AGAIN: Dictionary = {
	"warden": ["You again? I remember how you squeal. Let's hear it.", "Back for another melting, you thick little shit?"],
	"jailer": ["Oh, my favourite prisoner came back. I kept your chains warm.", "I know every way you wriggle now, sweetheart."],
	"rhino": ["(It knows your smell. It remembers which way you run.)", "(It snorts. It has been waiting. It has been practising.)"],
	"archer": ["I know where you run now, rabbit. I already aimed there.", "Same footwork, same idiot. One arrow."],
	"duelist": ["I studied your little dance. It's even worse the second time.", "Ah, the peasant returns. I've memorised all three of your moves."],
	"monk": ["I meditated on your weakness. It took no time at all.", "Your body remembers my fists. Mine remembers your fear."],
	"widow": ["Back so soon, darling? I knew you'd crawl back.", "I remember how you breathe when you're scared. Breathe for me."],
	"shaman": ["The spirits told me your every trick. They were laughing.", "I wove a new storm, just for you. It knows your name."],
	"reaper": ["Your soul already knows the way to me. Stop resisting.", "I kept your grave open. It missed you."],
	"fox": ["Hiii again, dumbass! I learned all your moves. All two of them.", "Same tricks? Ha! I'll be behind you before you blink."],
	"toller": ["The bell remembers you. It's been tolling your name all night.", "Back to the belfry, little corpse? Your rope is ready."],
	"ronin": ["I learned from you. I'm always learning from you.", "Every time you die, I get better. Thank you."],
}


## HOW EACH ONE TALKS: seconds per letter, letters per syllable, pitch
## wander, volume (dB). The voices themselves are built in effects/sfx.gd.
const TALK: Dictionary = {
	"warden": [0.042, 4, 0.06, 2.0],    # slow, crushing
	"jailer": [0.030, 3, 0.18, 0.0],    # sing-song and creepy
	"rhino": [0.034, 5, 0.12, 2.0],     # grunts
	"archer": [0.024, 3, 0.04, -1.0],   # clipped, flat
	"duelist": [0.024, 3, 0.14, -1.0],  # prissy lilt
	"monk": [0.036, 4, 0.03, 0.0],      # one chanted note
	"widow": [0.034, 3, 0.10, -2.0],    # slow, breathy
	"shaman": [0.026, 2, 0.25, -1.0],   # cackling, all over the place
	"reaper": [0.044, 4, 0.05, 0.0],    # dead slow
	"fox": [0.017, 2, 0.22, -2.0],      # rapid, giggly
	"toller": [0.040, 4, 0.04, 1.0],    # tolling
	"ronin": [0.030, 3, 0.07, 0.0],     # your own pace
}


## A random line ("meet" or "kill") for a boss, or "" if it has none.
static func pick(boss_key: String, when: String) -> String:
	var lines: Array = LINES.get(boss_key, {}).get(when, [])
	return "" if lines.is_empty() else lines.pick_random()


## "arms": when he figures out your weapon (BossMind tactic "arms"),
## he lets you know what he thinks of it. Any boss, any voice.
const ARMS: Dictionary = {
	"katana": [
		"A katana. How original. Every dead fool in this land carried one.",
		"Nice little butter knife. Let's see if you can parry with it.",
	],
	"odachi": [
		"That oversized plank is too slow, you lumbering idiot. I'll be inside it before you lift it.",
		"Compensating for something with that giant sword? I'll make it your coffin lid.",
		"Swing that slab one more time. I'll gut you while you wind up.",
	],
	"daggers": [
		"Two little toothpicks and a lot of running. Run out of breath yet?",
		"Dance all you like, rat. Your legs give out before my arms do.",
		"Stop scratching me with those needles and fight like a man.",
	],
	"yari": [
		"A stick with a point. Once I'm past the tip, you're just a coward holding a broom.",
		"Keep poking from over there. I'm coming to shove that pole down your throat.",
		"All reach, no balls. Let me get close.",
	],
	"kusarigama": [
		"A sickle on a dog leash. Swing it, farm boy. I'll wrap that chain around your neck.",
		"Keep whipping from over there, coward. Chains break. So do you.",
	],
	"fists": [
		"Bare knuckles? Come on then. I'll break every finger you've got.",
		"Punch all you like, little brawler. Lose your rhythm once and you're paste.",
	],
	"bow": [
		"Plinking from the back like a coward. I'm coming to snap that twig over your skull.",
		"An archer? Run, rabbit. You can't shoot what's already on top of you.",
	],
	"talisman": [
		"Paper and sparks? I've pissed out bigger fires than you.",
		"Burn me all you want, witch. Your little embers run out. My patience doesn't.",
		"Cute magic trick. Now watch me walk straight through it.",
	],
}
