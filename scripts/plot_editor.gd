extends Node3D

signal layout_changed
signal christmas_season_changed
const WINDOWS := ["Window","Circle window","Square window","Arch window","Picture window","Diamond window"]
const DOORS := ["Door"]
const OPENINGS := DOORS + WINDOWS

const FacilityArt = preload("res://scripts/facility_art.gd")
const HomeArt = preload("res://scripts/home_art.gd")
const Landscape = preload("res://scripts/landscape_art.gd")
const Bird = preload("res://scripts/bird.gd")
const Facilities = preload("res://scripts/facilities.gd")
const Christmas = preload("res://scripts/christmas_art.gd")
const Art = preload("res://scripts/toy_art.gd")
const FLOOR_COLORS := {
	"Oak floor": "cc9a73", "Tile floor": "b8d5c6", "Honey floor": "eac07b",
	"Peach floor": "e6a887", "Rose floor": "d895a3", "Lilac floor": "b9a3cf",
	"Sky floor": "9cbdd7", "Mint floor": "9dcbab", "Olive floor": "9fa66b",
	"Cocoa floor": "96735f", "Slate floor": "788da3", "Ivory floor": "eadfca",
	"Dirt": "997357", "Concrete": "b8b5ab"
}
const FARM_GROUND := ["Dirt","Concrete"]
const FENCES := ["Split-rail fence","Ranch fence","Picket fence","Crossbuck fence"]
const GATES := ["Split-rail gate","Picket gate","Crossbuck gate"]
const GATE_FENCE_STYLES := [0,2,3]
const FARM_EDGES := FENCES + GATES
const FENCE_HEIGHTS := [.50,.59,.65,.55]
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
const WALLS := WALL_FINISHES + OPENINGS + FARM_EDGES
const ORIGIN := Vector3(-2.62, 0, -4.87)
const WORLD := Rect2i(-35,-24,76,60)
const STORY_HEIGHT := 1.6
const MAX_STORIES := 20
# Leave a border between stories so existing tile offsets stay on the same story.
const STORY_STRIDE := WORLD.size.y+4
const STORY_OFFSET := Vector2i(0,STORY_STRIDE)
const LIFT := "Shared lift"
const PRIVATE_LIFT := "Private lift"
const LIFTS := [LIFT,PRIVATE_LIFT]
const APARTMENTS := "Apartment block"
const STEPS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const STREETS := ["Road","Crosswalk"]
const PAVING := ["Path"] + STREETS
const STANDS := ["Fast food cart","Grocery stand",Facilities.BOBA_CART]
const NONE := Vector4i(-1,0,0,0)
const SHOP_FIXTURES := ["Grocery shelf","Register","Trolley return"]
const COUNTERTOP_LAYER := 6
const RUG_LAYER := 7
const MIN_RUG_SIDE := 3
const MAX_RUG_SIDE := maxi(WORLD.size.x,WORLD.size.y)
const COUNTERTOP_OFFSET := Vector4i(0,0,0,COUNTERTOP_LAYER-1)
const PERSISTENT_PIECES := ["Bed","Raised bed",Facilities.CROP_BED] + Facilities.FRIDGES + STANDS
const MAKEUP_POSTERS := ["Lipstick poster","Blush poster","Eyeshadow poster","Mascara poster",
	"Nail polish poster","Makeup brushes poster","Lip gloss poster","Skin care poster"]
const SOLID_WALL_DECOR := MAKEUP_POSTERS + Facilities.CLINIC_WALL_DECOR
const WALL_DECOR := Christmas.WALL_DECOR + SOLID_WALL_DECOR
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
const KITCHEN := Facilities.FRIDGES + Facilities.COUNTERS + Facilities.SINKS + Facilities.KITCHEN_APPLIANCES
const LIGHTING := Facilities.LAMPS + Facilities.LIGHTS
const OUTDOOR_LIGHTS := ["Garden lantern"] + Facilities.LIGHTS
const BEDROOM := ["Bed"] + Facilities.WARDROBES
const SEATING_AND_TABLES := ["Table",Facilities.SIDE_TABLE] + Facilities.TABLE_VARIANTS + ["Chair"] + Facilities.CHAIR_VARIANTS + Facilities.COUCHES
const DECOR := ["Plant",Facilities.FERN,"Mirror"] + Facilities.RUGS
const STYLE_FAMILIES := [
	["Chair"] + Facilities.CHAIR_VARIANTS,
	["Table"] + Facilities.TABLE_VARIANTS,
	[Facilities.BATHTUB] + Facilities.BATHTUBS,
	[Facilities.WARDROBE] + Facilities.WARDROBES,
	Facilities.COUCHES, Facilities.RUGS, Facilities.FRIDGES, Facilities.COUNTERS,
	Facilities.COUNTERTOP_SINKS, Facilities.TVS, Facilities.LAMPS, Facilities.LIGHTS,
	Landscape.TREES, Landscape.BEDS, Landscape.FOUNTAINS,
]
const BUILD_GROUPS := {
	"Floor": {
		"Paths": ["Path"],
		"Flooring": FLOOR_FINISHES,
		"Lifts": LIFTS,
	},
	"Walls": {
		"Doors": DOORS,
		"Windows": WINDOWS,
		"Wall finishes": WALL_FINISHES,
		"Wall decorations": SOLID_WALL_DECOR,
		"Fences": FENCES,
		"Gates": GATES,
	},
	"Furniture": {
		"Beds & wardrobes": BEDROOM,
		"Baths": Facilities.BATHTUBS,
		"Seating & tables": SEATING_AND_TABLES,
		"Decor": DECOR,
		"Other furniture": ["Salon chair"] + Facilities.FURNITURE,
	},
	"Appliances": {
		"Kitchen": KITCHEN,
		"Laundry": Facilities.LAUNDRY_APPLIANCES,
		"TVs": Facilities.TVS,
		"Lighting": LIGHTING,
		"Venue equipment": SHOP_FIXTURES + Facilities.APPLIANCES,
	},
	"Outdoors": {
		"Trees": Landscape.TREES,
		"Garden beds": Landscape.BEDS,
		"Fountains": Landscape.FOUNTAINS,
		"Roads & paths": STREETS + ["Path"],
		"Accessories": ["Bench","Clipped hedge","Birdhouse","Capybara statue",Facilities.FERN],
		"Lighting": OUTDOOR_LIGHTS,
	},
}
const CATALOG := {
	"Floor": BUILD_GROUPS["Floor"]["Paths"] + FLOOR_FINISHES + LIFTS,
	"Walls": OPENINGS + WALL_FINISHES + SOLID_WALL_DECOR,
	"Appliances": KITCHEN + Facilities.LAUNDRY_APPLIANCES + Facilities.TVS + LIGHTING + BUILD_GROUPS["Appliances"]["Venue equipment"],
	"Furniture": ["Bed"] + Facilities.BATHTUBS + Facilities.WARDROBES + SEATING_AND_TABLES + DECOR + BUILD_GROUPS["Furniture"]["Other furniture"],
	"Outdoors": Facilities.PLAY_EQUIPMENT + STREETS + ["Fast food cart",Facilities.BOBA_CART,"Bench","Pond","Grocery stand","Water",Facilities.WARM_POOL,Facilities.DELIVERY_DRONE] + Landscape.ITEMS,
	"Christmas": Christmas.DECOR
}
const TOOLS := CATALOG["Floor"] + CATALOG["Walls"] + CATALOG["Appliances"] + CATALOG["Furniture"] + CATALOG["Outdoors"] + Christmas.DECOR + FARM_GROUND + FARM_EDGES
const WALLPAPER = preload("res://assets/plot/capybara-wallpaper.png")
var wallpaper_materials := {}
var wallpaper_face := QuadMesh.new()
var poster_materials := {}
var nodes := {}
var bird_perches: Dictionary[Node3D, Vector3] = {}
var bird_flight_allowed := true
var sushi_loops := {}
var sushi_plates := Node3D.new()
var lowered_walls := {}
var visible_story := -1
var highlighted := NONE
var deletion := {}
var outline := ShaderMaterial.new()
var footprint := PlaneMesh.new()
var footprint_material := ShaderMaterial.new()
const STEP := 0.8
const OUTDOOR_LIGHT_LAYER := 1
const INDOOR_LIGHT_LAYER := 2
const WALL_SHADOW_LAYER := 4
const DAYLIT_ROOM_LAYER := 8
const MAX_LAMP_ENERGY := 1.55
var room_lighting := Node3D.new()
var window_light := DirectionalLight3D.new()
var room_fixtures := {}
var daylit_cells := {}
var room_lighting_state := {}
var automatic_room_power := {}
var unpowered_fixtures := {}
var legacy_powered_fixtures: Variant = null
var pieces := {}
var structures := {}
var allow_layout_edit: Callable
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
var rug_dimensions := Vector2i.ZERO
var target := NONE
var stroke: Array[Vector4i] = []
var point := Vector3.ZERO
var moving := false
var source_key := NONE
var resize_room: Variant = null
var room_resize_plan := {}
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
	for layer in [models, sidewalk_layer, grid, preview,sushi_plates,room_lighting,window_light]:
		add_child(layer)
	window_light.light_cull_mask = DAYLIT_ROOM_LAYER
	window_light.hide()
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
				var sized_rug: bool = key.w == RUG_LAYER and item[0] in Facilities.RUGS and item.size() == 3 and item[2] is Vector2i and item[2] == clamp_rug_size(item[2])
				var tuned_light: bool = (key.w == 1 and item[0] in Facilities.LAMPS + Facilities.LIGHTS
					or key.w == COUNTERTOP_LAYER and item[0] in Facilities.LIGHTS) and item.size() == 3 and valid_light_settings(item[2])
				var gate_state: bool = key.w in [2,3] and item[0] in GATES and item.size() == 3 and item[2] is bool
				if item.size() == 3 and not (sized_rug or tuned_light or gate_state or (item[0] in PERSISTENT_PIECES and item[2] is String) or (item[0] == "Register" and item[2] is int) or (item[0] == Facilities.EXAM_TABLE and item[2] == "wide") or (key.w == 1 and wide_tv(item))):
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
				if id is String and structure is Dictionary and structure.get("type") in Facilities.TYPES and structure.get("cell") is Vector2i and on_board(structure.cell):
					structures[id] = structure
				else:
					save_ok = false
		else:
			save_ok = false
		var saved_off = cfg.get_value("lighting","unpowered_fixtures",false)
		if saved_off is Array:
			for key in saved_off:
				if key is Vector4i and pieces.get(key,[""])[0] in Facilities.LAMPS + Facilities.LIGHTS:
					unpowered_fixtures[key] = true
		else:
			var saved_power = cfg.get_value("lighting","powered_fixtures",false)
			if saved_power is Array:
				legacy_powered_fixtures = saved_power
	elif err != ERR_FILE_NOT_FOUND:
		save_ok = false
	for key: Vector4i in pieces.keys():
		var item: Array = pieces[key]
		if key.w == 1 and item[0] in Facilities.COUNTERTOP_FIXTURES:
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

