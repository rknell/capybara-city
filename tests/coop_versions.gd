extends SceneTree

const Town = preload("res://scripts/town.gd")
const Save = preload("res://scripts/town_save.gd")
const Saves = preload("res://scripts/coop_saves.gd")
const World = preload("res://scripts/coop_world.gd")
var failed := false

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, label: String) -> void:
	if not condition:
		printerr("FAIL ",label)
		failed = true

func run() -> void:
	var profile := "user://coop-versions-%s" % OS.get_process_id()
	var owner := Save.stage(profile)
	var town := Town.new()
	town.checkpoint_folder = owner
	town.editor.path = owner.path_join("plots.cfg")
	town.home.path = owner.path_join("home.cfg")
	town.wardrobe_save_path = owner.path_join("wardrobe.cfg")
	town.starting_new = true
	root.add_child(town)
	town.process_mode = Node.PROCESS_MODE_DISABLED
	var starting := World.capture(town)
	var id := Saves.identity(owner)
	var a := "a".repeat(24)
	var b := "b".repeat(24)
	var c := "c".repeat(24)
	var guest := profile.path_join("guest")
	var first := Saves.receive(guest,id,0,"Studio",starting,a,"")
	check(not first.is_empty() and Saves.head(first) == a,"create the guest's first copy")
	var next := Saves.receive(guest,id,4,"Studio",starting,b,a)
	check(first == next and Saves.head(first) == b,"continue a clean checkpoint in place")
	var fork := Saves.receive(guest,id,5,"Studio",starting,c,a)
	check(not fork.is_empty() and fork != first and Saves.head(first) == b,"keep both independent continuations of a shared parent")
	var movies := first.path_join("movies")
	DirAccess.make_dir_recursive_absolute(movies)
	Save.replace_text(movies.path_join("unshared.capymovie"),"local change")
	var edited := Saves.receive(guest,id,7,"Studio",starting,"d".repeat(24),b)
	check(not edited.is_empty() and edited != first and FileAccess.get_file_as_string(movies.path_join("unshared.capymovie")) == "local change","preserve a locally edited movie library")
	check(Save.cities(guest).size() == 3,"only divergent histories get new slots")
	town.free()
	for folder in Save.cities(guest):
		DirAccess.remove_absolute(folder.path_join(Saves.META))
	DirAccess.remove_absolute(movies.path_join("unshared.capymovie"))
	DirAccess.remove_absolute(movies)
	for folder in Save.cities(guest):
		Save.discard_stage(folder)
	DirAccess.remove_absolute(guest.path_join(Save.INDEX))
	DirAccess.remove_absolute(guest.path_join(Save.GENERATIONS))
	DirAccess.remove_absolute(guest)
	DirAccess.remove_absolute(owner.path_join(Saves.META))
	Save.discard_stage(owner)
	DirAccess.remove_absolute(profile.path_join(Save.GENERATIONS))
	DirAccess.remove_absolute(profile)
	print("Co-op save history checks ", "failed" if failed else "passed")
	quit(1 if failed else 0)
