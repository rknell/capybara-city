extends Node3D

signal layout_changed
signal christmas_season_changed
const OPENINGS := ["Door","Window"]

const FacilityArt = preload("res://scripts/facility_art.gd")
const HomeArt = preload("res://scripts/home_art.gd")
const Landscape = preload("res://scripts/landscape_art.gd")
const Facilities = preload("res://scripts/facilities.gd")
const Christmas = preload("res://scripts/christmas_art.gd")
const Art = preload("res://scripts/toy_art.gd")
const FLOOR_COLORS := {
	"Oak floor": "cc9a73", "Tile floor": "b8d5c6", "Honey floor": "eac07b",
	"Peach floor": "e6a887", "Rose floor": "d895a3", "Lilac floor": "b9a3cf",
	"Sky floor": "9cbdd7", "Mint floor": "9dcbab", "Olive floor": "9fa66b",
	"Cocoa floor": "96735f", "Slate floor": "788da3", "Ivory floor": "eadfca"
}
const WALL_COLORS := {
	"Wall": "edbc99", "Sage wall": "a2bba2", "Cream wall": "f3dfb3",
	"Honey wall": "efca7b", "Peach wall": "f2a790", "Rose wall": "dc99ad",
	"Lilac wall": "c1abd5", "Sky wall": "a2c4de", "Mint wall": "a9d3bd",
	"Olive wall": "a9ac71", "Cocoa wall": "ad876f", "Slate wall": "8096ae",
	"Ivory wall": "f7eedc"
}
const PATTERNS := [
	"Orange Bath", "Daisy Meadow", "Lily Pond", "Berry Picnic", "Stargazers",
	"Rain Pals", "Clover Nap", "Beach Day", "Honey Bees", "Party Caps"
]
const WALL_FINISHES := [
	"Wall", "Sage wall", "Cream wall", "Honey wall", "Peach wall", "Rose wall",
	"Lilac wall", "Sky wall", "Mint wall", "Olive wall", "Cocoa wall", "Slate wall", "Ivory wall"
] + PATTERNS
const FLOOR_FINISHES := [
	"Oak floor", "Tile floor", "Honey floor", "Peach floor", "Rose floor", "Lilac floor",
	"Sky floor", "Mint floor", "Olive floor", "Cocoa floor", "Slate floor", "Ivory floor"
]
const WALLS := WALL_FINISHES + OPENINGS
const ORIGIN := Vector3(-2.62, 0, -4.87)
const WORLD := Rect2i(-35,-24,76,60)
const STEPS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const STREETS := ["Road","Crosswalk"]
const PAVING := ["Path"] + STREETS
const STANDS := ["Fast food cart","Grocery stand",Facilities.BOBA_CART]
const NONE := Vector4i(-1,0,0,0)
const SHOP_FIXTURES := ["Grocery shelf","Register","Trolley return"]
const COUNTERTOP_LAYER := 6
const RUG_LAYER := 7
const COUNTERTOP_OFFSET := Vector4i(0,0,0,COUNTERTOP_LAYER-1)
const PERSISTENT_PIECES := ["Bed","Raised bed",Facilities.CROP_BED] + Facilities.FRIDGES + STANDS
const MAKEUP_POSTERS := ["Lipstick poster","Blush poster","Eyeshadow poster","Mascara poster",
	"Nail polish poster","Makeup brushes poster","Lip gloss poster","Skin care poster"]
const WALL_DECOR := Christmas.WALL_DECOR + MAKEUP_POSTERS
const POSTER_TEXTURES := [
	preload("res://assets/plot/makeup-posters/lipstick.webp"),
	preload("res://assets/plot/makeup-posters/blush.webp"),
	preload("res://assets/plot/makeup-posters/eyeshadow.webp"),
	preload("res://assets/plot/makeup-posters/mascara.webp"),
	preload("res://assets/plot/makeup-posters/nail-polish.webp"),
	preload("res://assets/plot/makeup-posters/makeup-brushes.webp"),
	preload("res://assets/plot/makeup-posters/lip-gloss.webp"),
	preload("res://assets/plot/makeup-posters/skin-care.webp"),
]
const CATALOG := {
	"Floor": ["Path"] + FLOOR_FINISHES,
	"Walls": OPENINGS + WALL_FINISHES + MAKEUP_POSTERS,
	"Appliances": Facilities.FRIDGES + Facilities.COUNTERS + Facilities.SINKS + Facilities.KITCHEN_APPLIANCES + Facilities.LAUNDRY_APPLIANCES + SHOP_FIXTURES + Facilities.APPLIANCES,
	"Furniture": ["Bed","Table",Facilities.SIDE_TABLE,"Chair","Plant",Facilities.FERN,"Salon chair","Mirror"] + Facilities.WARDROBES + Facilities.TVS + Facilities.RUGS + Facilities.BATHTUBS + Facilities.LAMPS + Facilities.LIGHTS + Facilities.COUCHES + Facilities.FURNITURE,
	"Outdoors": Facilities.PLAY_EQUIPMENT + STREETS + ["Fast food cart",Facilities.BOBA_CART,"Bench","Pond","Grocery stand","Water",Facilities.WARM_POOL,Facilities.DELIVERY_DRONE] + Landscape.ITEMS,
	"Christmas": Christmas.DECOR
}
const TOOLS := CATALOG["Floor"] + CATALOG["Walls"] + CATALOG["Appliances"] + CATALOG["Furniture"] + CATALOG["Outdoors"] + Christmas.DECOR
const WALLPAPER = preload("res://assets/plot/capybara-wallpaper.png")
var wallpaper_materials := {}
var wallpaper_face := QuadMesh.new()
var poster_materials := {}
var nodes := {}
var sushi_loops := {}
var sushi_plates := Node3D.new()
var lowered_walls := {}
var highlighted := NONE
var deletion := {}
var outline := ShaderMaterial.new()
var footprint := PlaneMesh.new()
var footprint_material := ShaderMaterial.new()
const STEP := 0.8
var pieces := {}
var structures := {}
var history: Array[Dictionary] = []
var models := Node3D.new()
var grid := Node3D.new()
var preview := Node3D.new()
var path := "user://plots.cfg"
var sidewalks := {}
var asphalt := {}
var crossings := {}
var road_axes := {}
var road_bends := {}
var shoulder_nodes := {}
var deletion_area := Rect2i()
var sidewalk_layer := Node3D.new()
var occupied_cells := {}
var rug_cells := {}
var road_drag_axis := -1
var road_preview_fits := false
var tool := "Oak floor"
var filling := false
var turns := 0
var target := NONE
var stroke: Array[Vector4i] = []
var point := Vector3.ZERO
var moving := false
var source_key := NONE
var has_point := false
var status := "Tap a grid square"
var save_ok := true
var christmas_unlocked := false
var christmas_season := false
var christmas_placements := {}
var calendar_month := func() -> int: return Time.get_date_dict_from_system().month
var calendar_check_in := 1.0

func _ready() -> void:
	christmas_season = calendar_month.call() in [11,12]
	var shader := Shader.new()
	shader.code = "shader_type spatial; render_mode unshaded, cull_front, world_vertex_coords; void vertex(){VERTEX += normalize(NORMAL)*0.028;} void fragment(){ALBEDO=vec3(1.0,0.21,0.06);}"
	outline.shader = shader
	var marker := Shader.new()
	marker.code = """
		shader_type spatial;
		render_mode unshaded, depth_draw_never;
		instance uniform vec4 tint : source_color = vec4(1.0);
		void fragment() {
			vec2 edge = min(UV, 1.0 - UV);
			ALBEDO = tint.rgb;
			ALPHA = min(edge.x, edge.y) < 0.065 ? 0.92 : 0.4;
		}
	"""
	footprint.size = Vector2(.79,.79)
	footprint_material.shader = marker
	footprint.material = footprint_material
	for layer in [models, sidewalk_layer, grid, preview,sushi_plates]:
		add_child(layer)
	var cfg := ConfigFile.new()
	var err := cfg.load(path)
	if err == OK:
		var saved = cfg.get_value("world","pieces",cfg.get_value("plots","pieces",{}))
		var legacy := not cfg.has_section("world")
		if saved is Dictionary:
			for key in saved:
				var item = saved[key]
				if not (key is Vector4i and key.x in ([0,1] if legacy else [0]) and item is Array and item.size() in [2,3] and item[0] in TOOLS and item[1] is int):
					save_ok = false
					continue
				if item[0] in PERSISTENT_PIECES and item.size() == 2:
					item = item + ["legacy:%d:%d:%d" % [key.x,key.y,key.z]]
				if item[0] == "Register" and item.size() == 2:
					item = item + [key.x if legacy else new_register_id()]
				if item.size() == 3 and not ((item[0] in PERSISTENT_PIECES and item[2] is String) or (item[0] == "Register" and item[2] is int) or (item[0] == Facilities.EXAM_TABLE and item[2] == "wide")):
					save_ok = false
					continue
				var at := Vector4i(0,key.y+8*key.x,key.z,key.w)
				if item[0] in Christmas.DECOR:
					christmas_placements[at] = item
				else:
					pieces[at] = item
		else:
			save_ok = false
		var saved_christmas = cfg.get_value("world","christmas",{})
		if saved_christmas is Dictionary:
			for key in saved_christmas:
				var item = saved_christmas[key]
				if key is Vector4i and key.x == 0 and item is Array and item.size() == 2 and item[0] in Christmas.DECOR and item[1] is int:
					christmas_placements[key] = item
				else:
					save_ok = false
		else:
			save_ok = false
		var saved_structures = cfg.get_value("world","structures",{})
		if saved_structures is Dictionary:
			for id in saved_structures:
				var structure = saved_structures[id]
				if id is String and structure is Dictionary and structure.get("type") in Facilities.TYPES and structure.get("cell") is Vector2i and WORLD.has_point(structure.cell):
					structures[id] = structure
				else:
					save_ok = false
		else:
			save_ok = false
	elif err != ERR_FILE_NOT_FOUND:
		save_ok = false
	for key: Vector4i in pieces.keys():
		var item: Array = pieces[key]
		if key.w == 1 and item[0] in Facilities.KITCHEN_APPLIANCES:
			pieces[key+COUNTERTOP_OFFSET] = item
			pieces[key] = [Facilities.COUNTERS[0],item[1]]
	redraw(true)

func _process(delta: float) -> void:
	calendar_check_in -= delta
	if calendar_check_in <= 0:
		calendar_check_in = 1.0
		refresh_christmas_season()

func refresh_christmas_season() -> void:
	var in_season: bool = calendar_month.call() in [11,12]
	if in_season == christmas_season:
		return
	christmas_season = in_season
	cancel()
	pieces = pieces.duplicate()
	for key: Vector4i in christmas_placements:
		if pieces.get(key) == christmas_placements[key]:
			pieces.erase(key)
	redraw()
	layout_changed.emit()
	christmas_season_changed.emit()

