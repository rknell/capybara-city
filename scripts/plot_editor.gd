extends Node3D

const POSTCARD_MARKER_MASK := 1 << 19
const SportsArt = preload("res://scripts/sports_art.gd")

var shared_undo: Callable

signal layout_changed
signal christmas_season_changed
const Cottage = preload("res://scripts/cottage_art.gd")
const WINDOW_STYLES := ["Rose planter window","Sage planter window","Buttercup planter window","Lavender planter window","Circle window","Square window","Arch window","Picture window","Diamond window",
	"Linen drape window","Rose drape window","Frosted privacy window"]
const WINDOWS := ["Window"] + WINDOW_STYLES
const PASSAGEWAYS := Cottage.PASSAGEWAYS
const EXTERIOR_DOORS := Cottage.DOORS + [Facilities.ROLLER_DOOR]
const WALKTHROUGH_DOORS := Cottage.DOORS + PASSAGEWAYS
const DOORS := EXTERIOR_DOORS + PASSAGEWAYS
const OPENINGS := DOORS + WINDOWS

const FacilityArt = preload("res://scripts/facility_art.gd")
const HomeArt = preload("res://scripts/home_art.gd")
const Skincare = preload("res://scripts/skincare_visit.gd")
const Landscape = preload("res://scripts/landscape_art.gd")
const Bird = preload("res://scripts/bird.gd")
const Facilities = preload("res://scripts/facilities.gd")
const RecyclingArt = preload("res://scripts/recycling_art.gd")
const Christmas = preload("res://scripts/christmas_art.gd")
const Signs = preload("res://scripts/sign_art.gd")
const EntranceSigns = preload("res://scripts/entrance_sign_art.gd")
const Art = preload("res://scripts/toy_art.gd")
const Toys = preload("res://scripts/tabletop_toys.gd")
const FLOOR_COLORS := {
	"Oak floor": "cc9a73", "Tile floor": "b8d5c6", "Honey floor": "eac07b",
	"Peach floor": "e6a887", "Rose floor": "d895a3", "Lilac floor": "b9a3cf",
	"Sky floor": "9cbdd7", "Mint floor": "9dcbab", "Olive floor": "9fa66b",
	"Cocoa floor": "96735f", "Slate floor": "788da3", "Ivory floor": "eadfca",
}
const FLAGSTONE_PATHS := ["Path","Rose flagstones","Moss flagstones"]
const MEADOW_STONES := "Meadow stepping stones"
const FLOWER_VERGE := "Flower verge"
const GARDEN_EDGES := [MEADOW_STONES,FLOWER_VERGE]
const SOFT_PATHS := FLAGSTONE_PATHS + [MEADOW_STONES]
const OUTDOOR_PATHS := FLAGSTONE_PATHS + GARDEN_EDGES + ["Pavers","Dirt","Concrete","Gravel","Brick paving","Boardwalk","Bark"]
const TERRAIN := ["Dirt","Gravel","Grass","Long grass","Sand","Mud"]
const OUTDOOR_SURFACES := {
	"Path":"debf9c", "Rose flagstones":"bd9384", "Moss flagstones":"9d9d80",
	MEADOW_STONES:"cfb89c", FLOWER_VERGE:"778c58", "Pavers":"b8b2a0", "Dirt":"997357", "Concrete":"b8b5ab",
	"Gravel":"c4ba9f", "Grass":"87a266", "Long grass":"789559", "Sand":"d7bd8c", "Mud":"8a624c",
	"Brick paving":"be816a", "Boardwalk":"b68d65", "Bark":"8b5f40",
}
const FENCES := ["Split-rail fence","Ranch fence","Picket fence","Crossbuck fence"]
const GATES := ["Split-rail gate","Picket gate","Crossbuck gate"]
const GATE_FENCE_STYLES := [0,2,3]
const FARM_EDGES := FENCES + GATES
const FENCE_HEIGHTS := [.50,.59,.65,.55]
const BLACK_WALL := "Black wall"
const CUSTOM_WALL_PAINT_PREFIX := "Custom paint #"
const WALL_COLORS := {
	"Wall": "edbc99", "Sage wall": "a2bba2", "Cream wall": "f3dfb3",
	"Honey wall": "efca7b", "Peach wall": "f2a790", "Rose wall": "dc99ad",
	"Lilac wall": "c1abd5", "Sky wall": "a2c4de", "Mint wall": "a9d3bd",
	"Olive wall": "a9ac71", "Cocoa wall": "ad876f", "Slate wall": "8096ae",
	"Ivory wall": "f7eedc", BLACK_WALL: "000000"
}
const SLIME_LAYOUT := [[Facilities.GLUE_PUMP,Vector2i(1,0)],[Facilities.SUPPLY_SHELF,Vector2i(2,0)],
	[Facilities.SLIME_TV,Vector2i(5,0)],[Facilities.FINISHED_SHELF,Vector2i(4,0)],[Facilities.SLIME_SINK,Vector2i(5,2),3]]
const PATTERNS := [
	"Orange Bath", "Daisy Meadow", "Lily Pond", "Berry Picnic", "Stargazers",
	"Rain Pals", "Clover Nap", "Beach Day", "Honey Bees", "Party Caps",
	"Olive Damask", "Champagne Deco", "Porcelain Vines", "Rose Ticking", "Plum Trellis", "Slime droplets"
]
const PAINTED_WALLS := [
	"Wall", BLACK_WALL, "Sage wall", "Cream wall", "Honey wall", "Peach wall", "Rose wall",
	"Lilac wall", "Sky wall", "Mint wall", "Olive wall", "Cocoa wall", "Slate wall", "Ivory wall"
]
const TILED_WALLS := [
	"White subway tile", "Seafoam square tile", "Peach checkerboard tile", "Lagoon mosaic tile",
	"Ivory large-format tile", "Butter-yellow glazed tile", "Terracotta square tile",
	"White hex tile", "Sage herringbone tile", "Blue floral tile"
]
const WOOD_WALLS := [
	"Honey shiplap", "Pale oak slats", "Cream beadboard", "Dark walnut panelling",
	"Rustic cedar planks", "Whitewashed pine", "Sage board-and-batten", "Rounded log siding"
]
const MASONRY_WALLS := [
	"Red faux brick", "Whitewashed faux brick", "Rounded river stone", "Pale limestone blocks",
	"Pink brick", "Charcoal brick", "Stacked slate", "Chunky fieldstone"
]
const SIDING_WALLS := [
	"Warm limewash", "Blue weatherboard", "Peach stucco", "Banded cream render",
	"Soft grey concrete", "Cedar shingles"
]
const HALF_WALLS := ["Seafoam tile & cream paint", "White beadboard & sage paint", "Navy panelling & ivory paint"]
const BORDERED_MOSAIC := "Blue mosaic with cream border"
const FEATURE_WALLS := HALF_WALLS + [BORDERED_MOSAIC, "Cork panels", "Plum acoustic panels"]
const MATERIAL_WALLS := TILED_WALLS + WOOD_WALLS + MASONRY_WALLS + SIDING_WALLS + FEATURE_WALLS
const EXTERIOR_WALL_FINISHES := PAINTED_WALLS + SIDING_WALLS + MASONRY_WALLS \
	+ ["Rustic cedar planks","Whitewashed pine","Sage board-and-batten","Rounded log siding"]
const WALL_FINISHES := PAINTED_WALLS + PATTERNS + MATERIAL_WALLS
const BASIC_FLOORS := [
	"Oak floor", "Tile floor", "Honey floor", "Peach floor", "Rose floor", "Lilac floor",
	"Sky floor", "Mint floor", "Olive floor", "Cocoa floor", "Slate floor", "Ivory floor"
]
const WOOD_FLOORS := [
	"Blonde birch planks", "Whitewashed pine floor", "Warm maple floor", "Dark walnut floor",
	"Reclaimed barnwood", "Oak herringbone", "Walnut basketweave parquet", "Bamboo strip flooring"
]
const TILE_FLOORS := [
	"White square tile", "Seafoam hex tile", "Black-and-cream checkerboard", "Butter-and-cream checkerboard",
	"Terracotta squares", "Honeycomb terracotta", "Blue floral encaustic tile", "Cobalt mosaic",
	"Cream octagon with charcoal dots", "Sage brick-laid tile"
]
const STONE_FLOORS := [
	"Cream limestone flags", "Charcoal slate floor", "Rose marble", "Cream travertine",
	"River pebble mosaic", "Blush terrazzo", "Mint terrazzo"
]
const SOFT_FLOORS := [
	"Oatmeal loop carpet", "Dusty rose carpet", "Burgundy diamond carpet", "Navy star carpet", "Natural cork tiles"
]
const UTILITY_FLOORS := [
	"Polished grey concrete", "Warm trowelled concrete", "Sage linoleum", "Speckled graphite rubber", "Blue rubber tile"
]
const PRINT_FLOORS := ["Orange Grove tile", "Lily Pad mosaic", "Pawprint terrazzo"]
const MATERIAL_FLOORS := WOOD_FLOORS + TILE_FLOORS + STONE_FLOORS + SOFT_FLOORS + UTILITY_FLOORS + PRINT_FLOORS
const FLOOR_FINISHES := BASIC_FLOORS + MATERIAL_FLOORS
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
const APARTMENTS := Signs.APARTMENTS
const BLANK_ROOM := "Blank room"
const STEPS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const STREETS := ["Road","Crosswalk"]
const E_SCOOTER := "E-scooter"
const BASKET_SCOOTER := "Coral basket e-scooter"
const CRUISER_SCOOTER := "Lavender cruiser e-scooter"
const SPORT_SCOOTER := "Gold sport e-scooter"
const SCOOTERS := [E_SCOOTER,BASKET_SCOOTER,CRUISER_SCOOTER,SPORT_SCOOTER]
const SCOOTER_COLOURS := {E_SCOOTER:"53aa92",BASKET_SCOOTER:"db7468",CRUISER_SCOOTER:"9a84cb",SPORT_SCOOTER:"edb54e"}
const SCOOTER_DECK_HEIGHT := .19
const SCOOTER_RAMP := "Scooter ramp"
const LONG_SCOOTER_RAMP := "Long scooter ramp (2 × 1)"
const RAMP_RISE := {SCOOTER_RAMP:.28,LONG_SCOOTER_RAMP:.44}
const RAMP_WIDTH := .74
const RAMP_BASE := .035
const STANDS := ["Fast food cart","Grocery stand",Facilities.BOBA_CART]
const STAFFED_COUNTERS := ["Register","Ticket counter"]
const OPERATOR_COUNTERS := [Facilities.ESPRESSO_MACHINE,"Return desk"]
const CUSTOMER_COUNTERS := ["Takeaway counter","Prize counter"]
const WIDENABLE_FIXTURES := ["Kiln",Facilities.EXAM_TABLE,Facilities.BARBECUE,Facilities.BREAD_DISPLAY]
const FRONT_ACCESS := ["Fridge","Range","Bakery oven",Facilities.BAKERY_MIXER,Facilities.DOUGH_TABLE,Facilities.BREAD_DISPLAY,"Kiln","Grocery shelf","Trolley return","Mirror",
	"Fitting mirror",Facilities.FITTING_BOOTH,"Evidence locker","Bookshelf","Two-player cabinet","Claw machine",Facilities.MANDARIN_ROLL,
	Facilities.DRINKS,Facilities.STICKER_DISPENSER,Facilities.BUTCHER_COUNTER,Facilities.GLASS_FRIDGE,
	Facilities.DRINKING_FOUNTAIN,Facilities.BARBECUE,Facilities.VANITY,Facilities.SKINCARE_SHELF] + Facilities.LAUNDRY_FIXTURES + Facilities.SINKS + Facilities.SKINCARE_STATIONS
const NONE := Vector4i(-1,0,0,0)
const SHOP_FIXTURES := ["Grocery shelf","Register","Trolley return"] + Facilities.GROCERY_DISPLAYS
const COUNTERTOP_LAYER := 6
const RUG_LAYER := 7
const CEILING_LAYER := 8
const CEILING_HEIGHT := 1.42
const CEILING_SURFACE := CEILING_HEIGHT + .04
const HIGH_CEILING := 2.36
const CEILING_BEAM_DEPTH := .12
const PLAY_ROOF_OFFSET := .32
const MIN_RUG_SIDE := 2
const MAX_RUG_SIDE := maxi(WORLD.size.x,WORLD.size.y)
const COUNTERTOP_OFFSET := Vector4i(0,0,0,COUNTERTOP_LAYER-1)
const TRACKED_AMENITIES := Facilities.BENCHES + [Facilities.DRINKING_FOUNTAIN]
const PERSISTENT_PIECES := Facilities.BEDS + ["Raised bed",Facilities.CROP_BED,Facilities.DELIVERY_DRONE,Landscape.ORANGE_TREE,Facilities.LAUNDRY_BASKET] + Facilities.FRIDGES + STANDS + TRACKED_AMENITIES
const MAKEUP_POSTERS := ["Lipstick poster","Blush poster","Eyeshadow poster","Mascara poster",
	"Nail polish poster","Makeup brushes poster","Lip gloss poster","Skin care poster"]
const MOVIE_POSTERS := FacilityArt.CinemaShorts.POSTERS
const CAFE_POSTERS := ["Eiffel Tower poster","Sidewalk espresso poster","Morning croissant poster",
	"Montmartre in bloom poster","Rainy Paris poster","Seine picnic poster","Paris by night poster","Flower market poster"]
const HOME_POSTERS := ["Mona Capy painting","Capybara with a Pearl Earring painting",
	"Vitruvian Capybara print","Capy Kramer portrait","The Pond Tones band poster",
	"Mudbath band poster","CapyCraft poster","Princess of the Pond poster"]
const TEXTURED_POSTERS := MAKEUP_POSTERS + MOVIE_POSTERS + CAFE_POSTERS + HOME_POSTERS
const PRINTED_WALL_DECOR := MAKEUP_POSTERS + Facilities.CLINIC_WALL_DECOR + MOVIE_POSTERS + CAFE_POSTERS + HOME_POSTERS
const SOLID_WALL_DECOR := PRINTED_WALL_DECOR + Signs.WALL_CUSTOM
const WALL_DECOR := Christmas.WALL_DECOR + SOLID_WALL_DECOR + Cottage.LIGHTS
const POSTER_TEXTURES := [
	preload("res://assets/plot/makeup-posters/lipstick.webp"),
	preload("res://assets/plot/makeup-posters/blush.webp"),
	preload("res://assets/plot/makeup-posters/eyeshadow.webp"),
	preload("res://assets/plot/makeup-posters/mascara.webp"),
	preload("res://assets/plot/makeup-posters/nail-polish.webp"),
	preload("res://assets/plot/makeup-posters/makeup-brushes.webp"),
	preload("res://assets/plot/makeup-posters/lip-gloss.webp"),
	preload("res://assets/plot/makeup-posters/skin-care.webp"),
	preload("res://assets/plot/movie-posters/the-big-soak.webp"),
	preload("res://assets/plot/movie-posters/capybara-in-orbit.webp"),
	preload("res://assets/plot/movie-posters/ocarina-of-the-pond.webp"),
	preload("res://assets/plot/movie-posters/the-great-mandarin-caper.webp"),
	preload("res://assets/plot/movie-posters/capy-noodle-club.webp"),
	preload("res://assets/plot/movie-posters/puddle-patrol.webp"),
	preload("res://assets/plot/movie-posters/secret-of-the-hot-springs.webp"),
	preload("res://assets/plot/movie-posters/fast-and-furriest.webp"),
	preload("res://assets/plot/movie-posters/capybara-snow-day.webp"),
	preload("res://assets/plot/movie-posters/midnight-mochi.webp"),
	preload("res://assets/plot/cafe-posters/eiffel-tower.webp"),
	preload("res://assets/plot/cafe-posters/sidewalk-espresso.webp"),
	preload("res://assets/plot/cafe-posters/morning-croissant.webp"),
	preload("res://assets/plot/cafe-posters/montmartre-in-bloom.webp"),
	preload("res://assets/plot/cafe-posters/rainy-paris.webp"),
	preload("res://assets/plot/cafe-posters/seine-picnic.webp"),
	preload("res://assets/plot/cafe-posters/paris-by-night.webp"),
	preload("res://assets/plot/cafe-posters/flower-market.webp"),
	preload("res://assets/plot/home-posters/mona-capy.webp"),
	preload("res://assets/plot/home-posters/pearl-earring.webp"),
	preload("res://assets/plot/home-posters/vitruvian-capybara.webp"),
	preload("res://assets/plot/home-posters/capy-kramer.webp"),
	preload("res://assets/plot/home-posters/the-pond-tones.webp"),
	preload("res://assets/plot/home-posters/mudbath.webp"),
	preload("res://assets/plot/home-posters/capycraft.webp"),
	preload("res://assets/plot/home-posters/princess-of-the-pond.webp"),
]
const KITCHEN := Facilities.FRIDGES + Facilities.SINKS + Facilities.KITCHEN_APPLIANCES
const LIGHTING := Facilities.LAMPS + Facilities.LIGHTS + Facilities.CEILING_LIGHTS
const GARDEN_LANTERN := "Garden lantern"
const EXTERIOR_LIGHTS := Cottage.LIGHTS + [GARDEN_LANTERN]
const OUTDOOR_LIGHTS := [GARDEN_LANTERN] + Facilities.LIGHTS
const BEDROOM := ["Bed"] + Facilities.BED_VARIANTS + Facilities.WARDROBES
const SEATING_AND_TABLES := ["Table",Facilities.SIDE_TABLE] + Facilities.TABLE_VARIANTS + Facilities.CAFE_TABLE_STYLES + [Facilities.SQUARE_CAFE_TABLE,"Chair"] + Facilities.CHAIR_VARIANTS + Facilities.COUCHES
const DECOR := [Facilities.FERN,"Mirror"] + Facilities.HOME_DECOR
const STYLE_FAMILIES := [
	Facilities.BEDS,
	["Chair"] + Facilities.CHAIR_VARIANTS,
	["Table"] + Facilities.TABLE_VARIANTS,
	Facilities.CAFE_TABLE_STYLES,
	[Facilities.BATHTUB] + Facilities.BATHTUBS,
	Facilities.VANITIES,
	[Facilities.WARDROBE] + Facilities.WARDROBES,
	Facilities.COUCHES, Facilities.RUGS, Facilities.RUNNERS, Facilities.FRIDGES, Facilities.COUNTERS,
	Facilities.COUNTERTOP_SINKS, Facilities.TVS, Facilities.LAMPS, Facilities.LIGHTS,
	Facilities.CEILING_LIGHTS, Facilities.BINS, Facilities.BENCHES,
	Landscape.TREES, Landscape.BEDS, Landscape.FOUNTAINS,
]
const DEFAULT_SHAG_COLOUR := Color("c8a6b6")
const BUILD_GROUPS := {
	"Floor": {
		"Paths": FLAGSTONE_PATHS + GARDEN_EDGES + ["Pavers","Concrete","Brick paving","Boardwalk","Bark"],
		"Ground": TERRAIN,
		"Flooring": FLOOR_FINISHES,
		"Wood": WOOD_FLOORS,
		"Tile": TILE_FLOORS,
		"Stone & Terrazzo": STONE_FLOORS,
		"Carpet & Cork": SOFT_FLOORS,
		"Concrete & Resilient": UTILITY_FLOORS,
		"Capybara Prints": PRINT_FLOORS,
		"Rugs": Facilities.RUGS,
		"Runners": Facilities.RUNNERS,
	},
	"Walls": {
		"Doors": DOORS,
		"Windows": WINDOWS,
		"Wall finishes": WALL_FINISHES,
		"Paint": PAINTED_WALLS,
		"Wallpaper": PATTERNS,
		"Tile": TILED_WALLS,
		"Wood": WOOD_WALLS,
		"Brick & Stone": MASONRY_WALLS,
		"Plaster & Siding": SIDING_WALLS,
		"Half Walls & Features": FEATURE_WALLS,
		"Wall decorations": SOLID_WALL_DECOR,
		"Exterior lights": Cottage.LIGHTS,
		"Exterior wall coverings": EXTERIOR_WALL_FINISHES,
		"Fences": FENCES,
		"Gates": GATES,
	},
	"Furniture": {
		"Beds & wardrobes": BEDROOM,
		"Baths": Facilities.BATHTUBS + Facilities.VANITIES + [Facilities.LAUNDRY_BASKET],
		"Seating & tables": SEATING_AND_TABLES + Facilities.BENCHES,
		"Kitchen counters": Facilities.COUNTERS,
		"Decor": DECOR,
		"Tabletop toys": Toys.ITEMS,
		"Other furniture": ["Salon chair"] + Facilities.OTHER_VENUE_FURNITURE,
	},
	"Appliances": {
		"Kitchen": KITCHEN,
		"Bins": Facilities.BINS,
		"Laundry": Facilities.LAUNDRY_APPLIANCES,
		"TVs": Facilities.TVS,
		"Lighting": LIGHTING,
		"Lifts": LIFTS,
		"Venue equipment": SHOP_FIXTURES + Facilities.APPLIANCES,
	},
	"Facilities": {
		"Play equipment": Facilities.PLAY_EQUIPMENT,
		"Park amenities": Facilities.BENCHES + [Facilities.DRINKING_FOUNTAIN] + Facilities.BINS,
		"Tabletop toys": [Facilities.SIDE_TABLE] + Toys.ITEMS,
		"Crops": [Facilities.CROP_BED],
		"Farm extras": [Facilities.SCARECROW],
		"Rink accessories": Facilities.RINK_ACCESSORIES,
	},
	"Street": {
		"Roads": STREETS,
		"Street carts": ["Fast food cart",Facilities.BOBA_CART,"Grocery stand"],
		"Transport": SCOOTERS + [SCOOTER_RAMP],
	},
	"Outdoors": {
		"Trees": Landscape.TREES,
		"Garden beds": Landscape.BEDS,
		"Rocks": Landscape.ROCKS,
		"Shrubs": Landscape.SHRUBS,
		"Wildflowers": Landscape.WILDFLOWERS,
		"Path edging": Landscape.PATH_EDGING,
		"Water": ["Pond","Water",Landscape.LILY_PADS],
		"Grasses & ferns": Landscape.GRASSES,
		"Fountains": Landscape.FOUNTAINS,
		"Accessories": ["Clipped hedge","Birdhouse","Capybara statue",Facilities.FERN] + Facilities.BENCHES,
		"Lighting": OUTDOOR_LIGHTS,
	},
}
const CATALOG := {
	"Required": [],
	"Floor": FLAGSTONE_PATHS + GARDEN_EDGES + TERRAIN + FLOOR_FINISHES + Facilities.RUG_STYLES,
	"Walls": ["Door",Facilities.ROLLER_DOOR,"Window"] + WALL_FINISHES + WINDOW_STYLES \
		+ [Cottage.DOORS[1],Cottage.DOORS[2]] + PASSAGEWAYS + Cottage.LIGHTS + PRINTED_WALL_DECOR,
	"Appliances": Facilities.BINS + KITCHEN + Facilities.LAUNDRY_APPLIANCES + Facilities.TVS + LIGHTING + BUILD_GROUPS["Appliances"]["Venue equipment"] + LIFTS,
	"Furniture": ["Bed"] + BUILD_GROUPS["Furniture"]["Baths"] + Facilities.BED_VARIANTS + Facilities.WARDROBES + SEATING_AND_TABLES + Facilities.BENCHES + Facilities.COUNTERS + DECOR + Toys.ITEMS + BUILD_GROUPS["Furniture"]["Other furniture"],
	"Facilities": Facilities.PLAY_EQUIPMENT + Facilities.BENCHES + [Facilities.DRINKING_FOUNTAIN,Facilities.WARM_POOL,Facilities.CROP_BED,Facilities.SCARECROW,Facilities.SIDE_TABLE] + Facilities.BINS + Facilities.RINK_ACCESSORIES + Toys.ITEMS,
	"Outdoors": ["Pond","Water"] + Landscape.ITEMS + Facilities.LIGHTS + Facilities.BENCHES,
	"Street": STREETS + BUILD_GROUPS["Street"]["Street carts"] + BUILD_GROUPS["Street"]["Transport"] + [Facilities.DELIVERY_DRONE],
	"Signs": Signs.CUSTOM,
	"Christmas": Christmas.DECOR
}
const TOOLS := FLOOR_FINISHES + Facilities.RUG_STYLES + CATALOG["Walls"] + CATALOG["Appliances"] + CATALOG["Furniture"] + CATALOG["Outdoors"] \
	+ CATALOG["Facilities"] + CATALOG["Street"] + Signs.CUSTOM + Christmas.DECOR + OUTDOOR_PATHS + TERRAIN + FARM_EDGES \
	+ [Facilities.LONG_CAFE_TABLE,Facilities.BLUE_IRON_BED,LONG_SCOOTER_RAMP]
const WALLPAPER = preload("res://assets/plot/capybara-wallpaper.png")
const MATERIAL_WALL_ATLAS = preload("res://assets/plot/wall-finishes.png")
const MATERIAL_FLOOR_ATLAS = preload("res://assets/plot/floor-finishes.png")
const FLOOR_SWATCH_SIZE := 144
const FLOOR_ATLAS_COLUMNS := 8
var material_floor_image: Image
var material_floor_materials := {}
var material_wall_image: Image
var wallpaper_materials := {}
var material_wall_materials := {}
var upper_wall_materials := {}
var wallpaper_face := QuadMesh.new()
var poster_materials := {}
var nodes := {}
var ridden_scooter_keys := {}
var bird_perches: Dictionary[Node3D, Vector3] = {}
var bird_flight_allowed := true
var sushi_loops := {}
var movie_screens := {}
var sushi_plates := Node3D.new()
var lowered_walls := {}
var cosmetic_surface_cache := {}
var cosmetic_candidate_cache := {}
var visible_story := -1
var highest_story := 0
# Existing layouts and routes still use stories while their build tools are parked.
var multi_story_building_enabled := false
var furnished_templates_enabled := false
var roof_footprints := {}
var highlighted := NONE
var deletion := {}
var outline := ShaderMaterial.new()
var footprint := PlaneMesh.new()
var footprint_material := ShaderMaterial.new()
const STEP := 0.8
const WARM_WATER_SURFACE := .10
const OUTDOOR_LIGHT_LAYER := 1
const INDOOR_LIGHT_LAYER := 2
const WALL_SHADOW_LAYER := 4
const DAYLIT_ROOM_LAYER := 8
const BUILD_WINDOW_LAYER := 16
const BUILD_FILL_LAYER := 32
const MAX_LAMP_ENERGY := 1.55
var room_lighting := Node3D.new()
var roofs := Node3D.new()
var play_ceilings := MultiMeshInstance3D.new()
var play_wall_tops: Array[Node3D] = []
var play_wall_finishes := {}
var play_ceiling_heights := {}
var play_ceiling_lights: Dictionary[Vector2i, Node3D] = {}
var play_roofs_visible := false
var roof_for_cell := {}
var roofed_nodes: Array[Vector4i] = []
var roofs_visible := false
var planter_cells := {}
var cottage_doors := {}
var window_light := DirectionalLight3D.new()
var build_window_light := DirectionalLight3D.new()
var build_fill_light := DirectionalLight3D.new()
var build_light_tiles := {}
var room_fixtures := {}
var exterior_lights: Dictionary[OmniLight3D, float] = {}
var exterior_daylight := 1.0
var enclosed_rooms := {}
var daylit_cells := {}
var room_lighting_state := {}
var automatic_room_power := {}
var unpowered_fixtures := {}
var legacy_powered_fixtures: Variant = null
var pieces := {}
var structures := {}
var outdoor_areas := {}
var sports_sites: Dictionary[String, Rect2i] = {}
var lap_water := {}
var venue_boundaries := {}
var building_owner_at := {}
var venue_guide := Node3D.new()
var outdoor_ground := Node3D.new()
var allow_layout_edit: Callable
var placement_scope_error: Callable
var allow_wall_paint: Callable
var history: Array[Dictionary] = []
var models := Node3D.new()
var grid := Node3D.new()
var preview := Node3D.new()
var selected_access := Node3D.new()
var path := "user://plots.cfg"
var sidewalks := {}
var road_border := {}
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
var road_preview_tiles := {}
var tool := "Oak floor"
var filling := false
var turns := 0
var wall_view_direction := Vector3.ZERO
var rug_dimensions := Vector2i.ZERO
var shag_colour := DEFAULT_SHAG_COLOUR
var rug_drag_size := Vector2i.ZERO
var rug_drag_turns := -1
var target := NONE
var stroke: Array[Vector4i] = []
var wall_paint_sides := {}
var room_floor_preview := {}
var point := Vector3.ZERO
var moving := false
var source_key := NONE
var tool_before_grab: Array = []
var custom_sign_copy := {}
var resize_room: Variant = null
var room_resize_plan := {}
var has_point := false
var status := "Tap a grid square"
var blocked_footprint := false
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
	for layer in [models, sidewalk_layer, outdoor_ground, grid, preview,selected_access,venue_guide,sushi_plates,room_lighting,window_light,roofs]:
		add_child(layer)
	window_light.light_cull_mask = DAYLIT_ROOM_LAYER
	window_light.hide()
	roofs.hide()
	add_child(play_ceilings)
	play_ceilings.hide()
	play_ceilings.layers = INDOOR_LIGHT_LAYER
	play_ceilings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	play_ceilings.material_override = material_floor_finish("Warm maple floor")
	var ceiling_tile := PlaneMesh.new()
	ceiling_tile.size = Vector2.ONE*STEP
	play_ceilings.multimesh = MultiMesh.new()
	play_ceilings.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	play_ceilings.multimesh.mesh = ceiling_tile
	for story in MAX_STORIES:
		var layer := Node3D.new()
		add_child(layer)
		layer.hide()
		play_wall_tops.append(layer)
	for light in [build_window_light,build_fill_light]:
		add_child(light)
		light.hide()
	build_window_light.light_cull_mask = BUILD_WINDOW_LAYER
	build_fill_light.light_cull_mask = BUILD_FILL_LAYER
	var cfg := ConfigFile.new()
	var err := ERR_FILE_NOT_FOUND if path.is_empty() else cfg.load(path)
	read_layout(cfg,err)

func read_layout(cfg: ConfigFile, err: Error) -> void:
	var legacy_bread_displays: Array[Vector4i] = []
	if err == OK:
		var saved = cfg.get_value("world","pieces",cfg.get_value("plots","pieces",{}))
		var legacy := not cfg.has_section("world")
		if saved is Dictionary:
			for key in saved:
				var item = saved[key]
				if item is Array and item.size() == 2:
					if item[0] == "Plant":
						item = [Facilities.FERN,item[1]]
					elif item[0] == "Coffee counter":
						item = [Facilities.ESPRESSO_MACHINE,item[1]]
					elif item[0] == "Pastry display":
						item = [Facilities.BREAD_DISPLAY,item[1]]
						if key is Vector4i and key.w == 1 and key.x in ([0,1] if legacy else [0]) and item[1] is int:
							legacy_bread_displays.append(Vector4i(0,key.y+8*key.x,key.z,1))
				if not (key is Vector4i and key.x in ([0,1] if legacy else [0]) and item is Array
						and (item.size() in [2,3] or (item.size() == 4 and (
							(key.w == 1 and item[0] in Facilities.BEDS and item[2] is String and item[3] in HomeArt.BEDDING_COLORS)
							or (key.w == RUG_LAYER and item[0] == Facilities.SHAG_RUG and item[2] is Vector2i
								and item[2] == clamp_rug_size(item[2],item[0]) and item[3] is Color
								and is_finite(item[3].r) and is_finite(item[3].g) and is_finite(item[3].b) and item[3].a == 1.0))))
						and item[1] is int and (item[0] in TOOLS or (key.w in [2,3] and is_custom_wall_paint(item[0])) or item == ["Enclosed slide",item[1]]
						or Signs.designs.has(item[0]) or EntranceSigns.designs.has(item[0]) or EntranceSigns.placards.has(item[0]))):
					save_ok = false
					continue
				if item[0] == "Enclosed slide":
					item = ["Stepping stones",item[1]]
				if item[0] in PERSISTENT_PIECES and item.size() == 2:
					item = item + ["legacy:%d:%d:%d" % [key.x,key.y,key.z]]
				if item[0] == "Register" and item.size() == 2:
					item = item + [key.x if legacy else new_register_id()]
				var sized_rug: bool = key.w == RUG_LAYER and item[0] in Facilities.RUG_STYLES and item.size() == 3 and item[2] is Vector2i and item[2] == clamp_rug_size(item[2],item[0])
				var ceiling_light: bool = item[0] in Facilities.CEILING_LIGHTS
				if (key.w == CEILING_LAYER) != ceiling_light:
					save_ok = false
					continue
				var tuned_light: bool = light_item(key,item[0]) and item.size() == 3 and valid_light_settings(item[2])
				var mixed_slime: bool = key.w == COUNTERTOP_LAYER and item[0] == Toys.SLIME and item.size() == 3 and Toys.valid_recipe(item[2])
				var gate_state: bool = key.w in [2,3] and item[0] in GATES and item.size() == 3 and item[2] is bool
				var split_wall: bool = key.w in [2,3] and is_wall_finish(item[0]) and item.size() == 3 and is_wall_finish(item[2])
				var finished_window: bool = key.w in [2,3] and item[0] in WINDOWS and window_has_finish(item)
				var named_sign: bool = item.size() == 3 and not default_sign_text(item[0]).is_empty() and valid_sign_text(item[2])
				var scooter_pose: bool = item[0] in SCOOTERS and item.size() == 3 and valid_scooter_pose(item[2])
				if item[0] in SCOOTERS and (key.w != 1 or story_of(Vector2i(key.y,key.z)) != 0):
					save_ok = false
					continue
				if item[0] in RAMP_RISE and (key.w != 1 or story_of(Vector2i(key.y,key.z)) != 0 or item[1] not in [0,1,2,3]):
					save_ok = false
					continue
				var festive_tree: bool = item[0] == Christmas.TREE and item.size() == 3 and Christmas.valid_lights(item[2])
				if EntranceSigns.placards.has(item[0]) and (key.w not in [4,5] or item[1] not in [0,1]):
					save_ok = false
					continue
				if item[0] in Signs.CUSTOM:
					var correct_layer: bool = key.w in [4,5] if item[0] in Signs.WALL_CUSTOM else key.w == 1
					if not correct_layer or (item.size() == 3 and not Signs.valid_custom_design(item[2])):
						save_ok = false
						continue
				elif item.size() == 3 and not (scooter_pose or named_sign or sized_rug or tuned_light or mixed_slime or festive_tree or gate_state or split_wall or finished_window or (item[0] in PERSISTENT_PIECES and item[2] is String) or (item[0] == "Register" and item[2] is int) or (item[0] in WIDENABLE_FIXTURES and item[2] == "wide") or (key.w == 1 and wide_tv(item))):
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
				if key is Vector4i and key.x == 0 and item is Array and item.size() >= 2 and item[0] in Christmas.DECOR and item[1] is int and (
						item.size() == 2 or (item[0] == Christmas.TREE and item.size() == 3 and Christmas.valid_lights(item[2]))):
					christmas_placements[key] = item
				else:
					save_ok = false
		else:
			save_ok = false
		var saved_structures = cfg.get_value("world","structures",{})
		if saved_structures is Dictionary:
			for id in saved_structures:
				var structure = saved_structures[id]
				if structure is Dictionary and structure.get("type") == Facilities.LEGACY_MALL:
					structure.type = Facilities.CLOTHES_SHOP
				if id is String and structure is Dictionary and (structure.get("type") in Facilities.TYPES or structure.get("type") == BLANK_ROOM) and structure.get("cell") is Vector2i and on_board(structure.cell):
					if structure.has("footprint") and (not structure.footprint is Dictionary or not structure.footprint.has(structure.cell)
							or not structure.footprint.keys().all(func(tile): return tile is Vector2i and (WORLD.has_point(tile) if structure.type in Facilities.OUTDOOR_VENUES else on_board(tile)))):
						save_ok = false
						structure.erase("footprint")
					structures[id] = structure
				else:
					save_ok = false
		else:
			save_ok = false
		load_venue_boundaries(cfg.get_value("world","venue_boundaries",{}))
		var saved_off = cfg.get_value("lighting","unpowered_fixtures",false)
		if saved_off is Array:
			for key in saved_off:
				if key is Vector4i and light_item(key,pieces.get(key,[""])[0]):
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
	adopt_outdoor_shapes()
	structures = adopt_building_shapes(pieces,structures,venue_boundaries)
	if err == OK and not cfg.has_section_key("world","building_shapes"):
		adopt_legacy_bedrooms()
	venue_boundaries = capture_venue_boundaries(pieces,structures,venue_boundaries)
	if err == OK and not cfg.has_section_key("world","slime_furnishings"):
		upgrade_slime_templates()
	if err == OK and not cfg.has_section_key("world","gym_instructor_mats"):
		upgrade_gym_mats()
	upgrade_bakery_templates(legacy_bread_displays)
	redraw(true)

