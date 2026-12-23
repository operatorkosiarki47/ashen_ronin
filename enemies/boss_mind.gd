class_name BossMind
extends RefCounted
## THE BOSS'S MIND: it watches HOW you fight, and changes how it fights back.
## Every boss has one (BossBase creates it), so every boss adapts.
##
## 1. IT WATCHES. The player reports everything (the signals attack_resolved
##    and action_started in player.gd), and the mind keeps a running score,
##    0 to 1, for each habit:
##      deflects   - how many of its blows you deflect
##      dodges     - how many of its blows you dodge through
##      greed      - how often you hit it while it's recovering (punishing)
##      aggression - how much you swing at it
##      distance   - how far away you like to stay
##    Scores are a MOVING AVERAGE: every new event pulls the score a bit
##    (MEMORY) toward 1 or 0. Old habits fade, so if you change your style,
##    the boss notices and changes too.
##
## 2. IT COUNTERS. When a habit is strong enough, a TACTIC switches on
##    (and switches off again when the habit fades):
##      READS TIMING   - you deflect a lot  -> it varies its timing (holds some strikes longer)
##      PUNISHES DODGES - you dodge a lot   -> it strikes the moment your dodge ends
##      NO TRADING     - you're greedy      -> it counters sooner and rests less
##      HUNTS          - you keep away      -> it closes in faster and attacks sooner
##      NO MERCY       - you healed before  -> it rushes you whenever you drink
##
## 3. IT REMEMBERS WHAT HURTS YOU. Every combo has a score: combos that hit
##    you get picked more often, combos you always deflect get picked less.
##    (Never zero: every combo still shows up sometimes.) It also scores each
##    single MOVE, so what it learned carries over to new combos.
##
## 4. IT HAS A PLAN, AND CHECKS IF IT WORKS (PLANS). Every few blows it asks
##    "am I hurting them?". If not, it drops the plan and tries another one.
##    The best plan against you is remembered for the next fight.
##
## 5. IT KNOWS WHAT YOU ARE BAD AT (weak, rhythm): red attacks, held strikes,
##    quick ones, long strings. Whatever gets through comes more often, and
##    whatever you have solved comes less. It also reacts in the moment:
##    press too soon and it holds the blow (_wait_out), end your string of
##    cuts and it strikes (COUNTS YOUR CUTS).
##
## 6. IN A CHALLENGE HE HAS STUDIED YOU (study()): everything every boss ever
##    learned about you, from the first second.
##
## FAIR: the white flash always comes right before the blow, nothing is
## held after it, there are never three held strikes in a row, and a habit you
## drop is forgotten again.
##
## 7. WORD SPREADS. A boss you never met has heard how you fight the others
##    (hear()): it starts suspicious, and is sure of you sooner.

## How much each new event changes a habit score (bigger = adapts faster, forgets faster).
const MEMORY: float = 0.2
## It needs to see this many of its blows reach you before it trusts what it saw.
const SURE: int = 5

## A tactic switches ON above `on` and OFF below `off` (the gap stops it flickering).
const TACTICS := {
	"timing": {"on": 0.55, "off": 0.35, "text": "READS YOUR TIMING"},
	"dodge":  {"on": 0.5,  "off": 0.3,  "text": "PUNISHES YOUR DODGES"},
	"greed":  {"on": 0.5,  "off": 0.3,  "text": "WON'T TRADE BLOWS"},
	"hunt":   {"on": 0.6,  "off": 0.4,  "text": "HUNTS YOU DOWN"},
	"mercy":  {"on": 0.5,  "off": -1.0, "text": "SHOWS NO MERCY"},
	"lead":   {"on": 0.5,  "off": 0.3,  "text": "READS YOUR FOOTWORK"},
	"knives": {"on": 0.5, "off": -1.0, "text": "SWATS YOUR KNIVES"},
	"arms":   {"on": 0.5, "off": -1.0, "text": "READS YOUR WEAPON"},
	"bait":   {"on": 0.45, "off": 0.2, "text": "BAITS YOUR PARRY"},
	"side":   {"on": 0.5, "off": 0.25, "text": "CUTS OFF YOUR DODGE"},
	"thirst": {"on": 0.5, "off": -1.0, "text": "KNOWS WHEN YOU'LL DRINK"},
	"wait":   {"on": 0.4, "off": 0.15, "text": "WAITS OUT YOUR DODGE"},
	"trap":   {"on": 0.6, "off": 0.35, "text": "TRAPS YOUR RIPOSTE"},
	"count":  {"on": 2.6, "off": 1.8, "text": "COUNTS YOUR CUTS"},
}
## THE PLANS: how it fights as a whole. See _review_plan().
const PLANS := {
	"pressure": "NEVER LETS YOU BREATHE",    # short pauses, fast openers
	"patience": "WAITS FOR YOUR MISTAKE",    # longer pauses, held strikes, red moves
	"storm": "BURIES YOU IN BLOWS",          # the longest strings it has
}
## It judges a plan after this many blows, and keeps it if at least this share hurt you.
const PLAN_BLOWS: int = 6
const PLAN_GOOD: float = 0.35
## However many tactics are on, its pauses never get shorter than this (except in a rush).
const MIN_TEMPO: float = 0.45
const FIERCE_TEMPO: float = 0.4
var fierce: bool = false      # hard mode: knowing you also makes him rest less
## Tips for the YOU DIED screen: what it adapted to, and how to beat that.
const TIPS := {
	"timing": "It learned your deflect timing and now HOLDS some strikes. Wait for the white flash, not the rhythm.",
	"dodge": "It strikes as your dodge ends. Deflect more, or dodge THROUGH it, toward its back.",
	"greed": "It counters greedy swings. Strike two or three times, then guard.",
	"hunt": "It hunts players who keep away. Stand your ground and deflect.",
	"mercy": "It rushes you when you drink. Heal right after you stagger it, or from far away.",
	"lead": "It aims where you're GOING, not where you are. Stop and deflect, or change direction as it strikes.",
	"bait": "It saw you parry too EARLY, so it holds its strikes to bait you. Wait for the white flash, then press once.",
	"side": "It knows which way you like to dodge and steps there first. Dodge the other way, or THROUGH it.",
	"thirst": "It knows how hurt you are when you drink, and comes for you then. Drink earlier, or stagger it first.",
	"wait": "It saw you dodge too SOON, so it holds the blow until your dodge is over. Wait for the white flash, then dodge.",
	"trap": "You always swing right after a parry, so its next blow comes sooner. Parry the whole string first, then strike.",
	"count": "It counts your cuts and strikes the moment your combo ends. Stop one cut earlier, and be ready to parry.",
	"knives": "It learned to swat your knives away. Throw them while it attacks or staggers, not while it waits.",
}
## IT READS YOUR WEAPON (player/weapons.gd): after a while (or at once, if it
## has fought that weapon before) it fights the way that weapon hates.
##   [the text over its head, the YOU DIED tip]
const ARMS := {
	"odachi": ["STEPS INSIDE YOUR SWINGS", "It learned the Ōdachi is slow: it strikes fast and early. Swing less, deflect the first blow, then punish."],
	"daggers": ["CORNERS YOUR DANCE", "It learned you dodge: its strings are longer and it holds strikes for your second dodge. Parry the last blow, or dodge THROUGH it."],
	"yari": ["SLIPS PAST YOUR SPEAR", "It learned your reach: it closes in fast. Lunge as it comes, or step back and thrust."],
	"talisman": ["CHARGES THROUGH THE FIRE", "It learned your fire: it rushes you. Deflect to win embers back, and cast when it recovers."],
	"kusarigama": ["STAYS OUT OF YOUR CHAIN", "It learned the chain's middle range: it rushes in close or waits far away. Lash as it closes, then reel in."],
	"fists": ["BREAKS YOUR RHYTHM", "It learned your momentum: it throws long strings to knock you out of it. Deflect the string, then go back in."],
	"bow": ["RUSHES THE ARCHER", "It learned you shoot from afar: it charges straight at you. Dodge past it and shoot again."],
}

