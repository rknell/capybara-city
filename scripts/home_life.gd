extends Node

signal friendship_changed(at: Vector3, change: int)
signal pond_petal_watched(at: Vector3)
signal clinic_sticker_awarded(patient: CharacterBody3D, sticker_name: String)

const TownSky = preload("res://scripts/town_sky.gd")
const Garden = preload("res://scripts/garden_life.gd")
const Bakery = preload("res://scripts/bakery.gd")
const GroceryDrone = preload("res://scripts/grocery_drone.gd")
const Recycling = preload("res://scripts/recycling.gd")
const TownBus = preload("res://scripts/town_bus.gd")
const Leisure = preload("res://scripts/leisure_activities.gd")
const Sports = preload("res://scripts/sports.gd")
const Routes = preload("res://scripts/home_routes.gd")
const Routine = preload("res://scripts/home_routine.gd")
const Editor = preload("res://scripts/plot_editor.gd")
const Art = preload("res://scripts/toy_art.gd")
const Resident = preload("res://scripts/resident.gd")
const Facilities = Editor.Facilities
const TRAIL_PASSES := 5
const TRAIL_FADE_SECONDS := 180.0
const HOUR := 60.0
const DAY := 24.0 * HOUR
const MORNING := 8.0 * HOUR
const SHOP_OPEN := 9.0 * HOUR
const SHOP_CLOSE := 17.0 * HOUR
const SCHOOL_BELL := 8.5 * HOUR
const CLASS_SECONDS := 9.0
const CLOSING := 18.0 * HOUR
const CAFE_OPEN := 7.0 * HOUR
const CAFE_CLOSE := 15.0 * HOUR
const RESTAURANT_OPEN := 11.0 * HOUR
const RESTAURANT_CLOSE := 20.5 * HOUR
const SERVICE_HOURS := {
	Facilities.SCHOOL: [MORNING,CLOSING],
	Facilities.CINEMA: [MORNING,DAY],
	Facilities.ARCADE: [MORNING,DAY],
	Facilities.CAFE: [CAFE_OPEN,CAFE_CLOSE],
	Facilities.RESTAURANT: [RESTAURANT_OPEN,RESTAURANT_CLOSE],
}
const SERVICE_CHANGES := [CAFE_OPEN,MORNING,SHOP_OPEN,RESTAURANT_OPEN,CAFE_CLOSE,SHOP_CLOSE,RESTAURANT_CLOSE]
const EVENING_RATE := 4.0
const NIGHT_SECONDS := 8.0
const EVENING_VENUES := [Facilities.RESTAURANT,Facilities.CINEMA,Facilities.ARCADE]
const INDOOR_SHOPS := [Facilities.GROCERY,Facilities.CLOTHES_SHOP,Facilities.MAKEUP,Facilities.SKINCARE,
	Facilities.CAFE,Facilities.BAKERY,Facilities.SUSHI] + EVENING_VENUES
const LAST_CALL_BUFFER := 2.0
enum TimeOfDay { DAYTIME, EVENING, OVERNIGHT }
const MAX_STAFF := 6
const BUTCHER_PRODUCTS := ["Chicken","Sausages"]
const STAPLES := ["Apples","Carrots","Bread","Rice","Oats","Milk","Yogurt","Cheese"] + BUTCHER_PRODUCTS
const PRODUCE := ["Apples",Facilities.ORANGES] + Facilities.CROPS
const PRODUCTS := STAPLES + Facilities.FARM_PRODUCE + [Facilities.ORANGES]
const CHILLED := ["Milk","Yogurt","Cheese"]
const GROCERY_STOCK := 6
const CROP_GROW_SECONDS := 35.0
const HARVEST_SIZE := 3
const ORANGE_HARVEST_SIZE := 5
const FARM_DELIVERY_LIMIT := 2
const STOCK_FIXTURES := ["Grocery shelf",Facilities.PRODUCE_DISPLAY,Facilities.BAKERY_COUNTER,"Fridge",Facilities.BUTCHER_COUNTER]
const PARCEL_CASE := "Missing parcel"
const CASE_RESULTS := {
	PARCEL_CASE: "Missing parcel found",
	"Lost library book": "Library book recovered",
	"Missing picnic basket": "Picnic basket found",
	"Runaway sunhat": "Runaway sunhat caught",
}
var grocery_stock := {}
var orange_harvests: Dictionary[String, int] = {}
var amenity_uses: Dictionary[String, int] = {}
var grocery_drone := GroceryDrone.new(self)
var bakery := Bakery.new(self)
var crop_ready_at := {}
var beds_needing_compost := {}
var crop_beds := {}
var farm_gate_passages := {}
var bunny: Node3D
var bunny_farm := ""
var bunny_slot := {}
var next_bunny_at := 8.0*HOUR+randf_range(22.0,42.0)
var bunny_leaves_at := 0.0
var purchases := {}
var stands := {}
var counter_lines := {}
var cafe_spills := {}
var cinema_spills: Array[Node3D] = []
const CINEMA_RUBBISH_LIMIT := 32
var cinema_rubbish := {}
var stand_workers := {}
var leisure := Leisure.new(self)
var sports := Sports.new(self)
var facility_jobs := {}
var school_lessons := {}
var restaurant_waiters := {}
var gym_programs := {}
var gym_last_workouts := {}
var gym_classes := {}
var crime := {}
var crime_day := -1
var crime_status := "No active cases"
var game_time := SHOP_OPEN
var last_present_shake_day := -1
var planter_due := {}
var garden_watch_days := Vector2i(-1,-1)
var sunset_watch_day := -1
var scheduled_phase := TimeOfDay.DAYTIME
var scheduled_service_period := -1
var has_cafe := false
var shop_doors := {}
var shop_approaches := {}
var closed_shops := {}
var shop_open_day := {}
var shop_lock_day := -1
var shop_door_art := {}
var visitor_day := -1
var venue_visitors := {}
var pending_build_venue := ""
var mayor_id := ""
var mayor_interviews := {}
const CAPACITY := 6
const STARTING_STOCK := 4
const LOW_STOCK := 1
const SAVE_INTERVAL := 5.0
const MAX_HEARTS := 5
const FRIENDSHIP_THRESHOLD := 2.5
const BENCH_OFFSETS := [.03,.77]
const HOME_MEAL_PREFIX := Facilities.HOME_MEAL+":"
const MAYOR_SURVEY := "Town survey"
const CHAT_LINES := {
	MAYOR_SURVEY: [
		["What would you like us to build next?","I have an idea for the town!"],
	],
	"Nice": [
		["I’m glad you’re here.","Aww, thanks! I’m glad you’re here too."],
		["I saved you the sunny end of the bench.","Come sit with me. There’s room for both of us."],
		["You make the walk home feel shorter.","Then let’s take the long way."],
		["I like how you always say hello first.","I always hope you’ll say it back."],
		["If today was a lot, we can just sit.","Quiet company sounds really good."],
		["I made too much tea. Want a cup?","Only if you’ll have one with me."],
		["You have a knack for making people feel welcome.","Someone did that for me once. I’m glad it stuck."],
		["I brought an extra strawberry for you.","Let’s split it. The middle is the best bit."],
		["I noticed how patient you were earlier.","Thanks for noticing. I was trying."],
		["I hope you get a really good nap today.","With a patch of sun, if I’m lucky."],
		["Should we watch the clouds for a bit?","Yes. Tell me when you see a good one."],
		["You can tell me the long version.","Good, because the part about the trolley matters."],
		["I’d happily share my last biscuit with you.","I’ll take the smaller half. You can break it."],
		["I like that we can be quiet together.","Me too. There’s no rush to fill the silence."],
		["Want me to hold your basket while you rest?","That would be lovely. It’s heavier than I thought."],
		["Your laugh makes me want to laugh too.","That explains how we got started last time."],
		["It’s a bit grey out. Want to go for a walk anyway?","Yes. The puddles will keep us company."],
		["I kept your spot in line.","Thanks. I was sure I’d have to start over."],
		["You look like you could use a snack.","Funny how you always know."],
		["I saw a flower growing through the pavement and thought of you.","Show me where. I want to see it too."],
		["Thanks for listening to my very long carrot story.","Honestly, I was invested by the second carrot."],
		["You picked a lovely colour for your outfit.","It was nearly orange. I’m glad I went with this one."],
		["Let’s sit until our toes warm up.","Mine might take a while. Good thing I like the company."],
		["If you ever need a walking buddy, come find me.","How about tomorrow morning?"],
		["I’d like to hear how your day went.","Pull up a seat. I’ve got a good bit and a strange bit."],
		["I like running into you around town.","So do I. It makes the place feel like home."],
	],
	"Funny": [
		["What do you call a capybara in a cape? A CAPE-ybara!","Pffft. That’s so bad I have to laugh."],
		["I told my lettuce a secret. Now it’s a head of gossip.","Quick, put it in the crisper before word gets out."],
		["My trolley wheel only squeaks when I’m trying to be quiet.","Have you tried asking it to use its inside voice?"],
		["I joined a running club. We ran out of biscuits.","That sounds like a club I could keep up with."],
		["The wind stole my hat and now it’s better dressed than I am.","Did it at least take the one that suits it?"],
		["I went looking for one good pebble. I came home with six.","A rough day for everyone who wanted a pebble."],
		["Why did the sandwich stay home? It felt a little crumby.","Wrap it up warm and check on it in the morning."],
		["I practised looking mysterious. Everyone asked if I was sleepy.","The closed eyes might’ve given you away."],
		["I made a to-do list. The first thing is ‘find the list’.","Better write that on a second list."],
		["My snack budget is just a note that says ‘be brave’.","Brave enough for two pastries, you reckon?"],
		["I wore slippers outside and called it a style choice.","They do look very committed to comfort."],
		["I waved at my reflection and it didn’t wave first.","Some neighbours are shy at the pond."],
		["My carrot has two legs. It’s already halfway out the kitchen.","Good luck catching it. You’re wearing slippers."],
		["I sneezed into my scarf and startled myself from both ends.","I bet the scarf was surprised too."],
		["I call this dance the Wet Sock.","I thought that was you trying to step over a puddle."],
		["I’d tell you a joke about toast, but it’s a bit dry.","Go on. I’ll butter it up."],
		["I tried doing yoga and got stuck in the napping position.","That’s the one pose I can hold for an hour."],
		["I packed a picnic. It didn’t survive the packing stage.","Let me know next time. I’ll help eat it."],
		["I’m opening a shop that only sells odd socks.","I’ve already got half your stock at home."],
		["The bench creaked when I sat down, so I introduced myself.","Polite of you. Did it introduce itself back?"],
		["I took a shopping list to the shop and came home with just the list.","Well, now you can use it again tomorrow."],
		["I’m making a scrapbook of all the sandwiches I’ve eaten.","Is that why every page has crumbs?"],
		["I named my watering can Can-do.","With a name like that, it can water my plants too."],
		["What’s a capybara’s favourite exercise? The sit-down.","Finally, something I can do three sets of."],
		["I asked a duck for directions. It sent me straight into the pond.","Well, it worked for the duck."],
		["I invented a hat you can eat. So far, it’s just a big biscuit.","I’ll take one. Does it come with a cup of tea?"],
	],
	"Mean": [
		["Your jokes are kind of boring.","Ouch. That wasn’t very nice."],
		["You take forever to get to the point.","I was getting there. You could’ve let me finish."],
		["I liked this bench better before you got here.","All right. I’ll give you the whole bench."],
		["That hat looks like it lost a fight with a basket.","I happen to like this hat."],
		["You always pick the slowest way home.","You can go ahead without me, then."],
		["I’d rather listen to the trolley wheel squeak.","Well, the trolley won’t answer back."],
		["You make a five-minute errand feel like all afternoon.","I thought we were taking our time together."],
		["I wouldn’t ask you to pick the music again.","You could’ve just asked for a different song."],
		["Even the pond is better at listening than you.","I was listening until you said that."],
		["I wish you’d stop telling that same story.","You could ask me to tell a different one."],
		["I thought you’d have a better idea by now.","Try coming up with one yourself."],
		["That dance was hard to watch.","I was having fun until you said that."],
		["I don’t know why I let you choose the snacks.","I picked something I thought you’d like."],
		["You talk over the best part of every song.","I’ll stop, but you don’t have to snap at me."],
		["You’ve got crumbs all over you. Do you ever look down?","A quiet heads-up would’ve done."],
		["We’d be there already if you’d kept up.","Walking together means waiting sometimes."],
		["You turned a simple game into a whole lesson.","I was only explaining how to play."],
		["Did you get dressed in the dark?","I chose this outfit on purpose."],
		["Your whistling makes me want to go inside.","I’ll stop. You could’ve just asked."],
		["I’d lend you my scarf if I ever got things back from you.","Tell me what I forgot to return and I’ll bring it over."],
		["That was your best idea? Really?","It was the best I had. You don’t have to mock it."],
		["I’d rather carry both bags than wait for you.","Fine. I’ll walk home on my own."],
		["You can stop humming now. Nobody asked for a show.","I didn’t realise it bothered you. That was rude, though."],
		["I don’t want to hear another word about your garden.","Oh. I was excited to tell you how it turned out."],
		["You always make picking a seat such a fuss.","I just wanted somewhere we’d both be comfortable."],
		["Next time I’ll plan the picnic myself.","If you didn’t like it, you could’ve said so kindly."],
	],
	"Flirty": [
		["Um… your smile is really cute.","Oh! Um… thanks. Yours is nice too."],
		["I had a whole greeting planned, and then you smiled.","What was it? I promise to try keeping a straight face."],
		["I saved you a seat. It happens to be right beside me.","What a lucky coincidence. Scoot over."],
		["Can I walk you home, even if it’s the long way?","Yes. I was hoping you’d ask."],
		["You look especially lovely in this light.","Let’s stay here a little longer, then."],
		["I like the way you say my name.","Come a little closer. I’ll say it again."],
		["Would you split a pastry with me sometime?","Yes, but we each get our own if it’s chocolate."],
		["I keep looking for you when I get to the park.","Try the sunny bench tomorrow."],
		["I wanted to ask you to dance. My paws are still deciding.","Let’s give them an easy song to start with."],
		["That colour looks really good on you.","I was hoping you’d notice."],
		["I circled the block twice before I worked up the nerve to say hi.","I’m glad you didn’t go round a third time."],
		["I picked this flower for you. It’s a little bent.","I like it that way. It’ll fit behind my ear."],
		["I get a little warmer when you sit next to me.","Good, because I intend to stay a while."],
		["Want to watch the sunset together?","I’ll bring a blanket large enough for two."],
		["I think the pond looks prettier when you’re here.","Careful. If you keep that up, I’ll blush."],
		["You’re cute when you’re concentrating.","Now how am I supposed to concentrate?"],
		["I’ve been hoping we’d bump into each other.","I may have taken this way home on purpose."],
		["May I have this very slow dance?","Finally, a dance at my speed."],
		["I like the sound of your laugh from across the street.","Then come over and hear it properly."],
		["If I bring tea tomorrow, will you meet me here?","Yes. I’ll bring something for us to nibble on."],
		["Do you mind if I sit a little closer?","I was about to ask the same thing."],
		["I was saving my best joke for you, but now I can’t remember it.","I’ll keep you company while you try."],
		["I like how your nose scrunches up when you smile.","Well, now you’re going to see a lot of it."],
		["Should we call our next walk a date?","I’d like that. Same time tomorrow?"],
		["I tied my scarf extra carefully because I thought I might see you.","You can leave it a little crooked next time. I like that too."],
		["Would it be too forward to ask for another minute with you?","Ask for five. I’m still finishing my tea."],
	],
}
var friendships := {}
var remote_controlled: CharacterBody3D
var shared_fixture_claims := {}
var controlled: CharacterBody3D

var recycling := Recycling.new()
var bus := TownBus.new()
var graph: Routes
var forest_bounds: Dictionary[Vector2i,AABB] = {}
var editor: Node3D
var trail_counts := {}
var trail_idle: Dictionary[Vector4i, float] = {}
var trail_strips: Dictionary[Vector4i, MeshInstance3D] = {}
var trail_layer := Node3D.new()
var laundry_piles := {}
var laundry_baskets := {}
var laundry_layer := Node3D.new()
var path := "user://home.cfg"
var households := {}
var routines := {}
var residents_by_id := {}
var workers: Array[CharacterBody3D] = []
var fridge_users := {}
var stock := {}
var next_decision := 0.0
var save_in := SAVE_INTERVAL
var save_error := false
var invalid_save_data := false
var checkpoint_save: Callable
var save_shopped_outfits: Callable
var scooter_route_step: Callable

func is_player_controlled(member: CharacterBody3D) -> bool:
	return member != null and (member == controlled or member == remote_controlled)