func upgrade_gym_mats() -> void:
	var occupied := {}
	for key: Vector4i in pieces:
		if key.w == 1:
			for tile in cells(key,pieces[key]):
				occupied[tile] = true
	for id: String in structures:
		if structures[id].type != Facilities.GYM:
			continue
		var interior: Dictionary = venue_boundaries.get(id,{}).get("tiles",{})
		var rack: Vector2i = structures[id].cell
		var has_mat := false
		for tile: Vector2i in interior:
			var kind: String = pieces.get(Vector4i(0,tile.x,tile.y,1),[""])[0]
			if kind == Facilities.INSTRUCTOR_MAT:
				has_mat = true
				break
			if kind == "Weights rack":
				rack = tile
		if has_mat:
			continue
		var best_distance := INF
		var best := rack
		for tile: Vector2i in interior:
			if occupied.has(tile) or not floor_at(pieces,tile):
				continue
			if STEPS.any(func(step): return pieces.get(edge_key(tile,tile+step),[""])[0] in WALKTHROUGH_DOORS):
				continue
			var distance := tile.distance_squared_to(rack)
			if distance < best_distance:
				best_distance = distance
				best = tile
		if best_distance < INF:
			pieces[Vector4i(0,best.x,best.y,1)] = [Facilities.INSTRUCTOR_MAT,0]
			occupied[best] = true

func upgrade_slime_templates() -> void:
	var occupied := {}
	for key: Vector4i in pieces:
		if key.w == 1:
			for tile in cells(key,pieces[key]): occupied[tile] = true
	for id in structures:
		if structures[id].type != Facilities.SLIME: continue
		var interior: Dictionary = venue_boundaries.get(id,{}).get("tiles",{})
		for corner: Vector2i in interior:
			var bench: Array = pieces.get(Vector4i(0,corner.x,corner.y,1),[])
			if bench.is_empty() or bench[0] != Facilities.SLIME_BENCH: continue
			var forward := front_step(bench[1])
			var right := Vector2i(forward.y,-forward.x)
			var other := corner+3*right+forward
			if pieces.get(Vector4i(0,other.x,other.y,1)) != bench: continue
			for fixture: Array in SLIME_LAYOUT:
				var pos: Vector2i = corner+right*fixture[1].x+forward*fixture[1].y
				var turn := posmod(bench[1]+(fixture[2] if fixture.size() == 3 else 0),4)
				var access := pos+front_step(turn)
				if interior.has(pos) and interior.has(access) and not occupied.has(pos) and not occupied.has(access) and not pieces.has(edge_key(pos,access)):
					pieces[Vector4i(0,pos.x,pos.y,1)] = [fixture[0],turn]
					occupied[pos] = true
			for cell: Vector2i in interior:
				for direction: Vector2i in STEPS:
					if interior.has(cell+direction): continue
					var key := edge_key(cell,cell+direction)
					if pieces.get(key) == ["Mint wall",0]: pieces[key] = ["Slime droplets",0]
			break

func upgrade_bakery_templates(displays: Array[Vector4i]) -> void:
	if displays.is_empty():
		return
	var occupied := {}
	for key: Vector4i in pieces:
		if key.w == 1:
			for tile in cells(key,pieces[key]):
				occupied[tile] = true
	for id: String in structures:
		if structures[id].type != Facilities.BAKERY:
			continue
		var interior: Dictionary = venue_boundaries.get(id,{}).get("tiles",{})
		var missing := [Facilities.BAKERY_MIXER,Facilities.DOUGH_TABLE]
		for tile: Vector2i in interior:
			missing.erase(pieces.get(Vector4i(0,tile.x,tile.y,1),[""])[0])
		for key: Vector4i in displays:
			var tile := Vector2i(key.y,key.z)
			if not interior.has(tile):
				continue
			var turn: int = pieces[key][1]
			var front := front_step(turn)
			var right := Vector2i(front.y,-front.x)
			var oven := tile-right-front
			var counter := tile+right
			if pieces.get(Vector4i(0,oven.x,oven.y,1)) != ["Bakery oven",turn] or pieces.get(Vector4i(0,counter.x,counter.y,1)) != ["Takeaway counter",turn]:
				continue
			for offset in [3,4]:
				var spot: Vector2i = tile+right*offset-front
				var access := spot+front
				if not missing.is_empty() and interior.has(spot) and interior.has(access) and not occupied.has(spot) and not occupied.has(access) and not pieces.has(edge_key(spot,access)):
					pieces[Vector4i(0,spot.x,spot.y,1)] = [missing.pop_front(),turn]
					occupied[spot] = true
			break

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

static func front_step(turn: int) -> Vector2i:
	return STEPS[posmod(2-turn,4)]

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
	var owner_at := {}
	var building_rooms := {}
	for key: Vector4i in layout:
		var cell := Vector2i(key.y,key.z)
		if key.w in [2,3]:
			stories[story_of(cell)] = true
		if key.w == 0 and floor_at(layout,cell):
			starts.append(cell)
	for id: String in sites:
		var site: Dictionary = sites[id]
		starts.append(site.cell)
		for tile: Vector2i in site.get("footprint",{}):
			owner_at[tile] = id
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
		var unassigned := {}
		for cell in inside:
			# A partition changes access and lighting, while the building keeps its whole floor.
			var tiles: Dictionary = building_rooms.get_or_add(owner_at[cell],{}) if owner_at.has(cell) else unassigned
			if tiles.is_empty():
				rooms.append(tiles)
			tiles[cell] = true
			finished[cell] = tiles
	# Join undesignated rooms through doors first, then join stories through private lifts.
	var doors: Array[Vector4i] = []
	var lifts: Array[Vector4i] = []
	for key: Vector4i in layout:
		if layout[key][0] in WALKTHROUGH_DOORS:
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
		if not private_lift and owner_at.get(cell) != owner_at.get(other):
			continue
		if sites.values().filter(func(site): return a.has(site.cell) or b.has(site.cell)).size() > 1:
			continue
		for tile: Vector2i in b:
			a[tile] = true
			finished[tile] = a
		rooms.erase(b)
	return {"enclosed":enclosed,"finished":finished,"rooms":rooms}

static func wall_enclosure(start: Vector2i, bounds: Rect2i, layout: Dictionary, visited: Dictionary, fenced := false) -> Array[Vector2i]:
	var queue: Array[Vector2i] = [start]
	visited[start] = true
	for cell in queue:
		for step: Vector2i in STEPS:
			var neighbor := cell+step
			if not bounds.has_point(neighbor) or visited.has(neighbor):
				continue
			var edge := edge_key(cell,neighbor)
			# An outdoor venue can share a building wall. Fences never make an indoor room.
			if not layout.has(edge) or (not fenced and layout[edge][0] in FARM_EDGES):
				visited[neighbor] = true
				queue.append(neighbor)
	return queue

static func roof_footprint(layout: Dictionary, story: int) -> Dictionary:
	var starts := {}
	var board := story_bounds(story)
	for key: Vector4i in layout:
		var cell := Vector2i(key.y,key.z)
		if key.w not in [2,3] or story_of(cell) != story or layout[key][0] in FARM_EDGES:
			continue
		var neighbor := cell-(Vector2i.RIGHT if key.w == 2 else Vector2i.DOWN)
		for tile: Vector2i in [cell,neighbor]:
			if board.has_point(tile):
				starts[tile] = true
	var enclosed := {}
	if starts.is_empty():
		return enclosed
	var bounds := board.grow(1)
	var visited := {}
	wall_enclosure(bounds.position,bounds,layout,visited)
	for start: Vector2i in starts:
		if not visited.has(start):
			for tile: Vector2i in wall_enclosure(start,bounds,layout,visited):
				enclosed[tile] = true
	if story > 0 and not enclosed.is_empty():
		var below := roof_footprint(layout,story-1)
		for tile: Vector2i in enclosed.keys():
			if not below.has(tile-STORY_OFFSET) or not floor_at(layout,tile):
				enclosed.erase(tile)
	return enclosed

func roof_at(story: int) -> Dictionary:
	if not roof_footprints.has(story):
		roof_footprints[story] = roof_footprint(pieces,story)
	return roof_footprints[story]

func ceiling_y(cell: Vector2i) -> float:
	return play_ceiling_heights[cell]

func exterior_side(key: Vector4i) -> int:
	var cell := Vector2i(key.y,key.z)
	var across := Vector2i.RIGHT if key.w%2 == 0 else Vector2i.DOWN
	var inside := roof_at(story_of(cell))
	return int(inside.has(cell-across))-int(inside.has(cell))

func facade_detail(key: Vector4i) -> int:
	var item: String = pieces.get(key,[""])[0]
	if (key.w in [2,3] and item in DOORS + Cottage.WINDOWS) or item in Cottage.LIGHTS:
		return exterior_side(key)
	return 0

func piece_rise(key: Vector4i, item: String) -> float:
	var cell := Vector2i(key.y,key.z)
	if item in Landscape.MEADOW + Landscape.PATH_EDGING:
		if pieces.get(Vector4i(0,cell.x,cell.y,0),[""])[0] in OUTDOOR_SURFACES:
			return .078
		return .042 if sidewalks.has(cell) else 0.0
	if story_of(cell) != 0 or item in FARM_EDGES or (key.w == 0 and item not in FLOOR_FINISHES):
		return 0.0
	var inside := roof_at(0)
	if key.w in [2,3,4,5]:
		var across := Vector2i.RIGHT if key.w%2 == 0 else Vector2i.DOWN
		return Cottage.RISE if inside.has(cell) or inside.has(cell-across) else 0.0
	return Cottage.RISE if inside.has(cell) else 0.0

func walking_rise(at: Vector3) -> float:
	var cell := cell_at(at)
	if story_of(cell) != 0:
		return 0.0
	var inside := roof_at(0)
	if inside.has(cell):
		return Cottage.RISE
	for direction: Vector2i in STEPS:
		var neighbor := cell+direction
		if not inside.has(neighbor) or pieces.get(edge_key(cell,neighbor),[""])[0] not in WALKTHROUGH_DOORS:
			continue
		var offset := at-center(cell)
		var toward := Vector3(direction.x,0,direction.y)
		if absf(offset.cross(toward).y) < .37:
			return Cottage.RISE * smoothstep(0.0,STEP/2.0,offset.dot(toward))
	return 0.0

func rebuild_roofs() -> void:
	clear(roofs)
	for layer in play_wall_tops:
		clear(layer)
	play_wall_finishes.clear()
	roof_for_cell.clear()
	roofed_nodes.clear()
	planter_cells.clear()
	cottage_doors.clear()
	var areas := indoor_areas(pieces,structures)
	var site_at := {}
	for site: Dictionary in structures.values():
		site_at[site.cell] = site.type
	var group_at := {}
	var types := {}
	var end_gables := {}
	for room: Dictionary in areas.rooms:
		var group: Vector2i = room.keys().front()
		for tile: Vector2i in room:
			group_at[tile] = group
			if site_at.has(tile):
				types[group] = site_at[tile]
	for tile: Vector2i in areas.enclosed:
		if not group_at.has(tile):
			group_at[tile] = areas.enclosed[tile][0]
	for key: Vector4i in nodes:
		if pieces[key][0] not in Cottage.DOORS or exterior_side(key) == 0:
			continue
		var cell := Vector2i(key.y,key.z)
		var inner := cell-(Vector2i.RIGHT if key.w == 2 else Vector2i.DOWN) if exterior_side(key) > 0 else cell
		if group_at.has(inner):
			end_gables.get_or_add(group_at[inner],key.w == 2)
	for story in range(highest_story,-1,-1):
		var remaining := roof_at(story).duplicate()
		for cell: Vector2i in remaining.keys():
			if roof_for_cell.has(cell+STORY_OFFSET):
				roof_for_cell[cell] = roof_for_cell[cell+STORY_OFFSET]
				remaining.erase(cell)
		var tiles := remaining.keys()
		tiles.sort()
		for start: Vector2i in tiles:
			if not remaining.has(start):
				continue
			var group: Vector2i = group_at.get(start,start)
			var width := 1
			while remaining.has(start+Vector2i(width,0)) and group_at.get(start+Vector2i(width,0)) == group:
				width += 1
			var depth := 1
			while range(width).all(func(x):
				var tile := start+Vector2i(x,depth)
				return remaining.has(tile) and group_at.get(tile) == group):
				depth += 1
			var size := Vector2(width,depth)*STEP
			var roof := Node3D.new()
			roof.name = "BuildingRoof"
			roofs.add_child(roof)
			roof.position = center(start)+Vector3((size.x-STEP)*.5,1.22+(Cottage.RISE if story == 0 else 0.0),(size.y-STEP)*.5)
			roof.set_meta("town_height",roof.position.y)
			var cottage: bool = width*depth > 2 and types.get(group,Facilities.HOME) in [Facilities.HOME,BLANK_ROOM]
			var side_gable: bool = end_gables.get(group,width > depth) if cottage else width > depth
			var palette := ["879578","c78676","78899e","a8767e","bb946e"]
			var color: String = palette[posmod(start.x*7+start.y*11,palette.size())]
			roof.set_meta("peak",Cottage.roof(roof,size,color,cottage,side_gable))
			for x in width:
				for z in depth:
					var tile := start+Vector2i(x,z)
					remaining.erase(tile)
					roof_for_cell[tile] = roof
	rebuild_play_ceilings(areas.enclosed)
	for cell: Vector2i in roof_for_cell:
		var roof: Node3D = roof_for_cell[cell]
		roof.set_meta("play_height",maxf(roof.get_meta("play_height",0.0),ceiling_y(cell)+PLAY_ROOF_OFFSET))
	position_play_roofs()
	play_ceiling_lights.clear()
	for key: Vector4i in nodes:
		var node: Node3D = nodes[key]
		var cell := Vector2i(key.y,key.z)
		if key.w == CEILING_LAYER:
			play_ceiling_lights[cell] = node
		var covered := key.w != 0 and roof_for_cell.has(cell)
		if is_wall_layer(key):
			var across := Vector2i.RIGHT if key.w%2 == 0 else Vector2i.DOWN
			covered = covered and roof_for_cell.has(cell-across)
			var top: float = maxf(play_ceiling_heights.get(cell,0.0),play_ceiling_heights.get(cell-across,0.0))
			if key.w in [2,3] and top > 0.0:
				add_play_wall_top(key,node,top)
		node.set_meta("under_roof",covered)
		if covered:
			roofed_nodes.append(key)
		if node.has_node("CottageDoorLeaf"):
			var side := exterior_side(key)
			cottage_doors[key] = 1 if side == 0 else side
		var planter := node.get_node_or_null("FlowerPlanter") as Node3D
		if planter != null:
			var across := Vector2i.RIGHT if key.w == 2 else Vector2i.DOWN
			var face := exterior_side(key)
			var outside := cell if face > 0 else cell-across
			planter_cells[key] = {"key":key,"at":outside,"face":face,"target":planter}
	position_play_ceiling_lights()

func rebuild_play_ceilings(enclosed: Dictionary) -> void:
	var rooms_below_floors := {}
	for cell: Vector2i in roof_for_cell:
		if floor_at(pieces,cell+STORY_OFFSET):
			rooms_below_floors[enclosed.get(cell,[cell])[0]] = true
	play_ceiling_heights.clear()
	var ceiling_tiles := play_ceilings.multimesh
	ceiling_tiles.instance_count = roof_for_cell.size()
	var underside := Basis(Vector3.RIGHT,PI)
	var tile_index := 0
	for cell: Vector2i in roof_for_cell:
		var at := center(cell)
		var rise := Cottage.RISE if story_of(cell) == 0 else 0.0
		var height := HIGH_CEILING+rise
		if rooms_below_floors.has(enclosed.get(cell,[cell])[0]):
			height = minf(CEILING_SURFACE+rise,STORY_HEIGHT-.09)
		at.y += height
		play_ceiling_heights[cell] = at.y
		ceiling_tiles.set_instance_transform(tile_index,Transform3D(underside,at))
		tile_index += 1
	for cell: Vector2i in play_ceiling_heights:
		var height := ceiling_y(cell)
		var story := story_of(cell)
		if height-story*STORY_HEIGHT < STORY_HEIGHT \
				or is_equal_approx(play_ceiling_heights.get(cell-Vector2i.RIGHT,0.0),height):
			continue
		var end := cell+Vector2i.RIGHT
		while is_equal_approx(play_ceiling_heights.get(end,0.0),height):
			end += Vector2i.RIGHT
		var length := (end.x-cell.x)*STEP
		var at := center(cell)+Vector3((length-STEP)*.5,0,STEP*.25)
		at.y = height-CEILING_BEAM_DEPTH*.43
		var beam := MeshInstance3D.new()
		beam.mesh = Cottage.ceiling_beam
		beam.position = at
		beam.scale = Vector3(length+.02,CEILING_BEAM_DEPTH,.18)
		beam.layers = INDOOR_LIGHT_LAYER | DAYLIT_ROOM_LAYER
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		play_wall_tops[story].add_child(beam)

func add_play_wall_top(key: Vector4i, wall: Node3D, top_y: float) -> void:
	var item: Array = pieces[key]
	if item[0] not in OPENINGS and not is_wall_finish(item[0]):
		return
	var base := STORY_HEIGHT if wall_has_upper(key) else (1.14 if item[0] in DOORS else .92)
	var height := top_y+.025-wall.position.y-base
	var finish := wall_finish(matching_window_wall(key) if item[0] in DOORS else item,1)
	var color := wall_color(finish)
	var layer := play_wall_tops[story_of(Vector2i(key.y,key.z))]
	var parts: Array[MeshInstance3D] = []
	if height > 0.0:
		var top := Art.box(layer,wall.position+Vector3.UP*(base+height*.5),Vector3(STEP,height,.09),color)
		top.rotation = wall.rotation
		parts.append(top)
	if item[0] in Cottage.DOORS or item[0] == Cottage.HONEYWOOD_ARCH:
		var cottage: bool = item[0] in Cottage.DOORS
		var arch := Cottage.door_spandrel(layer,.75 if cottage else .82,Vector2(.382,.382) if cottage else Vector2(.396,.31),color)
		arch.transform = wall.transform
		parts.append(arch)
	for mesh in parts:
		mesh.material_override = Art.clay_material(color)
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	play_wall_finishes[key] = parts

func show_play_roofs(showing: bool) -> void:
	if play_roofs_visible == showing:
		return
	play_roofs_visible = showing
	roofs.visible = roofs_visible or showing
	play_ceilings.visible = showing
	for layer in play_wall_tops:
		layer.visible = showing
	position_play_roofs()
	position_play_ceiling_lights()
	update_roof_alerts()
	if visible_story >= 0:
		update_story_visibility()

func position_play_roofs() -> void:
	for roof: Node3D in roofs.get_children():
		roof.position.y = roof.get_meta("play_height" if play_roofs_visible else "town_height")

func position_play_ceiling_lights() -> void:
	for cell: Vector2i in play_ceiling_lights:
		var lamp := play_ceiling_lights[cell]
		var normal_height: float = center(cell).y+CEILING_HEIGHT+lamp.get_meta("building_rise",0.0)
		lamp.position.y = ceiling_y(cell)-.04 if play_roofs_visible and play_ceiling_heights.has(cell) else normal_height

func animate_cottage_doors(people: Array, delta: float) -> void:
	for key: Vector4i in cottage_doors:
		var door: Node3D = nodes[key]
		var leaf := door.get_node("CottageDoorLeaf") as Node3D
		var locked := door.get_node_or_null("LockedShopDoor") as Node3D
		var can_open := locked == null or not locked.visible
		leaf.visible = can_open and not lowered_walls.has(key)
		if not leaf.visible:
			continue
		var open := people.any(func(person: Node3D):
			return person.position.distance_squared_to(door.position) < .85)
		leaf.rotation.y = move_toward(leaf.rotation.y,1.44*cottage_doors[key] if open else 0.0,delta*7.0)

func show_roofs(showing: bool) -> void:
	if roofs_visible == showing:
		return
	roofs_visible = showing
	roofs.visible = showing or play_roofs_visible
	for key in roofed_nodes:
		update_piece_visibility(key)
	for plate: Node3D in sushi_plates.get_children():
		update_sushi_plate_visibility(plate)

func update_roof_alerts() -> void:
	var alerts := {}
	for key: Vector4i in roofed_nodes:
		var node: Node3D = nodes[key]
		var roof: Node3D = roof_for_cell.get(Vector2i(key.y,key.z))
		if roof == null:
			continue
		for alert in [&"BedAssignmentHint",&"UnreachableWarning"]:
			var marker := node.get_node_or_null(NodePath(String(alert))) as Node3D
			if marker != null and marker.visible:
				alerts.get_or_add(roof,{})[alert] = marker
				if alert == &"BedAssignmentHint":
					roof.set_meta("spare_bed",key)
	for roof: Node3D in roofs.get_children():
		var active: Dictionary = alerts.get(roof,{})
		for alert in [&"BedAssignmentHint",&"UnreachableWarning"]:
			var icon := roof.get_node_or_null(NodePath(String(alert))) as Node3D
			if icon == null and active.has(alert):
				icon = active[alert].duplicate()
				roof.add_child(icon)
			if icon != null:
				icon.visible = active.has(alert) and not play_roofs_visible
				icon.position = Vector3(.42 if alert == &"UnreachableWarning" and active.size() > 1 else 0.0,
					roof.get_meta("peak")+.34,0)

func pick_roof_bed(camera: Camera3D, at: Vector2) -> Vector4i:
	if not roofs_visible:
		return NONE
	var radius := maxf(12.0,camera.get_viewport().get_visible_rect().size.y*.39/camera.size)
	var closest := radius*radius
	var bed := NONE
	for roof: Node3D in roofs.get_children():
		var hint := roof.get_node_or_null("BedAssignmentHint") as Sprite3D
		if hint == null or not hint.visible or camera.is_position_behind(hint.global_position):
			continue
		var distance := camera.unproject_position(hint.global_position).distance_squared_to(at)
		if distance < closest:
			closest = distance
			bed = roof.get_meta("spare_bed")
	return bed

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
	highlight(NONE)
	clear(selected_access)
	moving = false
	if not tool_before_grab.is_empty():
		tool = tool_before_grab[0]
		turns = tool_before_grab[1]
		tool_before_grab.clear()
	resize_room = null
	reset_preview()
	source_key = NONE

func reset_preview() -> void:
	stroke.clear()
	wall_paint_sides.clear()
	room_floor_preview.clear()
	room_resize_plan = {}
	road_drag_axis = -1
	road_preview_tiles.clear()
	rug_drag_size = Vector2i.ZERO
	rug_drag_turns = -1
	has_point = false
	wall_view_direction = Vector3.ZERO
	target = NONE
	blocked_footprint = false
	clear(preview)
	update_move_visibility()
	status = "Tap a grid square"

func aim(world: Vector3, toward_camera := Vector3.ZERO, dragged_rug_size := Vector2i.ZERO, dragged_rug_turns := -1) -> void:
	if tool == "Road":
		start_road(world)
		return
	reset_preview()
	rug_drag_size = dragged_rug_size
	rug_drag_turns = dragged_rug_turns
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

	var layer := 0 if tool in ["Water",Facilities.WARM_POOL] or OUTDOOR_SURFACES.has(tool) or tool in FLOOR_FINISHES else 1
	if tool in Facilities.RUG_STYLES:
		layer = RUG_LAYER
	elif tool in Facilities.CEILING_LIGHTS:
		layer = CEILING_LAYER
	var support_key: Vector4i = occupied_cells.get(Vector2i(x,z),Vector4i(0,x,z,1))
	var support: Array = pieces.get(support_key,["",0])
	if tool in Facilities.COUNTERTOP_FIXTURES or supports_surface_item(support[0],tool):
		layer = COUNTERTOP_LAYER
		x = support_key.y
		z = support_key.z
	var wall_decoration := is_wall_decoration(tool)
	if tool in WALLS or is_custom_wall_paint(tool) or wall_decoration:
		if absf(local.x-x-.5) > absf(local.z-z-.5):
			layer = 2
			x += int(local.x-x > .5)
		else:
			layer = 3
			z += int(local.z-z > .5)
	if wall_decoration:
		aim_wall_decor(Vector4i(0,x,z,layer),toward_camera)
		return
	target = Vector4i(0,x,z,layer)
	if layer == 0 and not ground_accepts(Vector2i(x,z)):
		target = NONE
		status = "Choose a tile above an enclosed room" if story > 0 else {
			"Path":"Choose a tile off roads and indoor flooring",
			"Water":"Choose clear ground for water",
			Facilities.WARM_POOL:"Choose clear ground for water"
		}.get(tool,"Choose ground outside roads and indoor rooms" if tool in OUTDOOR_SURFACES else "Choose a tile off the road")
		return
	if is_wall_layer(target) and not wall_fits(target):
		target = NONE
		status = wall_placement_hint(story)
		return
	if tool in OPENINGS and not can_place_opening(target):
		target = NONE
		if tool in PASSAGEWAYS:
			status = "Choose a partition between indoor spaces"
		else:
			status = "Choose two adjoining walls directly beside the road" if tool == Facilities.ROLLER_DOOR else (
				"Choose a wall or window" if tool in WINDOWS else "Place a %s on an existing wall" % tool.to_lower())
		return
	if tool in OPENINGS:
		aim_opening(target)
		return
	if tool in FARM_EDGES and is_room_wall(target):
		status = "The existing wall can serve as the boundary"
		return
	var existing: String = pieces.get(target,[""])[0]
	if is_wall_finish(tool) and existing in OPENINGS + GATES and not (filling and existing in WINDOWS):
		status = "Keep the existing opening"
		return
	var item := [tool,turns]
	if layer == RUG_LAYER:
		item[1] = active_rug_turns()
		item.append(active_rug_size())
		if tool == Facilities.SHAG_RUG:
			item.append(rug_colour(pieces[source_key]) if moving else shag_colour)
	if tool in WIDENABLE_FIXTURES:
		item.append("wide")
	if moving and wide_tv(pieces[source_key]):
		item.append("wide")
	if layer in [1,RUG_LAYER]:
		for cell in cells(target,item):
			draw_footprint_tile(cell,Color("6be4ae"))
	if layer in [1,RUG_LAYER,CEILING_LAYER,COUNTERTOP_LAYER]:
		var reason := placement_error(target,item)
		if not reason.is_empty():
			block_footprint(reason)
			return
	if tool == SCOOTER_RAMP:
		var join := scooter_ramp_join(target,turns)
		if not join.is_empty():
			draw_footprint_tile(Vector2i(join.neighbor.y,join.neighbor.z),Color("6be4ae"))
			draw_piece(preview,join.anchor,join.item,true)
			update_move_visibility()
			status = "Preview · Join into a long scooter ramp"
			return
	if layer == COUNTERTOP_LAYER:
		item[1] = posmod(turns+support[1],4)
		if moving and tool == Toys.SLIME and pieces[source_key].size() == 3:
			item.append(pieces[source_key][2])
		item.append(surface_offset(support[0],support[1]))
	elif moving and source_key.w == COUNTERTOP_LAYER and layer == 1:
		item[1] = posmod(turns+pieces[source_key-COUNTERTOP_OFFSET][1],4)
	if filling and (tool in FLOOR_FINISHES or tool in OUTDOOR_SURFACES or is_wall_finish(tool) or tool in FENCES):
		preview_fill(target,Vector3(local.x-x,0,local.z-z))
	else:
		var carries_item := moving and source_key.w == 1 and pieces.has(source_key+COUNTERTOP_OFFSET)
		if tool in Facilities.COUNTERS:
			item.append(piece_connections(target,turns,Facilities.COUNTERS,source_key))
		elif tool in Landscape.JOINED_BEDS + [Landscape.HEDGE,Facilities.CROP_BED]:
			item.append(piece_connections(target,turns,[tool],source_key))
		elif tool in ["Café table","Dining table"]:
			item.append(carries_item)
		elif tool in Signs.GROUND_CUSTOM:
			var design := active_custom_sign_design()
			if not design.is_empty():
				item.append(design)
		elif moving and tool in Facilities.BEDS:
			item = [tool,turns] + pieces[source_key].slice(2)
		elif moving and not default_sign_text(tool).is_empty() and pieces[source_key].size() == 3:
			item.append(pieces[source_key][2])
		draw_piece(preview,target,item,true)
		draw_placement_access(target,item)
		if carries_item:
			var carried_key := target+COUNTERTOP_OFFSET
			var carried_item := moved_surface_item(turns)+[surface_offset(tool,turns)]
			draw_piece(preview,carried_key,carried_item,true)
			draw_placement_access(carried_key,carried_item)
		update_move_visibility()
		status = "Preview · " + tool

func draw_footprint_tile(cell: Vector2i, tint: Color) -> void:
	var tile := MeshInstance3D.new()
	tile.mesh = footprint
	tile.position = center(cell)+Vector3.UP*.095
	tile.set_instance_shader_parameter("tint",tint)
	preview.add_child(tile)

func block_footprint(reason: String) -> void:
	var red := Color("ff5757")
	for child in preview.get_children():
		if child is MeshInstance3D and child.mesh == footprint:
			child.set_instance_shader_parameter("tint",red)
		else:
			preview.remove_child(child)
			child.queue_free()
	if preview.get_child_count() == 0:
		draw_footprint_tile(Vector2i(target.y,target.z),red)
	blocked_footprint = true
	target = NONE
	status = reason
	update_move_visibility()

func draw_placement_access(key: Vector4i, item: Array, layer: Node3D = null) -> void:
	if layer == null:
		layer = preview
	var kind := Facilities.fixture_kind(item[0])
	var front := front_step(item[1])
	var origin := center(Vector2i(key.y,key.z))
	if kind in DOORS + GATES:
		var across := Vector2i.RIGHT if key.w == 2 else Vector2i.DOWN
		var other := center(Vector2i(key.y,key.z)-across)
		draw_access_arrow(layer,other,across,"Passage",Color("ffe092"),1)
		draw_access_arrow(layer,origin,-across,"Passage",Color("ffe092"),1)
	elif kind in STAFFED_COUNTERS or kind in STANDS or kind == Facilities.BAKERY_COUNTER:
		draw_access_arrow(layer,origin,-front,"Operator",Color("dcb4ff"),1)
		draw_access_arrow(layer,origin,front,"Customer queue",Color("75ebed"),3)
	elif kind == Facilities.CINEMA_SNACK_STAND:
		draw_access_arrow(layer,origin,front,"Customer queue",Color("75ebed"),3)
	elif kind == Facilities.PRODUCE_DISPLAY:
		for side: Vector2i in STEPS:
			draw_access_arrow(layer,origin,side,"Access",Color("ffe092"),1)
	elif kind == Facilities.ESPRESSO_MACHINE:
		draw_access_arrow(layer,origin,front,"Operator",Color("dcb4ff"),1)
	elif kind in OPERATOR_COUNTERS:
		draw_access_arrow(layer,origin,-front,"Operator",Color("dcb4ff"),1)
	elif kind in CUSTOMER_COUNTERS:
		draw_access_arrow(layer,origin,front,"Customer",Color("75ebed"),1)
	elif kind in ["Chair","Cinema seat","Reading chair","Waiting chair",Facilities.MAKEUP_CHAIR,Facilities.COUCH,"Bench","Movie screen"] + Facilities.TVS:
		var tiles := cells(key,item)
		origin = (origin+center(tiles.back()))*.5
		draw_access_arrow(layer,origin,front,"Faces",Color("ffe092"),1,true)
	elif kind in ["Kiln",Facilities.BARBECUE,Facilities.BREAD_DISPLAY]:
		for tile in cells(key,item):
			draw_access_arrow(layer,center(tile),front,"Access",Color("ffe092"),1)
	elif kind in FRONT_ACCESS or kind in Facilities.KITCHEN_APPLIANCES or kind == "Picnic table":
		draw_access_arrow(layer,origin,front,"Access",Color("ffe092"),1)
		if kind == "Picnic table":
			draw_access_arrow(layer,origin,-front,"Access",Color("ffe092"),1)

