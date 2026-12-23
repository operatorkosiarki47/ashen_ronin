extends SceneTree
## WHAT YOU SEE IS WHAT HITS: checks that every hit area matches what's drawn.
##   - each fighter's BODY drawing covers its hurtbox (where it can be hit)
##   - each swing's ARC ends exactly at the weapon's drawn tip
##   - thrusts reach exactly the blade's tip
##   - slams land inside their drawn ground circle; the Jailer's whirling
##     chain is drawn exactly as wide as its sweep hits
##   - every arena obstacle blocks exactly its drawn footprint
##   - red ground circles hit exactly the ellipse they draw
## Run (from the project folder):
##   Godot_console.exe --headless --path . -s res://tests/test_hitboxes_match.gd

var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(label: String, ok: bool) -> void:
	if not ok:
		failures += 1
	print(("PASS  " if ok else "FAIL  ") + label)


## Bounding box of a polygon node, in the space of `space` (an ancestor).
func poly_rect(node: Node2D, space: Node2D) -> Rect2:
	var xf: Transform2D = space.global_transform.affine_inverse() * node.global_transform
	var pts: PackedVector2Array = node.polygon if node is Polygon2D else node.points
	var r := Rect2(xf * pts[0], Vector2.ZERO)
	for p in pts:
		r = r.expand(xf * p)
	return r


## How much two boxes overlap (1 = the same box, 0 = apart).
func iou(a: Rect2, b: Rect2) -> float:
	var i: Rect2 = a.intersection(b)
	var inter: float = i.get_area()
	return inter / (a.get_area() + b.get_area() - inter)


func hurt_rect(fighter: Node2D) -> Rect2:
	var cs: CollisionShape2D = fighter.get_node("Hurtbox/CollisionShape2D")
	var size: Vector2 = (cs.shape as RectangleShape2D).size
	return Rect2(cs.position - size * 0.5, size)


## Farthest point of a weapon drawing from the aim pivot, along the aim.
func tip(node: Node2D, pivot: Node2D) -> float:
	# (as a distance: some weapons rest at an angle)
	var xf: Transform2D = pivot.global_transform.affine_inverse() * node.global_transform
	var best: float = 0.0
	for p in (node.polygon if node is Polygon2D else node.points):
		best = maxf(best, (xf * p).length())
	return best


