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
	var local_head := FileAccess.file_exists("res://builds/" + Resident.PrintHead.LOCAL_HEAD)
	var expect_stl := local_head and not OS.get_cmdline_user_args().has("--original-sculpt")
	_check(pip.uses_stl == expect_stl, "The installed character or requested fallback is active")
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
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	await process_frame
	await process_frame
	_check(town.camera.projection == Camera3D.PROJECTION_ORTHOGONAL, "Town mode restores overhead view")
	var bean := town.residents[2]
	_check(bean.is_child and bean.clothes == 5 and bean.extra == 4 and bean.visual.scale.x < pip.visual.scale.x, "Bean starts smaller and wears both pumpkin pieces")
	_tap(town.hud.residents_button.get_global_rect().get_center())
	await process_frame
	await process_frame
	_tap(town.hud.names[2].get_global_rect().get_center())
	await process_frame
	_tap(town.hud.dress.get_global_rect().get_center())
	await process_frame
	_check(town.hud.wardrobe.visible and town.view == Town.View.DRESS, "Dress opens a close-up and wardrobe")
	var clothes_cards: Array = town.hud.wardrobe_cards["Clothes"]
	var extra_cards: Array = town.hud.wardrobe_cards["Extras"]
	var expression_cards: Array = town.hud.wardrobe_cards["Expression"]
	var clothes_category: Button = town.hud.wardrobe_categories["Clothes"]
	var extras_category: Button = town.hud.wardrobe_categories["Extras"]
	var expression_category: Button = town.hud.wardrobe_categories["Expression"]
	_check(clothes_category.button_pressed and clothes_cards[5].button_pressed
		and clothes_cards.slice(0,town.hud.PALETTE_SIZE).all(func(card): return card.is_visible_in_tree() and card.icon != null)
		and not extra_cards[0].is_visible_in_tree(), "Dress opens with preview cards and highlights the equipped clothes")
	_check(clothes_category.get_global_rect().end.x < clothes_cards[0].get_global_rect().position.x
		and town.hud.wardrobe.get_global_rect().get_center().y > root.get_visible_rect().get_center().y,
		"Category controls sit to the left of the bottom preview tray")
	var original_costume := bean.clothing_mesh
	_tap(clothes_cards[3].get_global_rect().get_center())
	_check(bean.clothes == 3 and bean.extra == 4 and bean.clothing_mesh != original_costume and not original_costume.is_inside_tree(), "A clothing swap changes the 3D outfit and preserves the extra")
	_tap(extras_category.get_global_rect().get_center())
	await process_frame
	_check(extras_category.button_pressed and extra_cards[4].button_pressed and extra_cards[5].icon != null
		and not clothes_cards[3].is_visible_in_tree(), "Extras replace the clothes cards and highlight the equipped item")
	_tap(extra_cards[5].get_global_rect().get_center())
	_check(bean.accessory_mesh.get_parent() == bean.head_space and bean.clothes == 3,
		"The folded towel follows the head independently of clothing")
	_tap(extra_cards[0].get_global_rect().get_center())
	_tap(expression_category.get_global_rect().get_center())
	await process_frame
	_check(expression_cards.slice(0, 6).all(func(card): return card.is_visible_in_tree() and card.icon != null)
		and not expression_cards[6].is_visible_in_tree(), "Expression opens the first page of face previews")
	_tap(expression_cards[1].get_global_rect().get_center())
	_check(bean.extra == 0 and bean.clothes == 3 and bean.expression == 1 and bean.faces[1].visible and not bean.eyes[0].visible, "Removing an extra and changing expression update independently")
	var saved_extra := bean.extra
	var extra_choices := Resident.extra_choices()
	var fruit_slot := extra_choices.find("Orange")
	if bean.uses_stl:
		_check(fruit_slot >= 0 and fruit_slot < extra_cards.size(), "The local orange has a wardrobe control")
		if fruit_slot >= 0 and fruit_slot < extra_cards.size():
			_tap(extras_category.get_global_rect().get_center())
			await process_frame
			_tap(town.hud.wardrobe_arrows[1].get_global_rect().get_center())
			await process_frame
			_check(extra_cards[fruit_slot].is_visible_in_tree() and extra_cards[fruit_slot].icon != null
				and not extra_cards[0].is_visible_in_tree(), "More items opens the second page with the orange preview")
			_tap(extra_cards[fruit_slot].get_global_rect().get_center())
			_check(bean.head_space.get_node("Fruit").is_visible_in_tree() and _muzzle_matches(bean, "Happy")
				and bean.clothes == 3, "The orange mounts on the head alongside the happy muzzle and coat")
			_tap(expression_category.get_global_rect().get_center())
			await process_frame
			_tap(expression_cards[2].get_global_rect().get_center())
			_check(_muzzle_matches(bean, "Surprised") and _muzzle_matches(pip, "Calm")
				and not pip.head_space.get_node("Fruit").visible, "Changing Bean’s mouth and orange leaves Pip’s model neutral")
			_tap(extras_category.get_global_rect().get_center())
			await process_frame
			_check(extra_cards[fruit_slot].button_pressed and extra_cards[fruit_slot].is_visible_in_tree(),
				"Returning to Extras shows the page with the equipped item")
			_tap(town.hud.wardrobe_arrows[0].get_global_rect().get_center())
			await process_frame
			_tap(extra_cards[5].get_global_rect().get_center())
			_check(not bean.head_space.get_node("Fruit").visible and _muzzle_matches(bean, "Surprised"),
				"Replacing the orange hides its sculpt and keeps the expression")
			_tap(town.hud.wardrobe_arrows[1].get_global_rect().get_center())
			await process_frame
			_tap(extra_cards[fruit_slot].get_global_rect().get_center())
			saved_extra = fruit_slot
	else:
		_check(fruit_slot == -1,"The fallback wardrobe omits the local-only orange")
	var expected_extras: Array[int] = []
	for index in range(1,extra_choices.size()):
		if index != fruit_slot and index != Resident.SANTA_HAT and not extra_choices[index].is_empty():
			expected_extras.append(index)
	_tap(extras_category.get_global_rect().get_center())
	await process_frame
	for _page in town.hud.wardrobe_page:
		_tap(town.hud.wardrobe_arrows[0].get_global_rect().get_center())
		await process_frame
	var tested_extras: Array[int] = []
	for _page in ceili(float(extra_cards.size()) / town.hud.PALETTE_SIZE):
		for card: Button in extra_cards:
			var index: int = card.get_meta("choice_index")
			if index not in expected_extras or not card.is_visible_in_tree():
				continue
			var label: String = extra_choices[index]
			var mount := bean.body if label in ["Garden scarf","Duck stethoscope"] else bean.head_space
			_tap(card.get_global_rect().get_center())
			_check(card.icon != null and card.button_pressed and bean.extra == index and bean.clothes == 3
				and bean.accessory_mesh.get_parent() == mount and bean.accessory_mesh.get_child_count() > 0,
				"%s has a wardrobe preview and equips on the correct mount" % label)
			tested_extras.append(index)
		if town.hud.wardrobe_arrows[1].disabled:
			break
		_tap(town.hud.wardrobe_arrows[1].get_global_rect().get_center())
		await process_frame
	_check(tested_extras == expected_extras,"All standard wearable accessories appear across the Extras pages")
	town._wear_selected(true, saved_extra)
	var expression_before_coat := bean.expression
	_tap(town.hud.wardrobe_categories["Coat"].get_global_rect().get_center())
	await process_frame
	_tap(town.hud.wardrobe_cards["Coat"][4].get_global_rect().get_center())
	_check(bean.coat_color == Resident.COATS["Cocoa"] and bean.extra == saved_extra and bean.expression == expression_before_coat
		and pip.coat_color == Resident.COATS["Honey"], "Coat changes only the selected starter resident's fur")
	_tap(expression_category.get_global_rect().get_center())
	await process_frame
	for label in ["Angry", "Annoyed", "Sleepy", "Sad"]:
		var index := Resident.EXPRESSIONS.find(label)
		var choice: Button = expression_cards[index]
		if label == "Sad":
			_tap(town.hud.wardrobe_arrows[1].get_global_rect().get_center())
			await process_frame
			_check(not expression_cards[0].is_visible_in_tree(), "More items opens the second Expression page")
		_check(choice.is_visible_in_tree() and choice.icon != null, label + " has a face preview")
		_tap(choice.get_global_rect().get_center())
		_check(bean.expression == index and bean.faces[index].visible and bean.faces[index].get_child_count() > 0
			and choice.button_pressed and bean.clothes == 3 and bean.extra == saved_extra
			and (not bean.uses_stl or _muzzle_matches(bean, label)),
			label + " changes the face and preserves the outfit")
	var saved_expression := bean.expression
	var previous_angle := town.dress_angle
	_tap(town.hud.turn.get_global_rect().get_center())
	_check(town.dress_angle != previous_angle, "Turn around changes the preview angle")
	_tap(town.hud.done.get_global_rect().get_center())
	_check(town.view == Town.View.TOWN and not town.hud.wardrobe.visible, "Done returns to the prior view")
	if not bean.uses_stl:
		# Simulate a save from an installation with the optional orange.
		var saved := ConfigFile.new()
		var loaded := saved.load(wardrobe_path) == OK
		if loaded:
			saved.set_value(pip.resident_name, "extra", Resident.EXTRAS.size())
		_check(loaded and saved.save(wardrobe_path) == OK, "A saved local-only orange is present in the fallback fixture")
	town.free()
	town = load("res://scenes/town.tscn").instantiate()
	town.wardrobe_save_path = wardrobe_path
	town.editor.path = wardrobe_path + ".plots"
	town.home.path = wardrobe_path + ".home"
	root.add_child(town)
	bean = town.residents[2]
	pip = town.residents[0]
	clover = town.residents[1]
	_check(bean.clothes == 3 and bean.extra == saved_extra and bean.expression == saved_expression and bean.coat_color == Resident.COATS["Cocoa"],
		"Bean’s coat, outfit and expression survive reopening the town")
	_check(pip.clothes == 3 and pip.extra == 2 and pip.expression == 0 and clover.clothes == 4 and clover.extra == 3,
		"The other residents retain their own outfits and supported extras")
	if bean.uses_stl:
		_check(bean.head_space.get_node("Fruit").visible and _muzzle_matches(bean, "Sad")
			and not pip.head_space.get_node("Fruit").visible and _muzzle_matches(pip, "Calm"),
			"Reload restores each resident’s orange visibility and mouth shape")
	DirAccess.remove_absolute(wardrobe_path)
	print("Starter street smoke: %d failures (%d checks)" % [failures, checks])
	quit(1 if failures else 0)

func _mounts_fit(doll: Resident) -> bool:
	var head_parts := ["Skull", "Muzzle", "EyesL", "EyesR", "EarL", "EarR", "Fruit"] if doll.uses_stl else ["Head", "EarL", "EarR"]
	if not doll.head_joint.is_ancestor_of(doll.head_space) or doll.arms.size() != 2 or doll.legs.size() != 2:
		return false
	for part: String in head_parts:
		if not doll.head_space.get_node_or_null(part) is MeshInstance3D:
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

func _muzzle_matches(doll: Resident, pose: String) -> bool:
	var muzzle := doll.head_space.get_node_or_null("Muzzle") as MeshInstance3D
	if muzzle == null:
		return false
	if pose != "Calm" and muzzle.find_blend_shape_by_name(pose) < 0:
		return false
	for index in muzzle.get_blend_shape_count():
		var name: StringName = muzzle.mesh.get_blend_shape_name(index)
		if not is_equal_approx(muzzle.get_blend_shape_value(index), 1.0 if pose == name else 0.0):
			return false
	return true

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
