extends SceneTree

const Editor = preload("res://scripts/plot_editor.gd")
const Routes = preload("res://scripts/home_routes.gd")
const Neighborhood = preload("res://scripts/neighborhood.gd")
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
	placement_access(e)
	await restaurant_placement()
	material_wall_placement()
	await material_floor_placement()
	window_finishes()
	await room_wall_paint()
	furnished_rotation(e)
	e.home_template(Vector2i(1,1))
	var count := e.pieces.size()
	check(count == 32 and e.pieces[Vector4i(0,1,3,1)][0] in Editor.Facilities.BATHTUBS
		and e.pieces[Vector4i(0,2,1,1)][0] in Editor.Facilities.VANITIES,"the home template includes a bathtub and vanity")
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
	var existing_floor := Vector4i(0,-23,-16,0)
	var furnished_ground := other.pieces.duplicate()
	furnished_ground[existing_floor] = ["Tile floor",0]
	other.apply(furnished_ground)
	other.tool = "Wall"
	other.draw_wall_run(start,end)
	check(other.stroke.size() == 12 and other.room_floor_preview.size() == 8 and other.pieces == furnished_ground,
		"diagonal drag previews a 3 by 3 room with flooring on empty tiles")
	other.commit()
	var finished := Routes.new(other)
	check(finished.room_at.has(Vector2i(-22,-15)) and other.pieces[existing_floor][0] == "Tile floor",
		"diagonal drag finishes the room and preserves existing flooring")
	other.filling = true
	other.tool = "Mint floor"
	other.aim(end)
	check(other.stroke.size() == 8,"floor fill stops at the walls and preserves a different finish")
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
	other.aim(end)
	check(other.stroke.size() == 8,"floor fill stops at a doorway")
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
	await minimum_shape_workshop()
	shared_wall_resize_workshop()
	await touch_workshop()
	await structure_workshop()
	await expanded_island()
	birdhouse_life()
	forest_placement()
	natural_landscaping()
	joined_landscaping()
	planted_landscaping()
	decorative_landscaping()
	street_crossings()
	path_preference_and_wear()
	legacy_layout()
	reshape_house()
	print("World editor failures: ",errors)
	quit(int(errors>0))

func forest_placement() -> void:
	var editor := Editor.new()
	editor.path = "user://forest-test-%s.cfg" % OS.get_process_id()
	root.add_child(editor)
	var neighborhood := Neighborhood.new()
	root.add_child(neighborhood)
	neighborhood.assemble()
	neighborhood.grow_forest(editor)
	var batch: MultiMesh = neighborhood.forest_batches.keys()[0]
	var tree: Vector2i = neighborhood.forest_batches[batch].keys()[0]
	var full_count := batch.visible_instance_count
	check(full_count > 0 and editor.pieces.is_empty(),"undeveloped land has forest outside the placeable pieces")
	editor.tool = "Path"
	editor.aim(editor.center(tree))
	editor.commit()
	check(editor.pieces.get(Vector4i(0,tree.x,tree.y,0),[""])[0] == "Path"
		and batch.visible_instance_count == full_count-1,"a path clears the tree on its tile")
	editor.undo()
	check(batch.visible_instance_count == full_count,"undo restores forest on the path tile")
	var interior := Editor.WORLD.grow(-6)
	var anchor: Vector2i = neighborhood.forest_batches[batch].keys().filter(
		func(tile: Vector2i): return interior.has_point(tile)).front()
	var id := editor.structure_template(anchor,Editor.Facilities.HOME)
	check(not id.is_empty() and batch.visible_instance_count < full_count,"a furnished home clears its forested footprint")
	var reload := Editor.new()
	reload.path = editor.path
	root.add_child(reload)
	var reloaded_neighborhood := Neighborhood.new()
	root.add_child(reloaded_neighborhood)
	reloaded_neighborhood.assemble()
	reloaded_neighborhood.grow_forest(reload)
	var reloaded_batch: MultiMesh = reloaded_neighborhood.forest_batches.keys()[0]
	check(reloaded_batch.visible_instance_count == batch.visible_instance_count
		and reloaded_neighborhood.forest_batches[reloaded_batch] == neighborhood.forest_batches[batch],
		"loading a developed city restores the same forest")
	reloaded_neighborhood.free()
	reload.free()
	neighborhood.free()
	DirAccess.remove_absolute(editor.path)
	editor.free()

func natural_landscaping() -> void:
	var editor := Editor.new()
	editor.path = "user://landscaping-test-%s.cfg" % OS.get_process_id()
	root.add_child(editor)
	var choices := Editor.Landscape.NATURAL
	choices = choices.filter(func(item): return item not in Editor.Landscape.PATH_EDGING + [Editor.Landscape.LILY_PADS])
	check(choices.size() == 30 and choices.all(func(item): return item in Editor.CATALOG["Outdoors"]),
		"all thirty natural plants and rocks are in the Outdoors catalogue")
	for i in choices.size():
		var tile := Vector2i(i%6,floori(i/6.0))
		var key := Vector4i(0,tile.x,tile.y,1)
		editor.tool = choices[i]
		editor.aim(editor.center(tile))
		editor.commit()
		check(editor.pieces.get(key,[""])[0] == choices[i] and editor.nodes.has(key)
			and editor.nodes[key].get_child_count() > 0 and not editor.occupied_cells.has(tile),
			"placeable natural scenery with no construction obstruction · " + choices[i])
	var planted := editor.pieces.duplicate()
	var reload := Editor.new()
	reload.path = editor.path
	root.add_child(reload)
	check(reload.save_ok and reload.pieces == planted,"all thirty natural items survive reload")
	reload.free()
	editor.tool = "Path"
	editor.paint_area(editor.center(Vector2i.ZERO),editor.center(Vector2i(3,0)))
	editor.commit()
	check(range(4).all(func(x):
		return editor.pieces.get(Vector4i(0,x,0,0),[""])[0] == "Path" and editor.pieces.has(Vector4i(0,x,0,1)))
		and editor.pieces.has(Vector4i(0,4,0,1)),"path painting preserves foreground scenery")
	editor.undo()
	check(editor.pieces == planted,"undo removes the painted path and keeps the landscaping")
	var bounds := Rect2i(1,1,4,3)
	var tiles := Editor.rectangle_tiles(bounds)
	check(editor.shape_changes("",tiles,0,Editor.Facilities.HOME).removal_count == 0,
		"drawing a home across natural items needs no removal confirmation")
	var home := editor.commit_building_shape(Editor.Facilities.HOME,"",tiles,0)
	check(not home.is_empty() and tiles.keys().all(func(tile): return not editor.pieces.has(Vector4i(0,tile.x,tile.y,1))),
		"a drawn home clears the natural items inside its footprint")
	editor.undo()
	check(editor.pieces == planted,"undo restores the hand-placed landscaping under a drawn home")
	home = editor.structure_template(Vector2i(1,1),Editor.Facilities.HOME)
	check(not home.is_empty() and tiles.keys().all(func(tile):
		return editor.pieces.get(Vector4i(0,tile.x,tile.y,1),[""])[0] not in choices),
		"a furnished template clears natural items without blocking its fixtures or entrance")
	editor.undo()
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(0,1)))
	editor.extend_road(editor.center(Vector2i(5,1)))
	editor.commit()
	check(editor.road_axes.size() == 6 and editor.sidewalks.has(Vector2i(1,3))
		and not editor.pieces.has(Vector4i(0,1,0,1)) and not editor.pieces.has(Vector4i(0,1,3,1))
		and editor.pieces.has(Vector4i(0,1,4,1)),"road and sidewalk clear hand-placed landscaping")
	DirAccess.remove_absolute(editor.path)
	editor.free()

func joined_landscaping() -> void:
	var editor := Editor.new()
	editor.path = "user://meadow-test-%s.cfg" % OS.get_process_id()
	root.add_child(editor)
	var bed := Vector4i(0,5,0,1)
	var meadow := Vector4i(0,0,0,1)
	var middle := Vector4i(0,1,1,1)
	var water := Vector4i(0,7,0,0)
	var lilies := Vector4i(0,7,0,1)
	editor.tool = "Meadow daisies"
	for size in [Vector2i(2,1),Vector2i(2,2),Vector2i(4,4)]:
		editor.paint_area(editor.center(Vector2i.ZERO),editor.center(size-Vector2i.ONE))
		editor.commit()
		var exposed: Array = editor.rendered_piece(meadow).back()
		check(Vector2i.RIGHT not in exposed and (Vector2i.DOWN in exposed) == (size.y == 1)
			and (Vector2i.ONE in exposed) == (size.y == 1),"meadow joins across shared sides and rounds exposed corners")
	var core: MultiMeshInstance3D = editor.nodes[middle].get_node("MeadowPlants")
	var corner: MultiMeshInstance3D = editor.nodes[meadow].get_node("MeadowPlants")
	check(editor.rendered_piece(middle).back().is_empty() and core.multimesh.instance_count == 25
		and corner.multimesh.instance_count < core.multimesh.instance_count,"the 4x4 meadow tapers from a filled interior")
	var profiles := {}
	for x in 4:
		for z in 4:
			var plants: MultiMeshInstance3D = editor.nodes[Vector4i(0,x,z,1)].get_node("MeadowPlants")
			profiles[plants.multimesh.mesh] = true
	check(core.multimesh.use_colors and profiles.size() > 1,"the same flower variety uses multiple bloom profiles")
	if DisplayServer.get_name() != "headless":
		check(core.multimesh.get_instance_color(0) != core.multimesh.get_instance_color(1)
			and not core.multimesh.get_instance_transform(0).basis.y.is_equal_approx(core.multimesh.get_instance_transform(1).basis.y),
			"individual blooms vary in tint, height and tilt")
	for surface in Editor.TERRAIN:
		editor.tool = surface
		editor.aim(editor.center(Vector2i.ZERO))
		editor.commit()
		check(editor.pieces.get(Vector4i.ZERO,[""])[0] == surface and editor.pieces.get(meadow,[""])[0] == "Meadow daisies",
			"ground and meadow persist together · "+surface)
	editor.tool = "Daisy border"
	for tile in [Vector2i(5,0),Vector2i(6,0)]:
		editor.aim(editor.center(tile))
		editor.commit()
	check(editor.rendered_piece(bed).back() == [false,true,false,false],"matching planters open their shared edge")
	editor.undo()
	check(not editor.rendered_piece(bed).back().has(true),"undo closes the exposed edge of the remaining planter")
	editor.tool = Editor.Facilities.CROP_BED
	editor.aim(editor.center(Vector2i(9,0)))
	editor.commit()
	editor.turns = 1
	editor.aim(editor.center(Vector2i(11,1)))
	editor.commit()
	check(editor.rendered_piece(Vector4i(0,9,0,1)).back() == [false,true,false,false]
		and editor.rendered_piece(Vector4i(0,11,1,1)).back() == [true,false,false,false],
		"rotated crop beds join along a complete two-tile edge")
	editor.turns = 0
	for z in 3:
		editor.tool = "Path"
		editor.aim(editor.center(Vector2i(5,z+2)))
		editor.commit()
		editor.tool = Editor.Landscape.PATH_EDGING[z]
		editor.aim(editor.center(Vector2i(6,z+2)))
		editor.commit()
		check(editor.rendered_piece(Vector4i(0,6,z+2,1)).back() == [Vector2i.LEFT],"path edging faces the neighboring path")
	var path := Vector4i(0,5,7,0)
	var tile := Vector2i(path.y,path.z)
	editor.tool = "Path"
	editor.paint_area(editor.center(tile),editor.center(tile+Vector2i.RIGHT))
	var preview: Node3D = editor.preview.get_child(0)
	check(preview.has_node("TurfEdge"),"the brush previews automatic grass along exposed path sides")
	editor.commit()
	var rim: Dictionary = editor.rendered_piece(path).back()
	check(rim.has(Vector2i.LEFT) and not rim.has(Vector2i.RIGHT) and editor.nodes[path].has_node("TurfEdge"),
		"joining paths clears their internal grass edge")
	var grass: MeshInstance3D = editor.nodes[path].get_node("TurfEdge/Grass")
	check(grass.get_aabb().end.y <= -.021 and grass.material_override.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA,
		"the automatic verge stays near the grass and feathers into the lawn")
	var base: MeshInstance3D = editor.nodes[path].get_node("RoundedPathBase")
	var outline: PackedVector3Array = base.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	check(not Array(outline).any(func(point): return point.x < -.345 and absf(point.z) > .345)
		and Array(outline).any(func(point): return point.x > .395 and absf(point.z) > .375),
		"the exposed corners round off and the neighboring path retains its full-width join")
	editor.tool = "Sand"
	editor.aim(editor.center(tile+Vector2i.UP))
	editor.commit()
	check(not editor.rendered_piece(path).back().has(Vector2i.UP),"grass does not spill into sand")
	editor.undo()
	check(editor.rendered_piece(path).back() == rim,"undo restores the original path edge")
	editor.tool = "Rock edging"
	editor.aim(editor.center(tile))
	editor.commit()
	check(not editor.nodes[path].has_node("TurfEdge"),"hand-placed edging takes precedence")
	editor.undo()
	check(editor.nodes[path].has_node("TurfEdge"),"removing hand-placed edging restores automatic planting")
	editor.tool = "Moss flagstones"
	editor.paint_area(editor.center(Vector2i(-4,11)),editor.center(Vector2i(9,11)))
	editor.commit()
	var flower_pockets := 0
	var highest_bloom := -INF
	for x in range(-4,10):
		var flowers := editor.nodes[Vector4i(0,x,11,0)].get_node_or_null("TurfEdge/Blossoms") as MeshInstance3D
		if flowers != null:
			flower_pockets += 1
			highest_bloom = maxf(highest_bloom,flowers.get_aabb().end.y)
	check(flower_pockets >= 3 and flower_pockets <= 11 and highest_bloom < -.020,
		"long paths mix low flower pockets with quiet stretches")
	editor.tool = Editor.Landscape.LILY_PADS
	editor.aim(editor.center(Vector2i(7,0)))
	check(editor.target == Editor.NONE,"lily pads need a water tile")
	editor.tool = "Water"
	editor.aim(editor.center(Vector2i(7,0)))
	editor.commit()
	check(editor.nodes[water].has_node("LilyPad"),"a single water tile has floating lily pads")
	editor.tool = Editor.Landscape.LILY_PADS
	editor.aim(editor.center(Vector2i(7,0)))
	editor.commit()
	check(editor.nodes[lilies].has_node("LilyPad") and not editor.nodes[water].has_node("LilyPad"),
		"lily pads can be planted and replace the automatic cluster")
	var reload := Editor.new()
	reload.path = editor.path
	root.add_child(reload)
	check(reload.save_ok and reload.pieces == editor.pieces,"terrain, meadows, edging and lilies survive reload")
	reload.free()
	editor.tool = "Sand"
	editor.aim(editor.center(Vector2i(7,0)))
	editor.commit()
	check(not editor.pieces.has(lilies),"replacing water with dry ground removes lilies")
	editor.undo()
	check(editor.pieces.get(lilies,[""])[0] == Editor.Landscape.LILY_PADS,"undo restores the pond and planted lilies")
	DirAccess.remove_absolute(editor.path)
	editor.free()

