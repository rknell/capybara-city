extends SceneTree

const Town = preload("res://scripts/town.gd")
const Facilities = Town.Facilities

var failures := 0
var path := "user://service-stations-%s" % OS.get_process_id()

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func open_town() -> Town:
	var town: Town = load("res://scenes/town.tscn").instantiate()
	town.editor.path = path+".plots"
	town.home.path = path+".home"
	town.wardrobe_save_path = path+".wardrobe"
	root.add_child(town)
	return town

func fixture(cell: Vector2i) -> Vector4i:
	return Vector4i(0,cell.x,cell.y,1)

func build_shop(town: Town, anchor: Vector2i, type: String, furniture: Dictionary) -> String:
	var layout := town.editor.pieces.duplicate()
	for x in 9:
		for z in 5:
			layout[Vector4i(0,anchor.x+x,anchor.y+z,0)] = ["Tile floor",0]
		layout[Vector4i(0,anchor.x+x,anchor.y,3)] = ["Cream wall",0]
		layout[Vector4i(0,anchor.x+x,anchor.y+5,3)] = ["Door" if x == 4 else "Cream wall",0]
	for z in 5:
		for x in [0,9]:
			layout[Vector4i(0,anchor.x+x,anchor.y+z,2)] = ["Cream wall",0]
	layout[Vector4i(0,anchor.x+4,anchor.y+5,0)] = ["Path",0]
	for offset: Vector2i in furniture:
		layout[fixture(anchor+offset)] = furniture[offset]
	return town.editor.designate(type,anchor,layout)

