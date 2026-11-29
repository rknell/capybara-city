extends Node

signal friendship_changed(at: Vector3, change: int)

const Leisure = preload("res://scripts/leisure_activities.gd")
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
const CLOSING := 18.0 * HOUR
const EVENING_RATE := 4.0
const NIGHT_SECONDS := 8.0
const EVENING_VENUES := [Facilities.RESTAURANT,Facilities.CINEMA,Facilities.ARCADE]
const LAST_CALL_BUFFER := 2.0
enum TimeOfDay { DAYTIME, EVENING, OVERNIGHT }
const MAX_STAFF := 6
const STAPLES := ["Apples","Carrots","Bread","Rice","Oats","Milk","Yogurt","Cheese"]
const PRODUCTS := STAPLES + Facilities.FARM_PRODUCE
const CHILLED := ["Milk","Yogurt","Cheese"]
const GROCERY_STOCK := 6
const CROP_GROW_SECONDS := 35.0
const HARVEST_SIZE := 3
const STOCK_FIXTURES := ["Grocery shelf","Fridge"]
const PARCEL_CASE := "Missing parcel"
const CASE_RESULTS := {
	PARCEL_CASE: "Missing parcel found",
	"Lost library book": "Library book recovered",
	"Missing picnic basket": "Picnic basket found",
	"Runaway sunhat": "Runaway sunhat caught",
}
var grocery_stock := {}
var crop_ready_at := {}
var crop_beds := {}
var farm_gate_passages := {}
var bunny: Node3D
var bunny_farm := ""
var bunny_slot := {}
var next_bunny_at := 8.0*HOUR+randf_range(22.0,42.0)
var bunny_leaves_at := 0.0
var purchases := {}
var stands := {}
var stand_workers := {}
var leisure := Leisure.new(self)
var facility_jobs := {}
var restaurant_waiters := {}
var crime := {}
var crime_day := -1
var crime_status := "No active cases"
var game_time := MORNING
var scheduled_phase := TimeOfDay.DAYTIME
var visitor_day := -1
var venue_visitors := {}
const CAPACITY := 6
const STARTING_STOCK := 4
const LOW_STOCK := 1
const SAVE_INTERVAL := 5.0
const MAX_HEARTS := 5
const FRIENDSHIP_THRESHOLD := 2.5
const BENCH_OFFSETS := [.03,.77]
const HOME_MEAL_PREFIX := Facilities.HOME_MEAL+":"
const CHAT_LINES := {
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
var controlled: CharacterBody3D

var graph: Routes
var editor: Node3D
var trail_counts := {}
var trail_idle: Dictionary[Vector4i, float] = {}
var trail_strips: Dictionary[Vector4i, MeshInstance3D] = {}
var trail_layer := Node3D.new()
var laundry_piles := {}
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

func setup(world_editor: Node3D, residents: Array) -> void:
	editor = world_editor
	add_child(trail_layer)
	add_child(laundry_layer)
	editor.layout_changed.connect(refresh)
	refresh()
	for candidate: CharacterBody3D in residents:
		register_resident(candidate)
	var cfg := ConfigFile.new()
	var result := cfg.load(path)
	if result != OK:
		save_error = result != ERR_FILE_NOT_FOUND
		return
	var saved_trails = cfg.get_value("walking","trails",{})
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
	var saved_crime = cfg.get_value("facilities","crime",{})
	if saved_crime is Dictionary and saved_crime.get("id") is String and facility_type(saved_crime.id) == Facilities.POLICE and saved_crime.get("cell") is Vector2i and Editor.on_board(saved_crime.cell):
		var kind = saved_crime.get("kind",PARCEL_CASE)
		crime = {"id":saved_crime.id,"cell":saved_crime.cell,"kind":kind if CASE_RESULTS.has(kind) else PARCEL_CASE}
		var owner = saved_crime.get("owner","")
		if crime.kind == PARCEL_CASE and owner is String and residents_by_id.has(owner):
			crime.owner = owner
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
	next_bunny_at = game_time+randf_range(22.0,42.0)
	var saved_crops = cfg.get_value("farms","ready_at",{})
	crop_ready_at.clear()
	if saved_crops is Dictionary:
		for id in saved_crops:
			var ready = saved_crops[id]
			if id is String and (ready is float or ready is int) and is_finite(float(ready)):
				crop_ready_at[id] = clampf(ready,0.0,game_time+CROP_GROW_SECONDS)
	update_crop_art()
	var saved_visitors = cfg.get_value("venues","visitors",{})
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
	var saved_purchases = cfg.get_value("grocery","purchases",{})
	if saved_purchases is Dictionary:
		purchases = saved_purchases
	var saved_routines = cfg.get_value("home","routines",{})
	if not saved is Dictionary or not saved_stock is Dictionary or not saved_workers is Array or not saved_routines is Dictionary:
		save_error = true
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
	update_uniforms()
	leisure.restore(cfg.get_value("venues","leisure",{}))
	var saved_piles = cfg.get_value("home","laundry_piles",[])
	if saved_piles is Array:
		for cell in saved_piles:
			if cell is Vector2i and Editor.on_board(cell):
				laundry_piles[cell] = int(laundry_piles.get(cell,0))+1
	draw_laundry_piles()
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
	if migrated:
		save_state()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST,NOTIFICATION_APPLICATION_PAUSED] and not routines.is_empty():
		save_state()

