extends RefCounted

const HOME := "Home"
const SHARED_LOBBY := "Shared lobby"
const OFFICE := "Office"
const OFFICE_DESK := "Office desk"
const GROCERY := "Grocery store"
const PRODUCE_DISPLAY := "Fruit and veg display"
const BAKERY_COUNTER := "Baked goods counter"
const GLASS_FRIDGE := "Glass-door grocery fridge"
const BUTCHER_COUNTER := "Butcher counter"
const GROCERY_DISPLAYS := [PRODUCE_DISPLAY,BAKERY_COUNTER,GLASS_FRIDGE,BUTCHER_COUNTER]
const GROCERY_BROWSING := ["Grocery shelf","Fridge"] + GROCERY_DISPLAYS
const SCHOOL := "School"
const DOUBLE_STUDENT_DESK := "Double student desk"
const POLICE := "Police station"
const MAKEUP := "Makeup shop"
const MAKEUP_CHAIR := "Salon chair"
const MAKEUP_COUNTER := "Makeup counter"
const SKINCARE := "Skincare shop"
const SKINCARE_SHELF := "Skincare product shelf"
const SKINCARE_STATIONS := ["Facial station","Pimple popping station","Face mask station",
	"Cream eye patch station","Serum station"]
const EXAM_TABLE := "Exam table"
const PAW_SCALE := "Paw-print scale"
const TOY_BASKET := "Waiting-room toy basket"
const STICKER_DISPENSER := "Sticker dispenser"
const EYE_CHART := "Capybara eye chart"
const XRAY_LIGHTBOX := "X-ray lightbox"
const CLINIC_WALL_DECOR := [EYE_CHART,XRAY_LIGHTBOX]
const CLINIC_FURNITURE := ["Supply trolley",PAW_SCALE,TOY_BASKET,STICKER_DISPENSER,"Frosted privacy screen"]
const OUTDOORS := "Outdoor space"
const DRINKING_FOUNTAIN := "Drinking fountain"
const DRINK_WATER := "Drink water"
const RESTAURANT := "Restaurant"
const CINEMA := "Cinema"
const CINEMA_SNACK_STAND := "Popcorn and drinks stand"
const CINEMA_BIN := "Rubbish bin"
const METAL_BIN := "Ribbed rubbish bin"
const SWING_BIN := "Swing-top rubbish bin"
const BINS := [CINEMA_BIN,METAL_BIN,SWING_BIN]
const SUSHI := "Sushi train"
const FISHING := "Fishing"
const LEGACY_MALL := "Mall"
const CLOTHES_SHOP := "Clothes shop"
const FITTING_BOOTH := "Fitting booth"
const TREE_POSE := "Pose by the tree"
const PRESENT_SHAKE := "Inspect a Christmas present"
const PICK_ORANGES := "Pick oranges"
const TRACK := ["Sushi belt straight","Sushi belt corner"]
const SUSHI_ROBOT := "Sushi delivery robot"
const DRINKS := "Drinks fridge"
const SERVICE_COUNTER := "Service counter"
const BUS_CART := "Bus cart"
const FERN := "Potted fern"
const VENUS := "Capybara Venus de Milo"
const HOME_DECOR := [VENUS,"Grandfather clock","Folding screen","Blue porcelain vase",
	"Blanket basket","Bonsai stand","Record cabinet"]