func run() -> void:
	var town := open_town()
	var editor := town.editor
	var home := town.home
	home.game_time = 12.0*home.HOUR
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(-32,8)))
	editor.extend_road(editor.center(Vector2i(35,8)))
	editor.commit()
	for index in 6:
		var house := editor.structure_template(Vector2i(-30+6*index,1),Facilities.HOME)
		if not home.graph.structure_rooms.has(house):
			check(false,"build home %d (%s)" % [index,editor.status])
			quit(1)
			return
		var bed: String = home.graph.structure_rooms[house].beds.keys()[0]
		if index < 3:
			check(home.assign_bed(town.residents[index],bed),"staff member has a reachable bed")
		else:
			town._create_resident(bed,"Customer %d" % index,"f1d29e",0,0)
	town.set_view(Town.View.TOWN)

	var salon_at := Vector2i(8,1)
	var salon := build_shop(town,salon_at,Facilities.MAKEUP,{
		Vector2i(0,0):["Mirror",0], Vector2i(3,0):["Mirror",0], Vector2i(6,0):["Mirror",0],
		Vector2i(1,0):[Facilities.MAKEUP_CHAIR,0], Vector2i(4,0):[Facilities.MAKEUP_CHAIR,0],
		Vector2i(7,0):[Facilities.MAKEUP_CHAIR,0],
	})
	var grocery_at := Vector2i(22,1)
	var first_register := editor.new_register_id()
	var second_register := editor.new_register_id()
	var grocery := build_shop(town,grocery_at,Facilities.GROCERY,{
		Vector2i(2,2):["Register",0,first_register], Vector2i(6,2):["Register",0,second_register],
		Vector2i(1,0):["Grocery shelf",0], Vector2i(6,0):[Facilities.GLASS_FRIDGE,0],
		Vector2i(0,4):["Trolley return",0],
	})
	var artists := [town.residents[0],town.residents[1],town.residents[3]]
	var customers := [town.residents[2],town.residents[4],town.residents[5]]
	if not home.graph.structure_rooms.has(salon) or not home.graph.structure_rooms.has(grocery):
		check(false,"build both test shops (%s)" % editor.status)
		quit(1)
		return
	if home.staff_limit(salon) != 3 or home.staff_limit(grocery) != 2:
		check(false,"one staff slot per usable fixture (%s, %s)" % [
			home.building_checklist(salon,Facilities.MAKEUP),home.building_checklist(grocery,Facilities.GROCERY)])
		quit(1)
		return
	for worker: CharacterBody3D in artists:
		check(home.assign_facility(salon,worker,true),"assign an artist")
	check(not home.assign_facility(salon,customers[1],true),"three chairs cap the staff list")
	check(town._open_facility(salon) and town.hud.facility_status.text.contains("3 of 3 salon chairs staffed"),"management shows salon capacity")
	town._close_furniture()
	check(home.called_worker(salon) == null,"idle chairs leave artists on call")

	var stations: Array = home.graph.structure_rooms[salon].service_stations
	for member: CharacterBody3D in town.residents:
		var routine = home.routines[member]
		for action: String in routine.queue.duplicate():
			routine.cancel(action)
	for index in 3:
		home.routines[artists[index]].relocate(editor.center(stations[index].staff.at))
		var routine = home.routines[customers[index]]
		routine.relocate(editor.center(stations[index].guest.at))
		check(routine.visit_facility(salon),"customer books salon visit")
	home.next_decision = INF
	var served_in_parallel := false
	for frame in 1000:
		await physics_frame
		if customers.all(func(customer): return home.routines[customer].skin_care != null):
			var active := {}
			for customer: CharacterBody3D in customers:
				var key: Vector4i = home.routines[customer].slot.key
				active[home.serving_worker(salon,key)] = true
			served_in_parallel = served_in_parallel or (active.size() == 3 and not active.has(null))
		if customers.all(func(customer): return customer.has_blush and home.routines[customer].queue.is_empty()):
			break
	check(served_in_parallel,"three artists serve three different chairs concurrently")
	check(customers.all(func(customer): return customer.has_blush),"all salon customers complete treatment")

	for index in 2:
		check(home.assign_facility(grocery,artists[index],true),"assign a checkout operator")
		home.routines[artists[index]].relocate(editor.center(grocery_at+Vector2i(2+4*index,1)))
	check(not home.assign_facility(grocery,artists[2],true),"two registers cap the staff list")
	check(home.workplace_staff(salon).size() == 1,"transferred operators leave their old jobs")
	check(home.facility_ready(grocery),"grocery is ready (%s)" % [home.building_checklist(grocery,Facilities.GROCERY)])
	home.grocery_stock[first_register] = {"Apples":5}
	for index in 3:
		var routine = home.routines[customers[index]]
		routine.relocate(editor.center(grocery_at+Vector2i(index+1,4)))
		routine.buy(first_register if index != 1 else second_register,"Apples")
	var concurrent_checkouts := false
	for frame in 2200:
		await physics_frame
		var registers := {}
		for customer: CharacterBody3D in customers:
			var routine = home.routines[customer]
			if routine.shopping_step == 2 and routine.timer > 0.0 and routine.service_call == grocery:
				registers[routine.slot.key] = home.serving_worker(grocery,routine.slot.key)
		concurrent_checkouts = concurrent_checkouts or (registers.size() == 2 and not registers.values().has(null)
			and registers.values()[0] != registers.values()[1])
		if customers.all(func(customer): return home.routines[customer].checkout_plot < 0):
			break
	check(concurrent_checkouts,"shoppers split across two simultaneously staffed checkouts")
	check(customers.all(func(customer): return home.purchases.get(customer.resident_id,{}).get("Apples") == 1),
		"all three shoppers complete one purchase (%s)" % [customers.map(func(customer): return home.routines[customer].message)])
	check(home.product_stock(first_register,"Apples") == 2 and home.product_stock(second_register,"Apples") == 2,"both checkouts draw from one inventory")
	editor.demolish(fixture(grocery_at+Vector2i(6,2)))
	check(home.staff_limit(grocery) == 1 and home.facility_ready(grocery),"removing a register reduces capacity and leaves the other checkout open")
	editor.undo()
	check(home.staff_limit(grocery) == 2 and home.workplace_staff(grocery).size() == 2,"undo restores the register and staffing capacity")

	town.free()
	town = open_town()
	home = town.home
	check(home.workplace_staff(grocery).size() == 2 and home.workplace_staff(salon).size() == 1,"staff assignments survive reload")
	check(home.product_stock(second_register,"Apples") == 2,"shared stock survives reload")
	town.free()
	for suffix in [".home",".plots",".wardrobe"]:
		DirAccess.remove_absolute(path+suffix)
	print("Service station failures: ",failures)
	quit(int(failures > 0))
