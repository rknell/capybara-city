extends SceneTree

const Editor = preload("res://scripts/plot_editor.gd")
const Routes = preload("res://scripts/home_routes.gd")
var errors := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		printerr("FAIL ",label)
		errors += 1

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var e := Editor.new()
	e.path = "user://plot-test-%s.cfg" % OS.get_process_id()
	root.add_child(e)
	e.open()
	e.home_template(Vector2i(1,1))
	var count := e.pieces.size()
	check(count == 31,"template footprint includes the bathtub")
	e.home_template(Vector2i(1,1))
	check(e.pieces.size() == count and e.history.size() == 1,"preserve existing work")
	e.tool = "Chair"
	e.aim(e.ORIGIN+Vector3(1.25,0,2.0))
	check(e.target.x < 0,"second bed cell occupied")
	e.aim(e.ORIGIN+Vector3(2,0,2))
	check(e.pieces.size() == count,"preview only")
	e.commit()
	e.grab(Vector4i(0,2,2,1))
	e.aim(e.ORIGIN+Vector3(2.8,0,2))
	e.commit()
	check(not e.pieces.has(Vector4i(0,2,2,1)) and e.pieces.has(Vector4i(0,3,2,1)),"move")
	e.undo()
	check(e.pieces.has(Vector4i(0,2,2,1)),"undo move")
	var other := Editor.new()
	other.path = e.path
	root.add_child(other)
	check(other.pieces == e.pieces,"reload")
	other.home_template(Vector2i(9,1))
	check(other.pieces.size() == 2*count+1,"shop independent")
	other.tool = "Sage wall"
	other.draw_wall_run((other.ORIGIN+Vector3(6.4,0,0))+Vector3(.24,0,.01),(other.ORIGIN+Vector3(6.4,0,0))+Vector3(3.9,0,.05))
	check(other.stroke.size() == 5,"wall drag stages five edges")
	other.commit()
	check(other.pieces.size() == 2*count+6,"wall drag commits as a run")
	other.undo()
	check(other.pieces.size() == 2*count+1,"undo entire run")
	other.tool = "Tile floor"
	other.paint_area((other.ORIGIN+Vector3(6.4,0,0))+Vector3(.1,0,.1),(other.ORIGIN+Vector3(6.4,0,0))+Vector3(1.1,0,1.1))
	check(other.stroke.size() == 4,"area brush stages four tiles")
	other.commit()
	check(other.pieces[Vector4i(0,9,1,0)][0] == "Tile floor","paint over existing finish")
	var start := other.center(Vector2i(-23,-16))
	var end := start + Vector3(1.6,0,1.6)
	other.tool = "Wall"
	other.draw_wall_run(start,end)
	check(other.stroke.size() == 12,"diagonal drag outlines a 3 by 3 room")
	other.commit()
	var unfinished := Routes.new(other)
	check(not unfinished.room_at.has(Vector2i(-22,-15)),"walls alone do not form a finished house")
	other.filling = true
	other.tool = "Mint floor"
	other.aim(start)
	check(other.stroke.size() == 9,"floor fill stops at all four walls")
	other.commit()
	other.tool = "Lily Pond"
	other.preview_fill(Vector4i(0,-23,-16,2))
	check(other.stroke.size() == 12,"wall fill turns corners")
	other.commit()
	other.filling = false
	other.tool = "Door"
	other.aim(start+Vector3(0,0,1.99))
	check(other.target == Vector4i(0,-23,-13,3),"wallpaper accepts a door")
	other.commit()
	other.filling = true
	other.tool = "Ivory floor"
	other.aim(start)
	check(other.stroke.size() == 9,"floor fill stops at a doorway")
	other.commit()
	var routes := Routes.new(other)
	check(routes.room_at.has(Vector2i(-22,-15)),"new floor finishes count as indoor flooring")
	var facilities = Editor.Facilities
	var home_styles: Array = facilities.BATHTUBS + facilities.COUNTERS + facilities.LAMPS + facilities.LIGHTS + facilities.FRIDGES + facilities.COUCHES + facilities.SINKS + facilities.TVS
	for index in home_styles.size():
		var cell := Vector2i(-20+2*(index%14),-10+2*floori(index/14.0))
		var key := Vector4i(0,cell.x,cell.y,1)
		var style: String = home_styles[index]
		if style in facilities.COUNTERTOP_SINKS:
			other.tool = facilities.COUNTERS[0]
			other.aim(other.center(cell))
			other.commit()
			key += Editor.COUNTERTOP_OFFSET
		other.tool = style
		other.aim(other.center(cell))
		other.commit()
		check(other.pieces.get(key,[""])[0] == style and other.nodes.has(key),"catalogue style places a model · "+style)
	rug_placement(other)
	var wallpaper_reload := Editor.new()
	wallpaper_reload.path = other.path
	root.add_child(wallpaper_reload)
	check(wallpaper_reload.pieces == other.pieces,"new finishes and furniture styles survive reload")
	wallpaper_reload.free()
	DirAccess.remove_absolute(e.path)
	await rug_workshop()
	await wall_resize_workshop()
	await room_resize_workshop()
	await shared_wall_resize_workshop()
	await touch_workshop()
	await structure_workshop()
	await expanded_island()
	birdhouse_life()
	street_crossings()
	path_preference_and_wear()
	legacy_layout()
	reshape_house()
	print("World editor failures: ",errors)
	quit(int(errors>0))

func rug_placement(editor: Editor) -> void:
	var floor := editor.pieces.duplicate()
	for x in range(1,33):
		for z in range(-24,-12):
			floor[Vector4i(0,x,z,0)] = ["Oak floor",0]
	editor.apply(floor)
	for index in Editor.Facilities.RUGS.size():
		var key := Vector4i(0,2+6*index,-18,Editor.RUG_LAYER)
		var cell := Vector2i(key.y,key.z)
		var style: String = Editor.Facilities.RUGS[index]
		editor.tool = style
		editor.turns = 0
		editor.aim(editor.center(cell))
		editor.commit()
		var tiles := editor.cells(key,[style,0])
		var depth := 4 if index < 3 else 6
		var model: Node3D = editor.nodes.get(key)
		check(model != null and tiles.size() == 4*depth and cell+Vector2i(3,depth-1) in tiles,
			"rug places with the expected tile footprint · "+style)
		if model != null:
			var face := model.get_child(0) as MeshInstance3D
			check(is_equal_approx(face.scale.x,4*Editor.STEP-.06) and is_equal_approx(face.scale.z,depth*Editor.STEP-.06)
				and model.find_children("*","StaticBody3D",false,false).is_empty()
				and tiles.all(func(tile): return not editor.occupied_cells.has(tile)),
				"rug has the expected shape and stays walkable · "+style)
		editor.aim(editor.center(cell+Vector2i.ONE))
		check(editor.target == Editor.NONE,"another rug cannot overlap · "+style)
	var circle := Vector4i(0,2,-18,Editor.RUG_LAYER)
	var legacy := editor.pieces.duplicate()
	legacy[circle] = [editor.pieces[circle][0],0]
	editor.apply(legacy)
	var circle_center: Vector3 = editor.nodes[circle].position
	var lens := Camera3D.new()
	editor.add_child(lens)
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.size = 5
	lens.look_at_from_position(circle_center+Vector3.UP*6,circle_center,Vector3.FORWARD)
	var corner := editor.center(Vector2i(circle.y,circle.z))+Vector3(-.34,.08,-.34)
	check(editor.pick(lens,lens.unproject_position(circle_center)) == circle
		and editor.pick(lens,lens.unproject_position(corner)) == Vector4i(0,circle.y,circle.z,0),
		"the rug is selectable inside its round edge and exposes the flooring in its corners")
	lens.free()
	var oval := Vector4i(0,26,-18,Editor.RUG_LAYER)
	var anchor := Vector2i(oval.y,oval.z)
	editor.grab(oval)
	editor.resize_rug(Vector2i.LEFT)
	editor.rotate_in_place()
	check(editor.rug_size(editor.pieces[oval]) == Vector2i(3,6) and editor.pieces[oval][1] == 1
		and editor.rug_cells.get(anchor+Vector2i(5,-2)) == oval and not editor.rug_cells.has(anchor+Vector2i(5,-3)),
		"rotating a resized oval rug swaps its footprint axes")
	var moved := oval+Vector4i(0,0,1,0)
	editor.aim(editor.center(Vector2i(moved.y,moved.z)))
	editor.commit()
	check(editor.rug_size(editor.pieces.get(moved,["",0])) == Vector2i(3,6) and not editor.pieces.has(oval),
		"moving a rotated rug preserves its size")
	editor.tool = "Chair"
	var chair := Vector4i(0,moved.y+2,moved.z-2,1)
	editor.aim(editor.center(Vector2i(chair.y,chair.z)))
	editor.commit()
	check(editor.pieces.has(chair) and editor.pieces.has(moved),"furniture can sit on a rug")
	editor.demolish(moved)
	check(not editor.pieces.has(moved) and editor.pieces.has(chair),"removing a rug leaves its furniture")
	editor.undo()
	check(editor.pieces.has(moved),"undo restores a rug under furniture")
	editor.demolish(Vector4i(0,moved.y,moved.z,0))
	check(not editor.pieces.has(moved),"removing flooring clears the rug it supports")
	editor.undo()
	check(editor.pieces.has(moved) and editor.pieces.has(chair),"undo restores the floor and rug")
	editor.tool = "Wall"
	editor.aim(editor.center(Vector2i(moved.y,moved.z))+Vector3(.38,0,0))
	check(editor.target == Editor.NONE,"a wall cannot cut through the rug")

