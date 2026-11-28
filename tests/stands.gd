extends SceneTree

const Town = preload("res://scripts/town.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",description)

func run() -> void:
	var town := Town.new()
	var path := "user://stand-test-%d" % OS.get_process_id()
	town.editor.path = path+".world"
	town.home.path = path+".home"
	town.wardrobe_save_path = path+".wardrobe"
	root.add_child(town)
	check(town.editor.pieces.is_empty() and town.home.stands.is_empty(),"a fresh island starts without preplaced scenery")
	var road := Vector4i(0,3,7,0)
	var north := Vector2i(3,5)
	var south := Vector2i(3,9)
	town.editor.tool = "Road"
	town.editor.start_road(town.editor.center(Vector2i(road.y,road.z)))
	town.editor.commit()
	check(town.editor.sidewalks.has(north) and town.editor.sidewalks.has(south),"road generates sidewalks on both sides")
	check(town.home.graph.paving.has(north),"generated sidewalks connect paths to houses")
	town.editor.demolish(road)
	check(town.editor.sidewalks.is_empty(),"demolishing the road removes its sidewalks")
	town.editor.undo()
	check(town.editor.sidewalks.has(north) and town.editor.sidewalks.has(south),"undo restores the road and sidewalks")

	var key := Vector4i(0,2,9,1)
	town.editor.tool = "Grocery stand"
	town.editor.aim(town.editor.center(Vector2i(key.y,key.z)))
	town.editor.commit()
	var id: String = town.editor.pieces[key][2]
	var worker := town.residents[1]
	var visitor := town.residents[0]
	town.select_index(0)
	var map_entry: Dictionary = town.workplace_signs[id]
	map_entry.sign.pressed.emit()
	check(town.stand_id == id and town.hud.stand_panel.visible,"the closed marker opens the stand's assignment panel")
	check("Visitors today · 0" in town.hud.stand_status.text,"an unvisited stand shows zero visitors")
	check(town.hud.stand_visit.disabled and not town.home.workplace_ready(id),"unassigned stand stays closed")
	var mesh: MeshInstance3D = map_entry.meshes.keys()[0]
	check(map_entry.sign.visible and mesh.material_override != map_entry.meshes[mesh],"closed stand is dark and has a closed icon")
	check(not town.hud.stand_staff.menu.visible,"cart staff editor starts collapsed")
	town.hud.stand_staff.toggle.pressed.emit()
	check(town.hud.stand_picker.rows[1].text == worker.resident_name+"\nNo work or school assignment","the picker shows each operator's availability")
	town.hud.stand_picker.rows[1].pressed.emit()
	check(town.hud.stand_assign.disabled and town.hud.stand_assign.text.contains("reachable bed")
		and not town.home.assign_stand(id,worker),"a capybara without an assigned bed cannot operate a stand")
	town.editor.home_template(Vector2i(1,1))
	town.home.move_in(worker)
	for action: String in town.home.routines[worker].queue.duplicate():
		town.home.routines[worker].cancel(action)
	town._update_stand()
	town.hud.stand_assign.pressed.emit()
	check(town.home.stand_worker(id) == worker,"choose and assign a specific capybara")
	check(town.hud.stand_picker.rows[1].text.ends_with("Assigned here · Operator"),"assignment appears immediately beside its operator")
	town.home.game_time = 23.0*town.home.HOUR
	var worker_routine = town.home.routines[worker]
	var guest_routine = town.home.routines[visitor]
	check(not town.hud.stand_visit.disabled and town.home.called_worker(id) == null,"staffed cart accepts night visits while workers do their own errands")
	town._update_workplace_signs()
	check(not map_entry.sign.visible and mesh.material_override == map_entry.meshes[mesh],"staffed cart displays normal materials while idle")
	town.hud.stand_visit.pressed.emit()
	check(town.home.called_worker(id) == null,"placing an order starts the customer’s trip")
	check(town.home.visitors_today(id) == 0,"a queued trip does not count before arrival")
	for frame in 800:
		await physics_frame
		if not guest_routine.service_call.is_empty():
			break
	check(guest_routine.service_call == id and visitor.position.distance_to(town.home.stands[id].front) < .12,"the visitor calls the worker upon reaching the cart")
	check(town.home.called_worker(id) == worker and town.home.serving_worker(id) == null,"the visitor waits while the worker is on the way")
	await physics_frame
	check("Visitors today · 1" in town.hud.stand_status.text,"the count updates while the customer waits")
	worker_routine.request("Sleep")
	for frame in 1000:
		await physics_frame
		if town.home.purchases.get(visitor.resident_id,{}).get("Groceries",0) > 0:
			break
	check(town.home.purchases.get(visitor.resident_id,{}).get("Groceries",0) == 1,"the visitor buys groceries after the worker arrives")
	await physics_frame
	await physics_frame
	check(town.home.called_worker(id) == null and worker_routine.work_id.is_empty() and "Sleep" in worker_routine.queue,"the worker resumes their queued errand after service")

	town.editor.grab(key)
	var moved := Vector4i(0,8,9,1)
	town.editor.aim(town.editor.center(Vector2i(moved.y,moved.z)))
	town.editor.commit()
	check(town.editor.pieces[moved][2] == id and town.home.stand_worker(id) == worker,"moving a stand keeps the staff assignment")
	town._open_stand(moved)
	town.hud.stand_delete.pressed.emit()
	check(not town.home.stands.has(id) and not town.hud.stand_panel.visible,"deleting from the popup removes the stand")
	town.editor.undo()
	check(town.home.stands.has(id) and town.home.stand_worker(id) == worker,"undo restores the stand and its worker")
	check(town.home.save_state(),"save stand assignment and clock")
	var legacy := ConfigFile.new()
	if legacy.load(town.home.path) == OK:
		legacy.set_value("stands","workers",{id:worker.resident_id})
		check(legacy.save(town.home.path) == OK,"write a legacy single-worker record")
	var time := town.home.game_time
	town.free()
	town = Town.new()
	town.editor.path = path+".world"
	town.home.path = path+".home"
	town.wardrobe_save_path = path+".wardrobe"
	root.add_child(town)
	check(town.home.stand_worker(id) == town.residents[1] and is_equal_approx(time,town.home.game_time),"reloading preserves the worker, and clock")
	check(town.home.visitors_today(id) == 1,"reloading preserves today's count for the moved stand")
	check(town.home.graph.paving.has(north) and town.editor.sidewalks.has(south),"the home path and sidewalk remain connected on reload")
	town.editor.tool = "Road"
	town.editor.start_road(town.editor.center(Vector2i(3,7)))
	town.editor.extend_road(town.editor.center(Vector2i(16,7)))
	town.editor.commit()
	town.editor.home_template(Vector2i(7,1))
	town.home.move_in(town.residents[0])
	town.editor.home_template(Vector2i(13,1))
	town._create_resident("Sandy","ecc38e",0,0)
	town.set_view(Town.View.TOWN)
	town._open_stand(moved)
	town.home.game_time = town.home.DAY
	town._update_stand()
	check("Visitors today · 0" in town.hud.stand_status.text,"the count resets at the next in-game midnight")
	var picker := town.hud.stand_picker
	town.hud.stand_staff.toggle.pressed.emit()
	picker.next.pressed.emit()
	check(picker.rows[0].text.begins_with("Sandy\n") and picker.rows[0].button_pressed
		and not picker.rows[1].visible and picker.next.disabled,"paging selects a visible capybara on the last page")
	town.hud.stand_assign.pressed.emit()
	check(town.home.stand_worker(id) == town.residents[3],"the assign button replaces the selected worker")
	town.hud.stand_staff.staff_add.pressed.emit()
	town.hud.stand_picker.previous.pressed.emit()
	town.hud.stand_assign.pressed.emit()
	check(town.home.workplace_staff(id) == [town.residents[3],town.residents[0]],"adding a backup operator keeps the earlier operator")
	check(town.home.called_worker(id) == null,"two assigned workers are free when the cart has no customers")
	DirAccess.remove_absolute(town.editor.path)
	DirAccess.remove_absolute(town.home.path)
	DirAccess.remove_absolute(town.wardrobe_save_path)
	print("Stand failures: ",failures)
	quit(int(failures > 0))
