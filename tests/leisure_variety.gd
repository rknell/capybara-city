extends SceneTree

const Town = preload("res://scripts/town.gd")
const Facilities = Town.Facilities

var path := "user://test-leisure-variety-%s" % OS.get_process_id()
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

func wait_for_visit(routine, frames := 4800) -> bool:
	for frame in frames:
		if routine.queue.is_empty():
			return true
		await physics_frame
	return false

func run() -> void:
	open_town()
	var editor := town.editor
	var home := town.home
	var shopper = home.routines[town.residents[0]]
	var assistant := town.residents[1]
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(-24,7)))
	editor.extend_road(editor.center(Vector2i(24,7)))
	editor.commit()
	var garden := editor.structure_template(Vector2i(-18,0),Facilities.GARDEN)
	check(not garden.is_empty(),"build the garden · "+editor.status)
	var shop := editor.structure_template(Vector2i(0,1),Facilities.CLOTHES_SHOP)
	check(not shop.is_empty(),"build the clothes shop · "+editor.status)
	var residence := editor.structure_template(Vector2i(12,1),Facilities.HOME)
	check(not residence.is_empty(),"build the assistant's home · "+editor.status)
	if failures == 0:
		check(home.assign_bed(assistant,home.free_beds()[0]) and home.assign_facility(shop,assistant,true),
			"staff the clothes shop")
		shopper.relocate(editor.center(Vector2i(-15,6)))
		check(shopper.preferred_leisure_venue() == garden,"the nearest fun venue wins for a fresh resident")
		for visit in 2:
			shopper.needs.Boredom = 30.0
			check(shopper.visit_facility(garden) and await wait_for_visit(shopper),"finish garden visit %d" % (visit+1))
			if visit == 0:
				check(shopper.needs.Boredom > 95.0 and shopper.preferred_leisure_venue() == garden,
					"the first visit fills fun and one visit still leaves the garden eligible")
		check(shopper.needs.Boredom > 55.0 and shopper.needs.Boredom < 80.0,"a repeat visit restores less fun")
		check(shopper.preferred_leisure_venue() == shop,"the clothes shop wins after two garden visits")
		check(home.save_state(),"save the recent visits")
		town.free()
		open_town()
		home = town.home
		shopper = home.routines[town.residents[0]]
		check(shopper.tired_of_leisure(Facilities.GARDEN),"the resident still wants variety after reload")
		shopper.free_time_elapsed = 15.0
		shopper.choose_free_time_fun()
		check(shopper.visit_id == shop,"the normal free-time decision sends the resident clothes shopping")
		if shopper.visit_id == shop:
			shopper.cancel(shopper.queue[0])
			check(shopper.tired_of_leisure(Facilities.GARDEN),"canceling a visit leaves recent leisure alone")
			check(shopper.visit_facility(shop) and await wait_for_visit(shopper),"finish the clothes-shop visit")
			check(shopper.needs.Boredom > 95.0 and not shopper.tired_of_leisure(Facilities.GARDEN),
				"a different activity fills fun and makes the garden eligible again")
	town.free()
	for suffix in [".home",".plots",".wardrobe"]:
		DirAccess.remove_absolute(path+suffix)
	print("Leisure variety failures: ",failures)
	quit(failures)
