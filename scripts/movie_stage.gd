extends Node3D
## A film set owns the actors, camera, scenery and captions in its SubViewport.
## It never runs the town's routines, simulation or save paths.

const Movie = preload("res://scripts/movie_project.gd")
const Resident = Movie.Resident
const Editor = Movie.Editor
const Neighborhood = preload("res://scripts/neighborhood.gd")
const Art = preload("res://scripts/toy_art.gd")
const Routes = preload("res://scripts/home_routes.gd")
const Watering = Movie.Format.Watering

var film: Movie
var camera: Camera3D
var actors := {}
var editor: Editor
var neighborhood: Neighborhood
var captions: Control
var labels: Array[Label] = []
var props := {}
var water: ShaderMaterial
var lighting_hour := -INF
var routes: Routes
var resident_clipping: Node

func build(project: Movie) -> void:
	for child in get_children():
		remove_child(child)
		child.free()
	actors.clear()
	props.clear()
	labels.clear()
	routes = null
	lighting_hour = -INF
	film = project
	var set_: Dictionary = film.data.set
	neighborhood = Neighborhood.new()
	add_child(neighborhood)
	neighborhood.assemble()
	resident_clipping = preload("res://scripts/resident_clipping.gd").new()
	add_child(resident_clipping)
	editor = Editor.new()
	editor.path = ""
	# Passive scenery stays still while the playhead is stopped or seeking.
	editor.process_mode = Node.PROCESS_MODE_DISABLED
	editor.calendar_month = func(): return 6
	add_child(editor)
	editor.pieces = set_.pieces.duplicate(true)
	editor.structures = set_.structures.duplicate(true)
	editor.unpowered_fixtures = set_.off.duplicate(true)
	editor.redraw()
	editor.grid.hide()
	editor.show_roofs(false)
	var areas := Editor.indoor_areas(editor.pieces,editor.structures)
	editor.rebuild_room_lighting(areas.enclosed,[])
	if set_.forest:
		neighborhood.grow_forest(editor,set_.get("clearing",Rect2i()))
	neighborhood.set_postcard_scenery(true)
	water = Editor.Landscape.pond_water.duplicate()
	_replace_water(editor.models)
	camera = Camera3D.new()
	camera.near = .055
	camera.current = true
	add_child(camera)
	captions = Control.new()
	captions.name = "FilmCaptions"
	captions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(captions)
	captions.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	seek(0,0)

func _replace_water(node: Node) -> void:
	if node is MeshInstance3D and node.material_override == Editor.Landscape.pond_water:
		node.material_override = water
	for child in node.get_children():
		_replace_water(child)

func _actor(id: String) -> Resident:
	if actors.has(id):
		return actors[id]
	var cast := film.cast_member(id)
	var look: Dictionary = cast.appearance
	var model := Resident.new()
	model.resident_id = id
	add_child(model)
	model.assemble(cast.name,look.coat,"",Vector2i(look.clothes,look.extra),look.child)
	model.collision_layer = 0
	model.collision_mask = 0
	model.set_fur_pattern(look.fur,look.accents)
	model.set_body_shape(look.shape)
	model.wear_uniform(look.uniform,look.uniform_extra,look.role,look.style)
	model.preview_casual(look.casual)
	model.wear_cape(look.get("cape",model.cape))
	model.wear_shoes(look.shoes,look.charms)
	model.set_clinic_sticker(look.sticker)
	model.wear_jersey(look.jersey)
	model.wear_swimsuit(look.swimsuit)
	if look.blush:
		model.apply_blush()
	if not look.makeup.is_empty():
		var image := Image.new()
		if image.load_png_from_buffer(look.makeup) == OK:
			image.convert(Image.FORMAT_RGBA8)
			model.set_makeup(image)
	actors[id] = model
	return model

