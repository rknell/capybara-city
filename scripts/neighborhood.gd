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
	var grass := Art.box(self, center+Vector3(0,-.075,0), Vector3(size.x-.04,.15,size.y-.04), "90a26e")
	var meadow := Art.clay_material("90a26e").duplicate() as StandardMaterial3D
	var texture := NoiseTexture2D.new()
	texture.width = 256
	texture.height = 256
	texture.seamless = true
	var noise := FastNoiseLite.new()
	noise.frequency = .035
	texture.noise = noise
	var colors := Gradient.new()
	colors.colors = PackedColorArray([Color("c6c9a4"),Color("f9f6e1")])
	texture.color_ramp = colors
	meadow.albedo_texture = texture
	meadow.uv1_scale = Vector3.ONE*.15
	grass.material_override = meadow

func set_daylight(amount: float) -> void:
	var sunset := 1.0-absf(amount-.48)/.52
	environment.background_color = Color("393046").lerp(Color("eacdb9"),amount)
	environment.fog_light_color = environment.background_color
	environment.ambient_light_color = Color("aaaabd").lerp(Color("dfd6cf"),amount)
	environment.ambient_light_energy = lerpf(.22,.34,amount)
	sun.light_color = Color("bcc1e6").lerp(Color("ffe6c5"),amount).lerp(Color("ff9f60"),sunset*.76)
	sun.light_energy = lerpf(.17,.85,amount)


func update_sky(time: float, hour_length: float, raining: bool, force := false) -> void:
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
	Landscape.pond_water.set_shader_parameter("sunset_direction",solar_direction)
	Landscape.pond_water.set_shader_parameter("sunset_glint",dusk * smoothstep(-.13,.02,light_y) if not raining else 0.0)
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
