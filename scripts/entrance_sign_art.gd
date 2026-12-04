extends RefCounted

const Art = preload("res://scripts/toy_art.gd")
const Signs = preload("res://scripts/sign_art.gd")
const F = Signs.Facilities

# Catalogue name, sign silhouette, face and trim colors, and optional emblem.
const OPTIONS := {
	F.HOME: [["Little Cottage","roof","ff9b42","ffe159"],["Welcome Bloom","flower","f7509b","ffe15a","heart"],["Garden Gate","arch","39ac79","f9e66e"]],
	F.SHARED_LOBBY: [["Front Entry","arch","238b91","f6e7bb"],["Residents’ Entrance","plaque","526cb1","ffe79d","key"],["Lift Entrance","arrow","7953b5","c3ecf0"]],
	Signs.APARTMENTS: [["Skyline","skyline","428bfd","fff178"],["Lobby Light","arch","9b62ec","72edee","key"],["City Blocks","ticket","ee65a5","ffee79"]],
	F.LEGACY_MALL: [["Shopping Bag","bag","f13998","ffe867"],["Grand Galleria","arch","8054df","ffdd69"],["Shop Hop","burst","ed6239","ffdc55","gift"]],
	F.GROCERY: [["Fresh Cart","plaque","1bad78","e9fa78"],["Market Basket","basket","ff8545","fcec62","apple"],["Produce Patch","leaf","70bd35","fcf28a","apple"]],
	"Clothes shop": [["Dress-Up Rail","hanger","b969eb","ffdf7a"],["Pocket Boutique","shield","f45b9e","fff28d","heart"],["Button Box","round","6465e7","6ef0eb","button"]],
	"Café": [["Coffee Cup","mug","f47e43","fff186"],["Morning Brew","round","1f9e99","ffe775","sun"],["Sweet Corner","arch","e65e99","fce4a0"]],
	F.RESTAURANT: [["Dinner Plate","round","ef6544","fce45a"],["Chef’s Menu","arch","1d9f83","fee5a0","chef"],["Supper Club","ticket","9465db","ffc861"]],
	F.SCHOOL: [["Schoolhouse","roof","3e88e4","ffe566"],["Class Bell","bell","f77930","ffe985","bell"],["Learning Rainbow","arch","9059e2","8df1e9","pencil"]],
	F.POLICE: [["Officer’s Shield","shield","1576e9","ffd949","police_star"],["Station Beacon","beacon","194dbe","5eedff","police_lights"],["Patrol Badge","badge","287eff","ffee65","badge_shield"]],
	"Gym": [["Lift Club","barbell","7d4bf1","84f465"],["Training Track","round","ff7534","f8fa83","bolt"],["Power Up","burst","e84d8e","75f1ef"]],
	"Doctor": [["Stethoscope Clinic","arch","13acb5","86f6e0","stethoscope"],["First Aid Pillar","cross","ef597d","ffedaa","medical_cross"],["Heartbeat Practice","heart","5b77ee","b7f0ff","pulse"]],
	F.MAKEUP: [["Lipstick Studio","lipstick","ec4398","ffc5e2"],["Vanity Mirror","oval","9755e9","ffe398","sparkles"],["Blush Compact","round","f26b77","ffd2fa","heart"]],
	F.SKINCARE: [["Dewdrop Spa","drop","398878","d4f4b3","droplet"],["Peach Glow","oval","c76c77","ffe2ab","sparkles"],["Botanical Facial","leaf","74924f","fff1b7","sun"]],
	F.CINEMA: [["Now Showing","ticket","7549d2","ffdb61"],["Popcorn Palace","basket","ef514b","fff383","popcorn"],["Premiere Star","badge","3c5ddd","ffe46b","film_play"]],
	F.SUSHI: [["Maki Stop","round","239e8f","fff070"],["Sushi Express","train","ef5a54","ffea7b","train"],["Chopstick Club","plaque","9568df","ffced6","chopsticks"]],
	F.BAKERY: [["Butter Croissant","arch","f58e29","fff074"],["Loaf & Crumb","loaf","f46b59","ffe27f","bread"],["Cupcake Window","basket","df5fbd","fff185","cupcake"]],
	F.LIBRARY: [["Open Book","book","2eaa9b","ffed8d"],["Story Nook","arch","9465d6","ffe484","moon"],["Bookworm","round","428ce3","bdf481","worm"]],
	F.GARDEN: [["Growing Together","leaf","55b548","e8fb72"],["Sunflower Patch","flower","f7aa22","ffff88","sun"],["Water & Grow","mug","28a4d9","c2f781","watering_can"]],
	F.FARM: [["Red Barn","roof","e74b46","ffd760"],["Harvest Basket","basket","f48a30","f8eb69","carrot"],["Orchard Gate","arch","59af52","f4f684","apple"]],
	F.ARCADE: [["Player One","controller","7253e6","84f4ed"],["Bonus Round","burst","ec459f","ffeb5c","bolt"],["Prize Portal","ticket","306de8","82f472","gift"]],
	F.PICNIC: [["Picnic Basket","basket","e96054","ffeb83"],["Sunny Blanket","flower","42b994","fceb71","sun"],["Grill Spot","round","f77b3b","fff295","grill"]],
	F.SLIME: [["Jelly Drop","drop","87c5aa","fcdfb2","sparkles"],["Bubble Batch","round","c09acc","f5d5a1","heart"],["Sprinkle Scoop","basket","f290ab","f9e799","sparkles"]],
	F.POTTERY: [["Clay Vase","vase","e17959","ffe093"],["Kiln House","arch","b661d5","fbe978","flame"],["Spinning Wheel","round","4baea1","ffe68d","wheel"]],
	F.SPRINGS: [["Steam & Soak","cloud","27b4c5","cff8ac"],["Spa Drop","drop","6775e5","aef4f8","droplet"],["Sunset Baths","oval","ef8073","ffe183","sun"]],
	F.PLAYGROUND: [["Swing Set","arch","319ae6","ffdf56"],["Playtime Pop","burst","f4609b","f7ee75","sparkles"],["Sunny Slide","cloud","61bb4b","ffee73","slide"]],
	F.OFFICE: [["Briefcase","bag","4784e4","a9ecef"],["Office Hours","round","8a63e3","fff17a","clock"],["Workplace Wayfinder","arrow","25ae9d","f5f673"]],
	F.RECYCLING: [["Second Spring","leaf","397b55","e8f0a1","watering_can"],["Sorting Shed","roof","2a8e8b","b8eecc"],["Compost Loop","round","ad663c","f6d597"]],
	F.BUS_DEPOT: [["Depot Stop","arrow","29669c","fff0ab","train"],["City Shuttle","ticket","b0405e","ffc8a1"],["Last Stop","arch","5c479e","e5deff","clock"]],
	F.BASEBALL: [["Home Plate","shield","9f4a37","ffe5a8"],["Dugout","roof","4f6c40","e9ebbb"],["Big Inning","round","477e9a","d9f1ff","sun"]],
	F.SOCCER: [["Kickoff","shield","477241","e5f5a6"],["Match Day","ticket","b34746","ffe2a9"],["Touchline","arrow","307d79","d0f5e8"]],
	F.TENNIS: [["Match Point","oval","426b3d","e6fa9b"],["Centre Court","plaque","6b5396","eccdff"],["First Serve","arch","ae683c","ffe4a8","sun"]],
	F.SWIMMING: [["Lane Lines","plaque","286a9f","dcf7ff","droplet"],["Splash Club","drop","287c88","b8f9dd"],["Poolside","arch","bb624b","ffedb3","sun"]],
	F.SKATING: [["Roll With It","burst","ad426f","fdd1ee","sparkles"],["Rink Ticket","ticket","4b529c","f3d2ff"],["Skate Night","round","4a7d82","c5f7ed","moon"]],
	Signs.FISHING_POND: [["Catch of the Day","fish","2c9ddb","b8f475"],["Pond Float","round","eb7650","fff28f","bobber"],["Fishing Dock","arrow","4975d8","a3edec","fish_hook"]],
}

