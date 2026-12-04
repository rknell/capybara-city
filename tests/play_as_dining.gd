extends "res://tests/outings.gd"

func run() -> void:
	for variant in ["restaurant-solo","restaurant-pair","sushi-belt","sushi-robot","cafe-solo","cafe-pair"]:
		await dining_visit(variant)
	print("Play As dining failures: ",failures)
	quit(int(failures != 0))

func dining_visit(variant: String) -> void:
	path = "user://play-as-dining-%s-%s" % [OS.get_process_id(),variant]
	var town := open_town()
	var editor := town.editor
	var home := town.home
	var paired := variant.ends_with("pair")
	var kind := Facilities.CAFE if variant.begins_with("cafe") else Facilities.SUSHI if variant.begins_with("sushi") else Facilities.RESTAURANT
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(-24,7)))
	editor.extend_road(editor.center(Vector2i(14,7)))
	editor.commit()
	for i in 2:
		editor.structure_template(Vector2i(-24+6*i,1),Facilities.HOME)
	town._create_resident(home.free_beds()[0],"Chef","ecc38e",0,0)
	town._create_resident(home.free_beds()[0],"Waiter","f1d29e",0,0)
	var origin := Vector2i.ZERO if kind == Facilities.SUSHI else Vector2i(0,1)
	var id := editor.structure_template(origin,kind)
	var chef := town.residents[3]
	if variant == "sushi-robot":
		var layout := editor.pieces.duplicate()
		layout[Vector4i(0,origin.x,origin.y+3,1)] = [Facilities.SUSHI_ROBOT,0]
		editor.apply(layout)
	for member in town.residents:
		var routine = home.routines[member]
		for action in routine.queue.duplicate(): routine.cancel(action)
	home.game_time = home.RESTAURANT_OPEN+1
	home.decide(0.0)
	home.next_decision = 10000
	var room = home.graph.structure_rooms[id]
	for key in room.fridges: home.set_food(key,home.CAPACITY)
	home.assign_facility(id,chef,true)
	if kind == Facilities.RESTAURANT:
		home.assign_facility(id,town.residents[4],true)
		town.residents[4].position = editor.center(room.waiter_slot.at)
	chef.position = editor.center(home.duty_slot(id).at)
	var guest = home.routines[town.residents[0]]
	var other = home.routines[town.residents[1]]
	guest.relocate(editor.center(origin+Vector2i(2,5)))
	other.relocate(editor.center(origin+Vector2i(1,5)))
	guest.needs.Hunger = 30.0
	other.needs.Hunger = 30.0
	if paired: home.change_friendship(guest.resident,other.resident,3)
	var started: bool = home.start_friendly_visit(guest,id) if paired else guest.visit_facility(id)
	check(started,variant+" starts")
	if not started:
		town.free()
		return
	town.select_index(0)
	town.set_view(Town.View.PLAY)
	var observed := {}
	var source: Node3D
	var plate_at_rest := Vector3.INF
	var used := false
	for frame in 1800:
		await physics_frame
		if not guest.resident.sitting or not is_instance_valid(guest.food):
			if used and guest.visit_id.is_empty(): break
			continue
		used = true
		var plate: Node3D = guest.food
		if not plate.visible:
			if plate.has_meta("delivery_robot"): observed["wait"] = true
			continue
		if plate.has_meta("belt_plate"):
			source = plate.get_meta("belt_plate").get_ref()
			if is_instance_valid(source) and not source.visible: observed["belt"] = true
		if kind == Facilities.SUSHI:
			if guest.timer > 1.0 and guest.timer < 2.0: plate_at_rest = plate.global_position
			if guest.timer < .08 and plate_at_rest.is_finite() and plate.global_position.distance_to(plate_at_rest) > .08:
				observed["cleared plate"] = true
		var morsel := plate.get_node_or_null("CakeSlice" if kind == Facilities.CAFE else "Serving") as Node3D
		var cup := plate.get_node_or_null("CoffeeCup" if kind == Facilities.CAFE else "Drink") as Node3D
		var mouth: Vector3 = guest.mouth_position()
		var food_paw: Node3D = guest.resident.arms[0 if kind == Facilities.CAFE else 1]
		var drink_paw: Node3D = guest.resident.arms[1 if kind == Facilities.CAFE else 0]
		if is_instance_valid(morsel):
			if morsel.visible and morsel.global_position.distance_to(mouth) < .045 and paw_at(food_paw,morsel.global_position):
				observed["bite"] = true
			if not morsel.visible and guest.timer < .25: observed["empty"] = true
		if is_instance_valid(cup):
			var rim := cup.to_global(Vector3(0,.071,-.045) if kind == Facilities.CAFE else Vector3(0,.063,-.026))
			var grip := cup.to_global(Vector3(.095,0,0)) if kind == Facilities.CAFE else cup.global_position
			if rim.distance_to(mouth) < .035 and paw_at(drink_paw,grip): observed["sip"] = true
		if kind == Facilities.RESTAURANT and guest.timer < 4.0:
			var table: Node3D = editor.nodes[Vector4i(0,guest.slot.face.x,guest.slot.face.y,1)]
			var surface: MeshInstance3D = table.get_node("DiningSurface")
			if is_equal_approx(plate.global_position.y-.027,surface.to_global(Vector3.UP*surface.get_aabb().end.y).y):
				observed["table"] = true
		if kind == Facilities.CAFE:
			if is_instance_valid(guest.cake_crumbs) and morsel.scale.x < .40: observed["crumbs"] = true
			var paper := plate.get_node_or_null("Newspaper") as Node3D
			if paper != null and paw_at(food_paw,paper.to_global(Vector3(-.23,-.08,-.012))): observed["paper"] = true
			if paired and not guest.cafe_gossip().is_empty(): observed["speaker"] = true
			if paired and not other.cafe_gossip().is_empty(): observed["reply"] = true
	var required := ["bite","empty"]
	match kind:
		Facilities.CAFE: required += ["sip","crumbs","speaker","reply"] if paired else ["sip","crumbs","paper"]
		Facilities.RESTAURANT: required += ["sip","table"]
		Facilities.SUSHI: required += ["belt" if variant == "sushi-belt" else "wait","cleared plate"]
	for beat: String in required: check(observed.has(beat),variant+" shows "+beat)
	if source != null: check(source.visible and not source.has_meta("claimed_by"),"belt plate returns after the visit")
	check(used and guest.visit_id.is_empty() and guest.food == null and not guest.resident.sitting,variant+" releases the chair and meal")
	town.free()
	await process_frame

func paw_at(arm: Node3D, point: Vector3) -> bool:
	return arm.to_global(Vector3(signf(arm.position.x)*.105,-.39,.065)).distance_to(point) < .065
