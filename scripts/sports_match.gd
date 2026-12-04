extends RefCounted

const Resident = preload("res://scripts/resident.gd")
const Facilities = preload("res://scripts/facilities.gd")
const Model = preload("res://scripts/sports_art.gd")
const Art = Model.Art
const BASES := [Model.HOME,Model.FIRST,Model.SECOND,Model.THIRD]
const TENNIS_POINTS := ["Love","15","30","40","Game"]
const SERVING_SIDE := [0,0,1,0,1,0]
const SOCCER_SPOTS := [Vector3(-2.7,0,-1.38),Vector3(-1.32,0,1.43),
	Vector3(2.7,0,1.38),Vector3(1.32,0,-1.43)]

var type: String
var origin: Vector3
var players: Array[Resident]
var umpire: Resident
var root := Node3D.new()
var label: Label3D
var ball: Node3D
var previous_ball := Vector3.ZERO
var launch_point := Vector3.ZERO
var contact_point := Vector3.ZERO
var departure := -1.0
var gear: Array[Node3D] = []
var bat: Node3D
var dropped_bat := Transform3D.IDENTITY
var tongue: Node3D
var held_jersey: Node3D
var ripple: Node3D
var entries: Array[Vector3] = []
var previous_positions: Array[Vector3] = []
var setup_time := 0.0
var elapsed := 0.0
var turn := 0
var score := [0,0]
var strikeout_turn := -1
var status := ""
var expressions := {}

func _init(venue_type: String, at: Vector3, team: Array[Resident], official: Resident) -> void:
	type = venue_type
	origin = at
	players = team
	umpire = official

func begin(parent: Node) -> void:
	root.name = "SportsSession"
	root.position = origin
	parent.add_child(root)
	for member: Resident in participants():
		entries.append(member.position-origin)
		previous_positions.append(member.position-origin)
		expressions[member] = member.expression
	if type != Facilities.SWIMMING:
		for member: Resident in players:
			member.wear_scenario("Sport")
	var label_at := Vector3(0,1.82,-3.18)
	match type:
		Facilities.BASEBALL:
			if randf() < .20:
				strikeout_turn = randi_range(0,3)
			ball = Art.oval(root,Vector3.ZERO,Vector3.ONE*.15,"fff1df")
			bat = Node3D.new()
			root.add_child(bat)
			Art.disc(bat,Vector3(0,.22,0),Vector3(.087,.47,.087),"c48859")
			Art.disc(bat,Vector3(0,.36,0),Vector3(.105,.23,.105),"e1b17f")
			Art.disc(bat,Vector3(0,.012,0),Vector3(.056,.09,.056),"8a5545")
			prepare_batter()
		Facilities.SOCCER:
			ball = Model.football(root)
			previous_ball = SOCCER_SPOTS[0]+Vector3(.27,.16,0)
			for i in players.size():
				players[i].wear_jersey(Model.SHIRTS[i/2])
		Facilities.TENNIS:
			label_at = Vector3(0,2.72,-2.23)
			ball = Art.oval(root,Vector3.ZERO,Vector3.ONE*.145,"e4e77b")
			for member: Resident in players:
				var racket := Model.racket(member.arms[1])
				racket.rotation = Vector3(.32,0,1.18)
				racket.position = Vector3(.105,-.39,.065)-racket.basis*Vector3.UP*.045
				gear.append(racket)
		Facilities.SWIMMING:
			label_at = Vector3(0,1.42,-4.46)
			players[0].wear_swimsuit(true)
			gear.append(Resident.Wardrobe.build_swim_cap(players[0].head_space))
			ripple = Node3D.new()
			root.add_child(ripple)
			Model.ring(ripple,Vector3.ZERO,.37,.026,"addce2")
			ripple.hide()
		Facilities.SKATING:
			label_at = Vector3(0,1.42,-2.85)
			for mount: Node3D in players[0].shoe_mounts:
				var skate := Node3D.new()
				skate.name = "RentalSkate"
				mount.get_parent().add_child(skate)
				skate.transform = mount.transform
				Model.Shoes.build(skate,Model.Shoes.SKATES)
				gear.append(skate)
				mount.hide()
	label = Model.caption(root,label_at)
	set_status("Getting ready")
	if ball != null:
		ball.hide()