func tick_save(delta: float) -> void:
	save_in -= delta
	if save_in <= 0:
		save_state()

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
	editor.show_fixture_warnings(graph.unreachable_fixtures)
	draw_laundry_piles()
	editor.clear(trail_layer)
	trail_strips.clear()
	for key in trail_idle:
		draw_trail(key)
	if not crime.is_empty() and facility_type(crime.id) != Facilities.POLICE:
		crime.clear()
		crime_status = "No active cases"
	stands.clear()
	crop_beds.clear()
	for key: Vector4i in editor.pieces:
		var item: Array = editor.pieces[key]
		if item[0] == Facilities.CROP_BED:
			crop_beds[item[2]] = editor.nodes[key].get_node("Vegetables")
		if item[0] not in Editor.STANDS:
			continue
		var front: Vector2i = [Vector2i.DOWN,Vector2i.RIGHT,Vector2i.UP,Vector2i.LEFT][posmod(item[1],4)]
		stands[item[2]] = {
			"name":item[0], "key":key, "front":fixture_access(key,front), "back":fixture_access(key,-front)
		}
	for routine: Routine in routines.values():
		routine.refresh()
	update_crop_art()
	update_uniforms()
	leisure.sync_art()

func draw_laundry_piles() -> void:
	editor.clear(laundry_layer)
	for cell: Vector2i in laundry_piles:
		var pickup = laundry_pickup_cell(cell)
		if pickup != null and not routines.values().any(func(routine):
			return routine.floor_laundry_carried and routine.slot.get("pile") == cell):
			Editor.HomeArt.folded_clothes(laundry_layer,laundry_pile_position(pickup))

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

func record_conversation(first: Routine, second: Routine) -> void:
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
	if first.resident == controlled or not first.available_to_chat() or (free_time and first.social_cooldown > 0.0):
		return false
	var candidates := routines.values().filter(func(other: Routine):
		return other.can_chat_with(first) and (not free_time or other.social_cooldown <= 0.0))
	if free_time:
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
	if destinations.is_empty() or town_route(first_origin,destinations[0]).is_empty() or town_route(second_origin,destinations[1]).is_empty():
		return false
	first.prepare_chat(second.resident,destinations[0],bench,0,tone)
	second.prepare_chat(first.resident,destinations[1],bench,1,"")
	first.social_cooldown = maxf(25.0,first.social_cooldown)
	second.social_cooldown = maxf(25.0,second.social_cooldown)
	return true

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

func start_friendly_visit(first: Routine, id: String, preferred := {}, evening_leisure := false) -> bool:
	if not first.available_to_chat() or not can_visit(id,first.resident):
		return false
	var type := facility_type(id)
	if type == Facilities.HOME_MEAL and (id != home_meal_id(first.resident) or home_meal_fridge(id).is_empty()):
		return false
	if type in Facilities.STOCKED_MEAL_VENUES and available_dining_portions(id) < 2:
		return false
	if type == Facilities.PASTRIES and leisure.count(first.resident,"pastries") < 2:
		return false
	var friends := routines.values().filter(func(other: Routine):
		return (other.can_chat_with(first) and are_friends(first.resident,other.resident)
			and game_time >= other.next_outing.get(type,0.0) and (not evening_leisure or other.ready_for_evening_outing())))
	friends.sort_custom(func(a: Routine, b: Routine):
		return friendship_hearts(first.resident,a.resident) > friendship_hearts(first.resident,b.resident))
	if friends.is_empty():
		return false
	var options: Array = visit_options(id,first.resident) if preferred.is_empty() else [preferred]
	if not preferred.is_empty() and has_last_call(id) and preferred not in visit_options(id,first.resident,false,preferred.get("activity","")):
		return false
	if options.is_empty():
		return false
	for second: Routine in friends:
		var partner_options := visit_options(id,second.resident,false,preferred.get("activity","") if type == Facilities.ARCADE else "")
		for seat: Dictionary in options:
			if not preferred.is_empty() and seat != preferred:
				continue
			for next: Dictionary in partner_options:
				if not shared_seats(type,seat,next):
					continue
				if has_last_call(id):
					var arrival := maxf(visit_walk_seconds(first.resident,seat),visit_walk_seconds(second.resident,next))
					if arrival + last_call_service_seconds(id) + maxf(return_walk_seconds(first.resident,seat),return_walk_seconds(second.resident,next)) > seconds_until_midnight():
						continue
				first.start_outing(id,seat,second.resident)
				second.start_outing(id,next,first.resident)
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
		return first.key != second.key
	if type in ["Café",Facilities.BAKERY,Facilities.GARDEN,Facilities.PICNIC,Facilities.ARCADE]:
		return first.key == second.key and (type != Facilities.ARCADE or first.get("activity") == "Two-player cabinet")
	if type in [Facilities.LIBRARY,Facilities.POTTERY,Facilities.SPRINGS]:
		if first.get("activity","") != second.get("activity",""):
			return false
		if type == Facilities.LIBRARY and first.get("activity") == "Story rug":
			return first.key == second.key
		var max_gap := 1.0 if type == Facilities.SPRINGS else 2.0
		return Vector2(first.face-second.face).length_squared() <= max_gap and first.key != second.key
	if type == Facilities.RESTAURANT:
		return first.group == second.group and first.key != second.key
	return first.group == second.group and Vector2(first.seat-second.seat).length_squared() in [1.0,2.0]