# Silhouette coordinates trace the outside edge in sign-local space.
const CUTS := {
	"roof": [-1,-.87, 1,-.87, 1,.30, 0,1, -1,.30],
	"skyline": [-1,-.91, 1,-.91, 1,.56, .60,.56, .60,1, -.18,1, -.18,.73, -.63,.73, -.63,.39, -1,.39],
	"arch": [-1,-.87, 1,-.87, 1,.28, .87,.62, .56,.87, 0,1, -.56,.87, -.87,.62, -1,.28],
	"ticket": [-1,-.72, -.78,-.72, -.78,-.92, .78,-.92, .78,-.72, 1,-.72, 1,-.20, .83,0, 1,.20, 1,.72, .78,.72, .78,.92, -.78,.92, -.78,.72, -1,.72, -1,.20, -.83,0, -1,-.20],
	"bag": [-1,-.90, 1,-.90, .83,.61, .45,.61, .31,.97, -.31,.97, -.45,.61, -.83,.61],
	"outline": [-1,-.67, -.80,-.88, .80,-.88, 1,-.67, 1,.67, .80,.88, -.80,.88, -1,.67],
	"basket": [-.72,-.88, .72,-.88, .97,.43, .78,.62, .48,.62, .35,.95, -.35,.95, -.48,.62, -.78,.62, -.97,.43],
	"leaf": [-.88,-.72, -.36,-.94, .42,-.80, .93,-.34, 1,.82, .40,.98, -.31,.80, -.83,.40, -1,-.19],
	"hanger": [-1,-.88, 1,-.88, 1,.10, .16,.68, .28,.94, -.18,1, -.27,.78, -.13,.62, -1,.10],
	"shield": [0,-1, .53,-.78, .87,-.35, 1,.72, .52,.92, 0,.82, -.52,.92, -1,.72, -.87,-.35, -.53,-.78],
	"mug": [-.96,-.60, -.72,-.91, .50,-.91, .71,-.57, 1,-.30, 1,.49, .82,.70, .65,.70, .65,.91, -.96,.91],
	"bell": [-1,-.76, -.41,-.76, -.31,-.96, .31,-.96, .41,-.76, 1,-.76, 1,-.44, .74,-.25, .65,.62, .35,.95, -.35,.95, -.65,.62, -.74,-.25, -1,-.44],
	"beacon": [-1,-.86, 1,-.86, 1,.22, .82,.22, .70,.77, .50,.96, -.50,.96, -.70,.77, -.82,.22, -1,.22],
	"cross": [-.87,-.88, .87,-.88, 1,-.64, 1,.20, .65,.20, .65,.80, .43,1, -.43,1, -.65,.80, -.65,.20, -1,.20, -1,-.64],
	"heart": [0,-1, .56,-.72, .91,-.25, 1,.28, .82,.75, .48,.96, 0,.70, -.48,.96, -.82,.75, -1,.28, -.91,-.25, -.56,-.72],
	"barbell": [-1,-.63, -.84,-.63, -.84,-.82, -.61,-.82, -.61,-.90, .61,-.90, .61,-.82, .84,-.82, .84,-.63, 1,-.63, 1,.67, .84,.67, .84,.89, .59,.89, .59,.70, -.59,.70, -.59,.89, -.84,.89, -.84,.67, -1,.67],
	"lipstick": [-.85,-.87, .85,-.87, 1,-.58, 1,.42, .62,.42, .62,.67, .30,.97, -.37,.79, -.54,.48, -1,.48, -1,-.59],
	"train": [-1,-.67, -.82,-.90, -.09,-.90, -.04,-.75, .53,-.75, .60,-.90, .87,-.90, 1,-.64, 1,.26, .47,.26, .47,.91, -.25,.91, -.46,.72, -.46,.28, -.83,.28, -.83,.57, -1,.57],
	"loaf": [-1,-.87, 1,-.87, 1,.38, .87,.70, .58,.86, -.58,.86, -.87,.70, -1,.38],
	"book": [0,-.76, .41,-.91, 1,-.81, 1,.78, .52,.88, 0,.71, -.52,.88, -1,.78, -1,-.81, -.41,-.91],
	"controller": [-1,-.59, -.80,-.92, -.57,-.81, -.37,-.64, .37,-.64, .57,-.81, .80,-.92, 1,-.59, .95,.42, .76,.83, .48,.96, -.48,.96, -.76,.83, -.95,.42],
	"vase": [-.55,-.90, .55,-.90, .93,-.52, .93,.27, .58,.60, .58,.91, -.58,.91, -.58,.60, -.93,.27, -.93,-.52],
	"cloud": [-.70,-.87, .70,-.87, .97,-.64, 1,.31, .82,.66, .58,.60, .33,.93, -.06,.99, -.31,.71, -.60,.83, -.89,.58, -1,.24, -.98,-.62],
	"drop": [-.56,-.90, .56,-.90, .95,-.48, .98,.06, .70,.49, 0,1, -.70,.49, -.98,.06, -.95,-.48],
	"arrow": [-1,-.73, .54,-.73, 1,-.03, .54,.71, -1,.71, -.89,.49, -.89,-.49],
	"fish": [-1,.04, -.63,-.61, -.02,-.87, .54,-.59, 1,-.82, .92,-.15, 1,.65, .54,.42, -.02,.89, -.63,.64],
}
const ICONS := {
	"police_lights": [[0,6,8,6],[1,5.8,1.5,2,2.5,1,5.5,1,6.5,2,7,5.8],[4,1,4,6],[.3,1.8,0,.9],[7.7,1.8,8,.9]],
	"badge_shield": [[4,.4,1.2,1.5,1.7,5,4,7.7,6.3,5,6.8,1.5,4,.4],[4,2,4,5.8],[2.6,3.9,5.4,3.9]],
	"stethoscope": [[1,.6,.6,2,.9,3.6,1.7,4.5,3.2,4.5,4,3.6,4.4,2,4,.6],[2.5,4.5,2.5,6.4,3.2,7.4,4.8,7.6,6,6.8,6.2,4.9],[6.2,4.9,5.4,4.5,5,3.7,5.4,2.9,6.2,2.5,7,2.9,7.5,3.7,7,4.5,6.2,4.9]],
	"pulse": [[0,4,1.7,4,2.8,2,3.7,6.7,4.9,1,6,4,8,4]],
	"key": [[2.4,1,4,2.3,4,4,2.4,5.3,.9,4,.9,2.3,2.4,1],[4,3.4,8,3.4,8,5.5],[6,3.4,6,5]],
	"gift": [[.6,3,7.4,3,7.4,7.6,.6,7.6,.6,3],[4,7.6,4,2.8,1.4,2.2,1.4,1,2.3,.5,4,2.8,5.7,.5,6.6,1,6.6,2.2,4,2.8]],
	"apple": [[4,2,2.6,1.7,1.1,2.2,.6,3.9,1.2,6.4,2.6,7.4,4,6.9,5.4,7.4,6.8,6.4,7.4,3.9,6.9,2.2,5.4,1.7,4,2,4.6,.4,6,.2]],
	"button": [[2,2,2.7,2],[5.3,2,6,2],[2,6,2.7,6],[5.3,6,6,6],[2.5,2,5.7,6],[5.7,2,2.5,6]],
	"chef": [[1.6,5.3,1.6,7,6.4,7,6.4,5.3,7.5,4,7.2,2.4,6.1,1.8,5,2,4,.6,3,2,1.9,1.8,.8,2.4,.5,4,1.6,5.3,6.4,5.3]],
	"bell": [[1,5.7,1.8,4.6,2,2.5,3,1.4,5,1.4,6,2.5,6.2,4.6,7,5.7,1,5.7],[3.2,7,4,7.5,4.8,7]],
	"pencil": [[1,6.9,1.6,4.1,5.7,.4,7.6,2.4,3.5,6.4,1,6.9],[1.6,4.1,3.5,6.4],[4.9,1.4,6.8,3.4]],
	"bolt": [[4,.4,1,4.7,3.6,4.7,2.8,7.8,7.3,3.2,4.7,3.2,5.6,.4,4,.4]],
	"sparkles": [[2.6,.7,3.3,2.6,5.2,3.4,3.3,4.1,2.6,6,1.9,4.1,0,3.4,1.9,2.6,2.6,.7],[6.1,4.2,6.1,7.5],[4.5,5.9,7.7,5.9]],
	"popcorn": [[1.5,2.7,2.5,7.5,5.5,7.5,6.5,2.7,1.5,2.7,1.1,1.7,1.7,.6,3,.6,4,1.4,4.7,.5,6.1,.7,6.8,1.7,6.5,2.7],[3.2,3,3.5,7.2],[4.8,3,4.5,7.2]],
	"film_play": [[.5,1.4,7.5,1.4,7.5,6.6,.5,6.6,.5,1.4],[3,2.5,5.5,4,3,5.5,3,2.5]],
	"train": [[1,6.3,1,1.3,7,1.3,7,6.3,1,6.3],[1,4,7,4],[2,6.4,1.4,7.6],[6,6.4,6.6,7.6],[2.5,5.1,2.7,5.1],[5.3,5.1,5.5,5.1]],
	"chopsticks": [[1,7.1,7.6,.8],[3.2,7.7,7.8,2.5],[0,7.8,6.8,7.8]],
	"bread": [[.6,5.9,.6,4,1.6,2.5,3.4,1.6,6.2,1.6,7.4,2.8,7.4,5.9,.6,5.9],[2.3,2.4,3,3.9],[4.2,1.8,5,3.5],[6,1.8,6.8,3.3]],
	"cupcake": [[1.4,4,2.1,7.4,5.9,7.4,6.6,4,1.4,4,1.3,2.8,2.6,2,3,1,4,.5,5,1,5.4,2,6.7,2.8,6.6,4],[3.4,4.3,3.6,7],[4.6,4.3,4.4,7]],
	"moon": [[5.1,.6,2.7,1.2,1.3,3.2,1.7,5.7,3.5,7.3,6.1,7.1,7.1,5.8,5.1,5.7,3.9,4.4,3.8,2.6,5.1,.6]],
	"worm": [[.2,6.3,1.4,4.9,2.5,4.8,3.8,6.3,5.2,6.4,6.4,5.4,6.4,2.7,7.3,1.6,7.8,2.5],[6.8,2.9,7.6,2.9],[1,7.5,7.5,7.5]],
	"watering_can": [[1.7,3.7,5.8,3.7,5.4,7.1,2.1,7.1,1.7,3.7,.5,3.7,.4,5.4,2,6.1],[5.6,5.5,7.9,2.9],[6.8,2.9,7.9,3.9],[2.5,2.5,3.5,1,4.5,1,5.3,2.5]],
	"carrot": [[1,7.6,2.3,3.5,3.9,2.2,5.1,2.5,5.7,3.7,4.6,5.2,1,7.6],[4.6,2.4,5.1,.8],[5.4,2.7,7.4,1.7],[2.4,4,3.6,4.8]],
	"grill": [[.6,3.5,7.4,3.5,6.5,5.6,5.4,6.2,2.6,6.2,1.5,5.6,.6,3.5],[2.9,6.2,2,7.8],[5.1,6.2,6,7.8],[2,2.5,2.7,1.6,2,.6],[4,2.5,4.7,1.6,4,.6]],
	"flame": [[4.1,.2,2.1,3.5,1.5,5,1.9,6.8,4,7.8,6.1,6.8,6.5,5,5.7,3.9,4.8,4.4,4.9,2.2,4.1,.2]],
	"wheel": [[1,4,7,4],[2.4,4.2,2.9,6.7,5.1,6.7,5.6,4.2],[2.2,7.6,5.8,7.6],[2.8,3.8,2,1.1,6,1.1,5.2,3.8]],
	"droplet": [[4,.3,1.7,3.6,1.2,5,1.8,6.6,3.3,7.6,4.7,7.6,6.2,6.6,6.8,5,6.3,3.6,4,.3]],
	"slide": [[0,7.2,2.1,1,4.1,1,6.6,6.3,8,6.3],[.5,5.8,2,5.8],[1.1,4.4,2.7,4.4],[1.7,3,3.2,3]],
	"clock": [[4,1.5,4,4,5.9,5.2],[4,.4,4.2,.4],[4,7.6,4.2,7.6],[.4,4,.6,4],[7.4,4,7.6,4]],
	"bobber": [[4,.3,4,2],[2.1,2.8,4,2,5.9,2.8,6.4,4.8,5.5,6.2,2.5,6.2,1.6,4.8,2.1,2.8],[1.7,4.7,6.3,4.7],[.5,7.3,7.5,7.3]],
	"fish_hook": [[4,1,5.1,1.8,4,2.6,2.9,1.8,4,1,4,6.3,3.2,7.4,1.9,7.4,1,6.7,1,5.1,2.1,6]],
}