func draw_access_arrow(layer: Node3D, origin: Vector3, side: Vector2i, caption: String, color: Color, tiles: int, outward := false) -> void:
	var guide := Node3D.new()
	guide.name = caption.replace(" ","")
	guide.position = origin
	guide.rotation.y = atan2(side.x,side.y)
	layer.add_child(guide)

	var tail := (tiles+.42)*STEP
	var tip := STEP*.51
	var shoulder := tip+.19
	var outline_points := PackedVector2Array([Vector2(0,tip),Vector2(.18,shoulder),
		Vector2(.065,shoulder),Vector2(.065,tail),Vector2(-.065,tail),
		Vector2(-.065,shoulder),Vector2(-.18,shoulder)])
	var vertices := PackedVector3Array()
	for point in outline_points:
		vertices.append(Vector3(point.x,.14,tip+tail-point.y if outward else point.y))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = Geometry2D.triangulate_polygon(outline_points)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.no_depth_test = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.render_priority = 1
	material.albedo_color = color
	var arrow := MeshInstance3D.new()
	arrow.mesh = mesh
	arrow.material_override = material
	arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	guide.add_child(arrow)

	var label := Label3D.new()
	label.text = caption
	label.position = Vector3(0,.34,STEP*(1.75 if tiles > 1 else 1.35))
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 3
	label.outline_render_priority = 2
	label.modulate = color
	label.outline_modulate = Color("262034")
	label.font_size = 48
	label.outline_size = 11
	label.pixel_size = .0035
	guide.add_child(label)

func aim_farm_edge(key: Vector4i) -> void:
	reset_preview()
	if is_room_wall(key):
		status = "The existing wall can serve as the boundary"
		return
	if not wall_fits(key):
		status = "This fence or gate needs clear space"
		return
	if filling:
		preview_fill(key)
		return
	target = key
	draw_piece(preview,key,[tool,0],true)
	draw_placement_access(key,[tool,0])
	status = "Preview · " + tool

func opening_item(key: Vector4i) -> Array:
	var item := [tool,turns]
	if tool in WINDOWS:
		var wall: Array = pieces[key]
		if wall[0] in WINDOWS:
			item[1] = wall[1]
		if window_has_finish(wall):
			item.append(wall[2])
		else:
			if wall[0] in WINDOWS:
				wall = matching_window_wall(key)
			item.append([wall_finish(wall,1),wall_finish(wall,-1)])
	return item

func aim_opening(key: Vector4i) -> void:
	target = key
	if tool == Facilities.ROLLER_DOOR:
		var pair := roller_pair(key)
		for section in pair.size():
			draw_piece(preview,pair[section],[tool,section,wall_has_upper(pair[section])],true)
		status = "Preview · 2 × 1 roller door"
		return
	var item := opening_item(key)
	draw_piece(preview,key,item+[wall_has_upper(key)],true)
	draw_placement_access(key,item)
	status = "Preview · " + tool

func aim_wall_decor(wall: Vector4i, toward_camera := Vector3.ZERO) -> void:
	if wall.w in [4,5]:
		wall.w -= 2
	if not is_wall_layer(wall) or not valid_wall_decor(tool,pieces.get(wall,[""])[0]):
		status = "Choose a wall or door for this sign" if Signs.designs.has(tool) else (
			"Choose a solid wall" if tool in SOLID_WALL_DECOR or EntranceSigns.placards.has(tool) else "Choose a wall or shopfront")
		return
	if tool in Cottage.LIGHTS and exterior_side(wall) == 0:
		status = "Choose an exterior wall"
		return
	var slot := wall + Vector4i(0,0,0,2)
	var placard := EntranceSigns.placards.has(tool)
	if placard and christmas_placements.has(slot):
		status = "This wall section already has a decoration"
		return
	if pieces.has(slot) and slot != source_key:
		var existing: String = pieces[slot][0]
		var existing_placard := EntranceSigns.placards.has(existing)
		if tool in Signs.WALL_CUSTOM or existing in Signs.WALL_CUSTOM \
				or placard != existing_placard or (placard and moving) or (
				Signs.designs.has(tool) and (moving or not Signs.designs.has(existing))):
			status = "This wall section already has a sign or decoration"
			return
	target = slot
	wall_view_direction = toward_camera
	var item := [tool,wall_decor_turn()]
	if tool in Signs.WALL_CUSTOM:
		var design := active_custom_sign_design()
		if not design.is_empty():
			item.append(design)
	elif not default_sign_text(tool).is_empty():
		var previous: Array = pieces.get(source_key if moving else slot,[])
		if previous.size() == 3:
			item.append(previous[2])
	draw_piece(preview,target,item,true)
	update_move_visibility()
	status = "Preview · " + tool

func wall_decor_turn() -> int:
	if tool in Cottage.LIGHTS:
		return int(exterior_side(target) < 0)
	var side := wall_view_direction.x if target.w % 2 == 0 else wall_view_direction.z
	return (turns+int(side < 0))%2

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
	if is_wall_decoration(tool):
		turns = (turns+1)%2
		if target != NONE:
			clear(preview)
			aim_wall_decor(target,wall_view_direction)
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
	item[1] = (item[1]+1)%(2 if EntranceSigns.placards.has(item[0]) else 4)
	if item[0] in SCOOTERS and item.size() == 3:
		var pose: Vector3 = item[2]
		pose.y = wrapf(pose.y+PI/2.0,-PI,PI)
		item[2] = pose
	if source_key.w in [1,RUG_LAYER] and not fits(source_key,item):
		status = "This piece needs clear space to rotate"
		return
	var key := source_key
	var next := pieces.duplicate()
	next[key] = item
	if key.w == 1 and pieces.has(key+COUNTERTOP_OFFSET):
		next[key+COUNTERTOP_OFFSET] = moved_surface_item(item[1])
	var merged := merge_tv(next,key) if item[0] in Facilities.TVS else NONE
	if item[0] == SCOOTER_RAMP:
		merged = merge_scooter_ramps(next,key)
	var rotated := key if merged == NONE else merged
	var keep_tool := not tool_before_grab.is_empty()
	apply(next)
	if pieces.get(rotated) == next[rotated]:
		grab(rotated,keep_tool)
		if merged == NONE:
			status = "%s · %d°" % [tool,turns*90]
		else:
			status = "Joined into a long scooter ramp" if item[0] == SCOOTER_RAMP else "Combined into a larger TV"

static func style_family(style: String) -> Array:
	if EntranceSigns.designs.has(style):
		return EntranceSigns.options_by_venue[EntranceSigns.designs[style].venue]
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
	if key.w == RUG_LAYER:
		item = [style,item[1],rug_size(item)]
		if style == Facilities.SHAG_RUG:
			item.append(shag_colour)
	item[0] = style
	if not fits(key,item,key):
		status = "This design needs clear space"
		return
	var next := pieces.duplicate()
	next[key] = item
	apply(next)

func add_slime_mix_in(key: Vector4i, kind: String) -> bool:
	var item: Array = pieces.get(key,[""]).duplicate(true)
	if key.w != COUNTERTOP_LAYER or item[0] != Toys.SLIME or kind not in Toys.MIX_INS:
		return false
	var recipe: Array = item[2] if item.size() == 3 else []
	if recipe.count(kind) >= Toys.MAX_BATCHES: return false
	recipe.append(kind)
	var next := pieces.duplicate()
	next[key] = [item[0],item[1],recipe]
	if not save_current_layout(next,unpowered_fixtures):
		return false
	pieces = next
	var pot: Node3D = nodes[key]
	pot.set_meta("piece",rendered_piece(key))
	var mix := pot.get_node("Toy/MixIns") as Node3D
	Toys.add_mix_in(mix,kind)
	var layers: int = pot.get_node("Toy").get_child(0).layers
	for mesh: MeshInstance3D in mix.get_child(-1).find_children("*","MeshInstance3D",true,false):
		mesh.layers = layers
	return true

func set_bedding(key: Vector4i, bedding: String) -> bool:
	var previous: Array = pieces.get(key,[""])
	if key.w != 1 or previous[0] not in Facilities.BEDS or (not bedding.is_empty() and bedding not in HomeArt.BEDDING_COLORS):
		return false
	var item := previous.slice(0,3)
	if not bedding.is_empty():
		item.append(bedding)
	if previous == item:
		return true
	var next := pieces.duplicate()
	next[key] = item
	if not save_current_layout(next,unpowered_fixtures):
		return false
	history.append({"pieces":pieces,"structures":structures,"christmas":christmas_placements,"room_tiles":{}})
	pieces = next
	var bed: Node3D = nodes[key]
	var light_layers := OUTDOOR_LIGHT_LAYER
	for mesh: MeshInstance3D in bed.find_children("*","MeshInstance3D",false,false):
		light_layers = mesh.layers
		bed.remove_child(mesh)
		mesh.queue_free()
	# Keep the fixture node alive so a resident using this bed can finish their activity.
	HomeArt.draw_bed(bed,item[0],bedding)
	for mesh: MeshInstance3D in bed.find_children("*","MeshInstance3D",false,false):
		mesh.layers = light_layers
	bed.set_meta("piece",item)
	if key == highlighted:
		set_outline(key,outline)
	return true

static func clamp_rug_size(size: Vector2i, style: String) -> Vector2i:
	var minimum := Vector2i(1,2) if style in Facilities.RUNNERS else Vector2i(MIN_RUG_SIDE,MIN_RUG_SIDE)
	return size.clamp(minimum,Vector2i(MAX_RUG_SIDE,MAX_RUG_SIDE))

static func rug_size(item: Array) -> Vector2i:
	return item[2] if item.size() >= 3 else Facilities.rug_size(item[0])

static func rug_colour(item: Array) -> Color:
	return item[3] if item.size() == 4 else DEFAULT_SHAG_COLOUR

func set_shag_colour(key: Vector4i, colour: Color) -> void:
	var old: Array = pieces.get(key,[""])
	if key.w != RUG_LAYER or old[0] != Facilities.SHAG_RUG or colour == rug_colour(old):
		return
	var next := pieces.duplicate()
	next[key] = [old[0],old[1],rug_size(old),colour]
	apply(next)

func active_rug_size() -> Vector2i:
	if source_key.w == RUG_LAYER:
		return rug_size(pieces[source_key])
	if rug_drag_size != Vector2i.ZERO:
		return rug_drag_size
	return rug_dimensions if rug_dimensions != Vector2i.ZERO else clamp_rug_size(Vector2i.ZERO,tool)

func active_rug_turns() -> int:
	return turns if rug_drag_turns < 0 else rug_drag_turns

func preview_rug_drag(first: Vector3, last: Vector3) -> void:
	var start := cell_at(first)
	var end := cell_at(last)
	var bounds := story_bounds(story_at(first.y))
	if not bounds.has_point(start) or not bounds.has_point(end):
		reset_preview()
		status = "Choose flooring on this story"
		return
	var low := start.min(end)
	var high := start.max(end)
	var size := high-low+Vector2i.ONE
	var drag_turns := turns
	if tool in Facilities.RUNNERS and size.x != size.y and (size.x > size.y) != (drag_turns % 2 == 1):
		drag_turns = (drag_turns+1)%4
	var local_size := size if drag_turns % 2 == 0 else Vector2i(size.y,size.x)
	if clamp_rug_size(local_size,tool) != local_size:
		reset_preview()
		var minimum := clamp_rug_size(Vector2i.ZERO,tool)
		status = "Drag an area at least %d × %d tiles" % [minimum.x,minimum.y]
		return
	# Rug sizes use the rotated piece's local axes, with its origin at one corner.
	var corner: Vector2i = [low,Vector2i(low.x,high.y),high,Vector2i(high.x,low.y)][drag_turns]
	aim(center(corner),Vector3.ZERO,local_size,drag_turns)

func resize_rug(delta: Vector2i) -> void:
	var current := active_rug_size()
	var size := clamp_rug_size(current+delta,tool)
	if size == current:
		return
	if source_key.w == RUG_LAYER:
		var key := source_key
		var item: Array = pieces[key].duplicate()
		if item.size() == 2:
			item.append(size)
		else:
			item[2] = size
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

func draw_wall_run(first: Vector3, last: Vector3, floor_finish := "Oak floor") -> void:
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
	var closed := a.x != b.x and a.y != b.y
	if a == b:
		stroke.append(target)
	elif closed or a.x == b.x:
		for z in range(low.y,high.y):
			stroke.append(Vector4i(0,low.x if closed else roundi(start.x),z,2))
			if closed:
				stroke.append(Vector4i(0,high.x,z,2))
	if closed or (a.y == b.y and a != b):
		for x in range(low.x,high.x):
			stroke.append(Vector4i(0,x,low.y if closed else roundi(start.z),3))
			if closed:
				stroke.append(Vector4i(0,x,high.y,3))
	if tool in FENCES:
		stroke = stroke.filter(func(edge): return not is_room_wall(edge) and pieces.get(edge,[""])[0] not in GATES)
	elif is_wall_finish(tool):
		stroke = stroke.filter(func(edge): return pieces.get(edge,[""])[0] not in OPENINGS + GATES)
	if stroke.is_empty():
		reset_preview()
		status = "Keep the existing boundary"
		return
	for edge in stroke:
		if not wall_fits(edge):
			reset_preview()
			status = wall_placement_hint(story_of(a))
			return
	target = stroke[0]
	clear(preview)
	if closed and is_wall_finish(tool):
		var story := story_of(a)
		for z in range(low.y,high.y):
			for x in range(low.x,high.x):
				var cell := Vector2i(x,z)
				if story > 0 and not roof_at(story-1).has(cell-STORY_OFFSET):
					reset_preview()
					status = "Keep the whole room within the roof"
					return
				var key := Vector4i(0,x,z,0)
				if floor_finish.is_empty() or pieces.has(key) or asphalt.has(cell):
					continue
				room_floor_preview[key] = [floor_finish,0]
				draw_piece(preview,key,room_floor_preview[key],true)
	for edge in stroke:
		draw_piece(preview,edge,[tool,0],true)
	status = "Preview · %d %s sections" % [stroke.size(),"fence" if tool in FENCES else "wall"]
	if not room_floor_preview.is_empty():
		status += " + " + floor_finish.to_lower()

func preview_fill(start: Vector4i, toward_face := Vector3.ZERO) -> void:
	stroke.clear()
	wall_paint_sides.clear()
	clear(preview)
	target = NONE
	if is_wall_finish(tool) and start.w in [4,5]:
		start.w -= 2
	var finish: String = pieces.get(start,["",0])[0]
	var border_fill := start.w == 0 and tool in OUTDOOR_SURFACES and road_border.has(Vector2i(start.y,start.z))
	if is_wall_layer(start):
		var valid_finish := finish in FENCES if tool in FENCES else is_paintable_wall(start)
		if not valid_finish:
			status = "Choose an existing fence to fill" if tool in FENCES else "Choose an existing wall to fill"
			return
	if finish in STREETS:
		status = "Choose grass or flooring to fill"
		return
	if border_fill:
		fill_road_border(Vector2i(start.y,start.z))
		if stroke.is_empty():
			status = "Choose an editable tile on the road border"
			return
	elif start.w == 0:
		stroke.append(start)
		var visited := {start:true}
		var yard := ""
		if tool in OUTDOOR_SURFACES:
			yard = building_owner_at.get(Vector2i(start.y,start.z),"")
		for key in stroke:
			var cell := Vector2i(key.y,key.z)
			if yard.is_empty() and finish.is_empty() and not story_bounds(story_of(cell)).grow(-1).has_point(cell):
				target = NONE
				stroke.clear()
				status = "Enclose the grass with fences before filling" if tool in OUTDOOR_SURFACES else "Enclose the grass with walls before filling"
				return
			for direction in [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]:
				var next: Vector2i = cell + direction
				var candidate := Vector4i(0,next.x,next.y,0)
				var edge := Vector4i(0,maxi(cell.x,next.x),maxi(cell.y,next.y),2 if cell.x != next.x else 3)
				if tool in OUTDOOR_SURFACES and yard != building_owner_at.get(next,""):
					continue
				if on_board(next) and ground_accepts(next) and (not pieces.has(edge) or (tool not in OUTDOOR_SURFACES and gate_is_open(pieces[edge]))) and not visited.has(candidate) and pieces.get(candidate,["",0])[0] == finish:
					visited[candidate] = true
					stroke.append(candidate)
	elif tool in FENCES:
		fill_wall_run(start,finish)
	else:
		fill_room_walls(start,toward_face)
		if not wall_paint_sides.is_empty() and allow_wall_paint.is_valid():
			if wall_paint_sides.has(start) and not allow_wall_paint.call(start,wall_paint_sides[start]):
				wall_paint_sides.clear()
			else:
				for key: Vector4i in wall_paint_sides.keys():
					if not allow_wall_paint.call(key,wall_paint_sides[key]):
						wall_paint_sides.erase(key)
			if wall_paint_sides.is_empty():
				stroke.clear()
				status = "Choose a wall face inside the selected structure"
				return
		stroke.assign(wall_paint_sides.keys())
	if stroke.is_empty():
		status = "Choose a wall on the room perimeter"
		return
	target = start if start in stroke else stroke[0]
	var painting := {}
	if tool in SOFT_PATHS:
		for key in stroke:
			painting[key] = tool
	for key in stroke:
		if wall_paint_sides.has(key):
			preview_wall_paint(key,wall_paint_sides[key])
		else:
			var item := [tool,0]
			draw_piece(preview,key,path_visual(key,item,painting) if not painting.is_empty() else item,true)
	var sections := "fence sections" if tool in FENCES else "wall faces"
	var label := "road border tiles" if border_fill else ("tiles" if start.w == 0 else sections)
	status = "Fill preview · %d %s" % [stroke.size(),label]

func fill_road_border(start: Vector2i) -> void:
	var queue: Array[Vector2i] = [start]
	var visited := {start:true}
	var item := [tool,turns]
	for cell in queue:
		var key := Vector4i(0,cell.x,cell.y,0)
		if not ground_accepts(cell) or (placement_scope_error.is_valid() and not placement_scope_error.call(key,item).is_empty()):
			continue
		stroke.append(key)
		for direction: Vector2i in STEPS:
			var next := cell+direction
			if road_border.has(next) and not visited.has(next) and not pieces.has(edge_key(cell,next)):
				visited[next] = true
				queue.append(next)

func fill_room_walls(start: Vector4i, toward_face: Vector3) -> void:
	var cell := Vector2i(start.y,start.z)
	var across := Vector2i.RIGHT if start.w == 2 else Vector2i.DOWN
	var side := toward_face.x if start.w == 2 else toward_face.z
	var first := cell-across if side < 0 else cell
	var second := cell if side < 0 else cell-across
	var bounds := story_bounds(story_of(cell)).grow(1)
	var visited := {}
	var room := wall_enclosure(first,bounds,pieces,visited)
	if is_zero_approx(side) and visited.has(bounds.position) and not visited.has(second):
		visited.clear()
		room = wall_enclosure(second,bounds,pieces,visited)
	if visited.has(bounds.position):
		if visited.has(first) and visited.has(second):
			var face := -1 if side < 0 else 1
			fill_wall_run(start,wall_finish(pieces[start],face),visited,face)
			for key in stroke:
				wall_paint_sides[key] = face
		else:
			fill_exterior_walls(second,visited)
		return
	for tile: Vector2i in room:
		for step: Vector2i in STEPS:
			var neighbor := tile+step
			var edge := edge_key(tile,neighbor)
			if not visited.has(neighbor) and is_paintable_wall(edge):
				wall_paint_sides[edge] = -step.x-step.y

func fill_exterior_walls(start: Vector2i, outside: Dictionary) -> void:
	var tiles: Array[Vector2i] = [start]
	var visited := {start:true}
	# Cross partitions inside the building and paint only where it meets the outdoors.
	for tile in tiles:
		for step: Vector2i in STEPS:
			var neighbor := tile+step
			if outside.has(neighbor):
				var edge := edge_key(tile,neighbor)
				if is_paintable_wall(edge):
					wall_paint_sides[edge] = step.x+step.y
			elif not visited.has(neighbor):
				visited[neighbor] = true
				tiles.append(neighbor)

func fill_wall_run(start: Vector4i, finish: String, outside := {}, face := 1) -> void:
	stroke.append(start)
	for key in stroke:
		var ends := wall_ends(key)
		for candidate: Vector4i in pieces:
			if not is_wall_layer(candidate) or candidate in stroke or wall_finish(pieces[candidate],face) != finish:
				continue
			if not outside.is_empty():
				var cell := Vector2i(candidate.y,candidate.z)
				var across := Vector2i.RIGHT if candidate.w == 2 else Vector2i.DOWN
				if not outside.has(cell) or not outside.has(cell-across):
					continue
			var other := wall_ends(candidate)
			if other[0] in ends or other[1] in ends:
				stroke.append(candidate)

func wall_ends(key: Vector4i) -> Array[Vector2i]:
	var start := Vector2i(key.y,key.z)
	return [start,start + (Vector2i.DOWN if key.w == 2 else Vector2i.RIGHT)]

static func is_custom_wall_paint(finish: Variant) -> bool:
	return finish is String and finish.length() == CUSTOM_WALL_PAINT_PREFIX.length()+6 \
		and finish.begins_with(CUSTOM_WALL_PAINT_PREFIX) and Color.html_is_valid(finish.right(6))

static func is_wall_finish(finish: Variant) -> bool:
	return finish in WALL_FINISHES or is_custom_wall_paint(finish)

static func wall_color(finish: String) -> String:
	return finish.right(6) if is_custom_wall_paint(finish) else WALL_COLORS.get(finish,"efd5ab")

static func wall_face_toward(key: Vector4i, direction: Vector3) -> int:
	var side := direction.x if key.w == 2 else direction.z
	return -1 if side < 0 else 1

func sample_finish(key: Vector4i, toward_face: Vector3) -> String:
	if key.w in [4,5]:
		key.w -= 2
	var item: Array = pieces.get(key,[""])
	if key.w == 0 and (item[0] in FLOOR_FINISHES or item[0] in OUTDOOR_SURFACES):
		return item[0]
	if key.w in [2,3]:
		var face := wall_face_toward(key,toward_face)
		if is_wall_finish(item[0]):
			return wall_finish(item,face)
		if item[0] in WINDOWS and window_has_finish(item):
			return item[2][0 if face > 0 else 1]
	return ""

func aim_wall_paint(key: Vector4i, toward_face: Vector3) -> void:
	reset_preview()
	if key.w in [4,5]:
		key.w -= 2
	if not is_paintable_wall(key):
		status = "Choose a wall or window to paint"
		return
	var face := wall_face_toward(key,toward_face)
	if allow_wall_paint.is_valid() and not allow_wall_paint.call(key,face):
		status = "Choose a wall face inside the selected structure"
		return
	target = key
	wall_paint_sides[key] = face
	preview_wall_paint(key,face)
	status = "Preview · " + tool

static func wall_finish(item: Array, face: int) -> String:
	if item[0] in WINDOWS:
		return item[2][0 if face > 0 else 1] if window_has_finish(item) else "Wall"
	# A split wall stores its negative-axis finish after the original finish and rotation.
	return item[2] if face < 0 and item.size() > 2 and item[2] is String else item[0]

static func window_has_finish(item: Array) -> bool:
	return item.size() > 2 and item[2] is Array and item[2].size() == 2 \
		and is_wall_finish(item[2][0]) and is_wall_finish(item[2][1])

func matching_window_wall(key: Vector4i) -> Array:
	var step := Vector4i(0,0,1,0) if key.w == 2 else Vector4i(0,1,0,0)
	for neighbor in [key-step,key+step]:
		if is_wall(neighbor):
			return pieces[neighbor]
	var window: Array = pieces[key]
	if window_has_finish(window):
		var finishes: Array = window[2]
		return [finishes[0],0] if finishes[0] == finishes[1] else [finishes[0],0,finishes[1]]
	return ["Wall",0]

func preview_wall_paint(key: Vector4i, face: int) -> void:
	var wall := Node3D.new()
	preview.add_child(wall)
	wall.transform = nodes[key].transform
	var item: Array = pieces[key]
	if item[0] == "Window" and not window_has_finish(item):
		# The original window has a recessed pane, so preview the finish on its sill.
		add_wall_face(wall,wall_surface(tool),face,0.0,.30,.052).transparency = .42
		return
	add_wall_face(wall,wall_surface(tool),face,0.0,.92,.048).transparency = .42
	if wall_has_upper(key):
		add_wall_face(wall,wall_surface(tool,true),face,.92,STORY_HEIGHT-.92,.048).transparency = .42

func painted_wall_item(wall: Array, face: int) -> Array:
	var positive := tool if face > 0 else wall_finish(wall,1)
	var negative := tool if face < 0 else wall_finish(wall,-1)
	if wall[0] in WINDOWS:
		return [wall[0],wall[1],[positive,negative]]
	return [positive,wall[1]] if positive == negative else [positive,wall[1],negative]

func preview_wall_resize(drag: Vector3) -> void:
	reset_preview()
	clear_deletion()
	set_outline(highlighted,outline)
	var kind := "fence" if tool in FENCES else "wall"
	status = "Drag along the %s from an open end" % kind
	var along_drag := drag.z if source_key.w == 2 else drag.x
	var across_drag := drag.x if source_key.w == 2 else drag.z
	if resize_room == null:
		resize_room = room_resize_context() if is_room_wall(source_key) else {}
	if is_room_wall(source_key) or not resize_room.is_empty():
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
	var story := story_of(first)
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
			var fixture := floor_key+Vector4i(0,0,0,1)
			var landscaping := is_clearable_landscaping(fixture,pieces)
			if not on_board(tile) or construction_occupant_at(tile) != NONE or rug_cells.has(tile) \
				or (pieces.has(fixture) and not landscaping) \
				or pieces.has(Vector4i(0,tile.x,tile.y,CEILING_LAYER)):
				status = "Move items out of the way before resizing the room"
				return
			if landscaping:
				changes[fixture] = null
			if growing:
				if not other.has(tile) or asphalt.has(tile):
					return
				if pieces.has(floor_key):
					var existing_floor := (shared or story > 0) and floor_at(pieces,tile)
					var entrance_path: bool = not shared and door and pieces[floor_key][0] in OUTDOOR_SURFACES
					if not (existing_floor or entrance_path):
						return
				if story > 0 and not roof_at(story-1).has(tile-STORY_OFFSET):
					status = "Keep the whole room within the roof"
					return
				if not inner_floor.is_empty():
					changes[floor_key] = inner_floor
			else:
				if not inside.has(tile) or (story == 0 and floor_at(pieces,tile+STORY_OFFSET)):
					return
				if story == 0 and pieces.has(floor_key):
					changes[floor_key] = ["Path",0] if door else null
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
							status = "An adjoining boundary has an opening or decoration in the way"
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
			var area: Dictionary = outdoor_areas.get(id,{})
			if tiles.keys().any(func(tile): return area.has(tile)):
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
			if changes[key][0] in DOORS + GATES:
				draw_placement_access(key,changes[key])
	status = "%s room by %d %s" % ["Expand" if growing else "Shrink",absi(distance),"tile" if absi(distance) == 1 else "tiles"]
	if shared:
		status = "Move shared wall by %d %s" % [distance,"tile" if distance == 1 else "tiles"]

func paint_area(first: Vector3, last: Vector3) -> void:
	aim(first)
	if target.x < 0:
		return
	var bounds := story_bounds(story_at(first.y))
	var end := cell_at(last).clamp(bounds.position,bounds.end-Vector2i.ONE)
	var planting := tool in Landscape.WILDFLOWERS
	var item := [tool,turns]
	var painting := {}
	clear(preview)
	for x in range(mini(target.y,end.x),maxi(target.y,end.x)+1):
		for z in range(mini(target.z,end.y),maxi(target.z,end.y)+1):
			var key := Vector4i(0,x,z,target.w)
			if planting:
				if pieces.get(key,[""])[0] not in [""] + Landscape.WILDFLOWERS or not placement_error(key,item).is_empty():
					continue
				painting[key] = tool
			elif not ground_accepts(Vector2i(x,z)):
				continue
			if tool in SOFT_PATHS:
				painting[key] = tool
			stroke.append(key)
	if planting and not painting.has(target):
		target = NONE
		stroke.clear()
		status = "Start on clear ground or wildflowers"
		return
	for key: Vector4i in stroke:
		var visual := item
		if planting:
			visual = item + [meadow_neighbors(Vector2i(key.y,key.z),painting)]
		elif tool in SOFT_PATHS:
			visual = path_visual(key,item,painting)
		draw_piece(preview,key,visual,true)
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
	return construction_occupant_at(cell) == NONE and (not pieces.has(key) or pieces[key][0] in STREETS) \
		and not outdoor_areas.values().any(func(area): return area.has(cell))

func construction_occupant_at(cell: Vector2i) -> Vector4i:
	var key: Vector4i = occupied_cells.get(cell,NONE)
	return NONE if is_clearable_landscaping(key,pieces) else key

static func is_clearable_landscaping(key: Vector4i, layout: Dictionary) -> bool:
	return key.w == 1 and layout.get(key,[""])[0] in Landscape.ITEMS \
		and not floor_at(layout,Vector2i(key.y,key.z))

static func clear_landscaping(layout: Dictionary, cell: Vector2i) -> bool:
	var key := Vector4i(0,cell.x,cell.y,1)
	return is_clearable_landscaping(key,layout) and layout.erase(key)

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
	road_preview_tiles.clear()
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
		road_preview_tiles[cell] = true
		draw_piece(preview,key,["Road",axis,bend],true)
		if bend != Vector2i.ZERO:
			var outside := cell-bend
			if WORLD.has_point(outside) and road_cell_clear(outside):
				draw_road_corner(preview,outside,bend,.082)
				road_preview_tiles[outside] = true
			else:
				road_preview_fits = false
		for direction in STEPS:
			if (axis == 0 and direction.x != 0) or (axis == 1 and direction.y != 0):
				continue
			var lane: Vector2i = cell+direction
			road_preview_tiles[lane] = true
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
	elif item[0] in [Facilities.LONG_CAFE_TABLE,LONG_SCOOTER_RAMP] or item[0] in Facilities.BEDS or (item[0] == Facilities.EXAM_TABLE and item.size() == 3):
		result.append(start+forward)
	elif item[0] == Facilities.SQUARE_CAFE_TABLE or (item[0] == "Kiln" and item.size() == 3):
		result.append_array([start+side,start+forward,start+side+forward])
	elif item[0] in Facilities.PLAY_EQUIPMENT:
		var size := FacilityArt.Playground.footprint(item[0])
		for x in size.x:
			for z in size.y:
				if x != 0 or z != 0:
					result.append(start+side*x+forward*z)
	elif wide_tv(item) or (item[0] in [Facilities.BARBECUE,Facilities.BREAD_DISPLAY] and item.size() == 3) or item[0] in Facilities.BENCHES + ["Pond","Two-player cabinet",Facilities.CROP_BED,Facilities.CAKE_DISPLAY,Facilities.SPA_TUB,Facilities.DOUBLE_STUDENT_DESK] + STANDS + Facilities.COUCHES:
		result.append(start+side)
		if item[0] in ["Pond",Facilities.CROP_BED,Facilities.SPA_TUB]:
			result.append_array([start+forward,start+forward+side])
	return result

static func supports_surface_item(support: String, item: String) -> bool:
	if item == Facilities.FERN or item in Facilities.LIGHTS + Toys.ITEMS:
		return support in Facilities.COUNTERS or Facilities.TABLETOP_HEIGHTS.has(Facilities.fixture_kind(support)) or (support in Facilities.BENCHES and item in Facilities.LIGHTS)
	return item in Facilities.COUNTERTOP_FIXTURES and support in Facilities.COUNTERS

static func surface_height(support: String) -> float:
	if support in Facilities.BENCHES:
		return .39
	return Facilities.TABLETOP_HEIGHTS.get(Facilities.fixture_kind(support),HomeArt.COUNTER_HEIGHT)

static func surface_offset(support: String, turn: int) -> Vector3:
	var lift := Vector3.UP*surface_height(support)
	if support in Facilities.BENCHES:
		lift += Vector3.RIGHT.rotated(Vector3.UP,turn*PI/2)*STEP/2
	elif support == Facilities.LONG_CAFE_TABLE:
		lift += Vector3.BACK.rotated(Vector3.UP,turn*PI/2)*STEP/2
	elif support == Facilities.SQUARE_CAFE_TABLE:
		lift += Vector3(1,0,1).rotated(Vector3.UP,turn*PI/2)*STEP/2
	return lift

func fits(key: Vector4i, item: Array, ignored_piece := source_key) -> bool:
	return fit_error(key,item,ignored_piece).is_empty()

