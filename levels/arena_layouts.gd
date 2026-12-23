extends RefCounted
## THE FLOOR PLANS: the shape of every boss's arena (used by arena_decor.gd).
##
##   half    - the RIGHT half of the outline, from the top middle clockwise to
##             the bottom middle (the left half is its mirror image)
##   outline - or the whole outline, clockwise from the top left (uneven places)
##   round   - or an ellipse: [corners, width radius, height radius, middle y]
##   pits    - holes nobody can walk through, but arrows, knives, hooks and
##             spells fly over them. Each: [style, points] or
##             [style, middle, radii]. "both": true copies them to the left.
##   edge    - what lies past the floor: "solid" (rock and walls), "void" (a
##             sheer drop) or "water"
##   dais    - raised steps, only a picture: [middle, radii]
##
## Keep the middle lane (x -250 to 250) free: both fighters start there.
## A place without a plan is a plain rectangle.

const LAYOUTS := {
	# A forge hall with cut corners, a gate alcove and two rivers of lava.
	"keep": {
		"half": [Vector2(260, -450), Vector2(260, -370), Vector2(560, -370), Vector2(800, -180), Vector2(800, 230), Vector2(560, 480)],
		"both": true,
		"pits": [["lava", [Vector2(500, -170), Vector2(585, -190), Vector2(635, -60), Vector2(615, 120), Vector2(560, 195), Vector2(490, 160), Vector2(530, 20)]]],
		"dais": [Vector2(0, -20), Vector2(300, 150)],
	},
	# Crumbled walls on every side, and the ground split open in two places.
	"ruins": {
		"outline": [Vector2(-820, -450), Vector2(-180, -450), Vector2(-120, -385), Vector2(240, -385), Vector2(300, -450), Vector2(760, -450), Vector2(950, -300), Vector2(950, 40), Vector2(850, 130), Vector2(950, 230), Vector2(950, 400), Vector2(860, 480), Vector2(700, 480), Vector2(640, 420), Vector2(380, 420), Vector2(320, 480), Vector2(-560, 480), Vector2(-640, 400), Vector2(-950, 400), Vector2(-950, 0), Vector2(-860, -90), Vector2(-950, -180), Vector2(-950, -350)],
		"pits": [
			["chasm", [Vector2(-700, 40), Vector2(-620, -5), Vector2(-540, 20), Vector2(-430, 50), Vector2(-390, 120), Vector2(-470, 150), Vector2(-540, 120), Vector2(-670, 115)]],
			["chasm", [Vector2(430, -130), Vector2(540, -105), Vector2(610, -40), Vector2(690, -10), Vector2(670, 60), Vector2(560, 40), Vector2(500, -20), Vector2(420, -60)]],
		],
	},
	# A cross: the nave, two side wings with holy water, a round choir on top.
	"cathedral": {
		"half": [Vector2(220, -450), Vector2(400, -330), Vector2(400, -200), Vector2(760, -200), Vector2(760, 210), Vector2(400, 210), Vector2(400, 480)],
		"both": true,
		"pits": [["water", Vector2(565, 25), Vector2(90, 46)]],
		"dais": [Vector2(0, -330), Vector2(190, 70)],
	},
	# A round holy place in the rain, with two sacred pools.
	"henge": {
		"round": [16, 836.0, 474.0, 15.0],
		"both": true,
		"pits": [["water", Vector2(385, 25), Vector2(84, 44)]],
	},
	# The mountaintop: nothing but air past the edge, and fire in the rock.
	"peak": {
		"outline": [Vector2(-300, -450), Vector2(300, -450), Vector2(520, -370), Vector2(760, -170), Vector2(700, 40), Vector2(760, 240), Vector2(560, 420), Vector2(260, 480), Vector2(-240, 480), Vector2(-520, 440), Vector2(-760, 220), Vector2(-690, 20), Vector2(-760, -180), Vector2(-540, -360)],
		"edge": "void",
		"pits": [
			["lava", [Vector2(-490, -90), Vector2(-400, -115), Vector2(-330, -50), Vector2(-390, 5), Vector2(-480, -15)]],
			["lava", [Vector2(410, 60), Vector2(500, 25), Vector2(565, 90), Vector2(500, 145), Vector2(420, 125)]],
		],
		"dais": [Vector2(0, -20), Vector2(290, 150)],
	},
	# One round floor over nothing.
	"eclipse": {
		"round": [22, 735.0, 465.0, 15.0],
		"both": true,
		"edge": "void",
		"dais": [Vector2(0, 0), Vector2(330, 172)],
	},
	# Bays dug into the rock: corners to lure the rhino into.
	"quarry": {
		"outline": [Vector2(-850, -300), Vector2(-640, -450), Vector2(-200, -450), Vector2(-140, -380), Vector2(140, -380), Vector2(200, -450), Vector2(700, -450), Vector2(850, -290), Vector2(850, -60), Vector2(750, 20), Vector2(750, 170), Vector2(850, 250), Vector2(850, 410), Vector2(760, 480), Vector2(320, 480), Vector2(250, 430), Vector2(-250, 430), Vector2(-320, 480), Vector2(-720, 480), Vector2(-850, 350), Vector2(-850, 130), Vector2(-760, 50), Vector2(-760, -80), Vector2(-850, -160)],
	},
	# Two clearings that grew together, each with a black pond.
	"forest": {
		"outline": [Vector2(-560, -450), Vector2(-160, -450), Vector2(60, -405), Vector2(300, -450), Vector2(620, -435), Vector2(820, -300), Vector2(790, -80), Vector2(670, 40), Vector2(740, 170), Vector2(820, 320), Vector2(700, 455), Vector2(340, 480), Vector2(120, 435), Vector2(-200, 480), Vector2(-560, 470), Vector2(-780, 360), Vector2(-820, 170), Vector2(-700, 20), Vector2(-770, -140), Vector2(-810, -320)],
		"pits": [["swamp", Vector2(-470, 60), Vector2(95, 50)], ["swamp", Vector2(460, -60), Vector2(88, 46)]],
	},
	# A pit with cell blocks in its corners and open sewers.
	"oubliette": {
		"half": [Vector2(440, -450), Vector2(440, -350), Vector2(760, -350), Vector2(760, -130), Vector2(660, -70), Vector2(660, 100), Vector2(760, 160), Vector2(760, 420), Vector2(560, 480)],
		"pits": [
			["sewage", [Vector2(-520, 0), Vector2(-390, 0), Vector2(-390, 80), Vector2(-520, 80)]],
			["sewage", [Vector2(400, -70), Vector2(530, -70), Vector2(530, 15), Vector2(400, 15)]],
		],
	},
	# Wooden terraces standing in a lake of blood.
	"shrine": {
		"half": [Vector2(300, -450), Vector2(300, -375), Vector2(570, -375), Vector2(570, -280), Vector2(780, -280), Vector2(780, 290), Vector2(570, 290), Vector2(570, 400), Vector2(300, 400), Vector2(300, 480)],
		"edge": "water", "water": "blood",
		"both": true,
		"pits": [["blood", Vector2(430, 20), Vector2(76, 40)]],
	},
	# A burial hall with four side chapels and two open graves.
	"crypt": {
		"half": [Vector2(560, -450), Vector2(560, -400), Vector2(760, -400), Vector2(760, -195), Vector2(570, -195), Vector2(570, 0), Vector2(760, 0), Vector2(760, 245), Vector2(560, 245), Vector2(560, 480)],
		"both": true,
		"pits": [["grave", [Vector2(330, -5), Vector2(445, -5), Vector2(445, 60), Vector2(330, 60)]]],
		"dais": [Vector2(0, -350), Vector2(200, 60)],
	},
	# A frozen lake between snowbanks. The ice has given way in two places.
	"glacier": {
		"outline": [Vector2(-640, -450), Vector2(-200, -450), Vector2(0, -415), Vector2(260, -450), Vector2(700, -435), Vector2(880, -270), Vector2(820, -40), Vector2(880, 150), Vector2(800, 370), Vector2(560, 480), Vector2(-480, 480), Vector2(-760, 420), Vector2(-880, 220), Vector2(-820, 20), Vector2(-880, -180), Vector2(-800, -370)],
		"pits": [
			["icewater", [Vector2(375, 45), Vector2(470, 10), Vector2(565, 50), Vector2(535, 115), Vector2(420, 125)]],
			["icewater", [Vector2(-545, 0), Vector2(-445, -30), Vector2(-375, 30), Vector2(-435, 85), Vector2(-530, 70)]],
		],
	},
	# The round floor of the tower, smashed through where a bell came down.
	"belfry": {
		"round": [12, 888.0, 480.0, 15.0],
		"pits": [
			["chasm", [Vector2(390, -20), Vector2(470, -60), Vector2(560, -30), Vector2(590, 40), Vector2(510, 85), Vector2(410, 60)]],
			["chasm", [Vector2(-590, -10), Vector2(-500, -50), Vector2(-410, -10), Vector2(-390, 60), Vector2(-480, 90), Vector2(-570, 60)]],
		],
		"dais": [Vector2(0, 15), Vector2(290, 150)],
	},
}

