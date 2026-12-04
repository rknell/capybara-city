extends SceneTree

const Town = preload("res://scripts/town.gd")
const Facilities = Town.Facilities
const Tool = Town.Salon.Tool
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
	tap_at(button.get_global_rect().get_center())

func tap_at(at: Vector2) -> void:
	for pressed in [true,false]:
		var event := InputEventScreenTouch.new()
		event.position = at
		event.pressed = pressed
		root.push_input(event,true)

func click_colour_popup(button: Button) -> void:
	await process_frame
	await process_frame
	var at := Vector2(town.salon.colour_popup.position) + button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	root.push_input(motion,true)
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		event.position = at
		event.global_position = at
		event.pressed = pressed
		root.push_input(event,true)

func mask_difference(first: Image, second: Image) -> float:
	var difference := 0.0
	for y in first.get_height():
		for x in first.get_width():
			difference += absf(first.get_pixel(x,y).a-second.get_pixel(x,y).a)
	return difference

func call_to_chair(id: String) -> void:
	check(town._open_facility(id),"open the makeup shop")
	await tap(town.hud.facility_makeup)
	check(town.salon.visible and town.salon.chooser.visible,"open the capybara picker")
	await tap(town.salon.call_button)
	for frame in 1500:
		await physics_frame
		if town.salon.workspace.visible:
			break
	check(town.salon.visible and town.salon.workspace.visible and town.salon_guest == town.selected
		and town.salon_guest.sitting,"the chosen resident arrives and sits for makeup")
	await process_frame