func touch(at: Vector2, pressed: bool, index := 0) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.index = index
	event.pressed = pressed
	root.push_input(event,true)

func tap(at: Vector2) -> void:
	touch(at,true)
	touch(at,false)

func structure_workshop() -> void:
	var town = load("res://scenes/town.tscn").instantiate()
	var editor: Editor = town.editor
	editor.path = "user://structure-input-%s.cfg" % OS.get_process_id()
	town.home.path = editor.path + ".home"
	root.add_child(town)
	var first := editor.structure_template(Vector2i(-7,1),Editor.Facilities.HOME)
	var second := editor.structure_template(Vector2i(0,1),Editor.Facilities.HOME)
	var local := Vector4i(0,-4,1,1)
	var remote := Vector4i(0,3,1,1)
	var layout := editor.pieces.duplicate(true)
	town._build_action("Build")
	town.use_structure(Editor.Facilities.HOME,first)
	await process_frame
	await process_frame
	var center := editor.center(Vector2i(remote.y,remote.z))
	town.camera.look_at_from_position(center+Vector3.UP*8,center,Vector3.FORWARD)
	var at: Vector2 = town.camera.unproject_position(center)
	check(editor.pick(town.camera,at) == remote and not town.hud.over_panel(at),"neighboring fridge is visible and under the pointer")
	mouse(at,true)
	mouse(at,false)
	tap(at)
	check(not town.hud.fridge_panel.visible and editor.pieces == layout,"mouse and touch ignore a neighboring fridge in structure mode")
	town._build_action("Demolish")
	tap(at)
	check(editor.pieces == layout,"structure mode protects a neighboring fixture from demolition")
	town._build_action("Undo")
	check(editor.structures.has(second) and editor.pieces == layout,"structure mode protects a neighboring building from undo")
	town._build_action("Floor")
	town._build_action("Tile floor")
	var local_center := editor.center(Vector2i(local.y,local.z))
	editor.paint_area(local_center,center)
	editor.commit()
	check(editor.pieces == layout,"a floor stroke crossing the structure boundary is rejected as one edit")
	town.camera.look_at_from_position(local_center+Vector3.UP*8,local_center,Vector3.FORWARD)
	tap(town.camera.unproject_position(local_center))
	check(town.hud.fridge_panel.visible and town.fridge_key == local,"the selected structure's fridge still opens")
	town._build_action("Done")
	town.camera.look_at_from_position(center+Vector3.UP*8,center,Vector3.FORWARD)
	tap(at)
	check(town.hud.fridge_panel.visible and town.fridge_key == remote,"the neighboring fridge opens from Town view")
	for path in [editor.path,town.home.path]:
		DirAccess.remove_absolute(path)
	town.free()

func rug_workshop() -> void:
	var town = load("res://scenes/town.tscn").instantiate()
	var editor: Editor = town.editor
	editor.path = "user://rug-input-%s.cfg" % OS.get_process_id()
	town.home.path = editor.path + ".home"
	root.add_child(town)
	var cell := Vector2i(0,0)
	var fridge := Vector4i(0,cell.x,cell.y,1)
	var rug := Vector4i(0,cell.x,cell.y,Editor.RUG_LAYER)
	var layout := {fridge:["Fridge",0,editor.new_piece_id()]}
	for x in 4:
		for z in 5:
			layout[Vector4i(0,x,z,0)] = ["Oak floor",0]
	editor.apply(layout)
	town._build_action("Build")
	town._build_action("Type:Home")
	town._build_action("Furniture")
	town._build_action("Daisy rug")
	await process_frame
	await process_frame
	var center := editor.center(cell)
	town.camera.look_at_from_position(center+Vector3.UP*8,center,Vector3.FORWARD)
	var at: Vector2 = town.camera.unproject_position(center)
	check(editor.pick(town.camera,at) == fridge and not town.hud.over_panel(at),"rug placement targets a visible fridge")
	for delta in [Vector2i.LEFT,Vector2i.UP]:
		var resize: Button = town.hud.rug_resize_buttons[delta]
		tap(resize.get_global_rect().get_center())
	check(town.hud.rug_size_label.text.contains("3 × 3") and town.hud.rug_resize_buttons[Vector2i.UP].disabled,
		"touch controls can shrink both sides to three tiles")
	mouse(at,true)
	mouse(at,false)
	check(not town.hud.fridge_panel.visible and editor.pieces.has(rug) and editor.pieces[fridge] == layout[fridge],
		"mouse places the rug under the fridge without opening it")
	if editor.pieces.has(rug):
		check(editor.cells(rug,editor.pieces[rug]).size() == 9,"placed rug uses the selected size")
		town._build_action("Undo")
		tap(at)
		check(not town.hud.fridge_panel.visible and editor.pieces.has(rug),"touch places the rug without opening the fridge")
		town._build_action("Move")
		var rug_at: Vector2 = town.camera.unproject_position(editor.nodes[rug].position)
		tap(rug_at)
		await process_frame
		await process_frame
		var lengthen: Button = town.hud.rug_resize_buttons[Vector2i.DOWN]
		tap(lengthen.get_global_rect().get_center())
		tap(lengthen.get_global_rect().get_center())
		tap(lengthen.get_global_rect().get_center())
		check(editor.rug_size(editor.pieces[rug]) == Vector2i(3,5),"Move resizes a placed rug up to the floor edge")
		town._build_action("Undo")
		check(editor.rug_size(editor.pieces[rug]) == Vector2i(3,4),"undo restores the previous valid size")
	town._build_action("Done")
	town.camera.look_at_from_position(center+Vector3.UP*8,center,Vector3.FORWARD)
	tap(at)
	check(town.hud.fridge_panel.visible,"the fridge still opens outside rug placement")
	for path in [editor.path,town.home.path]:
		DirAccess.remove_absolute(path)
	town.free()

