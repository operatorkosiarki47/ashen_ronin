extends "res://tools/synth.gd"
## EVERY SOUND IN THE GAME, as a recipe. LIST: name -> [takes, loudness dB].
## The method for "hit" is s_hit(). Change one, then run:
##   tools/build_sounds.sh hit        (only names containing "hit"; none = all)

const LIST := {
	# the hero
	"swing": [4, -17.5], "hit": [5, -11.0], "deflect": [5, -10.5], "deflect_heavy": [3, -11.0], "deflect_ring": [1, -15.0],
	"late_deflect": [2, -15.0], "dodge": [3, -17.0], "hurt": [4, -8.5], "hurt_blade": [3, -11.5], "hurt_blunt": [3, -10.0], "hurt_pierce": [3, -11.5],
	"critical": [2, -5.0], "counter_ready": [1, -15.0], "streak": [1, -16.0], "charge": [1, -15.0], "glint": [2, -14.0],
	"potion": [2, -16.0], "heal": [1, -15.0], "refill": [1, -15.0], "step": [6, -21.0], "body_fall": [2, -10.0],
	# what a blow lands on
	"mat_metal": [3, -13.0], "mat_stone": [3, -12.0], "mat_ice": [3, -14.0], "mat_bone": [3, -13.0], "mat_flesh": [3, -13.0],
	# the bosses
	"enemy_swing": [4, -15.0], "heavy_swing": [3, -12.5], "thrust": [3, -13.0], "slam": [3, -6.5], "step_heavy": [4, -14.5],
	"stance_break": [2, -6.5], "roar": [3, -11.5], "peril": [1, -15.0], "peril_drum": [2, -9.0], "leap": [2, -16.0],
	"bow_draw": [2, -17.0], "bow_release": [3, -13.0], "arrow_thunk": [3, -15.0], "orb": [2, -14.0], "thunder": [3, -8.5],
	"vanish": [2, -15.0], "chain": [3, -16.0], "toll": [1, -9.0], "ice_form": [2, -15.0], "ice_break": [2, -11.0], "explosion": [2, -6.5],
	"tell_warden": [1, -15.0], "tell_jailer": [1, -16.0], "tell_rhino": [1, -14.0], "tell_archer": [1, -16.0], "tell_duelist": [1, -17.0],
	"tell_monk": [1, -15.0], "tell_widow": [1, -16.0], "tell_shaman": [1, -15.0], "tell_reaper": [1, -15.0], "tell_fox": [1, -15.0],
	"tell_toller": [1, -15.0], "tell_ronin": [1, -15.0], "tell_black_sun": [1, -13.5],
	# finishers
	"gong": [1, -11.0], "sheathe": [1, -17.0], "blood_spray": [2, -13.0], "heartbeat": [1, -12.0], "big_whoosh": [2, -13.0], "crumble": [1, -12.0],
	# weapons
	"swing_odachi": [3, -14.5], "hit_odachi": [3, -9.0], "swing_daggers": [4, -19.0], "hit_daggers": [4, -11.0], "swing_yari": [3, -16.5], "hit_yari": [3, -11.5],
	"swing_talisman": [3, -16.0], "hit_talisman": [3, -11.0], "swing_kusarigama": [3, -17.0], "hit_kusarigama": [3, -11.0], "swing_fists": [4, -19.0], "hit_fists": [4, -10.5],
	"swing_bow": [3, -14.0], "hit_bow": [3, -12.0],
	# menus
	"ui_move": [2, -22.0], "ui_select": [1, -16.5], "ui_back": [1, -18.0], "achievement": [1, -14.5],
	# the air of each arena
	"amb_wind": [1, -17.0], "amb_fire": [1, -20.0], "amb_rain": [1, -17.0], "amb_cave": [1, -18.0], "amb_forest": [1, -19.0],
	# boss voices
	"voice_warden": [5, -16.0], "voice_jailer": [5, -16.0], "voice_rhino": [5, -16.0], "voice_archer": [5, -16.0], "voice_duelist": [5, -16.0], "voice_monk": [5, -16.0],
	"voice_widow": [5, -16.0], "voice_shaman": [5, -16.0], "voice_reaper": [5, -16.0], "voice_fox": [5, -16.0], "voice_toller": [5, -16.0], "voice_ronin": [5, -16.0], "voice_black_sun": [5, -15.0],
}


func build(sound: String, take: int) -> AudioStreamWAV:
	rng.seed = hash(sound) + take * 7919
	v = 1.0 + (take - (LIST[sound][0] - 1) * 0.5) * 0.045
	var loud: float = LIST[sound][1]
	if sound.begins_with("amb_"):
		call("s_" + sound)
		return finish(loud, false, 2.0)
	if sound.begins_with("voice_"):
		_voice(sound.trim_prefix("voice_"), take)
		return finish(loud)
	call("s_" + sound)
	return finish(loud)


# ============================ THE HERO ============================
## A katana: quick dark air, and the thin song of its edge.
func s_swing() -> void:
	begin(0.34)
	whoosh(0.0, 0.32, 0.105, 380.0 * v, 1900.0 * v, 1.0, 0.3, 0.55)
	hall(0.16, 0.7, 3000.0)


## Steel into a body: a hard crack, a blow you feel in the chest, torn meat,
## a blade ringing off, and the hall answering.
func s_hit() -> void:
	begin(0.42)
	snap(0.0, 1.5)
	punch(0.0, 0.3, 230.0 * v, 52.0, 0.028, 13.0, 1.7, 2.6)
	punch(0.002, 0.16, 480.0 * v, 120.0, 0.012, 32.0, 0.8, 2.0)
	flesh(0.001, 1.0)
	burst(0.0, 0.07, 5200.0 * v, 2600.0, 0.9, 0.55, "band", 0.3, 0.6)
	drive(1.7)
	modal(0.002, 1480.0 * v, BLADE, 0.075, 0.42, 5200.0, 0.004, 0.7, 1.6)
	hall(0.2, 0.9, 2400.0)


## THE sound of the game. Two blades meet: a spark of noise, the bright clang
## of both edges, a dark minor bell under them, weight, and sparks raining
## into a long hall.
func s_deflect() -> void:
	begin(1.7)
	snap(0.0, 1.8)
	punch(0.0, 0.22, 260.0 * v, 74.0, 0.02, 18.0, 1.25, 2.2, 0.3)
	burst(0.0, 0.05, 8200.0, 4200.0, 0.7, 0.9, "band", 0.2, 0.7)
	drive(1.4)
	modal(0.0, 705.0 * v, BLADE, 0.46, 1.25, 5600.0, 0.0035, 0.5)
	modal(0.0015, 988.0 * v, BLADE, 0.3, 0.95, 6500.0, 0.003, 0.8)
	modal(0.0, 293.7 * v, BELL, 0.2, 1.9, 1300.0, 0.0028, 0.6, 1.3)
	for k in 3:   # the edges chatter against each other
		modal(0.007 + k * 0.0085 + rng.randf() * 0.003, 2350.0 * v * (1.0 + 0.13 * k), [1.0, 1.47, 2.09], 0.15 / (k + 1), 0.16, 9000.0, 0.005, 0.8)
	burst(0.004, 0.3, 6400.0 * v, 3600.0, 5.0, 0.2, "band", 0.4, 0.9)   # edge sliding off edge
	grains(0.015, 0.38, 13, 4200.0, 9800.0, 0.05, 0.055, 1.0, 1.4)
	hall(0.34, 2.3, 3400.0, 1.15)


## Layered under it when the blow was a HUGE one.
func s_deflect_heavy() -> void:
	begin(1.5)
	snap(0.0, 1.0)
	punch(0.0, 0.7, 150.0 * v, 38.0, 0.05, 5.5, 1.6, 2.4, 0.5)
	burst(0.0, 0.14, 1100.0, 300.0, 0.8, 0.8, "band", 0.4, 0.5)
	drive(1.8)
	modal(0.0, 146.8 * v, BELL, 0.42, 2.0, 900.0, 0.004, 0.6, 1.2)
	modal(0.0, 212.0 * v, PLATE, 0.2, 0.8, 1500.0, 0.006, 0.8)
	hall(0.35, 2.4, 1700.0, 1.3)


## A singing bowl, tuned to D: it climbs a dark scale as your chain grows.
func s_deflect_ring() -> void:
	begin(1.6)
	modal(0.0, 587.33, [1.0, 2.71, 5.2], 0.5, 2.0, 2600.0, 0.003, 0.7)
	modal(0.0, 293.66, [1.0, 2.0], 0.22, 1.6, 2000.0, 0.003, 0.4)
	hall(0.5, 2.6, 3800.0, 1.2)