func paint_gesture(first: Vector2, last: Vector2, touch: bool) -> void:
	var rect := town.salon.canvas.get_global_rect()
	var start := rect.position + first*rect.size
	var finish := rect.position + last*rect.size
	if touch:
		var down := InputEventScreenTouch.new()
		down.position = start
		down.pressed = true
		root.push_input(down,true)
		var drag := InputEventScreenDrag.new()
		drag.position = finish
		root.push_input(drag,true)
		var up := InputEventScreenTouch.new()
		up.position = finish
		root.push_input(up,true)
	else:
		var down := InputEventMouseButton.new()
		down.button_index = MOUSE_BUTTON_LEFT
		down.position = start
		down.pressed = true
		root.push_input(down,true)
		var drag := InputEventMouseMotion.new()
		drag.position = finish
		root.push_input(drag,true)
		var up := InputEventMouseButton.new()
		up.button_index = MOUSE_BUTTON_LEFT
		up.position = finish
		root.push_input(up,true)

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
	var bed: String = home.graph.structure_rooms[house].beds.keys()[0]
	town._create_resident(bed,"Peaches","f1d29e",0,0)
	town.set_view(Town.View.TOWN)
	var peaches := town.residents[3]
	check(home.bed_owner(bed) == peaches and home.has_reachable_bed(peaches),"player-created customer moves into a reachable home")
	editor.structure_template(Vector2i(-3,1),Facilities.HOME)
	home.move_in(artist)
	for action: String in home.routines[artist].queue.duplicate():
		home.routines[artist].cancel(action)
	town._update_town_prompt(1.0)
	await tap(town.hud.mayor_prompt_toggle)
	check(town.hud.mayor_prompt_toggle.is_visible_in_tree() and not town.hud.mayor_appoint.is_visible_in_tree(),
		"minimising the mayor prompt keeps a restore button and hides the appointment action")
	check(town.hud.mayor_prompt_toggle.icon != null,"the mayor picker has a fallback icon before appointment")
	await tap(town.hud.mayor_prompt_toggle)
	check(town.hud.mayor_appoint.is_visible_in_tree(),"restoring the mayor prompt brings back the appointment action")
	await tap(town.hud.mayor_appoint)
	await tap(town.hud.names[0])
	await tap(town.hud.mayor_prompt_toggle)
	town._update_town_prompt(5.0)
	await process_frame
	var shortcut := town.hud.mayor_prompt_toggle.get_global_rect()
	var roster := town.hud.roster.get_global_rect()
	check(town.hud.mayor_prompt_toggle.is_visible_in_tree() and not town.hud.makeup_prompt_text.is_visible_in_tree()
		and shortcut.size.x <= 56 and is_equal_approx(shortcut.end.x,roster.end.x) and shortcut.position.y > roster.end.y
		and town.hud.mayor_prompt_toggle.icon == town.hud.mayor_portrait.icon and town.hud.mayor_prompt_badge.is_visible_in_tree(),
		"the mayor portrait and message badge stay tucked below Residents through a project refresh")
	await tap(town.hud.mayor_prompt_toggle)
	check(town.hud.makeup_prompt_text.is_visible_in_tree() and not town.hud.mayor_prompt_badge.is_visible_in_tree(),
		"restoring the mayor report shows the project again and hides the message badge")
	check(home.makeup_demand() == 4,"makeup demand counts interested residents after move-in")

	town._build_action("Build")
	town._build_action("Type:"+Facilities.MAKEUP)
	check(town.hud.type_panel.visible == false and not town.hud.template_button.visible,"makeup shop has a manual build entry")
	var anchor := Vector2i(3,1)
	var id := editor.structure_template(anchor,Facilities.MAKEUP)
	town.use_structure(Facilities.MAKEUP,id)
	town._build_action("Furniture")
	check("Mirror" in town.hud.palette_options and Facilities.MAKEUP_CHAIR in town.hud.palette_options,"shop has the required furnishings in its catalogue")
	var waiting_chairs: Array = home.graph.structure_rooms[id].service_slots.get("Waiting chair",[])
	var waiting_keys := {}
	for seat: Dictionary in waiting_chairs:
		waiting_keys[seat.key] = true
	check("Waiting chair" in town.hud.palette_options and waiting_keys.size() == 2,
		"the shop catalogue offers the waiting chair and the template has two reachable seats")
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
	editor.demolish(poster_key)
	check(not editor.pieces.has(poster_key) and editor.pieces.has(wall),"removing wall decor preserves the perimeter")
	editor.undo()
	check(editor.pieces.has(poster_key),"undo restores the wall and poster")
	editor.undo()
	town._build_action("Done")
	await process_frame
	var fitted_key: Vector4i = editor.pieces.keys().filter(func(key): return editor.pieces[key][0] == posters[0])[0]
	var print_face := editor.nodes[fitted_key].get_child(1) as MeshInstance3D
	var center := print_face.global_position
	town.camera.look_at_from_position(center + print_face.global_basis.z.normalized()*.5,center)
	tap_at(town.camera.unproject_position(center))
	check(town.poster_modal.visible and town.poster_title.text == posters[0]
		and town.poster_image.texture == editor.POSTER_TEXTURES[0],"tap the mounted poster to see its full artwork")
	await tap(town.poster_close)
	check(not town.poster_modal.visible,"the close button dismisses the poster on touch")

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
	check(not town.hud.facility_visit.visible,"opening requires a makeup artist")
	check(town.hud.facility_staff.menu.visible,"the makeup shop opens directly to artist selection")
	await tap(town.hud.facility_picker.rows[0])
	check(home.facility_worker(id) == artist and home.facility_ready(id),"staff the chair using the management panel")
	check(home.makeup_demand() == 3,"the assigned artist is excluded from their own shop's demand")
	town._close_furniture()

	var clover := town.residents[1]
	var bean := town.residents[2]
	var customers := [clover,bean,peaches]
	var seated: Town.Resident
	for frame in 1800:
		await physics_frame
		for customer in customers:
			var facial: Node3D = home.routines[customer].skin_care
			if customer.sitting and facial != null and facial.slices.size() == 2:
				if facial.slices.all(func(slice): return slice.visible and slice.scale.x > .98):
					seated = customer
					break
		if seated != null:
			break
	check(seated != null,"a customer sits and the cucumbers settle over both eyes without a Visit command")
	var do_makeup: Button = town.hud.home_buttons["Do makeup"]
	check(not do_makeup.visible,"the salon artist has no direct makeup action")
	if seated != null:
		var aim := seated.position + Vector3.UP*.9
		town.town_focus = aim
		town.town_orbit_tilt = deg_to_rad(45.0)
		town._update_camera()
		tap_at(town.camera.unproject_position(aim))
		check(town.selected == seated and do_makeup.is_visible_in_tree(),"tapping the seated customer shows Do makeup")
		await tap(do_makeup)
		check(town.salon.visible and town.salon.workspace.visible and town.salon_guest == seated,
			"Do makeup opens the editor directly for the tapped customer")
		town._close_salon()
		check(seated.sitting and home.routines[seated].visit_id == id,"closing the editor keeps the existing visit")
	var path_tile := Vector4i(0,anchor.x+2,anchor.y+3,0)
	editor.demolish(path_tile)
	check(not home.facility_ready(id),"blocked access pauses service")
	check("○ Connect the door to a road or sidewalk" in home.building_checklist(id,Facilities.MAKEUP),
		"a disconnected salon shows the path step")
	check(customers.all(func(customer): return not customer.has_blush and home.routines[customer].visit_id.is_empty()),"breaking the path cancels visits without granting blush")
	check(customers.all(func(customer): return not customer.head_space.has_node("SkinCare")),"canceling removes the facial immediately")
	for frame in 180:
		await physics_frame
	check(customers.all(func(customer): return home.routines[customer].visit_id.is_empty()),"new visitors stay away while the path is blocked")
	editor.undo()

	var saw_waiting := false
	var saw_walk := false
	var saw_sparkles := false
	var brushed := false
	for frame in 3000:
		await physics_frame
		for customer in customers:
			var routine = home.routines[customer]
			if not saw_waiting and routine.slot.get("waiting",false) and customer.sitting:
				saw_waiting = true
				check(waiting_keys.has(routine.slot.key),"the waiting customer sits in a waiting chair")
				check(routine.skin_care == null,"the facial does not play while waiting for the chair")
				check(routine.need_rates()["Beauty"] < 0 and routine.need_rates()["Skin care"] < 0,
					"waiting for the chair does not restore salon needs")
			if routine.skin_care != null and routine.skin_care.brush.visible:
				var brush: Node3D = routine.skin_care.brush
				var grip := brush.to_global(Vector3.UP*.255)
				for arm: Node3D in artist.arms:
					var palm := arm.to_global(Vector3(signf(arm.position.x)*.105,-.39,.065))
					if palm.distance_to(grip) < .055 and brush.position.distance_to(customer.head_point(brush.position.x,1.19)) < .05: brushed = true
			if not saw_sparkles and routine.skin_care != null:
				saw_sparkles = (routine.skin_care.slices.all(func(slice): return not slice.visible)
					and routine.skin_care.sparkles.any(func(sparkle): return sparkle.visible))
			saw_walk = saw_walk or (customer.has_blush and not routine.waypoints.is_empty() and not customer.sitting)
		if customers.all(func(customer): return customer.has_blush and home.routines[customer].queue.is_empty()):
			break
	check(saw_waiting,"an autonomous visitor sits while the salon chair is occupied")
	check(brushed,"the artist holds the blush brush against the customer’s cheek")
	check(saw_sparkles,"the finishing sparkle plays after the cucumbers lift away")
	check(saw_walk,"customers walk away wearing visible blush")
	check(customers.all(func(customer): return customer.has_blush and home.location_at(customer.position) == null),"three customers including Peaches get blush and leave on their own after repair")
	check(not artist.has_blush and home.makeup_demand() == 0,"only customers get blush and town demand is served")
	check(peaches.position.distance_to(clover.position) > .7 and peaches.position.distance_to(bean.position) > .7
		and clover.position.distance_to(bean.position) > .7,"customers spread out along the sidewalk")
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
	check(home.mayor_id == town.residents[0].resident_id and not town.hud.mayor_appoint.visible,"the appointed mayor survives reload")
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
	town.set_view(Town.View.TOWN)
	check(not town.hud.home_buttons["Do makeup"].visible,"a customer outside the salon has no direct makeup action")
	await call_to_chair(id)
	var first := Vector2(.40,.30)
	var last := Vector2(.60,.30)
	var middle := Vector2i(192,115)
	await tap(town.salon.tool_buttons[Tool.LINER])
	paint_gesture(first,last,true)
	check(town.salon.paint.get_pixelv(middle).a > .95,"touch drag paints a continuous line")
	await tap(town.salon.tool_buttons[Tool.ERASER])
	paint_gesture(Vector2(.50,.30),Vector2(.50,.30),false)
	check(town.salon.paint.get_pixelv(middle).a == 0.0 and town.salon.paint.get_pixel(163,115).a > .95,
		"mouse eraser removes just the touched part of the stroke")
	await tap(town.salon.tool_buttons[Tool.GLITTER])
	await tap(town.salon.ink_buttons[3])
	paint_gesture(Vector2(.34,.57),Vector2(.62,.57),true)
	var flecks := town.salon.paint.get_region(Rect2i(181,211,22,16))
	var tones := {}
	for y in flecks.get_height():
		for x in flecks.get_width():
			var pixel := flecks.get_pixel(x,y)
			tones[pixel.to_html()] = true
	check(tones.has("00000000") and tones.size() > 4,"glitter paints a trail of varied flecks with gaps")
	await tap(town.salon.tool_buttons[Tool.STENCILS])
	check(town.salon.stencil_options.visible,"Stencils opens the shape picker")
	await tap(town.salon.stencil_buttons[1])
	paint_gesture(Vector2(.68,.44),Vector2(.45,.68),false)
	check(town.salon.paint.get_pixel(261,168).is_equal_approx(Color("6945a7"))
		and town.salon.paint.get_pixel(172,261).a == 0.0,"mouse stamps the selected heart and colour once per press")
	await tap(town.salon.stencil_buttons[0])
	paint_gesture(Vector2(.005,.14),Vector2(.50,.10),true)
	check(town.salon.paint.get_pixel(1,53).a > .95 and town.salon.paint.get_pixel(192,38).a == 0.0,
		"touch stamps once and clips a partial stencil at the canvas edge")
	await tap(town.salon.tool_buttons[Tool.ERASER])
	paint_gesture(Vector2(.68,.44),Vector2(.68,.44),true)
	check(town.salon.paint.get_pixel(261,168).a == 0.0 and town.salon.paint.get_pixel(246,162).a > .95,
		"the eraser removes part of a stencil")
	await tap(town.salon.tool_buttons[Tool.STENCILS])
	var expression_masks := {}
	for index in range(4,town.salon.stencil_buttons.size()):
		var mark: Image = town.salon.stencil_images[index]
		if not mark.is_invisible():
			expression_masks[mark.get_data()] = true
	check(expression_masks.size() == 20,"the stencil picker has 20 distinct, visible expression marks")
	var impact_index := 4
	await tap(town.salon.stencil_buttons[impact_index])
	var solid_impact: Image = town.salon.stencil_images[impact_index]
	check(solid_impact.get_pixel(12,24).a > .9 and solid_impact.get_pixel(26,24).a > .9
		and solid_impact.get_pixel(43,24).a > .9 and solid_impact.get_pixel(19,24).a == 0.0
		and solid_impact.get_pixel(35,24).a == 0.0,"the impact stencil has three separate strokes")
	var transforms := town.salon.stencil_transform_buttons
	await tap(transforms[1])
	var rotated: Image = town.salon.active_stencil
	check(town.salon.stencil_angle == 15
		and mask_difference(rotated.get_region(Rect2i(10,10,48,48)),solid_impact) > 50.0,
		"rotate right turns the stencil 15 degrees around its centre")
	await tap(transforms[2])
	var horizontally_flipped := rotated.duplicate() as Image
	horizontally_flipped.flip_x()
	check(mask_difference(town.salon.active_stencil,horizontally_flipped) < 12.0,
		"the horizontal flip mirrors the turned stencil across the canvas")
	await tap(transforms[3])
	var vertically_flipped := horizontally_flipped.duplicate() as Image
	vertically_flipped.flip_y()
	check(mask_difference(town.salon.active_stencil,vertically_flipped) < 12.0,
		"the vertical flip mirrors the turned stencil across the canvas")
	await tap(transforms[0])
	check(town.salon.stencil_angle == 180,"rotate left turns the stencil back 15 degrees")
	var solid_transformed: Image = town.salon.active_stencil
	await tap(town.salon.ink_buttons[Town.Salon.GLITTER_INK])
	check(town.salon.tool == Tool.STENCILS and town.salon.stencil == impact_index
		and town.salon.stencil_angle == 180,"choosing Glitter keeps the selected stencil and orientation")
	paint_gesture(Vector2(.72,.72),Vector2(.45,.68),true)
	var stamp := town.salon.paint.get_region(Rect2i(242,242,68,68))
	var mask_matches := true
	var glitter_tones := {}
	for y in stamp.get_height():
		for x in stamp.get_width():
			var fleck := stamp.get_pixel(x,y)
			var solid := solid_transformed.get_pixel(x,y)
			mask_matches = mask_matches and absf(fleck.a-solid.a) <= 1.0/255.0
			if fleck.a > .95:
				glitter_tones[fleck.to_html()] = true
	check(mask_matches and glitter_tones.size() > 4 and town.salon.paint.get_pixel(172,261).a == 0.0,
		"the transformed glitter impact lines stamp once and preserve the gaps between strokes")
	await tap(town.salon.ink_buttons[3])
	check(town.salon.stencil_texture.get_image().get_data() == solid_transformed.get_data(),
		"the preview restores the solid colour in the selected orientation")
	await tap(town.salon.custom_ink_button)
	check(town.salon.colour_popup.visible,"the custom colour button opens the picker")
	town.salon.colour_picker.color = Color("1e98e2")
	await click_colour_popup(town.salon.apply_colour_button)
	check(not town.salon.colour_popup.visible and town.salon.ink_colour.is_equal_approx(Color("1e98e2")),
		"Use colour selects the custom swatch and returns to the stencil")
	await tap(town.salon.custom_ink_button)
	town.salon.colour_picker.color = Color("ea7c27")
	await click_colour_popup(town.salon.apply_colour_button)
	await tap(town.salon.custom_ink_button)
	await click_colour_popup(town.salon.recent_colour_buttons[1])
	check(town.salon.recent_colours == ["1e98e2","ea7c27"],"a reused custom swatch moves to the front without duplication")
	paint_gesture(Vector2(.30,.74),Vector2(.30,.74),false)
	check(town.salon.paint.get_pixel(126,283).is_equal_approx(Color("1e98e2")),
		"the transformed stencil stamps with the selected recent custom colour")
	var saved_paint := town.salon.paint.get_data()
	await tap(town.salon.save_button)
	check(not town.salon.visible and town.residents[1].makeup_image == null
		and not town.selected.head_space.get_node("Blush").visible,"save applies makeup to just the called capybara")
	town.free()
	open_town()
	town.select_index(3)
	check(town.salon.recent_colours == ["1e98e2","ea7c27"],"recent makeup colours persist after reload")
	check(town.selected.makeup_image != null and town.selected.makeup_image.get_pixelv(middle).a == 0.0
		and town.selected.makeup_image.get_pixel(163,115).a > .95,"paint and selective erasure persist after reload")
	check(town.selected.makeup_image != null and town.selected.makeup_image.get_data() == saved_paint,
		"glitter and stencils persist with the rest of the makeup")
	await call_to_chair(id)
	await tap(town.salon.clear_button)
	check(town.salon.paint.is_invisible() and not town.selected.makeup_image.is_invisible(),
		"Delete All previews a bare face before saving")
	var cancel := InputEventKey.new()
	cancel.physical_keycode = KEY_ESCAPE
	cancel.pressed = true
	root.push_input(cancel,true)
	check(not town.salon.visible and not town.selected.makeup_image.is_invisible(),"cancel preserves saved paint")
	await call_to_chair(id)
	await tap(town.salon.clear_button)
	await tap(town.salon.save_button)
	town.free()
	open_town()
	check(town.residents[3].makeup_image != null and town.residents[3].makeup_image.is_invisible()
		and not town.residents[3].head_space.get_node("Blush").visible,"Delete All persists after reload")
	check(town.residents[1].head_space.get_node("Blush").visible,"Delete All leaves other residents’ makeup in place")
	for suffix in [".home",".plots",".wardrobe"]:
		DirAccess.remove_absolute(save_prefix+suffix)
	print("Makeup shop failures: ",failures)
	quit(int(failures > 0))
