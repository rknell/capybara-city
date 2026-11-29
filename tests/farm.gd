extends SceneTree

const Town = preload("res://scripts/town.gd")
const Facilities = preload("res://scripts/facilities.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func town_at(path: String) -> Town:
	var town := Town.new()
	town.home.path = path+".home"
	town.editor.path = path+".plots"
	town.wardrobe_save_path = path+".wardrobe"
	root.add_child(town)
	return town

func run() -> void:
	var path := "user://test-farm-%s" % OS.get_process_id()
	var town := town_at(path)
	town.editor.tool = "Road"
	town.editor.start_road(town.editor.center(Vector2i(-12,8)))
	town.editor.extend_road(town.editor.center(Vector2i(20,8)))
	town.editor.commit()
	town.editor.home_template(Vector2i(-9,1))
	var farmer := town.residents[0]
	town.home.move_in(farmer)
	var routine = town.home.routines[farmer]
	for action: String in routine.queue.duplicate():
		routine.cancel(action)
	var id := town.editor.structure_template(Vector2i(-2,1),Facilities.FARM)
	var grocery := town.editor.structure_template(Vector2i(7,1),Facilities.GROCERY)
	var other := town.editor.structure_template(Vector2i(14,1),Facilities.GROCERY)
	var store: int = town.home.graph.structure_rooms[grocery].register_id
	var other_store: int = town.home.graph.structure_rooms[other].register_id
	check(town.home.assign_facility(id,farmer,true),"assign the farmer through the facility job system")
	check(town._open_facility(id),"open the farm management panel")
	check(town.hud.facility_status.text.contains("Growing") and town.hud.facility_status.text.contains("Beetroot"),
		"farm panel shows crop varieties and growing status")
	town._close_furniture()
	var bed: String = town.home.duty_slot(id).id
	check(town.home.crop_ready_at[bed] > town.home.game_time,"a new bed starts growing")
	var plants: Node3D = town.home.crop_beds[bed]
	check(plants.scale.y < .25,"seedlings start small")
	routine.relocate(town.editor.center(Vector2i(-5,4)))
	town.home.crop_ready_at[bed] = town.home.game_time
	town.home.next_bunny_at = 0
	town.home.next_decision = 0
	await physics_frame
	await physics_frame
	check(town.home.bunny_farm == id and town.home.bunny != null,"a bunny appears by the ripe vegetables")
	check(routine.farm_task.get("chase",false),"the assigned farmer responds to the bunny")
	check(town.home.product_stock(store,"Tomatoes") == 0,"the store has no farm tomatoes before delivery")
	for frame in 650:
		await physics_frame
		if town.home.bunny == null:
			break
	check(town.home.bunny == null and town.home.next_bunny_at > town.home.game_time,
		"the farmer chases the bunny away before another visit can start")
	for frame in 650:
		await physics_frame
		if routine.farm_crate != null:
			break
	check(routine.farm_crate != null and not plants.visible,"the farmer visibly carries the harvested vegetables")
	check(town.home.product_stock(store,"Tomatoes") == 0,"picking vegetables does not stock the supermarket")
	var shelf: Vector4i = town.home.store(store).slots["Grocery shelf"].key
	town.editor.demolish(shelf)
	check(routine.farm_crate == null and plants.visible,"removing the shelf returns the undelivered harvest to the bed")
	town.editor.undo()
	for frame in 900:
		await physics_frame
		if town.home.product_stock(store,"Tomatoes") > 0:
			break
	for crop: String in Facilities.CROPS:
		var starting := town.home.GROCERY_STOCK if crop == "Carrots" else 0
		check(town.home.product_stock(store,crop) == starting+town.home.HARVEST_SIZE,"delivery stocks "+crop)
		check(town.home.product_stock(other_store,crop) == starting,"the farther grocery receives no "+crop)
	check(plants.visible and plants.scale.y < .25,"the bed starts regrowing after delivery")
	town.home.restock_grocery(store)
	check(town.home.product_stock(store,"Tomatoes") == town.home.HARVEST_SIZE,"standard restock preserves delivered produce")
	var ready_at: float = town.home.crop_ready_at[bed]
	town.free()

	town = town_at(path)
	check(town.home.facility_worker(id) == town.residents[0],"farmer assignment survives reload")
	check(is_equal_approx(town.home.crop_ready_at.get(bed,0.0),ready_at),"the crop cycle survives reload")
	check(town.home.product_stock(store,"Tomatoes") == town.home.HARVEST_SIZE,"delivered stock survives reload")
	town.free()
	for extension in [".home",".plots",".wardrobe"]:
		DirAccess.remove_absolute(path+extension)
	print("Farm failures: ",failures)
	quit(int(failures > 0))
