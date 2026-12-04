extends RefCounted
## The bench claim stays with its maker while they visit the other fixtures.
const F = preload("res://scripts/facilities.gd")
const Slime = preload("res://scripts/slime_art.gd")
enum Stage { SUPPLIES, GLUE, STOCK, MAKE, STORE, WASH, FINISHED }
const STATIONS := [F.SUPPLY_SHELF,F.GLUE_PUMP,F.SLIME_BENCH,"",F.FINISHED_SHELF,F.SLIME_SINK]
const ACTIONS := ["Gathering mixing supplies","Filling a glue bottle","Stocking the workbench","","Shelving the finished slime","Washing the tools"]
var stage := Stage.SUPPLIES
var target := {}
var elapsed := 0.0
var bottles: Array[Node3D] = []
var parcel: Node3D
var dirty_tool: Node3D
var water: Node3D
var stocked := false
var stored := false
var washed := false
var base: String = ["Clear","PVA"].pick_random()

func empty_bench(session) -> void:
	for tool: String in Slime.TOOLS:
		var bottle := session.get_parent().get_node_or_null(NodePath(tool)) as Node3D
		if bottle != null:
			bottle.hide()
			bottles.append(bottle)
	session.spatula.hide()

func clear_props() -> void:
	for i in bottles.size():
		if is_instance_valid(bottles[i]):
			bottles[i].position = Slime.JARS[i]
			bottles[i].show()
	for prop in [parcel,water,dirty_tool]:
		if is_instance_valid(prop): prop.queue_free()
	parcel = null
	water = null
	dirty_tool = null

func tick(r,delta: float) -> bool:
	var session = r.slime_session
	if stage == Stage.MAKE:
		if session.step != session.Step.DONE: return false
		stage = Stage.STORE
		session.jelly.hide()
		dirty_tool = session.spatula
		dirty_tool.reparent(r.resident.visual)
		dirty_tool.position = Vector3(-.20,.57,.41)
		dirty_tool.rotation = Vector3(.7,0,-.29)
		dirty_tool.show()
		if session.has_node("Seal"): session.get_node("Seal").hide()
		parcel = Slime.bucket(r.resident.visual,Vector3(0,.53,.43),session.recipe)
		session.light_prop(parcel)
	if stage == Stage.FINISHED: return false
	var room = r.home.graph.structure_rooms.get(r.visit_id)
	if room == null:
		r.finish(false)
		return true
	var editor = r.home.editor
	if target.is_empty():
		var options: Array = [r.slot] if stage == Stage.STOCK else room.service_slots.get(STATIONS[stage],[])
		var busy := false
		for spot: Dictionary in options:
			if stage != Stage.STOCK and r.home.routines.values().any(func(other):
				return other != r and other.slime_shift != null and other.slime_shift.target.get("key") == spot.key):
				busy = true
				continue
			var at: Vector3 = editor.center(spot.at)
			if r.resident.position.distance_to(at) < .09 or r.route_to(at,ACTIONS[stage]):
				target = spot
				break
		if target.is_empty():
			if busy:
				r.message = "Waiting for the "+str(STATIONS[stage]).to_lower()
				r.resident.walk(Vector3.ZERO,delta)
				return true
			if stage == Stage.STOCK:
				r.finish(false)
			else:
				advance()
			return true
	r.message = ACTIONS[stage]
	if not editor.nodes.has(target.key) or editor.pieces.get(target.key,[""])[0] != STATIONS[stage]:
		target = {}
		elapsed = 0.0
		if is_instance_valid(water): water.queue_free()
		water = null
		r.waypoints.clear()
		return true
	if r.walk_route(delta):
		if is_instance_valid(parcel) and is_instance_valid(r.slime_session):
			for arm in r.resident.arms: r.resident.pose_reaching_paw(arm,parcel.global_position,.8)
		return true
	var fixture: Node3D = editor.nodes[target.key]
	var toward: Vector3 = editor.center(target.face)-r.resident.position
	r.resident.walk(Vector3.ZERO,delta)
	r.resident.visual.rotation.y = atan2(toward.x,toward.z)
	elapsed += delta
	var y := .77 if stage == Stage.GLUE else .65
	var point := fixture.to_global(Vector3(.05*sin(elapsed*9),y+.025*cos(elapsed*10),.19))
	if stage == Stage.WASH and is_instance_valid(dirty_tool):
		dirty_tool.global_position = point + fixture.global_basis*Vector3(0,0,-.15)
		dirty_tool.rotation.x = .7+.28*sin(elapsed*9)
		point = dirty_tool.global_position
	for arm in r.resident.arms: r.resident.pose_reaching_paw(arm,point,.88,1.9)
	if stage == Stage.SUPPLIES and elapsed > .45 and not is_instance_valid(parcel):
		parcel = Slime.group(r.resident.visual,"SupplyTray",Vector3(0,.54,.44))
		Slime.Art.clay_block(parcel,Vector3.ZERO,Vector3(.27,.035,.16),"dcc29d")
		for i in 2:
			Slime.Art.disc(parcel,Vector3((i-.5)*.12,.05,0),Vector3(.075,.05,.075),Slime.SWATCHES[i])
		session.light_prop(parcel)
	if stage in [Stage.GLUE,Stage.WASH] and not is_instance_valid(water):
		var x := (-.18 if base == "Clear" else .18) if stage == Stage.GLUE else 0.0
		var at := Vector3(x,.67,.13) if stage == Stage.GLUE else Vector3(0,.71,.022)
		water = Slime.Art.oval(fixture,at,Vector3(.014,.18,.014),"f3f1d9" if stage == Stage.GLUE else "9dd7e7")
		if stage == Stage.GLUE:
			Slime.Art.disc(water,Vector3(0,-.33,0),Vector3(3,.22,3),"d4ded3")
		session.light_prop(water)
	if stage == Stage.STOCK:
		for i in bottles.size():
			var t := smoothstep(i*.16,.55+i*.16,elapsed)
			var bottle := bottles[i]
			bottle.visible = t > 0.0
			bottle.position = Vector3(0,.73,.32).lerp(Slime.JARS[i],t)+Vector3.UP*sin(PI*t)*.09
	if elapsed < (2.0 if stage == Stage.WASH else 1.1): return true
	match stage:
		Stage.GLUE:
			if is_instance_valid(parcel):
				Slime.Art.disc(parcel,Vector3(.02,.10,.045),Vector3(.066,.075,.066),"d8e5dc" if base == "Clear" else "faf0e2")
				session.light_prop(parcel)
		Stage.STOCK:
			session.spatula.show()
			stocked = true
			if is_instance_valid(parcel):
				parcel.reparent(session)
				parcel.position = Vector3(-.28,.68,.03)
		Stage.STORE:
			r.home.leisure.slimes.collect(r.resident,session.recipe,target.key)
			stored = true
			if is_instance_valid(parcel): parcel.queue_free()
			parcel = null
		Stage.WASH:
			washed = true
	advance()
	return true

func advance() -> void:
	if is_instance_valid(water): water.queue_free()
	water = null
	target = {}
	elapsed = 0.0
	stage += 1