const SIDE_TABLE := "Side table"
const TABLE_VARIANTS := ["Round oak table","Farmhouse table","Terrazzo table","Bistro table","Glass-top table"]
const BISTRO_CHAIR := "Bistro chair"
const CHAIR_VARIANTS := ["Spindle chair","Rattan chair","Velvet chair",BISTRO_CHAIR,"Ladderback chair"]
const TABLETOP_HEIGHTS := {
	"Table": .62, SIDE_TABLE: .43, "Café table": .595, "Dining table": .595,
	"Picnic table": .5925, "Pottery worktable": .7675
}
const DELIVERY_DRONE := "Delivery drone"
const BOBA_CART := "Boba tea cart"
const FOUR_POSTER := "Four-poster bed"
const PRINCESS_BED := "Princess bed"
const RACECAR_BED := "Racecar bed"
const BUNK_BED := "Bunk bed"
const MUSHROOM_BUNK := "Mushroom bunk bed"
const ROCKET_BUNK := "Rocket bunk bed"
const SANDCASTLE_BUNK := "Sandcastle bunk bed"
const RAINBOW_BUNK := "Rainbow bunk bed"
const BUNK_BEDS := [BUNK_BED,MUSHROOM_BUNK,ROCKET_BUNK,SANDCASTLE_BUNK,RAINBOW_BUNK]
const UPPER_BUNK_SUFFIX := ":upper"
const UPPER_BUNK_RISE := .70
const CLOUD_BED := "Cloud bed"
const TREEHOUSE_BED := "Treehouse bed"
const BOAT_BED := "Boat bed"
const BLUE_IRON_BED := "Blue iron bed"
const TALL_BEDS := [FOUR_POSTER,TREEHOUSE_BED] + BUNK_BEDS
const BED_VARIANTS := ["Oak spindle bed","Rose upholstered bed","Lavender quilt bed",FOUR_POSTER,
	PRINCESS_BED,RACECAR_BED] + BUNK_BEDS + [CLOUD_BED,TREEHOUSE_BED,BOAT_BED]
const BEDS := ["Bed"] + BED_VARIANTS + [BLUE_IRON_BED]
const BATHTUB := "Bathtub"
const VANITY := "Bathroom vanity"
const VANITIES := ["Oak bathroom vanity","Sage bathroom vanity","Blush bathroom vanity"]
const SPA_TUB := "Four-capybara spa tub"
const BATHTUBS := ["Clawfoot tub","Cedar soaking tub","Terrazzo tub","Copper tub","Stone soaking tub",SPA_TUB]
const WASHER := "Washer"
const DRYER := "Dryer"
const LAUNDRY_BASKET := "Laundry basket"
const LAUNDRY_CAPACITY := 3
const WARDROBE := "Wardrobe"
const WARDROBES := ["Oak wardrobe","Sage wardrobe","Rose wardrobe"]
const LAUNDRY_APPLIANCES := [WASHER,DRYER]
const LAUNDRY_FIXTURES := LAUNDRY_APPLIANCES + [WARDROBE,LAUNDRY_BASKET]
const GLASS_DOOR_FRIDGE := "Glass-door fridge"
const FRIDGES := ["Fridge","Retro fridge","Futuristic fridge",GLASS_DOOR_FRIDGE,"Country fridge"]
const COUNTERS := ["Oak kitchen counter","Mint kitchen counter","Slate kitchen counter","Butcher-block counter","Marble kitchen counter"]
const FARMHOUSE_SINK := "Farmhouse sink"
const COUNTERTOP_SINKS := ["Stainless double sink","Stone kitchen sink"]
const SINKS := [FARMHOUSE_SINK] + COUNTERTOP_SINKS
const LAMPS := ["Pleated floor lamp","Arc floor lamp","Tripod lamp","Mushroom lamp","Reading lamp"]
const BENCHES := ["Bench","Sage garden bench","Rose garden bench"]
const LIGHTS := ["Globe light","Paper lantern light","Glass lantern","Star light","Bamboo light"]
const CEILING_LIGHTS := ["Flush mount","Pendant light","Track lights"]
const COUCH := "Couch"
const COUCHES := [COUCH,"Velvet couch","Modular couch","Rattan couch","Retro couch"]
const TV := "Television"
const TVS := [TV,"Retro television","Flat-screen television"]
const ROUND_RUGS := ["Braided jute rug","Daisy rug","Scalloped rose rug"]
const OVAL_RUGS := ["Blue medallion rug","Olive striped rug"]
const SHAG_RUG := "High-pile shag carpet"
const RUGS := ROUND_RUGS + OVAL_RUGS + [SHAG_RUG]
const RUNNERS := ["Oat herringbone runner","Terracotta stripe runner","Indigo diamond runner",
	"Sage check runner","Rose floral runner"]