static func story_at(height: float) -> int:
	return clampi(roundi(height/STORY_HEIGHT),0,MAX_STORIES-1)

static func story_of(cell: Vector2i) -> int:
	return floori(float(cell.y-WORLD.position.y+1)/STORY_STRIDE)

static func story_bounds(story: int) -> Rect2i:
	return Rect2i(WORLD.position+STORY_OFFSET*story,WORLD.size)

static func on_board(cell: Vector2i) -> bool:
	var story := story_of(cell)
	return story >= 0 and story < MAX_STORIES and story_bounds(story).has_point(cell)

static func cell_at(world: Vector3) -> Vector2i:
	var local := (world-ORIGIN)/STEP
	var z := clampi(floori(local.z),WORLD.position.y-1,WORLD.end.y)
	return Vector2i(floori(local.x),z)+STORY_OFFSET*story_at(world.y)

static func center(cell: Vector2i) -> Vector3:
	var story := story_of(cell)
	return ORIGIN + Vector3((cell.x+.5)*STEP,story*STORY_HEIGHT,(cell.y-story*STORY_STRIDE+.5)*STEP)

static func floor_at(layout: Dictionary, cell: Vector2i) -> bool:
	return layout.get(Vector4i(0,cell.x,cell.y,0),[""])[0] in FLOOR_FINISHES

static func lift_at(layout: Dictionary, cell: Vector2i) -> String:
	return layout.get(Vector4i(0,cell.x,cell.y,1),[""])[0]

static func lift_connects(layout: Dictionary, a: Vector2i, b: Vector2i) -> bool:
	var kind := lift_at(layout,a)
	return kind in LIFTS and lift_at(layout,b) == kind and floor_at(layout,a) and floor_at(layout,b)

static func edge_key(a: Vector2i, b: Vector2i) -> Vector4i:
	return Vector4i(0,maxi(a.x,b.x),maxi(a.y,b.y),2 if a.x != b.x else 3)

static func indoor_areas(layout: Dictionary, sites: Dictionary) -> Dictionary:
	var enclosed := {}
	var finished := {}
	var rooms: Array[Dictionary] = []
	if not layout.keys().any(is_wall_layer):
		return {"enclosed":enclosed,"finished":finished,"rooms":rooms}
	var visited := {}
	var starts: Array[Vector2i] = []
	var stories := {}
	for key: Vector4i in layout:
		var cell := Vector2i(key.y,key.z)
		if key.w in [2,3]:
			stories[story_of(cell)] = true
		if key.w == 0 and floor_at(layout,cell):
			starts.append(cell)
	for site: Dictionary in sites.values():
		starts.append(site.cell)
	# The padded border connects the open tiles around each story.
	for story: int in stories:
		var bounds := story_bounds(story).grow(1)
		wall_enclosure(bounds.position,bounds,layout,visited)
	for start in starts:
		var story := story_of(start)
		if not stories.has(story) or visited.has(start):
			continue
		var inside := wall_enclosure(start,story_bounds(story).grow(1),layout,visited)
		for cell in inside:
			enclosed[cell] = inside
		if not inside.all(func(cell: Vector2i): return floor_at(layout,cell)):
			continue
		var tiles := {}
		rooms.append(tiles)
		for cell in inside:
			tiles[cell] = true
			finished[cell] = tiles
	# Join rooms on each story before testing which private lifts keep a single structure.
	var doors: Array[Vector4i] = []
	var lifts: Array[Vector4i] = []
	for key: Vector4i in layout:
		if layout[key][0] == "Door":
			doors.append(key)
		elif layout[key][0] == PRIVATE_LIFT:
			var cell := Vector2i(key.y,key.z)
			if lift_connects(layout,cell,cell+STORY_OFFSET):
				lifts.append(key)
	for key: Vector4i in doors+lifts:
		var cell := Vector2i(key.y,key.z)
		var private_lift: bool = layout[key][0] == PRIVATE_LIFT
		var other := cell+STORY_OFFSET if private_lift else cell-(Vector2i.RIGHT if key.w == 2 else Vector2i.DOWN)
		var a: Dictionary = finished.get(cell,{})
		var b: Dictionary = finished.get(other,{})
		if a.is_empty() or b.is_empty() or is_same(a,b):
			continue
		if private_lift and sites.values().filter(func(site): return a.has(site.cell) or b.has(site.cell)).size() > 1:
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
			if not bounds.has_point(neighbor) or visited.has(neighbor):
				continue
			var edge := edge_key(cell,neighbor)
			# Fences block movement but leave their enclosure outdoors.
			if not layout.has(edge) or layout[edge][0] in FARM_EDGES:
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
	clear_deletion()
	if nodes.has(source_key):
		nodes[source_key].show()
		var attachment := source_key+COUNTERTOP_OFFSET
		if source_key.w == 1 and nodes.has(attachment):
			nodes[attachment].show()
	highlight(NONE)
	moving = false
	source_key = NONE
	resize_room = null
	reset_preview()

func reset_preview() -> void:
	stroke.clear()
	room_resize_plan = {}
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
	var story := story_at(world.y)
	var offset := story*STORY_STRIDE
	var local: Vector3 = (world - ORIGIN) / STEP
	local.z += offset
	var x := floori(local.x)
	var z := floori(local.z)
	if not story_bounds(story).has_point(Vector2i(x,z)):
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

	var layer := 0 if tool in ["Water",Facilities.WARM_POOL,"Path"] or FLOOR_COLORS.has(tool) else 1
	if tool in Facilities.RUGS:
		layer = RUG_LAYER
	var support_key: Vector4i = occupied_cells.get(Vector2i(x,z),Vector4i(0,x,z,1))
	var support: Array = pieces.get(support_key,["",0])
	if tool in Facilities.COUNTERTOP_FIXTURES or supports_surface_item(support[0],tool):
		layer = COUNTERTOP_LAYER
		x = support_key.y
		z = support_key.z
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
		status = "Build flooring directly below this tile first" if story > 0 else ("Choose clear ground for water" if tool in ["Water",Facilities.WARM_POOL] else "Choose a tile off the road")
		return
	if is_wall_layer(target) and not wall_fits(target):
		target = NONE
		status = "This fence needs clear space" if tool in FENCES else "This wall needs clear space"
		return
	if tool in OPENINGS and not is_wall(target):
		target = NONE
		status = "Place a %s on an existing wall" % tool.to_lower()
		return
	var item := [tool,turns]
	if layer == RUG_LAYER:
		item.append(active_rug_size())
	if tool == Facilities.EXAM_TABLE:
		item.append("wide")
	if moving and wide_tv(pieces[source_key]):
		item.append("wide")
	if layer in [1,RUG_LAYER]:
		var valid := fits(target,item)
		for cell: Vector2i in cells(target,item):
			var tile := MeshInstance3D.new()
			tile.mesh = footprint
			tile.position = center(cell)+Vector3.UP*.095
			tile.set_instance_shader_parameter("tint",Color("6be4ae") if valid else Color("fc846e"))
			preview.add_child(tile)
		if not valid:
			target = NONE
			status = "Place the lift on a clear floor tile" if tool in LIFTS else ("This rug needs clear flooring without walls or other rugs" if layer == RUG_LAYER else "This piece needs clear space")
			return
	if layer == COUNTERTOP_LAYER:
		if not fits(target,item):
			if supports_surface_item(support[0],tool):
				status = "This surface already has an item"
			elif tool in Facilities.COUNTERTOP_SINKS:
				status = "Place this sink on a kitchen counter"
			else:
				status = "Place this appliance on a kitchen bench"
			target = NONE
			return
		item[1] = posmod(turns+support[1],4)
		item.append(surface_offset(support[0],support[1]))
	elif moving and source_key.w == COUNTERTOP_LAYER and layer == 1:
		item[1] = posmod(turns+pieces[source_key-COUNTERTOP_OFFSET][1],4)
	if filling and (FLOOR_COLORS.has(tool) or tool in WALL_FINISHES or tool in FENCES):
		preview_fill(target)
	else:
		var carries_item := moving and source_key.w == 1 and pieces.has(source_key+COUNTERTOP_OFFSET)
		if tool in Facilities.COUNTERS:
			item.append(piece_connections(target,turns,Facilities.COUNTERS,source_key))
		elif tool == Landscape.HEDGE:
			item.append(piece_connections(target,turns,[Landscape.HEDGE],source_key))
		elif tool in ["Café table","Dining table"]:
			item.append(carries_item)
		draw_piece(preview,target,item,true)
		if carries_item:
			draw_piece(preview,target+COUNTERTOP_OFFSET,moved_surface_item(turns)+[surface_offset(tool,turns)],true)
		status = "Preview · " + tool

func aim_farm_edge(key: Vector4i) -> void:
	reset_preview()
	if not wall_fits(key):
		status = "This fence or gate needs clear space"
		return
	if filling:
		preview_fill(key)
		return
	target = key
	draw_piece(preview,key,[tool,0],true)
	status = "Preview · " + tool

