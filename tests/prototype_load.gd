extends SceneTree

const Town = preload("res://scripts/town.gd")
const MAIN = preload("res://scenes/town.tscn")
const SAMPLE_SECONDS := 5.0

var town: Town
var lanes: Array[Vector2i] = []
var failures := 0
var save_prefix := "user://prototype-load-%d" % OS.get_process_id()

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("The load fixture needs a rendered window.")
		quit(1)
		return
	town = MAIN.instantiate()
	town.editor.path = save_prefix+".plots"
	town.home.path = save_prefix+".home"
	town.wardrobe_save_path = save_prefix+".wardrobe"
	root.add_child(town)
	var editor := town.editor
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(-18,8)))
	editor.extend_road(editor.center(Vector2i(9,8)))
	editor.commit()
	var house := editor.structure_template(Vector2i(-15,1),Town.Facilities.HOME)
	if not town.home.facility_ready(house):
		printerr("The load fixture needs a reachable furnished house.")
		quit(1)
		return
	editor.tool = "Table"
	editor.aim(editor.center(Vector2i(-13,2)))
	editor.commit()
	for index in range(3,12):
		var label := "Visitor %d" % (index+1)
		var member := town._spawn_resident("fixture-"+str(index),label,["ecc38e","c49267","f1d29e"][index%3],
			Vector2i(index%Town.Resident.CLOTHES.size(),0),false,Vector3.ZERO)
		town.home.register_resident(member)
		town.hud.add_resident(member,index)
	for index in 12:
		var lane := Vector2i(-10+index%4,2-index/4*3)
		lanes.append(lane)
		town.residents[index].position = editor.center(lane)
	town.home.next_decision = INF
	town.town_focus = editor.center(Vector2i(-7,0))
	town.zoom = 19.0
	town.set_view(Town.View.TOWN)
	await measure("Overhead")
	town.select_index(0)
	town.set_view(Town.View.PLAY)
	town.yaw = 0.0
	town.pitch = .30
	await measure("Third person")
	for suffix in [".home",".plots",".wardrobe"]:
		DirAccess.remove_absolute(save_prefix+suffix)
	quit(int(failures > 0))

func measure(view_name: String) -> void:
	var samples: Array[float] = []
	var commit_ms := 0.0
	var peak_visible_moving := 0
	var first := Time.get_ticks_usec()
	var previous := first
	var initial_positions: Array[Vector3] = []
	for member in town.residents:
		initial_positions.append(member.position)
	while (previous-first) < (SAMPLE_SECONDS+1.0)*1000000:
		var now := Time.get_ticks_usec()
		var elapsed := (now-first)/1000000.0
		var visible_moving := 0
		for index in 12:
			var member := town.residents[index]
			var routine = town.home.routines[member]
			var lane := lanes[index]
			if member.position.distance_to(initial_positions[index]) > .005 and town.camera.is_position_in_frustum(member.position+Vector3.UP*.7):
				visible_moving += 1
			initial_positions[index] = member.position
			if routine.waypoints.is_empty():
				var near_end := member.position.distance_to(town.editor.center(lane)) < 1.0
				var destination := lane+Vector2i(5,0) if near_end else lane
				routine.queue.assign(["Play"])
				routine.route_to(town.editor.center(destination),"Walking through the load fixture")
		if elapsed > 1.0:
			samples.append((now-previous)/1000.0)
			peak_visible_moving = maxi(peak_visible_moving,visible_moving)
		if elapsed >= 3.0 and commit_ms == 0.0:
			var start := Time.get_ticks_usec()
			var tile := Vector2i(-14 if view_name == "Overhead" else -12,3)
			town.editor.tool = Town.Facilities.FERN
			town.editor.aim(town.editor.center(tile))
			town.editor.commit()
			commit_ms = maxf(.001,(Time.get_ticks_usec()-start)/1000.0)
			if town.editor.pieces.get(Vector4i(0,tile.x,tile.y,1),[""])[0] != Town.Facilities.FERN:
				failures += 1
				printerr("FAIL furnishing edit did not commit in ",view_name)
		previous = now
		await process_frame
	if peak_visible_moving < 12:
		failures += 1
		printerr("FAIL the fixture did not show twelve moving residents at once in ",view_name)
	var total_ms := 0.0
	for sample: float in samples:
		total_ms += sample
	samples.sort()
	print("%s · %.1f fps average · %.1f ms p95 · %.1f ms worst frame · %.1f ms edit · %d/%d visible moving at once"
		% [view_name,1000.0*samples.size()/total_ms,samples[ceili(samples.size()*.95)-1],samples[-1],
			commit_ms,peak_visible_moving,town.residents.size()])