func setup(world_editor: Node3D, residents: Array) -> void:
	editor = world_editor
	recycling.setup(self)
	bus.setup(self)
	add_child(trail_layer)
	add_child(laundry_layer)
	editor.layout_changed.connect(refresh)
	refresh()
	for candidate: CharacterBody3D in residents:
		register_resident(candidate)
	if path.is_empty():
		return
	var cfg := ConfigFile.new()
	var result := cfg.load(path)
	if result != OK:
		invalid_save_data = result != ERR_FILE_NOT_FOUND
		save_error = invalid_save_data
		if save_error:
			update_bed_assignment_hints()
		return
	var saved_trails = cfg.get_value("walking","trails",{})
	var saved_harvests: Variant = cfg.get_value("garden","orange_harvests",{})
	if saved_harvests is Dictionary:
		for id in saved_harvests:
			if id is String and saved_harvests[id] is int and saved_harvests[id] > 0:
				orange_harvests[id] = saved_harvests[id]
	var saved_uses: Variant = cfg.get_value("town","amenity_uses",{})
	if saved_uses is Dictionary:
		for id in saved_uses:
			if id is String and saved_uses[id] is int and saved_uses[id] > 0:
				amenity_uses[id] = saved_uses[id]
	var saved_idle = cfg.get_value("walking","trail_idle",{})
	if saved_trails is Dictionary:
		for key in saved_trails:
			if not key is Vector4i or not saved_trails[key] is int or saved_trails[key] <= 0:
				continue
			var a := Vector2i(key.x,key.y)
			var b := Vector2i(key.z,key.w)
			if Editor.WORLD.has_point(a) and Editor.WORLD.has_point(b) and b-a in [Vector2i.RIGHT,Vector2i.DOWN]:
				trail_counts[key] = mini(saved_trails[key],TRAIL_PASSES)
				if trail_counts[key] == TRAIL_PASSES:
					var idle = saved_idle.get(key,0.0) if saved_idle is Dictionary else 0.0
					trail_idle[key] = float(idle) if (idle is float or idle is int) and idle >= 0.0 and idle < TRAIL_FADE_SECONDS else 0.0
					draw_trail(key)
	var saved_friendships = cfg.get_value("social","friendships",{})
	if saved_friendships is Dictionary:
		for key in saved_friendships:
			if not key is String or not saved_friendships[key] is int:
				continue
			var pair: PackedStringArray = key.split("|")
			if pair.size() == 2 and pair[0] < pair[1] and residents_by_id.has(pair[0]) and residents_by_id.has(pair[1]):
				var hearts := clampi(saved_friendships[key],0,MAX_HEARTS)
				if hearts > 0:
					friendships[key] = hearts
	var jobs_save = cfg.get_value("facilities","jobs",{})
	if jobs_save is Dictionary:
		for member in jobs_save:
			if residents_by_id.has(member) and jobs_save[member] is String:
				facility_jobs[member] = jobs_save[member]
	var saved_order = cfg.get_value("facilities","job_order",[])
	if saved_order is Array:
		var ordered := {}
		for member in saved_order:
			if member is String and facility_jobs.has(member):
				ordered[member] = facility_jobs[member]
		ordered.merge(facility_jobs)
		facility_jobs = ordered
	var saved_waiters = cfg.get_value("facilities","waiters",{})
	if saved_waiters is Dictionary:
		for id in saved_waiters:
			var member = saved_waiters[id]
			if id is String and member is String and facility_type(id) == Facilities.RESTAURANT and facility_jobs.get(member) == id:
				restaurant_waiters[id] = member
	var saved_programs = cfg.get_value("facilities","gym_programs",{})
	var saved_workouts = cfg.get_value("facilities","gym_last_workouts",{})
	for id: String in graph.structure_types:
		if facility_type(id) != Facilities.GYM:
			continue
		if saved_programs is Dictionary and saved_programs.get(id) is Array:
			var program: Array = saved_programs[id]
			gym_programs[id] = Facilities.GYM_ACTIVITIES.filter(func(activity): return activity in program)
		if saved_workouts is Dictionary and saved_workouts.get(id) in Facilities.GYM_ACTIVITIES:
			gym_last_workouts[id] = saved_workouts[id]
	var saved_crime = cfg.get_value("facilities","crime",{})
	if saved_crime is Dictionary and saved_crime.get("id") is String and facility_type(saved_crime.id) == Facilities.POLICE and saved_crime.get("cell") is Vector2i and Editor.on_board(saved_crime.cell):
		var kind = saved_crime.get("kind",PARCEL_CASE)
		crime = {"id":saved_crime.id,"cell":saved_crime.cell,"kind":kind if CASE_RESULTS.has(kind) else PARCEL_CASE}
		var finder = saved_crime.get("finder","")
		if finder is String and residents_by_id.has(finder):
			crime.finder = finder
		var owner = saved_crime.get("owner","")
		if owner is String and residents_by_id.has(owner):
			crime.owner = owner
			var officer = saved_crime.get("officer","")
			if officer is String and facility_jobs.get(officer) == crime.id:
				crime.officer = officer
			var witnesses = saved_crime.get("witnesses",[])
			if witnesses is Array:
				crime.witnesses = witnesses.filter(func(id): return id is String and id != owner and residents_by_id.has(id))
	var saved_day = cfg.get_value("facilities","crime_day",-1)
	if saved_day is int:
		crime_day = saved_day
	var saved_status = cfg.get_value("facilities","crime_status",crime_status)
	if saved_status is String:
		crime_status = saved_status
	if crime.is_empty() and saved_crime is Dictionary and not saved_crime.is_empty():
		crime_status = "No active cases"
	var stand_save = cfg.get_value("stands","workers",{})
	if stand_save is Dictionary:
		for id in stand_save:
			if not id is String:
				continue
			var saved_staff = stand_save[id]
			var staff: Array = saved_staff if saved_staff is Array else [saved_staff]
			staff = staff.filter(func(member): return member is String and residents_by_id.has(member))
			if not staff.is_empty():
				stand_workers[id] = staff.slice(0,MAX_STAFF)
	var saved_time = cfg.get_value("stands","time",game_time)
	if (saved_time is float or saved_time is int) and is_finite(float(saved_time)):
		game_time = maxf(0.0,saved_time)
	var saved_shake_day = cfg.get_value("town","last_present_shake_day",-1)
	if saved_shake_day is int and saved_shake_day >= 0 and saved_shake_day <= floori(game_time/DAY):
		last_present_shake_day = saved_shake_day
	var garden_days = cfg.get_value("garden","watch_days",garden_watch_days)
	if garden_days is Vector2i:
		garden_watch_days = garden_days.clamp(Vector2i(-1,-1),Vector2i.ONE*floori(game_time/DAY))
	var watched_sunset = cfg.get_value("garden","sunset_day",-1)
	if watched_sunset is int:
		sunset_watch_day = clampi(watched_sunset,-1,floori(game_time/DAY))
	var saved_planters = cfg.get_value("garden","planter_due",{})
	if saved_planters is Dictionary:
		for key: Vector4i in editor.planter_cells:
			var due = saved_planters.get(key)
			if (due is float or due is int) and is_finite(due) and due >= 0 and due <= game_time+2*DAY:
				planter_due[key] = due
			else:
				planter_due[key] = game_time+2*DAY
	var saved_open_days = cfg.get_value("venues","shop_open_day",{})
	if saved_open_days is Dictionary:
		for id: String in shop_doors:
			var day = saved_open_days.get(id)
			if day is int and day >= 0 and day <= floori(game_time/DAY):
				shop_open_day[id] = day
	next_bunny_at = game_time+randf_range(22.0,42.0)
	var saved_crops = cfg.get_value("farms","ready_at",{})
	crop_ready_at.clear()
	if saved_crops is Dictionary:
		for id in saved_crops:
			var ready = saved_crops[id]
			if id is String and (ready is float or ready is int) and is_finite(float(ready)):
				crop_ready_at[id] = clampf(ready,0.0,game_time+CROP_GROW_SECONDS)
	beds_needing_compost.clear()
	var saved_beds = cfg.get_value("farms","beds_needing_compost",[])
	if saved_beds is Array:
		for id in saved_beds:
			if id is String and crop_beds.has(id):
				beds_needing_compost[id] = true
	update_crop_art()
	recycling.load_state(cfg)
	var saved_visitors = cfg.get_value("venues","visitors",{})
	var saved_pending_build = cfg.get_value("venues","pending_build_use","")
	if saved_pending_build is String and graph.structure_types.has(saved_pending_build):
		pending_build_venue = saved_pending_build
	var saved_mayor = cfg.get_value("town","mayor","")
	if saved_mayor is String and residents_by_id.has(saved_mayor):
		mayor_id = saved_mayor
		var interviews = cfg.get_value("town","mayor_interviews",[])
		if interviews is Array:
			for id in interviews:
				if id is String and residents_by_id.has(id):
					mayor_interviews[id] = true
	if saved_visitors is Dictionary:
		visitor_day = floori(game_time/DAY)
		for id in saved_visitors:
			if id is String and saved_visitors[id] is Array:
				venue_visitors[id] = saved_visitors[id].filter(func(member): return member is String and residents_by_id.has(member))
	var saved = cfg.get_value("home","beds",{})
	var saved_stock = cfg.get_value("home","food",{})
	var saved_workers = cfg.get_value("home","workers",[])
	var saved_groceries = cfg.get_value("grocery","stock",{})
	if saved_groceries is Dictionary:
		grocery_stock = saved_groceries
	var saved_parcels = cfg.get_value("grocery","doorstep_parcels",[])
	if saved_parcels is Array:
		for fridge in saved_parcels:
			if fridge is String and graph.fridge_rooms.has(fridge) and fridge not in grocery_drone.paid:
				grocery_drone.paid.append(fridge)
	var saved_purchases = cfg.get_value("grocery","purchases",{})
	if saved_purchases is Dictionary:
		purchases = saved_purchases
	var saved_routines = cfg.get_value("home","routines",{})
	if not saved is Dictionary or not saved_stock is Dictionary or not saved_workers is Array or not saved_routines is Dictionary:
		invalid_save_data = true
		save_error = true
		update_bed_assignment_hints()
		return
	for id in saved_stock:
		if id is String and saved_stock[id] is int:
			stock[id] = clampi(saved_stock[id],0,CAPACITY)
	var migrated := false
	for candidate in residents:
		if candidate.resident_id in saved_workers:
			workers.append(candidate)
		var bed = saved.get(candidate.resident_id,"")
		if (not bed is String or bed.is_empty()) and candidate.resident_id == cfg.get_value("home","resident",""):
			# Single-resident saves predate bed IDs.
			var available := free_beds()
			if available.is_empty():
				available.assign(graph.bed_rooms.keys())
			bed = available[0] if not available.is_empty() else "missing:legacy"
			migrated = true
		if bed is String and not bed.is_empty():
			households[candidate] = routines[candidate]
			routines[candidate].bed_id = bed
	update_bed_assignment_hints()
	update_shop_locks()
	update_uniforms()
	leisure.restore(cfg.get_value("venues","leisure",{}))
	bakery.restore(cfg.get_value("venues","bakery",{}))
	var saved_baskets = cfg.get_value("home","laundry_baskets",{})
	if saved_baskets is Dictionary:
		for id in saved_baskets:
			if id is String and not id.is_empty() and saved_baskets[id] is int:
				laundry_baskets[id] = clampi(saved_baskets[id],0,Facilities.LAUNDRY_CAPACITY)
	draw_laundry_baskets()
	var saved_piles = cfg.get_value("home","laundry_piles",[])
	if saved_piles is Array:
		for cell in saved_piles:
			if cell is Vector2i and Editor.on_board(cell):
				laundry_piles[cell] = int(laundry_piles.get(cell,0))+1
	draw_laundry_piles()
	var saved_spills = cfg.get_value("venues","cafe_spills",[])
	if saved_spills is Array:
		for key in saved_spills:
			if key is Vector4i and editor.pieces.get(key,[""])[0] in Facilities.CAFE_TABLES:
				spill_cafe_coffee(key)
	var saved_rubbish = cfg.get_value("venues","cinema_rubbish",{})
	if saved_rubbish is Dictionary:
		for cell in saved_rubbish:
			if cell is Vector2i and Editor.on_board(cell) and saved_rubbish[cell] is Array:
				for order in saved_rubbish[cell].slice(0,CINEMA_RUBBISH_LIMIT):
					if order in ["popcorn","drink","both"]:
						cinema_rubbish.get_or_add(cell,[]).append(order)
				draw_cinema_rubbish(cell)
	for candidate in residents:
		var routine: Routine = routines[candidate]
		var state = saved_routines.get(candidate.resident_id)
		if state is Dictionary:
			routine.restore(state,residents_by_id)
		elif not routine.bed_id.is_empty():
			routine.queue.assign(["Eat","Sleep"])
	for routine: Routine in routines.values():
		if routine.chat_partner != null or "Chat" in routine.queue:
			var partner: Routine = routines.get(routine.chat_partner)
			if partner == null or partner.chat_partner != routine.resident or routine.nearby_chat != partner.nearby_chat or (not routine.nearby_chat and "Chat" not in partner.queue):
				routine.end_chat(false)
			elif routine.nearby_chat:
				if not chat_adjacent(routine.resident,partner.resident):
					routine.resolve_chat(false)
				elif not routine.chat_tone.is_empty():
					pose_nearby_chat(routine,partner)
		routine.plan()
	draw_skincare_products()
	if migrated:
		save_state()

func _notification(what: int) -> void:
	if routines.is_empty():
		return
	if checkpoint_save.is_valid():
		if what == NOTIFICATION_APPLICATION_PAUSED:
			checkpoint_save.call()
	elif what in [NOTIFICATION_WM_CLOSE_REQUEST,NOTIFICATION_APPLICATION_PAUSED]:
		save_state()

func tick_save(delta: float) -> void:
	save_in -= delta
	if save_in <= 0:
		if checkpoint_save.is_valid():
			checkpoint_save.call()
		else:
			save_state()

func pose_sleeping_pairs() -> void:
	var sleepers := {}
	for routine: Routine in routines.values():
		var member: Resident = routine.resident
		if routine.being_carried or not is_equal_approx(member.visual.rotation.x,-PI/2) or (member.perch_transition != null and member.perch_transition.is_running()):
			continue
		var key: Vector4i = routine.slot.get("key",Editor.NONE)
		if editor.pieces.get(key,[""])[0] in Facilities.BEDS and Facilities.bunk_rise(routine.slot.get("id","")) == 0.0:
			sleepers[key] = member
	for key: Vector4i in sleepers:
		var member: Resident = sleepers[key]
		for cell: Vector2i in editor.cells(key,editor.pieces[key]):
			for step: Vector2i in Editor.STEPS:
				var neighbor := cell+step
				var other: Resident = sleepers.get(editor.occupied_cells.get(neighbor))
				if (member.sleeping_paw == null and other != null and other != member
						and other.sleeping_paw == null and graph.edge(cell,neighbor).is_empty()):
					join_sleeping_paws(member,other)

func join_sleeping_paws(member: Resident, other: Resident) -> void:
	var arm: Node3D
	var other_arm: Node3D
	var gap := INF
	for paw in member.arms:
		for other_paw in other.arms:
			var distance := paw.global_position.distance_to(other_paw.global_position)
			if distance < gap:
				gap = distance
				arm = paw
				other_arm = other_paw
	var reach := .50*minf(member.visual.scale.y,other.visual.scale.y)-gap*.5
	if reach <= 0.0:
		return
	var feet := -(member.visual.basis.y+other.visual.basis.y).limit_length(1.0)
	var contact := (arm.global_position+other_arm.global_position)*.5
	var lift := Vector3.UP*minf(.022,reach*.15)
	contact += (feet*.26+Vector3.UP*.19).limit_length(reach-lift.length())
	member.hold_sleeping_paw(arm,contact+lift)
	other.hold_sleeping_paw(other_arm,contact-lift)
	member.show_sleeping_heart(contact+Vector3.UP*.35)

func register_resident(candidate: CharacterBody3D) -> void:
	for other: CharacterBody3D in routines:
		# Residents share doorways, aisles and outdoor destinations.
		other.add_collision_exception_with(candidate)
		candidate.add_collision_exception_with(other)
	routines[candidate] = Routine.new(self,candidate)
	residents_by_id[candidate.resident_id] = candidate

func refresh() -> void:
	shoo_bunny()
	graph = Routes.new(editor)
	for key: Vector4i in planter_due.keys():
		if not editor.planter_cells.has(key):
			planter_due.erase(key)
	for key: Vector4i in editor.planter_cells:
		planter_due.get_or_add(key,game_time+2*DAY)
	sports.refresh()
	index_shops()
	update_shop_locks()
	for key: Vector4i in cafe_spills.keys():
		if editor.pieces.get(key,[""])[0] in Facilities.CAFE_TABLES:
			spill_cafe_coffee(key)
		else:
			cafe_spills.erase(key)
			save_in = 0.0
	for cell: Vector2i in cinema_rubbish.keys():
		draw_cinema_rubbish(cell)
	editor.show_fixture_warnings(graph.unreachable_fixtures)
	update_bed_assignment_hints()
	draw_laundry_piles()
	draw_laundry_baskets()
	editor.clear(trail_layer)
	trail_strips.clear()
	for key in trail_idle:
		draw_trail(key)
	if not crime.is_empty() and facility_type(crime.id) != Facilities.POLICE:
		crime.clear()
		crime_status = "No active cases"
	grocery_drone.sync_bases()
	stands.clear()
	crop_beds.clear()
	for key: Vector4i in editor.pieces:
		var item: Array = editor.pieces[key]
		if item[0] == Facilities.CROP_BED:
			crop_beds[item[2]] = editor.nodes[key].get_node("Vegetables")
		if item[0] not in Editor.STANDS:
			continue
		var front := Editor.front_step(item[1])
		stands[item[2]] = {
			"name":item[0], "key":key, "front":fixture_access(key,front), "back":fixture_access(key,-front)
		}
		if item[0] == Facilities.BOBA_CART:
			var stand: Dictionary = stands[item[2]]
			var space := Vector3(front.x,0,front.y)*.26
			if stand.front != null:
				stand.front += space
			if stand.back != null:
				stand.back -= space
	recycling.refresh()
	bus.refresh()
	for routine: Routine in routines.values():
		routine.refresh()
	update_crop_art()
	update_uniforms()
	leisure.sync_art()
	draw_skincare_products()
	bakery.refresh()

func skincare_vanity(room: Routes.Room) -> Dictionary:
	return room.slots.get(Facilities.VANITY,{})

func draw_skincare_products() -> void:
	var collections := {}
	for routine: Routine in routines.values():
		if routine.skincare_stored == 0:
			continue
		var residence: Routes.Room = routine.residence_room()
		if residence == null:
			continue
		var vanity := skincare_vanity(residence)
		if not vanity.is_empty():
			collections[vanity.key] = int(collections.get(vanity.key,0)) | routine.skincare_stored
	for key: Vector4i in editor.nodes:
		if editor.pieces.get(key,[""])[0] not in Facilities.VANITIES:
			continue
		var products: Node3D = editor.nodes[key].get_node("StoredProducts")
		var collection: int = collections.get(key,0)
		if products.get_meta("collection",-1) == collection:
			continue
		products.set_meta("collection",collection)
		editor.clear(products)
		for index in Editor.Skincare.PRODUCTS.size():
			if collection & (1 << index):
				var item := Editor.Skincare.product(products,Editor.Skincare.vanity_spot(index),index)
				for mesh: MeshInstance3D in item.get_children():
					mesh.layers = editor.room_light_layers(Vector2i(key.y,key.z))

func draw_laundry_baskets() -> void:
	for key: Vector4i in graph.fixture_rooms:
		var item: Array = editor.pieces[key]
		if item[0] != Facilities.LAUNDRY_BASKET:
			continue
		var garments: Node3D = editor.nodes[key].get_node("BasketClothes")
		var count: int = laundry_baskets.get(item[2] if item.size() > 2 else "",0)
		for i in garments.get_child_count():
			garments.get_child(i).visible = i < count

func collect_daily_laundry() -> void:
	var day := floori(game_time/DAY)
	var changed := false
	for routine: Routine in households.values():
		if routine.laundry_contribution_day == day:
			continue
		var room = routine.residence_room()
		if room == null:
			continue
		for basket: Dictionary in room.service_slots.get(Facilities.LAUNDRY_BASKET,[]):
			var id: String = basket.id
			var count: int = laundry_baskets.get(id,0)
			if id.is_empty() or count >= Facilities.LAUNDRY_CAPACITY:
				continue
			laundry_baskets[id] = count+1
			routine.laundry_contribution_day = day
			changed = true
			break
	if changed:
		draw_laundry_baskets()
		save_in = 0.0

func draw_laundry_piles() -> void:
	editor.clear(laundry_layer)
	for cell: Vector2i in laundry_piles:
		var pickup = laundry_pickup_cell(cell)
		if pickup != null and not routines.values().any(func(routine):
			return routine.floor_laundry_carried and routine.slot.get("pile") == cell):
			var clothes := Editor.HomeArt.folded_clothes(laundry_layer,laundry_pile_position(pickup))
			Editor.mark_loose_item(clothes,laundry_pile_hint.bind(cell))

func laundry_pile_hint(cell: Vector2i) -> String:
	var label := "Pile of clean laundry. "
	var room: Routes.Room = graph.room_at.get(cell)
	var pickup = laundry_pickup_cell(cell)
	if room != null and pickup != null:
		for wardrobe: Dictionary in room.service_slots.get(Facilities.WARDROBE,[]):
			if not graph.route(Editor.center(pickup),Editor.center(wardrobe.at)).is_empty():
				return label + "A resident can put it away in the wardrobe."
		if room.fixtures.has(Facilities.WARDROBE):
			return label + "Clear a path to the front of the wardrobe so a resident can put it away."
	return label + "Add a reachable wardrobe in this home so a resident can put it away."

func laundry_pickup_cell(cell: Vector2i) -> Variant:
	var room: Routes.Room = graph.room_at.get(cell)
	if room == null:
		return null
	if not editor.occupied_cells.has(cell):
		return cell
	for wardrobe: Dictionary in room.service_slots.get(Facilities.WARDROBE,[]):
		if wardrobe.face == cell:
			return wardrobe.at
	return null

func laundry_pile_position(cell: Vector2i) -> Vector3:
	return Editor.center(cell)+Vector3(.18,.065,.14)

func record_walk(start: Vector3, end: Vector3) -> void:
	var a := Editor.cell_at(start)
	var b := Editor.cell_at(end)
	var step := (b-a).abs()
	if a == b or step.x > 1 or step.y > 1:
		return
	if step == Vector2i.ONE:
		var edge_x := (Editor.center(a).x+Editor.center(b).x)*.5
		var crossing := start.lerp(end,(edge_x-start.x)/(end.x-start.x))
		var middle := Vector2i(b.x,a.y) if Editor.cell_at(crossing).y == a.y else Vector2i(a.x,b.y)
		if graph.connected(a,middle) and graph.connected(middle,b):
			record_trail(a,middle)
			record_trail(middle,b)
	elif graph.connected(a,b):
		record_trail(a,b)

func record_trail(a: Vector2i, b: Vector2i) -> void:
	if not graph.grass.has(graph.id_at(a)) and not graph.grass.has(graph.id_at(b)):
		return
	if a.x > b.x or a.y > b.y:
		var first := a
		a = b
		b = first
	var key := Vector4i(a.x,a.y,b.x,b.y)
	var count: int = trail_counts.get(key,0)
	if count < TRAIL_PASSES:
		count += 1
		trail_counts[key] = count
		if count == TRAIL_PASSES:
			trail_idle[key] = 0.0
			draw_trail(key)
	else:
		trail_idle[key] = 0.0
		if trail_strips.has(key):
			trail_strips[key].material_override.albedo_color.a = 1.0

func fade_trails(delta: float) -> void:
	for key in trail_idle.keys():
		var idle := trail_idle[key]+delta
		var strip: MeshInstance3D = trail_strips.get(key)
		if idle >= TRAIL_FADE_SECONDS:
			trail_counts.erase(key)
			trail_idle.erase(key)
			trail_strips.erase(key)
			if strip != null:
				trail_layer.remove_child(strip)
				strip.queue_free()
		else:
			trail_idle[key] = idle
			if strip != null:
				strip.material_override.albedo_color.a = 1.0-idle/TRAIL_FADE_SECONDS

func draw_trail(key: Vector4i) -> void:
	var a := Vector2i(key.x,key.y)
	var b := Vector2i(key.z,key.w)
	if not graph.connected(a,b):
		return
	var first := graph.grass.has(graph.id_at(a))
	var last := graph.grass.has(graph.id_at(b))
	if not first and not last:
		return
	var start := Editor.center(a)
	var end := Editor.center(b)
	var middle := (start+end)*.5
	if not first:
		start = middle
	if not last:
		end = middle
	var length := start.distance_to(end)+.16
	var size := Vector3(length,.011,.28) if a.x != b.x else Vector3(.28,.011,length)
	var strip := Art.disc(trail_layer,(start+end)*.5+Vector3.UP*.005,size,"a89060")
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material: StandardMaterial3D = strip.material_override.duplicate()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color.a = 1.0-trail_idle[key]/TRAIL_FADE_SECONDS
	strip.material_override = material
	trail_strips[key] = strip

func friendship_key(first: CharacterBody3D, second: CharacterBody3D) -> String:
	var a: String = first.resident_id
	var b: String = second.resident_id
	return a+"|"+b if a < b else b+"|"+a

func friendship_hearts(first: CharacterBody3D, second: CharacterBody3D) -> int:
	return friendships.get(friendship_key(first,second),0)

func are_friends(first: CharacterBody3D, second: CharacterBody3D) -> bool:
	return friendship_hearts(first,second) >= FRIENDSHIP_THRESHOLD

func can_enter_home(member: CharacterBody3D, room: Routes.Room) -> bool:
	return home_entry_issue(member,room).is_empty()

func home_entry_issue(member: CharacterBody3D, room: Routes.Room) -> String:
	if room == null or room.bed_locations.has(routines[member].bed_id):
		return ""
	var occupied := false
	for resident: CharacterBody3D in households:
		if room.bed_locations.has(households[resident].bed_id):
			if not are_friends(member,resident):
				return "Befriend %s to visit this home." % resident.resident_name
			occupied = true
	return "" if occupied or (member in workers and is_workplace(room)) else "Nobody lives in this home yet."

func home_crossing_issue(member: CharacterBody3D, from: Vector2i, to: Vector2i) -> String:
	var room := graph.home_at(to)
	return "" if room == graph.home_at(from) or recycling.permits_entry(member,room) else home_entry_issue(member,room)

func can_cross_room(member: CharacterBody3D, from: Vector2i, to: Vector2i) -> bool:
	return (not graph.nav.blocks_shop_entry(graph.id_at(from),graph.id_at(to))
		and home_crossing_issue(member,from,to).is_empty())

func record_conversation(first: Routine, second: Routine) -> void:
	if first.chat_tone == MAYOR_SURVEY:
		if first.resident.resident_id == mayor_id and pending_build_venue.is_empty():
			mayor_interviews[second.resident.resident_id] = true
		return
	var delta := change_friendship(first.resident,second.resident,-1 if first.chat_tone == "Mean" else 1)
	var change: String = {1:"  +1 heart",-1:"  −1 heart"}.get(delta,"")
	first.chat_response = "%s “%s”%s" % [second.resident.resident_name,first.chat_exchange()[1],change]

func change_friendship(first: CharacterBody3D, second: CharacterBody3D, amount: int) -> int:
	var key := friendship_key(first,second)
	var before: int = friendships.get(key,0)
	var after := clampi(before+amount,0,MAX_HEARTS)
	if after == 0:
		friendships.erase(key)
	else:
		friendships[key] = after
	if after != before:
		friendship_changed.emit(first.position.lerp(second.position,.5),after-before)
	return after-before

func find_social_chat(first: Routine, free_time: bool) -> bool:
	if is_player_controlled(first.resident) or not first.available_to_chat() or (free_time and (not first.available_for_free_time() or first.social_cooldown > 0.0)):
		return false
	var candidates := routines.values().filter(func(other: Routine): return other.can_chat_with(first))
	if free_time:
		candidates = candidates.filter(func(other: Routine):
			return other.available_for_free_time() and other.social_cooldown <= 0.0)
		candidates.sort_custom(func(a: Routine, b: Routine):
			return friendship_hearts(first.resident,a.resident) < friendship_hearts(first.resident,b.resident))
	for second: Routine in candidates:
		var tone := "Nice" if randf() < .7 else "Funny"
		if friendship_hearts(first.resident,second.resident) > 0 and randf() < .2:
			tone = "Mean"
		if start_chat(first,second,tone):
			return true
	return false