func find_friendly_outing(first: Routine) -> bool:
	var choices: Array = [Facilities.TREE_POSE]
	for id: String in graph.structure_types:
		var type := facility_type(id)
		if type in Facilities.MEAL_VENUES:
			choices.insert(1,id)
		elif type == Facilities.CINEMA or type in Facilities.LEISURE_VENUES:
			choices.append(id)
	choices.append(Facilities.FISHING)
	for id: String in choices:
		if game_time >= first.next_outing.get(facility_type(id),0.0) and start_friendly_visit(first,id):
			return true
	return false

func find_bench_meet(first: Routine) -> bool:
	if first.resident == controlled or game_time < first.next_bench_visit:
		return false
	for second: Routine in routines.values():
		if not second.can_chat_with(first) or not are_friends(first.resident,second.resident) or game_time < second.next_bench_visit:
			continue
		for key: Vector4i in editor.pieces:
			var item: Array = editor.pieces[key]
			if item[0] != "Bench":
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

func building_checklist(id: String, type: String) -> Array[String]:
	var lines: Array[String] = []
	var room: Routes.Room = graph.structure_rooms.get(id)
	var cell: Vector2i = editor.structures.get(id,{}).get("cell",Vector2i.ZERO)
	if type in Facilities.OUTDOOR_VENUES:
		lines.append("Place equipment within the 6 × 5 outdoor site")
		for fixture: String in Facilities.TYPES[type].fixtures:
			lines.append(fixture_checklist_line(room,fixture))
		if type == Facilities.FARM and workplace_staff(id).is_empty():
			lines.append("○ Assign a farmer")
		return lines
	var enclosed_ready: bool = not id.is_empty() and graph.enclosed.has(cell)
	lines.append("✓ Enclosed walls" if enclosed_ready else "○ Enclose the walls")
	if not enclosed_ready:
		return lines
	lines.append("✓ Indoor flooring" if room != null else "○ Cover the enclosed floor")
	if room == null:
		return lines
	if Editor.story_of(cell) == 0 and not room.doors.is_empty():
		lines.append("✓ Exterior door")
	var access_issue := graph.room_access_issue(room)
	if not access_issue.is_empty():
		lines.append(("! " if room.structures.size() > 1 else "○ ") + access_issue)
		return lines
	lines.append("✓ Clear route to a road")
	for fixture: String in Facilities.TYPES[type].fixtures:
		lines.append(fixture_checklist_line(room,fixture))
	if type in [Facilities.RESTAURANT,Facilities.CINEMA,Facilities.SUSHI] and room.guest_seats.is_empty():
		if type == Facilities.RESTAURANT:
			lines.append("○ Place chairs next to a dining table and leave aisle space")
		else:
			var target: String = "a movie screen" if type == Facilities.CINEMA else "a closed sushi belt"
			lines.append("○ Face seating toward " + target + " and leave aisle space")
	if Facilities.TYPES[type].has("role"):
		if not graph.room_problem(room,type).is_empty():
			return lines
		var role: String = Facilities.TYPES[type].role
		if room.work_slot.is_empty():
			lines.append("! Put the mirror by the salon chair and leave two clear sides" if type == Facilities.MAKEUP
				else "! Leave separate places for staff and visitors")
			return lines
		if type == Facilities.MAKEUP:
			lines.append("✓ Mirror by chair and space for staff")
		var staff := workplace_staff(id)
		var waiter := restaurant_waiter(id)
		var role_count := staff.size()-int(waiter != null)
		lines.append("○ Assign a " + role.to_lower() if role_count == 0 else "✓ %s · %d assigned" % [role,role_count])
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

func facility_type(id: String) -> String:
	if id.begins_with(HOME_MEAL_PREFIX):
		return Facilities.HOME_MEAL
	return id if id in [Facilities.FISHING,Facilities.TREE_POSE,Facilities.PASTRIES,Facilities.MOVIE_NIGHT] else graph.structure_types.get(id,"")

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
			if food_stock(fridge) >= 2 + int(fridge_users.has(fridge)):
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
		Facilities.FARM: return 1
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
	var stand_roles := {}
	for id: String in stands:
		for member_id: String in stand_workers.get(id,[]):
			stand_roles[member_id] = stands[id].name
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
			role = stand_roles.get(member.resident_id,"")
			if role.is_empty() and legacy_shop and member in workers:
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
		member.wear_uniform(uniform,data.get("extra",-1),role if not designs.is_empty() else "",style)