func planted_landscaping() -> void:
	var editor := Editor.new()
	editor.path = ""
	root.add_child(editor)
	var choices := Editor.Landscape.TREES + Editor.Landscape.BEDS
	for index in choices.size():
		var tile := Vector2i(index%4,1+int(index >= 4))
		editor.tool = choices[index]
		editor.aim(editor.center(tile))
		editor.commit()
	var planted := editor.pieces.duplicate(true)
	var orange := Vector4i(0,3,1,1)
	check(planted.size() == choices.size() and planted.get(orange,[]).size() == 3,
		"trees and flower beds can be planted, including a harvestable orange tree")
	var routes := Routes.new(editor)
	check(routes.blocked(Vector2i(3,1)) and routes.blocked(Vector2i(0,2)),
		"residents still walk around the orange tree and flower bed")
	var tiles := Editor.rectangle_tiles(Rect2i(0,0,4,3))
	var home := editor.commit_building_shape(Editor.Facilities.HOME,"",tiles,0)
	check(not home.is_empty() and planted.keys().all(func(key): return not editor.pieces.has(key)),
		"a drawn home clears trees and flower beds without a removal confirmation")
	editor.undo()
	check(editor.pieces == planted,"undo restores trees and flower beds with the original orange tree ID")
	home = editor.structure_template(Vector2i(0,0),Editor.Facilities.HOME)
	check(not home.is_empty() and planted.keys().all(func(key):
		return editor.pieces.get(key,[""])[0] not in choices),
		"a furnished home can build directly over planted trees and flower beds")
	editor.undo()
	editor.tool = "Path"
	editor.paint_area(editor.center(Vector2i(0,1)),editor.center(Vector2i(3,2)))
	editor.commit()
	check(planted.keys().all(func(key): return editor.pieces.get(key) == planted[key]),
		"a path brush preserves trees and flower beds including their IDs")
	editor.tool = "Daisy border"
	editor.aim(editor.center(Vector2i(0,3)))
	editor.commit()
	var daisy := Vector4i(0,0,3,1)
	editor.tool = "Path"
	editor.aim(editor.center(Vector2i(0,3)))
	editor.commit()
	check(editor.pieces.has(daisy),"laying a path under a flower bed keeps the bed")
	editor.undo()
	check(editor.pieces.has(daisy) and not editor.pieces.has(Vector4i(0,0,3,0)),
		"undo removes the floor beneath the flower bed")
	editor.undo()
	editor.undo()
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(0,0)))
	editor.extend_road(editor.center(Vector2i(3,0)))
	editor.commit()
	check(editor.road_axes.size() == 4 and planted.keys().all(func(key): return not editor.pieces.has(key)),
		"a road and its sidewalks clear trees and flower beds")
	editor.free()

func decorative_landscaping() -> void:
	var editor := Editor.new()
	editor.path = ""
	root.add_child(editor)
	var decorations := Editor.Landscape.DECORATIONS + Editor.Landscape.FOUNTAINS
	for index in decorations.size():
		editor.tool = decorations[index]
		editor.aim(editor.center(Vector2i(index%3,floori(index/3.0))))
		editor.commit()
	var hedge := Vector4i(0,0,0,1)
	var neighbor := Vector4i(0,-1,0,1)
	editor.tool = Editor.Landscape.HEDGE
	editor.aim(editor.center(Vector2i(-1,0)))
	editor.commit()
	var original := editor.pieces.duplicate(true)
	var connected: Array = editor.rendered_piece(neighbor)
	check(original.size() == decorations.size()+1 and connected[2].has(true),
		"all decorative landscaping can be placed, including adjoining hedge tiles")
	editor.tool = "Path"
	editor.aim(editor.center(Vector2i.ZERO))
	editor.commit()
	check(editor.pieces.has(hedge) and editor.pieces.has(neighbor)
		and editor.rendered_piece(neighbor) == connected,"a path can be painted under a joined hedge")
	editor.undo()
	check(editor.pieces == original and editor.rendered_piece(neighbor) == connected,
		"undo removes the path and keeps the joined hedge")
	var tiles := Editor.rectangle_tiles(Rect2i(0,0,4,3))
	var home := editor.commit_building_shape(Editor.Facilities.HOME,"",tiles,0)
	check(not home.is_empty() and editor.pieces.has(neighbor)
		and tiles.keys().all(func(tile): return not editor.pieces.has(Vector4i(0,tile.x,tile.y,1))),
		"a house clears its hedges, fountains and other decorative landscaping")
	editor.tool = Editor.Facilities.FERN
	editor.aim(editor.center(Vector2i(1,1)))
	editor.commit()
	editor.tool = "Mint floor"
	editor.aim(editor.center(Vector2i(1,1)))
	editor.commit()
	check(editor.pieces.get(Vector4i(0,1,1,1),[""])[0] == Editor.Facilities.FERN
		and editor.pieces.get(Vector4i(0,1,1,0),[""])[0] == "Mint floor","repainting an indoor floor keeps its fern")
	editor.free()

func restaurant_placement() -> void:
	var town = load("res://scenes/town.tscn").instantiate()
	var editor: Editor = town.editor
	editor.path = "user://restaurant-placement-test-%s.cfg" % OS.get_process_id()
	editor.calendar_month = func() -> int: return 11
	town.home.path = editor.path + ".home"
	town.wardrobe_save_path = editor.path + ".wardrobe"
	root.add_child(town)
	editor.christmas_unlocked = true
	var christmas := Editor.Christmas.TREE
	var other_tree := Vector4i(0,6,-3,1)
	var decorated := editor.pieces.duplicate()
	decorated[other_tree] = [christmas,0]
	editor.apply(decorated)
	check(editor.pieces.get(other_tree) == [christmas,0],"a Christmas tree is already visible outside the restaurant")
	var anchor := Vector2i(8,-6)
	var restaurant := editor.structure_template(anchor,Editor.Facilities.RESTAURANT)
	check(not restaurant.is_empty(),"create a restaurant beside the existing tree")
	town._build_action("Build")
	town.use_structure(Editor.Facilities.RESTAURANT,restaurant)
	town._build_action("Christmas")
	town._build_action(christmas)
	await process_frame
	var focus := editor.center(anchor+Vector2i(1,1))
	town.camera.look_at_from_position(focus+Vector3.UP*8,focus,Vector3.FORWARD)
	var chair_at: Vector2 = town.camera.unproject_position(editor.center(anchor+Vector2i(2,0)))
	town._begin_build(chair_at)
	town._finish_placement(chair_at,false)
	check(editor.target == editor.NONE and editor.preview.get_child_count() == 1
		and editor.preview.get_child(0).get_instance_shader_parameter("tint") == Color("ff5757")
		and town.hud.build_status.text.contains("Chair"),"an occupied restaurant square stays red and names the chair")
	var outside_at: Vector2 = town.camera.unproject_position(editor.center(anchor+Vector2i(-1,-1)))
	town._aim_build(outside_at)
	check(editor.target == editor.NONE and editor.preview.get_child_count() == 1
		and editor.preview.get_child(0).get_instance_shader_parameter("tint") == Color("ff5757")
		and town.hud.build_status.text.contains("selected Restaurant"),"a clear square beyond the restaurant is red and explains the boundary")
	var corner := anchor+Vector2i(3,2)
	var corner_key := Vector4i(0,corner.x,corner.y,1)
	var corner_at: Vector2 = town.camera.unproject_position(editor.center(corner))
	town._begin_build(corner_at)
	check(editor.target == corner_key and editor.preview.get_child(0).get_instance_shader_parameter("tint") == Color("6be4ae"),
		"a clear restaurant corner previews green")
	town._finish_placement(corner_at,false)
	check(editor.pieces.get(corner_key,[null])[0] == christmas,
		"a green restaurant corner saves even with Christmas decorations elsewhere")
	var editor_path := editor.path
	town.free()
	for path in [editor_path, editor_path + ".home", editor_path + ".wardrobe"]:
		DirAccess.remove_absolute(path)
func material_floor_placement() -> void:
	var town = load("res://scenes/town.tscn").instantiate()
	var editor: Editor = town.editor
	editor.path = "user://material-floor-test-%s.cfg" % OS.get_process_id()
	town.home.path = editor.path + ".home"
	root.add_child(town)
	await process_frame
	var shape := rectangle_tiles(Vector2i(-24,-14),Vector2i(10,4))
	var site := editor.commit_building_shape(Editor.Facilities.HOME,"",shape,0)
	town._build_action("Build")
	town.use_structure(Editor.Facilities.HOME,site)
	town._build_action("Floor")
	var groups := {"Wood":8,"Tile":10,"Stone & Terrazzo":7,"Carpet & Cork":5,"Concrete & Resilient":5,"Capybara Prints":3}
	for group: String in groups:
		check(town.hud.palette_groups.get(group,[]).size() == groups[group],"Floor shows " + group)
	check(town.hud.palette_groups.get("Flooring",[]) == Editor.FLOOR_FINISHES
		and Editor.FLOOR_FINISHES.size() == 50,"all 50 finishes appear under Flooring")
	var texture_hashes := {}
	for index in Editor.MATERIAL_FLOORS.size():
		var cell := Vector2i(-24+index%10,-14+index/10)
		var key := Vector4i(0,cell.x,cell.y,0)
		var finish: String = Editor.MATERIAL_FLOORS[index]
		editor.tool = finish
		editor.aim(Editor.center(cell))
		editor.commit()
		var floor_piece: Node3D = editor.nodes.get(key)
		check(editor.pieces.get(key,[""])[0] == finish and floor_piece != null,"place indoor floor · "+finish)
		if floor_piece != null and floor_piece.get_child_count() >= 2:
			var face := floor_piece.get_child(1) as MeshInstance3D
			var material := face.material_override as StandardMaterial3D
			if material != null and material.albedo_texture != null:
				texture_hashes[hash(material.albedo_texture.get_image().get_data())] = true
	check(texture_hashes.size() == 38,"each material floor renders a distinct texture")

	town._build_action("Done")
	var anchor := Vector2i(-8,-12)
	var first := Editor.center(anchor)
	var last := Editor.center(anchor + Vector2i.ONE)
	editor.tool = "Wall"
	editor.draw_wall_run(first,last)
	editor.commit()
	editor.tool = Editor.WOOD_FLOORS[5]
	editor.paint_area(first,last)
	check(editor.stroke.size() == 4,"material floor drag previews a rectangle")
	editor.commit()
	editor.tool = Editor.STONE_FLOORS[4]
	editor.filling = true
	editor.aim(first)
	check(editor.stroke.size() == 4,"material floor fills the enclosed room")
	editor.commit()
	editor.filling = false
	check(editor.rug_floor_fits([anchor,anchor+Vector2i.ONE],editor.pieces),"material flooring supports rugs")

	var key := Vector4i(0,anchor.x,anchor.y,0)
	var room_id := editor.assign_room_type(Editor.Facilities.HOME,anchor)
	town._build_action("Build")
	town.use_structure(Editor.Facilities.HOME,room_id)
	town.finish_key = key
	town.hud.show_tools("Floor",Editor.FLOOR_FINISHES,editor.pieces[key][0])
	town.hud.palette_filter_buttons["Capybara Prints"].pressed.emit()
	check(town.hud.palette_options == Editor.PRINT_FLOORS and editor.pieces[key][0] == Editor.STONE_FLOORS[4],
		"browsing a material group leaves the selected tile alone")
	town.hud.choices[Editor.PRINT_FLOORS[0]].pressed.emit()
	check(editor.pieces[key][0] == Editor.PRINT_FLOORS[0],"selecting a finish repaints the tile")

	var reloaded := Editor.new()
	reloaded.path = editor.path
	root.add_child(reloaded)
	check(reloaded.pieces == editor.pieces,"material floors survive save and reload")
	reloaded.free()
	for path in [editor.path,town.home.path]:
		DirAccess.remove_absolute(path)
	town.free()

func material_wall_placement() -> void:
	var editor := Editor.new()
	editor.path = "user://material-wall-test-%s.cfg" % OS.get_process_id()
	root.add_child(editor)
	editor.open()
	var texture_hashes := {}
	check(Editor.MATERIAL_WALLS.size() == 38,"all 38 material walls are listed")
	for index in Editor.MATERIAL_WALLS.size():
		var finish: String = Editor.MATERIAL_WALLS[index]
		var key := Vector4i(0,index-22,-12,3)
		var at := Editor.center(Vector2i(key.y,key.z))-Vector3(0,0,Editor.STEP/2-.01)
		editor.tool = finish
		editor.aim(at)
		editor.commit()
		var wall: Node3D = editor.nodes.get(key)
		check(editor.pieces.get(key,[""])[0] == finish and wall != null,
			"select and place material wall · "+finish)
		if wall != null and wall.get_child_count() >= 3:
			var face: MeshInstance3D = wall.get_child(1)
			var opposite: MeshInstance3D = wall.get_child(2)
			var material := face.material_override as StandardMaterial3D
			check(material != null and opposite.material_override == material,
				"same material renders on both faces · "+finish)
			if material != null:
				texture_hashes[hash(material.albedo_texture.get_image().get_data())] = true
	check(texture_hashes.size() == 38,"every new wall finish has a distinct texture")
	var start := Vector4i(0,-22,-12,3)
	var next := start+Vector4i(0,1,0,0)
	editor.tool = Editor.HALF_WALLS[0]
	var at := Editor.center(Vector2i(start.y,start.z))-Vector3(0,0,Editor.STEP/2-.01)
	editor.draw_wall_run(at,at+Vector3.RIGHT*Editor.STEP)
	editor.commit()
	editor.tool = Editor.MATERIAL_WALLS[0]
	editor.preview_fill(next)
	editor.commit()
	check(editor.pieces[start][0] == Editor.MATERIAL_WALLS[0] and editor.pieces[next][0] == Editor.MATERIAL_WALLS[0],
		"fill replaces both sections of a material wall run")
	editor.tool = "Door"
	editor.aim(at)
	editor.commit()
	check(editor.pieces[start][0] == "Door","a doorway can replace a material wall")
	var tall_sample := Node3D.new()
	editor.draw_piece(tall_sample,start,[Editor.HALF_WALLS[0],0,true],false,true)
	var tall_wall := tall_sample.get_child(0)
	var upper: MeshInstance3D = tall_wall.get_child(3)
	check(is_equal_approx(upper.position.y+upper.scale.y/2,Editor.STORY_HEIGHT)
		and is_zero_approx(upper.material_override.uv1_scale.y),
		"tall half wall extends its paint to the ceiling")
	tall_sample.free()
	var reload := Editor.new()
	reload.path = editor.path
	root.add_child(reload)
	check(reload.pieces == editor.pieces,"material finishes survive save and reload")
	reload.free()
	DirAccess.remove_absolute(editor.path)
	editor.free()

