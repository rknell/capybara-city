extends SubViewportContainer

const Town = preload("res://scripts/town.gd")
const TOWN_SCENE = preload("res://scenes/town.tscn")
const Art = Town.Art
const Facilities = Town.Facilities
const Routine = preload("res://scripts/home_routine.gd")

enum Shot {SQUARE, CAFE, PLAYGROUND, CLINIC, CLOTHES, CINEMA, GROCERY}
const DISTRICTS := ["Town square","Café","Playground","Clinic","Clothes shop","Cinema","Grocery store"]
const SHOTS := [
	[Vector2i(5,5),24.5,.08],
	[Vector2i(0,3),5.1,-1.80],
	[Vector2i(8,4),5.4,-.25],
	[Vector2i(8,12),4.9,-.61],
	[Vector2i(15,12),5.0,1.13],
	[Vector2i(19,23),11.8,-.48],
	[Vector2i(17,-8),5.3,.64],
]
const FEATURE_VENUES := {Shot.CAFE:Facilities.CAFE,Shot.PLAYGROUND:Facilities.PLAYGROUND,
	Shot.CLINIC:"Doctor",Shot.CLOTHES:Facilities.CLOTHES_SHOP,Shot.CINEMA:Facilities.CINEMA,Shot.GROCERY:Facilities.GROCERY}
const CAST := {Shot.CAFE:[3],Shot.PLAYGROUND:[2,4],Shot.CLINIC:[11],Shot.CLOTHES:[12],Shot.CINEMA:[5,15,16,17],Shot.GROCERY:[8]}
const CINEMA_SIZE := Vector2i(12,7)
const SQUARE_WALK := "Walking through Blossom Crossing"
const SQUARE_WALKS := {
	6:[Vector2i(17,-5),Vector2i(13,0)],
	7:[Vector2i(8,-5),Vector2i(12,-5)],
	9:[Vector2i(7,15),Vector2i(11,15)],
	10:[Vector2i(13,15),Vector2i(17,15)],
	11:[Vector2i(9,14),Vector2i(8,10)],
	12:[Vector2i(15,14),Vector2i(14,15)],
	13:[Vector2i(-6,12),Vector2i(1,12)],
}

var town: Town
var shot := Shot.SQUARE
var subject: Town.Resident
var activity := ""
var drift := 0.0
var focus := Vector3.ZERO
var next_cue := 0.0
var cue_ordered := false
var cue_finished := false
var venues := {}
var market_register := -1
var roofs := {}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	stretch = true
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.gui_disable_input = true
	add_child(viewport)
	town = TOWN_SCENE.instantiate()
	town.showcasing = true
	town.editor.path = ""
	town.home.path = ""
	viewport.add_child(town)
	_build_city()
	show_district(0)

