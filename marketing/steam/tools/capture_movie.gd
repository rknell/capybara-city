extends SceneTree

const Town = preload("res://scripts/town.gd")
const Editor = preload("res://scripts/plot_editor.gd")
const Facilities = Town.Facilities
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(result: bool, description: String) -> void:
	if not result:
		failures += 1
		printerr("FAIL ",description)

func run() -> void:
	var town := Town.new()
	town.editor.multi_story_building_enabled = true
	var prefix := "user://home-furniture-%d" % OS.get_process_id()
	town.editor.path = prefix+".plots"
	town.home.path = prefix+".home"
	town.wardrobe_save_path = prefix+".wardrobe"
	root.add_child(town)
	await physics_frame
	var editor := town.editor
	var home := town.home
	home.next_decision = INF
	var host := town.residents[0]
	var guest := town.residents[1]
	var first = home.routines[host]
	var second = home.routines[guest]
	town.select_index(0)
	town.set_view(Town.View.PLAY)
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(-6,8)))
	editor.extend_road(editor.center(Vector2i(18,8)))
	editor.commit()
	var couch := Vector4i(0,2,1,1)
	var screen := Vector4i(0,2,4,1)
	var kitchen_cells := {}
	var layout: Dictionary = editor.pieces.duplicate()
	for x in range(1,7):
		for z in range(1,5):
			layout[Vector4i(0,x,z,0)] = ["Oak floor",0]
		layout[Vector4i(0,x,1,3)] = ["Wall",0]
		layout[Vector4i(0,x,5,3)] = ["Door" if x == 4 else "Wall",0]
	for z in range(1,5):
		for x in [1,7]:
			layout[Vector4i(0,x,z,2)] = ["Wall",0]
	layout[Vector4i(0,4,5,0)] = ["Path",0]
	layout[couch] = ["Velvet couch",0]
	layout[screen] = [Facilities.TV,2]
	layout[Vector4i(0,1,1,1)] = ["Bed",0,editor.new_piece_id()]
	layout[Vector4i(0,6,1,1)] = ["Country fridge",0,editor.new_piece_id()]
	layout[Vector4i(0,1,4,1)] = ["Stone soaking tub",0]
	for index in Facilities.KITCHEN_APPLIANCES.size():
		var key := Vector4i(0,8+index*2,2,1)
		var appliance: String = Facilities.KITCHEN_APPLIANCES[index]
		kitchen_cells[appliance] = key+editor.COUNTERTOP_OFFSET
		layout[key] = [Facilities.COUNTERS[index],0]
	var first_bench := Vector4i(0,8,2,1)
	var corner := Vector4i(0,8,1,1)
	layout[corner] = [Facilities.COUNTERS[2],1]
	layout[Vector4i(0,9,2,1)] = [Facilities.COUNTERS[4],0]
	editor.apply(layout)
	check(editor.rendered_piece(first_bench)[2] == [true,true,false,false],"mixed bench styles join into a corner worktop")
	var divider := Vector4i(0,8,2,3)
	layout[divider] = ["Wall",0]
	editor.apply(layout)
	check(editor.rendered_piece(first_bench)[2] == [false,true,false,false],"a wall separates neighboring worktops")
	editor.undo()
	editor.tool = "Air fryer"
	editor.aim(editor.center(Vector2i(8,4)))
	check(editor.target == editor.NONE and editor.status.contains("kitchen bench"),"an appliance needs a kitchen bench")
	town.set_view(Town.View.TOWN)
	town.town_focus = editor.center(Vector2i(first_bench.y,first_bench.z))
	town._update_camera()
	var worktop: Vector3 = editor.nodes[first_bench].position+Vector3.UP*editor.HomeArt.COUNTER_HEIGHT
	for appliance: String in kitchen_cells:
		var key: Vector4i = kitchen_cells[appliance]
		editor.tool = appliance
		editor.turns = 0
		if key == first_bench+editor.COUNTERTOP_OFFSET:
			town._aim_build(town.camera.unproject_position(worktop))
		else:
			editor.aim(editor.center(Vector2i(key.y,key.z)))
		editor.commit()
		check(editor.pieces.get(key,[""])[0] == appliance,"the appliance attaches to the bench · "+appliance)
	town.set_view(Town.View.PLAY)
	var mixer := first_bench+editor.COUNTERTOP_OFFSET
	editor.tool = "Toaster"
	editor.aim(editor.center(Vector2i(first_bench.y,first_bench.z)))
	check(editor.target == editor.NONE and editor.status.contains("already has"),"one appliance fits on each worktop")
	editor.grab(mixer)
	editor.aim(editor.center(Vector2i(corner.y,corner.z)))
	editor.commit()
	check(editor.pieces.get(corner+editor.COUNTERTOP_OFFSET,[]) == ["Stand mixer",1] and not editor.pieces.has(mixer),
		"an appliance can move to another bench and face its front")
	editor.undo()
	var moved_bench := Vector4i(0,8,4,1)
	editor.grab(first_bench)
	editor.rotate_in_place()
	check(editor.pieces[mixer][1] == 1,"rotating a worktop rotates the attached appliance")
	editor.update_story_visibility()
	check(editor.nodes[first_bench].visible and editor.nodes[mixer].visible,
		"the worktop and appliance stay visible after rotating in place")
	editor.aim(editor.center(Vector2i(corner.y,corner.z)))
	check(editor.target == Editor.NONE and editor.nodes[first_bench].visible and editor.nodes[mixer].visible,
		"a blocked destination leaves the worktop and appliance visible")
	editor.aim(editor.center(Vector2i(moved_bench.y,moved_bench.z)))
	check(not editor.nodes[first_bench].visible and not editor.nodes[mixer].visible,
		"a valid move preview replaces both the worktop and appliance")
	editor.commit()
	check(editor.pieces.get(moved_bench+editor.COUNTERTOP_OFFSET,[]) == ["Stand mixer",1] and not editor.pieces.has(mixer),
		"moving a kitchen bench carries its appliance")
	editor.demolish(moved_bench)
	check(not editor.pieces.has(moved_bench+editor.COUNTERTOP_OFFSET),"deleting a kitchen bench removes its appliance")
	editor.undo()
	editor.undo()
	editor.undo()
	check(editor.pieces.get(mixer,[]) == ["Stand mixer",0] and editor.rendered_piece(first_bench)[2] == [true,true,false,false],
		"undo restores the appliance and the connected worktop")
	var second_screen := Vector4i(0,3,4,1)
	var second_tile := Vector2i(3,4)
	var divided := editor.pieces.duplicate()
	divided[Vector4i(0,3,4,2)] = ["Wall",0]
	editor.apply(divided)
	editor.tool = Facilities.TVS[2]
	editor.turns = 2
	editor.aim(editor.center(second_tile))
	editor.commit()
	check(editor.pieces.has(screen) and editor.pieces.has(second_screen),"a wall keeps two TVs separate")
	editor.undo()
	editor.undo()
	editor.tool = Facilities.TVS[2]
	editor.turns = 1
	editor.aim(editor.center(second_tile))
	editor.commit()
	check(editor.pieces.has(screen) and editor.pieces.has(second_screen),"TVs facing different ways stay separate")
	editor.grab(second_screen)
	editor.rotate_in_place()
	check(not editor.pieces.has(screen) and Editor.wide_tv(editor.pieces[second_screen]),"turning a TV to match its neighbor merges the pair")
	editor.undo()
	check(editor.pieces[screen] == [Facilities.TV,2] and editor.pieces[second_screen] == [Facilities.TVS[2],1],
		"undo restores both TVs and their original styles and directions")
	editor.undo()
	editor.tool = Facilities.TVS[2]
	editor.turns = 2
	editor.aim(editor.center(second_tile))
	editor.commit()
	check(not editor.pieces.has(screen) and Editor.wide_tv(editor.pieces[second_screen])
		and editor.occupied_cells[Vector2i(2,4)] == second_screen,"placing side-by-side TVs creates one piece across both tiles")
	var moved_screen := Vector4i(0,4,3,1)
	editor.grab(second_screen)
	editor.aim(editor.center(Vector2i(4,3)))
	editor.commit()
	editor.grab(moved_screen)
	editor.rotate_in_place()
	check(not editor.pieces.has(second_screen) and editor.pieces[moved_screen][1] == 3
		and editor.occupied_cells[Vector2i(4,4)] == moved_screen,"the larger TV moves and rotates as one piece")
	editor.undo()
	editor.undo()
	var reloaded := Editor.new()
	reloaded.path = editor.path
	root.add_child(reloaded)
	check(reloaded.pieces == editor.pieces and reloaded.nodes[second_screen].get_meta("movie_width",1.0) > 1.0,
		"worktop appliances, bench layouts and the larger TV reload")
	reloaded.free()
	check(home.graph.rooms[0].problem.is_empty(),"the new fridge and tub satisfy home requirements")
	check(home.assign_bed(host,home.graph.rooms[0].beds.keys()[0]),"assign the movie and meal host a bed")
	var bed_key := Vector4i(0,1,1,1)
	var bed_id: String = first.bed_id
	for style: String in Facilities.BED_VARIANTS + [Facilities.BLUE_IRON_BED]:
		editor.replace_style(bed_key,style)
		check(editor.pieces[bed_key] == [style,0,bed_id] and home.bed_owner(bed_id) == host
			and home.can_assign_bed(bed_id) and editor.occupied_cells[Vector2i(1,2)] == bed_key,
			"restyling preserves the bed reservation, footprint and access · "+style)
	var bedding_model: Node3D = editor.nodes[bed_key]
	check(town.hud.bedding_choices.size() == 12 and editor.set_bedding(bed_key,"Ivory")
		and editor.nodes[bed_key] == bedding_model and not editor.set_bedding(bed_key,"Unknown sheet"),
		"the picker offers eleven new sets and the frame default, and validates bedding changes")
	editor.replace_style(bed_key,"Bed")
	check(editor.pieces[bed_key] == ["Bed",0,bed_id,"Ivory"],"bedding follows a frame style change")
	editor.undo()
	check(editor.set_bedding(bed_key,""),"frame default clears the saved bedding")
	editor.undo()
	var bedroom_reload := Editor.new()
	bedroom_reload.path = editor.path
	root.add_child(bedroom_reload)
	check(bedroom_reload.pieces.get(bed_key,[]) == [Facilities.BLUE_IRON_BED,0,bed_id,"Ivory"],
		"undo and reload restore the retired Blue iron bed, its sheets, and its original bed ID")
	bedroom_reload.free()
	first.cancel("Eat")
	first.cancel("Sleep")
	host.position = editor.center(Vector2i(2,2))
	host.visual.rotation.y = PI
	guest.position = editor.center(Vector2i(4,5))
	check(town.interaction_label() == "Sit on couch","a couch has a regular sitting action")
	home.change_friendship(host,guest,home.MAX_HEARTS)
	check(town.interaction_label() == "Invite a friend for movie night","a couch facing the TV offers an invitation")
	town.interact()
	for frame in 420:
		if host.sitting and guest.sitting:
			break
		await physics_frame
	check(host.sitting and guest.sitting and host.position.distance_to(guest.position) > .65,
		"the invited friend walks over and occupies the other cushion")
	check(first.message == "Watching a movie with "+guest.resident_name and is_instance_valid(first.food) and is_instance_valid(second.food),
		"both viewers watch the film and get popcorn")

	town.set_physics_process(false)
	town.set_process(false)
	town.set_view(Town.View.TOWN)
	home.game_time = 21*home.HOUR
	town._update_daylight(true)
	editor.tool = Facilities.CEILING_LIGHTS[0]
	editor.aim(editor.center(Vector2i(4,2)))
	editor.commit()
	var light_key := Vector4i(0,4,2,editor.CEILING_LAYER)
	if editor.fixture_light(light_key) != null:
		editor.update_fixture_light(light_key,85,Color("ffdbaf"))
		editor.fixture_light(light_key).visible = true
	town.hud.hide()
	town.camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	town.camera.size = 7.3
	town.zoom = 7.3
	town.town_focus = editor.center(Vector2i(3,3))
	var target := editor.center(Vector2i(3,3))+Vector3.UP*.5
	town.camera.look_at_from_position(target+Vector3(8,6,-1),target)
	town._update_cutaways()
	await process_frame
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png("res://marketing/steam/assets/screenshots/activity-14-movie-night.png")
	print("Movie night capture saved: ",result,"; regression failures: ",failures)
	quit(int(failures>0 or result!=OK))
