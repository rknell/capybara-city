extends SceneTree

const Town = preload("res://scripts/town.gd")
const Routine = preload("res://scripts/home_routine.gd")
var errors := 0
var town: Town

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, description: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL ",description)

func press_e() -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_E
	event.pressed = true
	root.push_input(event,true)

func approach(tile: Vector2i) -> void:
	town.selected.position = town.editor.center(tile)

func run() -> void:
	town = Town.new()
	var path := "user://interaction-test-"+str(OS.get_process_id())
	town.editor.path = path+".plots"
	town.home.path = path+".home"
	town.wardrobe_save_path = path+".wardrobe"
	root.add_child(town)
	await physics_frame

	var chair := Vector4i(0,-7,10,1)
	var blocked_edge := Vector4i(0,-7,11,3)
	var bed := Vector4i(0,-4,10,1)
	var fridge := Vector4i(0,0,10,1)
	town.editor.apply({
		chair:["Chair",0],
		blocked_edge:["Wall",0],
		bed:["Bed",1,"test-bed"],
		fridge:["Futuristic fridge",0,"test-fridge"],
		Vector4i(0,3,10,1):["Trolley return",0],
		Vector4i(0,6,10,1):["Mirror",0],
		Vector4i(0,9,10,1):["Exercise mat",0],
		Vector4i(0,12,10,1):["Plant",0],
	})
	town.select_index(0)
	await move_resident()
	town.set_view(Town.View.PLAY)
	var routine: Routine = town.home.routines[town.selected]

	approach(Vector2i(-7,11))
	check(town.interaction_label().is_empty(),"a wall blocks the chair interaction")
	town.editor.demolish(blocked_edge)
	check(town.interaction_label() == "Sit in chair","the chair shows its own action")
	var standing := town.selected.position
	press_e()
	await physics_frame
	check(town.selected.sitting and town.interaction_label() == "Stand up","E seats the resident and offers Stand up")
	press_e()
	check(not town.selected.sitting and town.selected.position == standing,"E stands at the original spot")
	press_e()
	town.editor.demolish(chair)
	check(not town.selected.sitting,"removing an occupied chair releases the resident")

	approach(Vector2i(-3,11))
	routine.request("Play")
	press_e()
	check(routine.queue == ["Sleep","Play"] and routine.message == "Sleeping in bed","E uses the unassigned bed from its rotated footprint and keeps the queue")
	check(routine.snapshot().queue == ["Play"],"the direct pose leaves the queued activity in the save")
	check(town.interaction_label() == "Wake up","a sleeping resident can wake early")
	press_e()
	check(routine.queue == ["Play"] and routine.timer == 0,"waking resumes the queued action")
	routine.cancel("Play")
	town.home.households[town.residents[1]] = town.home.routines[town.residents[1]]
	town.home.routines[town.residents[1]].bed_id = "test-bed"
	check(town.interaction_label().is_empty(),"another resident’s reserved bed is unavailable")

	approach(Vector2i(0,11))
	routine.needs.Hunger = 44
	press_e()
	check(routine.message == "Eating from the fridge" and town.interaction_label() == "Stop eating","E starts a meal from the nearby fridge")
	press_e()
	check(town.home.food_stock("test-fridge") == 4 and town.home.fridge_users.is_empty(),"stopping a meal releases the fridge and preserves stock")
	press_e()
	for frame in 175:
		await physics_frame
	check(town.home.food_stock("test-fridge") == 3 and routine.needs.Hunger > 99,"finishing a meal consumes one portion and restores hunger")
	town.home.set_food("test-fridge",0)
	press_e()
	check(town.hud.fridge_panel.visible and town.hud.fridge_status.text.begins_with("0 / 6"),"E shows the stock of an empty fridge")
	town._close_furniture()

	approach(Vector2i(3,11))
	town.hud.interacted.emit()
	check(routine.has_trolley(),"the on-screen action borrows a trolley")
	var trolley := routine.trolley
	approach(Vector2i(4,11))
	await physics_frame
	check(trolley.get_parent() == town.selected.visual and routine.has_trolley(),"the trolley follows the resident between fixtures")
	approach(Vector2i(3,11))
	press_e()
	check(not routine.has_trolley(),"E returns the trolley")

	approach(Vector2i(6,11))
	press_e()
	check(town.view == Town.View.DRESS,"E at a mirror opens the wardrobe")
	town.set_view(Town.View.PLAY)
	approach(Vector2i(9,11))
	routine.needs.Fitness = 30
	press_e()
	check(routine.message == "Working out","the exercise mat starts an independent workout")
	for frame in 245:
		await physics_frame
	check(routine.needs.Fitness > 99,"finishing a workout restores fitness")

	approach(Vector2i(12,11))
	press_e()
	check(routine.message == "Watering the plant" and is_instance_valid(routine.food),"plant interaction uses a watering prop")
	press_e()
	check(routine.timer == 0.0 and routine.food == null,"canceling watering clears the prop")

	await shop_with_trolley(routine)

	for extension in [".plots",".home",".wardrobe"]:
		DirAccess.remove_absolute(path+extension)
	print("Interaction failures: ",errors)
	quit(int(errors > 0))

