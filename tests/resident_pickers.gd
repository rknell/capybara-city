extends SceneTree

const Town = preload("res://scripts/town.gd")

var errors := 0
var picked: Town.Resident

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL ",message)

func touch(at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = down
	root.push_input(event,true)

func run() -> void:
	var town := Town.new()
	var path := "user://resident-picker-%d" % OS.get_process_id()
	town.wardrobe_save_path = path + ".wardrobe"
	town.editor.path = path + ".plots"
	town.home.path = path + ".home"
	root.add_child(town)
	for label: String in ["Fern","Hazel","Mochi","Pebble","Juniper","Maple"]:
		var resident := town._spawn_resident(label,label,"bb8260",Vector2i.ZERO,false,town._custom_spawn())
		town.home.register_resident(resident)
		town.hud.add_resident(resident,town.residents.size()-1)
	var hud := town.hud
	town._open_residents()
	await process_frame
	await process_frame
	check(hud.roster_search.visible and hud.roster_faces[0].texture != null,"Residents shows search and faces in a growing town")
	var pip := town.residents[0]
	check(hud.roster_faces[0].texture == hud.resident_portrait(pip),"the roster shares the cached portrait")
	hud.roster_search.text = "map"
	hud.roster_search.text_changed.emit("map")
	check(hud.names.back().visible and not hud.names[0].visible,"roster search matches names case-insensitively")
	hud.show_residents(false)

	var entries: Array[Dictionary] = []
	for resident in town.residents:
		entries.append(hud.picker_entry(resident))
	hud.open_resident_dialog("Choose a visitor",entries,func(resident: Town.Resident): picked = resident)
	await process_frame
	await process_frame
	var picker := hud.resident_dialog_picker
	check(picker.rows.size() == town.residents.size() and picker.search.visible
		and picker.rows[0].icon == hud.roster_faces[0].texture,"the picker shares roster portraits and exposes every name")
	var start := picker.rows[1].get_global_rect().get_center()
	var delta := Vector2(0,-68)
	touch(start,true)
	var drag := InputEventScreenDrag.new()
	drag.position = start+delta
	drag.relative = delta
	root.push_input(drag,true)
	touch(drag.position,false)
	check(picker.scroll.scroll_vertical > 0 and picked == null and hud.resident_dialog.visible,
		"swiping scrolls instead of choosing a resident")
	await process_frame
	var clipped := picker.rows[0].get_global_rect().get_center()
	check(not picker.scroll.get_global_rect().has_point(clipped) and hud.button_at(clipped) != picker.rows[0],
		"a clipped row cannot receive a tap")
	var search_at := picker.search.get_global_rect().get_center()
	touch(search_at,true)
	touch(search_at,false)
	check(picker.search.has_focus(),"touch focuses picker search")
	picker.search.text = "  MAP  "
	picker.search.text_changed.emit(picker.search.text)
	await process_frame
	await process_frame
	check(not picker.rows[0].visible and picker.rows.back().visible,"search finds a resident from the end of the list")
	picker.search.text = "zzzz"
	picker.search.text_changed.emit(picker.search.text)
	check(picker.empty.text == "No matches.","an empty search has a clear message")
	await process_frame
	await process_frame
	var clear_at := Vector2(picker.search.get_global_rect().end.x-15,picker.search.get_global_rect().get_center().y)
	touch(clear_at,true)
	touch(clear_at,false)
	check(picker.search.text.is_empty() and picker.rows[0].visible,"touch can clear the search")
	picker.search.text = "map"
	picker.search.text_changed.emit(picker.search.text)
	await process_frame
	await process_frame
	var at: Vector2 = picker.rows.back().get_global_rect().get_center()
	touch(at,true)
	touch(at,false)
	check(picked == town.residents.back() and not hud.resident_dialog.visible,"tapping the filtered row chooses that resident")
	pip.set_coat_color("e7d2a9")
	check(hud.roster_faces[0].texture != hud.resident_portrait(pip),"changing fur invalidates the cached portrait")
	await check_staff_order(town,pip)
	for suffix in [".wardrobe",".plots",".home"]:
		DirAccess.remove_absolute(path+suffix)
	print("Resident picker failures: ",errors)
	quit(int(errors != 0))

func check_staff_order(town: Town, pip: Town.Resident) -> void:
	var editor := town.editor
	var home := town.home
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(1,8)))
	editor.extend_road(editor.center(Vector2i(24,8)))
	editor.commit()
	editor.home_template(Vector2i(1,1))
	home.move_in(pip)
	editor.home_template(Vector2i(7,1))
	var maple := town.residents.back() as Town.Resident
	home.move_in(maple)
	var cafe := editor.structure_template(Vector2i(15,1),Town.Facilities.CAFE)
	var bakery := editor.structure_template(Vector2i(15,11),Town.Facilities.BAKERY)
	check(home.assign_facility(cafe,pip,true),"seed an existing job to compare with ready residents")
	town.select_index(1)
	check(town._edit_structure(bakery),"open the unstaffed bakery in Build mode")
	var hud := town.hud
	var picker := hud.facility_picker
	await process_frame
	await process_frame
	check(picker.is_visible_in_tree() and picker.caption.text == "Choose baker"
		and not hud.facility_staff.toggle.visible and not hud.facility_visit.visible
		and not hud.facility_change_visitor.visible and "Visitors today" not in hud.facility_status.text,
		"an unstaffed bakery opens directly to baker selection")
	check(hud.facility_panel.get_global_rect().end.y <= hud.build_panel.get_global_rect().position.y,
		"the bakery picker fits above Build controls")
	check(picker.entries.size() == town.residents.size(),"staff picker includes the whole roster")
	if picker.entries.size() < 3:
		return
	check(picker.entries[0].target == maple and picker.entries[0].section == "Ready to assign"
		and picker.entries[1].target == pip and picker.entries[1].section == "Currently assigned",
		"an eligible unassigned resident from the end of the town roster is first")
	check(picker.entries[2].section == "Unavailable" and picker.rows[2].disabled,
		"a bedless resident is listed with their blocker")
	var child := town.residents[2]
	var child_index := picker.entries.find_custom(func(entry): return entry.target == child)
	check(child_index >= 0 and picker.rows[child_index].disabled and picker.entries[child_index].detail == "Children can't work here",
		"children appear in the staff picker with an explanation")
	picker.rows[0].pressed.emit()
	check(home.facility_worker(bakery) == maple and not hud.resident_dialog.visible,
		"a ready resident can fill an empty slot in one click")
	check(not picker.is_visible_in_tree() and hud.facility_staff.toggle.visible
		and hud.facility_visit.visible and hud.facility_visit.text == "Pick up a baguette"
		and hud.facility_change_visitor.visible and "Visitors today" in hud.facility_status.text,
		"the first assignment closes the picker and reveals bakery actions")
	hud.facility_staff.toggle.pressed.emit()
	hud.facility_unassign.pressed.emit()
	hud.resident_confirm.pressed.emit()
	check(home.facility_worker(bakery) == null and picker.is_visible_in_tree()
		and not hud.facility_visit.visible and not hud.facility_change_visitor.visible,
		"removing the last baker returns to assignment")