var boss: Node        # the BossBase this mind belongs to
var player: Node

# ---- What it has seen (0..1) ----
var deflects: float = 0.0
var dodges: float = 0.0
var greed: float = 0.0
var aggression: float = 0.0
var distance: float = 0.0
var strafe: float = 0.0       # how much you sidestep while it winds up (0..1)
var blows_seen: int = 0      # its blows that reached you (hit, deflected or dodged)
var potions_seen: int = 0
var knives_seen: int = 0
var early: float = 0.0        # how often you parry too soon (and get hit)
var side: float = 0.0         # which way you dodge, seen from the boss (-1..1)
var side_dodges: int = 0
var heal_at: float = 0.5      # how healthy you are when you drink (0..1)
var weapon_kind: String = ""      # what you carry this fight
var arms_known: Dictionary = {}   # weapons it has learned (remembered between fights)

# ---- What it does about it ----
var tactics: Dictionary = {}           # tactic name -> true while it's on
var combo_scores: Dictionary = {}      # combo (as text) -> weight, 1.0 = neutral
var move_scores: Dictionary = {}       # single move (as text) -> weight, 1.0 = neutral
var plan: String = ""                  # what it's trying now ("" = still watching)
var plan_scores: Dictionary = {}       # plan -> how well it works on you (0..1)
var remembers_combo: bool = false      # it found a combo that works on you
var rush_time: float = 0.0             # > 0: rushing you right now (you're drinking / just dodged)

## Sent when it switches a tactic on (the boss shows the text over its head).
signal adapted(tactic: String, text: String)

# ---- WHAT YOU ARE BAD AT (0 = never hurts you, 1 = always does). These are
# about YOU, not about one boss: they travel to every other mind (hear, study).
##   red = can't be deflected, held = slow or held strikes, fast = quick ones,
##   string = the fourth blow of a string and later
var weak: Dictionary = {"red": 0.4, "held": 0.4, "fast": 0.4, "string": 0.4}
## How each RHYTHM did: a strike that comes sooner, as written, or late.
var rhythm: Dictionary = {"quick": 0.4, "plain": 0.4, "held": 0.4}
var cut_length: float = 0.0    # how many cuts you string together
var strings_seen: int = 0
var riposte: float = 0.0       # how often you swing right after a parry
var hasty: float = 0.0         # how often you dodge too soon (and get hit)
var fights: int = 0            # fights with you behind it: it reads you more sharply
var _string: int = 0
var _strike: String = "plain"  # the rhythm of the strike coming now
var _held_in_a_row: int = 0
var _stretched: bool = false   # it already waited you out in this windup
var _parried_at: float = -99.0
var _answered: bool = true     # your answer to the last parry was noted

var _attack_times: Array[float] = []   # when you swung (for aggression)
var _clock: float = 0.0
var _sample_timer: float = 0.0
var _last_dodge: float = -99.0
var _speed_factor: float = 1.0
var _last_deflect: float = -99.0
var _last_swing: float = -99.0
var _last_potion: float = -99.0
var _read_dodge: bool = false          # a dodge just started: look which way
var _held: bool = false                # the strike coming now was held longer
var _plan_blows: int = 0
var _plan_reward: float = 0.0
var _recent: Array[String] = []        # tactics in the order they came on
var _blame: Dictionary = {}            # tactic -> how many blows it landed this fight


