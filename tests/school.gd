extends SceneTree

const Town = preload("res://scripts/town.gd")
const School := Town.Facilities.SCHOOL
const DoubleDesk := Town.Facilities.DOUBLE_STUDENT_DESK
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func run() -> void:
	var path := "user://test-school-%s" % OS.get_process_id()
	var town := Town.new()
	town.home.path = path+".home"
	town.editor.path = path+".plots"
	town.wardrobe_save_path = path+".wardrobe"
	root.add_child(town)
	var home := town.home
	var editor := town.editor
	var anchor := Vector2i(-12,1)
	home.game_time = home.SCHOOL_BELL - 1.0
	var entrance := editor.center(anchor+Vector2i(2,5))
	var teacher := town.residents[0]
	var pupils := [town.residents[2]]
	for label in ["Poppy","Maple"]:
		var pupil := town._spawn_resident(label,label,"ecc38e",Vector2i.ZERO,true,entrance)
		home.register_resident(pupil)
		pupils.append(pupil)
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(-27,7)))
	editor.extend_road(editor.center(Vector2i(30,7)))
	editor.commit()
	var house := editor.structure_template(Vector2i(-19,1),Town.Facilities.HOME)
	check(home.assign_bed(teacher,home.graph.structure_rooms[house].beds.keys()[0]),"assign the teacher a bed")
	var school := editor.structure_template(anchor,School)
	check(home.assign_facility(school,teacher,true) and home.facility_ready(school),"staff the school template")
	town.structure_type = School
	var furniture := town.build_options("Furniture")
	check(DoubleDesk in furniture and "Student desk" in furniture,"both desks are available in the school furniture catalogue")
	var desk_tile := anchor+Vector2i.ONE
	var desk_key := Vector4i(0,desk_tile.x,desk_tile.y,1)
	check(editor.pieces.get(desk_key,[]) == [DoubleDesk,0],"the school template includes a double desk")
	for turn in 4:
		var tiles := editor.cells(desk_key,[DoubleDesk,turn])
		var front := editor.front_step(turn)
		check(tiles == [desk_tile,desk_tile+Vector2i(front.y,-front.x)],"the desk spans two tiles across its front")
	var room = home.graph.structure_rooms.get(school)
	check(room != null and room.service_slots.get("Student desk",[]).size() == 2,"the double desk offers two front seats")
	if failures > 0:
		quit(1)
		return
	var board: Node3D = editor.nodes[home.duty_slot(school).key].get_node("Blackboard")
	for member in pupils + [teacher]:
		home.routines[member].relocate(entrance)
	for action: String in home.routines[teacher].queue.duplicate():
		home.routines[teacher].cancel(action)

	var children := pupils.map(func(pupil): return home.routines[pupil])
	home.schedule_school()
	check(children.all(func(child): return child.visit_id.is_empty()),"pupils stay out of school before the bell")
	for day in 2:
		home.game_time = day*home.DAY+home.SCHOOL_BELL
		home.next_decision = 0.0
		await physics_frame
		await physics_frame
		var first_class := children.filter(func(child): return child.visit_id == school and not child.slot.is_empty())
		check(first_class.size() == 2 and first_class.all(func(child): return child.slot.key == desk_key)
			and first_class[0].slot.face != first_class[1].slot.face,
			"the bell assigns two pupils side-by-side places at the shared desk on day %d" % day)
		var sessions := {}
		var diagrams := {}
		var nodded := false
		var wrote := false
		var pencil_contacts := {}
		var pointed := false
		var stayed_at_board := true
		var teacher_station := home.service_target(school)
		for frame in 2000:
			await physics_frame
			if home.school_lessons.has(school):
				var start: float = home.school_lessons[school]
				var attending := children.filter(func(child): return child.visit_id == school and child.timer > 0.0)
				if not attending.is_empty():
					sessions[start] = maxi(sessions.get(start,0),attending.size())
					check(attending.all(func(child): return child.resident.sitting and is_equal_approx(child.timer,attending[0].timer)),
						"pupils sit and share a lesson clock")
					if attending.size() == 2:
						check(is_equal_approx(attending[0].resident.position.distance_to(attending[1].resident.position),editor.STEP)
							and is_equal_approx(attending[0].food.global_position.distance_to(attending[1].food.global_position),editor.STEP),
							"both pupils and their books stay a tile apart")
					for child in attending:
						var book: Node3D = child.food
						var pencil := book.get_node("Pencil") as Node3D
						wrote = wrote or (book.name == &"SchoolBook" and pencil.rotation.z < .5 and child.resident.head_joint.rotation.x > .15)
						var paw: Node3D = child.resident.arms[0]
						var palm := paw.to_global(Vector3(signf(paw.position.x)*.105,-.39,.065))
						if book.get_node("Notes").get_child(0).visible and absf(pencil.position.y-.027) < .001 and palm.distance_to(pencil.to_global(Vector3.UP*.105)) < .045:
							pencil_contacts[child] = true
						nodded = nodded or child.resident.head_joint.rotation.x < -.075
				for i in 3:
					if board.get_node("Diagram%d" % i).visible:
						diagrams[i] = true
				if is_instance_valid(home.routines[teacher].food) and home.routines[teacher].food.name == &"ClassPointer":
					pointed = true
					stayed_at_board = stayed_at_board and teacher.visual.global_position.distance_to(teacher_station) < .5
			if children.all(func(child): return child.last_class_day == day):
				break
		check(sessions.values() == [2,1],"a full class and an overflow class run on day %d" % day)
		check(children.all(func(child): return child.last_class_day == day) and home.visitors_today(school) == 3,
			"all three children attend once on day %d" % day)
		check(diagrams.size() == 3 and pointed and nodded and wrote,"teacher points at three diagrams and pupils nod and write")
		check(pencil_contacts.size() == children.size(),"each pupil grips the pencil as it makes marks on the page")
		check(stayed_at_board,"the teacher stays beside the board while pointing throughout class")
	var legacy_layout := editor.pieces.duplicate()
	legacy_layout[desk_key] = ["Student desk",0]
	editor.apply(legacy_layout)
	var seats: Array[Dictionary] = home.visit_options(school,pupils[0])
	check(home.facility_ready(school) and not seats.is_empty(),"a classroom with an original single desk still works")
	if not seats.is_empty():
		var child = children[0]
		child.go_to_school(school,seats[0])
		check(home.visit_slot(school,pupils[1]).is_empty(),"a single desk still reserves only one place")
	for extension in [".home",".plots",".wardrobe"]:
		DirAccess.remove_absolute(path+extension)
	print("School failures: ",failures)
	quit(1 if failures else 0)
