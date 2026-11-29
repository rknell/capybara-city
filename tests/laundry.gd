extends SceneTree

const Town = preload("res://scripts/town.gd")
const Editor = preload("res://scripts/plot_editor.gd")
const Facilities = Town.Facilities
const Routine = preload("res://scripts/home_routine.gd")
const WASHER := Vector2i(2,1)
const DRYER := Vector2i(5,2)
const WARDROBE := Vector2i(6,4)

var prefix := "user://laundry-%d" % OS.get_process_id()
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(result: bool, description: String) -> void:
	if not result:
		failures += 1
		printerr("FAIL ",description)

func open_town() -> Town:
	var town := Town.new()
	town.editor.path = prefix+".plots"
	town.home.path = prefix+".home"
	town.wardrobe_save_path = prefix+".wardrobe"
	root.add_child(town)
	town.home.next_decision = INF
	return town

func place(editor: Editor, item: String, cell: Vector2i, turns: int) -> void:
	editor.tool = item
	editor.turns = turns
	editor.aim(Editor.center(cell))
	check(editor.target == Vector4i(0,cell.x,cell.y,1),item+" can be placed directly on the floor")
	editor.commit()

func run() -> void:
	var town := open_town()
	var editor := town.editor
	var home := town.home
	town.structure_type = Facilities.HOME
	for item: String in Facilities.LAUNDRY_APPLIANCES:
		check(item in town.build_options("Appliances"),item+" is available under Home appliances")
	for item: String in Facilities.WARDROBES:
		check(item in town.build_options("Furniture"),item+" is available under Home furniture")
	town.structure_type = Facilities.GROCERY
	check(Facilities.WASHER not in town.build_options("Appliances"),"the washer is specific to homes")

	editor.tool = "Road"
	editor.start_road(Editor.center(Vector2i(-6,8)))
	editor.extend_road(Editor.center(Vector2i(18,8)))
	editor.commit()
	var layout := editor.pieces.duplicate()
	for x in range(1,7):
		for z in range(1,5):
			layout[Vector4i(0,x,z,0)] = ["Oak floor",0]
		layout[Vector4i(0,x,1,3)] = ["Wall",0]
		layout[Vector4i(0,x,5,3)] = ["Door" if x == 4 else "Wall",0]
	for z in range(1,5):
		for x in [1,7]:
			layout[Vector4i(0,x,z,2)] = ["Wall",0]
	layout[Vector4i(0,4,5,0)] = ["Path",0]
	var bed := editor.new_piece_id()
	layout[Vector4i(0,1,1,1)] = ["Bed",0,bed]
	layout[Vector4i(0,6,1,1)] = ["Fridge",0,editor.new_piece_id()]
	layout[Vector4i(0,1,4,1)] = [Facilities.BATHTUBS[0],0]
	editor.apply(layout)
	place(editor,Facilities.WASHER,WASHER,1)
	place(editor,Facilities.DRYER,DRYER,2)
	place(editor,Facilities.WARDROBES[1],WARDROBE,3)

	var host := town.residents[0]
	var routine: Routine = home.routines[host]
	check(home.assign_bed(host,bed),"the furnished home has an assignable bed")
	routine.cancel("Eat")
	routine.cancel("Sleep")
	town.select_index(0)
	town.set_view(Town.View.PLAY)
	host.position = Editor.center(WASHER+Vector2i.RIGHT)
	check(town.interaction_label() == "Do laundry","the rotated washer offers laundry in Play as")
	town.interact()
	var seen: Array[String] = []
	for frame in 1200:
		await physics_frame
		if routine.timer > 0.0 and routine.message not in seen:
			seen.append(routine.message)
		if routine.queue.is_empty():
			break
	check(seen == ["Washing clothes","Drying clothes","Folding clothes","Putting clothes away"],"the resident completes all four stages in order")
	check(routine.message == "Clothes put away" and home.laundry_piles.is_empty(),"a reachable wardrobe takes the folded clothes")

	# Block just the wardrobe's front, leaving the washer and dryer reachable.
	place(editor,"Chair",WARDROBE+Vector2i.LEFT,0)
	town.set_view(Town.View.TOWN)
	home.game_time += home.DAY
	routine.choose_activity()
	check(routine.queue.has(Routine.LAUNDRY),"a resident with free time starts laundry on a new day")
	for frame in 750:
		await physics_frame
		if routine.laundry_step == Routine.LaundryStep.DRY:
			break
	check(routine.laundry_step == Routine.LaundryStep.DRY,"washing finishes before the interruption")
	var dryer_key := Vector4i(0,DRYER.x,DRYER.y,1)
	editor.demolish(dryer_key)
	check(routine.queue.is_empty() and routine.laundry_step == Routine.LaundryStep.DRY,"removing the dryer preserves the washed load")
	check(home.save_state(),"the interrupted load can be saved")
	town.free()

	town = open_town()
	editor = town.editor
	home = town.home
	host = town.residents[0]
	routine = home.routines[host]
	check(routine.laundry_step == Routine.LaundryStep.DRY,"reloading preserves the washed load")
	place(editor,Facilities.DRYER,DRYER,2)
	routine.choose_activity()
	for frame in 1200:
		await physics_frame
		if routine.queue.is_empty():
			break
	check(routine.message == "Folded clothes left on the floor" and home.laundry_piles.size() == 1
		and home.laundry_layer.get_child_count() == 1,"an inaccessible wardrobe leaves a visible pile on the floor")
	check(home.save_state(),"the floor pile can be saved")
	town.free()

	town = open_town()
	check(town.home.laundry_piles.size() == 1 and town.home.laundry_layer.get_child_count() == 1,"the floor pile survives reload")
	town.free()
	for ext in [".plots",".home",".wardrobe"]:
		if FileAccess.file_exists(prefix+ext):
			DirAccess.remove_absolute(prefix+ext)
	print("Laundry failures: ",failures)
	quit(int(failures > 0))
