extends SceneTree

const Town = preload("res://scripts/town.gd")
const Facilities = Town.Facilities

var path := "user://test-leisure-venues-%s" % OS.get_process_id()
var failures := 0
var town: Town

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func open_town() -> void:
	town = Town.new()
	town.home.path = path+".home"
	town.editor.path = path+".plots"
	town.wardrobe_save_path = path+".wardrobe"
	root.add_child(town)
	town.home.next_decision = 10000.0

func wait_for(condition: Callable, frames := 1500) -> bool:
	for frame in frames:
		if condition.call():
			return true
		await physics_frame
	return false

func done(routine, companion = null) -> bool:
	return routine.queue.is_empty() and (companion == null or companion.queue.is_empty())

func go_together(id: String, first, second) -> bool:
	var home := town.home
	var type := home.facility_type(id)
	first.next_outing.erase(type)
	second.next_outing.erase(type)
	var seats := home.visit_options(id,first.resident)
	if seats.is_empty():
		return false
	first.relocate(town.editor.center(seats[0].at))
	second.relocate(town.editor.center(seats[0].at))
	return home.start_friendly_visit(first,id) and first.outing_partner == second.resident

func run() -> void:
	open_town()
	var editor := town.editor
	var home := town.home
	var first = home.routines[town.residents[0]]
	var second = home.routines[town.residents[1]]
	var child = home.routines[town.residents[2]]
	first.choose_free_time_fun()
	check(done(first),"solo play waits until a resident has been idle for a while")
	check(await wait_for(func(): return first.free_time_elapsed >= 15.0,920),"idle time accumulates during normal simulation")
	for routine in [second,child]:
		routine.social_cooldown = 1.0
		routine.free_time_elapsed = 0.0
	home.controlled = first.resident
	home.next_decision = 0.0
	home.decide(0.0)
	check(done(first),"free-time activities leave the player-controlled resident idle")
	home.controlled = null
	home.next_decision = 0.0
	home.decide(0.0)
	check(first.needs.Boredom > 80.0 and first.queue == ["Play"],"a healthy idle resident plays when no venue is available")
	first.cancel("Play")
	first.choose_free_time_fun()
	check(done(first),"a resident takes a break between self-started fun activities")
	home.next_decision = 10000.0
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(-31,7)))
	editor.extend_road(editor.center(Vector2i(32,7)))
	editor.commit()
	editor.start_road(editor.center(Vector2i(14,20)))
	editor.extend_road(editor.center(Vector2i(22,20)))
	editor.commit()
	var anchors := {
		Facilities.SLIME:Vector2i(15,13),Facilities.BAKERY:Vector2i(-29,0),Facilities.LIBRARY:Vector2i(-20,0),
		Facilities.ARCADE:Vector2i(-11,0),Facilities.POTTERY:Vector2i(-2,0),
		Facilities.GARDEN:Vector2i(-26,13),Facilities.PICNIC:Vector2i(-16,13),
		Facilities.SPRINGS:Vector2i(-6,13),Facilities.PLAYGROUND:Vector2i(5,13)
	}
	var ids := {}
	for type: String in Facilities.LEISURE_VENUES:
		town._build_action("Build")
		town._build_action("Type:"+type)
		check(town.structure_type == type and not town.hud.template_button.visible,type+" is available in the build picker")
		town._build_action("Done")
		ids[type] = editor.structure_template(anchors[type],type)
		check(not ids[type].is_empty(),type+" has a placeable template")
		if ids[type].is_empty():
			quit(1)
			return
	var home_a := editor.structure_template(Vector2i(9,0),Facilities.HOME)
	var home_b := editor.structure_template(Vector2i(17,0),Facilities.HOME)
	check(home.graph.structure_rooms.has(home_a) and home.graph.structure_rooms.has(home_b),"build two homes with beds")
	if not home.graph.structure_rooms.has(home_a) or not home.graph.structure_rooms.has(home_b):
		quit(1)
		return
	var primary_bed: String = home.graph.structure_rooms[home_a].beds.keys()[0]
	check(home.assign_bed(first.resident,primary_bed),"assign pottery display home")
	town._create_resident(town.home.free_beds()[0],"Poppy","ecc38e",0,0)
	var worker: CharacterBody3D = town.residents.back()
	var worker_routine = home.routines[worker]
	town.set_view(Town.View.TOWN)
	for routine in [first,worker_routine]:
		for action in routine.queue.duplicate():
			routine.cancel(action)
	var shelf := Vector2i(12,1)
	editor.tool = "Pottery shelf"
	editor.aim(editor.center(shelf))
	editor.commit()
	var shelf_key := Vector4i(0,shelf.x,shelf.y,1)
	check(editor.pieces.has(shelf_key),"place a pottery shelf at home")
	for type: String in Facilities.LEISURE_VENUES:
		var id: String = ids[type]
		if Facilities.TYPES[type].has("role"):
			check(home.assign_facility(id,worker,true),"assign staff to "+type)
		check(home.facility_ready(id),type+" template is ready with required fixtures")
		if not home.facility_ready(id):
			printerr(home.building_checklist(id,type))
		if Facilities.TYPES[type].has("role"):
			check(home.assign_facility(id,worker,false),"remove test staff from "+type)
	if failures > 0:
		quit(1)
		return

	home.change_friendship(first.resident,second.resident,3)
	var bakery: String = ids[Facilities.BAKERY]
	home.assign_facility(bakery,worker,true)
	worker.position = editor.center(home.duty_slot(bakery).at)
	var counter := home.visit_slot(bakery,first.resident)
	first.relocate(editor.center(counter.at))
	first.start_outing(bakery,counter)
	check(await wait_for(func(): return done(first)) and home.leisure.count(first.resident,"pastries") == 2,"bakery hands over two takeaway pastries")
	first.choose_activity()
	check(first.visit_id == Facilities.PASTRIES and first.outing_partner == second.resident,"takeaway pastries prompt an outdoor meal with a friend")
	check(await wait_for(func(): return first.resident.sitting and second.resident.sitting),"pastry guests sit outdoors")
	var crust_bites := {}
	var last_bites := {}
	var served := false
	for frame in 440:
		await physics_frame
		for diner in [first,second]:
			if not is_instance_valid(diner.food) or diner.food.name != &"BakeryPastry": continue
			var end := diner.food.get_node("TornEnd") as Node3D
			var roll := diner.food.get_node("Roll") as Node3D
			var mouth: Vector3 = diner.mouth_position()
			if end.visible and end.global_position.distance_to(mouth) < .05: crust_bites[diner] = true
			if roll.visible and roll.global_position.distance_to(mouth) < .05: last_bites[diner] = true
			if diner.resident.resident_id > diner.outing_partner.resident_id and diner.timer > 3.7:
				served = served or roll.global_position.distance_to(diner.outing_partner.position+Vector3.UP*.7) < roll.global_position.distance_to(diner.resident.position+Vector3.UP*.7)
		if done(first,second): break
	check(served and crust_bites.size() == 2 and last_bites.size() == 2,"the second serving starts with the giver and each friend eats the torn crust and last bite")
	check(done(first,second) and home.leisure.count(first.resident,"pastries") == 0,"the shared meal consumes both pastries")

	var library: String = ids[Facilities.LIBRARY]
	home.assign_facility(library,worker,true)
	worker.position = editor.center(home.duty_slot(library).at)
	check(go_together(library,first,second),"friends reserve adjacent library reading chairs")
	check(await wait_for(func(): return first.message.begins_with("Reading") and second.message.begins_with("Reading")),"friends read together")
	var page_contacts := {}
	for frame in 145:
		await physics_frame
		for reader in [first,second]:
			if not is_instance_valid(reader.food): continue
			var page: Node3D = reader.food.get_node("Page")
			var board: Node3D = reader.food.get_node("Cover")
			if board.rotation.z > .15 or page.rotation.z < .35 or page.rotation.z > 2.7: continue
			var paw: Vector3 = reader.resident.arms[1].to_global(Vector3(.105,-.39,.065))
			if paw.distance_to(page.to_global(Vector3(.132,.008,.060))) < .045:
				page_contacts[reader] = true
	check(page_contacts.size() == 2,"both readers turn a separate leaf with a paw while their books stay open")
	check(await wait_for(func(): return done(first,second)),"the reading visit completes")
	var book: Dictionary = home.visit_options(library,first.resident,false,"Bookshelf")[0]
	first.relocate(editor.center(book.at))
	town.select_index(0)
	town.set_view(Town.View.PLAY)
	check(town.fixture_interaction(book.key,book.at,book.face,library,"").get("action") == "Leisure","bookshelf offers borrowing from Play as")
	first.use_leisure_fixture(library,book)
	check(await wait_for(func(): return done(first)) and home.leisure.inventory(first.resident).get("book",false),"a borrowed library book enters inventory")
	first.use_leisure_fixture(library,book)
	check(await wait_for(func(): return done(first)) and not home.leisure.inventory(first.resident).get("book",false),"return the book")
	first.use_leisure_fixture(library,book)
	await wait_for(func(): return done(first))
	town.set_view(Town.View.TOWN)
	var story := home.visit_slot(library,child.resident)
	check(story.get("activity") == "Story rug","children choose the story rug")
	child.relocate(editor.center(story.at))
	child.start_outing(library,story)
	check(await wait_for(func(): return child.message == "Listening to story time"),"a child listens to story time")
	var shown_to_child := false
	for frame in 200:
		await physics_frame
		if not is_instance_valid(worker_routine.food) or not worker_routine.food.visible: continue
		var page: Node3D = worker_routine.food.get_node("Page")
		if page.rotation.z < .4 or page.rotation.z > 1.9: continue
		var toward_child := worker.global_position.direction_to(child.resident.global_position)
		var paw: Vector3 = worker_routine.resident.arms[1].to_global(Vector3(.105,-.39,.065))
		shown_to_child = shown_to_child or (worker_routine.food.global_basis.y.dot(toward_child) > .45 and paw.distance_to(page.to_global(Vector3(.135,.01,.065))) < .05 and child.resident.head_joint.rotation.x < -.08)
	check(shown_to_child,"the librarian turns a page toward the child while the child looks up")
	await wait_for(func(): return done(child))

	var garden: String = ids[Facilities.GARDEN]
	check(home.recycling.local_piles.get(garden,{}).get("compost") is Node3D
		and home.recycling.compost_available(garden) == 1,"the garden starts with a visible compost pile")
	for stage in 3:
		check(go_together(garden,first,second),"friends share the raised bed for stage %d" % stage)
		check(await wait_for(func(): return (first.message.begins_with(home.Leisure.GARDEN_ACTIONS[stage]) and second.message.begins_with(home.Leisure.GARDEN_ACTIONS[stage]))),"both friends participate in garden stage %d" % stage)
		check(await wait_for(func(): return done(first,second)),"garden activity completes")
		check(home.recycling.compost_available(garden) == int(stage == 2),
			"planting uses compost and harvesting replenishes it")
	check(home.leisure.count(first.resident,"produce") == 2 and home.leisure.count(second.resident,"produce") == 2,"both gardeners take home produce")
	first.request("Eat")
	check(await wait_for(func(): return first.message == "Eating garden vegetables"),"garden produce can be eaten")
	check(await wait_for(func(): return done(first)) and home.leisure.count(first.resident,"produce") == 1,"eating uses one portion")

	var arcade: String = ids[Facilities.ARCADE]
	check(go_together(arcade,first,second),"friends reserve both controls of the same arcade cabinet")
	check(await wait_for(func(): return done(first,second)), "finish the cabinet game")
	var team: String = home.friendship_key(first.resident,second.resident)
	check(home.leisure.scores.get(arcade,{}).get(team,0) > 0,"save a shared team high score")
	home.leisure.add(first.resident,"tokens",1)
	var counter_seat: Dictionary = home.visit_options(arcade,first.resident,false,"Prize counter")[0]
	first.relocate(editor.center(counter_seat.at))
	first.use_leisure_fixture(arcade,counter_seat)
	var prize_counter: Node3D = editor.nodes[counter_seat.key]
	var display := prize_counter.get_node("DisplayPrize") as Node3D
	var token_tray := prize_counter.get_node("TokenTray") as Node3D
	check(await wait_for(func():
		if not is_instance_valid(first.food): return false
		var token: Node3D = first.food.get_node("Token")
		return token.visible and token.global_position.distance_to(token_tray.global_position) < .035),"the token reaches the tray")
	check(await wait_for(func():
		if not is_instance_valid(first.food): return false
		var toy: Node3D = first.food.get_node("Prize")
		return toy.visible and not display.visible and toy.global_position.distance_to(display.global_position) > .12),"the prize lifts off its display")
	check(await wait_for(func(): return done(first)) and display.visible,"the prize counter runs without staff")
	check(home.leisure.count(first.resident,"tokens") == 0 and home.leisure.count(first.resident,"prizes") == 1,"a legacy arcade token can still be redeemed")

	town.pick_resident(first.resident)
	town.set_view(Town.View.PLAY)
	check(town.interaction_label() == "Check prize counter","the empty-handed resident can check the price")
	town.interact()
	check(first.message == "A prize costs one token" and home.leisure.count(first.resident,"prizes") == 1 and home.leisure.count(first.resident,"tokens") == 0,"checking without a token leaves the prize on display")
	town.set_view(Town.View.TOWN)
	var picnic: String = ids[Facilities.PICNIC]
	var picnic_anchor: Vector2i = anchors[Facilities.PICNIC]
	first.relocate(editor.center(Vector2i(-24,7)))
	second.relocate(editor.center(picnic_anchor+Vector2i(0,1)))
	check(home.start_friendly_visit(first,picnic) and first.outing_partner == second.resident,
		"friends reserve places at the same picnic table")
	var grills: Array = home.graph.structure_rooms[picnic].service_slots[Facilities.BARBECUE]
	var grill_key: Vector4i = grills[0].key
	check(grills.size() == 2 and editor.cells(grill_key,editor.pieces[grill_key]).size() == 2,
		"the barbecue occupies two tiles and provides two cooking stations")
	check(await wait_for(func(): return second.message == "Grilling mushrooms and sausages"),
		"the first arrival cooks even when their friend started the outing")
	var grill: Node3D = editor.nodes[grill_key]
	check(grill.find_children("BarbecueFood*","Node3D",false,false).size() == 1,
		"one capybara cooks the shared meal")
	var tong_contacts := {}
	for frame in 180:
		await physics_frame
		for i in [2,5]:
			var piece: Node3D = second.picnic_cooking.get_child(i)
			if piece.visible and piece.position.y > (.13 if i == 2 else .16) and second.food.to_global(Vector3(0,0,.275)).distance_to(piece.global_position) < .055:
				tong_contacts[i] = true
	check(tong_contacts.size() == 2,"the tongs lift each food item from the grate")
	check(second.picnic_serving.get_child(1).visible and second.picnic_serving.get_child(2).visible,"both cooked portions reach the plate")
	check(not first.outing_arrived and is_instance_valid(second.picnic_cooking),
		"the cook is still grilling after three seconds while the guest walks over")
	check(await wait_for(func(): return first.resident.sitting and first.message == "Waiting for barbecue food"),
		"the second arrival sits at the table without a plate")
	check(await wait_for(func(): return first.resident.sit_elapsed >= first.resident.sit_duration*.5,30)
		and is_instance_valid(second.picnic_cooking),"the cook stays at the grill as the guest sits down")
	check(not is_instance_valid(first.food),"the guest waits for the cook to bring the meal")
	check(await wait_for(func(): return (first.timer > 0 and second.timer > 0 and is_instance_valid(first.food)
		and is_instance_valid(second.food) and first.resident.sitting and second.resident.sitting
		and first.resident.sit_elapsed >= first.resident.sit_duration and second.resident.sit_elapsed >= second.resident.sit_duration)),
		"both capybaras eat after the cook brings the food")
	var between_diners: Vector3 = second.resident.position-first.resident.position
	var across := between_diners.normalized()
	check(between_diners.length() >= 1.55
		and first.resident.visual.basis.z.normalized().dot(across) > .99
		and second.resident.visual.basis.z.normalized().dot(-across) > .99,
		"diners have room to face each other across the table")
	check(grill.find_children("BarbecueFood*","Node3D",false,false).is_empty(),"food clears from the grill when the cook leaves")
	var tasted := {}
	for frame in 1200:
		await physics_frame
		if done(first,second): break
		if not is_instance_valid(second.food) or not second.resident.sitting: continue
		for i in [1,2]:
			var bite: Node3D = second.food.get_child(i)
			if bite.visible and bite.global_position.distance_to(second.mouth_position()) < .04 and second.food.global_position.distance_to(second.mouth_position()) > .15:
				tasted[i] = true
	check(tasted.size() == 2,"each bite reaches the muzzle while the diner holds the plate below")
	check(done(first,second) and home.leisure.count(first.resident,"produce") == 0,"picnic uses carried garden produce")

	var pottery: String = ids[Facilities.POTTERY]
	var cafe := editor.structure_template(Vector2i(25,0),Facilities.CAFE)
	check(home.graph.structure_rooms.has(cafe),"build a café for pottery deliveries · " + editor.status)
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(25,20)))
	editor.extend_road(editor.center(Vector2i(38,20)))
	editor.commit()
	var staff_home := editor.structure_template(Vector2i(32,13),Facilities.HOME)
	if not home.graph.structure_rooms.has(staff_home) or home.graph.structure_rooms[staff_home].beds.is_empty():
		check(false,"build a reachable bed for the pottery receiver")
		quit(1)
		return
	var staff_bed: String = home.graph.structure_rooms[staff_home].beds.keys()[0]
	town._create_resident(staff_bed,"Hazel","b99273",0,0)
	var receiver = home.routines[town.residents.back()]
	check(home.assign_facility(cafe,receiver.resident,true),"assign a barista to receive pottery")
	var kiln_slot: Dictionary = home.graph.structure_rooms[pottery].slots["Kiln"]
	var kiln: Node3D = editor.nodes[kiln_slot.key]
	check(editor.cells(kiln_slot.key,editor.pieces[kiln_slot.key]).size() == 4,"the kiln occupies four tiles")
	home.assign_facility(pottery,worker,true)
	worker.position = editor.center(home.duty_slot(pottery).at)
	check(go_together(pottery,first,second),"friends reserve adjacent pottery wheels")
	check(await wait_for(func(): return first.pottery != null and second.pottery != null),"both classmates begin pottery")
	if first.pottery == null or second.pottery == null or not home.graph.structure_rooms.has(cafe):
		quit(1)
		return
	check(first.pottery.failures in [2,3,4,5] and second.pottery.failures in [2,3,4,5],"pottery starts with two to five failures")
	var cup_visit = first.pottery
	var pot_visit = second.pottery
	first.pottery.shape = "cup"
	first.pottery.failures = 2
	second.pottery.shape = "pot"
	second.pottery.failures = 5
	var cup_failures := {}
	var pot_failures := {}
	var seen := {}
	check(await wait_for(func():
		if is_instance_valid(cup_visit.prop):
			var parent: Node3D = cup_visit.prop.get_parent()
			if parent.name == &"Turntable" and absf(parent.rotation.y) > .2:
				seen["clay on spinning wheel"] = true
				var grips := 0
				for arm: Node3D in first.resident.arms:
					var side := signf(arm.position.x)
					var palm := arm.to_global(Vector3(side*.105,-.39,.065))
					if palm.distance_to(cup_visit.prop.global_position) < .155: grips += 1
				if grips == 2: seen["both paws shaping"] = true
			if cup_visit.step == cup_visit.Step.FIRE and cup_visit.elapsed > 4.57 and cup_visit.elapsed < 4.96:
				var kiln_shelf := kiln.get_node("KilnShelf") as Node3D
				var carry_at: Vector3 = first.resident.visual.to_global(cup_visit.HOLD)
				if cup_visit.prop.global_position.distance_to(kiln_shelf.global_position) > .045 and cup_visit.prop.global_position.distance_to(carry_at) > .04: seen["retrieving the glazed cup"] = true
		for routine in [first,second]:
			var message: String = routine.message
			if message.begins_with("The clay collapsed!"):
				var attempts: Dictionary = cup_failures if routine == first else pot_failures
				attempts[message] = true
			seen[message] = true
		return done(first,second),3600),"both classmates finish their own pottery")
	var cafe_counter: Dictionary = home.graph.structure_rooms[cafe].cafe_counter
	check(cup_failures.size() == 2 and pot_failures.size() == 5 and seen.has("Taking clay from the box")
		and seen.has("Carrying clay to the wheel") and seen.has("clay on spinning wheel"),"clay is carried to the spinning wheels and each classmate fails their own attempts")
	check(seen.has("both paws shaping"),"both paws shape the clay on the wheel")
	check(seen.has("retrieving the glazed cup"),"the glazed cup travels back out of the kiln")
	check(seen.has("Firing the cup") and seen.has("Firing the pot") and kiln.get_node("KilnDoor").rotation.y == 0.0,
		"both shapes go through the kiln and the door closes after firing")
	check(cup_visit.outcome == "Delivered a cup to the Café","the fired cup is carried to the café")
	check(await wait_for(func(): return receiver.message == "Putting the pottery under the counter")
		and await wait_for(func(): return not editor.nodes[cafe_counter.key].has_node("PotteryCup")),
		"the barista takes the cup and puts it under the counter")
	check(seen.has("The pot exploded in the kiln!") and seen.has("Putting the broken clay in the bin")
		and pot_visit.outcome.ends_with("The shards are in the bin.") and home.leisure.count(second.resident,"pots") == 0,
		"the pot bursts and its shards go to the bin")
	var restaurant := editor.structure_template(Vector2i(31,0),Facilities.RESTAURANT)
	check(home.graph.structure_rooms.has(restaurant),"build a restaurant for a pottery delivery · " + editor.status)
	if home.graph.structure_rooms.has(restaurant):
		check(home.assign_facility(restaurant,receiver.resident,true),"assign a chef to receive pottery")
		var old_time := home.game_time
		home.game_time = home.CAFE_CLOSE+1.0
		home.update_shop_locks()
		var wheels := home.visit_options(pottery,first.resident)
		check(not wheels.is_empty(),"a solo potter can reserve a wheel")
		if not wheels.is_empty():
			first.relocate(editor.center(wheels[0].at))
			first.start_outing(pottery,wheels[0])
			if await wait_for(func(): return first.pottery != null):
				var plate_visit = first.pottery
				plate_visit.shape = "plate"
				plate_visit.failures = 2
				var restaurant_counter: Dictionary = home.graph.structure_rooms[restaurant].slots[Facilities.SERVICE_COUNTER]
				check(await wait_for(func(): return done(first),3600) and plate_visit.outcome == "Delivered a plate to the Restaurant"
					and editor.nodes[restaurant_counter.key].has_node("PotteryPlate"),"a fired plate is delivered to the restaurant while the café is closed")
				check(await wait_for(func(): return receiver.message == "Putting the pottery under the counter")
					and await wait_for(func(): return not editor.nodes[restaurant_counter.key].has_node("PotteryPlate")),
					"the restaurant chef takes the plate and puts it under the counter")
			else:
				check(false,"the solo potter starts shaping clay")
		check(home.assign_facility(restaurant,receiver.resident,false),"leave the restaurant unstaffed")
		wheels = home.visit_options(pottery,first.resident)
		check(not wheels.is_empty(),"a potter can start a second visit")
		if not wheels.is_empty():
			first.relocate(editor.center(wheels[0].at))
			first.start_outing(pottery,wheels[0])
			if await wait_for(func(): return first.pottery != null):
				var shelf_visit = first.pottery
				shelf_visit.shape = "plate"
				shelf_visit.failures = 2
				var studio_shelf: Dictionary = home.graph.structure_rooms[pottery].slots["Pottery shelf"]
				var shelf_model: Node3D = editor.nodes[studio_shelf.key]
				check(await wait_for(func(): return done(first)) and shelf_visit.outcome == "Left the plate on the pottery shelf",
					"with no staffed venue open, the plate goes to the studio shelf · %s / %s" % [shelf_visit.outcome,first.message])
				var plate := shelf_model.get_node_or_null("PotteryPlate/Ceramic") as MeshInstance3D
				check(plate != null and plate.mesh is ArrayMesh and plate.mesh.get_aabb().size.y > .04,
					"the shelved plate uses the raised-rim ceramic mesh")
				home.leisure.stage_pottery(first.resident,pottery,studio_shelf.key,"cup")
				home.leisure.stage_pottery(first.resident,pottery,studio_shelf.key,"plate")
				var needs_before_delivery := {}
				for routine in home.routines.values():
					needs_before_delivery[routine] = routine.needs.duplicate()
				first.relocate(editor.center(anchors[Facilities.POTTERY]+Vector2i(2,5)))
				check(not await wait_for(func(): return first.pottery != null,80)
					and shelf_model.has_node("PotteryPlate") and shelf_model.has_node("PotteryCup"),
					"the dishes wait together on the shelf for a staffed venue")
				check(home.assign_facility(restaurant,receiver.resident,true),"staff the restaurant for shelf pickups")
				var potter_id: String = first.resident.resident_id
				var picked_up := func(): return home.leisure.pottery_pickups.get(potter_id,[]).size() == 3
				check(await wait_for(picked_up,1500) and not shelf_model.has_node("PotteryPlate") and not shelf_model.has_node("PotteryCup"),
					"the potter picks up the full mixed batch after the restaurant opens")
				first.cancel(first.POTTERY_DELIVERY)
				check(shelf_model.has_node("PotteryCup") and shelf_model.has_node("PotteryPlate1"),
					"an interrupted pickup restores the cup and both plates")
				check(await wait_for(picked_up,1500),"the potter retrieves the full batch again")
				var delivery = first.pottery
				var delivered := func(): return not home.leisure.pottery_orders.has(potter_id)
				check(await wait_for(delivered,3600) and first.message == "Delivered 3 dishes to the Restaurant"
					and not shelf_model.has_node("PotteryPlate") and not shelf_model.has_node("PotteryCup"),
					"the potter delivers all three dishes in one trip")
				var batch_counter: Dictionary = home.graph.structure_rooms[restaurant].slots[Facilities.SERVICE_COUNTER]
				var tray: Node3D = editor.nodes[batch_counter.key].get_node_or_null("PotteryTray")
				check(delivery != null and delivery.orders.size() == 3 and tray != null
					and tray.has_node("Cup0") and tray.has_node("Plate0") and tray.has_node("Plate1"),
					"the delivered tray shows all three pieces")
				check(await wait_for(func(): return not editor.nodes[batch_counter.key].has_node("PotteryTray")),
					"the chef puts away the full mixed batch")
				for routine in needs_before_delivery:
					routine.needs.assign(needs_before_delivery[routine])
			else:
				check(false,"the second solo visit starts shaping clay")
		home.game_time = old_time
		home.update_shop_locks()
	var sushi := editor.structure_template(Vector2i(25,13),Facilities.SUSHI)
	check(home.graph.structure_rooms.has(sushi) and home.assign_facility(sushi,receiver.resident,true),"build and staff a sushi train · " + editor.status)
	var sushi_shelf: Dictionary = home.graph.structure_rooms[pottery].slots["Pottery shelf"]
	var sushi_needs: Dictionary = first.needs.duplicate()
	var companion_needs: Dictionary = second.needs.duplicate()
	first.relocate(editor.center(sushi_shelf.at))
	home.leisure.stage_pottery(first.resident,pottery,sushi_shelf.key,"cup")
	check(await wait_for(func(): return first.message == "Delivered a cup to the Sushi train",3600),
		"the potter takes a shelved cup to the sushi train · " + first.message)
	var sushi_dropoff: Dictionary = home.leisure.pottery_dropoff(sushi)
	check(not sushi_dropoff.is_empty() and sushi_dropoff.prop.name == &"PotteryCup"
		and await wait_for(func(): return receiver.message == "Putting the pottery under the counter")
		and await wait_for(func(): return home.leisure.pottery_dropoff(sushi).is_empty()),
		"the sushi chef takes the cup and puts it under the counter")
	first.needs.assign(sushi_needs)
	second.needs.assign(companion_needs)
	home.leisure.add(first.resident,"pots",1)
	home.leisure.sync_art()
	check(editor.nodes[shelf_key].get_node("ActivityItems").get_child_count() >= 2,"legacy pots still display on the home shelf")

	var springs: String = ids[Facilities.SPRINGS]
	var springs_anchor: Vector2i = anchors[Facilities.SPRINGS]
	var springs_gate := Vector4i(0,springs_anchor.x+2,springs_anchor.y,3)
	check(editor.outdoor_areas[springs].size() == 30 and not editor.pieces.has(springs_gate)
		and home.facility_configured(springs),"the springs template opens without fencing")
	var perimeter := editor.fence_perimeter(editor.outdoor_site(springs_anchor))
	perimeter[springs_gate] = [editor.GATES[1],0,true]
	editor.apply(editor.pieces.merged(perimeter))
	editor.toggle_gate(springs_gate)
	check(not home.facility_configured(springs) and editor.outdoor_areas[springs].size() == 30,
		"a closed gate blocks access without removing the springs boundary")
	editor.toggle_gate(springs_gate)
	var new_bank := springs_anchor+Vector2i(2,3)
	town._build_action("Build")
	town.use_structure(Facilities.SPRINGS,springs)
	town._build_action(Facilities.WARM_POOL)
	var pool_center := editor.center(new_bank+Vector2i.RIGHT)+Vector3.UP*.06+Vector3.BACK*4.5
	town.camera.look_at_from_position(pool_center+Vector3(0,6,3),pool_center)
	var pool_start := town.camera.unproject_position(editor.center(new_bank)+Vector3.UP*.06)
	var pool_end := town.camera.unproject_position(editor.center(new_bank+Vector2i(2,0))+Vector3.UP*.06)
	check(not town.hud.over_panel(pool_start) and not town.hud.over_panel(pool_end),"the pool drag stays above the build panel")
	town.mouse_button = MOUSE_BUTTON_LEFT
	town.mouse_start = pool_start
	town._begin_build(pool_start)
	town._build_drag(pool_start,pool_end)
	town._finish_placement(pool_end,true)
	town.mouse_button = MOUSE_BUTTON_NONE
	town._build_action("Done")
	check(home.graph.surface(new_bank) == Facilities.WARM_POOL and home.graph.surface(new_bank+Vector2i(2,0)) == Facilities.WARM_POOL,
		"the hot springs build tool paints a custom warm-water area")
	check(home.town_route(editor.center(new_bank+Vector2i.DOWN),editor.center(new_bank)).is_empty(),"warm water blocks ordinary walking")
	var pool := home.visit_slot(springs,first.resident)
	first.relocate(editor.center(pool.at))
	second.relocate(editor.center(pool.at))
	for need: String in first.needs:
		first.needs[need] = maxf(first.needs[need],20.0)
	first.needs.Tiredness = 10
	second.needs.Tiredness = 10
	first.choose_activity()
	check(first.visit_id == springs and first.outing_partner == second.resident,"a tired resident chooses to swim with a friend")
	check(await wait_for(func(): return first.resident.wearing_swimsuit and not first.resident.sitting),
		"visitors change into a swimsuit before entering the pool")
	check(await wait_for(func(): return first.message == "Swimming in the hot springs" and second.message == first.message),
		"both friends swim in the warm water")
	check(first.resident.visual.position.y < -.65 and first.slot.face != second.slot.face,
		"swimmers are submerged and use separate pool tiles")
	var swim_origin: Vector3 = first.resident.position
	check(await wait_for(func(): return first.message == "Swimming in the hot springs" and first.resident.position.distance_to(swim_origin) > .28,360),
		"the swimmer travels to another part of the pool")
	check(await wait_for(func(): return first.message == "Toweling off" and first.springs.cloth != null),
		"visitors towel off on dry land")
	await wait_for(func(): return first.springs.elapsed > .93,90)
	var roll: Node3D = first.springs.towel_roll
	var towel: Node3D = first.springs.cloth
	check(is_instance_valid(roll) and not roll.visible and towel.global_position.distance_to(first.mouth_position()) < .17,"the towel lifts off the rack to the swimmer's cheek")
	for paw: Node3D in first.resident.arms:
		var side := signf(paw.position.x)
		check(paw.to_global(Vector3(side*.105,-.39,.065)).distance_to(towel.to_global(Vector3(side*.40,.20,.20))) < .065,"the swimmer holds the unfolded towel with both paws")
	check(await wait_for(func(): return done(first,second)) and first.needs.Tiredness > 95 and second.needs.Tiredness > 95,
		"swimming restores both visitors' energy")
	check(is_instance_valid(roll) and roll.visible,"the swimmer returns the towel to its rack")
	check(not first.resident.wearing_swimsuit and not second.resident.wearing_swimsuit,"visitors change back into their clothes")
	var steam_count := 0
	for key: Vector4i in editor.nodes:
		if editor.pieces[key][0] == Facilities.WARM_POOL and editor.nodes[key].has_node("PoolSteam"):
			if editor.nodes[key].get_node("PoolSteam").emitting:
				steam_count += 1
	check(steam_count > 0,"warm-water tiles emit steam")
	pool = home.visit_slot(springs,first.resident)
	first.start_outing(springs,pool)
	check(await wait_for(func(): return first.message == "Swimming in the hot springs"),"a solo visitor can swim")
	editor.toggle_gate(springs_gate)
	check(done(first) and not first.resident.wearing_swimsuit and not first.resident.sitting
		and editor.cell_at(first.resident.position) == pool.at,"closing the gate interrupts swimming and returns the resident to dry land")
	editor.toggle_gate(springs_gate)
	var side_fence := Vector4i(0,springs_anchor.x+6,springs_anchor.y+2,2)
	var without_fence := editor.pieces.duplicate()
	without_fence.erase(side_fence)
	editor.apply(without_fence)
	check(home.facility_configured(springs) and editor.outdoor_areas[springs].size() == 30
		and editor.venue_gaps(springs).is_empty(),"removing a fence leaves the hot springs and its saved area intact")

	var playground: String = ids[Facilities.PLAYGROUND]
	var playground_anchor: Vector2i = anchors[Facilities.PLAYGROUND]
	var gate := Vector4i(0,playground_anchor.x+2,playground_anchor.y,3)
	var entrance := playground_anchor+Vector2i.RIGHT*2
	check(editor.outdoor_areas[playground].size() == 30 and not editor.pieces.has(gate)
		and home.facility_configured(playground),"the playground template opens without fencing")
	check(not home.graph.enclosed.has(entrance) and home.graph.connected(entrance,entrance+Vector2i.UP),
		"visitors can walk across the marked playground boundary")
	town.use_structure(Facilities.PLAYGROUND,playground)
	check(town.category == "Facilities" and Facilities.PLAY_EQUIPMENT.all(func(item): return item in town.build_options("Facilities")),
		"all playground equipment is in the Facilities palette")
	town._build_action("Required")
	var play_requirement := Town.HUD.REQUIREMENT_PREFIX + Facilities.PLAY_EQUIPMENT_REQUIREMENT
	check(town.hud.palette_options == [play_requirement],"the playground needs one piece of play equipment")
	town.hud.choices[play_requirement].pressed.emit()
	check(town.hud.palette_options == Facilities.PLAY_EQUIPMENT and editor.tool.is_empty(),
		"the play equipment requirement offers every ride")
	check(town.build_options("Floor") == editor.OUTDOOR_SURFACES.keys() and town.hud.category_buttons["Walls"].text.contains("Fences")
		and not town.hud.category_buttons["Appliances"].visible and not town.hud.category_buttons["Furniture"].visible
		and not town.hud.category_buttons["Street"].visible and "Fast food cart" not in town.build_options("Outdoors"),
		"the playground uses outdoor ground, fences and facilities without indoor or street tools")
	check(town._open_facility(playground) and not town.hud.facility_staff.visible,"playgrounds open without staff")
	town._facility_action("Close")
	town.pick_resident(first.resident)
	town.set_view(Town.View.PLAY)
	home.change_friendship(first.resident,second.resident,-3)
	for item: String in Facilities.PLAY_EQUIPMENT:
		var options := home.visit_options(playground,first.resident,false,item)
		check(not options.is_empty(),item+" is reachable")
		if options.is_empty():
			continue
		var spot := options[0]
		first.relocate(editor.center(spot.at))
		first.retry = .9
		var toward: Vector3 = editor.center(spot.face)-first.resident.position
		first.resident.visual.rotation.y = atan2(toward.x,toward.z)
		var interaction := town.interaction_target()
		check(interaction.get("slot",{}).get("activity") == item,item+" can be selected in Play as immediately after walking")
		first.needs.Boredom = 10
		first.needs.Fitness = 10
		first.needs.Friendship = 10
		town.interact()
		if item == "Seesaw":
			var board: Node3D = editor.nodes[spot.key].get_node("Board")
			check(done(first) and not first.resident.sitting and is_zero_approx(board.rotation.z)
				and first.needs.Boredom == 10 and first.needs.Friendship == 10,"a seesaw without a friend stays still and gives no recovery")
			continue
		if not await wait_for(func(): return first.resident.sitting,360 if item == "Flying fox" else 90):
			check(false,item+" starts the ride")
			continue
		var start: Vector3 = first.resident.position
		var min_motion := .045 if item == "Capybara spring rider" else .12
		check(await wait_for(func(): return first.resident.position.distance_to(start) > min_motion,120),item+" moves the rider")
		if item == "Sandpit":
			var truck: Node3D = editor.nodes[spot.key].get_node("Truck")
			var wheel: Node3D = truck.get_node("Wheels").get_child(0)
			check(not is_zero_approx(wheel.rotation.x) and first.resident.position.distance_to(truck.to_global(editor.FacilityArt.Playground.TRUCK_SEAT)) < .01,
				"the sandpit driver moves with the truck as its wheels turn")
			town.interact()
			check(done(first) and is_zero_approx(wheel.rotation.x) and is_equal_approx(truck.rotation.y,PI/2),
				"canceling the sandpit ride parks the truck and resets the wheels")
			town.interact()
		if item == "Flying fox":
			var launch: Vector3 = first.resident.sit_anchor
			town.interact()
			check(done(first) and not first.resident.sitting and first.resident.position.distance_to(launch) < .12,
				"canceling a flying fox ride returns the resident to the path")
			var trolley: Node3D = editor.nodes[spot.key].get_node("Trolley")
			check(trolley.position == editor.FacilityArt.Playground.CABLE_START,"the flying fox trolley resets after cancellation")
			town.interact()
		if item == "Swings":
			await wait_for(func(): return first.timer < 2.8)
			var swing_model: Node3D = editor.nodes[spot.key]
			var swing := swing_model.get_node("Swing" if swing_model.to_local(first.resident.sit_anchor).x < .4 else "SecondSwing") as Node3D
			for hand in 2:
				var side := -1.0 if hand == 0 else 1.0
				var paw: Vector3 = swing.to_local(first.resident.arms[hand].to_global(Vector3(side*.105,-.39,.065)))
				check(absf(paw.x-side*editor.FacilityArt.Playground.SWING_ROPE_X) < .03 and absf(paw.z) < .03 and paw.y > -1.1 and paw.y < -.02,
					"the rider grips each moving swing rope")
		if item in ["Swings","Merry-go-round","Capybara spring rider"]:
			check(await wait_for(func(): return first.timer > 0 and first.timer < .05 and first.resident.sitting)
				and first.resident.position.distance_to(first.resident.sit_anchor) < .025,item+" steps back to the path before releasing the ride")
		check(await wait_for(func(): return done(first)) and first.needs.Boredom > 95 and first.needs.Fitness > 95,item+" restores Boredom and Fitness")
		if item == "Flying fox":
			check(not first.resident.sitting and first.resident.position.distance_to(first.fox_landing) < .03,"rider releases the trolley and stays on the landing path")
		check(first.needs.Friendship <= 10,item+" gives a solo rider no Friendship")
	town.set_view(Town.View.TOWN)
	first.needs.Boredom = 95.0
	first.free_time_elapsed = 15.0
	first.choose_free_time_fun()
	check(first.needs.Boredom > 90.0 and first.visit_id == playground and first.outing_partner == null,
		"a healthy idle resident chooses a nearby playground even without a friend")
	var solo_rides := {}
	check(await wait_for(func():
		if first.resident.sitting:
			solo_rides[first.slot.activity] = true
		return done(first),4800),"the solo playground visit finishes")
	check(solo_rides.size() == Facilities.PLAY_EQUIPMENT.size()-1 and not solo_rides.has("Seesaw") and first.needs.Friendship <= 10,
		"a solo visit cycles through every solo ride with no Friendship gain")

	home.change_friendship(first.resident,second.resident,3)
	var seesaw := home.visit_options(playground,first.resident,false,"Seesaw")[0]
	var board: Node3D = editor.nodes[seesaw.key].get_node("Board")
	var slide := home.visit_options(playground,second.resident,false,"Slide")[0]
	first.relocate(editor.center(seesaw.at))
	second.relocate(editor.center(slide.at))
	town.set_view(Town.View.PLAY)
	var toward_seesaw: Vector3 = editor.center(seesaw.face)-first.resident.position
	first.resident.visual.rotation.y = atan2(toward_seesaw.x,toward_seesaw.z)
	first.retry = .9
	town.hud.interacted.emit()
	check(await wait_for(func(): return first.outing_arrived and not second.outing_arrived,90)
		and not first.resident.sitting and is_zero_approx(board.rotation.z) and town.interaction_label() == "Cancel ride",
		"the Play as seesaw offers cancellation while the invited friend arrives")
	check(await wait_for(func(): return first.resident.sitting and second.resident.sitting and absf(board.rotation.z) > .1),
		"the seesaw moves when both friends are seated")
	check(first.slot.key == second.slot.key and first.slot.face != second.slot.face
		and first.resident.position.distance_to(second.resident.position) > 1.0,"friends ride opposite ends of the same seesaw")
	check(await wait_for(func(): return first.resident.body.rotation.x*second.resident.body.rotation.x < -.01,90),
		"the seesaw riders brace in opposite directions")
	second.cancel(second.queue[0])
	check(done(first,second) and not first.resident.sitting and not second.resident.sitting and is_zero_approx(board.rotation.z),
		"leaving the seesaw stops it and releases both riders")
	town.set_view(Town.View.TOWN)

	first.needs.Friendship = 10
	second.needs.Friendship = 10
	check(go_together(playground,first,second),"friends can visit the playground together")
	var first_rides := {}
	var second_rides := {}
	var shared_roundabout := [false]
	var friendship_peak := [0.0,0.0]
	check(await wait_for(func():
		if first.resident.sitting:
			first_rides[first.slot.activity] = true
		if second.resident.sitting:
			second_rides[second.slot.activity] = true
		if first.resident.sitting and second.resident.sitting and first.slot.activity == "Merry-go-round" and first.slot.key == second.slot.key:
			shared_roundabout[0] = shared_roundabout[0] or is_equal_approx(first.resident.position.distance_to(second.resident.position),.84)
		friendship_peak[0] = maxf(friendship_peak[0],first.needs.Friendship)
		friendship_peak[1] = maxf(friendship_peak[1],second.needs.Friendship)
		return done(first,second),4800),"the shared playground visit finishes")
	check(first_rides.size() == Facilities.PLAY_EQUIPMENT.size() and second_rides.size() == Facilities.PLAY_EQUIPMENT.size(),
		"both friends cycle through every playground ride")
	check(shared_roundabout[0],"two friends ride separate seats on the same merry-go-round")
	check(friendship_peak[0] > 99 and friendship_peak[1] > 99,"playing together restores Friendship for both friends")

	check(go_together(garden,first,second) and await wait_for(func(): return done(first,second)),"start a second crop")
	var growing_beds: Dictionary = home.leisure.crops.duplicate()
	check(growing_beds.values().has(1),"planted beds have a durable growing state")
	var pending_shelf: Dictionary = home.graph.structure_rooms[pottery].slots["Pottery shelf"]
	var potter_id: String = first.resident.resident_id
	home.leisure.stage_pottery(first.resident,pottery,pending_shelf.key,"cup")
	check(home.save_state(),"save leisure data")
	var previous_layout := editor.pieces.duplicate()
	var slide_key := Vector4i(0,playground_anchor.x+1,playground_anchor.y,1)
	previous_layout[slide_key] = ["Enclosed slide",1]
	for edge: Vector4i in editor.fence_perimeter(editor.outdoor_site(playground_anchor)):
		previous_layout.erase(edge)
	for edge: Vector4i in editor.fence_perimeter(editor.outdoor_site(springs_anchor)):
		previous_layout.erase(edge)
	var previous_sites := editor.structures.duplicate(true)
	previous_sites[playground].erase("footprint")
	previous_sites[springs].erase("footprint")
	for type in [Facilities.GARDEN,Facilities.PICNIC]:
		var id: String = ids[type]
		check(editor.outdoor_areas.get(id,{}).size() == 30 and home.facility_configured(id),
			type+" has a working open template")
		for edge: Vector4i in editor.fence_perimeter(editor.outdoor_site(anchors[type])):
			previous_layout.erase(edge)
		previous_sites[id].erase("footprint")
	check(editor.save_layout(previous_layout,editor.christmas_placements,previous_sites,editor.unpowered_fixtures),
		"save the playground and hot springs as they appeared in older towns")
	town.free()
	open_town()
	home = town.home
	check(home.recycling.local_piles.has(garden) and home.recycling.compost_available(garden) == 0,
		"an empty garden compost pile stays empty on reload")
	check(Facilities.LEISURE_VENUES.all(func(type): return home.facility_type(ids[type]) == type),"all leisure venues survive reload")
	check(home.facility_ready(playground),"the playground equipment survives reload")
	check(town.editor.save_ok and town.editor.pieces.get(slide_key) == ["Stepping stones",1],
		"an old enclosed slide loads as stepping stones at the same location and rotation")
	editor = town.editor
	check(home.leisure.pottery_orders.has(potter_id) and editor.nodes[pending_shelf.key].has_node("PotteryCup"),
		"the pending cup and its shelf display survive reload")
	check(editor.outdoor_areas[playground].size() == 30 and not editor.pieces.has(gate),
		"the old playground keeps its footprint and open access")
	for type in [Facilities.GARDEN,Facilities.PICNIC]:
		var id: String = ids[type]
		check(editor.outdoor_areas.get(id,{}).size() == 30 and home.facility_configured(id),
			type+" keeps its original footprint on reload")
	town._build_action("Build")
	town.use_structure(Facilities.PLAYGROUND,playground)
	check(town.build_options("Walls") == editor.FARM_EDGES,"the playground Walls palette has fences and gates")
	town._build_action("Redraw shape")
	var touching_springs := editor.rectangle_tiles(Rect2i(playground_anchor+Vector2i(-6,0),Vector2i(12,5)))
	check(editor.outdoor_shape_error(playground,touching_springs).contains("next door"),
		"an outdoor redraw cannot claim an adjoining venue")
	var added := playground_anchor+Vector2i(-2,1)
	var changed: Dictionary = editor.outdoor_areas[playground].merged(
		editor.rectangle_tiles(Rect2i(playground_anchor+Vector2i(-2,0),Vector2i(2,5))))
	town.shape_draft.accept(changed)
	town._build_action("Use shape")
	check(editor.outdoor_areas[playground].size() == 40 and home.graph.structure_id(added) == playground
		and editor.outdoor_ground.get_child_count() > 0 and editor.venue_guide.get_child_count() > 0,
		"redrawing the playground extends its edit scope, ground and outline")
	editor.tool = "Capybara spring rider"
	editor.aim(editor.center(added))
	editor.commit()
	var added_ride := Vector4i(0,added.x,added.y,1)
	check(home.visit_options(playground,town.residents[0],false,"Capybara spring rider").any(func(spot): return spot.key == added_ride),
		"equipment in the expansion can be placed and used")
	check(not editor.outdoor_shape_error(playground,editor.rectangle_tiles(editor.outdoor_site(playground_anchor))).is_empty(),
		"trimming a tile under equipment prompts the player to move it first")
	editor.undo()
	town._build_action("Undo")
	check(editor.outdoor_areas[playground].size() == 30 and home.graph.structure_id(added).is_empty(),
		"undo restores the original scope")
	town._build_action("Done")
	var empty_playground := editor.pieces.duplicate()
	var sandpit_key := Vector4i.ZERO
	var area: Rect2i = editor.outdoor_site(anchors[Facilities.PLAYGROUND])
	for key: Vector4i in editor.pieces:
		if area.has_point(Vector2i(key.y,key.z)) and editor.pieces[key][0] in Facilities.PLAY_EQUIPMENT:
			if editor.pieces[key][0] == "Sandpit":
				sandpit_key = key
			empty_playground.erase(key)
	editor.apply(empty_playground)
	check(not home.facility_configured(playground) and "○ Add one reachable piece of play equipment" in home.building_checklist(playground,Facilities.PLAYGROUND),
		"a playground with no equipment is incomplete")
	var one_ride := empty_playground.duplicate()
	one_ride[sandpit_key] = ["Sandpit",0]
	editor.apply(one_ride)
	check(home.facility_configured(playground) and "✓ Play equipment" in home.building_checklist(playground,Facilities.PLAYGROUND),
		"one reachable sandpit is enough to open the playground")
	check(home.leisure.inventory(town.residents[0]).get("book",false),"borrowed book survives reload")
	check(home.leisure.crops == growing_beds,"unharvested crops survive reload")
	check(home.graph.surface(new_bank) == Facilities.WARM_POOL and editor.outdoor_areas[springs].size() == 30
		and home.facility_configured(springs),"legacy springs keep their footprint and custom water")
	var custom_springs := Vector2i(-10,22)
	var custom_springs_id := editor.commit_outdoor_shape(Facilities.SPRINGS,"",
		editor.rectangle_tiles(Rect2i(custom_springs,Vector2i(8,3))))
	var custom_springs_layout := editor.pieces.duplicate()
	custom_springs_layout[Vector4i(0,custom_springs.x,custom_springs.y,1)] = [Facilities.CHANGING_BOOTH,0]
	custom_springs_layout[Vector4i(0,custom_springs.x+1,custom_springs.y,1)] = [Facilities.TOWEL_RACK,0]
	var far_water := custom_springs+Vector2i(7,1)
	custom_springs_layout[Vector4i(0,far_water.x,far_water.y,0)] = [Facilities.WARM_POOL,0]
	editor.apply(custom_springs_layout)
	check(not custom_springs_id.is_empty() and home.facility_configured(custom_springs_id)
		and editor.outdoor_areas[custom_springs_id].size() == 24
		and home.graph.structure_id(far_water) == custom_springs_id,
		"a custom hot springs uses water beyond the old fixed width")
	check(home.leisure.count(town.residents[0],"prizes") == 1 and home.leisure.top_score(arcade) > 0,"arcade prizes and team scores survive reload")
	check(town.editor.nodes[shelf_key].get_node("ActivityItems").get_child_count() >= 2,"home pottery display survives reload")
	check(editor.cells(kiln_slot.key,editor.pieces[kiln_slot.key]).size() == 4,"the 2×2 kiln survives reload")

	var custom_anchor := Vector2i(-29,20)
	var custom_bounds := Rect2i(custom_anchor,Vector2i(8,3))
	var custom := editor.commit_outdoor_shape(Facilities.PLAYGROUND,"",editor.rectangle_tiles(custom_bounds))
	var custom_fences := editor.fence_perimeter(custom_bounds)
	var custom_gate := Vector4i(0,custom_anchor.x+3,custom_anchor.y,3)
	custom_fences[custom_gate] = [editor.GATES[1],0,true]
	editor.apply(editor.pieces.merged(custom_fences))
	check(not custom.is_empty() and editor.outdoor_areas.get(custom,{}).size() == 24,
		"a custom playground takes its size from the drawn area")
	var custom_ride := custom_anchor+Vector2i(6,1)
	editor.tool = "Capybara spring rider"
	editor.aim(editor.center(custom_ride))
	editor.commit()
	check(home.facility_configured(custom) and home.graph.structure_id(custom_ride) == custom,
		"a custom playground uses equipment beyond the old fixed width")
	var path_tiles: Dictionary = editor.pieces.duplicate()
	for i in editor.OUTDOOR_PATHS.size():
		path_tiles[Vector4i(0,-30,10+i,0)] = [editor.OUTDOOR_PATHS[i],0]
	editor.apply(path_tiles)
	for i in editor.OUTDOOR_PATHS.size():
		var tile := Vector2i(-30,10+i)
		check(home.graph.paving.has(tile) and not editor.floor_at(editor.pieces,tile),
			editor.OUTDOOR_PATHS[i]+" connects to the sidewalk as outdoor paving")
	var cart_inside := custom_anchor+Vector2i(1,1)
	var cart_outside := custom_anchor+Vector2i(1,-2)
	check(not editor.fits(Vector4i(0,cart_inside.x,cart_inside.y,1),["Fast food cart",0])
		and editor.fits(Vector4i(0,cart_outside.x,cart_outside.y,1),["Fast food cart",0]),
		"street carts can be placed beside a playground but not inside it")

	var fountain_cell := custom_anchor+Vector2i(4,1)
	editor.tool = Facilities.DRINKING_FOUNTAIN
	editor.aim(editor.center(fountain_cell))
	var fountain_key := editor.target
	editor.commit()
	var fountain_edge := editor.edge_key(fountain_cell,fountain_cell+Vector2i.DOWN)
	editor.tool = editor.FENCES[0]
	editor.aim_farm_edge(fountain_edge)
	editor.commit()
	check(editor.nodes[fountain_key].has_node("UnreachableWarning"),"blocking the indicated fountain side shows an access warning")
	town._build_action("Build")
	var fountain_focus := editor.center(fountain_cell)+Vector3.UP*.4
	town.camera.look_at_from_position(fountain_focus+Vector3(2,5,2),fountain_focus)
	var click := InputEventMouseButton.new()
	click.position = town.camera.unproject_position(fountain_focus)
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	town._mouse_button(click)
	click.pressed = false
	town._mouse_button(click)
	var guide := editor.selected_access.get_node_or_null("Access") as Node3D
	check(guide != null and guide.basis.z.is_equal_approx(Vector3.BACK) and not editor.moving,
		"clicking a blocked fountain in Build shows the front access without grabbing it")
	editor.reset_preview()
	check(guide != null and guide.get_parent() == editor.selected_access,
		"placement previews leave the selected access arrow visible")
	editor.undo()
	check(not editor.nodes[fountain_key].has_node("UnreachableWarning") and editor.selected_access.get_child_count() == 0,
		"clearing the approach removes both the warning and its selection arrow")
	town._build_action("Done")
	town.camera.look_at_from_position(fountain_focus+Vector3(2,5,2),fountain_focus)
	click.position = town.camera.unproject_position(fountain_focus)
	click.pressed = true
	town._mouse_button(click)
	click.pressed = false
	town._mouse_button(click)
	check(town.hud.amenity_panel.visible and town.hud.amenity_title.text == Facilities.DRINKING_FOUNTAIN
		and town.hud.amenity_status.text == "Drinks taken · 0","clicking the fountain shows its use count")
	first = home.routines[town.residents[0]]
	var drink := home.visit_slot(Facilities.DRINK_WATER,first.resident)
	check(not drink.is_empty(),"a fountain has a usable approach")
	if not drink.is_empty():
		town.pick_resident(first.resident)
		town.set_view(Town.View.PLAY)
		first.relocate(editor.center(drink.at))
		var toward = editor.center(drink.face)-first.resident.position
		first.resident.visual.rotation.y = atan2(toward.x,toward.z)
		check(town.interaction_label() == Facilities.DRINK_WATER,"Play as offers Drink water")
		town.interact()
		check(await wait_for(func():
			return (is_instance_valid(first.food) and first.food.name == &"FountainStream" and first.food.get_child(0).visible
				and first.resident.head_joint.rotation.x > .15 and first.resident.visual.position.length() < .30),180),
			"drinking animates the water and the capybara's head")
		await wait_for(func(): return first.resident.head_joint.rotation.x >= .16,60)
		var fixture: Node3D = editor.nodes[fountain_key]
		var button: Node3D = fixture.get_node("WaterButton")
		var paw: Vector3 = first.resident.arms[0].to_global(Vector3(-.105,-.39,.065))
		check(paw.distance_to(button.global_position) < .04 and button.position.z < editor.FacilityArt.FOUNTAIN_BUTTON.z,
			"the resident holds the depressed button while sipping")
		var closest := INF
		for drop: Node3D in first.food.get_children():
			closest = minf(closest,first.mouth_position().distance_to(drop.global_position))
		check(closest < .085,"the stream reaches the muzzle")

		town.interact()
		check(done(first) and first.food == null and is_zero_approx(first.resident.head_joint.rotation.x) and button.position.is_equal_approx(editor.FacilityArt.FOUNTAIN_BUTTON),
			"canceling a drink clears the water and resets the pose")
		town.set_view(Town.View.TOWN)
	var fountain_id := home.amenity_id(fountain_key)
	check(home.amenity_uses.get(fountain_id,0) == 1,"a manual drink counts once")

	editor.demolish(custom_gate)
	check(home.facility_configured(custom) and home.graph.structure_id(custom_ride) == custom,
		"removing a perimeter section leaves the custom playground accessible")
	editor.undo()
	var adjoining := custom_anchor+Vector2i(1,3)
	var adjoining_restaurant := editor.designate(Facilities.RESTAURANT,adjoining)
	town._build_action("Build")
	town.use_structure(Facilities.RESTAURANT,adjoining_restaurant)
	editor.tool = "Wall"
	editor.draw_wall_run(editor.center(adjoining),editor.center(adjoining+Vector2i(3,2)))
	editor.commit()
	town._build_action("Done")
	var shared_edge := Vector4i(0,adjoining.x,adjoining.y,3)
	check(not adjoining_restaurant.is_empty() and home.graph.enclosed.has(adjoining)
		and home.facility_configured(custom) and editor.pieces.get(shared_edge,[""])[0] == "Wall",
		"building a restaurant wall on a fence keeps both enclosures complete")
	editor.tool = editor.FENCES[1]
	editor.aim_farm_edge(shared_edge)
	editor.commit()
	editor.draw_wall_run(editor.center(adjoining+Vector2i.LEFT)-Vector3.BACK*.34,
		editor.center(adjoining+Vector2i.RIGHT*6)-Vector3.BACK*.34)
	editor.commit()
	check(editor.pieces.get(shared_edge,[""])[0] == "Wall" and home.graph.enclosed.has(adjoining)
		and home.facility_configured(custom),
		"fence taps and fence runs preserve existing shared building walls")

	var chef_id: String = town.residents[0].resident_id
	check(home.assign_facility(adjoining_restaurant,town.residents[0],true),"assign a chef before the shared wall breaks")
	var damaged := editor.pieces.duplicate()
	damaged.erase(shared_edge)
	var old_sites := editor.structures.duplicate(true)
	old_sites[adjoining_restaurant].erase("footprint")
	editor.apply(damaged,false,old_sites)
	check(editor.venue_gaps(custom).is_empty() and editor.venue_gaps(adjoining_restaurant).has(shared_edge)
		and home.facility_configured(custom),"a broken shared wall only affects the indoor boundary")
	check(home.graph.structure_id(custom_ride) == custom and editor.repair_owner(adjoining+Vector2i.DOWN) == adjoining_restaurant,
		"both venues keep their footprints for Build selection")
	check(editor.designate(Facilities.RESTAURANT,adjoining+Vector2i.DOWN).is_empty(),
		"an incomplete footprint cannot pick up a duplicate designation")
	town.free()
	open_town()
	editor = town.editor
	home = town.home
	check(home.amenity_id(fountain_key) == fountain_id and home.amenity_uses.get(fountain_id,0) == 1,
		"the fountain's total survives reload")
	check(editor.venue_gaps(custom).is_empty() and editor.venue_gaps(adjoining_restaurant).has(shared_edge),
		"the two original footprints and the missing wall survive reload")

	town._build_action("Build")
	var old_floor: Vector3 = editor.center(adjoining+Vector2i.DOWN)+Vector3.UP*.10
	town.camera.look_at_from_position(old_floor+Vector3(2,5,3),old_floor)
	var floor_pointer := town.camera.unproject_position(old_floor)
	check(town.structure_under_pointer(floor_pointer) == adjoining_restaurant and town._edit_structure(adjoining_restaurant),
		"a former floor tile still selects its broken venue in Build")
	check(town.hud.repair_boundary.visible and editor.venue_guide.get_child_count() > 0,"selecting the venue highlights the missing wall")
	town._build_action("Repair boundary")
	var gap := editor.venue_edge_point(shared_edge)-Vector3.UP*.08
	town.camera.look_at_from_position(gap+Vector3(2,5,3),gap)
	click.position = town.camera.unproject_position(gap)
	click.pressed = true
	town._mouse_button(click)
	click.pressed = false
	town._mouse_button(click)
	check(editor.pieces.get(shared_edge,[""])[0] == "Wall" and editor.venue_gaps(adjoining_restaurant).is_empty()
		and editor.venue_gaps(custom).is_empty() and home.facility_configured(custom)
		and home.facility_jobs.get(chef_id) == adjoining_restaurant,
		"repair restores a shared wall for both venues and keeps the original chef")
	town._build_action("Done")

	var remodel := Vector2i(-19,24)
	editor.tool = "Slate wall"
	editor.draw_wall_run(editor.center(remodel),editor.center(remodel+Vector2i(2,2)),"Oak floor")
	editor.commit()
	town._edit_structure(adjoining_restaurant)
	check(town.hud.relink_area.is_visible_in_tree(),"a healthy indoor venue offers relinking in Build")
	town.hud.relink_area.pressed.emit()
	check(not town.hud.facility_panel.visible and town.hud.cancel_venue_edit.is_visible_in_tree(),
		"the Build control enters relink mode and closes Manage")
	town._venue_edit_at(anchors[Facilities.BAKERY],editor.center(anchors[Facilities.BAKERY]))
	check(town.relink_tiles.is_empty() and editor.status.contains("Bakery"),"Relink area rejects a room owned by another venue")
	town._venue_edit_at(remodel,editor.center(remodel))
	check(town.relink_tiles.size() == 9 and editor.structures[adjoining_restaurant].cell == adjoining
		and not town.hud.confirm_relink.disabled,"Relink area previews the target before changing the venue")
	var original_layout := editor.pieces.duplicate()
	town._build_action("Confirm relink")
	check(editor.structures[adjoining_restaurant].cell == remodel and editor.pieces == original_layout
		and home.facility_jobs.get(chef_id) == adjoining_restaurant,"confirmation moves only the designation and preserves the chef")
	town._build_action("Undo")
	check(editor.structures[adjoining_restaurant].cell == adjoining and home.facility_jobs.get(chef_id) == adjoining_restaurant,
		"Undo returns the venue to its previous footprint")
	town._build_action("Done")

	var annex := adjoining+Vector2i(4,0)
	var enlarged := editor.building_shape(adjoining_restaurant,0)
	for x in 2:
		for z in 3:
			enlarged[annex+Vector2i(x,z)] = true
	check(editor.commit_building_shape(Facilities.RESTAURANT,adjoining_restaurant,enlarged,0) == adjoining_restaurant
		and editor.venue_boundaries[adjoining_restaurant].tiles.has(annex),"redrawing the restaurant keeps its adjoining wing under the same venue")
	var annex_edge := Vector4i(0,annex.x+2,annex.y+1,2)
	editor.demolish(annex_edge)
	check(editor.pieces.has(annex_edge) and editor.venue_gaps(adjoining_restaurant).is_empty(),
		"the bulldozer preserves the new wing and its enclosure")
	town.free()
	for suffix in [".home",".plots",".wardrobe"]:
		DirAccess.remove_absolute(path+suffix)
	print("Leisure venue failures: ",failures)
	quit(failures)