func aim_wall_decor(wall: Vector4i) -> void:
	if wall.w in [4,5]:
		wall.w -= 2
	if not is_wall_layer(wall) or not valid_wall_decor(tool,pieces.get(wall,[""])[0]):
		status = "Choose a solid wall" if tool in SOLID_WALL_DECOR else "Choose a wall or shopfront"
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
	var merged := merge_tv(next,key) if item[0] in Facilities.TVS else NONE
	var rotated := key if merged == NONE else merged
	apply(next)
	if pieces.get(rotated) == next[rotated]:
		grab(rotated)
		status = "%s · %d°" % [tool,turns*90] if merged == NONE else "Combined into a larger TV"

static func style_family(style: String) -> Array:
	for family: Array in STYLE_FAMILIES:
		if style in family:
			return family
	return []

func can_replace_style(key: Vector4i, style: String) -> bool:
	var previous: String = pieces.get(key,[""])[0]
	return previous != style and previous in style_family(style)

func replace_style(key: Vector4i, style: String) -> void:
	if not can_replace_style(key,style):
		return
	var item: Array = pieces[key].duplicate()
	if key.w == RUG_LAYER and item.size() == 2:
		item.append(rug_size(item))
	item[0] = style
	if not fits(key,item,key):
		status = "This design needs clear space"
		return
	var next := pieces.duplicate()
	next[key] = item
	apply(next)

static func clamp_rug_size(size: Vector2i) -> Vector2i:
	return size.clampi(MIN_RUG_SIDE,MAX_RUG_SIDE)

static func rug_size(item: Array) -> Vector2i:
	return item[2] if item.size() == 3 else Facilities.rug_size(item[0])

func active_rug_size() -> Vector2i:
	if source_key.w == RUG_LAYER:
		return rug_size(pieces[source_key])
	return rug_dimensions if rug_dimensions != Vector2i.ZERO else Facilities.rug_size(tool)

func resize_rug(delta: Vector2i) -> void:
	var current := active_rug_size()
	var size := clamp_rug_size(current+delta)
	if size == current:
		return
	if source_key.w == RUG_LAYER:
		var key := source_key
		var item := [tool,pieces[key][1],size]
		if not fits(key,item):
			status = "This rug needs clear flooring without walls or other rugs"
			return
		var next := pieces.duplicate()
		next[key] = item
		apply(next)
		if pieces[key] == item:
			grab(key)
			status = "Saved"
	else:
		rug_dimensions = size
		if has_point:
			aim(point)

func draw_wall_run(first: Vector3, last: Vector3) -> void:
	aim(first)
	if target == NONE:
		return
	var bounds := story_bounds(story_at(first.y))
	var start: Vector3 = (first - ORIGIN)/STEP
	var end: Vector3 = (last - ORIGIN)/STEP
	start.z += bounds.position.y-WORLD.position.y
	end.z += bounds.position.y-WORLD.position.y
	var a := Vector2i(floori(start.x),floori(start.z))
	var b := Vector2i(clampi(floori(end.x),WORLD.position.x,WORLD.end.x-1),clampi(floori(end.z),bounds.position.y,bounds.end.y-1))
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
			status = "This fence needs clear space" if tool in FENCES else "This wall needs clear space"
			return
	target = stroke[0]
	clear(preview)
	for edge in stroke:
		draw_piece(preview,edge,[tool,0],true)
	status = "Preview · %d %s sections" % [stroke.size(),"fence" if tool in FENCES else "wall"]

func preview_fill(start: Vector4i) -> void:
	stroke.clear()
	clear(preview)
	target = NONE
	var finish: String = pieces.get(start,["",0])[0]
	if is_wall_layer(start):
		var finishes := FENCES if tool in FENCES else WALL_FINISHES
		if finish not in finishes:
			status = "Choose an existing fence to fill" if tool in FENCES else "Choose an existing wall to fill"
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
			if finish.is_empty() and not story_bounds(story_of(cell)).grow(-1).has_point(cell):
				target = NONE
				stroke.clear()
				status = "Enclose the grass with fences before filling" if tool in FARM_GROUND else "Enclose the grass with walls before filling"
				return
			for direction in [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]:
				var next: Vector2i = cell + direction
				var candidate := Vector4i(0,next.x,next.y,0)
				var edge := Vector4i(0,maxi(cell.x,next.x),maxi(cell.y,next.y),2 if cell.x != next.x else 3)
				if on_board(next) and ground_accepts(next) and (not pieces.has(edge) or gate_is_open(pieces[edge])) and not visited.has(candidate) and pieces.get(candidate,["",0])[0] == finish:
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
	var sections := "fence sections" if tool in FENCES else "wall sections"
	status = "Fill preview · %d %s" % [stroke.size(),"tiles" if start.w == 0 else sections]

func wall_ends(key: Vector4i) -> Array[Vector2i]:
	var start := Vector2i(key.y,key.z)
	return [start,start + (Vector2i.DOWN if key.w == 2 else Vector2i.RIGHT)]

func preview_wall_resize(drag: Vector3) -> void:
	reset_preview()
	clear_deletion()
	set_outline(highlighted,outline)
	var kind := "fence" if tool in FENCES else "wall"
	status = "Drag along the %s from an open end" % kind
	var along_drag := drag.z if source_key.w == 2 else drag.x
	var across_drag := drag.x if source_key.w == 2 else drag.z
	if is_room_wall(source_key):
		if resize_room == null:
			resize_room = room_resize_context()
		if not resize_room.is_empty():
			status = "Drag across the wall to resize the room"
			if not resize_room.has("walls"):
				status = "Choose a wall that separates enclosed rooms or borders the outdoors"
				return
			var distance := across_drag if resize_room.normal.x+resize_room.normal.y > 0 else -across_drag
			var tiles := roundi(distance/STEP)
			if tiles != 0:
				preview_room_resize(tiles)
			return
		if not is_wall(source_key):
			status = "Drag a solid wall to resize a standalone run"
			return
	var offset := roundi(along_drag/STEP)
	if offset == 0 or absf(across_drag) > absf(along_drag):
		return
	var along := Vector4i(0,0,1,0) if source_key.w == 2 else Vector4i(0,1,0,0)
	var item: Array = pieces[source_key]
	var first := source_key
	var last := source_key
	while pieces.get(first-along) == item:
		first -= along
	while pieces.get(last+along) == item:
		last += along
	var length := last.y-first.y+last.z-first.z+1
	var from_start := source_key.y-first.y+source_key.z-first.z
	var use_start := offset < 0 if length == 1 else from_start*2 < length-1
	var end := first if use_start else last
	var outward := -along if use_start else along
	var change := -offset if use_start else offset
	if resize_tip_is_joined(end,outward):
		status = "This %s end is joined. Drag from an open end to resize." % kind
		return
	for i in range(1,change+1):
		var edge := end+outward*i
		var cell := Vector2i(edge.y,edge.z)
		var across := Vector2i.RIGHT if edge.w == 2 else Vector2i.DOWN
		if pieces.has(edge) or not (on_board(cell) or on_board(cell-across)) or not wall_fits(edge):
			break
		stroke.append(edge)
		draw_piece(preview,edge,item,true)
		if resize_tip_is_joined(edge,outward):
			break
	for i in mini(-change,length-1):
		var edge := end-outward*i
		if resize_tip_is_joined(edge,outward):
			break
		deletion[edge] = true
		set_outline(edge,outline)
	if not stroke.is_empty():
		status = "Extend %s to %d sections" % [kind,length+stroke.size()]
	elif not deletion.is_empty():
		status = "Shorten %s to %d sections" % [kind,length-deletion.size()]
	else:
		status = "This %s can’t be extended here" % kind

func resize_tip_is_joined(edge: Vector4i, outward: Vector4i) -> bool:
	var tip := wall_ends(edge)[int(outward.y+outward.z > 0)]
	var cross := Vector4i(0,tip.x,tip.y,5-edge.w)
	var cross_step := Vector4i(0,1,0,0) if cross.w == 3 else Vector4i(0,0,1,0)
	return (pieces.has(edge+outward) and not deletion.has(edge+outward)) or pieces.has(cross) or pieces.has(cross-cross_step)

func room_resize_context() -> Dictionary:
	var across := Vector2i.RIGHT if source_key.w == 2 else Vector2i.DOWN
	var along := Vector2i(across.y,across.x)
	var cell := Vector2i(source_key.y,source_key.z)
	var bounds := story_bounds(story_of(cell)).grow(1)
	var outside := {}
	wall_enclosure(bounds.position,bounds,pieces,outside)
	var positive := outside.has(cell)
	var negative := outside.has(cell-across)
	if positive and negative:
		return {}
	var shared := not positive and not negative
	var normal := across if positive or shared else -across
	var inner := cell-across if normal == across else cell
	var inside := {}
	wall_enclosure(inner,bounds,pieces,inside)
	var other := outside
	if shared:
		if inside.has(inner+normal):
			return {"blocked":true}
		other = {}
		wall_enclosure(inner+normal,bounds,pieces,other)
	var first := inner
	while inside.has(first-along) and other.has(first-along+normal) and is_room_wall(edge_key(first-along,first-along+normal)):
		first -= along
	var walls: Array[Vector4i] = []
	var tile := first
	while inside.has(tile) and other.has(tile+normal) and is_room_wall(edge_key(tile,tile+normal)):
		walls.append(edge_key(tile,tile+normal))
		tile += along
	return {"walls":walls,"first":first,"normal":normal,"along":along,"inside":inside,"other":other,"shared":shared}

