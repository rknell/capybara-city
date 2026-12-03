extends SceneTree
const City = preload("res://marketing/steam/tools/marketing_city.gd")
const Town = preload("res://scripts/town.gd")
var city: City
var viewport: SubViewport

func _initialize() -> void:
	call_deferred("run")

func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var result := viewport.get_texture().get_image().save_png("res://marketing/steam/assets/screenshots/"+name+".png")
	if result != OK:
		quit(1)
	print("Saved "+name)

func frame_city(size: float, at: Vector2i) -> void:
	var town := city.town
	var target := town.editor.center(at)
	town.camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	town.camera.size = size
	town.camera.look_at_from_position(target+Town.OVERHEAD_OFFSET.rotated(Vector3.UP,.15),target)

func run() -> void:
	viewport = SubViewport.new()
	viewport.size = Vector2i(2560,1440)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var stage := Control.new()
	viewport.add_child(stage)
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	city = City.new()
	stage.add_child(city)
	city.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	city.set_process(false)
	# Keep residential roofs, while showing the furnished public venues and visitors.
	for area: Rect2i in city.roofs:
		for id: String in city.town.editor.structures:
			var site: Dictionary = city.town.editor.structures[id]
			if site.type != Town.Facilities.HOME and area.has_point(site.cell):
				city.roofs[area].hide()

	# Queue real service interactions, alongside residents walking through the square.
	for feature in [1,2,3,4,5,6]:
		for index: int in city.CAST.get(feature,[]):
			city._order(feature,city.town.residents[index])
	city._keep_square_moving()
	await create_timer(7).timeout
	city.town.set_process(false)
	frame_city(28.0,Vector2i(0,7))
	city.town.home.game_time = 14*city.town.home.HOUR
	city.town._update_daylight(true)
	await shot("city-01-full-landscaped-day")
	frame_city(22.0,Vector2i(3,7))
	await shot("city-02-busy-neighbourhood")
	city.town.set_physics_process(false)
	city.town.home.game_time = 18.6*city.town.home.HOUR
	city.town._update_daylight(true)
	for fixtures: Array in city.town.editor.room_fixtures.values():
		for key: Vector4i in fixtures:
			city.town.editor.fixture_light(key).visible = true
	frame_city(28.0,Vector2i(0,7))
	await shot("city-03-full-landscaped-evening")
	frame_city(21.0,Vector2i(3,7))
	await shot("city-04-glowing-gardens")
	quit()
