extends SceneTree

const Town = preload("res://scripts/town.gd")
const Editor = preload("res://scripts/plot_editor.gd")
const Toys = Editor.Toys
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",description)

func place(editor: Node3D, kind: String, tile: Vector2i) -> void:
	editor.tool = kind
	editor.aim(editor.center(tile))
	editor.commit()

func run() -> void:
	var town := Town.new()
	var prefix := "user://tabletop-toys-%d" % OS.get_process_id()
	town.editor.path = prefix+".plots"
	town.home.path = prefix+".home"
	town.wardrobe_save_path = prefix+".wardrobe"
	root.add_child(town)
	await physics_frame
	var editor := town.editor
	var home := town.home
	home.next_decision = INF
	var resident := town.residents[0]
	var routine = home.routines[resident]
	routine.chooses_own_activities = false
	town.structure_type = Town.Facilities.HOME
	check(Toys.ITEMS.all(func(item): return item in town.build_options("Furniture")),"homes offer all toys")
	town.structure_type = Town.Facilities.CAFE
	check(Toys.ITEMS.all(func(item): return item in town.build_options("Furniture")),"cafés offer all toys")
	town.structure_type = Town.Facilities.PICNIC
	check(Toys.ITEMS.all(func(item): return item in town.build_options("Facilities")),"outdoor venues offer all toys")

	var access := Editor.cell_at(resident.position)
	var table := access+Vector2i.RIGHT
	while editor.occupied_cells.has(table) or editor.asphalt.has(table) or not home.graph.edge(access,table).is_empty():
		access += Vector2i.DOWN
		table = access+Vector2i.RIGHT
	var support := Vector4i(0,table.x,table.y,1)
	var key := support+Editor.COUNTERTOP_OFFSET
	editor.tool = Toys.SLIME
	editor.aim(editor.center(table))
	check(editor.target == Editor.NONE and editor.status.contains("table or counter"),"slime requires a surface")
	place(editor,Town.Facilities.SIDE_TABLE,table)
	place(editor,Toys.SLIME,table)
	check(editor.pieces.get(key,[""])[0] == Toys.SLIME and home.graph.toy_spots[key].size() > 0,
		"slime attaches to a side table and has a reachable approach")
	var prop := editor.nodes.get(key) as Node3D
	if prop == null:
		quit(1)
		return
	check(is_equal_approx(prop.position.y-editor.nodes[support].position.y,Editor.surface_height(Town.Facilities.SIDE_TABLE)),
		"slime rests on top of its support")
	var reloaded := Editor.new()
	reloaded.path = editor.path
	root.add_child(reloaded)
	check(reloaded.pieces.get(key) == editor.pieces[key],"toys reload in their saved surface slot")
	reloaded.free()

	town.select_index(0)
	town.set_view(Town.View.PLAY)
	routine.relocate(editor.center(access))
	resident.visual.rotation.y = PI/2
	check(town.interaction_label() == Toys.prompt(Toys.SLIME),"Play as offers slime interaction")
	town.interact()
	var toy := prop.get_node("Toy") as Node3D
	var point := root.get_visible_rect().size*.5
	for frame in 350:
		await physics_frame
	check(routine.manual_toy and toy.scale.is_equal_approx(Vector3.ONE)
		and town.interaction_label() == "Done playing","Play as waits for the player instead of replaying the animation")
	check(town.camera.position.distance_to(resident.position) < 1.65 and not resident.head_joint.visible
		and resident.arms[0].is_visible_in_tree() and not town.camera.is_position_behind(toy.global_position),
		"toy play looks down from eye level with paws visible and no head in the way")
	mouse(town,point,true)
	drag_mouse(town,point+Vector2(0,160))
	for frame in 24:
		await physics_frame
	check(toy.scale.y < .82 and absf(resident.visual.position.x) < .20,"dragging down pokes the slime")
	mouse(town,point,false)
	for frame in 60:
		await physics_frame
	check(toy.scale.is_equal_approx(Vector3.ONE) or toy.scale.distance_to(Vector3.ONE) < .015,"letting go lets the slime settle")
	var mix := toy.get_node("MixIns") as Node3D
	for button: Button in town.hud.toy_mix_ins.get_children():
		button.pressed.emit()
	check(mix.get_child_count() == Toys.MIX_INS.size(),"the pot accepts all three mix-ins")
	touch(town,point,true)
	var swipe := InputEventScreenDrag.new()
	swipe.index = 3
	swipe.position = point+Vector2(75,-160)
	town._input(swipe)
	for frame in 32:
		await physics_frame
	check(toy.scale.y > 2.0 and absf(mix.rotation.y) > .12,"touch stretches the slime and stirs the mix-ins")
	touch(town,point,false,true)
	check(routine.toy_pull == Vector2.ZERO,"canceling the touch lets go of the slime")
	town.interact()
	check(not routine.manual_toy and toy.transform == Transform3D.IDENTITY
		and mix.get_child_count() == 3,"Done resets the shape and leaves mix-ins in the pot")
	reloaded = Editor.new()
	reloaded.path = editor.path
	root.add_child(reloaded)
	check(reloaded.pieces.get(key,[]) == [Toys.SLIME,0,Toys.MIX_INS]
		and reloaded.nodes[key].get_node("Toy/MixIns").get_child_count() == 3,"the slime recipe survives reopening the town")
	reloaded.free()
	editor.demolish(key)
	place(editor,Toys.SQUISHIES[0],table)
	prop = editor.nodes[key]
	toy = prop.get_node("Toy")
	town.set_view(Town.View.TOWN)
	var approach: Dictionary = home.graph.toy_spots[key].front()
	var other_approach: Vector2i = approach.at
	for step: Vector2i in Editor.STEPS:
		if home.graph.connected(approach.at,approach.at+step):
			other_approach += step
			break
	routine.relocate(editor.center(other_approach))
	routine.needs.Boredom = 10.0
	town._home_action(Toys.PLAY)
	var squashed := 1.0
	for frame in 650:
		await physics_frame
		squashed = minf(squashed,toy.scale.y)
		if Toys.PLAY not in routine.queue:
			break
	check(squashed < .75 and toy.transform == Transform3D.IDENTITY and routine.needs.Boredom > 50.0,
		"the card sends a resident to squeeze the toy, return it and recover fun")

	town.set_view(Town.View.PLAY)
	routine.relocate(editor.center(access))
	resident.visual.rotation.y = PI/2
	town.interact()
	mouse(town,point,true)
	drag_mouse(town,point+Vector2(0,160))
	for frame in 24:
		await physics_frame
	check(toy.scale.y < .61,"the player can flatten a squishy")
	drag_mouse(town,point-Vector2(0,160))
	for frame in 24:
		await physics_frame
	check(toy.scale.y > 1.52 and toy.global_position.y > prop.global_position.y,
		"the same held squishy stretches upward above the tabletop")
	town.yaw = 0.0
	var side := Vector2i.DOWN
	if not home.graph.connected(access,access+side) or not home.graph.connected(access+side,table+side):
		side = Vector2i.UP
	var turn_key := KEY_S if side.y > 0 else KEY_W
	await walk_tile(turn_key)
	check(routine.manual_toy and not routine.toy_contact and toy.transform == Transform3D.IDENTITY
		and resident.head_joint.visible,"walking away puts the squishy down and restores the walking camera")
	await walk_tile(KEY_D)
	check(routine.manual_toy and routine.toy_contact and routine.slot.at == table+side and not resident.head_joint.visible,
		"walking around the table resumes first-person play from the other side")
	town.set_view(Town.View.TOWN)
	check(not routine.manual_toy and toy.transform == Transform3D.IDENTITY,"leaving Play as releases the squishy")

	editor.demolish(key)
	place(editor,Toys.STUFFIES[0],table)
	town.set_view(Town.View.PLAY)
	routine.relocate(editor.center(access))
	resident.visual.rotation.y = PI/2
	town.interact()
	check(routine.timer > 0.0 and routine.message.begins_with("Cuddling"),"stuffies have a cuddle action")
	toy = editor.nodes[key].get_node("Toy")
	for frame in 30: await physics_frame
	var on_table := toy.global_position
	mouse(town,point,true)
	drag_mouse(town,point+Vector2(0,155))
	for frame in 32: await physics_frame
	var near_paws := true
	for i in 2:
		var paw_side := -1.0 if i == 0 else 1.0
		var held := toy.global_position+Vector3.UP*.13+resident.visual.global_basis.x*paw_side*.072
		near_paws = near_paws and resident.arms[i].to_global(Vector3(paw_side*.105,-.39,.065)).distance_to(held) < .05
	check(near_paws and toy.global_position.distance_to(on_table) > .16 and toy.scale.y < .90,"two paws lift the stuffie and draw it in for a cuddle")
	mouse(town,point,false)
	for frame in 65: await physics_frame
	check(toy.global_position.distance_to(on_table) < .015 and toy.scale.distance_to(Vector3.ONE) < .015,"releasing the stuffie lowers it onto the table and restores its shape")
	editor.demolish(support)
	check(Toys.PLAY not in routine.queue and not editor.pieces.has(key),"removing the table stops play and removes its toy")
	editor.undo()
	check(editor.pieces.get(key,[""])[0] == Toys.STUFFIES[0],"undo restores the stuffie with the table")
	var cafe := editor.structure_template(Vector2i(12,5),Town.Facilities.CAFE)
	var cafe_table := Vector2i(15,7)
	var cafe_toy := Vector4i(0,cafe_table.x,cafe_table.y,Editor.COUNTERTOP_LAYER)
	place(editor,Toys.SQUISHIES[1],cafe_table)
	check(not cafe.is_empty() and home.graph.structure_id(cafe_table) == cafe
		and editor.pieces.get(cafe_toy,[""])[0] == Toys.SQUISHIES[1],"a café dining table accepts a squishy")
	var cafe_spots: Array = home.graph.toy_spots.get(cafe_toy,[])
	var indoor_spots := cafe_spots.filter(func(option): return home.graph.structure_id(option.at) == cafe)
	check(not indoor_spots.is_empty(),"the café has a clear approach to the tabletop")
	if not indoor_spots.is_empty():
		var spot: Dictionary = indoor_spots.front()
		routine.relocate(editor.center(spot.at))
		var toward: Vector2i = spot.face-spot.at
		resident.visual.rotation.y = atan2(toward.x,toward.y)
		check(town.interaction_label() == Toys.prompt(Toys.SQUISHIES[1]),"Play as offers the café’s squishy")
		town.interact()
		check(routine.timer > 0.0 and routine.slot.key == cafe_toy,"the resident uses the squishy in the public venue")
	town.queue_free()
	await process_frame
	for suffix in [".plots",".home",".wardrobe"]:
		DirAccess.remove_absolute(prefix+suffix)
	if failures == 0:
		print("Tabletop toy placement and play passed")
	quit(failures)


func mouse(town: Town, at: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.pressed = pressed
	town._input(event)

func drag_mouse(town: Town, at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	town._input(event)

func touch(town: Town, at: Vector2, pressed: bool, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 3
	event.position = at
	event.pressed = pressed
	event.canceled = canceled
	town._input(event)


func walk_tile(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	for frame in roundi(Editor.STEP/Town.Resident.WALK_SPEED*60.0):
		await physics_frame
	event = InputEventKey.new()
	event.physical_keycode = code
	event.pressed = false
	Input.parse_input_event(event)
	for frame in 3:
		await physics_frame