func _init(owner_boss: Node) -> void:
	boss = owner_boss


## Start listening to the player (called once the boss has found them).
func watch(p: Node) -> void:
	if player == p or p == null:
		return
	player = p
	if p.has_signal("attack_resolved"):
		p.attack_resolved.connect(_on_attack_resolved)
		p.action_started.connect(_on_action)
	weapon_kind = str(p.weapon_id) if "weapon_id" in p else ""
	_check_arms()


func has(tactic: String) -> bool:
	return tactics.get(tactic, false)


## A habit score moves a step toward `value` (1 = yes, 0 = no).
static func _learn(score: float, value: float) -> float:
	return lerpf(score, value, MEMORY)


func _announce(what: String, text: String) -> void:
	_recent.erase(what)
	_recent.append(what)
	adapted.emit(what, text)


# ============================ WATCHING ============================
## One of the boss's blows reached the player.
func _on_attack_resolved(result: String, attack: Hitbox) -> void:
	if boss == null or boss.health <= 0.0:
		return
	blows_seen += 1
	if attack == null or not attack.unblockable:
		deflects = _learn(deflects, 1.0 if result == "deflected" else 0.0)
	dodges = _learn(dodges, 1.0 if result == "dodged" else 0.0)
	if result == "hit":
		var cause: String = _cause()
		if cause != "":
			_blame[cause] = _blame.get(cause, 0) + 1
	# Did you press too soon? (Only for blows you COULD have deflected.)
	if attack == null or not attack.unblockable:
		var since: float = _clock - _last_deflect
		if result == "hit" and since > 0.9:
			pass   # (you did not even try to parry)
		elif result == "hit":
			early = _learn(early, 1.0 if since > 0.2 and since < 0.9 else 0.0)
		elif result == "deflected":
			early = _learn(early, 0.0)
	# The single move (while it's attacking: late projectiles don't count).
	if boss.state in [1, 2, 3] and "current_move" in boss:   # (WINDUP, ATTACK, RECOVER)
		var m: String = str(boss.current_move)
		var change: float = 0.2 if result == "hit" else -0.08
		move_scores[m] = clampf(move_scores.get(m, 1.0) + change, 0.5, 2.0)
	_study_blow(result, attack)
	_judge(result)
	# Which combo was it? Good combos get picked more, bad ones less.
	var key: String = str(boss.last_combo)
	if not boss.last_combo.is_empty():
		var score: float = combo_scores.get(key, 1.0)
		match result:
			"hit": score += 0.4
			"deflected": score -= 0.15
			"dodged": score -= 0.1
		combo_scores[key] = clampf(score, 0.35, 3.0)
		if score >= 1.8 and not remembers_combo:
			remembers_combo = true
			_announce("combo", "REMEMBERS WHAT HURTS YOU")
	_think()


## The player started doing something.
func _on_action(what: String) -> void:
	match what:
		"attack":
			_attack_times.append(_clock)
			_count_cut()
			_last_swing = _clock
		"deflect":
			_last_deflect = _clock
			if has("bait"):
				_wait_out(0.6)
		"dodge":
			_last_dodge = _clock
			if has("wait") or has("dodge"):
				_wait_out(0.65)
			_read_dodge = true   # (the direction is known a moment later: tick)
		"knife":
			knives_seen += 1
			if knives_seen >= 5 and not has("knives"):
				tactics["knives"] = true
				_announce("knives", TACTICS.knives.text)
			distance = lerpf(distance, 1.0, MEMORY * 0.5)   # sniping from afar: it will come for you
		"potion":
			potions_seen += 1
			_last_potion = _clock
			var life: float = _player_life()
			heal_at = life if potions_seen == 1 else lerpf(heal_at, life, 0.35)
			if potions_seen >= 3 and not has("thirst"):
				tactics["thirst"] = true
				_announce("thirst", TACTICS.thirst.text)
			if has("mercy"):
				rush_time = 1.6   # you're drinking: get them!
			elif potions_seen >= 1:
				# The first drink teaches it. From the next one on: no mercy.
				tactics["mercy"] = true
				_announce("mercy", TACTICS.mercy.text)


## What this blow says about YOU: which kinds of strikes get through, and
## whether you dodge too soon.
func _study_blow(result: String, attack: Hitbox) -> void:
	var worth: float = {"hit": 1.0, "dodged": 0.15}.get(result, 0.0)
	var since_dodge: float = _clock - _last_dodge
	if result == "hit" and since_dodge > 0.2 and since_dodge < 0.8:
		hasty = _learn(hasty, 1.0)
	elif result == "dodged":
		hasty = _learn(hasty, 0.0)
	if result == "deflected":
		_parried_at = _clock
		_answered = false
	if not boss.state in [1, 2, 3] or not "combo" in boss or boss.combo.is_empty():
		return
	var at: int = clampi(boss.combo_index, 0, boss.combo.size() - 1)
	var base: float = float(boss.combo[at][1])
	var kinds: Array[String] = []
	if attack != null and attack.unblockable:
		kinds.append("red")
	if base >= 0.65 or _strike == "held":
		kinds.append("held")
	elif base < 0.32 or _strike == "quick":
		kinds.append("fast")
	if at >= 3:
		kinds.append("string")
	for k in kinds:
		weak[k] = _learn(weak[k], worth)
	rhythm[_strike] = _learn(rhythm[_strike], worth)