func window_finishes() -> void:
	var editor := Editor.new()
	editor.path = "user://window-finish-test-%s.cfg" % OS.get_process_id()
	root.add_child(editor)
	var finishes := ["Lily Pond","Blue weatherboard"]
	var wall := [finishes[0],0,finishes[1]]
	var layout := {}
	for index in Editor.WINDOWS.size():
		layout[Vector4i(0,index,-12,3)] = wall
	var legacy := Vector4i(0,-1,-12,3)
	var neighbor := Vector4i(0,-2,-12,3)
	layout[neighbor] = wall
	layout[legacy] = ["Window",0]
	editor.apply(layout)
	var materials := [editor.wall_surface(finishes[1]),editor.wall_surface(finishes[0])]
	for index in Editor.WINDOWS.size():
		var key := Vector4i(0,index,-12,3)
		editor.tool = Editor.WINDOWS[index]
		editor.aim(Editor.center(Vector2i(key.y,key.z))-Vector3(0,0,Editor.STEP/2-.01))
		var preview: Node3D = editor.preview.get_child(0)
		check(preview != null and window_face_materials(editor,preview) == materials,
			"window previews both wall finishes · "+editor.tool)
		editor.commit()
		var window: Node3D = editor.nodes[key]
		check(editor.pieces[key] == [editor.tool,0,finishes] and window_face_materials(editor,window) == materials,
			"window keeps both wall finishes · "+editor.tool)
	var reload := Editor.new()
	reload.path = editor.path
	root.add_child(reload)
	check(reload.pieces == editor.pieces and reload.pieces[legacy] == ["Window",0],"finished and legacy windows reload")
	editor.undo()
	check(editor.pieces[Vector4i(0,Editor.WINDOWS.size()-1,-12,3)] == wall,"undo restores both sides of the solid wall")
	editor.demolish(legacy)
	check(editor.pieces.get(legacy) == wall,"deleting a legacy window copies both finishes from its neighbor")
	editor.undo()
	editor.tool = "Linen drape window"
	editor.aim(Editor.center(Vector2i(legacy.y,legacy.z))-Vector3(0,0,Editor.STEP/2-.01))
	editor.commit()
	check(editor.pieces.get(legacy) == [editor.tool,0,finishes],"replacing a legacy window in place uses the neighboring finishes")
	var changed := editor.pieces.duplicate()
	changed[neighbor] = ["Sage wall",0]
	editor.apply(changed)
	editor.demolish(legacy)
	check(editor.pieces.get(legacy) == ["Sage wall",0],"deleting a window matches the current neighboring wall finish")
	editor.undo()
	check(editor.pieces.get(legacy) == changed[legacy],"undo restores the draped window")
	reload.free()
	DirAccess.remove_absolute(editor.path)
	editor.free()

func window_face_materials(editor: Editor, window: Node3D) -> Array:
	var materials := []
	for part in window.get_children():
		if part is MeshInstance3D and part.mesh == editor.wallpaper_face:
			materials.append(part.material_override)
	return materials

func room_wall_paint() -> void:
	var town = load("res://scenes/town.tscn").instantiate()
	var editor: Editor = town.editor
	editor.path = "user://room-wall-paint-%s.cfg" % OS.get_process_id()
	town.home.path = editor.path + ".home"
	root.add_child(town)
	await process_frame
	var anchor := Vector2i(-12,-10)
	var origin := editor.center(anchor)
	editor.tool = "Wall"
	editor.draw_wall_run(origin,editor.center(anchor+Vector2i(3,1)))
	editor.commit()
	var separate := anchor+Vector2i(4,2)
	editor.draw_wall_run(editor.center(separate),editor.center(separate+Vector2i.ONE))
	editor.commit()
	var front := Vector4i(0,anchor.x,anchor.y,3)
	var entry := front+Vector4i(0,1,0,0)
	var neighbor := front+Vector4i(0,2,0,0)
	var shared := Vector4i(0,anchor.x+2,anchor.y,2)
	var passage := shared+Vector4i(0,0,1,0)
	var window := front+Vector4i(0,0,2,0)
	var layout := editor.pieces.duplicate()
	layout[entry] = ["Door",1]
	layout[shared] = ["Sage wall",0]
	layout[passage] = ["Door",0]
	layout[window] = ["Window",0]
	editor.apply(layout)

	var tile := "White subway tile"
	var siding := "Blue weatherboard"
	editor.tool = tile
	editor.filling = true
	editor.aim(editor.center(anchor+Vector2i.RIGHT)+Vector3.RIGHT*(Editor.STEP/2-.01))
	check(editor.stroke.size() == 6 and front in editor.stroke and window in editor.stroke and neighbor not in editor.stroke,
		"interior paint follows one room and includes mixed finishes")
	editor.commit()
	check(Editor.wall_finish(editor.pieces[shared],-1) == tile and Editor.wall_finish(editor.pieces[shared],1) == "Sage wall",
		"painting a shared wall preserves the neighboring room face")
	check(editor.pieces[entry] == layout[entry] and editor.pieces[passage] == layout[passage]
		and editor.pieces[window] == ["Window",0,["Wall",tile]],
		"room paint finishes the inside of the window and leaves doors in place")

	editor.tool = siding
	town.category = "Walls"
	var wall_point: Vector3 = editor.nodes[front].position+Vector3.UP*.6
	town.camera.look_at_from_position(wall_point+Vector3(0,2,-4),wall_point)
	var outside_at: Vector2 = town.camera.unproject_position(wall_point)
	town._aim_build(outside_at)
	var separate_wall := Vector4i(0,separate.x,separate.y,2)
	check(editor.stroke.size() == 11 and window in editor.stroke and neighbor in editor.stroke and shared not in editor.stroke and separate_wall not in editor.stroke,
		"outside paint wraps past openings and skips the divider and the house touching at a corner")
	editor.commit()
	check(Editor.wall_finish(editor.pieces[front],-1) == siding and Editor.wall_finish(editor.pieces[front],1) == tile,
		"outside paint preserves the interior tile")
	var wall: Node3D = editor.nodes[front]
	check(wall.get_child(1).material_override == editor.material_wall_finish(siding)
		and wall.get_child(2).material_override == editor.material_wall_finish(tile),
		"the wall renders different materials on its two faces")
	check(editor.pieces[window] == ["Window",0,[siding,tile]]
		and window_face_materials(editor,editor.nodes[window]) == [editor.wall_surface(tile),editor.wall_surface(siding)],
		"the window renders the matching interior and exterior finishes")
	editor.undo()
	check(Editor.wall_finish(editor.pieces[front],-1) == "Wall" and Editor.wall_finish(editor.pieces[front],1) == tile
		and editor.pieces[window] == ["Window",0,["Wall",tile]],
		"undo restores the exterior finish")
	town._aim_build(outside_at)
	editor.commit()
	var reloaded := Editor.new()
	reloaded.path = editor.path
	root.add_child(reloaded)
	check(reloaded.save_ok and reloaded.pieces == editor.pieces,"both painted faces survive reload")
	reloaded.free()

	var sites := {
		"paint-shop":{"type":Editor.Facilities.CLOTHES_SHOP,"cell":anchor},
		"paint-cafe":{"type":Editor.Facilities.CAFE,"cell":anchor+Vector2i(2,0)},
	}
	editor.apply(editor.pieces,false,sites)
	town._build_action("Build")
	town.use_structure(Editor.Facilities.CLOTHES_SHOP,"paint-shop")
	town._build_action("Walls")
	await process_frame
	editor.set_wall_cutaways({})
	editor.filling = true
	editor.tool = "Red faux brick"
	var shared_point: Vector3 = editor.nodes[shared].position+Vector3.UP*.6
	town.camera.look_at_from_position(shared_point+Vector3(-1,.25,0),shared_point)
	var shared_at: Vector2 = town.camera.unproject_position(shared_point)
	town._begin_build(shared_at)
	check(editor.target == shared and editor.stroke.size() == 6,"a clothes shop can preview its side of a shared wall")
	var before_paint := editor.pieces
	town._finish_placement(shared_at,false)
	check(editor.status == "Saved" and Editor.wall_finish(editor.pieces[shared],-1) == "Red faux brick"
		and Editor.wall_finish(editor.pieces[shared],1) == "Sage wall" and editor.pieces[neighbor] == before_paint[neighbor],
		"the clothes shop saves its brick interior and preserves the neighboring business")
	editor.undo()
	check(editor.pieces == before_paint,"undo restores the shared wall finish within the shop scope")
	editor.set_wall_cutaways({})
	town.camera.look_at_from_position(shared_point+Vector3(1,.25,0),shared_point)
	var cafe_at: Vector2 = town.camera.unproject_position(shared_point)
	town._begin_build(cafe_at)
	check(editor.target == Editor.NONE,"the shop cannot preview paint on the neighboring face")
	town._finish_placement(cafe_at,false)
	check(editor.pieces == before_paint,"the shop cannot paint the neighboring room")

	town._build_action("Fill")
	town.hud._filter_palette("Paint")
	check(town.hud.custom_wall_paint_button.is_visible_in_tree() and Editor.BLACK_WALL in town.hud.palette_options,
		"the paint palette offers black and a custom picker")
	check(editor.wall_surface(Editor.BLACK_WALL).albedo_color == Color.BLACK,"black paint uses an opaque black finish")
	await process_frame
	tap(town.hud.custom_wall_paint_button.get_global_rect().get_center())
	var paint_popup: PopupPanel = town.hud.wall_paint_popup
	check(paint_popup.visible and not town.hud.wall_paint_picker.edit_alpha,"touch opens an opaque colour picker")
	var custom_hex := "32a8c7"
	town.hud.wall_paint_picker.color = Color(custom_hex)
	var use_colour: Button = paint_popup.get_child(0).get_child(2).get_child(1)
	use_colour.pressed.emit()
	var custom := Editor.CUSTOM_WALL_PAINT_PREFIX+custom_hex
	check(editor.tool == custom and not paint_popup.visible and not Input.emulate_mouse_from_touch,
		"confirming the picker activates the exact RGB colour and restores town touch input")
	town._build_action("Pan")
	town._build_action("Pan")
	check(editor.tool == custom,"switching out of Pan restores custom paint")
	editor.set_wall_cutaways({})
	town.camera.look_at_from_position(shared_point+Vector3(-1,.25,0),shared_point)
	town._begin_build(shared_at)
	town._finish_placement(shared_at,false)
	check(Editor.wall_finish(editor.pieces[shared],-1) == custom and Editor.wall_finish(editor.pieces[shared],1) == "Sage wall"
		and editor.pieces[front] == before_paint[front],"custom paint changes only the selected face of one wall")
	check(editor.wall_surface(custom).albedo_color == Color(custom_hex),"custom paint renders the chosen RGB colour")
	editor.set_wall_cutaways({})
	var window_point: Vector3 = editor.nodes[window].position+Vector3.UP*.5
	town.camera.look_at_from_position(window_point+Vector3(0,.25,1),window_point)
	var window_at: Vector2 = town.camera.unproject_position(window_point)
	town._begin_build(window_at)
	check(editor.target == window and editor.preview.get_child_count() == 1
		and window_face_materials(editor,editor.preview.get_child(0)) == [editor.wall_surface(custom)],
		"the paint brush previews the window surround")
	town._finish_placement(window_at,false)
	check(editor.pieces[window] == ["Window",0,[custom,tile]] and editor.pieces[front] == before_paint[front],
		"the brush paints only the selected window face")
	editor.undo()
	check(editor.pieces[window] == before_paint[window],"undo restores the painted window face")
	editor.set_wall_cutaways({})
	town.camera.look_at_from_position(window_point+Vector3(0,.25,-1),window_point)
	window_at = town.camera.unproject_position(window_point)
	town._build_action("Fill")
	town._begin_build(window_at)
	town._finish_placement(window_at,false)
	check(Editor.wall_finish(editor.pieces[front],1) == custom and editor.pieces[window] == ["Window",0,[siding,custom]]
		and editor.pieces[entry] == layout[entry],"custom paint can flood fill from a window and preserve the door")
	var paint_reload := Editor.new()
	paint_reload.path = editor.path
	root.add_child(paint_reload)
	check(paint_reload.save_ok and paint_reload.pieces == editor.pieces,"custom paint reloads on both positive and negative wall faces")
	paint_reload.free()
	town._build_action("Eyedropper")
	editor.set_wall_cutaways({})
	town.camera.look_at_from_position(shared_point+Vector3(-1,.25,0),shared_point)
	tap(town.camera.unproject_position(shared_point))
	check(editor.tool == custom and town.hud.wall_paint_picker.color == Color(custom_hex),
		"sampling a custom paint restores its exact colour in the wall paint picker")
	editor.undo()
	editor.undo()
	check(editor.pieces == before_paint,"undo restores the original finish after individual paint and flood fill")

	town._build_action("Appliances")
	await process_frame
	var dropper: Button = town.hud.edit_buttons["Eyedropper"]
	tap(dropper.get_global_rect().get_center())
	check(town.category == "Eyedropper" and dropper.button_pressed,"the eyedropper is available from the appliance catalogue")
	editor.set_wall_cutaways({})
	town.camera.look_at_from_position(shared_point+Vector3(1,.25,0),shared_point)
	tap(town.camera.unproject_position(shared_point))
	check(town.category == "Walls" and editor.tool == "Sage wall" and editor.pieces == before_paint,
		"the eyedropper samples the wall face toward the camera across a structure boundary without repainting it")
	editor.set_wall_cutaways({})
	town.camera.look_at_from_position(wall_point+Vector3(0,.25,1),wall_point)
	tap(town.camera.unproject_position(wall_point))
	check(Editor.wall_finish(editor.pieces[front],1) == "Sage wall" and Editor.wall_finish(editor.pieces[front],-1) == siding,
		"the sampled finish paints the selected wall face on the next tap")
	editor.undo()

	var flooring := editor.pieces.duplicate()
	var source_floor := Vector4i(0,anchor.x,anchor.y,0)
	var destination_floor := source_floor+Vector4i(0,2,0,0)
	var sampled_floor: String = Editor.PRINT_FLOORS[-1]
	flooring[source_floor] = [sampled_floor,0]
	editor.apply(flooring)
	town.use_structure(Editor.Facilities.OUTDOORS)
	town._build_action("Eyedropper")
	var floor_point := editor.center(anchor)+Vector3.UP*.08
	town.camera.look_at_from_position(floor_point+Vector3(.1,2,.2),floor_point)
	tap(town.camera.unproject_position(floor_point))
	check(town.sampled_tool == sampled_floor and editor.pieces == flooring,
		"outdoor Build can sample indoor flooring without editing the source")
	town.use_structure(Editor.Facilities.CAFE,"paint-cafe")
	check(town.category == "Floor" and editor.tool == sampled_floor,"opening a compatible building restores the sampled flooring")
	await process_frame
	await process_frame
	var sampled_card: Button = town.hud.choices[sampled_floor]
	check(town.hud.palette_scroll.scroll_vertical > 0 and sampled_card.icon != null
		and town.hud.palette_scroll.get_global_rect().has_point(sampled_card.get_global_rect().get_center()),
		"the eyedropper scrolls to a sampled finish farther down the catalogue")
	floor_point = editor.center(anchor+Vector2i(2,0))+Vector3.UP*.08
	town.camera.look_at_from_position(floor_point+Vector3(.1,2,.2),floor_point)
	tap(town.camera.unproject_position(floor_point))
	check(editor.pieces[destination_floor][0] == sampled_floor,"a tap applies the sampled flooring in the destination building")
	editor.undo()
	editor.undo()

	var furniture := editor.pieces.duplicate()
	var chair := destination_floor+Vector4i(0,0,0,1)
	var chair_copy := chair+Vector4i(0,0,1,0)
	furniture[chair] = ["Chair",2]
	editor.apply(furniture)
	town._build_action("Eyedropper")
	var chair_point := editor.center(Vector2i(chair.y,chair.z))+Vector3.UP*.32
	town.camera.look_at_from_position(chair_point+Vector3(.1,2,.2),chair_point)
	tap(town.camera.unproject_position(chair_point))
	check(town.category == "Furniture" and editor.tool == "Chair" and editor.turns == 2 and editor.pieces == furniture,
		"sampling furniture selects its catalogue variant and orientation")
	var copy_point := editor.center(Vector2i(chair_copy.y,chair_copy.z))+Vector3.UP*.08
	town.camera.look_at_from_position(copy_point+Vector3(.1,2,.2),copy_point)
	tap(town.camera.unproject_position(copy_point))
	check(editor.pieces.get(chair_copy) == furniture[chair] and editor.pieces.get(chair) == furniture[chair],
		"placing sampled furniture adds an independent copy and leaves the source in place")
	editor.undo()
	editor.undo()
	town._build_action("Done")

	editor.filling = false
	editor.tool = "Ivory wall"
	var door_at := editor.center(anchor+Vector2i.RIGHT)-Vector3(0,0,Editor.STEP/2-.01)
	editor.draw_wall_run(door_at,door_at+Vector3.RIGHT*Editor.STEP*2)
	check(entry not in editor.stroke and neighbor in editor.stroke,"wall drag starting at a door skips the door")
	editor.commit()
	check(editor.pieces[entry] == layout[entry] and editor.pieces[neighbor][0] == "Ivory wall",
		"the drag leaves the exact door in place and builds beyond it")
	editor.draw_wall_run(door_at,door_at+Vector3.RIGHT*.1)
	check(editor.target == Editor.NONE,"a short drag entirely over a door stages no wall")
	editor.draw_wall_run(origin,editor.center(anchor+Vector2i(3,1)))
	check(entry not in editor.stroke and window not in editor.stroke and editor.stroke.size() == 10,
		"rectangular wall drags preserve both doors and windows")
	for path in [editor.path,town.home.path]:
		DirAccess.remove_absolute(path)
	town.free()