func wall_resize_workshop() -> void:
	var town = load("res://scenes/town.tscn").instantiate()
	var editor: Editor = town.editor
	editor.path = "user://wall-resize-%s.cfg" % OS.get_process_id()
	town.home.path = editor.path + ".home"
	root.add_child(town)
	var first := Vector4i(0,0,0,3)
	var step := Vector4i(0,1,0,0)
	var end := first+step
	var window := first+step*4
	var original := {first:["Sage wall",0],end:["Sage wall",0],window:["Window",0]}
	editor.apply(original)
	town._build_action("Build")
	town._build_action("Type:Home")
	town._build_action("Move")
	await process_frame
	await process_frame
	var anchor: Vector3 = editor.nodes[end].position+Vector3.UP*.92
	town.camera.look_at_from_position(anchor+Vector3.UP*9,anchor,Vector3.FORWARD)
	var at: Vector2 = town.camera.unproject_position(anchor)
	var outside: Vector2 = town.camera.unproject_position(anchor+Vector3.RIGHT*Editor.STEP*4)
	motion(at)
	check(editor.highlighted == end,"Move outlines a wall under the pointer")
	var edits := editor.history.size()
	mouse(at,true)
	motion(outside)
	check(editor.stroke == [end+step,end+step*2] and editor.pieces == original,"wall resize previews matching sections up to a window")
	mouse(outside,false)
	check(editor.pieces.get(end+step*2) == original[end] and editor.pieces.get(window) == original[window]
		and not editor.pieces.has(window+step) and editor.history.size() == edits+1,"mouse extends a wall as one edit without replacing an opening")
	var extended := editor.pieces.duplicate()
	var outer: Vector2 = town.camera.unproject_position(anchor+Vector3.RIGHT*Editor.STEP*2)
	mouse(outer,true)
	motion(at)
	mouse(at,false)
	check(editor.pieces == extended and editor.history.size() == edits+1,"trimming from the window would leave a gap, so the wall stays joined")
	var open_end: Vector2 = town.camera.unproject_position(anchor-Vector3.RIGHT*Editor.STEP)
	var inward: Vector2 = town.camera.unproject_position(anchor+Vector3.RIGHT*Editor.STEP*3)
	touch(open_end,true)
	drag_touch(inward,inward-open_end)
	check(editor.deletion.size() == 3 and editor.pieces == extended,"wall shrink previews the trim down to one section")
	touch(inward,false)
	check(editor.pieces == {end+step*2:original[first],window:original[window]},"touch trims only the open end")
	town._build_action("Undo")
	check(editor.pieces == extended,"undo restores the trimmed wall sections")
	town._build_action("Undo")
	check(editor.pieces == original,"undo removes the wall extension")
	var joined := original.duplicate()
	joined[Vector4i(0,0,-1,2)] = ["Wall",0]
	editor.apply(joined)
	mouse(open_end,true)
	motion(at)
	check(editor.deletion.is_empty() and editor.status.contains("joined"),"a wall meeting a corner has no shrink preview")
	mouse(at,false)
	var across: Vector2 = town.camera.unproject_position(anchor-Vector3.RIGHT*Editor.STEP+Vector3.BACK*Editor.STEP*3)
	mouse(at,true)
	motion(across)
	mouse(across,false)
	check(editor.pieces == joined,"dragging across a wall leaves the corner and wall intact")
	for path in [editor.path,town.home.path]:
		DirAccess.remove_absolute(path)
	town.free()

func room_resize_workshop() -> void:
	var town = load("res://scenes/town.tscn").instantiate()
	var editor: Editor = town.editor
	editor.path = "user://room-resize-%s.cfg" % OS.get_process_id()
	town.home.path = editor.path + ".home"
	root.add_child(town)
	var wall := Vector4i(0,2,0,3)
	var door := Vector4i(0,1,0,3)
	var window := Vector4i(0,0,0,3)
	var chair := Vector4i(0,2,1,1)
	var outward := Vector4i(0,0,-1,0)
	var original := {chair:["Chair",0],Vector4i(0,1,-1,0):["Path",0]}
	for tile in 4:
		for z in 4:
			original[Vector4i(0,tile,z,0)] = ["Oak floor",0]
		original[Vector4i(0,tile,0,3)] = ["Sage wall",0]
		original[Vector4i(0,tile,4,3)] = ["Wall",0]
		original[Vector4i(0,0,tile,2)] = ["Cream wall",0]
		original[Vector4i(0,4,tile,2)] = ["Cream wall",0]
	original[door] = ["Door",0]
	original[window] = ["Arch window",0]
	var sites := {"room-test":{"type":Editor.Facilities.HOME,"cell":Vector2i.ZERO}}
	editor.apply(original,false,sites)
	town._build_action("Build")
	town.use_structure(Editor.Facilities.HOME,"room-test")
	town._build_action("Move")
	await process_frame
	await process_frame
	var center: Vector3 = editor.nodes[wall].position
	town.camera.look_at_from_position(center+Vector3.UP*9,center,Vector3.FORWARD)
	var at: Vector2 = town.camera.unproject_position(center)
	var outside: Vector2 = town.camera.unproject_position(center+Vector3.FORWARD*Editor.STEP)
	var inside: Vector2 = town.camera.unproject_position(center+Vector3.BACK*Editor.STEP)
	var blocked: Vector2 = town.camera.unproject_position(center+Vector3.BACK*Editor.STEP*2)
	mouse(at,true)
	motion(outside)
	check(editor.status.begins_with("Expand room") and editor.pieces == original,"dragging outward previews a room expansion before release")
	mouse(outside,false)
	var expanded := Editor.indoor_areas(editor.pieces,editor.structures)
	check(expanded.finished.get(Vector2i.ZERO,{}).size() == 20 and editor.pieces.get(door+outward) == original[door]
		and editor.pieces.get(window+outward) == original[window] and editor.pieces.get(Vector4i(0,0,-1,2)) == ["Cream wall",0],
		"expanding a selected home extends flooring and connecting walls and carries door and window along")
	town._build_action("Undo")
	check(editor.pieces == original,"one undo restores the room after expansion")
	touch(at,true)
	drag_touch(inside,inside-at)
	touch(inside,false)
	var shrunk := Editor.indoor_areas(editor.pieces,editor.structures)
	check(shrunk.finished.get(Vector2i(0,1),{}).size() == 12 and editor.pieces.get(door-outward) == original[door]
		and editor.pieces.get(Vector4i(0,1,0,0)) == ["Path",0] and editor.pieces.get(chair) == original[chair]
		and editor.structures["room-test"].cell == Vector2i(0,1),"shrinking keeps the room closed, connects the door path and keeps its structure and furniture")
	var reloaded := Editor.new()
	reloaded.path = editor.path
	root.add_child(reloaded)
	check(reloaded.pieces == editor.pieces and reloaded.structures == editor.structures,"the resized room and moved anchor survive reload")
	reloaded.free()
	town._build_action("Undo")
	check(editor.pieces == original and editor.structures == sites,"undo restores the room and its original anchor")
	mouse(at,true)
	motion(blocked)
	mouse(blocked,false)
	check(editor.pieces == original and editor.status.contains("Move items"),"resize cannot sweep through furniture")
	for path in [editor.path,town.home.path]:
		DirAccess.remove_absolute(path)
	town.free()

func shared_wall_resize_workshop() -> void:
	var town = load("res://scenes/town.tscn").instantiate()
	var editor: Editor = town.editor
	editor.path = "user://shared-wall-resize-%s.cfg" % OS.get_process_id()
	town.home.path = editor.path + ".home"
	root.add_child(town)
	var wall := Vector4i(0,3,0,2)
	var door := Vector4i(0,3,1,2)
	var step := Vector4i(0,1,0,0)
	var original := {}
	for x in 6:
		for z in 3:
			original[Vector4i(0,x,z,0)] = ["Oak floor" if x < 3 else "Tile floor",0]
		original[Vector4i(0,x,0,3)] = ["Cream wall",0]
		original[Vector4i(0,x,3,3)] = ["Cream wall",0]
	for z in 3:
		original[Vector4i(0,0,z,2)] = ["Wall",0]
		original[Vector4i(0,3,z,2)] = ["Sage wall",0]
		original[Vector4i(0,6,z,2)] = ["Wall",0]
	original[door] = ["Door",0]
	var sites := {"shared-test":{"type":Editor.Facilities.HOME,"cell":Vector2i(3,1)}}
	editor.apply(original,false,sites)
	town._build_action("Build")
	town.use_structure(Editor.Facilities.HOME,"shared-test")
	town._build_action("Move")
	await process_frame
	await process_frame
	var center: Vector3 = editor.nodes[wall].position
	town.camera.look_at_from_position(center+Vector3.UP*9,center,Vector3.FORWARD)
	var at: Vector2 = town.camera.unproject_position(center)
	var right: Vector2 = town.camera.unproject_position(center+Vector3.RIGHT*Editor.STEP)
	var left: Vector2 = town.camera.unproject_position(center+Vector3.LEFT*Editor.STEP)
	mouse(at,true)
	motion(right)
	check(editor.status.begins_with("Move shared wall") and editor.pieces == original,"a shared wall previews moving both enclosures")
	mouse(right,false)
	var rooms: Dictionary = Editor.indoor_areas(editor.pieces,editor.structures).enclosed
	check(rooms.get(Vector2i(0,0),[]).size() == 12 and rooms.get(Vector2i(5,0),[]).size() == 6
		and editor.pieces.get(door+step) == original[door] and editor.pieces.get(Vector4i(0,3,1,0)) == ["Oak floor",0]
		and editor.structures["shared-test"].cell == Vector2i(4,1),"shared wall carries the door, transfers flooring, and keeps both rooms enclosed")
	town._build_action("Undo")
	check(editor.pieces == original and editor.structures == sites,"shared wall resize undoes as one edit")
	touch(at,true)
	drag_touch(left,left-at)
	touch(left,false)
	rooms = Editor.indoor_areas(editor.pieces,editor.structures).enclosed
	check(rooms.get(Vector2i(0,0),[]).size() == 6 and rooms.get(Vector2i(5,0),[]).size() == 12
		and editor.pieces.get(door-step) == original[door] and editor.pieces.get(Vector4i(0,2,1,0)) == ["Tile floor",0],
		"touch can resize the shared wall in the opposite direction with the receiving room's floor")
	town._build_action("Undo")
	var past: Vector2 = town.camera.unproject_position(center+Vector3.RIGHT*3*Editor.STEP)
	mouse(at,true)
	motion(past)
	mouse(past,false)
	check(editor.pieces == original and editor.status.contains("Both rooms"),"a shared wall cannot erase one of the rooms")
	town._build_action("Done")
	var offset_rooms := original.duplicate()
	for x in range(3,6):
		offset_rooms.erase(Vector4i(0,x,3,3))
		offset_rooms[Vector4i(0,x,5,3)] = ["Cream wall",0]
		for z in [3,4]:
			offset_rooms[Vector4i(0,x,z,0)] = ["Tile floor",0]
	for z in [3,4]:
		offset_rooms[Vector4i(0,3,z,2)] = ["Wall",0]
		offset_rooms[Vector4i(0,6,z,2)] = ["Wall",0]
	editor.apply(offset_rooms)
	editor.grab(wall)
	editor.preview_wall_resize(Vector3.RIGHT*Editor.STEP)
	editor.commit()
	rooms = Editor.indoor_areas(editor.pieces,editor.structures).enclosed
	check(rooms.get(Vector2i(0,0),[]).size() == 12 and rooms.get(Vector2i(5,0),[]).size() == 12
		and editor.pieces.get(Vector4i(0,3,3,3)) == ["Cream wall",0],"a shared wall extends the shorter room's corner when the rooms have different depths")
	for path in [editor.path,town.home.path]:
		DirAccess.remove_absolute(path)
	town.free()

