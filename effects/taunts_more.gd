extends RefCounted
## MORE FILTH: the second book of taunts, mixed into effects/taunts.gd.
## Per boss: "meet", "kill", "rise", "again" (he remembers you) and "hit" (his
## blow just landed). Below them, lines for any mouth: ANY.

const LINES: Dictionary = {
	"warden": {
		"meet": ["I've scraped tougher shit than you off my anvil.", "You came through my door to die? Wipe your fucking feet first.", "Look at that hat. Look at that stick. Look at this sad bastard.", "I'll hammer you so flat they'll bury you in an envelope.", "Another prick with a destiny. The slag heap's full of them.", "Bend over the anvil, hero. This'll be quick and ugly."],
		"kill": ["One hammer. One dipshit. Simple work.", "I've coughed up things with more fight in them.", "You're not even good scrap, you useless fuck.", "Piss on him. He's still smoking.", "There. Now you're the shape of your future.", "That sound? That was your spine giving up on you too.", "Dead, flat and stupid. Two of those are my doing."],
		"rise": ["You cracked my armour. I'll crack your fucking skull.", "On my feet, you little bastard. And I'm hot now.", "That tickled. Now hold still, dickhead.", "You think iron stays down? Iron doesn't give a shit."],
		"again": ["Back again, you stubborn turd? The anvil still has your dent.", "I kept your teeth. Come get them.", "How many times do I have to flatten the same arsehole?"],
		"hit": ["Hah! Felt that in your balls, didn't you?", "That's called a hammer, dipshit.", "Dented already. Cheap fucking metal.", "Crunch. My favourite word."],
	},
	"jailer": {
		"meet": ["Ooh, a visitor. I'll have you crying by supper, you little shit.", "I've got a hook for every hole in your story.", "Don't be shy. The last one shat himself too.", "Smell that? That's hope. It rots fastest down here.", "I'll peel you like a boiled fucking egg, sweetheart.", "You walked into a prison. On purpose. Dumb bastard."],
		"kill": ["Aww. It stopped wriggling. Useless fucking toy.", "Life sentence served. All nine seconds of it.", "I'll name a bucket after you. The shit bucket.", "You break so easy. Didn't anyone love you properly?", "The rats said you taste like failure. They still ate.", "Sleep tight, dickhead. I'm keeping the hat.", "I've had stains on this floor that begged better."],
		"rise": ["Naughty, naughty. Now I get the rusty hooks.", "You broke my lantern, you little fuck. I liked that lantern.", "Ohh, I'm awake now, sweet thing. Wide awake.", "Cute. Now I'm going to take my fucking time."],
		"again": ["You came BACK? Nobody comes back. You sick little bastard.", "I still have your screams in a jar. Let's fill another.", "Same cell, same chains, same pathetic whimpering?"],
		"hit": ["Squeal for me. Oh, that's a good one.", "Got you right in the soft bits, sweetheart.", "Hook, line and shithead.", "Shhh, shhh. It gets so much worse."],
	},
	"rhino": {
		"meet": ["(It farts. The torches lean away. You are next.)", "(It looks at your little sword. It looks amused. It's a fucking rhino.)", "(It has flattened braver idiots before breakfast.)", "(It licks its horn. It's picturing you on it.)", "(It lowers its head. Yours is about to be lowered too.)", "(It doesn't know what a hero is. It knows what paste is.)"],
		"kill": ["(It wipes you off its foot on a rock. Like shit. Exactly like shit.)", "(It has stepped in worse. Not often.)", "(It picks a rib out of its teeth. Yours. Tastes like coward.)", "(It walks away. It didn't even notice you were a person.)", "(It uses your sword as a toothpick, then breaks it.)", "(It dumps a boulder on you. The boulder has more personality.)", "(It breeds. You didn't. Nature is fucking brutal.)"],
		"rise": ["(It's bleeding. It's furious. You are so fucked.)", "(It gets up. The ground apologises.)", "(You hurt it. It is going to hurt your whole bloodline.)", "(It roars. Something warm runs down your leg.)"],
		"again": ["(It remembers how you crunch. It has missed it.)", "(Oh look. The squishy one is back for more.)", "(It still has a bit of you stuck in its toes.)"],
		"hit": ["(It felt a small bump. That was you.)", "(Four tons of 'fuck off', delivered.)", "(It snorts. It thinks that was foreplay.)", "(Your ribs have become a rumour.)"],
	},
	"archer": {
		"meet": ["I've been watching you climb for an hour. You run like shit.", "I named an arrow after you. It's called 'Dickhead'.", "Pick an eye. Left or right. I'm feeling generous.", "Wind's good. Light's good. You're fucked.", "You brought a sword up a mountain to an archer. Think about it, genius.", "I don't miss. Your father should have."],
		"kill": ["Right through the ego. Lovely.", "I'd pull the arrow out, but it's worth more than you.", "Dead before your last stupid thought finished loading.", "The crows get the eyes. The worms get the rest. Nobody gets the point.", "You had one job. Move. You fucked it up.", "Another trophy? No. I don't hang garbage on my wall.", "I wasn't even trying, you slow bastard."],
		"rise": ["Lucky cut, arsehole. Now I stop being polite.", "Fine. All the arrows, then. All of them. In you.", "The wind changed. It thinks you're a prick too.", "You got close once. Enjoy the fucking memory."],
		"again": ["You again? I still have shit on my boots from last time.", "Welcome back, pincushion.", "I kept the same arrow. It knows the way in."],
		"hit": ["Thunk. Beautiful fucking sound.", "That one had your name on it. Spelled 'moron'.", "Stop catching them with your body, idiot.", "Next one goes somewhere personal."],
	},
	"duelist": {
		"meet": ["Do wipe the shit off your boots. This is a duel, not a barn.", "I shall kill you quickly. Looking at you is unpleasant.", "What a stance! Did a constipated goat teach you?", "My tailor would weep. My blade will merely laugh, you filthy oaf.", "I've duelled barons, bastards and one very angry goose. You rank fourth.", "Shall we? I've a bath to take and you're clearly allergic to them."],
		"kill": ["Touché, arsehole.", "I'd compliment your last move, but I'm a dreadful liar.", "Do stop bleeding on the marble, you uncultured shit.", "A swordsman? You were a coat rack with ambitions.", "Send my regards to everyone else who sucked at this.", "Clean kill. Dirty peasant.", "I'd say you died with honour. You died with your mouth open, darling."],
		"rise": ["You cut my coat. My COAT, you miserable fuck.", "Very well. The gloves are off, and so shall be your head.", "I was being charming. That's over, you prick.", "How vulgar. I felt that. I'll make you feel everything."],
		"again": ["Oh, it's you. I'd hoped you'd taken up knitting.", "Back for another lesson? The first one clearly fell out of your arse.", "Do try a new mistake this time. I'm bored shitless."],
		"hit": ["And that is what we call a blade, you turnip.", "Sloppy. Wet. Embarrassing. And that was only your guard.", "Oh dear, was that your good side?", "Point to me. The pointy bit's in you, dickhead."],
	},
	"monk": {
		"meet": ["All life is suffering. Yours is about to be fucking excessive.", "I took a vow of silence. You're worth breaking it. Fuck off.", "The river does not hate the turd. It simply carries it away.", "Empty your mind. Ah. Already done, I see.", "I have forgiven your sins. My knuckles have not.", "Let go of attachment. Starting with your teeth."],
		"kill": ["You have become one with the floor. Ugly fucking floor.", "The lesson was pain. You failed it anyway.", "Impermanence, you see? You lasted about as long as a fart.", "Reincarnate as something useful. A bucket, perhaps.", "Even the void said 'not this prick'.", "I felt compassion once. It passed. So did you.", "Your last breath smelled of regret and piss."],
		"rise": ["I have found my centre. It wants you dead, arsehole.", "The blood washes away my patience.", "One hand clapping is a riddle. Two fists in your face is an answer.", "I was at peace. You fucked it up."],
		"again": ["You return, like a bad smell in the temple.", "Suffering repeats itself. So do you, you dense bastard.", "I prayed you'd stay dead. The gods have a shit sense of humour."],
		"hit": ["Breathe through it, bitch.", "That was the gentle palm.", "Did your ancestors feel that? Good.", "Pain is a teacher. You're a fucking slow student."],
	},
	"widow": {
		"meet": ["Oh, darling. You're the best they could send? Things must be shit out there.", "I've buried nine husbands. You wouldn't make the wedding.", "Such a warm little idiot. Let's fix that.", "Don't stare, sweetheart. Better men froze with that same stupid face.", "Come closer. I promise it'll be brief. With you, it always is.", "I can hear your heart. It's shitting itself."],
		"kill": ["Stiff at last. First time for everything, darling.", "I'd cry, but it would freeze, and you're not worth the fucking effort.", "Look at you. A lawn ornament with regrets.", "Ten out of ten corpses agree: you were the disappointing one.", "Sleep, sweetheart. Somebody finally put you out of my misery.", "I'll use you as a doorstop. You'll finally hold something up.", "Cold, quiet, useless. You'd have made a perfect husband."],
		"rise": ["You tore my veil, you clumsy fuck. Now look at me.", "Till death do us part? Yours, darling. Repeatedly.", "Oh, now I'm in a mood.", "The last man who hurt me is a very nice fountain now."],
		"again": ["You again. Clingy little shit, aren't you?", "I'd started to forget your face. It was lovely.", "Did you miss me, or do you just love losing?"],
		"hit": ["Did that sting, sweetheart? Good.", "Cold hands, dead fucking heart.", "Oh, you make such pathetic little noises.", "Shiver for me, darling."],
	},
	"shaman": {
		"meet": ["I threw the bones this morning. They spelled 'dickhead'. And here you are!", "The thunder has a question: what the fuck are you wearing?", "Your aura is brown. Hee hee! It's brown!", "I licked a toad and saw your death. The toad laughed too.", "The spirits took a vote. You're a unanimous arsehole.", "Come, come! I need a new skull to piss in!"],
		"kill": ["Crispy outside, stupid inside!", "Your soul looks like a wet fart. The spirits won't touch it!", "I asked the dead if you were special. They pissed themselves laughing.", "Boom! Hee! Bits of idiot everywhere!", "I'll shake your bones in a gourd. Shit rhythm, probably.", "The sky pissed on you and you DIED!", "Even your ghost tripped over your corpse."],
		"rise": ["You woke the BIG one, you stupid, stupid fuck!", "Hee hee! I died a bit! It was great! Your turn!", "The storm is inside me now! It's very fucking angry!", "The mask is off, little worm. You won't like what's under it."],
		"again": ["The toad said you'd be back! I owe the toad money!", "You smell the same! Fear and old piss!", "Again! Again! I love it when they're this fucking dumb!"],
		"hit": ["Zap! Right in the stupid!", "Dance, worm, dance!", "Hee! Your hair's on fire! No? Give it a second!", "The spirits say: ha ha, fuck you!"],
	},
	"reaper": {
		"meet": ["You're late. Even at dying you're a lazy shit.", "I've reaped kings. You're a fucking chore.", "I dug it shallow. You're not worth the back pain.", "Any last words? Shorter. I don't give a shit.", "Everyone dies. You're just going to look stupid doing it.", "I read your life. Skipped most of it."],
		"kill": ["Filed under 'who gives a fuck'.", "Your whole life flashed before my eyes. I yawned.", "One more in the ground. The worms filed a complaint.", "Your headstone will say 'here lies some prick'.", "You fought death. Death was on its fucking lunch break.", "Even your shadow left early.", "I've harvested turnips with more to live for."],
		"rise": ["You killed Death. Think about that, you dumb bastard.", "I am the end. I don't have one, dickhead.", "Now you've pissed off the undertaker.", "My grave spat me out. Yours won't."],
		"again": ["I closed your file. Now I have to open it again, you inconsiderate shit.", "You died here. Take the fucking hint.", "Your grave is still warm. So is my seat."],
		"hit": ["One foot in. Want help with the other?", "That's a piece of your soul. Smells like shit.", "Bleed faster. I have appointments.", "Tick, tock, dickhead."],
	},
	"fox": {
		"meet": ["Ooh, ooh, let me guess: tragic past, big sword, tiny everything else?", "I've been here the whole time, dumbass. I stole your lunch.", "Nice hat! Did your mum pick it, or do you hate yourself?", "Bet you can't hit me. Bet you can't hit SHIT.", "I farted in this smoke. You're breathing it. Hi!", "You look like you clap when you find your own arse."],
		"kill": ["Hee! You looked left! Why would you look LEFT, you muppet?!", "I barely did anything! You just suck!", "I'm gonna draw a dick on your corpse. Hold still. Oh wait.", "Dead! Dumb! Mine! Best day ever!", "I've seen puddles dodge better, you wet bastard!", "That was so bad I almost felt bad. Almost! Hahaha, no.", "Your ghost is gonna be so shit at haunting."],
		"rise": ["Psych! You killed a pile of leaves, dipshit!", "Nine tails, dumbass! NINE! Can you even count?", "Ow. Rude. Now I'm gonna be a real bitch about it.", "Okay, playtime's over. Kidding! Playtime's just WORSE now!"],
		"again": ["You came back! I LOVE it when the toy comes back!", "I told everyone how you died. We laughed so fucking hard.", "Still got that stupid hat? Still got that stupid face? Yep and yep!"],
		"hit": ["Boop! Right in the kidney!", "Too slow! Too dumb! Too slow AND dumb!", "Hahaha! Your FACE!", "Tag! You're shit!"],
	},
	"toller": {
		"meet": ["I've been deaf for thirty years and you're still too fucking loud.", "One toll for births. One for deaths. None for dipshits like you.", "Climb all those stairs just to be rung like a cheap spoon.", "The bell weighs nine tons. You weigh fuck all.", "I'll ring you till your ears shit blood.", "They call me when someone matters. I came for free."],
		"kill": ["Bong. That's the sound of an empty head, that is.", "I rang you once and you broke, you cheap bastard.", "Scrape him off the bronze. He's ruining the note.", "Hear that? Nobody crying. Not one poor fucker.", "I'll toll thirteen. Unlucky and useless.", "You died off-beat. Typical.", "The pigeons shit on better men than you."],
		"rise": ["You cracked my bell. MY BELL. You absolute piece of shit.", "Hear it now? That's the big one. That's for you.", "Midnight, arsehole. All twelve. Up your nose.", "I was ringing softly. Out of pity. Fuck pity."],
		"again": ["You again? I'd just got the smell of you out of the rope.", "Encore for the idiot.", "I tolled your death already. Don't make me look like a liar, you prick."],
		"hit": ["BONG. Right in the brain, if you had one.", "In tune. Finally something useful out of you.", "Ringing ears? Good. Bleeding ones? Better.", "That's the quarter hour, shithead."],
	},
	"black_sun": {
		"meet": ["I HAVE WATCHED YOU YOUR WHOLE LIFE. IT WAS FUCKING BORING.", "YOU CLIMBED ALL THIS WAY TO DIE UNDER ME. LIKE EVERYTHING ELSE, YOU SMALL SHIT.", "I BURNED THE GODS. YOU ARE A CANDLE FART.", "KNEEL. OR DON'T. ASH HAS NO KNEES.", "YOUR KIND NAMED ME HOLY. I SHAT PLAGUES ON THEM.", "LOOK AT ME UNTIL YOUR EYES RUN DOWN YOUR STUPID FACE."],
		"kill": ["A SPARK. A WET ONE.", "I HAVE SEEN FLIES DIE WITH MORE MEANING.", "THAT WAS YOUR WHOLE LEGEND. WHAT A FUCKING WASTE.", "BACK TO DIRT, YOU ARROGANT LITTLE TURD.", "THE WORLD ENDS AND YOU COULDN'T EVEN DELAY IT BY AN AFTERNOON.", "NIGHT WINS. NIGHT ALWAYS WINS, DICKHEAD.", "I WILL NOT EVEN REMEMBER WHICH ONE YOU WERE."],
		"rise": ["YOU PUT OUT ONE EYE. I HAVE A WHOLE FUCKING SKY.", "GOOD. NOW BURN PROPERLY.", "I WAS DIMMED FOR YOUR COMFORT. ENOUGH OF THAT SHIT.", "SUNS DO NOT DIE, WORM. THEY GET ANGRY."],
		"again": ["THE SAME INSECT. THE SAME WINDOW.", "I ERASED YOU. WHY THE FUCK ARE YOU STILL WRITTEN?", "DAWN AFTER DAWN AFTER YOU, YOU PERSISTENT SHIT."],
		"hit": ["THAT WAS ONE RAY.", "SMELL THAT? THAT IS YOU, COOKING.", "BLISTER, YOU LITTLE SHIT.", "YOU BLEED LIKE EVERYONE ELSE. HOW FUCKING DULL."],
	},
	"ronin": {
		"meet": ["You practised all that and you still stand like an idiot.", "I know what you did. I know what you didn't do. Coward.", "They all died for you, and you turned out like this. Shit trade.", "Nice sword. Mine's the same, but the man behind it isn't a fuck-up.", "You talk to yourself at night. I'm the one who's sick of listening.", "Go on, hero. Disappoint one more person."],
		"kill": ["Finally. One of us needed to shut you up.", "You lost to yourself. How fucking sad is that?", "I'll live your life now. It can't get worse.", "That's the bravest you ever were, and it was still shit.", "Bury him? No. He'd only fuck that up too.", "Every road led here, and you tripped on all of them.", "I hated being you. Everyone would."],
		"rise": ["You can't kill what you never dared to look at, you gutless shit.", "We don't die that easy. We just wish we did.", "Again. Until you mean it, you half-arsed bastard.", "Good cut. Mine now."],
		"again": ["Back to stare at the mirror, you vain fuck?", "I've lived in your head all this time. It's a shithole.", "You trained. So did I. I just didn't cry about it."],
		"hit": ["You knew that was coming. You always know. You're just slow.", "That's for everyone you left behind, arsehole.", "Remember that scar? Here's its twin.", "Pathetic. I'd say try harder, but that WAS harder."],
	},
}