func placement_error(key: Vector4i, item: Array) -> String:
	if item[0] in Christmas.DECOR:
		var unavailable := christmas_placement_error()
		if not unavailable.is_empty():
			return unavailable
	var reason := fit_error(key,item,source_key)
	if reason.is_empty() and placement_scope_error.is_valid():
		return placement_scope_error.call(key,item)
	return reason

func christmas_placement_error() -> String:
	if not christmas_unlocked:
		return "Open the Christmas parcel to unlock this decoration"
	return "" if christmas_season else "Christmas decorations can be placed in November and December"

static func valid_scooter_pose(pose: Variant) -> bool:
	return pose is Vector3 and pose.is_finite() and absf(pose.x) <= STEP/2.0 and absf(pose.z) <= STEP/2.0 and absf(pose.y) <= PI+.00001

func fit_error(key: Vector4i, item: Array, ignored_piece: Vector4i) -> String:
	var tile := Vector2i(key.y,key.z)
	if item[0] in SCOOTERS and (story_of(tile) != 0 or roof_at(0).has(tile)):
		return "Place the e-scooter outdoors at ground level"
	if key.w == CEILING_LAYER:
		if not enclosed_rooms.has(tile) or not floor_at(pieces,tile):
			return "Choose a floor tile in an enclosed room"
		return "This tile already has a ceiling light" if pieces.has(key) and key != ignored_piece else ""
	var entrance_sign := EntranceSigns.designs.has(item[0])
	var ground: String = pieces.get(Vector4i(0,tile.x,tile.y,0),[""])[0]
	if item[0] == Landscape.LILY_PADS:
		return "" if ground == "Water" else "Place lily pads on water"
	if item[0] in Landscape.NATURAL and (story_of(tile) > 0 or enclosed_rooms.has(tile)
			or (sidewalks.has(tile) and item[0] not in Landscape.PATH_EDGING)
			or (not ground.is_empty() and ground not in OUTDOOR_SURFACES)):
		return "Place this on outdoor ground"
	if key.w == 1 and entrance_sign and (story_of(tile) > 0 or floor_at(pieces,tile)):
		return "Place this sign outdoors beside the path"
	if item[0] == Signs.A_FRAME:
		if story_of(tile) > 0 or floor_at(pieces,tile) or enclosed_rooms.has(tile):
			return "Place the A-frame outdoors on the sidewalk or beside the café"
		for step: Vector2i in STEPS:
			if crossings.get(tile+step) == step.abs():
				return "Keep the pedestrian crossing clear"
	if item[0] == Facilities.DRINKING_FOUNTAIN and (story_of(tile) > 0 or enclosed_rooms.has(tile)):
		return "Place this fountain outdoors at ground level"
	if key.w == 1 and (entrance_sign or Signs.designs.has(item[0]) or item[0] == Signs.CUSTOM_GROUND) and (
			sidewalks.has(tile) or pieces.get(Vector4i(0,tile.x,tile.y,0),[""])[0] in OUTDOOR_PATHS + ["Water",Facilities.WARM_POOL]):
		return "Place this sign on dry ground beside the path"
	if item[0] in LIFTS and not floor_at(pieces,tile):
		return "Place the lift on a floor tile"
	if key.w == COUNTERTOP_LAYER or item[0] in Facilities.COUNTERTOP_FIXTURES + Toys.ITEMS:
		if key.w == COUNTERTOP_LAYER and supports_surface_item(pieces.get(key-COUNTERTOP_OFFSET,[""])[0],item[0]):
			return "This surface already has %s" % pieces[key][0] if pieces.has(key) and key != ignored_piece else ""
		if item[0] in Toys.ITEMS:
			return "Place this toy on a table or counter"
		return "Place this sink on a kitchen counter" if item[0] in Facilities.COUNTERTOP_SINKS else "Place this appliance on a kitchen bench"
	var footprint_cells := cells(key,item)
	if key.w == RUG_LAYER:
		var floor_error := rug_floor_error(footprint_cells,pieces)
		if not floor_error.is_empty():
			return floor_error
		for cell in footprint_cells:
			var rug: Vector4i = rug_cells.get(cell,ignored_piece)
			if rug != ignored_piece:
				return "This rug overlaps %s" % pieces[rug][0]
		return ""
	for cell in footprint_cells:
		if item[0] in RAMP_RISE and (story_of(cell) != 0 or roof_at(0).has(cell)):
			return "Place the scooter ramp outdoors at ground level"
		if item[0] in STANDS and (enclosed_rooms.has(cell) or outdoor_areas.values().any(func(area): return area.has(cell))):
			return "Place this stand outdoors, outside other venues"
		if not on_board(cell):
			return "Part of this item extends beyond the building grid"
		if story_of(cell) > 0 and not floor_at(pieces,cell):
			return "This item needs flooring beneath its whole footprint"
		if key.w == 1 and lift_at(pieces,cell) in LIFTS and Vector4i(0,cell.x,cell.y,1) != ignored_piece:
			return "This item would block a lift"
		if asphalt.has(cell):
			return "This item would overlap a road"
		if occupied_cells.has(cell) and occupied_cells[cell] != ignored_piece:
			return "This tile is occupied by %s" % pieces[occupied_cells[cell]][0]
		for step: Vector2i in STEPS:
			if cell+step in footprint_cells and pieces.has(edge_key(cell,cell+step)):
				return "This item would cross a wall, fence or opening"
	return ""

func rug_floor_fits(tiles: Array[Vector2i], layout: Dictionary) -> bool:
	return rug_floor_error(tiles,layout).is_empty()

func rug_floor_error(tiles: Array[Vector2i], layout: Dictionary) -> String:
	for cell in tiles:
		if not on_board(cell) or not floor_at(layout,cell):
			return "This rug needs flooring beneath its whole footprint"
		for step in [Vector2i.RIGHT,Vector2i.DOWN]:
			if cell+step in tiles and layout.has(edge_key(cell,cell+step)):
				return "This rug would cross a wall, fence or opening"
	return ""

func ground_accepts(cell: Vector2i) -> bool:
	if story_of(cell) > 0:
		return tool in FLOOR_FINISHES and roof_at(story_of(cell)-1).has(cell-STORY_OFFSET)
	if tool in OUTDOOR_SURFACES and (enclosed_rooms.has(cell) or EntranceSigns.designs.has(pieces.get(occupied_cells.get(cell,NONE),[""])[0])):
		return false
	return not asphalt.has(cell) and (tool not in ["Water",Facilities.WARM_POOL] or not occupied_cells.has(cell)
		or pieces.get(occupied_cells[cell],[""])[0] in ["Water",Facilities.WARM_POOL])

func wall_fits(key: Vector4i) -> bool:
	var cell := Vector2i(key.y,key.z)
	var previous := cell - (Vector2i.RIGHT if key.w == 2 else Vector2i.DOWN)
	var story := story_of(cell)
	if story > 0:
		var roof := roof_at(story-1)
		if not ((roof.has(cell-STORY_OFFSET) and floor_at(pieces,cell))
				or (roof.has(previous-STORY_OFFSET) and floor_at(pieces,previous))):
			return false
	return (not occupied_cells.has(cell) or occupied_cells[cell] != occupied_cells.get(previous)) \
		and (not rug_cells.has(cell) or rug_cells[cell] != rug_cells.get(previous))

func wall_placement_hint(story: int) -> String:
	if story > 0:
		return "Choose a clear wall edge on the roof"
	return "This fence needs clear space" if tool in FENCES else "This wall needs clear space"

static func valid_wall_decor(item: String, support: String) -> bool:
	return is_wall_finish(support) or (support in Cottage.DOORS and Signs.designs.has(item)) \
		or (item in Christmas.WALL_DECOR and (support in WINDOWS or (support in Cottage.DOORS and item == Christmas.LIGHTS)))

static func is_wall_decoration(item: String) -> bool:
	return item in WALL_DECOR or EntranceSigns.placards.has(item) or (Signs.designs.has(item) and not Signs.designs[item].outdoors)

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

func scooter_ramp_join(key: Vector4i, turn: int) -> Dictionary:
	var tile := Vector2i(key.y,key.z)
	var forward := front_step(turn)
	var side := Vector2i(forward.y,-forward.x)
	for step: Vector2i in [forward,-forward,side,-side]:
		var neighbor := tile+step
		var other := Vector4i(0,neighbor.x,neighbor.y,1)
		if other == source_key or pieces.get(other,[]) != [SCOOTER_RAMP,turn] or pieces.has(edge_key(tile,neighbor)) or roof_at(0).has(neighbor):
			continue
		var anchor := key if step == forward else other
		# Across the slope, use the first piece as the base of the longer ramp.
		var joined_turn := turn if step == forward or step == -forward else posmod(2-STEPS.find(-step),4)
		var item := [LONG_SCOOTER_RAMP,joined_turn]
		if not placement_scope_error.is_valid() or placement_scope_error.call(anchor,item).is_empty():
			return {"anchor":anchor,"neighbor":other,"item":item}
	return {}

func merge_scooter_ramps(layout: Dictionary, key: Vector4i) -> Vector4i:
	var join := scooter_ramp_join(key,layout[key][1])
	if join.is_empty():
		return NONE
	layout.erase(key)
	layout.erase(join.neighbor)
	layout[join.anchor] = join.item
	return join.anchor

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
		var reason := christmas_placement_error()
		if not reason.is_empty():
			if target.w == 1:
				block_footprint(reason)
			else:
				status = reason
			return ""
	if target.x < 0 or (tool in OPENINGS and not can_place_opening(target)):
		return ""
	if tool in FARM_EDGES and is_room_wall(target):
		return ""
	if is_wall_finish(tool) and pieces.get(target,[""])[0] in OPENINGS + GATES and not wall_paint_sides.has(target):
		return ""
	var next := pieces.duplicate()
	var merged := NONE
	if tool == "Road":
		if not road_preview_fits:
			return ""
		for key in stroke:
			if not next.has(key):
				next[key] = ["Road",maxi(0,road_drag_axis)]
		if next != pieces:
			for tile: Vector2i in road_preview_tiles:
				for x in range(-1,2):
					for z in range(-1,2):
						var verge := tile+Vector2i(x,z)
						if not building_owner_at.has(verge):
							clear_landscaping(next,verge)
	elif tool == "Crosswalk":
		var cell := Vector2i(target.y,target.z)
		if not road_axes.has(cell) or not crossing_fits(cell,road_axes[cell]):
			return ""
		next[target] = ["Crosswalk",next[target][1]]
	elif tool == Facilities.ROLLER_DOOR:
		var pair := roller_pair(target)
		for section in pair.size():
			next[pair[section]] = [tool,section]
	elif not wall_paint_sides.is_empty():
		for key: Vector4i in wall_paint_sides:
			next[key] = painted_wall_item(pieces[key],wall_paint_sides[key])
	else:
		var item := [tool,turns]
		if tool in OPENINGS:
			item = opening_item(target)
		elif moving:
			if not pieces.has(source_key):
				return ""
			item = pieces[source_key].duplicate()
			if tool in SCOOTERS:
				item.resize(2)
			item[1] = wall_decor_turn() if tool in Signs.WALL_CUSTOM or EntranceSigns.placards.has(tool) or tool in Cottage.LIGHTS else turns
			next.erase(source_key)
			if source_key.w == 1 and pieces.has(source_key+COUNTERTOP_OFFSET):
				next.erase(source_key+COUNTERTOP_OFFSET)
				next[target+COUNTERTOP_OFFSET] = moved_surface_item(turns)
			elif source_key.w == COUNTERTOP_LAYER and target.w == 1:
				item[1] = posmod(turns+pieces[source_key-COUNTERTOP_OFFSET][1],4)
		elif is_wall_decoration(tool):
			item[1] = wall_decor_turn()
		elif tool in PERSISTENT_PIECES:
			item.append(new_piece_id())
		elif tool == "Register":
			item.append(new_register_id())
		elif target.w == RUG_LAYER:
			item[1] = active_rug_turns()
			item.append(active_rug_size())
			if tool == Facilities.SHAG_RUG:
				item.append(shag_colour)
		if not moving and tool in Signs.CUSTOM and not custom_sign_copy.is_empty():
			item.append(custom_sign_copy.duplicate())
		if tool in WIDENABLE_FIXTURES and item.size() == 2:
			item.append("wide")
		if target.w in [1,RUG_LAYER,CEILING_LAYER,COUNTERTOP_LAYER]:
			var reason := placement_error(target,item)
			if not reason.is_empty():
				block_footprint(reason)
				return ""
		elif tool in MAKEUP_POSTERS and placement_scope_error.is_valid():
			var reason: String = placement_scope_error.call(target,item)
			if not reason.is_empty():
				status = reason
				return ""
		if target.w == COUNTERTOP_LAYER:
			item[1] = posmod(turns+pieces[target-COUNTERTOP_OFFSET][1],4)
		var previous: Array = pieces.get(target,[""])
		if tool in GATES and previous[0] in GATES and previous.size() > 2:
			item.append(previous[2])
		if not moving and EntranceSigns.placards.has(tool) and EntranceSigns.placards.has(previous[0]) and previous.size() == 3:
			item.append(previous[2])
		next[target] = item
		if tool in Facilities.TVS:
			merged = merge_tv(next,target)
		elif tool == SCOOTER_RAMP:
			merged = merge_scooter_ramps(next,target)
		for edge in stroke:
			next[edge] = [tool,turns]
		next.merge(room_floor_preview)
	if next != pieces:
		if not type.is_empty():
			return designate(type,anchor,next)
		var next_structures := structures
		if is_wall_finish(tool) and structures.values().any(func(site): return site.type == Facilities.HOME):
			if pieces.get(target,[""])[0] in [""]+WALKTHROUGH_DOORS or stroke.any(func(key): return pieces.get(key,[""])[0] in [""]+WALKTHROUGH_DOORS):
				next_structures = refit_homes(indoor_areas(pieces,structures),next)
		apply(next,false,next_structures)
		if target.w in [1,RUG_LAYER,CEILING_LAYER,COUNTERTOP_LAYER]:
			block_footprint(status)
		if merged != NONE and status == "Saved":
			status = "Joined into a long scooter ramp" if tool == SCOOTER_RAMP else "Combined into a larger TV"
	return ""

func active_custom_sign_design() -> Dictionary:
	if moving:
		var original: Array = pieces[source_key]
		return original[2] if original.size() > 2 else {}
	return custom_sign_copy

static func default_sign_text(piece: String) -> String:
	var design: String = EntranceSigns.placards.get(piece,piece)
	var venue: String = EntranceSigns.designs.get(design,Signs.designs.get(design,{})).get("venue","")
	return Signs.VENUES[venue][1].replace("\n"," ") if not venue.is_empty() else ""

static func valid_sign_text(caption: Variant) -> bool:
	return caption is String and not caption.is_empty() and caption == caption.strip_edges() \
		and caption.length() <= Signs.CAPTION_LIMIT and not caption.contains("\n") and not caption.contains("\r")

func save_sign_text(key: Vector4i, caption: String) -> bool:
	var previous: Array = pieces.get(key,[""])
	var default_text := default_sign_text(previous[0])
	caption = caption.strip_edges()
	if default_text.is_empty() or not save_ok or (not caption.is_empty() and not valid_sign_text(caption)):
		return false
	var item := previous.slice(0,2)
	if not caption.is_empty() and caption != default_text:
		item.append(caption)
	if previous == item:
		return true
	var next := pieces.duplicate()
	next[key] = item
	apply(next)
	return pieces.get(key) == item

func save_custom_sign(key: Vector4i, design: Dictionary) -> bool:
	var previous: Array = pieces.get(key,[""])
	if previous[0] not in Signs.CUSTOM or not save_ok:
		return false
	var item := [previous[0],previous[1],design]
	if previous == item:
		return true
	var next := pieces.duplicate()
	next[key] = item
	apply(next)
	return pieces.get(key) == item

func new_piece_id() -> String:
	return Crypto.new().generate_random_bytes(12).hex_encode()

func moved_surface_item(support_turn: int) -> Array:
	var item: Array = pieces[source_key+COUNTERTOP_OFFSET].duplicate()
	item[1] = posmod(item[1]+support_turn-pieces[source_key][1],4)
	return item

func new_register_id() -> int:
	return 2 + ((randi() & 0x3fffffff) << 32) + randi()

func is_wall(key: Vector4i) -> bool:
	return pieces.has(key) and is_wall_finish(pieces[key][0])

func is_paintable_wall(key: Vector4i) -> bool:
	return key.w in [2,3] and pieces.has(key) and (is_wall_finish(pieces[key][0]) or pieces[key][0] in WINDOWS)

func can_place_opening(key: Vector4i) -> bool:
	if tool == Facilities.ROLLER_DOOR:
		return not roller_pair(key).is_empty()
	var existing: String = pieces.get(key,[""])[0]
	if tool in PASSAGEWAYS:
		if key.w not in [2,3]:
			return false
		var cell := Vector2i(key.y,key.z)
		var across := Vector2i.RIGHT if key.w == 2 else Vector2i.DOWN
		var indoors := roof_at(story_of(cell))
		if not indoors.has(cell) or not indoors.has(cell-across):
			return false
	return is_wall(key) or (tool in WINDOWS and existing in WINDOWS) \
		or (tool in WALKTHROUGH_DOORS and existing in WALKTHROUGH_DOORS)

func is_room_wall(key: Vector4i) -> bool:
	return key.w in [2,3] and pieces.has(key) and (is_wall_finish(pieces[key][0]) or pieces[key][0] in OPENINGS)

func is_resizable_edge(key: Vector4i) -> bool:
	if is_room_wall(key):
		return not protected_structure_piece(key)
	return pieces.get(key,[""])[0] in FENCES

static func is_wall_layer(key: Vector4i) -> bool:
	return key.w in [2,3,4,5]

static func mark_loose_item(model: Node3D, hint: Callable) -> void:
	model.set_meta("loose_item_hint",hint)
	model.add_to_group("inspectable_loose_items")

func pick(camera: Camera3D, at: Vector2, story := -1, ignore_move_source := false, ignore_ceiling := false, props := {}, props_only := false) -> Vector4i:
	var origin := camera.project_ray_origin(at)
	var direction := camera.project_ray_normal(at)
	var best := INF
	var result := NONE
	var models := props if props_only else (nodes if props.is_empty() else nodes.merged(props))
	for key: Vector4i in models:
		var model: Node3D = models[key]
		if not model.is_visible_in_tree() or (ignore_move_source and is_move_source(key)) or (ignore_ceiling and key.w == CEILING_LAYER) \
			or (story >= 0 and story_of(Vector2i(key.y,key.z)) != story):
			continue
		var nested_prop: bool = pieces.get(key,[""])[0] in [Christmas.PRESENTS] + Toys.ITEMS
		var parts := model.find_children("*","MeshInstance3D",true,false) if props.has(key) or nested_prop else model.get_children()
		for part in parts:
			if not (part is MeshInstance3D or part is MultiMeshInstance3D) or ((nested_prop or props.has(key)) and not part.is_visible_in_tree()):
				continue
			var local: Transform3D = part.global_transform.affine_inverse()
			var hit = part.get_aabb().intersects_ray(local * origin, local.basis * direction)
			if hit != null:
				if key.w == RUG_LAYER and pieces[key][0] in Facilities.ROUND_RUGS + Facilities.OVAL_RUGS:
					var point_on_rug: Vector3 = part.transform * hit
					var radii := (Vector2(rug_size(pieces[key]))*STEP-Vector2(.06,.06))/2
					if (Vector2(point_on_rug.x,point_on_rug.z)/radii).length_squared() > 1.0:
						continue
				var distance := origin.distance_to(part.global_transform * Vector3(hit))
				if distance < best:
					best = distance
					result = key
	if result == NONE and story <= 0 and not props_only:
		var ground = Plane(Vector3.UP,.08).intersects_ray(origin,direction)
		if ground != null:
			var cell: Vector2i = cell_at(ground)
			if asphalt.has(cell):
				var road: Vector2i = asphalt[cell]
				return Vector4i(0,road.x,road.y,0)
	return result

func play_camera_wall_limit(from: Vector3, to: Vector3, floor_y: float, entrances_only := false) -> float:
	var a := Vector2(from.x,from.z)
	var b := Vector2(to.x,to.z)
	var limit := a.distance_to(b)
	if limit < .001:
		return limit
	var first := cell_at(Vector3(a.x,floor_y,a.y))
	var last := cell_at(Vector3(b.x,floor_y,b.y))
	var bounds := Rect2i(first,Vector2i.ONE).expand(last).grow(1)
	for x in range(bounds.position.x,bounds.end.x):
		for z in range(bounds.position.y,bounds.end.y):
			var cell := Vector2i(x,z)
			var at := center(cell)
			for layer in [2,3]:
				var key := Vector4i(0,x,z,layer)
				if not pieces.has(key):
					continue
				var across := Vector2i.RIGHT if layer == 2 else Vector2i.DOWN
				var roofed := roof_for_cell.has(cell)
				var other_roofed := roof_for_cell.has(cell-across)
				if not roofed and not other_roofed:
					continue
				if entrances_only and (roofed == other_roofed or pieces[key][0] not in WALKTHROUGH_DOORS):
					continue
				var edge := Vector2(at.x,at.z)-Vector2(across)*STEP*.5
				var half_wall := Vector2(across.y,across.x)*(STEP*.5+.04)
				var hit = Geometry2D.segment_intersects_segment(a,b,edge-half_wall,edge+half_wall)
				if hit != null:
					limit = minf(limit,maxf(.04,a.distance_to(hit)-.14))
	return limit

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
				elif part.name in [&"CottageDoorLeaf",&"FlowerPlanter"]:
					part.show()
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
			elif part.name in [&"CottageDoorLeaf",&"FlowerPlanter"]:
				part.hide()
		lowered_walls[key] = wall
	update_story_visibility()

func show_story(story: int) -> void:
	if visible_story == story:
		return
	visible_story = story
	update_story_visibility()

func update_story_visibility() -> void:
	for key: Vector4i in nodes:
		update_piece_visibility(key)
	for plate: Node3D in sushi_plates.get_children():
		update_sushi_plate_visibility(plate)

func update_sushi_plate_visibility(plate: Node3D) -> void:
	plate.visible = not plate.has_meta("claimed_by") and not roofs_visible and (visible_story < 0 or story_of(plate.get_meta("belt_loop")) <= visible_story)

func update_piece_visibility(key: Vector4i) -> void:
	var above := visible_story >= 0 and story_of(Vector2i(key.y,key.z)) > visible_story
	if above and play_roofs_visible and is_wall_layer(key) and exterior_side(key) != 0:
		above = false
	if roofs_visible and nodes[key].get_meta("under_roof",false):
		above = true
	var covered := key.w in [4,5] and lowered_walls.has(key-Vector4i(0,0,0,2))
	var previewed := target != NONE and is_move_source(key)
	nodes[key].visible = not ridden_scooter_keys.has(key) and not above and not covered and not previewed \
		and (pieces.get(key,[""])[0] not in Cottage.LIGHTS or exterior_side(key) != 0)

func is_move_source(key: Vector4i) -> bool:
	return moving and (key == source_key or (source_key.w == 1 and key == source_key+COUNTERTOP_OFFSET)) \
		and not is_resizable_edge(source_key)

func update_move_visibility() -> void:
	if nodes.has(source_key):
		update_piece_visibility(source_key)
	var attachment := source_key+COUNTERTOP_OFFSET
	if source_key.w == 1 and nodes.has(attachment):
		update_piece_visibility(attachment)

func show_bed_assignment_hint(key: Vector4i, available: bool) -> void:
	var bed: Node3D = nodes[key]
	var hint := bed.get_node_or_null("BedAssignmentHint") as Sprite3D
	if available and hint == null:
		hint = Sprite3D.new()
		hint.name = "BedAssignmentHint"
		hint.layers = POSTCARD_MARKER_MASK
		hint.texture = preload("res://assets/plot/sign-editor/capybara-stickers.png")
		hint.region_enabled = true
		hint.region_rect = Rect2(0,0,80,80)
		hint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		hint.pixel_size = .009
		var height := 1.68 if pieces[key][0] in Facilities.TALL_BEDS else .95
		hint.position = Vector3(0,height,STEP/2)
		bed.add_child(hint)

		var plus := Label3D.new()
		plus.text = "+"
		plus.layers = POSTCARD_MARKER_MASK
		plus.billboard = hint.billboard
		plus.pixel_size = hint.pixel_size
		plus.offset = Vector2(28,-21)
		plus.font_size = 40
		plus.outline_size = 9
		plus.modulate = Color("397047")
		plus.outline_modulate = Color("fff4df")
		plus.outline_render_priority = 1
		plus.render_priority = 2
		hint.add_child(plus)
	if hint != null:
		hint.visible = available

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
		warning.layers = POSTCARD_MARKER_MASK
		warning.text = "!"
		warning.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		warning.font_size = 48
		warning.pixel_size = .009
		warning.modulate = Color("a74139")
		warning.outline_modulate = Color("fff4df")
		warning.outline_size = 12
		warning.position = Vector3(at.x,top+.23,at.z)
		piece.add_child(warning)

func show_selected_access(key: Vector4i) -> void:
	clear(selected_access)
	var piece: Node3D = nodes.get(key)
	if piece == null or not piece.has_node("UnreachableWarning"):
		return
	var item: Array = pieces[key]
	draw_placement_access(key,item,selected_access)
	if selected_access.get_child_count() > 0:
		return
	# Fixtures without a fixed approach can be reached from any clear edge.
	var tiles := cells(key,item)
	var midpoint := Vector3.ZERO
	for tile: Vector2i in tiles:
		midpoint += center(tile)
	midpoint /= tiles.size()
	for side: Vector2i in STEPS:
		var direction := Vector3(side.x,0,side.y)
		var extent := 0.0
		for tile: Vector2i in tiles:
			extent = maxf(extent,(center(tile)-midpoint).dot(direction))
		draw_access_arrow(selected_access,midpoint+direction*extent,side,"Access",Color("ffe092"),1)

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
			if part is MeshInstance3D or part is MultiMeshInstance3D:
				part.material_overlay = material

func can_grab(key: Vector4i) -> bool:
	return pieces.has(key) and (key.w in [1,4,5,COUNTERTOP_LAYER,RUG_LAYER,CEILING_LAYER] or is_resizable_edge(key))

func grab(key: Vector4i, keep_tool := false) -> void:
	cancel()
	if can_grab(key):
		if keep_tool:
			tool_before_grab = [tool,turns]
		moving = true
		source_key = key
		tool = pieces[key][0]
		turns = pieces[key][1]
		if key.w == COUNTERTOP_LAYER:
			turns = posmod(turns-pieces[key-COUNTERTOP_OFFSET][1],4)
		highlight(key)
		status = "Drag to a clear square"
		if is_resizable_edge(key):
			status = "Drag a fence or wall to resize its boundary"

func clear_deletion() -> void:
	for key: Vector4i in deletion:
		set_outline(key,null)
	deletion.clear()

func mark_for_deletion(key: Vector4i) -> void:
	if protected_structure_piece(key) and (deletion_area.has_area() or pieces.get(key,[""])[0] not in OPENINGS):
		status = "Use Redraw shape to change the outside walls"
		return
	if pieces.has(key) and not deletion.has(key):
		deletion[key] = true
		set_outline(key,outline)
		if pieces[key][0] == Facilities.ROLLER_DOOR:
			var partner := key+roller_span(key)*(1 if pieces[key][1] == 0 else -1)
			if pieces.get(partner,[""])[0] == Facilities.ROLLER_DOOR:
				deletion[partner] = true
				set_outline(partner,outline)
		status = "%d selected for demolition" % deletion.size()

func preview_demolition(first: Vector3, last: Vector3, can_edit := Callable()) -> void:
	cancel()
	var start := cell_at(first)
	var end := cell_at(last)
	var upper_left := Vector2i(mini(start.x,end.x),mini(start.y,end.y))
	var lower_right := Vector2i(maxi(start.x,end.x),maxi(start.y,end.y))
	var area := Rect2i(upper_left,lower_right-upper_left+Vector2i.ONE).intersection(story_bounds(story_of(start)))
	if not area.has_area():
		return
	select_demolition(area,can_edit)
	var box := MeshInstance3D.new()
	box.mesh = footprint
	box.scale = Vector3(area.size.x,1,area.size.y) * (STEP / .79)
	box.position = center(area.position) + Vector3(area.size.x-1,0,area.size.y-1)*STEP/2 + Vector3.UP*.095
	box.set_instance_shader_parameter("tint",Color("fc846e"))
	preview.add_child(box)
	status = "%d × %d tiles · %d pieces selected" % [area.size.x,area.size.y,deletion.size()]

func select_demolition(area: Rect2i, can_edit: Callable) -> void:
	deletion_area = area
	for key: Vector4i in pieces:
		var selected_cells := cells(key,pieces[key])
		var cell := Vector2i(key.y,key.z)
		if is_wall_layer(key):
			selected_cells.append(cell - (Vector2i.RIGHT if key.w % 2 == 0 else Vector2i.DOWN))
		if selected_cells.any(area.has_point) and (not can_edit.is_valid() or can_edit.call(key,pieces[key])):
			mark_for_deletion(key)
	for cell: Vector2i in asphalt:
		if area.has_point(cell):
			var road: Vector2i = asphalt[cell]
			var key := Vector4i(0,road.x,road.y,0)
			if pieces.has(key) and (not can_edit.is_valid() or can_edit.call(key,pieces[key])):
				mark_for_deletion(key)

func protected_structure_piece(key: Vector4i) -> bool:
	if key.w not in [0,2,3] or not pieces.has(key):
		return false
	var tile := Vector2i(key.y,key.z)
	if key.w == 0 and not floor_at(pieces,tile) or key.w != 0 and not is_room_wall(key):
		return false
	var other := tile-(Vector2i.RIGHT if key.w == 2 else Vector2i.DOWN)
	var owner: String = building_owner_at.get(tile,"")
	if key.w == 0 and not owner.is_empty() and structures[owner].get("footprint",{}).has(tile):
		return true
	if key.w != 0 and owner != building_owner_at.get(other,""):
		return true
	# Older unassigned rooms also keep their enclosure until a building type is chosen.
	var roof := roof_at(story_of(tile))
	return roof.has(tile) if key.w == 0 else roof.has(tile) != roof.has(other)

func demolish(key: Vector4i) -> void:
	if pieces.has(key):
		cancel()
		mark_for_deletion(key)
		if not deletion.is_empty():
			demolish_stroke()

func demolish_stroke(can_edit := Callable()) -> void:
	var next := pieces.duplicate()
	for key: Vector4i in deletion:
		if not next.has(key) or (can_edit.is_valid() and not can_edit.call(key,next[key])):
			continue
		if protected_structure_piece(key):
			if not deletion_area.has_area() and next[key][0] in OPENINGS:
				next[key] = matching_window_wall(key)
		elif not deletion_area.has_area() and next[key][0] == "Crosswalk":
			next[key] = ["Road",next[key][1]]
		elif not deletion_area.has_area() and next[key][0] in WINDOWS:
			next[key] = matching_window_wall(key)
		else:
			next.erase(key)
	if next != pieces:
		apply(next)
	var message := status
	cancel()
	status = message

static func footprint_at(areas: Dictionary, cell: Vector2i):
	if areas.finished.has(cell):
		return areas.finished[cell]
	return areas.enclosed.get(cell,[])

func refit_homes(before: Dictionary, next: Dictionary) -> Dictionary:
	var result := structures.duplicate()
	var after := indoor_areas(next,structures)
	var furnishings := {}
	for key: Vector4i in next:
		if key.w in [1,COUNTERTOP_LAYER]:
			var cell := Vector2i(key.y,key.z)
			furnishings[cell] = furnishings.get(cell,0)+1
	for id: String in structures:
		var site: Dictionary = structures[id]
		if site.type != Facilities.HOME or site.has("footprint"):
			continue
		var anchor: Vector2i = site.cell
		var previous = footprint_at(before,anchor)
		if previous.is_empty():
			continue
		var checked := {}
		var best := anchor
		var best_count := -1
		for cell: Vector2i in previous:
			if checked.has(cell):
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
	return result

func boundary_kind(layout: Dictionary, key: Vector4i) -> int:
	if key.w not in [2,3] or not layout.has(key):
		return 0
	return 1 if layout[key][0] in FARM_EDGES else 2