func seek(shot_index: int, local_frame: int) -> void:
	if film == null or film.data.shots.is_empty():
		return
	shot_index = clampi(shot_index,0,film.data.shots.size()-1)
	var shot: Dictionary = film.data.shots[shot_index]
	local_frame = clampi(local_frame,0,int(shot.frames)-1)
	var absolute := local_frame
	for i in shot_index:
		absolute += int(film.data.shots[i].frames)
	var seconds := float(absolute)/Movie.FPS
	var sample := film.sample(shot_index,local_frame)
	for id in actors:
		actors[id].visible = sample.actors.has(id)
	for id in sample.actors:
		var model := _actor(id)
		model.show()
		_pose(model,sample.actors[id],sample.actors,seconds)
	var lens: Dictionary = sample.camera
	camera.fov = lens.fov
	camera.transform = Transform3D(Basis(lens.rotation),lens.position)
	var subject: Variant = actors.get(lens.get("actor",""))
	if subject != null and subject.visible:
		var eye: Vector3 = subject.position+Vector3.UP*(1.22*subject.visual.scale.y)
		if lens.mode == "pov":
			# The virtual lens sits inside the operator's head. Their co-stars see the prop.
			var face: Vector3 = subject.visual.global_basis.z.normalized()
			var direction := face
			var target_id: String = sample.actors[subject.resident_id].get("look_at","")
			if sample.actors.has(target_id):
				var target: Vector3 = sample.actors[target_id].position+Vector3.UP
				if eye.distance_squared_to(target) > .001:
					direction = eye.direction_to(target)
			var up := Vector3.FORWARD if absf(direction.dot(Vector3.UP)) > .999 else Vector3.UP
			camera.look_at_from_position(eye+face*.12,eye+face*.12+direction,up)
			subject.hide()
		elif lens.mode == "follow" and eye.distance_squared_to(camera.position) > .001:
			camera.look_at(eye)
	environment_at(shot,seconds)
	for model in actors.values():
		if model.visible:
			resident_clipping.update_resident(model,editor,0.0)
	_display_captions(sample.dialogue)

func environment_at(shot: Dictionary, seconds: float) -> void:
	water.set_shader_parameter("movie_time",seconds)
	var set_: Dictionary = film.data.set
	var hour: float = shot.get("hour",set_.time)
	if hour != lighting_hour:
		lighting_hour = hour
		var amount: float = set_.light
		if shot.has("hour"):
			amount = smoothstep(-.2,.38,Neighborhood.TownSky.solar_direction(hour).y)
			if set_.rain:
				amount *= .67
		neighborhood.update_sky(hour,1.0,set_.rain,true,water)
		neighborhood.set_daylight(amount)
		editor.set_window_daylight(neighborhood.sun,amount)
		editor.update_automatic_room_lights({},amount)
	editor.show_roofs(shot.get("roofs",false))
	editor.show_story(shot.get("story",-1))
	if shot.get("story",-1) >= 0 and not shot.get("roofs",false):
		var walls := {}
		for actor in actors.values():
			if actor.visible:
				editor.covering_walls(actor.position+Vector3.UP*.6,camera.basis.z,walls)
		editor.set_wall_cutaways(walls)
	elif not editor.lowered_walls.is_empty():
		editor.set_wall_cutaways({})

func _pose(model: Resident, key: Dictionary, all: Dictionary, seconds: float) -> void:
	var style: String = key.get("pose","Stand")
	var walking := style == "Walk"
	model.position = key.position
	model.visual_base.position.y = editor.walking_rise(model.position)
	model.visual.rotation.y = key.yaw
	model.visual.position = Vector3.ZERO
	model.sitting = style == "Sit"
	model.rest_phase = seconds * (11.0 if walking else 2.1)
	model.blink_clock = seconds+float(absi(hash(model.resident_id))%100)*.028
	for arm in model.arms:
		arm.scale = Vector3.ONE
		arm.rotation = Vector3.ZERO
	model.animate_walk(walking,0.0)
	if model.expression != key.get("expression",0):
		model.set_expression(key.get("expression",0))
	match style:
		"Wave":
			model.arms[1].rotation = Vector3(-1.72,.1,.55+.35*sin(seconds*11))
		"Point":
			model.arms[0].rotation = Vector3(-1.72,-.12,-.16)
		"Talk":
			model.head_joint.rotation.x += sin(seconds*8)*.052
			model.arms[1].rotation.x = -.83-.10*sin(seconds*7)
		"Hold camera":
			model.arms[0].rotation = Vector3(-1.7,.24,-.10)
			model.arms[1].rotation = Vector3(-1.72,-.24,.10)
	var other: Variant = all.get(key.get("look_at",""))
	if other != null:
		var toward: Vector3 = other.position-model.position
		if toward.length_squared() > .001:
			model.head_joint.rotation.y = clampf(wrapf(atan2(toward.x,toward.z)-key.yaw,-PI,PI),-.87,.87)
	var prop: String = key.get("prop","None")
	if style == Watering.POSE and key.pose_elapsed < Watering.SECONDS and not film.data.set.rain:
		_prop(model,Watering.POSE)
		_water_planter(model,props[model.resident_id].node,key.pose_elapsed)
		return
	if style == "Hold camera" and prop == "None":
		prop = "Camera"
	_prop(model,prop)

func _water_planter(model: Resident, prop: Node3D, elapsed: float) -> void:
	var facing := Basis(Vector3.UP,model.visual.rotation.y+.38)
	var expected := model.visual.global_position+facing.z*.80+Vector3.UP*.45
	var target := Transform3D(facing,expected)
	var side := -1.0
	var nearest := .45*.45
	for slot: Dictionary in editor.planter_cells.values():
		var box: Node3D = slot.target
		var outward := box.global_basis.z.normalized()*float(slot.face)
		var gap := expected.distance_squared_to(box.global_position)
		if gap < nearest and outward.dot(model.position-box.global_position) >= .48:
			nearest = gap
			target = box.global_transform
			side = float(slot.face)
	Watering.pose(model,prop,target,side,elapsed)

