extends SceneTree

# Manual visual fixture: godot --path . --script tests/onesie_gallery.gd
# Add --fixed-fps 24 and -- --motion [--group2] to capture walking/turning
# PNG sequences under builds/onesie-preview for encoding into GIF or video.
# Add --duck or --cow for an individual close-up.
const Resident = preload("res://scripts/resident.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var recording := "--motion" in args
	var duck_only := "--duck" in args
	var cow_only := "--cow" in args
	var solo := duck_only or cow_only
	var subject := "highland-cow" if cow_only else "duck"
	var group := 1 if "--group2" in args else 0
	var residents: Array[Resident] = []
	var cameras: Array[Camera3D] = []
	var captions: Array[Label] = []
	var frame_folder := "res://builds/onesie-preview/"+subject+"-frames" if solo else "res://builds/onesie-preview/frames-%d" % group
	if solo:
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		root.content_scale_size = Vector2i.ZERO
	root.size = Vector2i(560,650) if solo else Vector2i(1280,800) if recording else Vector2i(1960,800)
	if recording:
		DirAccess.make_dir_recursive_absolute(frame_folder)
	var grid := GridContainer.new()
	grid.columns = 4 if recording else 7
	grid.add_theme_constant_override("h_separation",0)
	grid.add_theme_constant_override("v_separation",0)
	root.add_child(grid)
	var labels: Array = Resident.Wardrobe.ANIMAL_SUITS.keys().slice(6)
	if solo:
		labels = ["Highland cow onesie" if cow_only else "Call duck onesie"]
	elif recording:
		labels = labels.slice(group*7,group*7+7)
	for label: String in labels:
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation",0)
		grid.add_child(box)
		var caption := Label.new()
		caption.text = label.trim_suffix(" onesie")
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.custom_minimum_size = Vector2(560 if solo else 320 if recording else 280,32)
		captions.append(caption)
		box.add_child(caption)
		var container := SubViewportContainer.new()
		container.custom_minimum_size = Vector2(560 if solo else 320 if recording else 280,618 if solo else 368)
		box.add_child(container)
		var view := SubViewport.new()
		view.size = Vector2i(560 if solo else 320 if recording else 280,618 if solo else 368)
		view.own_world_3d = true
		container.add_child(view)
		var environment := WorldEnvironment.new()
		environment.environment = Environment.new()
		environment.environment.background_mode = Environment.BG_COLOR
		environment.environment.background_color = Color("303647")
		environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		environment.environment.ambient_light_color = Color.WHITE
		environment.environment.ambient_light_energy = .7
		view.add_child(environment)
		var light := DirectionalLight3D.new()
		light.rotation_degrees = Vector3(-35,-30,0)
		view.add_child(light)
		var resident := Resident.new()
		view.add_child(resident)
		resident.assemble(label,"ecc38e","",Vector2i.ZERO,false)
		resident.position = Vector3.ZERO
		resident.visual.rotation.y = 2.60 if "--rear" in OS.get_cmdline_user_args() else -.55
		resident.wear(false,Resident.CLOTHES.find(label))
		residents.append(resident)
		var camera := Camera3D.new()
		view.add_child(camera)
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = 2.50
		camera.position = Vector3(0,1.30,4)
		camera.look_at(Vector3(0,.97,0))
		cameras.append(camera)
	if recording:
		for resident in residents:
			resident.clothing_mesh.get_node("OnesieMotion").set_physics_process(false)
		# Deterministic movement, using gameplay's walk pose and spring controller.
		for frame in 240:
			var t := frame/24.0
			var moving := t >= 1.0 and t < 8.0
			var yaw := -.55 + TAU*smoothstep(3.0,7.0,t)
			for i in residents.size():
				var resident := residents[i]
				if moving:
					resident.position += Vector3(sin(yaw),0,cos(yaw))*Resident.WALK_SPEED/24.0
				resident.visual.rotation.y = yaw
				resident.animate_walk(moving,1.0/24.0)
				var motion := resident.clothing_mesh.get_node("OnesieMotion")
				motion._physics_process(1.0/24.0)
				cameras[i].position = resident.position+Vector3(0,1.30,4)
				cameras[i].look_at(resident.position+Vector3(0,.97,0))
				captions[i].text = labels[i].trim_suffix(" onesie") + (" · turning" if t >= 3.0 and t < 7.0 else " · walking" if moving else " · settling")
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(frame_folder+"/%04d.png" % frame)
		print("Recorded onesie group ",group+1)
		quit()
		return
	for frame in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/capybara-"+subject+".png" if solo else "/tmp/capybara-onesie-rear.png" if "--rear" in OS.get_cmdline_user_args() else "/tmp/capybara-onesie-gallery.png")
	quit()