func start_chat(first: Routine, second: Routine, tone := "", bench: Node3D = null, destinations: Array[Vector3] = []) -> bool:
	if not second.can_chat_with(first) or not first.available_to_chat():
		return false
	if destinations.is_empty():
		destinations = chat_spots(first.resident,second.resident)
	var first_origin: Vector3 = first.resident.sit_anchor if first.resident.sitting else first.resident.position
	var second_origin: Vector3 = second.resident.sit_anchor if second.resident.sitting else second.resident.position
	if destinations.is_empty() or town_route(first_origin,destinations[0],first.resident).is_empty() or town_route(second_origin,destinations[1],second.resident).is_empty():
		return false
	first.prepare_chat(second.resident,destinations[0],bench,0,tone)
	second.prepare_chat(first.resident,destinations[1],bench,1,"")
	if tone != MAYOR_SURVEY:
		first.social_cooldown = maxf(25.0,first.social_cooldown)
		second.social_cooldown = maxf(25.0,second.social_cooldown)
	return true

func appoint_mayor(member: Resident) -> bool:
	if not mayor_id.is_empty() or not routines.has(member):
		return false
	mayor_id = member.resident_id
	if save_state():
		return true
	mayor_id = ""
	return false

func request_mayor_interview() -> void:
	var mayor: Routine = routines.get(residents_by_id.get(mayor_id))
	if mayor == null or is_player_controlled(mayor.resident) or not mayor.available_to_chat():
		return
	for guest: Routine in routines.values():
		if guest.resident != mayor.resident and not mayor_interviews.has(guest.resident.resident_id):
			if start_chat(mayor,guest,MAYOR_SURVEY):
				return

func chat_adjacent(first: CharacterBody3D, second: CharacterBody3D) -> bool:
	var a := Editor.cell_at(first.position)
	var b := Editor.cell_at(second.position)
	var gap := (a-b).abs()
	# Seated residents can occupy a furnished tile outside the walking graph.
	return gap.x+gap.y == 1 and graph.edge(a,b) in ["","Door"]

func start_nearby_chat(first: Routine, second: Routine, tone: String) -> bool:
	if not CHAT_LINES.has(tone) or not first.can_chat_in_place() or not second.can_chat_in_place() or not chat_adjacent(first.resident,second.resident):
		return false
	first.begin_nearby_chat(second.resident,tone)
	second.begin_nearby_chat(first.resident,"")
	pose_nearby_chat(first,second)
	save_in = 0.0
	return true

func pose_nearby_chat(first: Routine, second: Routine) -> void:
	var a := Editor.cell_at(first.resident.position)
	var b := Editor.cell_at(second.resident.position)
	var axis := (Editor.center(b)-Editor.center(a)).normalized()
	var gap := (second.resident.position-first.resident.position).dot(axis)
	var space := maxf(0.0,1.38-gap)
	var first_room := chat_pose_room(first.resident,a,a-b)
	var second_room := chat_pose_room(second.resident,b,b-a)
	var first_offset := minf(first_room,maxf(space*.5,space-second_room))
	var second_offset := minf(second_room,space-first_offset)
	var toward := second.resident.position-first.resident.position + axis*(first_offset+second_offset)
	first.face_chat_partner(toward,-axis*first_offset)
	second.face_chat_partner(-toward,axis*second_offset)

func chat_pose_room(member: CharacterBody3D, cell: Vector2i, away: Vector2i) -> float:
	if member.sitting or not is_zero_approx(member.visual.rotation.x):
		return 0.0
	var limit := .32 if graph.edge(cell,cell+away).is_empty() else .08
	return maxf(0.0,limit-(member.position-Editor.center(cell)).dot(Vector3(away.x,0,away.y)))

func chat_spots(first: CharacterBody3D, second: CharacterBody3D) -> Array[Vector3]:
	var spot := outdoor_spot((first.position+second.position)*.5)
	var cell := Editor.cell_at(spot)
	var best: Array[Vector3] = []
	var distance := INF
	for step: Vector2i in Editor.STEPS:
		if not graph.connected(cell,cell+step) or not graph.edge(cell,cell+step).is_empty():
			continue
		var offset := Vector3(step.x,0,step.y)*.29
		var a := spot-offset if graph.connected(cell,cell-step) and graph.edge(cell,cell-step).is_empty() else spot
		var b := Editor.center(cell+step)
		if graph.connected(cell+step,cell+step*2) and graph.edge(cell+step,cell+step*2).is_empty():
			b += offset
		var occupied := routines.values().any(func(other):
			if other.resident == first or other.resident == second: return false
			var destination: Vector3 = other.resident.position if other.waypoints.is_empty() else other.waypoints.back()
			return destination.distance_to(a) < .71 or destination.distance_to(b) < .71)
		if occupied: continue
		for pair: Array in [[a,b],[b,a]]:
			var cost := first.position.distance_squared_to(pair[0])+second.position.distance_squared_to(pair[1])
			if cost < distance:
				distance = cost
				best.assign(pair)
	return best

func bench_seat(bench: Node3D, index: int) -> Vector3:
	return bench.to_global(Vector3(BENCH_OFFSETS[index],.30,.04))

func bench_seat_free(bench: Node3D, index: int, guest: CharacterBody3D = null) -> bool:
	var seat := bench_seat(bench,index)
	for routine: Routine in routines.values():
		if routine.resident == guest:
			continue
		if routine.slot.get("bench_index",-1) == index and editor.nodes.get(routine.slot.get("key")) == bench:
			return false
		if (routine.chat_bench == bench and routine.bench_index == index) or (routine.resident.sitting and routine.resident.position.distance_to(seat) < .3):
			return false
	return true

func bench_approach_open(bench: Node3D, destination: Vector3) -> bool:
	var at := Editor.cell_at(destination)
	var face := Editor.cell_at(destination-bench.basis.z*Editor.STEP)
	return (Editor.on_board(at) and graph.nav.has_point(graph.id_at(at))
		and not graph.enclosed.has(at) and graph.edge(face,at).is_empty())

func start_friendly_visit(first: Routine, id: String, preferred := {}, evening_leisure := false, idle_only := false) -> bool:
	var type := facility_type(id)
	var manual_ride := type == Facilities.PLAYGROUND and is_player_controlled(first.resident) and not preferred.is_empty()
	if not first.available_to_chat(manual_ride) or not can_visit(id,first.resident):
		return false
	if type == Facilities.HOME_MEAL and (id != home_meal_id(first.resident) or home_meal_fridge(id).is_empty()):
		return false
	if type in Facilities.STOCKED_MEAL_VENUES and available_dining_portions(id) < 2:
		return false
	if type == Facilities.PASTRIES and leisure.count(first.resident,"pastries") < 2:
		return false
	var invite_to_seesaw: bool = type == Facilities.PLAYGROUND and preferred.get("activity") == "Seesaw"
	var friends := routines.values().filter(func(other: Routine):
		return (other.can_chat_with(first) and are_friends(first.resident,other.resident)
			and (not idle_only or other.available_for_free_time())
			and (invite_to_seesaw or game_time >= other.next_outing.get(type,0.0)) and (not evening_leisure or other.ready_for_evening_outing())))
	friends.sort_custom(func(a: Routine, b: Routine):
		return friendship_hearts(first.resident,a.resident) > friendship_hearts(first.resident,b.resident))
	if friends.is_empty():
		return false
	var options: Array = visit_options(id,first.resident,false,"",true,true) if preferred.is_empty() else [preferred]
	if not preferred.is_empty() and has_last_call(id) and preferred not in visit_options(id,first.resident,false,preferred.get("activity","")):
		return false
	if options.is_empty():
		return false
	for second: Routine in friends:
		var partner_fixture := ""
		if type == Facilities.ARCADE or (type == Facilities.PLAYGROUND and preferred.get("activity") in ["Merry-go-round","Seesaw"]):
			partner_fixture = preferred.get("activity","")
		var partner_options := visit_options(id,second.resident,false,partner_fixture,true,true)
		for seat: Dictionary in options:
			if not preferred.is_empty() and seat != preferred:
				continue
			for next: Dictionary in partner_options:
				if not shared_seats(type,seat,next):
					continue
				if has_last_call(id):
					var arrival := maxf(visit_walk_seconds(id,first.resident,seat),visit_walk_seconds(id,second.resident,next))
					if arrival + last_call_service_seconds(id) + maxf(return_walk_seconds(first.resident,seat),return_walk_seconds(second.resident,next)) > seconds_until_service_end(id):
						continue
				var single_ride := type == Facilities.PLAYGROUND and not preferred.is_empty()
				first.start_outing(id,seat,second.resident,single_ride)
				second.start_outing(id,next,first.resident,single_ride)
				first.next_outing[type] = game_time+90.0
				second.next_outing[type] = game_time+90.0
				return true
	return false

func shared_seats(type: String, first: Dictionary, second: Dictionary) -> bool:
	if first.at == second.at or (first.has("chair") and first.chair == second.get("chair")):
		return false
	if type == Facilities.HOME_MEAL:
		return first.seat != second.seat and (first.key == second.key if first.has("index") else not second.has("index"))
	if type == Facilities.MOVIE_NIGHT:
		return first.key == second.key
	if type == Facilities.PASTRIES:
		return first.key == second.key and (not first.has("bench_index") or first.face != second.face)
	if type == Facilities.TREE_POSE:
		return first.key == second.key and Vector2(first.at-second.at).length_squared() == 2.0
	if type == Facilities.FISHING:
		return Vector2(first.at-second.at).length_squared() <= 2.0 and Vector2(first.face-second.face).length_squared() <= 1.0
	if type == Facilities.PLAYGROUND:
		if first.activity == "Seesaw" or second.activity == "Seesaw":
			return first.key == second.key and first.face != second.face
		if first.activity == "Merry-go-round" and first.key == second.key:
			var equipment: Node3D = editor.nodes[first.key]
			var playground = editor.FacilityArt.Playground
			return playground.roundabout_side(equipment,Editor.center(first.face)) != playground.roundabout_side(equipment,Editor.center(second.face))
		return first.key != second.key
	if type in [Facilities.BAKERY,Facilities.SLIME]:
		return false
	if type in [Facilities.CAFE,Facilities.GARDEN,Facilities.PICNIC,Facilities.ARCADE]:
		return first.key == second.key and (type != Facilities.ARCADE or first.get("activity") == "Two-player cabinet")
	if type == Facilities.SPRINGS:
		return first.key != second.key
	if type in [Facilities.LIBRARY,Facilities.POTTERY]:
		if first.get("activity","") != second.get("activity",""):
			return false
		if type == Facilities.LIBRARY and first.get("activity") == "Story rug":
			return first.key == second.key
		return Vector2(first.face-second.face).length_squared() <= 2.0 and first.key != second.key
	if type == Facilities.RESTAURANT:
		return first.group == second.group and first.key != second.key
	return first.group == second.group and Vector2(first.seat-second.seat).length_squared() in [1.0,2.0]

func find_friendly_outing(first: Routine) -> bool:
	if not first.available_for_free_time():
		return false
	var choices: Array = [Facilities.TREE_POSE]
	for id: String in graph.structure_types:
		var type := facility_type(id)
		if type in Facilities.MEAL_VENUES:
			choices.insert(1,id)
		elif type == Facilities.CINEMA or type in Facilities.LEISURE_VENUES:
			choices.append(id)
	choices.append(Facilities.FISHING)
	for id: String in choices:
		var type := facility_type(id)
		if not first.tired_of_leisure(type) and game_time >= first.next_outing.get(type,0.0) and start_friendly_visit(first,id,{},false,true):
			return true
	return false

func find_bench_meet(first: Routine) -> bool:
	if not first.available_for_free_time() or game_time < first.next_bench_visit:
		return false
	for second: Routine in routines.values():
		if second == first or not second.available_for_free_time() or not are_friends(first.resident,second.resident) or game_time < second.next_bench_visit:
			continue
		for key: Vector4i in editor.pieces:
			var item: Array = editor.pieces[key]
			if item[0] not in Facilities.BENCHES:
				continue
			var bench: Node3D = editor.nodes[key]
			if not bench_seat_free(bench,0) or not bench_seat_free(bench,1):
				continue
			var direction: Vector2i = [Vector2i.DOWN,Vector2i.RIGHT,Vector2i.UP,Vector2i.LEFT][posmod(item[1],4)]
			var destinations: Array[Vector3] = []
			for tile: Vector2i in editor.cells(key,item):
				var at := Editor.center(tile+direction)
				if not bench_approach_open(bench,at):
					break
				destinations.append(at)
			if destinations.size() == 2 and start_chat(first,second,"",bench,destinations):
				first.next_bench_visit = game_time+45.0
				second.next_bench_visit = game_time+45.0
				return true
	return false

func building_checklist(id: String, type: String, build_story := 0) -> Array[String]:
	if type == Facilities.BUS_DEPOT:
		return [
			"✓ Parking bay behind the sidewalk" if bus.depots.has(id) else "○ Leave a 3 × 3 site with room behind the sidewalk",
			"✓ Bus driver assigned" if facility_worker(id) != null else "○ Assign a bus driver",
		]
	var lines: Array[String] = []
	var data: Dictionary = Facilities.TYPES[type]
	var room: Routes.Room = graph.structure_rooms.get(id)
	if type in Facilities.OUTDOOR_VENUES:
		lines.append("✓ Outdoor area drawn" if room != null else "○ Draw the outdoor area")
		if room != null:
			lines.append("✓ Clear way in" if not room.entrances.is_empty() else "○ " + graph.room_access_issue(room))
	else:
		var cell: Vector2i = editor.structures.get(id,{}).get("cell",Vector2i.ZERO)
		var story := build_story if id.is_empty() else Editor.story_of(cell)
		var enclosed_ready := not id.is_empty() and graph.enclosed.has(cell)
		lines.append("✓ Enclosed walls" if enclosed_ready else "○ Enclose the walls")
		lines.append("✓ Indoor flooring" if room != null else "○ Cover the enclosed floor")
		var has_route := room != null and not room.entrances.is_empty()
		if story == 0:
			if room != null and not room.doors.is_empty():
				lines.append("✓ Exterior door")
			elif not has_route:
				lines.append("○ Add an exterior door")
			lines.append("✓ Clear route to a road" if has_route else "○ Connect the door to a road or sidewalk")
		else:
			lines.append("✓ Lift route to a road entrance" if has_route else "○ Connect this story to a road entrance with lifts")
		if room != null and room.structures.size() > 1:
			lines.append("! Separate the designated structures")
	if type == Facilities.RECYCLING:
		lines.append("✓ 2 × 1 roller door with road access" if recycling.centres.has(id) else "○ Add a 2 × 1 roller door and a clear two-tile-deep bay facing the road")
	if type == Facilities.SHARED_LOBBY:
		lines.append("✓ Shared lift connected" if graph.room_has_shared_lift(room) else "○ Connect matching shared lifts")
	if type == Facilities.PLAYGROUND:
		lines.append("✓ " + Facilities.PLAY_EQUIPMENT_REQUIREMENT if Routes.playground_has_equipment(room) else "○ Add one reachable piece of play equipment")
	elif type in Facilities.SPORTS:
		var size: Vector2i = Facilities.SPORTS[type]
		lines.append("✓ Playing area" if editor.sports_sites.has(id) else "○ Leave a clear %d × %d rectangle" % [size.x,size.y])
	else:
		for fixture: String in data.fixtures:
			lines.append(fixture_checklist_line(room,fixture))
	if type in Facilities.SPORTS or type in [Facilities.GYM,Facilities.RESTAURANT]:
		lines.append(fixture_checklist_line(room,Facilities.FITTING_BOOTH))
	if type == Facilities.CAFE:
		var seats: Array = [] if room == null else room.service_slots.get("Café table",[]).filter(func(seat):
			return seat.has("chair"))
		var chairs := {}
		for seat: Dictionary in seats:
			if seat.at != room.work_slot.get("at") and seat.at != room.cafe_counter.get("at"):
				chairs[seat.chair] = true
		lines.append("○ Place chairs beside a café table and leave aisle space" if chairs.is_empty()
			else "✓ Café seating · %d" % chairs.size())
	elif type in [Facilities.RESTAURANT,Facilities.CINEMA,Facilities.SUSHI]:
		if room != null and not room.guest_seats.is_empty():
			lines.append("✓ Seating with clear aisle space")
		elif type == Facilities.RESTAURANT:
			lines.append("○ Place chairs next to a dining table and leave aisle space")
		else:
			var target: String = "a movie screen" if type == Facilities.CINEMA else "a closed sushi belt"
			lines.append("○ Face seating toward " + target + " and leave aisle space")
	if data.has("role"):
		var has_work_space := room != null and not room.work_slot.is_empty()
		var layout_mark := "! " if not has_work_space and room != null and graph.room_problem(room,type).is_empty() else "○ "
		if type == Facilities.MAKEUP:
			lines.append("✓ Mirror by chair and space for staff" if has_work_space else
				layout_mark + "Put the mirror by the salon chair and leave two clear sides")
		elif type == Facilities.CAFE and not has_work_space:
			lines.append(layout_mark + "Leave room to queue and a clear path from the register to the espresso machine")
		elif data.has("activity"):
			lines.append("✓ Separate places for staff and visitors" if has_work_space else
				layout_mark + "Leave separate places for staff and visitors")
		elif not has_work_space and layout_mark == "! ":
			lines.append("! Leave separate places for staff and visitors")
		var role: String = data.role
		var staff := workplace_staff(id)
		var waiter := restaurant_waiter(id)
		var role_count := staff.size()-int(waiter != null)
		var article := "an" if type == Facilities.OFFICE else "a"
		lines.append("○ Assign %s %s" % [article,role.to_lower()] if role_count == 0 else "✓ %s · %d assigned" % [role,role_count])
		if type == "Doctor":
			for worker: CharacterBody3D in staff:
				var issue: String = routines[worker].bed_issue()
				if not issue.is_empty():
					lines.append("○ %s’s home · %s" % [worker.resident_name,issue])
	return lines

func fixture_checklist_line(room: Routes.Room, fixture: String) -> String:
	if room != null:
		if room.slots.has(fixture) or (fixture in ["Dining table","Movie screen"] and not room.guest_seats.is_empty()):
			return "✓ " + fixture
		if room.fixtures.has(fixture):
			return "! Unreachable " + fixture
	return "○ Missing " + fixture

func deliver_sushi(id: String, seat: Dictionary, plate: Node3D, seconds: float) -> void:
	var room: Routes.Room = graph.structure_rooms.get(id)
	var destination := Editor.center(seat.at)
	for dock: Dictionary in room.service_slots.get(Facilities.SUSHI_ROBOT,[]):
		var robot := editor.nodes[dock.key].get_node("SushiRobot") as Node3D
		if robot.has_meta("delivery"):
			continue
		var aisle := graph.route(Editor.center(dock.at),destination)
		if aisle.is_empty():
			continue
		aisle.pop_back()
		var travel_time := aisle.size()*Editor.STEP/Editor.FacilityArt.SUSHI_ROBOT_SPEED
		if travel_time+.15 >= seconds or aisle.any(func(point): return not room.cells.has(Editor.cell_at(point))):
			continue
		for i in aisle.size():
			aisle[i].y = robot.global_position.y
		Editor.FacilityArt.deliver_sushi(robot,aisle,Editor.center(seat.seat),plate)
		return
	var nearest: Node3D
	var belt_at := Editor.center(seat.face)
	for source: Node3D in editor.sushi_plates.get_children():
		if source.has_meta("claimed_by") or source.get_meta("belt_loop",Vector2i.MAX) != editor.sushi_loops.get(seat.face): continue
		if nearest == null or source.global_position.distance_squared_to(belt_at) < nearest.global_position.distance_squared_to(belt_at):
			nearest = source
	if nearest != null and nearest.global_position.distance_to(belt_at) < 1.7:
		plate.set_meta("delivery_start",nearest.global_position)
		plate.global_position = nearest.global_position
		plate.set_meta("belt_plate",weakref(nearest))
		nearest.set_meta("claimed_by",weakref(plate))
		nearest.hide()

func facility_type(id: String) -> String:
	if id.begins_with(HOME_MEAL_PREFIX):
		return Facilities.HOME_MEAL
	return id if id in [Facilities.FISHING,Facilities.TREE_POSE,Facilities.PRESENT_SHAKE,Facilities.PASTRIES,Facilities.MOVIE_NIGHT,Facilities.DRINK_WATER,Facilities.PLAYGROUND] else graph.structure_types.get(id,"")

func gym_capacity(id: String) -> int:
	var room: Routes.Room = graph.structure_rooms.get(id)
	return 0 if room == null else room.service_slots.get(Facilities.EXERCISE_MAT,[]).size()

func gym_activities(id: String) -> Array:
	return gym_programs.get(id,Facilities.GYM_ACTIVITIES)

func set_gym_activity(id: String, activity: String, enabled: bool) -> void:
	if facility_type(id) != Facilities.GYM or activity not in Facilities.GYM_ACTIVITIES or save_error:
		return
	var previous := gym_activities(id)
	gym_programs[id] = Facilities.GYM_ACTIVITIES.filter(func(option):
		return enabled if option == activity else option in previous)
	if not save_state():
		gym_programs[id] = previous

func next_gym_activity(id: String) -> String:
	var activities := Facilities.GYM_ACTIVITIES
	var last := activities.find(gym_last_workouts.get(id))
	for step in range(1,activities.size()+1):
		var activity: String = activities[(last+step)%activities.size()]
		if activity in gym_activities(id):
			return activity
	return ""