func _prop(model: Resident, name_: String) -> void:
	var id := model.resident_id
	if props.has(id):
		if props[id].label == name_:
			return
		props[id].node.free()
		props.erase(id)
	if name_ == "None":
		return
	if name_ == Watering.POSE:
		props[id] = {"node":Watering.make_prop(model.visual),"label":name_}
		return
	var mount := Node3D.new()
	model.arms[0].get_child(0).add_child(mount)
	mount.position = Vector3(-.38,.39,.15)
	props[id] = {"node":mount,"label":name_}
	match name_:
		"Mandarin":
			Art.oval(mount,Vector3.ZERO,Vector3(.18,.16,.18),"ed9534")
			Art.oval(mount,Vector3(.024,.078,0),Vector3(.08,.012,.03),"6d9447")
		"Cup":
			Art.disc(mount,Vector3.ZERO,Vector3(.14,.17,.14),"f5c4a7")
			Art.disc(mount,Vector3.UP*.086,Vector3(.125,.008,.125),"875648")
		"Letter":
			Art.box(mount,Vector3.ZERO,Vector3(.23,.15,.018),"fff1d1")
			Art.oval(mount,Vector3(0,0,.012),Vector3(.038,.035,.009),"ce6954")
		"Camera":
			Art.clay_block(mount,Vector3.ZERO,Vector3(.29,.18,.16),"344342")
			var lens := Art.disc(mount,Vector3(0,0,.10),Vector3(.115,.078,.115),"233338")
			lens.rotation.x = PI/2
			Art.box(mount,Vector3(-.095,.108,-.02),Vector3(.065,.034,.049),"ddab77")

func _label(index: int) -> Label:
	if index < labels.size():
		return labels[index]
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var box := StyleBoxFlat.new()
	box.bg_color = Color(.12,.095,.09,.86)
	box.set_corner_radius_all(8)
	for side in [SIDE_TOP,SIDE_BOTTOM,SIDE_LEFT,SIDE_RIGHT]:
		box.set_content_margin(side,6)
	label.add_theme_stylebox_override("normal",box)
	captions.add_child(label)
	labels.append(label)
	return label

func _display_captions(lines: Array) -> void:
	for label in labels:
		label.hide()
	var view := Vector2(get_viewport().get_visible_rect().size)
	if view.x <= 1 or view.y <= 1:
		return
	var safe := Rect2(view.x*.075,view.y*.08,view.x*.85,view.y*.78)
	var font_size := maxi(12,roundi(minf(view.x,view.y)*.042))
	var bottom := safe.end.y
	var used: Array[Rect2] = []
	for i in lines.size():
		var cue: Dictionary = lines[i]
		var label := _label(i)
		var speaker: Variant = actors.get(cue.get("actor",""))
		var bubble: bool = cue.style == "bubble" and speaker != null and speaker.visible
		var anchor := Vector2.ZERO
		if bubble:
			var head: Vector3 = speaker.visual.global_position + Vector3.UP*(1.62*speaker.visual.scale.y)
			anchor = camera.unproject_position(head)
			bubble = not camera.is_position_behind(head) and Rect2(Vector2.ZERO,view).has_point(anchor)
		var text: String = cue.text
		if not bubble and speaker != null:
			text = speaker.resident_name+" · "+text
		label.text = text
		label.add_theme_font_size_override("font_size",font_size)
		var style := label.get_theme_stylebox("normal") as StyleBoxFlat
		style.bg_color = Color("fff1dbee") if bubble else Color("281f22df")
		label.add_theme_color_override("font_color",Color("382d2a") if bubble else Color.WHITE)
		var line_width := label.get_theme_font("font").get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
		var w := clampf(line_width+20,36.0,safe.size.x*(.72 if bubble else 1.0))
		label.size = Vector2(w,0)
		var h := label.get_minimum_size().y
		label.size = Vector2(w,h)
		var pos := anchor-Vector2(w*.5,h+font_size*.26) if bubble else Vector2((view.x-w)*.5,bottom-h)
		pos = pos.clamp(safe.position,(safe.end-label.size).max(safe.position))
		for placed in used:
			if Rect2(pos,label.size).intersects(placed):
				pos.y = maxf(safe.position.y,placed.position.y-h-4)
		label.position = pos
		label.show()
		used.append(Rect2(pos,label.size))
		if not bubble:
			bottom = pos.y-4

func walk_path(from: Vector3, to: Vector3) -> Array[Vector3]:
	if routes == null:
		routes = Routes.new(editor)
	return routes.route(from,to,{},[],true)
