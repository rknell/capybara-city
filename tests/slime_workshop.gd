extends SceneTree

const Town = preload("res://scripts/town.gd")
const Session = Town.SlimeSession
const Runtime = preload("res://scripts/coop_runtime.gd")
const World = preload("res://scripts/coop_world.gd")
var town: Town
var path := "user://slime-workshop-%d" % OS.get_process_id()
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func open_town() -> void:
	town = Town.new()
	town.home.path = path+".home"
	town.editor.path = path+".plots"
	town.wardrobe_save_path = path+".wardrobe"
	root.add_child(town)
	town.home.next_decision = INF

func check(ok: bool, info: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",info)

func frames(n: int) -> void:
	for i in n: await physics_frame

func pointer(pos: Vector2, down: bool, touch := false) -> void:
	if touch:
		var e := InputEventScreenTouch.new()
		e.index = 3
		e.position = pos
		e.pressed = down
		town._input(e)
	else:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = pos
		e.pressed = down
		town._input(e)

func drag(pos: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = 3
	e.position = pos
	town._input(e)

func button_pos(command: Variant) -> Vector2:
	for b: Button in town.slime_controls.buttons:
		if town.slime_controls.buttons[b] == command: return b.get_global_rect().get_center()
	return Vector2.ZERO

func screenshot(label_: String) -> void:
	if OS.get_environment("CAPY_SLIME_SHOTS").is_empty(): return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/capy-workshop-"+label_+".png")

func run() -> void:
	open_town()
	await frames(2)
	var ed := town.editor
	var home := town.home
	ed.tool = "Road"
	ed.start_road(ed.center(Vector2i(-31,7)))
	ed.extend_road(ed.center(Vector2i(32,7)))
	ed.commit()
	var venue := ed.structure_template(Vector2i(-15,0),Town.Facilities.SLIME)
	var house := ed.structure_template(Vector2i(8,0),Town.Facilities.HOME)
	ed.tool = Town.Facilities.SIDE_TABLE
	ed.aim(ed.center(Vector2i(11,1)))
	ed.commit()
	# Simulate the original two-bench template and a player furnishing in a planned bay.
	var before := ed.pieces.duplicate(true)
	var replacement := Vector4i(0,-14,0,1)
	for key in ed.pieces.keys():
		if ed.pieces[key][0] in Town.Facilities.SLIME_STATIONS: ed.pieces.erase(key)
	ed.pieces[replacement] = ["Chair",0]
	ed.upgrade_slime_templates()
	check(ed.pieces[replacement] == ["Chair",0] and ed.pieces.values().has([Town.Facilities.SLIME_SINK,3]),"old workshop receives equipment around existing furniture")
	ed.pieces = before
	var actor := town.residents[0]
	var r = home.routines[actor]
	home.assign_bed(actor,home.graph.structure_rooms[house].beds.keys()[0])
	town.select_index(0)
	town.set_view(Town.View.PLAY)
	for action in r.queue.duplicate(): r.cancel(action)
	r.retry = 0
	var options := home.visit_options(venue,actor)
	check(options.size() == 2,"both workbenches offer a front approach")
	if options.is_empty(): quit(1); return
	var side: Vector2i = options[0].at+Vector2i.RIGHT
	r.relocate(ed.center(side))
	for turn in 4:
		actor.visual.rotation.y = turn*PI/2
		town.yaw = -turn*PI/2
		check(town.interaction_label() == "Make slime","nearby diagonal bench prompt in every direction")
	town.interact()
	await frames(100)
	var s := town._active_slime()
	check(s != null and town.slime_controls.visible,"nearby interaction opens first person")
	if s == null: quit(1); return
	var other = home.routines[town.residents[1]]
	var alternate := home.visit_options(venue,other.resident)
	check(alternate.size() == 1,"occupied bench is reserved")
	if not alternate.is_empty():
		other.relocate(ed.center(alternate[0].at))
		other.free_time_elapsed = 16
		other.retry = 0
		other.choose_free_time_fun()
		check(other.visit_id == venue,"an idle capybara independently chooses the workshop")
	for kind in Town.Facilities.SLIME_STATIONS:
		check(not home.graph.structure_rooms[venue].service_slots.get(kind,[]).is_empty(),"reachable "+kind)
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 2.0
	var audio_bus := -1
	if DisplayServer.get_name() != "headless":
		audio_bus = AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(audio_bus,"Slime test monitor")
		AudioServer.add_bus_effect(audio_bus,capture)
		s.player.bus = "Slime test monitor"
	await screenshot("glue")
	for cmd: String in ["Clear","Activator"]:
		var pos := button_pos(cmd)
		check(pos != Vector2.ZERO,cmd+" has a visible control")
		pointer(pos,true)
		await frames(30)
		check(is_instance_valid(s.moving_tool) and s.stream.visible and s.paws[1].global_position.distance_to(s.moving_tool.to_global(Vector3.UP*.075)) < .090,cmd+" pours into the bowl with the bottle in the right paw")
		await screenshot("pour-"+cmd)
		if cmd == "Clear" and audio_bus >= 0:
			await frames(35)
			var samples := capture.get_buffer(capture.get_frames_available())
			var peak := 0.0
			for sample: Vector2 in samples: peak = maxf(peak,sample.length())
			check(peak > .0001,"workbench emits audible stereo samples")
		for i in 90: s.tick(1.0/60)
		pointer(pos,false)
		await frames(3)
	check(s.step == Session.Step.STIR,"held bottles fill the bowl")
	var center := town.camera.unproject_position(s.to_global(Session.Model.BOWL))
	var radius := center.distance_to(town.camera.unproject_position(s.to_global(Session.Model.BOWL+Vector3.RIGHT*.14)))
	pointer(center+Vector2.RIGHT*radius,true,true)
	for i in 120:
		drag(center+Vector2.from_angle(i*TAU/48)*radius)
		if i == 12:
			await frames(12)
			check(s.spatula.visible and s.paws[1].position.distance_to(s.spatula.position+Vector3.UP*.12) < .080,"the stirring paw follows the spatula handle")
			await screenshot("stir")
	s.tick(.016)
	pointer(center,false,true)
	await frames(3)
	check(s.step == Session.Step.PLAY,"touch circles activate the slime")
	var palette := button_pos("Dyes")
	pointer(palette,true,true)
	pointer(palette,false,true)
	await frames(2)
	for dye in ["Lemon yellow","Ocean blue"]:
		var swatch := button_pos(dye)
		check(swatch != Vector2.ZERO,"named colouring swatch")
		pointer(swatch,true,true)
		pointer(swatch,false,true)
	var green := Session.Model.batch_tint(s.recipe)
	check(green.g > green.r and green.g > green.b and s.recipe.dyes == [0,1,1,0,0,0],"yellow and blue drops mix green")
	pointer(palette,true,true)
	pointer(palette,false,true)
	await frames(2)
	var foam := button_pos("Foam")
	pointer(foam,true,true)
	for i in 92: s.tick(1.0/60)
	pointer(foam,false,true)
	for i in 10:
		var pos := town.camera.unproject_position(s.to_global(Session.Model.shelf_pos(i)+Vector3.UP*.039))
		pointer(pos,true)
		pointer(pos,false)
		for j in 49: s.tick(1.0/60)
	for i in 10:
		s.scoop(9)
		s.tick(.75)
		s.add_dye(5)
	s.add_dye(5)
	check(s.recipe.mix[9] == 10 and s.recipe.dyes[5] == 10,"ten portions per topping and dye")
	check(s.jelly.get_node("Skin").material_override.get_shader_parameter("glitter") == 1.0,"full glitter finish")
	await frames(22)
	check(s.recipe.foam and not 0 in s.recipe.mix,"all ten physical bins and shaving foam")
	pointer(center,true,true)
	drag(center+Vector2(.45,-1.45)*radius)
	s.tick(.12)
	check(s.shape.y > .5,"touch stretches a local patch")
	await screenshot("stretch")
	pointer(center,false,true)
	check(s.bubbles > 0,"folding traps air")
	var recipe := s.recipe.duplicate(true)
	# A joining device gets its own world and replays the stirring resident.
	var folder := "user://slime-peer-%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(folder)
	check(World.write_initial(folder,"Slime visit",World.capture(town)),"joining peer receives a valid town")
	var peer := Town.new()
	peer.home.path = folder.path_join("home.cfg")
	peer.editor.path = folder.path_join("plots.cfg")
	peer.wardrobe_save_path = folder.path_join("wardrobe.cfg")
	root.add_child(peer)
	peer.process_mode = Node.PROCESS_MODE_DISABLED
	var source := Runtime.new()
	var mirror := Runtime.new()
	source.town = town
	mirror.town = peer
	mirror.apply_pose(peer.residents[0],source.pose(actor))
	var performance: Session = mirror.slime_performances.get(peer.residents[0])
	check(is_instance_valid(performance) and performance.recipe == recipe,"peer sees the same batch on the bench")
	mirror._clear_slime(peer.residents[0])
	source.town = null
	mirror.town = null
	peer.free()
	var keep_pos := button_pos("Keep")
	pointer(keep_pos,true)
	pointer(keep_pos,false)
	for i in 85: r.tick(1.0/60,Vector3.ZERO)
	await frames(3)
	check(not home.leisure.slimes.held(actor).is_empty(),"finished batch is carried")
	check(home.leisure.slimes.route_home(r),"route to a reachable home surface")
	var destination: Dictionary = r.slime_delivery.duplicate()
	if destination.is_empty(): quit(1); return
	r.slime_delivery = {}
	r.relocate(ed.center(destination.at))
	var direction: Vector2i = Vector2i(destination.key.y,destination.key.z)-destination.at
	actor.visual.rotation.y = atan2(direction.x,direction.y)
	check(town.interaction_label() == "Set down slime bucket","player chooses where to place it")
	var carried_bucket: Node3D = home.leisure.slimes.displays[recipe.id]
	var carried_grip: Node3D = carried_bucket.get_node("Handle/Grip")
	check(carried_grip.global_position.distance_to(actor.arms[0].to_global(Vector3(-.105,-.39,.065))) < .009,"the left paw holds the top of the bucket handle")
	town.interact()
	var on_table: Node3D = home.leisure.slimes.displays[recipe.id]
	var grip: Node3D = on_table.get_node("Handle/Grip")
	for frame in 35:
		await physics_frame
		if frame in [8,15]:
			check(actor.arms[0].to_global(Vector3(-.105,-.39,.065)).distance_to(grip.global_position) < .055,"the left paw follows the bucket down to the table")
		if frame in [3,11,19,32]: await screenshot("place-"+str(frame))
	check(home.leisure.slimes.surfaces.get(destination.key) == recipe,"placed contents match")
	town.interact()
	check(is_instance_valid(town.home_slime) and town.home_slime.recipe == recipe,"reopen actual saved recipe")
	var opened := town.home_slime
	var lid := opened.opening_lid
	var shut := lid.global_position
	for frame in 55:
		await physics_frame
		if frame == 17:
			check(lid.global_position.y > shut.y+.02 and opened.paws[0].global_position.distance_to(lid.global_position) < .058,"the left paw lifts the lid before the slime comes out")
		if frame in [6,17,30,46]: await screenshot("lid-"+str(frame))
	check(opened.jelly.scale.distance_to(Vector3.ONE) < .015,"the saved batch comes out of the pot and opens for play")
	town._leave_slime()
	check(is_instance_valid(other.slime_session),"automatic session active alongside player")
	if is_instance_valid(other.slime_session):
		var ai: Session = other.slime_session
		var shift = other.slime_shift
		for i in 4000:
			if not is_instance_valid(other.slime_session): break
			other.tick(1.0/60,Vector3.ZERO)
		check(ai.step == Session.Step.DONE and shift.stocked and shift.stored and shift.washed and other.slime_shift == null,"resident stocks, makes, shelves and washes")
		var batch: Dictionary = home.leisure.inventory(other.resident).slimes[ai.recipe.id]
		check(ed.pieces[batch.spot][0] == Town.Facilities.FINISHED_SHELF,"actual finished recipe stays on shelf")
	# Complete an undecorated batch, then tear a bench down mid-pour.
	for action in r.queue.duplicate(): r.cancel(action)
	r.retry = 0
	r.relocate(ed.center(options[0].at))
	town.interact()
	await frames(6)
	s = town._active_slime()
	check(s != null,"return for another batch")
	if s == null: quit(1); return
	s.start_tool("PVA")
	for i in 90: s.tick(1.0/60)
	s.start_tool("Activator")
	for i in 90: s.tick(1.0/60)
	s.pressed = true
	for i in 110: s.drag(Vector2.from_angle(i*.15))
	s.tick(.02)
	s.pack(false)
	for i in 85: r.tick(1.0/60,Vector3.ZERO)
	check(home.leisure.inventory(actor).slimes.size() == 1,"bin discards plain PVA without awarding a bucket")
	for action in r.queue.duplicate(): r.cancel(action)
	r.retry = 0
	r.relocate(ed.center(options[0].at))
	town.interact()
	await frames(6)
	var interrupted := town._active_slime()
	check(is_instance_valid(interrupted),"another bench visit can begin")
	if interrupted != null:
		interrupted.start_tool("Clear")
		interrupted.tick(.42)
		town._release_controls()
		check(not interrupted.stream.visible and not interrupted.pressed,"interrupted touch stops pouring")
		ed.demolish(options[0].key)
		await frames(4)
		check(town._active_slime() == null and town.hud.visible,"removing a bench releases the player")
	check(home.save_state(),"save completed buckets")
	var snapshot := World.capture(town)
	check(World.valid_document(snapshot),"shared town accepts workshop recipes")
	check(World.write_initial(folder,"Slime visit",snapshot),"reconnecting peer installs the current checkpoint")
	peer = Town.new()
	peer.home.path = folder.path_join("home.cfg")
	peer.editor.path = folder.path_join("plots.cfg")
	peer.wardrobe_save_path = folder.path_join("wardrobe.cfg")
	root.add_child(peer)
	check(peer.home.leisure.slimes.surfaces.get(destination.key) == recipe and peer.home.leisure.slimes.held(peer.residents[0]).is_empty(),"reconnected guest has one placed bucket")
	peer.free()
	town.free()
	open_town()
	await frames(2)
	check(town.home.leisure.slimes.surfaces.get(destination.key) == recipe,"reload exact bucket once")
	var ledger = town.home.leisure.slimes
	town.editor.demolish(destination.key)
	check(ledger.held(town.residents[0]).get("recipe") == recipe and not ledger.surfaces.has(destination.key),"removing a support returns the bucket to its owner")
	town.free()
	if audio_bus >= 0: AudioServer.remove_bus(audio_bus)
	await frames(4)
	print("Slime workshop failures: ",failures)
	quit(int(failures != 0))