func placement_access(editor: Editor) -> void:
	var cell := Vector2i(-17,8)
	var at := Editor.center(cell)
	editor.tool = "Fridge"
	editor.aim(at)
	var access := editor.preview.get_node_or_null("Access") as Node3D
	check(access != null and access.position.is_equal_approx(at) and access.basis.z.is_equal_approx(Vector3.BACK),
		"fridge access points to its door side")
	editor.rotate_piece()
	access = editor.preview.get_node_or_null("Access") as Node3D
	check(access != null and access.basis.z.is_equal_approx(Vector3.RIGHT),"rotating the fridge updates access immediately")
	editor.tool = "Register"
	editor.aim(at)
	var operator := editor.preview.get_node_or_null("Operator") as Node3D
	var line := editor.preview.get_node_or_null("Customerqueue") as Node3D
	check(operator != null and line != null and operator.basis.z.is_equal_approx(-line.basis.z),
		"checkout preview shows operator and customer on opposite sides")
	if operator != null and line != null:
		var staff_arrow := operator.get_child(0) as MeshInstance3D
		var queue_arrow := line.get_child(0) as MeshInstance3D
		check(queue_arrow.get_aabb().size.z > staff_arrow.get_aabb().size.z+Editor.STEP,
			"customer queue extends past the service tile")
	var key := editor.target
	editor.commit()
	check(editor.preview.get_node_or_null("Customerqueue") == null and not editor.nodes[key].has_node("Operator"),
		"placement indicators clear when the counter is placed")
	editor.grab(key)
	editor.aim(at)
	check(editor.preview.has_node("Customerqueue"),"moving a placed fixture shows its queue again")
	editor.undo()
	editor.cancel()

	editor.tool = Editor.Facilities.DRINKING_FOUNTAIN
	editor.turns = 2
	editor.aim(at)
	access = editor.preview.get_node_or_null("Access") as Node3D
	check(access != null and access.basis.z.is_equal_approx(Vector3.FORWARD),
		"the rotated drinking fountain shows the approach at its front")
	var fountain := editor.target
	editor.commit()
	editor.grab(fountain)
	editor.aim(at+Vector3.RIGHT*Editor.STEP)
	access = editor.preview.get_node_or_null("Access") as Node3D
	check(access != null and access.basis.z.is_equal_approx(Vector3.FORWARD),
		"moving a fountain shows the same approach")
	editor.undo()
	editor.cancel()

	for item: String in [Editor.Facilities.MAKEUP_CHAIR,"Movie screen"] + Editor.Facilities.TVS:
		editor.tool = item
		editor.turns = 1
		editor.aim(at)
		var faces := editor.preview.get_node_or_null("Faces") as Node3D
		check(faces != null and faces.basis.z.is_equal_approx(Vector3.RIGHT),item+" shows which way it faces")
	editor.cancel()

	var opening := Vector4i(0,cell.x,cell.y,3)
	editor.tool = "Door"
	editor.aim_opening(opening)
	check_passage_arrows(editor,Vector3.BACK,"door")
	var gate := Vector4i(0,cell.x,cell.y,2)
	editor.tool = Editor.GATES[0]
	editor.aim_farm_edge(gate)
	check_passage_arrows(editor,Vector3.RIGHT,"gate")
	editor.cancel()

func check_passage_arrows(editor: Editor, direction: Vector3, item: String) -> void:
	var arrows := editor.preview.get_children().filter(func(node):
		var label := node.get_child(1) as Label3D if node.get_child_count() == 2 else null
		return label != null and label.text == "Passage")
	check(arrows.size() == 2 and arrows[0].basis.z.is_equal_approx(direction)
		and arrows[1].basis.z.is_equal_approx(-direction),item+" shows clearance on both sides of the opening")

func rug_placement(editor: Editor) -> void:
	var floor := editor.pieces.duplicate()
	for x in range(1,36):
		for z in range(-24,-12):
			floor[Vector4i(0,x,z,0)] = ["Oak floor",0]
	editor.apply(floor)
	for index in Editor.Facilities.RUGS.size():
		var key := Vector4i(0,2+6*index,-18,Editor.RUG_LAYER)
		var cell := Vector2i(key.y,key.z)
		var style: String = Editor.Facilities.RUGS[index]
		editor.tool = style
		editor.turns = 0
		editor.rug_dimensions = Editor.Facilities.rug_size(style)
		editor.aim(editor.center(cell))
		editor.commit()
		var tiles := editor.cells(key,editor.pieces.get(key,[style,0,Vector2i.ONE]))
		var depth := Editor.Facilities.rug_size(style).y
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
	editor.rug_dimensions = Vector2i.ZERO
	for index in Editor.Facilities.RUNNERS.size():
		var cell := Vector2i(2+index*3,-24)
		var key := Vector4i(0,cell.x,cell.y,Editor.RUG_LAYER)
		var style: String = Editor.Facilities.RUNNERS[index]
		editor.tool = style
		editor.preview_rug_drag(editor.center(cell),editor.center(cell))
		check(editor.target == Editor.NONE,"a single tile is too short for a runner")
		editor.aim(editor.center(cell))
		editor.commit()
		var model: Node3D = editor.nodes.get(key)
		check(editor.pieces.get(key) == [style,0,Vector2i(1,2)] and model != null,
			"runner places at its minimum size · "+style)
		if model != null:
			var base := model.get_child(0) as MeshInstance3D
			check(base.mesh is BoxMesh and is_equal_approx(base.scale.x,Editor.STEP-.06)
				and is_equal_approx(base.scale.z,2*Editor.STEP-.06),"runner has a rectangular footprint · "+style)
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

func furnished_rotation(editor: Editor) -> void:
	var home := Editor.Facilities.HOME
	var doors := [Vector4i(0,2,3,3),Vector4i(0,3,1,2),Vector4i(0,1,0,3),Vector4i(0,0,2,2)]
	var paths := [
		[Vector2i(2,3),Vector2i(2,4)], [Vector2i(3,1),Vector2i(4,1)],
		[Vector2i(1,-1),Vector2i(1,-2)], [Vector2i(-1,2),Vector2i(-2,2)],
	]
	var beds := [Vector2i(0,0),Vector2i(0,3),Vector2i(3,2),Vector2i(2,0)]
	for turn in 4:
		var layout := {}
		var guide := {}
		check(editor.place_template(layout,Vector2i.ZERO,home,turn,guide),"furnished home fits at turn %d" % turn)
		check(guide.get("door") == doors[turn] and guide.get("path") == paths[turn]
			and layout.get(doors[turn]) == ["Door",0],"door and path preview match the rotated template")
		for tile: Vector2i in paths[turn]:
			check(layout.get(Vector4i(0,tile.x,tile.y,0)) == ["Path",0],"rotated path is placed")
		var bed: Vector2i = beds[turn]
		var key := Vector4i(0,bed.x,bed.y,1)
		check(layout.get(key,["",-1]).slice(0,2) == ["Bed",turn],"multi-tile furniture turns with the room")
	var blocked := {Vector4i(0,4,1,0):["Water",0]}
	var guide := {}
	check(not editor.place_template(blocked,Vector2i.ZERO,home,1,guide) and blocked.size() == 1
		and guide.get("path") == paths[1],"a blocked rotated path remains visible and the layout is preserved")
	var cinema := {}
	check(editor.place_template(cinema,Vector2i.ZERO,Editor.Facilities.CINEMA,1)
		and cinema.get(Vector4i(0,1,4,5)) == [Editor.MOVIE_POSTERS[2],1]
		and cinema.get(Vector4i(0,2,2,3)) == ["Door",0],"wall decorations stay on their original faces and interior doors rotate")
	var apartments := editor.structure_template(Vector2i.ZERO,Editor.APARTMENTS,true,1)
	var lift := Vector2i(1,1)
	check(not apartments.is_empty() and Editor.lift_connects(editor.pieces,lift,lift+Editor.STORY_OFFSET),
		"both furnished apartment floors turn and keep their lifts aligned")
	editor.undo()
	var garden := editor.structure_template(Vector2i.ZERO,Editor.Facilities.GARDEN,true,1)
	var yard: Dictionary = editor.structures.get(garden,{}).get("footprint",{})
	check(yard.size() == 30 and yard.has(Vector2i(4,5)) and not yard.has(Vector2i(5,0)),
		"the registered outdoor site has the rotated footprint")
	editor.undo()

func tap(at: Vector2) -> void:
	touch(at,true)
	touch(at,false)

