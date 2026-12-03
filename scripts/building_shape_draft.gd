extends MeshInstance3D

const Editor = preload("res://scripts/plot_editor.gd")

var tiles := {}
var original := {}
var history: Array[Dictionary] = []
var brush := "Add space"
var panning := false

func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.no_depth_test = true
	material.render_priority = 2
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hide()

func start(existing: Dictionary) -> void:
	original = existing
	tiles = existing
	brush = "Add space"
	panning = false
	history.clear()
	show()
	display(tiles)

func stroke(first: Vector2i, last: Vector2i, tap: bool, starter_size: Vector2i, trimming: bool) -> Dictionary:
	var rect := Rect2i(first.min(last), (last-first).abs()+Vector2i.ONE)
	if not trimming and tap and tiles.is_empty():
		rect = Rect2i(first,starter_size)
	var result := tiles.duplicate()
	for x in range(rect.position.x,rect.end.x):
		for z in range(rect.position.y,rect.end.y):
			var tile := Vector2i(x,z)
			if trimming:
				result.erase(tile)
			else:
				result[tile] = true
	return result

func accept(candidate: Dictionary) -> void:
	if tiles != candidate:
		history.push_back(tiles)
		tiles = candidate

func undo() -> void:
	if not history.is_empty():
		tiles = history.pop_back()
	display(tiles)

func display(candidate: Dictionary, valid := true, access := {}) -> void:
	if candidate.is_empty() and tiles.is_empty() and original.is_empty():
		mesh = null
		return
	var drawing := ImmediateMesh.new()
	drawing.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var fill := Color("45ceb05e") if valid else Color("ff765f80")
	var rim := Color("137e70ed") if valid else Color("a43728ed")
	var step := Editor.STEP
	var half := step*.5
	for cell: Vector2i in candidate:
		var center := Editor.center(cell)+Vector3.UP*.12
		draw_quad(drawing,center,Vector3.RIGHT*(half-.014),Vector3.BACK*(half-.014),fill)
		for side: Vector2i in Editor.STEPS:
			if candidate.has(cell+side):
				continue
			var outward := Vector3(side.x,0,side.y)
			var along := Vector3(-side.y,0,side.x)*half
			var edge := center+outward*half
			draw_quad(drawing,edge+Vector3.UP*.12,along,Vector3.UP*.12,rim)
			draw_quad(drawing,edge+Vector3.UP*.24,along,outward*.035,rim)
	for tile: Vector2i in access.get("path",[]):
		var center := Editor.center(tile)+Vector3.UP*.15
		draw_quad(drawing,center,Vector3.RIGHT*half*.8,Vector3.BACK*half*.8,Color("6cd9ffdb") if valid else fill)
	if access.has("door"):
		var door: Vector4i = access.door
		var across := Vector3.RIGHT if door.w == 2 else Vector3.BACK
		var along := Vector3.BACK if door.w == 2 else Vector3.RIGHT
		var center := Editor.center(Vector2i(door.y,door.z))-across*half+Vector3.UP*.14
		var gold := Color("ffd46b")
		draw_quad(drawing,center,along*half*.72,across*.065,gold)
		for side in [-1,1]:
			draw_quad(drawing,center+along*half*.67*side+Vector3.UP*.27,along*.035,Vector3.UP*.27,gold)
		draw_quad(drawing,center+Vector3.UP*.54,along*half*.72,Vector3.UP*.035,gold)
	# The existing house stays in place until confirmed. Mark cut-away tiles on top of it.
	var previous := original if valid else tiles
	for cell: Vector2i in previous:
		if not candidate.has(cell):
			var center := Editor.center(cell)+Vector3.UP*.13
			var slash := Vector3(1,0,1)*half*.8
			draw_quad(drawing,center,slash,Vector3(1,0,-1)*.04,Color("c54a3ef0"))
			draw_quad(drawing,center,Vector3(-slash.x,0,slash.z),Vector3(1,0,1)*.04,Color("c54a3ef0"))
	drawing.surface_end()
	mesh = drawing

func draw_quad(drawing: ImmediateMesh, at: Vector3, a: Vector3, b: Vector3, colour: Color) -> void:
	drawing.surface_set_color(colour)
	for vertex: Vector3 in [at-a-b,at+a-b,at+a+b,at-a-b,at+a+b,at-a+b]:
		drawing.surface_add_vertex(vertex)