func participants() -> Array[Resident]:
	var members := players.duplicate()
	if umpire != null:
		members.append(umpire)
	return members

func set_status(line: String) -> void:
	if status != line:
		status = line
		label.text = line

func place(member: Resident, at: Vector3, look: Vector3, delta: float) -> void:
	var moved := (origin+at-member.position).length_squared() > .00015
	member.position = origin+at
	member.velocity = Vector3.ZERO
	member.visual.rotation.x = 0.0
	member.visual.rotation.z = 0.0
	if look.length_squared() > .001:
		var facing := atan2(look.x,look.z)
		member.visual.rotation.y = lerp_angle(member.visual.rotation.y,facing,minf(delta*15.0,1.0))
	member.animate_walk(moved,delta)
	for limb: Node3D in member.arms+member.legs:
		limb.rotation.z = 0.0

func tick(delta: float) -> bool:
	if departure >= 0.0:
		departure += delta
		var walk := smoothstep(.15,1.70,departure)
		var group := participants()
		for i in group.size():
			var destination := entries[i]
			var at := previous_positions[i].lerp(destination,walk)
			place(group[i],at,destination-previous_positions[i],delta)
		return departure >= 1.76
	if setup_time < 2.5:
		setup_time += delta
		var progress := smoothstep(0.0,1.0,setup_time/2.5)
		for i in players.size():
			var target := starting_position(i)
			var at := entries[i].lerp(target,progress)
			if type == Facilities.SWIMMING:
				at = entries[i].lerp(Vector3(0,0,4.53),smoothstep(0.0,.65,progress))
				at = at.lerp(Model.BLOCK,smoothstep(.64,1.0,progress))
			place(players[i],at,-at,delta)
		if umpire != null:
			var chair := Model.UMPIRE
			var approach := Vector3(.53,0,chair.z-.12)
			var at: Vector3 = entries.back().lerp(approach,smoothstep(0.0,.72,progress))
			at = at.lerp(chair,smoothstep(.72,1.0,progress))
			place(umpire,at,Vector3.BACK,delta)
		if setup_time >= 2.5 and ball != null:
			ball.show()
			for i in players.size():
				previous_positions[i] = players[i].position-origin
		return false
	elapsed += delta
	var complete := false
	match type:
		Facilities.BASEBALL: complete = baseball(delta)
		Facilities.SOCCER: complete = soccer(delta)
		Facilities.TENNIS: complete = tennis(delta)
		Facilities.SWIMMING: complete = swim(delta)
		Facilities.SKATING: return skate(delta)
	if complete:
		departure = 0.0
		if is_instance_valid(ball): ball.hide()
		var group := participants()
		for i in group.size(): previous_positions[i] = group[i].position-origin
	return false

func starting_position(i: int) -> Vector3:
	match type:
		Facilities.BASEBALL: return baseball_spot(i)
		Facilities.SOCCER: return SOCCER_SPOTS[i]
		Facilities.TENNIS: return tennis_spot(i)
		Facilities.SWIMMING: return Model.BLOCK
		Facilities.SKATING: return Vector3(0,0,Model.SKATING_RADII.y)
	return Vector3.ZERO

func baseball_spot(i: int) -> Vector3:
	var role := posmod(i-turn,4)
	return [Model.HOME+Vector3(-.56,0,0),Model.HOME+Vector3(0,0,.79),
		Model.MOUND,Vector3(2.52 if turn%2 == 0 else -2.52,0,-2.18)][role]

func prepare_batter() -> void:
	var batter := players[turn]
	var catcher := players[(turn+1)%4]
	bat.reparent(batter.arms[1])
	bat.rotation = Vector3(-.36,0,-.29)
	bat.position = Vector3(.105,-.39,.065)-bat.basis*Vector3.UP*.018
	bat.show()
	if tongue != null:
		gear.erase(tongue)
		tongue.free()
	tongue = Model.tongue(catcher)
	tongue.hide()
	gear.append(tongue)