func structure_workshop() -> void:
	var town = load("res://scenes/town.tscn").instantiate()
	var editor: Editor = town.editor
	editor.path = "user://structure-input-%s.cfg" % OS.get_process_id()
	town.home.path = editor.path + ".home"
	root.add_child(town)
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(-10,8)))
	editor.extend_road(editor.center(Vector2i(-2,8)))
	editor.commit()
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
	town._build_action("Path")
	var entrance := editor.center(Vector2i(-5,4))
	town.camera.look_at_from_position(entrance+Vector3.UP*8,entrance,Vector3.FORWARD)
	var path_start: Vector2 = town.camera.unproject_position(entrance)
	var path_end: Vector2 = town.camera.unproject_position(editor.center(Vector2i(-5,6)))
	mouse(path_start,true)
	motion(path_end)
	mouse(path_end,false)
	check(editor.pieces.get(Vector4i(0,-5,6,0),[""])[0] == "Path" and town.structure_id == first
		and town.home.graph.paving.has(Vector2i(-5,4)),
		"the home Path tool connects its entrance to a public sidewalk")
	tap(town.camera.unproject_position(editor.center(Vector2i(-5,3))))
	check(editor.pieces[Vector4i(0,-5,3,0)] == layout[Vector4i(0,-5,3,0)],"Path preserves indoor flooring")
	town._build_action("Undo")
	check(editor.pieces == layout,"one undo removes the exterior path stroke while editing the home")
	town._build_action("Done")
	town.camera.look_at_from_position(center+Vector3.UP*8,center,Vector3.FORWARD)
	tap(at)
	check(town.hud.fridge_panel.visible and town.fridge_key == remote,"the neighboring fridge opens from Town view")

	var gravel := Vector4i(0,-3,2,0)
	var wall := Vector4i(0,-3,2,2)
	var with_gravel := layout.duplicate()
	with_gravel[gravel] = ["Gravel",0]
	editor.apply(with_gravel)
	town._build_action("Build")
	town._build_action("Demolish")
	var outside := editor.center(Vector2i(gravel.y,gravel.z))
	town.camera.look_at_from_position(outside+Vector3.UP*8,outside,Vector3.FORWARD)
	var wall_at: Vector2 = town.camera.unproject_position(editor.venue_edge_point(wall))
	check(editor.pick(town.camera,wall_at) == wall,"the exterior wall is under the bulldozer")
	tap(wall_at)
	check(editor.pieces == with_gravel,"the outdoor bulldozer cannot tap-delete a venue wall")
	var gravel_at: Vector2 = town.camera.unproject_position(outside)
	var inside_at: Vector2 = town.camera.unproject_position(editor.center(Vector2i(-4,1)))
	mouse(gravel_at,true)
	motion(inside_at)
	check(editor.deletion.keys() == [gravel],"the demolition preview skips venue walls, flooring and fixtures")
	mouse(inside_at,false)
	check(editor.pieces == layout and town.home.graph.structure_rooms.has(first),
		"the box removes gravel across the boundary and leaves the venue intact")
	town._edit_structure(first)
	town._build_action("Demolish")
	town.camera.look_at_from_position(outside+Vector3.UP*8,outside,Vector3.FORWARD)
	tap(town.camera.unproject_position(editor.venue_edge_point(wall)))
	check(editor.pieces == layout,"focusing the venue still protects its outer wall")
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
	var site := editor.commit_building_shape(Editor.Facilities.HOME,"",rectangle_tiles(cell,Vector2i(4,5)),0)
	var layout := editor.pieces.duplicate()
	layout[fridge] = ["Fridge",0,editor.new_piece_id()]
	editor.apply(layout)
	town._build_action("Build")
	town.use_structure(Editor.Facilities.HOME,site)
	town._build_action("Floor")
	check(town.hud.palette_filter_buttons["Rugs"].is_visible_in_tree(),"the Rugs filter is available under Floor")
	town.hud.palette_filter_buttons["Rugs"].pressed.emit()
	check(town.hud.palette_options == Editor.Facilities.RUGS,"the Rugs filter shows all rug styles")
	town._build_action("Daisy rug")
	await process_frame
	await process_frame
	var center := editor.center(cell)
	var focus := editor.center(Vector2i(2,5))
	town.camera.look_at_from_position(focus+Vector3.UP*8,focus,Vector3.FORWARD)
	var at: Vector2 = town.camera.unproject_position(center)
	check(editor.pick(town.camera,at) == fridge and not town.hud.over_panel(at),"rug placement targets a visible fridge")
	check(town.hud.rug_size_label.text.contains("2 × 2") and town.hud.rug_resize_buttons[Vector2i.LEFT].disabled
		and town.hud.rug_resize_buttons[Vector2i.UP].disabled,"new rugs start at the minimum size")
	var beyond_floor: Vector2 = town.camera.unproject_position(editor.center(Vector2i(4,4)))
	motion(beyond_floor)
	check(editor.target == Editor.NONE and editor.preview.get_child_count() == 4,
		"the blocked placement preview covers two by two tiles")
	var near_corner: Vector2 = town.camera.unproject_position(editor.center(cell+Vector2i.ONE))
	mouse(near_corner,true)
	motion(at)
	check(editor.target == rug and editor.active_rug_size() == Vector2i(2,2) and not editor.pieces.has(rug),
		"dragging in reverse previews a two-by-two rug without saving")
	mouse(at,false)
	check(editor.pieces.get(rug) == ["Daisy rug",0,Vector2i(2,2)] and editor.pieces[fridge] == layout[fridge],
		"mouse drag places one rug covering the selected floor beneath furniture")
	town._build_action("Undo")
	check(not editor.pieces.has(rug) and editor.active_rug_size() == Vector2i(2,2),"undo removes the dragged rug and restores the tap size")
	var history_size := editor.history.size()
	mouse(at,true)
	motion(beyond_floor)
	mouse(beyond_floor,false)
	check(editor.history.size() == history_size and not editor.pieces.has(rug),"a drag off flooring leaves the layout unchanged")
	var far_corner := Vector2i(3,4)
	var far: Vector2 = town.camera.unproject_position(editor.center(far_corner))
	town._build_action("Rotate")
	touch(at,true)
	drag_touch(far,far-at)
	touch(far,false)
	var rotated_rug := Vector4i(0,0,4,Editor.RUG_LAYER)
	check(editor.pieces.get(rotated_rug) == ["Daisy rug",1,Vector2i(5,4)] and editor.rug_cells.has(cell)
		and editor.rug_cells.has(far_corner),"a rotated touch drag covers the same floor rectangle")
	town._build_action("Undo")
	for turn in 3:
		town._build_action("Rotate")
	mouse(at,true)
	mouse(at,false)
	check(not town.hud.fridge_panel.visible and editor.pieces.has(rug) and editor.pieces[fridge] == layout[fridge],
		"mouse places the rug under the fridge without opening it")
	if editor.pieces.has(rug):
		check(editor.cells(rug,editor.pieces[rug]).size() == 4,"placed rug uses the selected size")
		town._build_action("Undo")
		tap(at)
		check(not town.hud.fridge_panel.visible and editor.pieces.has(rug),"touch places the rug without opening the fridge")
		town._build_action("Move")
		var rug_at: Vector2 = town.camera.unproject_position(editor.nodes[rug].position)
		tap(rug_at)
		await process_frame
		await process_frame
		var lengthen: Button = town.hud.rug_resize_buttons[Vector2i.DOWN]
		for attempt in 4:
			tap(lengthen.get_global_rect().get_center())
		check(editor.rug_size(editor.pieces[rug]) == Vector2i(2,5),"Move resizes a placed rug up to the floor edge")
		town._build_action("Undo")
		check(editor.rug_size(editor.pieces[rug]) == Vector2i(2,4),"undo restores the previous valid size")
	town._build_action("Floor")
	town.hud.palette_filter_buttons["Runners"].pressed.emit()
	var runner: String = Editor.Facilities.RUNNERS[0]
	check(town.hud.palette_options == Editor.Facilities.RUNNERS and editor.tool.is_empty(),
		"the Runners filter shows all styles ready to browse")
	town.hud.choices[runner].pressed.emit()
	check(town.hud.rug_size_label.text.contains("1 × 2"),"selecting a runner shows its default size")
	await process_frame
	await process_frame
	var runner_start: Vector2 = town.camera.unproject_position(editor.center(Vector2i(2,4)))
	var runner_end: Vector2 = town.camera.unproject_position(editor.center(Vector2i(3,4)))
	mouse(runner_start,true)
	motion(runner_end)
	mouse(runner_end,false)
	var runner_key := Vector4i(0,2,4,Editor.RUG_LAYER)
	check(editor.pieces.get(runner_key) == [runner,1,Vector2i(1,2)]
		and editor.rug_cells.get(Vector2i(3,4)) == runner_key,"a narrow horizontal drag automatically turns the runner")
	if editor.nodes.has(runner_key):
		var corner: Vector3 = editor.center(Vector2i(3,4)) + Vector3(.20,.08,.20)
		town.camera.look_at_from_position(corner+Vector3.UP*8,corner,Vector3.FORWARD)
		check(editor.pick(town.camera,town.camera.unproject_position(corner)) == runner_key,"the rectangular runner is selectable at its corners")
		town.camera.look_at_from_position(focus+Vector3.UP*8,focus,Vector3.FORWARD)
	var rug_site: String = town.structure_id
	town._build_action("Done")
	town.camera.look_at_from_position(focus+Vector3.UP*8,focus,Vector3.FORWARD)
	tap(at)
	check(town.hud.fridge_panel.visible,"the fridge still opens outside rug placement")
	town._build_action("Build")
	town.use_structure(Editor.Facilities.HOME,rug_site)
	town._build_action("Floor")
	var shag: String = Editor.Facilities.SHAG_RUG
	town._build_action(shag)
	var pink := Color("d489aa")
	check(town.hud.shag_colour_popup.visible,"choosing shag opens its colour picker")
	town.hud.shag_colour_popup.hide()
	town.hud.shag_colour_chosen.emit(pink)
	await process_frame
	await process_frame
	town.camera.look_at_from_position(focus+Vector3.UP*8,focus,Vector3.FORWARD)
	var shag_at: Vector2 = town.camera.unproject_position(editor.nodes[rug].position)
	tap(shag_at)
	check(editor.pieces[rug][0] == shag and Editor.rug_colour(editor.pieces[rug]) == pink,
		"replacing a rug with shag uses the selected colour")
	tap(shag_at)
	check(town.hud.shag_colour_popup.visible and town.hud.shag_colour_picker.color == pink,
		"clicking a placed shag carpet opens its saved colour")
	var green := Color("82ac91")
	town.hud.shag_colour_popup.hide()
	town.hud.shag_colour_chosen.emit(green)
	var reloaded := Editor.new()
	reloaded.path = editor.path
	root.add_child(reloaded)
	check(reloaded.save_ok and reloaded.pieces.get(rug) == editor.pieces[rug]
		and Editor.rug_colour(reloaded.pieces[rug]) == green,"the selected colour and size survive loading")
	reloaded.free()
	town._build_action("Undo")
	check(Editor.rug_colour(editor.pieces[rug]) == pink,"undo restores the carpet colour")
	editor.grab(rug)
	editor.resize_rug(Vector2i.UP)
	check(Editor.rug_colour(editor.pieces[rug]) == pink,"resizing preserves the carpet colour")
	town._build_action("Appliances")
	town._build_action(Editor.Facilities.TV)
	await process_frame
	await process_frame
	town.camera.look_at_from_position(focus+Vector3.UP*8,focus,Vector3.FORWARD)
	var shag_tile := Vector2i(1,1)
	var shag_tv_at: Vector2 = town.camera.unproject_position(editor.center(shag_tile))
	var runner_tv_at: Vector2 = town.camera.unproject_position(editor.center(Vector2i(3,4)))
	check(editor.tool == Editor.Facilities.TV,"the television is selected for placement")
	check(editor.pick(town.camera,shag_tv_at) == rug and not town.hud.over_panel(shag_tv_at),"the shag tile is visible")
	tap(shag_tv_at)
	var shag_tv := Vector4i(0,1,1,1)
	check(editor.pieces.get(shag_tv,[""])[0] == Editor.Facilities.TV and editor.pieces.has(rug)
		and not town.hud.shag_colour_popup.visible,"touch places a TV on shag without opening its colour picker")
	check(editor.pick(town.camera,runner_tv_at) == runner_key and not town.hud.over_panel(runner_tv_at),"the runner tile is visible")
	mouse(runner_tv_at,true)
	mouse(runner_tv_at,false)
	var runner_tv := Vector4i(0,3,4,1)
	check(editor.pieces.get(runner_tv,[""])[0] == Editor.Facilities.TV and editor.pieces.has(runner_key),
		"mouse places a TV on a runner")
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
	var plant := Vector4i(0,4,2,1)
	var paving := Vector4i(0,5,2,0)
	var original := {chair:["Chair",0],plant:[Editor.Facilities.FERN,0],paving:["Path",0],Vector4i(0,1,-1,0):["Path",0]}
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
	mouse(at,true)
	motion(outside)
	mouse(outside,false)
	check(editor.pieces == original,"Move cannot pull a hole into a legacy house")
	town._build_action("Redraw shape")
	check(town.category == "Shape","Redraw opens the outline of the selected home")
	var first: Vector2 = town.camera.unproject_position(editor.center(Vector2i(4,1)))
	var last: Vector2 = town.camera.unproject_position(editor.center(Vector2i(5,2)))
	mouse(first,true)
	motion(last)
	mouse(last,false)
	check(editor.pieces == original,"dragging out a wing leaves the saved building intact")
	var pan_button := town.hud.build_pan_button as Button
	check(is_instance_valid(pan_button) and pan_button.is_visible_in_tree(),"Pan is visible in the desktop reshape toolbar")
	var draft: Dictionary = town.shape_draft.tiles.duplicate()
	var draft_edits: int = town.shape_draft.history.size()
	var focus: Vector3 = town.town_focus
	shift_pan(last,last+(last-first))
	check(town.town_focus != focus and town.shape_draft.tiles == draft and town.shape_draft.history.size() == draft_edits
		and town.shape_draft.brush == "Add space" and editor.pieces == original,"Shift-drag pans without changing the current reshape draft")
	check(town.hud.build_prompt_warning.text == "Saving will remove 1 item."
		and town.hud.shape_buttons["Use shape"].text == "Save shape",
		"the redraw warns about the paving without counting the outdoor fern")
	town._build_action("Cancel shape")
	check(editor.pieces == original and not town.hud.build_prompt_panel.visible,"cancel keeps both items")
	town._build_action("Redraw shape")
	town.camera.look_at_from_position(center+Vector3.UP*9,center,Vector3.FORWARD)
	mouse(first,true)
	motion(last)
	mouse(last,false)
	town._build_action("Undo shape")
	check(town.hud.build_prompt_warning.text.is_empty() and town.hud.shape_buttons["Use shape"].disabled,
		"undoing the draft clears the removal warning")
	mouse(first,true)
	motion(last)
	mouse(last,false)
	town._build_action("Use shape")
	check(not editor.pieces.has(plant) and editor.pieces[paving][0] == "Oak floor","saving replaces the obstacles with floor")
	var expanded := editor.building_shape("room-test",0)
	check(expanded.size() == 20 and expanded.has(Vector2i(5,2)) and not expanded.has(Vector2i(5,3))
		and editor.pieces.get(door) == original[door] and editor.pieces.get(window) == original[window]
		and editor.pieces.get(chair) == original[chair],"confirming the wing keeps the door, window and chair")
	town._build_action("Redraw shape")
	town.camera.look_at_from_position(center+Vector3.UP*9,center,Vector3.FORWARD)
	town._build_action("Trim space")
	if is_instance_valid(pan_button):
		tap(pan_button.get_global_rect().get_center())
		focus = town.town_focus
		mouse(first,true)
		motion(last,last-first)
		mouse(last,false)
		check(pan_button.button_pressed and town.town_focus != focus and town.shape_draft.tiles == expanded,
			"the reshape toolbar pans over the wing without trimming it")
		tap(pan_button.get_global_rect().get_center())
		check(not pan_button.button_pressed and town.shape_draft.brush == "Trim space","turning Pan off restores the trim brush")
	touch(first,true)
	drag_touch(last,last-first)
	touch(last,false)
	town._build_action("Cancel shape")
	check(editor.building_shape("room-test",0) == expanded,"canceling a touch trim keeps the last confirmed footprint")
	# Repeat the trim and keep it, then undo the whole shape change.
	town._build_action("Redraw shape")
	town.camera.look_at_from_position(center+Vector3.UP*9,center,Vector3.FORWARD)
	var corner := Vector2i(5,2)
	mouse(last,true,MOUSE_BUTTON_RIGHT)
	mouse(last,false,MOUSE_BUTTON_RIGHT)
	check(town.shape_draft.tiles.size() == 19 and not town.shape_draft.tiles.has(corner)
		and town.shape_draft.brush == "Add space","right-click trims one tile and keeps the Add space brush")
	town._build_action("Undo shape")
	check(town.shape_draft.tiles == expanded,"undo restores the right-click trim")
	mouse(first,true,MOUSE_BUTTON_RIGHT)
	motion(last,last-first)
	mouse(last,false,MOUSE_BUTTON_RIGHT)
	check(town.shape_draft.tiles.size() == 16 and editor.building_shape("room-test",0) == expanded,
		"right-drag trims a rectangle in the draft before confirmation")
	town._build_action("Use shape")
	check(editor.building_shape("room-test",0).size() == 16 and editor.pieces.get(chair) == original[chair],
		"the confirmed trim removes only the empty wing")
	town._build_action("Undo")
	check(editor.building_shape("room-test",0) == expanded,"one undo restores the trimmed wing")
	var reloaded := Editor.new()
	reloaded.path = editor.path
	root.add_child(reloaded)
	check(reloaded.pieces == editor.pieces and reloaded.structures == editor.structures,"the wing and original building ID survive reload")
	reloaded.free()
	town._build_action("Undo")
	check(editor.pieces == original,"undoing the expansion restores both items and the original outline")
	for path in [editor.path,town.home.path]:
		DirAccess.remove_absolute(path)
	town.free()

