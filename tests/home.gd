extends SceneTree

const Town = preload("res://scripts/town.gd")
var errors := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, description: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL ",description)

func run() -> void:
	var town := Town.new()
	var suffix := str(OS.get_process_id())
	town.editor.path = "user://home-test-layout-"+suffix+".cfg"
	town.home.path = "user://home-test-owner-"+suffix+".cfg"
	root.add_child(town)
	await physics_frame
	var index := int(OS.get_cmdline_user_args()[0]) if not OS.get_cmdline_user_args().is_empty() else 0
	var owner := town.residents[index]
	var recipient_index := (index+2)%3
	var recipient := town.residents[recipient_index]
	town.select_index(index)
	town._home_action("Move in")
	check(town.home.households.is_empty(),"empty world rejects assignment")
	town.editor.tool = "Window"
	town.editor.aim(town.editor.ORIGIN+Vector3(1.2,0,.03))
	town.editor.commit()
	check(town.editor.pieces.is_empty(),"window requires an existing wall")
	var angle := town.overhead_angle
	town.hud.camera_turned.emit(1)
	check(town.overhead_angle != angle,"camera button rotates overhead view")
	town.editor.tool = "Road"
	town.editor.start_road(town.editor.center(Vector2i(1,8)))
	town.editor.extend_road(town.editor.center(Vector2i(13,8)))
	town.editor.commit()
	town.editor.home_template(Vector2i(1,1))
	check(town.home.graph.rooms[0].problem.is_empty(),"template has a reachable home")
	town.editor.tool = "Window"
	town.editor.aim(town.editor.ORIGIN+Vector3(1.2,0,.81))
	town.editor.commit()
	check(town.editor.pieces[Vector4i(0,1,1,3)][0] == "Window","window replaces an existing wall")
	town._home_action("Move in")
	check(town.home.households.has(owner),"resident card assigns home")
	var routine = town.home.households[owner]
	var broken := Vector4i(0,3,5,0)
	town.editor.demolish(broken)
	check(not town.home.graph.rooms[0].problem.is_empty(),"broken path prevents home access")
	town._open_residents()
	check(town.hud.alert_box.visible and town.hud.alert_label.text == "Can’t reach their bed.","resident detail explains the blocked bed in an alert")
	check(town.hud.resident_warnings[index].self_modulate.a == 1.0,"resident list flags the blocked bed")
	town.editor.undo()
	routine.cancel("Sleep")
	routine.request("Eat")
	routine.request("Sleep")
	check(routine.message == "Walking home · eat","repair restores access to the fridge")
	await physics_frame
	await physics_frame
	check(not town.hud.alert_box.visible and town.hud.resident_warnings[index].self_modulate.a == 0.0,"repair clears the alert in both views")
	town.hud.show_residents(false)
	var doorway := false
	var ate := false
	var slept := false
	for frame in 1500:
		await physics_frame
		var at := owner.position
		doorway = doorway or (absf(at.x-.18) < .17 and absf(at.z+1.67) < .12)
		ate = ate or (routine.message == "Eating from the fridge" and owner.sitting and
			town.editor.pieces.get(routine.meal_seat.get("key"),[""])[0] == "Bed")
		slept = slept or routine.message == "Sleeping in bed"
		if slept:
			break
	check(doorway and ate and slept,"resident walks through the door, eats on the bed, then sleeps at %s (%s)" % [owner.position,routine.message])
	for frame in 310:
		await physics_frame
	town.set_view(Town.View.PLAY)
	var table := Vector4i(0,2,1,1)
	var layout: Dictionary = town.editor.pieces.duplicate()
	layout[table] = ["Table",0]
	town.editor.apply(layout)
	var fridge: Dictionary = town.home.graph.rooms[0].slots["Fridge"]
	owner.position = town.editor.center(fridge.at)
	var portions: int = town.home.food_stock(fridge.id)
	check(town.interaction_label() == "Eat from fridge","third-person fridge action is available")
	town.interact()
	check(routine.message == "Taking food to the table" and is_instance_valid(routine.food) and
		town.interaction_label() == "Cancel meal","third-person interaction picks up food and starts walking to the table")
	town.interact()
	check(routine.food == null and town.home.food_stock(fridge.id) == portions,"canceling during the walk preserves the portion")
	town.interact()
	for frame in 240:
		await physics_frame
		if owner.sitting:
			break
	check(owner.sitting and routine.meal_seat.get("key") == table and town.interaction_label() == "Stop eating",
		"the resident sits at the table instead of the bed and can stop eating")
	for frame in 175:
		await physics_frame
	check(not owner.sitting and routine.food == null and town.home.food_stock(fridge.id) == portions-1,
		"finishing at the table clears the seat and consumes one portion")
	town.editor.demolish(table)
	var roommate := town.residents[(index+1)%3]
	town.select_index((index+1)%3)
	town._home_action("Move in")
	check(town.home.households.size() == 1,"one bed can only house one resident")
	var second_bed := Vector4i(0,4,2,1)
	town.editor.tool = "Bed"
	town.editor.aim(town.editor.center(Vector2i(second_bed.y,second_bed.z)))
	town.editor.commit()
	town._home_action("Move in")
	check(town.home.households.size() == 2,"second reachable bed allows a roommate")
	if town.home.households.has(roommate):
		var second = town.home.households[roommate]
		var first_id: String = routine.bed_id
		var second_id: String = second.bed_id
		check(first_id != second_id,"residents reserve distinct beds")
		var moved := Vector4i(0,2,2,1)
		town.editor.grab(second_bed)
		town.editor.aim(town.editor.center(Vector2i(moved.y,moved.z)))
		town.editor.commit()
		check(town.home.graph.rooms[0].bed_locations.get(second_id) == moved,"assignment follows the moved bed")
		town.editor.demolish(moved)
		check(second.bed_id == second_id and not town.home.graph.rooms[0].bed_locations.has(second_id),"demolishing frees the space and preserves the resident's assignment")
		town.editor.undo()
		check(town.home.graph.rooms[0].bed_locations.get(second_id) == moved,"undo restores the same bed reservation")
		routine.request("Sleep")
		var slept_in_own_bed := {}
		for frame in 1750:
			await physics_frame
			for member in [routine,second]:
				if member.message == "Sleeping in bed":
					var assigned: String = member.bed_id
					slept_in_own_bed[assigned] = member.slot.key == town.home.graph.rooms[0].bed_locations[assigned]
			if slept_in_own_bed.size() == 2:
				break
		check(slept_in_own_bed.get(first_id,false) and slept_in_own_bed.get(second_id,false),"roommates each use their own bed")
		check(not town.editor.designate("Home",Vector2i(3,2)).is_empty(),"designate the furnished home")
		town._build_action("Build")
		await process_frame
		await process_frame
		var target: Node3D = town.editor.nodes[moved]
		tap(town.camera.unproject_position(target.position+Vector3(0,.4,.4)))
		check(town.hud.bed_panel.visible and town.bed_picker_id == second_id,"tap a bed in Build to choose its owner")
		await process_frame
		await process_frame
		check(town.hud.bed_choices[index].text.begins_with("Swap with"),"occupied bed explains swap")
		check(not town.hud.bed_choices[recipient_index].disabled and town.hud.bed_choices[recipient_index].text.begins_with("Give to"),"occupied bed offers a transfer to a resident without a bed")
		tap(town.hud.bed_choices[index].get_global_rect().get_center())
		check(routine.bed_id == second_id and second.bed_id == first_id,"bed picker saves both sides of swap")
		check(town.hud.bed_owner_reference.text.begins_with("Bed belongs to "+owner.resident_name),"picker shows new owner's portrait")
		check(routine.message != "Sleeping in bed" and second.message != "Sleeping in bed","swap interrupts the old sleeping poses")
		slept_in_own_bed.clear()
		for frame in 1200:
			await physics_frame
			for member in [routine,second]:
				if member.message == "Sleeping in bed":
					slept_in_own_bed[member.resident] = member.slot.key == town.home.graph.rooms[0].bed_locations[member.bed_id]
			if slept_in_own_bed.size() == 2:
				break
		check(slept_in_own_bed.get(owner,false) and slept_in_own_bed.get(roommate,false),"both roommates sleep in newly chosen beds")
		tap(town.hud.bed_choices[recipient_index].get_global_rect().get_center())
		check(town.home.bed_owner(second_id) == recipient and town.home.bed_owner(first_id) == roommate,"transfer changes only the chosen bed's owner")
		check(not town.home.households.has(owner) and routine.bed_id.is_empty() and routine.message != "Sleeping in bed","previous owner clears their assignment and stops using the bed")
		check(town.hud.bed_owner_reference.text.begins_with("Bed belongs to "+recipient.resident_name),"picker shows the transfer recipient's portrait")
	var reloaded := Town.new()
	reloaded.editor.path = town.editor.path
	reloaded.home.path = town.home.path
	root.add_child(reloaded)
	check(not reloaded.home.households.has(reloaded.residents[index]),"displaced resident stays unassigned on reload")
	for member in town.home.households:
		var restored_member := reloaded.residents[town.residents.find(member)]
		check(reloaded.home.households.has(restored_member) and reloaded.home.households[restored_member].bed_id == town.home.households[member].bed_id,"saved bed ID reloads for "+member.resident_name)
	DirAccess.remove_absolute(town.editor.path)
	DirAccess.remove_absolute(town.home.path)
	print("Home failures: ",errors)
	quit(int(errors > 0))

func tap(at: Vector2) -> void:
	for pressed in [true,false]:
		var event := InputEventScreenTouch.new()
		event.position = at
		event.pressed = pressed
		root.push_input(event,true)