func apply(next: Dictionary, undoing := false, next_structures = null, room_tiles := {}, decor_moves := {}, relink_id := "", removed_seasonal := {}) -> void:
	if next_structures == null:
		next_structures = structures
	if not undoing:
		if not outdoor_areas.is_empty() and next.keys().any(func(key): return boundary_kind(next,key) == 2 and boundary_kind(pieces,key) != 2):
			var indoors := roof_footprint(next,0)
			if outdoor_areas.values().any(func(area): return area.keys().any(func(tile): return indoors.has(tile))):
				status = "Leave the outdoor venue clear of enclosed walls"
				return
		var changed_roofs := {}
		for key: Vector4i in pieces:
			var tile := Vector2i(key.y,key.z)
			if key.w in [2,3] and pieces[key][0] not in FARM_EDGES and (not next.has(key) or next[key][0] in FARM_EDGES):
				changed_roofs[story_of(tile)] = null
			if key.w != 0 or pieces[key][0] not in FLOOR_FINISHES or floor_at(next,tile):
				continue
			var above := tile+STORY_OFFSET
			if floor_at(next,above):
				status = "Remove the flooring on the story above first"
				return
		if not changed_roofs.is_empty():
			for key: Vector4i in next:
				var tile := Vector2i(key.y,key.z)-STORY_OFFSET
				var story := story_of(tile)
				if key.w != 0 or next[key][0] not in FLOOR_FINISHES or not changed_roofs.has(story) or not roof_at(story).has(tile):
					continue
				if changed_roofs[story] == null:
					changed_roofs[story] = roof_footprint(next,story)
				if not changed_roofs[story].has(tile):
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
			if removed_seasonal.has(key) or (pieces.get(key) == christmas_placements[key] and key not in next):
				seasonal.erase(key)
	for key: Vector4i in next:
		if not undoing and key.w == 1:
			var ground := key-Vector4i(0,0,0,1)
			var surface: String = next.get(ground,[""])[0]
			var kind: String = next[key][0]
			if (kind == Landscape.LILY_PADS and surface != "Water") or (
					not surface.is_empty() and surface not in OUTDOOR_SURFACES
					and kind != Landscape.LILY_PADS and (kind in Landscape.NATURAL
						or (next[ground] != pieces.get(ground) and next[key] == pieces.get(key)
							and is_clearable_landscaping(key,pieces)))):
				base.erase(key)
				continue
		if next[key][0] in [Landscape.ORANGE_TREE] + TRACKED_AMENITIES and next[key].size() == 2:
			base[key] = next[key] + [new_piece_id()]
		if (next[key][0] in LIFTS or key.w == CEILING_LAYER) and not floor_at(next,Vector2i(key.y,key.z)):
			base.erase(key)
		if key.w == COUNTERTOP_LAYER and not supports_surface_item(next.get(key-COUNTERTOP_OFFSET,[""])[0],next[key][0]):
			base.erase(key)
		if key.w == RUG_LAYER and not rug_floor_fits(cells(key,next[key]),next):
			base.erase(key)
		if next[key][0] in SOLID_WALL_DECOR + Cottage.LIGHTS or (key.w in [4,5] and (Signs.designs.has(next[key][0]) or EntranceSigns.placards.has(next[key][0]))):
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
	if allow_layout_edit.is_valid() and not allow_layout_edit.call(base,seasonal,next_structures,room_tiles,undoing):
		status = "Edit inside the selected structure"
		return
	if not undoing:
		next_structures = adopt_building_shapes(base,next_structures,venue_boundaries)
		for site: Dictionary in next_structures.values():
			if site.type in Facilities.OUTDOOR_VENUES:
				continue
			var shape: Dictionary = site.get("footprint",{})
			if shape.keys().any(func(tile): return not floor_at(base,tile)) or venue_outline(shape).keys().any(
					func(edge): return boundary_kind(base,edge) != 2):
				status = "Use Redraw shape to change the outside walls"
				return
	var next_off := unpowered_fixtures.duplicate()
	for key in unpowered_fixtures:
		var old_style: String = pieces[key][0]
		var new_style: String = base.get(key,[""])[0]
		if new_style != old_style and new_style not in style_family(old_style):
			next_off.erase(key)
	if moving and unpowered_fixtures.has(source_key) and not base.has(source_key) \
			and base.get(target,[""])[0] in EXTERIOR_LIGHTS:
		next_off[target] = true
	var boundaries: Dictionary = history.back().get("venue_boundaries",{}) if undoing else venue_boundaries
	boundaries = capture_venue_boundaries(base,next_structures,boundaries,{} if undoing else room_tiles,relink_id)
	if not save_layout(base,seasonal,next_structures,next_off,boundaries):
		status = "Could not save this edit"
		return
	if undoing:
		history.pop_back()
	else:
		history.append({"pieces":pieces,"structures":structures,"christmas":christmas_placements,"room_tiles":room_tiles,
			"venue_boundaries":venue_boundaries})
	venue_boundaries = boundaries
	pieces = base
	christmas_placements = seasonal
	structures = next_structures
	unpowered_fixtures = next_off
	cancel()
	redraw()
	status = "Edit undone" if undoing else "Saved"
	layout_changed.emit()

func save_layout(base: Dictionary, seasonal: Dictionary, sites: Dictionary, switched_off: Dictionary, boundaries: Dictionary = {}) -> bool:
	if path.is_empty():
		return true
	var cfg := ConfigFile.new()
	cfg.set_value("world","pieces",base)
	cfg.set_value("world","building_shapes",true)
	cfg.set_value("world","slime_furnishings",true)
	cfg.set_value("world","gym_instructor_mats",true)
	cfg.set_value("world","christmas",seasonal)
	cfg.set_value("world","structures",sites)
	cfg.set_value("world","venue_boundaries",boundaries)
	cfg.set_value("lighting","unpowered_fixtures",switched_off.keys())
	return save_ok and cfg.save(path+".tmp") == OK and DirAccess.rename_absolute(path+".tmp",path) == OK

func undo() -> void:
	if shared_undo.is_valid():
		shared_undo.call()
		return
	if not history.is_empty():
		apply(history.back().pieces,true,history.back().structures,history.back().room_tiles)

func load_venue_boundaries(saved: Variant) -> void:
	if not saved is Dictionary:
		return
	for id: String in structures:
		var record = saved.get(id)
		if not record is Dictionary or not record.get("tiles") is Dictionary or not record.get("edges") is Dictionary:
			continue
		var tiles: Dictionary = record.tiles
		if not tiles.has(structures[id].cell) or not tiles.keys().all(func(tile): return tile is Vector2i and on_board(tile)):
			continue
		var edges := {}
		var outline := venue_outline(tiles)
		for edge in record.edges:
			var item = record.edges[edge]
			if outline.has(edge) and item is Array and item.size() in [2,3] and item[1] is int and item[0] is String \
					and (item[0] in WALLS or is_wall_finish(item[0]) or (structures[id].type in Facilities.OUTDOOR_VENUES \
					and item[0] in FARM_EDGES and (item.size() == 2 or (item[0] in GATES and item[2] is bool)))):
				edges[edge] = item
		if not edges.is_empty():
			venue_boundaries[id] = {"tiles":tiles,"edges":edges}

static func venue_outline(tiles: Dictionary) -> Dictionary:
	var edges := {}
	for tile: Vector2i in tiles:
		for step: Vector2i in STEPS:
			var neighbor := tile+step
			if not tiles.has(neighbor):
				edges[edge_key(tile,neighbor)] = true
	return edges

func adopt_building_shapes(layout: Dictionary, sites: Dictionary, remembered := {}) -> Dictionary:
	var result := sites
	var areas := {}
	for id: String in sites:
		var site: Dictionary = sites[id]
		if site.type in Facilities.OUTDOOR_VENUES or site.has("footprint"):
			continue
		if areas.is_empty():
			areas = indoor_areas(layout,sites)
		var shape: Dictionary = remembered.get(id,{}).get("tiles",{})
		if shape.is_empty():
			shape = areas.finished.get(site.cell,{})
		if shape.is_empty() or not shape.has(site.cell) or sites.keys().any(func(other): return other != id and shape.has(sites[other].cell)):
			continue
		if shape.keys().all(func(tile): return floor_at(layout,tile)) and venue_outline(shape).keys().all(
				func(edge): return boundary_kind(layout,edge) == 2):
			if is_same(result,sites):
				result = sites.duplicate()
			result[id] = site.merged({"footprint":shape.duplicate()})
	return result

func adopt_legacy_bedrooms() -> void:
	var areas := indoor_areas(pieces,structures)
	var bedrooms := {}
	var registers := {}
	for key: Vector4i in pieces:
		if key.w != 1:
			continue
		var tile := Vector2i(key.y,key.z)
		if pieces[key][0] in Facilities.BEDS:
			bedrooms[tile] = true
		elif pieces[key][0] == "Register":
			registers[tile] = true
	for tiles: Dictionary in areas.rooms:
		if not bedrooms.keys().any(func(tile): return tiles.has(tile)) or registers.keys().any(func(tile): return tiles.has(tile)):
			continue
		if structures.values().any(func(site): return tiles.has(site.cell)) or venue_boundaries.values().any(
				func(record): return record.tiles.keys().any(func(tile): return tiles.has(tile))):
			continue
		var anchor: Vector2i = tiles.keys().min()
		var id := "legacy-home:%d:%d" % [anchor.x,anchor.y]
		while structures.has(id):
			id += "_"
		structures[id] = {"type":Facilities.HOME,"cell":anchor,"footprint":tiles.duplicate()}

func building_shape(id: String, story: int) -> Dictionary:
	var tiles := {}
	for tile: Vector2i in structures.get(id,{}).get("footprint",{}):
		if story_of(tile) == story:
			tiles[tile] = true
	return tiles

static func shape_geometry_error(tiles: Dictionary, story: int) -> String:
	if tiles.is_empty():
		return "Drag on the grid to draw your building"
	var board := story_bounds(story)
	if story < 0 or story >= MAX_STORIES or not tiles.keys().all(func(tile): return tile is Vector2i and board.has_point(tile)):
		return "Keep the shape on the building grid"
	var first: Vector2i = tiles.keys()[0]
	var bounds := Rect2i(first,Vector2i.ONE)
	var seen := {first:true}
	var queue: Array[Vector2i] = [first]
	for tile in queue:
		bounds = bounds.merge(Rect2i(tile,Vector2i.ONE))
		for step: Vector2i in STEPS:
			var next := tile+step
			if tiles.has(next) and not seen.has(next):
				seen[next] = true
				queue.append(next)
	if seen.size() != tiles.size():
		return "Join each part of the building along a whole tile edge"
	# A flood from the padded outside must reach every empty square.
	bounds = bounds.grow(1)
	queue.assign([bounds.position])
	seen[bounds.position] = true
	for tile in queue:
		for step: Vector2i in STEPS:
			var next := tile+step
			if bounds.has_point(next) and not seen.has(next):
				seen[next] = true
				queue.append(next)
	if seen.size() != bounds.get_area():
		return "Fill the hole, or open it out to the garden"
	return ""

func adjoining_building_edge(edge: Vector4i, old: Dictionary, old_outline: Dictionary) -> bool:
	if not old_outline.has(edge):
		return false
	var tile := Vector2i(edge.y,edge.z)
	var other := tile-(Vector2i.RIGHT if edge.w == 2 else Vector2i.DOWN)
	var outside := other if old.has(tile) else tile
	return building_owner_at.has(outside) or roof_at(story_of(outside)).has(outside)

func shape_doorways(tiles: Dictionary, outline: Dictionary, old := {}, removed := {}) -> Dictionary:
	var doorways := {}
	for edge: Vector4i in outline:
		var positive := Vector2i(edge.y,edge.z)
		var negative := positive-(Vector2i.RIGHT if edge.w == 2 else Vector2i.DOWN)
		var outside := negative if tiles.has(positive) else positive
		var inside := positive if tiles.has(positive) else negative
		if pieces.get(edge,[""])[0] in Cottage.DOORS:
			doorways[edge] = outside
			continue
		var surface: String = pieces.get(Vector4i(0,outside.x,outside.y,0),[""])[0]
		var blocked := [inside,outside].any(func(tile):
			var occupant := construction_occupant_at(tile)
			return occupant != NONE and not removed.has(occupant))
		if not on_board(outside) or blocked or asphalt.has(outside) \
				or surface in ["Water",Facilities.WARM_POOL] or (building_owner_at.has(outside) and not old.has(outside)) \
				or pieces.get(edge,[""])[0] in WINDOWS + FARM_EDGES or (roof_at(story_of(outside)).has(outside) and not old.has(outside)):
			continue
		var decor := edge+Vector4i(0,0,0,2)
		if (pieces.has(decor) or christmas_placements.has(decor)) and not removed.has(decor):
			continue
		doorways[edge] = outside
	return doorways

func shape_door(tiles: Dictionary, outline: Dictionary, old: Dictionary, removed: Dictionary) -> Vector4i:
	var best := NONE
	var score := -100
	var doorways := shape_doorways(tiles,outline,old,removed)
	for edge: Vector4i in doorways:
		if pieces.get(edge,[""])[0] in Cottage.DOORS:
			return edge
		var outside: Vector2i = doorways[edge]
		var value := 10 if sidewalks.has(outside) or pieces.get(Vector4i(0,outside.x,outside.y,0),[""])[0] in OUTDOOR_PATHS else 0
		if edge.w == 3 and outside == Vector2i(edge.y,edge.z):
			value += 1
		if value > score:
			best = edge
			score = value
	return best

func shape_error(id: String, tiles: Dictionary, story: int) -> String:
	return shape_changes(id,tiles,story).error

func shape_changes(id: String, tiles: Dictionary, story: int, type := "") -> Dictionary:
	var changes := {"removed":{},"hidden_seasonal":{},"walls":{},"scope":{},"door":NONE}
	if type.is_empty():
		type = structures.get(id,{}).get("type","")
	changes.error = outdoor_shape_error(id,tiles,type) if type in Facilities.OUTDOOR_VENUES else plan_shape(id,tiles,story,changes,type)
	changes.removal_count = changes.removed.size()+changes.hidden_seasonal.size()
	return changes

static func shape_footprint_error(tiles: Dictionary, story: int, type: String) -> String:
	var error := shape_geometry_error(tiles,story)
	if not error.is_empty():
		return error
	var minimum := shape_minimum(type,story)
	if minimum == Vector2i.ZERO:
		return ""
	for anchor: Vector2i in tiles:
		if tiles.has(anchor+minimum-Vector2i.ONE) and rectangle_tiles(Rect2i(anchor,minimum)).keys().all(func(tile): return tiles.has(tile)):
			return ""
	return "Keep a full %d × %d rectangle inside the shape" % [minimum.x,minimum.y]

static func shape_minimum(type: String, story: int) -> Vector2i:
	if story == 0 and type in Facilities.SPORTS:
		return Facilities.SPORTS[type]
	if story == 0 and type in [Facilities.RECYCLING,Facilities.BUS_DEPOT]:
		return template_size(type,story)
	return Vector2i.ZERO

func plan_shape(id: String, tiles: Dictionary, story: int, changes: Dictionary, type: String) -> String:
	var error := shape_footprint_error(tiles,story,type)
	if not error.is_empty():
		return error
	if not id.is_empty() and (not structures.has(id) or structures[id].type in Facilities.OUTDOOR_VENUES):
		return "Choose an indoor building to redraw"
	var old := building_shape(id,story)
	var remembered: Dictionary = venue_boundaries.get(id,{}).get("tiles",{})
	var legacy: bool = not id.is_empty() and old.is_empty() and story_of(structures[id].cell) == story
	if legacy and not tiles.has(structures[id].cell):
		return "Keep the original building tile inside the shape"
	var existing := roof_at(story)
	if legacy and existing.has(structures[id].cell) and remembered.is_empty():
		remembered = {}
		wall_enclosure(structures[id].cell,story_bounds(story),pieces,remembered)
	var below := roof_at(story-1) if story > 0 else {}
	var supporting_sites := {}
	if story > 0 and structures.has(id) and structures[id].has("footprint"):
		supporting_sites[id] = true
		# An independently designated upper floor may already stand on another venue.
		for tile: Vector2i in old:
			var owner: String = building_owner_at.get(tile-STORY_OFFSET,"")
			if not owner.is_empty():
				supporting_sites[owner] = true
	for tile: Vector2i in tiles:
		if old.has(tile):
			continue
		if story > 0 and not below.has(tile-STORY_OFFSET):
			return "Keep this story on the roof below"
		if not supporting_sites.is_empty() and not supporting_sites.has(building_owner_at.get(tile-STORY_OFFSET,"")):
			return "Keep this story on your building’s roof"
		if building_owner_at.has(tile) and building_owner_at[tile] != id:
			return "Leave room for the building or yard next door"
		if asphalt.has(tile):
			return "Choose clear land away from roads"
		var surface := Vector4i(0,tile.x,tile.y,0)
		if old.is_empty() and pieces.has(surface) and not floor_at(pieces,tile):
			return "Keep paths and outdoor surfaces outside your shape"
		var own_old_room: bool = remembered.has(tile) or (legacy and (structures[id].cell == tile or floor_at(pieces,tile) and not existing.has(tile)))
		if existing.has(tile) and not own_old_room:
			return "Leave room for the building next door"
		var fixture := Vector4i(0,tile.x,tile.y,1)
		if old.is_empty() and not own_old_room and (construction_occupant_at(tile) != NONE or rug_cells.has(tile) or (pieces.has(fixture) and not is_clearable_landscaping(fixture,pieces))
				or pieces.has(Vector4i(0,tile.x,tile.y,CEILING_LAYER)) or christmas_placements.has(Vector4i(0,tile.x,tile.y,1))):
			return "Move the item or draw around it"
	for tile: Vector2i in old:
		if tiles.has(tile):
			continue
		if floor_at(pieces,tile+STORY_OFFSET):
			return "Keep the tiles that hold up the story above"
	var outline := venue_outline(tiles)
	for edge: Vector4i in outline:
		if pieces.get(edge,[""])[0] in FARM_EDGES and (pieces[edge][0] not in FENCES or not outdoor_areas.values().any(
				func(area): return area.has(Vector2i(edge.y,edge.z)) != area.has(Vector2i(edge.y,edge.z) -
					(Vector2i.RIGHT if edge.w == 2 else Vector2i.DOWN)))):
			return "Leave the fence or gate outside your shape"
		var positive := Vector2i(edge.y,edge.z)
		var negative := positive-(Vector2i.RIGHT if edge.w == 2 else Vector2i.DOWN)
		if old.is_empty() and ((occupied_cells.has(positive) and occupied_cells.get(negative) == occupied_cells[positive]) \
				or (rug_cells.has(positive) and rug_cells.get(negative) == rug_cells[positive])):
			return "Move the item away from the new wall"
	var old_outline := venue_outline(old)
	for edge: Vector4i in pieces:
		if edge.w not in [2,3] or outline.has(edge) or adjoining_building_edge(edge,old,old_outline):
			continue
		var tile := Vector2i(edge.y,edge.z)
		var other := tile-(Vector2i.RIGHT if edge.w == 2 else Vector2i.DOWN)
		if not old.has(tile) and not old.has(other):
			if tiles.has(tile) and tiles.has(other) and not (remembered.has(tile) or remembered.has(other) or (legacy and is_room_wall(edge))):
				return "Draw around the existing wall or fence"
			continue
		if old_outline.has(edge) or not (tiles.has(tile) and tiles.has(other)):
			changes.walls[edge] = true
			if pieces[edge][0] in OPENINGS:
				changes.removed[edge] = true
	if not old.is_empty():
		var occupied_scope := old.merged(tiles)
		var changed_tiles := {}
		for tile: Vector2i in occupied_scope:
			if old.has(tile) != tiles.has(tile):
				changed_tiles[tile] = true
		for key: Vector4i in pieces:
			if story_of(Vector2i(key.y,key.z)) != story:
				continue
			if not is_clearable_landscaping(key,pieces) and shape_removes_item(key,pieces[key],changed_tiles,changes.walls):
				changes.removed[key] = true
		for key: Vector4i in changes.removed.keys():
			if key.w == 1 and pieces.has(key+COUNTERTOP_OFFSET):
				changes.removed[key+COUNTERTOP_OFFSET] = true
		for key: Vector4i in christmas_placements:
			var item: Array = christmas_placements[key]
			if pieces.get(key) != item and shape_removes_item(key,item,changed_tiles,changes.walls):
				changes.hidden_seasonal[key] = true
		for removal in [[pieces,changes.removed],[christmas_placements,changes.hidden_seasonal]]:
			for key: Vector4i in removal[1]:
				for tile: Vector2i in cells(key,removal[0][key]):
					if not occupied_scope.has(tile) and (building_owner_at.has(tile) or existing.has(tile)):
						return "Leave the items in the building or yard next door"
					changes.scope[tile] = true
	if story == 0:
		changes.door = shape_door(tiles,outline,old,changes.removed.merged(changes.hidden_seasonal))
		if changes.door == NONE:
			return "Leave one clear tile inside and outside the front door"
	return ""

func shape_removes_item(key: Vector4i, item: Array, changed_tiles: Dictionary, removed_walls: Dictionary) -> bool:
	match key.w:
		0:
			return not floor_at(pieces,Vector2i(key.y,key.z)) and changed_tiles.has(Vector2i(key.y,key.z))
		1,RUG_LAYER,CEILING_LAYER:
			return cells(key,item).any(func(tile): return changed_tiles.has(tile))
		4,5:
			return removed_walls.has(key-Vector4i(0,0,0,2))
	return false

func commit_building_shape(type: String, id: String, tiles: Dictionary, story: int, place_door := true, confirmed_removals := 0) -> String:
	var existing_blank: bool = type == BLANK_ROOM and structures.get(id,{}).get("type") == BLANK_ROOM
	if (type not in Facilities.TYPES and not existing_blank) or type in Facilities.OUTDOOR_VENUES:
		status = "Choose an indoor building"
		return ""
	var changes := shape_changes(id,tiles,story,type)
	if not changes.error.is_empty():
		status = changes.error
		return ""
	if confirmed_removals != changes.removal_count:
		status = "Check how many items will be removed before saving"
		return ""
	var old := building_shape(id,story)
	if old == tiles:
		status = "Saved"
		return id
	var finishes: Array = Facilities.TYPES.get(type,{}).get("finish",["Oak floor","Wall"])
	var next := pieces.duplicate()
	var outline := venue_outline(tiles)
	for edge: Vector4i in changes.walls:
		next.erase(edge)
	for key: Vector4i in changes.removed:
		next.erase(key)
	for tile: Vector2i in old:
		if not tiles.has(tile):
			next.erase(Vector4i(0,tile.x,tile.y,0))
	for tile: Vector2i in tiles:
		if not old.has(tile):
			clear_landscaping(next,tile)
		if not floor_at(next,tile):
			next[Vector4i(0,tile.x,tile.y,0)] = [finishes[0],0]
	for edge: Vector4i in outline:
		if not next.has(edge) or next[edge][0] in FENCES:
			next[edge] = [finishes[1],0]
	if story == 0 and place_door:
		var door: Vector4i = changes.door
		next[door] = pieces[door] if pieces.get(door,[""])[0] in Cottage.DOORS else ["Door",0]
	var scopes := tiles.duplicate()
	scopes.merge(old)
	scopes.merge(changes.scope)
	var sites := structures.duplicate()
	var site: Dictionary = sites.get(id,{"type":type,"cell":tiles.keys()[0]}).duplicate()
	var footprint_tiles: Dictionary = site.get("footprint",{}).duplicate()
	for tile: Vector2i in old:
		footprint_tiles.erase(tile)
	footprint_tiles.merge(tiles)
	site.footprint = footprint_tiles
	if not footprint_tiles.has(site.cell):
		site.cell = tiles.keys()[0]
	if id.is_empty():
		id = new_piece_id()
	sites[id] = site
	apply(next,false,sites,scopes,{},"",changes.hidden_seasonal)
	return id if status == "Saved" else ""

func outdoor_shape_error(id: String, tiles: Dictionary, type := "") -> String:
	if type.is_empty():
		type = structures.get(id,{}).get("type","")
	var error := shape_footprint_error(tiles,0,type)
	if not error.is_empty():
		return error
	var old := building_shape(id,0)
	var roof := roof_at(0)
	for tile: Vector2i in tiles:
		if building_owner_at.get(tile,id) != id:
			return "Leave room for the venue next door"
		if asphalt.has(tile) or roof.has(tile) or floor_at(pieces,tile):
			return "Keep the shape clear of buildings and roads"
		if occupied_cells.has(tile):
			var key: Vector4i = occupied_cells[tile]
			if not cells(key,pieces[key]).all(func(cell): return tiles.has(cell)):
				return "Keep the whole item inside the shape"
	for tile: Vector2i in old:
		if not tiles.has(tile) and occupied_cells.has(tile):
			return "Move the item before trimming its tile"
	if type == Facilities.BUS_DEPOT and bus_bay(tiles).is_empty():
		return "Leave a clear parking bay behind the sidewalk beside a straight road"
	return ""

func commit_outdoor_shape(type: String, id: String, tiles: Dictionary) -> String:
	if type not in Facilities.OUTDOOR_VENUES or (not id.is_empty() and structures.get(id,{}).get("type") != type):
		status = "Choose an outdoor venue"
		return ""
	status = outdoor_shape_error(id,tiles,type)
	if not status.is_empty():
		return ""
	var scopes := building_shape(id,0).merged(tiles)
	var sites := structures.duplicate()
	var site: Dictionary = sites.get(id,{"type":type,"cell":tiles.keys()[0]}).duplicate()
	site.footprint = tiles.duplicate()
	if not tiles.has(site.cell):
		site.cell = tiles.keys()[0]
	if id.is_empty():
		id = new_piece_id()
	sites[id] = site
	apply(pieces,false,sites,scopes)
	return id if status == "Saved" else ""

static func rectangle_tiles(bounds: Rect2i) -> Dictionary:
	var tiles := {}
	for x in range(bounds.position.x,bounds.end.x):
		for z in range(bounds.position.y,bounds.end.y):
			tiles[Vector2i(x,z)] = true
	return tiles

static func venue_area(site: Dictionary, indoors: Dictionary) -> Dictionary:
	var anchor: Vector2i = site.cell
	if site.type in Facilities.OUTDOOR_VENUES:
		return site.get("footprint",{})
	var tiles := {}
	for tile: Vector2i in footprint_at(indoors,anchor):
		tiles[tile] = true
	return tiles

func capture_venue_boundaries(layout: Dictionary, sites: Dictionary, previous: Dictionary, resized := {}, relink_id := "") -> Dictionary:
	var result := {}
	var indoors := indoor_areas(layout,sites)
	for id: String in sites:
		var site: Dictionary = sites[id]
		if site.type in Facilities.OUTDOOR_VENUES:
			continue
		var tiles: Dictionary = site.footprint if site.has("footprint") else venue_area(site,indoors)
		var contested := sites.keys().any(func(other): return other != id and tiles.has(sites[other].cell))
		var record: Dictionary = previous.get(id,{})
		var remembered: Dictionary = record.get("tiles",{})
		var keep_boundary := remembered.has(site.cell) and id != relink_id
		var resized_here := resized.keys().any(func(tile): return remembered.has(tile) or tiles.has(tile))
		var lost_rooms := keep_boundary and not resized_here and remembered.keys().any(func(tile): return not tiles.has(tile)) \
			and not missing_boundary_edges(layout,record.edges).is_empty()
		if tiles.is_empty() or contested or lost_rooms:
			if keep_boundary:
				result[id] = record
			continue
		var edges := {}
		for edge: Vector4i in venue_outline(tiles):
			if layout.has(edge):
				edges[edge] = layout[edge]
		result[id] = {"tiles":tiles,"edges":edges}
	return result

static func missing_boundary_edges(layout: Dictionary, edges: Dictionary) -> Dictionary:
	var gaps := {}
	for edge: Vector4i in edges:
		if not layout.has(edge) or layout[edge][0] in FARM_EDGES:
			gaps[edge] = edges[edge]
	return gaps

func venue_gaps(id: String) -> Dictionary:
	return missing_boundary_edges(pieces,venue_boundaries.get(id,{}).get("edges",{}))

func repair_owner(tile: Vector2i) -> String:
	for id: String in venue_boundaries:
		if venue_boundaries[id].tiles.has(tile) and not venue_gaps(id).is_empty():
			return id
	return ""

func repair_venue_gap(id: String, edge: Vector4i) -> bool:
	var gaps := venue_gaps(id)
	if not gaps.has(edge):
		return false
	if not wall_fits(edge) or pieces.get(edge,[""])[0] in GATES:
		status = "Clear this edge before repairing it"
		return false
	var next := pieces.duplicate()
	next[edge] = gaps[edge]
	apply(next)
	return pieces.get(edge) == next[edge]

func relink_target(id: String, cell: Vector2i) -> Dictionary:
	if not structures.has(id) or not on_board(cell):
		status = "Choose an area on the island"
		return {}
	var site: Dictionary = structures[id]
	if site.type in Facilities.OUTDOOR_VENUES:
		status = "Use Redraw shape to change the outdoor area"
		return {}
	var indoors := indoor_areas(pieces,structures)
	var tiles := venue_area(site.merged({"cell":cell},true),indoors)
	if tiles.is_empty():
		status = "Choose an enclosed area"
		return {}
	for other: String in structures:
		if other == id:
			continue
		var other_site: Dictionary = structures[other]
		var claimed := venue_area(other_site,indoors)
		if claimed.is_empty():
			claimed = venue_boundaries.get(other,{}).get("tiles",{})
		if tiles.has(other_site.cell) or tiles.keys().any(func(tile): return claimed.has(tile)):
			status = "This area overlaps an existing " + other_site.type
			return {}
	return tiles

func relink_venue(id: String, cell: Vector2i) -> bool:
	var tiles := relink_target(id,cell)
	if tiles.is_empty():
		return false
	var previous := structures
	var sites := structures.duplicate()
	var site: Dictionary = structures[id].merged({"cell":cell},true)
	if tiles.keys().all(func(tile): return floor_at(pieces,tile)):
		site.footprint = tiles
	sites[id] = site
	apply(pieces,false,sites,{},{},id)
	return not is_same(previous,structures) and structures[id].cell == cell

func venue_edge_point(edge: Vector4i) -> Vector3:
	var across := Vector3.RIGHT if edge.w == 2 else Vector3.BACK
	return center(Vector2i(edge.y,edge.z))-across*STEP*.5+Vector3.UP*.14

func show_venue_guide(edges: Dictionary, gaps: Dictionary, story: int, outline_width := .035) -> void:
	clear(venue_guide)
	if edges.is_empty():
		return
	var outline_material := Art.material("75d7bf").duplicate() as StandardMaterial3D
	outline_material.no_depth_test = true
	outline_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var gap_material := outline_material.duplicate() as StandardMaterial3D
	gap_material.albedo_color = Color("ff9d72")
	for edge: Vector4i in edges:
		if story_of(Vector2i(edge.y,edge.z)) != story:
			continue
		var missing := gaps.has(edge)
		var color := "ff9d72" if missing else "75d7bf"
		var width := .15 if missing else outline_width
		var model := Art.box(venue_guide,venue_edge_point(edge),Vector3(width,.035,STEP*.96) if edge.w == 2 else Vector3(STEP*.96,.035,width),color)
		model.material_override = gap_material if missing else outline_material
		model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if missing:
			var marker := Label3D.new()
			marker.text = "!"
			marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			marker.no_depth_test = true
			marker.position = model.position+Vector3.UP*.30
			marker.modulate = Color(color)
			venue_guide.add_child(marker)

static func fenced_area(anchor: Vector2i, layout: Dictionary) -> Dictionary:
	if not WORLD.has_point(anchor):
		return {}
	var bounds := WORLD.grow(1)
	var area := {}
	wall_enclosure(anchor,bounds,layout,area,true)
	return {} if area.has(bounds.position) else area

static func fence_perimeter(site: Rect2i, style := 2) -> Dictionary:
	var edges := {}
	for x in range(site.position.x,site.end.x):
		for z in [site.position.y,site.end.y]:
			edges[Vector4i(0,x,z,3)] = [FENCES[style],0]
	for z in range(site.position.y,site.end.y):
		for x in [site.position.x,site.end.x]:
			edges[Vector4i(0,x,z,2)] = [FENCES[style],0]
	return edges

func adopt_outdoor_shapes() -> void:
	var claimed := {}
	for site: Dictionary in structures.values():
		claimed[site.cell] = true
		claimed.merge(site.get("footprint",{}))
	var indoors := roof_footprint(pieces,0)
	for id: String in structures:
		var site: Dictionary = structures[id]
		if site.type not in Facilities.OUTDOOR_VENUES or site.has("footprint"):
			continue
		var area: Dictionary = venue_boundaries.get(id,{}).get("tiles",{})
		if area.is_empty():
			area = fenced_area(site.cell,pieces)
		if area.is_empty() or not area.keys().all(func(tile): return tile == site.cell or not claimed.has(tile)):
			area = rectangle_tiles(outdoor_site(site.cell))
		var tiles := {site.cell:true}
		var queue: Array[Vector2i] = [site.cell]
		for tile in queue:
			for step: Vector2i in STEPS:
				var next := tile+step
				if area.has(next) and not tiles.has(next) and not claimed.has(next) and not indoors.has(next) \
						and pieces.get(Vector4i(0,next.x,next.y,0),[""])[0] not in STREETS:
					tiles[next] = true
					queue.append(next)
		site.footprint = tiles
		site.erase("fence_boundary")
		claimed.merge(tiles)

static func outdoor_site(anchor: Vector2i, size := Vector2i(6,5)) -> Rect2i:
	return Rect2i(anchor,size).intersection(WORLD)

func outdoor_site_available(anchor: Vector2i, size := Vector2i(6,5)) -> bool:
	var site := outdoor_site(anchor,size)
	return site.size == size and not structures.keys().any(func(id):
		var structure: Dictionary = structures[id]
		var area: Dictionary = outdoor_areas.get(id,{})
		if not area.is_empty():
			return area.keys().any(site.has_point)
		return site.has_point(structure.cell))

func designate(type: String, cell: Vector2i, next_pieces = null) -> String:
	if not on_board(cell) or type not in Facilities.TYPES or structures.values().any(func(structure): return structure.cell == cell):
		status = "Choose a different tile for this structure"
		return ""
	if outdoor_areas.values().any(func(area): return area.has(cell)):
		status = "Choose a tile outside the existing outdoor venue"
		return ""
	if type in Facilities.OUTDOOR_VENUES and not WORLD.has_point(cell):
		status = "Build this venue at ground level"
		return ""
	var layout: Dictionary = pieces if next_pieces == null else next_pieces
	if type not in Facilities.OUTDOOR_VENUES and not structures.is_empty():
		var physical: Array = indoor_areas(layout,structures).enclosed.get(cell,[])
		if structures.values().any(func(site): return site.cell in physical):
			status = "This room is already assigned to a venue"
			return ""
	if not repair_owner(cell).is_empty():
		status = "Select the original venue to repair or relink it"
		return ""
	var id := new_piece_id()
	var next := structures.duplicate()
	next[id] = {"type":type,"cell":cell}
	if type in Facilities.OUTDOOR_VENUES:
		var footprint := rectangle_tiles(Rect2i(cell,shape_minimum(type,0).max(Vector2i.ONE)))
		status = outdoor_shape_error("",footprint,type)
		if not status.is_empty():
			return ""
		next[id].footprint = footprint
	apply(pieces if next_pieces == null else next_pieces,false,next)
	return id if structures.has(id) else ""