func baseball(delta: float) -> bool:
	const CHANGE := 1.55
	const PITCH_TIME := 1.23
	const CONTACT := 4*PITCH_TIME
	var batter := players[turn]
	var catcher := players[(turn+1)%4]
	var pitcher := players[(turn+2)%4]
	var fielder := players[(turn+3)%4]
	var out := turn == strikeout_turn
	var run_time := 0.85 if out else 4.45
	var warmup := 0.0 if turn == 0 else CHANGE
	if elapsed < warmup:
		for i in players.size():
			var end := baseball_spot(i)
			place(players[i],previous_positions[i].lerp(end,smoothstep(0.0,warmup,elapsed)),Model.MOUND-end,delta)
		ball.hide()
		set_status("Next batter · "+batter.resident_name)
		return false
	var t := elapsed-warmup
	var running := t >= (3*PITCH_TIME+.89)
	var since_hit := t-(3*PITCH_TIME+.89)
	var angle := maxf(0.0,since_hit)
	ball.show()
	for i in players.size():
		var at := baseball_spot(i)
		if running and not out and players[i] == batter:
			at = base_running(angle)
		elif running and not out and players[i] == fielder:
			var chase := Vector3(at.x*.53,0,at.z-.61)
			at = at.lerp(chase,smoothstep(0.0,1.25,angle))
		var toward := Model.HOME-at if players[i] in [pitcher,fielder] else Model.MOUND-at
		if players[i] == batter and running and not out:
			toward = base_running(angle+.10)-base_running(maxf(0.0,angle-.10))
		place(players[i],at,toward,delta)
	var pitch_index := mini(int(t/PITCH_TIME),3)
	var beat := fposmod(t,PITCH_TIME) if pitch_index < 3 else t-3*PITCH_TIME
	var pitch_progress := clampf((beat-.49)/.40,0.0,1.0)
	var receiving := Model.HOME+Vector3(.04,.69,.61)
	if pitch_index == 1:
		receiving += Vector3(.39,.32,0)
	if pitch_index == 3 and not out:
		receiving = Model.HOME+Vector3(.04,.79,.02)

	catcher.visual.position.y = -.19
	catcher.body.rotation.x = .25
	for leg: Node3D in catcher.legs:
		leg.rotation.x = -1.04
	catcher.arms[0].rotation = Vector3(-.85,0,-.21)
	catcher.arms[1].rotation = Vector3(-.46-.35*sin(beat*14.0),0,.18)
	tongue.visible = not running and beat < .51
	catcher.head_joint.rotation.x = .19 if tongue.visible else -.07
	var throwing := sin(clampf(beat/.72,0.0,1.0)*PI)
	pitcher.arms[1].rotation.x = -2.8*throwing
	pitcher.body.rotation.z = -.24*throwing
	var swing := pitch_index != 1 and beat >= .69 and beat <= .99
	var swing_arc := smoothstep(.68,.89,beat)*(1.0-smoothstep(.90,1.15,beat)) if pitch_index != 1 else 0.0
	batter.arms[1].rotation = Vector3(-.73-.87*swing_arc,-.31+1.42*swing_arc,-.48)
	batter.arms[0].rotation.x = -.75 if swing else -.30
	var pitcher_palm := pitcher.arms[1].to_global(Vector3(.105,-.39,.065))-origin
	if beat <= .49: launch_point = pitcher_palm
	var release := launch_point if beat > .49 else pitcher_palm
	if pitch_index == 3 and not out:
		if not running or angle < .070: contact_point = bat.to_global(Vector3.UP*.36)-origin
		receiving = contact_point
	else:
		catcher.pose_reaching_paw(catcher.arms[0],origin+receiving,smoothstep(.51,.80,beat),2.2)
		receiving = catcher.arms[0].to_global(Vector3(-.105,-.39,.065))-origin
	if running and not out and angle > .13:
		if bat.get_parent() != root:
			bat.reparent(root)
			dropped_bat = bat.transform
		var fall := smoothstep(.13,.50,angle)
		bat.position = dropped_bat.origin.lerp(Model.HOME+Vector3(-.55,.055,.16),fall)
		bat.basis = dropped_bat.basis.orthonormalized().slerp(Basis.from_euler(Vector3(.04,.26,PI/2)),fall)
	bat.show()
	if not running or out:
		ball.position = release.lerp(receiving,pitch_progress)+Vector3.UP*sin(pitch_progress*PI)*.17
		if beat > .99 and not running:
			ball.position = receiving.lerp(release,smoothstep(.99,PITCH_TIME,beat))+Vector3.UP*.36*sin(smoothstep(.99,PITCH_TIME,beat)*PI)
		var call: String = ["Strike one","Ball one","Strike two","Strike three!"][pitch_index]
		set_status(call if beat >= .89 else "%s at bat" % batter.resident_name if pitch_index == 0 else ["","0–1 count","1–1 count","1–2 count"][pitch_index])
	else:
		var hit := clampf((angle-.070)/1.63,0.0,1.0)
		var grass := baseball_spot((turn+3)%4)+Vector3(-.35,.085,-.64)
		ball.position = receiving.lerp(grass,hit)+Vector3.UP*sin(hit*PI)*2.10
		if angle < 1.06:
			set_status("Base hit!")
		elif angle < 1.53:
			set_status("Through first!")
		elif angle < 3.57:
			set_status("Rounding the bases")
		elif angle < 4.14:
			set_status("Sliding home!")
		else:
			set_status("Safe at home!")
		var slide := smoothstep(3.53,3.78,angle)*(1.0-smoothstep(4.10,4.40,angle))
		if slide > 0.0:
			batter.visual.position.y -= .26*slide
			batter.visual.rotation.x = -1.03*slide
			for leg: Node3D in batter.legs:
				leg.rotation.x = -1.04*slide
			for arm: Node3D in batter.arms:
				arm.rotation.x = -.93*slide
		if angle >= 4.07:
			batter.set_expression(1)
	if elapsed < warmup+CONTACT-.34+run_time:
		return false
	batter.set_expression(expressions[batter])
	for i in players.size():
		previous_positions[i] = players[i].position-origin
	turn += 1
	elapsed = 0.0
	if turn == 4:
		turn = 3
		return true
	prepare_batter()
	return false