func preview_room_resize(distance: int) -> void:
	var walls: Array[Vector4i] = resize_room.walls
	var normal: Vector2i = resize_room.normal
	var along: Vector2i = resize_room.along
	var first: Vector2i = resize_room.first
	var inside: Dictionary = resize_room.inside
	var other: Dictionary = resize_room.other
	var shared: bool = resize_room.shared
	if shared and distance < 0:
		first += normal
		normal = -normal
		distance = -distance
		inside = resize_room.other
		other = resize_room.inside
	var growing := distance > 0
	var changes := {}
	var tiles := {}
	var decor_moves := {}
	var sites := structures.duplicate()
	var shift := Vector4i(0,normal.x*distance,normal.y*distance,0)
	var decor_layer := Vector4i(0,0,0,2)
	status = "The room needs clear space and connected corners"
	if absi(distance) >= maxi(WORLD.size.x,WORLD.size.y):
		return
	# Each lane sweeps one strip of floor. Its two outer seams are the adjoining walls.
	for lane in walls.size():
		var wall := walls[lane]
		var interior := first+along*lane
		var moved := wall+shift
		if not wall_fits(moved) or (not growing and not inside.has(interior+normal*distance)):
			return
		if shared and not other.has(interior+normal*(distance+1)):
			status = "Both rooms need space on their side of the wall"
			return
		changes[wall] = null
		changes[moved] = pieces[wall]
		if pieces.has(wall+decor_layer):
			changes[wall+decor_layer] = null
			changes[moved+decor_layer] = pieces[wall+decor_layer]
		if christmas_placements.has(wall+decor_layer):
			decor_moves[wall+decor_layer] = moved+decor_layer
		var inner_floor: Array = pieces[Vector4i(0,interior.x,interior.y,0)] if floor_at(pieces,interior) else []
		var door: bool = pieces[wall][0] in DOORS
		for depth in absi(distance):
			var tile := interior+normal*(depth+1 if growing else -depth)
			var floor_key := Vector4i(0,tile.x,tile.y,0)
			if not on_board(tile) or occupied_cells.has(tile) or rug_cells.has(tile) or pieces.has(floor_key+Vector4i(0,0,0,1)):
				status = "Move items out of the way before resizing the room"
				return
			if growing:
				if not other.has(tile) or asphalt.has(tile):
					return
				if pieces.has(floor_key) and not ((shared and floor_at(pieces,tile)) or (not shared and door and pieces[floor_key][0] == "Path")):
					return
				if not inner_floor.is_empty():
					if story_of(tile) > 0 and not floor_at(pieces,tile-STORY_OFFSET):
						status = "Build flooring below the new room tiles first"
						return
					changes[floor_key] = inner_floor
			else:
				if not inside.has(tile) or floor_at(pieces,tile+STORY_OFFSET):
					return
				if pieces.has(floor_key):
					changes[floor_key] = ["Path",0] if door and story_of(tile) == 0 else null
			tiles[tile] = true
			for step: Vector2i in STEPS:
				var neighbor := tile+step
				var edge := edge_key(tile,neighbor)
				var side := (lane == 0 and step == -along) or (lane == walls.size()-1 and step == along)
				if side:
					var corner := edge_key(interior,interior+step)
					if shared:
						if inside.has(neighbor):
							if not is_wall(edge) or pieces.has(edge+decor_layer) or christmas_placements.has(edge+decor_layer):
								return
							changes[edge] = null
						elif not pieces.has(edge) and other.has(neighbor):
							if not wall_fits(edge):
								return
							changes[edge] = pieces[corner] if is_wall(corner) else ["Wall",0]
						elif not is_room_wall(edge):
							return
						continue
					if not is_room_wall(corner):
						return
					if growing:
						if not other.has(neighbor) or pieces.has(edge) or not wall_fits(edge):
							return
						changes[edge] = pieces[corner] if is_wall(corner) else [tool if is_wall(source_key) else "Wall",0]
					elif other.has(neighbor):
						if not is_wall(edge) or pieces.has(edge+decor_layer) or christmas_placements.has(edge+decor_layer):
							status = "An adjoining wall has an opening or decoration in the way"
							return
						changes[edge] = null
					elif inside.has(neighbor) or not is_room_wall(edge):
						return
				elif pieces.has(edge) and edge != wall:
					return
	for id: String in structures:
		var site: Dictionary = structures[id]
		var anchor: Vector2i = site.cell
		if growing and not shared and site.type in Facilities.OUTDOOR_VENUES:
			var site_bounds := outdoor_site(anchor)
			if tiles.keys().any(func(tile): return site_bounds.has_point(tile)):
				return
		if not tiles.has(anchor):
			continue
		if growing and not shared:
			return
		sites[id] = site.duplicate()
		while tiles.has(anchor):
			anchor += normal if shared else -normal
		sites[id].cell = anchor
	var layout := pieces.duplicate()
	for key: Vector4i in changes:
		if changes[key] == null:
			layout.erase(key)
		else:
			layout[key] = changes[key]
	if shared:
		var bounds := story_bounds(story_of(first)).grow(1)
		var larger := {}
		var smaller := {}
		wall_enclosure(first,bounds,layout,larger)
		wall_enclosure(first+normal*(distance+1),bounds,layout,smaller)
		if larger.size() != inside.size()+tiles.size() or smaller.size() != other.size()-tiles.size() \
			or not inside.keys().all(func(tile): return larger.has(tile)) \
			or not tiles.keys().all(func(tile): return larger.has(tile)) \
			or not smaller.keys().all(func(tile): return other.has(tile)):
			status = "This move would break a room's enclosure"
			return
	room_resize_plan = {"layout":layout,"tiles":tiles,"decor":decor_moves,"sites":sites}
	for key: Vector4i in changes:
		if changes[key] == null:
			deletion[key] = true
			set_outline(key,outline)
		else:
			draw_piece(preview,key,changes[key],true)
	status = "%s room by %d %s" % ["Expand" if growing else "Shrink",absi(distance),"tile" if absi(distance) == 1 else "tiles"]
	if shared:
		status = "Move shared wall by %d %s" % [distance,"tile" if distance == 1 else "tiles"]

func paint_area(first: Vector3, last: Vector3) -> void:
	aim(first)
	if target.x < 0:
		return
	var bounds := story_bounds(story_at(first.y))
	var end := cell_at(last).clamp(bounds.position,bounds.end-Vector2i.ONE)
	var x2 := end.x
	var z2 := end.y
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

static func wide_tv(item: Array) -> bool:
	return item[0] in Facilities.TVS and item.size() == 3 and item[2] == "wide"

func cells(key: Vector4i, item: Array) -> Array[Vector2i]:
	var start := Vector2i(key.y,key.z)
	var result: Array[Vector2i] = [start]
	var forward: Vector2i = [Vector2i.DOWN,Vector2i.RIGHT,Vector2i.UP,Vector2i.LEFT][posmod(item[1],4)]
	var side := Vector2i(forward.y,-forward.x)
	if key.w == RUG_LAYER:
		var size := rug_size(item)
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
	elif wide_tv(item) or item[0] in ["Bench","Pond","Two-player cabinet",Facilities.CROP_BED] + STANDS + Facilities.COUCHES:
		result.append(start+side)
		if item[0] in ["Pond",Facilities.CROP_BED]:
			result.append_array([start+forward,start+forward+side])
	return result

static func supports_surface_item(support: String, item: String) -> bool:
	if item == Facilities.FERN or item in Facilities.LIGHTS:
		return support in Facilities.COUNTERS or Facilities.TABLETOP_HEIGHTS.has(Facilities.fixture_kind(support)) or (support == "Bench" and item in Facilities.LIGHTS)
	return item in Facilities.COUNTERTOP_FIXTURES and support in Facilities.COUNTERS

static func surface_height(support: String) -> float:
	if support == "Bench":
		return .39
	return Facilities.TABLETOP_HEIGHTS.get(Facilities.fixture_kind(support),HomeArt.COUNTER_HEIGHT)

static func surface_offset(support: String, turn: int) -> Vector3:
	var lift := Vector3.UP*surface_height(support)
	if support == "Bench":
		lift += Vector3.RIGHT.rotated(Vector3.UP,turn*PI/2)*STEP/2
	return lift

func fits(key: Vector4i, item: Array, ignored_piece := source_key) -> bool:
	var tile := Vector2i(key.y,key.z)
	if item[0] in LIFTS and not floor_at(pieces,tile):
		return false
	if key.w == COUNTERTOP_LAYER:
		return supports_surface_item(pieces.get(key-COUNTERTOP_OFFSET,[""])[0],item[0]) and (not pieces.has(key) or key == ignored_piece)
	if item[0] in Facilities.COUNTERTOP_FIXTURES:
		return false
	var footprint_cells := cells(key,item)
	if key.w == RUG_LAYER:
		return rug_floor_fits(footprint_cells,pieces) and footprint_cells.all(
			func(cell): return rug_cells.get(cell,ignored_piece) == ignored_piece)
	for cell in footprint_cells:
		if not on_board(cell) or (story_of(cell) > 0 and not floor_at(pieces,cell)):
			return false
		if key.w == 1 and lift_at(pieces,cell) in LIFTS and Vector4i(0,cell.x,cell.y,1) != ignored_piece:
			return false
		if asphalt.has(cell) or (occupied_cells.has(cell) and occupied_cells[cell] != ignored_piece):
			return false
		for step: Vector2i in STEPS:
			if cell+step in footprint_cells and pieces.has(edge_key(cell,cell+step)):
				return false
	return true

func rug_floor_fits(tiles: Array[Vector2i], layout: Dictionary) -> bool:
	for cell in tiles:
		if not on_board(cell) or not floor_at(layout,cell):
			return false
		for step in [Vector2i.RIGHT,Vector2i.DOWN]:
			if cell+step in tiles and layout.has(edge_key(cell,cell+step)):
				return false
	return true

func ground_accepts(cell: Vector2i) -> bool:
	if story_of(cell) > 0:
		return tool in FLOOR_FINISHES and floor_at(pieces,cell-STORY_OFFSET)
	return not asphalt.has(cell) and (tool not in ["Water",Facilities.WARM_POOL] or not occupied_cells.has(cell)
		or pieces.get(occupied_cells[cell],[""])[0] in ["Water",Facilities.WARM_POOL])