func assign_room_type(type: String, cell: Vector2i) -> String:
	if type not in Facilities.TYPES or type in Facilities.OUTDOOR_VENUES:
		status = "Choose an indoor building type"
		return ""
	if not on_board(cell) or not roof_at(story_of(cell)).has(cell):
		status = "Tap inside a room enclosed by walls"
		return ""
	var bounds := story_bounds(story_of(cell))
	var tiles := wall_enclosure(cell,bounds,pieces,{})
	var owners := structures.keys().filter(func(id): return structures[id].cell in tiles)
	if owners.size() > 1 or (not owners.is_empty() and structures[owners[0]].type in Facilities.OUTDOOR_VENUES):
		status = "Choose a room with a single indoor building type"
		return ""
	if owners.is_empty():
		for parent: String in structures:
			var parent_site: Dictionary = structures[parent]
			var remaining: Dictionary = parent_site.get("footprint",{}).duplicate()
			if not remaining.has(cell):
				continue
			if parent_site.type == type:
				return parent
			if parent_site.type == BLANK_ROOM:
				var retyped := structures.duplicate()
				retyped[parent] = parent_site.merged({"type":type},true)
				apply(pieces,false,retyped)
				return parent if structures[parent].type == type else ""
			if not tiles.all(func(tile): return remaining.has(tile)):
				status = "Choose a room inside one building"
				return ""
			var assigned := {}
			for tile: Vector2i in tiles:
				remaining.erase(tile)
				assigned[tile] = true
			var same_story := building_shape(parent,story_of(cell))
			for tile: Vector2i in tiles:
				same_story.erase(tile)
			if not same_story.is_empty() and not shape_geometry_error(same_story,story_of(cell)).is_empty():
				status = "Keep the rest of the building in one connected shape"
				return ""
			var sites := structures.duplicate()
			var new_id := new_piece_id()
			sites[parent] = parent_site.merged({"footprint":remaining},true)
			sites[new_id] = {"type":type,"cell":cell,"footprint":assigned}
			apply(pieces,false,sites)
			return new_id if structures.has(new_id) else ""
		return designate(type,cell)
	var id: String = owners[0]
	if structures[id].type != type:
		var sites := structures.duplicate()
		sites[id] = structures[id].merged({"type":type},true)
		apply(pieces,false,sites)
	return id if structures[id].type == type else ""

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

func structure_template(anchor: Vector2i, type: String, designate_room := true, turn := 0, guide := {}) -> String:
	var apartments := type == APARTMENTS
	if apartments:
		type = Facilities.HOME
	var next := pieces.duplicate()
	if not place_template(next,anchor,type,turn,guide):
		return ""
	var next_structures := structures.duplicate()
	var id := new_piece_id() if designate_room else ""
	if designate_room:
		next_structures[id] = {"type":type,"cell":anchor}
		if type in Facilities.OUTDOOR_VENUES:
			next_structures[id].footprint = rectangle_tiles(template_bounds(anchor,type,turn))
	if apartments:
		var upper := anchor+STORY_OFFSET
		if not place_template(next,upper,type,turn):
			return ""
		next_structures[new_piece_id()] = {"type":type,"cell":upper}
		for origin: Vector2i in [anchor,upper]:
			var lift := origin+template_tile(Vector2i(2,1),template_size(type,story_of(origin)),turn)
			next[Vector4i(0,lift.x,lift.y,1)] = [LIFT,turn]
	apply(next,false,next_structures)
	return id if structures.has(id) else ""

static func template_size(type: String, story: int) -> Vector2i:
	if type == Facilities.SKATING:
		return Facilities.SPORTS[type]+Vector2i(0,2)
	if type in Facilities.SPORTS:
		return Facilities.SPORTS[type]+Vector2i(0,1)
	var outdoors := type in Facilities.OUTDOOR_VENUES
	var width := 6 if outdoors or type in Facilities.LEISURE_VENUES + [Facilities.SUSHI] else 4
	if type == Facilities.GROCERY:
		return Vector2i(5,3 if story == 0 else 4)
	if type == Facilities.SKINCARE:
		return Vector2i(6,3)
	if type == Facilities.SHARED_LOBBY:
		return Vector2i(2,2)
	if type == Facilities.BUS_DEPOT:
		return Vector2i(3,3)
	return Vector2i(width,5 if outdoors else (4 if width == 6 or type == Facilities.CAFE else 3))

static func template_bounds(anchor: Vector2i, type: String, turn: int) -> Rect2i:
	var size := template_size(type,story_of(anchor))
	return Rect2i(anchor,size if turn % 2 == 0 else Vector2i(size.y,size.x))

static func template_tile(tile: Vector2i, size: Vector2i, turn: int) -> Vector2i:
	match turn:
		1: return Vector2i(tile.y,size.x-1-tile.x)
		2: return size-Vector2i.ONE-tile
		3: return Vector2i(size.y-1-tile.y,tile.x)
	return tile

func place_template(next: Dictionary, anchor: Vector2i, type: String, turn := 0, guide := {}, size_override := Vector2i.ZERO) -> bool:
	if type == Facilities.RECYCLING:
		return place_recycling_template(next,anchor,turn,guide)
	if type not in Facilities.TYPES or not on_board(anchor):
		status = "Choose a tile on the island within the story limit"
		return false
	var outdoors := type in Facilities.OUTDOOR_VENUES
	var story := story_of(anchor)
	var size := template_size(type,story) if size_override == Vector2i.ZERO else size_override
	var bounds := Rect2i(anchor,size if turn % 2 == 0 else Vector2i(size.y,size.x))
	if outdoors and (story > 0 or not outdoor_site_available(anchor,bounds.size)):
		status = "Choose room for a separate %d × %d outdoor site" % [bounds.size.x,bounds.size.y]
		return false
	if type == Facilities.BUS_DEPOT:
		status = outdoor_shape_error("",rectangle_tiles(bounds),type)
		return status.is_empty()
	var width := size.x
	var depth := size.y
	var entrance := 1 if type in [Facilities.CINEMA,Facilities.SHARED_LOBBY] else 2
	var doorstep := anchor+template_tile(Vector2i(entrance,depth),size,turn)
	var inside := anchor+template_tile(Vector2i(entrance,depth-1),size,turn)
	var path_length := 0 if type == Facilities.CAFE and sidewalks.has(doorstep) else 2
	if not outdoors and story == 0:
		guide.door = edge_key(inside,doorstep)
		guide.path = [doorstep] if path_length == 0 else [doorstep,doorstep+(doorstep-inside)]
	if story > 0:
		var roof := roof_footprint(next,story-1)
		for tile: Vector2i in rectangle_tiles(bounds):
			if not roof.has(tile-STORY_OFFSET):
				status = "Keep the entire template within the roof"
				return false
	for x in range(0 if outdoors else -1,width if outdoors else width+1):
		for z in range(0 if outdoors else -1,depth if outdoors else depth+maxi(1,path_length)):
			var cell := anchor+template_tile(Vector2i(x,z),size,turn)
			if not on_board(cell) or asphalt.has(cell) or construction_occupant_at(cell) != NONE \
					or structures.values().any(func(structure): return structure.cell == cell) \
					or outdoor_areas.values().any(func(area): return area.has(cell)) \
					or (outdoors and enclosed_rooms.has(cell)):
				status = "Choose clear tiles for the template"
				return false
			for layer in range(4):
				if story > 0 and layer == 0 and floor_at(next,cell):
					continue
				var key := Vector4i(0,cell.x,cell.y,layer)
				# Perimeter fences and adjoining walls can stay in place.
				var outer_edge := outdoors and ((layer == 2 and cell.x == anchor.x) or (layer == 3 and cell.y == anchor.y))
				if next.has(key) and not outer_edge and not is_clearable_landscaping(key,next):
					status = "Choose clear tiles for the template"
					return false
	var layout := {}
	if outdoors:
		if type in Facilities.SPORTS:
			var booth_row := 0 if type == Facilities.SKATING else depth-1
			layout[Vector4i(0,0,booth_row,1)] = [Facilities.FITTING_BOOTH,1]
		match type:
			Facilities.SKATING:
				layout[Vector4i(0,1,depth-1,1)] = [Facilities.SKATE_HIRE,2]
				layout[Vector4i(0,width-2,depth-1,1)] = [Facilities.RINK_SNACK_BAR,2]
			Facilities.FARM:
				layout[Vector4i(0,2,1,1)] = [Facilities.CROP_BED,0,new_piece_id()]
			Facilities.GARDEN:
				layout[Vector4i(0,0,0,1)] = ["Seed shed",0]
				layout[Vector4i(0,2,1,1)] = ["Raised bed",0,new_piece_id()]
				layout[Vector4i(0,4,1,1)] = ["Raised bed",0,new_piece_id()]
				layout[Vector4i(0,0,3,1)] = ["Watering station",0]
			Facilities.PICNIC:
				layout[Vector4i(0,0,0,1)] = [Facilities.BARBECUE,0,"wide"]
				layout[Vector4i(0,2,2,1)] = ["Picnic table",0]
				layout[Vector4i(0,5,0,1)] = ["Tree",0]
			Facilities.PLAYGROUND:
				layout[Vector4i(0,0,0,1)] = ["Slide",0]
				layout[Vector4i(0,1,0,1)] = ["Stepping stones",0]
				layout[Vector4i(0,1,4,1)] = ["Capybara spring rider",0]
				layout[Vector4i(0,0,3,1)] = ["Balance beam",0]
				layout[Vector4i(0,2,3,1)] = ["Merry-go-round",0]
				layout[Vector4i(0,4,3,1)] = ["Sandpit",0]
				layout[Vector4i(0,5,0,1)] = ["Flying fox",0]
				layout[Vector4i(0,3,0,1)] = ["Swings",0]
				layout[Vector4i(0,3,1,1)] = ["Seesaw",0]
			Facilities.SPRINGS:
				layout[Vector4i(0,0,0,1)] = [Facilities.FITTING_BOOTH,0]
				layout[Vector4i(0,0,3,1)] = [Facilities.TOWEL_RACK,0]
				for x in [2,3,4]:
					for z in [1,2]:
						layout[Vector4i(0,x,z,0)] = [Facilities.WARM_POOL,0]
	else:
		var finishes: Array = Facilities.TYPES[type].get("finish",["Oak floor","Wall"])
		for x in range(width):
			for z in range(depth):
				layout[Vector4i(0,x,z,0)] = [finishes[0],0]
			layout[Vector4i(0,x,0,3)] = ["Window",0,[finishes[1],finishes[1]]] if x == 1 else [finishes[1],0]
			var front := Vector4i(0,x,depth,3)
			if x == entrance and story == 0:
				layout[front] = ["Door",0]
			elif type == Facilities.HOME and x == width-1 and x != entrance:
				layout[front] = ["Window",0,[finishes[1],finishes[1]]]
			else:
				layout[front] = [finishes[1],0]
		for z in range(depth):
			for edge in [0,width]:
				layout[Vector4i(0,edge,z,2)] = [finishes[1],0]
		if story == 0:
			for z in range(depth,depth+path_length):
				layout[Vector4i(0,entrance,z,0)] = ["Path",0]
		if type == Facilities.OFFICE:
			layout[Vector4i(0,0,0,1)] = [Facilities.OFFICE_DESK,0]
			layout[Vector4i(0,3,0,1)] = [Facilities.FERN,0]
		elif type == Facilities.SHARED_LOBBY:
			layout[Vector4i(0,entrance,0,1)] = [LIFT,0]
		elif type == Facilities.GROCERY:
			layout[Vector4i(0,0,0,1)] = ["Grocery shelf",0]
			layout[Vector4i(0,4,2,1)] = ["Register",0,new_register_id()]
			layout[Vector4i(0,3 if story == 0 else 0,4 if story == 0 else 3,1)] = ["Trolley return",0]
			layout[Vector4i(0,2,1,1)] = [Facilities.PRODUCE_DISPLAY,0]
			layout[Vector4i(0,3,0,1)] = [Facilities.BAKERY_COUNTER,3]
			layout[Vector4i(0,0,1,1)] = [Facilities.BUTCHER_COUNTER,1]
			layout[Vector4i(0,0,2,1)] = [Facilities.GLASS_FRIDGE,1]
		elif type == Facilities.CLOTHES_SHOP:
			layout[Vector4i(0,1,0,1)] = ["Clothes rack",0]
			layout[Vector4i(0,0,0,1)] = [Facilities.FITTING_BOOTH,0]
			layout[Vector4i(0,3,0,1)] = ["Fitting mirror",0]
			layout[Vector4i(0,1,2,1)] = ["Register",1,new_register_id()]
		elif type == Facilities.SKINCARE:
			layout[Vector4i(0,0,2,1)] = [Facilities.SKINCARE_STATIONS[0],1]
			for x in range(Facilities.SKINCARE_STATIONS.size()-1):
				layout[Vector4i(0,x,0,1)] = [Facilities.SKINCARE_STATIONS[x+1],0]
			for x in [4,5]:
				layout[Vector4i(0,x,2,1)] = ["Waiting chair",2]
			for x in [4,5]:
				layout[Vector4i(0,x,0,1)] = [Facilities.SKINCARE_SHELF,0]
			layout[Vector4i(0,3,2,1)] = [Facilities.FERN,0]
		elif type == Facilities.HOME:
			layout[Vector4i(0,0,0,1)] = ["Bed",0,new_piece_id()]
			layout[Vector4i(0,3,0,1)] = ["Fridge",0,new_piece_id()]
			layout[Vector4i(0,0,2,1)] = [Facilities.BATHTUBS[0],0]
			layout[Vector4i(0,1,0,1)] = [Facilities.VANITIES[posmod(anchor.x+anchor.y,Facilities.VANITIES.size())],0]
		else:
			var fixtures: Array = Facilities.TYPES[type].fixtures
			layout[Vector4i(0,0,0,1)] = [fixtures[0],0]
			if type == Facilities.CAFE:
				layout[Vector4i(0,1,0,1)] = [Facilities.CAKE_DISPLAY,0]
				layout[Vector4i(0,3,0,1)] = [Facilities.GLASS_DOOR_FRIDGE,0,new_piece_id()]
				layout[Vector4i(0,0,2,1)] = ["Register",0,new_register_id()]
				layout[Vector4i(0,3,2,1)] = ["Café table",0]
				layout[Vector4i(0,2,2,1)] = [Facilities.BISTRO_CHAIR,1]
				layout[Vector4i(0,3,3,1)] = [Facilities.BISTRO_CHAIR,2]
				layout[Vector4i(0,0,1,4)] = [Signs.CHALKBOARD,0]
				if story == 0:
					# Leave a continuous public sidewalk past the café.
					var display_tile := Vector2i(width,depth-1) if sidewalks.has(doorstep) else Vector2i(entrance-1,depth)
					var street := anchor+template_tile(display_tile,size,turn)
					var frame_key := Vector4i(0,street.x,street.y,1)
					if not sidewalks.has(street) and not next.has(frame_key) and not building_owner_at.has(street) \
							and fits(frame_key,[Signs.A_FRAME,turn],NONE):
						layout[Vector4i(0,display_tile.x,display_tile.y,1)] = [Signs.A_FRAME,0]
			elif type == Facilities.SUSHI:
				for x in [2,3]:
					for z in [0,1]:
						layout[Vector4i(0,x,z,1)] = [Facilities.TRACK[1],[[0,1],[3,2]][x-2][z]]
				for x in [2,3]:
					layout[Vector4i(0,x,2,1)] = ["Chair",2]
			elif type in Facilities.LEISURE_VENUES:
				var layouts := {
					Facilities.BAKERY: [["Takeaway counter",Vector2i(4,2)],[Facilities.BREAD_DISPLAY,Vector2i(4,0)],
						[Facilities.BAKERY_MIXER,Vector2i(1,0)],[Facilities.DOUGH_TABLE,Vector2i(2,0),1]],
					Facilities.LIBRARY: [["Reading chair",Vector2i(2,1)],["Reading chair",Vector2i(3,1)],
						["Bookshelf",Vector2i(5,0)],["Story rug",Vector2i(4,2)]],
					Facilities.ARCADE: [["Two-player cabinet",Vector2i(2,1)],["Claw machine",Vector2i(4,1)],
						[Facilities.MANDARIN_ROLL,Vector2i(5,1)]],
					Facilities.SLIME: [[Facilities.SLIME_BENCH,Vector2i(3,1)]] + SLIME_LAYOUT,
					Facilities.POTTERY: [["Kiln",Vector2i.ZERO],["Pottery wheel",Vector2i(2,1)],["Pottery wheel",Vector2i(3,1)],
						["Pottery worktable",Vector2i(5,3),2],["Pottery shelf",Vector2i(5,0)],[Facilities.CINEMA_BIN,Vector2i(0,3),2]],
				}
				for fixture: Array in layouts[type]:
					var tile: Vector2i = fixture[1]
					var item := [fixture[0],fixture[2] if fixture.size() > 2 else 0]
					if fixture[0] in ["Kiln",Facilities.BREAD_DISPLAY]:
						item.append("wide")
					layout[Vector4i(0,tile.x,tile.y,1)] = item
			elif type == Facilities.SCHOOL:
				layout[Vector4i(0,1,1,1)] = [Facilities.DOUBLE_STUDENT_DESK,0]
			elif type == Facilities.CINEMA:
				var wide_lobby := width == 12
				var lobby_width := 5 if wide_lobby else 2
				if wide_lobby:
					for x in lobby_width:
						for z in depth:
							layout[Vector4i(0,x,z,0)] = ["Blush terrazzo",0]
					for z in [3,5]:
						layout[Vector4i(0,lobby_width-1,z,1)] = [Facilities.CINEMA_SNACK_STAND,3]
					layout[Vector4i(0,0,5,1)] = [Facilities.CINEMA_BIN,2]
					layout[Vector4i(0,3,4,CEILING_LAYER)] = ["Flush mount",0]
				else:
					layout[Vector4i(0,0,2,1)] = [Facilities.CINEMA_SNACK_STAND,1]
					layout[Vector4i(0,1,2,1)] = [Facilities.CINEMA_BIN,0]
				for z in depth:
					layout[Vector4i(0,lobby_width,z,2)] = ["Door" if z == 2 else finishes[1],0]
				for x in ([7,8,9] if wide_lobby else [2,3]):
					layout[Vector4i(0,x,0,1)] = ["Movie screen",0]
				var seats := [Vector2i(6,2),Vector2i(10,2),Vector2i(7,5),Vector2i(9,5)] if wide_lobby else [Vector2i(2,1),Vector2i(3,1)]
				for seat: Vector2i in seats:
					layout[Vector4i(0,seat.x,seat.y,1)] = ["Cinema seat",2]
				var poster_walls := [
					Vector4i(0,0,0,5),Vector4i(0,0,0,4),Vector4i(0,0,1,4),Vector4i(0,0,2,4),
					Vector4i(0,width,0,4),Vector4i(0,width,1,4),Vector4i(0,width,2,4),
					Vector4i(0,0,depth,5),Vector4i(0,2,depth,5),Vector4i(0,3,depth,5),
				]
				for i in poster_walls.size():
					layout[poster_walls[i]] = [MOVIE_POSTERS[i],int(i >= 4)]
			elif type == Facilities.MAKEUP:
				layout[Vector4i(0,1,0,1)] = [Facilities.MAKEUP_CHAIR,0]
				layout[Vector4i(0,3,2,1)] = [Facilities.MAKEUP_COUNTER,3]
				layout[Vector4i(0,0,2,1)] = ["Waiting chair",1]
				layout[Vector4i(0,3,1,1)] = ["Waiting chair",3]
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
				if type == Facilities.GYM:
					layout[Vector4i(0,1,0,1)] = [Facilities.INSTRUCTOR_MAT,0]
					layout[Vector4i(0,0,2,1)] = [Facilities.FITTING_BOOTH,1]
				if type in Facilities.STOCKED_MEAL_VENUES:
					layout[Vector4i(0,0,2,1)] = ["Fridge",0,new_piece_id()]
				if type == Facilities.RESTAURANT:
					layout[Vector4i(0,2,0,1)] = ["Chair",1]
					layout[Vector4i(0,3,1,1)] = ["Chair",2]
					layout[Vector4i(0,1,2,1)] = [Facilities.DRINKS,0]
					layout[Vector4i(0,1,0,1)] = [Facilities.SERVICE_COUNTER,0]
					layout[Vector4i(0,3,2,1)] = [Facilities.FITTING_BOOTH,3]
					if story == 0:
						layout[Vector4i(0,0,3,1)] = [Facilities.FERN,0]
	var placed := {}
	for key: Vector4i in layout:
		var tile := Vector2i(key.y,key.z)
		var cell := anchor+template_tile(tile,size,turn)
		var item: Array = layout[key]
		var destination := Vector4i(0,cell.x,cell.y,key.w)
		if is_wall_layer(key):
			var axis := Vector2i.RIGHT if key.w % 2 == 0 else Vector2i.DOWN
			var neighbor := anchor+template_tile(tile-axis,size,turn)
			destination = edge_key(cell,neighbor)
			if key.w >= 4:
				destination.w += 2
				# Wall decorations use the canonical wall's positive or negative face.
				item[1] = (item[1]+int(Vector2i(destination.y,destination.z) != cell))%2
		elif key.w == 1:
			item[1] = (item[1]+turn)%4
		if (next.has(destination) and not is_clearable_landscaping(destination,next) and not (story > 0 and key.w == 0 and floor_at(next,cell))) \
				or (key.w == 1 and cells(destination,item).any(func(used: Vector2i):
					return not on_board(used) or asphalt.has(used) or construction_occupant_at(used) != NONE or building_owner_at.has(used))):
			status = "Choose clear tiles for the template"
			return false
		placed[destination] = item
	next.merge(placed,true)
	return true

func place_recycling_template(next: Dictionary, anchor: Vector2i, turn: int, guide: Dictionary) -> bool:
	var size := template_size(Facilities.RECYCLING,0)
	var bounds := template_bounds(anchor,Facilities.RECYCLING,turn)
	var clear_site := "Choose a clear %d × %d site beside a road" % [bounds.size.x,bounds.size.y]
	var perimeter := fence_perimeter(bounds)
	for x in range(bounds.position.x,bounds.end.x):
		for z in range(bounds.position.y,bounds.end.y):
			var cell := Vector2i(x,z)
			if not WORLD.has_point(cell) or asphalt.has(cell) or enclosed_rooms.has(cell) or construction_occupant_at(cell) != NONE \
					or next.has(Vector4i(0,x,z,0)) or building_owner_at.has(cell):
				status = clear_site
				return false
			for step: Vector2i in STEPS:
				if crossings.get(cell+step) == step.abs():
					status = "Leave both ends of the pedestrian crossing clear"
					return false
			for step in [Vector2i.RIGHT,Vector2i.DOWN]:
				if bounds.has_point(cell+step) and next.has(edge_key(cell,cell+step)):
					status = clear_site
					return false
	for key: Vector4i in perimeter:
		if next.has(key):
			status = "Leave the recycling centre’s walls clear"
			return false
	var garage := NONE
	var other_panel := NONE
	var entrance := NONE
	var bay := Vector2i.ZERO
	var access := Vector2i.ZERO
	var roadward := Vector2i.ZERO
	# The garage and pedestrian doors share the sidewalk in front of the building.
	for x in [0,size.x-1]:
		for z in [0,size.y-1]:
			var local := Vector2i(x,z)
			var corner := anchor+template_tile(local,size,turn)
			var across := Vector2i.LEFT if x == 0 else Vector2i.RIGHT
			var along := Vector2i.UP if z == 0 else Vector2i.DOWN
			var sides := [anchor+template_tile(local+across,size,turn)-corner,
				anchor+template_tile(local+along,size,turn)-corner]
			for i in 2:
				var other_bay: Vector2i = corner-sides[1-i]
				var apron: Vector2i = corner+sides[i]
				var other_apron: Vector2i = other_bay+sides[i]
				var walk_in: Vector2i = corner-sides[1-i]*((bounds.size.x if sides[i].y != 0 else bounds.size.y)-1)
				if (service_shoulder(apron,sides[i]) != apron+sides[i]
						or service_shoulder(other_apron,sides[i]) != other_apron+sides[i]
						or not clear_service_apron(walk_in+sides[i],sides[i])):
					continue
				bay = corner
				roadward = sides[i]
				access = walk_in+roadward
				garage = edge_key(corner,apron)
				other_panel = edge_key(other_bay,other_apron)
				entrance = edge_key(walk_in,access)
				break
			if garage != NONE:
				break
		if garage != NONE:
			break
	if garage == NONE:
		status = "Leave one sidewalk tile between the roller door and the road"
		return false
	var machine := bounds.position+bounds.end-Vector2i.ONE-bay
	var window := edge_key(machine,machine+Vector2i(absi(roadward.y),absi(roadward.x))*(machine-bay).sign())
	var back_window := edge_key(machine,machine-roadward)
	for x in range(bounds.position.x,bounds.end.x):
		for z in range(bounds.position.y,bounds.end.y):
			next[Vector4i(0,x,z,0)] = ["Polished grey concrete",0]
	for key: Vector4i in perimeter:
		next[key] = ["Mint wall",0]
	var first_panel := garage if other_panel == garage+roller_span(garage) else other_panel
	next[first_panel] = [Facilities.ROLLER_DOOR,0]
	next[first_panel+roller_span(first_panel)] = [Facilities.ROLLER_DOOR,1]
	next[window] = ["Window",0]
	next[back_window] = ["Window",0]
	next[entrance] = ["Door",0]
	next[Vector4i(0,access.x,access.y,0)] = ["Pavers",0]
	next[Vector4i(0,machine.x,machine.y,1)] = [Facilities.RECYCLER,0]
	guide.door = entrance
	guide.path = [access]
	return true

static func roller_span(key: Vector4i) -> Vector4i:
	return Vector4i(0,0,-1,0) if key.w == 2 else Vector4i(0,1,0,0)

func roller_pair(key: Vector4i) -> Array[Vector4i]:
	if key.w not in [2,3]:
		return []
	var span := roller_span(key)
	var normal := Vector2i.RIGHT if key.w == 2 else Vector2i.DOWN
	var existing: Array = pieces.get(key,[""])
	var starts := [key-span,key] if existing[0] == Facilities.ROLLER_DOOR and existing[1] == 1 else [key,key-span]
	for first: Vector4i in starts:
		var second := first+span
		var pair: Array[Vector4i] = [first,second]
		if not pair.all(func(edge): return wall_fits(edge) and (is_wall(edge)
				or pieces.get(edge,[""])[0] in WINDOWS+[Facilities.ROLLER_DOOR])):
			continue
		if pair.any(func(edge): return pieces[edge][0] == Facilities.ROLLER_DOOR and pieces[edge][1] != pair.find(edge)):
			continue
		var left := Vector2i(first.y,first.z)
		var right := Vector2i(second.y,second.z)
		if (service_shoulder(left,normal) != null and service_shoulder(right,normal) != null) \
				or (service_shoulder(left-normal,-normal) != null and service_shoulder(right-normal,-normal) != null):
			return pair
	return []

func clear_recycling_kerb(shoulder: Vector2i, toward_road: Vector2i) -> bool:
	var road := shoulder+toward_road
	var along := Vector2i(-toward_road.y,toward_road.x)
	return (asphalt.get(shoulder) == road and road_axes.has(road-along) and road_axes.has(road+along)
		and not crossings.has(shoulder) and not rounded_road_corner(shoulder))

func clear_service_apron(tile: Vector2i, toward_road: Vector2i) -> bool:
	return (not building_owner_at.has(tile) and construction_occupant_at(tile) == NONE
		and not pieces.has(edge_key(tile,tile+toward_road))
		and (road_border.has(tile) or pieces.get(Vector4i(0,tile.x,tile.y,0),[""])[0] in OUTDOOR_PATHS))

func service_shoulder(doorstep: Vector2i, toward_road: Vector2i) -> Variant:
	if clear_recycling_kerb(doorstep,toward_road):
		return doorstep
	var shoulder := doorstep+toward_road
	if clear_service_apron(doorstep,toward_road) and clear_recycling_kerb(shoulder,toward_road):
		return shoulder
	return null

func bus_bay(tiles: Dictionary) -> Dictionary:
	var legacy := {}
	for bay: Vector2i in tiles:
		if not clear_bus_tile(bay,tiles):
			continue
		for direction: Vector2i in STEPS:
			var back := bay-direction
			var shoulder := bay+direction
			if (not clear_bus_tile(back,tiles) or not clear_recycling_kerb(shoulder,direction)
					or pieces.has(edge_key(bay,shoulder)) or pieces.has(edge_key(bay,back))):
				continue
			var approach := {"bay":bay,"shoulder":shoulder,"road":shoulder+direction}
			var rear := back-direction
			if clear_bus_tile(rear,tiles) and not pieces.has(edge_key(back,rear)):
				return approach.merged({"parking":[back,rear],"direction":direction})
			if legacy.is_empty():
				# Older two-deep depots can park lengthwise in their back row.
				var side := Vector2i(direction.y,-direction.x)
				for facing in [side,-side]:
					var beside: Vector2i = back+facing
					if clear_bus_tile(beside,tiles) and not pieces.has(edge_key(back,beside)):
						legacy = approach.merged({"parking":[back,beside],"direction":-facing})
						break
	return legacy

func clear_bus_tile(tile: Vector2i, tiles: Dictionary) -> bool:
	return tiles.has(tile) and not occupied_cells.has(tile) and not asphalt.has(tile) and not enclosed_rooms.has(tile)

func rounded_road_corner(cell: Vector2i) -> bool:
	var shoulder: Node3D = shoulder_nodes.get(cell)
	return shoulder != null and shoulder.get_meta("corner",Vector2i.ZERO) != Vector2i.ZERO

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
		var occupied_landing: bool = occupied_cells.has(landing) and pieces[occupied_cells[landing]][0] not in OUTDOOR_LIGHTS + SCOOTERS
		if asphalt.get(lane) != cell or asphalt.has(landing) or occupied_landing or not WORLD.has_point(landing):
			return false
		if pieces.has(edge_key(cell,lane)) or pieces.has(edge_key(lane,landing)):
			return false
	return true

func redraw(upgrade_fixtures := false) -> void:
	cosmetic_surface_cache.clear()
	cosmetic_candidate_cache.clear()
	outdoor_areas.clear()
	building_owner_at.clear()
	for id: String in structures:
		var site: Dictionary = structures[id]
		if site.type in Facilities.OUTDOOR_VENUES:
			outdoor_areas[id] = site.get("footprint",{})
		building_owner_at[site.cell] = id
		for tile: Vector2i in site.get("footprint",venue_boundaries.get(id,{}).get("tiles",outdoor_areas.get(id,{}))):
			building_owner_at[tile] = id
	roof_footprints.clear()
	highest_story = 0
	road_axes.clear()
	road_bends.clear()
	asphalt.clear()
	crossings.clear()
	occupied_cells.clear()
	rug_cells.clear()
	for key: Vector4i in pieces:
		var item: Array = pieces[key]
		highest_story = maxi(highest_story,story_of(Vector2i(key.y,key.z)))
		if key.w == 0 and item[0] in STREETS:
			var cell := Vector2i(key.y,key.z)
			road_axes[cell] = item[1]
			asphalt[cell] = cell
		elif key.w == 0 and item[0] in ["Water",Facilities.WARM_POOL]:
			occupied_cells[Vector2i(key.y,key.z)] = key
		elif key.w == 1 and item[0] not in LIFTS and item[0] not in Landscape.NATURAL:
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
			if WORLD.has_point(lane) and not asphalt.has(lane) and not pieces.has(key) and not occupied_cells.has(lane) and not outdoor_areas.has(building_owner_at.get(lane,"")):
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
	if upgrade_fixtures:
		for key: Vector4i in pieces:
			var item: Array = pieces[key]
			if item[0] not in WIDENABLE_FIXTURES or item.size() == 3:
				continue
			var wide := item + ["wide"]
			var tiles := cells(key,wide)
			var foot := tiles[1]
			var anchor := tiles[0]
			var site: Dictionary = outdoor_areas.get(building_owner_at.get(anchor,""),{})
			var foot_fits: bool = (site.is_empty() or site.has(foot)) if item[0] == Facilities.BARBECUE else floor_at(pieces,foot)
			if item[0] == "Kiln":
				foot_fits = tiles.all(func(tile): return floor_at(pieces,tile))
			# Keep a compact model when a legacy fixture has no room to expand.
			if foot_fits and fits(key,wide,key):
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
	road_border.clear()
	for cell: Vector2i in asphalt:
		if not road_axes.has(cell) and not shoulder_nodes.has(cell):
			var corner: Vector2i = rounded_shoulders.get(cell,Vector2i.ZERO)
			shoulder_nodes[cell] = Art.box(sidewalk_layer,center(cell)+Vector3.UP*.06,Vector3(.8,.04,.8),"494956") if corner == Vector2i.ZERO else draw_road_corner(sidewalk_layer,cell,corner,.08)
			shoulder_nodes[cell].set_meta("corner",corner)
		for x in range(-1,2):
			for z in range(-1,2):
				var tile := cell+Vector2i(x,z)
				if WORLD.has_point(tile) and not asphalt.has(tile):
					var finish: String = pieces.get(Vector4i(0,tile.x,tile.y,0),[""])[0]
					if finish.is_empty() or finish in OUTDOOR_SURFACES:
						road_border[tile] = true
						if finish.is_empty():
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
	redraw_outdoor_ground()
	rebuild_movie_screens()
	for key: Vector4i in nodes.keys():
		if nodes[key].get_meta("piece")[0] == Facilities.SUSHI_ROBOT:
			FacilityArt.reset_sushi_robot(nodes[key].get_node("SushiRobot"))
		if not pieces.has(key) or nodes[key].get_meta("piece") != rendered_piece(key) \
				or nodes[key].get_meta("facade",0) != facade_detail(key) \
				or nodes[key].get_meta("building_rise",0.0) != piece_rise(key,pieces[key][0]):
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
		var perch: Variant = Bird.PERCHES.get(Facilities.fixture_kind(pieces[key][0]))
		if perch != null:
			bird_perches[nodes[key]] = perch

	rebuild_sushi_loops()
	rebuild_roofs()
	update_story_visibility()