func move_resident() -> void:
	var resident := town.selected
	var origin := resident.position
	var routine: Routine = town.home.routines[resident]
	routine.request("Play")
	town.hud.location_buttons["Pick up"].pressed.emit()
	for frame in 10:
		await physics_frame
	check(town.carried == resident and resident.position == origin,"picking up pauses the resident at their saved position")
	var occupied := town.editor.center(Vector2i(-7,10))
	town._select_at(town.camera.unproject_position(occupied + Vector3.UP*.06))
	check(town.carried == resident and resident.position == origin,"a drop on furniture keeps the resident held")
	var escape := InputEventKey.new()
	escape.physical_keycode = KEY_ESCAPE
	escape.pressed = true
	root.push_input(escape,true)
	check(town.carried == null and resident.position == origin and routine.queue == ["Play"],"Escape cancels pickup and preserves the routine")
	town.hud.location_buttons["Pick up"].pressed.emit()
	var target := town.editor.center(Vector2i(-8,12))
	for pressed in [true,false]:
		var event := InputEventScreenTouch.new()
		event.position = town.camera.unproject_position(target + Vector3.UP*.06)
		event.pressed = pressed
		root.push_input(event,true)
	check(town.carried == null and resident.position == target and routine.queue == ["Play"],"a touch drops the resident on clear ground and keeps their queue")
	routine.cancel("Play")
	await physics_frame
	await process_frame
	var saved := ConfigFile.new()
	check(saved.load(town.home.path) == OK and saved.get_value("home","routines",{}).get(resident.resident_id,{}).get("position") == target,
		"the dropped position is written to the town save")

func shop_with_trolley(routine: Routine) -> void:
	town.editor.tool = "Road"
	town.editor.start_road(town.editor.center(Vector2i(1,7)))
	town.editor.extend_road(town.editor.center(Vector2i(13,7)))
	town.editor.commit()
	var anchor := Vector2i(1,1)
	town.editor.home_template(anchor,true)
	var shop = town.home.graph.room_at[anchor]
	approach(shop.slots["Trolley return"].at)
	press_e()
	check(routine.has_trolley(),"the shop trolley can be borrowed before picking a product")
	var trolley := routine.trolley
	approach(shop.slots["Grocery shelf"].at)
	press_e()
	check(town.hud.grocery_panel.visible and town.residents[town.grocery_buyer] == town.selected,"E at the shelf opens the selected resident’s shopping panel")
	town._grocery_action("Apples")
	town._close_furniture()
	for frame in 1000:
		await physics_frame
		if routine.shopping_step == 1:
			check(routine.trolley == trolley,"the shopping trip reuses the borrowed trolley")
			break
	for frame in 1000:
		await physics_frame
		if routine.checkout_plot < 0:
			break
	check(not routine.has_trolley() and town.home.product_stock(shop.register_id,"Apples") == 5,"checkout charges once and returns the trolley")
