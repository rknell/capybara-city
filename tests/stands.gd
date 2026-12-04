extends SceneTree

const Town = preload("res://scripts/town.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",description)

func head_gap(vertices: PackedVector3Array, worker_in_cart: Transform3D, customer_in_cart: Transform3D) -> float:
	var worker_front := -INF
	var customer_front := INF
	for point: Vector3 in worker_in_cart * vertices:
		worker_front = maxf(worker_front,point.z)
	for point: Vector3 in customer_in_cart * vertices:
		customer_front = minf(customer_front,point.z)
	return customer_front-worker_front

func run() -> void:
	var town := Town.new()
	var path := "user://stand-test-%d" % OS.get_process_id()
	town.editor.path = path+".world"
	town.home.path = path+".home"
	town.wardrobe_save_path = path+".wardrobe"
	root.add_child(town)
	check(town.editor.pieces.is_empty() and town.home.stands.is_empty(),"a fresh island starts without preplaced scenery")
	var road := Vector4i(0,3,7,0)
	var north := Vector2i(3,5)
	var south := Vector2i(3,9)
	town.editor.tool = "Road"
	town.editor.start_road(town.editor.center(Vector2i(road.y,road.z)))
	town.editor.commit()
	check(town.editor.sidewalks.has(north) and town.editor.sidewalks.has(south),"road generates sidewalks on both sides")
	check(town.home.graph.paving.has(north),"generated sidewalks connect paths to houses")
	town.editor.demolish(road)
	check(town.editor.sidewalks.is_empty(),"demolishing the road removes its sidewalks")
	town.editor.undo()
	check(town.editor.sidewalks.has(north) and town.editor.sidewalks.has(south),"undo restores the road and sidewalks")

	var key := Vector4i(0,2,9,1)
	town.editor.tool = "Grocery stand"
	town.editor.aim(town.editor.center(Vector2i(key.y,key.z)))
	town.editor.commit()
	var id: String = town.editor.pieces[key][2]
	var worker := town.residents[1]
	var visitor := town.residents[0]
	town.select_index(0)
	var map_entry: Dictionary = town.workplace_signs[id]
	map_entry.sign.pressed.emit()
	check(town.stand_id == id and town.hud.stand_panel.visible,"the closed marker opens the stand's assignment panel")
	check("No operator assigned" in town.hud.stand_status.text and "Visitors today" not in town.hud.stand_status.text,
		"an unstaffed stand shows staffing status")
	check(not town.hud.stand_visit.visible and not town.hud.stand_change_visitor.visible
		and not town.home.workplace_ready(id),"unassigned stand stays closed")
	var mesh: MeshInstance3D = map_entry.meshes.keys()[0]
	check(map_entry.sign.visible and mesh.material_override != map_entry.meshes[mesh],"closed stand is dark and has a closed icon")
	check(town.hud.stand_staff.menu.visible,"an unstaffed cart opens with the operator picker visible")
	var operator_row := town.hud.stand_picker.rows[1]
	check(operator_row.text == worker.resident_name+"\nNeeds a bed"
		and town.hud.stand_picker.rows.size() == town.residents.size(),"the picker shows every resident and explains blockers")
	operator_row.pressed.emit()
	check(operator_row.disabled and town.home.stand_worker(id) == null,"a capybara without an assigned bed cannot operate a stand")
	town.editor.home_template(Vector2i(1,1))
	town.home.move_in(worker)
	for action: String in town.home.routines[worker].queue.duplicate():
		town.home.routines[worker].cancel(action)
	town._update_stand()
	operator_row.pressed.emit()
	check(town.home.stand_worker(id) == worker,"one click assigns the operator")
	check(not town.hud.stand_picker.is_visible_in_tree() and town.hud.stand_visit.visible
		and town.hud.stand_change_visitor.visible and "Visitors today · 0" in town.hud.stand_status.text,
		"assigning the first operator reveals visitor actions and the count")
	town.home.game_time = 9.0*town.home.HOUR - 0.01
	check(not town.home.workplace_ready(id), "the stand is closed just before 09:00")
	town.home.game_time = 17.0*town.home.HOUR
	var worker_routine = town.home.routines[worker]
	var guest_routine = town.home.routines[visitor]
	town._update_stand()
	check(town.hud.stand_visit.disabled and not town.home.workplace_ready(id) and "Closed" in town.hud.stand_status.text,
		"staffed carts close in the evening")
	town.home.game_time = town.home.SHOP_OPEN
	town._update_stand()
	check(not town.hud.stand_visit.disabled and town.home.called_worker(id) == null,"the cart reopens when staff are available on call in the morning")
	town._update_workplace_signs()
	check(not map_entry.sign.visible and mesh.material_override == map_entry.meshes[mesh],"staffed cart displays normal materials while idle")
	town.hud.stand_visit.pressed.emit()
	check(town.home.called_worker(id) == null,"placing an order starts the customer’s trip")
	check(town.home.visitors_today(id) == 0,"a queued trip does not count before arrival")
	for frame in 800:
		await physics_frame
		if not guest_routine.service_call.is_empty():
			break
	check(guest_routine.service_call == id and visitor.position.distance_to(town.home.stands[id].front) < .12,"the visitor calls the worker upon reaching the cart")
	check(town.home.called_worker(id) == worker and town.home.serving_worker(id) == null,"the visitor waits while the worker is on the way")
	await physics_frame
	check("Visitors today · 1" in town.hud.stand_status.text,"the count updates while the customer waits")
	worker_routine.request("Sleep")
	var packed_bag: Node3D
	var item_above_bag := false
	var item_inside_bag := false
	for frame in 1000:
		await physics_frame
		if is_instance_valid(guest_routine.stand_bag):
			packed_bag = guest_routine.stand_bag
			var item := packed_bag.get_node("PackedItem") as Node3D
			item_above_bag = item_above_bag or item.position.y > .08
			item_inside_bag = item_inside_bag or item.position.y < -.10
		if town.home.purchases.get(visitor.resident_id,{}).get("Groceries",0) > 0:
			break
	check(town.home.purchases.get(visitor.resident_id,{}).get("Groceries",0) == 1,"the visitor buys groceries after the worker arrives")
	check(item_above_bag and item_inside_bag,"the operator lowers the item through the bag opening")
	check(is_instance_valid(packed_bag) and packed_bag.get_parent() == visitor.arms[1]
		and packed_bag.position.distance_to(guest_routine.BAG_HAND) < .02,"the shopper leaves gripping the same packed bag")
	await physics_frame
	await physics_frame
	check(town.home.called_worker(id) == null and worker_routine.work_id.is_empty() and "Sleep" in worker_routine.queue,"the worker resumes their queued errand after service")

	town.select_index(1)
	town.set_view(Town.View.DRESS)
	town.hud.creator_categories["Workwear"].pressed.emit()
	var workwear: Array = town.hud.creator_cards["Workwear"]
	check(workwear.size() == 4,"stand operators have three uniforms and None")
	workwear.back().pressed.emit()
	var casual_name: String = town.hud.creator_model.outfit_name
	town.hud.done.pressed.emit()
	town.home.update_uniforms()
	check(worker.uniform_style == "None" and worker.outfit_name == casual_name,
		"None keeps the operator in casual clothes during service")
	var reloaded := Town.new()
	reloaded.editor.path = town.editor.path
	reloaded.home.path = town.home.path
	reloaded.wardrobe_save_path = town.wardrobe_save_path
	root.add_child(reloaded)
	var operator := reloaded.residents[1]
	check(operator.uniform_style == "None" and operator.outfit_name == casual_name,
		"reloading the town keeps the on-duty operator in casual clothes")
	reloaded.free()
	town.set_view(Town.View.DRESS)
	town.hud.creator_categories["Workwear"].pressed.emit()
	workwear = town.hud.creator_cards["Workwear"]
	check(workwear.back().button_pressed,"Dress remembers the workwear opt-out")
	workwear[2].pressed.emit()
	var stand_style: String = workwear[2].text
	town.hud.done.pressed.emit()
	town.set_view(Town.View.TOWN)
	town.home.game_time = town.home.SHOP_CLOSE
	town.home.decide(0.0)
	check(worker.wearing_casual and worker.uniform_style == stand_style and stand_style not in worker.outfit_name,
		"the operator changes into their casual outfit at closing and keeps their workwear choice")
	town.set_view(Town.View.DRESS)
	town.hud.creator_categories["Workwear"].pressed.emit()
	check(stand_style in town.hud.creator_model.outfit_name and worker.wearing_casual,
		"Dress previews workwear after hours without changing the resident")
	town.hud.close_appearance()
	town.home.game_time = town.home.SHOP_OPEN
	town.home.decide(0.0)
	check(not worker.wearing_casual and stand_style in worker.outfit_name,"the operator dons their chosen workwear when the stand reopens")
	town.editor.grab(key)
	var moved := Vector4i(0,8,9,1)
	town.editor.aim(town.editor.center(Vector2i(moved.y,moved.z)))
	town.editor.commit()
	check(town.editor.pieces[moved][2] == id and town.home.stand_worker(id) == worker,"moving a stand keeps the staff assignment")
	town._open_stand(moved)
	town.hud.stand_delete.pressed.emit()
	check(not town.home.stands.has(id) and not town.hud.stand_panel.visible,"deleting from the popup removes the stand")
	check(worker.uniform == -1,"deleting the stand removes the operator's uniform")
	town.editor.undo()
	check(town.home.stands.has(id) and town.home.stand_worker(id) == worker and worker.uniform_style == stand_style,
		"undo restores the stand, worker and selected uniform")
	check(town.home.save_state(),"save stand assignment and clock")
	var legacy := ConfigFile.new()
	if legacy.load(town.home.path) == OK:
		legacy.set_value("stands","workers",{id:worker.resident_id})
		check(legacy.save(town.home.path) == OK,"write a legacy single-worker record")
	var time := town.home.game_time
	town.free()
	town = Town.new()
	town.editor.path = path+".world"
	town.home.path = path+".home"
	town.wardrobe_save_path = path+".wardrobe"
	root.add_child(town)
	check(town.home.stand_worker(id) == town.residents[1] and is_equal_approx(time,town.home.game_time),"reloading preserves the worker, and clock")
	check(town.residents[1].uniform_style == stand_style,"stand uniform reloads with a legacy worker record")
	check(town.home.visitors_today(id) == 1,"reloading preserves today's count for the moved stand")
	check(town.home.graph.paving.has(north) and town.editor.sidewalks.has(south),"the home path and sidewalk remain connected on reload")
	town.editor.tool = "Road"
	town.editor.start_road(town.editor.center(Vector2i(3,7)))
	town.editor.extend_road(town.editor.center(Vector2i(16,7)))
	town.editor.commit()
	town.editor.home_template(Vector2i(7,1))
	town.home.move_in(town.residents[0])
	town.editor.home_template(Vector2i(13,1))
	town._create_resident(town.home.free_beds()[0],"Sandy","ecc38e",0,0)
	town.set_view(Town.View.TOWN)
	town._open_stand(moved)
	town.home.game_time = town.home.DAY
	town._update_stand()
	check("Visitors today · 0" in town.hud.stand_status.text,"the count resets at the next in-game midnight")
	town.home.game_time = town.home.DAY+town.home.SHOP_OPEN+town.home.Routine.MORNING_WINDOW
	var picker := town.hud.stand_picker
	town.hud.stand_staff.toggle.pressed.emit()
	var sandy := town.residents[3]
	check(picker.buttons_by_target[sandy].is_visible_in_tree() and picker.rows.size() == town.residents.size(),
		"the operator roster lists every resident")
	picker.buttons_by_target[sandy].pressed.emit()
	check(town.home.stand_worker(id) == town.residents[1] and town.hud.resident_dialog.visible,"replacing an operator requires confirmation")
	town.hud.resident_confirm.pressed.emit()
	check(town.home.stand_worker(id) == sandy,"confirming replaces the selected operator")
	town.hud.stand_staff.staff_add.pressed.emit()
	picker.buttons_by_target[town.residents[0]].pressed.emit()
	check(town.home.workplace_staff(id) == [sandy,town.residents[0]],"adding a backup operator keeps the earlier operator")
	check(town.home.called_worker(id) == null,"two assigned workers are free when the cart has no customers")
	var child := town.residents[2]
	var clover_bed: String = town.home.routines[town.residents[1]].bed_id
	check(town.home.assign_bed(child,clover_bed) and town.home.has_reachable_bed(child)
		and not town.home.assign_stand(id,child),"a child with a reachable bed cannot operate a stand")

	var cart := Vector4i(0,15,11,1)
	var bench_key := Vector4i(0,13,12,1)
	for placement: Array in [["Fast food cart",cart],["Bench",bench_key]]:
		town.editor.tool = placement[0]
		var at: Vector4i = placement[1]
		town.editor.aim(town.editor.center(Vector2i(at.y,at.z)))
		town.editor.commit()
	var cart_id: String = town.editor.pieces[cart][2]
	visitor = town.residents[0]
	guest_routine = town.home.routines[visitor]
	for action: String in guest_routine.queue.duplicate():
		guest_routine.cancel(action)
	guest_routine.needs.Hunger = 45.0
	check(town.home.assign_stand(cart_id,town.residents[3]),"assign a worker to the fast food cart")
	town.select_index(0)
	town._open_stand(cart)
	town.hud.stand_visit.pressed.emit()
	for frame in 1400:
		await physics_frame
		if is_instance_valid(guest_routine.food):
			break
	var bench: Node3D = town.editor.nodes[bench_key]
	check(is_instance_valid(guest_routine.food) and guest_routine.food.name == "TakeawayBag"
		and not visitor.sitting and guest_routine.slot.get("key") == bench_key,"the cart hands over a bag for the walk to the bench")
	if is_instance_valid(guest_routine.food):
		check(guest_routine.food.global_position.distance_to(visitor.arms[1].to_global(guest_routine.BAG_HAND)) < .03,
			"the takeaway handle stays in the carrying paw")
	check(town.home.called_worker(cart_id) == null and town.home.visitors_today(cart_id) == 1
		and guest_routine.needs.Hunger < 45.0,"pickup releases the worker and leaves hunger for the meal")
	check(not town.home.bench_seat_free(bench,guest_routine.slot.get("bench_index",-1)),"the customer reserves their bench seat on the way")
	check(town.home.save_state(),"save while the customer is carrying takeaway")
	town.free()
	town = Town.new()
	town.editor.path = path+".world"
	town.home.path = path+".home"
	town.wardrobe_save_path = path+".wardrobe"
	root.add_child(town)
	visitor = town.residents[0]
	guest_routine = town.home.routines[visitor]
	for frame in 600:
		await physics_frame
		if visitor.sitting:
			break
	check(visitor.sitting and guest_routine.slot.get("key") == bench_key and is_instance_valid(guest_routine.takeaway_bite),
		"after reload the customer sits on the bench and eats")
	var bench_id := town.home.amenity_id(bench_key)
	check(town.home.amenity_uses.get(bench_id,0) == 1,"a takeaway counts when the customer sits")
	check(town.home.save_state(),"save while the takeaway customer is seated")
	town.free()
	town = Town.new()
	town.editor.path = path+".world"
	town.home.path = path+".home"
	town.wardrobe_save_path = path+".wardrobe"
	root.add_child(town)
	visitor = town.residents[0]
	guest_routine = town.home.routines[visitor]
	for frame in 600:
		await physics_frame
		if visitor.sitting:
			break
	check(visitor.sitting and town.home.amenity_uses.get(bench_id,0) == 1,"resuming the same takeaway on the same bench does not add a use")
	for frame in 300:
		await physics_frame
		if guest_routine.needs.Hunger >= 99.0:
			break
	check(guest_routine.needs.Hunger >= 99.0 and not visitor.sitting and not is_instance_valid(guest_routine.food)
		and town.home.visitors_today(cart_id) == 1,"finishing the meal clears the bag and frees the seat without another order")

	var boba_cart := Vector4i(0,19,12,1)
	town.editor.tool = town.Facilities.BOBA_CART
	town.editor.aim(town.editor.center(Vector2i(boba_cart.y,boba_cart.z)))
	town.editor.rotate_piece()
	town.editor.commit()
	var boba_id: String = town.editor.pieces[boba_cart][2]
	check(town.home.assign_stand(boba_id,town.residents[3]),"assign a worker to the boba cart")
	town.select_index(0)
	town._open_stand(boba_cart)
	check(town.hud.stand_visit.text == "Buy boba as "+visitor.resident_name and not town.hud.stand_visit.disabled,
		"the staffed cart panel offers a boba order")
	town.hud.stand_visit.pressed.emit()
	for frame in 1400:
		await physics_frame
		if guest_routine.boba_order != null:
			break
	check(guest_routine.boba_order != null,"the cart panel sends the customer for a freshly made boba")
	if guest_routine.boba_order != null:
		var unfinished: Node3D = guest_routine.boba_order.cup
		var pitcher: Node3D = guest_routine.boba_order.pitcher
		guest_routine.cancel(town.home.Routine.VISIT+boba_id)
		await physics_frame
		await physics_frame
		check(not is_instance_valid(unfinished) and not is_instance_valid(pitcher) and guest_routine.boba_order == null
			and town.home.called_worker(boba_id) == null,"canceling during preparation clears the props and releases the operator")
	town.residents[3].set_body_shape(Vector2.ONE*visitor.BODY_SHAPE_MAX)
	visitor.set_body_shape(Vector2.ONE*visitor.BODY_SHAPE_MAX)
	town.set_view(Town.View.PLAY)
	visitor.position = town.home.stands[boba_id].front
	check(town.interaction_label() == "Buy boba","the cart offers a boba order")
	town.interact()
	var phases: Array[String] = []
	var prepared_cup: Node3D
	var phase_start := Vector3.ZERO
	var poured := false
	var shook := false
	var seal_height := 0.0
	var pressed := false
	var handed_over := false
	var last_offer := Vector3.ZERO
	worker_routine = town.home.routines[town.residents[3]]
	var worker_head: MeshInstance3D = worker_routine.resident.head_space.get_node("Head")
	var customer_head: MeshInstance3D = visitor.head_space.get_node("Head")
	var head_vertices: PackedVector3Array = customer_head.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var cart_space: Transform3D = town.editor.nodes[boba_cart].global_transform.affine_inverse()
	var closest_heads := INF
	for frame in 1400:
		await physics_frame
		var order = guest_routine.boba_order
		var received: bool = guest_routine.queue.has(town.home.Routine.BOBA_WALK)
		if order == null and not received:
			continue
		closest_heads = minf(closest_heads,head_gap(head_vertices,cart_space*worker_head.global_transform,
			cart_space*customer_head.global_transform))
		if received:
			break
		var phase: String = worker_routine.message
		if phases.is_empty() or phase != phases.back():
			phases.append(phase)
			phase_start = order.cup.global_position
			check(town.home.called_worker(boba_id) == town.residents[3] and guest_routine.service_call == boba_id,
				"the operator stays with the order while working on it")
		match phase:
			"Pouring milk tea":
				prepared_cup = order.cup
				var fill: float = order.cup.get_node("Tea").scale.y
				poured = poured or (order.stream.is_visible_in_tree() and fill > .15 and fill < .85
					and not order.cup.get_node("Seal").visible)
			"Shaking the boba":
				shook = shook or phase_start.distance_to(order.cup.global_position) > .05
			"Sealing the cup":
				var seal: Node3D = order.cup.get_node("Seal")
				if seal.is_visible_in_tree():
					seal_height = maxf(seal_height,seal.position.y)
					pressed = pressed or seal_height - seal.position.y > .02
			"Handing over the boba":
				last_offer = order.cup.global_position
				handed_over = handed_over or phase_start.distance_to(last_offer) > .18
	check(phases == ["Pouring milk tea","Shaking the boba","Sealing the cup","Handing over the boba"],
		"boba preparation phases play in order: %s" % str(phases))
	check(poured,"the visible stream fills the open cup")
	check(shook,"the cup moves during shaking")
	check(pressed,"the seal visibly lowers onto the cup")
	check(handed_over,"the cup travels across the rotated counter during handoff")
	check(closest_heads >= .30,"the capybaras keep a visible gap across the counter at their closest point (%.3f)" % closest_heads)
	var cup: Node3D = guest_routine.food
	var pickup := visitor.position
	check(is_instance_valid(cup) and cup == prepared_cup and cup.name == "BobaCup" and cup.get_parent() == visitor.arms[1]
		and last_offer.distance_to(cup.global_position) < .10 and town.home.called_worker(boba_id) == null,
		"boba pickup transfers the same cup into the customer's paw without a jump and releases staff")
	var walked := false
	for frame in 120:
		await physics_frame
		walked = walked or visitor.position.distance_to(pickup) > 1.0
	check(walked and is_instance_valid(cup) and guest_routine.food == cup and not visitor.sitting,
		"the customer walks away with the same cup")
	town.stick = Vector2(.7,0)
	await physics_frame
	await physics_frame
	check(is_instance_valid(cup) and guest_routine.food == cup,"manual movement keeps the cup in hand")
	town.stick = Vector2.ZERO
	var remaining: float = guest_routine.boba_remaining
	check(remaining > 0.0 and remaining < town.home.Routine.BOBA_SECONDS and town.home.save_state(),"save during the boba walk")
	town.free()
	town = Town.new()
	town.editor.path = path+".world"
	town.home.path = path+".home"
	town.wardrobe_save_path = path+".wardrobe"
	root.add_child(town)
	visitor = town.residents[0]
	guest_routine = town.home.routines[visitor]
	check(town.home.stand_worker(boba_id) == town.residents[3] and is_equal_approx(guest_routine.boba_remaining,remaining)
		and is_instance_valid(guest_routine.food) and guest_routine.food.get_parent() == visitor.arms[1],
		"reloading restores the staffed cart and the remaining walk with the cup")
	var lifted := false
	var sips := 0
	var empty_cup: Node3D = guest_routine.food
	var dropped := false
	var empty_frames := 0
	var empty_start := Vector3.ZERO
	for frame in 2400:
		await physics_frame
		if guest_routine.boba_remaining == 0.0:
			empty_frames += 1
			if empty_frames == 1:
				empty_start = visitor.position
				town.stick = Vector2(.7,0)
			elif empty_frames == 12:
				town.stick = Vector2.ZERO
				check(visitor.position.distance_to(empty_start) > .03,"manual movement carries the empty cup before disposal resumes")
		if is_instance_valid(empty_cup):
			if empty_cup.get_parent().name == &"CupBin":
				dropped = true
			var mouth := visitor.head_space.to_global(visitor.head_point(.025,1.015))
			var near_mouth := empty_cup.to_global(Vector3(.035,.210,0)).distance_to(mouth) < .03
			if near_mouth and not lifted:
				sips += 1
			lifted = near_mouth
		if not guest_routine.queue.has(town.home.Routine.BOBA_WALK):
			break
	check(sips >= 2 and dropped,"the customer repeatedly sips and drops the same cup into the cart bin")
	check(guest_routine.boba_remaining == 0.0 and not is_instance_valid(guest_routine.food)
		and town.home.visitors_today(boba_id) == 1,"the walk finishes and removes the cup without ordering again")

	DirAccess.remove_absolute(town.editor.path)
	DirAccess.remove_absolute(town.home.path)
	DirAccess.remove_absolute(town.wardrobe_save_path)
	print("Stand failures: ",failures)
	quit(int(failures > 0))
