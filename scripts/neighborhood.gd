extends Node3D

const Art = preload("res://scripts/toy_art.gd")
const TownSky = preload("res://scripts/town_sky.gd")
const Landscape = preload("res://scripts/landscape_art.gd")
const Editor = preload("res://scripts/plot_editor.gd")
var environment := Environment.new()
var sun := DirectionalLight3D.new()
var sky_material := ShaderMaterial.new()
var solar_direction := TownSky.solar_direction(8.0)
var lunar_direction := Vector3.DOWN
var sky_time := -INF
var postcard_scenery: Node3D
var forest_bounds: Dictionary[Vector2i,AABB] = {}
var forest_batches: Dictionary[MultiMesh, Dictionary] = {}

func assemble() -> void:
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky_material.shader = TownSky.RENDERING
	sky_material.set_shader_parameter("sun_radius",TownSky.SUN_RADIUS)
	sky_material.set_shader_parameter("sun_horizon",TownSky.sun_horizon_y())
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_density = .83
	environment.fog_sky_affect = 0.0
	environment.fog_depth_begin = 13.0
	environment.fog_depth_end = 52.0
	environment.fog_depth_curve = 1.3
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	sun.rotation_degrees = Vector3(-43, -27, 0)
	sun.light_cull_mask = Editor.OUTDOOR_LIGHT_LAYER
	sun.shadow_enabled = true
	sun.shadow_blur = 2.3
	sun.directional_shadow_max_distance = 35
	add_child(sun)
	set_daylight(1.0)

	var size := Vector2(Editor.WORLD.size)*Editor.STEP
	var center := Editor.ORIGIN + Vector3(Editor.WORLD.get_center().x*Editor.STEP,0,Editor.WORLD.get_center().y*Editor.STEP)
	Art.box(self, center+Vector3(0,-.70,0), Vector3(size.x,1.0,size.y), "be8464")
	Art.box(self, center+Vector3(0,-.27,0), Vector3(size.x,.42,size.y), "88a165")
	var grass := Art.box(self, center+Vector3(0,-.075,0), Vector3(size.x-.04,.15,size.y-.04), "8b976c")
	var meadow := Art.clay_material("8b976c").duplicate() as StandardMaterial3D
	var texture := NoiseTexture2D.new()
	texture.width = 256
	texture.height = 256
	texture.seamless = true
	var noise := FastNoiseLite.new()
	noise.frequency = .035
	texture.noise = noise
	var colors := Gradient.new()
	colors.colors = PackedColorArray([Color("d2d1b8"),Color("eeebdb")])
	texture.color_ramp = colors
	meadow.albedo_texture = texture
	meadow.uv1_scale = Vector3.ONE*.15
	grass.material_override = meadow