## Any boss says these (the rhino has his own, the Black Sun shouts them).
const ANY: Dictionary = {
	"hit": ["Block with your sword, not your face, dumbass.", "Oof. That one's going to piss blood later.", "Were you ASLEEP? Fucking hell.", "Ha! Right in the dignity.", "You walked into that. You actually fucking walked into it.", "Free hits! Get your free hits here!", "That's gonna bruise. If you live, which you fucking won't.", "Was that your plan? Shit plan."],
	"low": ["Look at you. Held together with spit and bad decisions.", "One more tap and you're soup, dipshit.", "Limp faster, you sad bastard.", "I can smell it. You've shit yourself, haven't you?", "You're leaking, hero. Everywhere.", "Beg. Go on. I won't stop, I just want to hear it.", "Nearly dead and still ugly.", "Want to call your mother? She won't pick up either.", "That's not a health bar, that's a fucking apology.", "Fall over already, you stubborn little shit."],
	"parried": ["Clang, clang, clang. Do you do anything else, you boring fuck?", "Stop fucking blocking and die!", "Oh, look at Mister Perfect Timing. Prick.", "Block THIS one, you smug little bastard!", "Lucky. Lucky. LUCKY. Fuck!", "You hide behind that sword like it's your mother's skirt.", "All right, you can parry. You're still a dickhead.", "How are you... stop that. Stop that, you shit!"],
	"potion": ["Bottoms up, you leaky bastard.", "Drink it. It'll all come out of the holes anyway.", "What's in that, courage? Doesn't fucking work.", "Aww, does the baby need his bottle?", "Smells like piss. Is it piss? You're drinking piss.", "Healing? Great. More of you to break.", "Suck it down, you thirsty little shit.", "One potion short of a spine, this one.", "Drinking on the job. No wonder you're shit at it."],
}
const RHINO: Dictionary = {
	"hit": [], "low": ["(It smells the end of you. It smells like wet dog and shame.)", "(You're limping. It loves limping.)", "(One more nudge and you're a rug.)"],
	"parried": ["(It hates your stupid shiny stick.)", "(It is confused. Meat does not usually go 'clang'.)", "(It snorts. Block a fucking landslide, then.)"],
	"potion": ["(It watches you drink. It will just squeeze it back out.)", "(It drinks from puddles. It still thinks you're disgusting.)", "(It waits politely. No it fucking doesn't.)"],
}