func touch_workshop() -> void:
	var town = load("res://scenes/town.tscn").instantiate()
	town.editor.path = "user://plot-input-%s.cfg" % OS.get_process_id()
	town.home.path = town.editor.path + ".home"
	root.add_child(town)
	await process_frame
	await process_frame
	var entry_tools := town.hud.build_entry.get_child(0) as HBoxContainer
	var demolish_button := entry_tools.get_child(0) as Button
	var move_button := entry_tools.get_child(1) as Button
	var build_button := entry_tools.get_child(2) as Button
	var entry_rect: Rect2 = town.hud.build_entry.get_global_rect()
	check(not town.hud.hint.visible and entry_rect.position.x == 26 and is_equal_approx(entry_rect.end.y,town.hud.surface.size.y - 20),"Town shows Build at the bottom left without a gesture prompt")
	check(not town.hud.build_entry.get_global_rect().intersects(town.hud.zoom_panel.get_global_rect()),"Build and camera controls do not overlap")
	tap(demolish_button.get_global_rect().get_center())
	check(town.building and town.category == "Demolish" and not town.hud.type_panel.visible,"Town bulldozer opens Demolish directly")
	var workshop_demolish := town.hud.edit_buttons["Demolish"] as Button
	check(workshop_demolish.is_visible_in_tree() and workshop_demolish.button_pressed and workshop_demolish.icon == demolish_button.icon,"Workshop shows the same active bulldozer")
	await process_frame
	check(workshop_demolish.get_global_rect().is_equal_approx(demolish_button.get_global_rect()),"Bulldozer stays in place when the workshop opens")
	town._build_action("Done")
	await process_frame
	tap(move_button.get_global_rect().get_center())
	check(town.building and town.category == "Move" and not town.hud.type_panel.visible,"Town Move opens Move directly")
	var workshop_move := town.hud.edit_buttons["Move"] as Button
	check(workshop_move.is_visible_in_tree() and workshop_move.button_pressed and workshop_move.icon == move_button.icon,"Workshop shows the same active Move button")
	await process_frame
	check(workshop_move.get_global_rect().is_equal_approx(move_button.get_global_rect()),"Move stays next to the bulldozer when the workshop opens")
	town._build_action("Choose structure")
	check(town.hud.type_panel.visible and not workshop_move.disabled,"Move stays available while choosing a structure")
	tap(workshop_move.get_global_rect().get_center())
	check(town.category == "Move" and not town.hud.type_panel.visible,"Move leaves the structure picker and activates the tool")
	town._build_action("Done")
	await process_frame
	var build_at := build_button.get_global_rect().get_center()
	mouse(build_at,true)
	mouse(build_at,false)
	check(town.building and town.category == "Outdoors" and town.structure_id.is_empty()
		and town.hud.type_panel.is_visible_in_tree() and "Road" in town.hud.palette_options,
		"clicking Build opens the outdoor tools and the structure picker together")
	await process_frame
	await process_frame
	town._build_action("Bench")
	var bench_at: Vector2 = town.camera.unproject_position(town.editor.ORIGIN+Vector3(2,.06,2))
	tap(bench_at)
	check(town.editor.pieces.get(Vector4i(0,2,2,1),[""])[0] == "Bench" and town.editor.structures.is_empty()
		and town.hud.type_panel.visible,"outdoor pieces can be placed with the picker open")
	town._build_action("Undo")
	town._build_action("Path")
	var path_end: Vector2 = town.camera.unproject_position(town.editor.ORIGIN+Vector3(2.8,.06,2))
	mouse(bench_at,true)
	motion(path_end)
	mouse(path_end,false)
	check(town.editor.pieces.get(Vector4i(0,2,2,0),[""])[0] == "Path"
		and town.editor.pieces.get(Vector4i(0,3,2,0),[""])[0] == "Path","the outdoor path tool paints a dragged area")
	town._build_action("Undo")
	town._build_action("Bench")
	var type_button: Button = town.hud.buttons.filter(func(button): return button.text == "Structure type")[0]
	var close_picker: Button = town.hud.buttons.filter(func(button): return button.tooltip_text == "Close structure picker")[0]
	await process_frame
	await process_frame
	var type_scroll: ScrollContainer = town.hud.type_scroll
	var type_rows: Node = type_scroll.get_child(0)
	var type_count: int = Editor.Facilities.TYPES.size()+2
	check(type_rows is VBoxContainer and type_rows.get_child_count() == type_count
		and type_rows.get_children().all(func(row): return row is Button and row.icon != null),
		"one scroll column contains an icon row for every structure type")
	var scroll_at := type_scroll.get_global_rect().get_center()
	mouse(scroll_at,true,MOUSE_BUTTON_WHEEL_DOWN)
	await process_frame
	var wheel_offset := type_scroll.scroll_vertical
	check(wheel_offset > 0,"mouse wheel scrolls the structure list")
	touch(scroll_at,true)
	var swipe := Vector2(0,-125)
	drag_touch(scroll_at+swipe,swipe)
	touch(scroll_at+swipe,false)
	await process_frame
	check(type_scroll.scroll_vertical > wheel_offset and town.structure_type == Editor.Facilities.OUTDOORS,
		"dragging the list scrolls without choosing a structure")
	tap(close_picker.get_global_rect().get_center())
	check(not town.hud.type_panel.visible and town.category == "Outdoors" and town.editor.tool == "Bench",
		"closing the picker keeps the outdoor tool active")
	tap(type_button.get_global_rect().get_center())
	type_scroll.scroll_vertical = 0
	await process_frame
	await process_frame
	check(town.hud.type_panel.visible,"Structure type opens the picker")
	var home_button: Button = type_rows.get_children().filter(func(button): return button.text == Editor.Facilities.HOME)[0]
	tap(home_button.get_global_rect().get_center())
	var pos: Vector2 = town.camera.unproject_position(town.editor.ORIGIN+Vector3(2,.06,2))
	check(town.category == "Floor" and town.structure_id.is_empty() and not town.hud.type_panel.visible
		and not town.hud.category_buttons["Walls"].disabled
		and not town.hud.category_buttons["Outdoors"].visible,
		"choosing Home opens build tools immediately")
	town._build_action("Choose structure")
	await process_frame
	tap(close_picker.get_global_rect().get_center())
	check(not town.hud.type_panel.visible and town.structure_type == Editor.Facilities.HOME
		and town.category == "Floor" and town.hud.checklist_panel.visible,
		"closing the picker restores the checklist and keeps the chosen building tools")
	town._build_action("Walls")
	town._build_action("Door")
	tap(pos)
	check(town.editor.structures.is_empty() and town.editor.pieces.is_empty(),"a rejected first piece creates no structure")
	town._build_action("Floor")
	touch(pos,true)
	touch(pos+Vector2(70,20),true,1)
	touch(pos,false)
	touch(pos+Vector2(70,20),false,1)
	check(town.editor.target.x < 0 and town.editor.pieces.is_empty(),"two fingers leave no edit")
	touch(pos,true)
	check(town.editor.target.x == 0 and town.editor.pieces.is_empty(),"press previews before placement")
	touch(pos,false)
	check(town.editor.structures.get(town.structure_id,{}).get("cell") == Vector2i(2,2) and town.editor.pieces.has(Vector4i(0,2,2,0)),
		"the first touch places flooring and sets the home location")
	town._build_action("Undo")
	check(town.editor.structures.is_empty() and town.editor.pieces.is_empty() and town.category == "Floor" and town.structure_type == "Home",
		"one undo removes the first piece and its structure while keeping the chosen type")
	var drag_end: Vector2 = town.camera.unproject_position(town.editor.ORIGIN+Vector3(2.8,.06,2.8))
	mouse(pos,true)
	motion(drag_end)
	mouse(drag_end,false)
	check(town.editor.structures.get(town.structure_id,{}).get("cell") == Vector2i(2,2) and town.editor.pieces.size() == 4,
		"the first mouse stroke paints the area and uses the starting tile")
	town._build_action("Undo")
	tap(pos)
	tap(pos)
	check(town.hud.choices["Tile floor"].is_visible_in_tree(),"clicking laid floor opens finishes")
	await process_frame
	tap(town.hud.choices["Tile floor"].get_global_rect().get_center())
	check(town.editor.pieces[Vector4i(0,2,2,0)][0] == "Tile floor","refinish chosen square")
	town._build_action("Walls")
	town._build_action("Door")
	tap(pos)
	check(town.editor.pieces.size() == 1,"standalone door rejected")
	town._build_action("Wall")
	tap(pos)
	town._build_action("Door")
	tap(pos)
	check(["Door",0] in town.editor.pieces.values(),"door replaces wall")
	town._build_action("Furniture")
	town._build_action("Bed")
	tap(pos)
	town._build_action("Move")
	var first := Vector4i(0,2,2,1)
	var dest := Vector4i(0,3,2,1)
	for keys in [[first,dest],[dest,first]]:
		var anchor: Vector3 = town.editor.nodes[keys[0]].position
		var at: Vector2 = town.camera.unproject_position(anchor+Vector3(0,.37,.42))
		var end: Vector2 = town.camera.unproject_position(anchor+Vector3((keys[1].y-keys[0].y)*.8,.37,.42))
		motion(at)
		check(town.editor.highlighted == keys[0],"hover picks bed")
		mouse(at,true)
		motion(end)
		mouse(end,false)
		check(town.editor.pieces.has(keys[1]) and not town.editor.pieces.has(keys[0]) and town.editor.pieces.size()==3,"drag relocates exactly one bed")
	town._build_action("Demolish")
	var top: Vector2 = town.camera.unproject_position(town.editor.nodes[first].position+Vector3(0,.37,.42))
	motion(top)
	check(town.editor.highlighted == first and town.editor.nodes[first].get_child(0).material_overlay != null,"demolish outlines bed")
	tap(top)
	check(not town.editor.pieces.has(first) and town.editor.pieces.size()==2,"demolish removes one item")
	town._build_action("Undo")
	check(town.editor.pieces.has(first),"undo demolition")
	town._build_action("Done")
	var occupied: Vector2 = town.camera.unproject_position(town.editor.nodes[first].position+Vector3(0,.37,.42))
	tap(occupied)
	check(town.hud.bed_panel.visible and not town.building,"click bed in town opens its owner picker")
	check(not town.hud.bed_options.visible and not town.hud.bed_status.text.is_empty(),"incomplete home explains why the bed cannot be assigned")
	town._close_bed_picker()
	tap(build_button.get_global_rect().get_center())
	check(town.building,"the Build button reopens the world workshop")
	var door_header: Vector3 = town.editor.nodes[Vector4i(0,2,2,3)].position + Vector3.UP*1.12
	var before_selection: Dictionary = town.editor.pieces.duplicate()
	tap(town.camera.unproject_position(door_header))
	check(town.structure_type == "Home" and town.category == "Floor" and not town.hud.category_buttons["Outdoors"].visible
		and town.editor.pieces == before_selection,
		"tapping a structure from outdoor mode restores its build tools")
	var chair := Vector4i(0,3,2,1)
	var chair_layout: Dictionary = town.editor.pieces.duplicate()
	chair_layout[chair] = ["Spindle chair",2]
	town.editor.apply(chair_layout)
	town._build_action("Furniture")
	await process_frame
	tap(town.hud.palette_filter_buttons["Seating & tables"].get_global_rect().get_center())
	await process_frame
	tap(town.hud.palette_arrows[1].get_global_rect().get_center())
	await process_frame
	var velvet_choice: Button = town.hud.choices["Velvet chair"]
	check(velvet_choice.is_visible_in_tree(),"velvet chair is available in the catalogue")
	tap(velvet_choice.get_global_rect().get_center())
	check(town.editor.tool == "Velvet chair" and town.editor.pieces == chair_layout,
		"selecting a design leaves the placed chair alone until clicked")
	var chair_center := Editor.center(Vector2i(chair.y,chair.z))
	town.camera.look_at_from_position(chair_center+Vector3.UP*8,chair_center,Vector3.FORWARD)
	var chair_at: Vector2 = town.camera.unproject_position(chair_center)
	motion(chair_at)
	check(town.editor.highlighted == chair and town.editor.pieces == chair_layout,
		"hover outlines the matching chair without replacing it")
	mouse(chair_at,true)
	mouse(chair_at,false)
	var velvet_layout := chair_layout.duplicate()
	velvet_layout[chair] = ["Velvet chair",2]
	check(town.editor.pieces == velvet_layout,"clicking with a new chair design selected replaces the chair and keeps its rotation")
	town._build_action("Undo")
	check(town.editor.pieces == chair_layout,"undo restores the original chair")
	town.camera.look_at_from_position(chair_center+Vector3.UP*8,chair_center,Vector3.FORWARD)
	tap(chair_at)
	check(town.editor.pieces == velvet_layout,"touch also replaces the chair using the selected design")
	var restored := Editor.new()
	restored.path = town.editor.path
	root.add_child(restored)
	check(restored.pieces == town.editor.pieces and restored.structures == town.editor.structures,
		"placements and the home location survive leaving and reloading")
	town._build_action("Furniture")
	town._build_action("Bed")
	await process_frame
	var origin: Vector3 = town.editor.ORIGIN+Vector3(6.4,0,0)
	var center: Vector2 = town.camera.unproject_position(origin+Vector3(2,.06,2))
	motion(center)
	check(town.editor.preview.get_child_count() == 3,"bed preview shows two footprint tiles and its ghost")
	mouse(center,true,MOUSE_BUTTON_RIGHT)
	mouse(center,false,MOUSE_BUTTON_RIGHT)
	tap(center)
	var bed := Vector4i(0,10,2,1)
	check(town.editor.pieces.has(bed) and town.editor.pieces[bed][1] == 1,"right-click turns the bed before placement")
	town._build_action("Move")
	var bed_at: Vector2 = town.camera.unproject_position(origin+Vector3(2,.38,2))
	tap(bed_at)
	town._build_action("Rotate")
	check(town.editor.pieces[bed][1] == 2,"rotate turns a selected furnishing in place")
	town._build_action("Floor")
	town._build_action("Oak floor")
	var floor_a: Vector2 = town.camera.unproject_position(origin+Vector3(.4,.06,3.6))
	var floor_b: Vector2 = town.camera.unproject_position(origin+Vector3(2.8,.06,5.2))
	mouse(floor_a,true)
	motion(floor_b)
	mouse(floor_b,false)
	var before_demolition: Dictionary = town.editor.pieces.duplicate()
	check(before_demolition.size() == restored.pieces.size()+13,"paint commits a 4 by 3 area and keeps the bed")
	town._build_action("Demolish")
	mouse(floor_a,true)
	motion(floor_b)
	check(town.editor.deletion.size() == 12 and town.editor.preview.get_child_count() == 1,"demolition previews the entire box")
	var near_corner: Vector2 = town.camera.unproject_position(origin+Vector3(1.2,.06,4.4))
	motion(near_corner)
	check(town.editor.deletion.size() == 4,"shrinking the box removes tiles from the selection")
	mouse(near_corner,false)
	check(town.editor.pieces.size() == before_demolition.size()-4 and town.editor.pieces.has(bed),"box demolition removes only the final area")
	check(not town.editor.pieces.has(Vector4i(0,9,5,0)) and town.editor.pieces.has(Vector4i(0,10,5,0)),"adjacent flooring survives")
	town._build_action("Undo")
	check(town.editor.pieces == before_demolition,"one undo restores the demolition box")
	touch(floor_a,true)
	drag_touch(near_corner,near_corner-floor_a)
	touch(near_corner,false)
	check(town.editor.pieces.size() == before_demolition.size()-4,"touch drag demolishes the same box")
	town._build_action("Undo")
	check(not town.hud.category_buttons.has("Move") and town.hud.edit_buttons["Move"].text.is_empty(),"move is an icon outside the placement categories")
	town._build_action("Pan")
	var focus: Vector3 = town.town_focus
	var pan_start := Vector2(600,300)
	touch(pan_start,true)
	var pan_change := Vector2(140,0)
	drag_touch(pan_start+pan_change,pan_change)
	touch(pan_start+pan_change,false)
	check(focus != town.town_focus and town.editor.pieces == before_demolition,"touch Pan moves the camera without editing")
	tap(type_button.get_global_rect().get_center())
	await process_frame
	await process_frame
	var outdoor_button: Button = town.hud.buttons.filter(func(button): return button.text == "Outdoor space")[0]
	tap(outdoor_button.get_global_rect().get_center())
	check(town.category == "Outdoors" and town.structure_id.is_empty() and town.hud.category_buttons["Outdoors"].visible,
		"Outdoor space returns to outdoor mode")
	restored.free()
	DirAccess.remove_absolute(town.editor.path)
	town.free()