func clear(layer: Node3D) -> void:
	for child in layer.get_children():
		layer.remove_child(child)
		child.queue_free()

static func cell_at(world: Vector3) -> Vector2i:
	var local := (world-ORIGIN)/STEP
	return Vector2i(floori(local.x),floori(local.z))

static func center(cell: Vector2i) -> Vector3:
	return ORIGIN + Vector3(cell.x+.5,0,cell.y+.5)*STEP

static func edge_key(a: Vector2i, b: Vector2i) -> Vector4i:
	return Vector4i(0,maxi(a.x,b.x),maxi(a.y,b.y),2 if a.x != b.x else 3)

static func indoor_areas(layout: Dictionary, sites: Dictionary) -> Dictionary:
	var enclosed := {}
	var finished := {}
	var rooms: Array[Dictionary] = []
	if not layout.keys().any(is_wall_layer):
		return {"enclosed":enclosed,"finished":finished,"rooms":rooms}
	var bounds := WORLD.grow(1)
	var visited := {}
	# The padded border connects the outdoor tiles around the island.
	wall_enclosure(bounds.position,bounds,layout,visited)
	var starts: Array[Vector2i] = []
	for key: Vector4i in layout:
		if key.w == 0 and layout[key][0] in FLOOR_FINISHES:
			starts.append(Vector2i(key.y,key.z))
	for site: Dictionary in sites.values():
		starts.append(site.cell)
	for start in starts:
		if visited.has(start):
			continue
		var inside := wall_enclosure(start,bounds,layout,visited)
		for cell in inside:
			enclosed[cell] = inside
		if inside.all(func(cell: Vector2i): return layout.get(Vector4i(0,cell.x,cell.y,0),[""])[0] in FLOOR_FINISHES):
			var tiles := {}
			rooms.append(tiles)
			for cell in inside:
				tiles[cell] = true
				finished[cell] = tiles
	# Doors between finished rooms let them function as one household.
	for key: Vector4i in layout:
		if layout[key][0] != "Door":
			continue
		var cell := Vector2i(key.y,key.z)
		var a: Dictionary = finished.get(cell,{})
		var b: Dictionary = finished.get(cell-(Vector2i.RIGHT if key.w == 2 else Vector2i.DOWN),{})
		if a.is_empty() or b.is_empty() or is_same(a,b):
			continue
		for tile: Vector2i in b:
			a[tile] = true
			finished[tile] = a
		rooms.erase(b)
	return {"enclosed":enclosed,"finished":finished,"rooms":rooms}

static func wall_enclosure(start: Vector2i, bounds: Rect2i, layout: Dictionary, visited: Dictionary) -> Array[Vector2i]:
	var queue: Array[Vector2i] = [start]
	visited[start] = true
	for cell in queue:
		for step: Vector2i in STEPS:
			var neighbor := cell+step
			if bounds.has_point(neighbor) and not visited.has(neighbor) and not layout.has(edge_key(cell,neighbor)):
				visited[neighbor] = true
				queue.append(neighbor)
	return queue

