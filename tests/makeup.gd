extends SceneTree

const Town = preload("res://scripts/town.gd")
const Facilities = Town.Facilities
var failures := 0
var town: Town
var save_prefix := "user://makeup-test-%s" % OS.get_process_id()

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func open_town() -> void:
	town = load("res://scenes/town.tscn").instantiate()
	town.editor.path = save_prefix + ".plots"
	town.home.path = save_prefix + ".home"
	town.wardrobe_save_path = save_prefix + ".wardrobe"
	root.add_child(town)

func tap(button: Button) -> void:
	await process_frame
	await process_frame
	for pressed in [true,false]:
		var event := InputEventScreenTouch.new()
		event.position = button.get_global_rect().get_center()
		event.pressed = pressed
		root.push_input(event,true)

func run() -> void:
	open_town()
	var editor := town.editor
	var home := town.home
	var artist := town.residents[0]
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(-15,7)))
	editor.extend_road(editor.center(Vector2i(18,7)))
	editor.commit()
	var house := editor.structure_template(Vector2i(-9,1),Facilities.HOME)
	town._create_resident("Peaches","f1d29e",0,0)
	town.set_view(Town.View.TOWN)
	var peaches := town.residents[3]
	var bed: String = home.graph.structure_rooms[house].beds.keys()[0]
	check(home.bed_owner(bed) == peaches and home.has_reachable_bed(peaches),"player-created customer moves into a reachable home")
	editor.structure_template(Vector2i(-3,1),Facilities.HOME)
	home.move_in(artist)
	for action: String in home.routines[artist].queue.duplicate():
		home.routines[artist].cancel(action)
	await physics_frame
	await process_frame
	check(town.hud.makeup_prompt.visible and town.hud.makeup_prompt_text.text.contains("Build a makeup shop"),"town prompt appears after move-in")
	check(town.hud.makeup_prompt_text.text.begins_with("4 capybaras"),"prompt counts interested residents")

	town._build_action("Build")
	town._build_action("Type:"+Facilities.MAKEUP)
	check(town.hud.type_panel.visible == false and town.hud.template_button.visible,"makeup shop has a build entry and a template")
	var anchor := Vector2i(3,1)
	var id := editor.structure_template(anchor,Facilities.MAKEUP)
	town.use_structure(Facilities.MAKEUP,id)
	town._build_action("Furniture")
	check("Mirror" in town.hud.palette_options and Facilities.MAKEUP_CHAIR in town.hud.palette_options,"shop has the required furnishings in its catalogue")
	town._build_action("Appliances")
	var counter := Vector4i(0,anchor.x+3,anchor.y+2,1)
	check(Facilities.MAKEUP_COUNTER in town.hud.palette_options and editor.pieces.get(counter,[""])[0] == Facilities.MAKEUP_COUNTER,
		"the template and shop catalogue include a makeup counter")
	town._build_action("Walls")
	var posters: Array = editor.MAKEUP_POSTERS
	check(posters.all(func(poster): return poster in town.hud.palette_options),"the shop offers all eight posters")
	var fitted_posters := editor.pieces.values().filter(func(item): return item[0] in posters)
	check(fitted_posters.size() == posters.size() and posters.all(func(poster): return fitted_posters.any(func(item): return item[0] == poster)),
		"the template hangs one of each poster")
	var wall := Vector4i(0,anchor.x+4,anchor.y+2,2)
	var poster_key := wall + Vector4i(0,0,0,2)
	town._build_action(posters[0])
	editor.aim_wall_decor(Vector4i(0,anchor.x+1,anchor.y,3))
	check(editor.target == editor.NONE,"posters require a solid wall")
	editor.aim_wall_decor(wall)
	town._build_action("Rotate")
	editor.commit()
	check(editor.pieces.get(poster_key) == [posters[0],1],"place a poster on the rotated wall face")
	editor.set_wall_cutaways({wall:true})
	check(not editor.nodes[poster_key].visible,"a poster hides with its lowered wall")
	editor.set_wall_cutaways({})
	editor.demolish(wall)
	check(not editor.pieces.has(poster_key),"a poster is removed with its supporting wall")
	editor.undo()
	check(editor.pieces.has(poster_key),"undo restores the wall and poster")
	editor.undo()
	town._build_action("Done")

	var mirror := Vector4i(0,anchor.x,anchor.y,1)
	editor.demolish(mirror)
	check("○ Missing Mirror" in home.building_checklist(id,Facilities.MAKEUP),"missing mirror is reported")
	editor.undo()
	editor.grab(mirror)
	editor.aim(editor.center(anchor+Vector2i(3,0)))
	editor.commit()
	check("! Put the mirror by the salon chair and leave two clear sides" in home.building_checklist(id,Facilities.MAKEUP),"a reachable mirror across the room does not qualify")
	editor.undo()

	town.select_index(0)
	check(town._open_facility(id),"manage the new makeup shop")
	check(town.hud.facility_visit.disabled,"opening requires a makeup artist")
	await tap(town.hud.facility_staff.toggle)
	await tap(town.hud.facility_picker.rows[0])
	await tap(town.hud.facility_assign)
	check(home.facility_worker(id) == artist and home.facility_ready(id),"staff the chair using the management panel")
	check(home.makeup_demand() == 3,"the assigned artist is excluded from their own shop's demand")
	town._close_furniture()

	var clover := town.residents[1]
	var bean := town.residents[2]
	var customers := [clover,bean,peaches]
	var saw_facial := false
	for frame in 1200:
		await physics_frame
		for customer in customers:
			var facial: Node3D = home.routines[customer].skin_care
			if customer.sitting and facial != null and facial.slices.size() == 2:
				saw_facial = facial.slices.all(func(slice): return slice.visible and slice.scale.x > .98)
				if saw_facial:
					break
		if saw_facial:
			break
	check(saw_facial,"a customer sits and the cucumbers settle over both eyes without a Visit command")
	var path_tile := Vector4i(0,anchor.x+2,anchor.y+3,0)
	editor.demolish(path_tile)
	check(not home.facility_ready(id),"blocked access pauses service")
	check("! Unreachable Salon chair" in home.building_checklist(id,Facilities.MAKEUP),"a disconnected chair is unreachable")
	check(customers.all(func(customer): return not customer.has_blush and home.routines[customer].visit_id.is_empty()),"breaking the path cancels visits without granting blush")
	check(customers.all(func(customer): return not customer.head_space.has_node("SkinCare")),"canceling removes the facial immediately")
	for frame in 180:
		await physics_frame
	check(customers.all(func(customer): return home.routines[customer].visit_id.is_empty()),"new visitors stay away while the path is blocked")
	editor.undo()

	var saw_waiting := false
	var saw_walk := false
	var saw_sparkles := false
	for frame in 3000:
		await physics_frame
		for customer in customers:
			var routine = home.routines[customer]
			if not saw_waiting and routine.slot.get("waiting",false) and routine.timer > 0:
				saw_waiting = true
				check(routine.skin_care == null,"the facial does not play while waiting for the chair")
				check(routine.need_rates()["Beauty"] < 0 and routine.need_rates()["Skin care"] < 0,
					"waiting for the chair does not restore salon needs")
			if not saw_sparkles and routine.skin_care != null:
				saw_sparkles = (routine.skin_care.slices.all(func(slice): return not slice.visible)
					and routine.skin_care.sparkles.any(func(sparkle): return sparkle.visible))
			saw_walk = saw_walk or (customer.has_blush and not routine.waypoints.is_empty() and not customer.sitting)
		if customers.all(func(customer): return customer.has_blush and home.routines[customer].queue.is_empty()):
			break
	check(saw_waiting,"an autonomous visitor waits for the occupied chair")
	check(saw_sparkles,"the finishing sparkle plays after the cucumbers lift away")
	check(saw_walk,"customers walk away wearing visible blush")
	check(customers.all(func(customer): return customer.has_blush and home.location_at(customer.position) == null),"three customers including Peaches get blush and leave on their own after repair")
	check(not artist.has_blush and home.makeup_demand() == 0,"only customers get blush and town demand is served")
	check(peaches.position.distance_to(clover.position) > .7 and peaches.position.distance_to(bean.position) > .7
		and clover.position.distance_to(bean.position) > .7,"customers spread out along the sidewalk")
	check(not town.hud.makeup_prompt.visible,"the finished request clears from Town")
	for customer in customers:
		check(not customer.head_space.has_node("SkinCare"),"the facial clears after treatment for "+customer.resident_name)
		var patches: Node3D = customer.head_space.get_node_or_null("Blush")
		check(patches != null and patches.get_child_count() == 2,"blush is attached to both cheeks of "+customer.resident_name)

	home.routines[clover].needs["Beauty"] = 56.0
	home.routines[clover].needs["Skin care"] = 72.0
	check(home.save_state(),"save the staffed shop and completed visits")
	town.free()
	open_town()
	check(town.editor.pieces.get(counter,[""])[0] == Facilities.MAKEUP_COUNTER
		and town.editor.pieces.values().filter(func(item): return item[0] in posters).size() == 8,
		"the counter and eight posters survive reload")
	home = town.home
	check(home.facility_ready(id) and home.facility_worker(id) == town.residents[0],"shop is ready with its artist after reload")
	check(not town.residents[0].has_blush and town.residents[3].resident_name == "Peaches","loaded blush stays on the right residents")
	for index in [1,2,3]:
		var resident := town.residents[index]
		check(resident.has_blush and resident.head_space.has_node("Blush") and home.location_at(resident.position) == null,
			"visible blush and outdoor position survive reload for "+resident.resident_name)
	clover = town.residents[1]
	var returning = home.routines[clover]
	check(returning.needs["Beauty"] == 56.0 and returning.needs["Skin care"] == 72.0,"both salon needs survive reload")
	check(town.hud.need_bars.has("Beauty") and town.hud.need_bars.has("Skin care"),"the resident card shows both salon needs")
	check(not home.can_visit(id,town.residents[0]),"the artist cannot book their own chair")
	for need: String in ["Beauty","Skin care"]:
		for meter: String in returning.needs:
			returning.needs[meter] = 90.0
		returning.needs[need] = 10.0
		var saw_treatment := false
		for frame in 1200:
			await physics_frame
			if clover.sitting and returning.visit_id == id:
				var rates: Dictionary = returning.need_rates()
				saw_treatment = saw_treatment or (rates["Beauty"] > 0 and rates["Skin care"] > 0)
			if saw_treatment and returning.queue.is_empty():
				break
		check(saw_treatment and returning.queue.is_empty() and home.location_at(clover.position) == null,
			"low "+need+" sends a returning customer back to the makeup shop and they leave after treatment")
		check(returning.needs["Beauty"] > 95.0 and returning.needs["Skin care"] > 95.0 and clover.has_blush,
			"the completed return visit restores both needs and keeps the blush")
	town.select_index(3)
	town.set_view(Town.View.DRESS)
	town.selected.set_expression(2)
	check(town.selected.head_space.get_node("Blush").visible,"the same blush remains visible in Dress after an expression change")
	for suffix in [".home",".plots",".wardrobe"]:
		DirAccess.remove_absolute(save_prefix+suffix)
	print("Makeup shop failures: ",failures)
	quit(int(failures > 0))