func s_late_deflect() -> void:
	begin(0.4)
	snap(0.0, 0.8)
	punch(0.0, 0.14, 210.0 * v, 80.0, 0.02, 24.0, 0.9, 1.8)
	modal(0.0, 430.0 * v, PLATE, 0.32, 0.2, 1700.0, 0.008, 0.4)
	burst(0.0, 0.09, 1500.0, 600.0, 0.9, 0.5, "band", 0.4)
	hall(0.16, 0.8, 1800.0)


## Cloth snapping, air rushing past your ears.
func s_dodge() -> void:
	begin(0.34)
	whoosh(0.0, 0.3, 0.06, 260.0 * v, 1150.0 * v, 1.0, 0.0, 0.9, 0.35)
	for k in 5:
		burst(0.012 + k * 0.026 + rng.randf() * 0.01, 0.03, 1500.0 * v, 700.0, 1.0, 0.45 - k * 0.07, "band", 0.7, 0.5)
	punch(0.0, 0.12, 120.0, 55.0, 0.03, 22.0, 0.5, 1.2)
	hall(0.12, 0.6, 2200.0)


## You are struck: the blow inside your own body. Everything goes dull.
func s_hurt() -> void:
	begin(0.6)
	snap(0.0, 1.0)
	punch(0.0, 0.45, 170.0 * v, 42.0, 0.035, 8.5, 1.8, 3.0)
	punch(0.0, 0.14, 330.0 * v, 95.0, 0.016, 26.0, 0.9, 2.4)
	flesh(0.0, 0.9, 1.3)
	crack(0.006, 0.28, 3, 620.0)
	burst(0.0, 0.3, 700.0, 180.0, 0.7, 0.55, "low", 0.4, 0.4)
	drive(2.0)
	modal(0.01, 92.0, [1.0, 1.52, 2.1], 0.2, 0.9, 700.0, 0.01, 0.6)   # ears ring low
	hall(0.22, 1.1, 1300.0)


func s_hurt_blade() -> void:   # it opens you up
	begin(0.36)
	burst(0.0, 0.13, 6800.0 * v, 2400.0, 1.0, 1.0, "band", 0.3, 0.6)
	lay(noise(0.24, [[0.0, 3200.0 * v], [0.24, 900.0]], 1.4, [[0.0, 0.0], [0.01, 0.9], [0.09, 0.4], [0.24, 0.0]], "band", 1.0), 0.012, 0.9)
	flesh(0.004, 0.8, 1.2)
	modal(0.0, 1900.0 * v, BLADE, 0.09, 0.4, 6000.0, 0.004, 0.7)
	hall(0.18, 0.9, 2600.0)


func s_hurt_blunt() -> void:   # it breaks you
	begin(0.5)
	snap(0.0, 0.9)
	punch(0.0, 0.42, 120.0 * v, 34.0, 0.045, 7.0, 1.7, 2.8)
	crack(0.004, 0.5, 5, 700.0)
	burst(0.0, 0.16, 900.0, 240.0, 0.8, 1.0, "band", 0.6, 0.5)
	drive(1.8)
	hall(0.22, 1.1, 1500.0)


func s_hurt_pierce() -> void:   # in, and through
	begin(0.36)
	snap(0.0, 1.2)
	punch(0.0, 0.12, 620.0 * v, 150.0, 0.012, 26.0, 1.0, 2.0)
	flesh(0.006, 1.0, 1.0)
	burst(0.0, 0.06, 3800.0 * v, 1800.0, 2.0, 0.8, "band", 0.3)
	crack(0.01, 0.22, 2, 1300.0)
	hall(0.16, 0.8, 2200.0)


## A finishing blow: the whole hall is struck.
func s_critical() -> void:
	begin(2.1)
	snap(0.0, 2.0)
	punch(0.0, 1.1, 190.0 * v, 31.0, 0.055, 3.6, 2.0, 3.2, 0.5)
	punch(0.0, 0.2, 520.0 * v, 90.0, 0.018, 18.0, 1.1, 2.4)
	flesh(0.0, 1.2, 1.8)
	crack(0.01, 0.4, 5, 620.0)
	burst(0.0, 0.5, 2600.0, 220.0, 0.6, 0.9, "band", 0.4, 0.8)
	drive(2.2)
	modal(0.0, 392.0 * v, BLADE, 0.24, 1.5, 4200.0, 0.004, 0.8)
	modal(0.0, 146.8 * v, BELL, 0.3, 2.8, 1000.0, 0.003, 0.7, 1.4)
	grains(0.03, 0.6, 16, 2600.0, 8200.0, 0.06, 0.05, 1.0)
	hall(0.4, 3.0, 2300.0, 1.4)


## A breath drawn backwards, then a cold blade.
func s_counter_ready() -> void:
	begin(1.1)
	lay(noise(0.17, [[0.0, 700.0], [0.17, 6200.0]], 2.0, [[0.0, 0.0], [0.15, 1.0], [0.17, 0.0]]), 0.0, 0.7, -0.6, 1.0, 0.6)
	modal(0.15, 1174.7, BLADE, 0.42, 1.2, 6500.0, 0.004, 0.8, 1.3, 0.012)
	modal(0.15, 440.0, [1.0, 1.5, 2.0], 0.2, 1.3, 2000.0, 0.004, 0.5)
	punch(0.15, 0.3, 110.0, 50.0, 0.05, 10.0, 0.6, 1.4)
	hall(0.4, 2.0, 4200.0, 1.1)


func s_streak() -> void:
	begin(0.8)
	modal(0.0, 880.0, [1.0, 2.76, 5.4], 0.5, 0.8, 4200.0, 0.003, 0.6)
	modal(0.0, 440.0, [1.0], 0.25, 0.6, 3000.0)
	snap(0.0, 0.2)
	hall(0.35, 1.5, 4200.0)


## Power gathering in the blade: a low throb that climbs.
func s_charge() -> void:
	begin(1.0)
	var n: int = int(RATE)
	for part in [[73.4, 1.0, 0.0], [110.0, 0.5, -0.5], [147.6, 0.35, 0.5], [221.0, 0.2, 0.0]]:
		var x := PackedFloat32Array()
		x.resize(n)
		var ph: float = 0.0
		for i in n:
			var t: float = i / RATE
			ph += TAU * part[0] * (1.0 + 0.6 * t * t) / RATE
			var throb: float = 0.65 + 0.35 * sin(TAU * (5.0 * t + 7.0 * t * t))
			x[i] = tanh(sin(ph) * 2.2) * throb * minf(t / 0.08, 1.0) * (0.35 + 0.65 * t) * minf((1.0 - t) / 0.03, 1.0)
		lay(x, 0.0, 0.5 * part[1], part[2])
	lay(noise(1.0, [[0.0, 300.0], [1.0, 2600.0]], 3.0, [[0.0, 0.0], [0.9, 0.8], [1.0, 0.0]], "band", 0.4), 0.0, 0.7, -0.5, 1.0, 0.5)
	hall(0.25, 1.2, 2600.0)


## Moonlight on a blade: NOW.
func s_glint() -> void:
	begin(0.8)
	snap(0.0, 0.35)
	modal(0.0, 2349.0 * v, [1.0, 1.503, 2.41, 3.2], 0.5, 1.5, 9000.0, 0.0022, 0.7, 1.2)
	modal(0.0, 1174.7 * v, [1.0], 0.2, 0.8, 5000.0, 0.003, 0.3)
	burst(0.0, 0.12, 9500.0, 7000.0, 1.6, 0.3, "band", 0.2, 0.9)
	hall(0.3, 1.3, 6000.0)


func s_potion() -> void:
	begin(0.62)
	crack(0.0, 0.18, 1, 1500.0)   # the cork
	for k in 3:
		var t: float = 0.08 + k * 0.16
		punch(t, 0.09, 190.0 * v, 460.0 + 40.0 * k, 0.05, 22.0, 0.8, 1.2)
		punch(t + 0.03, 0.05, 420.0, 760.0, 0.03, 45.0, 0.3, 1.0)
		burst(t, 0.07, 700.0, 380.0, 2.5, 0.5, "band", 0.7)
	hall(0.1, 0.5, 1800.0)


## Warmth returning: low bowls in a minor chord, a soft breath.
func s_heal() -> void:
	begin(1.6)
	for note in [[0.0, 293.66], [0.08, 349.23], [0.17, 440.0], [0.28, 587.33]]:
		modal(note[0], note[1], [1.0, 2.0, 3.01], 0.3, 2.0, 1500.0, 0.004, 0.7)
	lay(noise(1.0, [[0.0, 500.0], [0.4, 1700.0], [1.0, 600.0]], 1.5, [[0.0, 0.0], [0.3, 0.35], [1.0, 0.0]], "band", 0.3), 0.0, 0.7, -0.5, 1.2, 0.5)
	hall(0.55, 2.6, 3000.0, 1.2)


