extends SceneTree

const Town = preload("res://scripts/town.gd")
const Resident = preload("res://scripts/resident.gd")

var checks := 0
var failures := 0
var town: Town

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	town = load("res://scenes/town.tscn").instantiate()
	var wardrobe_path := "user://wardrobe-smoke-%d.cfg" % OS.get_process_id()
	town.wardrobe_save_path = wardrobe_path
	town.editor.path = wardrobe_path + ".plots"
	town.home.path = wardrobe_path + ".home"
	root.add_child(town)
	await process_frame
	await physics_frame
	await process_frame
	_check(town.residents.size() == 3 and town.camera.projection == Camera3D.PROJECTION_ORTHOGONAL, "Starter street opens in Town view")
	var orbit_start := root.get_visible_rect().get_center()
	var initial_camera := town.camera.position
	var initial_focus := town.town_focus
	var orbit_drag := InputEventMouseMotion.new()
	orbit_drag.position = orbit_start + Vector2(30, 20)
	orbit_drag.relative = Vector2(30, 20)
	orbit_drag.button_mask = MOUSE_BUTTON_MASK_MIDDLE
	_mouse(orbit_start, MOUSE_BUTTON_MIDDLE, true)
	root.push_input(orbit_drag, true)
	_mouse(orbit_drag.position, MOUSE_BUTTON_MIDDLE, false)
	await process_frame
	await process_frame
	var rotated_camera := town.camera.position
	_check(not is_equal_approx(rotated_camera.y, initial_camera.y)
		and not is_equal_approx(atan2(rotated_camera.x, rotated_camera.z), atan2(initial_camera.x, initial_camera.z))
		and town.town_focus == initial_focus and town.mouse_button == MOUSE_BUTTON_NONE,
		"Middle-drag orbits and tilts the Town camera around its focus, then releases")

	var pip := town.residents[0]
	_check(_mounts_fit(pip) and _mounts_fit(town.residents[1]), "Each head, forepaw and hind leg has its own doll mount")
	_check(_continuous_shell(pip) and _continuous_shell(town.residents[1]) and _continuous_shell(town.residents[2]),
		"The starting garment shells have continuous surfaces around the torso")
	var pip_screen := town.camera.unproject_position(pip.position + Vector3.UP * 0.93)
	_mouse(pip_screen, MOUSE_BUTTON_LEFT, true)
	_mouse(pip_screen, MOUSE_BUTTON_LEFT, false)
	_check(town.selected == pip, "Mouse click picks a 3D resident")

	var previous_zoom := town.zoom
	_mouse(Vector2(520, 260), MOUSE_BUTTON_WHEEL_UP, true)
	_check(town.zoom < previous_zoom, "Mouse wheel zooms")

	var zoom_before_trackpad_checks := town.zoom
	var magnify := InputEventMagnifyGesture.new()
	magnify.position = orbit_start
	magnify.factor = 1.2
	previous_zoom = town.zoom
	root.push_input(magnify,true)
	_check(is_equal_approx(town.zoom,previous_zoom / 1.2), "Trackpad pinch zooms in")
	var pan := InputEventPanGesture.new()
	pan.position = orbit_start
	pan.delta = Vector2(0,1)
	previous_zoom = town.zoom
	root.push_input(pan,true)
	_check(town.zoom > previous_zoom, "Vertical trackpad scrolling zooms out")
	previous_zoom = town.zoom
	pan.delta = Vector2(2,1)
	root.push_input(pan,true)
	_check(town.zoom == previous_zoom, "Horizontal trackpad scrolling leaves zoom alone")

	var camera_button := town.hud.camera_button
	_tap(camera_button.get_global_rect().get_center())
	await process_frame
	_check(town.hud.camera_menu.visible and camera_button.button_pressed and camera_button.icon != null
		and camera_button.text.is_empty() and not town.hud.edit_buttons["Pan"].is_visible_in_tree(),
		"The Town header camera icon opens camera controls")
	var zoom_in := town.hud.camera_menu.get_child(0).get_child(0) as Button
	var zoom_out := town.hud.camera_menu.get_child(0).get_child(1) as Button
	magnify.position = zoom_in.get_global_rect().get_center()
	root.push_input(magnify,true)
	_check(town.zoom == previous_zoom, "Trackpad zoom leaves UI panels alone")
	_tap(zoom_in.get_global_rect().get_center())
	_check(town.zoom < previous_zoom, "Touch activates Zoom in from the Camera menu")
	var zoom_out_at := zoom_out.get_global_rect().get_center()
	_mouse(zoom_out_at,MOUSE_BUTTON_LEFT,true)
	_mouse(zoom_out_at,MOUSE_BUTTON_LEFT,false)
	_check(is_equal_approx(town.zoom,previous_zoom), "Mouse activates Zoom out from the Camera menu")
	var escape := InputEventKey.new()
	escape.physical_keycode = KEY_ESCAPE
	escape.pressed = true
	root.push_input(escape,true)
	_check(not town.hud.camera_menu.visible and not camera_button.button_pressed, "Escape closes the Camera menu")
	town.zoom = zoom_before_trackpad_checks

	_touch(0, Vector2(470, 265), true)
	_touch(1, Vector2(600, 265), true)
	previous_zoom = town.zoom
	_drag(1, Vector2(655, 265), Vector2(55, 0))
	_check(town.zoom < previous_zoom and town.town_focus.length() > 0.01, "Two-finger gesture pans and zooms")
	_touch(1, Vector2(655, 265), false)
	_touch(0, Vector2(470, 265), false)
	_check(town.selected == pip and town.touches.is_empty(), "Pinch ends without selecting or leaving a held touch")

	var clover := town.residents[1]
	_check(not town.hud.residents_window.visible and not town.hud.names[1].is_visible_in_tree(), "The toolbar keeps the resident list closed")
	_tap(town.hud.residents_button.get_global_rect().get_center())
	await process_frame
	await process_frame
	_tap(town.hud.names[1].get_global_rect().get_center())
	_check(town.selected == clover and town.hud.card.visible and town.hud.residents_window.visible, "Selecting a resident shows their detail beside the list")
	_check(town.hud.need_bars.size() == town.home.routines[town.residents[0]].needs.size()+1 and town.hud.need_bars.values().all(func(bar): return not bar.show_percentage), "Needs and happiness show bars without percentages")
	await process_frame
	_tap(town.hud.close_stats.get_global_rect().get_center())
	_check(not town.hud.card.visible and town.hud.residents_window.visible, "The stats X closes the detail inside Residents")
	_tap(town.hud.names[1].get_global_rect().get_center())
	_check(town.hud.card.visible, "Selecting the same capybara reopens stats")
	await process_frame
	_tap(town.hud.follow.get_global_rect().get_center())
	_check(town.view == Town.View.FOLLOW and town.camera.unproject_position(clover.position + Vector3.UP * 0.45).distance_to(root.get_visible_rect().get_center()) < 1.0, "Follow centers the selected resident")
	_tap(town.hud.play.get_global_rect().get_center())
	_check(town.view == Town.View.PLAY and town.camera.projection == Camera3D.PROJECTION_PERSPECTIVE, "Touch Play as opens the third-person camera")
	await physics_frame
	await process_frame
	var close_at := town.hud.close_stats.get_global_rect().get_center()
	_mouse(close_at,MOUSE_BUTTON_LEFT,true)
	_mouse(close_at,MOUSE_BUTTON_LEFT,false)
	_check(not town.hud.card.visible and town.hud.restore_stats.visible and town.view == Town.View.PLAY, "Mouse closes stats without leaving Play")
	await process_frame
	_tap(town.hud.restore_stats.get_child(0).get_global_rect().get_center())
	_check(town.hud.card.visible and town.view == Town.View.PLAY, "Show stats restores the camera controls")
	town.editor.tool = "Bench"
	town.editor.aim(town.editor.center(Vector2i(-3,11)))
	town.editor.commit()
	clover.position = town.editor.center(Vector2i(-2,12))
	await physics_frame
	await process_frame
	await process_frame
	_check(town.interaction_label() == "Sit on bench", "Nearby bench is available")
	_tap(town.hud.action.get_global_rect().get_center())
	_check(clover.sitting and town.interaction_label() == "Stand up", "Touch action sits on the bench")
	await physics_frame
	await process_frame
	_tap(town.hud.action.get_global_rect().get_center())
	_check(not clover.sitting, "Touch action stands up")
	var bench_key := Vector4i(0,-3,11,1)
	_check(town.home.amenity_uses.get(town.home.amenity_id(bench_key),0) == 1, "Sitting and standing record one bench use")

	var start := clover.position
	var origin := Vector2(320, 470)
	_touch(0, origin, true)
	_drag(0, origin + Vector2(0, -50), Vector2(0, -50))
	var look_at := Vector2(875, 285)
	var previous_yaw := town.yaw
	_touch(1, look_at, true)
	_drag(1, look_at + Vector2(32, 0), Vector2(32, 0))
	_check(town.yaw != previous_yaw and town.stick.length() > 0.5, "Touch look works while holding movement")
	for frame in range(18):
		await physics_frame
	_touch(1, look_at, false, true)
	_touch(0, origin, false, true)
	_check(clover.position.distance_to(start) > 0.30 and town.stick == Vector2.ZERO, "Thumb stick moves and canceled touch stops movement")

	start = clover.position
	_key(KEY_D, true)
	for frame in range(14):
		await physics_frame
	_key(KEY_D, false)
	_check(clover.position.distance_to(start) > 0.30, "Physical keyboard walking moves the resident")

	var before_obstacle := clover.position
	var obstacle_start := town.editor.center(Vector2i(4,12))
	town.editor.tool = "Stepping stones"
	town.editor.aim(town.editor.center(Vector2i(5,12)))
	town.editor.commit()
	clover.position = obstacle_start
	town.yaw = 0.0
	await physics_frame
	town.stick = Vector2.RIGHT
	var grounded := true
	for frame in range(32):
		await physics_frame
		grounded = grounded and is_equal_approx(clover.position.y,obstacle_start.y)
	town.stick = Vector2.ZERO
	_check(grounded and clover.position.x > obstacle_start.x + .05
		and clover.position.x < obstacle_start.x + .4, "Walking into stepping stones stops Clover at ground level")
	town.editor.undo()
	clover.position = before_obstacle

	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	await process_frame
	await process_frame
	_check(town.camera.projection == Camera3D.PROJECTION_ORTHOGONAL, "Town mode restores overhead view")
	var moved_bench := Vector4i(0,-3,13,1)
	var bench_id := town.home.amenity_id(bench_key)
	town.editor.grab(bench_key)
	town.editor.aim(town.editor.center(Vector2i(moved_bench.y,moved_bench.z)))
	town.editor.commit()
	_check(town.home.amenity_id(moved_bench) == bench_id, "A moved bench keeps its usage history")
	town.editor.undo()
	var bench_focus := town.editor.center(Vector2i(bench_key.y,bench_key.z))+Vector3(.4,.40,0)
	town.camera.look_at_from_position(bench_focus+Vector3(2,5,2),bench_focus)
	var bench_pointer := town.camera.unproject_position(bench_focus)
	_mouse(bench_pointer,MOUSE_BUTTON_LEFT,true)
	_mouse(bench_pointer,MOUSE_BUTTON_LEFT,false)
	_check(town.hud.amenity_panel.visible and town.hud.amenity_title.text == "Bench"
		and town.hud.amenity_status.text == "Times used · 1", "Clicking the bench shows its use count after Undo")
	town._close_furniture()
	town._update_camera()
	var bean := town.residents[2]
	_check(bean.is_child and bean.clothes == 5 and bean.extra == 4 and bean.visual.scale.x < pip.visual.scale.x, "Bean starts smaller and wears both pumpkin pieces")
	_tap(town.hud.residents_button.get_global_rect().get_center())
	await process_frame
	await process_frame
	_tap(town.hud.names[2].get_global_rect().get_center())
	await process_frame
	_tap(town.hud.dress.get_global_rect().get_center())
	await process_frame
	_check(town.hud.creator.visible and town.view == Town.View.DRESS, "Dress opens the shared appearance editor")
	var clothes_cards: Array = town.hud.creator_cards["Clothes"]
	var extra_cards: Array = town.hud.creator_cards["Extras"]
	var expression_cards: Array = town.hud.creator_cards["Expression"]
	var clothes_category: Button = town.hud.creator_categories["Clothes"]
	var extras_category: Button = town.hud.creator_categories["Extras"]
	var expression_category: Button = town.hud.creator_categories["Expression"]
	var preview := town.hud.creator_model
	await _wait_for_card(clothes_cards[3])
	_check(clothes_category.button_pressed and clothes_cards[5].button_pressed
		and clothes_cards.slice(0,4).all(func(card): return card.is_visible_in_tree() and card.icon != null)
		and not extra_cards[0].is_visible_in_tree(), "Dress opens with preview cards and highlights the equipped clothes")
	_tap(clothes_cards[3].get_global_rect().get_center())
	_check(preview.clothes == 3 and preview.extra == 4 and bean.clothes == 5,
		"A clothing swap previews the outfit and preserves the extra")
	_tap(extras_category.get_global_rect().get_center())
	await process_frame
	await process_frame
	await _wait_for_card(extra_cards[5])
	_check(extras_category.button_pressed and extra_cards[4].button_pressed and extra_cards[5].icon != null
		and not clothes_cards[3].is_visible_in_tree(), "Extras replace the clothes cards and highlight the equipped item")
	_tap(extra_cards[5].get_global_rect().get_center())
	_check(preview.accessory_mesh.get_parent() == preview.head_space and preview.clothes == 3,
		"The folded towel follows the head independently of clothing")
	_tap(extra_cards[0].get_global_rect().get_center())
	_tap(expression_category.get_global_rect().get_center())
	await process_frame
	for card: Button in expression_cards:
		await _wait_for_card(card)
	_check(expression_cards.all(func(card): return card.is_visible_in_tree() and card.icon != null),
		"Expression shows all face previews")
	await _wait_for_card(expression_cards[1])
	_tap(expression_cards[1].get_global_rect().get_center())
	_check(preview.extra == 0 and preview.clothes == 3 and _expression_matches(preview,"Happy"),
		"Removing an extra and changing expression update independently")
	var extra_choices := Resident.extra_choices()
	var saved_extra := extra_choices.find("Orange")
	_tap(extras_category.get_global_rect().get_center())
	await process_frame
	await process_frame
	for card: Button in extra_cards:
		var index: int = card.get_meta("choice_index")
		if index == 0:
			continue
		town.hud.creator_scroll.ensure_control_visible(card)
		await process_frame
		await _wait_for_card(card)
		var label: String = extra_choices[index]
		var mount := preview.body if label in ["Garden scarf","Duck stethoscope"] else preview.head_space
		_tap(card.get_global_rect().get_center())
		_check(card.icon != null and card.button_pressed and preview.extra == index and preview.clothes == 3
			and preview.accessory_mesh.get_parent() == mount and preview.accessory_mesh.get_child_count() > 0,
			"%s has a wardrobe preview and equips on the correct mount" % label)
	var orange: Button = extra_cards.filter(func(card): return card.get_meta("choice_index") == saved_extra)[0]
	town.hud.creator_scroll.ensure_control_visible(orange)
	await process_frame
	_tap(orange.get_global_rect().get_center())
	_check(preview.accessory_mesh.has_node("Fruit") and _expression_matches(preview,"Happy")
		and not pip.accessory_mesh.has_node("Fruit"), "An orange preview preserves the expression and leaves other residents alone")
	_tap(town.hud.creator_categories["Fur"].get_global_rect().get_center())
	await process_frame
	town.hud.creator_sliders["Hue"].value = .42
	var saved_coat := preview.coat_color
	_tap(town.hud.creator_categories["Body"].get_global_rect().get_center())
	await process_frame
	town.hud.creator_sliders["Width"].value = 1.15
	var saved_shape := preview.body_shape
	_check(saved_coat != bean.coat_color and not saved_shape.is_equal_approx(bean.body_shape) and pip.coat_color == Resident.COATS["Honey"],
		"Dress previews custom fur and proportions on the selected resident")
	_tap(expression_category.get_global_rect().get_center())
	await process_frame
	for label in ["Surprised","Angry","Annoyed","Sleepy","Sad","Winking","Worried","Laughing","Proud"]:
		var choice: Button = expression_cards[Resident.EXPRESSIONS.find(label)]
		await _wait_for_card(choice)
		_tap(choice.get_global_rect().get_center())
		_check(choice.icon != null and choice.button_pressed and preview.clothes == 3 and preview.extra == saved_extra
			and preview.faces[preview.expression].get_child_count() > 0 and _expression_matches(preview,label),
			label + " changes the face and preserves the outfit")
	var saved_expression := preview.expression
	var camera := town.hud.creator_view.get_camera_3d()
	var previous_position := camera.position
	var preview_at := town.hud.creator_preview.get_global_rect().get_center()
	_touch(0,preview_at,true)
	_drag(0,preview_at+Vector2(80,35),Vector2(80,35))
	_touch(0,preview_at+Vector2(80,35),false)
	_check(not is_equal_approx(camera.position.x,previous_position.x) and not is_equal_approx(camera.position.y,previous_position.y),
		"Dragging the preview by touch changes both viewing angles")
	previous_position = camera.position
	_mouse(preview_at,MOUSE_BUTTON_LEFT,true)
	var motion := InputEventMouseMotion.new()
	motion.position = preview_at + Vector2(-70,30)
	motion.relative = Vector2(-70,30)
	root.push_input(motion,true)
	_mouse(motion.position,MOUSE_BUTTON_LEFT,false)
	_check(not camera.position.is_equal_approx(previous_position) and not town.hud.creator_preview_mouse,
		"Mouse dragging rotates the preview and releasing ends the gesture")
	_tap(town.hud.done.get_global_rect().get_center())
	_check(town.view == Town.View.TOWN and not town.hud.creator.visible and bean.coat_color == saved_coat
		and bean.body_shape.is_equal_approx(saved_shape), "Save changes applies the look and returns to the prior view")
	town.free()
	town = load("res://scenes/town.tscn").instantiate()
	town.wardrobe_save_path = wardrobe_path
	town.editor.path = wardrobe_path + ".plots"
	town.home.path = wardrobe_path + ".home"
	root.add_child(town)
	bean = town.residents[2]
	pip = town.residents[0]
	clover = town.residents[1]
	_check(bean.clothes == 3 and bean.extra == saved_extra and bean.expression == saved_expression and bean.coat_color == saved_coat
		and bean.body_shape.is_equal_approx(saved_shape),
		"Bean’s coat, outfit and expression survive reopening the town")
	_check(pip.clothes == 3 and pip.extra == 2 and pip.expression == 0 and clover.clothes == 4 and clover.extra == 3,
		"The other residents retain their own outfits and supported extras")
	_check(bean.accessory_mesh.has_node("Fruit") and _expression_matches(bean, "Proud")
		and not pip.accessory_mesh.has_node("Fruit") and _expression_matches(pip, "Calm"),
		"Reload restores each resident’s orange and expression")
	DirAccess.remove_absolute(wardrobe_path)
	print("Starter street smoke: %d failures (%d checks)" % [failures, checks])
	quit(1 if failures else 0)