func wall_fits(key: Vector4i) -> bool:
	var cell := Vector2i(key.y,key.z)
	var previous := cell - (Vector2i.RIGHT if key.w == 2 else Vector2i.DOWN)
	if story_of(cell) > 0 and not (floor_at(pieces,cell-STORY_OFFSET) or floor_at(pieces,previous-STORY_OFFSET)):
		return false
	return (not occupied_cells.has(cell) or occupied_cells[cell] != occupied_cells.get(previous)) \
		and (not rug_cells.has(cell) or rug_cells[cell] != rug_cells.get(previous))

static func valid_wall_decor(item: String, support: String) -> bool:
	return support in WALL_FINISHES or (item in Christmas.WALL_DECOR and (support in WINDOWS or (support == "Door" and item == Christmas.LIGHTS)))

func merge_tv(layout: Dictionary, key: Vector4i) -> Vector4i:
	var item: Array = layout[key]
	if wide_tv(item):
		return NONE
	var tile := Vector2i(key.y,key.z)
	var side: Vector2i = STEPS[posmod(1-item[1],4)]
	for direction in [1,-1]:
		var neighbor: Vector2i = tile+side*direction
		var other := Vector4i(0,neighbor.x,neighbor.y,1)
		var tv: Array = layout.get(other,["",0])
		if tv[0] not in Facilities.TVS or wide_tv(tv) or tv[1] != item[1] or layout.has(edge_key(tile,neighbor)):
			continue
		var anchor := key if direction == 1 else other
		layout[anchor] = item + ["wide"]
		layout.erase(other if direction == 1 else key)
		return anchor
	return NONE

func commit(type := "", anchor := Vector2i.ZERO) -> String:
	if moving and is_resizable_edge(source_key):
		if not room_resize_plan.is_empty():
			apply(room_resize_plan.layout,false,room_resize_plan.sites,room_resize_plan.tiles,room_resize_plan.decor)
			return ""
		if not stroke.is_empty() or not deletion.is_empty():
			var resized := pieces.duplicate()
			for key in stroke:
				resized[key] = pieces[source_key]
			for key in deletion:
				resized.erase(key)
			var next_structures := structures
			if structures.values().any(func(site): return site.type == Facilities.HOME):
				next_structures = refit_homes(indoor_areas(pieces,structures),resized)
			apply(resized,false,next_structures)
		return ""
	if tool in Christmas.DECOR:
		refresh_christmas_season()
		if not christmas_unlocked or not christmas_season:
			return ""
	if target.x < 0 or (tool in OPENINGS and not is_wall(target)):
		return ""
	if (target.w == COUNTERTOP_LAYER or tool in Facilities.COUNTERTOP_FIXTURES) and not fits(target,[tool,turns]):
		return ""
	var next := pieces.duplicate()
	var merged := NONE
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
		elif target.w == RUG_LAYER:
			item.append(active_rug_size())
		if tool == Facilities.EXAM_TABLE and item.size() == 2:
			item.append("wide")
		if target.w == COUNTERTOP_LAYER:
			item[1] = posmod(turns+pieces[target-COUNTERTOP_OFFSET][1],4)
		if tool in Facilities.TVS and not fits(target,item):
			return ""
		var previous: Array = pieces.get(target,[""])
		if tool in GATES and previous[0] in GATES and previous.size() > 2:
			item.append(previous[2])
		next[target] = item
		if tool in Facilities.TVS:
			merged = merge_tv(next,target)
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
		if merged != NONE and status == "Saved":
			status = "Combined into a larger TV"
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

func is_room_wall(key: Vector4i) -> bool:
	return key.w in [2,3] and pieces.has(key) and pieces[key][0] in WALL_FINISHES + OPENINGS

func is_resizable_edge(key: Vector4i) -> bool:
	return is_room_wall(key) or (pieces.has(key) and pieces[key][0] in FENCES)

static func is_wall_layer(key: Vector4i) -> bool:
	return key.w in [2,3,4,5]

func pick(camera: Camera3D, at: Vector2, story := -1) -> Vector4i:
	var origin := camera.project_ray_origin(at)
	var direction := camera.project_ray_normal(at)
	var best := INF
	var result := NONE
	for key: Vector4i in nodes:
		if not nodes[key].visible or (story >= 0 and story_of(Vector2i(key.y,key.z)) != story):
			continue
		for part in nodes[key].get_children():
			if not part is MeshInstance3D:
				continue
			var local: Transform3D = part.global_transform.affine_inverse()
			var hit = part.get_aabb().intersects_ray(local * origin, local.basis * direction)
			if hit != null:
				if key.w == RUG_LAYER:
					var point_on_rug: Vector3 = part.transform * hit
					var radii := (Vector2(rug_size(pieces[key]))*STEP-Vector2(.06,.06))/2
					if (Vector2(point_on_rug.x,point_on_rug.z)/radii).length_squared() > 1.0:
						continue
				var distance := origin.distance_to(part.global_transform * Vector3(hit))
				if distance < best:
					best = distance
					result = key
	if result == NONE and story <= 0:
		var ground = Plane(Vector3.UP,.08).intersects_ray(origin,direction)
		if ground != null:
			var cell: Vector2i = cell_at(ground)
			if asphalt.has(cell):
				var road: Vector2i = asphalt[cell]
				return Vector4i(0,road.x,road.y,0)
	return result

func covering_walls(point: Vector3, direction: Vector3, walls: Dictionary) -> void:
	var story := story_at(point.y)
	var end := point + direction * ((story*STORY_HEIGHT+1.24-point.y)/maxf(.075,direction.y))
	var first := cell_at(point)
	var last := cell_at(Vector3(end.x,point.y,end.z))
	for x in range(mini(first.x,last.x),maxi(first.x,last.x)+2):
		for z in range(mini(first.y,last.y),maxi(first.y,last.y)+2):
			for layer in [2,3]:
				var key := Vector4i(0,x,z,layer)
				if walls.has(key) or not pieces.has(key) or pieces[key][0] in FARM_EDGES:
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
	update_story_visibility()

func show_story(story: int) -> void:
	if visible_story == story:
		return
	visible_story = story
	update_story_visibility()

func update_story_visibility() -> void:
	var moving_piece := moving and not is_resizable_edge(source_key)
	for key: Vector4i in nodes:
		var above := visible_story >= 0 and story_of(Vector2i(key.y,key.z)) > visible_story
		var covered := key.w in [4,5] and lowered_walls.has(key-Vector4i(0,0,0,2))
		nodes[key].visible = not above and not covered and not (moving_piece and key in [source_key,source_key+COUNTERTOP_OFFSET])
	for plate: Node3D in sushi_plates.get_children():
		plate.visible = visible_story < 0 or story_at(plate.position.y) <= visible_story

func show_fixture_warnings(unreachable: Dictionary) -> void:
	for key: Vector4i in nodes:
		var piece: Node3D = nodes[key]
		var warning := piece.get_node_or_null("UnreachableWarning") as Label3D
		if not unreachable.has(key):
			if warning != null:
				piece.remove_child(warning)
				warning.queue_free()
			continue
		if warning != null:
			continue
		var footprint := Vector3.ZERO
		var tiles := cells(key,pieces[key])
		for tile: Vector2i in tiles:
			footprint += center(tile)
		var at := piece.to_local(footprint/tiles.size())
		var top := 0.0
		for mesh: MeshInstance3D in piece.find_children("*","MeshInstance3D",true,false):
			var bounds: AABB = piece.global_transform.affine_inverse()*mesh.global_transform*mesh.get_aabb()
			top = maxf(top,bounds.end.y)
		warning = Label3D.new()
		warning.name = "UnreachableWarning"
		warning.text = "!"
		warning.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		warning.font_size = 48
		warning.pixel_size = .009
		warning.modulate = Color("a74139")
		warning.outline_modulate = Color("fff4df")
		warning.outline_size = 12
		warning.position = Vector3(at.x,top+.23,at.z)
		piece.add_child(warning)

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

func can_grab(key: Vector4i) -> bool:
	return pieces.has(key) and (key.w in [1,4,5,COUNTERTOP_LAYER,RUG_LAYER] or is_resizable_edge(key))

func grab(key: Vector4i) -> void:
	cancel()
	if can_grab(key):
		moving = true
		source_key = key
		tool = pieces[key][0]
		turns = pieces[key][1]
		if key.w == COUNTERTOP_LAYER:
			turns = posmod(turns-pieces[key-COUNTERTOP_OFFSET][1],4)
		highlight(key)
		status = "Drag to a clear square"
		if is_resizable_edge(key):
			status = "Drag along the fence from an open end" if tool in FENCES else "Drag a room wall inward or outward"

func clear_deletion() -> void:
	for key: Vector4i in deletion:
		set_outline(key,null)
	deletion.clear()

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
	var area := Rect2i(upper_left,lower_right-upper_left+Vector2i.ONE).intersection(story_bounds(story_of(start)))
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