func s_refill() -> void:
	begin(1.2)
	for note in [[0.0, 440.0], [0.09, 587.33], [0.18, 880.0]]:
		modal(note[0], note[1], GLASS, 0.3, 1.2, 2600.0, 0.003, 0.7)
	hall(0.45, 2.0, 4000.0)


func s_step() -> void:
	begin(0.16)
	punch(0.0, 0.07, 130.0 * v, 70.0, 0.015, 45.0, 0.6, 1.2)
	burst(0.0, 0.04, 900.0 * v, 400.0, 0.9, 0.7, "band", 0.6)
	burst(0.018 + rng.randf() * 0.012, 0.07, 2600.0 * v, 1500.0, 0.8, 0.35, "band", 1.0, 0.4)
	hall(0.12, 0.5, 2000.0)


## A body dropped on stone, armour and all.
func s_body_fall() -> void:
	begin(0.9)
	snap(0.0, 0.6)
	punch(0.0, 0.5, 105.0 * v, 33.0, 0.05, 7.0, 1.7, 2.8)
	burst(0.0, 0.22, 800.0, 180.0, 0.7, 1.0, "band", 0.6, 0.5)
	punch(0.17, 0.25, 95.0 * v, 40.0, 0.03, 13.0, 0.8, 2.0)   # it bounces once
	burst(0.17, 0.12, 1200.0, 400.0, 0.8, 0.5, "band", 0.7, 0.5)
	drive(1.6)
	pops(0.05, 0.6, 16, 600.0, 3200.0, 0.25)
	hall(0.28, 1.7, 1600.0, 1.2)


# ============================ WHAT THE BLOW LANDS ON ============================
func s_mat_metal() -> void:   # plate armour takes it, and complains
	begin(0.8)
	snap(0.0, 1.0)
	modal(0.0, 310.0 * v, PLATE, 0.45, 0.55, 2600.0, 0.007, 0.7)
	modal(0.0, 1130.0 * v, BLADE, 0.16, 0.5, 6000.0, 0.004, 0.8)
	punch(0.0, 0.18, 200.0, 70.0, 0.02, 20.0, 0.7, 1.8)
	pops(0.02, 0.18, 6, 2200.0, 5000.0, 0.2)   # rivets rattle
	hall(0.24, 1.2, 2600.0)


func s_mat_stone() -> void:   # chips fly
	begin(0.6)
	snap(0.0, 1.3)
	crack(0.0, 0.6, 4, 780.0)
	burst(0.0, 0.12, 2300.0 * v, 700.0, 0.8, 0.9, "band", 0.7, 0.4)
	punch(0.0, 0.2, 170.0 * v, 60.0, 0.025, 17.0, 1.0, 2.0)
	pops(0.03, 0.4, 14, 900.0, 4200.0, 0.4)
	hall(0.2, 1.0, 2300.0)


func s_mat_ice() -> void:
	begin(0.8)
	snap(0.0, 1.0)
	crack(0.0, 0.4, 3, 2100.0)
	modal(0.0, 1660.0 * v, GLASS, 0.3, 0.5, 9000.0, 0.004, 0.8)
	grains(0.01, 0.4, 20, 2600.0, 9000.0, 0.09, 0.16, 1.0)
	hall(0.32, 1.5, 6000.0)


func s_mat_bone() -> void:   # hollow, dry, a sigh behind it
	begin(0.6)
	crack(0.0, 0.8, 5, 540.0)
	modal(0.0, 260.0 * v, [1.0, 2.1, 3.4, 5.1], 0.4, 0.12, 1800.0, 0.01, 0.4)
	lay(noise(0.45, [[0.0, 900.0], [0.45, 420.0]], 5.0, [[0.0, 0.0], [0.05, 0.4], [0.45, 0.0]], "band", 0.4), 0.02, 0.9, -0.5, 1.6, 0.5)
	hall(0.36, 1.6, 2400.0)


func s_mat_flesh() -> void:
	begin(0.36)
	flesh(0.0, 1.0, 1.25)
	punch(0.0, 0.16, 180.0 * v, 62.0, 0.022, 20.0, 1.0, 2.2)
	burst(0.0, 0.05, 1900.0, 700.0, 0.7, 0.6, "band", 0.6)
	hall(0.12, 0.6, 1600.0)


# ============================ THE BOSSES ============================
func s_enemy_swing() -> void:
	begin(0.4)
	whoosh(0.0, 0.36, 0.13, 230.0 * v, 1150.0 * v, 1.0, 0.2, 0.6, 0.2)
	hall(0.18, 0.9, 2300.0)


## A slab of iron dragging the air with it.
func s_heavy_swing() -> void:
	begin(0.62)
	whoosh(0.0, 0.56, 0.2, 95.0 * v, 620.0 * v, 1.0, 0.12, 0.7, 0.35)
	whoosh(0.02, 0.5, 0.2, 48.0, 180.0 * v, 1.1, 0.0, 0.2, 0.5)
	var f := [[0.0, 58.0], [0.2, 98.0 * v], [0.56, 44.0]]
	throat(0.0, 0.56, f, [[0.0, 200.0], [0.2, 420.0], [0.56, 180.0]], [[0.0, 0.0], [0.2, 0.5], [0.56, 0.0]], 0.7, 0.3, 0.5)
	hall(0.24, 1.3, 1500.0, 1.2)


func s_thrust() -> void:
	begin(0.4)
	lay(noise(0.3, [[0.0, 420.0 * v], [0.13, 3300.0 * v], [0.3, 1500.0]], 1.8, [[0.0, 0.0], [0.1, 0.8], [0.13, 1.0], [0.3, 0.0]], "band", 0.15), 0.0, 1.0, -0.3, 1.0, 0.3)
	lay(noise(0.3, [[0.0, 180.0], [0.13, 900.0 * v], [0.3, 300.0]], 1.0, [[0.0, 0.0], [0.12, 1.0], [0.3, 0.0]], "band", 0.3), 0.0, 1.0)
	punch(0.09, 0.18, 220.0 * v, 80.0, 0.03, 16.0, 0.5, 1.5)
	modal(0.1, 1560.0 * v, BLADE, 0.05, 0.4, 5000.0)
	hall(0.2, 1.0, 2800.0)


## The floor of the world is struck.
func s_slam() -> void:
	begin(1.7)
	snap(0.0, 1.8)
	punch(0.0, 1.2, 135.0 * v, 28.0, 0.06, 3.4, 2.1, 3.4, 0.5)
	punch(0.0, 0.25, 300.0 * v, 62.0, 0.025, 14.0, 1.1, 2.6)
	burst(0.0, 0.5, 900.0, 110.0, 0.6, 1.3, "low", 0.5, 0.5)
	burst(0.0, 0.09, 3600.0, 1200.0, 0.7, 0.8, "band", 0.4, 0.6)
	crack(0.004, 0.45, 5, 420.0)
	drive(2.4)
	pops(0.05, 1.1, 42, 350.0, 3400.0, 0.4, 1.0)
	hall(0.34, 2.4, 1500.0, 1.4)


func s_step_heavy() -> void:
	begin(0.7)
	punch(0.0, 0.45, 84.0 * v, 33.0, 0.045, 7.5, 1.6, 2.4)
	burst(0.0, 0.16, 600.0, 160.0, 0.8, 0.8, "band", 0.6, 0.3)
	drive(1.5, 0.8)
	pops(0.02, 0.3, 9, 500.0, 2600.0, 0.3)
	modal(0.03, 240.0 * v, PLATE, 0.05, 0.3, 2600.0, 0.008)
	hall(0.24, 1.3, 1300.0, 1.2)


## His guard SHATTERS: plates burst, something in him groans, the floor drops.
func s_stance_break() -> void:
	begin(2.0)
	snap(0.0, 2.0)
	punch(0.0, 1.2, 210.0 * v, 30.0, 0.09, 3.6, 1.8, 3.0, 0.6)
	crack(0.0, 0.7, 6, 640.0)
	burst(0.0, 0.3, 4200.0, 700.0, 0.7, 0.9, "band", 0.5, 0.8)
	drive(1.9)
	modal(0.0, 233.0 * v, PLATE, 0.32, 1.1, 2200.0, 0.007, 0.9, 1.2, -0.12)
	grains(0.0, 0.7, 34, 1500.0, 8200.0, 0.12, 0.13, 1.0, 1.7)
	throat(0.03, 0.9, [[0.0, 118.0], [0.9, 46.0]], [[0.0, 620.0], [0.9, 220.0]], [[0.0, 0.0], [0.05, 0.6], [0.9, 0.0]], 0.8, 0.4, 0.5)
	hall(0.4, 2.8, 2200.0, 1.4)