const PLACARD_SUFFIX := " placard"

static var designs := {}
static var placards := {}
static var options_by_venue := {}
static var meshes := {}
static var paints := {}
static var lettering := FontVariation.new()

static func _static_init() -> void:
	lettering.variation_embolden = .65
	for venue: String in OPTIONS:
		var options := []
		for i in OPTIONS[venue].size():
			var spec: Array = OPTIONS[venue][i]
			var name: String = spec[0]
			designs[name] = {"venue":venue,"shape":spec[1],"paint":spec[2],"trim":spec[3],
				"icon":spec[4] if spec.size() > 4 else "", "stand":i}
			options.append(name)
			placards[name+PLACARD_SUFFIX] = name
		options_by_venue[venue] = options

static func draw(parent: Node3D, entry: String, wall_face := -1, caption := "") -> void:
	var design: Dictionary = designs[entry]
	var paint: String = design.paint
	var trim: String = design.trim
	var shade := Color(paint).darkened(.44).to_html(false)
	var mounted := wall_face >= 0
	var facing := 1 if wall_face == 0 else -1
	var height: float = .59 if mounted else [.85,.95,.75][design.stand]
	var center := Vector3(0,height,.091*facing if mounted else 0.0)
	if not mounted:
		var posts: Array = [[-.22,.22],[0.0],[-.205,.205]][design.stand]
		for x: float in posts:
			Art.box(parent,Vector3(x,height*.43,0),Vector3(.068,height*.86,.081),shade)
			Art.box(parent,Vector3(x,.028,0),Vector3(.155,.056,.17),shade)
			Art.box(parent,Vector3(x,.073,0),Vector3(.084,.056,.095),trim)

	plate(parent,design.shape,center,Vector2(.375,.326),.09,shade)
	for face: int in ([facing] if mounted else [-1,1]):
		plate(parent,design.shape,center+Vector3(0,0,.052*face),Vector2(.361,.312),.028,trim)
		plate(parent,design.shape,center+Vector3(0,0,.071*face),Vector2(.326,.278),.016,paint)
		var icon_at := center+Vector3(-.025*face if design.shape == "arrow" else 0.0,.095,.087*face)
		var icon: String = design.icon
		plate(parent,"round",icon_at,Vector2(.145,.132),.012,shade)
		if icon in ["police_star","medical_cross","heart","sun"]:
			var shape: String = {"police_star":"star","medical_cross":"plus","heart":"heart","sun":"burst"}[icon]
			plate(parent,shape,icon_at+Vector3(0,0,.011*face),Vector2(.104,.100),.015,trim)
			if icon == "police_star" or icon == "sun":
				plate(parent,"round",icon_at+Vector3(0,0,.022*face),Vector2(.036,.036),.010,"fff8d9")
		elif icon == "police_lights":
			for light in [[-.049,"ff686a"],[.049,"57e9ff"]]:
				var lamp := icon_at+Vector3(light[0]*face,-.005,.012*face)
				plate(parent,"outline",lamp,Vector2(.045,.032),.017,light[1])
			draw_icon(parent,icon_at+Vector3(0,0,.025*face),face,ICONS[icon],"fff8e7")
		else:
			draw_icon(parent,icon_at+Vector3(0,0,.012*face),face,ICONS.get(icon,Signs.VENUES[design.venue][2]),"fff8e7")
		var nameplate := center+Vector3(-.015*face if design.shape == "arrow" else 0.0,-.146,.088*face)
		plate(parent,"outline",nameplate,Vector2(.301,.102),.025,shade)
		plate(parent,"outline",nameplate+Vector3(0,0,.015*face),Vector2(.282,.086),.017,"fff6db")
		var title := caption
		if title.is_empty():
			title = Signs.VENUES[design.venue][1]
			if title.length() > 12 and not title.contains("\n") and title.contains(" "):
				title = title.replace(" ","\n")
			if design.venue == F.POLICE:
				title = title.to_upper()
		draw_title(parent,nameplate+Vector3(0,0,.029*face),face,title)

