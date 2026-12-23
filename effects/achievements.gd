extends RefCounted
## ACHIEVEMENTS: every one, in the order the menu lists them.
## [id, name, how to earn it]. Unlocked ones are saved by Progress
## (effects/progress.gd: unlock(), totals). The last one needs all the others.

const LIST: Array = [
	["first_blood", "First Blood", "Defeat your first boss."],
	["halfway", "Halfway Up the Path", "Defeat six bosses."],
	["the_path", "The Path Is Yours", "Defeat all eleven bosses."],
	["tempered", "Tempered", "Win a fight on hard mode."],
	["ashen_steel", "Ashen Steel", "Defeat every boss on hard mode."],
	["unbroken_chain", "Unbroken Chain", "Win the boss rush."],
	["flawless_form", "Flawless Form", "Earn an S rank."],
	["master", "Master of the Path", "Earn an S rank against all eleven bosses."],
	["untouched", "Untouched", "Win a fight without taking a single hit."],
	["abstinent", "Abstinent", "Win a fight without drinking a potion."],
	["swift", "Swift Judgement", "Win a fight in under one minute."],
	["wall_of_steel", "Wall of Steel", "Reach a parry streak of 10."],
	["fortress", "Living Fortress", "Reach a parry streak of 25."],
	["mikiri_master", "Mikiri Master", "Land 5 mikiri counters in one fight."],
	["patience", "Patience of the Blade", "Land 10 counter strikes after perfect dodges."],
	["reckoning_day", "Reckoning Day", "Pass a Reckoning with a PERFECT."],
	["judge", "Judge of the Damned", "Pass 20 Reckonings."],
	["chain_breaker", "Chain Breaker", "Win a Reckoning chain (a second check after a PERFECT)."],
	["fireworks", "Fireworks", "Hurt a boss with an exploding barrel."],
	["executioner", "Executioner", "Perform a fatality on all eleven bosses."],
	["self_imposed", "Self-Imposed", "Win a fight with a modifier on."],
	["ashen_death", "Ashen Death", "Win a fight with every modifier at once."],
	["shadow", "Face Your Shadow", "Defeat the Hollow Ronin."],
	["two_graves", "Two Graves", "Defeat two bosses at once."],
	["every_pair", "No One Left to Mourn", "Defeat all five pairs."],
	["black_sun", "The Sky Is Empty", "Put out the Black Sun."],
	["heavy_hand", "Heavy Hand", "Win a fight with the Ōdachi."],
	["thousand_cuts", "A Thousand Cuts", "Win a fight with the Twin Fangs."],
	["long_reach", "Long Reach", "Win a fight with the Yari."],
	["ash_sorcerer", "Ash Sorcerer", "Win a fight with the Ember Talisman."],
	["chain_reaper", "Chain Reaper", "Win a fight with the Kusarigama."],
	["iron_knuckles", "Iron Knuckles", "Win a fight with the Iron Fists."],
	["far_sight", "Far Sight", "Win a fight with the Yumi."],
	["armory", "Master of Arms", "Win a fight with every weapon."],
	["charmed", "Charmed Life", "Win a fight wearing two charms."],
	["weapon_master", "Weapon Master", "Reach full mastery (level 16) with any weapon."],
	["trial_master", "Trial Master", "Complete eleven weapon trials (beat a boss with his trial weapon)."],
	["legend", "Ashen Legend", "Unlock every other achievement."],
]

const LEGEND: String = "legend"


static func find(id: String) -> Array:
	for a in LIST:
		if a[0] == id:
			return a
	return []