## Rage. (Pitched per boss: a small one shrieks, a giant shakes the room.)
func s_roar() -> void:
	begin(1.7)
	var mouth := [[0.0, 260.0], [0.18, 640.0 * v], [0.7, 780.0 * v], [1.5, 250.0]]
	var amp := [[0.0, 0.0], [0.07, 0.7], [0.25, 1.0], [0.8, 0.85], [1.5, 0.0]]
	throat(0.0, 1.5, [[0.0, 62.0 * v], [0.25, 98.0 * v], [0.8, 88.0 * v], [1.5, 45.0]], mouth, amp, 0.95, 0.7, 1.0)
	throat(0.012, 1.5, [[0.0, 95.0 * v], [0.25, 151.0 * v], [0.8, 133.0 * v], [1.5, 66.0]], mouth, amp, 1.0, 0.5, 0.65, -0.6)
	throat(0.02, 1.5, [[0.0, 48.0 * v], [0.25, 74.0 * v], [1.5, 36.0]], mouth, amp, 1.0, 0.9, 0.7, 0.6)
	lay(noise(1.5, mouth.map(func(p): return [p[0], p[1] * 3.0]), 1.2, amp, "band", 0.9), 0.0, 0.5)
	punch(0.0, 0.9, 90.0, 34.0, 0.1, 4.0, 1.0, 2.0)
	drive(2.6)
	hall(0.4, 2.6, 1900.0, 1.4)


## A sour, urgent double cry: DODGE.
func s_peril() -> void:
	begin(0.7)
	for k in 2:
		var t: float = k * 0.115
		modal(t, 880.0 * (1.0 + 0.335 * k), [1.0, 1.06, 2.0, 2.13, 3.4], 0.5, 0.45, 4200.0, 0.006, 0.5)
		burst(t, 0.04, 5200.0, 3000.0, 1.0, 0.4, "band", 0.2, 0.5)
	hall(0.3, 1.4, 3000.0)


## The war drum under it: a hide as wide as a man.
func s_peril_drum() -> void:
	begin(1.1)
	snap(0.0, 0.8)
	punch(0.0, 0.9, 128.0 * v, 47.0, 0.05, 5.0, 1.9, 2.4)
	modal(0.0, 78.0 * v, [1.0, 1.59, 2.14, 2.65, 3.16], 0.4, 0.7, 500.0, 0.008, 0.3)
	burst(0.0, 0.1, 1300.0, 350.0, 0.8, 0.8, "band", 0.4, 0.4)
	drive(1.7)
	hall(0.36, 2.2, 1500.0, 1.4)


func s_leap() -> void:
	begin(0.45)
	whoosh(0.0, 0.4, 0.09, 190.0 * v, 900.0 * v, 1.0, 0.0, 0.8, 0.45)
	punch(0.0, 0.16, 140.0, 60.0, 0.03, 18.0, 0.7, 1.4)
	for k in 6:
		burst(0.03 + k * 0.042, 0.035, 1100.0, 600.0, 1.0, 0.35 - 0.04 * k, "band", 0.8, 0.6)
	hall(0.16, 0.9, 2000.0)


func s_bow_draw() -> void:
	begin(0.42)
	var t: float = 0.0
	while t < 0.36:   # wood and sinew creak, tighter and tighter
		var p: float = t / 0.36
		modal(t, (240.0 + 260.0 * p) * v * rng.randf_range(0.96, 1.04), [1.0, 2.2, 3.7], 0.25 + 0.3 * p, 0.04, 2400.0, 0.01, 0.3)
		t += rng.randf_range(0.009, 0.02)
	lay(noise(0.4, [[0.0, 700.0], [0.4, 1700.0]], 2.0, [[0.0, 0.0], [0.3, 0.5], [0.4, 0.0]], "band", 0.6), 0.0, 0.5)
	hall(0.1, 0.5, 2200.0)


func s_bow_release() -> void:
	begin(0.6)
	snap(0.0, 0.9)
	punch(0.0, 0.2, 240.0 * v, 88.0, 0.018, 17.0, 1.2, 2.2)
	modal(0.0, 131.0 * v, [1.0, 2.0, 3.02, 4.05, 5.1], 0.35, 0.45, 1400.0, 0.012, 0.3)
	crack(0.002, 0.25, 2, 700.0)
	whoosh(0.0, 0.3, 0.03, 900.0, 3400.0 * v, 0.55, 0.3, 0.8)
	hall(0.2, 1.0, 2800.0)


func s_arrow_thunk() -> void:
	begin(0.5)
	snap(0.0, 1.0)
	punch(0.0, 0.12, 330.0 * v, 110.0, 0.012, 28.0, 1.2, 2.0)
	modal(0.0, 420.0 * v, [1.0, 1.9, 2.9], 0.3, 0.1, 2200.0, 0.01, 0.2)
	var hum := PackedFloat32Array()   # the shaft shivers
	hum.resize(int(0.35 * RATE))
	for i in hum.size():
		var t: float = i / RATE
		hum[i] = sin(TAU * 165.0 * v * t) * (0.5 + 0.5 * sin(TAU * 31.0 * t)) * exp(-t * 12.0)
	lay(hum, 0.004, 0.45)
	hall(0.18, 0.9, 2400.0)


## A soul let off its leash.
func s_orb() -> void:
	begin(0.9)
	for part in [[146.8, 1.0, -0.4], [148.9, 0.9, 0.4], [220.0, 0.5, 0.0], [311.1, 0.35, 0.2]]:
		var x := PackedFloat32Array()
		x.resize(int(0.8 * RATE))
		var ph: float = 0.0
		for i in x.size():
			var t: float = i / RATE
			ph += TAU * part[0] * v * (1.0 + 0.5 * t + 0.02 * sin(TAU * 9.0 * t)) / RATE
			x[i] = sin(ph + 1.5 * sin(ph * 2.0) * exp(-t * 4.0)) * minf(t / 0.02, 1.0) * exp(-t * 4.0)
		lay(x, 0.0, part[1] * 0.5, part[2])
	lay(noise(0.7, [[0.0, 500.0], [0.2, 2600.0], [0.7, 900.0]], 4.0, [[0.0, 0.0], [0.1, 0.9], [0.7, 0.0]], "band", 0.5), 0.0, 0.8, -0.7, 1.2, 0.7)
	punch(0.0, 0.2, 160.0, 50.0, 0.03, 14.0, 0.8, 1.6)
	hall(0.4, 1.9, 3000.0, 1.2)


func s_thunder() -> void:
	begin(2.2)
	snap(0.0, 2.0)
	for k in 7:   # the sky tears
		burst(k * 0.016 + rng.randf() * 0.012, 0.06, rng.randf_range(3000.0, 7000.0), 1800.0, 0.6, 1.0 - 0.1 * k, "band", 0.5, 0.8)
	punch(0.0, 0.9, 120.0 * v, 30.0, 0.07, 4.0, 1.5, 3.0)
	var roll := [[0.0, 0.0], [0.03, 1.0], [0.25, 0.5], [0.4, 0.8], [0.7, 0.35], [0.95, 0.55], [1.4, 0.2], [2.1, 0.0]]
	lay(noise(2.1, [[0.0, 700.0], [0.5, 260.0], [2.1, 90.0]], 0.7, roll, "low", 0.7), 0.0, 2.0, -0.5, 0.8, 0.3)
	lay(noise(2.1, [[0.0, 500.0], [0.5, 200.0], [2.1, 80.0]], 0.7, roll, "low", 0.7), 0.02, 2.0, 0.6, 0.8, -0.2)
	drive(2.0)
	hall(0.32, 2.6, 1800.0, 1.6)


## He comes apart into smoke, whispering.
func s_vanish() -> void:
	begin(0.8)
	lay(noise(0.6, [[0.0, 3000.0 * v], [0.6, 260.0]], 0.9, [[0.0, 0.0], [0.012, 1.0], [0.2, 0.45], [0.6, 0.0]], "band", 0.4), 0.0, 1.0, -0.8, 1.0, 0.6)
	lay(noise(0.6, [[0.0, 2200.0], [0.6, 520.0 * v]], 9.0, [[0.0, 0.0], [0.05, 0.8], [0.6, 0.0]], "band", 0.8), 0.0, 1.0, 0.8, 1.3, -0.6)
	punch(0.0, 0.35, 180.0 * v, 36.0, 0.05, 9.0, 0.9, 1.6)
	hall(0.46, 2.2, 2300.0, 1.3)