func minimum_shape_workshop() -> void:
	var town = load("res://scenes/town.tscn").instantiate()
	var editor: Editor = town.editor
	editor.path = "user://minimum-shape-%s.cfg" % OS.get_process_id()
	town.home.path = editor.path + ".home"
	root.add_child(town)
	var anchor := Vector2i(-24,-14)
	var sport := Editor.Facilities.TENNIS
	var size := Editor.template_size(sport,0)
	var footprint := rectangle_tiles(anchor,size)
	var clipped := footprint.duplicate()
	clipped.erase(anchor+size-Vector2i.ONE)
	check(editor.commit_outdoor_shape(sport,"",clipped).is_empty() and editor.status.contains("10 × 8"),
		"a tennis court needs its full rectangle even if the draft is wide and deep enough")
	var recycling := Editor.Facilities.RECYCLING
	check(editor.commit_building_shape(recycling,"",rectangle_tiles(anchor,Vector2i(3,4)),0).is_empty()
		and editor.status.contains("4 × 3"),"a custom recycling centre needs a 4 × 3 rectangle")
	town._build_action("Build")
	town.use_structure(sport)
	await process_frame
	await process_frame
	var center := editor.center(anchor+size/2)
	town.camera.look_at_from_position(center+Vector3.UP*19,center,Vector3.FORWARD)
	var first: Vector2 = town.camera.unproject_position(editor.center(anchor))
	var small: Vector2 = town.camera.unproject_position(editor.center(anchor+Vector2i(2,2)))
	var last: Vector2 = town.camera.unproject_position(editor.center(anchor+size-Vector2i.ONE))
	mouse(first,true)
	motion(small,small-first)
	mouse(small,false)
	check(town.shape_draft.tiles.is_empty() and town.hud.shape_buttons["Use shape"].disabled
		and town.hud.build_prompt_instruction.text.contains("10 × 8"),"an undersized drag leaves the draft empty and shows the required size")
	mouse(first,true)
	mouse(first,false)
	check(town.shape_draft.tiles == footprint and not town.hud.shape_buttons["Use shape"].disabled,
		"clicking drafts the full tennis court")
	mouse(last,true,MOUSE_BUTTON_RIGHT)
	mouse(last,false,MOUSE_BUTTON_RIGHT)
	check(town.shape_draft.tiles == footprint and town.shape_draft.history.size() == 1,
		"right-click cannot trim below a venue's minimum rectangle")
	var larger := footprint.merged({anchor+Vector2i.LEFT:true})
	check(editor.outdoor_shape_error("",larger,sport).is_empty(),"an extra tile can extend a full court")
	for path in [editor.path,town.home.path]:
		DirAccess.remove_absolute(path)
	town.free()