func base_running(t: float) -> Vector3:
	var first_through := Model.FIRST+(Model.FIRST-Model.HOME).normalized()*.51
	var slide_start := Model.THIRD.lerp(Model.HOME,.72)
	var times := [0.0,1.06,1.23,2.26,3.17,3.78,4.14]
	var points := [Model.HOME+Vector3(-.56,0,0),Model.FIRST,first_through,
		Model.SECOND,Model.THIRD,slide_start,Model.HOME+Vector3(0,0,.05)]
	for i in range(1,times.size()):
		if t <= times[i]:
			return points[i-1].lerp(points[i],inverse_lerp(times[i-1],times[i],t))
	return points.back()

func soccer(delta: float) -> bool:
	const KICK := .55
	const ARRIVAL := 1.16
	var team := turn/6
	var play := turn%6
	var attacker := team*2+play%2
	var partner := team*2+1-play%2
	var side := 1.0 if team == 0 else -1.0
	var shot := play == 5
	var goal := Vector3(side*4.57,.39,.14*side)
	var kicks_from: Vector3 = SOCCER_SPOTS[attacker]+Vector3(.59*side,0,0)
	if shot:
		kicks_from = Vector3(side*1.74,0,.56*side)
	var kicks_to: Vector3 = goal if shot else SOCCER_SPOTS[partner]+Vector3(.20*side,.16,0)
	var celebrating := shot and elapsed > ARRIVAL
	var before_kick := smoothstep(0.0,KICK,elapsed)
	for i in players.size():
		var spot: Vector3 = SOCCER_SPOTS[i]
		var at := previous_positions[i].lerp(spot,smoothstep(0.0,.64,elapsed))
		if i == attacker:
			at = previous_positions[i].lerp(kicks_from,before_kick)
			if celebrating:
				at = at.lerp(Vector3(side*.16,0,.10),smoothstep(1.44,3.32,elapsed))
		else:
			var support := 0.0 if i == partner else .43
			at += Vector3(side*support*sin(clampf(elapsed/1.4,0.0,1.0)*PI),0,0)
		var look := kicks_to-at if i == attacker else kicks_from-at
		if celebrating and i == attacker:
			look = Vector3(-side,0,0)
		place(players[i],at,look,delta)
	var scorer := players[attacker]
	var kick := sin(clampf((elapsed-.41)/.38,0.0,1.0)*PI)
	scorer.legs[1].rotation.x = -1.36*kick
	scorer.body.rotation.x = -.28*kick
	var toe := scorer.legs[1].to_global(Vector3(0,-.23,.12))-origin
	if elapsed <= KICK or launch_point.is_zero_approx():
		launch_point = toe+scorer.visual.global_basis.z*.10
	var launch := launch_point
	var progress := clampf(inverse_lerp(KICK,ARRIVAL,elapsed),0.0,1.0)
	ball.position = previous_ball.lerp(launch,before_kick) if elapsed < KICK else launch.lerp(kicks_to,progress)
	ball.position.y += sin(progress*PI)*(.43 if shot else .10)
	ball.rotation.z -= delta*13.0
	if celebrating:
		if held_jersey == null:
			score[team] += 1
			held_jersey = Model.jersey(root,scorer.position-origin,Model.SHIRTS[team])
		var pull := smoothstep(ARRIVAL,1.56,elapsed)
		scorer.clothing_mesh.visible = pull < .62
		scorer.set_expression(9)
		scorer.arms[1].rotation = Vector3(lerpf(-.56,-2.54,pull),0,-.39-.23*sin(elapsed*17.0))
		scorer.arms[0].rotation = Vector3(-1.92+.25*sin(elapsed*15.0),0,.30)
		scorer.visual.position.y += .15*absf(sin(elapsed*11.0))
		held_jersey.visible = not scorer.clothing_mesh.visible
		held_jersey.position = scorer.arms[1].to_global(Vector3(.06,-.40,.06))-origin
		held_jersey.rotation = Vector3(.22*sin(elapsed*13.0),scorer.visual.rotation.y,.42*sin(elapsed*17.0))
		set_status("GOAL!  %d–%d" % score)
	else:
		set_status(("%s shoots" if shot else "%s passes") % scorer.resident_name+"  ·  %d–%d" % score)
	if elapsed < (3.47 if shot else 1.27):
		return false
	if held_jersey != null:
		held_jersey.free()
		held_jersey = null
		scorer.clothing_mesh.show()
		scorer.set_expression(expressions[scorer])
	for i in players.size():
		previous_positions[i] = players[i].position-origin
	previous_ball = Vector3(0,.16,0) if shot else ball.position
	turn += 1
	elapsed = 0.0
	return turn == 12