func _links(at: float, dur: float, count: int, gain: float, low: float = 850.0) -> void:
	for k in count:
		var t: float = at + dur * k / count + rng.randf() * 0.012
		modal(t, low * v * rng.randf_range(0.75, 1.6), [1.0, 1.72, 2.63, 4.1, 5.9], gain * rng.randf_range(0.4, 1.0), 0.13, 5200.0, 0.007, 0.8)
		burst(t, 0.012, 3600.0, 2200.0, 1.0, gain * 0.7, "band", 0.2)


func s_chain() -> void:   # heavy iron, link after link
	begin(0.8)
	_links(0.0, 0.42, 15, 0.45)
	punch(0.0, 0.14, 190.0, 80.0, 0.02, 20.0, 0.4, 1.4)
	lay(noise(0.4, [[0.0, 1500.0], [0.4, 900.0]], 1.2, [[0.0, 0.0], [0.04, 0.4], [0.4, 0.0]], "band", 0.9), 0.0, 0.5)
	hall(0.24, 1.2, 2600.0)


## DONG. A bell cast for the dead.
func s_toll() -> void:
	begin(4.2)
	snap(0.0, 0.8)
	punch(0.0, 0.7, 130.0, 42.0, 0.05, 5.0, 1.3, 2.2)
	modal(0.0, 98.0, BELL, 0.62, 4.6, 900.0, 0.0035, 0.7, 1.2)
	modal(0.0, 196.4, BELL, 0.2, 3.2, 2000.0, 0.003, 0.8)
	burst(0.0, 0.08, 2600.0, 900.0, 0.8, 0.5, "band", 0.2, 0.5)
	hall(0.42, 3.6, 2200.0, 1.5)


func s_ice_form() -> void:   # frost creeping, tightening
	begin(1.2)
	for k in 42:
		var p: float = k / 42.0
		modal(0.6 * pow(p, 0.7) + rng.randf() * 0.02, (1500.0 + 3800.0 * p) * rng.randf_range(0.8, 1.25), GLASS, 0.1 + 0.12 * p, 0.12, 9000.0, 0.005, 0.9)
	crack(0.58, 0.17, 3, 1700.0)
	modal(0.6, 1318.5 * v, GLASS, 0.3, 1.0, 6000.0, 0.003, 0.7)
	lay(noise(0.65, [[0.0, 1800.0], [0.65, 6500.0]], 3.0, [[0.0, 0.0], [0.55, 0.6], [0.65, 0.0]], "band", 0.8), 0.0, 0.6, -0.6, 1.0, 0.6)
	hall(0.42, 2.0, 6500.0, 1.2)


func s_ice_break() -> void:
	begin(1.4)
	snap(0.0, 1.8)
	crack(0.0, 0.8, 6, 1300.0)
	punch(0.0, 0.4, 190.0 * v, 48.0, 0.03, 9.0, 1.3, 2.4)
	burst(0.0, 0.22, 6500.0, 2600.0, 0.7, 0.9, "band", 0.4, 0.9)
	drive(1.4)
	grains(0.0, 0.95, 64, 1700.0, 9500.0, 0.16, 0.2, 1.0, 1.7)
	hall(0.38, 2.0, 6500.0, 1.2)


func s_explosion() -> void:
	begin(2.2)
	snap(0.0, 2.0)
	punch(0.0, 1.5, 165.0 * v, 26.0, 0.07, 2.8, 2.2, 3.6)
	burst(0.0, 0.9, 1800.0, 120.0, 0.6, 1.6, "low", 0.5, 0.7)
	burst(0.0, 0.16, 5200.0, 1300.0, 0.6, 1.0, "band", 0.5, 0.8)
	lay(noise(1.6, [[0.0, 900.0], [1.6, 180.0]], 0.7, [[0.0, 0.0], [0.06, 0.7], [0.5, 0.35], [1.6, 0.0]], "band", 0.9), 0.02, 1.2, -0.4, 1.0, 0.4)
	drive(3.0)
	pops(0.1, 1.7, 60, 500.0, 4200.0, 0.35, 1.0, 1.3)
	hall(0.3, 2.6, 1600.0, 1.5)


# ---- each boss's own warning ----
func s_tell_warden() -> void:   # an anvil in the dark
	begin(1.6)
	snap(0.0, 0.8)
	modal(0.0, 392.0, [1.0, 2.52, 3.98, 5.7, 7.9], 0.5, 1.8, 3600.0, 0.003, 0.6)
	modal(0.0, 146.8, BELL, 0.22, 1.8, 900.0, 0.004, 0.5)
	punch(0.0, 0.3, 160.0, 60.0, 0.03, 12.0, 0.8, 1.8)
	hall(0.4, 2.4, 2800.0, 1.2)


func s_tell_jailer() -> void:   # chains pulled taut
	begin(0.95)
	for k in 17:
		var p: float = k / 17.0
		_links(0.5 * pow(p, 0.65), 0.02, 1, 0.2 + 0.35 * p, 520.0 + 900.0 * p)
	modal(0.52, 330.0, PLATE, 0.3, 0.6, 3000.0, 0.007, 0.6)
	hall(0.26, 1.4, 2600.0)


func s_tell_rhino() -> void:   # a snort you feel on your face
	begin(0.95)
	for k in 2:
		var t: float = k * 0.3
		throat(t, 0.3 + 0.12 * k, [[0.0, 58.0], [0.35, 40.0]], [[0.0, 420.0], [0.08, 700.0], [0.35, 260.0]], [[0.0, 0.0], [0.025, 1.0], [0.12, 0.6], [0.35, 0.0]], 1.0, 1.4, 1.0)
		lay(noise(0.3, [[0.0, 1700.0], [0.3, 600.0]], 0.8, [[0.0, 0.0], [0.02, 0.8], [0.3, 0.0]], "band", 0.9), t, 0.7)
	drive(1.8)
	hall(0.2, 1.1, 1700.0)


func s_tell_archer() -> void:
	begin(0.85)
	var t: float = 0.0
	while t < 0.55:
		var p: float = t / 0.55
		modal(t, (170.0 + 330.0 * p) * rng.randf_range(0.97, 1.03), [1.0, 2.2, 3.7, 5.2], 0.22 + 0.35 * p, 0.05, 2600.0, 0.01, 0.3)
		t += lerpf(0.026, 0.009, p) * rng.randf_range(0.7, 1.3)
	modal(0.56, 440.0, [1.0, 2.0, 3.01], 0.16, 0.5, 2600.0, 0.006, 0.3)
	hall(0.22, 1.1, 2600.0)


func s_tell_duelist() -> void:   # a blade turning in his fingers
	begin(0.8)
	modal(0.0, 1760.0, BLADE, 0.2, 0.5, 6500.0, 0.003, 0.6)
	modal(0.07, 2217.0, BLADE, 0.3, 0.8, 7000.0, 0.003, 0.8)
	burst(0.0, 0.12, 6000.0, 8200.0, 3.0, 0.3, "band", 0.2, 0.6)
	hall(0.36, 1.6, 5000.0)


func s_tell_monk() -> void:   # breath in, joints crack
	begin(0.75)
	lay(noise(0.42, [[0.0, 900.0], [0.38, 3400.0], [0.42, 2000.0]], 2.2, [[0.0, 0.0], [0.34, 1.0], [0.42, 0.0]], "band", 0.35), 0.0, 1.0, -0.2, 0.8, 0.2)
	crack(0.4, 0.2, 4, 760.0)
	throat(0.4, 0.3, [[0.0, 92.0], [0.3, 70.0]], [[0.0, 420.0], [0.3, 300.0]], [[0.0, 0.0], [0.03, 0.7], [0.3, 0.0]], 0.4, 0.3, 0.7)
	hall(0.22, 1.1, 2200.0)


func s_tell_widow() -> void:   # ice singing on a frozen lake
	begin(1.6)
	crack(0.0, 0.2, 4, 1900.0)
	modal(0.03, 1318.5, [1.0, 1.19, 1.5, 2.24], 0.3, 1.6, 5200.0, 0.004, 0.9, 1.4, -0.03)
	modal(0.0, 659.3, [1.0, 2.0], 0.14, 1.4, 3000.0, 0.004, 0.6, 1.4, -0.05)
	grains(0.0, 0.5, 18, 2600.0, 8200.0, 0.1, 0.12, 1.0)
	hall(0.5, 2.6, 6500.0, 1.4)