## One more cut. A pause ends the string: how long was it?
func _count_cut() -> void:
	if not _answered:      # the first swing after a parry: how soon did it come?
		_answered = true
		riposte = _learn(riposte, 1.0 if _clock - _parried_at < 0.4 else 0.0)
	if _clock - _last_swing > 0.75:
		if _string > 0:
			strings_seen += 1
			cut_length = float(_string) if strings_seen == 1 else lerpf(cut_length, float(_string), 0.25)
		_string = 0
	_string += 1
	# COUNTS YOUR CUTS: that was the last one of your string. Its turn.
	if has("count") and _string >= roundi(cut_length):
		rush_time = maxf(rush_time, 0.55)


## You moved too soon (a dodge, a parry) while it winds up: it holds the blow
## until that is over. Once per strike, never after the white flash, and the
## flash still comes right before the hit: patience always beats it.
func _wait_out(chance: float) -> void:
	if _stretched or boss == null or boss.state != 1 or not "current_windup" in boss:
		return
	var left: float = boss.current_windup - boss.state_time
	if left < 0.27 or left > 0.6 or randf() > chance:
		return
	_stretched = true
	_strike = "held"
	_held = true
	boss.current_windup += 0.24


## The player's sword hit the boss, while the boss was in `state`.
func on_boss_hit(was_resting: bool) -> void:
	greed = _learn(greed, 1.0 if was_resting else 0.3)
	_think()


## Every physics frame (from BossBase).
func tick(delta: float) -> void:
	_clock += delta
	rush_time = maxf(rush_time - delta, 0.0)
	if player == null or not is_instance_valid(player):
		return
	if _read_dodge:
		_read_dodge = false
		_see_dodge()
	# Just dodged and it knows your dodges? Strike as you come out of it.
	if has("dodge") and _clock - _last_dodge < 0.1:
		rush_time = maxf(rush_time, 0.5)
	_apply_speed()   # (every frame, so a rush starts and ends on time)
	_sample_timer -= delta
	if _sample_timer > 0.0:
		return
	_sample_timer = 0.5   # look at the big picture twice a second
	# Distance: 0 = in its face, 1 = far away (400+ px beyond where it likes to fight).
	var d: float = boss.global_position.distance_to(player.global_position)
	distance = _learn(distance, clampf((d - boss.preferred_distance) / 400.0, 0.0, 1.0))
	# Footwork: while it winds up, do you sidestep (so its blow misses)?
	if boss.state == 1 and "velocity" in player:   # (1 = WINDUP)
		var to_me: Vector2 = (boss.global_position - player.global_position).normalized()
		var side: float = absf((player.velocity as Vector2).dot(to_me.orthogonal()))
		strafe = _learn(strafe, clampf(side / 160.0, 0.0, 1.0))
	# Aggression: swings in the last 4 seconds (6 or more = very aggressive).
	_attack_times = _attack_times.filter(func(t): return _clock - t < 4.0)
	aggression = _learn(aggression, clampf(_attack_times.size() / 6.0, 0.0, 1.0))
	_think()


# ============================ DECIDING ============================
## Switch tactics on and off, from the habit scores.
func _think() -> void:
	var sure: bool = blows_seen >= SURE
	_switch("timing", deflects, sure)
	_switch("dodge", dodges, sure)
	_switch("greed", maxf(greed, aggression * 0.8), _clock > 6.0)
	_switch("hunt", distance * (1.0 - aggression), _clock > 8.0)
	_switch("lead", strafe, sure or _clock > 10.0)
	_switch("bait", early, sure)
	_switch("side", absf(side), side_dodges >= 5)
	_switch("wait", hasty, sure)
	_switch("trap", riposte, sure)
	_switch("count", cut_length, strings_seen >= 4)
	_check_arms()
	_apply_speed()


## READS YOUR WEAPON: on after watching it a while, or at once if it knows it.
func _check_arms() -> void:
	if not ARMS.has(weapon_kind) or has("arms"):
		return
	if arms_known.has(weapon_kind) or _clock > 15.0 or blows_seen >= SURE + 3:
		tactics["arms"] = true
		arms_known[weapon_kind] = true
		_announce("arms", ARMS[weapon_kind][0])
		_apply_speed()


func _switch(tactic: String, score: float, sure: bool) -> void:
	var rule: Dictionary = TACTICS[tactic]
	if not has(tactic) and sure and score >= rule.on:
		tactics[tactic] = true
		_announce(tactic, rule.text)
	elif has(tactic) and score < rule.off:
		tactics[tactic] = false


## HUNT: it walks faster. Changes move_speed by a ratio, so other changes
## (like the second phase) are kept.
func _apply_speed() -> void:
	var want: float = 1.3 if has("hunt") or (has("arms") and weapon_kind in ["yari", "talisman", "bow", "kusarigama"]) else 1.0
	if rush_time > 0.0:
		want = maxf(want, 1.5)
	elif _expects_drink():
		want = maxf(want, 1.25)
	if not is_equal_approx(want, _speed_factor):
		boss.move_speed *= want / _speed_factor
		_speed_factor = want


# ============================ THE PLAN ============================
## One more blow under this plan. Enough of them? Judge it.
func _judge(result: String) -> void:
	_plan_blows += 1
	if result == "hit":
		_plan_reward += 1.0
	elif result == "dodged":
		_plan_reward += 0.15   # (at least it made you move)
	if _plan_blows >= PLAN_BLOWS:
		_review_plan()