static func draw_title(parent: Node3D, at: Vector3, face: int, title: String) -> void:
	if lettering.base_font == null:
		lettering.base_font = ThemeDB.fallback_font
	var label := Label3D.new()
	label.font = lettering
	label.font_size = 64
	label.text = title
	label.modulate = Color("202943")
	label.outline_size = 0
	label.line_spacing = -12
	var width := 0.0
	var lines := title.split("\n")
	for line: String in lines:
		width = maxf(width,lettering.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,64).x)
	label.pixel_size = minf(.52/width,.168/(lettering.get_height(64)*lines.size()))
	label.position = at
	label.rotation.y = PI if face == -1 else 0.0
	parent.add_child(label)

static func draw_icon(parent: Node3D, at: Vector3, face: int, strokes: Array, hex: String) -> void:
	var material := paint_material(hex)
	for stroke: Array in strokes:
		for i in range(0,stroke.size()-2,2):
			var start := Vector2(stroke[i]-4,4-stroke[i+1])*.025
			var end := Vector2(stroke[i+2]-4,4-stroke[i+3])*.025
			var mid := (start+end)*.5
			var line := Art.box(parent,at+Vector3(mid.x*face,mid.y,0),Vector3(start.distance_to(end)+.016,.019,.011),hex)
			line.rotation.z = (end-start).angle()*face
			line.material_override = material