func expanded_island() -> void:
	var town = load("res://scenes/town.tscn").instantiate()
	town.editor.path = "user://island-test-%s.cfg" % OS.get_process_id()
	town.home.path = town.editor.path + ".home"
	root.add_child(town)
	var editor: Editor = town.editor
	var anchor := Vector2i(-24,-16)
	var roadside := anchor + Vector2i(2,7)
	town.town_focus = editor.center(anchor+Vector2i(3,5))
	town._build_action("Build")
	town._build_action("Choose structure")
	await process_frame
	await process_frame
	town._build_action("Road")
	var start: Vector2 = town.camera.unproject_position(editor.center(roadside)+Vector3.UP*.06)
	var corner: Vector2 = town.camera.unproject_position(editor.center(roadside+Vector2i(5,0))+Vector3.UP*.06)
	var end: Vector2 = town.camera.unproject_position(editor.center(roadside+Vector2i(5,4))+Vector3.UP*.06)
	mouse(start,true)
	motion(corner)
	motion(town.camera.unproject_position(editor.center(roadside+Vector2i(4,5))+Vector3.UP*.06))
	check(editor.stroke.size() == 5 and editor.stroke.back().z == roadside.y,"a road preview stays straight and shrinks as the pointer moves back")
	motion(end)
	mouse(end,false)
	var junction := roadside+Vector2i(5,0)
	check(editor.pieces.size() == 6 and editor.road_axes.get(junction) == 0,"a road drag stays on its starting axis")
	check(not town.hud.edit_buttons["Rotate"].disabled,"Road enables the Rotate button")
	var rotate_button: Button = town.hud.edit_buttons["Rotate"]
	tap(rotate_button.get_global_rect().get_center())
	check(editor.turns == 1,"the Rotate button sets the road north–south")
	mouse(corner,true,MOUSE_BUTTON_RIGHT)
	mouse(corner,false,MOUSE_BUTTON_RIGHT)
	check(editor.turns == 2,"right-click switches the road back to east–west")
	mouse(corner,true,MOUSE_BUTTON_RIGHT)
	mouse(corner,false,MOUSE_BUTTON_RIGHT)
	mouse(corner,true)
	motion(end)
	mouse(end,false)
	check(editor.pieces.size() == 10 and editor.road_axes.get(junction+Vector2i.DOWN) == 1,"Rotate draws a perpendicular road")
	check(editor.road_bends.get(junction) == Vector2i(-1,1),"joining two straight roads creates a bend")
	var outer_corner := junction+Vector2i(1,-1)
	check(editor.asphalt.get(outer_corner) == junction and editor.shoulder_nodes.get(outer_corner) != null and editor.shoulder_nodes[outer_corner].mesh is ArrayMesh,"the bend has a curved asphalt edge")
	town._build_action("Type:Home")
	town._build_action("Template")
	tap(town.camera.unproject_position(editor.center(anchor)))
	var house = town.home.graph.room_at.get(anchor)
	check(house != null and house.problem.is_empty(),"a home forms on distant land and its path connects to a drawn road")
	if house != null and house.beds.size() == 1:
		var bed: Dictionary = house.beds.values()[0]
		check(not town.home.town_route(town.residents[0].position,editor.center(bed.at)).is_empty(),"residents can route to a distant bed")
		check(town.home.assign_bed(town.residents[0],bed.id),"a resident can move into the distant home")
	town._build_action("Type:Outdoor space")
	var outdoor_objects := ["Tree","Fast food cart","Bench","Pond","Grocery stand","Water"]
	for index in outdoor_objects.size():
		var item: String = outdoor_objects[index]
		town._build_action("Outdoors")
		town._build_action(item)
		var layer := 0 if item == "Water" else 1
		var cell := anchor+Vector2i(6,-5 if item == "Water" else index*2-3)
		tap(town.camera.unproject_position(editor.center(cell)+Vector3.UP*.06))
		check(editor.pieces.get(Vector4i(0,cell.x,cell.y,layer),[""])[0] == item,item+" is placeable outside the building")
	var garden := anchor+Vector2i(13,-4)
	town.town_focus = editor.center(garden+Vector2i(3,3))
	town._update_camera()
	await process_frame
	await process_frame
	var items: Array = editor.Landscape.ITEMS
	for index in items.size():
		var item: String = items[index]
		var button: Button = town.hud.choices[item]
		if not button.visible:
			tap(town.hud.palette_arrows[1].get_global_rect().get_center())
			await process_frame
		check(button.is_visible_in_tree() and button.icon != null,item+" has a catalogue card")
		tap(button.get_global_rect().get_center())
		check(editor.tool == item,item+" can be selected from its page")
		var cell := garden+Vector2i(index%4*2,index/4*2)
		var key := Vector4i(0,cell.x,cell.y,1)
		tap(town.camera.unproject_position(editor.center(cell)+Vector3.UP*.06))
		check(editor.pieces.get(key,[""])[0] == item and editor.nodes.has(key),item+" places a model")
		check(town.home.graph.blocked(cell) == (item not in Editor.OUTDOOR_LIGHTS),
			item+" has the expected effect on resident routing")
	var birdhouse := garden+Vector2i(2,6)
	var birdhouse_key := Vector4i(0,birdhouse.x,birdhouse.y,1)
	town._build_action("Move")
	tap(town.camera.unproject_position(editor.center(birdhouse)+Vector3.UP*.75))
	town._build_action("Rotate")
	check(editor.pieces.get(birdhouse_key,["",0]) == ["Birdhouse",1],"a placed birdhouse can be rotated")
	town._build_action("Undo")
	check(editor.pieces.get(birdhouse_key,["",0]) == ["Birdhouse",0],"Undo restores the previous orientation")
	var reloaded := Editor.new()
	reloaded.path = editor.path
	root.add_child(reloaded)
	check(reloaded.pieces == editor.pieces,"distant house, road and outdoor pieces reload")
	check(reloaded.road_bends == editor.road_bends,"rounded bends regenerate on reload")
	reloaded.free()
	DirAccess.remove_absolute(editor.path)
	DirAccess.remove_absolute(town.home.path)
	town.free()