## Is it working? Keep it. Not working? Try the most promising other one.
func _review_plan() -> void:
	var worked: float = _plan_reward / float(_plan_blows)
	_plan_blows = 0
	_plan_reward = 0.0
	if plan != "":
		plan_scores[plan] = lerpf(plan_scores.get(plan, 0.5), worked, 0.5)
	if worked >= PLAN_GOOD:
		return   # it hurts you: change nothing
	var best: String = ""
	var best_score: float = -1.0
	for p in PLANS:
		if p == plan:
			continue
		var score: float = _plan_promise(p) + randf() * 0.05
		if score > best_score:
			best = p
			best_score = score
	plan = best
	_announce("plan", PLANS[plan])


## How good a plan looks: how it did before (an untried one: hopeful), and
## how well it fits your habits.
func _plan_promise(p: String) -> float:
	var fit: float = 0.0
	match p:
		"pressure": fit = maxf(distance, greed)
		"patience": fit = maxf(deflects, early)
		"storm": fit = dodges
	return float(plan_scores.get(p, 0.5)) + fit * 0.25


# ============================ SMALLER READS ============================
func _player_life() -> float:
	if player == null or not "max_health" in player:
		return 1.0
	return clampf(player.health / player.max_health, 0.0, 1.0)


## Which way did you dodge, seen from the boss?
func _see_dodge() -> void:
	if not "dodge_direction" in player:
		return
	var dir: Vector2 = player.dodge_direction
	if dir.length() < 0.1:
		return
	var toward: Vector2 = (player.global_position - boss.global_position).normalized()
	var s: float = dir.normalized().dot(toward.orthogonal())
	if absf(s) < 0.35:
		return   # straight in or out: no side to read
	side_dodges += 1
	side = _learn(side, signf(s))
	_think()


## CUTS OFF YOUR DODGE: circle toward the side you like (usually a coin toss).
func circle_direction() -> float:
	if has("side") and randf() < 0.85:
		return signf(side)
	return [-1.0, 1.0].pick_random()


## You're about as hurt as when you usually drink, and you still have potions.
func _expects_drink() -> bool:
	return has("thirst") and player != null and is_instance_valid(player) and "potions" in player \
		and player.potions > 0 and _player_life() < 0.95 and _player_life() <= heal_at + 0.05


## Which of its tactics made this blow land? ("" = none in particular.)
func _cause() -> String:
	if _clock - _last_potion < 1.6:
		return "mercy"
	if _held:
		if _clock - _last_deflect < 0.9:
			return "bait" if has("bait") else "timing"
		if has("wait") and _clock - _last_dodge < 0.9:
			return "wait"
	if _strike == "quick" and has("trap"):
		return "trap"
	if _clock - _last_dodge < 0.8:
		return "side" if has("side") and not has("dodge") else "dodge"
	if _clock - _last_swing < 0.5:
		return "count" if has("count") and not has("greed") else "greed"
	if _expects_drink():
		return "thirst"
	return ""


# ============================ WHAT THE BOSS ASKS ============================
## How long to wait between combos, times this. (Rushing: almost no wait.)
func tempo() -> float:
	if rush_time > 0.0:
		return 0.05
	var t: float = 1.0
	if has("greed"):
		t *= 0.7
	if has("hunt"):
		t *= 0.75
	if has("arms") and weapon_kind in ["yari", "talisman", "odachi", "bow", "kusarigama"]:
		t *= 0.8
	if plan == "pressure":
		t *= 0.75
	elif plan == "patience":
		t *= 1.15
	if _expects_drink():
		t *= 0.6
	return maxf(t, FIERCE_TEMPO if fierce else MIN_TEMPO)


## READS TIMING: a windup is sometimes held longer, so the rhythm you
## learned doesn't work (more often if you parry too early), and a slow one
## sometimes comes a little sooner. The white flash still comes right before
## the hit. `base` = the windup's normal length in seconds.
func windup_factor(base: float = 0.0) -> float:
	_held = false
	_stretched = false
	_strike = "plain"
	var chance: float = 0.0
	if plan == "patience" or has("wait"):
		chance = 0.25
	if has("timing"):
		chance = 0.4
	if has("bait"):
		chance = 0.5
	# Whichever rhythm hurts you comes more often, one you have solved less.
	if chance > 0.0:
		chance = clampf(chance + (rhythm.held - rhythm.plain) * 0.5, 0.12, 0.62)
	if _held_in_a_row >= 2:
		chance = 0.0      # (never a third one: that would be a rhythm again)
	var sooner: float = 0.0
	if base >= 0.45:
		if has("timing"):
			sooner = clampf(0.15 + (rhythm.quick - rhythm.plain) * 0.4, 0.06, 0.35)
		if has("trap") and _clock - _parried_at < 0.7:
			sooner = 0.5      # you just parried and are about to swing
	var roll: float = randf()
	if roll < chance:
		_held = true
		_held_in_a_row += 1
		_strike = "held"
		return randf_range(1.3, 1.65)
	_held_in_a_row = 0
	if roll > 1.0 - sooner:
		_strike = "quick"
		return 0.82
	return 1.0


## How long it catches its breath after a combo, times this: less, if you
## always take that as an invitation. Never so short that you can't cut twice.
func rest_factor() -> float:
	if not fierce:
		return 1.0
	return maxf(1.0 - 0.18 * float(has("greed")) - 0.12 * float(has("count")) - 0.1 * insight(), 0.65)


## 0..1: how well it knows you from earlier fights.
func insight() -> float:
	return clampf(fights / 5.0, 0.0, 1.0)


## NO TRADING: it breaks free from your combo after fewer hits.
func break_free_bonus() -> int:
	return 1 if has("greed") else 0