func redraw_outdoor_ground() -> void:
	clear(outdoor_ground)
	sports_sites.clear()
	lap_water.clear()
	var finishes := {
		Facilities.FARM: "a68261", Facilities.GARDEN: "9fa566", Facilities.PICNIC: "a7b675",
		Facilities.PLAYGROUND: "c5a377", Facilities.SPRINGS: "c5b7a1",
		Facilities.BUS_DEPOT: "a2998c", Facilities.SKATING: "d6b5ae",
	}
	for id: String in outdoor_areas:
		var tiles: Dictionary = outdoor_areas[id]
		var type: String = structures[id].type
		var color: String = finishes.get(type,"8ca670")
		if type in Facilities.SPORTS:
			var size: Vector2i = Facilities.SPORTS[type]
			var anchors := tiles.keys()
			anchors.sort()
			if type == Facilities.SKATING and not anchors.is_empty():
				var bounds := Rect2i(anchors[0],Vector2i.ZERO)
				for tile: Vector2i in anchors:
					bounds = bounds.merge(Rect2i(tile,Vector2i.ONE))
				var middle := bounds.get_center()-size/2
				anchors.erase(middle)
				anchors.push_front(middle)
			for anchor: Vector2i in anchors:
				var site := Rect2i(anchor,size)
				if not _sports_site_clear(site,tiles):
					continue
				sports_sites[id] = site
				if type == Facilities.SWIMMING:
					lap_water.merge(rectangle_tiles(site.grow(-1)))
				SportsArt.build(outdoor_ground,type,sports_origin(site))
				break
		for tile: Vector2i in tiles:
			if sports_sites.has(id) and sports_sites[id].has_point(tile):
				continue
			if not sidewalks.has(tile) and not pieces.has(Vector4i(0,tile.x,tile.y,0)):
				var ground := Art.box(outdoor_ground,center(tile)+Vector3.UP*.012,Vector3(STEP,.02,STEP),color)
				ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for edge: Vector4i in venue_outline(tiles):
			var across := Vector3.RIGHT if edge.w == 2 else Vector3.BACK
			var point := center(Vector2i(edge.y,edge.z))-across*STEP*.5
			var size := Vector3(.065,.012,STEP+.065) if edge.w == 2 else Vector3(STEP+.065,.012,.065)
			var trim := Art.box(outdoor_ground,point+Vector3.UP*.103,size,"806f53")
			trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _sports_site_clear(site: Rect2i, tiles: Dictionary) -> bool:
	for x in range(site.position.x,site.end.x):
		for z in range(site.position.y,site.end.y):
			var tile := Vector2i(x,z)
			if not tiles.has(tile) or occupied_cells.has(tile) or asphalt.has(tile) or pieces.has(Vector4i(0,x,z,0)):
				return false
			for side: Vector2i in [Vector2i.RIGHT,Vector2i.DOWN]:
				if site.has_point(tile+side) and pieces.has(edge_key(tile,tile+side)):
					return false
	return true

static func sports_origin(site: Rect2i) -> Vector3:
	return center(site.position).lerp(center(site.end-Vector2i.ONE),.5)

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

func set_build_preview_sun(sun: DirectionalLight3D) -> void:
	for light in [build_window_light,build_fill_light]:
		light.rotation = sun.rotation
		light.light_color = sun.light_color
	build_window_light.light_energy = sun.light_energy
	build_fill_light.light_energy = sun.light_energy * .4

func room_light_layers(tile: Vector2i) -> int:
	if build_light_tiles.has(tile):
		return INDOOR_LIGHT_LAYER | (BUILD_WINDOW_LAYER if daylit_cells.has(tile) else BUILD_FILL_LAYER)
	var layers := INDOOR_LIGHT_LAYER if enclosed_rooms.has(tile) else OUTDOOR_LIGHT_LAYER
	return layers | DAYLIT_ROOM_LAYER if daylit_cells.has(tile) else layers

func rebuild_room_lighting(enclosed: Dictionary, build_tiles: Array) -> void:
	clear(room_lighting)
	room_fixtures.clear()
	exterior_lights.clear()
	enclosed_rooms = enclosed
	build_light_tiles.clear()
	for tile: Vector2i in build_tiles:
		if enclosed.has(tile):
			build_light_tiles[tile] = true
	build_window_light.hide()
	build_fill_light.hide()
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
	for tile: Vector2i in build_light_tiles:
		if daylit_cells.has(tile):
			build_window_light.show()
		else:
			build_fill_light.show()
	for key: Vector4i in nodes:
		var model: Node3D = nodes[key]
		var tile := Vector2i(key.y,key.z)
		var inside := enclosed.has(tile)
		if key.w == 1 and pieces[key][0] in OUTDOOR_LIGHTS:
			model.get_node("LightBody/Barrier").set_deferred("disabled",not inside)
		var layers := room_light_layers(tile)
		if is_wall_layer(key) and pieces[key][0] not in FARM_EDGES:
			var step := Vector2i.RIGHT if key.w % 2 == 0 else Vector2i.DOWN
			var other_inside := enclosed.has(tile-step)
			layers |= room_light_layers(tile-step)
			if key.w in [2,3] and (inside or other_inside):
				# Keep the full wall in the shadow map when the camera lowers its visible mesh.
				var door: bool = pieces[key][0] in DOORS
				add_light_blocker(model.position + Vector3.UP*(1.08 if door else .57),
					Vector3(STEP,.12 if door else 1.14,.09),model.rotation)
		elif key.w == 0 and story_of(tile) > 0:
			add_light_blocker(model.position,Vector3(STEP,.04,STEP),Vector3.ZERO)
		for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
			mesh.layers = layers
			if mesh.has_meta("cinema_rubbish"):
				var litter_tile := cell_at(mesh.global_position)
				mesh.layers = room_light_layers(litter_tile)
		for mesh: MeshInstance3D in play_wall_finishes.get(key,[]):
			mesh.layers = layers
		var cinema_glow := model.get_node_or_null("CinemaGlow") as SpotLight3D
		if cinema_glow != null:
			cinema_glow.light_cull_mask = INDOOR_LIGHT_LAYER
			cinema_glow.shadow_caster_mask = WALL_SHADOW_LAYER
			cinema_glow.shadow_enabled = true
		var exterior := model.get_node_or_null("ExteriorGlow") as OmniLight3D
		if exterior != null:
			exterior.light_cull_mask = OUTDOOR_LIGHT_LAYER
			if not exterior.has_meta("dusk_energy"):
				exterior.set_meta("dusk_energy",exterior.light_energy)
			var settings: Array = pieces[key]
			var power: float = exterior.get_meta("dusk_energy")
			if settings.size() == 3:
				power = MAX_LAMP_ENERGY * settings[2][0] / 100.0
				exterior.light_color = settings[2][1]
			register_exterior_light(key,exterior,power)
			exterior.visible = not unpowered_fixtures.has(key)
			update_exterior_bulb(exterior)
		var lamp := model.get_node_or_null("LampGlow") as OmniLight3D
		if lamp != null:
			lamp.light_cull_mask = INDOOR_LIGHT_LAYER if inside else OUTDOOR_LIGHT_LAYER
			lamp.shadow_caster_mask = WALL_SHADOW_LAYER
			lamp.shadow_enabled = inside
			lamp.visible = not inside and key.w != CEILING_LAYER and not unpowered_fixtures.has(key)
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
			elif item[0] in Facilities.LIGHTS:
				register_exterior_light(key,lamp,lamp.light_energy)
	for anchor: Vector2i in room_fixtures:
		var fixtures: Array = room_fixtures[anchor]
		var on := not fixtures.any(func(key): return unpowered_fixtures.has(key))
		if legacy_powered_fixtures != null:
			on = fixtures.any(func(key): return key in legacy_powered_fixtures)
		var visible_in_room: bool = automatic_room_power.get(anchor,on)
		if build_light_tiles.has(anchor):
			visible_in_room = on and not daylit_cells.has(anchor)
		for key in fixtures:
			nodes[key].get_node("LampGlow").visible = visible_in_room
			if not on:
				unpowered_fixtures[key] = true
	legacy_powered_fixtures = null
	for anchor in room_lighting_state.keys():
		if not room_fixtures.has(anchor):
			room_lighting_state.erase(anchor)
			automatic_room_power.erase(anchor)

func update_automatic_room_lights(occupied: Dictionary, daylight: float) -> void:
	for anchor: Vector2i in room_fixtures:
		if build_light_tiles.has(anchor):
			continue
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

static func light_item(key: Vector4i, item: String) -> bool:
	return (key.w == CEILING_LAYER and item in Facilities.CEILING_LIGHTS) \
		or (key.w == 1 and item in Facilities.LAMPS + OUTDOOR_LIGHTS) \
		or (key.w == COUNTERTOP_LAYER and item in Facilities.LIGHTS) \
		or (key.w in [4,5] and item in Cottage.LIGHTS)

func fixture_light(key: Vector4i) -> OmniLight3D:
	if not nodes.has(key) or not light_item(key,pieces.get(key,[""])[0]):
		return null
	var node: Node3D = nodes[key]
	var exterior := node.get_node_or_null("ExteriorGlow") as OmniLight3D
	return exterior if exterior != null else node.get_node_or_null("LampGlow") as OmniLight3D

func fixture_intensity(lamp: OmniLight3D) -> int:
	return roundi(exterior_lights.get(lamp,lamp.light_energy) / MAX_LAMP_ENERGY * 100.0)

static func valid_light_settings(settings: Variant) -> bool:
	if not (settings is Array and settings.size() == 2 and settings[0] is int
		and settings[0] >= 10 and settings[0] <= 100 and settings[1] is Color):
		return false
	var colour: Color = settings[1]
	return is_finite(colour.r) and is_finite(colour.g) and is_finite(colour.b)

func update_fixture_light(key: Vector4i, intensity: int, color: Color) -> bool:
	var settings := [intensity,color]
	var lamp := fixture_light(key)
	if lamp == null or not valid_light_settings(settings):
		return false
	var item: Array = pieces[key].slice(0,2) + [settings]
	var next := pieces.duplicate()
	next[key] = item
	if not save_current_layout(next,unpowered_fixtures):
		return false
	pieces[key] = item
	nodes[key].set_meta("piece",rendered_piece(key))
	var power := MAX_LAMP_ENERGY * intensity / 100.0
	if exterior_lights.has(lamp):
		exterior_lights[lamp] = power
		lamp.light_energy = power * exterior_light_factor(lamp)
	else:
		lamp.light_energy = power
	lamp.light_color = color
	if exterior_lights.has(lamp):
		update_exterior_bulb(lamp)
	return true

func toggle_fixture_light(key: Vector4i) -> bool:
	var lamp := fixture_light(key)
	if lamp == null:
		return false
	var off := unpowered_fixtures.duplicate()
	var turning_on := off.erase(key)
	if not turning_on:
		off[key] = true
	if not save_current_layout(pieces,off):
		return false
	unpowered_fixtures = off
	lamp.visible = turning_on
	if exterior_lights.has(lamp):
		update_exterior_bulb(lamp)
	return true

func update_exterior_bulb(lamp: OmniLight3D) -> void:
	var bulb := lamp.get_parent().get_node_or_null("LampGlass") as MeshInstance3D
	if bulb == null:
		return
	var glass := bulb.material_override as StandardMaterial3D
	glass.emission = lamp.light_color
	glass.emission_energy_multiplier = .45 * exterior_lights[lamp] / MAX_LAMP_ENERGY if lamp.visible else 0.0

func toggle_room_lights(room: Array) -> bool:
	var fixtures: Array = room_fixtures[room[0]]
	var on: bool = not nodes[fixtures[0]].get_node("LampGlow").visible
	var next_off := unpowered_fixtures.duplicate()
	for key in fixtures:
		if on:
			next_off.erase(key)
		else:
			next_off[key] = true
	if not save_current_layout(pieces,next_off):
		return false
	unpowered_fixtures = next_off
	automatic_room_power.erase(room[0])
	for key in fixtures:
		nodes[key].get_node("LampGlow").visible = on
	return true

func park_scooter(source: Vector4i, destination: Vector4i, item: Array) -> bool:
	if source == destination and pieces[source] == item:
		return true
	var next := pieces.duplicate()
	next.erase(source)
	next[destination] = item
	if not save_current_layout(next,unpowered_fixtures):
		return false
	# Scooters leave walking routes intact, so update the shared indexes in place.
	var old: Node3D = nodes[source]
	models.remove_child(old)
	old.queue_free()
	nodes.erase(source)
	pieces.erase(source)
	occupied_cells.erase(Vector2i(source.y,source.z))
	pieces[destination] = item
	occupied_cells[Vector2i(destination.y,destination.z)] = destination
	draw_piece(models,destination,item,false)
	nodes[destination].set_meta("piece",item)
	update_piece_visibility(destination)
	return true

func save_current_layout(layout: Dictionary, switched_off: Dictionary) -> bool:
	return save_layout(base_layout(layout),christmas_placements,structures,switched_off,venue_boundaries)

func base_layout(layout: Dictionary) -> Dictionary:
	var base := layout.duplicate()
	for key in christmas_placements:
		if base.get(key) == christmas_placements[key]:
			base.erase(key)
	return base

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
	exterior_daylight = amount
	for light: OmniLight3D in exterior_lights:
		if is_instance_valid(light):
			light.light_energy = exterior_lights[light] * exterior_light_factor(light)

func register_exterior_light(key: Vector4i, light: OmniLight3D, power: float) -> void:
	exterior_lights[light] = power
	light.set_meta("sunset_delay",float(posmod(key.y*13+key.z*11+key.w,7))*.036)
	light.light_energy = power * exterior_light_factor(light)

func exterior_light_factor(light: OmniLight3D) -> float:
	var delay: float = light.get_meta("sunset_delay",0.0)
	return lerpf(.07,1.0,1.0-smoothstep(.23-delay*.7,.93-delay,exterior_daylight))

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
			var belt: Node3D = nodes[Vector4i(0,tile.x,tile.y,1)]
			var height := Vector3.UP*(belt.global_position.y-center(tile).y+.767)
			var middle := center(tile)+height
			var incoming := (center(loop[posmod(i-1,loop.size())])+center(tile))*.5+height
			var outgoing := (center(loop[(i+1)%loop.size()])+center(tile))*.5+height
			for j in 6:
				var t := float(j)/6
				curve.add_point(incoming.lerp(middle,t).lerp(middle.lerp(outgoing,t),t))
		curve.add_point(curve.get_point_position(0))
		var length := curve.get_baked_length()
		for i in loop.size():
			var offset := length*i/loop.size()
			var plate := FacilityArt.sushi_plate(sushi_plates,curve.sample_baked(offset),["eb987d","8ba579","deb26b"][i%3])
			plate.set_meta("belt_loop",start)
			var tween := plate.create_tween().set_loops()
			tween.tween_method(func(distance: float): plate.position = curve.sample_baked(fposmod(distance,length)),
				offset,offset+length,length/.42)

func rendered_piece(key: Vector4i) -> Array:
	var item: Array = pieces[key]
	if item[0] == "Movie screen":
		var run: Array = movie_screens[key]
		return item + [run[1],run[2]]
	if key.w == COUNTERTOP_LAYER:
		var support: Array = pieces.get(key-COUNTERTOP_OFFSET,["",0])
		return item + [surface_offset(support[0],support[1])]
	if item[0] in Facilities.COUNTERS:
		return item + [piece_connections(key,item[1],Facilities.COUNTERS)]
	if item[0] in Landscape.JOINED_BEDS + [Landscape.HEDGE,Facilities.CROP_BED]:
		return item + [piece_connections(key,item[1],[item[0]])]
	if item[0] in Landscape.MEADOW:
		return item + [meadow_neighbors(Vector2i(key.y,key.z))]
	if item[0] in Landscape.PATH_EDGING:
		return item + [edging_sides(Vector2i(key.y,key.z),item[1])]
	if item[0] in FLAGSTONE_PATHS + GARDEN_EDGES:
		return path_visual(key,item)
	if item[0] in ["Water",Facilities.WARM_POOL]:
		var shores: Array[Vector2i] = []
		for step: Vector2i in STEPS:
			var neighbor := key+Vector4i(0,step.x,step.y,0)
			if pieces.get(neighbor,[""])[0] != item[0]:
				shores.append(step)
		return item + [shores,pieces.get(key+Vector4i(0,0,0,1),[""])[0] == Landscape.LILY_PADS]
	if item[0] in ["Café table","Dining table"]:
		return item + [pieces.has(key+COUNTERTOP_OFFSET)]
	if item[0] in Christmas.WALL_DECOR:
		return item + [pieces.get(key-Vector4i(0,0,0,2),[""])[0] in OPENINGS]
	if key.w in [4,5] and Signs.designs.has(item[0]):
		return item + [pieces.get(key-Vector4i(0,0,0,2),[""])[0] in Cottage.DOORS]
	if key.w in [2,3] and (is_wall_finish(item[0]) or item[0] in OPENINGS):
		return item + [wall_has_upper(key)]
	if item[0] not in STREETS:
		return item
	var cell := Vector2i(key.y,key.z)
	var bend: Vector2i = road_bends.get(cell,Vector2i.ZERO)
	var inside := cell+bend*2
	var inner_fillet := bend != Vector2i.ZERO and road_border.has(inside) and not occupied_cells.has(inside) and asphalt.has(inside-Vector2i(bend.x,0)) and asphalt.has(inside-Vector2i(0,bend.y))
	return ["Crosswalk" if crossings.has(cell) and item[0] == "Crosswalk" else "Road",road_axes[cell],bend,inner_fillet]

func rebuild_movie_screens() -> void:
	movie_screens.clear()
	for key: Vector4i in pieces:
		var item: Array = pieces[key]
		if item[0] != "Movie screen":
			continue
		var side: Vector2i = STEPS[posmod(1-int(item[1]),4)]
		var step := Vector4i(0,side.x,side.y,0)
		if adjoining_movie_screen(key,-step,item):
			continue
		var length := 1
		while adjoining_movie_screen(key+step*(length-1),step,item):
			length += 1
		for index in length:
			movie_screens[key+step*index] = [key,index,length]

func adjoining_movie_screen(key: Vector4i, step: Vector4i, item: Array) -> bool:
	return pieces.get(key+step) == item and not pieces.has(edge_key(
		Vector2i(key.y,key.z),Vector2i(key.y+step.y,key.z+step.z)))

func piece_connections(key: Vector4i, turn: int, styles: Array, ignored := NONE) -> Array:
	var cell := Vector2i(key.y,key.z)
	var tiles: Array[Vector2i] = [cell]
	if Facilities.CROP_BED in styles:
		tiles = cells(key,[Facilities.CROP_BED,turn])
	var connected := []
	for index in STEPS.size():
		var direction: Vector2i = STEPS[posmod(index-turn,4)]
		var other := NONE
		var joined := true
		for tile: Vector2i in tiles:
			var neighbor := tile+direction
			if neighbor in tiles:
				continue
			var neighbor_key := Vector4i(0,neighbor.x,neighbor.y,1)
			if tiles.size() > 1:
				neighbor_key = occupied_cells.get(neighbor,NONE)
			if neighbor_key == ignored or (other != NONE and neighbor_key != other) \
					or pieces.get(neighbor_key,[""])[0] not in styles or pieces.has(edge_key(tile,neighbor)):
				joined = false
				break
			other = neighbor_key
		connected.append(joined)
	return connected

func meadow_neighbors(cell: Vector2i, planting := {}) -> Array[Vector2i]:
	var open: Array[Vector2i] = []
	for x in range(-1,2):
		for z in range(-1,2):
			var offset := Vector2i(x,z)
			if offset == Vector2i.ZERO:
				continue
			var next := cell+offset
			var key := Vector4i(0,next.x,next.y,1)
			var separated := offset.length_squared() == 1 and pieces.has(edge_key(cell,next))
			if separated or (not planting.has(key) and pieces.get(key,[""])[0] not in Landscape.MEADOW):
				open.append(offset)
	return open

func edging_sides(cell: Vector2i, turn: int) -> Array[Vector2i]:
	var on_path: bool = sidewalks.has(cell) or pieces.get(Vector4i(0,cell.x,cell.y,0),[""])[0] in OUTDOOR_PATHS
	var sides: Array[Vector2i] = []
	for side: Vector2i in STEPS:
		var next := cell+side
		var path: bool = sidewalks.has(next) or pieces.get(Vector4i(0,next.x,next.y,0),[""])[0] in OUTDOOR_PATHS
		if path != on_path and not pieces.has(edge_key(cell,next)):
			sides.append(side)
	if sides.is_empty():
		sides.append(STEPS[posmod(-turn,4)])
	return sides

func wall_has_upper(key: Vector4i) -> bool:
	var above := Vector2i(key.y,key.z)+STORY_OFFSET
	var neighbor := above-(Vector2i.RIGHT if key.w == 2 else Vector2i.DOWN)
	return floor_at(pieces,above) or floor_at(pieces,neighbor)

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

func toggle_gate(key: Vector4i, reach_delay := 0.0) -> void:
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
	swing_gate(gate,open,reach_delay)

func swing_gate(gate: Node3D, open: bool, reach_delay := 0.0) -> void:
	var barrier := gate.get_node_or_null("GateBody/GateBarrier") as CollisionShape3D
	if barrier != null:
		barrier.set_deferred("disabled",open)
	if gate.has_meta("gate_swing"):
		gate.get_meta("gate_swing").kill()
	var swing := gate.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	gate.set_meta("gate_swing",swing)
	swing.tween_method(set_gate_angle.bind(gate),gate.get_meta("gate_angle"),PI/2 if open else 0.0,.23).set_delay(reach_delay)

func path_visual(key: Vector4i, item: Array, painting := {}) -> Array:
	var connections: Array[Vector2i] = []
	var turf := {}
	var tile := Vector2i(key.y,key.z)
	var foreground := Vector4i(0,key.y,key.z,1)
	var manual: bool = pieces.get(foreground,[""])[0] in Landscape.PATH_EDGING
	for step: Vector2i in STEPS:
		var neighbor := tile+step
		var edge: String = pieces.get(edge_key(tile,neighbor),[""])[0]
		if edge in DOORS:
			connections.append(step)
		elif edge.is_empty():
			var ground := Vector4i(0,neighbor.x,neighbor.y,0)
			var surface: String = painting.get(ground,pieces.get(ground,[""])[0])
			if sidewalks.has(neighbor) or (surface != FLOWER_VERGE and surface in OUTDOOR_PATHS):
				connections.append(step)
			elif item[0] in SOFT_PATHS and not manual and surface in ["","Grass","Long grass"] \
					and WORLD.has_point(neighbor) and not asphalt.has(neighbor) and not occupied_cells.has(neighbor) \
					and not enclosed_rooms.has(neighbor) and pieces.get(ground+Vector4i(0,0,0,1),[""])[0] not in Landscape.PATH_EDGING:
				turf[step] = -.060 if surface.is_empty() else .016
	return item + [connections,turf]

func draw_outdoor_surface(parent: Node3D, surface: String, key: Vector4i, connections: Array, turf: Dictionary, ghost: bool) -> void:
	if surface in TERRAIN:
		var base := Art.box(parent,Vector3.ZERO,Vector3(STEP,.036,STEP),OUTDOOR_SURFACES[surface])
		base.material_override = Art.clay_material(OUTDOOR_SURFACES[surface])
	elif surface not in FLAGSTONE_PATHS + GARDEN_EDGES:
		Art.box(parent,Vector3.ZERO,Vector3(STEP,.036,STEP),OUTDOOR_SURFACES[surface])
	match surface:
		var paving when paving in FLAGSTONE_PATHS:
			draw_flagstones(parent,surface,Vector2i(key.y,key.z),connections,turf,ghost)
		MEADOW_STONES:
			Landscape.meadow_steps(parent,connections,Vector2i(key.y,key.z))
			if not turf.is_empty():
				Landscape.soft_path_edge(parent,Vector2i(key.y,key.z),turf,ghost)
		FLOWER_VERGE:
			Landscape.flower_verge(parent,connections,Vector2i(key.y,key.z))
		"Pavers":
			for x in [-.2,.2]:
				for z in [-.2,.2]:
					Art.box(parent,Vector3(x,.017,z),Vector3(.383,.008,.382),"ccc4b4" if x == z else "c0b9a8")
		"Brick paving":
			for row in 4:
				var stagger := row%2
				for brick in range(3+stagger):
					var left := maxf(-.4,-.4+(brick-stagger*.5)*.266)
					var right := minf(.4,-.4+(brick+1-stagger*.5)*.266)
					Art.box(parent,Vector3((left+right)*.5,.018,-.3+row*.20),Vector3(right-left-.014,.010,.182),
						["d0967b","d59d85","c98b74"][posmod(row+brick+key.y+key.z,3)])
		"Boardwalk":
			for plank in 5:
				Art.box(parent,Vector3(0,.022,(plank-2)*.16),Vector3(.80,.015,.148),"c19a74" if plank%2 == 0 else "cea681")
		"Long grass":
			Landscape.meadow(parent,Vector2i(key.y,key.z),-1,[],false)
		"Gravel":
			for pebble in 9:
				var x := -.32+posmod(pebble*13+key.y,19)*.035
				var z := -.30+posmod(pebble*7+key.z,17)*.036
				Art.oval(parent,Vector3(x,.019,z),Vector3(.055,.012,.039),"dfd5ba" if pebble%2 == 0 else "a99f8b")
		"Bark":
			var shades := ["a97850","6f4931","ba8a60","795237"]
			var random := RandomNumberGenerator.new()
			random.seed = hash(Vector2i(key.y,key.z))
			for chip in 14:
				var x := random.randf_range(-.31,.31)
				var z := random.randf_range(-.31,.31)
				var size := Vector3(random.randf_range(.09,.16),.009,random.randf_range(.03,.05))
				var piece := Art.box(parent,Vector3(x,.020,z),size,shades[chip%shades.size()])
				piece.rotation.y = random.randf_range(0.0,TAU)

func draw_flagstones(parent: Node3D, surface: String, salt: Vector2i, connections: Array, turf: Dictionary, ghost: bool) -> void:
	var corners: Array[PackedVector2Array] = []
	var half := STEP*.5
	for quadrant in 4:
		var start := quadrant*PI/2.0
		var signs := Vector2.from_angle(start+PI/4.0).sign()
		var x := Vector2i(int(signs.x),0)
		var z := Vector2i(0,int(signs.y))
		var radius := .015
		if x not in connections and z not in connections:
			radius = .215+posmod(hash(Vector3i(salt.x,salt.y,quadrant)),6)*.012
		var corner := signs*(half-radius)
		var arc := PackedVector2Array()
		for point in 7:
			arc.append(corner+Vector2.from_angle(start+point*PI/12.0)*radius)
		corners.append(arc)
	var border := PackedVector3Array()
	for quadrant in 4:
		var start_side: Vector2i = STEPS[(quadrant+1)%4]
		var normal: Vector2i = STEPS[(quadrant+2)%4]
		var start_height := minf(.014,turf.get(start_side,-.025)+.039)
		var end_height := minf(.014,turf.get(normal,-.025)+.039)
		var arc := corners[quadrant]
		for i in arc.size():
			var point := arc[i]
			var height := lerpf(start_height,end_height,smoothstep(0.0,6.0,i))
			border.append(Vector3(point.x,height,point.y))
		if not turf.has(normal):
			continue
		var first := arc[-1]
		var last := corners[(quadrant+1)%4][0]
		for i in range(1,5):
			var variation := posmod(hash(Vector4i(salt.x,salt.y,quadrant,i)),7)
			var point := first.lerp(last,i*.20)-Vector2(normal)*(.007+variation*.006)
			border.append(Vector3(point.x,end_height,point.y))
	var base := SurfaceTool.new()
	base.begin(Mesh.PRIMITIVE_TRIANGLES)
	base.set_smooth_group(-1)
	for i in border.size():
		var first := border[i]
		var second := border[(i+1)%border.size()]
		var inner_first := Vector3(first.x*.88,.014,first.z*.88)
		var inner_second := Vector3(second.x*.88,.014,second.z*.88)
		var near := Vector3(first.x,-.064,first.z)
		var far := Vector3(second.x,-.064,second.z)
		for vertex: Vector3 in [Vector3.UP*.014,inner_first,inner_second,
				inner_first,first,second,inner_first,second,inner_second,near,far,second,near,second,first]:
			base.add_vertex(vertex)
	base.generate_normals()
	var mortar := Color(OUTDOOR_SURFACES[surface]).darkened(.13).to_html(false)
	var path := Art.piece(parent,base.commit(),Vector3.ZERO,Vector3.ONE,mortar)
	path.material_override = Art.clay_material(mortar)
	path.name = "RoundedPathBase"
	var tint: Array = {
		"Rose flagstones": ["d5ac9d","e1b9a8","c7988a","d7afa5","e0b2a0"],
		"Moss flagstones": ["b9b395","c4bd9e","a9ac90","c7c1a5","b1ad8d"],
	}.get(surface,["dcc3a5","e4ceb1","d1b397","e6c4a4","d6bea5"])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(salt)
	var seam := rng.randf_range(-.055,.055)
	for row: int in [-1,1]:
		var split := rng.randf_range(-.067,.067)
		for side: int in [-1,1]:
			var rounded := Vector2i(side,0) not in connections and Vector2i(0,row) not in connections
			var size := Vector3(.384-side*split,.043+rng.randf_range(-.008,.006),.384-row*seam)
			var at := Vector3(side*.196+split*.5,.020,row*.196+seam*.5)
			if turf.has(Vector2i(side,0)):
				size.x -= .047
				at.x -= side*.024
			if turf.has(Vector2i(0,row)):
				size.z -= .047
				at.z -= row*.024
			if rounded:
				at -= Vector3(side*.024,0,row*.024)
				size -= Vector3(.017,0,.017)
			var corner := -1
			if rounded:
				corner = (0 if side > 0 else 1) if row > 0 else (3 if side > 0 else 2)
			var color: String = tint[rng.randi_range(0,tint.size()-1)]
			Landscape.draw_flagstone(parent,at,size,color,rng.randi_range(0,2),rng.randf_range(-.085,.085),corner)

	if not turf.is_empty():
		Landscape.soft_path_edge(parent,salt,turf,ghost,border)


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
		Art.box(n,Vector3(.30,height*.70,.047),Vector3(.09,.035,.027),"57504a").name = "Latch"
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

func draw_locked_door(key: Vector4i) -> Node3D:
	var panel := Node3D.new()
	panel.name = "LockedShopDoor"
	nodes[key].add_child(panel)
	Art.box(panel,Vector3(0,.54,0),Vector3(.68,1.08,.08),"a87858")
	Art.box(panel,Vector3(0,.79,0),Vector3(.51,.41,.09),"719398")
	for side in [-1,1]:
		Art.box(panel,Vector3(.23,.47,side*.055),Vector3(.09,.035,.045),"f6ce84")
		Art.box(panel,Vector3(0,.76,side*.055),Vector3(.48,.19,.026),"883f3a")
		var sign := Label3D.new()
		sign.text = "CLOSED"
		sign.font_size = 48
		sign.pixel_size = .00195
		sign.outline_size = 0
		sign.modulate = Color("fff1d8")
		sign.position = Vector3(0,.76,side*.07)
		sign.rotation.y = PI if side == -1 else 0.0
		panel.add_child(sign)
	return panel

static func draw_scooter(scooter: Node3D, style: String) -> void:
	var paint: String = SCOOTER_COLOURS[style]
	for z: float in [-.38,.49]:
		Art.disc(scooter,Vector3(0,.12,z),Vector3(.24,.10,.24),"37434b").rotation.z = PI/2.0
		Art.disc(scooter,Vector3(0,.12,z),Vector3(.12,.108,.12),paint).rotation.z = PI/2.0
	var deck_width := .37 if style == CRUISER_SCOOTER else .29
	Art.box(scooter,Vector3(0,.15,.01),Vector3(deck_width,.07,.83),paint)
	Art.box(scooter,Vector3(0,SCOOTER_DECK_HEIGHT-.012,-.035),Vector3(deck_width-.05,.024,.64),"46555b")
	Art.box(scooter,Vector3(0,.62,.41),Vector3(.075,1.04,.075),paint).rotation.x = .15
	var bars := .48 if style == SPORT_SCOOTER else .62
	Art.box(scooter,Vector3(0,1.13,.49),Vector3(bars,.07,.075),"37434b").name = "Handlebar"
	Art.box(scooter,Vector3(0,1.10,.54),Vector3(.13,.075,.035),"fff2c6")
	Art.box(scooter,Vector3(0,.17,-.412),Vector3(.13,.05,.025),"dd6858")
	match style:
		BASKET_SCOOTER:
			Art.box(scooter,Vector3(0,.74,.59),Vector3(.37,.04,.25),"af825e")
			for side: float in [-1.0,1.0]:
				for height: float in [.79,.86,.93]:
					Art.box(scooter,Vector3(side*.18,height,.59),Vector3(.025,.03,.26),"d9ad7f")
					Art.box(scooter,Vector3(0,height,.59+side*.125),Vector3(.38,.03,.025),"d9ad7f")
		CRUISER_SCOOTER:
			for z: float in [-.38,.49]:
				Art.oval(scooter,Vector3(0,.24,z),Vector3(.16,.095,.29),"eae1f6")
			Art.oval(scooter,Vector3(0,1.03,.54),Vector3(.19,.19,.15),paint)
			Art.oval(scooter,Vector3(0,1.03,.605),Vector3(.137,.137,.048),"fff2c6")
		SPORT_SCOOTER:
			Art.box(scooter,Vector3(0,.31,.39),Vector3(.17,.32,.12),"37434b").rotation.x = .26
			for side: float in [-1.0,1.0]:
				Art.box(scooter,Vector3(side*.144,.15,-.04),Vector3(.02,.027,.61),"fff2c6")