func open() -> void:
	cancel()
	if grid.get_child_count() > 0:
		grid.show()
		return
	var shader := Shader.new()
	shader.code = """
		shader_type spatial;
		render_mode unshaded, depth_draw_never;
		uniform vec2 dimensions;
		void fragment() {
			vec2 cell = UV * dimensions;
			vec2 distance_to_line = abs(fract(cell - 0.5) - 0.5);
			vec2 coverage = 1.0 - smoothstep(vec2(0.008), fwidth(cell) + 0.008, distance_to_line);
			ALBEDO = vec3(0.16, 0.22, 0.10);
			ALPHA = max(coverage.x, coverage.y) * 0.26;
		}
	"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("dimensions",Vector2(WORLD.size))
	var plane := PlaneMesh.new()
	plane.size = Vector2(WORLD.size)*STEP
	var overlay := MeshInstance3D.new()
	overlay.mesh = plane
	overlay.material_override = material
	overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	overlay.position = ORIGIN + Vector3(WORLD.get_center().x*STEP,.087,WORLD.get_center().y*STEP)
	grid.add_child(overlay)
	grid.show()

func cancel() -> void:
	deletion_area = Rect2i()
	for key: Vector4i in deletion:
		set_outline(key,null)
	deletion.clear()
	if nodes.has(source_key):
		nodes[source_key].show()
		var attachment := source_key+COUNTERTOP_OFFSET
		if source_key.w == 1 and nodes.has(attachment):
			nodes[attachment].show()
	highlight(NONE)
	moving = false
	source_key = NONE
	reset_preview()

func reset_preview() -> void:
	stroke.clear()
	road_drag_axis = -1
	has_point = false
	target = NONE
	clear(preview)
	status = "Tap a grid square"

func aim(world: Vector3) -> void:
	if tool == "Road":
		start_road(world)
		return
	reset_preview()
	var local: Vector3 = (world - ORIGIN) / STEP
	var x := floori(local.x)
	var z := floori(local.z)
	if not WORLD.has_point(Vector2i(x,z)):
		status = "Choose a square on the island"
		return
	point = world
	has_point = true
	if tool == "Crosswalk":
		var road: Vector2i = asphalt.get(Vector2i(x,z),Vector2i(x,z))
		if not road_axes.has(road) or not crossing_fits(road,road_axes[road]):
			status = "Choose a straight stretch with sidewalks on both sides"
			return
		target = Vector4i(0,road.x,road.y,0)
		draw_piece(preview,target,[tool,road_axes[road]],true)
		status = "Preview · Crosswalk"
		return

	var layer := 0 if tool in ["Water",Facilities.WARM_POOL] or tool in CATALOG["Floor"] else 1
	if tool in Facilities.RUGS:
		layer = RUG_LAYER
	var support_key := Vector4i(0,x,z,1)
	var support: Array = pieces.get(support_key,["",0])
	if tool in Facilities.KITCHEN_APPLIANCES or (tool == Facilities.FERN and supports_surface_item(support[0],tool)):
		layer = COUNTERTOP_LAYER
	if tool in WALLS or tool in WALL_DECOR:
		if absf(local.x-x-.5) > absf(local.z-z-.5):
			layer = 2
			x += int(local.x-x > .5)
		else:
			layer = 3
			z += int(local.z-z > .5)
	if tool in WALL_DECOR:
		aim_wall_decor(Vector4i(0,x,z,layer))
		return
	target = Vector4i(0,x,z,layer)
	if layer == 0 and not ground_accepts(Vector2i(x,z)):
		target = NONE
		status = "Choose clear ground for water" if tool in ["Water",Facilities.WARM_POOL] else "Choose a tile off the road"
		return
	if is_wall_layer(target) and not wall_fits(target):
		target = NONE
		status = "This wall needs clear space"
		return
	if tool in OPENINGS and not is_wall(target):
		target = NONE
		status = "Place a %s on an existing wall" % tool.to_lower()
		return
	var item := [tool,turns]
	if tool == Facilities.EXAM_TABLE:
		item.append("wide")
	if layer in [1,RUG_LAYER]:
		var valid := fits(target,item)
		for cell: Vector2i in cells(target,item):
			var tile := MeshInstance3D.new()
			tile.mesh = footprint
			tile.position = ORIGIN+Vector3((cell.x+.5)*STEP,.095,(cell.y+.5)*STEP)
			tile.set_instance_shader_parameter("tint",Color("6be4ae") if valid else Color("fc846e"))
			preview.add_child(tile)
		if not valid:
			target = NONE
			status = "This rug needs clear flooring without walls or other rugs" if layer == RUG_LAYER else "This piece needs clear space"
			return
	if layer == COUNTERTOP_LAYER:
		if not fits(target,item):
			if tool == Facilities.FERN:
				status = "This surface already has an item"
			else:
				status = "This kitchen bench already has an appliance" if support[0] in Facilities.COUNTERS else "Place this appliance on a kitchen bench"
			target = NONE
			return
		item[1] = posmod(turns+support[1],4)
		item.append(surface_height(support[0]))
	elif moving and source_key.w == COUNTERTOP_LAYER and layer == 1:
		item[1] = posmod(turns+pieces[source_key-COUNTERTOP_OFFSET][1],4)
	if filling and (tool in FLOOR_FINISHES or tool in WALL_FINISHES):
		preview_fill(target)
	else:
		var carries_item := moving and source_key.w == 1 and pieces.has(source_key+COUNTERTOP_OFFSET)
		if tool in Facilities.COUNTERS:
			item.append(counter_connections(target,turns,source_key))
		elif tool in ["Café table","Dining table"]:
			item.append(carries_item)
		draw_piece(preview,target,item,true)
		if carries_item:
			draw_piece(preview,target+COUNTERTOP_OFFSET,moved_surface_item(turns)+[surface_height(tool)],true)
		status = "Preview · " + tool

func aim_wall_decor(wall: Vector4i) -> void:
	if wall.w in [4,5]:
		wall.w -= 2
	if not is_wall_layer(wall) or not valid_wall_decor(tool,pieces.get(wall,[""])[0]):
		status = "Choose a solid wall" if tool in MAKEUP_POSTERS else "Choose a wall or shopfront"
		return
	target = wall + Vector4i(0,0,0,2)
	draw_piece(preview,target,[tool,turns],true)
	status = "Preview · " + tool

func rotate_piece() -> void:
	if tool == "Road":
		var axis := road_drag_axis if road_drag_axis >= 0 else turns % 2
		turns = 1 if axis == 0 else 2
		road_drag_axis = turns % 2
		if target != NONE:
			extend_road(point)
		if target == NONE or road_preview_fits:
			status = "Road · %s" % ("North–south" if turns == 1 else "East–west")
		return
	if tool in WALL_DECOR:
		turns = (turns+1)%2
		if target != NONE:
			clear(preview)
			aim_wall_decor(target)
		status = "Rotate · Switch wall face"
		return
	turns = (turns+1)%4
	if has_point:
		aim(point)
	if not has_point or target != NONE:
		status = "%s · %d°" % [tool,turns*90]

func rotate_in_place() -> void:
	if not moving:
		return
	var item: Array = pieces[source_key].duplicate()
	item[1] = (item[1]+1)%4
	if source_key.w in [1,RUG_LAYER] and not fits(source_key,item):
		status = "This piece needs clear space to rotate"
		return
	var key := source_key
	var next := pieces.duplicate()
	next[key] = item
	if key.w == 1 and pieces.has(key+COUNTERTOP_OFFSET):
		next[key+COUNTERTOP_OFFSET] = moved_surface_item(item[1])
	apply(next)
	if pieces[key] == item:
		grab(key)
		status = "%s · %d°" % [tool,turns*90]

func draw_wall_run(first: Vector3, last: Vector3) -> void:
	aim(first)
	if target == NONE:
		return
	var start: Vector3 = (first - ORIGIN)/STEP
	var end: Vector3 = (last - ORIGIN)/STEP
	var a := Vector2i(floori(start.x),floori(start.z))
	var b := Vector2i(clampi(floori(end.x),WORLD.position.x,WORLD.end.x-1),clampi(floori(end.z),WORLD.position.y,WORLD.end.y-1))
	var low := Vector2i(mini(a.x,b.x),mini(a.y,b.y))
	var high := Vector2i(maxi(a.x,b.x)+1,maxi(a.y,b.y)+1)
	if a == b:
		stroke.append(target)
		return
	var closed := a.x != b.x and a.y != b.y
	if closed or a.x == b.x:
		for z in range(low.y,high.y):
			stroke.append(Vector4i(0,low.x if closed else roundi(start.x),z,2))
			if closed:
				stroke.append(Vector4i(0,high.x,z,2))
	if closed or a.y == b.y:
		for x in range(low.x,high.x):
			stroke.append(Vector4i(0,x,low.y if closed else roundi(start.z),3))
			if closed:
				stroke.append(Vector4i(0,x,high.y,3))
	for edge in stroke:
		if not wall_fits(edge):
			reset_preview()
			status = "This wall needs clear space"
			return
	target = stroke[0]
	clear(preview)
	for edge in stroke:
		draw_piece(preview,edge,[tool,0],true)
	status = "Preview · %d wall sections" % stroke.size()

func preview_fill(start: Vector4i) -> void:
	stroke.clear()
	clear(preview)
	target = NONE
	var finish: String = pieces.get(start,["",0])[0]
	if is_wall_layer(start) and finish not in WALL_FINISHES:
		status = "Choose an existing wall to fill"
		return
	if finish in PAVING:
		status = "Choose grass or flooring to fill"
		return
	target = start
	stroke.append(start)
	if start.w == 0:
		var visited := {start:true}
		for key in stroke:
			var cell := Vector2i(key.y,key.z)
			if finish.is_empty() and not WORLD.grow(-1).has_point(cell):
				target = NONE
				stroke.clear()
				status = "Enclose the grass with walls before filling"
				return
			for direction in [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]:
				var next: Vector2i = cell + direction
				var candidate := Vector4i(0,next.x,next.y,0)
				var edge := Vector4i(0,maxi(cell.x,next.x),maxi(cell.y,next.y),2 if cell.x != next.x else 3)
				if WORLD.has_point(next) and not asphalt.has(next) and not pieces.has(edge) and not visited.has(candidate) and pieces.get(candidate,["",0])[0] == finish:
					visited[candidate] = true
					stroke.append(candidate)
	else:
		for key in stroke:
			var ends := wall_ends(key)
			for candidate: Vector4i in pieces:
				if is_wall_layer(candidate) and candidate not in stroke and pieces[candidate][0] == finish:
					var other := wall_ends(candidate)
					if other[0] in ends or other[1] in ends:
						stroke.append(candidate)
	for key in stroke:
		draw_piece(preview,key,[tool,0],true)
	status = "Fill preview · %d %s" % [stroke.size(),"tiles" if start.w == 0 else "wall sections"]

func wall_ends(key: Vector4i) -> Array[Vector2i]:
	var start := Vector2i(key.y,key.z)
	return [start,start + (Vector2i.DOWN if key.w == 2 else Vector2i.RIGHT)]

func paint_area(first: Vector3, last: Vector3) -> void:
	aim(first)
	if target.x < 0:
		return
	var end: Vector3 = (last - ORIGIN)/STEP
	var x2 := clampi(floori(end.x),WORLD.position.x,WORLD.end.x-1)
	var z2 := clampi(floori(end.z),WORLD.position.y,WORLD.end.y-1)
	clear(preview)
	for x in range(mini(target.y,x2),maxi(target.y,x2)+1):
		for z in range(mini(target.z,z2),maxi(target.z,z2)+1):
			if not ground_accepts(Vector2i(x,z)):
				continue
			var key := Vector4i(0,x,z,0)
			stroke.append(key)
			draw_piece(preview,key,[tool,0],true)
	status = "Preview · %d tiles" % stroke.size()

func start_road(world: Vector3) -> void:
	reset_preview()
	var start := cell_at(world)
	if not WORLD.has_point(start) or not road_cell_clear(start):
		status = "Choose clear ground for the road"
		return
	target = Vector4i(0,start.x,start.y,0)
	has_point = true
	if turns != 0:
		road_drag_axis = turns % 2
	extend_road(world)

func extend_road(world: Vector3) -> void:
	if target == NONE:
		return
	point = world
	var start := Vector2i(target.y,target.z)
	var end := cell_at(world).clamp(WORLD.position,WORLD.end-Vector2i.ONE)
	var delta := end-start
	if road_drag_axis < 0 and delta != Vector2i.ZERO:
		road_drag_axis = int(absi(delta.y) > absi(delta.x))
	var axis := maxi(0,road_drag_axis)
	var direction := Vector2i.RIGHT if axis == 0 else Vector2i.DOWN
	var length := delta[axis]
	stroke.clear()
	for offset in range(absi(length)+1):
		var cell := start + direction*offset*signi(length)
		if not road_cell_clear(cell):
			break
		stroke.append(Vector4i(0,cell.x,cell.y,0))
	preview_road()

func road_cell_clear(cell: Vector2i) -> bool:
	var key := Vector4i(0,cell.x,cell.y,0)
	return not occupied_cells.has(cell) and (not pieces.has(key) or pieces[key][0] in STREETS)

func street_axis(cell: Vector2i, centers: Dictionary) -> int:
	var horizontal := centers.has(cell+Vector2i.LEFT) or centers.has(cell+Vector2i.RIGHT)
	var vertical := centers.has(cell+Vector2i.UP) or centers.has(cell+Vector2i.DOWN)
	if horizontal or vertical:
		return 2 if horizontal and vertical else int(vertical)
	return posmod(centers[cell],2)

func street_bend(cell: Vector2i, centers: Dictionary) -> Vector2i:
	var neighbors := Vector2i.ZERO
	var count := 0
	for direction: Vector2i in STEPS:
		if centers.has(cell+direction):
			neighbors += direction
			count += 1
	return neighbors if count == 2 else Vector2i.ZERO

func preview_road() -> void:
	clear(preview)
	var centers := road_axes.duplicate()
	var affected := {}
	for key in stroke:
		var cell := Vector2i(key.y,key.z)
		centers[cell] = maxi(0,road_drag_axis)
		affected[cell] = true
		for direction: Vector2i in STEPS:
			var neighbor := cell+direction
			if road_axes.has(neighbor) and not affected.has(neighbor):
				affected[neighbor] = false
	road_preview_fits = true
	for cell: Vector2i in affected:
		var key := Vector4i(0,cell.x,cell.y,0)
		var axis := street_axis(cell,centers)
		var bend := street_bend(cell,centers) if axis == 2 else Vector2i.ZERO
		if not affected[cell] and axis == road_axes[cell] and bend == road_bends.get(cell,Vector2i.ZERO):
			continue
		draw_piece(preview,key,["Road",axis,bend],true)
		if bend != Vector2i.ZERO:
			var outside := cell-bend
			if WORLD.has_point(outside) and road_cell_clear(outside):
				draw_road_corner(preview,outside,bend,.082)
			else:
				road_preview_fits = false
		for direction in STEPS:
			if (axis == 0 and direction.x != 0) or (axis == 1 and direction.y != 0):
				continue
			var lane: Vector2i = cell+direction
			if not WORLD.has_point(cell+direction*2) or not road_cell_clear(lane):
				road_preview_fits = false
	status = "Preview · %d road sections" % stroke.size() if road_preview_fits else "The road needs three clear tiles across"

func cells(key: Vector4i, item: Array) -> Array[Vector2i]:
	var start := Vector2i(key.y,key.z)
	var result: Array[Vector2i] = [start]
	var forward: Vector2i = [Vector2i.DOWN,Vector2i.RIGHT,Vector2i.UP,Vector2i.LEFT][posmod(item[1],4)]
	var side := Vector2i(forward.y,-forward.x)
	if key.w == RUG_LAYER:
		var size := Facilities.rug_size(item[0])
		for y in size.y:
			for x in size.x:
				if x != 0 or y != 0:
					result.append(start+side*x+forward*y)
	elif item[0] == "Bed" or (item[0] == Facilities.EXAM_TABLE and item.size() == 3):
		result.append(start+forward)
	elif item[0] in Facilities.PLAY_EQUIPMENT:
		var size := FacilityArt.Playground.footprint(item[0])
		for x in size.x:
			for z in size.y:
				if x != 0 or z != 0:
					result.append(start+side*x+forward*z)
	elif item[0] in ["Bench","Pond","Two-player cabinet",Facilities.CROP_BED] + STANDS + Facilities.COUCHES:
		result.append(start+side)
		if item[0] in ["Pond",Facilities.CROP_BED]:
			result.append_array([start+forward,start+forward+side])
	return result

static func supports_surface_item(support: String, item: String) -> bool:
	if item == Facilities.FERN:
		return support in Facilities.COUNTERS or Facilities.TABLETOP_HEIGHTS.has(support)
	return item in Facilities.KITCHEN_APPLIANCES and support in Facilities.COUNTERS

static func surface_height(support: String) -> float:
	return Facilities.TABLETOP_HEIGHTS.get(support,HomeArt.COUNTER_HEIGHT)

func fits(key: Vector4i, item: Array, ignored_piece := source_key) -> bool:
	if key.w == COUNTERTOP_LAYER:
		return supports_surface_item(pieces.get(key-COUNTERTOP_OFFSET,[""])[0],item[0]) and (not pieces.has(key) or key == ignored_piece)
	var footprint_cells := cells(key,item)
	if key.w == RUG_LAYER:
		return rug_floor_fits(footprint_cells,pieces) and footprint_cells.all(
			func(cell): return rug_cells.get(cell,ignored_piece) == ignored_piece)
	for cell in footprint_cells:
		if not WORLD.has_point(cell):
			return false
		if asphalt.has(cell) or (occupied_cells.has(cell) and occupied_cells[cell] != ignored_piece):
			return false
		for step: Vector2i in STEPS:
			if cell+step in footprint_cells and pieces.has(edge_key(cell,cell+step)):
				return false
	return true

func rug_floor_fits(tiles: Array[Vector2i], layout: Dictionary) -> bool:
	for cell in tiles:
		if not WORLD.has_point(cell) or layout.get(Vector4i(0,cell.x,cell.y,0),[""])[0] not in FLOOR_FINISHES:
			return false
		for step in [Vector2i.RIGHT,Vector2i.DOWN]:
			if cell+step in tiles and layout.has(edge_key(cell,cell+step)):
				return false
	return true

func ground_accepts(cell: Vector2i) -> bool:
	return not asphalt.has(cell) and (tool not in ["Water",Facilities.WARM_POOL] or not occupied_cells.has(cell)
		or pieces.get(occupied_cells[cell],[""])[0] in ["Water",Facilities.WARM_POOL])

func wall_fits(key: Vector4i) -> bool:
	var cell := Vector2i(key.y,key.z)
	var previous := cell - (Vector2i.RIGHT if key.w == 2 else Vector2i.DOWN)
	return (not occupied_cells.has(cell) or occupied_cells[cell] != occupied_cells.get(previous)) \
		and (not rug_cells.has(cell) or rug_cells[cell] != rug_cells.get(previous))

static func valid_wall_decor(item: String, support: String) -> bool:
	return support in WALL_FINISHES or (item in Christmas.WALL_DECOR and (support == "Window" or (support == "Door" and item == Christmas.LIGHTS)))

func commit(type := "", anchor := Vector2i.ZERO) -> String:
	if tool in Christmas.DECOR:
		refresh_christmas_season()
		if not christmas_unlocked or not christmas_season:
			return ""
	if target.x < 0 or (tool in OPENINGS and not is_wall(target)):
		return ""
	if target.w == COUNTERTOP_LAYER and not fits(target,[tool,turns]):
		return ""
	var next := pieces.duplicate()
	if tool == "Road":
		if not road_preview_fits:
			return ""
		for key in stroke:
			if not next.has(key):
				next[key] = ["Road",maxi(0,road_drag_axis)]
	elif tool == "Crosswalk":
		var cell := Vector2i(target.y,target.z)
		if not road_axes.has(cell) or not crossing_fits(cell,road_axes[cell]):
			return ""
		next[target] = ["Crosswalk",next[target][1]]
	else:
		var item := [tool,turns]
		if moving:
			if not pieces.has(source_key):
				return ""
			item = pieces[source_key].duplicate()
			item[1] = turns
			next.erase(source_key)
			if source_key.w == 1 and pieces.has(source_key+COUNTERTOP_OFFSET):
				next.erase(source_key+COUNTERTOP_OFFSET)
				next[target+COUNTERTOP_OFFSET] = moved_surface_item(turns)
			elif source_key.w == COUNTERTOP_LAYER and target.w == 1:
				item[1] = posmod(turns+pieces[source_key-COUNTERTOP_OFFSET][1],4)
		elif tool in PERSISTENT_PIECES:
			item.append(new_piece_id())
		elif tool == "Register":
			item.append(new_register_id())
		if tool == Facilities.EXAM_TABLE and item.size() == 2:
			item.append("wide")
		if target.w == COUNTERTOP_LAYER:
			item[1] = posmod(turns+pieces[target-COUNTERTOP_OFFSET][1],4)
		next[target] = item
		for edge in stroke:
			next[edge] = [tool,turns]
	if next != pieces:
		if not type.is_empty():
			return designate(type,anchor,next)
		var next_structures := structures
		if tool in WALL_FINISHES and structures.values().any(func(site): return site.type == Facilities.HOME):
			if pieces.get(target,[""])[0] in ["","Door"] or stroke.any(func(key): return pieces.get(key,[""])[0] in ["","Door"]):
				next_structures = refit_homes(indoor_areas(pieces,structures),next)
		apply(next,false,next_structures)
	return ""

func new_piece_id() -> String:
	return Crypto.new().generate_random_bytes(12).hex_encode()

func moved_surface_item(support_turn: int) -> Array:
	var item: Array = pieces[source_key+COUNTERTOP_OFFSET].duplicate()
	item[1] = posmod(item[1]+support_turn-pieces[source_key][1],4)
	return item

func new_register_id() -> int:
	return 2 + ((randi() & 0x3fffffff) << 32) + randi()

func is_wall(key: Vector4i) -> bool:
	return pieces.has(key) and pieces[key][0] in WALL_FINISHES

static func is_wall_layer(key: Vector4i) -> bool:
	return key.w in [2,3,4,5]

func pick(camera: Camera3D, at: Vector2) -> Vector4i:
	var origin := camera.project_ray_origin(at)
	var direction := camera.project_ray_normal(at)
	var best := INF
	var result := NONE
	for key: Vector4i in nodes:
		if not nodes[key].visible:
			continue
		for part in nodes[key].get_children():
			if not part is MeshInstance3D:
				continue
			var local: Transform3D = part.global_transform.affine_inverse()
			var hit = part.get_aabb().intersects_ray(local * origin, local.basis * direction)
			if hit != null:
				if key.w == RUG_LAYER:
					var point_on_rug: Vector3 = part.transform * hit
					var radii := (Vector2(Facilities.rug_size(pieces[key][0]))*STEP-Vector2(.06,.06))/2
					if (Vector2(point_on_rug.x,point_on_rug.z)/radii).length_squared() > 1.0:
						continue
				var distance := origin.distance_to(part.global_transform * Vector3(hit))
				if distance < best:
					best = distance
					result = key
	if result == NONE:
		var ground = Plane(Vector3.UP,.08).intersects_ray(origin,direction)
		if ground != null:
			var cell: Vector2i = cell_at(ground)
			if asphalt.has(cell):
				var road: Vector2i = asphalt[cell]
				return Vector4i(0,road.x,road.y,0)
	return result

func covering_walls(point: Vector3, direction: Vector3, walls: Dictionary) -> void:
	var end := point + direction * ((1.24-point.y)/maxf(.075,direction.y))
	var first := cell_at(point)
	var last := cell_at(end)
	for x in range(mini(first.x,last.x),maxi(first.x,last.x)+2):
		for z in range(mini(first.y,last.y),maxi(first.y,last.y)+2):
			for layer in [2,3]:
				var key := Vector4i(0,x,z,layer)
				if walls.has(key) or not pieces.has(key):
					continue
				var wall: Node3D = nodes[key]
				for part in wall.get_children():
					if not part is MeshInstance3D:
						continue
					var full: Transform3D = part.get_meta("full_wall_transform",part.transform)
					var inverse := (wall.global_transform*full).affine_inverse()
					if part.get_aabb().intersects_segment(inverse*point,inverse*end) != null:
						walls[key] = true
						break

func set_wall_cutaways(walls: Dictionary) -> void:
	for key: Vector4i in lowered_walls.keys():
		var wall = lowered_walls[key]
		if is_instance_valid(wall):
			if walls.has(key) and nodes.get(key) == wall:
				continue
			for part in wall.get_children():
				if part.has_meta("full_wall_transform"):
					part.transform = part.get_meta("full_wall_transform")
					part.remove_meta("full_wall_transform")
		lowered_walls.erase(key)
	for key: Vector4i in walls:
		if lowered_walls.has(key):
			continue
		var wall: Node3D = nodes[key]
		# Collision bodies and the wall grid stay at their original height.
		for part in wall.get_children():
			if part is MeshInstance3D:
				part.set_meta("full_wall_transform",part.transform)
				part.transform = part.transform.scaled(Vector3(1,.22,1))
				if part.name == &"DoorLintel":
					# Keep the doorway readable from above as a threshold between the jambs.
					part.position.y = .03
					part.scale = Vector3(.80,.025,.30)
		lowered_walls[key] = wall
	for key: Vector4i in nodes:
		if key.w in [4,5]:
			nodes[key].visible = not walls.has(key-Vector4i(0,0,0,2))

func highlight(key: Vector4i) -> void:
	if highlighted == key:
		return
	if not deletion.has(highlighted):
		set_outline(highlighted,null)
	set_outline(key,outline)
	highlighted = key

func set_outline(key: Vector4i, material: Material) -> void:
	if nodes.has(key):
		for part in nodes[key].get_children():
			if part is MeshInstance3D:
				part.material_overlay = material

func grab(key: Vector4i) -> void:
	cancel()
	if key.w in [1,4,5,COUNTERTOP_LAYER,RUG_LAYER] and pieces.has(key):
		moving = true
		source_key = key
		tool = pieces[key][0]
		turns = pieces[key][1]
		if key.w == COUNTERTOP_LAYER:
			turns = posmod(turns-pieces[key-COUNTERTOP_OFFSET][1],4)
		highlight(key)
		status = "Drag to a clear square"

func mark_for_deletion(key: Vector4i) -> void:
	if pieces.has(key) and not deletion.has(key):
		deletion[key] = true
		set_outline(key,outline)
		status = "%d selected for demolition" % deletion.size()

func preview_demolition(first: Vector3, last: Vector3) -> void:
	cancel()
	var start := cell_at(first)
	var end := cell_at(last)
	var upper_left := Vector2i(mini(start.x,end.x),mini(start.y,end.y))
	var lower_right := Vector2i(maxi(start.x,end.x),maxi(start.y,end.y))
	var area := Rect2i(upper_left,lower_right-upper_left+Vector2i.ONE).intersection(WORLD)
	if not area.has_area():
		return
	select_demolition(area)
	var box := MeshInstance3D.new()
	box.mesh = footprint
	box.scale = Vector3(area.size.x,1,area.size.y) * (STEP / .79)
	box.position = center(area.position) + Vector3(area.size.x-1,0,area.size.y-1)*STEP/2 + Vector3.UP*.095
	box.set_instance_shader_parameter("tint",Color("fc846e"))
	preview.add_child(box)
	status = "%d × %d tiles · %d pieces selected" % [area.size.x,area.size.y,deletion.size()]

func select_demolition(area: Rect2i) -> void:
	deletion_area = area
	for key: Vector4i in pieces:
		var selected_cells := cells(key,pieces[key])
		var cell := Vector2i(key.y,key.z)
		if is_wall_layer(key):
			selected_cells.append(cell - (Vector2i.RIGHT if key.w % 2 == 0 else Vector2i.DOWN))
		if selected_cells.any(area.has_point):
			mark_for_deletion(key)
	for cell: Vector2i in asphalt:
		if area.has_point(cell):
			var road: Vector2i = asphalt[cell]
			mark_for_deletion(Vector4i(0,road.x,road.y,0))

func demolish(key: Vector4i) -> void:
	if pieces.has(key):
		cancel()
		deletion[key] = true
		demolish_stroke()

func demolish_stroke() -> void:
	if deletion.is_empty():
		cancel()
		return
	var tapped: Vector4i = deletion.keys()[0]
	var floor_tap: bool = not deletion_area.has_area() and tapped.w == 0 and pieces[tapped][0] in FLOOR_FINISHES
	var before := {}
	var removed := {}
	if deletion_area.has_area() or floor_tap:
		before = indoor_areas(pieces,structures)
		var protected := {}
		for site: Dictionary in structures.values():
			if site.type != Facilities.HOME and site.type not in Facilities.OUTDOOR_VENUES:
				for cell: Vector2i in footprint_at(before,site.cell):
					protected[cell] = true
		# Older grocery layouts can have a register without a structure designation.
		for key: Vector4i in pieces:
			if key.w == 1 and pieces[key][0] == "Register":
				for cell: Vector2i in footprint_at(before,Vector2i(key.y,key.z)):
					protected[cell] = true
		var tile := Vector2i(tapped.y,tapped.z)
		var area := Rect2i(tile,Vector2i.ONE) if floor_tap else deletion_area
		for cell: Vector2i in before.enclosed:
			if area.has_point(cell) and not protected.has(cell):
				removed[cell] = true
		if floor_tap and not removed.is_empty():
			select_demolition(area)

	var next := pieces.duplicate()
	for key: Vector4i in deletion:
		if not deletion_area.has_area() and next[key][0] == "Crosswalk":
			next[key] = ["Road",next[key][1]]
		else:
			next.erase(key)
	var next_structures := structures
	if not removed.is_empty():
		for cell: Vector2i in before.enclosed:
			if deletion_area.has_point(cell):
				continue
			for step: Vector2i in STEPS:
				var neighbor := cell+step
				if not deletion_area.has_point(neighbor) or (before.enclosed.has(neighbor) and not removed.has(neighbor)):
					continue
				var edge := edge_key(cell,neighbor)
				var old_wall: Array = pieces.get(edge,["",0])
				if removed.has(neighbor) and neighbor in footprint_at(before,cell) and old_wall[0] not in WALL_FINISHES:
					next[edge] = ["Wall",0]
				elif pieces.has(edge):
					next[edge] = old_wall
					var decor := edge+Vector4i(0,0,0,2)
					if pieces.has(decor):
						next[decor] = pieces[decor]
		next_structures = refit_homes(before,next,removed)
	apply(next,false,next_structures)
	if not deletion.is_empty():
		var failure := status
		cancel()
		status = failure

static func footprint_at(areas: Dictionary, cell: Vector2i):
	if areas.finished.has(cell):
		return areas.finished[cell]
	return areas.enclosed.get(cell,[])

func refit_homes(before: Dictionary, next: Dictionary, removed := {}) -> Dictionary:
	var result := structures.duplicate()
	var after := indoor_areas(next,structures)
	var furnishings := {}
	for key: Vector4i in next:
		if key.w in [1,COUNTERTOP_LAYER]:
			var cell := Vector2i(key.y,key.z)
			furnishings[cell] = furnishings.get(cell,0)+1
	for id: String in structures:
		var site: Dictionary = structures[id]
		if site.type != Facilities.HOME:
			continue
		var anchor: Vector2i = site.cell
		var previous = footprint_at(before,anchor)
		if previous.is_empty():
			continue
		if not removed.is_empty() and not removed.keys().any(func(tile): return tile in previous):
			continue
		var checked := {}
		var best := anchor
		var best_count := -1
		for cell: Vector2i in previous:
			if removed.has(cell) or checked.has(cell):
				continue
			var area = footprint_at(after,cell)
			if area.is_empty():
				continue
			var count := 0
			for tile: Vector2i in area:
				checked[tile] = true
				count += furnishings.get(tile,0)
			if result.values().any(func(other): return other.cell != anchor and other.cell in area):
				continue
			if count > best_count or (count == best_count and anchor in area):
				best_count = count
				best = anchor if anchor in area else cell
		if best_count >= 0 and best != anchor:
			result[id] = site.duplicate()
			result[id].cell = best
		elif removed.has(anchor) and best_count < 0:
			result.erase(id)
	return result

func apply(next: Dictionary, undoing := false, next_structures = null) -> void:
	if next_structures == null:
		next_structures = structures
	var base := next.duplicate()
	var seasonal := christmas_placements.duplicate()
	if undoing:
		seasonal = history.back().christmas.duplicate()
	else:
		for key: Vector4i in christmas_placements:
			if pieces.get(key) == christmas_placements[key] and key not in next:
				seasonal.erase(key)
	for key: Vector4i in next:
		if key.w == COUNTERTOP_LAYER and not supports_surface_item(next.get(key-COUNTERTOP_OFFSET,[""])[0],next[key][0]):
			base.erase(key)
		if key.w == RUG_LAYER and not rug_floor_fits(cells(key,next[key]),next):
			base.erase(key)
		if next[key][0] in MAKEUP_POSTERS:
			seasonal.erase(key)
			if not valid_wall_decor(next[key][0],next.get(key-Vector4i(0,0,0,2),[""])[0]):
				base.erase(key)
		if next[key][0] in Christmas.DECOR:
			base.erase(key)
			if not undoing and christmas_season:
				seasonal[key] = next[key]
	for key: Vector4i in seasonal.keys():
		if key.w in [4,5] and not valid_wall_decor(seasonal[key][0],base.get(key-Vector4i(0,0,0,2),[""])[0]):
			seasonal.erase(key)
	var cfg := ConfigFile.new()
	cfg.set_value("world","pieces",base)
	cfg.set_value("world","christmas",seasonal)
	cfg.set_value("world","structures",next_structures)
	if not save_ok or cfg.save(path+".tmp") != OK or DirAccess.rename_absolute(path+".tmp",path) != OK:
		status = "Could not save this edit"
		return
	if undoing:
		history.pop_back()
	else:
		history.append({"pieces":pieces,"structures":structures,"christmas":christmas_placements})
	pieces = base
	christmas_placements = seasonal
	structures = next_structures
	cancel()
	redraw()
	status = "Edit undone" if undoing else "Saved"
	layout_changed.emit()

func undo() -> void:
	if not history.is_empty():
		apply(history.back().pieces,true,history.back().structures)

static func outdoor_site(anchor: Vector2i) -> Rect2i:
	return Rect2i(anchor,Vector2i(6,5)).intersection(WORLD)

func outdoor_site_available(anchor: Vector2i) -> bool:
	var site := outdoor_site(anchor)
	return site.size == Vector2i(6,5) and not structures.values().any(func(structure):
		return ((structure.type in Facilities.OUTDOOR_VENUES and site.intersects(outdoor_site(structure.cell)))
			or site.has_point(structure.cell)))

func designate(type: String, cell: Vector2i, next_pieces = null) -> String:
	if not WORLD.has_point(cell) or type not in Facilities.TYPES or structures.values().any(func(structure): return structure.cell == cell):
		status = "Choose a different tile for this structure"
		return ""
	if type in Facilities.OUTDOOR_VENUES and not outdoor_site_available(cell):
		status = "Choose room for a separate 6 × 5 outdoor site"
		return ""
	var id := new_piece_id()
	var next := structures.duplicate()
	next[id] = {"type":type,"cell":cell}
	apply(pieces if next_pieces == null else next_pieces,false,next)
	return id if structures.has(id) else ""

func remove_structure(id: String, keys: Array[Vector4i]) -> void:
	var next_structures := structures.duplicate()
	if not next_structures.erase(id):
		return
	var next := pieces.duplicate()
	for key in keys:
		next.erase(key)
	apply(next,false,next_structures)

func home_template(anchor: Vector2i, grocery := false) -> void:
	structure_template(anchor,Facilities.GROCERY if grocery else Facilities.HOME,false)

func structure_template(anchor: Vector2i, type: String, designate_room := true) -> String:
	if type not in Facilities.TYPES:
		return ""
	var outdoors := type in Facilities.OUTDOOR_VENUES
	if outdoors and not outdoor_site_available(anchor):
		status = "Choose room for a separate 6 × 5 outdoor site"
		return ""
	var width := 7 if type == Facilities.MALL else (6 if outdoors or type in Facilities.LEISURE_VENUES + [Facilities.SUSHI] else 4)
	var depth := 5 if outdoors or type == Facilities.MALL else (4 if width == 6 else 3)
	var entrance := 3 if type == Facilities.MALL else 2
	for x in range(0 if outdoors else -1,width if outdoors else width+1):
		for z in range(0 if outdoors else -1,depth if outdoors else depth+2):
			var cell := anchor+Vector2i(x,z)
			if not WORLD.has_point(cell)  or occupied_cells.has(cell) or structures.values().any(func(structure): return structure.cell == cell):
				status = "Choose clear ground for the template"
				return ""
			for layer in range(4):
				if pieces.has(Vector4i(0,cell.x,cell.y,layer)):
					status = "Choose clear ground for the template"
					return ""
	var layout := {}
	if outdoors:
		match type:
			Facilities.FARM:
				layout[Vector4i(0,2,1,1)] = [Facilities.CROP_BED,0,new_piece_id()]
			Facilities.GARDEN:
				layout[Vector4i(0,0,0,1)] = ["Seed shed",0]
				layout[Vector4i(0,2,1,1)] = ["Raised bed",0,new_piece_id()]
				layout[Vector4i(0,4,1,1)] = ["Raised bed",0,new_piece_id()]
				layout[Vector4i(0,0,3,1)] = ["Watering station",0]
			Facilities.PICNIC:
				layout[Vector4i(0,0,0,1)] = ["Barbecue",0]
				layout[Vector4i(0,2,2,1)] = ["Picnic table",0]
				layout[Vector4i(0,5,0,1)] = ["Tree",0]
			Facilities.PLAYGROUND:
				layout[Vector4i(0,0,0,1)] = ["Slide",0]
				layout[Vector4i(0,1,0,1)] = ["Enclosed slide",0]
				layout[Vector4i(0,3,0,1)] = ["Flying fox",0]
				layout[Vector4i(0,4,0,1)] = ["Swings",0]
				layout[Vector4i(0,1,3,1)] = ["Seesaw",0]
			Facilities.SPRINGS:
				layout[Vector4i(0,0,0,1)] = ["Changing booth",0]
				layout[Vector4i(0,0,3,1)] = ["Towel rack",0]
				for x in [2,3,4]:
					for z in [1,2]:
						layout[Vector4i(0,x,z,0)] = [Facilities.WARM_POOL,0]
	else:
		var finishes: Array = Facilities.TYPES[type].get("finish",["Oak floor","Wall"])
		for x in range(width):
			for z in range(depth):
				layout[Vector4i(0,x,z,0)] = [finishes[0],0]
			layout[Vector4i(0,x,0,3)] = ["Window" if x == 1 else finishes[1],0]
			layout[Vector4i(0,x,depth,3)] = ["Door" if x == entrance else ("Window" if type == Facilities.MALL and x in [1,5] else finishes[1]),0]
		for z in range(depth):
			for edge in [0,width]:
				layout[Vector4i(0,edge,z,2)] = [finishes[1],0]
		for z in [depth,depth+1]:
			layout[Vector4i(0,entrance,z,0)] = ["Path",0]
		if type == Facilities.GROCERY:
			layout[Vector4i(0,0,0,1)] = ["Grocery shelf",0]
			layout[Vector4i(0,3,2,1)] = ["Register",0,new_register_id()]
			layout[Vector4i(0,3,4,1)] = ["Trolley return",0]
			layout[Vector4i(0,3,0,1)] = ["Fridge",0,new_piece_id()]
		elif type == Facilities.MALL:
			layout[Vector4i(0,0,1,1)] = ["Clothes rack",0]
			layout[Vector4i(0,6,1,1)] = ["Fitting mirror",3]
			layout[Vector4i(0,2,0,1)] = ["Bench",0]
			layout[Vector4i(0,4,0,1)] = [Facilities.FERN,0]
		elif type == Facilities.HOME:
			layout[Vector4i(0,0,0,1)] = ["Bed",0,new_piece_id()]
			layout[Vector4i(0,3,0,1)] = ["Fridge",0,new_piece_id()]
			layout[Vector4i(0,0,2,1)] = [Facilities.BATHTUBS[0],0]
		else:
			var fixtures: Array = Facilities.TYPES[type].fixtures
			layout[Vector4i(0,0,0,1)] = [fixtures[0],0]
			if type == Facilities.SUSHI:
				for x in [2,3]:
					for z in [0,1]:
						layout[Vector4i(0,x,z,1)] = [Facilities.TRACK[1],[[0,1],[3,2]][x-2][z]]
				for x in [2,3]:
					layout[Vector4i(0,x,2,1)] = ["Chair",2]
			elif type in Facilities.LEISURE_VENUES:
				var layouts := {
					Facilities.BAKERY: [["Takeaway counter",Vector2i(2,1)],["Pastry display",Vector2i(1,1)]],
					Facilities.LIBRARY: [["Reading chair",Vector2i(2,1)],["Reading chair",Vector2i(3,1)],
						["Bookshelf",Vector2i(5,0)],["Story rug",Vector2i(4,2)]],
					Facilities.ARCADE: [["Two-player cabinet",Vector2i(2,1)],["Claw machine",Vector2i(4,1)]],
					Facilities.POTTERY: [["Pottery wheel",Vector2i(2,1)],["Pottery wheel",Vector2i(3,1)],
						["Pottery worktable",Vector2i(5,1)],["Pottery shelf",Vector2i(5,0)]],
				}
				for fixture: Array in layouts[type]:
					var tile: Vector2i = fixture[1]
					layout[Vector4i(0,tile.x,tile.y,1)] = [fixture[0],0]
			elif type == Facilities.CINEMA:
				layout[Vector4i(0,2,0,1)] = ["Movie screen",0]
				for x in [1,2]:
					layout[Vector4i(0,x,1,1)] = ["Cinema seat",2]
			elif type == Facilities.MAKEUP:
				layout[Vector4i(0,1,0,1)] = [Facilities.MAKEUP_CHAIR,0]
				layout[Vector4i(0,3,2,1)] = [Facilities.MAKEUP_COUNTER,3]
				var poster_walls := [
					Vector4i(0,2,0,5),Vector4i(0,3,0,5),Vector4i(0,width,0,4),Vector4i(0,width,1,4),
					Vector4i(0,0,depth,5),Vector4i(0,0,2,4),Vector4i(0,0,1,4),Vector4i(0,0,0,4),
				]
				for i in poster_walls.size():
					layout[poster_walls[i]] = [MAKEUP_POSTERS[i],int(i in [2,3,4])]
			else:
				layout[Vector4i(0,3,0,1)] = [fixtures[1],0,"wide"] if type == "Doctor" else [fixtures[1],0]
				if type == "Doctor":
					layout[Vector4i(0,1,2,1)] = [Facilities.STICKER_DISPENSER,1]
				if type == Facilities.RESTAURANT:
					layout[Vector4i(0,2,0,1)] = ["Chair",1]
					layout[Vector4i(0,3,1,1)] = ["Chair",2]
					layout[Vector4i(0,0,2,1)] = [Facilities.DRINKS,0]
					layout[Vector4i(0,1,0,1)] = [Facilities.SERVICE_COUNTER,0]
					layout[Vector4i(0,0,3,1)] = [Facilities.FERN,0]
	var next := pieces.duplicate()
	for key: Vector4i in layout:
		next[key+Vector4i(0,anchor.x,anchor.y,0)] = layout[key]
	if not designate_room:
		apply(next)
		return ""
	var id := new_piece_id()
	var next_structures := structures.duplicate()
	next_structures[id] = {"type":type,"cell":anchor}
	apply(next,false,next_structures)
	return id if structures.has(id) else ""

func crossing_fits(cell: Vector2i, axis: int) -> bool:
	if axis == 2:
		return false
	var side := Vector2i.DOWN if axis == 0 else Vector2i.RIGHT
	var along := Vector2i.RIGHT if axis == 0 else Vector2i.DOWN
	if not road_axes.has(cell-along) or not road_axes.has(cell+along):
		return false
	for sign_ in [-1,1]:
		var lane: Vector2i = cell + side*sign_
		var landing: Vector2i = cell + side*sign_*2
		if asphalt.get(lane) != cell or asphalt.has(landing) or occupied_cells.has(landing) or not WORLD.has_point(landing):
			return false
		if pieces.has(edge_key(cell,lane)) or pieces.has(edge_key(lane,landing)):
			return false
	return true

func redraw(upgrade_exams := false) -> void:
	road_axes.clear()
	road_bends.clear()
	asphalt.clear()
	crossings.clear()
	occupied_cells.clear()
	rug_cells.clear()
	for key: Vector4i in pieces:
		var item: Array = pieces[key]
		if key.w == 0 and item[0] in STREETS:
			var cell := Vector2i(key.y,key.z)
			road_axes[cell] = item[1]
			asphalt[cell] = cell
		elif key.w == 0 and item[0] in ["Water",Facilities.WARM_POOL]:
			occupied_cells[Vector2i(key.y,key.z)] = key
		elif key.w == 1:
			for cell in cells(key,item):
				occupied_cells[cell] = key
		elif key.w == RUG_LAYER:
			for cell in cells(key,item):
				rug_cells[cell] = key
	for cell: Vector2i in road_axes:
		var axis := street_axis(cell,road_axes)
		road_axes[cell] = axis
		if axis == 2:
			var bend := street_bend(cell,road_axes)
			if bend != Vector2i.ZERO:
				road_bends[cell] = bend
		for direction in STEPS:
			if (axis == 0 and direction.x != 0) or (axis == 1 and direction.y != 0):
				continue
			var lane: Vector2i = cell+direction
			var key := Vector4i(0,lane.x,lane.y,0)
			if WORLD.has_point(lane) and not asphalt.has(lane) and not pieces.has(key) and not occupied_cells.has(lane):
				asphalt[lane] = cell
	var rounded_shoulders := {}
	for cell: Vector2i in road_bends:
		var bend: Vector2i = road_bends[cell]
		var outside := cell-bend
		if WORLD.has_point(outside) and not asphalt.has(outside) and road_cell_clear(outside):
			asphalt[outside] = cell
			rounded_shoulders[outside] = bend
	for cell: Vector2i in road_axes:
		var axis: int = road_axes[cell]
		if pieces[Vector4i(0,cell.x,cell.y,0)][0] != "Crosswalk" or not crossing_fits(cell,axis):
			continue
		var side := Vector2i.DOWN if axis == 0 else Vector2i.RIGHT
		for offset in [-1,0,1]:
			crossings[cell+side*offset] = side
	for cell in shoulder_nodes.keys():
		if not asphalt.has(cell) or road_axes.has(cell) or shoulder_nodes[cell].get_meta("corner") != rounded_shoulders.get(cell,Vector2i.ZERO):
			sidewalk_layer.remove_child(shoulder_nodes[cell])
			shoulder_nodes[cell].queue_free()
			shoulder_nodes.erase(cell)
	if upgrade_exams:
		for key: Vector4i in pieces:
			var item: Array = pieces[key]
			if item[0] != Facilities.EXAM_TABLE or item.size() == 3:
				continue
			var wide := item + ["wide"]
			var tiles := cells(key,wide)
			var foot := tiles[1]
			if pieces.get(Vector4i(0,foot.x,foot.y,0),[""])[0] in FLOOR_FINISHES and fits(key,wide,key):
				pieces[key] = wide
				for cell: Vector2i in tiles:
					occupied_cells[cell] = key
	if christmas_season:
		for key: Vector4i in christmas_placements:
			var item: Array = christmas_placements[key]
			if key.w == 1 and fits(key,item,NONE):
				pieces[key] = item
				occupied_cells[Vector2i(key.y,key.z)] = key
			elif key.w in [4,5] and valid_wall_decor(item[0],pieces.get(key-Vector4i(0,0,0,2),[""])[0]):
				pieces[key] = item
	var next_sidewalks := {}
	for cell: Vector2i in asphalt:
		if not road_axes.has(cell) and not shoulder_nodes.has(cell):
			var corner: Vector2i = rounded_shoulders.get(cell,Vector2i.ZERO)
			shoulder_nodes[cell] = Art.box(sidewalk_layer,center(cell)+Vector3.UP*.06,Vector3(.8,.04,.8),"494956") if corner == Vector2i.ZERO else draw_road_corner(sidewalk_layer,cell,corner,.08)
			shoulder_nodes[cell].set_meta("corner",corner)
		for x in range(-1,2):
			for z in range(-1,2):
				var tile := cell+Vector2i(x,z)
				if WORLD.has_point(tile) and not asphalt.has(tile) and not pieces.has(Vector4i(0,tile.x,tile.y,0)):
					next_sidewalks[tile] = true
	var rounded_sidewalks := {}
	for cell: Vector2i in rounded_shoulders:
		var bend: Vector2i = rounded_shoulders[cell]
		var outside := cell-bend
		if next_sidewalks.has(outside) and next_sidewalks.has(outside+Vector2i(bend.x,0)) and next_sidewalks.has(outside+Vector2i(0,bend.y)):
			if not STEPS.any(func(step): return asphalt.has(outside+step)):
				rounded_sidewalks[outside] = bend
	for cell in sidewalks.keys():
		if not next_sidewalks.has(cell) or sidewalks[cell].get_meta("corner") != rounded_sidewalks.get(cell,Vector2i.ZERO):
			sidewalk_layer.remove_child(sidewalks[cell])
			sidewalks[cell].queue_free()
			sidewalks.erase(cell)
	for cell in next_sidewalks:
		if not sidewalks.has(cell):
			var color := "e7cbb0" if (cell.x+cell.y)%2 == 0 else "efd7bd"
			var corner: Vector2i = rounded_sidewalks.get(cell,Vector2i.ZERO)
			sidewalks[cell] = Art.box(sidewalk_layer,center(cell)+Vector3.UP*.021,Vector3(.79,.039,.79),color) if corner == Vector2i.ZERO else rounded_street_tile(sidewalk_layer,cell,corner,.0405,color,.79)
			sidewalks[cell].set_meta("corner",corner)
	for key: Vector4i in nodes.keys():
		if not pieces.has(key) or nodes[key].get_meta("piece") != rendered_piece(key):
			var node: Node3D = nodes[key]
			models.remove_child(node)
			node.queue_free()
			nodes.erase(key)
	for key: Vector4i in pieces:
		if not nodes.has(key):
			var item := rendered_piece(key)
			draw_piece(models,key,item,false)
			nodes[key].set_meta("piece",item)

	rebuild_sushi_loops()

func rebuild_sushi_loops() -> void:
	sushi_loops.clear()
	clear(sushi_plates)
	var exits := {}
	for key: Vector4i in pieces:
		var item: Array = pieces[key]
		if item[0] not in Facilities.TRACK:
			continue
		var turn: int = posmod(item[1],4)
		exits[Vector2i(key.y,key.z)] = [STEPS[posmod(2-turn,4)],STEPS[posmod((1 if item[0] == Facilities.TRACK[1] else 0)-turn,4)]]
	var checked := {}
	for start: Vector2i in exits:
		if checked.has(start):
			continue
		var loop: Array[Vector2i] = [start]
		var direction: Vector2i = exits[start][0]
		checked[start] = true
		var cell := start+direction
		while exits.has(cell) and -direction in exits[cell] and edge_key(cell,cell-direction) not in pieces:
			if checked.has(cell):
				break
			checked[cell] = true
			loop.append(cell)
			direction = exits[cell][1] if exits[cell][0] == -direction else exits[cell][0]
			cell += direction
		if cell != start or loop.size() < 4 or -direction not in exits[start] or pieces.has(edge_key(cell,cell-direction)):
			continue
		var curve := Curve3D.new()
		for i in loop.size():
			var tile := loop[i]
			sushi_loops[tile] = start
			var middle := center(tile)+Vector3.UP*.83
			var incoming := (center(loop[posmod(i-1,loop.size())])+center(tile))*.5+Vector3.UP*.83
			var outgoing := (center(loop[(i+1)%loop.size()])+center(tile))*.5+Vector3.UP*.83
			for j in 6:
				var t := float(j)/6
				curve.add_point(incoming.lerp(middle,t).lerp(middle.lerp(outgoing,t),t))
		curve.add_point(curve.get_point_position(0))
		var length := curve.get_baked_length()
		for i in loop.size():
			var plate := Node3D.new()
			sushi_plates.add_child(plate)
			Art.disc(plate,Vector3.ZERO,Vector3(.23,.035,.23),"f7e8c9")
			Art.box(plate,Vector3.UP*.035,Vector3(.11,.05,.08),["eb987d","8ba579","deb26b"][i%3])
			var offset := length*i/loop.size()
			plate.position = curve.sample_baked(offset)
			var tween := plate.create_tween().set_loops()
			tween.tween_method(func(distance: float): plate.position = curve.sample_baked(fposmod(distance,length)),
				offset,offset+length,length/.42)

func rendered_piece(key: Vector4i) -> Array:
	var item: Array = pieces[key]
	if key.w == COUNTERTOP_LAYER:
		return item + [surface_height(pieces.get(key-COUNTERTOP_OFFSET,[""])[0])]
	if item[0] in Facilities.COUNTERS:
		return item + [counter_connections(key,item[1])]
	if item[0] in ["Café table","Dining table"]:
		return item + [pieces.has(key+COUNTERTOP_OFFSET)]
	if item[0] in Christmas.WALL_DECOR:
		return item + [pieces.get(key-Vector4i(0,0,0,2),[""])[0] in OPENINGS]
	if item[0] not in STREETS:
		return item
	var cell := Vector2i(key.y,key.z)
	var bend: Vector2i = road_bends.get(cell,Vector2i.ZERO)
	var inside := cell+bend*2
	var inner_fillet := bend != Vector2i.ZERO and sidewalks.has(inside) and not occupied_cells.has(inside) and asphalt.has(inside-Vector2i(bend.x,0)) and asphalt.has(inside-Vector2i(0,bend.y))
	return ["Crosswalk" if crossings.has(cell) and item[0] == "Crosswalk" else "Road",road_axes[cell],bend,inner_fillet]

func counter_connections(key: Vector4i, turn: int, ignored := NONE) -> Array:
	var cell := Vector2i(key.y,key.z)
	var connected := []
	for index in STEPS.size():
		var neighbor: Vector2i = cell+STEPS[posmod(index-turn,4)]
		var other := Vector4i(0,neighbor.x,neighbor.y,1)
		connected.append(other != ignored and pieces.get(other,[""])[0] in Facilities.COUNTERS
			and not pieces.has(edge_key(cell,neighbor)))
	return connected

func street_arc(parent: Node3D, origin: Vector3, first: Vector2, last: Vector2, radius: float, color: String, inner_radius := 0.0, fillet_tip := Vector2.ZERO) -> MeshInstance3D:
	if first.cross(last) < 0:
		var swap := first
		first = last
		last = swap
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var angle := first.angle_to(last)
	for segment in range(12):
		var a := first.rotated(angle*segment/12.0)
		var b := first.rotated(angle*(segment+1)/12.0)
		var vertices := [a*inner_radius,a*radius,b*radius,b*inner_radius]
		var indices := [0,1,2,0,2,3] if inner_radius > 0 else [0,1,2]
		if fillet_tip != Vector2.ZERO:
			vertices[0] = fillet_tip
			indices = [0,2,1]
		for index: int in indices:
			var vertex: Vector2 = vertices[index]
			surface.set_normal(Vector3.UP)
			surface.add_vertex(Vector3(vertex.x,0,vertex.y))
	return Art.piece(parent,surface.commit(),origin,Vector3.ONE,color)

func rounded_street_tile(parent: Node3D, cell: Vector2i, corner: Vector2i, height: float, color: String, width := STEP) -> MeshInstance3D:
	var origin := center(cell) + Vector3(corner.x*width/2,height,corner.y*width/2)
	return street_arc(parent,origin,Vector2(-corner.x,0),Vector2(0,-corner.y),width,color)

func draw_road_corner(parent: Node3D, cell: Vector2i, bend: Vector2i, height: float) -> MeshInstance3D:
	var corner := rounded_street_tile(parent,cell,bend,height,"494956")
	var color := "e7cbb0" if (cell.x+cell.y)%2 == 0 else "efd7bd"
	Art.box(corner,center(cell)+Vector3.UP*.021-corner.position,Vector3(STEP,.039,STEP),color)
	return corner

func draw_piece(parent: Node3D,key: Vector4i,item: Array,ghost: bool, thumbnail := false) -> void:
	var n := Node3D.new()
	parent.add_child(n)
	if not ghost and not thumbnail:
		nodes[key] = n
	n.position = ORIGIN+Vector3((key.y+.5)*STEP,.06,(key.z+.5)*STEP)
	var name_: String = item[0]
	var long_fixture := name_ == "Bed" or (name_ == Facilities.EXAM_TABLE and (item.size() == 3 or thumbnail))
	n.rotation.y = item[1]*PI/2
	if key.w == RUG_LAYER:
		var size := Facilities.rug_size(name_)-Vector2i.ONE
		n.position += Vector3(size.x,0,size.y).rotated(Vector3.UP,n.rotation.y)*STEP/2
	elif key.w == COUNTERTOP_LAYER:
		n.position.y += item[2]
		if name_ == Facilities.FERN:
			n.scale = Vector3.ONE*.75
	elif is_wall_layer(key):
		n.rotation.y = PI/2 if key.w % 2 == 0 else 0.0
		n.position -= Vector3(.4,0,0) if key.w % 2 == 0 else Vector3(0,0,.4)
	var wood := "b88a65"
	match name_:
		var rug when rug in Facilities.RUGS:
			HomeArt.draw_rug(n,rug,Vector2(Facilities.rug_size(rug))*STEP-Vector2(.06,.06))
		var poster when poster in MAKEUP_POSTERS:
			draw_poster(n,poster,item[1]%2)
		var decor when decor in Christmas.DECOR:
			if key.w in [4,5] and pieces.get(key-Vector4i(0,0,0,2),[""])[0] in OPENINGS and decor == Christmas.LIGHTS:
				n.position.y += .25
			Christmas.draw(n,decor,1.0 if item[1]%2 == 0 else -1.0)
		"Road","Crosswalk":
			var wide := ghost or thumbnail
			var bend: Vector2i = item[2] if item.size() >= 3 else Vector2i.ZERO
			if bend != Vector2i.ZERO:
				n.rotation.y = 0
			Art.box(n,Vector3.ZERO,Vector3(.8,.04,2.4 if wide else .8),"494956")
			if wide and name_ == "Road":
				for side in [-1,1]:
					Art.box(n,Vector3(0,-.039,side*1.6),Vector3(.8,.039,.8),"e7cbb0")
				if item[1] == 2:
					Art.box(n,Vector3.ZERO,Vector3(2.4,.04,.8),"494956")
			if name_ == "Crosswalk":
				for stripe in range(-3,4):
					Art.box(n,Vector3(0,.024,stripe*.33),Vector3(.63,.008,.16),"fff0d5")
			elif bend != Vector2i.ZERO:
				var first := Vector2(-bend.x,0)
				var last := Vector2(0,-bend.y)
				var angle := first.angle_to(last)
				var arc_center := Vector3(bend.x,.065,bend.y)*STEP/2
				street_arc(n,arc_center,first.rotated(angle*.16),last.rotated(-angle*.16),.435,"f3d285",.365)
				if item.size() >= 4 and item[3]:
					var radius := STEP/2
					var origin := Vector3(bend.x*2,.020,bend.y*2)*Vector3(STEP,1,STEP)
					street_arc(n,origin,first,last,radius,"494956",0,Vector2(-bend)*radius)
			elif item[1] != 2:
				Art.box(n,Vector3(0,.024,0),Vector3(.43,.008,.07),"f3d285")
		"Water",Facilities.WARM_POOL:
			var warm := name_ == Facilities.WARM_POOL
			Art.box(n,Vector3.ZERO,Vector3(STEP,.035,STEP),"76bfad" if warm else "65aeb9")
			if posmod(key.y+key.z,3) != 1:
				Art.oval(n,Vector3(-.08,.019,.13),Vector3(.29,.004,.03),"95ced3")
		var floor_name when floor_name in FLOOR_COLORS or floor_name == "Path":
			Art.box(n,Vector3.ZERO,Vector3(.79,.04,.79),FLOOR_COLORS.get(floor_name,"debf9c"))
			if floor_name == "Oak floor":
				Art.box(n,Vector3(0,.021,0),Vector3(.012,.003,.79),"b6825d")
		var wall_name when wall_name in WALL_FINISHES:
			Art.box(n,Vector3(0,.46,0),Vector3(.80,.92,.09),WALL_COLORS.get(wall_name,"efd5ab"))
			if wall_name in PATTERNS:
				add_wallpaper(n,wall_name)
		"Door","Window":
			var frame_color := "41e2ff" if ghost else wood
			var frame_depth := .17 if ghost else .10
			for side in [-1,1]:
				Art.box(n,Vector3(side*.37,.57,0),Vector3(.06,1.14,frame_depth),frame_color)
			var lintel := Art.box(n,Vector3(0,1.12,0),Vector3(.8,.08,frame_depth),frame_color if ghost or name_ == "Window" else "93613e")
			if name_ == "Door":
				lintel.name = &"DoorLintel"
			if name_ == "Window":
				var pane := Art.box(n,Vector3(0,.68,0),Vector3(.69,.78,.055),"add4d5")
				if ghost:
					pane.transparency = .55
				Art.box(n,Vector3(0,.15,0),Vector3(.8,.30,frame_depth),frame_color if ghost else "edbc99")
		"Bed":
			Art.box(n,Vector3(0,.17,.40),Vector3(.74,.26,1.53),wood)
			Art.box(n,Vector3(0,.35,.46),Vector3(.72,.16,1.38),"88b7a4")
			Art.oval(n,Vector3(0,.43,-.12),Vector3(.57,.16,.33),"fff1d4")
		"Fridge","Mirror":
			var fridge := name_ == "Fridge"
			Art.box(n,Vector3(0,.59,0),Vector3(.63,1.18,.59 if fridge else .13),"b0ccbc" if fridge else wood)
			Art.box(n,Vector3(.20 if fridge else 0,.67,.31 if fridge else .078),Vector3(.055,.29,.05) if fridge else Vector3(.52,.94,.03),"eee4c4" if fridge else "a7ced5")
		"Grocery shelf":
			Art.box(n,Vector3(0,.55,-.22),Vector3(.74,1.1,.07),"ba8b61")
			for level in range(3):
				var height := .23+.33*level
				Art.box(n,Vector3(0,height,0),Vector3(.74,.065,.54),"e6c093")
				for x in [-.24,0,.24]:
					Art.box(n,Vector3(x,height+.11,.04),Vector3(.16,.16,.2),["d98579","e3b358","8fad83"][posmod(level+roundi(x/.24),3)])
		Facilities.CROP_BED:
			FacilityArt.draw_crop_bed(n)
		"Register":
			Art.box(n,Vector3(0,.31,0),Vector3(.62,.62,.50),"aebc9c")
			Art.box(n,Vector3(0,.64,0),Vector3(.70,.08,.57),"f1d6ad")
			Art.box(n,Vector3(.10,.74,.04),Vector3(.37,.13,.28),"4d6262")
			Art.box(n,Vector3(.10,.86,-.04),Vector3(.28,.13,.08),"557b78")
		"Trolley return":
			for side in [-1,1]:
				Art.box(n,Vector3(side*.33,.32,0),Vector3(.06,.09,.64),"aabbb4")
				Art.box(n,Vector3(side*.33,.17,-.28),Vector3(.06,.34,.06),"829990")
			Art.box(n,Vector3(0,.37,-.30),Vector3(.72,.18,.08),"98af91")
			Art.box(n,Vector3(0,.20,.05),Vector3(.38,.23,.33),"c6d4cd")
			Art.box(n,Vector3(0,.34,.23),Vector3(.43,.06,.06),"d87968")
			for side in [-1,1]:
				Art.oval(n,Vector3(side*.16,.07,.12),Vector3(.1,.11,.1),"576362")
		"Table","Chair","Salon chair":
			var h := surface_height(name_)-.05 if name_ == "Table" else .33
			var color := "d69eac" if name_ == "Salon chair" else wood
			Art.box(n,Vector3(0,h/2,0),Vector3(.25,h,.25),wood)
			Art.box(n,Vector3(0,h,0),Vector3(.68,.10,.64),color)
			if name_ != "Table":
				Art.box(n,Vector3(0,.54,-.27),Vector3(.64,.48,.10),color)
		Facilities.SIDE_TABLE:
			var top := surface_height(name_)
			for x in [-.18,.18]:
				for z in [-.16,.16]:
					Art.box(n,Vector3(x,(top-.06)/2,z),Vector3(.055,top-.06,.055),wood)
			Art.box(n,Vector3(0,.14,0),Vector3(.42,.045,.38),wood)
			Art.box(n,Vector3(0,top-.03,0),Vector3(.50,.06,.46),"d9a67d")
		"Plant":
			Art.disc(n,Vector3(0,.17,0),Vector3(.43,.34,.43),"d99c7c")
			Art.oval(n,Vector3(0,.52,0),Vector3(.53,.56,.51),"85aa84")
		Facilities.DELIVERY_DRONE:
			FacilityArt.draw_delivery_drone(n,not ghost and not thumbnail)
		var landscape_item when landscape_item in Landscape.ITEMS:
			Landscape.draw(n,landscape_item,not ghost and not thumbnail)
		"Fast food cart","Grocery stand",Facilities.BOBA_CART:
			var grocery := name_ == "Grocery stand"
			var boba := name_ == Facilities.BOBA_CART
			var stripe := "ac83bc" if boba else ("86a77c" if grocery else "d98072")
			Art.box(n,Vector3(.4,.40,0),Vector3(1.39,.63,.62),"b992c7" if boba else "d99071")
			Art.box(n,Vector3(.4,.77,0),Vector3(1.49,.10,.72),"f8dfb5")
			for x in [-.20,1.0]:
				Art.box(n,Vector3(x,1.02,-.22),Vector3(.06,.54,.06),"ad805f")
				Art.oval(n,Vector3(x,.14,.29),Vector3(.28,.28,.13),"70626a")
			for i in range(5):
				Art.box(n,Vector3(-.2+i*.30,1.31,0),Vector3(.30,.10,.78),stripe if i%2 == 0 else "fff0ce")
			if grocery:
				for i in range(4):
					Art.oval(n,Vector3(.03+i*.23,.88,.06),Vector3(.16,.15,.15),"de8a6f" if i%2 == 0 else "91ad6f")
			elif boba:
				FacilityArt.boba_cup(n,Vector3(.13,.92,.08))
				FacilityArt.boba_cup(n,Vector3(.36,.92,.08),"d8a4ca")
				FacilityArt.boba_cup(n,Vector3(.59,.92,.08),"a7c095")
				Art.box(n,Vector3(.4,.46,.321),Vector3(.51,.36,.025),"fff0ce")
				FacilityArt.boba_cup(n,Vector3(.4,.46,.35),"e2b4a3")
			else:
				Art.oval(n,Vector3(.46,.88,.04),Vector3(.24,.11,.21),"e9ae65")
		"Bench":
			for x in [-.16,.96]:
				Art.box(n,Vector3(x,.18,0),Vector3(.10,.34,.36),"807980")
				Art.box(n,Vector3(x,.43,-.20),Vector3(.08,.52,.08),"807980")
			Art.box(n,Vector3(.4,.34,0),Vector3(1.53,.10,.47),"c5906e")
			for y in [.51,.64]:
				Art.box(n,Vector3(.4,y,-.22),Vector3(1.53,.10,.08),"deaa83")
		"Pond":
			Art.disc(n,Vector3(.4,.012,.4),Vector3(1.57,.10,1.54),"809d75")
			Art.disc(n,Vector3(.4,.065,.4),Vector3(1.42,.04,1.39),"9dcbd1")
			for at in [Vector3(.13,.09,.71),Vector3(.66,.09,.09),Vector3(.79,.09,.29)]:
				Art.disc(n,at,Vector3(.24,.025,.21),"769c78")
			Art.oval(n,Vector3(.13,.13,.71),Vector3(.11,.08,.12),"f3c1ca")
		_:
			if name_ in Facilities.FIXTURES:
				FacilityArt.draw(n,name_,long_fixture,name_ in ["Café table","Dining table"] and item.size() > 2 and item[2])
			else:
				HomeArt.draw(n,name_,not ghost and not thumbnail,item[2] if name_ in Facilities.COUNTERS and item.size() > 2 else [])
	if ghost:
		if name_ not in OPENINGS:
			for mesh: MeshInstance3D in n.find_children("*","MeshInstance3D",true,false):
				mesh.transparency = .42
	elif not thumbnail and (key.w in [1,2,3] or name_ in ["Water",Facilities.WARM_POOL]) and name_ != "Door" and name_ not in Christmas.WALL_DECOR:
		var obstacle := StaticBody3D.new()
		n.add_child(obstacle)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(.80,1,.09) if is_wall_layer(key) else Vector3(.64,.85,1.5 if long_fixture else .59)
		if name_ == Facilities.SIDE_TABLE:
			box.size = Vector3(.50,surface_height(name_),.46)
		elif name_ in Facilities.WARDROBES:
			box.size.y = 1.39
		shape.shape = box
		shape.position = Vector3(0,box.size.y/2 if name_ == Facilities.SIDE_TABLE or name_ in Facilities.WARDROBES else .43,.4 if long_fixture else 0.0)
		if name_ in ["Bench","Pond","Two-player cabinet"] + STANDS + Facilities.COUCHES:
			box.size = Vector3(1.48,.85,1.48 if name_ == "Pond" else .59)
			shape.position = Vector3(.4,.43,.4 if name_ == "Pond" else 0.0)
		elif name_ == Facilities.CROP_BED:
			box.size = Vector3(1.48,.36,1.48)
			shape.position = Vector3(.4,.18,.4)
		elif name_ in Landscape.TREES:
			box.size = Vector3(.28,.95,.28)
		elif name_ in Landscape.FOUNTAINS or name_ in Landscape.BEDS:
			box.size = Vector3(.70,.40,.70)
			shape.position.y = .20
		elif name_ == Facilities.DELIVERY_DRONE:
			box.size = Vector3(.67,.10,.67)
			shape.position.y = .05
		elif name_ in ["Water",Facilities.WARM_POOL]:
			box.size = Vector3(STEP,.85,STEP)
		elif name_ in Facilities.PLAY_EQUIPMENT:
			var size := FacilityArt.Playground.footprint(name_)
			box.size = Vector3(size.x*STEP-.09,FacilityArt.Playground.HEIGHTS[name_],size.y*STEP-.09)
			shape.position = Vector3((size.x-1)*STEP,box.size.y,(size.y-1)*STEP)*.5
		obstacle.add_child(shape)

func draw_poster(parent: Node3D, poster: String, face_index: int) -> void:
	if not poster_materials.has(poster):
		var material := StandardMaterial3D.new()
		material.albedo_texture = POSTER_TEXTURES[MAKEUP_POSTERS.find(poster)]
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		poster_materials[poster] = material
	var side := 1 if face_index == 0 else -1
	Art.box(parent,Vector3(0,.595,side*.051),Vector3(.346,.504,.019),"b68669")
	var print_face := MeshInstance3D.new()
	print_face.mesh = wallpaper_face
	print_face.scale = Vector3(.31,.465,1)
	print_face.position = Vector3(0,.595,side*.061)
	print_face.rotation.y = PI if side == -1 else 0.0
	print_face.material_override = poster_materials[poster]
	parent.add_child(print_face)

func add_wallpaper(parent: Node3D, pattern: String) -> void:
	if not wallpaper_materials.has(pattern):
		var index := PATTERNS.find(pattern)
		var tile := WALLPAPER.get_image().get_region(Rect2i((index % 5)*128,(index / 5)*144,128,144))
		tile.generate_mipmaps()
		var material := StandardMaterial3D.new()
		material.albedo_texture = ImageTexture.create_from_image(tile)
		material.roughness = .9
		wallpaper_materials[pattern] = material
	for side in [-1,1]:
		var face := MeshInstance3D.new()
		face.mesh = wallpaper_face
		face.scale = Vector3(.8,.92,1)
		face.position = Vector3(0,.46,side*.0455)
		face.rotation.y = PI if side == -1 else 0.0
		face.material_override = wallpaper_materials[pattern]
		parent.add_child(face)