const RUG_STYLES := RUGS + RUNNERS
const MOVIE_NIGHT := "Movie night"
const HOME_MEAL := "Home meal"
const KITCHEN_USE := {
	"Stand mixer":"Mix batter",
	"Toaster":"Make toast",
	"Home oven":"Bake cookies",
	"Air fryer":"Air-fry potato bites",
	"Microwave":"Warm a snack",
}
const KITCHEN_APPLIANCES := ["Stand mixer","Toaster","Home oven","Air fryer","Microwave"]
const COUNTERTOP_FIXTURES := KITCHEN_APPLIANCES + COUNTERTOP_SINKS
const BAKERY := "Bakery"
const LIBRARY := "Library"
const GARDEN := "Community garden"
const RECYCLING := "Recycling centre"
const BUS_DEPOT := "Bus depot"
const ROLLER_DOOR := "Roller door"
const RECYCLER := "Compost machine"
const FARM := "Farm"
const CROP_BED := "Vegetable bed"
const SCARECROW := "Scarecrow"
const FARM_PRODUCE := ["Tomatoes","Lettuce","Broccoli","Pumpkins","Beetroot"]
const CROPS := ["Carrots"] + FARM_PRODUCE
const ORANGES := "Oranges"
const ARCADE := "Arcade"
const MANDARIN_ROLL := "Mandarin Roll"
const PICNIC := "Picnic park"
const BARBECUE := "Barbecue"
const SLIME := "Slime Workshop"
const GLUE_PUMP := "Glue dispenser"
const SUPPLY_SHELF := "Slime supply shelf"
const FINISHED_SHELF := "Finished slime shelf"
const SLIME_SINK := "Slime wash station"
const SLIME_TV := "Slime tutorial TV"
const SLIME_STATIONS := [GLUE_PUMP,SUPPLY_SHELF,FINISHED_SHELF,SLIME_SINK,SLIME_TV]
const SLIME_BENCH := "Slime workbench"
const POTTERY := "Pottery studio"
const GYM := "Gym"
const EXERCISE_MAT := "Exercise mat"
const INSTRUCTOR_MAT := "Instructor mat"
const GYM_ACTIVITIES := ["Yoga","Aerobics","Weights","Dance"]
const SPRINGS := "Hot springs"
const PASTRIES := "Share pastries"
const WARM_POOL := "Warm pool"
const CHANGING_BOOTH := "Changing booth"
const TOWEL_RACK := "Towel rack"
const PLAYGROUND := "Playground"
const PLAY_EQUIPMENT_REQUIREMENT := "Play equipment"
const PLAY_EQUIPMENT := ["Slide","Stepping stones","Swings","Flying fox","Seesaw",
	"Capybara spring rider","Balance beam","Merry-go-round","Sandpit"]
const BASEBALL := "Baseball diamond"
const SOCCER := "Soccer pitch"
const TENNIS := "Tennis court"
const SWIMMING := "Lap pool"
const SKATING := "Roller skating rink"
const SKATE_HIRE := "Skate hire desk"
const RINK_SNACK_BAR := "Snack bar"
const RINK_ACCESSORIES := [SKATE_HIRE,RINK_SNACK_BAR]
const SPORTS := {
	BASEBALL:Vector2i(10,9), SOCCER:Vector2i(12,9), TENNIS:Vector2i(10,8), SWIMMING:Vector2i(7,12),
	SKATING:Vector2i(9,9),
}
const OUTDOOR_VENUES := [GARDEN,PICNIC,SPRINGS,PLAYGROUND,FARM,BASEBALL,SOCCER,TENNIS,SWIMMING,SKATING,BUS_DEPOT]
const LEISURE_VENUES := [BAKERY,LIBRARY,GARDEN,ARCADE,PICNIC,POTTERY,SPRINGS,PLAYGROUND,SLIME]
const BAKERY_MIXER := "Industrial mixer"
const DOUGH_TABLE := "Dough worktable"
const BREAD_DISPLAY := "Bread display"
const LEISURE_APPLIANCES := ["Bakery oven",BREAD_DISPLAY,BAKERY_MIXER,DOUGH_TABLE,"Takeaway counter","Return desk","Two-player cabinet","Claw machine",
	SLIME_BENCH,"Prize counter",MANDARIN_ROLL,"Pottery wheel","Kiln","Seed shed","Watering station",BARBECUE] + SLIME_STATIONS