func apply(next: Dictionary, undoing := false, next_structures = null, room_tiles := {}, decor_moves := {}) -> void:
	if next_structures == null:
		next_structures = structures
	if not undoing:
		for key: Vector4i in pieces:
			if key.w != 0 or pieces[key][0] not in FLOOR_FINISHES or floor_at(next,Vector2i(key.y,key.z)):
				continue
			var above := Vector2i(key.y,key.z)+STORY_OFFSET
			if floor_at(next,above):
				status = "Remove the flooring on the story above first"
				return
	var base := next.duplicate()
	var seasonal := christmas_placements.duplicate()
	if undoing:
		seasonal = history.back().christmas.duplicate()
	else:
		for key: Vector4i in decor_moves:
			seasonal[decor_moves[key]] = seasonal[key]
			seasonal.erase(key)
		for key: Vector4i in christmas_placements:
			if pieces.get(key) == christmas_placements[key] and key not in next:
				seasonal.erase(key)
	for key: Vector4i in next:
		if next[key][0] in LIFTS and not floor_at(next,Vector2i(key.y,key.z)):
			base.erase(key)
		if key.w == COUNTERTOP_LAYER and not supports_surface_item(next.get(key-COUNTERTOP_OFFSET,[""])[0],next[key][0]):
			base.erase(key)
		if key.w == RUG_LAYER and not rug_floor_fits(cells(key,next[key]),next):
			base.erase(key)
		if next[key][0] in SOLID_WALL_DECOR:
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
	if allow_layout_edit.is_valid() and not allow_layout_edit.call(base,seasonal,next_structures,room_tiles):
		status = "Edit inside the selected structure"
		return
	var next_off := unpowered_fixtures.duplicate()
	for key in unpowered_fixtures:
		var old_style: String = pieces[key][0]
		var new_style: String = base.get(key,[""])[0]
		if new_style != old_style and new_style not in style_family(old_style):
			next_off.erase(key)
	if not save_layout(base,seasonal,next_structures,next_off):
		status = "Could not save this edit"
		return
	if undoing:
		history.pop_back()
	else:
		history.append({"pieces":pieces,"structures":structures,"christmas":christmas_placements,"room_tiles":room_tiles})
	pieces = base
	christmas_placements = seasonal
	structures = next_structures
	unpowered_fixtures = next_off
	cancel()
	redraw()
	status = "Edit undone" if undoing else "Saved"
	layout_changed.emit()

func save_layout(base: Dictionary, seasonal: Dictionary, sites: Dictionary, switched_off: Dictionary) -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("world","pieces",base)
	cfg.set_value("world","christmas",seasonal)
	cfg.set_value("world","structures",sites)
	cfg.set_value("lighting","unpowered_fixtures",switched_off.keys())
	return save_ok and cfg.save(path+".tmp") == OK and DirAccess.rename_absolute(path+".tmp",path) == OK

func undo() -> void:
	if not history.is_empty():
		apply(history.back().pieces,true,history.back().structures,history.back().room_tiles)

static func outdoor_site(anchor: Vector2i) -> Rect2i:
	return Rect2i(anchor,Vector2i(6,5)).intersection(WORLD)

func outdoor_site_available(anchor: Vector2i) -> bool:
	var site := outdoor_site(anchor)
	return site.size == Vector2i(6,5) and not structures.values().any(func(structure):
		return ((structure.type in Facilities.OUTDOOR_VENUES and site.intersects(outdoor_site(structure.cell)))
			or site.has_point(structure.cell)))

func designate(type: String, cell: Vector2i, next_pieces = null) -> String:
	if not on_board(cell) or type not in Facilities.TYPES or structures.values().any(func(structure): return structure.cell == cell):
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
	var apartments := type == APARTMENTS
	if apartments:
		type = Facilities.HOME
	var next := pieces.duplicate()
	if not place_template(next,anchor,type):
		return ""
	var next_structures := structures.duplicate()
	var id := new_piece_id() if designate_room else ""
	if designate_room:
		next_structures[id] = {"type":type,"cell":anchor}
	if apartments:
		var upper := anchor+STORY_OFFSET
		if not place_template(next,upper,type):
			return ""
		next_structures[new_piece_id()] = {"type":type,"cell":upper}
		for origin: Vector2i in [anchor,upper]:
			var lift := origin+Vector2i(2,1)
			next[Vector4i(0,lift.x,lift.y,1)] = [LIFT,0]
	apply(next,false,next_structures)
	return id if structures.has(id) else ""

func place_template(next: Dictionary, anchor: Vector2i, type: String) -> bool:
	if type not in Facilities.TYPES or not on_board(anchor):
		status = "Choose a tile on the island within the story limit"
		return false
	var outdoors := type in Facilities.OUTDOOR_VENUES
	var story := story_of(anchor)
	if outdoors and (story > 0 or not outdoor_site_available(anchor)):
		status = "Choose room for a separate 6 × 5 outdoor site"
		return false
	var width := 7 if type == Facilities.MALL else (6 if outdoors or type in Facilities.LEISURE_VENUES + [Facilities.SUSHI] else 4)
	var depth := 5 if outdoors or type == Facilities.MALL else (4 if width == 6 else 3)
	var entrance := 3 if type == Facilities.MALL else 2
	for x in range(0 if outdoors else -1,width if outdoors else width+1):
		for z in range(0 if outdoors else -1,depth if outdoors else depth+2):
			var cell := anchor+Vector2i(x,z)
			if not on_board(cell) or asphalt.has(cell) or occupied_cells.has(cell) or structures.values().any(func(structure): return structure.cell == cell):
				status = "Choose clear tiles for the template"
				return false
			for layer in range(4):
				if next.has(Vector4i(0,cell.x,cell.y,layer)):
					status = "Choose clear tiles for the template"
					return false
	if story > 0:
		for x in width:
			for z in depth:
				if not floor_at(next,anchor+Vector2i(x,z)-STORY_OFFSET):
					status = "Build flooring below the entire template first"
					return false
	var layout := {}
	if outdoors:
		match type:
			Facilities.FARM:
				layout[Vector4i(0,2,1,1)] = [Facilities.CROP_BED,0,new_piece_id()]
				for x in width:
					layout[Vector4i(0,x,0,3)] = [FENCES[0],0]
					if x != entrance:
						layout[Vector4i(0,x,depth,3)] = [FENCES[0],0]
				for z in depth:
					for edge in [0,width]:
						layout[Vector4i(0,edge,z,2)] = [FENCES[0],0]
				for key: Vector4i in layout:
					if next.has(key+Vector4i(0,anchor.x,anchor.y,0)):
						status = "Choose clear edges for the farm fence"
						return false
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
			layout[Vector4i(0,x,depth,3)] = ["Door" if x == entrance and story == 0 else ("Window" if type == Facilities.MALL and x in [1,5] else finishes[1]),0]
		for z in range(depth):
			for edge in [0,width]:
				layout[Vector4i(0,edge,z,2)] = [finishes[1],0]
		if story == 0:
			for z in [depth,depth+1]:
				layout[Vector4i(0,entrance,z,0)] = ["Path",0]
		if type == Facilities.OFFICE:
			layout[Vector4i(0,0,0,1)] = [Facilities.OFFICE_DESK,0]
			layout[Vector4i(0,3,0,1)] = [Facilities.FERN,0]
		elif type == Facilities.GROCERY:
			layout[Vector4i(0,0,0,1)] = ["Grocery shelf",0]
			layout[Vector4i(0,3,2,1)] = ["Register",0,new_register_id()]
			layout[Vector4i(0,3 if story == 0 else 0,4 if story == 0 else 2,1)] = ["Trolley return",0]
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
			elif type == "Doctor":
				layout[Vector4i(0,3,0,1)] = [Facilities.EXAM_TABLE,0,"wide"]
				layout[Vector4i(0,3,2,1)] = ["Supply trolley",3]
				layout[Vector4i(0,2,0,1)] = [Facilities.PAW_SCALE,0]
				layout[Vector4i(0,0,2,1)] = [Facilities.TOY_BASKET,2]
				layout[Vector4i(0,1,2,1)] = [Facilities.STICKER_DISPENSER,1]
				layout[Vector4i(0,1,0,1)] = ["Frosted privacy screen",1]
				layout[Vector4i(0,0,1,4)] = [Facilities.EYE_CHART,0]
				layout[Vector4i(0,3,0,5)] = [Facilities.XRAY_LIGHTBOX,0]
			else:
				layout[Vector4i(0,3,0,1)] = [fixtures[1],0]
				if type in Facilities.STOCKED_MEAL_VENUES:
					layout[Vector4i(0,0,2,1)] = ["Fridge",0,new_piece_id()]
				if type == Facilities.RESTAURANT:
					layout[Vector4i(0,2,0,1)] = ["Chair",1]
					layout[Vector4i(0,3,1,1)] = ["Chair",2]
					layout[Vector4i(0,1,2,1)] = [Facilities.DRINKS,0]
					layout[Vector4i(0,1,0,1)] = [Facilities.SERVICE_COUNTER,0]
					if story == 0:
						layout[Vector4i(0,0,3,1)] = [Facilities.FERN,0]
	for key: Vector4i in layout:
		next[key+Vector4i(0,anchor.x,anchor.y,0)] = layout[key]
	return true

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
		var occupied_landing: bool = occupied_cells.has(landing) and pieces[occupied_cells[landing]][0] not in OUTDOOR_LIGHTS
		if asphalt.get(lane) != cell or asphalt.has(landing) or occupied_landing or not WORLD.has_point(landing):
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
		elif key.w == 1 and item[0] not in LIFTS:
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
		if nodes[key].get_meta("piece")[0] == Facilities.SUSHI_ROBOT:
			FacilityArt.reset_sushi_robot(nodes[key].get_node("SushiRobot"))
		if not pieces.has(key) or nodes[key].get_meta("piece") != rendered_piece(key):
			var node: Node3D = nodes[key]
			models.remove_child(node)
			node.queue_free()
			nodes.erase(key)
	bird_perches.clear()
	for key: Vector4i in pieces:
		if not nodes.has(key):
			var item := rendered_piece(key)
			draw_piece(models,key,item,false)
			nodes[key].set_meta("piece",item)
		var perch: Variant = Bird.PERCHES.get(pieces[key][0])
		if perch != null:
			bird_perches[nodes[key]] = perch

	rebuild_sushi_loops()
	update_story_visibility()

func update_bird_flight(allowed: bool) -> void:
	if bird_flight_allowed == allowed:
		return
	bird_flight_allowed = allowed
	for key: Vector4i in nodes:
		if pieces[key][0] != "Birdhouse":
			continue
		for child: Node in nodes[key].get_children():
			if child is Bird:
				child.set_flight_allowed(allowed)

