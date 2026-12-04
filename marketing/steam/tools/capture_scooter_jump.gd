extends SceneTree
## Set CAPTURE_TOWN to a scratch copy of the Thimblewick town folder and
## CAPTURE_FRAMES to an empty output directory. Render at 1280x720, 30 fps.
const Town = preload("res://scripts/town.gd")
const FRAMES := 275

func _initialize() -> void:
	call_deferred("shoot")

func shoot() -> void:
	var town := Town.new()
	var directory := OS.get_environment("CAPTURE_TOWN")
	var output := OS.get_environment("CAPTURE_FRAMES")
	if not DirAccess.dir_exists_absolute(output) or not FileAccess.file_exists(directory.path_join("wardrobe.cfg")):
		printerr("Supply a copied town and an existing frames directory.")
		quit(1)
		return
	town.home.path = directory.path_join("home.cfg")
	town.editor.path = directory.path_join("plots.cfg")
	town.wardrobe_save_path = directory.path_join("wardrobe.cfg")
	root.add_child(town)
	town.set_physics_process(false)
	town.set_process(false)
	var rider: Town.Resident
	for resident in town.residents:
		if resident.resident_name == "Pretzel":
			rider = resident
	var ramp: Node3D
	var scooter_key := town.editor.NONE
	for key in town.editor.pieces:
		var style: String = town.editor.pieces[key][0]
		if style == town.editor.LONG_SCOOTER_RAMP:
			ramp = town.editor.nodes[key]
		if style == town.editor.BASKET_SCOOTER:
			scooter_key = key
	if not rider or not ramp or scooter_key == town.editor.NONE:
		printerr("The shoot needs Pretzel, a long ramp and a basket scooter.")
		quit(1)
		return
	town.home.game_time = 16.9*town.home.HOUR
	town._update_daylight(true)
	# Soft camera-side fill keeps the backlit costume and scooter readable.
	var fill := DirectionalLight3D.new()
	town.add_child(fill)
	fill.light_energy = .75
	fill.light_color = Color("fff0df")
	fill.rotation_degrees = Vector3(-42,20,0)
	town.hud.hide()
	town.marker.hide()
	town.editor.grid.hide()
	town.editor.show_play_roofs(true)
	rider.stand()
	var heading := ramp.basis.z.normalized()
	var side := ramp.basis.x.normalized()
	rider.visual.rotation.y = atan2(heading.x,heading.z)
	town._mount_scooter(rider,scooter_key)
	var ride := town.scooter_rides[rider]
	var scooter: Node3D = ride.model
	var bar := scooter.get_node("Handlebar") as Node3D
	var camera := town.camera
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.near = .04
	var cape := rider.clothing_mesh.get_node("CapeFabric")
	# Step costume physics on the shot clock so slow motion retains the riding pose.
	rider.set_physics_process(false)
	cape.set_physics_process(false)
	var along := -10.5
	var peak := 0.0
	var stride := maxi(1,OS.get_environment("CAPTURE_STRIDE").to_int())
	for frame in FRAMES:
		# Ease into slow motion on the climb and return to speed on rollout.
		var speed := lerpf(1.0,.18,smoothstep(-2.5,-.8,along))
		speed = lerpf(speed,.87,smoothstep(3.9,5.3,along))
		speed *= lerpf(.45,1.0,smoothstep(-4.8,-3.5,along))
		var dt := speed/30.0
		var previous := ramp.position+heading*along
		along += rider.SCOOTER_SPEED*dt
		rider.position = ramp.position+heading*along
		rider.position.y = 0
		rider.animate_walk(true,dt)
		rider._physics_process(dt)
		cape._physics_process(dt)
		var lift := town._scooter_ramp_lift(ride,previous,rider.position,dt)
		peak = maxf(peak,lift)
		rider.visual_base.position.y = town.editor.walking_rise(rider.position)+lift
		scooter.position = rider.position+Vector3.UP*rider.visual_base.position.y
		# A small nose-up tuck unwinds before the wheels touch down.
		var air := 1.0-float(ride.hop_left)/float(ride.get("hop_seconds",1.0))
		var pitch := -.20*sin(air*TAU)*sin(air*PI)
		rider.visual_base.basis = Basis(side,pitch)
		scooter.basis = Basis(side,pitch)*Basis(Vector3.UP,rider.visual.rotation.y)
		for paw: Node3D in rider.arms:
			rider.pose_reaching_paw(paw,bar.to_global(Vector3(signf(paw.position.x)*.41,0,0)),1.0,2.45)
		var focus := scooter.position+Vector3.UP*1.03
		var eye: Vector3
		if along < -3.5:
			var sweep := smoothstep(-10.5,-3.5,along)
			focus += Vector3.UP*.26-heading*.18
			eye = focus+side*2.35+heading*lerpf(-2.4,1.65,sweep)+Vector3.UP*.24
			camera.fov = 39
		elif along < .15:
			eye = ramp.position+side*4.8-heading*.45+Vector3.UP*2.85
			focus = focus.lerp(ramp.position+Vector3.UP*.65,.26)
			camera.fov = 39
		elif along < 4.28:
			eye = focus+side*3.1+heading*(.95-.32*along)-Vector3.UP*.35
			eye = eye.lerp(focus-heading*2.9+side*.55+Vector3.UP*1.65,smoothstep(1.75,3.24,along))
			camera.fov = 46
		else:
			eye = focus+heading*1.65+side*1.2+Vector3.UP*(3.3+.65*(along-4.28))
			camera.fov = 42
		camera.look_at_from_position(eye,focus)
		if frame % stride == 0:
			await process_frame
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_jpg(output.path_join("%04d.jpg" % frame),.96) != OK:
				quit(1)
				return
	print("Peak lift ",peak,"; rollout distance ",along)
	quit(0 if peak > .65 and ride.hop_left == 0 else 1)
