extends SceneTree

const Town = preload("res://scripts/town.gd")
const Resident = Town.Resident
const Facilities = Town.Facilities

var prefix := "user://scenario-outfits-%s" % OS.get_process_id()
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, detail: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL ",detail)

func open_town() -> Town:
	var town := Town.new()
	town.editor.path = prefix+".plots"
	town.home.path = prefix+".home"
	town.wardrobe_save_path = prefix+".wardrobe"
	root.add_child(town)
	town.home.next_decision = 10000.0
	return town

func run() -> void:
	var town := open_town()
	var editor := town.editor
	var home := town.home
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(-20,6)))
	editor.extend_road(editor.center(Vector2i(20,6)))
	editor.commit()
	editor.home_template(Vector2i(3,0))
	var bed: String = home.free_beds()[0]
	var bed_key: Vector4i = home.bed_plot(bed).bed_locations[bed]
	town._open_bed_picker(bed_key)
	town.hud.bed_create_button.pressed.emit()
	check(town.hud.creator.visible and town.hud.random_resident_button.disabled,"random creation requires a clothes shop")
	town.hud.close_appearance()

	var shop := editor.structure_template(Vector2i(-4,0),Facilities.CLOTHES_SHOP)
	var booth: Dictionary = town._random_resident_booth()
	check(not shop.is_empty() and not booth.is_empty(),"a reachable furnished shop unlocks random creation before staffing")
	if booth.is_empty():
		town.free()
		quit(1)
		return
	town._open_bed_picker(bed_key)
	town.hud.bed_create_button.pressed.emit()
	check(not town.hud.random_resident_button.disabled,"the creator enables Random capybara")
	town.hud.random_resident_button.pressed.emit()
	var resident: Resident = town.residents.back()
	var id := resident.resident_id
	check(town.residents.size() == 4 and home.bed_owner(bed) == resident,"the random resident moves into the selected bed")
	check(not town.hud.creator.visible and town.view == Town.View.FOLLOW and town.selected == resident
		and town.fitting_arrivals.has(resident) and not resident.visual.visible,"the creator closes and frames the new resident inside the booth")
	for frame in 75:
		await physics_frame
	check(not town.fitting_arrivals.has(resident) and resident.visual.visible
		and resident.position.distance_to(editor.center(booth.at)) < .75,"the new resident walks out of the fitting booth")
	check(resident.scenario_outfits.size() == 5 and resident.clothes > 0,"the random resident starts with a complete wardrobe")

	town.set_view(Town.View.DRESS)
	var swim_category := Resident.OUTFIT_SCENARIOS.find("Swim")
	town.hud.outfit_scenario.select(swim_category)
	town.hud.outfit_scenario.item_selected.emit(swim_category)
	var swim_card: Button = town.hud.creator_cards["Swim"][2]
	swim_card.pressed.emit()
	check(swim_card.button_pressed and town.hud.creator_model.outfit_name.begins_with("Coral swimsuit"),
		"selecting a scenario shows and previews its outfit")
	var casual := resident.clothes
	town.hud.done.pressed.emit()
	resident.wear_swimsuit(true)
	check(resident.outfit_name.begins_with("Coral swimsuit") and resident.clothes == casual,
		"the swimsuit is applied independently of casual clothes")
	resident.wear_swimsuit(false)

	var worker := town.residents[0]
	editor.home_template(Vector2i(9,0))
	home.add_resident(worker,home.free_beds()[0])
	home.routines[worker].queue.clear()
	home.routines[worker].stop_using()
	home.routines[worker].relocate(editor.center(Vector2i(-2,5)))
	check(home.assign_facility(shop,worker,true),"staff the clothes shop")
	home.routines[resident].queue.clear()
	home.routines[resident].relocate(editor.center(booth.at))
	town.set_view(Town.View.DRESS)
	check(not town.hud.outfit_shopping_button.disabled,"a resident can be sent shopping from Dress")
	town.hud.outfit_shopping_button.pressed.emit()
	var routine = home.routines[resident]
	var visit = routine.fitting
	check(town.view == Town.View.FOLLOW and visit != null,"sending a shopper closes Dress and follows the visit")
	if visit != null:
		check(visit.outfits.size() == 18,"the shopper tries three outfits in each of the six categories")
		var reviewed := {}
		for frame in 9500:
			await physics_frame
			if routine.fitting == null:
				break
			if visit.stage == visit.Stage.REVIEW:
				reviewed[visit.index] = true
		check(reviewed.size() == 18 and routine.fitting == null,"the shopper reaches the mirror for each outfit and finishes checkout")
		check(resident.fitting_outfit == -1 and resident.clothes == visit.selections.Casual
			and Resident.OUTFIT_SCENARIOS.slice(1).all(func(category): return resident.scenario_outfits.get(category) == visit.selections[category]),
			"checkout equips and saves the shopper’s picks")
	var saved := resident.scenario_outfits.duplicate()
	var saved_casual := resident.clothes
	town.free()
	await process_frame
	town = open_town()
	var restored: Resident = town.home.residents_by_id.get(id)
	check(restored != null and restored.scenario_outfits == saved and restored.clothes == saved_casual,
		"the selected wardrobe persists across reload")
	if restored != null:
		await check_gym(town,restored)
	town.free()
	for suffix in [".home",".plots",".wardrobe"]:
		DirAccess.remove_absolute(prefix+suffix)
	print("Scenario outfit failures: ",failures)
	quit(failures)


func check_gym(town: Town, resident: Resident) -> void:
	var home := town.home
	var editor := town.editor
	var gym := editor.structure_template(Vector2i(-10,0),Facilities.GYM)
	var worker := town.residents[0]
	var trainer = home.routines[worker]
	trainer.queue.clear()
	trainer.relocate(editor.center(Vector2i(-8,5)))
	home.assign_facility(gym,worker,true)
	var room = home.graph.structure_rooms.get(gym)
	check(room != null and room.slots.has(Facilities.FITTING_BOOTH),"the gym template includes a reachable clothes-shop fitting booth")
	if room == null:
		return
	var routine = home.routines[resident]
	routine.queue.clear()
	routine.relocate(editor.center(Vector2i(-9,5)))
	check(routine.visit_facility(gym),"send the resident to the gym")
	var hid_in_booth := false
	var wore_workout_set := false
	var outfit: String = Resident.CLOTHES[resident.scenario_outfits["Exercise"]]
	for frame in 1800:
		await physics_frame
		hid_in_booth = hid_in_booth or not resident.visual.visible
		wore_workout_set = wore_workout_set or (not routine.gym_activity.is_empty() and resident.outfit_name.begins_with(outfit))
		if routine.visit_id.is_empty():
			break
	check(hid_in_booth and wore_workout_set and resident.active_scenario.is_empty() and resident.visual.visible,
		"the resident changes into their Exercise outfit at the gym and restores their everyday clothes afterwards")