func rebuild_room_lighting(enclosed: Dictionary) -> void:
	clear(room_lighting)
	room_fixtures.clear()
	daylit_cells.clear()
	for key: Vector4i in pieces:
		if pieces[key][0] not in WINDOWS:
			continue
		var tile := Vector2i(key.y,key.z)
		var other := tile-(Vector2i.RIGHT if key.w == 2 else Vector2i.DOWN)
		var inside := enclosed.has(tile)
		if inside != enclosed.has(other):
			var room_tile := tile if inside else other
			if not daylit_cells.has(room_tile):
				for cell in enclosed[room_tile]:
					daylit_cells[cell] = true
	for key: Vector4i in nodes:
		var model: Node3D = nodes[key]
		var tile := Vector2i(key.y,key.z)
		var inside := enclosed.has(tile)
		if key.w == 1 and pieces[key][0] in OUTDOOR_LIGHTS:
			model.get_node("LightBody/Barrier").set_deferred("disabled",not inside)
		var layers := INDOOR_LIGHT_LAYER if inside else OUTDOOR_LIGHT_LAYER
		if daylit_cells.has(tile):
			layers |= DAYLIT_ROOM_LAYER
		if is_wall_layer(key) and pieces[key][0] not in FARM_EDGES:
			var step := Vector2i.RIGHT if key.w % 2 == 0 else Vector2i.DOWN
			var other_inside := enclosed.has(tile-step)
			layers |= INDOOR_LIGHT_LAYER if other_inside else OUTDOOR_LIGHT_LAYER
			if daylit_cells.has(tile-step):
				layers |= DAYLIT_ROOM_LAYER
			if key.w in [2,3] and (inside or other_inside):
				# Keep the full wall in the shadow map when the camera lowers its visible mesh.
				var door: bool = pieces[key][0] == "Door"
				add_light_blocker(model.position + Vector3.UP*(1.08 if door else .57),
					Vector3(STEP,.12 if door else 1.14,.09),model.rotation)
		elif key.w == 0 and story_of(tile) > 0:
			add_light_blocker(model.position,Vector3(STEP,.04,STEP),Vector3.ZERO)
		for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
			mesh.layers = layers
		var lamp := model.get_node_or_null("LampGlow") as OmniLight3D
		if lamp != null:
			lamp.light_cull_mask = INDOOR_LIGHT_LAYER if inside else OUTDOOR_LIGHT_LAYER
			lamp.shadow_caster_mask = WALL_SHADOW_LAYER
			lamp.shadow_enabled = inside
			lamp.visible = not inside
			var item: Array = pieces[key]
			lamp.light_energy = MAX_LAMP_ENERGY * (.5 if inside else 1.0)
			if item.size() == 3:
				lamp.light_energy = MAX_LAMP_ENERGY * item[2][0] / 100.0
				lamp.light_color = item[2][1]
			if inside:
				var anchor: Vector2i = enclosed[tile][0]
				if not room_fixtures.has(anchor):
					room_fixtures[anchor] = []
				room_fixtures[anchor].append(key)
	for anchor: Vector2i in room_fixtures:
		var fixtures: Array = room_fixtures[anchor]
		var on := not fixtures.any(func(key): return unpowered_fixtures.has(key))
		if legacy_powered_fixtures != null:
			on = fixtures.any(func(key): return key in legacy_powered_fixtures)
		for key in fixtures:
			nodes[key].get_node("LampGlow").visible = automatic_room_power.get(anchor,on)
			if not on:
				unpowered_fixtures[key] = true
	legacy_powered_fixtures = null
	for anchor in room_lighting_state.keys():
		if not room_fixtures.has(anchor):
			room_lighting_state.erase(anchor)
			automatic_room_power.erase(anchor)

func update_automatic_room_lights(occupied: Dictionary, daylight: float) -> void:
	for anchor: Vector2i in room_fixtures:
		var has_resident := occupied.has(anchor)
		var dark := daylight < .4 or not daylit_cells.has(anchor)
		var state := Vector2i(int(has_resident),int(dark))
		if room_lighting_state.get(anchor) == state:
			continue
		room_lighting_state[anchor] = state
		var on := has_resident and dark
		automatic_room_power[anchor] = on
		for key in room_fixtures[anchor]:
			nodes[key].get_node("LampGlow").visible = on

static func valid_light_settings(settings: Variant) -> bool:
	if not (settings is Array and settings.size() == 2 and settings[0] is int
		and settings[0] >= 10 and settings[0] <= 100 and settings[1] is Color):
		return false
	var colour: Color = settings[1]
	return is_finite(colour.r) and is_finite(colour.g) and is_finite(colour.b)

func update_fixture_light(key: Vector4i, intensity: int, color: Color) -> bool:
	var settings := [intensity,color]
	var lamp := nodes[key].get_node("LampGlow") as OmniLight3D
	var item: Array = pieces[key].slice(0,2) + [settings]
	var next := pieces.duplicate()
	next[key] = item
	if not save_lighting(next,unpowered_fixtures):
		return false
	pieces[key] = item
	nodes[key].set_meta("piece",rendered_piece(key))
	lamp.light_energy = MAX_LAMP_ENERGY * intensity / 100.0
	lamp.light_color = color
	return true

func toggle_room_lights(room: Array) -> bool:
	var fixtures: Array = room_fixtures[room[0]]
	var on: bool = not nodes[fixtures[0]].get_node("LampGlow").visible
	var next_off := unpowered_fixtures.duplicate()
	for key in fixtures:
		if on:
			next_off.erase(key)
		else:
			next_off[key] = true
	if not save_lighting(pieces,next_off):
		return false
	unpowered_fixtures = next_off
	automatic_room_power.erase(room[0])
	for key in fixtures:
		nodes[key].get_node("LampGlow").visible = on
	return true

func save_lighting(layout: Dictionary, switched_off: Dictionary) -> bool:
	var base := layout.duplicate()
	for key in christmas_placements:
		if base.get(key) == christmas_placements[key]:
			base.erase(key)
	return save_layout(base,christmas_placements,structures,switched_off)

func add_light_blocker(at: Vector3, size: Vector3, angles: Vector3) -> void:
	var blocker := MeshInstance3D.new()
	blocker.mesh = Art.cube
	blocker.position = at
	blocker.rotation = angles
	blocker.scale = size
	blocker.layers = WALL_SHADOW_LAYER
	blocker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	room_lighting.add_child(blocker)

func set_window_daylight(sun: DirectionalLight3D, amount: float) -> void:
	window_light.visible = amount > 0.0
	window_light.rotation = sun.rotation
	window_light.light_color = sun.light_color
	window_light.light_energy = sun.light_energy * amount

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
			var offset := length*i/loop.size()
			var plate := FacilityArt.sushi_plate(sushi_plates,curve.sample_baked(offset),["eb987d","8ba579","deb26b"][i%3])
			var tween := plate.create_tween().set_loops()
			tween.tween_method(func(distance: float): plate.position = curve.sample_baked(fposmod(distance,length)),
				offset,offset+length,length/.42)

func rendered_piece(key: Vector4i) -> Array:
	var item: Array = pieces[key]
	if key.w == COUNTERTOP_LAYER:
		var support: Array = pieces.get(key-COUNTERTOP_OFFSET,["",0])
		return item + [surface_offset(support[0],support[1])]
	if item[0] in Facilities.COUNTERS:
		return item + [piece_connections(key,item[1],Facilities.COUNTERS)]
	if item[0] == Landscape.HEDGE:
		return item + [piece_connections(key,item[1],[Landscape.HEDGE])]
	if item[0] in ["Café table","Dining table"]:
		return item + [pieces.has(key+COUNTERTOP_OFFSET)]
	if item[0] in Christmas.WALL_DECOR:
		return item + [pieces.get(key-Vector4i(0,0,0,2),[""])[0] in OPENINGS]
	if key.w in [2,3] and item[0] in WALL_FINISHES + OPENINGS:
		var above := Vector2i(key.y,key.z)+STORY_OFFSET
		var neighbor := above-(Vector2i.RIGHT if key.w == 2 else Vector2i.DOWN)
		return item + [floor_at(pieces,above) or floor_at(pieces,neighbor)]
	if item[0] not in STREETS:
		return item
	var cell := Vector2i(key.y,key.z)
	var bend: Vector2i = road_bends.get(cell,Vector2i.ZERO)
	var inside := cell+bend*2
	var inner_fillet := bend != Vector2i.ZERO and sidewalks.has(inside) and not occupied_cells.has(inside) and asphalt.has(inside-Vector2i(bend.x,0)) and asphalt.has(inside-Vector2i(0,bend.y))
	return ["Crosswalk" if crossings.has(cell) and item[0] == "Crosswalk" else "Road",road_axes[cell],bend,inner_fillet]