func s_tell_shaman() -> void:   # the storm finds him
	begin(1.0)
	var x := PackedFloat32Array()
	x.resize(int(0.72 * RATE))
	var ph: float = 0.0
	for i in x.size():
		var t: float = i / RATE
		ph += TAU * lerpf(55.0, 116.0, t / 0.72) / RATE
		var arc: float = 1.0 if fmod(t * lerpf(24.0, 70.0, t), 1.0) < 0.6 else 0.35
		x[i] = tanh(3.5 * (sin(ph) + 0.6 * sin(2.02 * ph) + 0.4 * sin(5.0 * ph))) * arc * minf(t / 0.05, 1.0) * (0.3 + t) * minf((0.72 - t) / 0.02, 1.0)
	lay(x, 0.0, 0.6)
	pops(0.05, 0.65, 34, 2600.0, 7500.0, 0.6, 1.0, 0.8)
	snap(0.7, 0.9)
	hall(0.26, 1.5, 3200.0)


func s_tell_reaper() -> void:   # someone breathes your name backwards
	begin(1.3)
	for k in 3:
		lay(noise(0.9, [[0.0, 900.0 + 500.0 * k], [0.45, 1900.0 + 700.0 * k], [0.9, 700.0 + 300.0 * k]], 7.0, [[0.0, 0.0], [0.6, 1.0], [0.72, 0.5], [0.9, 0.0]], "band", 0.9), 0.03 * k, 1.0, -0.8 + 0.8 * k, 1.4, 0.8 - 0.8 * k)
	throat(0.0, 0.9, [[0.0, 61.0], [0.9, 78.0]], [[0.0, 300.0], [0.6, 520.0], [0.9, 280.0]], [[0.0, 0.0], [0.6, 0.6], [0.9, 0.0]], 0.7, 1.0, 0.5)
	hall(0.6, 3.0, 2600.0, 1.5)


func s_tell_fox() -> void:   # a vixen's cry, far off
	begin(1.0)
	throat(0.0, 0.2, [[0.0, 520.0], [0.08, 760.0], [0.2, 640.0]], [[0.0, 1100.0], [0.1, 1700.0], [0.2, 1200.0]], [[0.0, 0.0], [0.03, 0.9], [0.2, 0.0]], 0.5, 0.35, 1.0, -0.4)
	throat(0.24, 0.42, [[0.0, 640.0], [0.1, 830.0], [0.42, 430.0]], [[0.0, 1200.0], [0.12, 1900.0], [0.42, 900.0]], [[0.0, 0.0], [0.04, 1.0], [0.2, 0.7], [0.42, 0.0]], 0.6, 0.4, 1.0, 0.4)
	hall(0.55, 2.4, 3200.0, 1.4)


func s_tell_toller() -> void:
	begin(2.0)
	snap(0.0, 0.3)
	modal(0.0, 523.3, BELL, 0.5, 2.6, 3200.0, 0.003, 0.7)
	hall(0.45, 2.8, 3200.0, 1.3)


func s_tell_ronin() -> void:   # an inch of steel leaves the scabbard
	begin(1.1)
	lay(noise(0.26, [[0.0, 2600.0], [0.26, 5200.0]], 4.0, [[0.0, 0.0], [0.06, 0.7], [0.22, 0.9], [0.26, 0.0]], "band", 0.35), 0.0, 0.7)
	snap(0.25, 0.9)
	modal(0.25, 880.0, BLADE, 0.42, 1.3, 5600.0, 0.004, 0.7)
	modal(0.25, 293.7, [1.0, 1.2], 0.2, 1.2, 1500.0, 0.004)
	hall(0.4, 2.2, 3400.0, 1.2)


func s_tell_black_sun() -> void:   # the light is drawn in: a breath backwards, then a struck bell under the earth
	begin(2.0)
	lay(noise(0.7, [[0.0, 240.0], [0.7, 2300.0]], 2.4, [[0.0, 0.0], [0.6, 1.0], [0.68, 0.9], [0.7, 0.0]], "band", 0.5), 0.0, 0.8)
	snap(0.7, 0.6)
	modal(0.7, 98.0, BELL, 0.6, 1.8, 1500.0, 0.004, 0.7)
	modal(0.7, 49.0, [1.0, 1.5], 0.5, 1.6, 500.0, 0.006)
	hall(0.5, 2.8, 2200.0, 1.2)


# ============================ FINISHERS ============================
func s_gong() -> void:
	begin(5.0)
	snap(0.0, 0.4)
	modal(0.0, 73.4, [1.0, 1.48, 2.02, 2.51, 3.03, 3.64, 4.2, 5.1, 6.3, 7.9], 0.5, 5.4, 520.0, 0.006, 0.8)
	punch(0.0, 0.8, 100.0, 40.0, 0.06, 4.0, 1.0, 1.8)
	# a tam-tam blooms AFTER it's struck
	lay(noise(3.0, [[0.0, 700.0], [0.5, 2400.0], [3.0, 500.0]], 1.0, [[0.0, 0.0], [0.4, 0.3], [1.0, 0.16], [3.0, 0.0]], "band", 0.5), 0.0, 0.8, -0.5, 1.2, 0.5)
	hall(0.45, 4.0, 2300.0, 1.6)


func s_sheathe() -> void:
	begin(1.2)
	lay(noise(0.55, [[0.0, 5200.0], [0.55, 2500.0]], 3.5, [[0.0, 0.0], [0.08, 0.6], [0.45, 0.8], [0.55, 0.0]], "band", 0.3), 0.0, 0.9, 0.5, 1.0, -0.1)
	modal(0.05, 1480.0, BLADE, 0.06, 0.8, 5200.0, 0.004, 0.7)
	snap(0.55, 1.3)
	punch(0.55, 0.12, 260.0, 95.0, 0.012, 28.0, 1.1, 2.0)
	crack(0.55, 0.3, 2, 850.0)
	modal(0.552, 1174.7, BLADE, 0.14, 0.6, 5200.0, 0.004, 0.5)
	hall(0.32, 1.9, 2800.0)


func s_blood_spray() -> void:
	begin(0.8)
	flesh(0.0, 1.0, 2.0)
	lay(noise(0.6, [[0.0, 2600.0 * v], [0.6, 700.0]], 0.9, [[0.0, 0.0], [0.02, 1.0], [0.2, 0.45], [0.6, 0.0]], "band", 1.0), 0.01, 1.0, -0.5, 1.0, 0.5)
	for k in 14:   # it lands
		var f: float = rng.randf_range(500.0, 1100.0)
		var t: float = rng.randf_range(0.16, 0.7)
		punch(t, 0.025, f, f * 1.7, 0.02, 120.0, 0.25, 1.0)
	hall(0.18, 0.9, 1900.0)


func s_heartbeat() -> void:
	begin(0.8)
	punch(0.0, 0.26, 82.0, 38.0, 0.035, 11.0, 1.5, 2.4)
	burst(0.0, 0.07, 300.0, 120.0, 0.8, 0.6, "low", 0.3)
	punch(0.25, 0.3, 74.0, 34.0, 0.04, 10.0, 1.2, 2.2)
	burst(0.25, 0.08, 260.0, 110.0, 0.8, 0.45, "low", 0.3)
	hall(0.14, 1.0, 700.0)


func s_big_whoosh() -> void:
	begin(1.1)
	whoosh(0.0, 1.0, 0.42, 110.0 * v, 1500.0 * v, 1.0, 0.35, 0.95, 0.2)
	whoosh(0.0, 1.0, 0.42, 45.0, 210.0, 1.0, 0.0, 0.3, 0.4)
	hall(0.36, 2.0, 2600.0, 1.3)


func s_crumble() -> void:
	begin(2.0)
	punch(0.0, 1.1, 88.0, 29.0, 0.12, 3.0, 1.6, 2.6)
	crack(0.0, 0.7, 6, 420.0)
	lay(noise(1.7, [[0.0, 700.0], [1.7, 140.0]], 0.7, [[0.0, 0.0], [0.05, 0.9], [0.6, 0.5], [1.7, 0.0]], "low", 1.0), 0.0, 1.6)
	drive(1.5)
	pops(0.0, 1.7, 110, 260.0, 3200.0, 0.55, 1.0, 1.2)
	for k in 4:
		punch(0.2 + k * 0.27 + rng.randf() * 0.1, 0.2, rng.randf_range(100.0, 150.0), 48.0, 0.025, 15.0, 0.7 - 0.12 * k, 2.0)
	hall(0.32, 2.2, 1500.0, 1.4)


# ============================ WEAPONS ============================
func s_swing_odachi() -> void:
	begin(0.56)
	whoosh(0.0, 0.5, 0.17, 130.0 * v, 820.0 * v, 1.0, 0.28, 0.7, 0.2)
	whoosh(0.0, 0.5, 0.17, 55.0, 230.0 * v, 0.9, 0.0, 0.2, 0.4)
	hall(0.2, 1.1, 2000.0)


