extends SceneTree

const Resident = preload("res://scripts/resident.gd")
const Editor = preload("res://scripts/plot_editor.gd")
const Clipping = preload("res://scripts/resident_clipping.gd")
const Stage = preload("res://scripts/movie_stage.gd")
const Movie = preload("res://scripts/movie_project.gd")
const Exporter = preload("res://scripts/movie_export.gd")
# Exercise the production export viewport/seek/capture path without depending on
# installed video codecs. Encoding itself is covered by tests/movie_export.gd.
class CaptureExporter extends Exporter:
	var captured: Array[Image] = []
	func render_frames(_path: String, _size: Vector2i, count: int, capture_frame: Callable, _cues: Array = []) -> Error:
		for frame in count:
			captured.append(await capture_frame.call(frame))
		return OK

var failures := 0
var viewport: SubViewport
var editor: Editor
var clipping: Clipping
var resident: Resident
var camera: Camera3D
var wall := Vector4i(0,0,0,3)
var origin := Vector3.ZERO

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func masked(point: Vector3, boxes: Array[Dictionary]) -> bool:
	for box in boxes:
		if Clipping.contains_local(box.inverse*point,box):
			return true
	return false

func run() -> void:
	viewport = SubViewport.new()
	viewport.size = Vector2i(480,400)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	editor = Editor.new()
	editor.path = ""
	viewport.add_child(editor)
	editor.pieces = {wall:["Wall",0],Vector4i(0,0,Editor.STORY_OFFSET.y,0):["Oak floor",0]}
	editor.redraw()
	editor.grid.hide()
	editor.nodes[Vector4i(0,0,Editor.STORY_OFFSET.y,0)].hide()
	origin = editor.nodes[wall].global_position
	clipping = Clipping.new()
	viewport.add_child(clipping)
	resident = Resident.new()
	viewport.add_child(resident)
	resident.assemble("Clipping test","ecc38e","",Vector2i(3,3),false)
	resident.position = origin+Vector3(0,-.06,.37)
	resident.visual.rotation.y = PI
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.1
	viewport.add_child(camera)
	camera.look_at_from_position(origin+Vector3(0,1.0,-3),origin+Vector3.UP*.8)
	var environment := WorldEnvironment.new()
	var settings := Environment.new()
	settings.background_mode = Environment.BG_COLOR
	settings.background_color = Color("253345")
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = Color.WHITE
	settings.ambient_light_energy = .8
	environment.environment = settings
	viewport.add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35,-25,0)
	viewport.add_child(sun)

	var curved := {"bounds":AABB(Vector3(-1,-1,-1),Vector3(2,2,2)),"kind":2.0,"top":0.0}
	check(Clipping.contains_local(Vector3(.5,0,0),curved) and not Clipping.contains_local(Vector3(.9,0,.9),curved),
		"rounded solids do not mask the empty corners of their bounding boxes")
	curved.kind = 3.1
	curved.top = 0.0
	check(Clipping.contains_local(Vector3(0,-.5,0),curved) and not Clipping.contains_local(Vector3(.8,.5,0),curved),
		"tapered cylinders keep their real silhouette")
	var physics_before: Shape3D = resident.get_child(0).shape
	var position_before := resident.position
	var boxes := clipping.nearby_boxes(resident,editor)
	check(masked(origin+Vector3(0,1.2,-.2),boxes),"positive-side muzzle cannot emerge beyond the far wall face")
	check(not masked(origin+Vector3(0,1.2,.10),boxes),"resident-side face remains visible")
	check(not masked(origin+Vector3(.5,1.2,-.2),boxes),"mask ends at wall section")
	resident.position.z = origin.z-.37
	boxes = clipping.nearby_boxes(resident,editor)
	check(masked(origin+Vector3(0,1.2,.2),boxes) and not masked(origin+Vector3(0,1.2,-.1),boxes),"wall masking works from the opposite side")
	resident.position = position_before
	var corner := Vector4i(0,0,0,2)
	editor.pieces[corner] = ["Wall",0]
	editor.redraw()
	boxes = clipping.nearby_boxes(resident,editor)
	check(masked(editor.nodes[corner].position+Vector3(-.1,.5,.1),boxes),"perpendicular corner has its own clipping plane")
	editor.pieces.erase(corner)
	editor.redraw()

	editor.set_wall_cutaways({wall:true})
	boxes = clipping.nearby_boxes(resident,editor)
	check(not masked(origin+Vector3(0,1.2,-.2),boxes),"lowered cutaway never masks above its visible trim")
	check(masked(origin+Vector3(0,.1,-.2),boxes),"lowered trim still masks its solid surface")
	editor.set_wall_cutaways({})
	editor.pieces[wall] = ["Door",0]
	editor.redraw()
	boxes = clipping.nearby_boxes(resident,editor)
	check(masked(origin+Vector3(0,.86,-.2),boxes),"closed arched door crown hides a protrusion beyond its far face")
	editor.nodes[wall].get_node("CottageDoorLeaf").rotation.y = 1.44
	boxes = clipping.nearby_boxes(resident,editor)
	check(not masked(origin+Vector3(0,.55,-.2),boxes),"door opening stays clear")
	check(not masked(origin+Vector3(0,.94,-.2),boxes),"open arch keeps the curved doorway clear")
	editor.pieces[wall] = ["Window",0]
	editor.redraw()
	check(masked(origin+Vector3(0,.3,-.2),clipping.nearby_boxes(resident,editor)),"window base remains solid")
	editor.pieces[wall] = ["Wall",0]
	editor.redraw()

	clipping.update_resident(resident,editor,0.0)
	editor.pieces.erase(wall)
	editor.redraw()
	clipping.update_resident(resident,editor,0.0)
	check(clipping.states[resident.get_instance_id()].boxes.is_empty()
		and clipping.states[resident.get_instance_id()].image.get_pixel(3,0).a == 0.0,
		"deleting a wall clears cached surfaces and uploaded masks immediately")
	editor.pieces[wall] = ["Wall",0]
	editor.redraw()
	# Keep a genuinely unadapted model for the before/after material comparison.
	resident.free()
	resident = Resident.new()
	viewport.add_child(resident)
	resident.assemble("Clipping test","ecc38e","",Vector2i(3,3),false)
	resident.position = position_before
	resident.visual.rotation.y = PI
	physics_before = resident.get_child(0).shape
	if DisplayServer.get_name() != "headless":
		await rendered_checks()
	else:
		clipping.update_resident(resident,editor,0.0)
	check(resident.position == position_before and resident.get_child(0).shape == physics_before,
		"visual correction preserves physics shape and gameplay position")
	for child in [false,true]:
		var model := Resident.new()
		viewport.add_child(model)
		model.assemble("Size test","ecc38e","",Vector2i.ZERO,child)
		model.set_body_shape(Vector2(1.15,1.15))
		model.position = position_before
		model.visual.rotation.y = PI
		clipping.update_resident(model,editor,0.0)
		check(not clipping.states[model.get_instance_id()].boxes.is_empty(),"maximum-size adult/child gets nearby masks")
		model.sit(model.position)
		clipping.update_resident(model,editor,0.0)
		check(model.cosmetic_clearance.position.is_zero_approx(),"sitting keeps its authored pose")
		model.visual.rotation.x = -PI/2
		clipping.update_resident(model,editor,0.0)
		check(model.cosmetic_clearance.position.is_zero_approx(),"sleeping keeps its authored pose")
		model.free()

	var furniture := Vector4i(0,0,2,1)
	editor.pieces[furniture] = ["Oak wardrobe",0]
	editor.redraw()
	var object: Node3D = editor.nodes[furniture]
	resident.rest_phase = 0.0
	resident.animate_walk(false,0.0)
	resident.position = object.position+Vector3(0,0,.43)
	resident.visual.rotation.y = PI
	var excluded := clipping.nearby_boxes(resident,editor,[object])
	check(excluded.all(func(box): return box.wall),"occupied activity equipment can be exempted without exempting walls")
	var offset := clipping.furniture_clearance(resident,clipping.nearby_boxes(resident,editor))
	print("Furniture visual clearance: ",offset)
	check(offset.length() > .0001 and offset.length() <= .08001 and is_zero_approx(offset.y),"furniture pose correction is bounded and horizontal")

	var scooter := Vector4i(0,2,2,1)
	var parked := Vector4i(0,3,2,1)
	editor.pieces[scooter] = [editor.SCOOTERS[0],0]
	editor.redraw()
	var cell := editor.cell_at(editor.nodes[scooter].position)
	editor.cosmetic_candidates(cell)
	check(editor.park_scooter(scooter,parked,[editor.SCOOTERS[0],0]),"direct scooter move fixture")
	check(not editor.cosmetic_candidates(cell).has(scooter) and editor.cosmetic_candidates(cell).has(parked),
		"direct piece changes invalidate cached nearby keys")
	# Detached previews have original materials and no mask texture/offset.
	var preview := Resident.new()
	viewport.add_child(preview)
	preview.assemble("Preview","ecc38e","",Vector2i.ZERO,false)
	check(preview.coat_material.shader == Resident.CoatShader and preview.cosmetic_clearance.position.is_zero_approx(),"wardrobe preview is independent of world masks")
	preview.free()
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	await movie_checks()
	# CPU timing uses the headless renderer; avoid allocating an unused GPU crowd.
	if DisplayServer.get_name() == "headless":
		await benchmark()
	viewport.queue_free()
	await process_frame
	print("Resident clipping failures: ",failures)
	quit(1 if failures else 0)