func tennis_spot(i: int) -> Vector3:
	var side := -1.0 if i%2 == 0 else 1.0
	var lane := 0.0 if players.size() == 2 else (-.89 if i < 2 else .89)
	return Vector3(side*2.67,0,lane)

func tennis(delta: float) -> bool:
	const CONTACT := .38
	const LANDING := 1.03
	var doubles := players.size() == 4
	var point := turn/5
	var shot := turn%5
	var striker_side: int = (SERVING_SIDE[point]+shot)%2
	var striker := striker_side+2*((turn/2)%2) if doubles else striker_side
	var receiver := (1-striker%2)+2*(((turn+1)/2)%2) if doubles else 1-striker
	var side := 1.0 if striker%2 == 0 else -1.0
	var ends_point := shot == 4
	var dive := ends_point and point in [0,3]
	var wide := -1.0 if receiver < 2 else 1.0
	var from := tennis_spot(striker)+Vector3(side*.30,.97,0)
	var target := tennis_spot(receiver)+Vector3(-side*.25,.08,wide*.82 if dive else 0.0)
	var reception := smoothstep(.48,.96,elapsed)
	for i in players.size():
		var at := tennis_spot(i)
		if i == receiver:
			at.z += reception*wide*(.76 if dive else .14)
		elif i == striker:
			at.x += side*.12*sin(clampf(elapsed/.95,0.0,1.0)*PI)
		place(players[i],at,Vector3(-at.x,0,0),delta)
	var hitter := players[striker]
	var reach := sin(clampf((elapsed-.15)/.64,0.0,1.0)*PI)
	hitter.arms[1].rotation = Vector3(-1.22*reach,.78*reach,-.88*reach)
	hitter.body.rotation.z = -.23*reach
	if dive:
		var lunging := smoothstep(.63,.99,elapsed)*(1.0-smoothstep(1.18,1.58,elapsed))
		var diver := players[receiver]
		diver.visual.rotation.z = -wide*side*1.24*lunging
		diver.visual.position.y += .21*sin(lunging*PI)-.16*lunging
		diver.arms[1].rotation = Vector3(-1.2*lunging,0,-.96*lunging)
		diver.arms[0].rotation.x = -.88*lunging
	if elapsed <= CONTACT or contact_point.is_zero_approx():
		contact_point = gear[striker].to_global(Vector3.UP*.38)-origin
	from = contact_point
	var flight := clampf(inverse_lerp(CONTACT,LANDING,elapsed),0.0,1.0)
	ball.position = from.lerp(target,flight)+Vector3.UP*sin(flight*PI)*.97
	if elapsed < CONTACT:
		ball.position.y += (.26 if shot == 0 else .10)*sin(clampf(elapsed/CONTACT,0.0,1.0)*PI)
	elif elapsed > LANDING:
		ball.position.y += .34*sin(clampf((elapsed-LANDING)/.32,0.0,1.0)*PI)
	var calling := ends_point and elapsed >= LANDING
	var result: Array = score.duplicate()
	if calling:
		result[striker%2] += 1
		set_status(("Umpire calls: " if umpire != null else "")+"%s–%s" % [TENNIS_POINTS[result[0]],TENNIS_POINTS[result[1]]])
	else:
		set_status("Serve" if shot == 0 else "Diving return!" if dive and elapsed >= .65 else "Rally")
	if umpire != null:
		place(umpire,Model.UMPIRE,Vector3.BACK,delta)
		umpire.visual.position.y = -.08
		umpire.head_joint.rotation.y = lerpf(side*.47,-side*.47,flight)
		for leg: Node3D in umpire.legs:
			leg.rotation.x = -1.20
		umpire.arms[1].rotation = Vector3(-.91 if calling else -.31,0,-.32 if calling else 0.0)
	if elapsed < (1.69 if ends_point else 1.08):
		return false
	score = result
	elapsed = 0.0
	turn += 1
	return turn == SERVING_SIDE.size()*5