static func plate(parent: Node3D, shape: String, at: Vector3, size: Vector2, depth: float, hex: String) -> void:
	if not meshes.has(shape):
		meshes[shape] = cut_mesh(shape)
	var part := MeshInstance3D.new()
	part.mesh = meshes[shape]
	part.material_override = paint_material(hex)
	part.position = at
	part.scale = Vector3(size.x,size.y,depth)
	parent.add_child(part)

static func paint_material(hex: String) -> StandardMaterial3D:
	if not paints.has(hex):
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(hex)
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		paints[hex] = material
	return paints[hex]

static func cut_mesh(shape: String) -> ArrayMesh:
	var points := PackedVector2Array()
	var cut: Array = CUTS.get(shape,[])
	if shape == "plaque":
		cut = CUTS.outline
	elif shape == "plus":
		cut = [-.32,-1, .32,-1, .32,-.32, 1,-.32, 1,.32, .32,.32, .32,1, -.32,1, -.32,.32, -1,.32, -1,-.32, -.32,-.32]
	if cut.is_empty():
		var count: int = {"star":10,"badge":12,"burst":24,"flower":40}.get(shape,32)
		for i in count:
			var angle := TAU*i/count+PI/2
			var radius: float = {
				"star":1.0 if i%2 == 0 else .46,
				"badge":1.0 if i%2 == 0 else .79,
				"burst":1.0 if i%2 == 0 else .82,
				"flower":.91+.09*cos(angle*5)
			}.get(shape,1.0)
			points.append(Vector2(cos(angle),sin(angle))*radius*Vector2(1,.91 if shape == "oval" else 1.0))
	else:
		for i in range(0,cut.size(),2):
			points.append(Vector2(cut[i],cut[i+1]))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var triangles := Geometry2D.triangulate_polygon(points)
	for z in [-.5,.5]:
		for index in triangles:
			var point := points[index]
			surface.add_vertex(Vector3(point.x,point.y,z))
	for i in points.size():
		var a := points[i]
		var b := points[(i+1)%points.size()]
		for vertex in [Vector3(a.x,a.y,-.5),Vector3(b.x,b.y,-.5),Vector3(a.x,a.y,.5),
				Vector3(a.x,a.y,.5),Vector3(b.x,b.y,-.5),Vector3(b.x,b.y,.5)]:
			surface.add_vertex(vertex)
	return surface.commit()