func birdhouse_life() -> void:
	var editor := Editor.new()
	editor.path = "user://birdhouse-test-%d.cfg" % OS.get_process_id()
	root.add_child(editor)
	editor.open()
	var house := Vector4i(0,4,3,1)
	var second := Vector4i(0,4,4,1)
	var tree := Vector4i(0,7,3,1)
	editor.tool = "Birdhouse"
	editor.aim(editor.center(Vector2i(house.y,house.z)))
	check(editor.preview.find_children("*","Node3D",true,false).all(func(node): return not node is Editor.Bird),
		"birdhouse preview has no birds")
	editor.commit()
	var model: Node3D = editor.nodes[house]
	var birds := model.get_children().filter(func(node): return node is Editor.Bird)
	check(birds.size() == 2,"a placed birdhouse starts with two birds")
	editor.apply({house:["Birdhouse",0], second:["Birdhouse",1], tree:["Tree",0]})
	var other: Node3D = editor.nodes[second]
	check(other.get_children().filter(func(node): return node is Editor.Bird).size() == 2,
		"a second birdhouse adds its own pair")
	check(editor.nodes[house] == model,"an unrelated edit keeps existing birds")
	for bird: Editor.Bird in birds:
		var visited := false
		for frame in 200:
			bird._process(.05)
			if bird.phase == Editor.Bird.Phase.PERCHING:
				var perch: Node3D = editor.nodes[tree]
				var spot := Editor.Bird.PERCHES["Tree"] + Vector3.RIGHT*(bird.index*2-1)*.07
				visited = bird.visible and bird.global_position.is_equal_approx(perch.to_global(spot))
			if visited and bird.phase == Editor.Bird.Phase.NESTING:
				break
		check(visited and not bird.visible and bird.position.is_equal_approx(Editor.Bird.ENTRANCE),
			"each bird flies to the tree and returns through its own entrance")
	if not birds.is_empty():
		var bird: Editor.Bird = birds[0]
		for frame in 200:
			bird._process(.05)
			if bird.phase == Editor.Bird.Phase.PERCHING:
				break
		editor.demolish(tree)
		bird._process(.05)
		check(bird.phase == Editor.Bird.Phase.RETURNING,"removing a perch sends the bird home")
	editor.demolish(house)
	check(not model.is_inside_tree(),"demolishing a birdhouse removes its pair")
	editor.undo()
	model = editor.nodes[house]
	check(model.get_children().filter(func(node): return node is Editor.Bird).size() == 2,
		"undo restores the pair")
	var moved := Vector4i(0,6,3,1)
	editor.grab(house)
	editor.aim(editor.center(Vector2i(moved.y,moved.z)))
	editor.commit()
	check(not editor.nodes.has(house) and editor.nodes.has(moved) and not model.is_inside_tree(),
		"moving a birdhouse moves its source without leaving birds behind")
	var reloaded := Editor.new()
	reloaded.path = editor.path
	root.add_child(reloaded)
	for key in [moved,second]:
		var loaded: Node3D = reloaded.nodes[key]
		check(loaded.get_children().filter(func(node): return node is Editor.Bird).size() == 2,
			"each saved birdhouse reloads with two birds")
	reloaded.free()
	DirAccess.remove_absolute(editor.path)
	editor.free()