func _build_city() -> void:
	var editor := town.editor
	var home := town.home
	for segment in [
		[Vector2i(-25,-3),Vector2i(25,-3)],
		[Vector2i(-20,8),Vector2i(25,8)],
		[Vector2i(4,-15),Vector2i(4,22)],
		[Vector2i(4,17),Vector2i(29,17)],
	]:
		editor.tool = "Road"
		editor.start_road(editor.center(segment[0]))
		editor.extend_road(editor.center(segment[1]))
		editor.commit()
	var layout := editor.pieces.duplicate()
	var sites := {}
	var roof_colors := {}
	for plan in [
		[Facilities.HOME,Vector2i(-15,2),"Blue weatherboard","586579"],
		[Facilities.HOME,Vector2i(-9,2),"Peach stucco","ad694e"],
		[Facilities.HOME,Vector2i(-22,2),"Mint wall","718478"],
		[Facilities.HOME,Vector2i(-15,-9),"Rose wall","8f5354"],
		[Facilities.HOME,Vector2i(-9,-9),"Cream beadboard","727052"],
		[Facilities.HOME,Vector2i(-3,-9),"Lilac wall","675571"],
		[Facilities.CAFE,Vector2i(-2,1),"Sage board-and-batten","56806e","Morning Brew"],
		[Facilities.LIBRARY,Vector2i(7,-10),"Pale limestone blocks","645e67","Story Nook"],
		[Facilities.GROCERY,Vector2i(15,-9),"Warm limewash","a66a4d","Fresh Cart"],
		[Facilities.BAKERY,Vector2i(-23,-10),"Peach stucco","786172","Loaf & Crumb"],
		[Facilities.HOME,Vector2i(22,-9),"Mint wall","718478"],
		["Doctor",Vector2i(7,11),"Warm limewash","667e8a","Stethoscope Clinic"],
		[Facilities.CLOTHES_SHOP,Vector2i(13,11),"Pink brick","955d70","Pocket Boutique"],
		[Facilities.HOME,Vector2i(20,11),"Blue weatherboard","586579"],
		[Facilities.PLAYGROUND,Vector2i(6,2)],
		[Facilities.FARM,Vector2i(14,2)],
		[Facilities.PICNIC,Vector2i(6,19)],
		[Facilities.CINEMA,Vector2i(14,20),"Plum acoustic panels","635474","Now Showing"],
		[Facilities.HOME,Vector2i(28,20),"Cream beadboard","907158"],
	]:
		var kind: String = plan[0]
		var anchor: Vector2i = plan[1]
		var size_override := CINEMA_SIZE if kind == Facilities.CINEMA else Vector2i.ZERO
		if not editor.place_template(layout,anchor,kind,0,{},size_override):
			push_error("Could not build title city %s: %s" % [kind,editor.status])
			continue
		var id := editor.new_piece_id()
		sites[id] = {"type":kind,"cell":anchor}
		venues[kind] = id
		if kind in Facilities.OUTDOOR_VENUES:
			sites[id].footprint = editor.rectangle_tiles(editor.outdoor_site(anchor))
		if plan.size() >= 4:
			roof_colors[id] = plan[3]
			var size := CINEMA_SIZE if kind == Facilities.CINEMA else Vector2i(6,4)
			for key: Vector4i in layout:
				if key.y >= anchor.x and key.y <= anchor.x+size.x and key.z >= anchor.y and key.z <= anchor.y+size.y and key.w in [2,3]:
					if layout[key][0] in editor.WALL_COLORS:
						layout[key] = [plan[2],0]
					elif layout[key][0] in editor.WINDOWS:
						layout[key] = [layout[key][0],0,[plan[2],plan[2]]]
			layout[Vector4i(0,anchor.x+1,anchor.y+1,editor.CEILING_LAYER)] = ["Pendant light",0]
		if kind == Facilities.CINEMA:
			for x in range(5,CINEMA_SIZE.x):
				for z in CINEMA_SIZE.y:
					layout[Vector4i(0,anchor.x+x,anchor.y+z,0)] = ["Burgundy diamond carpet",0]
			for light: Vector2i in [Vector2i(1,1),Vector2i(1,5),Vector2i(3,4)]:
				layout[Vector4i(0,anchor.x+light.x,anchor.y+light.y,editor.CEILING_LAYER)] = ["Flush mount",0,[90,Color("ffe9ce")]]
			layout[Vector4i(0,anchor.x+8,anchor.y+3,editor.CEILING_LAYER)] = ["Flush mount",0,[3,Color("b1aedb")]]
			for x in range(1,5):
				var wall := Vector4i(0,anchor.x+x,anchor.y,3)
				layout[wall] = ["White beadboard & sage paint",0]
				layout[wall+Vector4i(0,0,0,2)] = [editor.MOVIE_POSTERS[x+1],0]
		if kind == Facilities.BAKERY:
			layout[Vector4i(0,anchor.x+4,anchor.y+2,1)] = ["Takeaway counter",1]
		if plan.size() == 5:
			var depth := 4 if kind in [Facilities.CAFE,Facilities.LIBRARY,Facilities.BAKERY] else 3
			if kind == Facilities.CINEMA:
				depth = CINEMA_SIZE.y
			layout[Vector4i(0,anchor.x+3,anchor.y+depth,5)] = [plan[4]+editor.EntranceSigns.PLACARD_SUFFIX,1]
		if kind == Facilities.HOME:
			layout[Vector4i(0,anchor.x+3,anchor.y+1,1)] = ["Bed",0,editor.new_piece_id()]
			layout[Vector4i(0,anchor.x+3,anchor.y+3,1)] = ["Table",0]
			layout[Vector4i(0,anchor.x+1,anchor.y+3,1)] = ["Lavender bed",0]
			layout[Vector4i(0,anchor.x+1,anchor.y+3,3)] = ["Square window",0]
	for x in range(-5,3):
		for row in range(-1,1):
			layout[Vector4i(0,x,row,0)] = ["Brick paving",0]
	for x in range(6,13):
		layout[Vector4i(0,x,1,0)] = ["Path",0]
	for x in [-12,0,13]:
		for row in [-3,8]:
			layout[Vector4i(0,x,row,0)] = ["Crosswalk",0]
	for row in [-7,1,12,20]:
		layout[Vector4i(0,4,row,0)] = ["Crosswalk",1]
	for x in range(-8,3):
		layout[Vector4i(0,x,12,0)] = ["Boardwalk",0]
	for row in range(10,13):
		layout[Vector4i(0,1,row,0)] = ["Path",0]
	for row in range(13,19):
		var inset := 2 if row in [13,18] else int(row in [14,17])
		for x in range(-8+inset,3-inset):
			layout[Vector4i(0,x,row,0)] = ["Water",0]
	layout.erase(Vector4i(0,16,3,1))
	for row in range(2,8):
		layout[Vector4i(0,16,row,0)] = ["Dirt",0]
	layout[Vector4i(0,-2,5,3)] = ["Picture window",0]
	for lane in [13,27]:
		for row in range(19,28):
			layout[Vector4i(0,lane,row,0)] = ["Pavers",0]
	for x in [14,15]:
		layout[Vector4i(0,x,27,0)] = ["Pavers",0]
	for x in [28,29,30]:
		layout[Vector4i(0,x,24,0)] = ["Pavers",0]
	layout[Vector4i(0,16,-8,editor.CEILING_LAYER)] = ["Flush mount",0,[85,Color("ffebcc")]]
	layout[Vector4i(0,18,-8,editor.CEILING_LAYER)] = ["Flush mount",0,[85,Color("ffebcc")]]
	for x in [7,8,9,10,13,14,15,16,20,21,22,23]:
		layout[Vector4i(0,x,15,0)] = ["Pavers",0]
	for prop in [
		["Lily fountain",0,0],["Capybara statue",2,-1],["Bench",-3,-1],["Bench",1,0],
		["Cherry blossom",-5,0],["Cherry blossom",6,-1],["Cherry blossom",2,5],["Cherry blossom",13,1],
		["Cherry blossom",-17,3],["Cherry blossom",-11,-8],["Cherry blossom",3,-8],["Cherry blossom",12,9],
		["Daisy border",-4,0],["Tulip planter",-2,0],["Wildflower patch",2,-1],["Lavender bed",2,1],
		["Tulip planter",2,2],["Wildflower patch",2,6],["Daisy border",12,3],["Lavender bed",12,6],
		["Garden lantern",-4,-1],["Garden lantern",2,0],["Birdhouse",-4,4],["Birdhouse",20,3],
		["Tree",21,-3],["Tree",-19,-7],["Tree",-17,10],["Tree",-9,11],["Tree",17,11],
		["Pine tree",0,-13],["Pine tree",1,-12],["Pine tree",6,-14],["Pine tree",10,-12],["Pine tree",12,-13],
		["Cherry blossom",-8,11],["Cherry blossom",-4,10],["Cherry blossom",2,11],
		["Cherry blossom",-9,15],["Tree",2,16],["Cherry blossom",1,18],["Tree",-7,19],
		["Bench",-5,11],["Bench",0,11],["Garden lantern",-8,12],["Garden lantern",2,12],
		["Tulip planter",-7,11],["Daisy border",-6,13],["Lavender bed",2,13],
		["Garden lantern",6,15],["Garden lantern",12,15],["Garden lantern",18,15],
		["Cherry blossom",12,22],["Cherry blossom",28,26],["Clipped hedge",12,25],
		["Tulip planter",12,24],["Lavender bed",12,26],["Daisy border",28,25],
		["Garden lantern",19,28],["Tulip planter",12,28],
		["Lavender bed",20,28],["Clipped hedge",21,28],["Rose garden bench",23,28],
		["Cherry blossom",26,28],["Wildflower patch",24,28],["Daisy border",25,28],
		["Wildflower patch",8,10],["Daisy border",10,10],["Cherry blossom",12,10],
		["Orange tree",19,15],["Cherry blossom",25,12],["Capybara statue",18,15],
		["Tulip planter",6,11],["Daisy border",16,15],["Lavender bed",21,15],
		["Orange tree",24,3],["Tree",25,6],["Daisy border",22,6],["Pine tree",25,-11],
		["Bench",12,6],["Garden lantern",12,5],["Tulip planter",17,10],["Cherry blossom",19,10],
		["Vegetable bed",14,2],["Vegetable bed",18,3],["Vegetable bed",14,5],["Vegetable bed",18,5],
	]:
		var key := Vector4i(0,prop[1],prop[2],1)
		if not layout.has(key):
			layout[key] = [prop[0],0,editor.new_piece_id()] if prop[0] == Facilities.CROP_BED else [prop[0],0]
	editor.apply(layout,false,sites)
	editor.history.clear()
	editor.cancel()
	for id: String in roof_colors:
		var room = home.graph.structure_rooms.get(id)
		if room != null:
			_add_roof(room.cells,roof_colors[id],sites[id].type == Facilities.HOME)
	var cinema := String(venues.get(Facilities.CINEMA,""))
	if sites.has(cinema):
		var lobby: Vector2i = sites[cinema].cell
		for offset: Vector2i in [Vector2i(1,1),Vector2i(2,3),Vector2i(1,5)]:
			var lobby_light := OmniLight3D.new()
			lobby_light.position = editor.center(lobby+offset)+Vector3.UP*1.48
			lobby_light.light_color = Color("ffe8cf")
			lobby_light.light_energy = 1.25
			lobby_light.omni_range = 2.4
			lobby_light.light_cull_mask = editor.INDOOR_LIGHT_LAYER
			town.add_child(lobby_light)
	var grocery = home.graph.structure_rooms.get(venues.get(Facilities.GROCERY,""))
	if grocery != null:
		market_register = grocery.register_id
		var sales_floor := OmniLight3D.new()
		sales_floor.position = editor.center(Vector2i(17,-8)) + Vector3.UP*1.65
		sales_floor.light_color = Color("ffebcc")
		sales_floor.light_energy = .92
		sales_floor.omni_range = 3.8
		sales_floor.light_cull_mask = editor.INDOOR_LIGHT_LAYER
		town.add_child(sales_floor)
	home.game_time = 9.0*home.HOUR
	var names := ["Marigold","Hazel","Bramble","Peaches","Juniper","Fern","Poppy","Maple","Fig","Biscuit","Muffin","Waffles","Ollie","Clementine","Mochi"]
	var spawns := [Vector2i(-1,2),Vector2i(15,6),Vector2i(8,3),Vector2i(0,5),Vector2i(10,1),
		Vector2i(15,27),Vector2i(18,-5),Vector2i(9,-5),Vector2i(17,-5),
		Vector2i(9,13),Vector2i(14,13),Vector2i(9,14),Vector2i(15,14),Vector2i(-6,12),
		Vector2i(15,20),Vector2i(14,27),Vector2i(15,28),Vector2i(14,28)]
	for index in names.size():
		var outfit := 8 if names[index] == "Ollie" else 3+index%5
		town._spawn_resident("showcase-%d" % index,names[index],["ecc38e","c49267","f1d29e"][index%3],
			Vector2i(outfit,0),index == 1 or index == 5,Vector3.ZERO)
		home.register_resident(town.residents.back())
	# Keep the featured residents and service staff available for their tour cues.
	for members: Array in CAST.values():
		for index: int in members:
			home.routines[town.residents[index]].chooses_own_activities = false
	for i in CAST[Shot.CINEMA].size():
		var member := town.residents[CAST[Shot.CINEMA][i]]
		home.routines[member].cinema_snack_preference = ["popcorn","drink","none","none"][i]
	for index in [0,6,9,10,14]:
		home.routines[town.residents[index]].chooses_own_activities = false
	var beds := home.free_beds()
	for index in town.residents.size():
		var resident := town.residents[index]
		resident.position = editor.center(spawns[index])
		if index < beds.size():
			home.add_resident(resident,beds[index])
		var routine = home.routines[resident]
		routine.queue.clear()
		routine.plan()
	for crop: String in home.crop_beds:
		home.crop_ready_at[crop] = home.game_time
	home.update_crop_art()
	for job in [[Facilities.CAFE,0],[Facilities.FARM,1],[Facilities.GROCERY,6],
			[Facilities.LIBRARY,7],["Doctor",9],[Facilities.CLOTHES_SHOP,10],[Facilities.BAKERY,13],[Facilities.CINEMA,14]]:
		if venues.has(job[0]):
			home.assign_facility(venues[job[0]],town.residents[job[1]],true)
	if venues.has(Facilities.CAFE):
		for fridge: String in home.graph.structure_rooms[venues[Facilities.CAFE]].fridges:
			home.stock[fridge] = home.STARTING_STOCK

