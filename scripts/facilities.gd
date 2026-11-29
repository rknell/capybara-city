extends RefCounted

const HOME := "Home"
const OFFICE := "Office"
const OFFICE_DESK := "Office desk"
const GROCERY := "Grocery store"
const SCHOOL := "School"
const POLICE := "Police station"
const MAKEUP := "Makeup shop"
const MAKEUP_CHAIR := "Salon chair"
const MAKEUP_COUNTER := "Makeup counter"
const EXAM_TABLE := "Exam table"
const PAW_SCALE := "Paw-print scale"
const TOY_BASKET := "Waiting-room toy basket"
const STICKER_DISPENSER := "Sticker dispenser"
const EYE_CHART := "Capybara eye chart"
const XRAY_LIGHTBOX := "X-ray lightbox"
const CLINIC_WALL_DECOR := [EYE_CHART,XRAY_LIGHTBOX]
const CLINIC_FURNITURE := ["Supply trolley",PAW_SCALE,TOY_BASKET,STICKER_DISPENSER,"Frosted privacy screen"]
const OUTDOORS := "Outdoor space"
const RESTAURANT := "Restaurant"
const CINEMA := "Cinema"
const SUSHI := "Sushi train"
const FISHING := "Fishing"
const MALL := "Mall"
const TREE_POSE := "Pose by the tree"
const TRACK := ["Sushi belt straight","Sushi belt corner"]
const SUSHI_ROBOT := "Sushi delivery robot"
const DRINKS := "Drinks fridge"
const SERVICE_COUNTER := "Service counter"
const BUS_CART := "Bus cart"
const FERN := "Potted fern"
const SIDE_TABLE := "Side table"
const TABLE_VARIANTS := ["Round oak table","Farmhouse table","Terrazzo table","Bistro table","Glass-top table"]
const CHAIR_VARIANTS := ["Spindle chair","Rattan chair","Velvet chair","Bistro chair","Ladderback chair"]
const TABLETOP_HEIGHTS := {
	"Table": .62, SIDE_TABLE: .43, "Café table": .595, "Dining table": .595,
	"Picnic table": .5925, "Pottery worktable": .7675
}
const DELIVERY_DRONE := "Delivery drone"
const BOBA_CART := "Boba tea cart"
const BATHTUB := "Bathtub"
const BATHTUBS := ["Clawfoot tub","Cedar soaking tub","Terrazzo tub","Copper tub","Stone soaking tub"]
const WASHER := "Washer"
const DRYER := "Dryer"
const WARDROBE := "Wardrobe"
const WARDROBES := ["Oak wardrobe","Sage wardrobe","Rose wardrobe"]
const LAUNDRY_APPLIANCES := [WASHER,DRYER]
const LAUNDRY_FIXTURES := LAUNDRY_APPLIANCES + [WARDROBE]
const FRIDGES := ["Fridge","Retro fridge","Futuristic fridge","Glass-door fridge","Country fridge"]
const COUNTERS := ["Oak kitchen counter","Mint kitchen counter","Slate kitchen counter","Butcher-block counter","Marble kitchen counter"]
const FARMHOUSE_SINK := "Farmhouse sink"
const COUNTERTOP_SINKS := ["Stainless double sink","Stone kitchen sink"]
const SINKS := [FARMHOUSE_SINK] + COUNTERTOP_SINKS
const LAMPS := ["Pleated floor lamp","Arc floor lamp","Tripod lamp","Mushroom lamp","Reading lamp"]
const LIGHTS := ["Globe light","Paper lantern light","Glass lantern","Star light","Bamboo light"]
const COUCH := "Couch"
const COUCHES := [COUCH,"Velvet couch","Modular couch","Rattan couch","Retro couch"]
const TV := "Television"
const TVS := [TV,"Retro television","Flat-screen television"]
const ROUND_RUGS := ["Braided jute rug","Daisy rug","Scalloped rose rug"]
const OVAL_RUGS := ["Blue medallion rug","Olive striped rug"]
const RUGS := ROUND_RUGS + OVAL_RUGS
const MOVIE_NIGHT := "Movie night"
const HOME_MEAL := "Home meal"
const KITCHEN_USE := {
	"Stand mixer":"Mix batter",
	"Toaster":"Make toast",
	"Home oven":"Bake cookies",
	"Air fryer":"Air-fry potato bites",
}
const KITCHEN_APPLIANCES := ["Stand mixer","Toaster","Home oven","Air fryer"]
const COUNTERTOP_FIXTURES := KITCHEN_APPLIANCES + COUNTERTOP_SINKS
const BAKERY := "Bakery"
const LIBRARY := "Library"
const GARDEN := "Community garden"
const FARM := "Farm"
const CROP_BED := "Vegetable bed"
const FARM_PRODUCE := ["Tomatoes","Lettuce","Broccoli","Pumpkins","Beetroot"]
const CROPS := ["Carrots"] + FARM_PRODUCE
const ARCADE := "Arcade"
const PICNIC := "Picnic park"
const POTTERY := "Pottery studio"
const SPRINGS := "Hot springs"
const PASTRIES := "Share pastries"
const WARM_POOL := "Warm pool"
const PLAYGROUND := "Playground"
const PLAY_EQUIPMENT := ["Slide","Enclosed slide","Swings","Flying fox","Seesaw"]
const OUTDOOR_VENUES := [GARDEN,PICNIC,SPRINGS,PLAYGROUND,FARM]
const LEISURE_VENUES := [BAKERY,LIBRARY,GARDEN,ARCADE,PICNIC,POTTERY,SPRINGS,PLAYGROUND]
const LEISURE_APPLIANCES := ["Bakery oven","Pastry display","Takeaway counter","Return desk","Two-player cabinet","Claw machine",
	"Prize counter","Pottery wheel","Kiln","Seed shed","Watering station","Barbecue"]