func shared_wall_resize_workshop() -> void:
	var town = load("res://scenes/town.tscn").instantiate()
	var editor: Editor = town.editor
	editor.path = "user://shared-wall-resize-%s.cfg" % OS.get_process_id()
	town.home.path = editor.path + ".home"
	root.add_child(town)
	var first := rectangle_tiles(Vector2i.ZERO,Vector2i(3,3))
	var second := rectangle_tiles(Vector2i(3,0),Vector2i(3,3))
	var left := editor.commit_building_shape(Editor.Facilities.HOME,"",first,0)
	var right := editor.commit_building_shape(Editor.Facilities.OFFICE,"",second,0)
	var shared := Editor.edge_key(Vector2i(2,1),Vector2i(3,1))
	var original := editor.pieces.duplicate(true)
	check(not left.is_empty() and not right.is_empty() and left != right,"two buildings can share a perimeter wall")
	editor.demolish(shared)
	check(editor.pieces == original and town.home.graph.structure_id(Vector2i(3,1)) == right,
		"the bulldozer preserves the shared boundary and both venues")
	var overlap := first.duplicate()
	overlap[Vector2i(3,1)] = true
	check(not editor.shape_error(left,overlap,0).is_empty() and editor.commit_building_shape(Editor.Facilities.HOME,left,overlap,0).is_empty()
		and editor.pieces == original,"redrawing a home cannot claim the neighboring office")
	var trimmed := first.duplicate()
	trimmed.erase(Vector2i(2,1))
	check(editor.commit_building_shape(Editor.Facilities.HOME,left,trimmed,0) == left and editor.pieces.has(shared)
		and editor.building_shape(right,0) == second,"trimming beside a shared wall leaves the neighbor enclosed")
	editor.undo()
	check(editor.pieces == original and editor.building_shape(left,0) == first,"one undo restores just the home that changed")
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
	var camera_button: Button = town.hud.camera_button
	check(camera_button.is_visible_in_tree() and camera_button.get_global_rect().end.y < entry_rect.position.y,
		"The camera icon stays in the Town header above Build")
	tap(demolish_button.get_global_rect().get_center())
	check(town.building and town.category == "Demolish" and not town.hud.type_panel.visible,"Town bulldozer opens Demolish directly")
	var workshop_demolish := town.hud.edit_buttons["Demolish"] as Button
	check(workshop_demolish.is_visible_in_tree() and workshop_demolish.button_pressed and workshop_demolish.icon == demolish_button.icon,"Workshop shows the same active bulldozer")
	await process_frame
	check(workshop_demolish.get_global_rect().is_equal_approx(demolish_button.get_global_rect()),"Bulldozer stays in place when the workshop opens")

	check(camera_button.is_visible_in_tree() and not town.hud.build_panel.is_ancestor_of(camera_button),
		"Build uses the same header camera button")
	tap(camera_button.get_global_rect().get_center())
	await process_frame
	var zoom_out := town.hud.camera_menu.get_child(0).get_child(1) as Button
	var previous_zoom: float = town.zoom
	tap(zoom_out.get_global_rect().get_center())
	check(town.zoom > previous_zoom and town.category == "Demolish","Build Camera zooms without changing the active tool")
	var rotate_left := town.hud.camera_menu.get_child(0).get_child(2) as Button
	var rotate_right := town.hud.camera_menu.get_child(0).get_child(3) as Button
	var angle: float = town.overhead_angle
	tap(rotate_left.get_global_rect().get_center())
	check(town.overhead_angle < angle,"Build Camera rotates the view left")
	tap(rotate_right.get_global_rect().get_center())
	check(is_equal_approx(town.overhead_angle,angle),"Build Camera rotates the view right")
	var layout: Dictionary = town.editor.pieces
	tap(root.get_visible_rect().get_center())
	check(not town.hud.camera_menu.visible and town.editor.pieces == layout,"dismissing the Camera menu leaves the layout intact")
	tap(camera_button.get_global_rect().get_center())
	await process_frame
	var pan_button: Button = town.hud.edit_buttons["Pan"]
	check(pan_button.is_visible_in_tree() and town.hud.camera_menu.is_ancestor_of(pan_button),
		"Pan is available inside the header Camera menu in Build")
	tap(pan_button.get_global_rect().get_center())
	check(town.category == "Pan" and pan_button.button_pressed and not town.hud.camera_menu.visible,
		"Choosing Pan closes the menu so the camera can be dragged")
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
		and town.editor.tool.is_empty() and town.hud.type_panel.is_visible_in_tree() and "Tree" in town.hud.palette_options,
		"clicking Build opens the outdoor tools and the structure picker together")
	await process_frame
	await process_frame
	town._build_action("Facilities")
	town._build_action("Bench")
	var bench_at: Vector2 = town.camera.unproject_position(town.editor.ORIGIN+Vector3(2,.06,2))
	tap(bench_at)
	check(town.editor.pieces.get(Vector4i(0,2,2,1),[""])[0] == "Bench" and town.editor.structures.is_empty()
		and town.hud.type_panel.visible,"outdoor pieces can be placed with the picker open")
	town._build_action("Undo")
	town._build_action("Floor")
	town._build_action("Path")
	var path_end: Vector2 = town.camera.unproject_position(town.editor.ORIGIN+Vector3(2.8,.06,2))
	var path_focus: Vector3 = town.town_focus
	var path_edits: int = town.editor.history.size()
	var path_layout: Dictionary = town.editor.pieces.duplicate(true)
	shift_pan(bench_at,path_end)
	check(town.town_focus != path_focus and town.editor.history.size() == path_edits and town.editor.pieces == path_layout
		and town.editor.tool == "Path","Shift-drag pans with the path brush selected even when Shift is released first")
	mouse(bench_at,true)
	motion(path_end)
	mouse(path_end,false)
	check(town.editor.pieces.get(Vector4i(0,2,2,0),[""])[0] == "Path"
		and town.editor.pieces.get(Vector4i(0,3,2,0),[""])[0] == "Path","the outdoor path tool paints a dragged area")
	town._build_action("Undo")
	town._build_action("Facilities")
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
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		for row: Button in type_rows.get_children():
			var image := row.icon.get_image() if row.icon != null else null
			check(image != null and image.get_used_rect().has_area(),"structure picture renders for " + row.text)
	var names := type_rows.get_children().map(func(row): return row.text)
	var sorted := names.duplicate()
	sorted.erase(Editor.Facilities.HOME)
	sorted.sort_custom(func(a: String,b: String): return a.naturalnocasecmp_to(b) < 0)
	check(names == [Editor.Facilities.HOME] + sorted,"the structure picker lists Home first and the other types alphabetically")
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
	check(not town.hud.type_panel.visible and town.category == "Facilities" and town.editor.tool == "Bench",
		"closing the picker keeps the outdoor tool active")
	tap(type_button.get_global_rect().get_center())
	type_scroll.scroll_vertical = 0
	await process_frame
	await process_frame
	check(town.hud.type_panel.visible,"Structure type opens the picker")
	var home_button: Button = type_rows.get_children().filter(func(button): return button.text == Editor.Facilities.HOME)[0]
	type_scroll.ensure_control_visible(home_button)
	await process_frame
	tap(home_button.get_global_rect().get_center())
	var pos: Vector2 = town.camera.unproject_position(town.editor.ORIGIN+Vector3(2,.06,2))
	var editor: Editor = town.editor
	check(town.category == "Shape" and town.structure_id.is_empty() and not town.hud.type_panel.visible
		and not town.hud.category_buttons["Furniture"].is_visible_in_tree(),
		"choosing Home opens the shape tools with furniture locked")
	check(town.hud.build_prompt_panel.is_visible_in_tree() and town.hud.build_prompt_title.text == "Draw shape"
		and town.hud.build_prompt_step.text == "1 of 3","the guide shows the first step")
	var save_shape: Button = town.hud.shape_buttons["Use shape"]
	check(save_shape.text == "Save shape" and save_shape.is_visible_in_tree() and save_shape.disabled
		and save_shape.get_parent() == town.hud.done_building.get_parent()
		and not town.hud.done_building.is_visible_in_tree()
		and town.hud.shape_buttons["Cancel shape"].is_visible_in_tree(),
		"the drawing toolbar offers Save shape in place of Done, with Cancel still available")
	tap(town.hud.build_prompt_panel.get_global_rect().get_center())
	check(town.shape_draft.tiles.is_empty(),"tapping the guide does not draw a shape behind it")
	town._build_action("Furniture")
	town._build_action("Bed")
	check(town.category == "Shape" and editor.tool != "Bed","a shortcut cannot place furniture before the walls")
	var drag_end: Vector2 = town.camera.unproject_position(editor.ORIGIN+Vector3(2.8,.06,2.8))
	var escape := InputEventKey.new()
	escape.physical_keycode = KEY_ESCAPE
	escape.pressed = true
	mouse(pos,true)
	motion(drag_end)
	mouse(drag_end,false)
	check(editor.pieces.is_empty() and editor.structures.is_empty(),"dragging the outline changes only the preview")
	town._build_action("Undo shape")
	town._build_action("Use shape")
	check(editor.pieces.is_empty(),"undoing the only draft stroke clears the proposed house")
	touch(pos,true)
	touch(pos+Vector2(70,20),true,1)
	touch(pos,false)
	touch(pos+Vector2(70,20),false,1)
	town._build_action("Use shape")
	check(editor.pieces.is_empty(),"a two-finger camera gesture cannot place a building")
	tap(pos)
	check(editor.pieces.is_empty(),"tapping previews a starter footprint")
	await process_frame
	await process_frame
	tap(save_shape.get_global_rect().get_center())
	var id: String = town.structure_id
	var starter := editor.building_shape(id,0)
	check(starter.size() >= 4 and not editor.pieces.values().any(func(item): return item[0] == "Door")
		and starter.keys().all(func(tile): return editor.floor_at(editor.pieces,tile)),
		"using the starter outline gives the home walls and floor before choosing a door")
	check(town.entrance_step == "Door" and not town.hud.catalog_row.visible
		and not save_shape.is_visible_in_tree(),
		"Save shape advances directly to the door step")
	check(town.hud.build_prompt_panel.is_visible_in_tree() and town.hud.build_prompt_title.text == "Place door"
		and town.hud.build_prompt_step.text == "2 of 3","confirming the shape shows the door instruction")
	town._build_action("Furniture")
	check(town.entrance_step == "Door","choosing a catalogue shortcut cannot skip door placement")
	var edge: Vector4i = town.entrance_doorways.keys().back()
	var entrance_at: Vector2 = town.camera.unproject_position(editor.venue_edge_point(edge))
	tap(entrance_at)
	check(town.entrance_step == "Path" and editor.pieces.get(edge,[""])[0] == "Door",
		"choosing an outside wall opens the path step")
	check(town.hud.build_prompt_panel.is_visible_in_tree() and town.hud.build_prompt_title.text == "Connect path"
		and town.hud.build_prompt_step.text == "3 of 3","placing the door shows the path instruction")
	var door_tile: Vector2i = town.doorstep
	var path_at: Vector2 = town.camera.unproject_position(editor.center(door_tile))
	tap(path_at)
	check(town.category == "Required" and editor.pieces.get(Vector4i(0,door_tile.x,door_tile.y,0),[""])[0] == "Path",
		"placing a path on open ground opens Required even if there is no road yet")
	check(not town.hud.build_prompt_panel.is_visible_in_tree() and town.hud.build_status.is_visible_in_tree(),
		"the guide closes and regular feedback returns on Required")
	var saved := editor.pieces.duplicate(true)
	town._build_action("Redraw shape")
	town._build_action("Trim space")
	tap(pos)
	town._build_action("Cancel shape")
	check(editor.pieces == saved and editor.building_shape(id,0) == starter,"canceling a redraw restores the same home")
	for step in 3:
		town._build_action("Undo")
	check(editor.structures.is_empty() and editor.pieces.is_empty(),"undo removes the path, door, and new house in order")
	town._build_action("Done")
	var tiles := rectangle_tiles(Vector2i(1,1),Vector2i(12,7))
	id = editor.commit_building_shape(Editor.Facilities.HOME,"",tiles,0)
	town._build_action("Build")
	town.use_structure(Editor.Facilities.HOME,id)
	town._build_action("Floor")
	town._build_action("Tile floor")
	editor.aim(editor.center(Vector2i(2,2)))
	editor.commit()
	check(editor.pieces[Vector4i(0,2,2,0)][0] == "Tile floor","refinish a square inside the shell")
	var interior_wall := Vector4i(0,2,2,3)
	editor.tool = "Wall"
	editor.aim(editor.center(Vector2i(2,2))-Vector3.BACK*.39)
	editor.commit()
	editor.tool = "Door"
	editor.aim_opening(interior_wall)
	editor.commit()
	check(editor.pieces.get(interior_wall,[""])[0] == "Door","a door replaces an interior wall")
	var shell_size := editor.pieces.size()
	var focus_point := editor.center(Vector2i(2,2))
	town._build_action("Required")
	await process_frame
	await process_frame
	check(town.hud.palette_options.all(func(action): return town.hud.choices[action].icon != null),
		"every home requirement button has an item icon")
	var bed_styles := ["Bed"] + Editor.Facilities.BED_VARIANTS
	var bed_requirement: Button = town.hud.choices[town.HUD.REQUIREMENT_PREFIX+"Bed"]
	tap(bed_requirement.get_global_rect().get_center())
	await process_frame
	check(town.hud.palette_options == bed_styles and editor.tool.is_empty()
		and town.hud.requirements_back.is_visible_in_tree(),"Bed opens every bed style without arming a placement tool")
	var bed_style: String = Editor.Facilities.BED_VARIANTS[0]
	var style_card: Button = town.hud.choices[bed_style]
	tap(style_card.get_global_rect().get_center())
	check(editor.tool == bed_style,"tapping a bed style selects it for placement")
	town._build_action("Pan")
	town._build_action("Pan")
	check(town.hud.palette_options == bed_styles and editor.tool == bed_style,
		"returning from Pan restores the selected bed and its style list")
	town.camera.look_at_from_position(focus_point+Vector3.UP*8,focus_point,Vector3.FORWARD)
	pos = town.camera.unproject_position(focus_point)
	tap(pos)
	town._build_action("Move")
	var first := Vector4i(0,2,2,1)
	check(editor.pieces.get(first,[""])[0] == bed_style,"placing a bed from Required builds the selected style")
	var dest := Vector4i(0,3,2,1)
	for keys in [[first,dest],[dest,first]]:
		var anchor: Vector3 = town.editor.nodes[keys[0]].position
		var at: Vector2 = town.camera.unproject_position(anchor+Vector3(0,.37,.42))
		var end: Vector2 = town.camera.unproject_position(anchor+Vector3((keys[1].y-keys[0].y)*.8,.37,.42))
		motion(at)
		check(town.editor.highlighted == keys[0],"hover picks bed")
		mouse(at,true)
		motion(end)
		check(not town.editor.nodes[keys[0]].visible and town.editor.target == keys[1],
			"a clear destination shows the move preview instead of the original bed")
		if keys[0] == first:
			var blocked: Vector2 = town.camera.unproject_position(anchor+Vector3(0,.37,.42-Editor.STEP))
			motion(blocked)
			check(town.editor.target == Editor.NONE and town.editor.nodes[first].visible,
				"dragging the bed across a wall keeps it visible at its original location")
			mouse(blocked,true,MOUSE_BUTTON_RIGHT)
			mouse(blocked,false,MOUSE_BUTTON_RIGHT)
			check(town.editor.target != Editor.NONE and not town.editor.nodes[first].visible,
				"rotating during the drag shows the preview when the bed fits")
			for turn in range(3):
				mouse(blocked,true,MOUSE_BUTTON_RIGHT)
				mouse(blocked,false,MOUSE_BUTTON_RIGHT)
			check(town.editor.target == Editor.NONE and town.editor.nodes[first].visible,
				"rotating back restores the visible bed when the preview no longer fits")
			motion(end)
		mouse(end,false)
		check(town.editor.pieces.has(keys[1]) and not town.editor.pieces.has(keys[0]) and town.editor.pieces.size()==shell_size+1,"drag relocates exactly one bed")
	town._build_action("Demolish")
	var top: Vector2 = town.camera.unproject_position(town.editor.nodes[first].position+Vector3(0,.37,.42))
	motion(top)
	check(town.editor.highlighted == first and town.editor.nodes[first].get_child(0).material_overlay != null,"demolish outlines bed")
	tap(top)
	check(not town.editor.pieces.has(first) and town.editor.pieces.size()==shell_size,"demolish removes one item")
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
	var door_header: Vector3 = town.editor.nodes[interior_wall].position + Vector3.UP*1.12
	var before_selection: Dictionary = town.editor.pieces.duplicate()
	town._build_action("Choose structure")
	await process_frame
	tap(town.hud.palette_filter_buttons["Trees"].get_global_rect().get_center())
	await process_frame
	var pine_choice: Button = town.hud.choices["Pine tree"]
	tap(pine_choice.get_global_rect().get_center())
	var door_at: Vector2 = town.camera.unproject_position(door_header)
	mouse(door_at,true)
	mouse(door_at,false)
	tap(door_at)
	check(town.structure_type == Editor.Facilities.OUTDOORS and town.structure_id.is_empty()
		and town.editor.tool == "Pine tree" and pine_choice.button_pressed and town.editor.pieces == before_selection,
		"mouse and touch keep the selected pine tree active when clicking a structure")
	tap(pine_choice.get_global_rect().get_center())
	check(town.editor.tool.is_empty() and not pine_choice.button_pressed,"tapping the selected pine tree clears placement")
	town._build_action("Outdoors")
	town.hud._filter_palette("Rocks")
	check(town.hud.palette_options == Editor.Landscape.ROCKS
		and town.hud._palette_icon("Mossy boulder") != null,"the Outdoors catalogue shows the new rocks with previews")
	tap(door_at)
	check(town.structure_type == "Home" and town.hud.catalog_area == "All rooms"
		and town.hud.category_buttons["Required"].button_pressed
		and town.build_options("Outdoors") == [Editor.GARDEN_LANTERN] + Editor.Facilities.BENCHES
		and town.HUD.REQUIREMENT_PREFIX+"Bed" in town.hud.palette_options and town.editor.pieces == before_selection,
		"tapping an incomplete home from outdoor mode opens its Required catalogue")
	var chair := Vector4i(0,3,2,1)
	var chair_layout: Dictionary = town.editor.pieces.duplicate()
	chair_layout[chair] = ["Spindle chair",2]
	town.editor.apply(chair_layout)
	town._build_action("Furniture")
	await process_frame
	tap(town.hud.palette_filter_buttons["Seating & tables"].get_global_rect().get_center())
	await process_frame
	var velvet_choice: Button = town.hud.choices["Velvet chair"]
	town.hud.palette_scroll.ensure_control_visible(velvet_choice)
	await process_frame
	check(town.hud.palette_scroll.get_global_rect().has_point(velvet_choice.get_global_rect().get_center()),
		"velvet chair is reachable by scrolling the catalogue")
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
	mouse(chair_at,true)
	mouse(chair_at,false)
	check(town.selected_build_piece == chair,"clicking the placed chair selects it for dragging")
	var empty_at: Vector2 = town.camera.unproject_position(Editor.center(Vector2i(4,2)))
	mouse(empty_at,true,MOUSE_BUTTON_RIGHT)
	mouse(empty_at,false,MOUSE_BUTTON_RIGHT)
	check(editor.pieces[chair][1] == 3 and town.selected_build_piece == chair
		and editor.tool == "Velvet chair" and editor.turns == 0,
		"right-click rotates the selected chair in place and preserves the placement tool")
	mouse(chair_at,true)
	motion(empty_at)
	mouse(empty_at,true,MOUSE_BUTTON_RIGHT)
	mouse(empty_at,false,MOUSE_BUTTON_RIGHT)
	check(editor.pieces[chair][1] == 3 and editor.turns == 0,"right-click rotates the preview during a drag")
	mouse(empty_at,false)
	check(not editor.pieces.has(chair) and editor.pieces.get(Vector4i(0,4,2,1),[]) == ["Velvet chair",0],
		"releasing the drag places the chair at the previewed angle")
	town._build_action("Undo")
	check(editor.pieces.get(chair,[]) == ["Velvet chair",3],"undo restores the chair before the move and rotation")
	town._build_action("Furniture")
	town._build_action("Bed")
	await process_frame
	var build_focus: Vector3 = town.town_focus
	var layout_before_pan: Dictionary = town.editor.pieces.duplicate()
	var right_drag_start := Vector2(600,300)
	var right_drag_change := Vector2(100,0)
	mouse(right_drag_start,true,MOUSE_BUTTON_RIGHT)
	motion(right_drag_start+right_drag_change,right_drag_change)
	mouse(right_drag_start+right_drag_change,false,MOUSE_BUTTON_RIGHT)
	check(town.town_focus != build_focus and town.editor.pieces == layout_before_pan
		and town.category == "Furniture" and town.editor.tool == "Bed" and town.editor.turns == 0,
		"right-drag pans with a piece selected and leaves the layout and rotation alone")
	town.town_focus = build_focus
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
	town._update_cutaways()
	check(town.editor.source_key == bed and town.editor.nodes[bed].visible,"a selected bed stays visible before dragging")
	var beside_bed: Vector2 = town.camera.unproject_position(origin+Vector3(2,.06,3.6))
	mouse(beside_bed,true,MOUSE_BUTTON_RIGHT)
	mouse(beside_bed,false,MOUSE_BUTTON_RIGHT)
	town._update_cutaways()
	check(town.editor.pieces[bed][1] == 2 and town.editor.nodes[bed].visible,
		"right-click turns the selected furnishing in Move and keeps it visible")
	town._build_action("Floor")
	town._build_action("Mint floor")
	var floor_a: Vector2 = town.camera.unproject_position(origin+Vector3(.4,.06,3.6))
	var floor_b: Vector2 = town.camera.unproject_position(origin+Vector3(2.8,.06,5.2))
	mouse(floor_a,true)
	motion(floor_b)
	mouse(floor_b,false)
	var before_demolition: Dictionary = editor.pieces.duplicate()
	check(before_demolition.values().count(["Mint floor",0]) == 12 and editor.pieces.has(bed),
		"painting changes a four-by-three rectangle without moving the bed")
	town._build_action("Demolish")
	check(town.hud.category_buttons["Floor"].button_pressed and "Mint floor" in town.hud.palette_options,
		"Demolish keeps the floor category and its pieces visible")
	mouse(floor_a,true)
	motion(floor_b)
	check(editor.deletion.is_empty(),"the box preview skips the protected floors")
	mouse(floor_b,false)
	check(editor.pieces == before_demolition,"dragging the bulldozer leaves indoor flooring intact")
	touch(floor_a,true)
	drag_touch(floor_b,floor_b-floor_a)
	touch(floor_b,false)
	check(editor.pieces == before_demolition,"touch demolition also leaves the floor intact")
	check(not town.hud.category_buttons.has("Move") and town.hud.edit_buttons["Move"].text.is_empty(),"move is an icon outside the placement categories")
	town._build_action("Pan")
	check(town.hud.category_buttons["Floor"].button_pressed and town.hud.edit_buttons["Pan"].button_pressed,
		"Pan keeps the floor category selected")
	var focus: Vector3 = town.town_focus
	var pan_start := Vector2(600,300)
	touch(pan_start,true)
	var pan_change := Vector2(140,0)
	drag_touch(pan_start+pan_change,pan_change)
	touch(pan_start+pan_change,false)
	check(focus != town.town_focus and town.editor.pieces == before_demolition,"touch Pan moves the camera without editing")
	town._build_action("Move")
	check(town.hud.category_buttons["Floor"].button_pressed and town.hud.edit_buttons["Move"].button_pressed,
		"Move keeps the floor category selected after switching tools")
	town._build_action("Move")
	check(town.category == "Floor" and town.editor.tool == "Mint floor" and town.hud.choices["Mint floor"].button_pressed,
		"turning off Move restores the selected piece")
	town.hud.category_buttons["Walls"].pressed.emit()
	check(town.category == "Walls" and town.editor.tool.is_empty(),"switching categories clears the previous tool")
	town.hud.choices["Wall"].pressed.emit()
	town._build_action("Move")
	town._input(escape)
	check(town.building and town.category == "Walls" and town.editor.tool.is_empty()
		and not town.hud.edit_buttons["Move"].button_pressed,"Escape leaves Move and clears the previous tool")
	tap(type_button.get_global_rect().get_center())
	await process_frame
	await process_frame
	var outdoor_button: Button = town.hud.buttons.filter(func(button): return button.text == "Outdoor space")[0]
	type_scroll.ensure_control_visible(outdoor_button)
	await process_frame
	tap(outdoor_button.get_global_rect().get_center())
	check(town.category == "Outdoors" and town.structure_id.is_empty() and town.hud.category_buttons["Outdoors"].visible,
		"Outdoor space returns to outdoor mode")
	restored.free()
	DirAccess.remove_absolute(town.editor.path)
	town.free()