func _add_roof(cells: Dictionary, color: String, cottage: bool) -> void:
	var tile: Vector2i = cells.keys().front()
	var area := Rect2i(tile,Vector2i.ONE)
	for cell: Vector2i in cells:
		area = area.merge(Rect2i(cell,Vector2i.ONE))
	var editor := town.editor
	var size := Vector2(area.size)*editor.STEP
	var roof := Node3D.new()
	roof.position = editor.center(area.position) + Vector3((size.x-editor.STEP)*.5,1.22+editor.Cottage.RISE,(size.y-editor.STEP)*.5)
	town.add_child(roof)
	roofs[area] = roof
	editor.Cottage.roof(roof,size,color,cottage,not cottage and size.x > size.y)

func show_district(index: int) -> void:
	shot = index as Shot
	drift = 0.0
	next_cue = 0.0
	cue_ordered = false
	cue_finished = false
	subject = null
	_update_shot(0.0)

func shot_seconds() -> float:
	return 11.0 if shot == Shot.SQUARE else 3.0

func _order(feature: int, member: Town.Resident) -> bool:
	var routine: Routine = town.home.routines[member]
	if not routine.available_to_chat() or (not routine.waypoints.is_empty() and routine.message != SQUARE_WALK):
		return false
	if feature == Shot.GROCERY:
		if market_register < 0:
			return false
		for product in ["Apples","Milk","Bread"]:
			routine.buy(market_register,product)
		return routine.checkout_plot == market_register
	var venue: String = venues.get(FEATURE_VENUES[feature],"")
	if venue.is_empty():
		return false
	if feature == Shot.PLAYGROUND:
		var ride := town.home.visit_slot(venue,member)
		if ride.is_empty():
			return false
		routine.start_outing(venue,ride,null,true)
		return routine.visit_id == venue
	if feature == Shot.CAFE or feature == Shot.CINEMA:
		# Give the café reader a solo visit and keep the cinema seats for its featured guests.
		routine.request(Routine.FACILITY+venue)
		return Routine.FACILITY+venue in routine.queue
	return routine.visit_facility(venue)