func tick_gym_classes(delta: float) -> void:
	for id: String in gym_classes.keys():
		var lesson: Dictionary = gym_classes[id]
		var trainer: Routine = lesson.trainer
		var guests: Array = lesson.guests.filter(func(guest):
			return guest.visit_id == id and guest.gym_activity == lesson.activity)
		lesson.guests = guests
		var staffed := not trainer.being_carried and not trainer.gym_activity.is_empty() and serving_worker(id) == trainer.resident
		lesson.remaining = maxf(0.0,lesson.remaining-delta)
		if not staffed or guests.is_empty() or lesson.remaining == 0.0:
			gym_classes.erase(id)
			if not trainer.gym_activity.is_empty():
				trainer.stop_using()
			if staffed and not guests.is_empty():
				trainer.needs.Fitness = 100.0
			for guest: Routine in guests:
				guest.finish(staffed)
			continue
		var elapsed: float = Routine.GYM_SECONDS-lesson.remaining
		for guest: Routine in guests:
			guest.timer = lesson.remaining
			guest.pose_gym_workout(elapsed)
		trainer.pose_gym_workout(elapsed)
		trainer.message = "Leading " + lesson.activity.to_lower() + " class"

	var groups := {}
	for guest: Routine in routines.values():
		if guest.slot.is_empty() or guest.being_carried or gym_classes.has(guest.visit_id) or facility_type(guest.visit_id) != Facilities.GYM:
			continue
		groups.get_or_add(guest.visit_id,[]).append(guest)
	for id: String in groups:
		var guests: Array = groups[id]
		if not guests.all(func(guest): return guest.service_call == id):
			continue
		var worker := serving_worker(id)
		var activity := next_gym_activity(id)
		if worker == null or activity.is_empty():
			continue
		var trainer: Routine = routines[worker]
		if trainer.being_carried:
			continue
		var station := duty_slot(id)
		var instructor_mat: Node3D = editor.nodes[station.key]
		worker.position = Editor.center(station.at)
		var center := Vector3.ZERO
		for guest: Routine in guests:
			var mat: Node3D = editor.nodes[guest.slot.key]
			var at: Vector3 = guest.resident.position
			guest.begin_gym_workout(activity,worker.position-at,mat.global_position.y-guest.resident.visual_base.global_position.y+Editor.FacilityArt.EXERCISE_MAT_HEIGHT)
			guest.timer = Routine.GYM_SECONDS
			guest.pose_gym_workout(0.0)
			center += at
			record_visitor(id,guest.resident)
		trainer.begin_gym_workout(activity,center/guests.size()-worker.position,
			instructor_mat.global_position.y-worker.visual_base.global_position.y+Editor.FacilityArt.EXERCISE_MAT_HEIGHT)
		trainer.pose_gym_workout(0.0)
		trainer.message = "Leading " + activity.to_lower() + " class"
		gym_classes[id] = {"activity":activity,"remaining":Routine.GYM_SECONDS,"guests":guests,"trainer":trainer}
		gym_last_workouts[id] = activity
		save_in = 0.0

func home_meal_id(host: CharacterBody3D) -> String:
	return HOME_MEAL_PREFIX+host.resident_id

func home_meal_room(id: String) -> Routes.Room:
	var host = residents_by_id.get(id.trim_prefix(HOME_MEAL_PREFIX))
	if host == null:
		return null
	var room := bed_plot(routines[host].bed_id)
	if room == null or not can_use_fridge(host,room) or not graph.room_problem(room,Facilities.HOME,false).is_empty():
		return null
	return room

func home_meal_fridge(id: String) -> String:
	var room := home_meal_room(id)
	if room != null:
		for fridge: String in room.fridges:
			if unreserved_food(fridge) >= 2:
				return fridge
	return ""

func facility_worker(id: String) -> CharacterBody3D:
	var waiter := restaurant_waiter(id)
	for worker: CharacterBody3D in workplace_staff(id):
		if worker != waiter:
			return worker
	return null

func facility_members(id: String) -> Array:
	return routines.keys().filter(func(member): return facility_jobs.get(member.resident_id) == id)

func home_residents(id: String) -> Array:
	var room: Routes.Room = graph.structure_rooms.get(id)
	if room == null:
		return []
	return households.keys().filter(func(member): return bed_plot(households[member].bed_id) == room)

func assign_facility(id: String, member: CharacterBody3D, assigned: bool, replace := -1) -> bool:
	var type := facility_type(id)
	if type not in Facilities.TYPES or not Facilities.TYPES[type].has("role") or not routines.has(member) or (member.is_child and type != Facilities.SCHOOL):
		return false
	if assigned and not has_reachable_bed(member):
		return false
	var staff := workplace_staff(id)
	if assigned and not member.is_child and member not in staff:
		if replace >= staff.size() or (replace < 0 and staff.size() >= staff_limit(id)):
			return false
	var previous := facility_jobs.duplicate()
	var previous_stands := stand_workers.duplicate()
	var previous_waiters := restaurant_waiters.duplicate()
	var waiter := restaurant_waiter(id)
	if assigned and member not in staff:
		var old_job: String = facility_jobs.get(member.resident_id,"")
		if restaurant_waiters.get(old_job) == member.resident_id:
			restaurant_waiters.erase(old_job)
		if type == Facilities.RESTAURANT and ((replace >= 0 and staff[replace] == waiter)
			or (replace < 0 and waiter == null and not staff.is_empty())):
			restaurant_waiters[id] = member.resident_id
	elif not assigned and member == waiter:
		restaurant_waiters.erase(id)
	if assigned:
		remove_stand_jobs(member.resident_id)
		if not member.is_child and member not in staff and replace >= 0:
			for worker: CharacterBody3D in staff:
				facility_jobs.erase(worker.resident_id)
			staff[replace] = member
			for worker: CharacterBody3D in staff:
				facility_jobs[worker.resident_id] = id
		else:
			facility_jobs[member.resident_id] = id
	elif facility_jobs.get(member.resident_id) == id:
		facility_jobs.erase(member.resident_id)
	if not save_state():
		facility_jobs = previous
		restaurant_waiters = previous_waiters
		stand_workers = previous_stands
		return false
	for routine: Routine in routines.values():
		routine.refresh()
	update_uniforms()
	return true

func staff_limit(id: String) -> int:
	match facility_type(id):
		Facilities.RESTAURANT: return 2
		Facilities.FARM, Facilities.RECYCLING, Facilities.SKINCARE, Facilities.BUS_DEPOT: return 1
		Facilities.MAKEUP, Facilities.GROCERY:
			var room: Routes.Room = graph.structure_rooms.get(id)
			return maxi(1,room.service_stations.size()) if room != null else 1
		_: return MAX_STAFF

func restaurant_waiter(id: String) -> CharacterBody3D:
	if facility_type(id) != Facilities.RESTAURANT:
		return null
	var member_id: String = restaurant_waiters.get(id,"")
	return residents_by_id.get(member_id) if facility_jobs.get(member_id) == id else null

func waiter_target(id: String):
	var room: Routes.Room = graph.structure_rooms.get(id)
	if not facility_ready(id) or room.waiter_slot.is_empty():
		return null
	for routine: Routine in routines.values():
		if routine.visit_id == id and routine.service_call == id and not routine.slot.is_empty():
			return Editor.center(routine.slot.at)
	return null

func update_uniforms() -> void:
	var stand_jobs := {}
	for id: String in stands:
		for member_id: String in stand_workers.get(id,[]):
			stand_jobs[member_id] = id
	var legacy_shop := not workers.is_empty() and has_workplace()
	for member: Resident in routines:
		var job: String = facility_jobs.get(member.resident_id,"")
		var role := facility_type(job)
		var data: Dictionary = Facilities.TYPES.get(role,{})
		var uniform: int = data.get("uniform",-1)
		if role == Facilities.RESTAURANT and restaurant_waiter(job) == member:
			role = "Waiter"
		elif role == Facilities.SCHOOL and member.is_child:
			role = "Pupil"
		elif role.is_empty() and not member.is_child:
			job = stand_jobs.get(member.resident_id,"")
			if not job.is_empty():
				role = stands[job].name
			elif legacy_shop and member in workers:
				role = "Shop duty"
		match role:
			"Fast food cart": uniform = 1
			Facilities.FARM: uniform = 2
			"Grocery stand": uniform = 6
			"Shop duty": uniform = 7
			"Pupil": uniform = Facilities.PUPIL_UNIFORM
			Facilities.BOBA_CART, "Waiter": uniform = 12
		var designs: Dictionary = Resident.Wardrobe.WORKWEAR.get(role,{})
		var saved_style: Variant = member.workwear_preferences.get(role,"")
		var style: String = saved_style if designs.has(saved_style) else ""
		if not designs.is_empty() and member.workwear_preferences.get("*") == Resident.NO_WORKWEAR:
			style = Resident.NO_WORKWEAR
		member.wear_uniform(uniform,data.get("extra",-1),role if not designs.is_empty() else "",style)
		member.preview_casual(uniform >= 0 and not within_service_hours(job))

func has_reachable_bed(member: CharacterBody3D) -> bool:
	var routine: Routine = routines.get(member)
	if routine == null:
		return false
	var room := bed_plot(routine.bed_id)
	return room != null and room.beds.has(routine.bed_id) and graph.room_problem(room,Facilities.HOME,false).is_empty()

func facility_ready(id: String) -> bool:
	return within_service_hours(id) and not closed_shops.has(id) and facility_configured(id)

func facility_configured(id: String) -> bool:
	var room: Routes.Room = graph.structure_rooms.get(id)
	var type := facility_type(id)
	if type == Facilities.BUS_DEPOT:
		return bus.depots.has(id) and facility_worker(id) != null
	if id == Facilities.FISHING:
		return not graph.fishing_spots.is_empty()
	if type not in Facilities.TYPES or room == null or not editor.venue_gaps(id).is_empty() or not graph.room_problem(room,type).is_empty():
		return false
	if type in Facilities.SPORTS:
		return editor.sports_sites.has(id)
	if type == Facilities.RECYCLING and not recycling.centres.has(id):
		return false
	if not Facilities.TYPES[type].has("role"):
		return true
	var waiter := restaurant_waiter(id)
	return not room.work_slot.is_empty() and workplace_staff(id).any(func(worker):
		return worker != waiter and (type != "Doctor" or has_reachable_bed(worker)))

func wants_blush(guest: CharacterBody3D) -> bool:
	return not guest.has_blush and facility_type(facility_jobs.get(guest.resident_id,"")) != Facilities.MAKEUP

func makeup_demand() -> int:
	return routines.keys().filter(wants_blush).size()

func staffed_stations(id: String) -> Array[Dictionary]:
	var room: Routes.Room = graph.structure_rooms[id]
	return room.service_stations.slice(0,workplace_staff(id).size())

func preferred_makeup_shop(guest: CharacterBody3D) -> String:
	var choice := ""
	var best := INF
	for id: String in graph.structure_types:
		if facility_type(id) != Facilities.MAKEUP or not can_visit(id,guest):
			continue
		for station: Dictionary in staffed_stations(id):
			var target := Editor.center(station.guest.at)
			var distance := guest.position.distance_squared_to(target)
			if distance < best and not town_route(guest.position,target,guest).is_empty():
				best = distance
				choice = id
	return choice

func duty_slot(id: String) -> Dictionary:
	var room: Routes.Room = graph.structure_rooms[id]
	return room.work_slot

func cinema_ticket_slot(id: String) -> Dictionary:
	var room: Routes.Room = graph.structure_rooms[id]
	var duty := room.work_slot
	for option: Dictionary in room.service_slots.get("Ticket counter",[]):
		if option.key == duty.key and option.at != duty.at:
			return option
	return duty

func cinema_ticket_route(id: String, guest: CharacterBody3D, origin: Vector3, seat: Dictionary) -> Array[Vector3]:
	var counter := cinema_ticket_slot(id)
	return town_route(origin,Editor.center(counter.at),guest,"",cinema_lobby_route_limit(id,seat))

func cinema_lobby_route_limit(id: String, seat: Dictionary) -> Array:
	var counter := cinema_ticket_slot(id)
	var auditorium: Array = graph.enclosed.get(seat.seat,[])
	return [] if counter.at in auditorium else auditorium

func cinema_queue_path(id: String, front: Vector3, blocked: Array) -> Array[Vector3]:
	var shortest: Array[Vector3] = []
	var room: Routes.Room = graph.structure_rooms.get(id)
	if room == null:
		return shortest
	for door: Vector2i in room.doors:
		for step: Vector2i in Editor.STEPS:
			var outside := door+step
			if graph.room_at.has(outside) or graph.edge(door,outside) != "Door" or not graph.connected(door,outside):
				continue
			var route := town_route(front,Editor.center(outside),null,"",blocked)
			if route.is_empty():
				continue
			route.pop_back()
			if shortest.is_empty() or route.size() < shortest.size():
				shortest = route
	return shortest

func counter_line_spots(key: Vector4i, front: Vector3, count: int, blocked: Array, entrance_path: Array = []) -> Array[Vector3]:
	var spots: Array[Vector3] = [front]
	var cell := Editor.cell_at(front)
	var heading := cell-Vector2i(key.y,key.z)
	heading = Vector2i(signi(heading.x),0) if absi(heading.x) > absi(heading.y) else Vector2i(0,signi(heading.y))
	var visited := {cell:true}
	var cinema_spacing := 2.0*Editor.STEP-.01
	for point: Vector3 in entrance_path:
		if spots.size() == count:
			return spots
		var next := Editor.cell_at(point)
		if next == cell:
			continue
		heading = next-cell
		cell = next
		visited[cell] = true
		if spots.all(func(spot): return spot.distance_to(point) >= cinema_spacing):
			spots.append(point)
	while spots.size() < count:
		var turn := Vector2i(-heading.y,heading.x)
		var next := cell
		for step: Vector2i in [heading,-turn,turn,-heading] + Editor.STEPS:
			var candidate := cell+step
			if not entrance_path.is_empty() and not graph.room_at.has(cell) and graph.room_at.has(candidate):
				continue
			if not visited.has(candidate) and candidate not in blocked and graph.home_at(candidate) == null and graph.connected(cell,candidate):
				next = candidate
				break
		if next == cell:
			break
		heading = next-cell
		cell = next
		visited[cell] = true
		var at := Editor.center(cell)
		if entrance_path.is_empty():
			if at.distance_to(front) >= .64:
				spots.append(at)
		elif spots.all(func(spot): return spot.distance_to(at) >= cinema_spacing):
			spots.append(at)
	return spots

func cinema_snack_slot(id: String, guest: CharacterBody3D, seat: Dictionary) -> Dictionary:
	var room: Routes.Room = graph.structure_rooms[id]
	var best := INF
	var choice := {}
	for option: Dictionary in room.service_slots.get(Facilities.CINEMA_SNACK_STAND,[]):
		var at := Editor.center(option.at)
		var travel := walk_seconds(guest.position,town_route(guest.position,at,guest))
		travel += walk_seconds(at,town_route(at,Editor.center(seat.at),guest))
		for other: Routine in routines.values():
			if other.resident != guest and other.cinema_snack_stop.get("key") == option.key:
				travel += Routine.CINEMA_SERVE_SECONDS*(2.0 if other.cinema_snack_order == "both" else 1.0) - other.cinema_serving
		if travel >= best:
			continue
		if has_last_call(id) and travel + Routine.CINEMA_SERVE_SECONDS*2.0 + Routine.visit_seconds(Facilities.CINEMA) + LAST_CALL_BUFFER + return_walk_seconds(guest,seat) > seconds_until_midnight():
			continue
		best = travel
		choice = option
	return choice

func cinema_bin_stop(room: Routes.Room, origin: Vector3, guest: CharacterBody3D = null) -> Dictionary:
	var closest := {}
	var distance := INF
	for bin: Dictionary in room.service_slots.get(Facilities.CINEMA_BIN,[]):
		var route := town_route(origin,Editor.center(bin.at),guest)
		if not route.is_empty() and route.size() < distance:
			closest = bin
			distance = route.size()
	return closest

func cinema_waste_stop(id: String, guest: CharacterBody3D) -> Dictionary:
	var room: Routes.Room = graph.structure_rooms.get(id)
	if room == null:
		return {}
	var closest := cinema_bin_stop(room,guest.position,guest)
	if not closest.is_empty():
		var best := INF
		var bin_cell: Vector2i = closest.face
		for step: Vector2i in Editor.STEPS:
			var aisle := bin_cell+step
			if not room.cells.has(aisle) or editor.occupied_cells.has(aisle) or not graph.connected(bin_cell,aisle):
				continue
			var route := town_route(guest.position,Editor.center(aisle),guest)
			if not route.is_empty() and route.size() < best:
				best = route.size()
				closest = closest.duplicate()
				closest.at = aisle
		return closest
	for door: Vector2i in room.entrances:
		if town_route(guest.position,Editor.center(door),guest).is_empty():
			continue
		var tiles := cinema_rubbish_tiles(door)
		var count: int = cinema_rubbish.get(door,[]).size()
		closest = {"at":door,"drop":cinema_rubbish_position(tiles,mini(count,CINEMA_RUBBISH_LIMIT-1))+Vector3.UP*.49}
		if Editor.STEPS.any(func(step): return not room.cells.has(door+step) and graph.edge(door,door+step) == "Door"):
			break
	return closest

func leave_cinema_rubbish(cell: Vector2i, order: String) -> void:
	var pile: Array = cinema_rubbish.get_or_add(cell,[])
	if pile.size() < CINEMA_RUBBISH_LIMIT:
		pile.append(order)
		draw_cinema_rubbish(cell,true)
		save_in = 0.0

func cinema_rubbish_tiles(cell: Vector2i) -> Array[Vector2i]:
	var origins: Array[Vector2i] = [cell]
	for step: Vector2i in Editor.STEPS:
		var outside := cell+step
		if not graph.enclosed.has(outside) and graph.edge(cell,outside) == "Door" and graph.connected(cell,outside):
			origins.append(outside)
	var best: Array[Vector2i] = [cell]
	for start: Vector2i in origins:
		var room: Array = graph.enclosed.get(start,[])
		for x in [-1,1]:
			for z in [-1,1]:
				var side := start+Vector2i(x,0)
				var end := start+Vector2i(0,z)
				var corner := side+Vector2i(0,z)
				var tiles: Array[Vector2i] = [start]
				for tile: Vector2i in [side,end,corner]:
					var fixture: Array = editor.pieces.get(editor.occupied_cells.get(tile,Editor.NONE),[""])
					if graph.enclosed.get(tile,[]) != room or fixture[0] not in [""] + Facilities.BINS or editor.asphalt.has(tile):
						continue
					if tiles.any(func(from): return graph.edge(from,tile).is_empty() and graph.connected(from,tile)):
						tiles.append(tile)
				if tiles.size() == 4:
					return tiles
				if tiles.size() > best.size():
					best = tiles
	return best

func cinema_rubbish_position(tiles: Array[Vector2i], index: int) -> Vector3:
	var angle := float(index)*2.399963
	return Editor.center(tiles[mini(index/7,tiles.size()-1)]) + Vector3(.10+.10*cos(angle),0,.08+.10*sin(angle))

func cinema_rubbish_model(cell: Vector2i) -> Node3D:
	var floor: Node3D = editor.nodes.get(Vector4i(0,cell.x,cell.y,0))
	return floor.get_node_or_null("CinemaRubbish") as Node3D if floor != null else null

func cinema_rubbish_pieces(cell: Vector2i, index: int) -> Array:
	var litter := cinema_rubbish_model(cell)
	return litter.get_children().filter(func(piece): return piece.get_meta("rubbish_order",-1) == index) if litter != null else []

func cinema_ticket_pending(id: String) -> bool:
	return routines.values().any(func(guest):
		return (guest.visit_id == id and guest.collecting_ticket and not guest.being_carried
			and guest.counter_line.get("queued",false)))

func cinema_rubbish_collection(id: String) -> Dictionary:
	if cinema_rubbish.is_empty() or cinema_ticket_pending(id) or routines.values().any(func(guest): return guest.service_call == id):
		return {}
	var room: Routes.Room = graph.structure_rooms.get(id)
	if room == null or not room.service_slots.has(Facilities.CINEMA_BIN):
		return {}
	for cell: Vector2i in cinema_rubbish:
		if not room.cells.has(cell):
			continue
		var litter := cinema_rubbish_model(cell)
		if litter == null:
			continue
		var index: int = cinema_rubbish[cell].size()-1
		var tiles: Array = litter.get_meta("tiles")
		var pickup: Vector2i = tiles[mini(index/7,tiles.size()-1)]
		var bin := cinema_bin_stop(room,Editor.center(pickup))
		if not bin.is_empty():
			return {"cell":cell,"index":index,"order":cinema_rubbish[cell][index],"pickup":pickup,"bin":bin}
	return {}

func collect_cinema_rubbish(task: Dictionary) -> void:
	for piece: Node3D in cinema_rubbish_pieces(task.cell,task.index):
		piece.hide()
		piece.queue_free()
	var room: Routes.Room = graph.room_at.get(task.cell)
	recycling.record_waste(recycling.property_ids.get(room,""))
	var orders: Array = cinema_rubbish[task.cell]
	orders.pop_back()
	var litter := cinema_rubbish_model(task.cell)
	if orders.is_empty():
		cinema_rubbish.erase(task.cell)
		litter.get_parent().remove_child(litter)
		litter.queue_free()
	else:
		litter.set_meta("count",orders.size())
		if orders.size() < 9 and litter.has_node("Flies"):
			litter.get_node("Flies").queue_free()
	save_in = 0.0

func draw_cinema_rubbish(cell: Vector2i, dropping := false) -> void:
	if not cinema_rubbish.has(cell):
		return
	var floor: Node3D = editor.nodes.get(Vector4i(0,cell.x,cell.y,0))
	if floor == null:
		return
	var litter := cinema_rubbish_model(cell)
	var tiles := cinema_rubbish_tiles(cell)
	if litter != null and litter.get_meta("tiles") != tiles:
		floor.remove_child(litter)
		litter.queue_free()
		litter = null
	if litter == null:
		litter = Node3D.new()
		litter.name = "CinemaRubbish"
		floor.add_child(litter)
		litter.global_transform = Transform3D(Basis.IDENTITY,Editor.center(cell))
		litter.set_meta("tiles",tiles)
		litter.set_meta("count",0)
		Editor.mark_loose_item(litter,cinema_litter_hint.bind(cell))
		for tile: Vector2i in tiles:
			Editor.FacilityArt.cinema_prop_floor(litter,litter.to_local(Editor.center(tile))+Vector3.UP*.034,.89)
	var orders: Array = cinema_rubbish[cell]
	for index in range(litter.get_meta("count"),orders.size()):
		var center := litter.to_local(cinema_rubbish_position(tiles,index))
		var fresh := dropping and index == orders.size()-1
		var drink: bool = orders[index] == "drink"
		center.y += .49 if fresh else .14+.075*float((index%7)/3)
		Editor.FacilityArt.cinema_rubbish(litter,center,drink,index,not fresh).set_meta("rubbish_order",index)
		if orders[index] == "both":
			Editor.FacilityArt.cinema_rubbish(litter,center+Vector3(.105,.04,0),true,index+1,not fresh).set_meta("rubbish_order",index)
	litter.set_meta("count",orders.size())
	if orders.size() >= 9 and not litter.has_node("Flies"):
		Editor.FacilityArt.cinema_rubbish_flies(litter,litter.to_local(Editor.center(tiles[0]))+Vector3(.10,0,.08))
	for mesh: MeshInstance3D in litter.find_children("*","MeshInstance3D",true,false):
		mesh.set_meta("cinema_rubbish",true)
		mesh.layers = Editor.INDOOR_LIGHT_LAYER if graph.enclosed.has(Editor.cell_at(mesh.global_position)) else Editor.OUTDOOR_LIGHT_LAYER