const LEISURE_FURNITURE := ["Bookshelf","Reading chair","Story rug","Raised bed","Picnic table","Pottery worktable",
	"Pottery shelf","Changing booth","Towel rack"]
const TYPES := {
	HOME: {"fixtures":["Bed","Fridge",BATHTUB], "furniture":["Table",SIDE_TABLE,"Chair","Salon chair","Mirror","Pottery shelf",COUCH] + TVS + RUGS + COUNTERS + SINKS + LAMPS + LIGHTS + KITCHEN_APPLIANCES + LAUNDRY_FIXTURES},
	MALL: {"finish":["Ivory floor","Cream wall"], "fixtures":["Clothes rack","Fitting mirror"],
		"furniture":["Bench","Plant"], "activity":"Browse the mall", "needs":["Boredom"]},
	GROCERY: {"fixtures":["Grocery shelf","Fridge","Register","Trolley return"], "uniform":6, "role":"Grocer"},
	"Clothes shop": {"finish":["Rose floor","Cream wall"], "fixtures":["Clothes rack","Fitting mirror"], "uniform":7, "role":"Shop assistant",
		"activity":"Try on clothes", "needs":["Boredom"]},
	"Café": {"finish":["Ivory floor","Sage wall"], "fixtures":["Coffee counter","Café table","Fridge"], "uniform":12, "role":"Barista",
		"furniture":["Chair"], "activity":"Have a café meal", "needs":["Friendship","Hunger"]},
	RESTAURANT: {"finish":["Cocoa floor","Cream wall"], "fixtures":["Range","Dining table","Chair",DRINKS,SERVICE_COUNTER,"Fridge"],
		"furniture":[BUS_CART], "uniform":8, "role":"Chef",
		"activity":"Dine at the restaurant", "needs":["Friendship","Hunger"]},
	SCHOOL: {"finish":["Honey floor","Sky wall"], "fixtures":["Teacher desk","Student desk"], "uniform":9, "role":"Teacher",
		"activity":"Attend class", "needs":["Boredom","Friendship"]},
	POLICE: {"finish":["Slate floor","Ivory wall"], "fixtures":["Dispatch desk","Evidence locker"], "uniform":4, "extra":3, "role":"Police officer"},
	"Gym": {"finish":["Lilac floor","Mint wall"], "fixtures":["Weights rack","Exercise mat"], "uniform":10, "role":"Trainer",
		"activity":"Work out", "needs":["Fitness"]},
	"Doctor": {"finish":["Tile floor","Ivory wall"], "fixtures":["Waiting chair",EXAM_TABLE], "uniform":3, "extra":2, "role":"Doctor",
		"activity":"Get a check-up", "needs":["Health"], "furniture":CLINIC_FURNITURE},
	MAKEUP: {"finish":["Rose floor","Cream wall"], "fixtures":["Mirror",MAKEUP_CHAIR], "uniform":7, "role":"Makeup artist",
		"furniture":[MAKEUP_COUNTER], "activity":"Get makeup and skin care", "needs":["Beauty","Skin care"]},
	CINEMA: {"finish":["Slate floor","Ivory wall"], "fixtures":["Ticket counter","Movie screen","Cinema seat"], "uniform":7,
		"role":"Cinema attendant", "activity":"Watch a movie", "needs":["Boredom","Friendship"]},
	SUSHI: {"finish":["Ivory floor","Sage wall"], "fixtures":["Range","Sushi belt","Chair"], "uniform":8,
		"furniture":[SUSHI_ROBOT], "role":"Chef", "activity":"Eat at the sushi train", "needs":["Friendship","Hunger"]},
	BAKERY: {"finish":["Honey floor","Cream wall"], "fixtures":["Bakery oven","Takeaway counter","Pastry display"],
		"activity":"Pick up pastries", "needs":["Hunger"], "role":"Baker", "uniform":8},
	LIBRARY: {"finish":["Oak floor","Sage wall"], "fixtures":["Return desk","Reading chair","Bookshelf","Story rug"],
		"activity":"Visit the library", "needs":["Boredom","Friendship"], "role":"Librarian", "uniform":7},
	GARDEN: {"fixtures":["Seed shed","Raised bed","Watering station"],
		"activity":"Tend the garden", "needs":["Boredom","Friendship"]},
	FARM: {"fixtures":[CROP_BED], "role":"Farmer"},
	ARCADE: {"finish":["Slate floor","Lilac wall"], "fixtures":["Prize counter","Two-player cabinet","Claw machine"],
		"activity":"Play at the arcade", "needs":["Boredom","Friendship"]},
	PICNIC: {"fixtures":["Barbecue","Picnic table"], "furniture":["Tree"],
		"activity":"Have a barbecue picnic", "needs":["Friendship","Hunger"]},
	POTTERY: {"finish":["Cocoa floor","Cream wall"], "fixtures":["Kiln","Pottery wheel","Pottery worktable"], "furniture":["Pottery shelf"],
		"activity":"Take a pottery class", "needs":["Boredom","Friendship"], "role":"Pottery teacher", "uniform":10},
	SPRINGS: {"fixtures":["Changing booth",WARM_POOL,"Towel rack"],
		"activity":"Soak in the hot springs", "needs":["Tiredness","Friendship"]},
	PLAYGROUND: {"fixtures":PLAY_EQUIPMENT, "activity":"Play at the playground", "needs":["Boredom"]},
	OFFICE: {"finish":["Ivory floor","Sky wall"], "fixtures":[OFFICE_DESK], "role":"Office worker", "uniform":0, "furniture":["Chair","Table"]},
}
const APPLIANCES := ["Coffee counter","Range","Evidence locker","Weights rack",DRINKS,"Ticket counter",SERVICE_COUNTER,MAKEUP_COUNTER] + TRACK + [SUSHI_ROBOT] + LEISURE_APPLIANCES
const FURNITURE := ["Clothes rack","Fitting mirror","Café table","Dining table","Teacher desk","Student desk",
	"Dispatch desk","Exercise mat","Waiting chair",EXAM_TABLE,"Movie screen","Cinema seat",BUS_CART,CROP_BED,OFFICE_DESK] + LEISURE_FURNITURE + CLINIC_FURNITURE
const FIXTURES := APPLIANCES + FURNITURE + PLAY_EQUIPMENT
const PUPIL_UNIFORM := 11
const STOCKED_MEAL_VENUES := ["Café",RESTAURANT]
const MEAL_VENUES := ["Café",RESTAURANT,SUSHI,PICNIC,BAKERY]

static func fixture_kind(item: String) -> String:
	if item in TABLE_VARIANTS:
		return "Table"
	if item in CHAIR_VARIANTS:
		return "Chair"
	if item in FRIDGES:
		return "Fridge"
	if item in BATHTUBS:
		return BATHTUB
	if item in COUCHES:
		return COUCH
	if item in WARDROBES:
		return WARDROBE
	return item

static func rug_size(item: String) -> Vector2i:
	return Vector2i(4,6) if item in OVAL_RUGS else Vector2i(4,4)
