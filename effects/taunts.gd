extends RefCounted
## BOSS TAUNTS: what each boss spits at you.
##   "meet" - when you first walk up to him
##   "kill" - over your corpse (also quoted on the death screen)
##   "hit" / "low" / "parried" / "potion" - during the fight, now and then
## More of them in effects/taunts_more.gd. A line said is not said again until
## the whole pool is used up (fresh(): remembered in the game file).

const More = preload("res://effects/taunts_more.gd")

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
	"black_sun": {
		"meet": [
			"I ATE EVERY MORNING THERE EVER WAS. YOU ARE NOT EVEN BREAKFAST.",
			"THEY PRAYED TO ME FOR A THOUSAND YEARS. I NEVER GAVE A SHIT.",
			"ELEVEN GRAVES TO REACH ME. YOU COULD HAVE STAYED IN BED AND DIED THERE.",
		],
		"kill": [
			"NOBODY WILL REMEMBER. NOBODY IS LEFT TO.",
			"ALL THAT WAY. ALL THAT BLOOD. FOR FUCK ALL.",
			"LIE DOWN. IT WAS ALWAYS GOING TO BE DARK.",
			"YOU BURNED FOR A MOMENT. IT WAS PATHETIC.",
		],
		"rise": [
			"DID YOU THINK IT WAS SLEEPING? IT WAS BORED.",
			"LOOK UP, YOU LITTLE SHIT. LOOK AT ME.",
			"I HAVE BURNED OUT BEFORE. IT NEVER LASTS.",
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
	"black_sun": ["I REMEMBER THE TASTE OF YOU. ASH, AND EXCUSES.", "AGAIN. YOU COME BACK LIKE A FUCKING RASH."],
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
	"black_sun": [0.046, 4, 0.03, 2.0],  # from everywhere at once
	"ronin": [0.030, 3, 0.07, 0.0],     # your own pace
}


## A random line ("meet", "kill", "rise" or "potion") for a boss, or "" if it has none.
static func pick(boss_key: String, when: String) -> String:
	if when.begins_with("adapt_"):
		var habit: String = when.trim_prefix("adapt_")
		return _voice(boss_key, fresh(when, ADAPT.get(habit, []) + More.ADAPT.get(habit, [])))
	if when == "again":
		return fresh("again_" + boss_key, AGAIN.get(boss_key, []) + More.LINES.get(boss_key, {}).get("again", []))
	var own: Array = LINES.get(boss_key, {}).get(when, []) + X_LINES.get(boss_key, {}).get(when, []) + More.LINES.get(boss_key, {}).get(when, [])
	var any: Array = More.RHINO.get(when, []) if boss_key == "rhino" else More.ANY.get(when, []) + (POTION if when == "potion" else [])
	if any.is_empty() or (not own.is_empty() and randf() < 0.6):
		return fresh(when + "_" + boss_key, own)
	return _voice(boss_key, fresh(when + ("_rhino" if boss_key == "rhino" else ""), any))


## What he thinks of the weapon in your hands.
static func arms(boss_key: String, weapon: String) -> String:
	return _voice(boss_key, fresh("arms_" + weapon, ARMS.get(weapon, []) + More.ARMS.get(weapon, [])))


static func _voice(boss_key: String, line: String) -> String:
	return line.to_upper() if boss_key == "black_sun" else line


static var _said: Dictionary = {}     # (when there is no game file: tests)

## A line of this pool you have not heard yet. Once all of them were said it
## starts over, but the latest third still waits its turn.
static func fresh(pool: String, lines: Array) -> String:
	if lines.is_empty():
		return ""
	var tree := Engine.get_main_loop() as SceneTree
	var progress: Node = tree.root.get_node_or_null("Progress") if tree != null else null
	var book: Dictionary = progress.heard if progress != null and "heard" in progress else _said
	var heard: Array = book.get(pool, [])
	var left: Array = lines.filter(func(l): return not hash(l) in heard)
	if left.is_empty():
		heard = heard.slice(-int(lines.size() / 3.0)) if lines.size() >= 3 else []
		left = lines.filter(func(l): return not hash(l) in heard)
	var line: String = left.pick_random()
	heard.append(hash(line))
	book[pool] = heard
	return line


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


## X (Twitter) BRAWL LINES: the reply-guy dialect (ratio, cope, skill issue,
## who asked, touch grass, blocked...), spoken in each boss's own voice.
## Mixed into "meet" and "kill"; "rise" is said when he gets up for round two.
const X_LINES: Dictionary = {
	"warden": {
		"meet": ["Who the fuck asked you to come in here? Nobody. Literally nobody.", "Hot take: you're about to die. Very hot. Forge hot.", "Imagine walking into MY keep with that build. Couldn't be me."],
		"kill": ["L + ratio + melted.", "Skill issue. A molten fucking skill issue.", "Stay mad. Oh wait, you can't. You're slag."],
		"rise": ["You thought that was it? Cope.", "Get back here. I'm not done ratioing you."],
	},
	"jailer": {
		"meet": ["Your mentions are about to be a crime scene, sweetheart.", "I've read your whole history. You're getting chained for being cringe.", "Everyone's a tough guy online. Everyone's a tough guy until the hook."],
		"kill": ["Screenshot this. Your last pose.", "Blocked, reported, and hung on a meat hook.", "Cry about it in your cell. I'll read every tear."],
		"rise": ["Oh, you thought you WON? Delete that, sweetheart.", "Round two. Bring your little screenshots."],
	},
	"rhino": {
		"meet": ["(It reads your opinion. It snorts. It disagrees with its entire body.)", "(It looks at you like a reply guy it's about to flatten.)", "(It doesn't argue. It just charges. Absolute fucking unit.)"],
		"kill": ["(It ratio'd you. With its horn. Through your ass.)", "(Touch grass, it says. The grass is you now.)", "(It didn't read your last words. It sat on them.)"],
		"rise": ["(It gets back up. It's not done with this thread.)", "(It snorts out blood. Now it's personal.)"],
	},
	"archer": {
		"meet": ["Nobody asked you to climb up here, reply guy.", "I've been dunking on idiots from a distance my whole life. Hi.", "Keep running. Your cardio is the only thing about you worth following."],
		"kill": ["Called it. Hit it. Ratio'd it.", "Imagine dying to someone you never even saw. Embarrassing as fuck.", "Log off. Permanently."],
		"rise": ["Missed me? Course you did. You miss everything.", "Reloading. Unlike your brain."],
	},
	"duelist": {
		"meet": ["Ah, a reply guy with a sword. How fucking quaint.", "I've read better arguments scratched on a latrine wall.", "You bring a hot take to a duel. I bring a blade."],
		"kill": ["Didn't read all that. Merely won.", "Your form is cringe, your stance is cringe, and your corpse is mid.", "Kindly log off, peasant. Forever."],
		"rise": ["A small correction to your victory, darling: no.", "You thought you had the last word? Adorable. I edit."],
	},
	"monk": {
		"meet": ["I have considered your point of view. It is shit.", "Breathe in. Breathe out. Shut the fuck up.", "Your inner peace has been reported for spam."],
		"kill": ["Touch grass, child. Ah, you are. Face first.", "The universe has ratio'd you, my son.", "Cope. Seethe. Bleed. In that order."],
		"rise": ["My faith is unbroken. Unlike your fucking spine.", "You mistook my silence for losing the argument?"],
	},
	"widow": {
		"meet": ["Oh, a man with opinions. How chilling.", "Slide into my lake, darling. It's as cold as my replies.", "You look like you lose every argument and post about it after."],
		"kill": ["Frozen mid-sentence. Like every one of your threads.", "Sorry, I don't date men who finish this fast.", "Left on read. Left on ice."],
		"rise": ["Finished? Darling, I haven't even started being cruel.", "Another round. Try to last longer this time, sweetie."],
	},
	"shaman": {
		"meet": ["The spirits have seen your posts. They're embarrassed for you.", "I predicted this fight three moons ago. You lose. Hot take.", "The storm doesn't care about your feelings. Neither do I."],
		"kill": ["Fried. Like your little brain in every argument you've ever had.", "The spirits ran a poll. You lost the poll.", "The thunder says: who the fuck asked?"],
		"rise": ["The storm is trending. You are not.", "Up again! The spirits demand a sequel."],
	},
	"reaper": {
		"meet": ["Your name's been on my list longer than you've been posting shit.", "Nobody will quote you after today. Nobody quoted you before either.", "I've buried better takes than yours."],
		"kill": ["Account deactivated.", "Even your followers skipped the funeral. All three of them.", "Rest in piss."],
		"rise": ["Death doesn't log off, little soul.", "You can't block me. I'm inevitable."],
	},
	"fox": {
		"meet": ["lmaooo look at this guy. LOOK at him!", "Ratio incoming. From behind you. Get it?", "You fight like you type: slow and wrong."],
		"kill": ["L. Massive L. Biggest L I've seen all week.", "Skill issue, dumbass! Git gud lmao.", "Hahaha! Screenshotting this for the group chat!"],
		"rise": ["Nope! Not done! Round two, dumbass!", "You really thought you won? Delete your account."],
	},
	"toller": {
		"meet": ["The bell tolls for every idiot who thought he was right. Ding, dumbass.", "I've heard your argument. The bell is louder, and smarter.", "Ring ring. That's your last reply."],
		"kill": ["Ding dong, your take is dead.", "Ring it once for the corpse. Twice for the ratio.", "The whole town heard you lose. Every fucking bell."],
		"rise": ["The bell isn't done ringing. Neither am I.", "Second toll. Louder. For the idiots in the back."],
	},
	"black_sun": {
		"meet": ["YOU HAVE A SWORD AND A HAT. I HAVE THE FUCKING SKY.", "ANOTHER ONE WHO THINKS THE STORY IS ABOUT HIM."],
		"kill": ["DELETED.", "NO ONE IS COMING TO READ YOUR LAST WORDS."],
		"rise": ["THAT WAS THE POLITE VERSION OF ME."],
	},
	"ronin": {
		"meet": ["Look at you. Every bad take you ever had, holding a sword.", "I'm your alt account, and I'm better at this than you.", "I've read all your drafts. They're shit."],
		"kill": ["Even your alt account is ashamed of you.", "Main character? You were an extra in your own fucking life.", "I win the argument. I always win the argument with you."],
		"rise": ["You can't mute your own voice.", "Get up. We're not done arguing with ourselves."],
	},
}

## Said by any boss when you drink a potion (now and then).
const POTION: Array = [
	"Imagine needing a potion. Couldn't be me.",
	"Drink up, crybaby. Mommy can't hear you.",
	"Healing? Cope harder.",
	"Oh, a little drink? Is the big bad hero thirsty?",
	"Chug your little juice box, loser.",
	"Ratio'd so hard you need medicine.",
	"Sip your cope, it won't help.",
]

## Said by any boss when he works out a habit of yours (BossMind tactics).
const ADAPT: Dictionary = {
	"timing": ["Same parry rhythm every fucking time. Watch this.", "Nice parry. I've seen it forty times now, dumbass."],
	"bait": ["You flinch before I even swing, you twitchy little shit.", "Mashing parry like a panicked idiot. I'll just wait."],
	"dodge": ["Roll, roll, roll. Got any other ideas in that empty skull?", "All you do is dodge. Coward."],
	"side": ["You always dodge the same way, genius. I'll meet you there.", "Same side again? You're so fucking predictable."],
	"greed": ["One more hit, right? Greedy little bastard.", "You never know when to stop. I do."],
	"hunt": ["Get back here, you spineless fuck.", "Running isn't a strategy. It's just cardio for losers."],
	"thirst": ["I know exactly when you'll reach for that bottle, drunk.", "Thirsty yet? You're about to be, bitch."],
	"lead": ["Dance left, dance right. I'm already aiming there, idiot.", "Your footwork reads like a children's book."],
	"plan": ["Fine. New plan. You still die.", "That didn't work? Whatever. I've got worse for you, shithead."],
}