const LEISURE_FURNITURE := ["Bookshelf","Reading chair","Story rug","Raised bed","Picnic table","Pottery worktable",
	"Pottery shelf",CHANGING_BOOTH,TOWEL_RACK]
const CAFE := "Café"
const LONG_CAFE_TABLE := "Café table (1×2)"
const CAFE_TABLE_STYLES := ["Café table","Oak café table","Terrazzo café table","Marble café table"]
const SQUARE_CAFE_TABLE := "Square café table (2×2)"
const CAFE_TABLES := CAFE_TABLE_STYLES + [SQUARE_CAFE_TABLE,LONG_CAFE_TABLE]
const ESPRESSO_MACHINE := "Espresso machine"
const CAKE_DISPLAY := "Cake display"
const TYPES := {
	HOME: {"fixtures":["Bed","Fridge",BATHTUB], "furniture":["Table",SIDE_TABLE,"Chair","Salon chair","Mirror","Pottery shelf",COUCH,VANITY] + TVS + RUGS + COUNTERS + SINKS + LAMPS + LIGHTS + KITCHEN_APPLIANCES + LAUNDRY_FIXTURES + HOME_DECOR},
	SHARED_LOBBY: {"finish":["Tile floor","Cream wall"], "fixtures":[], "furniture":["Bench",SIDE_TABLE]},
	GROCERY: {"fixtures":["Grocery shelf","Fridge","Register","Trolley return"], "furniture":GROCERY_DISPLAYS, "uniform":6, "role":"Grocer"},
	CLOTHES_SHOP: {"finish":["Rose floor","Cream wall"], "fixtures":["Clothes rack","Fitting mirror",FITTING_BOOTH,"Register"], "uniform":7, "role":"Shop assistant",
		"activity":"Try on clothes", "needs":["Boredom"]},
	CAFE: {"finish":["Oak herringbone","Sage wall"], "fixtures":[ESPRESSO_MACHINE,"Register","Café table","Chair"], "uniform":12, "role":"Barista",
		"furniture":["Fridge",CAKE_DISPLAY], "activity":"Have a café meal", "needs":["Friendship","Hunger"]},
	RESTAURANT: {"finish":["Cocoa floor","Cream wall"], "fixtures":["Range","Dining table","Chair",DRINKS,SERVICE_COUNTER,"Fridge"],
		"furniture":[BUS_CART,FITTING_BOOTH], "uniform":8, "role":"Chef",
		"activity":"Dine at the restaurant", "needs":["Friendship","Hunger"]},
	SCHOOL: {"finish":["Honey floor","Sky wall"], "fixtures":["Teacher desk","Student desk"], "uniform":9, "role":"Teacher",
		"activity":"Attend class", "needs":["Boredom","Friendship"]},
	POLICE: {"finish":["Slate floor","Ivory wall"], "fixtures":["Dispatch desk","Evidence locker"], "uniform":4, "extra":3, "role":"Police officer"},
	GYM: {"finish":["Lilac floor","Mint wall"], "fixtures":["Weights rack",EXERCISE_MAT,INSTRUCTOR_MAT], "uniform":10, "role":"Trainer", "furniture":[FITTING_BOOTH],
		"activity":"Work out", "needs":["Fitness"]},
	"Doctor": {"finish":["Mint terrazzo","Ivory wall"], "fixtures":["Waiting chair",EXAM_TABLE], "uniform":3, "extra":2, "role":"Doctor",
		"activity":"Get a check-up", "needs":["Health"], "furniture":CLINIC_FURNITURE},
	MAKEUP: {"finish":["Rose floor","Cream wall"], "fixtures":["Mirror",MAKEUP_CHAIR], "uniform":7, "role":"Makeup artist",
		"furniture":[MAKEUP_COUNTER,"Waiting chair"], "activity":"Get makeup and skin care", "needs":["Beauty","Skin care"]},
	SKINCARE: {"finish":["Mint terrazzo","Lilac wall"], "fixtures":SKINCARE_STATIONS,
		"furniture":["Waiting chair",SKINCARE_SHELF], "role":"Skincare attendant", "uniform":7,
		"activity":"Get a skincare treatment", "needs":["Skin care"]},
	CINEMA: {"finish":["Burgundy diamond carpet","Ivory wall"], "fixtures":["Ticket counter","Movie screen","Cinema seat"], "uniform":7,
		"furniture":[CINEMA_SNACK_STAND,CINEMA_BIN], "role":"Cinema attendant", "activity":"Watch a movie", "needs":["Boredom","Friendship"]},
	SUSHI: {"finish":["Ivory floor","Sage wall"], "fixtures":["Range","Sushi belt","Chair"], "uniform":8,
		"furniture":[SUSHI_ROBOT], "role":"Chef", "activity":"Eat at the sushi train", "needs":["Friendship","Hunger"]},
	BAKERY: {"finish":["Black-and-cream checkerboard","Cream wall"], "fixtures":["Bakery oven","Takeaway counter",BREAD_DISPLAY,BAKERY_MIXER,DOUGH_TABLE],
		"activity":"Pick up a baguette", "needs":["Hunger"], "role":"Baker", "uniform":8},
	LIBRARY: {"finish":["Oatmeal loop carpet","Sage wall"], "fixtures":["Return desk","Reading chair","Bookshelf","Story rug"],
		"activity":"Visit the library", "needs":["Boredom","Friendship"], "role":"Librarian", "uniform":7},
	GARDEN: {"fixtures":["Seed shed","Raised bed","Watering station"],
		"activity":"Tend the garden", "needs":["Boredom","Friendship"]},
	RECYCLING: {"finish":["Polished grey concrete","Mint wall"], "fixtures":[RECYCLER], "role":"Recycling collector", "uniform":2},
	BUS_DEPOT: {"fixtures":[], "role":"Bus driver", "uniform":7},
	FARM: {"fixtures":[CROP_BED], "furniture":[SCARECROW], "role":"Farmer"},
	ARCADE: {"finish":["Speckled graphite rubber","Lilac wall"], "fixtures":["Prize counter","Two-player cabinet","Claw machine"],
		"furniture":[MANDARIN_ROLL],
		"activity":"Play at the arcade", "needs":["Boredom","Friendship"]},
	PICNIC: {"fixtures":[BARBECUE,"Picnic table"], "furniture":["Tree"],
		"activity":"Have a barbecue picnic", "needs":["Friendship","Hunger"]},
	SLIME: {"finish":["Blush terrazzo","Slime droplets"], "fixtures":[SLIME_BENCH], "furniture":SLIME_STATIONS, "activity":"Make slime", "needs":["Boredom"]},
	POTTERY: {"finish":["Warm trowelled concrete","Cream wall"], "fixtures":["Kiln","Pottery wheel","Pottery worktable","Pottery shelf"], "furniture":[CINEMA_BIN],
		"activity":"Take a pottery class", "needs":["Boredom","Friendship"], "role":"Pottery teacher", "uniform":10},
	SPRINGS: {"fixtures":[FITTING_BOOTH,WARM_POOL,TOWEL_RACK],
		"activity":"Swim in the hot springs", "needs":["Tiredness","Friendship"]},
	PLAYGROUND: {"fixtures":PLAY_EQUIPMENT, "activity":"Play at the playground", "needs":["Boredom","Fitness"]},
	BASEBALL: {"fixtures":[], "furniture":[FITTING_BOOTH], "activity":"Play baseball"},
	SOCCER: {"fixtures":[], "furniture":[FITTING_BOOTH], "activity":"Play soccer"},
	TENNIS: {"fixtures":[], "furniture":[FITTING_BOOTH], "activity":"Play tennis"},
	SWIMMING: {"fixtures":[], "furniture":[FITTING_BOOTH], "activity":"Swim laps"},
	SKATING: {"fixtures":[], "furniture":RINK_ACCESSORIES + [FITTING_BOOTH], "activity":"Roller skate"},
	OFFICE: {"finish":["Ivory floor","Sky wall"], "fixtures":[OFFICE_DESK], "role":"Office worker", "uniform":0, "furniture":["Chair","Table"]},
}
const APPLIANCES := [RECYCLER,CAKE_DISPLAY,ESPRESSO_MACHINE,"Range","Evidence locker","Weights rack",DRINKS,"Ticket counter",CINEMA_SNACK_STAND,SERVICE_COUNTER,MAKEUP_COUNTER] + TRACK + [SUSHI_ROBOT] + LEISURE_APPLIANCES
const OTHER_VENUE_FURNITURE := ["Clothes rack","Fitting mirror",FITTING_BOOTH,"Dining table","Teacher desk","Student desk",DOUBLE_STUDENT_DESK,
	"Dispatch desk",EXERCISE_MAT,INSTRUCTOR_MAT,"Waiting chair",EXAM_TABLE,"Movie screen","Cinema seat",BUS_CART,CROP_BED,OFFICE_DESK,SKINCARE_SHELF] + LEISURE_FURNITURE + CLINIC_FURNITURE + SKINCARE_STATIONS
