extends SceneTree

const Town = preload("res://scripts/town.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func run() -> void:
	var town := Town.new()
	var path := "user://sleep-test-%d" % OS.get_process_id()
	town.editor.path = path+".plots"
	town.home.path = path+".home"
	town.wardrobe_save_path = path+".wardrobe"
	root.add_child(town)
	var editor := town.editor
	var home := town.home
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(1,8)))
	editor.extend_road(editor.center(Vector2i(13,8)))
	editor.commit()
	editor.home_template(Vector2i(1,1))
	var layout: Dictionary = editor.pieces.duplicate()
	var room = home.graph.rooms[0]
	var first_id: String = room.beds.keys()[0]
	var first_key: Vector4i = room.bed_locations[first_id]
	var second_key := first_key + Vector4i(0,1,0,0)
	var second_id: String = editor.new_piece_id()
	layout.erase(Vector4i(0,first_key.y,first_key.z+2,1))
	layout[Vector4i(0,first_key.y+3,first_key.z+2,1)] = [Town.Facilities.BATHTUBS[0],0]
	layout[second_key] = [Town.Facilities.BED_VARIANTS[3],0,second_id]
	editor.apply(layout)
	var first = town.residents[0]
	var second = town.residents[1]
	var first_routine = home.routines[first]
	var second_routine = home.routines[second]
	if not home.assign_bed(first,first_id) or not home.assign_bed(second,second_id):
		printerr("FAIL both neighboring beds can be assigned")
		quit(1)
		return
	town.set_view(Town.View.TOWN)
	for routine in [first_routine,second_routine]:
		routine.cancel("Eat")
		routine.cancel("Sleep")
		routine.resident.position = editor.center(routine.residence_room().beds[routine.bed_id].at)
	first_routine.request("Sleep")
	for frame in 60:
		await physics_frame
		if first_routine.message == "Sleeping in bed":
			break
	check(first_routine.message == "Sleeping in bed" and first.sleeping_paw == null,"a solo nap leaves both paws at rest")
	second_routine.request("Sleep")
	for frame in 90:
		await physics_frame
		if first.sleeping_paw != null:
			break
	check(first.sleeping_paw == first.arms[1] and second.sleeping_paw == second.arms[0],"napping neighbors reach with their inside paws")
	if first.sleeping_paw != null and second.sleeping_paw != null:
		var left: Vector3 = first.sleeping_paw.to_global(Vector3(.105,-.39,.065))
		var right: Vector3 = second.sleeping_paw.to_global(Vector3(-.105,-.39,.065))
		check(left.distance_to(right) < .045 and left.y > right.y
			and right.y > second.sleeping_paw.global_position.y,"the raised paws overlap, with one resting over the other")
	check(first.sleeping_heart != null and first.sleeping_heart.visible
		and second.sleeping_heart == null,"one heart marks the joined paws")
	first_routine.cancel("Sleep")
	await physics_frame
	await physics_frame
	check(first.sleeping_paw == null and second.sleeping_paw == null and second_routine.message == "Sleeping in bed","waking releases both paws")
	check(first.sleeping_heart != null and not first.sleeping_heart.visible,"the heart disappears when the paws separate")
	second_routine.cancel("Sleep")
	home.game_time = home.DAY
	for frame in 120:
		await physics_frame
		if first.sleeping_paw != null:
			break
	check(first_routine.night_arrived and second_routine.night_arrived
		and first.sleeping_paw != null and second.sleeping_paw != null,"overnight sleepers hold paws too")
	layout.erase(second_key)
	layout[second_key+Vector4i(0,1,0,0)] = [Town.Facilities.BED_VARIANTS[3],0,second_id]
	editor.apply(layout)
	for routine in [first_routine,second_routine]:
		routine.resident.position = editor.center(routine.residence_room().beds[routine.bed_id].at)
	for frame in 150:
		await physics_frame
		if first_routine.night_arrived and second_routine.night_arrived:
			break
	check(first_routine.message == "Sleeping in bed" and second_routine.message == "Sleeping in bed"
		and first.sleeping_paw == null and second.sleeping_paw == null,"a tile between beds keeps the paws apart")
	for suffix in [".plots",".home",".wardrobe"]:
		DirAccess.remove_absolute(path+suffix)
	print("Sleep test failures ",failures)
	quit(failures)