func has_reachable_bed(member: CharacterBody3D) -> bool:
	var routine: Routine = routines.get(member)
	if routine == null:
		return false
	var room := bed_plot(routine.bed_id)
	return room != null and room.beds.has(routine.bed_id) and graph.room_problem(room,Facilities.HOME,false).is_empty()

func facility_ready(id: String) -> bool:
	return within_service_hours(id) and facility_configured(id)

func facility_configured(id: String) -> bool:
	var room: Routes.Room = graph.structure_rooms.get(id)
	var type := facility_type(id)
	if id == Facilities.FISHING:
		return not graph.fishing_spots.is_empty()
	if room == null or not graph.room_problem(room,type).is_empty():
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

func preferred_makeup_shop(guest: CharacterBody3D) -> String:
	var choice := ""
	var best := INF
	for id: String in graph.structure_types:
		if facility_type(id) != Facilities.MAKEUP or not can_visit(id,guest):
			continue
		var room: Routes.Room = graph.structure_rooms[id]
		for slot: Dictionary in room.makeup_slots:
			var target := Editor.center(slot.at)
			var distance := guest.position.distance_squared_to(target)
			if distance < best and not town_route(guest.position,target).is_empty():
				best = distance
				choice = id
	return choice

func duty_slot(id: String) -> Dictionary:
	var room: Routes.Room = graph.structure_rooms[id]
	return room.work_slot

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

func service_target(id: String) -> Vector3:
	if stands.has(id):
		return stands[id].back
	return Editor.center(duty_slot(id).at)

func called_worker(id: String) -> CharacterBody3D:
	if not routines.values().any(func(routine): return routine.service_call == id) and crime.get("id") != id:
		return null
	if not workplace_ready(id):
		return null
	var on_case: bool = crime.get("id") == id
	var owner := parcel_owner() if on_case else null
	var target := case_target(owner) if on_case else service_target(id)
	var closest: CharacterBody3D
	var distance := INF
	for worker: CharacterBody3D in workplace_staff(id):
		if worker == owner or worker == restaurant_waiter(id):
			continue
		var routine: Routine = routines[worker]
		if routine.being_carried or routine.night_phase == TimeOfDay.OVERNIGHT or routine.morning_busy() or routine.direct_fixture != null or (routine.message == "Direct control" and routine.retry > 0):
			continue
		if (not routine.service_call.is_empty() and routine.timer > 0) or (facility_type(id) == "Doctor" and not has_reachable_bed(worker)):
			continue
		if routine.work_id == id and (on_case or not routine.waypoints.is_empty() or worker.position.distance_to(target) < .14):
			return worker
		var origin: Vector3 = worker.sit_anchor if worker.sitting else worker.position
		var route := town_route(origin,target)
		if route.is_empty() and owner != null:
			route = town_route(origin,Editor.center(crime.cell))
		if route.is_empty():
			continue
		if routine.work_id == id:
			return worker
		if route.size() < distance:
			distance = route.size()
			closest = worker
	return closest

func service_job(worker: CharacterBody3D) -> String:
	if routines[worker].morning_busy():
		return ""
	var job: String = facility_jobs.get(worker.resident_id,"")
	if not job.is_empty():
		if restaurant_waiter(job) == worker:
			if waiter_target(job) != null:
				return job
		elif called_worker(job) == worker:
			return job
	for id: String in stands:
		if worker.resident_id in stand_workers.get(id,[]) and called_worker(id) == worker:
			return id
	return ""

func serving_worker(id: String) -> CharacterBody3D:
	if not workplace_ready(id):
		return null
	for worker: CharacterBody3D in workplace_staff(id):
		var routine: Routine = routines[worker]
		if worker != restaurant_waiter(id) and routine.work_id == id and not routine.investigating_crime and worker.position.distance_to(service_target(id)) < .14:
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
	if id == Facilities.MOVIE_NIGHT:
		return time_of_day() != TimeOfDay.OVERNIGHT and not graph.movie_seats.is_empty()
	var type := facility_type(id)
	var data: Dictionary = Facilities.TYPES.get(type,{})
	if not data.has("activity") or not facility_ready(id) or guest in workplace_staff(id):
		return false
	if type in Facilities.STOCKED_MEAL_VENUES and dining_stock(id) == 0:
		return false
	if type == Facilities.BAKERY and leisure.count(guest,"pastries") > 0:
		return false
	if type != Facilities.SCHOOL:
		return true
	var enrollment: String = facility_jobs.get(guest.resident_id,"")
	return guest.is_child and (enrollment.is_empty() or enrollment == id)

func visit_slot(id: String, guest: CharacterBody3D, waiting := false) -> Dictionary:
	var options := visit_options(id,guest,waiting)
	return options.front() if not options.is_empty() else {}