func s_hit_odachi() -> void:   # it doesn't cut him, it goes THROUGH him
	begin(0.9)
	snap(0.0, 1.8)
	punch(0.0, 0.7, 165.0 * v, 34.0, 0.045, 6.0, 2.0, 3.2)
	punch(0.0, 0.18, 380.0 * v, 85.0, 0.018, 20.0, 1.0, 2.4)
	flesh(0.0, 1.1, 1.7)
	crack(0.006, 0.5, 5, 560.0)
	burst(0.0, 0.18, 2600.0, 500.0, 0.7, 0.9, "band", 0.5, 0.6)
	drive(2.2)
	modal(0.0, 587.3 * v, BLADE, 0.09, 0.8, 3600.0, 0.004, 0.7, 1.4)
	hall(0.26, 1.5, 1800.0, 1.2)


func s_swing_daggers() -> void:
	begin(0.24)
	whoosh(0.0, 0.11, 0.035, 900.0 * v, 3600.0 * v, 0.8, 0.35, 0.8)
	whoosh(0.06, 0.12, 0.04, 1000.0 * v, 4200.0 * v, 0.9, 0.35, 0.8)
	hall(0.12, 0.5, 4200.0)


func s_hit_daggers() -> void:   # snick
	begin(0.32)
	snap(0.0, 1.3)
	burst(0.0, 0.06, 5600.0 * v, 2400.0, 1.0, 1.0, "band", 0.3, 0.5)
	flesh(0.003, 0.9, 0.75)
	punch(0.0, 0.11, 340.0 * v, 105.0, 0.013, 30.0, 1.1, 2.2)
	drive(1.4)
	modal(0.0, 2217.0 * v, BLADE, 0.08, 0.3, 8000.0, 0.004, 0.7)
	hall(0.14, 0.7, 3000.0)


func s_swing_yari() -> void:
	begin(0.36)
	lay(noise(0.24, [[0.0, 600.0 * v], [0.09, 2900.0 * v], [0.24, 1100.0]], 1.7, [[0.0, 0.0], [0.08, 1.0], [0.24, 0.0]], "band", 0.15), 0.0, 1.0, -0.2, 1.0, 0.2)
	lay(noise(0.24, [[0.0, 180.0], [0.09, 700.0], [0.24, 260.0]], 1.0, [[0.0, 0.0], [0.08, 0.9], [0.24, 0.0]], "band", 0.3), 0.0, 1.0)
	modal(0.02, 280.0 * v, [1.0, 2.7, 5.0], 0.12, 0.12, 1800.0, 0.01, 0.3)
	hall(0.15, 0.7, 2800.0)


func s_hit_yari() -> void:
	begin(0.45)
	snap(0.0, 1.6)
	punch(0.0, 0.14, 720.0 * v, 130.0, 0.012, 22.0, 1.3, 2.4)
	punch(0.0, 0.25, 180.0 * v, 55.0, 0.025, 14.0, 1.2, 2.4)
	flesh(0.008, 1.0, 1.0)
	crack(0.004, 0.3, 3, 1000.0)
	drive(1.6)
	modal(0.0, 1240.0 * v, BLADE, 0.07, 0.4, 5200.0)
	hall(0.18, 0.9, 2300.0)


func s_swing_talisman() -> void:
	begin(0.5)
	lay(noise(0.42, [[0.0, 260.0], [0.1, 950.0 * v], [0.42, 300.0]], 0.8, [[0.0, 0.0], [0.07, 1.0], [0.42, 0.0]], "band", 0.9), 0.0, 1.3, -0.4, 0.8, 0.4)
	burst(0.0, 0.3, 380.0, 140.0, 0.7, 0.9, "low", 0.8)
	pops(0.02, 0.4, 16, 1800.0, 5200.0, 0.4)
	hall(0.2, 1.0, 2300.0)


func s_hit_talisman() -> void:
	begin(0.8)
	snap(0.0, 1.2)
	punch(0.0, 0.5, 170.0 * v, 40.0, 0.04, 8.0, 1.7, 2.8)
	burst(0.0, 0.45, 1500.0, 200.0, 0.6, 1.4, "low", 0.8, 0.6)
	burst(0.0, 0.1, 3800.0, 1400.0, 0.7, 0.7, "band", 0.5, 0.6)
	drive(2.2)
	pops(0.02, 0.6, 26, 1200.0, 5200.0, 0.4)
	hall(0.24, 1.3, 1900.0)


func s_swing_kusarigama() -> void:
	begin(0.5)
	whoosh(0.0, 0.36, 0.13, 420.0 * v, 1700.0 * v, 0.8, 0.2, 0.9, 0.3)
	_links(0.02, 0.32, 13, 0.2, 1200.0)
	hall(0.18, 0.9, 3000.0)


func s_hit_kusarigama() -> void:
	begin(0.55)
	snap(0.0, 1.4)
	flesh(0.0, 1.0, 1.0)
	punch(0.0, 0.18, 280.0 * v, 72.0, 0.02, 18.0, 1.3, 2.4)
	burst(0.0, 0.06, 4600.0, 2200.0, 0.9, 0.7, "band", 0.3, 0.5)
	drive(1.5)
	_links(0.015, 0.2, 8, 0.24, 1000.0)
	hall(0.18, 0.9, 2600.0)


func s_swing_fists() -> void:
	begin(0.2)
	whoosh(0.0, 0.17, 0.05, 300.0 * v, 1250.0 * v, 1.0, 0.0, 0.6, 0.35)
	hall(0.1, 0.5, 2200.0)


func s_hit_fists() -> void:   # iron knuckles, right in the ribs
	begin(0.42)
	snap(0.0, 1.5)
	punch(0.0, 0.26, 210.0 * v, 48.0, 0.026, 13.0, 2.0, 3.0)
	burst(0.0, 0.06, 1500.0 * v, 520.0, 0.8, 1.1, "band", 0.4)
	crack(0.004, 0.32, 3, 640.0)
	drive(2.0)
	modal(0.0, 410.0 * v, PLATE, 0.09, 0.22, 2600.0, 0.008, 0.5)
	hall(0.15, 0.8, 1700.0)


func s_swing_bow() -> void:
	s_bow_release()


func s_hit_bow() -> void:
	begin(0.4)
	snap(0.0, 1.4)
	punch(0.0, 0.13, 460.0 * v, 105.0, 0.013, 25.0, 1.3, 2.4)
	flesh(0.004, 0.9, 0.8)
	crack(0.002, 0.22, 2, 1100.0)
	hall(0.14, 0.7, 2300.0)


# ============================ MENUS ============================
func s_ui_move() -> void:   # a fingertip on old wood
	begin(0.2)
	modal(0.0, 620.0 * v, [1.0, 2.4, 4.1], 0.4, 0.06, 2600.0, 0.006, 0.3)
	punch(0.0, 0.05, 220.0, 120.0, 0.01, 60.0, 0.5, 1.0)
	hall(0.16, 0.6, 2300.0)


func s_ui_select() -> void:   # a blade laid on the table
	begin(1.0)
	snap(0.0, 0.7)
	punch(0.0, 0.2, 170.0, 62.0, 0.025, 15.0, 1.0, 1.8)
	modal(0.0, 880.0, BLADE, 0.2, 0.9, 4600.0, 0.003, 0.7)
	modal(0.0, 293.7, [1.0, 1.5], 0.16, 0.9, 1500.0, 0.003, 0.4)
	burst(0.0, 0.1, 5200.0, 3000.0, 1.5, 0.25, "band", 0.2, 0.7)
	hall(0.36, 1.9, 3000.0)


func s_ui_back() -> void:
	begin(0.4)
	whoosh(0.0, 0.22, 0.05, 220.0, 800.0, 0.8, 0.0, 0.5, 0.4)
	punch(0.03, 0.14, 150.0, 70.0, 0.02, 20.0, 0.8, 1.4)
	hall(0.2, 0.9, 1700.0)


func s_achievement() -> void:
	begin(2.4)
	for note in [[0.0, 293.66], [0.11, 440.0], [0.22, 587.33], [0.36, 880.0]]:
		modal(note[0], note[1], BELL, 0.26, 2.2, 2600.0, 0.003, 0.7)
	punch(0.0, 0.5, 110.0, 48.0, 0.05, 7.0, 0.9, 1.6)
	punch(0.36, 0.6, 100.0, 40.0, 0.05, 6.0, 1.0, 1.8)
	hall(0.5, 2.8, 3400.0, 1.3)


# ============================ THE AIR ============================
const AIR := 14.0   # seconds (the last 2 melt into the first)

func _drift(low: float, high: float, step: float) -> Array:
	var pts := []
	var t: float = 0.0
	while t <= AIR + step:
		pts.append([t, rng.randf_range(low, high)])
		t += step * rng.randf_range(0.6, 1.4)
	return pts


