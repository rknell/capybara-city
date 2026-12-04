extends SceneTree

const Town = preload("res://scripts/town.gd")
const Facilities = Town.Facilities
var failures := 0
var path := "user://bunk-test-%d" % OS.get_process_id()

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func open_town() -> Town:
	var town := Town.new()
	town.editor.path = path + ".plots"
	town.home.path = path + ".home"
	town.wardrobe_save_path = path + ".wardrobe"
	root.add_child(town)
	return town

func run() -> void:
	var town := open_town()
	var editor := town.editor
	var home := town.home
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(1,8)))
	editor.extend_road(editor.center(Vector2i(13,8)))
	editor.commit()
	editor.home_template(Vector2i(1,1))
	var lower: String = home.free_beds()[0]
	var key: Vector4i = home.bed_plot(lower).bed_locations[lower]
	var first = town.residents[0]
	var second = town.residents[1]
	check(home.assign_bed(first,lower) and home.free_beds().is_empty(),"an ordinary bed has one place")

	editor.replace_style(key,Facilities.BUNK_BED)
	var upper := lower + Facilities.UPPER_BUNK_SUFFIX
	check(home.bed_owner(lower) == first and home.free_beds() == [upper],"the existing assignment stays on the lower bunk")
	check(town._open_bed_picker(key) and town.bed_picker_id == upper and town.hud.bed_create_button.visible,
		"tapping a partly occupied bunk bed opens the free bunk and offers creation")
	town.hud.bedding_button.pressed.emit()
	town.hud.bedding_back.pressed.emit()
	check(town.hud.bed_owner_label.text == "Upper bunk","returning from bedding restores the selected bunk title")
	town.hud.bunk_switch.pressed.emit()
	check(town.bed_picker_id == lower and not town.hud.bed_create_button.visible,"the switch opens the occupied lower bunk")
	town.hud.bunk_switch.pressed.emit()
	town._assign_clicked_bed(second)
	check(home.bed_owner(lower) == first and home.bed_owner(upper) == second and home.free_beds().is_empty(),
		"the picker assigns the upper bunk without displacing the lower-bunk resident")
	town._close_bed_picker()
	check(editor.set_bedding(key,"Flowers"),"a bunk bed accepts custom bedding")
	var rotation: int = editor.pieces[key][1]
	for style in [Facilities.MUSHROOM_BUNK,Facilities.ROCKET_BUNK,Facilities.SANDCASTLE_BUNK,Facilities.RAINBOW_BUNK]:
		check(style in editor.BEDROOM,"the bedroom catalogue includes "+style)
		editor.replace_style(key,style)
		check(editor.pieces[key] == [style,rotation,lower,"Flowers"],style+" preserves the rotation, bed ID and bedding")
		check(home.bed_owner(lower) == first and home.bed_owner(upper) == second,style+" preserves both assignments")
		check(town._open_bed_picker(key) and town.hud.bunk_switch.visible,style+" opens the bunk picker")
		var previous := town.bed_picker_id
		town.hud.bunk_switch.pressed.emit()
		check(town.bed_picker_id != previous and town.bed_picker_id in [lower,upper],style+" can switch bunks")
		town._close_bed_picker()
	town.set_view(Town.View.TOWN)
	for member in [first,second]:
		var routine = home.routines[member]
		routine.cancel("Eat")
		routine.cancel("Sleep")
		member.position = editor.center(routine.residence_room().beds[routine.bed_id].at)
		routine.request("Sleep")
	for frame in 120:
		await physics_frame
		if home.routines[first].message == "Sleeping in bed" and home.routines[second].message == "Sleeping in bed" and first.seat_motion.position.is_zero_approx() and second.seat_motion.position.is_zero_approx():
			break
	check(home.routines[first].message == "Sleeping in bed" and home.routines[second].message == "Sleeping in bed"
		and is_equal_approx(second.visual.global_position.y-first.visual.global_position.y,Facilities.UPPER_BUNK_RISE),
		"both residents sleep simultaneously at their respective mattress heights")

	home.game_time = home.DAY
	for frame in 120:
		await physics_frame
		if home.routines[first].night_arrived and home.routines[second].night_arrived:
			break
	check(home.routines[first].slot.get("id") == lower and home.routines[second].slot.get("id") == upper
		and home.routines[first].message == "Sleeping in bed" and home.routines[second].message == "Sleeping in bed",
		"the overnight routine sends each resident to their own bunk")

	town.free()
	town = open_town()
	home = town.home
	check(town.editor.pieces[key][0] == Facilities.RAINBOW_BUNK and town.editor.pieces[key][3] == "Flowers",
		"the themed style and bedding survive reopening the town")
	check(home.bed_owner(lower) == town.residents[0] and home.bed_owner(upper) == town.residents[1],
		"both assignments survive reopening the town")
	town.editor.replace_style(key,"Bed")
	check(home.has_reachable_bed(town.residents[0]) and not home.has_reachable_bed(town.residents[1]),
		"changing to a single bed keeps the lower bunk's assignment")
	town.editor.undo()
	town.editor.demolish(key)
	check(home.bed_plot(lower) == null and home.bed_plot(upper) == null,"removing the bunk bed removes access to both places")
	town.editor.undo()
	check(home.has_reachable_bed(town.residents[0]) and home.has_reachable_bed(town.residents[1]),
		"undo restores both assignments")
	town.free()
	for suffix in [".plots",".home",".wardrobe"]:
		DirAccess.remove_absolute(path + suffix)
	print("Bunk bed failures: ",failures)
	quit(failures)