func workplace_ready(id: String) -> bool:
	return within_service_hours(id) and workplace_configured(id)

func workplace_configured(id: String) -> bool:
	if stands.has(id):
		var stand: Dictionary = stands[id]
		return stand.front != null and stand.back != null and not workplace_staff(id).is_empty()
	return facility_configured(id)

func grocery_venue_id(room: Routes.Room) -> String:
	return "grocery:%d" % room.register_id if room.structures.is_empty() else room.structures[0]

func record_visitor(id: String, guest: CharacterBody3D) -> void:
	if facility_type(id) in Facilities.SPORTS or facility_type(id) == Facilities.SCHOOL:
		finish_build_use(id)
	var day := floori(game_time/DAY)
	if visitor_day != day:
		visitor_day = day
		venue_visitors.clear()
	var visitors: Array = venue_visitors.get_or_add(id,[])
	if guest.resident_id not in visitors and guest not in workplace_staff(id):
		visitors.append(guest.resident_id)
		save_in = 0.0

func visitors_today(id: String) -> int:
	return venue_visitors.get(id,[]).size() if visitor_day == floori(game_time/DAY) else 0

func finish_build_use(id: String) -> void:
	if not id.is_empty() and pending_build_venue == id:
		pending_build_venue = ""
		save_in = 0.0

func finish_home_build_use(room: Routes.Room) -> void:
	if room != null and facility_type(pending_build_venue) == Facilities.HOME and graph.structure_rooms.get(pending_build_venue) == room:
		finish_build_use(pending_build_venue)

func fitting_customer(id: String) -> Routine:
	for routine: Routine in routines.values():
		if routine.service_call == id and routine.fitting != null:
			return routine
	return null

func boba_customer(operator: CharacterBody3D) -> Routine:
	var stand: Dictionary = stands.get(routines[operator].work_id,{})
	var line: Array = counter_lines.get(stand.get("key"),[])
	if not line.is_empty() and is_instance_valid(line[0].boba_order) and line[0].boba_order.worker == operator:
		return line[0]
	return null

func story_listener(library: String) -> Routine:
	for reader: Routine in routines.values():
		if reader.visit_id == library and reader.slot.get("activity") == "Story rug":
			return reader
	return null

func service_target(id: String) -> Vector3:
	if stands.has(id):
		return stands[id].back
	if facility_type(id) == Facilities.SKINCARE:
		var customer := skincare_customer(id)
		if customer != null:
			return Editor.center(customer.slot.at)
	if facility_type(id) == Facilities.CLOTHES_SHOP:
		var customer := fitting_customer(id)
		if customer != null and customer.fitting.stage < Routine.ClothesVisit.Stage.TO_REGISTER:
			return Editor.center(customer.fitting.layout.assistant)
	var desk := Editor.center(duty_slot(id).at)
	if facility_type(id) == Facilities.LIBRARY:
		var reader := story_listener(id)
		if reader != null:
			var rug: Vector2i = reader.slot.at
			var nearest := INF
			var target := desk
			for step: Vector2i in Editor.STEPS:
				if not graph.connected(rug,rug+step): continue
				var spot := Editor.center(rug+step)
				var distance := spot.distance_squared_to(desk)
				if distance < nearest:
					target = spot+Vector3(step.x,0,step.y)*.24
					nearest = distance
			return target
	return desk

func skincare_customer(id: String) -> Routine:
	if facility_type(id) == Facilities.SKINCARE:
		for routine: Routine in routines.values():
			if routine.service_call == id and not routine.being_carried and routine.slot.get("activity") in Facilities.SKINCARE_STATIONS:
				return routine
	return null

func bakery_customer(id: String) -> Routine:
	var waiting: Routine
	for routine: Routine in routines.values():
		if routine.service_call != id or not routine.bakery_waiting or routine.being_carried:
			continue
		if routine.bakery_elapsed > 0.0:
			return routine
		if waiting == null:
			waiting = routine
	return waiting

func service_staff_asleep(id: String) -> bool:
	var waiter := restaurant_waiter(id)
	var staff := workplace_staff(id).filter(func(worker): return worker != waiter)
	return not staff.is_empty() and staff.all(func(worker):
		var routine: Routine = routines[worker]
		return routine.night_phase == TimeOfDay.OVERNIGHT and routine.night_arrived)

func cinema_litter_hint(cell: Vector2i) -> String:
	var label := "Cinema litter. Guests left their snack containers here. "
	var room: Routes.Room = graph.room_at.get(cell)
	if room == null or cinema_bin_stop(room,Editor.center(cell)).is_empty():
		return label + "Add a reachable rubbish bin so the attendant can clear it."
	if workplace_staff(graph.structure_id(cell)).is_empty():
		return label + "Assign a cinema attendant to clear it."
	return label + "The attendant can clear it between customers."

func spill_hint(id: String, label: String, role: String, cleanup: String) -> String:
	if workplace_staff(id).is_empty():
		return "%s Assign %s to %s." % [label,role,cleanup]
	return "%s The staff can %s when the guests have left." % [label,cleanup]

func cinema_cleanup(id: String) -> Node3D:
	if cinema_spills.is_empty():
		return null
	for index in range(cinema_spills.size()-1,-1,-1):
		var spill := cinema_spills[index]
		if not is_instance_valid(spill) or spill.is_queued_for_deletion() or spill.get_parent().is_queued_for_deletion():
			cinema_spills.remove_at(index)
	if routines.values().any(func(guest): return guest.visit_id == id or guest.service_call == id):
		return null
	for spill in cinema_spills:
		if spill.get_meta("cinema") == id and graph.nav.has_point(graph.id_at(spill.get_meta("aisle"))):
			return spill
	return null

func spill_cafe_coffee(key: Vector4i) -> void:
	var table: Node3D = editor.nodes[key]
	cafe_spills[key] = true
	if table.has_node("CoffeeSpill"):
		return
	var spill := Node3D.new()
	spill.name = "CoffeeSpill"
	table.add_child(spill)
	Editor.mark_loose_item(spill,spill_hint.bind(graph.structure_id(Vector2i(key.y,key.z)),
		"Spilled coffee.","a café worker","wipe it up"))
	var height: float = Facilities.TABLETOP_HEIGHTS["Café table"]
	Editor.Art.disc(spill,Vector3(.04,height+.006,0),Vector3(.22,.012,.14),"815034")
	Editor.Art.disc(spill,Vector3(-.10,height+.007,.057),Vector3(.07,.010,.048),"9b684a")
	Editor.Art.disc(spill,Vector3(.14,height+.007,-.10),Vector3(.042,.010,.035),"9b684a")
	for mesh: MeshInstance3D in spill.get_children():
		mesh.layers = Editor.INDOOR_LIGHT_LAYER
	save_in = 0.0

func cafe_cleanup_slot(id: String) -> Dictionary:
	if cafe_spills.is_empty():
		return {}
	var room: Routes.Room = graph.structure_rooms.get(id)
	if room == null:
		return {}
	var fallback := {}
	for seat: Dictionary in room.service_slots.get("Café table",[]):
		if not cafe_spills.has(seat.key):
			continue
		if routines.values().any(func(guest): return guest.visit_id == id and guest.slot.get("key") == seat.key and guest.resident.sitting):
			continue
		if not seat.has("chair"):
			return seat
		fallback = seat
	return fallback

func available_for_service(worker: CharacterBody3D) -> bool:
	var routine: Routine = routines[worker]
	return not (not routine.sport_id.is_empty() or routine.being_carried or routine.night_phase == TimeOfDay.OVERNIGHT or routine.morning_busy()
		or routine.direct_fixture != null or (routine.message == "Direct control" and routine.retry > 0)
		or (not routine.service_call.is_empty() and routine.timer > 0))

func station_duties(id: String) -> Dictionary:
	var room: Routes.Room = graph.structure_rooms.get(id)
	if room == null or room.service_stations.is_empty() or not workplace_ready(id):
		return {}
	var requests := {}
	var in_service := {}
	for customer: Routine in routines.values():
		if customer.service_call != id or customer.being_carried or customer.bakery_waiting:
			continue
		var key = customer.slot.get("key")
		requests[key] = true
		if customer.timer > 0.0:
			in_service[key] = true
	var primary: Vector4i = room.work_slot.key
	var bakery := bakery_customer(id) if facility_type(id) == Facilities.GROCERY else null
	if bakery != null or grocery_drone.calls_attendant(id):
		requests[primary] = true
	if requests.is_empty():
		return {}
	var available := workplace_staff(id).filter(available_for_service)
	var stations := room.service_stations.filter(func(station): return requests.has(station.staff.key))
	# Keep an operator with a customer whose service has already begun.
	stations.sort_custom(func(a,b): return in_service.has(a.staff.key) and not in_service.has(b.staff.key))
	var pending: Array[Dictionary] = []
	for station: Dictionary in stations:
		var duty: Dictionary = station.staff.merged({"target":Editor.center(station.staff.at)})
		if bakery != null and duty.key == primary and not in_service.has(primary):
			duty["target"] = bakery.bakery_spot(bakery.slot.back)
			duty["bakery"] = true
		pending.append(duty)
	var duties := {}
	for duty: Dictionary in pending.duplicate():
		for worker: CharacterBody3D in available:
			var routine: Routine = routines[worker]
			if routine.work_id == id and (worker.position.distance_to(duty.target) < .14 or (
				not routine.waypoints.is_empty() and routine.waypoints.back() == duty.target)):
				duties[worker] = duty
				available.erase(worker)
				pending.erase(duty)
				break
	for duty: Dictionary in pending:
		var chosen: CharacterBody3D
		var distance := INF
		for worker: CharacterBody3D in available:
			var origin: Vector3 = worker.sit_anchor if worker.sitting else worker.position
			var route := town_route(origin,duty.target,worker)
			if not route.is_empty() and route.size() < distance:
				distance = route.size()
				chosen = worker
		if chosen != null:
			duties[chosen] = duty
			available.erase(chosen)
	return duties

func called_worker(id: String, station_key = null) -> CharacterBody3D:
	var room: Routes.Room = graph.structure_rooms.get(id)
	if room != null and not room.service_stations.is_empty():
		var duties := station_duties(id)
		for worker: CharacterBody3D in duties:
			if station_key == null or duties[worker].key == station_key:
				return worker
		return null
	var school := facility_type(id) == Facilities.SCHOOL
	var cinema := facility_type(id) == Facilities.CINEMA
	var requested := (cinema and cinema_ticket_pending(id)) or grocery_drone.calls_attendant(id) or routines.values().any(func(routine):
		return routine.service_call == id or (school and routine.visit_id == id and not routine.slot.is_empty()) or (routine.visit_id == id and routine.slot.get("activity") == "Story rug")
	)
	var spill := cinema_cleanup(id) if not requested and facility_type(id) == Facilities.CINEMA else null
	var rubbish := cinema_rubbish_collection(id) if not requested and spill == null and facility_type(id) == Facilities.CINEMA else {}
	var cafe_cleanup := cafe_cleanup_slot(id) if not requested and facility_type(id) == Facilities.CAFE else {}
	var baking := facility_type(id) == Facilities.BAKERY and bakery.stock_for(id) <= Bakery.LOW_STOCK
	if not requested and not baking and spill == null and rubbish.is_empty() and cafe_cleanup.is_empty() and crime.get("id") != id:
		return null
	if not workplace_ready(id):
		return null
	var on_case: bool = crime.get("id") == id
	if on_case and not crime.has("finder") and not crime.has("owner"):
		return null
	var owner := case_owner() if on_case else null
	var carrier: CharacterBody3D = residents_by_id.get(crime.get("officer","")) if on_case else null
	if carrier != null and facility_jobs.get(carrier.resident_id) == id:
		return carrier if available_for_service(carrier) else null
	var target := case_target(case_contact()) if on_case else service_target(id)
	if facility_type(id) == Facilities.GROCERY:
		var customer := bakery_customer(id)
		if customer != null:
			target = customer.bakery_spot(customer.slot.back)
	if spill != null:
		target = Editor.center(spill.get_meta("aisle"))
	elif not rubbish.is_empty():
		target = Editor.center(rubbish.pickup)
	elif not cafe_cleanup.is_empty():
		target = Editor.center(cafe_cleanup.at)
	var closest: CharacterBody3D
	var distance := INF
	for worker: CharacterBody3D in workplace_staff(id):
		if worker == owner or worker == restaurant_waiter(id):
			continue
		var routine: Routine = routines[worker]
		if not available_for_service(worker) or (facility_type(id) == "Doctor" and not has_reachable_bed(worker)):
			continue
		# Cinema cleanup can wait while the attendant finishes their own activity.
		if (spill != null or not rubbish.is_empty()) and not routine.queue.is_empty():
			continue
		if routine.work_id == id and (routine.cafe_work.has("guest") or not routine.cinema_rubbish_task.is_empty() or on_case or (not routine.waypoints.is_empty() and (spill == null or routine.waypoints.back() == target)) or worker.position.distance_to(target) < .14):
			return worker
		var origin: Vector3 = worker.sit_anchor if worker.sitting else worker.position
		var route := town_route(origin,target,worker)
		if route.is_empty() and owner != null:
			route = town_route(origin,service_target(id),worker)
		if route.is_empty():
			continue
		if routine.work_id == id:
			return worker
		if route.size() < distance:
			distance = route.size()
			closest = worker
	return closest

func service_job(worker: CharacterBody3D, station: Dictionary) -> String:
	if routines[worker].morning_busy():
		return ""
	var job: String = facility_jobs.get(worker.resident_id,"")
	if not job.is_empty():
		if restaurant_waiter(job) == worker:
			if waiter_target(job) != null:
				return job
		else:
			if (not leisure.pottery_dropoff(job).is_empty() and leisure.pottery_counter_open(job)
					and facility_worker(job) == worker and available_for_service(worker) and routines[worker].pottery == null):
				return job
			var room: Routes.Room = graph.structure_rooms.get(job)
			if room != null and not room.service_stations.is_empty():
				return job if not station.is_empty() else ""
			if called_worker(job) == worker:
				return job
	for id: String in stands:
		if worker.resident_id in stand_workers.get(id,[]) and called_worker(id) == worker:
			return id
	return ""

func serving_worker(id: String, station_key = null) -> CharacterBody3D:
	if not workplace_ready(id):
		return null
	var room: Routes.Room = graph.structure_rooms.get(id)
	if room != null and not room.service_stations.is_empty():
		var duties := station_duties(id)
		for worker: CharacterBody3D in duties:
			var station: Dictionary = duties[worker]
			if (station_key == null or station.key == station_key) and not station.has("bakery") and routines[worker].work_id == id and worker.position.distance_to(Editor.center(station.at)) < .14:
				return worker
		return null
	for worker: CharacterBody3D in workplace_staff(id):
		var routine: Routine = routines[worker]
		if facility_type(id) == Facilities.SKINCARE and not available_for_service(worker):
			continue
		if worker != restaurant_waiter(id) and routine.work_id == id and routine.cinema_rubbish_task.is_empty() and not routine.investigating_crime and worker.position.distance_to(service_target(id)) < .14:
			return worker
	return null

func visit_requires_staff(id: String) -> bool:
	return Facilities.TYPES.get(facility_type(id),{}).has("role")

func can_visit(id: String, guest: CharacterBody3D) -> bool:
	if id.begins_with(HOME_MEAL_PREFIX):
		return home_meal_room(id) != null
	if id == Facilities.PASTRIES:
		return true
	if id == Facilities.FISHING:
		return facility_ready(id)
	if id == Facilities.TREE_POSE:
		return not graph.christmas_spots.is_empty()
	if id == Facilities.PRESENT_SHAKE:
		return not graph.present_spots.is_empty()
	if id == Facilities.DRINK_WATER:
		return not graph.drinking_spots.is_empty()
	if id == Facilities.PLAYGROUND:
		return not graph.playground_spots.is_empty()
	if id == Facilities.MOVIE_NIGHT:
		return time_of_day() != TimeOfDay.OVERNIGHT and not graph.movie_seats.is_empty()
	var type := facility_type(id)
	var data: Dictionary = Facilities.TYPES.get(type,{})
	if not data.has("activity") or not facility_ready(id) or guest in workplace_staff(id):
		return false
	if type == Facilities.GYM and gym_activities(id).is_empty():
		var routine: Routine = routines.get(guest)
		return routine != null and routine.visit_id == id and not routine.gym_activity.is_empty()
	if type in Facilities.STOCKED_MEAL_VENUES and dining_stock(id) == 0 and not cafe_serves_coffee_only(id):
		return false
	if type == Facilities.BAKERY and leisure.count(guest,"pastries") > 0:
		return false
	if type != Facilities.SCHOOL:
		return true
	var enrollment: String = facility_jobs.get(guest.resident_id,"")
	return guest.is_child and (enrollment == id or facility_type(enrollment) != Facilities.SCHOOL or not facility_ready(enrollment))

func visit_slot(id: String, guest: CharacterBody3D, waiting := false) -> Dictionary:
	var options := visit_options(id,guest,waiting)
	return options.front() if not options.is_empty() else {}

func visit_options(id: String, guest: CharacterBody3D, waiting := false, fixture := "", check_last_call := true, include_seesaw := false) -> Array[Dictionary]:
	var available: Array[Dictionary] = []
	if not can_visit(id,guest):
		return available
	var type := facility_type(id)
	if type in Facilities.SPORTS:
		return available
	var options: Array
	var duty := {}
	var origin: Vector3 = guest.sit_anchor if guest.sitting else guest.position
	var last_call := check_last_call and has_last_call(id)
	var service_seconds := last_call_service_seconds(id) if last_call else 0.0
	if id == Facilities.PASTRIES:
		options = outdoor_meal_seats()
	elif id == Facilities.FISHING:
		options = graph.fishing_spots
	elif id == Facilities.TREE_POSE:
		options = graph.christmas_spots
	elif id == Facilities.PRESENT_SHAKE:
		options = graph.present_spots
	elif id == Facilities.DRINK_WATER:
		options = graph.drinking_spots
	elif id == Facilities.PLAYGROUND:
		options = graph.playground_spots.get(fixture,[])
	elif id == Facilities.MOVIE_NIGHT:
		options = graph.movie_seats
	elif type == Facilities.HOME_MEAL:
		options = home_meal_room(id).home_meal_seats
	else:
		var room: Routes.Room = graph.structure_rooms[id]
		var fixtures: Array = Facilities.TYPES[type].fixtures
		duty = duty_slot(id)
		options = room.service_slots.get(fixtures[0 if waiting or type == Facilities.SLIME else 1],[])
		if not fixture.is_empty():
			options = room.service_slots.get(fixture,[])
		elif type == Facilities.SKINCARE:
			if not waiting and routines.values().any(func(routine):
				return (routine.resident != guest and routine.visit_id == id and not routine.slot.is_empty()
					and not routine.slot.get("waiting",false))):
				return available
			options = room.service_slots.get("Waiting chair" if waiting else Facilities.SKINCARE_STATIONS[0],[])
		elif type == Facilities.ARCADE and not waiting:
			options = options + room.service_slots.get("Claw machine",[]) + room.service_slots.get(Facilities.MANDARIN_ROLL,[])
		elif type == Facilities.PLAYGROUND:
			options = []
			for equipment: String in Facilities.PLAY_EQUIPMENT:
				if equipment != "Seesaw" or include_seesaw:
					options.append_array(room.service_slots.get(equipment,[]))
		elif type == Facilities.LIBRARY and guest.is_child:
			options = room.service_slots.get("Story rug",[]) + options
		if type == Facilities.BAKERY:
			options = room.guest_seats if fixture in ["","Takeaway counter"] else []
		elif type == Facilities.CLOTHES_SHOP:
			if editor.nodes[room.fitting.booth.key].has_meta("move_in_arrival"):
				return available
			options = [room.fitting.mirror]
		elif type == Facilities.MAKEUP:
			options = staffed_stations(id).map(func(station): return station.guest) if not waiting else room.service_slots.get("Waiting chair",[]).filter(
				func(seat): return not room.service_stations.any(func(station): return seat.at in [station.staff.at,station.guest.at]))
		elif type == Facilities.CAFE:
			if town_route(origin,Editor.center(room.cafe_counter.at),guest,"",[duty.at]).is_empty():
				return available
			if available_dining_portions(id) <= 0 and (routines[guest].visit_id != id or routines[guest].slot.is_empty()):
				return available
			options = room.service_slots.get("Café table",[]).filter(func(seat):
				return seat.has("chair") and seat.at != room.cafe_counter.at and not cafe_spills.has(seat.key))
		elif fixture.is_empty() and not room.guest_seats.is_empty():
			options = room.guest_seats
	for option: Dictionary in options:
		if option.has("bench_index") and not bench_seat_free(editor.nodes[option.key],option.bench_index,guest):
			continue
		if type == Facilities.ARCADE and editor.pieces[option.key][0] == "Prize counter" and leisure.count(guest,"tokens") == 0:
			continue
		if type == Facilities.ARCADE and editor.pieces[option.key][0] in ["Two-player cabinet","Claw machine",Facilities.MANDARIN_ROLL]:
			var turn: int = editor.pieces[option.key][1]
			if option.at-option.face != Editor.STEPS[posmod(2-turn,4)]:
				continue
		if type == Facilities.SPRINGS and routines.values().any(func(routine):
			return (routine.visit_id == id and routine.resident != guest and routine.springs != null
				and option.face in routine.springs.swim_tiles)):
			continue
		if (type != Facilities.SKINCARE and option.at == duty.get("at")) or service_slot_taken(guest,option,type):
			continue
		if type == "Doctor" and not waiting and option.key != duty.key:
			continue
		var arrival := 0.0
		if type == Facilities.CINEMA:
			arrival = visit_walk_seconds(id,guest,option)
			if is_inf(arrival):
				continue
		else:
			var route := town_route(origin,Editor.center(option.at),guest)
			if route.is_empty():
				continue
			if last_call:
				arrival = walk_seconds(origin,route)
		if last_call:
			if arrival + service_seconds + return_walk_seconds(guest,option) > seconds_until_service_end(id):
				continue
		var choice := option
		if type == Facilities.SKINCARE or type in Facilities.LEISURE_VENUES:
			choice = option.duplicate()
			choice["activity"] = editor.pieces[option.key][0]
			if type == Facilities.SKINCARE and waiting:
				choice["waiting"] = true
		available.append(choice)
	available.sort_custom(func(a: Dictionary, b: Dictionary):
		if type == Facilities.SCHOOL:
			var front_a: Vector2i = Editor.STEPS[posmod(2-editor.pieces[a.key][1],4)]
			var front_b: Vector2i = Editor.STEPS[posmod(2-editor.pieces[b.key][1],4)]
			var facing_a: bool = a.at-a.face == front_a
			var facing_b: bool = b.at-b.face == front_b
			if facing_a != facing_b:
				return facing_a
		if type == Facilities.PLAYGROUND and (a.activity == "Seesaw") != (b.activity == "Seesaw"):
			return a.activity == "Seesaw"
		if type == Facilities.PLAYGROUND and include_seesaw and (a.activity == "Merry-go-round") != (b.activity == "Merry-go-round"):
			return a.activity == "Merry-go-round"
		if type == Facilities.LIBRARY and guest.is_child and a.activity != b.activity:
			return a.activity == "Story rug"
		if type == Facilities.GARDEN:
			var growth_a: int = leisure.crops.get(a.id,0)
			var growth_b: int = leisure.crops.get(b.id,0)
			if growth_a != growth_b:
				return growth_a > growth_b
		return origin.distance_squared_to(Editor.center(a.at)) < origin.distance_squared_to(Editor.center(b.at)))
	return available

