extends SceneTree

const World = preload("res://scripts/coop_world.gd")
const Town = preload("res://scripts/town.gd")
const Save = preload("res://scripts/town_save.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ",label)

func run() -> void:
	var root_path := "user://coop-world-%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(root_path)
	var folder := Save.stage(root_path)
	var town := Town.new()
	town.editor.path = folder.path_join("plots.cfg")
	town.wardrobe_save_path = folder.path_join("wardrobe.cfg")
	town.home.path = folder.path_join("home.cfg")
	town.checkpoint_folder = folder
	town.starting_new = true
	root.add_child(town)
	town.process_mode = Node.PROCESS_MODE_DISABLED
	var base := World.capture(town)
	check(World.valid_document(base),"starter town validates")
	var path := Save.stage(root_path)
	check(World.write_initial(path,"Witness City",base),"new participant gets the actual city")
	check(Save.city_name(path) == "Witness City" and Save.readable(path,true),"name and full checkpoint survive")
	var prior := World.editable(base)
	check(World.valid_document(prior),"editable snapshot validates without streaming fields")
	var next := prior.duplicate(true)
	var member = town.residents[0]
	var r = town.home.routines[member]
	r.last_class_day = 7
	r.evening_outing_day = 3
	r.timer = 1.5
	member.set_clinic_sticker(1)
	next.home.home.routines[member.resident_id].laundry_contribution_day = 2
	next.home.town.amenity_uses["bench-south"] = 1
	next.home.town["mayor"] = member.resident_id
	next.home.town["mayor_interviews"] = [member.resident_id]
	next.home.grocery.stock[3400000000123456789] = {"Carrots":2}
	next.home.venues.leisure.people[member.resident_id] = {"tokens":4}
	next.home.garden.watch_days = Vector2i(0,1)
	next.home.recycling.rubbish["Test"] = 2
	next.home.grocery.purchases[member.resident_id] = {"Carrots":2}
	next.wardrobe[member.resident_id] = {"expression":2}
	check(World.apply(town,prior,next),"shared edits are applied")
	check(town.home.mayor_interviews.has(member.resident_id) and town.home.grocery_stock.has(3400000000123456789),"saved interviews and 64-bit store registers replicate")
	check(member.expression == 2 and r.laundry_contribution_day == 2,"appearance and routine progress applied")
	check(r.timer == 1.5 and r.last_class_day == 7 and r.evening_outing_day == 3 and member.clinic_sticker == 1,"unrelated active performance survives a shared edit")
	check(town.home.amenity_uses.get("bench-south") == 1 and town.home.garden_watch_days == Vector2i(0,1) and town.home.leisure.count(member,"tokens") == 4 and town.home.recycling.rubbish.get("Test") == 2,"venue, garden, recycling and inventory progress replicate")
	var removed := next.duplicate(true)
	removed.home.recycling.rubbish.clear()
	check(World.apply(town,next,removed) and not town.home.recycling.rubbish.has("Test"),"removing the final saved entry also clears the active system")
	var invalid := removed.duplicate(true)
	invalid.home.venues.leisure.people[member.resident_id].plush = 900
	check(not World.apply(town,removed,invalid),"invalid embedded inventory rejected")
	invalid = removed.duplicate(true)
	invalid.home.home.routines[member.resident_id].erase("morning_day")
	check(not World.valid_document(invalid),"partial routine snapshot rejected before application")
	invalid = removed.duplicate(true)
	invalid.wardrobe[member.resident_id].fur_accents = PackedColorArray()
	check(not World.valid_document(invalid),"malformed actor appearance rejected")
	var older := World.capture(town)
	var tile := Vector4i(0,11,-13,0)
	var layout: Dictionary = older.plots.duplicate(true)
	layout.world.pieces[tile] = ["Stone floor",0] if "Stone floor" in town.editor.FLOOR_FINISHES else [town.editor.FLOOR_FINISHES[0],0]
	check(World.apply_layout(town.editor,layout) and town.editor.pieces.has(tile),"remote construction rebuilds scene and navigation")
	town.free()
	Save.discard_stage(folder)
	Save.discard_stage(path)
	DirAccess.remove_absolute(root_path.path_join("towns"))
	DirAccess.remove_absolute(root_path)
	print("Co-op world checks: ",failures," failures")
	quit(1 if failures else 0)
