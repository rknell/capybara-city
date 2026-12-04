extends SceneTree

const Town = preload("res://scripts/town.gd")
const F = Town.Facilities
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(result: bool, detail: String) -> void:
	if not result:
		failures += 1
		printerr("FAIL ",detail)

func run() -> void:
	for seating: String in ["bed","lower","upper","floor","table"]:
		for cooked: bool in [false,true]:
			await meal(seating,cooked)
	print("Play As meal failures: ",failures)
	quit(int(failures > 0))

func meal(seating: String, cooked: bool) -> void:
	var label := seating+("-cooked" if cooked else "-plain")
	var town := Town.new()
	var path := "user://meal-check-%s-%s" % [OS.get_process_id(),label]
	town.editor.path = path+".plots"
	town.home.path = path+".home"
	town.wardrobe_save_path = path+".wardrobe"
	root.add_child(town)
	await physics_frame
	var editor := town.editor
	var home := town.home
	home.next_decision = INF
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(1,8)))
	editor.extend_road(editor.center(Vector2i(13,8)))
	editor.commit()
	editor.home_template(Vector2i(1,1))
	var actor := town.residents[0]
	var routine = home.routines[actor]
	var bed: String = home.free_beds()[0]
	var layout := editor.pieces.duplicate(true)
	var fridge_key: Vector4i = home.graph.rooms[0].slots["Fridge"].key
	layout[fridge_key][0] = {"bed":"Fridge","lower":"Retro fridge","upper":"Futuristic fridge","floor":"Country fridge","table":F.GLASS_DOOR_FRIDGE}[seating]
	layout.erase(home.bed_plot(bed).bed_locations[bed])
	if seating in ["bed","lower","upper"]:
		layout[Vector4i(0,2,2,1)] = [F.BUNK_BED if seating != "bed" else "Bed",3,bed]
	elif seating == "table":
		layout[Vector4i(0,2,1,1)] = ["Table",0]
		layout[Vector4i(0,2,2,1)] = ["Chair",0]
	editor.apply(layout)
	if cooked:
		var appliance: String = {"bed":"Toaster","lower":"Stand mixer","upper":"Home oven","floor":"Air fryer","table":"Microwave"}[seating]
		var kitchen = home.graph.rooms[0]
		var installed := false
		for tile: Vector2i in kitchen.cells:
			var bench := Vector4i(0,tile.x,tile.y,1)
			if editor.occupied_cells.has(tile): continue
			for turn in 4:
				var front: Vector2i = tile+editor.front_step(turn)
				if not kitchen.cells.has(front) or editor.occupied_cells.has(front): continue
				var furnished := layout.duplicate(true)
				furnished[bench] = [F.COUNTERS[0],turn]
				furnished[bench+editor.COUNTERTOP_OFFSET] = [appliance,turn]
				editor.apply(furnished)
				if not home.graph.rooms[0].kitchen_slots.is_empty():
					installed = true
					break
				editor.apply(layout)
			if installed: break
		check(installed,label+" usable kitchen")
	if seating in ["bed","lower","upper"]:
		check(home.assign_bed(actor,bed+F.UPPER_BUNK_SUFFIX if seating == "upper" else bed),label+" assigned")
	town.select_index(0)
	town.set_view(Town.View.PLAY)
	for action in routine.queue.duplicate(): routine.cancel(action)
	var fridge: Dictionary = home.graph.rooms[0].slots["Fridge"]
	actor.position = editor.center(fridge.at)
	actor.visual.rotation.y = editor.nodes[fridge.key].rotation.y+PI
	var portions: int = home.food_stock(fridge.id)
	check(town.interaction_label() == "Eat from fridge",label+" prompt")
	town.interact()
	for i in 19: await physics_frame
	var door: Node3D = editor.nodes[fridge.key].get_node("FridgeDoor")
	check(routine.fridge_reach > 0.0 and absf(door.rotation.y) > .2 and not actor.head_joint.visible,label+" reaching into the open fridge from the resident’s view")
	town.interact()
	check(home.food_stock(fridge.id) == portions and routine.fridge_reach == 0.0 and is_zero_approx(door.rotation.y),label+" interrupted pickup")
	await physics_frame
	await physics_frame
	check(actor.head_joint.visible,label+" cancelling restores the resident in the Play As camera")
	town.interact()
	var touched_handle := false
	var touched_portion := false
	var carried_in_paw := false
	var placed_ingredient := false
	var took_dish := false
	var carried_dish := false
	var saw_cooking := false
	var interrupted := false
	var carry_interrupted := false
	var bite := false
	var at_rest := false
	var capture := OS.get_environment("CAPY_MEAL_CAPTURES")
	for frame in 1700:
		await physics_frame
		var portion: Node3D = routine.ingredient if is_instance_valid(routine.ingredient) else routine.food
		if is_instance_valid(portion) and portion.visible:
			var gap := actor.arms[1].to_global(Vector3(.105,-.39,.065)).distance_to(routine.portion_grip(portion))
			if routine.fridge_reach > .24 and routine.fridge_reach < .55:
				touched_portion = touched_portion or gap < .055
			elif not actor.sitting and not routine.waypoints.is_empty() and routine.fridge_reach <= 0.0 and routine.kitchen == null:
				carried_in_paw = carried_in_paw or gap < .055
				carried_dish = carried_dish or (saw_cooking and portion == routine.food and gap < .055)
		if routine.fridge_reach > .69 and routine.fridge_reach < .77:
			var handle := editor.nodes[fridge.key].find_child("Handle",true,false) as Node3D
			var paw := actor.arms[0].to_global(Vector3(-.105,-.39,.065))
			touched_handle = touched_handle or (handle != null and paw.distance_to(handle.global_position) < .065)
		if routine.kitchen != null:
			if is_instance_valid(routine.ingredient):
				placed_ingredient = placed_ingredient or routine.ingredient.global_position.distance_to(routine.kitchen.prop.global_position) < .055
			if is_instance_valid(routine.food):
				took_dish = took_dish or routine.food.global_position.distance_to(actor.visual.to_global(routine.MEAL_CARRY_GRIP)) < .055
		saw_cooking = saw_cooking or routine.kitchen != null
		if not carry_interrupted and routine.fridge_reach == 0.0 and not routine.using_fridge.is_empty() and not actor.sitting and not routine.waypoints.is_empty() and (is_instance_valid(routine.ingredient) or is_instance_valid(routine.food)):
			check(is_zero_approx(door.rotation.y),label+" closed fridge before carrying food")
			town.interact()
			check(home.food_stock(fridge.id) == portions and routine.food == null and routine.ingredient == null and not home.fridge_users.has(fridge.id),label+" released carried portion and fridge")
			actor.position = editor.center(fridge.at)
			town.interact()
			carry_interrupted = true
			continue
		if routine.timer > 0.0 and actor.sitting and is_instance_valid(routine.food) and not routine.meal_seat.is_empty():
			var pos: Vector3 = routine.food.global_position
			var mouth: Vector3 = routine.mouth_position()
			var gap := pos.distance_to(mouth)
			at_rest = at_rest or gap > .14
			if gap < .045 and routine.food.visible:
				if not interrupted:
					town.interact()
					check(home.food_stock(fridge.id) == portions and routine.food == null and not actor.sitting and routine.meal_seat.is_empty() and not home.fridge_users.has(fridge.id),label+" interrupted bite")
					actor.position = editor.center(fridge.at)
					town.interact()
					interrupted = true
					continue
				if not bite:
					bite = true
					check(town.camera.is_position_in_frustum(mouth),label+" visible bite")
					if seating == "table":
						check(routine.meal_seat.has("key") and routine.home_plate == null,label+" unplated table")
					if seating in ["bed","lower","upper"]:
						var model: Node3D = editor.nodes[routine.meal_seat.key]
						check(actor.visual.basis.z.dot(model.basis.z.normalized()) > -.6,label+" faces open edge")
						check(routine.meal_seat.id.ends_with(F.UPPER_BUNK_SUFFIX) == (seating == "upper"),label+" correct bunk")
						if seating == "upper":
							var foot := actor.bunk_ladder.to_global(Vector3(0,.02,.26))
							var access: Vector2i = home.editor.cell_at(foot)
							check(home.bed_plot(bed).service_slots["Bed"].any(func(seat): return seat.id == routine.meal_seat.id and seat.at == access),label+" ladder lands on an accessible bedroom tile")
					if not capture.is_empty() and DisplayServer.get_name() != "headless":
						await RenderingServer.frame_post_draw
						root.get_texture().get_image().save_png(capture+"/"+label+".png")
		if home.food_stock(fridge.id) < portions: break
	check(touched_handle and touched_portion and carried_in_paw,label+" paws meet the door handle, shelf portion and carried food")
	check(saw_cooking == cooked and (not cooked or (placed_ingredient and took_dish and carried_dish)),label+" appliance transfer")
	check(carry_interrupted and interrupted and at_rest and bite,label+" completed a visible reach and bite")
	check(home.food_stock(fridge.id) == portions-1 and not actor.sitting,label+" spent one portion and stood")
	town.free()
	for ext in [".plots",".home",".wardrobe"]:
		if FileAccess.file_exists(path+ext): DirAccess.remove_absolute(path+ext)