func piece_connections(key: Vector4i, turn: int, styles: Array, ignored := NONE) -> Array:
	var cell := Vector2i(key.y,key.z)
	var connected := []
	for index in STEPS.size():
		var neighbor: Vector2i = cell+STEPS[posmod(index-turn,4)]
		var other := Vector4i(0,neighbor.x,neighbor.y,1)
		connected.append(other != ignored and pieces.get(other,[""])[0] in styles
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

static func gate_is_open(item: Array) -> bool:
	# Gates saved before they could close had no state and were always open.
	return item[0] in GATES and (item.size() < 3 or item[2])

func toggle_gate(key: Vector4i) -> void:
	var item: Array = pieces.get(key,[""])
	if item[0] not in GATES:
		return
	var open := not gate_is_open(item)
	var angle: float = nodes[key].get_meta("gate_angle")
	var next := pieces.duplicate()
	next[key] = [item[0],item[1],open]
	apply(next)
	if pieces[key] != next[key]:
		return
	var gate: Node3D = nodes[key]
	set_gate_angle(angle,gate)
	swing_gate(gate,open)

func swing_gate(gate: Node3D, open: bool) -> void:
	var barrier := gate.get_node_or_null("GateBody/GateBarrier") as CollisionShape3D
	if barrier != null:
		barrier.set_deferred("disabled",open)
	if gate.has_meta("gate_swing"):
		gate.get_meta("gate_swing").kill()
	var swing := gate.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	gate.set_meta("gate_swing",swing)
	swing.tween_method(set_gate_angle.bind(gate),gate.get_meta("gate_angle"),PI/2 if open else 0.0,.23)

func draw_fence(n: Node3D, variant: int, gate := false, gate_angle := 0.0) -> void:
	var color: String = ["b38b5d","975f3d","ead9b5","835e4b"][variant]
	var height: float = FENCE_HEIGHTS[variant]
	for side in [-1,1]:
		Art.box(n,Vector3(side*.36,height/2,0),Vector3(.08,height,.11),color)
	var panel_start := n.get_child_count()
	match variant:
		0,1:
			for y in ([.18,.37] if variant == 0 else [.14,.30,.46]):
				Art.box(n,Vector3(0,y,0),Vector3(.76,.065,.064),color)
		2:
			for y in [.18,.40]:
				Art.box(n,Vector3(0,y,0),Vector3(.76,.055,.05),color)
			for i in range(-3,4):
				Art.box(n,Vector3(i*.098,.31,.027),Vector3(.065,.52,.043),color)
				Art.box(n,Vector3(i*.098,.57,.027),Vector3(.046,.046,.043),color).rotation.z = PI/4
		3:
			for y in [.12,.46]:
				Art.box(n,Vector3(0,y,0),Vector3(.76,.055,.06),color)
			for side in [-1,1]:
				Art.box(n,Vector3(0,.29,side*.022),Vector3(.78,.053,.041),color).rotation.z = side*.46

	if gate:
		for side in [-1,1]:
			Art.box(n,Vector3(side*.34,height*.48,0),Vector3(.055,height*.80,.08),color)
		Art.box(n,Vector3(.30,height*.70,.047),Vector3(.09,.035,.027),"57504a")
		for i in range(panel_start,n.get_child_count()):
			var slat := n.get_child(i) as Node3D
			slat.set_meta("closed_transform",slat.transform)
		set_gate_angle(gate_angle,n)

func set_gate_angle(angle: float, gate: Node3D) -> void:
	gate.set_meta("gate_angle",angle)
	var hinge := Vector3(-.36,0,0)
	for slat: Node3D in gate.get_children():
		if not slat.has_meta("closed_transform"):
			continue
		var closed: Transform3D = slat.get_meta("closed_transform")
		slat.transform = Transform3D(closed.basis.rotated(Vector3.UP,angle),
			hinge+(closed.origin-hinge).rotated(Vector3.UP,angle))

func draw_piece(parent: Node3D,key: Vector4i,item: Array,ghost: bool, thumbnail := false) -> void:
	var n := Node3D.new()
	parent.add_child(n)
	if not ghost and not thumbnail:
		nodes[key] = n
	n.position = center(Vector2i(key.y,key.z))+Vector3.UP*.06
	var name_: String = item[0]
	var gate_open := gate_is_open(item)
	var big_tv := wide_tv(item)
	var long_fixture := name_ == "Bed" or (name_ == Facilities.EXAM_TABLE and (item.size() == 3 or thumbnail))
	n.rotation.y = item[1]*PI/2
	if big_tv:
		n.position += Vector3.RIGHT.rotated(Vector3.UP,n.rotation.y)*STEP/2
	if key.w == RUG_LAYER:
		var size := rug_size(item)-Vector2i.ONE
		n.position += Vector3(size.x,0,size.y).rotated(Vector3.UP,n.rotation.y)*STEP/2
	elif key.w == COUNTERTOP_LAYER:
		n.position += item.back()
		if name_ == Facilities.FERN:
			n.scale = Vector3.ONE*.75
		elif name_ in Facilities.LIGHTS:
			n.scale = Vector3.ONE*.65
	elif is_wall_layer(key):
		n.rotation.y = PI/2 if key.w % 2 == 0 else 0.0
		n.position -= Vector3(.4,0,0) if key.w % 2 == 0 else Vector3(0,0,.4)
	var wood := "b88a65"
	match name_:
		var rug when rug in Facilities.RUGS:
			var original := Vector2(Facilities.rug_size(rug))*STEP-Vector2(.06,.06)
			HomeArt.draw_rug(n,rug,original)
			var resized := Vector2(rug_size(item))*STEP-Vector2(.06,.06)
			if resized != original:
				var scale_factor := Vector3(resized.x/original.x,1,resized.y/original.y)
				for part: Node3D in n.get_children():
					part.transform = part.transform.scaled(scale_factor)
		var poster when poster in MAKEUP_POSTERS:
			draw_poster(n,poster,item[1]%2)
		var clinic_decor when clinic_decor in Facilities.CLINIC_WALL_DECOR:
			FacilityArt.Clinic.draw_wall(n,clinic_decor,item[1]%2)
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
			if story_of(Vector2i(key.y,key.z)) > 0:
				Art.box(n,Vector3(0,-.035,0),Vector3(.8,.07,.8),"947e78")
			if floor_name == "Oak floor":
				Art.box(n,Vector3(0,.021,0),Vector3(.012,.003,.79),"b6825d")
		var wall_name when wall_name in WALL_FINISHES:
			Art.box(n,Vector3(0,.46,0),Vector3(.80,.92,.09),WALL_COLORS.get(wall_name,"efd5ab"))
			if wall_name in PATTERNS:
				add_wallpaper(n,wall_name)
		var fence when fence in FENCES:
			draw_fence(n,FENCES.find(fence))
		var gate when gate in GATES:
			draw_fence(n,GATE_FENCE_STYLES[GATES.find(gate)],true,PI/3 if thumbnail else (PI/2 if gate_open else 0.0))
		var window when window in WINDOWS and window != "Window":
			HomeArt.draw_window(n,window,ghost)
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
		var lift when lift in LIFTS:
			var color := "678e99" if lift == LIFT else "ac829e"
			Art.box(n,Vector3(0,.025,0),Vector3(.70,.07,.70),color)
			for x in [-.30,.30]:
				Art.box(n,Vector3(x,.53,-.30),Vector3(.075,1.05,.075),color)
			Art.box(n,Vector3(0,1.035,-.30),Vector3(.67,.08,.075),color)
			Art.box(n,Vector3(0,.069,0),Vector3(.12,.018,.36),"fff3dc")
			Art.box(n,Vector3(0,.069,0),Vector3(.36,.018,.12),"fff3dc")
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
		Landscape.HEDGE:
			Landscape.draw_hedge(n,STEP,item[2] if item.size() > 2 else [])
		var landscape_item when landscape_item in Landscape.ITEMS:
			Landscape.draw(n,landscape_item,not ghost and not thumbnail)
			if landscape_item == "Birdhouse" and not ghost and not thumbnail:
				for index in 2:
					var bird := Bird.new()
					bird.index = index
					bird.perches = bird_perches
					bird.flight_allowed = bird_flight_allowed
					n.add_child(bird)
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
			Art.box(n,Vector3(.4,surface_height(name_)-.05,0),Vector3(1.53,.10,.47),"c5906e")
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
				FacilityArt.draw(n,"Teacher desk" if name_ == Facilities.OFFICE_DESK else name_,long_fixture,name_ in ["Café table","Dining table"] and item.size() > 2 and item[2])
			else:
				HomeArt.draw(n,name_,not ghost and not thumbnail,item[2] if name_ in Facilities.COUNTERS and item.size() > 2 else [])
	if big_tv:
		var size := Vector3(1.9,1.25,1)
		for part: Node3D in n.get_children():
			part.transform = part.transform.scaled(size)
		n.set_meta("movie_width",size.x)
	if key.w in [2,3] and name_ not in GATES and item.size() > 2 and item[2] == true:
		var top := .92 if name_ in WALL_FINISHES else 1.16
		var color := WALL_COLORS.get(name_,"efd5ab") as String
		Art.box(n,Vector3(0,(top+STORY_HEIGHT)/2,0),Vector3(.8,STORY_HEIGHT-top,.09),color)
	if ghost:
		if name_ not in OPENINGS:
			for mesh: MeshInstance3D in n.find_children("*","MeshInstance3D",true,false):
				mesh.transparency = .42
	elif not thumbnail and not gate_open and (key.w in [1,2,3] or name_ in ["Water",Facilities.WARM_POOL]) and name_ not in ["Door",Facilities.PAW_SCALE] + LIFTS + Christmas.WALL_DECOR:
		var obstacle := StaticBody3D.new()
		n.add_child(obstacle)
		var shape := CollisionShape3D.new()
		if name_ in GATES:
			obstacle.name = "GateBody"
			shape.name = "GateBarrier"
		elif key.w == 1 and name_ in OUTDOOR_LIGHTS:
			obstacle.name = "LightBody"
			shape.name = "Barrier"
		var box := BoxShape3D.new()
		box.size = Vector3(.80,1,.09) if is_wall_layer(key) else Vector3(.64,.85,1.5 if long_fixture else .59)
		if name_ in FENCES:
			box.size = Vector3(STEP,FENCE_HEIGHTS[FENCES.find(name_)],.11)
		elif name_ in GATES:
			box.size = Vector3(STEP,FENCE_HEIGHTS[GATE_FENCE_STYLES[GATES.find(name_)]],.11)
		elif name_ == Facilities.SIDE_TABLE:
			box.size = Vector3(.50,surface_height(name_),.46)
		elif name_ in Facilities.WARDROBES:
			box.size.y = 1.39
		shape.shape = box
		shape.position = Vector3(0,box.size.y/2 if name_ == Facilities.SIDE_TABLE or name_ in Facilities.WARDROBES or name_ in FARM_EDGES else .43,.4 if long_fixture else 0.0)
		if name_ in ["Bench","Pond","Two-player cabinet"] + STANDS + Facilities.COUCHES:
			box.size = Vector3(1.48,.85,1.48 if name_ == "Pond" else .59)
			shape.position = Vector3(.4,.43,.4 if name_ == "Pond" else 0.0)
		elif big_tv:
			box.size = Vector3(1.48,1.12,.59)
			shape.position.y = box.size.y/2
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