func _mounts_fit(doll: Resident) -> bool:
	var head_parts := ["Head", "EarL", "EarR"]
	if not doll.head_joint.is_ancestor_of(doll.head_space) or doll.arms.size() != 2 or doll.legs.size() != 2:
		return false
	for part: String in head_parts:
		if not doll.head_space.find_child(part,true,false) is MeshInstance3D:
			return false
	for i in 2:
		var side := "R" if i == 0 else "L"
		var arm := doll.arms[i].find_child("Forepaw" + side, true, false)
		var leg := doll.legs[i].find_child("Haunch" + side, true, false)
		if not arm is MeshInstance3D or not leg is MeshInstance3D or doll.arms[i] == doll.legs[i]:
			return false
	return true

# A missed surface sample collapses one point into the body's center. This
# stretches an otherwise small tailoring triangle across the width of the doll.
func _continuous_shell(doll: Resident) -> bool:
	var shell := doll.clothing_mesh.get_child(0) as MeshInstance3D
	if shell == null:
		return false
	var arrays := shell.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for start in range(0, indices.size(), 3):
		for side in 3:
			var a := points[indices[start + side]]
			var b := points[indices[start + (side + 1) % 3]]
			if not a.is_finite() or a.distance_to(b) > 0.14:
				return false
	return not indices.is_empty()

func _expression_matches(doll: Resident, pose: String) -> bool:
	for face in doll.faces:
		if face.visible != (face.name == pose):
			return false
	return doll.faces[doll.expression].name == pose and doll.eyes[0].visible == (pose == "Surprised")

func _check(condition: bool, detail: String) -> void:
	checks += 1
	if condition:
		print("PASS ", detail)
	else:
		failures += 1
		printerr("FAIL ", detail)

func _mouse(at: Vector2, button: MouseButton, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.button_index = button
	event.pressed = pressed
	root.push_input(event, true)

func _tap(at: Vector2) -> void:
	_touch(0, at, true)
	_touch(0, at, false)

func _touch(index: int, at: Vector2, pressed: bool, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = pressed
	event.canceled = canceled
	root.push_input(event, true)

func _drag(index: int, at: Vector2, relative: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = at
	event.relative = relative
	root.push_input(event, true)

func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)

func _wait_for_card(card: Button) -> void:
	town.hud.creator_scroll.ensure_control_visible(card)
	await process_frame
	for frame in 120:
		if card.icon != null:
			return
		await process_frame