## Pit looks: [wall colour, depth, liquid or "", dark colour, bright colour]
const PITS := {
	"lava": [Color(0.2, 0.1, 0.07), 16.0, "lava", Color(0.3, 0.05, 0.02), Color(1.0, 0.5, 0.12)],
	"chasm": [Color(0.3, 0.28, 0.27), 90.0, "", Color(0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0)],
	"grave": [Color(0.22, 0.17, 0.13), 46.0, "", Color(0.02, 0.02, 0.02), Color(0.0, 0.0, 0.0)],
	"water": [Color(0.24, 0.26, 0.3), 14.0, "water", Color(0.05, 0.09, 0.15), Color(0.5, 0.68, 0.9)],
	"swamp": [Color(0.13, 0.12, 0.08), 9.0, "water", Color(0.03, 0.06, 0.04), Color(0.3, 0.5, 0.34)],
	"sewage": [Color(0.19, 0.2, 0.17), 20.0, "water", Color(0.06, 0.1, 0.03), Color(0.45, 0.6, 0.2)],
	"blood": [Color(0.2, 0.11, 0.08), 14.0, "water", Color(0.17, 0.01, 0.015), Color(0.75, 0.16, 0.13)],
	"icewater": [Color(0.6, 0.76, 0.9), 13.0, "water", Color(0.02, 0.06, 0.12), Color(0.4, 0.65, 0.85)],
}