func capture() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	return viewport.get_texture().get_image()

func rendered_checks() -> void:
	var folder := ProjectSettings.globalize_path("res://builds/clipping-checks")
	DirAccess.make_dir_recursive_absolute(folder)
	var label := "compatibility" if RenderingServer.get_current_rendering_method() == "gl_compatibility" else "mobile"
	var before := await capture()
	before.save_png(folder.path_join(label+"-before.png"))
	clipping.update_resident(resident,editor,0.0)
	var state = clipping.states[resident.get_instance_id()]
	var data: Image = state.image.duplicate()
	state.image.fill(Color(0,0,0,0))
	state.texture.update(state.image)
	var unchanged := await capture()
	var error := 0.0
	for y in before.get_height():
		for x in before.get_width():
			error += absf(before.get_pixel(x,y).get_luminance()-unchanged.get_pixel(x,y).get_luminance())
	error /= before.get_width()*before.get_height()
	print("Unmasked material conversion mean luminance error: ",error)
	check(error < .005,"material adaptation preserves the unmasked appearance")
	state.image = data
	state.texture.update(data)
	var after := await capture()
	after.save_png(folder.path_join(label+"-after.png"))
	var changed := 0
	for y in after.get_height():
		for x in after.get_width():
			if before.get_pixel(x,y).get_luminance()-after.get_pixel(x,y).get_luminance() > .05:
				changed += 1
	print("Wall protrusion pixels removed: ",changed)
	check(changed > 30,"rendered wall hides protruding face/clothes")
	# All facial/garment meshes, including those created by outfit changes, share the mask.
	resident.clothes = 13
	resident._update_outfit()
	clipping.update_resident(resident,editor,0.0)
	var missing := 0
	for mesh: MeshInstance3D in resident.visual.find_children("*","MeshInstance3D",true,false):
		for i in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(i) as ShaderMaterial
			if material == null or material.get_shader_parameter("resident_clip_boxes") == null:
				missing += 1
	check(missing == 0,"new clothes, hats and facial features all receive the visual mask")
	resident.visual.rotation.y = PI*.6
	resident.animate_walk(true,.1)
	clipping.update_resident(resident,editor,0.0)
	(await capture()).save_png(folder.path_join(label+"-turn.png"))