const ADAPT: Dictionary = {
	"timing": ["You parry like a clock. A cheap, shitty clock.", "One, two, clang. One, two, clang. Now guess what three is, arsehole."],
	"bait": ["Made you flinch. Made you flinch AGAIN. Fucking hilarious.", "Go on, press it. Press it, you nervous little prick.", "You parried the air. The air, dumbass."],
	"dodge": ["Tumble, tumble, little turd.", "You've spent more time on the floor than the fucking rug.", "Is this a fight or are you putting out a fire?"],
	"side": ["You lean the same way every time. Bad leg or bad brain?", "I could draw a map of where you'll be, you obvious shit."],
	"greed": ["Got greedy, got gutted. Classic dickhead.", "Hands off. You've had your little tickle."],
	"hunt": ["Come back! I haven't finished ruining your fucking day!", "I've seen shit slide downhill with more backbone."],
	"thirst": ["Reach for that bottle. I fucking dare you.", "I'm going to make you drop it, and then I'm going to laugh."],
	"lead": ["You run in straight lines, genius. Arrows love that shit.", "I'm not aiming at you. I'm aiming at the dumb place you're going."],
	"wait": ["You rolled before I even moved, you jumpy little shit.", "I just stand here and you throw yourself on the floor. Fucking magic.", "Dodge early, die early. Your choice, dickhead."],
	"trap": ["Parry, swing. Parry, swing. You fight like a fucking wind-up toy.", "Knew you'd swing back. You always swing back, moron.", "Thanks for leaning into it, dumbass."],
	"count": ["One, two, three, and then you just stand there. My turn, bitch.", "I can count to three. It's all I need to beat you, you predictable fuck.", "Done tickling? Good. Now eat this, shithead."],
	"plan": ["Right. That didn't work. Time to be a complete bastard.", "Let's try something you'll hate even fucking more.", "New idea. It ends with you in pieces, shithead."],
}

const ARMS: Dictionary = {
	"katana": ["Oh, a katana. Did you name it? You fucking named it, didn't you?", "Every shithead with a dead master has one of those.", "Pretty sword. I'll pick my teeth with it later."],
	"odachi": ["Big sword, slow arms, no brain. The full set.", "By the time that lands I could take a shit and be back."],
	"daggers": ["Aww, baby swords. For your baby fucking hands.", "Two knives and not one good idea."],
	"yari": ["It's a stick, dickhead. You brought a fucking stick.", "Hold it longer. You're still scared of me."],
	"kusarigama": ["Gardening tools? What am I, a fucking hedge?", "You'll strangle yourself with that before I get to it, muppet."],
	"fists": ["No weapon? Did you sell it for the hat, you broke bastard?", "You're going to PUNCH me? Oh, that's adorable. Fuck you."],
	"bow": ["Cowards shoot. You shoot. Do the fucking maths.", "Get over here and miss me from up close, you gutless prick."],
	"talisman": ["You're throwing burning paper at me. Paper. You fucking clown.", "Ooh, matches. Careful, you'll singe your brain cell."],
}