func has_last_call(id: String) -> bool:
	return time_of_day() == TimeOfDay.EVENING and facility_type(id) in EVENING_VENUES

func seconds_until_service_end(id: String) -> float:
	if facility_type(id) == Facilities.RESTAURANT:
		return (RESTAURANT_CLOSE-fposmod(game_time,DAY))/EVENING_RATE
	return seconds_until_midnight()

func last_call_message(id: String) -> String:
	var closing := clock_time_label(RESTAURANT_CLOSE) if facility_type(id) == Facilities.RESTAURANT else "midnight"
	return "This visit can’t finish before " + closing + "."

func past_last_call(id: String, guest: CharacterBody3D) -> bool:
	return has_last_call(id) and visit_slot(id,guest).is_empty() and not visit_options(id,guest,false,"",false).is_empty()

func walk_seconds(origin: Vector3, route: Array[Vector3]) -> float:
	if route.is_empty():
		return INF
	var distance := 0.0
	for point in route:
		distance += origin.distance_to(point)
		origin = point
	return distance/Resident.WALK_SPEED

func visit_walk_seconds(id: String, guest: CharacterBody3D, seat: Dictionary) -> float:
	var origin: Vector3 = guest.sit_anchor if guest.sitting else guest.position
	var destination := Editor.center(seat.at)
	if facility_type(id) == Facilities.CINEMA:
		var counter := Editor.center(cinema_ticket_slot(id).at)
		return walk_seconds(origin,cinema_ticket_route(id,guest,origin,seat)) + walk_seconds(counter,town_route(counter,destination,guest))
	return walk_seconds(origin,town_route(origin,destination,guest))

func return_walk_seconds(guest: CharacterBody3D, seat: Dictionary) -> float:
	var routine: Routine = routines.get(guest)
	if routine == null:
		return 0.0
	var room := bed_plot(routine.bed_id)
	if room == null or not room.beds.has(routine.bed_id):
		return 0.0
	var from := Editor.center(seat.at)
	return walk_seconds(from,town_route(from,Editor.center(room.beds[routine.bed_id].at),guest))

func last_call_service_seconds(id: String) -> float:
	var type := facility_type(id)
	var duration := Routine.visit_seconds(type) + LAST_CALL_BUFFER
	if not visit_requires_staff(id):
		return duration
	var target := service_target(id)
	var staff_walk := INF
	for worker: CharacterBody3D in workplace_staff(id):
		var routine: Routine = routines[worker]
		if worker == restaurant_waiter(id) or routine.being_carried or (routine.work_id != id and routine.wants_bedtime()):
			continue
		var origin: Vector3 = worker.sit_anchor if worker.sitting else worker.position
		staff_walk = minf(staff_walk,walk_seconds(origin,town_route(origin,target,worker)))
	return duration + staff_walk

func outdoor_meal_seats(include_tables := true) -> Array[Dictionary]:
	var seats: Array[Dictionary] = []
	for key: Vector4i in editor.pieces:
		var item: Array = editor.pieces[key]
		if item[0] in Facilities.BENCHES:
			var forward: Vector2i = Editor.STEPS[posmod(2-item[1],4)]
			var tiles: Array[Vector2i] = editor.cells(key,item)
			for index in tiles.size():
				var at := tiles[index]+forward
				if bench_approach_open(editor.nodes[key],Editor.center(at)):
					seats.append({"key":key,"face":tiles[index],"at":at,"bench_index":index})
		elif include_tables and item[0] == "Picnic table":
			var room: Routes.Room = graph.fixture_rooms.get(key)
			if room != null:
				for seat: Dictionary in room.service_slots.get("Picnic table",[]):
					if seat.key == key:
						seats.append(seat)
	return seats

func service_slot_taken(guest: CharacterBody3D, option: Dictionary, type := "") -> bool:
	var chair = option.get("chair")
	for member in shared_fixture_claims:
		var claim: Dictionary = shared_fixture_claims[member]
		if member != guest and claim.key == option.get("chair",option.get("key")) and claim.at == option.get("at"):
			return true
	if chair == null and option.has("seat") and Facilities.fixture_kind(editor.pieces.get(option.key,[""])[0]) == "Chair":
		chair = option.key
	return routines.values().any(func(routine):
		if routine.resident == guest:
			return false
		if type == Facilities.CINEMA and routine.resident.leaving_cinema_chair:
			if (is_instance_valid(routine.resident.cinema_chair) and routine.resident.cinema_chair == editor.nodes.get(option.key)
					or Editor.cell_at(routine.resident.sit_anchor) == option.at):
				return true
		if chair != null:
			if (routine.meal_seat.get("chair") == chair or (routine.manual_seat != null and routine.manual_seat == editor.nodes.get(chair))
					or (not routine.visit_id.is_empty() and routine.slot.get("chair",routine.slot.get("key")) == chair)):
				return true
		if routine.resident.sitting and Editor.cell_at(routine.resident.sit_anchor) in [option.at,option.get("seat")]:
			return true
		if type == Facilities.HOME_MEAL and routine.resident.sitting and Editor.cell_at(routine.resident.position) == option.seat:
			return true
		if type in ["Doctor",Facilities.MAKEUP,Facilities.SKINCARE,Facilities.CINEMA,Facilities.RESTAURANT,Facilities.SUSHI] and is_instance_valid(routine.manual_seat) and routine.manual_seat == editor.nodes.get(option.key):
			return true
		if type == Facilities.MOVIE_NIGHT and routine.visit_id == type and option.has("screen") and routine.slot.get("screen") == option.screen and routine.slot.key != option.key:
			return true
		if not routine.visit_id.is_empty() and routine.slot.has("seat") and option.has("seat") and (
				type == Facilities.HOME_MEAL or facility_type(routine.visit_id) == Facilities.HOME_MEAL):
			return routine.slot.at == option.at or routine.slot.seat == option.seat
		if routine.pottery != null and routine.pottery.step == Routine.PotteryVisit.Step.COLLECT_SHELVED:
			return routine.slot.key == option.key or routine.slot.at == option.at
		if routine.visit_id.is_empty() or routine.slot.is_empty():
			return false
		if (routine.pottery != null and routine.pottery.step <= Routine.PotteryVisit.Step.SHAPE
				and routine.pottery.wheel.key == option.key):
			return true
		if routine.slot.at == option.at:
			return true
		if type == Facilities.SCHOOL and editor.pieces.get(option.key,[""])[0] == Facilities.DOUBLE_STUDENT_DESK:
			return routine.slot.key == option.key and routine.slot.face == option.face
		if type == Facilities.PLAYGROUND and routine.slot.get("activity") == "Seesaw":
			return routine.slot.key == option.key and routine.slot.face == option.face
		if type == Facilities.PLAYGROUND and routine.slot.get("activity") == "Merry-go-round" and routine.slot.key == option.key and routine.outing_partner == guest:
			return not shared_seats(type,routine.slot,option.merged({"activity":"Merry-go-round"}))
		return type not in [Facilities.CAFE,Facilities.FISHING,Facilities.TREE_POSE,Facilities.PASTRIES,Facilities.GARDEN,Facilities.PICNIC,Facilities.ARCADE,Facilities.LIBRARY,Facilities.BAKERY,Facilities.MOVIE_NIGHT] and routine.slot.key == option.key)

func schedule_school() -> void:
	var day := floori(game_time/DAY)
	for id in school_lessons.keys():
		if not facility_ready(id) or not routines.values().any(func(pupil): return pupil.visit_id == id and not pupil.slot.is_empty()):
			school_lessons.erase(id)
	if fposmod(game_time,DAY) < SCHOOL_BELL:
		return
	for id: String in graph.structure_types:
		if facility_type(id) != Facilities.SCHOOL or not facility_ready(id):
			continue
		if school_lessons.has(id):
			continue
		var pupils := routines.values().filter(func(pupil): return pupil.visit_id == id and not pupil.slot.is_empty())
		var candidates := routines.values().filter(func(pupil): return pupil.ready_for_school(day) and can_visit(id,pupil.resident))
		candidates.sort_custom(func(a,b):
			return facility_jobs.get(a.resident.resident_id) == id and facility_jobs.get(b.resident.resident_id) != id)
		for pupil: Routine in candidates:
			var desk := visit_slot(id,pupil.resident)
			if not desk.is_empty():
				pupil.go_to_school(id,desk)
				pupils.append(pupil)
		if not pupils.is_empty() and serving_worker(id) != null and pupils.all(func(pupil): return pupil.service_call == id):
			school_lessons[id] = game_time
			for pupil: Routine in pupils:
				record_visitor(id,pupil.resident)

func makeup_wait_slot(id: String, guest: CharacterBody3D) -> Dictionary:
	var seat := visit_slot(id,guest,true)
	if not seat.is_empty():
		return seat.merged({"waiting":true})
	var room: Routes.Room = graph.structure_rooms[id]
	for door: Vector2i in room.entrances:
		for step: Vector2i in Editor.STEPS:
			var at := door+step
			if not graph.connected(door,at) or room.service_stations.any(func(station): return at in [station.staff.at,station.guest.at]):
				continue
			var option := {"at":at,"key":Vector4i(0,at.x,at.y,0),"waiting":true}
			if not service_slot_taken(guest,option) and not town_route(guest.position,Editor.center(at),guest).is_empty():
				return option
	return {}

func workplace_exit(id: String, guest: CharacterBody3D, clear_door := false):
	var room: Routes.Room = graph.structure_rooms.get(id)
	if room != null:
		for door: Vector2i in room.entrances:
			for step: Vector2i in Editor.STEPS:
				var at := door+step
				if room.cells.has(at) or graph.edge(door,at) != "Door" or not graph.connected(door,at):
					continue
				var ahead := at+step
				var side := Vector2i(step.y,-step.x)
				for offset: int in ([-2,2,-3,3] if clear_door else [-2,2,-3,3,0]):
					var destination := ahead+side*offset
					if graph.room_at.has(destination) or (not clear_door and not graph.paving.has(destination)):
						continue
					var target := Editor.center(destination)
					if not routines.values().any(func(routine): return occupies_makeup_exit(routine,guest,target)) and not town_route(guest.position,target,guest).is_empty():
						return target
				if not clear_door and not town_route(guest.position,Editor.center(at),guest).is_empty():
					return Editor.center(at)
		if room.cells.keys().any(func(cell): return Editor.story_of(cell) > 0):
			var path := town_route(guest.position,outdoor_spot(guest.position),guest)
			for step: Vector3 in path:
				if Editor.story_at(step.y) == 0 and graph.paving.has(Editor.cell_at(step)):
					return step
	return null

func occupies_makeup_exit(routine: Routine, guest: CharacterBody3D, target: Vector3) -> bool:
	if routine.resident == guest:
		return false
	if routine.resident.position.distance_to(target) < 1.0:
		return true
	return (not routine.queue.is_empty() and routine.queue[0].begins_with(Routine.LEAVE_MAKEUP)
		and not routine.waypoints.is_empty() and routine.waypoints[-1].distance_to(target) < 1.0)

func report_crime(id: String) -> bool:
	if not crime.is_empty() or facility_type(id) != Facilities.POLICE or not facility_ready(id) or save_error:
		return false
	var sites: Dictionary = editor.sidewalks.duplicate()
	sites.merge(graph.paving)
	sites.merge(graph.outdoor_at)
	for key: Vector4i in editor.pieces:
		if key.w == 0 and editor.pieces[key][0] in Editor.OUTDOOR_PATHS:
			sites[Vector2i(key.y,key.z)] = true
	var shuffled := sites.keys()
	shuffled.shuffle()
	var site
	var desk := service_target(id)
	var officer := facility_worker(id)
	for cell: Vector2i in shuffled:
		if not graph.room_at.has(cell) and not town_route(desk,Editor.center(cell),officer).is_empty():
			site = cell
			break
	if site == null:
		return false
	var kind: String = CASE_RESULTS.keys().pick_random()
	crime = {"id":id,"cell":site,"kind":kind}
	crime_status = "%s reported at %d, %d" % [kind,site.x,site.y]
	crime_day = floori(game_time/DAY)
	save_state()
	return true

func case_owner() -> CharacterBody3D:
	return residents_by_id.get(crime.get("owner",""))

func case_contact() -> CharacterBody3D:
	var witnesses: Array = crime.get("witnesses",[])
	return case_owner() if witnesses.is_empty() else residents_by_id.get(witnesses.front())

func case_target(contact: CharacterBody3D) -> Vector3:
	if contact == null:
		return service_target(crime.id)
	return contact.sit_anchor if contact.sitting else contact.position

func investigate_case(officer: CharacterBody3D) -> void:
	var candidates := routines.keys()
	candidates.erase(officer)
	if candidates.is_empty():
		close_case(CASE_RESULTS[crime.kind])
		return
	var reachable := candidates.filter(func(member): return not town_route(officer.position,case_target(member),officer).is_empty())
	var owners := (reachable if not reachable.is_empty() else candidates).duplicate()
	if owners.size() > 1:
		owners.erase(residents_by_id.get(crime.get("finder","")))
	var owner: CharacterBody3D = owners.pick_random()
	reachable.erase(owner)
	reachable.sort_custom(func(a,b):
		return officer.position.distance_squared_to(case_target(a)) < officer.position.distance_squared_to(case_target(b)))
	crime.erase("finder")
	crime.officer = officer.resident_id
	crime.owner = owner.resident_id
	crime.witnesses = reachable.slice(0,2).map(func(member): return member.resident_id)
	crime_status = "Looking for the owner · " + crime.kind
	save_state()

func finish_case_question(officer: CharacterBody3D, contact: CharacterBody3D) -> void:
	if contact != case_owner():
		advance_case_witness()
		return
	var owner := contact
	var routine: Routine = routines[owner]
	routine.needs.Friendship = minf(100.0,routine.needs.Friendship+20.0)
	routine.needs.Boredom = minf(100.0,routine.needs.Boredom+15.0)
	var change := change_friendship(officer,owner,1)
	var result := "Parcel returned to " if crime.kind == PARCEL_CASE else "%s · Returned to " % CASE_RESULTS[crime.kind]
	var thanks: String = result + owner.resident_name + " · “Thank you!”"
	close_case(thanks + (" · +1 heart" if change > 0 else ""))

func advance_case_witness() -> void:
	crime.witnesses.pop_front()
	crime_status = "Looking for the owner · " + crime.kind
	save_state()

func close_case(result: String) -> void:
	crime.clear()
	crime_status = "Case closed · " + result
	save_state()

func fixture_access(key: Vector4i, direction: Vector2i):
	for tile: Vector2i in editor.cells(key,editor.pieces[key]):
		var at := tile+direction
		if Editor.on_board(at) and graph.nav.has_point(graph.id_at(at)) and graph.edge(tile,at).is_empty():
			return Editor.center(at)
	return null

func workplace_staff(id: String) -> Array:
	if id.is_empty():
		return []
	if stands.has(id):
		return stand_workers.get(id,[]).map(func(member_id): return residents_by_id[member_id])
	var staff: Array = []
	for member_id: String in facility_jobs:
		var member: CharacterBody3D = residents_by_id[member_id]
		if facility_jobs[member_id] == id and not member.is_child:
			staff.append(member)
	return staff

func stand_worker(id: String) -> CharacterBody3D:
	var staff := workplace_staff(id)
	return staff[0] if not staff.is_empty() else null

func remove_stand_jobs(member_id: String) -> void:
	for id: String in stand_workers.keys():
		var staff: Array = stand_workers[id]
		if member_id in staff:
			staff = staff.duplicate()
			staff.erase(member_id)
			if staff.is_empty():
				stand_workers.erase(id)
			else:
				stand_workers[id] = staff

func assign_stand(id: String, worker: CharacterBody3D, replace := -1) -> bool:
	if not stands.has(id) or save_error or (worker != null and worker.is_child):
		return false
	var staff: Array = stand_workers.get(id,[]).duplicate()
	if replace >= staff.size() or (worker != null and (not has_reachable_bed(worker) or worker.resident_id in staff or (replace < 0 and staff.size() >= MAX_STAFF))):
		return false
	var previous := stand_workers.duplicate()
	var previous_jobs := facility_jobs.duplicate()
	if worker == null:
		if staff.is_empty():
			return false
		staff.remove_at(maxi(0,replace))
	else:
		remove_stand_jobs(worker.resident_id)
		facility_jobs.erase(worker.resident_id)
		if replace < 0:
			staff.append(worker.resident_id)
		else:
			staff[replace] = worker.resident_id
	if staff.is_empty():
		stand_workers.erase(id)
	else:
		stand_workers[id] = staff
	if save_state():
		for routine: Routine in routines.values():
			routine.refresh()
		update_uniforms()
		return true
	stand_workers = previous
	facility_jobs = previous_jobs
	return false

func stand_sources(kind: String, resident: CharacterBody3D, ignore_hours := false) -> Array[Dictionary]:
	var sources: Array[Dictionary] = []
	for id: String in stands:
		var stand: Dictionary = stands[id]
		if stand.name == kind and (workplace_configured(id) if ignore_hours else workplace_ready(id)) and resident not in workplace_staff(id):
			sources.append({"name":kind,"at":stand.front,"id":id})
	return sources

func grocery_sources(resident: CharacterBody3D, ignore_hours := false) -> Array[Dictionary]:
	var sources := stand_sources("Grocery stand",resident,ignore_hours)
	var bought: Dictionary = purchases.get(resident.resident_id,{})
	for register: int in grocery_registers():
		var location := store(register)
		if not grocery_ready(location,ignore_hours) or (location.structures.size() == 1 and resident in workplace_staff(location.structures[0])):
			continue
		var choice := ""
		var fewest_purchases := INF
		for product: String in PRODUCTS:
			if product_stock(location.register_id,product) <= 0 or grocery_product_slots(location,product).is_empty():
				continue
			if choice.is_empty():
				choice = product
			if product in PRODUCE:
				var count: int = bought.get(product,0)
				if count < fewest_purchases:
					choice = product
					fewest_purchases = count
		if not choice.is_empty():
			sources.append({
				"name":"Grocery shop", "at":Editor.center(location.slots["Trolley return"].at),
				"id":"", "register":location.register_id, "product":choice,
			})
	return sources

func grocery_ready(room: Routes.Room, ignore_hours := false) -> bool:
	if room.register_id < 0 or not room.grocery_problem.is_empty():
		return false
	if ignore_hours:
		return room.structures.is_empty() or facility_configured(room.structures[0])
	return (services_open() and not closed_shops.has(grocery_venue_id(room))
		and (room.structures.is_empty() or facility_ready(room.structures[0])))

func grocery_checkout_station(room: Routes.Room, guest: CharacterBody3D) -> Dictionary:
	var chosen := {}
	var shortest := INF
	var nearest := INF
	for station: Dictionary in staffed_stations(room.structures[0]):
		var counter: Dictionary = station.guest
		var length := routines.values().filter(func(customer): return customer.counter_line.get("key") == counter.key).size()
		var at := Editor.center(counter.at)
		var distance := guest.position.distance_squared_to(at)
		if (length < shortest or (length == shortest and distance < nearest)) and not town_route(guest.position,at,guest).is_empty():
			chosen = station
			shortest = length
			nearest = distance
	return chosen

func grocery_product_slots(room: Routes.Room, product: String) -> Array:
	if product in BUTCHER_PRODUCTS:
		return room.service_slots.get(Facilities.BUTCHER_COUNTER,[])
	var fixture := "Grocery shelf"
	var display := ""
	if product in CHILLED:
		fixture = "Fridge"
		display = Facilities.GLASS_FRIDGE
	elif product == "Bread" and not room.structures.is_empty() and facility_type(room.structures[0]) == Facilities.GROCERY:
		var bakery: Array = room.service_slots.get(Facilities.BAKERY_COUNTER,[]).filter(func(option): return option.has("back"))
		if not bakery.is_empty():
			return bakery
	elif product in PRODUCE:
		display = Facilities.PRODUCE_DISPLAY
	return room.service_slots.get(display,room.service_slots.get(fixture,[]))

func outdoor_spot(at: Vector3) -> Vector3:
	var cell := Editor.cell_at(Vector3(at.x,0,at.z)).clamp(Editor.WORLD.position,Editor.WORLD.end-Vector2i.ONE)
	var candidates: Array[Vector2i] = [cell]
	for direction: Vector2i in Editor.STEPS:
		candidates.append(cell+direction)
	for next in candidates:
		if Editor.WORLD.has_point(next) and graph.nav.has_point(graph.id_at(next)) and not graph.room_at.has(next) and not graph.paving.has(next):
			return Editor.center(next)
	var nearest: int = graph.nav.get_closest_point(Editor.center(cell))
	return graph.nav.get_point_position(nearest) if nearest >= 0 else at

func stand_purchase(resident: CharacterBody3D) -> void:
	var bag: Dictionary = purchases.get_or_add(resident.resident_id,{})
	bag["Groceries"] = int(bag.get("Groceries",0)) + 1