func road_border_fill(town: Node, roadside: Vector2i, junction: Vector2i) -> void:
	var editor: Editor = town.editor
	var original := editor.pieces.duplicate()
	var layout := original.duplicate()
	var border := roadside+Vector2i(2,-2)
	var border_key := Vector4i(0,border.x,border.y,0)
	var joining_path := border+Vector2i.UP
	var path_key := Vector4i(0,joining_path.x,joining_path.y,0)
	var crosswalk := Vector4i(0,border.x,roadside.y,0)
	var detached_road := Vector4i(0,14,14,0)
	layout.merge({border_key:["Moss flagstones",0],path_key:["Moss flagstones",0],
		crosswalk:["Crosswalk",0],detached_road:["Road",0]},true)
	editor.apply(layout)
	var border_count := editor.road_border.size()
	check(editor.crossings.has(Vector2i(crosswalk.y,crosswalk.z)),"the border fixture has a usable crosswalk")
	town._build_action("Floor")
	var brush: Button = town.hud.edit_buttons["Fill"]
	tap(brush.get_global_rect().get_center())
	check(editor.filling and brush.button_pressed,"the Ground paintbrush enables flood fill")
	town._build_action("Grass")
	await process_frame
	var pointer: Vector2 = town.camera.unproject_position(editor.center(border)+Vector3.UP*.06)
	motion(pointer)
	var bend_border := junction+Vector2i(2,-2)
	check(editor.stroke.has(Vector4i(0,bend_border.x,bend_border.y,0)) and editor.stroke.size() < border_count
		and not editor.stroke.has(path_key) and not editor.stroke.has(crosswalk),"the fill preview follows the bend and skips asphalt, detached roads and joining paths")
	mouse(pointer,true)
	mouse(pointer,false)
	check(editor.pieces.get(border_key,[""])[0] == "Grass" and editor.pieces[path_key][0] == "Moss flagstones"
		and editor.crossings.has(Vector2i(crosswalk.y,crosswalk.z)) and town.home.graph.paving.has(border),
		"ground-cover flood fill saves through the brush and keeps the crosswalk and its pedestrian connection")
	town._build_action("Pavers")
	editor.aim(editor.center(border))
	editor.commit()
	check(editor.pieces.get(border_key,[""])[0] == "Pavers","the brush can repaint an already-covered border")
	var reopened := Editor.new()
	reopened.path = editor.path
	root.add_child(reopened)
	check(reopened.pieces.get(border_key,[""])[0] == "Pavers" and reopened.road_border.has(border),
		"reopening the town preserves the painted border")
	reopened.free()
	editor.undo()
	editor.undo()
	check(editor.pieces == layout,"Undo restores the entire border fill in one step")
	editor.undo()
	check(editor.pieces == original,"remove the road border test fixture")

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
	town._build_action("Street")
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
	await road_border_fill(town,roadside,junction)
	town._build_action("Type:Home")
	town._build_action("Template")
	check(not town.hud.template_button.visible and town.template.is_empty() and town.category == "Shape",
		"the playtest opens the home drawing tools and blocks the template action")
	editor.furnished_templates_enabled = true
	town._build_action("Template")
	var home_pointer: Vector2 = town.camera.unproject_position(editor.center(anchor))
	await process_frame
	var before_template := editor.pieces
	tap(home_pointer)
	check(editor.pieces == before_template and town.shape_draft.mesh != null,"the first touch previews a furnished template")
	check(rotate_button.visible and not rotate_button.disabled,"furnished placement enables Rotate")
	var old_preview: Mesh = town.shape_draft.mesh
	tap(rotate_button.get_global_rect().get_center())
	check(town.template_turn == 1 and town.shape_draft.mesh != old_preview,"Rotate redraws a template at the selected tile")
	for turn in [2,3,0]:
		mouse(home_pointer,true,MOUSE_BUTTON_RIGHT)
		mouse(home_pointer,false,MOUSE_BUTTON_RIGHT)
		check(town.template_turn == turn,"right-click rotates the same furnished template")
	tap(home_pointer)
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
		var palette := "Street" if item in editor.STANDS else ("Facilities" if item == "Bench" else "Outdoors")
		town._build_action(palette)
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
	var items: Array = editor.Landscape.ITEMS.filter(func(item): return item not in editor.Landscape.NATURAL)
	for index in items.size():
		var item: String = items[index]
		var button: Button = town.hud.choices[item]
		town.hud.palette_scroll.ensure_control_visible(button)
		await process_frame
		check(button.is_visible_in_tree() and button.icon != null,item+" has a catalogue card")
		tap(button.get_global_rect().get_center())
		check(editor.tool == item,item+" can be selected from the scrolling catalogue")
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
	check("Road" not in editor.CATALOG["Floor"] and "Crosswalk" in editor.CATALOG["Street"],"street tools belong to Street")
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
		Vector4i(1,5,3,1):["Plant",2],
	})
	cfg.save(path)
	var editor := Editor.new()
	editor.path = path
	root.add_child(editor)
	check(editor.pieces.get(Vector4i(0,1,1,1)) == ["Bed",0,"existing-bed"],"legacy bed assignment survives")
	check(editor.pieces.get(Vector4i(0,12,1,1)) == ["Fridge",0,"legacy:1:4:1"],"legacy east fridge keeps its stock ID")
	check(editor.pieces.get(Vector4i(0,12,3,1)) == ["Register",0,1],"legacy grocery keeps its stock ID")
	var fern := Vector4i(0,13,3,1)
	check(editor.save_ok and editor.pieces.get(fern) == [Editor.Facilities.FERN,2],"a legacy plant becomes a fern on the same tile with the same rotation")
	editor.tool = "Tree"
	editor.aim(editor.center(Vector2i(-16,-10)))
	editor.commit()
	cfg.load(path)
	check(cfg.has_section("world"),"first edit saves the migrated world layout")
	check(cfg.get_value("world","pieces",{}).get(fern) == [Editor.Facilities.FERN,2],"the next edit saves the migrated fern")
	editor.free()
	DirAccess.remove_absolute(path)

func rectangle_tiles(anchor: Vector2i, size: Vector2i) -> Dictionary:
	var tiles := {}
	for x in size.x:
		for z in size.y:
			tiles[anchor+Vector2i(x,z)] = true
	return tiles

func reshape_house() -> void:
	var editor := Editor.new()
	editor.path = "user://reshape-house-test-%s.cfg" % OS.get_process_id()
	root.add_child(editor)
	var anchor := Vector2i(1,1)
	var id := editor.structure_template(anchor,Editor.Facilities.HOME)
	var original := editor.pieces.duplicate(true)
	var shape := editor.building_shape(id,0)
	var outer := Editor.edge_key(anchor,anchor+Vector2i.LEFT)
	var floor_key := Vector4i(0,anchor.x,anchor.y,0)
	var bed := Vector4i(0,anchor.x,anchor.y,1)
	check(shape.size() == 12,"the home template records its full footprint")
	var legacy_cfg := ConfigFile.new()
	legacy_cfg.load(editor.path)
	var legacy_sites: Dictionary = legacy_cfg.get_value("world","structures")
	legacy_sites[id].erase("footprint")
	legacy_cfg.set_value("world","structures",legacy_sites)
	var legacy := Editor.new()
	legacy.path = editor.path+".legacy"
	legacy_cfg.save(legacy.path)
	root.add_child(legacy)
	check(legacy.pieces == original and legacy.structures[id].cell == anchor and legacy.building_shape(id,0) == shape,
		"an older save without recorded outlines reopens with its furnished home and bed ID intact")
	legacy.demolish(floor_key)
	legacy.demolish(outer)
	check(legacy.pieces == original,"the walls and floors of an imported home are protected immediately")
	var legacy_path := legacy.path
	legacy.free()
	legacy_sites[id].type = Editor.BLANK_ROOM
	legacy_cfg.set_value("world","structures",legacy_sites)
	legacy_cfg.save(legacy_path)
	legacy = Editor.new()
	legacy.path = legacy_path
	root.add_child(legacy)
	check(legacy.save_ok and legacy.structures[id].type == Editor.BLANK_ROOM and legacy.pieces == original,
		"a saved blank room keeps its layout")
	check(legacy.assign_room_type(Editor.Facilities.HOME,anchor) == id and legacy.pieces == original,
		"assigning a type to a saved blank room preserves its ID and furnishings")
	legacy.free()
	DirAccess.remove_absolute(legacy_path)
	var edits := editor.history.size()
	editor.demolish(outer)
	editor.demolish(floor_key)
	check(editor.pieces == original and editor.history.size() == edits,
		"erasing the shell or flooring is harmless and keeps Undo available")
	editor.demolish(bed)
	check(not editor.pieces.has(bed) and editor.pieces[floor_key] == original[floor_key]
		and editor.building_shape(id,0) == shape,"deleting a bed preserves the floor underneath it")
	editor.undo()
	var room_start := editor.center(anchor+Vector2i(1,0))-Vector3.RIGHT*Editor.STEP*.49
	editor.tool = "Sage wall"
	editor.draw_wall_run(room_start,room_start+Vector3.BACK*Editor.STEP*2)
	editor.commit()
	var split := Routes.new(editor)
	check(editor.building_shape(id,0) == shape and split.structure_id(anchor) == id
		and split.structure_id(anchor+Vector2i(2,0)) == id,
		"both sides of an internal partition still belong to the same home")
	var divider := Editor.edge_key(anchor,anchor+Vector2i.RIGHT)
	editor.demolish(divider)
	check(not editor.pieces.has(divider) and editor.pieces[outer] == original[outer]
		and editor.building_shape(id,0) == shape,"removing a divider keeps the exterior intact")
	editor.undo()
	editor.undo()
	check(editor.pieces == original,"undo restores the original house after partition edits")
	editor.preview_demolition(editor.center(anchor),editor.center(anchor+Vector2i(3,2)))
	editor.demolish_stroke()
	check(editor.building_shape(id,0) == shape and shape.keys().all(func(tile):
		return editor.floor_at(editor.pieces,tile)) and editor.pieces.has(outer) and not editor.pieces.has(bed),
		"box demolition can clear furnishings without touching the shell or floor")
	editor.undo()
	check(editor.pieces == original,"one undo restores the furnishings with their original IDs")

	var wing := shape.duplicate()
	wing[anchor+Vector2i(-1,0)] = true
	wing[anchor+Vector2i(-2,0)] = true
	var before := editor.pieces.duplicate(true)
	var gap := wing.duplicate()
	gap.erase(anchor+Vector2i(-1,0))
	check(not editor.shape_error(id,gap,0).is_empty(),"a detached wing cannot be saved")
	var hole := shape.duplicate()
	hole.erase(anchor+Vector2i(1,1))
	check(not editor.shape_error(id,hole,0).is_empty(),"an accidental hole cannot be saved")
	var clipped_bed := shape.duplicate()
	clipped_bed.erase(anchor+Vector2i(0,1))
	var removals := editor.shape_changes(id,clipped_bed,0)
	check(removals.error.is_empty() and removals.removed.has(bed),"trimming either tile marks the whole bed")
	check(editor.commit_building_shape(Editor.Facilities.HOME,id,clipped_bed,0).is_empty()
		and editor.pieces == before,"saving without the removal count leaves the building intact")
	check(editor.commit_building_shape(Editor.Facilities.HOME,id,clipped_bed,0,true,removals.removal_count) == id
		and not editor.pieces.has(bed),"confirming removes the whole bed")
	editor.undo()
	check(editor.pieces == before and editor.building_shape(id,0) == shape,"one undo restores the trimmed floor and bed")
	check(editor.commit_building_shape(Editor.Facilities.HOME,id,gap,0).is_empty()
		and editor.pieces == before,"invalid redraws leave the saved home intact")
	check(editor.commit_building_shape(Editor.Facilities.HOME,id,wing,0) == id
		and editor.building_shape(id,0) == wing and editor.pieces[bed] == original[bed],
		"adding a wing keeps the building identity and assigned bed")
	var reloaded := Editor.new()
	reloaded.path = editor.path
	root.add_child(reloaded)
	check(reloaded.building_shape(id,0) == wing and reloaded.pieces == editor.pieces,
		"the reshaped shell and furnishings survive reload")
	reloaded.free()
	editor.undo()
	check(editor.pieces == original and editor.building_shape(id,0) == shape,"one undo restores the entire house")
	var counter := Vector4i(0,anchor.x+1,anchor.y,1)
	var lamp := counter+Editor.COUNTERTOP_OFFSET
	var window := Vector4i(0,counter.y,counter.z,3)
	var wreath := window+Vector4i(0,0,0,2)
	editor.christmas_season = false
	editor.christmas_placements[wreath] = [Editor.Christmas.WREATH,0]
	var furnished := editor.pieces.duplicate()
	furnished[counter] = [Editor.Facilities.COUNTERS[0],0]
	furnished[lamp] = [Editor.Facilities.LIGHTS[0],0]
	editor.apply(furnished)
	var clipped_window := shape.duplicate()
	clipped_window.erase(Vector2i(counter.y,counter.z))
	var fixtures := editor.shape_changes(id,clipped_window,0)
	check(fixtures.removal_count == 4 and fixtures.removed.has(window) and fixtures.removed.has(lamp)
		and fixtures.hidden_seasonal.has(wreath),"the count includes a window, its seasonal decoration, and both countertop pieces")
	check(editor.commit_building_shape(Editor.Facilities.HOME,id,clipped_window,0,true,4) == id
		and not editor.pieces.has(window) and not editor.pieces.has(lamp) and not editor.christmas_placements.has(wreath),
		"saving removes attached items even when a seasonal decoration is hidden")
	editor.undo()
	check(editor.pieces == furnished and editor.christmas_placements.has(wreath),"undo restores attached and seasonal items")
	DirAccess.remove_absolute(editor.path)
	editor.free()

func drag_touch(at: Vector2, change: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.position = at
	event.relative = change
	root.push_input(event,true)

func shift_pan(start: Vector2, end: Vector2) -> void:
	mouse(start,true,MOUSE_BUTTON_LEFT,true)
	var release := InputEventKey.new()
	release.physical_keycode = KEY_SHIFT
	root.push_input(release,true)
	motion(end,end-start)
	mouse(end,false)

func mouse(at: Vector2, pressed: bool, button := MOUSE_BUTTON_LEFT, shift := false) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.button_index = button
	event.pressed = pressed
	event.shift_pressed = shift
	root.push_input(event,true)

func motion(at: Vector2, relative := Vector2.ZERO) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	event.relative = relative
	root.push_input(event,true)