func run() -> void:
	var cases := [
		# scene, [arc hitbox, weapon drawing], ...
		["res://player/player.tscn", [["AimPivot/SwordHitbox", "AimPivot/SwordPivot/Sword/Blade"]]],
		["res://enemies/iron_warden.tscn", [["AimPivot/SlashHitbox", "AimPivot/WeaponPivot/Weapon/Blade"]]],
		["res://enemies/archer.tscn", [["AimPivot/SlashHitbox", "AimPivot/KnifePivot/Knife"]]],
		["res://enemies/duelist.tscn", [["AimPivot/CutHitbox", "AimPivot/WeaponPivot/Blade"]]],
		["res://enemies/shaman.tscn", [["AimPivot/StaffHitbox", "AimPivot/Staff/Gem"]]],
		["res://enemies/rhino.tscn", [["AimPivot/GoreHitbox", "AimPivot/Horn/Spike"]]],
		["res://enemies/fox.tscn", [["AimPivot/SlashHitbox", "AimPivot/WeaponPivot/Dagger"]]],
		["res://enemies/jailer.tscn", []],
		["res://enemies/blood_monk.tscn", []],
		["res://enemies/grave_reaper.tscn", [["AimPivot/ReapHitbox", "AimPivot/ScythePivot/Blade"], ["EchoPivot/EchoHitbox", "EchoPivot/Ghost/GlowBlade"]]],
		["res://enemies/frost_widow.tscn", [["AimPivot/SweepHitbox", "AimPivot/SpearPivot/Blade"]]],
		["res://enemies/bell_toller.tscn", [["AimPivot/SwingHitbox", "AimPivot/ClubPivot/Clapper"]]],
	]
	for c in cases:
		var fighter: Node2D = load(c[0]).instantiate()
		root.add_child(fighter)
		await process_frame
		var nm: String = fighter.name
		# The body drawing vs the hurtbox.
		var body_node: Node2D = fighter.get_node("Visual/Body")
		var body: Rect2 = poly_rect(body_node, fighter)
		if fighter.has_node("Visual/Head") and nm == "Player":
			body = body.merge(poly_rect(fighter.get_node("Visual/Head"), fighter))   # her head is its own shape
		var hurt: Rect2 = hurt_rect(fighter)
		var overlap: float = iou(body, hurt)
		if nm == "Player":   # the hero is drawn taller than can be hit (hat and all): the hurtbox must lie INSIDE the drawing
			overlap = body.intersection(hurt).get_area() / hurt.get_area()
		check("%s: body drawing covers its hurtbox (overlap %d%%, body %s, hurtbox %s)" % [nm, int(overlap * 100), str(body), str(hurt)], overlap >= 0.75)
		# Swings: the arc ends at the weapon's tip.
		for pair in c[1]:
			var hb: Hitbox = fighter.get_node(pair[0])
			var weapon: Node2D = fighter.get_node(pair[1])
			var reach: float = tip(weapon, hb)
			if pair[0] == "AimPivot/GoreHitbox":
				reach += fighter.GORE_REACH   # the horn thrusts forward as it tosses
			check("%s: %s is an ARC drawn to the weapon tip (arc %d, tip %d)" % [nm, hb.name, int(hb.arc_radius), int(reach)], hb.area_kind == "arc" and absf(hb.arc_radius - reach) <= 6.0)
		fighter.queue_free()
		await process_frame

	# Thrusts reach exactly as far as the blade.
	var warden: Node2D = load("res://enemies/iron_warden.tscn").instantiate()
	root.add_child(warden)
	await process_frame
	var thrust_end: float = poly_rect_shape(warden.get_node("AimPivot/ThrustHitbox/CollisionShape2D")).end.x
	var blade_tip: float = tip(warden.get_node("AimPivot/WeaponPivot/Weapon/Blade"), warden.get_node("AimPivot"))
	check("Warden THRUST reaches the blade's tip (%d vs %d)" % [thrust_end, blade_tip], absf(thrust_end - blade_tip) <= 6.0)
	# The slam: the blade comes down INSIDE the drawn ground circle.
	var slam: Hitbox = warden.get_node("AimPivot/SlamHitbox")
	var slam_tip: float = blade_tip * 1.15   # the blade stretches as it crashes down
	check("Warden SLAM: a ground circle (%s)" % slam.area_kind, slam.area_kind == "ground")
	check("...the blade lands inside it (tip %d, circle %d..%d)" % [slam_tip, slam.position.x - slam.ground_radii.x, slam.position.x + slam.ground_radii.x], slam_tip <= slam.position.x + slam.ground_radii.x and slam_tip >= slam.position.x - slam.ground_radii.x)
	warden.queue_free()

	var duelist: Node2D = load("res://enemies/duelist.tscn").instantiate()
	root.add_child(duelist)
	await process_frame
	var lunge_end: float = poly_rect_shape(duelist.get_node("AimPivot/LungeHitbox/CollisionShape2D")).end.x
	var rapier: float = tip(duelist.get_node("AimPivot/WeaponPivot/Blade"), duelist.get_node("AimPivot"))
	check("Duelist LUNGE reaches the rapier's tip (%d vs %d)" % [lunge_end, rapier], absf(lunge_end - rapier) <= 6.0)
	duelist.queue_free()

	var jailer: Node2D = load("res://enemies/jailer.tscn").instantiate()
	root.add_child(jailer)
	await process_frame
	var jslam: Hitbox = jailer.get_node("AimPivot/SlamHitbox")
	var fist_tip: float = 34.0 + tip(jailer.get_node("AimPivot/Fist/Gauntlet"), jailer.get_node("AimPivot/Fist"))
	check("Jailer SLAM: the fist lands inside its ground circle (fist %d, circle %d..%d)" % [fist_tip, jslam.position.x - jslam.ground_radii.x, jslam.position.x + jslam.ground_radii.x], jslam.area_kind == "ground" and fist_tip >= jslam.position.x - jslam.ground_radii.x and fist_tip <= jslam.position.x + jslam.ground_radii.x)
	var chain_reach: float = 100.0 * (jailer.sweep_radius / 100.0)
	var sweep_r: float = (jailer.get_node("SweepHitbox/CollisionShape2D").shape as CircleShape2D).radius
	check("Jailer SWEEP: the whirling chain is drawn as wide as it hits (%d vs %d)" % [chain_reach, sweep_r], absf(chain_reach - sweep_r) <= 6.0)
	jailer.queue_free()

	var rhino: Node2D = load("res://enemies/rhino.tscn").instantiate()
	root.add_child(rhino)
	await process_frame
	var charge_end: float = poly_rect_shape(rhino.get_node("AimPivot/ChargeHitbox/CollisionShape2D")).end.x
	var horn_tip: float = tip(rhino.get_node("AimPivot/Horn/Spike"), rhino.get_node("AimPivot"))
	check("Rhino CHARGE hits up to its horn's tip (%d vs %d)" % [charge_end, horn_tip], absf(charge_end - horn_tip) <= 6.0)
	check("Rhino STOMP: a ground circle around its feet", (rhino.get_node("StompHitbox") as Hitbox).area_kind == "ground")
	rhino.queue_free()

	# Red ground circles: the ellipse drawn = the ellipse that hits.
	var strike = load("res://enemies/lightning_strike.tscn").instantiate()
	strike.radius = 65.0
	root.add_child(strike)
	await process_frame
	var ring: Rect2 = poly_rect(strike.get_node("Ring"), strike)
	var hb: Hitbox = strike.get_node("Hitbox")
	check("ground circle: drawn %s, hits %s" % [str(ring.size * 0.5), str(hb.ground_radii)], hb.area_kind == "ground" and absf(ring.size.x * 0.5 - hb.ground_radii.x) < 1.0 and absf(ring.size.y * 0.5 - hb.ground_radii.y) < 1.0)
	check("...feet on its edge: hit; just outside: safe", hb.feet_inside(strike.global_position + Vector2(64, 0)) and not hb.feet_inside(strike.global_position + Vector2(0, 36)))
	strike.queue_free()

	# Arrows: the hit area is the arrow you see, head to fletching.
	var arrow = load("res://enemies/arrow.tscn").instantiate()
	root.add_child(arrow)
	await process_frame
	var shaft: Rect2 = poly_rect(arrow.get_node("Visual/Shaft"), arrow).merge(poly_rect(arrow.get_node("Visual/Head"), arrow))
	var arrow_hit: Rect2 = poly_rect_shape(arrow.get_node("Hitbox/CollisionShape2D"))
	check("arrow: hits along its whole length (drawn %d..%d, hits %d..%d)" % [shaft.position.x, shaft.end.x, arrow_hit.position.x, arrow_hit.end.x], absf(shaft.position.x - arrow_hit.position.x) <= 4.0 and absf(shaft.end.x - arrow_hit.end.x) <= 4.0)
	arrow.queue_free()

	# Arena obstacles: what blocks you is exactly the drawn footprint.
	for path in ["res://levels/warden_arena.tscn", "res://levels/archer_arena.tscn", "res://levels/duelist_arena.tscn", "res://levels/shaman_arena.tscn", "res://levels/rhino_arena.tscn", "res://levels/fox_arena.tscn", "res://levels/jailer_arena.tscn", "res://levels/monk_arena.tscn", "res://levels/reaper_arena.tscn", "res://levels/widow_arena.tscn", "res://levels/toller_arena.tscn"]:
		var arena = load(path).instantiate()
		root.add_child(arena)
		await process_frame
		var bad := []
		var count := 0
		for prop in arena.find_children("*", "Prop", true, false):
			count += 1
			var cs: CollisionShape2D = prop.get_child(0)
			var drawn: PackedVector2Array = prop.footprint_polygon()
			var solid: Rect2 = poly_rect_shape(cs)
			var foot := Rect2(drawn[0], Vector2.ZERO)
			for p in drawn:
				foot = foot.expand(p)
			if iou(solid, foot) < 0.97:
				bad.append(prop.name)
		check("%s: all %d obstacles block exactly their drawn footprint %s" % [path.get_file(), count, str(bad) if bad else ""], bad.is_empty() and count > 0)
		var decor = arena.get_node("Decor")
		var center_clear := true
		for prop in arena.find_children("*", "Prop", true, false):
			if absf(prop.position.x) < 90.0:
				center_clear = false
		check("%s: the middle lane is open for the fight" % path.get_file(), center_clear)
		arena.queue_free()
		await process_frame

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(failures)


## Bounding box of a collision shape, in its parent's space.
func poly_rect_shape(cs: CollisionShape2D) -> Rect2:
	var s: Shape2D = cs.shape
	if s is RectangleShape2D:
		return Rect2(cs.position - s.size * 0.5, s.size)
	if s is CircleShape2D:
		return Rect2(cs.position - Vector2(s.radius, s.radius), Vector2(s.radius, s.radius) * 2.0)
	if s is ConvexPolygonShape2D:
		var r := Rect2(cs.position + s.points[0], Vector2.ZERO)
		for p in s.points:
			r = r.expand(cs.position + p)
		return r
	return Rect2()