func _has_feature_order(routine: Routine) -> bool:
	if routine.queue.is_empty():
		return false
	if shot == Shot.GROCERY:
		return market_register >= 0 and routine.checkout_plot == market_register and routine.queue[0].begins_with(Routine.SHOPPING)
	var venue: String = venues.get(FEATURE_VENUES.get(shot),"")
	if venue.is_empty():
		return false
	return routine.queue[0] == Routine.FACILITY+venue and routine.visit_id == venue

func _activity_score(routine: Routine) -> int:
	if not _has_feature_order(routine):
		return 0
	return 2 if routine.timer > 0.0 or routine.fitting != null or routine.sticker_doctor != null else 1

func _keep_square_moving() -> void:
	if town.home.time_of_day() != town.home.TimeOfDay.DAYTIME:
		return
	if drift < .75:
		for feature: int in [Shot.PLAYGROUND,Shot.GROCERY]:
			for index: int in CAST[feature]:
				_order(feature,town.residents[index])
	for index: int in SQUARE_WALKS:
		var member := town.residents[index]
		var routine: Routine = town.home.routines[member]
		if not routine.available_to_chat() or not routine.waypoints.is_empty():
			continue
		var ends: Array = SQUARE_WALKS[index]
		var first := town.editor.center(ends[0])
		var second := town.editor.center(ends[1])
		var destination := second if member.position.distance_squared_to(first) < member.position.distance_squared_to(second) else first
		routine.route_to(destination,SQUARE_WALK)