func store(id: int) -> Routes.Room:
	return graph.stores.get(id)

func grocery_registers() -> Array:
	return graph.stores.keys().filter(func(register): return store(register).register_id == register)

func bed_plot(id: String) -> Routes.Room:
	return graph.bed_rooms.get(id)

func has_workplace() -> bool:
	return graph.rooms.any(is_workplace)

func is_workplace(location: Routes.Room) -> bool:
	if location.fridges.is_empty() or not location.structures.is_empty():
		return false
	if location.slots.has("Register"):
		return true
	return not households.values().any(func(routine): return location.bed_locations.has(routine.bed_id))

func can_use_fridge(member: CharacterBody3D, location: Routes.Room) -> bool:
	if location == null:
		return false
	if bed_plot(routines[member].bed_id) == location and (location.structures.is_empty() or facility_type(location.structures[0]) == Facilities.HOME):
		return true
	return services_open() and ((member in workers and is_workplace(location))
		or (location.structures.size() == 1 and facility_type(location.structures[0]) == Facilities.GROCERY and facility_jobs.get(member.resident_id) == location.structures[0]))

func has_meal(resident: CharacterBody3D) -> bool:
	if leisure.count(resident,"produce") > 0 or leisure.count(resident,"pastries") > 0:
		return true
	for room in graph.rooms:
		if can_use_fridge(resident,room) and room.fridges.keys().any(func(id): return food_stock(id) > 0):
			return true
	return not stand_sources("Fast food cart",resident).is_empty() or graph.structure_types.keys().any(
		func(id): return facility_type(id) in Facilities.MEAL_VENUES and not visit_slot(id,resident).is_empty())

func grocery_inventory_id(plot: int) -> int:
	var room := store(plot)
	if room == null or room.structures.is_empty() or facility_type(room.structures[0]) != Facilities.GROCERY:
		return plot
	if not grocery_stock.has(room.register_id):
		for register: int in graph.stores:
			if graph.stores[register] == room and grocery_stock.has(register):
				return register
	return room.register_id

func product_stock(plot: int, product: String) -> int:
	plot = grocery_inventory_id(plot)
	return grocery_stock.get(plot,{}).get(product,GROCERY_STOCK if product in STAPLES else 0)

func update_crop_art() -> void:
	for id: String in crop_beds:
		var ready_at: float = crop_ready_at.get_or_add(id,game_time+CROP_GROW_SECONDS)
		var growth := clampf(1.0-(ready_at-game_time)/CROP_GROW_SECONDS,0.0,1.0)
		var plants: Node3D = crop_beds[id]
		plants.scale.y = lerpf(.16,1.0,growth)
		if beds_needing_compost.has(id):
			plants.hide()

func farm_delivery_slot(register: int) -> Dictionary:
	var room := store(register)
	if room == null or not room.grocery_problem.is_empty():
		return {}
	return room.slots["Grocery shelf"]

func gate_can_close(key: Vector4i) -> bool:
	var gate: Node3D = editor.nodes[key]
	for resident: Resident in routines:
		var local := gate.to_local(resident.global_position)
		if absf(local.y) > .6:
			continue
		var distance := Vector2(maxf(0.0,absf(local.x)-Editor.STEP/2),maxf(0.0,absf(local.z)-.055))
		if distance.length() < .32*resident.visual.scale.x:
			return false
	return true

func farm_gate_ready(resident: Resident, current: Vector2i, target: Vector2i, farm: String) -> bool:
	var gap := (target-current).abs()
	if gap.x+gap.y != 1:
		return true
	var key := Editor.edge_key(current,target)
	var piece: Array = editor.pieces.get(key,[""])
	if piece[0] not in Editor.GATES or Editor.gate_is_open(piece):
		return true
	if farm not in [graph.structure_id(current),graph.structure_id(target)]:
		return false
	var gate: Node3D = editor.nodes[key]
	var passage: Dictionary = farm_gate_passages.get(key,{})
	if not is_instance_valid(passage.get("gate")) or passage.gate != gate:
		editor.swing_gate(gate,true)
	farm_gate_passages[key] = {"gate":gate,"farmer":resident,"target":target}
	return gate.get_meta("gate_angle") >= PI/3

func close_farm_gates() -> void:
	for key: Vector4i in farm_gate_passages.keys():
		var passage: Dictionary = farm_gate_passages[key]
		if not is_instance_valid(passage.gate) or editor.nodes.get(key) != passage.gate:
			farm_gate_passages.erase(key)
			continue
		if is_instance_valid(passage.farmer) and routines.has(passage.farmer):
			var routine: Routine = routines[passage.farmer]
			if not routine.assigned_farm().is_empty() and Editor.cell_at(passage.farmer.position) != passage.target \
				and not routine.waypoints.is_empty() and Editor.cell_at(routine.waypoints[0]) == passage.target:
				continue
		if gate_can_close(key):
			editor.swing_gate(passage.gate,false)
			farm_gate_passages.erase(key)

func low_stock_crops(register: int) -> Array:
	return Facilities.CROPS.filter(func(crop): return product_stock(register,crop) <= LOW_STOCK)

func low_on_produce(register: int) -> bool:
	return not low_stock_crops(register).is_empty()

func update_farm_bunny() -> void:
	if bunny != null:
		if game_time >= bunny_leaves_at:
			shoo_bunny()
		return
	if game_time < next_bunny_at:
		return
	var sites := graph.structure_types.keys()
	sites.shuffle()
	for id: String in sites:
		if facility_type(id) != Facilities.FARM or not facility_ready(id):
			continue
		for target: Dictionary in graph.structure_rooms[id].service_slots.get(Facilities.CROP_BED,[]):
			if beds_needing_compost.has(target.id) or crop_ready_at[target.id]-game_time > CROP_GROW_SECONDS*.4:
				continue
			var at := Editor.center(target.at)
			var worker := facility_worker(id)
			if town_route(worker.position,at,worker,id).is_empty():
				continue
			bunny_farm = id
			bunny_slot = target
			bunny_leaves_at = game_time+45.0
			bunny = Editor.FacilityArt.garden_bunny(editor)
			var toward := Editor.center(target.face)-at
			bunny.position = at+toward*.57+Vector3.UP*.29
			bunny.rotation.y = atan2(toward.x,toward.z)
			return

func shoo_bunny() -> void:
	if bunny == null:
		return
	var runner := bunny
	bunny = null
	var start := runner.position
	var ground := Editor.center(bunny_slot.at)
	var toward := ground-start
	toward.y = 0.0
	var away := toward.normalized().rotated(Vector3.UP,.65)
	runner.rotation.y = atan2(away.x,away.z)
	var escape := runner.create_tween()
	escape.tween_method(func(distance: float):
		runner.position = start+away*distance
		runner.position.y = lerpf(start.y,ground.y,smoothstep(0.0,.85,distance))+absf(sin(distance*4.7))*.24,
		0.0,2.7,.85)
	escape.tween_callback(runner.queue_free)
	bunny_farm = ""
	bunny_slot = {}
	next_bunny_at = game_time+randf_range(65.0,110.0)

func finish_farm_delivery(member: CharacterBody3D, bed: String, register: int) -> bool:
	register = grocery_inventory_id(register)
	var dropoff := farm_delivery_slot(register)
	var routine: Routine = routines.get(member)
	if (save_error or dropoff.is_empty() or member.position.distance_to(Editor.center(dropoff.at)) >= .14
		or not crop_beds.has(bed) or beds_needing_compost.has(bed) or crop_ready_at[bed] > game_time
		or routine == null or routine.farm_deliveries_today() >= FARM_DELIVERY_LIMIT):
		return false
	var crops := low_stock_crops(register)
	if crops.is_empty():
		return false
	var previous: Dictionary = grocery_stock.get(register,{}).duplicate()
	var inventory: Dictionary = grocery_stock.get_or_add(register,{})
	for crop: String in crops:
		inventory[crop] = product_stock(register,crop)+HARVEST_SIZE
	beds_needing_compost[bed] = true
	var previous_deliveries := routine.farm_deliveries
	routine.farm_deliveries = Vector2i(floori(game_time/DAY),routine.farm_deliveries_today()+1)
	if save_state():
		update_crop_art()
		return true
	grocery_stock[register] = previous
	beds_needing_compost.erase(bed)
	routine.farm_deliveries = previous_deliveries
	return false

func checkout(member: CharacterBody3D, plot: int, order: Array[String], station_key = null) -> bool:
	var location := store(plot)
	if order.is_empty() or location == null or not grocery_ready(location):
		return false
	if not location.structures.is_empty() and serving_worker(location.structures[0],station_key) == null:
		return false
	plot = grocery_inventory_id(plot)
	var quantities := {}
	for product in order:
		quantities[product] = quantities.get(product,0)+1
		if product not in PRODUCTS or quantities[product] > product_stock(plot,product) or grocery_product_slots(location,product).is_empty():
			return false
	var previous_stock := grocery_stock.duplicate(true)
	var previous_purchases := purchases.duplicate(true)
	var previous_pending_build := pending_build_venue
	var inventory: Dictionary = grocery_stock.get_or_add(plot,{})
	var bag: Dictionary = purchases.get_or_add(member.resident_id,{})
	for product: String in quantities:
		inventory[product] = product_stock(plot,product)-quantities[product]
		bag[product] = bag.get(product,0)+quantities[product]
	var venue := grocery_venue_id(location)
	finish_build_use(venue)
	if save_state():
		return true
	grocery_stock = previous_stock
	purchases = previous_purchases
	pending_build_venue = previous_pending_build
	return false

func low_grocery_section(register: int) -> String:
	var location := store(register)
	if location == null:
		return ""
	for fixture in STOCK_FIXTURES:
		if not location.slots.has(fixture):
			continue
		for product: String in grocery_stock_section(location,fixture):
			if product_stock(register,product) <= LOW_STOCK:
				return fixture
	return ""

func grocery_stock_section(room: Routes.Room, fixture: String) -> Array:
	var key: Vector4i = room.slots[fixture].key
	return STAPLES.filter(func(product):
		return grocery_product_slots(room,product).any(func(option): return option.key == key))

func grocery_stocking_worker(register: int) -> CharacterBody3D:
	for routine: Routine in routines.values():
		if routine.restock_register == register:
			return routine.resident
	return null

func can_restock_grocery(member: CharacterBody3D, register: int) -> bool:
	var room := store(register)
	if not services_open() or save_error or room == null or not room.grocery_problem.is_empty():
		return false
	if room.structures.is_empty():
		return member in workers
	var id: String = room.structures[0]
	return facility_type(id) == Facilities.GROCERY and facility_jobs.get(member.resident_id) == id and facility_ready(id)

func orange_tree_total(key: Vector4i) -> int:
	var item: Array = editor.pieces.get(key,[])
	if item.size() == 3 and item[0] == Editor.Landscape.ORANGE_TREE:
		return orange_harvests.get(item[2],0)
	return 0

func amenity_id(key: Vector4i) -> String:
	var item: Array = editor.pieces.get(key,[])
	return item[2] if item.size() == 3 and item[0] in Editor.TRACKED_AMENITIES else ""

func record_amenity_use(key: Vector4i) -> void:
	var id := amenity_id(key)
	if not id.is_empty():
		amenity_uses[id] = amenity_uses.get(id,0)+1
		save_in = 0.0

func record_orange_harvest(key: Vector4i) -> void:
	var item: Array = editor.pieces.get(key,[])
	if item.size() == 3 and item[0] == Editor.Landscape.ORANGE_TREE:
		var id: String = item[2]
		orange_harvests[id] = orange_harvests.get(id,0)+ORANGE_HARVEST_SIZE
		save_in = 0.0

func orange_dropoff(member: CharacterBody3D, target: Dictionary) -> Dictionary:
	if save_error or leisure.count(member,"oranges") == 0:
		return {}
	var room: Routes.Room = graph.fixture_rooms.get(target.key)
	if room != null and room.register_id >= 0 and services_open() and not closed_shops.has(grocery_venue_id(room)):
		for display: Dictionary in grocery_product_slots(room,Facilities.ORANGES):
			if display.key == target.key and display.at == target.at:
				var space := GROCERY_STOCK-product_stock(room.register_id,Facilities.ORANGES)
				return {"register":grocery_inventory_id(room.register_id),"space":space} if space > 0 else {}
	var item: Array = editor.pieces.get(target.key,[])
	if item.size() != 3 or item[0] not in Facilities.FRIDGES:
		return {}
	if room != null and not can_use_fridge(member,room) and member not in refill_members(item[2]):
		if room.register_id >= 0 or (not room.structures.is_empty() and facility_type(room.structures[0]) != Facilities.HOME):
			return {}
	var space := CAPACITY-food_stock(item[2])
	return {"fridge":item[2],"space":space} if space > 0 else {}

func drop_off_oranges(member: CharacterBody3D, target: Dictionary) -> int:
	if editor.cell_at(member.position) != target.at or not graph.edge(target.at,target.face).is_empty():
		return 0
	var destination := orange_dropoff(member,target)
	if destination.is_empty():
		return 0
	var amount := mini(leisure.count(member,"oranges"),destination.space)
	if destination.has("register"):
		var inventory: Dictionary = grocery_stock.get_or_add(destination.register,{})
		inventory[Facilities.ORANGES] = product_stock(destination.register,Facilities.ORANGES)+amount
	else:
		set_food(destination.fridge,food_stock(destination.fridge)+amount)
	leisure.add(member,"oranges",-amount)
	return amount

func restock_grocery_section(member: CharacterBody3D, register: int, fixture: String, picked_oranges := false) -> bool:
	register = grocery_inventory_id(register)
	if fixture not in STOCK_FIXTURES or not can_restock_grocery(member,register) or not store(register).slots.has(fixture):
		return false
	var room := store(register)
	var slot: Dictionary = room.slots[fixture]
	if member.position.distance_to(Editor.center(slot.at)) >= .14:
		return false
	var oranges := product_stock(register,Facilities.ORANGES)
	if picked_oranges and (oranges > LOW_STOCK or not grocery_product_slots(room,Facilities.ORANGES).any(func(option): return option.key == slot.key)):
		return false
	var previous: Dictionary = grocery_stock.get(register,{}).duplicate()
	var inventory: Dictionary = grocery_stock.get_or_add(register,{})
	if picked_oranges:
		inventory[Facilities.ORANGES] = oranges+ORANGE_HARVEST_SIZE
	else:
		for product: String in grocery_stock_section(room,fixture):
			if product_stock(register,product) <= GROCERY_STOCK:
				inventory.erase(product)
	if save_state():
		return true
	grocery_stock[register] = previous
	return false

func restock_grocery(plot: int) -> void:
	plot = grocery_inventory_id(plot)
	var previous: Dictionary = grocery_stock.get(plot,{})
	grocery_stock[plot] = {}
	for crop: String in Facilities.CROPS + [Facilities.ORANGES]:
		if previous.has(crop) and (crop not in STAPLES or previous[crop] > GROCERY_STOCK):
			grocery_stock[plot][crop] = previous[crop]
	if not save_state():
		grocery_stock[plot] = previous

func food_stock(id: String) -> int:
	var room: Routes.Room = graph.fridge_rooms.get(id)
	var starts_empty := room != null and room.structures.size() == 1 and facility_type(room.structures[0]) in Facilities.STOCKED_MEAL_VENUES
	return stock.get(id,0 if starts_empty else STARTING_STOCK)

func unreserved_food(id: String) -> int:
	var portions := food_stock(id)
	for routine: Routine in routines.values():
		if routine.using_fridge == id:
			portions -= 1
	return portions

func dining_stock(id: String) -> int:
	var portions := 0
	var room: Routes.Room = graph.structure_rooms.get(id)
	if room != null:
		for fridge: String in room.fridges:
			portions += food_stock(fridge)
	return portions

func cafe_serves_coffee_only(id: String) -> bool:
	var room: Routes.Room = graph.structure_rooms.get(id)
	return facility_type(id) == Facilities.CAFE and room != null and not room.fixtures.has("Fridge")

func available_dining_portions(id: String) -> int:
	if cafe_serves_coffee_only(id):
		return routines.size()
	var portions := dining_stock(id)
	var cafe := facility_type(id) == Facilities.CAFE
	for routine: Routine in routines.values():
		if routine.visit_id == id and (not routine.slot.is_empty() if cafe else routine.timer > 0):
			portions -= 1
	return portions

func consume_dining_portions(id: String, portions: int) -> bool:
	if cafe_serves_coffee_only(id):
		return true
	if dining_stock(id) < portions:
		return false
	for fridge: String in graph.structure_rooms[id].fridges:
		var stock_left := food_stock(fridge)
		var served := mini(stock_left,portions)
		if served > 0:
			set_food(fridge,stock_left-served)
			portions -= served
		if portions == 0:
			break
	return true

func set_food(id: String, portions: int) -> void:
	stock[id] = clampi(portions,0,CAPACITY)
	save_in = 0.0

func fridge_slot(id: String) -> Dictionary:
	var room: Routes.Room = graph.fridge_rooms.get(id)
	return room.fridges.get(id,{}) if room != null else {}

func closed_fridge_shop(id: String) -> String:
	var slot := fridge_slot(id)
	if slot.is_empty():
		return ""
	var shop: String = graph.nav.shop_points.get(graph.id_at(slot.at),"")
	return shop if closed_shops.has(shop) else ""

func refill_assignee(id: String) -> CharacterBody3D:
	for member: CharacterBody3D in routines:
		if Routine.refill_action(id) in routines[member].queue:
			return member
	return null

func refill_members(id: String) -> Array:
	var room: Routes.Room = graph.fridge_rooms.get(id)
	if room == null or not room.fridges.has(id):
		return []
	if room.structures.size() == 1 and facility_type(room.structures[0]) in Facilities.STOCKED_MEAL_VENUES:
		return workplace_staff(room.structures[0])
	return routines.keys().filter(func(member): return can_use_fridge(member,room))

func request_refill(id: String) -> CharacterBody3D:
	var assigned := refill_assignee(id)
	if assigned != null:
		return assigned
	var members := refill_members(id)
	if members.is_empty() or food_stock(id) == CAPACITY:
		return null
	if id in grocery_drone.paid or grocery_drone.orders.has(id):
		if not grocery_drone.orders.has(id):
			grocery_drone.restore_parcel(id,members.front())
		if grocery_drone.orders.has(id):
			var member: CharacterBody3D = grocery_drone.orders[id].member
			var routine: Routine = routines[member]
			if (grocery_drone.ready(id) and member in members and not routine.being_carried and not routine.nearby_chat
				and routine.queue.is_empty() and routine.work_id.is_empty() and routine.direct_fixture == null
				and routine.manual_seat == null and not routine.morning_pending() and routine.retry <= 0
				and routine.night_phase != TimeOfDay.OVERNIGHT):
				var front: Vector3 = grocery_drone.orders[id].front
				var fridge: Dictionary = fridge_slot(id)
				if (not fridge.is_empty() and not town_route(front,Editor.center(fridge.at),member).is_empty()
					and not town_route(member.position,front,member).is_empty()):
					routine.request(Routine.refill_action(id))
			return member
		return null
	if not closed_fridge_shop(id).is_empty():
		return null
	members = members.filter(func(member):
		var routine: Routine = routines[member]
		return routine.checkout_plot < 0 and routine.restock_register < 0 and routine.farm_task.is_empty() and not grocery_sources(member).is_empty())
	if members.is_empty():
		return null
	var member: CharacterBody3D = members.pick_random()
	if not grocery_drone.dispatch(id,member,grocery_sources(member)):
		routines[member].request(Routine.refill_action(id))
	return member

func toggle_work(candidate: CharacterBody3D) -> void:
	var previous := workers.duplicate()
	if candidate in workers:
		workers.erase(candidate)
	elif not candidate.is_child and has_reachable_bed(candidate) and has_workplace():
		workers.append(candidate)
	else:
		return
	if not save_state():
		workers.assign(previous)
		return
	update_shop_locks()
	update_uniforms()
	if candidate not in workers:
		for location in graph.rooms:
			for id in location.fridges:
				routines[candidate].cancel(Routine.refill_action(id))

func day_start() -> float:
	return CAFE_OPEN if has_cafe else MORNING

func time_of_day() -> TimeOfDay:
	var time := fposmod(game_time,DAY)
	if time < day_start():
		return TimeOfDay.OVERNIGHT
	return TimeOfDay.EVENING if time >= CLOSING else TimeOfDay.DAYTIME

func services_open() -> bool:
	var time := fposmod(game_time,DAY)
	return time >= SHOP_OPEN and time < SHOP_CLOSE

func within_service_hours(id: String) -> bool:
	var type := facility_type(id)
	var time := fposmod(game_time,DAY)
	var hours: Array = SERVICE_HOURS.get(type,[])
	if not hours.is_empty():
		return time >= hours[0] and time < hours[1]
	return type in [Facilities.HOME,Facilities.SHARED_LOBBY,Facilities.BUS_DEPOT] or services_open()

func clock_time_label(time: float) -> String:
	return "%02d:%02d" % [floori(time/HOUR),floori(fposmod(time,HOUR))]

func index_shops() -> void:
	shop_doors.clear()
	shop_approaches.clear()
	has_cafe = Facilities.CAFE in graph.structure_types.values()
	var points := {}
	for room: Routes.Room in graph.rooms:
		var id := ""
		if room.structures.size() == 1 and facility_type(room.structures[0]) in INDOOR_SHOPS:
			id = room.structures[0]
		elif room.structures.is_empty() and room.register_id >= 0 and not graph.private_homes.has(room):
			id = grocery_venue_id(room)
		if id.is_empty():
			continue
		var doors := {}
		var approaches: Array[Vector2i] = []
		for cell: Vector2i in room.cells:
			points[graph.id_at(cell)] = id
			for step: Vector2i in Editor.STEPS:
				var outside := cell+step
				if not room.cells.has(outside) and graph.edge(cell,outside) == "Door":
					doors[Editor.edge_key(cell,outside)] = true
					if graph.connected(cell,outside) and outside not in approaches:
						approaches.append(outside)
			for landing: Vector2i in graph.lift_links.get(cell,[]):
				if not room.cells.has(landing) and landing not in approaches:
					approaches.append(landing)
		shop_doors[id] = doors
		shop_approaches[id] = approaches
	graph.nav.shop_points = points
	graph.path_nav.shop_points = points
	graph.nav.closed_shops = closed_shops
	graph.path_nav.closed_shops = closed_shops