## Pick a combo from `pool`: the ones that hurt you more often, but every
## combo keeps a chance (and never the same one twice in a row if possible).
func choose(pool: Array, avoid: Array = []) -> Array:
	if pool.is_empty():
		return []
	var total: float = 0.0
	var weights: Array[float] = []
	for c in pool:
		# (The better it knows you, the more sharply it picks.)
		var w: float = pow(combo_scores.get(str(c), 1.0) * _move_bias(c) * _style_bias(c), 1.0 + 0.7 * insight())
		w = clampf(w, 0.2, 5.0)      # (he has favourites, but never only one trick)
		if c == avoid and pool.size() > 1:
			w *= 0.05
		weights.append(w)
		total += w
	var roll: float = randf() * total
	for i in pool.size():
		roll -= weights[i]
		if roll <= 0.0:
			return pool[i]
	return pool.back()


## Its plan and newest tactics, as text (for the boss bar). Too many to
## fit? The newest three, and how many more.
func summary() -> String:
	var parts: Array[String] = []
	for tactic in TACTICS:
		if has(tactic) and not tactic in _recent:
			parts.append(TACTICS[tactic].text)
	if remembers_combo and not "combo" in _recent:
		parts.append("REMEMBERS WHAT HURTS YOU")
	for what in _recent:
		if what == "combo":
			parts.append("REMEMBERS WHAT HURTS YOU")
		elif has(what):
			parts.append(TACTICS[what].text)
	parts.reverse()   # newest first
	var more: int = parts.size() - 3
	if more > 0:
		parts = parts.slice(0, 3)
		parts.append("+%d" % more)
	if plan != "":
		parts.push_front(PLANS[plan])
	return "  ·  ".join(parts)


## For the YOU DIED screen: the tactic that hurt you most this fight (the
## last blow counts double), and how to beat it.
func death_tip() -> String:
	var blame: Dictionary = _blame.duplicate()
	var last: String = _cause()
	if last != "":
		blame[last] = blame.get(last, 0) + 2
	var worst: String = ""
	for tactic in blame:
		if has(tactic) and TIPS.has(tactic) and (worst == "" or blame[tactic] > blame[worst]):
			worst = tactic
	if worst != "" and blame[worst] >= 2:
		return TIPS[worst]
	if has("arms") and ARMS.has(weapon_kind):
		return ARMS[weapon_kind][1]
	for tactic in ["timing", "bait", "dodge", "side", "lead", "knives", "greed", "thirst", "mercy", "hunt"]:
		if has(tactic):
			return TIPS[tactic]
	return ""