func _process(delta: float) -> void:
	_update_shot(delta)

func _update_shot(delta: float) -> void:
	var previous := subject
	var framing: Array = SHOTS[shot]
	next_cue -= delta
	if shot == Shot.SQUARE:
		if next_cue <= 0.0:
			next_cue = .75
			_keep_square_moving()
	else:
		var score := _activity_score(town.home.routines[subject]) if subject != null else 0
		if score == 0:
			subject = null
		for index: int in CAST.get(shot,[]):
			var member := town.residents[index]
			var candidate := _activity_score(town.home.routines[member])
			if candidate > score:
				subject = member
				score = candidate
		if previous != null and subject == null:
			cue_finished = true
		if subject == null and not cue_ordered and not cue_finished and next_cue <= 0.0:
			next_cue = .5
			for index: int in CAST.get(shot,[]):
				cue_ordered = _order(shot,town.residents[index]) or cue_ordered

	town.selected = subject
	town.view = Town.View.TOWN if subject == null else Town.View.FOLLOW
	var target := town.editor.center(framing[0])
	if subject != null:
		target = subject.visual.global_position + Vector3.UP*.61
		if shot == Shot.CINEMA and subject.sitting:
			target = town.editor.center(framing[0])
	if previous != subject or drift == 0.0:
		focus = target
	else:
		focus = focus.lerp(target,1.0-exp(-delta*8.0))
	drift += delta
	var angle: float = framing[2]+sin(drift*.24)*.065
	var camera := town.camera
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = framing[1] if shot == Shot.SQUARE or subject != null else framing[1]+2.7
	var offset := Town.OVERHEAD_OFFSET.rotated(Vector3.UP,angle)
	camera.look_at_from_position(focus+offset,focus)
	town._update_cutaways()
	town._update_resident_clipping(delta)
	var cell := town.editor.cell_at(Vector3(target.x,0.0,target.z))
	for area: Rect2i in roofs:
		roofs[area].visible = (subject == null or not area.has_point(cell)) and (
			shot == Shot.SQUARE or not area.has_point(framing[0]))
	activity = "" if subject == null else "%s · %s" % [
		subject.resident_name,town.home.routines[subject].message]