func swim(delta: float) -> bool:
	const START := 1.17
	const LENGTH_TIME := 2.82
	const FINISH := START+6*LENGTH_TIME
	var member := players[0]
	if elapsed < START:
		var leap := smoothstep(.43,START,elapsed)
		var at := Model.BLOCK.lerp(Vector3(0,0,Model.POOL_TURN),leap)
		var jump := sin(leap*PI)
		place(member,at,Vector3.FORWARD,delta)
		member.visual.position.y += jump*.54
		member.visual.rotation.x = .34*(1.0-leap)+1.06*leap
		for arm: Node3D in member.arms:
			arm.rotation.x = -1.93*leap-.42
		set_status("On the block" if leap == 0.0 else "Dive!")
		return false
	if elapsed >= FINISH:
		var exit := smoothstep(0.0,.94,elapsed-FINISH)
		var at := Vector3(0,0,Model.POOL_TURN).lerp(Model.BLOCK,exit)
		place(member,at,Vector3.BACK,delta)
		member.visual.rotation.x = -.99*(1.0-exit)
		member.visual.position.y += .18*sin(exit*PI)
		ripple.hide()
		set_status("3 laps complete!")
		return elapsed >= FINISH+1.40
	var swimming := elapsed-START
	var length := int(swimming/LENGTH_TIME)
	var stroke_time := fposmod(swimming,LENGTH_TIME)
	var progress := stroke_time/LENGTH_TIME
	var side := 1.0 if length%2 == 0 else -1.0
	var backstroke := length in [1,3,4]
	var lap := length/2+1
	var z := side*lerpf(Model.POOL_TURN,-Model.POOL_TURN,smoothstep(-.10,1.10,progress))
	var stroke := stroke_time*TAU*1.41
	place(member,Vector3(0,0,z),Vector3(0,0,side if backstroke else -side),delta)
	member.visual.rotation.x = (-1.42 if backstroke else 1.33)+.10*sin(stroke)
	member.visual.rotation.z = .12*sin(stroke) if backstroke else 0.0
	member.visual.position.y = .015+.048*sin(stroke)
	member.body.rotation.x = 0.0
	member.head_joint.rotation.x = .06 if backstroke else -.18+.14*sin(stroke)
	for i in 2:
		var hand_side := -1.0 if i == 0 else 1.0
		member.arms[i].rotation.x = (-1.43+1.61*sin(stroke+i*PI)) if backstroke else -1.44-.51*cos(stroke)
		member.arms[i].rotation.z = hand_side*(.16+.63*(1.0-cos(stroke))*.5) if not backstroke else hand_side*.12
		member.legs[i].rotation.x = .21*sin(stroke*1.7+i*PI) if backstroke else -.38*(1.0-cos(stroke))
		member.legs[i].rotation.z = hand_side*.46*maxf(0.0,sin(stroke)) if not backstroke else 0.0
	ripple.position = Vector3(0,Model.WATER+.01,z+side*.19)
	ripple.scale = Vector3.ONE*(1.0+.16*sin(stroke))
	ripple.show()
	set_status("Lap %d/3 · %s" % [lap,"Backstroke" if backstroke else "Breaststroke"])
	return false