func street_crossings() -> void:
	var town = load("res://scenes/town.tscn").instantiate()
	var editor: Editor = town.editor
	editor.path = "user://road-test-%s.cfg" % OS.get_process_id()
	town.home.path = editor.path + ".home"
	root.add_child(town)
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(editor.WORLD.position.x,0)))
	editor.extend_road(editor.center(Vector2i(editor.WORLD.end.x-1,0)))
	editor.commit()
	check("Road" not in editor.CATALOG["Floor"] and "Crosswalk" in editor.CATALOG["Outdoors"],"street tools belong to Outdoors")
	for z in range(-2,3):
		var cell := Vector2i(3,z)
		check(editor.asphalt.has(cell) if absi(z) < 2 else editor.sidewalks.has(cell),"road is three asphalt tiles plus two sidewalks")
	var north := editor.center(Vector2i(3,-2))
	var south := editor.center(Vector2i(3,2))
	var lane := editor.center(Vector2i(3,-1))
	check(town.home.town_route(north,south).is_empty(),"a road without crossings blocks routes across the island")
	check(town.constrain_street_step(north,lane) == north,"direct control also stops at unmarked asphalt")
	editor.tool = "Crosswalk"
	editor.aim(north)
	check(editor.target == editor.NONE,"crosswalk cannot be placed on the sidewalk")
	editor.aim(lane)
	editor.commit()
	check(editor.crossings.size() == 3,"a crosswalk spans all three asphalt tiles")
	check(not town.home.town_route(north,south).is_empty(),"residents can route across a crosswalk")
	check(town.constrain_street_step(north,lane) == lane,"direct control can enter the crosswalk")
	check(town.constrain_street_step(lane,editor.center(Vector2i(4,-1))) == lane,"walking sideways off crosswalk paint is blocked")
	var reloaded := Editor.new()
	reloaded.path = editor.path
	root.add_child(reloaded)
	check(reloaded.crossings == editor.crossings,"crosswalk regenerates after reloading")
	reloaded.free()
	editor.demolish(Vector4i(0,3,0,0))
	check(editor.crossings.is_empty() and editor.asphalt.size() == editor.WORLD.size.x*3,"removing a crosswalk leaves the road")
	editor.undo()
	check(not town.home.town_route(north,south).is_empty(),"undo restores access across the crosswalk")
	editor.tool = "Road"
	editor.rotate_piece()
	var vertical := Vector2i(10,13)
	editor.start_road(editor.center(vertical+Vector2i(0,-3)))
	editor.extend_road(editor.center(vertical+Vector2i(8,3)))
	editor.commit()
	check(editor.road_axes.get(vertical) == 1 and editor.road_axes.has(vertical+Vector2i(0,3)),"rotated road locks a diagonal drag to north–south")
	var west := editor.center(vertical+Vector2i(-2,0))
	var east := editor.center(vertical+Vector2i(2,0))
	var west_lane := editor.center(vertical+Vector2i.LEFT)
	editor.tool = "Crosswalk"
	editor.aim(west_lane)
	editor.commit()
	check(editor.crossings.get(vertical) == Vector2i.RIGHT and editor.crossings.has(vertical+Vector2i.RIGHT),"crosswalk spans the width of a rotated road")
	var crosswalk_key := Vector4i(0,vertical.x,vertical.y,0)
	check(editor.nodes.get(crosswalk_key) != null and is_equal_approx(editor.nodes[crosswalk_key].rotation.y,PI/2),"crosswalk markings rotate with the road")
	check(editor.center(vertical) in town.home.town_route(west,east),"residents use the rotated crosswalk")
	check(town.constrain_street_step(west,west_lane) == west_lane,"direct control can enter the rotated crosswalk")
	check(town.constrain_street_step(west_lane,west_lane+Vector3(0,0,editor.STEP)) == west_lane,"direct control stays on the rotated markings")
	reloaded = Editor.new()
	reloaded.path = editor.path
	root.add_child(reloaded)
	check(reloaded.crossings.get(vertical) == Vector2i.RIGHT and reloaded.pieces == editor.pieces,"the rotated road and crosswalk survive reload")
	reloaded.free()
	DirAccess.remove_absolute(editor.path)
	town.free()