static func outline_of(theme: String, w: float, top: float, bottom: float) -> PackedVector2Array:
	var plan: Dictionary = LAYOUTS.get(theme, {})
	var pts := PackedVector2Array()
	if plan.has("outline"):
		pts = PackedVector2Array(plan.outline)
	elif plan.has("round"):
		var r: Array = plan.round
		for k in int(r[0]):   # starts at the left end of a flat top edge
			var a: float = -PI * 0.5 + TAU * (k - 0.5) / r[0]
			pts.append(Vector2(cos(a) * r[1], sin(a) * r[2] + r[3]))
	elif plan.has("half"):
		pts = PackedVector2Array(plan.half)
		for k in range(plan.half.size() - 1, -1, -1):
			pts.append(Vector2(-plan.half[k].x, plan.half[k].y))
	else:
		pts = PackedVector2Array([Vector2(-w, top), Vector2(w, top), Vector2(w, bottom), Vector2(-w, bottom)])
	return pts


## Every pit as [style, points].
static func pits_of(theme: String) -> Array:
	var plan: Dictionary = LAYOUTS.get(theme, {})
	var out: Array = []
	for p in plan.get("pits", []):
		var pts := PackedVector2Array()
		if p[1] is Vector2:
			for k in 24:
				pts.append(p[1] + Vector2(cos(TAU * k / 24.0) * p[2].x, sin(TAU * k / 24.0) * p[2].y))
		else:
			pts = PackedVector2Array(p[1])
		out.append([p[0], pts])
		if plan.get("both", false):
			var other := PackedVector2Array()
			for k in range(pts.size() - 1, -1, -1):
				other.append(Vector2(-pts[k].x, pts[k].y))
			out.append([p[0], other])
	return out
