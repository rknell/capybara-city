extends Node3D

const Art = preload("res://scripts/toy_art.gd")
const Editor = preload("res://scripts/plot_editor.gd")
var environment := Environment.new()
var sun := DirectionalLight3D.new()

func assemble() -> void:
	environment.background_mode = Environment.BG_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	sun.rotation_degrees = Vector3(-62, -28, 0)
	sun.light_cull_mask = Editor.OUTDOOR_LIGHT_LAYER
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 35
	add_child(sun)
	set_daylight(1.0)

	var size := Vector2(Editor.WORLD.size)*Editor.STEP
	var center := Editor.ORIGIN + Vector3(Editor.WORLD.get_center().x*Editor.STEP,0,Editor.WORLD.get_center().y*Editor.STEP)
	Art.box(self, center+Vector3(0,-.70,0), Vector3(size.x,1.0,size.y), "be8464")
	Art.box(self, center+Vector3(0,-.27,0), Vector3(size.x,.42,size.y), "88a165")
	Art.box(self, center+Vector3(0,-.075,0), Vector3(size.x-.04,.15,size.y-.04), "a9be79")

func set_daylight(amount: float) -> void:
	environment.background_color = Color("30374e").lerp(Color("f9e7cd"),amount)
	environment.ambient_light_color = Color("abbbe9").lerp(Color("fff1de"),amount)
	environment.ambient_light_energy = lerpf(.13,.23,amount)
	sun.light_color = Color("b4c7fa").lerp(Color("fff0cf"),amount)
	sun.light_energy = lerpf(.22,1.13,amount)