func path_preference_and_wear() -> void:
	var town = load("res://scenes/town.tscn").instantiate()
	var editor: Editor = town.editor
	editor.path = "user://trail-test-%s.cfg" % OS.get_process_id()
	town.home.path = editor.path + ".home"
	root.add_child(town)
	var start := editor.center(Vector2i.ZERO)
	var finish := editor.center(Vector2i(6,0))
	var grass_middle := editor.center(Vector2i(3,0))
	for depth in [6,7,8]:
		var layout := {}
		for z in range(depth+1):
			layout[Vector4i(0,0,z,0)] = ["Path",0]
			layout[Vector4i(0,6,z,0)] = ["Path",0]
		for x in range(1,6):
			layout[Vector4i(0,x,depth,0)] = ["Path",0]
		editor.apply(layout)
		var route: Array[Vector3] = town.home.town_route(start,finish)
		check(not route.is_empty() and (grass_middle in route) == (depth >= 7),
			"grass shortcut requires at least 70%% savings (detour depth %d)" % depth)
	check(town.home.trail_counts.is_empty(),"planning a shortcut does not wear the grass")
	for pass_index in range(town.home.TRAIL_PASSES):
		for x in range(6):
			var a := editor.center(Vector2i(x,0))
			var b := editor.center(Vector2i(x+1,0))
			if pass_index%2 == 0:
				town.home.record_walk(a,b)
			else:
				town.home.record_walk(b,a)
		town.home.record_walk(start,editor.center(Vector2i.DOWN))
		check(town.home.trail_layer.get_child_count() == (6 if pass_index+1 == town.home.TRAIL_PASSES else 0),
			"traffic in both directions wears only the grass shortcut after enough passes")
	var used_edge := Vector4i(0,0,1,0)
	var idle_edge := Vector4i(1,0,2,0)
	var fade_seconds: float = town.home.TRAIL_FADE_SECONDS
	town.home.fade_trails(fade_seconds*.5)
	town.home.record_walk(start,editor.center(Vector2i.RIGHT))
	check(is_equal_approx(town.home.trail_strips[used_edge].material_override.albedo_color.a,1.0)
		and is_equal_approx(town.home.trail_strips[idle_edge].material_override.albedo_color.a,.5),
		"a new crossing restores only the segment it uses")
	check(town.home.save_state(),"save grass wear with the town")
	var reloaded = load("res://scenes/town.tscn").instantiate()
	reloaded.editor.path = editor.path
	reloaded.home.path = town.home.path
	root.add_child(reloaded)
	check(reloaded.home.trail_layer.get_child_count() == 6,"worn grass reappears after reopening the town")
	check(is_equal_approx(reloaded.home.trail_strips[idle_edge].material_override.albedo_color.a,.5),
		"the save preserves partial fading")
	reloaded.free()
	editor.tool = "Path"
	editor.paint_area(start,finish)
	editor.commit()
	check(town.home.trail_layer.get_child_count() == 0,"paving the shortcut covers the worn grass")
	editor.undo()
	check(town.home.trail_layer.get_child_count() == 6,"undo uncovers the worn grass")
	check(is_equal_approx(town.home.trail_strips[idle_edge].material_override.albedo_color.a,.5),
		"undo restores the current wear level")
	town.home.fade_trails(fade_seconds*.5)
	check(town.home.trail_layer.get_child_count() == 1 and not town.home.trail_counts.has(idle_edge),
		"unused segments disappear and clear their wear after fading")
	editor.apply({Vector4i.ZERO:["Path",0],Vector4i(0,6,0,0):["Path",0]})
	check(grass_middle in town.home.town_route(start,finish),"disconnected paths still allow reaching destinations over grass")
	DirAccess.remove_absolute(editor.path)
	DirAccess.remove_absolute(town.home.path)
	town.free()

func legacy_layout() -> void:
	var path := "user://legacy-world-test-%s.cfg" % OS.get_process_id()
	var cfg := ConfigFile.new()
	cfg.set_value("plots","pieces",{
		Vector4i(0,1,1,1):["Bed",0,"existing-bed"],
		Vector4i(1,4,1,1):["Fridge",0],
		Vector4i(1,4,3,1):["Register",0],
	})
	cfg.save(path)
	var editor := Editor.new()
	editor.path = path
	root.add_child(editor)
	check(editor.pieces.get(Vector4i(0,1,1,1)) == ["Bed",0,"existing-bed"],"legacy bed assignment survives")
	check(editor.pieces.get(Vector4i(0,12,1,1)) == ["Fridge",0,"legacy:1:4:1"],"legacy east fridge keeps its stock ID")
	check(editor.pieces.get(Vector4i(0,12,3,1)) == ["Register",0,1],"legacy grocery keeps its stock ID")
	editor.tool = "Tree"
	editor.aim(editor.center(Vector2i(-16,-10)))
	editor.commit()
	cfg.load(path)
	check(cfg.has_section("world"),"first edit saves the migrated world layout")
	editor.free()
	DirAccess.remove_absolute(path)

func reshape_house() -> void:
	var editor := Editor.new()
	editor.path = "user://reshape-house-test-%s.cfg" % OS.get_process_id()
	root.add_child(editor)
	var anchor := Vector2i(1,1)
	var id := editor.structure_template(anchor,Editor.Facilities.HOME)
	var bed := Vector4i(0,1,1,1)
	var bed_id: String = editor.pieces[bed][2]
	editor.grab(bed)
	editor.aim(editor.center(Vector2i(3,1)))
	editor.commit()
	var original := editor.pieces.duplicate()

	editor.tool = "Sage wall"
	var divider := editor.center(Vector2i(2,1))-Vector3.RIGHT*Editor.STEP*.49
	editor.draw_wall_run(divider,divider+Vector3.BACK*Editor.STEP*2)
	editor.commit()
	var graph := Routes.new(editor)
	check(graph.structure_id(Vector2i(3,1)) == id and graph.structure_id(anchor).is_empty(),
		"the original home ID follows the furnished side of a new wall")
	check(graph.bed_rooms.get(bed_id) == graph.structure_rooms.get(id),"the moved home keeps its original bed ID")
	var spare: Routes.Room = graph.room_at.get(anchor)
	check(spare != null and spare.doors.is_empty() and not spare.problem.is_empty(),
		"the enclosed spare space has its own room and needs an entrance")

	editor.tool = "Door"
	editor.aim(editor.center(anchor)-Vector3.BACK*Editor.STEP*.49)
	editor.commit()
	graph = Routes.new(editor)
	check(not graph.room_at[anchor].doors.is_empty() and graph.room_at[anchor] != graph.structure_rooms[id],
		"the spare space can get its own exterior door")
	editor.undo()

	editor.preview_demolition(editor.center(anchor),editor.center(anchor+Vector2i(0,2)))
	editor.demolish_stroke()
	graph = Routes.new(editor)
	check(graph.structure_rooms.has(id) and not graph.enclosed.has(anchor) and editor.pieces.get(Vector4i(0,2,1,2)) == ["Sage wall",0],
		"bulldozing the detached space keeps its existing shared wall")
	editor.undo()
	editor.undo()
	check(editor.pieces == original and editor.structures[id].cell == anchor,"undo restores the original house after a split")

	editor.preview_demolition(editor.center(anchor),editor.center(anchor+Vector2i(0,2)))
	editor.demolish_stroke()
	graph = Routes.new(editor)
	check(graph.structure_id(Vector2i(3,1)) == id and not graph.enclosed.has(anchor),
		"the bulldozer removes the old anchor and keeps the retained rooms enclosed under the same ID")
	check(graph.structure_rooms[id].cells.size() == 9 and not graph.structure_rooms[id].doors.is_empty(),
		"the shortened home keeps its remaining floor and exterior door")
	check(not editor.pieces.has(Vector4i(0,1,3,1)) and not editor.pieces.has(Vector4i(0,1,1,2)),
		"bulldozing the strip removes furniture and its original outer wall")
	for z in range(1,4):
		check(editor.pieces.get(Vector4i(0,2,z,2),[""])[0] in Editor.WALL_FINISHES,"bulldozer caps every exposed edge")
	var reloaded := Editor.new()
	reloaded.path = editor.path
	root.add_child(reloaded)
	check(reloaded.structures == editor.structures and reloaded.pieces == editor.pieces,
		"new walls and the reanchored home survive reload")
	reloaded.free()
	editor.undo()
	check(editor.pieces == original and editor.structures[id].cell == anchor,"one undo restores the whole bulldozer cut")

	editor.demolish(Vector4i(0,4,3,0))
	graph = Routes.new(editor)
	check(graph.structure_rooms[id].cells.size() == 11 and not graph.enclosed.has(Vector2i(4,3)),
		"tapping indoor flooring cuts and encloses one tile")
	editor.preview_demolition(editor.center(Vector2i(3,3)),editor.center(Vector2i(4,3)))
	editor.demolish_stroke()
	graph = Routes.new(editor)
	check(graph.structure_rooms.has(id) and graph.structure_rooms[id].cells.size() == 10,
		"a cut that includes grass preserves the wall around the retained corner")
	editor.undo()
	editor.undo()

	editor.preview_demolition(editor.center(anchor),editor.center(anchor+Vector2i(3,2)))
	editor.demolish_stroke()
	check(not editor.structures.has(id),"bulldozing an entire house removes its designation")
	editor.undo()
	check(editor.pieces == original and editor.structures.has(id),"undo restores a bulldozed house")
	DirAccess.remove_absolute(editor.path)
	editor.free()

func drag_touch(at: Vector2, change: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.position = at
	event.relative = change
	root.push_input(event,true)

func mouse(at: Vector2, pressed: bool, button := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.button_index = button
	event.pressed = pressed
	root.push_input(event,true)

func motion(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	root.push_input(event,true)