func movie_checks() -> void:
	var film := Movie.new()
	var actor := Movie.snapshot_actor(resident)
	actor.position = origin+Vector3(0,-.06,.37)
	actor.yaw = PI
	film.data = {"version":Movie.VERSION,"id":Movie.new_id(),"title":"Clipping test","aspect":"16:9",
		"set":{"pieces":editor.pieces.duplicate(true),"structures":{},"off":{},"time":12.0,
			"light":1.0,"rain":false,"forest":false,"focus":resident.position},
		"cast":[actor],"shots":[],"media":{}}
	var shot := film.new_shot("Wall",30)
	shot.actors[actor.id] = [Movie.default_actor(actor)]
	shot.camera = [Movie.frame_camera(origin+Vector3.UP*.8,Vector3(0,.2,-3))]
	var film_view := SubViewport.new()
	film_view.size = Vector2i(160,90)
	film_view.own_world_3d = true
	film_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(film_view)
	var stage := Stage.new()
	film_view.add_child(stage)
	stage.build(film)
	stage.seek(0,0)
	var model: Resident = stage.actors.values()[0]
	var anchor := model.position
	stage.editor.pieces[wall] = ["Wall",0]
	stage.editor.redraw()
	stage.resident_clipping.update_resident(model,stage.editor,0.0)
	var first := model.cosmetic_clearance.position
	stage.seek(0,5)
	stage.seek(0,0)
	check(model.position == anchor and model.cosmetic_clearance.position == first,"movie seeking/export uses deterministic visual correction")
	check(not stage.resident_clipping.states[model.get_instance_id()].boxes.is_empty(),"film actors get masks from the independent movie set")
	if DisplayServer.get_name() != "headless":
		# Let Mobile finish sky/shadow updates before comparing identical frames.
		for warmup in 3:
			await process_frame
			await RenderingServer.frame_post_draw
		var playback := film_view.get_texture().get_image()
		var encoder := CaptureExporter.new()
		root.add_child(encoder)
		var result: Error = await encoder.render("",film_view,2,func(frame): stage.seek(0,frame),[],film_view.size)
		check(result == OK and encoder.captured.size() == 2,"production movie export captures clipped frames")
		if encoder.captured.size() == 2:
			var frame: Image = encoder.captured[0]
			var error := 0.0
			for y in frame.get_height():
				for x in frame.get_width():
					error += absf(frame.get_pixel(x,y).get_luminance()-playback.get_pixel(x,y).get_luminance())
			error /= frame.get_width()*frame.get_height()
			print("Movie export capture/playback mean luminance error: ",error)
			check(error < .001,"exported frame masking matches playback")
			var folder := ProjectSettings.globalize_path("res://builds/clipping-checks")
			var label := RenderingServer.get_current_rendering_method()
			playback.save_png(folder.path_join(label+"-movie-playback.png"))
			frame.save_png(folder.path_join(label+"-movie-export-frame.png"))
		encoder.queue_free()
	film_view.queue_free()
	await process_frame

func benchmark() -> void:
	var cast: Array[Resident] = []
	for i in 24:
		var model := Resident.new()
		viewport.add_child(model)
		model.assemble("Crowd %d" % i,"ecc38e","",Vector2i.ZERO,i%3 == 0)
		model.position = origin+Vector3((i%6)*.8,0,(i/6)*.8)
		cast.append(model)
		clipping.update_resident(model,editor,0.0)
	var start := Time.get_ticks_usec()
	for frame in 60:
		for model in cast:
			clipping.update_resident(model,editor,1.0/60.0)
	print("Visual clipping CPU for 24 residents: %.3f ms/frame" % ((Time.get_ticks_usec()-start)/60000.0))
	for model in cast:
		model.free()