static func draw_scooter_ramp(parent: Node3D, run: float, rise: float) -> void:
	var wedge := PrismMesh.new()
	wedge.left_to_right = 1.0
	Art.piece(parent,wedge,Vector3(0,rise/2,0),Vector3(run,rise,RAMP_WIDTH),"539987").rotation.y = -PI/2
	var deck := Node3D.new()
	deck.position.y = rise/2
	deck.rotation.x = -atan2(rise,run)
	parent.add_child(deck)
	var length := Vector2(run,rise).length()
	Art.box(deck,Vector3.ZERO,Vector3(RAMP_WIDTH-.06,.028,length),"424f52")
	for side: float in [-1.0,1.0]:
		Art.box(deck,Vector3(side*(RAMP_WIDTH/2-.025),.005,0),Vector3(.05,.025,length),"72bca7")
		for z: float in [-length*.19,length*.12]:
			Art.box(deck,Vector3(side*.069,.017,z),Vector3(.17,.008,.036),"ffdfa1").rotation.y = side*.55
	Art.box(deck,Vector3(0,.017,length/2-.043),Vector3(RAMP_WIDTH-.10,.008,.058),"ffdfa1")

func draw_piece(parent: Node3D,key: Vector4i,item: Array,ghost: bool, thumbnail := false) -> void:
	var n := Node3D.new()
	parent.add_child(n)
	if not ghost and not thumbnail:
		# Parking and other direct redraws also replace live piece nodes.
		cosmetic_surface_cache.clear()
		cosmetic_candidate_cache.clear()
		nodes[key] = n
	var name_: String = item[0]
	var cell := Vector2i(key.y,key.z)
	n.position = center(Vector2i(key.y,key.z))+Vector3.UP*(0.0 if name_ in Landscape.NATURAL else .06)
	var gate_open := gate_is_open(item)
	var big_tv := wide_tv(item)
	var wide_grill := name_ == Facilities.BARBECUE and (item.size() == 3 or thumbnail)
	var wide_bread_display := name_ == Facilities.BREAD_DISPLAY and (item.size() == 3 or thumbnail)
	var wide_kiln := name_ == "Kiln" and (item.size() == 3 or thumbnail)
	var long_fixture := wide_kiln or name_ == Facilities.LONG_CAFE_TABLE or name_ in Facilities.BEDS or (name_ == Facilities.EXAM_TABLE and (item.size() == 3 or thumbnail))
	n.rotation.y = item[1]*PI/2
	if big_tv or name_ == Facilities.DOUBLE_STUDENT_DESK:
		n.position += Vector3.RIGHT.rotated(Vector3.UP,n.rotation.y)*STEP/2
	elif name_ == Facilities.LONG_CAFE_TABLE:
		n.position += Vector3.BACK.rotated(Vector3.UP,n.rotation.y)*STEP/2
	elif name_ in [Facilities.SPA_TUB,Facilities.SQUARE_CAFE_TABLE] or wide_kiln:
		n.position += Vector3(1,0,1).rotated(Vector3.UP,n.rotation.y)*STEP/2
	if key.w == RUG_LAYER:
		var size := rug_size(item)-Vector2i.ONE
		n.position += Vector3(size.x,0,size.y).rotated(Vector3.UP,n.rotation.y)*STEP/2
	elif key.w == CEILING_LAYER:
		n.position.y = center(Vector2i(key.y,key.z)).y + CEILING_HEIGHT
	elif key.w == COUNTERTOP_LAYER:
		n.position += item.back()
		if name_ == Facilities.FERN:
			n.scale = Vector3.ONE*.75
		elif name_ in Facilities.LIGHTS:
			n.scale = Vector3.ONE*.65
	elif is_wall_layer(key):
		n.rotation.y = PI/2 if key.w % 2 == 0 else 0.0
		n.position -= Vector3(.4,0,0) if key.w % 2 == 0 else Vector3(0,0,.4)
	var facade := 1 if thumbnail else (exterior_side(key) if ghost and name_ in DOORS + Cottage.WINDOWS + Cottage.LIGHTS else facade_detail(key))
	if not thumbnail:
		var rise := piece_rise(key,name_)
		n.position.y += rise
		n.set_meta("building_rise",rise)
		n.set_meta("facade",facade)
	var wood := "b88a65"
	var caption: String = item[2] if item.size() > 2 and item[2] is String else ""
	match name_:
		var toy when toy in Toys.ITEMS:
			Toys.draw(n,toy,item[2] if item.size() > 2 and item[2] is Array else [])
		var scooter_style when scooter_style in SCOOTERS:
			n.position.y -= .06
			if not ghost and not thumbnail and item.size() == 3:
				var pose: Vector3 = item[2]
				n.position += Vector3(pose.x,0,pose.z)
				n.rotation.y = pose.y
			if not thumbnail:
				n.position.y = walking_rise(n.position)
			draw_scooter(n,scooter_style)
		var ramp when ramp in RAMP_RISE:
			n.position.y = center(cell).y+RAMP_BASE
			if ramp == LONG_SCOOTER_RAMP:
				n.position += n.basis.z*STEP/2.0
			draw_scooter_ramp(n,STEP*2.0 if ramp == LONG_SCOOTER_RAMP else STEP,RAMP_RISE[ramp])
		var custom when custom in Signs.CUSTOM:
			Signs.draw_custom(n,item)
		var placard when EntranceSigns.placards.has(placard):
			EntranceSigns.draw(n,EntranceSigns.placards[placard],item[1],caption)
		var wall_light when wall_light in Cottage.LIGHTS:
			Cottage.wall_light(n,wall_light,facade if facade != 0 else (1 if item[1] == 0 else -1),
				not ghost and not thumbnail and facade != 0)
		var sign_name when EntranceSigns.designs.has(sign_name):
			EntranceSigns.draw(n,sign_name,-1,caption)
		var sign_name when Signs.designs.has(sign_name):
			var above_door: bool = pieces.get(key-Vector4i(0,0,0,2),[""])[0] in Cottage.DOORS if ghost else (item.back() is bool and item.back())
			Signs.draw(n,sign_name,item[1],above_door,caption)
		Facilities.SHAG_RUG:
			HomeArt.draw_shag_rug(n,Vector2(rug_size(item))*STEP-Vector2(.06,.06),rug_colour(item),ghost)
		var rug when rug in Facilities.RUGS:
			var original := Vector2(Facilities.rug_size(rug))*STEP-Vector2(.06,.06)
			HomeArt.draw_rug(n,rug,original)
			var resized := Vector2(rug_size(item))*STEP-Vector2(.06,.06)
			if resized != original:
				var scale_factor := Vector3(resized.x/original.x,1,resized.y/original.y)
				for part: Node3D in n.get_children():
					part.transform = part.transform.scaled(scale_factor)
		var runner when runner in Facilities.RUNNERS:
			HomeArt.draw_runner(n,runner,Vector2(rug_size(item))*STEP-Vector2(.06,.06))
		var poster when poster in TEXTURED_POSTERS:
			draw_poster(n,poster,item[1]%2)
		var clinic_decor when clinic_decor in Facilities.CLINIC_WALL_DECOR:
			FacilityArt.Clinic.draw_wall(n,clinic_decor,item[1]%2)
		"Movie screen":
			FacilityArt.draw_cinema_screen(n,STEP,item[2] if item.size() > 2 else 0,item[3] if item.size() > 3 else 1,not ghost and not thumbnail)
		var decor when decor in Christmas.DECOR:
			if key.w in [4,5] and pieces.get(key-Vector4i(0,0,0,2),[""])[0] in OPENINGS and decor == Christmas.LIGHTS:
				n.position.y += .25
			var settings := Christmas.light_settings(item) if decor == Christmas.TREE else Christmas.DEFAULT_LIGHTS
			Christmas.draw(n,decor,1.0 if item[1]%2 == 0 else -1.0,settings,not ghost and not thumbnail)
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
			n.rotation.y = 0
			var warm := name_ == Facilities.WARM_POOL
			var height := WARM_WATER_SURFACE-.06 if warm else .0175
			var water := Art.box(n,Vector3.UP*(height-.0175),Vector3(STEP,.035,STEP),"69b6ac" if warm else "65aeb9")
			if not warm and not ghost:
				water.material_override = Landscape.pond_water
			if warm and posmod(key.y+key.z,3) != 1:
				Art.oval(n,Vector3(-.08,height+.004,.13),Vector3(.29,.004,.03),"95ced3")
			if not ghost:
				var shores: Array = STEPS if thumbnail or item.size() < 3 else item[2]
				for step: Vector2i in shores:
					Landscape.draw_shore_rocks(n,step,STEP,Vector2i(key.y,key.z),warm)
				if not warm:
					Landscape.pond_plants(n,cell,shores,height,item.size() < 4 or not item[3])
				if warm and not thumbnail and (posmod(key.y+key.z,2) == 0 or shores.size() == STEPS.size()):
					FacilityArt.pool_steam(n,Vector3(.13,height+.025,-.12))
		var ground when ground in OUTDOOR_SURFACES:
			if ground in FLAGSTONE_PATHS + GARDEN_EDGES:
				n.rotation.y = 0
			if ghost:
				n.position.y += .007
			var walk_edges: Array = []
			var turf := {}
			if ground in FLAGSTONE_PATHS + GARDEN_EDGES:
				var path := item if item.size() >= 4 else path_visual(key,item)
				walk_edges = [Vector2i.UP,Vector2i.DOWN] if thumbnail else path[2]
				turf = {Vector2i.LEFT:-.060,Vector2i.RIGHT:-.060} if thumbnail else path[3]
			draw_outdoor_surface(n,ground,key,walk_edges,turf,ghost)
		var floor_name when floor_name in FLOOR_FINISHES:
			if floor_name in MATERIAL_FLOORS:
				var material := material_floor_finish(floor_name)
				Art.box(n,Vector3.ZERO,Vector3(STEP,.04,STEP),material.get_meta("edge_color"))
				var top := MeshInstance3D.new()
				top.mesh = wallpaper_face
				top.position.y = .025 if ghost else .0205
				top.rotation.x = -PI/2
				top.scale = Vector3(STEP,STEP,1)
				top.material_override = material
				top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				n.add_child(top)
			else:
				Art.box(n,Vector3.ZERO,Vector3(.79,.04,.79),FLOOR_COLORS[floor_name])
			if not thumbnail and not ghost and piece_rise(key,name_) > 0.0:
				Art.box(n,Vector3(0,-.10,0),Vector3(STEP,.20,STEP),"b99880")
			if story_of(Vector2i(key.y,key.z)) > 0:
				Art.box(n,Vector3(0,-.035,0),Vector3(.8,.07,.8),"947e78")
			if floor_name == "Oak floor":
				Art.box(n,Vector3(0,.021,0),Vector3(.012,.003,.79),"b6825d")
		var wall_name when is_wall_finish(wall_name):
			draw_wall(n,item)
		var fence when fence in FENCES:
			draw_fence(n,FENCES.find(fence))
		var gate when gate in GATES:
			draw_fence(n,GATE_FENCE_STYLES[GATES.find(gate)],true,PI/3 if thumbnail else (PI/2 if gate_open else 0.0))
		var window when window in WINDOWS:
			var finishes: Array = item[2] if window_has_finish(item) else ["Wall","Wall"]
			if window in Cottage.WINDOWS:
				Cottage.window(n,window,ghost)
				if facade != 0:
					Cottage.planter(n,facade,window)
			else:
				HomeArt.draw_window(n,window,ghost)
				for part: MeshInstance3D in n.get_children():
					part.transform = part.transform.scaled(Vector3(1,.92/1.16,1))
			draw_wall(n,[finishes[0],0,finishes[1],item.back() is bool and item.back()])
		Facilities.ROLLER_DOOR:
			RecyclingArt.roller_door(n,item[1] if not thumbnail else -1)
			if facade != 0 and story_of(Vector2i(key.y,key.z)) == 0:
				Cottage.steps(n,facade)
		Facilities.RECYCLER:
			RecyclingArt.compost_machine(n)
		var door when door in Cottage.DOORS:
			Cottage.door(n,door,ghost)
			if facade != 0 and story_of(Vector2i(key.y,key.z)) == 0:
				Cottage.steps(n,facade)
		var passage when passage in PASSAGEWAYS:
			Cottage.passageway(n,passage,ghost)
		var lift when lift in LIFTS:
			var color := "678e99" if lift == LIFT else "ac829e"
			var car := Node3D.new()
			car.name = "LiftPlatform"
			n.add_child(car)
			Art.box(car,Vector3(0,.025,0),Vector3(.70,.07,.70),color)
			Art.box(car,Vector3(.27,.47,-.08),Vector3(.05,.86,.06),color)
			Art.box(car,Vector3(.27,.90,-.08),Vector3(.11,.10,.09),"506a6c")
			Art.box(car,Vector3(.27,.90,-.027),Vector3(.056,.052,.017),"a4dacc").name = "FloorButton"
			for x in [-.30,.30]:
				Art.box(n,Vector3(x,.53,-.30),Vector3(.075,1.05,.075),color)
			Art.box(n,Vector3(0,1.035,-.30),Vector3(.67,.08,.075),color)
			Art.box(car,Vector3(0,.069,0),Vector3(.12,.018,.36),"fff3dc")
			Art.box(car,Vector3(0,.069,0),Vector3(.36,.018,.12),"fff3dc")
		var bed when bed in Facilities.BEDS:
			HomeArt.draw_bed(n,bed,item[3] if item.size() == 4 else "")
		"Fridge":
			HomeArt.fridge_cabinet(n,.63,1.18,.51,-.028,"b0ccbc")
			var door := FacilityArt.hinge(n,Vector3(-.31,0,.25),"FridgeDoor")
			Art.box(door,Vector3(.31,.59,.015),Vector3(.62,1.15,.063),"b0ccbc")
			Art.box(door,Vector3(.51,.67,.066),Vector3(.055,.29,.05),"eee4c4").name = "Handle"
		"Mirror":
			Art.box(n,Vector3(0,.59,0),Vector3(.63,1.18,.13),wood)
			Art.box(n,Vector3(0,.67,.078),Vector3(.52,.94,.03),"a7ced5")
		Facilities.SKINCARE_SHELF:
			Skincare.draw_shelf(n)
		var vanity when vanity in Facilities.VANITIES:
			Skincare.draw_vanity(n,Facilities.VANITIES.find(vanity))
		"Grocery shelf":
			Art.box(n,Vector3(0,.55,-.22),Vector3(.74,1.1,.07),"ba8b61")
			for level in range(3):
				var height := .23+.33*level
				Art.box(n,Vector3(0,height,0),Vector3(.74,.065,.54),"e6c093")
				for x in [-.24,0,.24]:
					Art.box(n,Vector3(x,height+.11,.04),Vector3(.16,.16,.2),["d98579","e3b358","8fad83"][posmod(level+roundi(x/.24),3)])
		var display when display in Facilities.GROCERY_DISPLAYS:
			FacilityArt.draw_grocery_display(n,display)
		Facilities.CROP_BED:
			FacilityArt.draw_crop_bed(n,item.back() if item.back() is Array else [])
		Facilities.SCARECROW:
			FacilityArt.draw_scarecrow(n)
		"Register":
			Art.box(n,Vector3(0,.31,0),Vector3(.62,.62,.50),"aebc9c")
			Art.box(n,Vector3(0,.64,0),Vector3(.70,.08,.57),"f1d6ad")
			Art.box(n,Vector3(.10,.74,.04),Vector3(.37,.13,.28),"4d6262")
			Art.box(n,Vector3(.10,.86,-.04),Vector3(.28,.13,.08),"557b78")
			Art.box(n,Vector3(-.19,.691,.06),Vector3(.18,.018,.22),"566d6f")
			Art.box(n,Vector3(-.19,.703,.06),Vector3(.15,.005,.016),"e48278")
		"Trolley return":
			for side in [-1,1]:
				Art.box(n,Vector3(side*.33,.32,0),Vector3(.06,.09,.78),"aabbb4")
				for z in [-.35,.35]:
					Art.box(n,Vector3(side*.33,.17,z),Vector3(.06,.34,.06),"829990")
			Art.box(n,Vector3(-.33,.44,-.23),Vector3(.06,.18,.28),"98af91")
			for z in [-.16,.16]:
				Art.box(n,Vector3(0,.20,z),Vector3(.38,.23,.30),"c6d4cd")
				Art.box(n,Vector3(0,.34,z+.16),Vector3(.43,.06,.06),"d87968")
				for side in [-1,1]:
					for wheel in [-.09,.09]:
						Art.oval(n,Vector3(side*.16,.07,z+wheel),Vector3(.1,.11,.1),"576362")
		"Table":
			HomeArt.draw_table(n,name_)
		"Chair":
			HomeArt.draw_chair(n,name_)
		"Salon chair":
			Art.box(n,Vector3(0,.165,0),Vector3(.25,.33,.25),wood)
			Art.box(n,Vector3(0,.33,0),Vector3(.68,.10,.64),"d69eac")
			Art.box(n,Vector3(0,.54,-.27),Vector3(.64,.48,.10),"d69eac")
		Facilities.SIDE_TABLE:
			var top := surface_height(name_)
			for x in [-.18,.18]:
				for z in [-.16,.16]:
					Art.box(n,Vector3(x,(top-.06)/2,z),Vector3(.055,top-.06,.055),wood)
			Art.box(n,Vector3(0,.14,0),Vector3(.42,.045,.38),wood)
			Art.box(n,Vector3(0,top-.03,0),Vector3(.50,.06,.46),"d9a67d")
		Facilities.DELIVERY_DRONE:
			FacilityArt.draw_delivery_drone(n,not ghost and not thumbnail)
		Landscape.HEDGE:
			Landscape.draw_hedge(n,STEP,item[2] if item.size() > 2 else [])
		var bed when bed in Landscape.JOINED_BEDS:
			Landscape.draw_bed(n,bed,item.back() if item.back() is Array else [])
		var flowers when flowers in Landscape.MEADOW:
			n.rotation.y = 0
			if flowers == Landscape.WILDFLOWER_PATCH:
				n.position.y -= .06
			var open: Array = item.back() if item.back() is Array else (STEPS if thumbnail else meadow_neighbors(cell))
			Landscape.meadow(n,cell,Landscape.MEADOW.find(flowers),open,ghost)
		var edging when edging in Landscape.PATH_EDGING:
			n.rotation.y = 0
			Landscape.draw_path_edging(n,edging,cell,edging_sides(cell,item[1]) if not item.back() is Array else item.back())
		Landscape.LILY_PADS:
			Landscape.draw_lilies(n,Vector3(.07,.093,-.05),2+posmod(key.y+key.z,2))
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
				Art.oval(n,Vector3(x,.14,.29),Vector3(.28,.28,.13),"70626a")
			var canopy_y := 1.48 if boba else 1.31
			var post_height := canopy_y-.77
			for x in ([.47,1.03] if boba else [-.20,1.0]):
				Art.box(n,Vector3(x,.75+post_height*.5,-.22),Vector3(.06,post_height,.06),"ad805f")
			var stripe_width := .15 if boba else .30
			var first_stripe := .47 if boba else -.20
			for i in range(5):
				Art.box(n,Vector3(first_stripe+i*stripe_width,canopy_y,0),Vector3(stripe_width,.10,.78),stripe if i%2 == 0 else "fff0ce")
			if grocery:
				for i in range(4):
					Art.oval(n,Vector3(.03+i*.23,.88,.06),Vector3(.16,.15,.15),"de8a6f" if i%2 == 0 else "91ad6f")
			elif boba:
				var bin := FacilityArt.hinge(n,Vector3(-.38,0,.26),"CupBin")
				FacilityArt.Bins.draw(bin,Facilities.CINEMA_BIN)
				Art.clay_block(n,FacilityArt.BOBA_WORK+Vector3.DOWN*.10,Vector3(.36,.012,.28),"a5c4b2")
				FacilityArt.boba_cup(n,Vector3(.65,.92,.08),"d8a4ca")
				FacilityArt.boba_cup(n,Vector3(.91,.92,.08),"a7c095")
				Art.box(n,Vector3(.4,.46,.321),Vector3(.51,.36,.025),"fff0ce")
				FacilityArt.boba_cup(n,Vector3(.4,.46,.35),"e2b4a3")
			else:
				Art.oval(n,Vector3(.46,.88,.04),Vector3(.24,.11,.21),"e9ae65")
		var bench when bench in Facilities.BENCHES:
			var paints: Array = {
				"Sage garden bench": ["627750","869b70","a4b487"],
				"Rose garden bench": ["916777","b27d8a","d49ba2"],
			}.get(bench,["807980","c5906e","deaa83"])
			for x in [-.16,.96]:
				Art.box(n,Vector3(x,.18,0),Vector3(.10,.34,.36),paints[0])
				Art.box(n,Vector3(x,.43,-.20),Vector3(.08,.52,.08),paints[0])
			Art.box(n,Vector3(.4,surface_height(name_)-.05,0),Vector3(1.53,.10,.47),paints[1])
			for y in [.51,.64]:
				Art.box(n,Vector3(.4,y,-.22),Vector3(1.53,.10,.08),paints[2])
		"Pond":
			Art.disc(n,Vector3(.4,.012,.4),Vector3(1.57,.10,1.54),"809d75")
			var pond := Art.disc(n,Vector3(.4,.065,.4),Vector3(1.42,.04,1.39),"9dcbd1")
			if not ghost:
				pond.material_override = Landscape.pond_water
			Landscape.draw_lilies(n,Vector3(.13,.094,.71),2)
			Landscape.draw_lilies(n,Vector3(.66,.094,.09),1)
		Facilities.BARBECUE:
			FacilityArt.barbecue(n,wide_grill)
		var fixture when fixture in Facilities.SLIME_STATIONS:
			preload("res://scripts/slime_fixtures.gd").draw(n,fixture)
		Facilities.SKATE_HIRE,Facilities.RINK_SNACK_BAR:
			SportsArt.rink_accessory(n,name_)
		Facilities.BREAD_DISPLAY:
			FacilityArt.draw(n,name_,wide_bread_display)
		"Teacher desk":
			FacilityArt.draw(n,name_)
			FacilityArt.draw_blackboard(n)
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
	if key.w in [2,3] and name_ in OPENINGS and item.size() > 2 and item[2] is bool and item[2]:
		Art.box(n,Vector3(0,(1.16+STORY_HEIGHT)/2,0),Vector3(.8,STORY_HEIGHT-1.16,.09),"efd5ab")
	if ghost:
		if name_ not in OPENINGS:
			for mesh: MeshInstance3D in n.find_children("*","MeshInstance3D",true,false):
				mesh.transparency = .42
	elif not thumbnail and not gate_open and (key.w in [1,2,3] or name_ in ["Water",Facilities.WARM_POOL]) and name_ not in RAMP_RISE and name_ not in WALKTHROUGH_DOORS + [Facilities.PAW_SCALE,Facilities.EXERCISE_MAT,Facilities.INSTRUCTOR_MAT] + SCOOTERS + Facilities.BINS + LIFTS + Christmas.WALL_DECOR + Landscape.NATURAL:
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
		if name_ == Facilities.LAUNDRY_BASKET:
			box.size = Vector3(.50,.43,.41)
			shape.position.y = .215
		if name_ in Facilities.BENCHES + ["Pond","Two-player cabinet"] + STANDS + Facilities.COUCHES:
			box.size = Vector3(1.48,.85,1.48 if name_ == "Pond" else .59)
			shape.position = Vector3(.4,.43,.4 if name_ == "Pond" else 0.0)
		elif name_ == Facilities.BARBECUE:
			box.size = Vector3(1.52 if wide_grill else .76,.90,.69)
			shape.position = Vector3(STEP/2 if wide_grill else 0.0,.45,0)
		elif name_ == "Picnic table":
			# The bench tiles double as the diners' walk-up spots.
			box.size = Vector3(.76,.60,.66)
			shape.position.y = box.size.y/2
		elif name_ == Facilities.BREAD_DISPLAY:
			box.size = Vector3(1.52 if wide_bread_display else .72,.99,.55)
			shape.position = Vector3(STEP/2 if wide_bread_display else 0.0,.495,0)
		elif name_ == Facilities.LONG_CAFE_TABLE:
			shape.position.z = 0.0
		elif name_ == Facilities.DOUBLE_STUDENT_DESK:
			box.size = Vector3(1.49,.433,.48)
			shape.position = Vector3.UP*box.size.y/2
		elif name_ == Facilities.SQUARE_CAFE_TABLE:
			box.size = Vector3(1.48,surface_height(name_),1.48)
			shape.position.y = box.size.y/2
		elif name_ == "Kiln":
			box.size = Vector3(1.48,1.21,1.48) if wide_kiln else Vector3(.70,1.05,.64)
			shape.position = Vector3.UP*box.size.y/2
		elif big_tv:
			box.size = Vector3(1.48,1.12,.59)
			shape.position.y = box.size.y/2
		elif name_ == Facilities.ESPRESSO_MACHINE:
			box.size = Vector3(.72,1.31,.60)
			shape.position = Vector3.UP*.655
		elif name_ in Facilities.SKINCARE_STATIONS:
			box.size = Vector3(.71,.86,.48)
			shape.position.z = -.08
		elif name_ == Facilities.SKINCARE_SHELF:
			box.size = Vector3(.75,1.24,.50)
			shape.position = Vector3(0,.62,-.035)
		elif name_ in Facilities.VANITIES:
			box.size = Vector3(.72,.68,.57)
			shape.position = Vector3.UP*.34
		elif name_ == "Movie screen":
			box.size = Vector3(STEP if item[3] > 1 else .64,.85,.33)
		elif name_ == Facilities.DRINKING_FOUNTAIN:
			box.size = Vector3(.74,.82,.64)
			shape.position.y = .41
		elif name_ == Facilities.CROP_BED:
			box.size = Vector3(1.48,.36,1.48)
			shape.position = Vector3(.4,.18,.4)
		elif name_ == Facilities.SCARECROW:
			box.size = Vector3(.78,1.17,.22)
			shape.position.y = box.size.y/2
		elif name_ == Facilities.SPA_TUB:
			var tub_shape := CylinderShape3D.new()
			tub_shape.radius = .78
			tub_shape.height = .49
			shape.shape = tub_shape
			shape.position = Vector3.UP*.245
		elif name_ == Signs.CUSTOM_GROUND:
			box.size = Vector3(.665,.86,.17)
			shape.position.y = .43
		elif name_ == Signs.A_FRAME:
			box.size = Vector3(.67,.77,.42)
			shape.position.y = .385
		elif EntranceSigns.designs.has(name_):
			box.size = Vector3(.52,1.12,.23)
			shape.position.y = .56
		elif Signs.designs.has(name_):
			box.size = Vector3(.30,.73,.15)
			shape.position.y = .365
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
		material.albedo_texture = POSTER_TEXTURES[TEXTURED_POSTERS.find(poster)]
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

func wallpaper_finish(pattern: String) -> StandardMaterial3D:
	if not wallpaper_materials.has(pattern):
		var index := PATTERNS.find(pattern)
		var tile := WALLPAPER.get_image().get_region(Rect2i((index % 5)*128,(index / 5)*144,128,144))
		tile.generate_mipmaps()
		var material := StandardMaterial3D.new()
		material.albedo_texture = ImageTexture.create_from_image(tile)
		material.roughness = .9
		wallpaper_materials[pattern] = material
	return wallpaper_materials[pattern]

func material_floor_finish(finish: String) -> StandardMaterial3D:
	if not material_floor_materials.has(finish):
		if material_floor_image == null:
			material_floor_image = MATERIAL_FLOOR_ATLAS.get_image()
		var index := MATERIAL_FLOORS.find(finish)
		var offset := Vector2i(index % FLOOR_ATLAS_COLUMNS,index / FLOOR_ATLAS_COLUMNS)*FLOOR_SWATCH_SIZE
		var tile := material_floor_image.get_region(Rect2i(offset,Vector2i.ONE*FLOOR_SWATCH_SIZE))
		tile.generate_mipmaps()
		var material := StandardMaterial3D.new()
		material.albedo_texture = ImageTexture.create_from_image(tile)
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		material.roughness = .57 if finish in TILE_FLOORS else .9
		material.set_meta("edge_color",tile.get_pixel(8,8).to_html(false))
		material_floor_materials[finish] = material
	return material_floor_materials[finish]

func material_wall_finish(finish: String) -> StandardMaterial3D:
	if not material_wall_materials.has(finish):
		if material_wall_image == null:
			material_wall_image = MATERIAL_WALL_ATLAS.get_image()
		var index := MATERIAL_WALLS.find(finish)
		var tile := material_wall_image.get_region(Rect2i((index % 8)*160,(index / 8)*184,160,184))
		tile.generate_mipmaps()
		var material := StandardMaterial3D.new()
		material.albedo_texture = ImageTexture.create_from_image(tile)
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		material.roughness = .48 if finish in TILED_WALLS else .88
		material.set_meta("edge_color",tile.get_pixel(8,8).to_html(false))
		material_wall_materials[finish] = material
	return material_wall_materials[finish]

func wall_surface(finish: String, upper_face := false) -> StandardMaterial3D:
	if finish not in MATERIAL_WALLS:
		if finish in PATTERNS and not upper_face:
			return wallpaper_finish(finish)
		return Art.material(wall_color(finish))
	var material := material_wall_finish(finish)
	if not upper_face:
		return material
	if not upper_wall_materials.has(finish):
		var upper_source := material_wall_finish("Lagoon mosaic tile") if finish == BORDERED_MOSAIC else material
		var upper: StandardMaterial3D = upper_source.duplicate()
		# Continue the texture above the lower face. Half walls continue the painted portion.
		var repeat_height := (STORY_HEIGHT-.92)/.92
		var painted := finish in HALF_WALLS
		upper.uv1_scale.y = 0.0 if painted else repeat_height
		upper.uv1_offset.y = .035 if painted else -repeat_height
		upper_wall_materials[finish] = upper
	return upper_wall_materials[finish]

func draw_wall(parent: Node3D, item: Array) -> void:
	var positive := wall_finish(item,1)
	var negative := wall_finish(item,-1)
	var tall: bool = item.size() > 2 and item.back() is bool and item.back()
	var height := STORY_HEIGHT if tall else .92
	var edge_color := wall_color(positive)
	if positive in MATERIAL_WALLS:
		edge_color = material_wall_finish(positive).get_meta("edge_color")
	Art.box(parent,Vector3(0,height/2,0),Vector3(.80,height,.09),edge_color).material_override = Art.clay_material(edge_color)
	if positive == negative and (positive in WALL_COLORS or is_custom_wall_paint(positive)):
		return
	for side in [-1,1]:
		add_wall_face(parent,wall_surface(wall_finish(item,side)),side,0.0,.92)
	if tall and (positive != negative or positive in MATERIAL_WALLS):
		for side in [-1,1]:
			add_wall_face(parent,wall_surface(wall_finish(item,side),true),side,.92,STORY_HEIGHT-.92)

func add_wall_face(parent: Node3D, material: StandardMaterial3D, side: int, bottom: float, height: float, depth := .0455) -> MeshInstance3D:
	var face := MeshInstance3D.new()
	face.mesh = wallpaper_face
	face.scale = Vector3(.8,height,1)
	face.position = Vector3(0,bottom+height/2,side*depth)
	face.rotation.y = PI if side == -1 else 0.0
	face.material_override = material
	parent.add_child(face)
	return face

## Visible solid parts, independent of intentionally simplified physics shapes.
## Keep mesh references so door animation, cutaways and visibility apply immediately.
func cosmetic_surfaces(key: Vector4i) -> Array:
	if cosmetic_surface_cache.has(key):
		return cosmetic_surface_cache[key]
	var surfaces := []
	if not nodes.has(key):
		return surfaces
	for mesh: MeshInstance3D in nodes[key].find_children("*","MeshInstance3D",true,false):
		# Curved arches and thin decals must not become solid AABB masks.
		if not (mesh.mesh is BoxMesh or mesh.mesh == Art.bevel or mesh.mesh is SphereMesh
				or mesh.mesh is CylinderMesh or mesh.has_meta("cosmetic_kind")):
			continue
		var material := mesh.get_active_material(0) as BaseMaterial3D
		if material != null and material.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		var bounds := mesh.get_aabb()
		if bounds.size.x*bounds.size.y*bounds.size.z < .00001:
			continue
		var kind: float = mesh.get_meta("cosmetic_kind",1.0)
		var top: float = mesh.get_meta("cosmetic_inner_radius",0.0)
		if mesh.mesh is SphereMesh:
			kind = 2.0
		elif mesh.mesh is CylinderMesh:
			var radius: float = maxf(mesh.mesh.top_radius,mesh.mesh.bottom_radius)
			if radius <= 0.0:
				continue
			kind = 3.0 + .1*mesh.mesh.bottom_radius/radius
			top = mesh.mesh.top_radius/radius
		surfaces.append({"mesh":weakref(mesh),"bounds":bounds,"kind":kind,"top":top})
	cosmetic_surface_cache[key] = surfaces
	return surfaces

func cosmetic_candidates(cell: Vector2i) -> Array:
	if cosmetic_candidate_cache.has(cell):
		return cosmetic_candidate_cache[cell]
	var candidates := []
	for x in range(-3,4):
		for z in range(-3,4):
			for layer in [1,2,3,4,5,COUNTERTOP_LAYER]:
				var key := Vector4i(0,cell.x+x,cell.y+z,layer)
				if nodes.has(key):
					candidates.append(key)
	cosmetic_candidate_cache[cell] = candidates
	return candidates