## What a boss remembers (a saved to_state), in plain words, for the menu.
static func describe(state: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var known: Dictionary = state.get("tactics", {})
	var words := {
		"timing": "you parry well", "bait": "you parry too early", "dodge": "you dodge a lot",
		"side": "which way you dodge", "greed": "you get greedy", "hunt": "you keep your distance",
		"lead": "you sidestep", "thirst": "when you drink", "mercy": "you drink potions", "knives": "you throw knives",
		"wait": "you dodge too early", "trap": "you always swing after a parry", "count": "how many times you cut",
	}
	for tactic in words:
		if known.get(tactic, false) and not (tactic == "mercy" and known.get("thirst", false)):
			out.append(words[tactic])
	if state.get("remembers_combo", false):
		out.append("which combo hurts you")
	var worst: String = ""
	var soft: Dictionary = state.get("weak", {})
	for k in soft:
		if float(soft[k]) > 0.5 and (worst == "" or float(soft[k]) > float(soft[worst])):
			worst = k
	if worst != "":
		out.append({"red": "you fear red attacks", "held": "slow strikes fool you", "fast": "quick strikes catch you", "string": "long combos break you"}[worst])
	return out


# ============================ MEMORY BETWEEN FIGHTS ============================
## What it remembers about you, to keep in the game file (effects/progress.gd).
## A boss you've fought before starts the next fight already adapted.
func to_state() -> Dictionary:
	return {
		"deflects": deflects, "dodges": dodges, "greed": greed,
		"aggression": aggression, "distance": distance,
		"blows_seen": blows_seen, "potions_seen": potions_seen,
		"knives_seen": knives_seen,
		"strafe": strafe,
		"tactics": _tactics_to_keep(), "combo_scores": combo_scores.duplicate(),
		"arms_known": arms_known.duplicate(),
		"remembers_combo": remembers_combo,
		"early": early, "side": side, "side_dodges": side_dodges, "heal_at": heal_at,
		"move_scores": move_scores.duplicate(),
		"plan": plan, "plan_scores": plan_scores.duplicate(),
		"weak": weak.duplicate(), "rhythm": rhythm.duplicate(), "cut_length": cut_length, "strings_seen": strings_seen,
		"riposte": riposte, "hasty": hasty, "fights": fights + 1,
	}


## (READS YOUR WEAPON is about THIS fight's weapon: it's kept as arms_known instead.)
func _tactics_to_keep() -> Dictionary:
	var t: Dictionary = tactics.duplicate()
	t.erase("arms")
	return t


func restore(state: Dictionary) -> void:
	if state.is_empty():
		return
	deflects = float(state.get("deflects", 0.0))
	dodges = float(state.get("dodges", 0.0))
	greed = float(state.get("greed", 0.0))
	aggression = float(state.get("aggression", 0.0))
	distance = float(state.get("distance", 0.0))
	strafe = float(state.get("strafe", 0.0))
	blows_seen = int(state.get("blows_seen", 0))
	potions_seen = int(state.get("potions_seen", 0))
	knives_seen = int(state.get("knives_seen", 0))
	var t = state.get("tactics", {})
	tactics = t.duplicate() if t is Dictionary else {}
	var c = state.get("combo_scores", {})
	combo_scores = c.duplicate() if c is Dictionary else {}
	remembers_combo = bool(state.get("remembers_combo", false))
	var a = state.get("arms_known", {})
	arms_known = a.duplicate() if a is Dictionary else {}
	early = float(state.get("early", 0.0))
	side = float(state.get("side", 0.0))
	side_dodges = int(state.get("side_dodges", 0))
	heal_at = float(state.get("heal_at", 0.5))
	cut_length = float(state.get("cut_length", 0.0))
	strings_seen = int(state.get("strings_seen", 0))
	riposte = float(state.get("riposte", 0.0))
	hasty = float(state.get("hasty", 0.0))
	fights = int(state.get("fights", 1))
	for mine in [[weak, state.get("weak", {})], [rhythm, state.get("rhythm", {})]]:
		if mine[1] is Dictionary:
			for k in mine[1]:
				if mine[0].has(k):
					mine[0][k] = float(mine[1][k])
	var ms = state.get("move_scores", {})
	move_scores = ms.duplicate() if ms is Dictionary else {}
	var ps = state.get("plan_scores", {})
	plan_scores = ps.duplicate() if ps is Dictionary else {}
	# Old lessons fade a little between fights, so it can learn new ones.
	for scores in [combo_scores, move_scores]:
		for k in scores:
			scores[k] = lerpf(float(scores[k]), 1.0, 0.2)
	# Start with the plan that worked best on you.
	plan = str(state.get("plan", ""))
	if not PLANS.has(plan):
		plan = ""
	for p in plan_scores:
		if PLANS.has(p) and (plan == "" or float(plan_scores[p]) > float(plan_scores.get(plan, 0.5))):
			plan = p
	tactics.erase("arms")
	_check_arms()
	_apply_speed()


## WORD SPREADS: a boss that never met you has heard of your habits from the
## others (`minds` = every saved to_state). It half believes them: nothing
## switches on by itself, but it takes far fewer blows to be sure.
## Returns true if there was anything to hear.
func hear(minds: Array) -> bool:
	if minds.is_empty():
		return false
	var all: Dictionary = profile(minds)
	for habit in HABITS:
		set(habit, all[habit] * 0.65)
	for k in weak:
		weak[k] = lerpf(0.4, all.weak[k], 0.65)
	for k in rhythm:
		rhythm[k] = lerpf(0.4, all.rhythm[k], 0.65)
	blows_seen = 2
	return true


const HABITS: Array = ["deflects", "dodges", "greed", "aggression", "distance", "strafe", "early", "riposte", "hasty"]

## EVERYTHING ALL OF THEM KNOW ABOUT YOU, in one picture. A mind that saw
## more of you counts for more.
static func profile(minds: Array) -> Dictionary:
	var out := {"weak": {"red": 0.0, "held": 0.0, "fast": 0.0, "string": 0.0}, "rhythm": {"quick": 0.0, "plain": 0.0, "held": 0.0},
		"cut_length": 0.0, "strings_seen": 0, "side": 0.0, "side_dodges": 0, "potions_seen": 0, "knives_seen": 0, "heal_at": 0.0}
	for habit in HABITS:
		out[habit] = 0.0
	var total: float = 0.0
	for m in minds:
		var much: float = clampf(float(m.get("blows_seen", 1)), 1.0, 60.0)
		total += much
		for habit in HABITS:
			out[habit] += float(m.get(habit, 0.0)) * much
		for part in ["weak", "rhythm"]:
			for k in out[part]:
				out[part][k] += float(m.get(part, {}).get(k, 0.4)) * much
		out.cut_length += float(m.get("cut_length", 0.0)) * much
		out.side += float(m.get("side", 0.0)) * much
		out.heal_at += float(m.get("heal_at", 0.5)) * much
		for n in ["strings_seen", "side_dodges", "potions_seen", "knives_seen"]:
			out[n] += int(m.get(n, 0))
	total = maxf(total, 1.0)
	for habit in HABITS + ["cut_length", "side", "heal_at"]:
		out[habit] /= total
	for part in ["weak", "rhythm"]:
		for k in out[part]:
			out[part][k] /= total
	return out


## A CHALLENGE (hard mode, the rush, modifiers, two graves): he has STUDIED
## you. What he learned himself stays; the rest he takes from all the others.
## He starts with your habits already countered, your weapon already read, and
## the plan that worked best on you.
func study(minds: Array) -> void:
	if ARMS.has(weapon_kind) or (player != null and "weapon_id" in player and ARMS.has(str(player.weapon_id))):
		arms_known[weapon_kind if weapon_kind != "" else str(player.weapon_id)] = true
	if minds.is_empty():
		_check_arms()
		return
	var all: Dictionary = profile(minds)
	var mine: float = clampf(blows_seen / 30.0, 0.0, 0.6)     # how much he trusts his own eyes
	for habit in HABITS:
		set(habit, lerpf(all[habit], get(habit), mine))
	for k in weak:
		weak[k] = lerpf(all.weak[k], weak[k], mine)
	for k in rhythm:
		rhythm[k] = lerpf(all.rhythm[k], rhythm[k], mine)
	cut_length = lerpf(all.cut_length, cut_length, mine)
	side = lerpf(all.side, side, mine)
	heal_at = lerpf(all.heal_at, heal_at, mine)
	strings_seen = maxi(strings_seen, all.strings_seen)
	side_dodges = maxi(side_dodges, all.side_dodges)
	potions_seen = maxi(potions_seen, all.potions_seen)
	knives_seen = maxi(knives_seen, all.knives_seen)
	blows_seen = maxi(blows_seen, SURE)
	fights = maxi(fights, 3)
	if potions_seen >= 1:
		tactics["mercy"] = true
	if potions_seen >= 3:
		tactics["thirst"] = true
	if knives_seen >= 10:
		tactics["knives"] = true
	# Your three strongest habits are countered from the first second, even
	# the ones that are only half a habit.
	var score := {"timing": deflects, "dodge": dodges, "greed": maxf(greed, aggression * 0.8), "hunt": distance * (1.0 - aggression),
		"lead": strafe, "bait": early, "wait": hasty, "trap": riposte}
	if side_dodges >= 5:
		score["side"] = absf(side)
	if strings_seen >= 4:
		score["count"] = cut_length
	var order: Array = score.keys()
	order.sort_custom(func(a, b): return score[a] / TACTICS[a].on > score[b] / TACTICS[b].on)
	for i in order.size():
		var share: float = score[order[i]] / TACTICS[order[i]].on
		if share >= 1.0 or (i < 3 and score[order[i]] >= TACTICS[order[i]].off):
			tactics[order[i]] = true
	var hopes := {}
	for m in minds:
		for p in m.get("plan_scores", {}):
			if PLANS.has(p):
				hopes[p] = maxf(hopes.get(p, 0.0), float(m.plan_scores[p]))
	for p in hopes:
		plan_scores[p] = maxf(float(plan_scores.get(p, 0.0)), hopes[p])
	if plan == "":
		var best: float = -1.0
		for p in PLANS:
			if _plan_promise(p) > best:
				best = _plan_promise(p)
				plan = p
	_check_arms()
	_apply_speed()


## How much it knows about you (0 = a stranger), for the menu.
func familiarity() -> int:
	var n: int = 0
	for tactic in tactics:
		if tactics[tactic]:
			n += 1
	return n + (1 if remembers_combo else 0)


# ============================ READING YOUR STYLE ============================
## Once it has seen enough, it picks combos that beat HOW you fight:
##   you deflect everything -> more red (unblockable) moves and held strikes
##   you dodge everything   -> longer strings and fast follow-ups (dodges run out)
##   you're greedy          -> combos that start fast (punish the swing)
## Each combo's shape is read from its moves (cached).
var _shapes: Dictionary = {}

func _style_bias(combo: Array) -> float:
	if combo.is_empty() or (blows_seen < SURE and not has("arms")):
		return 1.0
	var shape: Dictionary = _shape(combo)
	var w: float = 1.0
	if deflects > 0.45:
		if shape.unblockable:
			w *= 1.0 + (deflects - 0.45) * 2.5
		if shape.held:
			w *= 1.25
	if dodges > 0.35:
		if shape.hits >= 4:
			w *= 1.35
		if shape.fast:
			w *= 1.25
		if shape.unblockable:
			w *= 0.75   # you'd only dodge it
	if maxf(greed, aggression) > 0.5 and shape.first < 0.4:
		w *= 1.4
	# WHAT YOU ARE BAD AT: combos full of it come up more.
	var full_of := {"red": shape.unblockable, "held": shape.held, "fast": shape.fast, "string": shape.hits >= 4}
	for k in full_of:
		if full_of[k]:
			w *= clampf(1.0 + (float(weak[k]) - 0.35) * 1.6, 0.6, 1.9)
	match plan:
		"pressure":
			if shape.first < 0.4:
				w *= 1.5
		"patience":
			if shape.held or shape.unblockable:
				w *= 1.5
		"storm":
			if shape.hits >= 3:
				w *= 1.0 + 0.2 * (shape.hits - 2)
	if has("arms"):
		match weapon_kind:
			"odachi":
				if shape.fast:
					w *= 1.6
				if shape.first < 0.4:
					w *= 1.4
			"daggers", "fists":
				if shape.hits >= 4:
					w *= 1.5
				if shape.held:
					w *= 1.3
	return clampf(w, 0.3, 2.8)


## How its single moves did against you, averaged over the combo.
func _move_bias(combo: Array) -> float:
	if combo.is_empty() or move_scores.is_empty():
		return 1.0
	var sum: float = 0.0
	for hit in combo:
		sum += float(move_scores.get(str(hit[0]), 1.0))
	return sum / combo.size()


func _shape(combo: Array) -> Dictionary:
	var key: String = str(combo)
	if _shapes.has(key):
		return _shapes[key]
	var shape := {"hits": combo.size(), "unblockable": false, "fast": false, "held": false, "first": float(combo[0][1])}
	for hit in combo:
		var windup: float = float(hit[1])
		if boss != null and boss.has_method("move_unblockable") and boss.move_unblockable(hit[0]):
			shape.unblockable = true
		if windup < 0.32:
			shape.fast = true
		if windup >= 0.65:
			shape.held = true
	_shapes[key] = shape
	return shape


## READS YOUR FOOTWORK: where to aim, ahead of you (offset from where you are).
func aim_lead() -> Vector2:
	if not has("lead") or player == null or not "velocity" in player:
		return Vector2.ZERO
	return ((player.velocity as Vector2) * 0.2).limit_length(90.0)


## You dodged INTO its red attack (a mikiri): that combo is a bad idea now.
func on_mikiri() -> void:
	if boss == null or boss.last_combo.is_empty():
		return
	var key: String = str(boss.last_combo)
	combo_scores[key] = clampf(combo_scores.get(key, 1.0) - 0.35, 0.35, 3.0)
	dodges = _learn(dodges, 1.0)