const FIXTURES := APPLIANCES + BINS + CAFE_TABLES + OTHER_VENUE_FURNITURE + PLAY_EQUIPMENT + [DRINKING_FOUNTAIN,VANITY]
const PUPIL_UNIFORM := 11
const STOCKED_MEAL_VENUES := [CAFE,RESTAURANT]
const MEAL_VENUES := [CAFE,RESTAURANT,SUSHI,PICNIC,BAKERY]

static func bed_ids(item: Array) -> Array[String]:
	var ids: Array[String] = [item[2] if item.size() > 2 else ""]
	if item[0] in BUNK_BEDS:
		ids.append(ids[0] + UPPER_BUNK_SUFFIX)
	return ids

static func bunk_rise(bed: String) -> float:
	return UPPER_BUNK_RISE if bed.ends_with(UPPER_BUNK_SUFFIX) else 0.0

static func fixture_kind(item: String) -> String:
	if item == CHANGING_BOOTH:
		return FITTING_BOOTH
	if item in BENCHES:
		return "Bench"
	if item == DOUBLE_STUDENT_DESK:
		return "Student desk"
	if item in BINS:
		return CINEMA_BIN
	if item == "Pastry display":
		return BREAD_DISPLAY
	if item in CAFE_TABLES:
		return "Café table"
	if item in TABLE_VARIANTS:
		return "Table"
	if item in CHAIR_VARIANTS:
		return "Chair"
	if item in BEDS:
		return "Bed"
	if item in FRIDGES:
		return "Fridge"
	if item in BATHTUBS:
		return BATHTUB
	if item in VANITIES:
		return VANITY
	if item in COUCHES:
		return COUCH
	if item in WARDROBES:
		return WARDROBE
	return item

static func rug_size(item: String) -> Vector2i:
	if item in RUNNERS:
		return Vector2i(1,3)
	return Vector2i(4,6) if item in OVAL_RUGS else Vector2i(4,4)
