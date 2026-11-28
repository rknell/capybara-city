extends Node3D

const Art = preload("res://scripts/toy_art.gd")
const Editor = preload("res://scripts/plot_editor.gd")
func assemble() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("f9e7cd")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("fff1de")
	environment.ambient_light_energy = 0.54
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-62, -28, 0)
	sun.light_color = Color("fff0cf")
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 35
	add_child(sun)

	var size := Vector2(Editor.WORLD.size)*Editor.STEP
	var center := Editor.ORIGIN + Vector3(Editor.WORLD.get_center().x*Editor.STEP,0,Editor.WORLD.get_center().y*Editor.STEP)
	Art.box(self, center+Vector3(0,-.70,0), Vector3(size.x,1.0,size.y), "be8464")
	Art.box(self, center+Vector3(0,-.27,0), Vector3(size.x,.42,size.y), "88a165")
	Art.box(self, center+Vector3(0,-.075,0), Vector3(size.x-.04,.15,size.y-.04), "a9be79")