func grow_forest(editor: Editor, clearing := Rect2i()) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 34619
	var groves := FastNoiseLite.new()
	groves.seed = 34619
	groves.frequency = .075
	var blossoms := FastNoiseLite.new()
	blossoms.seed = 8219
	blossoms.frequency = .11
	var plants := {"Tree":{},"Pine tree":{},"Cherry blossom":{}}
	var ground_cover := ["Mossy boulder","Twin boulders","Broadleaf fern","Meadow grass",
		"Meadow daisies","Olive shrub","Wild rose thicket","Wild violets"]
	for style: String in ground_cover:
		plants[style] = {}
	for x in range(Editor.WORLD.position.x,Editor.WORLD.end.x,2):
		for z in range(Editor.WORLD.position.y,Editor.WORLD.end.y,2):
			var tile := Vector2i(x+rng.randi_range(0,1),z+rng.randi_range(0,1))
			var position := Vector2(tile)
			var density := smoothstep(-.30,.37,groves.get_noise_2dv(position))
			var roll := rng.randf()
			if roll > .22+.75*density:
				continue
			var style := "Tree"
			if roll > .79*density:
				style = ground_cover[posmod(hash(tile),ground_cover.size())]
			elif blossoms.get_noise_2dv(position) > .28:
				style = "Cherry blossom"
			elif rng.randf() < .22:
				style = "Pine tree"
			var offset := Vector3(rng.randf_range(-.23,.23),0,rng.randf_range(-.23,.23))
			var at := Editor.center(tile)+offset*(.30 if style in Landscape.NATURAL else 1.0)
			var size := rng.randf_range(.72,1.18)
			var basis := Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled_local(Vector3(size,size*rng.randf_range(.85,1.08),size))
			plants[style][tile] = Transform3D(basis,at)
	for style: String in plants:
		var sample := Node3D.new()
		Landscape.draw(sample,style,false)
		var mesh := ArrayMesh.new()
		var surfaces := {}
		for part: MeshInstance3D in sample.get_children():
			for source in part.mesh.get_surface_count():
				var paint: Material = part.material_override if part.material_override else part.mesh.surface_get_material(source)
				if not surfaces.has(paint):
					var surface := SurfaceTool.new()
					surface.begin(Mesh.PRIMITIVE_TRIANGLES)
					surface.set_material(woodland_paint(paint,style))
					surfaces[paint] = surface
				surfaces[paint].append_from(part.mesh,source,part.transform)
		for surface: SurfaceTool in surfaces.values():
			surface.commit(mesh)
		sample.free()
		var batch := MultiMesh.new()
		batch.resource_name = style
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = mesh
		batch.instance_count = plants[style].size()
		var grove := MultiMeshInstance3D.new()
		grove.multimesh = batch
		add_child(grove)
		forest_batches[batch] = plants[style]
	editor.layout_changed.connect(refresh_forest.bind(editor,clearing))
	refresh_forest(editor,clearing)

func woodland_paint(original: StandardMaterial3D, style: String) -> StandardMaterial3D:
	if style in Landscape.NATURAL:
		return original
	var color := original.albedo_color
	if color == Color("9d674b"):
		color = Color("815944")
	elif style == "Cherry blossom":
		color = color.lerp(Color("df9290"),.20)
	else:
		color = color.lerp(Color("65784d"),.40)
	return Art.clay_material(color.to_html(false))

func refresh_forest(editor: Editor, clear_area := Rect2i()) -> void:
	# Derive clearing from the current layout so load and undo restore the same trees.
	forest_bounds.clear()
	var developed := editor.roof_at(0).duplicate()
	for key: Vector4i in editor.pieces:
		var tile := Vector2i(key.y,key.z)
		if key.w == 0 or (key.w == 1 and editor.pieces[key][0] in Landscape.NATURAL):
			developed[tile] = true
		elif key.w in [2,3]:
			developed[tile] = true
			developed[tile-(Vector2i.RIGHT if key.w == 2 else Vector2i.DOWN)] = true
	for batch: MultiMesh in forest_batches:
		var trees: Dictionary = forest_batches[batch]
		var visible_count := 0
		var bounds := batch.mesh.get_aabb()
		for tile: Vector2i in trees:
			if clear_area.has_point(tile) or developed.has(tile) or editor.occupied_cells.has(tile) or editor.building_owner_at.has(tile) \
					or editor.asphalt.has(tile) or editor.sidewalks.has(tile):
				continue
			var pose: Transform3D = trees[tile]
			forest_bounds[tile] = pose*bounds
			batch.set_instance_transform(visible_count,pose)
			visible_count += 1
		batch.visible_instance_count = visible_count

func set_daylight(amount: float) -> void:
	var sunset := 1.0-absf(amount-.48)/.52
	environment.background_color = Color("393046").lerp(Color("eacdb9"),amount)
	environment.fog_light_color = environment.background_color
	environment.ambient_light_color = Color("aaaabd").lerp(Color("dfd6cf"),amount)
	environment.ambient_light_energy = lerpf(.22,.34,amount)
	sun.light_color = Color("bcc1e6").lerp(Color("ffe6c5"),amount).lerp(Color("ff9f60"),sunset*.76)
	sun.light_energy = lerpf(.17,.85,amount)


