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
##    (Never zero: every combo still shows up sometimes.)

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
}
## Tips for the YOU DIED screen: what it adapted to, and how to beat that.
const TIPS := {
	"timing": "It learned your deflect timing and now HOLDS some strikes. Wait for the white flash, not the rhythm.",
	"dodge": "It strikes as your dodge ends. Deflect more, or dodge THROUGH it, toward its back.",
	"greed": "It counters greedy swings. Strike two or three times, then guard.",
	"hunt": "It hunts players who keep away. Stand your ground and deflect.",
	"mercy": "It rushes you when you drink. Heal right after you stagger it, or from far away.",
	"lead": "It aims where you're GOING, not where you are. Stop and deflect, or change direction as it strikes.",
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
var weapon_kind: String = ""      # what you carry this fight
var arms_known: Dictionary = {}   # weapons it has learned (remembered between fights)

# ---- What it does about it ----
var tactics: Dictionary = {}           # tactic name -> true while it's on
var combo_scores: Dictionary = {}      # combo (as text) -> weight, 1.0 = neutral
var remembers_combo: bool = false      # it found a combo that works on you
var rush_time: float = 0.0             # > 0: rushing you right now (you're drinking / just dodged)

## Sent when it switches a tactic on (the boss shows the text over its head).
signal adapted(tactic: String, text: String)

var _attack_times: Array[float] = []   # when you swung (for aggression)
var _clock: float = 0.0
var _sample_timer: float = 0.0
var _last_dodge: float = -99.0
var _speed_factor: float = 1.0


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


# ============================ WATCHING ============================
## One of the boss's blows reached the player.
func _on_attack_resolved(result: String, attack: Hitbox) -> void:
	if boss == null or boss.health <= 0.0:
		return
	blows_seen += 1
	if attack == null or not attack.unblockable:
		deflects = _learn(deflects, 1.0 if result == "deflected" else 0.0)
	dodges = _learn(dodges, 1.0 if result == "dodged" else 0.0)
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
			adapted.emit("combo", "REMEMBERS WHAT HURTS YOU")
	_think()


## The player started doing something.
func _on_action(what: String) -> void:
	match what:
		"attack":
			_attack_times.append(_clock)
		"dodge":
			_last_dodge = _clock
		"knife":
			knives_seen += 1
			if knives_seen >= 5 and not has("knives"):
				tactics["knives"] = true
				adapted.emit("knives", TACTICS.knives.text)
			distance = lerpf(distance, 1.0, MEMORY * 0.5)   # sniping from afar: it will come for you
		"potion":
			potions_seen += 1
			if has("mercy"):
				rush_time = 1.6   # you're drinking: get them!
			elif potions_seen >= 1:
				# The first drink teaches it. From the next one on: no mercy.
				tactics["mercy"] = true
				adapted.emit("mercy", TACTICS.mercy.text)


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
	_check_arms()
	_apply_speed()


## READS YOUR WEAPON: on after watching it a while, or at once if it knows it.
func _check_arms() -> void:
	if not ARMS.has(weapon_kind) or has("arms"):
		return
	if arms_known.has(weapon_kind) or _clock > 15.0 or blows_seen >= SURE + 3:
		tactics["arms"] = true
		arms_known[weapon_kind] = true
		adapted.emit("arms", ARMS[weapon_kind][0])
		_apply_speed()


func _switch(tactic: String, score: float, sure: bool) -> void:
	var rule: Dictionary = TACTICS[tactic]
	if not has(tactic) and sure and score >= rule.on:
		tactics[tactic] = true
		adapted.emit(tactic, rule.text)
	elif has(tactic) and score < rule.off:
		tactics[tactic] = false


## HUNT: it walks faster. Changes move_speed by a ratio, so other changes
## (like the second phase) are kept.
func _apply_speed() -> void:
	var want: float = 1.3 if has("hunt") or (has("arms") and weapon_kind in ["yari", "talisman", "bow", "kusarigama"]) else 1.0
	if rush_time > 0.0:
		want = maxf(want, 1.5)
	if not is_equal_approx(want, _speed_factor):
		boss.move_speed *= want / _speed_factor
		_speed_factor = want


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
	return t


## READS TIMING: a windup is sometimes held longer, so the rhythm you
## learned doesn't work. The white flash still comes right before the hit.
func windup_factor() -> float:
	if has("timing") and randf() < 0.4:
		return randf_range(1.3, 1.65)
	return 1.0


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
		var w: float = combo_scores.get(str(c), 1.0) * _style_bias(c)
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


## Tactics switched on right now, as text (for the boss bar).
func summary() -> String:
	var parts: Array[String] = []
	for tactic in TACTICS:
		if has(tactic):
			parts.append(TACTICS[tactic].text)
	if remembers_combo:
		parts.append("REMEMBERS WHAT HURTS YOU")
	return "  Â·  ".join(parts)


## For the YOU DIED screen: what it adapted to, and how to beat that.
func death_tip() -> String:
	if has("arms") and ARMS.has(weapon_kind):
		return ARMS[weapon_kind][1]
	for tactic in ["timing", "dodge", "lead", "knives", "greed", "mercy", "hunt"]:
		if has(tactic):
			return TIPS[tactic]
	return ""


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
	tactics.erase("arms")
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
	return w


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