func s_amb_wind() -> void:
	begin(AIR)
	for side in [-0.8, 0.8]:
		lay(noise(AIR, _drift(220.0, 620.0, 1.7), 0.9, _drift(0.3, 1.0, 1.4)), 0.0, 1.0, side)
	lay(noise(AIR, _drift(420.0, 900.0, 1.3), 14.0, _drift(0.0, 0.8, 1.6)), 0.0, 0.9, -0.5, 1.0, 0.5)   # it whistles through a gap
	lay(noise(AIR, _drift(600.0, 1200.0, 1.7), 18.0, _drift(0.0, 0.5, 1.9)), 0.0, 0.8, 0.6, 1.0, -0.4)
	lay(noise(AIR, _drift(70.0, 120.0, 2.0), 0.8, _drift(0.4, 1.0, 1.5), "low"), 0.0, 1.6)


func s_amb_fire() -> void:
	begin(AIR)
	for side in [-0.6, 0.6]:
		lay(noise(AIR, _drift(150.0, 300.0, 0.5), 0.8, _drift(0.5, 1.0, 0.3), "low", 0.5), 0.0, 1.6, side)
	pops(0.0, AIR, 260, 900.0, 5200.0, 0.5, 1.0, 1.0)
	for k in 9:
		crack(rng.randf() * (AIR - 0.3), 0.35, 2, 900.0)


func s_amb_rain() -> void:
	begin(AIR)
	for side in [-1.0, 1.0]:
		lay(noise(AIR, [[0.0, 2600.0]], 0.6, _drift(0.7, 1.0, 1.5)), 0.0, 0.6, side)
		lay(noise(AIR, _drift(500.0, 800.0, 1.5), 0.8, _drift(0.5, 1.0, 1.2)), 0.0, 0.5, side * 0.6)
	for k in 240:
		var f: float = rng.randf_range(900.0, 2600.0)
		punch(rng.randf() * (AIR - 0.1), 0.03, f, f * 1.5, 0.015, 130.0, rng.randf_range(0.05, 0.2), 1.0)
	lay(noise(AIR, _drift(60.0, 110.0, 2.0), 0.8, _drift(0.2, 1.0, 1.7), "low"), 0.0, 1.4)   # the storm far off


func s_amb_cave() -> void:
	begin(AIR)
	lay(noise(AIR, _drift(60.0, 120.0, 1.5), 0.9, _drift(0.5, 1.0, 1.2), "low"), 0.0, 2.4)
	lay(noise(AIR, _drift(180.0, 330.0, 1.8), 6.0, _drift(0.1, 0.7, 1.5)), 0.0, 0.8, -0.7, 1.0, 0.7)   # the dungeon breathes
	for k in 9:
		var t: float = rng.randf() * (AIR - 0.4)
		var f: float = rng.randf_range(700.0, 1300.0)
		punch(t, 0.05, f, f * 1.8, 0.02, 60.0, 0.4, 1.0, 2.5)
		modal(t + 0.01, f * 1.6, [1.0], 0.08, 0.3, 4000.0, 0.004, 0.8, 2.5)
	for k in 2:   # far away, a chain; a door
		_links(rng.randf_range(1.0, 10.0), 0.5, 6, 0.03, 700.0)
	hall(0.5, 3.0, 1900.0, 1.6)
	l.resize(int(AIR * RATE))
	r.resize(int(AIR * RATE))


func s_amb_forest() -> void:
	begin(AIR)
	for side in [-0.9, 0.9]:
		lay(noise(AIR, _drift(300.0, 900.0, 1.6), 0.7, _drift(0.15, 0.8, 1.3), "band", 0.3), 0.0, 0.9, side)
		lay(noise(AIR, _drift(2400.0, 4200.0, 1.1), 0.9, _drift(0.0, 0.35, 0.8), "band", 0.8), 0.0, 0.5, side)   # leaves
	var t: float = 0.4
	while t < AIR - 1.0:   # a lone cricket, then nothing
		for c in 4:
			modal(t + c * 0.055, 3900.0, [1.0], 0.05, 0.05, 9000.0, 0.004, 0.2, 1.0)
		t += rng.randf_range(0.8, 2.2)
	for k in 2:   # an owl
		var o: float = rng.randf_range(2.0, 10.0)
		for h in [[0.0, 0.22], [0.42, 0.16], [0.62, 0.4]]:
			throat(o + h[0], h[1], [[0.0, 330.0], [h[1], 300.0]], [[0.0, 340.0]], [[0.0, 0.0], [0.05, 0.5], [h[1], 0.0]], 0.0, 0.05, 0.16, 0.7)
	lay(noise(AIR, _drift(70.0, 110.0, 2.0), 0.8, _drift(0.3, 0.8, 1.5), "low"), 0.0, 1.2)


# ============================ BOSS VOICES ============================
## Not words: syllables of a throat that isn't quite human.
## pitch, drift, mouth size, seconds, breath, roughness, second voice (ratio), its loudness, hall wet, hall seconds, bell
const VOICES := {
	"warden":  [62.0, 0.86, 0.78, 0.27, 0.25, 0.75, 0.75, 0.5, 0.32, 1.6, 0.0],
	"jailer":  [118.0, 1.08, 0.95, 0.17, 1.0, 0.6, 1.5, 0.2, 0.22, 0.9, 0.0],
	"rhino":   [46.0, 0.72, 0.62, 0.3, 1.0, 1.0, 1.34, 0.6, 0.18, 0.9, 0.0],
	"archer":  [112.0, 0.95, 0.98, 0.15, 0.35, 0.2, 1.0, 0.0, 0.18, 0.8, 0.0],
	"duelist": [148.0, 1.14, 1.08, 0.16, 0.2, 0.1, 1.5, 0.15, 0.3, 1.5, 0.0],
	"monk":    [87.0, 1.0, 0.86, 0.25, 0.15, 0.35, 1.5, 0.45, 0.32, 1.5, 0.0],
	"widow":   [220.0, 0.93, 1.2, 0.22, 0.9, 0.15, 1.19, 0.5, 0.45, 2.2, 0.0],
	"shaman":  [122.0, 1.15, 0.95, 0.18, 0.7, 0.9, 1.42, 0.4, 0.25, 1.1, 0.0],
	"reaper":  [66.0, 0.82, 0.84, 0.3, 1.6, 0.6, 1.06, 0.7, 0.5, 2.5, 0.0],
	"fox":     [285.0, 1.22, 1.3, 0.12, 0.35, 0.25, 1.5, 0.2, 0.25, 1.1, 0.0],
	"toller":  [69.0, 0.92, 0.8, 0.27, 0.25, 0.4, 1.2, 0.3, 0.4, 2.2, 0.3],
	"ronin":   [98.0, 0.93, 0.94, 0.19, 0.5, 0.5, 0.94, 0.6, 0.36, 1.7, 0.0],
	"black_sun": [41.0, 0.9, 0.7, 0.36, 0.9, 0.55, 1.19, 0.8, 0.6, 3.0, 0.22],
}
const VOWELS := [[560.0, 1100.0], [430.0, 1750.0], [310.0, 2050.0], [480.0, 860.0], [340.0, 760.0]]

func _voice(who: String, take: int) -> void:
	var p: Array = VOICES[who]
	var d: float = p[3] * rng.randf_range(0.88, 1.15)
	var f: float = p[0] * rng.randf_range(0.95, 1.06)
	var a: float = VOWELS[take][0] * p[2]
	begin(d + 0.05)
	var amp := [[0.0, 0.0], [0.018, 1.0], [d * 0.6, 0.75], [d, 0.0]]
	var bend := [[0.0, f * 0.94], [d * 0.25, f * 1.05], [d, f * p[1]]]
	var mouth := [[0.0, a * 0.7], [d * 0.3, a], [d, a * 0.85]]
	throat(0.0, d, bend, mouth, amp, p[5], p[4], 1.0)
	if p[7] > 0.0:
		throat(0.006, d, bend.map(func(b): return [b[0], b[1] * p[6]]), mouth, amp, minf(p[5] + 0.2, 1.0), p[4], p[7], 0.5)
	# the second resonance makes it a vowel
	lay(noise(d, [[0.0, VOWELS[take][1] * p[2]]], 6.0, amp, "band", 0.4), 0.0, 0.12 + 0.3 * p[4])
	burst(0.0, 0.03, 1800.0 * p[2], 900.0, 1.0, 0.25 * p[4] + 0.1)   # a consonant
	drive(1.2 + p[5])
	if p[10] > 0.0:
		modal(0.0, 138.0 * [1.0, 1.2, 1.5, 0.9, 1.34][take], BELL, p[10], 1.4, 1600.0, 0.004, 0.6)
	hall(p[8], p[9], 2600.0, 1.1)
