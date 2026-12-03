extends SceneTree
## Render existing game scenes and models. No user saves are loaded or changed.
const Showcase = preload("res://scripts/title_city.gd")
const Resident = preload("res://scripts/resident.gd")
const FONT = preload("res://assets/plot/sign-editor/DejaVuSerif.ttf")
const OUT = "res://marketing/steam/assets/"
var canvas: SubViewport
var stage: Control
var city: Showcase

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Use a rendering display driver, not --headless.")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(OUT + "screenshots")
	DirAccess.make_dir_recursive_absolute(OUT + "capsules")
	canvas = SubViewport.new()
	canvas.size = Vector2i(1920,1080)
	canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(canvas)
	stage = Control.new()
	canvas.add_child(stage)
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	city = Showcase.new()
	stage.add_child(city)
	city.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await create_timer(3).timeout
	# These are staged in-engine scene candidates, separated from ordinary gameplay.
	for index in [1,2,4,6]:
		city.show_district(index)
		await create_timer(4).timeout
		await save_image("screenshots/scene-%02d.png" % index)
	quit()

func save_image(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var result := canvas.get_texture().get_image().save_png(OUT + filename)
	if result != OK:
		printerr("Failed to save " + filename)
		quit(1)
	print("Saved " + filename)

