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
	town.hud.issues_button.pressed.emit()
	check(town.hud.issues_button.text == "3" and town.hud.residents_window.visible and town.selected == town.residents[0],
		"HUD alert opens the roster on the first resident with an issue")
	check(town.hud.alert_label.text == "No bed assigned." and town.hud.resident_warnings[0].self_modulate.a == 1.0,
		"roster and detail both show the missing bed")
	town.select_index(index)
	town._home_action("Move in")
	check(town.home.households.is_empty() and town.hud.home_buttons["Move in"].disabled,"empty world explains why no bed can be assigned")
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
	town.hud.home_buttons["Move in"].pressed.emit()
	check(town.hud.bed_panel.visible and town.hud.bed_options.rows[0].text.begins_with("Home · Bed at"),
		"resident card opens a list of free beds")
	await process_frame
	await process_frame
	tap(town.hud.bed_options.rows[0].get_global_rect().get_center())
	check(town.home.households.has(owner) and not town.hud.bed_panel.visible and town.hud.issues_button.text == "2",
		"choosing a free bed assigns the resident and updates the alert count")
	var routine = town.home.households[owner]
	var tub: Dictionary = town.home.graph.rooms[0].slots[Town.Facilities.BATHTUB]
	town.editor.demolish(tub.key)
	check(town.home.graph.rooms[0].problem == "Add a reachable bathtub" and town.home.has_reachable_bed(owner),
		"removing a tub leaves the assigned bed usable and the home incomplete")
	town.editor.undo()
	var broken := Vector4i(0,3,5,0)
	town.editor.demolish(broken)
	check(not town.home.graph.rooms[0].problem.is_empty(),"broken path prevents home access")
	town._open_residents()
	check(town.hud.alert_box.visible and "Connect the door to a road or sidewalk" in town.hud.alert_label.text
		and "Can’t reach their bed" not in town.hud.alert_label.text,"resident detail shows the path fix")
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
	var chair := Vector4i(0,2,2,1)
	var plant := Vector4i(0,3,1,1)
	var layout: Dictionary = town.editor.pieces.duplicate()
	layout[table] = ["Table",0]
	layout[plant] = [Town.Facilities.FERN,0]
	layout[chair] = [Town.Facilities.FERN,0]
	town.editor.apply(layout)
	check(town.home.graph.unreachable_fixtures.has(table),"a table completely surrounded by obstacles is unreachable")
	layout[chair] = ["Chair",0]
	town.editor.apply(layout)
	var table_slot: Dictionary = town.home.graph.rooms[0].slots.get("Table",{})
	check(table_slot.get("chair") == chair and not town.home.graph.unreachable_fixtures.has(table),
		"a reachable chair provides access to a table with no open sides")
	owner.position = town.editor.center(table_slot.get("at",Vector2i(2,3)))
	var toward_chair := town.editor.center(Vector2i(2,2))-owner.position
	owner.visual.rotation.y = atan2(toward_chair.x,toward_chair.z)
	check(town.interaction_label() == "Sit at table","the table can be used from its chair's approach")
	town.interact()
	check(owner.sitting and town.editor.cell_at(owner.position) == Vector2i(2,2)
		and owner.visual.basis.z.is_equal_approx(Vector3.FORWARD),"the resident sits in the chair and faces the table")
	town.interact()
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
	check(owner.sitting and routine.meal_seat.get("key") == table and town.interaction_label() == "Stop eating"
		and town.editor.cell_at(owner.position) == Vector2i(2,2),
		"the resident uses the table's chair for a meal and can stop eating")
	for frame in 175:
		await physics_frame
	check(not owner.sitting and routine.food == null and town.home.food_stock(fridge.id) == portions-1,
		"finishing at the table clears the seat and consumes one portion")
	layout = town.editor.pieces.duplicate()
	for key in [table,chair,plant]:
		layout.erase(key)
	town.editor.apply(layout)
	var standing := owner.position
	routine.request("Wash")
	check(routine.message == "Walking home · take a bath" and routine.slot.key == tub.key,
		"the Wash action routes to the home bathtub")
	var tub_model: Node3D = town.editor.nodes[tub.key]
	check(not tub_model.has_node("BathSteam"),"steam waits until the resident enters the bath")
	routine.cancel("Wash")
	owner.position = town.editor.center(tub.at)
	routine.needs.Hygiene = 40
	owner.set_clinic_sticker(1)
	check(town.interaction_label() == "Take a bath","third-person action recognizes the bathtub")
	town.interact()
	check(routine.message == "Soaking in the bathtub" and town.interaction_label() == "Stop bathing","resident can enter and leave the bath")
	var steam := tub_model.get_node_or_null("BathSteam") as CPUParticles3D
	check(steam != null and steam.emitting,"steam rises from the occupied bathtub")
	var rim_crossed := false
	for frame in 167:
		await physics_frame
		if frame < 45 and owner.visual.global_position.y > routine.bath_water.global_position.y and owner.legs[0].rotation.x < -.16:
			rim_crossed = true
	check(rim_crossed,"the leading leg lifts over the waterline during bath entry")
	check(routine.needs.Hygiene > 99 and owner.visual.position.is_zero_approx(),"bathing restores hygiene and resets the resident pose")
	check(owner.clinic_sticker == 0 and owner.clinic_sticker_mesh == null,"finishing a bath washes off the sticker")
	check(steam != null and not steam.emitting,"the bathtub stops producing steam when bathing finishes")
	routine.needs.Hygiene = 35.0
	owner.set_clinic_sticker(1)
	town.interact()
	check(steam != null and steam.emitting,"the same bathtub produces steam on the next use")
	town.interact()
	check(steam != null and not steam.emitting,"leaving the bath early stops the steam")
	check(owner.clinic_sticker == 1,"leaving the bath early keeps the sticker")
	town.interact()
	town.editor.demolish(tub.key)
	check(steam != null and not steam.is_inside_tree(),"removing an occupied bathtub removes its steam")
	check("Wash" not in routine.queue and is_zero_approx(routine.timer) and owner.visual.position.is_zero_approx(),
		"removing an occupied bathtub interrupts bathing")
	routine.request("Wash")
	check("Wash" not in routine.queue and routine.issue() == "Needs a reachable bathtub at home." and routine.needs.Hygiene == 35.0,
		"without a tub, Wash reports the missing fixture and grants no hygiene")
	town.editor.undo()
	town.select_index(recipient_index)
	town.set_view(Town.View.PLAY)
	recipient.position = town.editor.center(tub.at)
	check(town.interaction_label() != "Take a bath","visitors cannot use another household's bathtub")
	town.select_index(index)
	owner.position = standing
	var roommate := town.residents[(index+1)%3]
	town.select_index((index+1)%3)
	town._home_action("Move in")
	check(town.home.households.size() == 1,"one bed can only house one resident")
	var second_bed := Vector4i(0,4,2,1)
	town.editor.tool = Town.Facilities.FOUR_POSTER
	town.editor.aim(town.editor.center(Vector2i(second_bed.y,second_bed.z)))
	town.editor.commit()
	town._home_action("Move in")
	town.hud.bed_options.rows[0].pressed.emit()
	check(town.home.households.size() == 2,"second reachable bed allows a roommate")
	if town.home.households.has(roommate):
		var second = town.home.households[roommate]
		var first_id: String = routine.bed_id
		var second_id: String = second.bed_id
		check(first_id != second_id,"residents reserve distinct beds")
		for diner in [routine,second]:
			for action: String in diner.queue.duplicate():
				diner.cancel(action)
		town.home.set_food(fridge.id,4)
		var fridge_front := town.editor.center(town.home.fridge_slot(fridge.id).at)
		var waiting_spot := town.editor.center(Vector2i(3,6))
		owner.stand()
		roommate.stand()
		owner.position = fridge_front
		roommate.position = waiting_spot
		routine.request("Eat")
		second.request("Eat")
		check(second.message == "Waiting for the fridge","a second resident queues before approaching the fridge")
		var waited_clear := true
		var shared_fridge_front := false
		var handed_off_before_meal_finished := false
		for frame in 900:
			await physics_frame
			if second.message == "Waiting for the fridge":
				waited_clear = waited_clear and roommate.position.distance_to(waiting_spot) < .12
			elif not routine.using_fridge.is_empty():
				handed_off_before_meal_finished = true
			shared_fridge_front = shared_fridge_front or (owner.position.distance_to(fridge_front) < .25
				and roommate.position.distance_to(fridge_front) < .25)
			if town.home.food_stock(fridge.id) == 2:
				break
		check(waited_clear and not shared_fridge_front and town.home.food_stock(fridge.id) == 2,
			"roommates stay clear of each other and each take a portion in turn (%s, %s, %s, %s at %s, %s at %s to %s)" %
			[waited_clear,shared_fridge_front,town.home.food_stock(fridge.id),second.message,roommate.position,routine.message,owner.position,routine.waypoints])
		check(handed_off_before_meal_finished,"the next resident approaches once the first carries their food away")
		second.request("Sleep")
		check(town.editor.set_bedding(second_bed,"Sky blue"),"a plain sheet set can be saved")
		var moved := Vector4i(0,2,2,1)
		town.editor.grab(second_bed)
		town.editor.aim(town.editor.center(Vector2i(moved.y,moved.z)))
		town.editor.commit()
		check(town.home.graph.rooms[0].bed_locations.get(second_id) == moved,"assignment follows the moved bed")
		check(town.editor.pieces[moved] == [Town.Facilities.FOUR_POSTER,0,second_id,"Sky blue"],"the sheets follow the moved bed")
		town.editor.demolish(moved)
		check(second.bed_id == second_id and not town.home.graph.rooms[0].bed_locations.has(second_id),"demolishing frees the space and preserves the resident's assignment")
		town.editor.undo()
		check(town.home.graph.rooms[0].bed_locations.get(second_id) == moved,"undo restores the same bed reservation")
		town.editor.grab(tub.key)
		town.editor.aim(town.editor.center(Vector2i(4,3)))
		town.editor.commit()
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
		town.town_focus = target.position
		town._update_camera()
		tap(town.camera.unproject_position(target.position+Vector3(0,.4,.4)))
		check(town.hud.bed_panel.visible and town.bed_picker_id == second_id,"tap a bed in Build to choose its owner")
		await process_frame
		await process_frame
		tap(town.hud.bedding_button.get_global_rect().get_center())
		await process_frame
		await process_frame
		check(town.hud.bedding_panel.visible and not town.hud.bed_assignment.visible,"the bedding picker opens from the bed")
		tap(town.hud.bedding_choices["Dugong"].get_global_rect().get_center())
		check(town.editor.pieces[moved] == [Town.Facilities.FOUR_POSTER,0,second_id,"Dugong"]
			and town.home.bed_owner(second_id) == roommate and town.editor.nodes[moved] == target,
			"a touch changes the bedspread without interrupting use or changing the owner")
		tap(town.hud.bedding_back.get_global_rect().get_center())
		await process_frame
		await process_frame
		var transfer := town.hud.bed_options.rows[0]
		var swap := town.hud.bed_options.rows[1]
		check(swap.text.begins_with(owner.resident_name) and "Swap beds with " + roommate.resident_name in swap.text,"occupied bed explains swap")
		check(transfer.text.begins_with(recipient.resident_name) and "will need a bed" in transfer.text,
			"occupied bed prioritizes a resident without a bed and explains the transfer")
		tap(swap.get_global_rect().get_center())
		check(town.hud.resident_dialog.visible and routine.bed_id == first_id,"swapping waits for confirmation")
		await process_frame
		await process_frame
		tap(town.hud.resident_confirm.get_global_rect().get_center())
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
		tap(transfer.get_global_rect().get_center())
		check(town.hud.resident_dialog.visible and owner.resident_name in town.hud.resident_confirmation_message.text,
			"transfer confirmation identifies the displaced resident")
		await process_frame
		await process_frame
		tap(town.hud.resident_confirm.get_global_rect().get_center())
		check(town.home.bed_owner(second_id) == recipient and town.home.bed_owner(first_id) == roommate,"transfer changes only the chosen bed's owner")
		check(not town.home.households.has(owner) and routine.bed_id.is_empty() and routine.message != "Sleeping in bed","previous owner clears their assignment and stops using the bed")
		check(town.hud.bed_owner_reference.text.begins_with("Bed belongs to "+recipient.resident_name),"picker shows the transfer recipient's portrait")
	var reloaded := Town.new()
	reloaded.editor.path = town.editor.path
	reloaded.home.path = town.home.path
	root.add_child(reloaded)
	check(not reloaded.home.households.has(reloaded.residents[index]),"displaced resident stays unassigned on reload")
	check(reloaded.editor.pieces == town.editor.pieces,"the chosen bedding and its original fixture ID survive reload")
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