func update_sky(time: float, hour_length: float, raining: bool, force := false, water_material: ShaderMaterial = null) -> void:
	var hour := fposmod(time/hour_length,24.0)
	# Update the sinking edge of the disc every frame through the final shot.
	if not force and absf(sky_time-time) < .85 and absf(hour-TownSky.SUNSET_HOUR) > .26:
		return
	sky_time = time
	var hours := time/hour_length
	var phase := TownSky.phase_at(hours/24.0)
	solar_direction = TownSky.solar_direction(hour)
	lunar_direction = TownSky.lunar_direction(hour,phase)
	var light_y := solar_direction.y
	var day := smoothstep(-.14,.34,light_y)
	var dusk := (1.0-smoothstep(.08,.56,absf(light_y)))*smoothstep(-.25,-.08,light_y)
	sky_material.set_shader_parameter("sun_direction",solar_direction)
	sky_material.set_shader_parameter("moon_direction",lunar_direction)
	sky_material.set_shader_parameter("moon_phase",phase)
	sky_material.set_shader_parameter("daylight",day)
	sky_material.set_shader_parameter("dusk",dusk)
	sky_material.set_shader_parameter("stars_visible",1.0-smoothstep(-.35,-.10,light_y))
	sky_material.set_shader_parameter("cloud",.85 if raining else 0.0)
	var water := water_material if water_material != null else Landscape.pond_water
	water.set_shader_parameter("sunset_direction",solar_direction)
	water.set_shader_parameter("sunset_glint",dusk * smoothstep(-.13,.02,light_y) if not raining else 0.0)
	var light := lunar_direction if light_y < -.17 and lunar_direction.y > .14 else solar_direction
	if light.y < .21:
		light = Vector3(light.x,.31,light.z).normalized()
	sun.look_at(-light)

func set_postcard_scenery(enabled: bool) -> void:
	if enabled and postcard_scenery == null:
		build_postcard_scenery()
	if postcard_scenery != null:
		postcard_scenery.visible = enabled
	environment.fog_enabled = enabled

func build_postcard_scenery() -> void:
	postcard_scenery = Node3D.new()
	postcard_scenery.name = "PostcardTreeLine"
	add_child(postcard_scenery)
	var size := Vector2(Editor.WORLD.size)*Editor.STEP
	var center := Editor.ORIGIN+Vector3(Editor.WORLD.get_center().x*Editor.STEP,0,Editor.WORLD.get_center().y*Editor.STEP)
	var meadow := Art.box(postcard_scenery,center+Vector3.DOWN*.21,Vector3(size.x+92,.12,size.y+92),"788660")
	meadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rng := RandomNumberGenerator.new()
	rng.seed = 18374
	var boughs := {}
	var sample := Node3D.new()
	for side in 4:
		var along := Vector3.RIGHT if side%2 == 0 else Vector3.BACK
		var outward := Vector3.FORWARD.rotated(Vector3.UP,side*PI/2.0)
		var length := size.x if side%2 == 0 else size.y
		var edge := (size.y if side%2 == 0 else size.x)*.5
		for row in 2:
			var count := ceili(length/(3.7 if row == 0 else 4.2))
			for index in count:
				var t := (index+.5)/count-.5
				var at := center + Vector3.DOWN*.14+outward*(edge+2+row*4.4+rng.randf_range(-1.4,1.65)) \
					+ along*(length*t + rng.randf_range(-1.2,1.2))
				var height := rng.randf_range(1.55+row*.38,2.95+row*.52)
				var basis := Basis(Vector3.UP,rng.randf_range(0.0,TAU)).scaled_local(Vector3.ONE*height)
				var pose := Transform3D(basis,at)
				var style: String = "Pine tree" if rng.randf() < .31 else "Tree"
				Landscape.draw_tree(sample,style)
				for mesh: MeshInstance3D in sample.get_children():
					var material := mesh.material_override
					if not boughs.has(material):
						var surface := SurfaceTool.new()
						surface.begin(Mesh.PRIMITIVE_TRIANGLES)
						boughs[material] = surface
					boughs[material].append_from(mesh.mesh,0,pose*mesh.transform)
					mesh.free()
	sample.free()
	var forest := ArrayMesh.new()
	for material: Material in boughs:
		var batch: SurfaceTool = boughs[material]
		batch.set_material(material)
		batch.commit(forest)
	var canopy := MeshInstance3D.new()
	canopy.name = "SculptedTreeLine"
	canopy.mesh = forest
	canopy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	postcard_scenery.add_child(canopy)