func update_shop_locks() -> void:
	closed_shops.clear()
	var day := floori(game_time/DAY)
	shop_lock_day = day
	scheduled_service_period = SERVICE_CHANGES.bsearch(fposmod(game_time,DAY),false)
	var locked_doors := {}
	for id: String in shop_doors:
		var needs_opener: bool = not workers.is_empty() if id.begins_with("grocery:") else visit_requires_staff(id)
		# Shops are already open on the starting day.
		if within_service_hours(id) and (not needs_opener or shop_open_day.get(id,0) == day):
			continue
		closed_shops[id] = true
		locked_doors.merge(shop_doors[id])
	for key: Vector4i in shop_door_art.keys():
		var panel: Node3D = shop_door_art[key]
		if is_instance_valid(panel) and panel.get_parent() == editor.nodes.get(key) and locked_doors.has(key):
			continue
		if is_instance_valid(panel):
			panel.hide()
			panel.queue_free()
		shop_door_art.erase(key)
	for key: Vector4i in locked_doors:
		if not shop_door_art.has(key):
			shop_door_art[key] = editor.draw_locked_door(key)

func shop_opener(id: String) -> CharacterBody3D:
	if id.begins_with("grocery:"):
		return workers.front() if not workers.is_empty() else null
	return facility_worker(id)

func opening_shop_for(member: CharacterBody3D) -> String:
	if closed_shops.is_empty():
		return ""
	var id: String = facility_jobs.get(member.resident_id,"")
	if closed_shops.has(id) and within_service_hours(id) and not shop_approaches[id].is_empty() and shop_opener(id) == member:
		return id
	if not workers.is_empty() and workers.front() == member and services_open():
		for shop: String in closed_shops:
			if shop.begins_with("grocery:") and not shop_approaches[shop].is_empty():
				return shop
	return ""

func unlock_shop(id: String) -> void:
	shop_open_day[id] = floori(game_time/DAY)
	save_in = 0.0
	next_decision = 0.0
	update_shop_locks()

func seconds_until_morning() -> float:
	var time := fposmod(game_time,DAY)
	var start := day_start()
	return seconds_until_midnight()+NIGHT_SECONDS if time >= CLOSING else (start-time)*NIGHT_SECONDS/start

func seconds_until_midnight() -> float:
	return (DAY-fposmod(game_time,DAY))/EVENING_RATE

func seconds_since_closing() -> float:
	return (fposmod(game_time,DAY)-CLOSING)/EVENING_RATE

func plan_evening_visits() -> void:
	var paired := {}
	for host: Routine in households.values():
		var room := bed_plot(host.bed_id)
		if paired.has(host) or is_player_controlled(host.resident) or host.wants_bedtime() or host.visit_id == Facilities.MOVIE_NIGHT or not has_reachable_bed(host.resident):
			continue
		for guest: Routine in households.values():
			if guest == host or paired.has(guest) or is_player_controlled(guest.resident) or guest.wants_bedtime() or guest.visit_id == Facilities.MOVIE_NIGHT:
				continue
			if not are_friends(host.resident,guest.resident) or not has_reachable_bed(guest.resident) or bed_plot(guest.bed_id) == room:
				continue
			if town_route(guest.resident.position,Editor.center(room.beds[host.bed_id].at),guest.resident).is_empty():
				continue
			guest.evening_host = host.resident
			paired[host] = true
			paired[guest] = true
			break

func advance_clock(elapsed: float) -> void:
	var time := fposmod(game_time,DAY)
	var start := day_start()
	if time >= start and time < CLOSING:
		var until_evening := CLOSING-time
		if elapsed < until_evening:
			game_time += elapsed
			return
		elapsed -= until_evening
		game_time = game_time-time+CLOSING
		time = CLOSING
	if time >= CLOSING:
		var until_midnight := (DAY-time)/EVENING_RATE
		if elapsed < until_midnight:
			game_time += elapsed*EVENING_RATE
			return
		elapsed -= until_midnight
		game_time = game_time-time+DAY
		time = 0.0
	var remaining := seconds_until_morning()
	if elapsed >= remaining:
		game_time = game_time-time+start+(elapsed-remaining)
	else:
		game_time += elapsed*start/NIGHT_SECONDS

func decide(delta: float) -> void:
	var previous_time := game_time
	advance_clock(delta)
	bus.tick(delta,previous_time)
	var phase := time_of_day()
	var phase_changed := scheduled_phase != phase
	var day_changed := shop_lock_day != floori(game_time/DAY)
	if day_changed:
		for routine: Routine in routines.values():
			if routine.skincare_glow_day >= 0:
				routine.skincare_glow_day = -1
				routine.resident.set_skin_glow(false)
	var service_period := SERVICE_CHANGES.bsearch(fposmod(game_time,DAY),false)
	if phase_changed or day_changed or scheduled_service_period != service_period:
		update_shop_locks()
		update_uniforms()
	if phase_changed or day_changed:
		next_decision = 0.0
	if phase_changed:
		scheduled_phase = phase
		if phase == TimeOfDay.EVENING:
			plan_evening_visits()
		else:
			for routine: Routine in routines.values():
				routine.evening_host = null
	next_decision -= delta
	if next_decision > 0:
		return
	next_decision = 1.0
	update_crop_art()
	update_farm_bunny()
	schedule_school()
	if phase == TimeOfDay.OVERNIGHT:
		return
	collect_daily_laundry()
	if phase == TimeOfDay.DAYTIME and crime.is_empty() and crime_day < floori(game_time/DAY) and fposmod(game_time,DAY) >= 8.5*HOUR:
		for id: String in graph.structure_types:
			if facility_type(id) == Facilities.POLICE and report_crime(id):
				break
	if phase == TimeOfDay.DAYTIME:
		for id: String in grocery_drone.paid:
			request_refill(id)
	if phase == TimeOfDay.DAYTIME:
		var hour := fposmod(game_time,DAY)/HOUR
		var midnight := floorf(game_time/DAY)*DAY
		if hour >= 16.75 or planter_due.values().any(func(due): return due < midnight):
			schedule_planter_watering()
		sports.schedule_outings()
	schedule_sunset_watch()
	schedule_garden_watch()
	for routine: Routine in routines.values():
		routine.choose_activity()
	schedule_present_shake()
	if phase == TimeOfDay.EVENING:
		return
	for location in graph.rooms:
		for id: String in location.fridges:
			if food_stock(id) <= LOW_STOCK and id not in grocery_drone.paid:
				request_refill(id)
	for routine: Routine in routines.values():
		routine.try_drink_water()
	for routine: Routine in routines.values():
		find_social_chat(routine,true)
	for routine: Routine in routines.values():
		routine.choose_free_time_fun()

func schedule_present_shake() -> void:
	if graph.present_spots.is_empty() or last_present_shake_day == floori(game_time/DAY):
		return
	var candidates := routines.values()
	if candidates.any(func(routine): return routine.visit_id == Facilities.PRESENT_SHAKE):
		return
	candidates.shuffle()
	for routine: Routine in candidates:
		if routine.resident.sitting or not routine.available_for_free_time():
			continue
		var spot := visit_slot(Facilities.PRESENT_SHAKE,routine.resident)
		if not spot.is_empty():
			routine.start_outing(Facilities.PRESENT_SHAKE,spot)
			return

func location_at(at: Vector3) -> Routes.Room:
	return graph.room_at.get(editor.cell_at(at))

func town_route(start: Vector3, destination: Vector3, member: CharacterBody3D = null, farm := "", blocked_room: Array = [], ignore_shop_locks := false) -> Array[Vector3]:
	var blocked_homes := {}
	if member != null:
		for room in graph.private_homes:
			if not can_enter_home(member,room):
				blocked_homes[room] = true
	if farm.is_empty():
		return graph.route(start,destination,blocked_homes,blocked_room,ignore_shop_locks)
	return graph.farm_route(start,destination,farm,blocked_homes)

func free_beds() -> Array[String]:
	var available: Array[String] = []
	for location in graph.rooms:
		if not location.problem.is_empty():
			continue
		for bed: String in location.beds:
			if bed_owner(bed) == null:
				available.append(bed)
	return available

func add_resident(candidate: CharacterBody3D, bed: String) -> void:
	var routine: Routine = routines[candidate]
	households[candidate] = routine
	routine.move_in(bed)
	update_bed_assignment_hints()

func move_in(candidate: CharacterBody3D) -> void:
	var routine: Routine = households.get(candidate)
	if routine != null and bed_plot(routine.bed_id) != null:
		return
	var available := free_beds()
	if available.is_empty():
		return
	var assigned := available[0]
	assign_bed(candidate,assigned)

func bed_owner(bed: String) -> CharacterBody3D:
	for member: CharacterBody3D in households:
		if households[member].bed_id == bed:
			return member
	return null

func sunset_cuddle_elapsed() -> float:
	var time := fposmod(game_time,DAY)
	var evening_seconds := (TownSky.SUNSET_HOUR*HOUR-maxf(time,CLOSING))/EVENING_RATE
	return 3.0-evening_seconds-maxf(0.0,CLOSING-time)

func schedule_sunset_watch() -> void:
	var day := floori(game_time/DAY)
	var hour := fposmod(game_time,DAY)/HOUR
	if hour < 17.65 or hour >= TownSky.SUNSET_HOUR:
		return
	var members := routines.values().filter(func(routine: Routine): return routine.can_watch_sunset(day))
	if members.is_empty():
		return
	var travel_limit := minf(13.0,3.0-sunset_cuddle_elapsed())
	if members.size() >= 2 and sunset_watch_day != day and sunset_cuddle_elapsed() < -1.0 \
			and not routines.values().any(func(routine: Routine): return routine.slot.has("sunset_partner")):
		schedule_sunset_pair(members,minf(13.0,-sunset_cuddle_elapsed()-1.0))
	var booked := {}
	for routine: Routine in routines.values():
		if routine.slot.has("sunset"):
			booked[routine.slot.at] = true
	for routine: Routine in members:
		if routine.slot.has("sunset"):
			continue
		var at: Vector3 = routine.resident.sit_anchor if routine.resident.sitting else routine.resident.position
		var origin := Editor.cell_at(Vector3(at.x,0,at.z))
		var candidates: Array[Vector2i] = []
		for y in range(-5,6):
			for x in range(-5,6):
				var cell := origin+Vector2i(x,y)
				if Editor.WORLD.has_point(cell) and not booked.has(cell) and not graph.enclosed.has(cell) \
						and not graph.paving.has(cell) and graph.nav.has_point(graph.id_at(cell)) \
						and not graph.enclosed.has(cell+Vector2i.UP) and graph.edge(cell,cell+Vector2i.UP).is_empty():
					candidates.append(cell)
		candidates.sort_custom(func(a: Vector2i,b: Vector2i):
			return a.distance_squared_to(origin) < b.distance_squared_to(origin))
		for cell in candidates:
			var route := routine.route_between(at,Editor.center(cell))
			if walk_seconds(at,route) <= travel_limit:
				routine.prepare_sunset({"at":cell},route)
				booked[cell] = true
				break

func schedule_sunset_pair(members: Array, travel_limit: float) -> void:
	var benches := {}
	for seat: Dictionary in outdoor_meal_seats(false):
		var bench: Node3D = editor.nodes[seat.key]
		if bench.basis.z.dot(TownSky.WEST) < .57 or graph.enclosed.has(seat.face) \
				or not bench_seat_free(bench,seat.bench_index):
			continue
		benches.get_or_add(seat.key,[]).append(seat)
	for pair: Array in benches.values():
		if pair.size() != 2:
			continue
		var first_spot := Editor.center(pair[0].at)
		var second_spot := Editor.center(pair[1].at)
		for first: Routine in members:
			var start: Vector3 = first.resident.sit_anchor if first.resident.sitting else first.resident.position
			var arriving := first.route_between(start,first_spot)
			if walk_seconds(start,arriving) > travel_limit:
				continue
			for second: Routine in members:
				if first == second:
					continue
				var other_start: Vector3 = second.resident.sit_anchor if second.resident.sitting else second.resident.position
				var joining := second.route_between(other_start,second_spot)
				if walk_seconds(other_start,joining) > travel_limit:
					continue
				first.prepare_sunset(pair[0],arriving,second.resident)
				second.prepare_sunset(pair[1],joining,first.resident)
				return

func schedule_garden_watch() -> void:
	var day := floori(game_time/DAY)
	var hour := fposmod(game_time,DAY)/HOUR
	var petal := hour >= 14.0 and hour < 16.5 and garden_watch_days.x != day
	var twilight := hour >= 17.9 and hour < 19.2 and garden_watch_days.y != day
	if not (petal or twilight) or graph.fishing_spots.is_empty() or Garden.weather_at(game_time,HOUR) == Garden.Weather.RAIN:
		return
	var members: Array = routines.values()
	if members.any(func(routine: Routine): return Routine.WATCH_GARDEN in routine.queue or Routine.WATCH_SUNSET in routine.queue):
		return
	members = members.filter(func(routine: Routine):
		return routine.available_for_free_time() and routine.night_phase == 0 and not routine.resident.sitting \
			and minf(routine.needs.Hunger,routine.needs.Tiredness) > 39.0)
	if members.is_empty():
		return
	var shores: Array = graph.fishing_spots
	if petal:
		var cherries: Array[Vector2i] = []
		for key: Vector4i in editor.pieces:
			if editor.pieces[key][0] == "Cherry blossom":
				cherries.append(Vector2i(key.y,key.z))
		shores = shores.filter(func(shore): return cherries.any(func(cell): return cell.distance_squared_to(shore.face) <= 16))
	if shores.is_empty():
		return
	var seats: Array = outdoor_meal_seats(false) if twilight else []
	var options: Array[Dictionary] = []
	for seat: Dictionary in seats:
		var bench: Node3D = editor.nodes[seat.key]
		if not bench_seat_free(bench,seat.bench_index):
			continue
		for shore: Dictionary in shores:
			var towards := Editor.center(shore.face)-bench_seat(bench,seat.bench_index)
			if towards.length_squared() < 8.0 and towards.dot(bench.basis.z) > .1:
				options.append(seat.merged({"water":shore.face,"pond_key":shore.key}))
				break
	var shore_options := shores.map(func(shore):
		return shore.merged({"water":shore.face,"pond_key":shore.key,"petal":petal}))
	for stops: Array in [options,shore_options]:
		for offset in stops.size():
			var option: Dictionary = stops[posmod(day+offset,stops.size())]
			for routine: Routine in members:
				if routine.resident.position.distance_squared_to(Editor.center(option.at)) > 32.0*32.0:
					continue
				if routine.route_to_slot(option,"Heading to the pond"):
					routine.queue.push_front(Routine.WATCH_GARDEN)
					return

func begin_garden_watch(target: Dictionary) -> void:
	var day := floori(game_time/DAY)
	if target.get("petal",false):
		garden_watch_days.x = day
		pond_petal_watched.emit(Editor.center(target.water)+Vector3.UP*.10)
	else:
		garden_watch_days.y = day
	save_in = 0.0

func is_raining() -> bool:
	return Garden.weather_at(game_time,HOUR) == Garden.Weather.RAIN

func schedule_planter_watering() -> void:
	if is_raining():
		return
	var idle: Array[Routine] = []
	var reserved := {}
	for routine: Routine in routines.values():
		if not routine.queue.is_empty() and routine.queue[0] == Routine.WATER_PLANTER:
			reserved[routine.slot.get("key",Editor.NONE)] = true
		elif routine.available_for_free_time() and not routine.morning_pending() and not routine.being_carried \
				and not bus.engaged(routine.resident) and routine.sport_id.is_empty() and routine.farm_task.is_empty() \
				and minf(routine.needs.Hunger,routine.needs.Tiredness) > 30.0:
			idle.append(routine)
	for key: Vector4i in planter_due:
		if idle.is_empty():
			return
		if planter_due[key] > game_time or reserved.has(key):
			continue
		var target: Dictionary = editor.planter_cells[key]
		for routine: Routine in idle:
			if routine.route_to_planter(target):
				routine.queue.push_front(Routine.WATER_PLANTER)
				idle.erase(routine)
				break

func can_assign_bed(bed: String) -> bool:
	var location := bed_plot(bed)
	return not save_error and location != null and location.problem.is_empty() and location.beds.has(bed)

func update_bed_assignment_hints() -> void:
	for key: Vector4i in editor.pieces:
		var item: Array = editor.pieces[key]
		if key.w == 1 and item[0] in Facilities.BEDS and item.size() > 2:
			var available := Facilities.bed_ids(item).any(
				func(bed): return can_assign_bed(bed) and bed_owner(bed) == null)
			editor.show_bed_assignment_hint(key,available)
			if item[0] in Facilities.BUNK_BEDS:
				place_bunk_ladder(key,item[2])
	editor.update_roof_alerts()

func place_bunk_ladder(key: Vector4i, bed_id: String) -> void:
	var room := bed_plot(bed_id)
	if room == null: return
	var frame: Node3D = editor.nodes[key]
	var ladder: Node3D = frame.get_node("BunkLadder")
	var foot := frame.to_global(Vector3(.155,0,1.45))
	var nearest := INF
	for slot: Dictionary in room.service_slots.get("Bed",[]):
		if slot.key != key or slot.id != bed_id: continue
		var access := Editor.center(slot.at)
		var distance := access.distance_squared_to(foot)
		if distance >= nearest: continue
		nearest = distance
		var tile := frame.to_local(Editor.center(slot.face))
		var direction := frame.to_local(access)-tile
		if absf(direction.x) > absf(direction.z):
			ladder.position = Vector3(.355*signf(direction.x),0,tile.z)
		else:
			ladder.position = Vector3(.155,0,1.15 if direction.z > 0 else -.35)
		ladder.rotation.y = atan2(direction.x,direction.z)

func assign_bed(candidate: CharacterBody3D, bed: String) -> bool:
	if not can_assign_bed(bed):
		return false
	var owner := bed_owner(bed)
	if owner == candidate:
		return true
	var changes := {candidate:bed}
	if owner != null:
		changes[owner] = routines[candidate].bed_id if has_reachable_bed(candidate) else ""
	var saved_beds := {}
	for member: CharacterBody3D in changes:
		saved_beds[member.resident_id] = changes[member]
	if not save_state(saved_beds):
		return false
	for member: CharacterBody3D in changes:
		var assigned: String = changes[member]
		if assigned.is_empty():
			households.erase(member)
			routines[member].reassign_bed(assigned)
		elif households.has(member):
			households[member].reassign_bed(assigned)
		else:
			add_resident(member,assigned)
	update_bed_assignment_hints()
	leisure.sync_art()
	draw_skincare_products()
	return true

func save_state(bed_changes := {}) -> bool:
	save_in = SAVE_INTERVAL
	if path.is_empty():
		return true
	if invalid_save_data:
		return false
	var cfg := snapshot_config(bed_changes)
	if cfg.save(path+".tmp") != OK or DirAccess.rename_absolute(path+".tmp",path) != OK:
		save_error = true
		update_bed_assignment_hints()
		return false
	if save_error:
		save_error = false
		update_bed_assignment_hints()
	return true

func snapshot_config(bed_changes := {}) -> ConfigFile:
	var saved := {}
	for member: CharacterBody3D in households:
		saved[member.resident_id] = households[member].bed_id
	for id: String in bed_changes:
		var bed: String = bed_changes[id]
		if bed.is_empty():
			saved.erase(id)
		else:
			saved[id] = bed
	var cfg := ConfigFile.new()
	cfg.set_value("home","beds",saved)
	cfg.set_value("home","food",stock)
	cfg.set_value("home","laundry_baskets",laundry_baskets)
	var saved_piles: Array[Vector2i] = []
	for cell: Vector2i in laundry_piles:
		for load_index in int(laundry_piles[cell]):
			saved_piles.append(cell)
	cfg.set_value("home","laundry_piles",saved_piles)
	cfg.set_value("venues","cinema_rubbish",cinema_rubbish)
	cfg.set_value("venues","cafe_spills",cafe_spills.keys())
	cfg.set_value("venues","shop_open_day",shop_open_day)
	if not pending_build_venue.is_empty():
		cfg.set_value("venues","pending_build_use",pending_build_venue)
	if not mayor_id.is_empty():
		cfg.set_value("town","mayor",mayor_id)
		cfg.set_value("town","mayor_interviews",mayor_interviews.keys())
	cfg.set_value("stands","time",game_time)
	cfg.set_value("town","last_present_shake_day",last_present_shake_day)
	cfg.set_value("stands","workers",stand_workers)
	if visitor_day == floori(game_time/DAY):
		cfg.set_value("venues","visitors",venue_visitors)
	cfg.set_value("grocery","stock",grocery_stock)
	cfg.set_value("garden","orange_harvests",orange_harvests)
	cfg.set_value("garden","planter_due",planter_due)
	cfg.set_value("garden","watch_days",garden_watch_days)
	cfg.set_value("garden","sunset_day",sunset_watch_day)
	cfg.set_value("town","amenity_uses",amenity_uses)
	cfg.set_value("grocery","doorstep_parcels",grocery_drone.paid)
	cfg.set_value("farms","ready_at",crop_ready_at)
	cfg.set_value("farms","beds_needing_compost",beds_needing_compost.keys())
	recycling.save_state(cfg)
	cfg.set_value("venues","leisure",leisure.snapshot())
	cfg.set_value("venues","bakery",bakery.snapshot())
	cfg.set_value("facilities","jobs",facility_jobs)
	cfg.set_value("facilities","job_order",facility_jobs.keys())
	cfg.set_value("facilities","waiters",restaurant_waiters)
	cfg.set_value("facilities","gym_programs",gym_programs)
	cfg.set_value("facilities","gym_last_workouts",gym_last_workouts)
	cfg.set_value("facilities","crime",crime)
	cfg.set_value("facilities","crime_day",crime_day)
	cfg.set_value("facilities","crime_status",crime_status)
	cfg.set_value("grocery","purchases",purchases)
	var names: Array[String] = []
	for worker in workers:
		names.append(worker.resident_id)
	cfg.set_value("home","workers",names)
	var saved_routines := {}
	for member: CharacterBody3D in routines:
		saved_routines[member.resident_id] = routines[member].snapshot()
	cfg.set_value("home","routines",saved_routines)
	cfg.set_value("social","friendships",friendships)
	cfg.set_value("walking","trails",trail_counts)
	cfg.set_value("walking","trail_idle",trail_idle)
	return cfg

func availability() -> String:
	if not graph.rooms.any(func(room): return room.problem.is_empty()):
		return "Build a move-in-ready home"
	var count := free_beds().size()
	return "All reachable beds assigned" if count == 0 else "%d free bed%s" % [count,"" if count == 1 else "s"]