func visit_options(id: String, guest: CharacterBody3D, waiting := false, fixture := "", check_last_call := true) -> Array[Dictionary]:
	var available: Array[Dictionary] = []
	if not can_visit(id,guest):
		return available
	var type := facility_type(id)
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
	elif id == Facilities.MOVIE_NIGHT:
		options = graph.movie_seats
	elif type == Facilities.HOME_MEAL:
		options = home_meal_room(id).home_meal_seats
	else:
		var room: Routes.Room = graph.structure_rooms[id]
		var fixtures: Array = Facilities.TYPES[type].fixtures
		duty = duty_slot(id)
		options = room.service_slots.get(fixtures[0 if waiting else 1],[])
		if not fixture.is_empty():
			options = room.service_slots.get(fixture,[])
		elif type == Facilities.PLAYGROUND:
			options = []
			for equipment: String in Facilities.PLAY_EQUIPMENT:
				options.append_array(room.service_slots.get(equipment,[]))
		elif type == Facilities.LIBRARY and guest.is_child:
			options = room.service_slots.get("Story rug",[]) + options
		if type == Facilities.MAKEUP:
			options = room.makeup_slots
		elif fixture.is_empty() and not room.guest_seats.is_empty():
			options = room.guest_seats
	for option: Dictionary in options:
		if option.has("bench_index") and not bench_seat_free(editor.nodes[option.key],option.bench_index,guest):
			continue
		if type == Facilities.ARCADE and editor.pieces[option.key][0] == "Prize counter" and leisure.count(guest,"tokens") == 0:
			continue
		if type == Facilities.ARCADE and editor.pieces[option.key][0] == "Two-player cabinet":
			var turn: int = editor.pieces[option.key][1]
			if option.at-option.face != Editor.STEPS[posmod(2-turn,4)]:
				continue
		if option.at == duty.get("at") or service_slot_taken(guest,option,type):
			continue
		if type == "Doctor" and not waiting and option.key != duty.key:
			continue
		var route := town_route(origin,Editor.center(option.at))
		if route.is_empty():
			continue
		if last_call and walk_seconds(origin,route) + service_seconds + return_walk_seconds(guest,option) > seconds_until_midnight():
			continue
		var choice := option
		if type in Facilities.LEISURE_VENUES:
			choice = option.duplicate()
			choice["activity"] = editor.pieces[option.key][0]
		available.append(choice)
	available.sort_custom(func(a: Dictionary, b: Dictionary):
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

func visit_walk_seconds(guest: CharacterBody3D, seat: Dictionary) -> float:
	var origin: Vector3 = guest.sit_anchor if guest.sitting else guest.position
	return walk_seconds(origin,town_route(origin,Editor.center(seat.at)))

func return_walk_seconds(guest: CharacterBody3D, seat: Dictionary) -> float:
	var routine: Routine = routines.get(guest)
	if routine == null:
		return 0.0
	var room := bed_plot(routine.bed_id)
	if room == null or not room.beds.has(routine.bed_id):
		return 0.0
	var from := Editor.center(seat.at)
	return walk_seconds(from,town_route(from,Editor.center(room.beds[routine.bed_id].at)))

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
		staff_walk = minf(staff_walk,walk_seconds(origin,town_route(origin,target)))
	return duration + staff_walk

func outdoor_meal_seats(include_tables := true) -> Array[Dictionary]:
	var seats: Array[Dictionary] = []
	for key: Vector4i in editor.pieces:
		var item: Array = editor.pieces[key]
		if item[0] == "Bench":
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
	if chair == null and option.has("seat") and Facilities.fixture_kind(editor.pieces.get(option.key,[""])[0]) == "Chair":
		chair = option.key
	return routines.values().any(func(routine):
		if routine.resident == guest:
			return false
		if chair != null:
			if (routine.meal_seat.get("chair") == chair or (routine.manual_seat != null and routine.manual_seat == editor.nodes.get(chair))
					or (not routine.visit_id.is_empty() and routine.slot.get("chair",routine.slot.get("key")) == chair)):
				return true
		if routine.resident.sitting and Editor.cell_at(routine.resident.sit_anchor) in [option.at,option.get("seat")]:
			return true
		if type == Facilities.HOME_MEAL and routine.resident.sitting and Editor.cell_at(routine.resident.position) == option.seat:
			return true
		if type in ["Doctor",Facilities.MAKEUP,Facilities.CINEMA,Facilities.RESTAURANT,Facilities.SUSHI] and is_instance_valid(routine.manual_seat) and routine.manual_seat == editor.nodes.get(option.key):
			return true
		if type == Facilities.MOVIE_NIGHT and routine.visit_id == type and option.has("screen") and routine.slot.get("screen") == option.screen and routine.slot.key != option.key:
			return true
		if not routine.visit_id.is_empty() and routine.slot.has("seat") and option.has("seat") and (
				type == Facilities.HOME_MEAL or facility_type(routine.visit_id) == Facilities.HOME_MEAL):
			return routine.slot.at == option.at or routine.slot.seat == option.seat
		return (not routine.visit_id.is_empty() and not routine.slot.is_empty() and
			(routine.slot.at == option.at or (type not in ["Café",Facilities.FISHING,Facilities.TREE_POSE,Facilities.PASTRIES,Facilities.GARDEN,Facilities.PICNIC,Facilities.ARCADE,Facilities.LIBRARY,Facilities.BAKERY,Facilities.MOVIE_NIGHT] and routine.slot.key == option.key))))

func makeup_wait_slot(id: String, guest: CharacterBody3D) -> Dictionary:
	var room: Routes.Room = graph.structure_rooms[id]
	for door: Vector2i in room.entrances:
		for step: Vector2i in Editor.STEPS:
			var at := door+step
			if not graph.connected(door,at) or at == room.work_slot.at or room.makeup_slots.any(func(slot): return slot.at == at):
				continue
			var option := {"at":at,"key":Vector4i(0,at.x,at.y,0),"waiting":true}
			if not service_slot_taken(guest,option) and not town_route(guest.position,Editor.center(at)).is_empty():
				return option
	return {}

func workplace_exit(id: String, guest: CharacterBody3D):
	var room: Routes.Room = graph.structure_rooms.get(id)
	if room != null:
		for door: Vector2i in room.entrances:
			for step: Vector2i in Editor.STEPS:
				var at := door+step
				if room.cells.has(at) or graph.edge(door,at) != "Door" or not graph.connected(door,at):
					continue
				var ahead := at+step
				var side := Vector2i(step.y,-step.x)
				for offset: int in [-2,2,-3,3,0]:
					var destination := ahead+side*offset
					if not graph.paving.has(destination):
						continue
					var target := Editor.center(destination)
					if not routines.values().any(func(routine): return occupies_makeup_exit(routine,guest,target)) and not town_route(guest.position,target).is_empty():
						return target
				if not town_route(guest.position,Editor.center(at)).is_empty():
					return Editor.center(at)
		if room.cells.keys().any(func(cell): return Editor.story_of(cell) > 0):
			var path := town_route(guest.position,outdoor_spot(guest.position))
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
	var room: Routes.Room = graph.structure_rooms[id]
	var origin: Vector2i = room.entrances[0]
	var site := origin
	var distance := INF
	for cell: Vector2i in graph.paving:
		var gap := Vector2(cell-origin).length_squared()
		if gap >= 9.0 and gap < distance and not town_route(Editor.center(origin),Editor.center(cell)).is_empty():
			site = cell
			distance = gap
	if site == origin:
		for step: Vector2i in Editor.STEPS:
			if graph.connected(origin,origin+step) and graph.paving.has(origin+step):
				site = origin+step
				break
	if site == origin:
		return false
	var kind: String = CASE_RESULTS.keys().pick_random()
	crime = {"id":id,"cell":site,"kind":kind}
	crime_status = "%s reported at %d, %d" % [kind,site.x,site.y]
	crime_day = floori(game_time/DAY)
	save_state()
	return true

func parcel_owner() -> CharacterBody3D:
	return residents_by_id.get(crime.get("owner",""))

func case_target(owner: CharacterBody3D) -> Vector3:
	if owner == null:
		return Editor.center(crime.cell)
	return owner.sit_anchor if owner.sitting else owner.position

func investigate_case(officer: CharacterBody3D) -> void:
	if crime.kind == PARCEL_CASE:
		var candidates := routines.keys()
		candidates.erase(officer)
		var nearby := candidates.filter(func(member): return not town_route(officer.position,case_target(member)).is_empty())
		if not candidates.is_empty():
			var owner: CharacterBody3D = (nearby if not nearby.is_empty() else candidates).pick_random()
			crime.owner = owner.resident_id
			crime_status = "Returning the parcel to " + owner.resident_name
			save_state()
			return
	close_case(CASE_RESULTS[crime.kind])

func deliver_parcel(officer: CharacterBody3D, owner: CharacterBody3D) -> void:
	var change := change_friendship(officer,owner,1)
	var thanks := "Parcel returned to %s · “Thank you!”" % owner.resident_name
	close_case(thanks + (" · +1 heart" if change > 0 else ""))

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

func stand_sources(kind: String, resident: CharacterBody3D) -> Array[Dictionary]:
	var sources: Array[Dictionary] = []
	for id: String in stands:
		var stand: Dictionary = stands[id]
		if stand.name == kind and workplace_ready(id) and resident not in workplace_staff(id):
			sources.append({"name":kind,"at":stand.front,"id":id})
	return sources

func grocery_sources(resident: CharacterBody3D) -> Array[Dictionary]:
	var sources := stand_sources("Grocery stand",resident)
	for location: Routes.Room in graph.stores.values():
		if not grocery_ready(location) or (location.structures.size() == 1 and resident in workplace_staff(location.structures[0])):
			continue
		for product: String in PRODUCTS:
			if product_stock(location.register_id,product) > 0:
				sources.append({
					"name":"Grocery shop", "at":Editor.center(location.slots["Trolley return"].at),
					"id":"", "register":location.register_id, "product":product,
				})
				break
	return sources

func grocery_ready(room: Routes.Room) -> bool:
	return services_open() and room.register_id >= 0 and room.grocery_problem.is_empty() and (room.structures.is_empty() or facility_ready(room.structures[0]))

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

func product_stock(plot: int, product: String) -> int:
	return grocery_stock.get(plot,{}).get(product,GROCERY_STOCK if product in STAPLES else 0)

func update_crop_art() -> void:
	for id: String in crop_beds:
		var ready_at: float = crop_ready_at.get_or_add(id,game_time+CROP_GROW_SECONDS)
		var growth := clampf(1.0-(ready_at-game_time)/CROP_GROW_SECONDS,0.0,1.0)
		var plants: Node3D = crop_beds[id]
		plants.scale.y = lerpf(.16,1.0,growth)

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

func low_on_produce(register: int) -> bool:
	return Facilities.CROPS.any(func(crop): return product_stock(register,crop) <= LOW_STOCK)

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
			if crop_ready_at[target.id]-game_time > CROP_GROW_SECONDS*.4:
				continue
			var at := Editor.center(target.at)
			var worker := facility_worker(id)
			if graph.farm_route(worker.position,at,id).is_empty():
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
	var dropoff := farm_delivery_slot(register)
	if (save_error or dropoff.is_empty() or member.position.distance_to(Editor.center(dropoff.at)) >= .14
		or not crop_beds.has(bed) or crop_ready_at[bed] > game_time):
		return false
	var previous: Dictionary = grocery_stock.get(register,{}).duplicate()
	var inventory: Dictionary = grocery_stock.get_or_add(register,{})
	for crop: String in Facilities.CROPS:
		inventory[crop] = product_stock(register,crop)+HARVEST_SIZE
	var ready_at: float = crop_ready_at[bed]
	crop_ready_at[bed] = game_time+CROP_GROW_SECONDS
	if save_state():
		update_crop_art()
		return true
	grocery_stock[register] = previous
	crop_ready_at[bed] = ready_at
	return false

func checkout(member: CharacterBody3D, plot: int, product: String) -> bool:
	var location := store(plot)
	if product not in PRODUCTS or location == null or not grocery_ready(location) or product_stock(plot,product) <= 0:
		return false
	if not location.structures.is_empty() and serving_worker(location.structures[0]) == null:
		return false
	var previous_stock := grocery_stock.duplicate(true)
	var previous_purchases := purchases.duplicate(true)
	var inventory: Dictionary = grocery_stock.get_or_add(plot,{})
	inventory[product] = product_stock(plot,product)-1
	var bag: Dictionary = purchases.get_or_add(member.resident_id,{})
	bag[product] = bag.get(product,0)+1
	if save_state():
		return true
	grocery_stock = previous_stock
	purchases = previous_purchases
	return false

func low_grocery_section(register: int) -> String:
	for fixture in STOCK_FIXTURES:
		for product: String in STAPLES:
			if (product in CHILLED) == (fixture == "Fridge") and product_stock(register,product) <= LOW_STOCK:
				return fixture
	return ""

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

func restock_grocery_section(member: CharacterBody3D, register: int, fixture: String) -> bool:
	if fixture not in STOCK_FIXTURES or not can_restock_grocery(member,register):
		return false
	var slot: Dictionary = store(register).slots[fixture]
	if member.position.distance_to(Editor.center(slot.at)) >= .14:
		return false
	var previous: Dictionary = grocery_stock.get(register,{}).duplicate()
	var inventory: Dictionary = grocery_stock.get_or_add(register,{})
	for product: String in STAPLES:
		if (product in CHILLED) == (fixture == "Fridge") and product_stock(register,product) <= GROCERY_STOCK:
			inventory.erase(product)
	if save_state():
		return true
	grocery_stock[register] = previous
	return false

func restock_grocery(plot: int) -> void:
	var previous: Dictionary = grocery_stock.get(plot,{})
	grocery_stock[plot] = {}
	for crop: String in Facilities.CROPS:
		if previous.has(crop) and (crop not in STAPLES or previous[crop] > GROCERY_STOCK):
			grocery_stock[plot][crop] = previous[crop]
	if not save_state():
		grocery_stock[plot] = previous

func food_stock(id: String) -> int:
	var room: Routes.Room = graph.fridge_rooms.get(id)
	var starts_empty := room != null and room.structures.size() == 1 and facility_type(room.structures[0]) in Facilities.STOCKED_MEAL_VENUES
	return stock.get(id,0 if starts_empty else STARTING_STOCK)

func dining_stock(id: String) -> int:
	var portions := 0
	var room: Routes.Room = graph.structure_rooms.get(id)
	if room != null:
		for fridge: String in room.fridges:
			portions += food_stock(fridge)
	return portions

func available_dining_portions(id: String) -> int:
	var portions := dining_stock(id)
	for routine: Routine in routines.values():
		if routine.visit_id == id and routine.timer > 0:
			portions -= 1
	return portions

func consume_dining_portions(id: String, portions: int) -> bool:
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
	members = members.filter(func(member):
		var routine: Routine = routines[member]
		return routine.checkout_plot < 0 and routine.restock_register < 0 and routine.farm_task.is_empty() and not grocery_sources(member).is_empty())
	if members.is_empty() or food_stock(id) == CAPACITY:
		return null
	var member: CharacterBody3D = members.pick_random()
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
	update_uniforms()
	if candidate not in workers:
		for location in graph.rooms:
			for id in location.fridges:
				routines[candidate].cancel(Routine.refill_action(id))

func time_of_day() -> TimeOfDay:
	var time := fposmod(game_time,DAY)
	if time < MORNING:
		return TimeOfDay.OVERNIGHT
	return TimeOfDay.EVENING if time >= CLOSING else TimeOfDay.DAYTIME

func services_open() -> bool:
	return time_of_day() == TimeOfDay.DAYTIME

func within_service_hours(id: String) -> bool:
	var type := facility_type(id)
	var phase := time_of_day()
	return type == Facilities.HOME or phase == TimeOfDay.DAYTIME or (phase == TimeOfDay.EVENING and type in EVENING_VENUES)

func seconds_until_morning() -> float:
	var time := fposmod(game_time,DAY)
	return seconds_until_midnight()+NIGHT_SECONDS if time >= CLOSING else (MORNING-time)*NIGHT_SECONDS/MORNING

func seconds_until_midnight() -> float:
	return (DAY-fposmod(game_time,DAY))/EVENING_RATE

func seconds_since_closing() -> float:
	return (fposmod(game_time,DAY)-CLOSING)/EVENING_RATE

func plan_evening_visits() -> void:
	var paired := {}
	for host: Routine in households.values():
		var room := bed_plot(host.bed_id)
		if paired.has(host) or host.resident == controlled or host.wants_bedtime() or host.visit_id == Facilities.MOVIE_NIGHT or not has_reachable_bed(host.resident):
			continue
		for guest: Routine in households.values():
			if guest == host or paired.has(guest) or guest.resident == controlled or guest.wants_bedtime() or guest.visit_id == Facilities.MOVIE_NIGHT:
				continue
			if not are_friends(host.resident,guest.resident) or not has_reachable_bed(guest.resident) or bed_plot(guest.bed_id) == room:
				continue
			if town_route(guest.resident.position,Editor.center(room.beds[host.bed_id].at)).is_empty():
				continue
			guest.evening_host = host.resident
			paired[host] = true
			paired[guest] = true
			break

func advance_clock(elapsed: float) -> void:
	var time := fposmod(game_time,DAY)
	if time >= MORNING and time < CLOSING:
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
		game_time = game_time-time+MORNING+(elapsed-remaining)
	else:
		game_time += elapsed*MORNING/NIGHT_SECONDS

func decide(delta: float) -> void:
	advance_clock(delta)
	var phase := time_of_day()
	if scheduled_phase != phase:
		scheduled_phase = phase
		next_decision = 0.0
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
	if phase == TimeOfDay.OVERNIGHT:
		return
	if phase == TimeOfDay.DAYTIME and crime.is_empty() and crime_day < floori(game_time/DAY) and fposmod(game_time,DAY) >= 8.5*HOUR:
		for id: String in graph.structure_types:
			if facility_type(id) == Facilities.POLICE and report_crime(id):
				break
	for routine: Routine in routines.values():
		routine.choose_activity()
	if phase == TimeOfDay.EVENING:
		return
	for location in graph.rooms:
		for id: String in location.fridges:
			if food_stock(id) <= LOW_STOCK:
				request_refill(id)
	for routine: Routine in routines.values():
		find_social_chat(routine,true)

func location_at(at: Vector3) -> Routes.Room:
	return graph.room_at.get(editor.cell_at(at))

func town_route(start: Vector3, destination: Vector3) -> Array[Vector3]:
	return graph.route(start,destination)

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

func can_assign_bed(bed: String) -> bool:
	var location := bed_plot(bed)
	return not save_error and location != null and location.problem.is_empty() and location.beds.has(bed)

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
	leisure.sync_art()
	return true

func save_state(bed_changes := {}) -> bool:
	save_in = SAVE_INTERVAL
	if save_error:
		return false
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
	var saved_piles: Array[Vector2i] = []
	for cell: Vector2i in laundry_piles:
		for load_index in int(laundry_piles[cell]):
			saved_piles.append(cell)
	cfg.set_value("home","laundry_piles",saved_piles)
	cfg.set_value("stands","time",game_time)
	cfg.set_value("stands","workers",stand_workers)
	if visitor_day == floori(game_time/DAY):
		cfg.set_value("venues","visitors",venue_visitors)
	cfg.set_value("grocery","stock",grocery_stock)
	cfg.set_value("farms","ready_at",crop_ready_at)
	cfg.set_value("venues","leisure",leisure.snapshot())
	cfg.set_value("facilities","jobs",facility_jobs)
	cfg.set_value("facilities","job_order",facility_jobs.keys())
	cfg.set_value("facilities","waiters",restaurant_waiters)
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
	if cfg.save(path+".tmp") != OK or DirAccess.rename_absolute(path+".tmp",path) != OK:
		save_error = true
		return false
	return true

func availability() -> String:
	if not graph.rooms.any(func(room): return room.problem.is_empty()):
		return "Build a move-in-ready home"
	var count := free_beds().size()
	return "All reachable beds assigned" if count == 0 else "%d free bed%s" % [count,"" if count == 1 else "s"]
