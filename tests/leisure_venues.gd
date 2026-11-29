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
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(-31,7)))
	editor.extend_road(editor.center(Vector2i(32,7)))
	editor.commit()
	var anchors := {
		Facilities.BAKERY:Vector2i(-29,0),Facilities.LIBRARY:Vector2i(-20,0),
		Facilities.ARCADE:Vector2i(-11,0),Facilities.POTTERY:Vector2i(-2,0),
		Facilities.GARDEN:Vector2i(-26,13),Facilities.PICNIC:Vector2i(-16,13),
		Facilities.SPRINGS:Vector2i(-6,13),Facilities.PLAYGROUND:Vector2i(5,13)
	}
	var ids := {}
	for type: String in Facilities.LEISURE_VENUES:
		town._build_action("Build")
		town._build_action("Type:"+type)
		check(town.structure_type == type and town.hud.template_button.visible,type+" is available in the build picker")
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
	check(await wait_for(func(): return done(first,second)) and home.leisure.count(first.resident,"pastries") == 0,"the shared meal consumes both pastries")

	var library: String = ids[Facilities.LIBRARY]
	home.assign_facility(library,worker,true)
	worker.position = editor.center(home.duty_slot(library).at)
	check(go_together(library,first,second),"friends reserve adjacent library reading chairs")
	check(await wait_for(func(): return first.message.begins_with("Reading") and second.message.begins_with("Reading")),"friends read together")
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
	await wait_for(func(): return done(child))

	var garden: String = ids[Facilities.GARDEN]
	for stage in 3:
		check(go_together(garden,first,second),"friends share the raised bed for stage %d" % stage)
		check(await wait_for(func(): return (first.message.begins_with(home.Leisure.GARDEN_ACTIONS[stage]) and second.message.begins_with(home.Leisure.GARDEN_ACTIONS[stage]))),"both friends participate in garden stage %d" % stage)
		check(await wait_for(func(): return done(first,second)),"garden activity completes")
	check(home.leisure.count(first.resident,"produce") == 2 and home.leisure.count(second.resident,"produce") == 2,"both gardeners take home produce")
	first.request("Eat")
	check(await wait_for(func(): return first.message == "Eating garden vegetables"),"garden produce can be eaten")
	check(await wait_for(func(): return done(first)) and home.leisure.count(first.resident,"produce") == 1,"eating uses one portion")

	var arcade: String = ids[Facilities.ARCADE]
	check(go_together(arcade,first,second),"friends reserve both controls of the same arcade cabinet")
	check(await wait_for(func(): return done(first,second)), "finish the cabinet game")
	var team: String = home.friendship_key(first.resident,second.resident)
	check(home.leisure.scores.get(arcade,{}).get(team,0) > 0,"save a shared team high score")
	for prop in ["Claw machine","Prize counter"]:
		var spot: Dictionary = home.visit_options(arcade,first.resident,false,prop)[0]
		first.relocate(editor.center(spot.at))
		first.use_leisure_fixture(arcade,spot)
		check(await wait_for(func(): return done(first)),prop+" runs without staff")
	check(home.leisure.count(first.resident,"tokens") == 0 and home.leisure.count(first.resident,"prizes") == 1,"claw token can be redeemed")

	var picnic: String = ids[Facilities.PICNIC]
	check(go_together(picnic,first,second),"friends reserve places at the same picnic table")
	check(await wait_for(func(): return first.message.begins_with("Grilling") or second.message.begins_with("Grilling")),"picnic includes a visit to the barbecue")
	check(await wait_for(func(): return first.resident.sitting and second.resident.sitting),"friends eat at the picnic table after grilling")
	check(await wait_for(func(): return done(first,second)) and home.leisure.count(first.resident,"produce") == 0,"picnic uses carried garden produce")

	var pottery: String = ids[Facilities.POTTERY]
	home.assign_facility(pottery,worker,true)
	worker.position = editor.center(home.duty_slot(pottery).at)
	check(go_together(pottery,first,second),"friends reserve adjacent pottery wheels")
	check(await wait_for(func(): return done(first,second)) and home.leisure.count(second.resident,"pots") == 1,"both classmates make a pot")
	check(editor.nodes[shelf_key].get_node("ActivityItems").get_child_count() >= 2,"a completed pot is visible on the home shelf")

	var springs: String = ids[Facilities.SPRINGS]
	var new_bank: Vector2i = anchors[Facilities.SPRINGS]+Vector2i(2,3)
	town._build_action("Build")
	town.use_structure(Facilities.SPRINGS,springs)
	town.town_focus = editor.center(new_bank)
	town._update_camera()
	var pool_start := town.camera.unproject_position(editor.center(new_bank)+Vector3.UP*.06)
	var pool_end := town.camera.unproject_position(editor.center(new_bank+Vector2i(2,0))+Vector3.UP*.06)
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
	first.needs.Tiredness = 10
	second.needs.Tiredness = 10
	first.choose_activity()
	check(first.visit_id == springs and first.outing_partner == second.resident,"a tired resident chooses to soak with a friend")
	check(await wait_for(func(): return first.resident.sitting and second.resident.sitting),"both friends sit in warm water")
	check(first.slot.face != second.slot.face,"soakers use separate pool tiles")
	check(await wait_for(func(): return done(first,second)) and first.needs.Tiredness > 95 and second.needs.Tiredness > 95,"soaking restores both visitors' energy")

	var playground: String = ids[Facilities.PLAYGROUND]
	town.use_structure(Facilities.PLAYGROUND,playground)
	check(town.category == "Outdoors" and Facilities.PLAY_EQUIPMENT.all(func(item): return item in town.build_options("Outdoors")),
		"all playground equipment is in the Outdoors palette")
	check(town._open_facility(playground) and not town.hud.facility_staff.visible,"playgrounds open without staff")
	town._facility_action("Close")
	town.pick_resident(first.resident)
	town.set_view(Town.View.PLAY)
	second.next_outing[Facilities.PLAYGROUND] = INF
	for item: String in Facilities.PLAY_EQUIPMENT:
		var options := home.visit_options(playground,first.resident,false,item)
		check(not options.is_empty(),item+" is reachable")
		if options.is_empty():
			continue
		var spot := options[0]
		first.relocate(editor.center(spot.at))
		var toward: Vector3 = editor.center(spot.face)-first.resident.position
		first.resident.visual.rotation.y = atan2(toward.x,toward.z)
		var interaction := town.interaction_target()
		check(interaction.get("slot",{}).get("activity") == item,item+" can be selected in Play as")
		first.needs.Boredom = 10
		town.interact()
		if not await wait_for(func(): return first.resident.sitting,90):
			check(false,item+" starts the ride")
			continue
		var start: Vector3 = first.resident.position
		check(await wait_for(func(): return first.resident.position.distance_to(start) > .12,90),item+" moves the rider")
		if item == "Flying fox":
			town.interact()
			check(done(first) and not first.resident.sitting and first.resident.position.distance_to(editor.center(spot.at)) < .12,
				"canceling a flying fox ride returns the resident to the path")
			var trolley: Node3D = editor.nodes[spot.key].get_node("Trolley")
			check(trolley.position == editor.FacilityArt.Playground.CABLE_START,"the flying fox trolley resets after cancellation")
			town.interact()
		check(await wait_for(func(): return done(first)) and first.needs.Boredom > 95,item+" restores fun")
	town.set_view(Town.View.TOWN)
	second.next_outing.erase(Facilities.PLAYGROUND)
	check(go_together(playground,first,second),"friends can visit the playground together")
	check(first.slot.get("key") != second.slot.get("key") and await wait_for(func(): return done(first,second)),
		"friends use separate pieces of equipment and finish their visit")

	check(go_together(garden,first,second) and await wait_for(func(): return done(first,second)),"start a second crop")
	var growing_beds: Dictionary = home.leisure.crops.duplicate()
	check(growing_beds.values().has(1),"planted beds have a durable growing state")
	check(home.save_state(),"save leisure data")
	town.free()
	open_town()
	home = town.home
	check(Facilities.LEISURE_VENUES.all(func(type): return home.facility_type(ids[type]) == type),"all leisure venues survive reload")
	check(home.facility_ready(playground),"the playground equipment survives reload")
	check(home.leisure.inventory(town.residents[0]).get("book",false),"borrowed book survives reload")
	check(home.leisure.crops == growing_beds,"unharvested crops survive reload")
	check(home.graph.surface(new_bank) == Facilities.WARM_POOL,"the custom warm-water area survives reload")
	check(home.leisure.count(town.residents[0],"prizes") == 1 and home.leisure.top_score(arcade) > 0,"arcade prizes and team scores survive reload")
	check(town.editor.nodes[shelf_key].get_node("ActivityItems").get_child_count() >= 2,"home pottery display survives reload")
	town.free()
	for suffix in [".home",".plots",".wardrobe"]:
		DirAccess.remove_absolute(path+suffix)
	print("Leisure venue failures: ",failures)
	quit(failures)