func skate(delta: float) -> bool:
	const LAP_TIME := 7.0
	const LAP_COUNT := 2
	var member := players[0]
	if elapsed >= LAP_TIME*LAP_COUNT:
		var exit := smoothstep(0.0,1.0,elapsed-LAP_TIME*LAP_COUNT)
		place(member,starting_position(0).lerp(entries[0],exit),Vector3.BACK,delta)
		set_status("2 laps complete!")
		return exit >= 1.0
	var angle := PI*.5+elapsed/LAP_TIME*TAU
	var radii := Model.SKATING_RADII
	var at := Vector3(cos(angle)*radii.x,0,sin(angle)*radii.y)
	var tangent := Vector3(-sin(angle)*radii.x,0,cos(angle)*radii.y)
	place(member,at,tangent,delta)
	var push := sin(elapsed*TAU*1.2)
	member.visual.rotation.z = -.10+push*.095
	member.visual.position.y = .055+.024*absf(push)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var extension := maxf(0.0,push*side)
		member.legs[i].rotation.x = .27*extension
		member.legs[i].rotation.z = side*.30*extension
		member.arms[i].rotation.x = -.38*push*side
		member.arms[i].rotation.z = side*.32
	set_status("Skating · Lap %d/%d" % [floori(elapsed/LAP_TIME)+1,LAP_COUNT])
	return false

func close() -> void:
	for member: Resident in expressions:
		member.clothing_mesh.show()
		member.wear_jersey("")
		member.wear_scenario("")
		if type == Facilities.SWIMMING:
			member.wear_swimsuit(false)
		if type == Facilities.SKATING:
			for mount: Node3D in member.shoe_mounts:
				mount.visible = not member.wearing_swimsuit
		member.set_expression(expressions[member])
		member.visual.position = Vector3.ZERO
		member.visual.rotation.x = 0.0
		member.visual.rotation.z = 0.0
		member.animate_walk(false,0.0)
		for arm: Node3D in member.arms:
			arm.basis = Basis.IDENTITY
		for leg: Node3D in member.legs:
			leg.rotation.z = 0.0
	for prop: Node3D in gear:
		if is_instance_valid(prop):
			prop.free()
	if is_instance_valid(bat):
		bat.free()
	root.free()
