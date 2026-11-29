extends Node3D

const Art = preload("res://scripts/toy_art.gd")
const Neighborhood = preload("res://scripts/neighborhood.gd")
const Resident = preload("res://scripts/resident.gd")
const Facilities = preload("res://scripts/facilities.gd")
const Christmas = preload("res://scripts/christmas_art.gd")
const HUD = preload("res://scripts/town_hud.gd")
const Salon = preload("res://scripts/salon.gd")
const RESIDENTS := [
	["Pip", Resident.COATS["Honey"], "b18458", Vector2i(3, 2), false, Vector3(-5.48, 0.0, 0.15)],
	["Clover", Resident.COATS["Chestnut"], "a47b4b", Vector2i(4, 3), false, Vector3(-2.72, 0.0, 5.02)],
	["Bean", Resident.COATS["Cream"], "ac8453", Vector2i(5, 4), true, Vector3(4.39, 0.0, 0.30)],
]
const STARTER_COTTAGE := Vector2i(-5,1)
const STARTER_SPAWNS := [Vector2i(-3,5),Vector2i(-1,5),Vector2i(5,4)]
const CUSTOM_PREFIX := "custom-"
const OVERHEAD_OFFSET := Vector3(8.4, 16, 22)
const INITIAL_ZOOM := 31.0
const CHAIRS := ["Chair","Salon chair","Waiting chair"]
const TABLES := ["Table","Café table","Dining table","Teacher desk","Student desk","Dispatch desk"]

enum View { TOWN, FOLLOW, PLAY, DRESS }

var home := preload("res://scripts/home_life.gd").new()
var editor := preload("res://scripts/plot_editor.gd").new()
var neighborhood := Neighborhood.new()
var daylight := -1.0
var occupied_scales: Dictionary[Vector4i, Node3D] = {}
var build_finger := -1
var build_story := 0
var category := "Floor"
var bed_picker_id := ""
var bed_resident: Resident
var bed_page := 0
var bed_targets: Array = []
var bed_labels: Array[String] = []
var grocery_plot := -1
var stand_id := ""
var workplace_page := 0
var chat_page := 0
var chat_target: Resident
var chat_guest_list: Array[Resident] = []
var speech_bubbles: Dictionary[Resident, PanelContainer] = {}
var stand_guest: Resident
var grocery_buyer := 0
var fridge_key := Vector4i(-1,0,0,0)
var light_key := Vector4i(-1,0,0,0)
var finish_key := Vector4i(-1,0,0,0)
var pressed_piece := Vector4i(-1,0,0,0)
var grab_offset := Vector3.ZERO
var building := false
var overhead_angle := 0.0
var town_orbit_yaw := 0.0
var town_orbit_tilt := 0.0
var template := ""
var structure_type := ""
var structure_id := ""
var inspected_facility := ""
var facility_guest: Resident
var salon: Salon
var salon_id := ""
var salon_guest: Resident
var salon_called_guest := false
var workplace_signs := {}
var cooking_ranges: Array[Node3D] = []
var closed_materials := {}
var site_marker := Label3D.new()
var outdoor_outline := Node3D.new()
var case_marker := Label3D.new()
var case_props := {}
var residents: Array[Resident] = []
var selected: Resident
var carried: Resident
var carry_visual_height := 0.0
var located_site := {}
var view := View.TOWN
var wardrobe := ConfigFile.new()
var wardrobe_readable := true
var christmas_parcel := Node3D.new()
var christmas_marker: Button
var christmas_notice := 0.0
var starting_new := false
var starter_ready := false
var wardrobe_save_path := "user://wardrobe.cfg"
var dress_angle := 0.30
var previous_view := View.TOWN
var camera: Camera3D
var hud: HUD
var marker: MeshInstance3D
var town_focus := Vector3(0, 0, 0.0)
var zoom := INITIAL_ZOOM
var follow_zoom := 7.8
var cutaway_graph: RefCounted
var cutaway_room = null
var cutaway_edges := {}
var yaw := PI
var pitch := 0.38
var touches: Dictionary[int, Vector2] = {}
var touch_buttons: Dictionary[int, Button] = {}
var scroll_pointer := -1
var touch_scroll: ScrollContainer
var scroll_touch_start := Vector2.ZERO
var scroll_dragging := false
var tap_start := Vector2.ZERO
var tap_possible := false
var stick_pointer := -1
var look_pointer := -1
var mouse_start := Vector2.ZERO
var mouse_dragging := false
var mouse_button := MOUSE_BUTTON_NONE
var stick_origin := Vector2.ZERO
var stick := Vector2.ZERO

func _ready() -> void:
	add_child(neighborhood)
	neighborhood.assemble()
	add_child(editor)
	editor.open()
	var cottage := _build_starter_cottage() if starting_new else ""
	var load_result := wardrobe.load(wardrobe_save_path)
	wardrobe_readable = load_result in [OK,ERR_FILE_NOT_FOUND]
	if not wardrobe_readable:
		push_warning("The wardrobe save could not be read. Using the starter outfits.")
		wardrobe.clear()
	if starting_new:
		wardrobe.set_value("Bean","child",false)
	editor.christmas_unlocked = wardrobe.get_value("christmas_2026","claimed",false) == true
	for index in RESIDENTS.size():
		var data: Array = RESIDENTS[index]
		var child: bool = wardrobe.get_value(data[0],"child",data[4]) == true
		var saved_coat: Variant = wardrobe.get_value(data[0],"coat",data[1])
		var coat: String = saved_coat if saved_coat is String and Color.html_is_valid(saved_coat) else data[1]
		var at: Vector3 = editor.center(STARTER_SPAWNS[index]) if starting_new else data[5]
		_spawn_resident(data[0],data[0],coat,data[3],child,at)
	for id: String in wardrobe.get_sections():
		if id.begins_with(CUSTOM_PREFIX):
			var label = wardrobe.get_value(id,"name","")
			var coat = wardrobe.get_value(id,"coat","ecc38e")
			if label is String and not label.strip_edges().is_empty() and coat is String and Color.html_is_valid(coat):
				_spawn_resident(id,label,coat,Vector2i.ZERO,wardrobe.get_value(id,"child",false) == true,_custom_spawn())
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 61.0
	camera.near = 0.08
	add_child(camera)
	marker = Art.disc(self, Vector3.ZERO, Vector3(0.94, 0.023, 0.94), "f9dd95")
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hud = HUD.new()
	add_child(hud)
	hud.assemble(residents,editor)
	salon = Salon.new()
	salon.assemble(hud)
	salon.called.connect(_call_salon_guest)
	salon.saved.connect(_save_salon_makeup)
	salon.closed.connect(_close_salon)
	if editor.christmas_unlocked:
		hud.unlock_christmas()
	add_child(christmas_parcel)
	Christmas.parcel(christmas_parcel,Vector3.UP*.29,Vector3(.59,.56,.53),"b6334d","f4c96e")
	christmas_marker = hud.add_workplace_marker("Open Christmas parcel",_claim_christmas)
	hud.residents_opened.connect(_open_residents)
	hud.issues_opened.connect(_open_resident_issues)
	hud.resident_created.connect(_create_resident)
	hud.bed_creation_requested.connect(_open_creator)
	hud.camera_turned.connect(_rotate_view)
	hud.home_action.connect(_home_action)
	hud.chat_opened.connect(_open_chat)
	hud.chat_target_picked.connect(_pick_chat_target)
	hud.chat_page_picked.connect(func(step: int):
		chat_page = clampi(chat_page+step,0,(chat_guest_list.size()-1)/HUD.PAGE_SIZE)
		_update_chat())
	hud.chat_tone_picked.connect(_say_something)
	hud.bed_option_picked.connect(_assign_clicked_bed)
	hud.bed_page_picked.connect(func(step: int):
		bed_page += step
		hud.show_bed_choices(bed_labels,bed_page))
	hud.bed_picker_closed.connect(_close_bed_picker)
	hud.grocery_action.connect(_grocery_action)
	hud.fridge_closed.connect(_close_fridge)
	hud.light_action.connect(_light_action)
	hud.stand_action.connect(_stand_action)
	hud.facility_action.connect(_facility_action)
	hud.workplace_resident_picked.connect(_pick_workplace_resident)
	hud.workplace_page_picked.connect(_page_workplace_residents)
	hud.fridge_refill.connect(_refill_clicked_fridge)
	hud.build_action.connect(_build_action)
	hud.lift_descended.connect(func(): _use_lift(-1))
	hud.rug_resized.connect(_resize_rug)
	hud.resident_picked.connect(select_index)
	hud.resident_reference_opened.connect(_inspect_resident)
	hud.stats_toggled.connect(func(open: bool):
		hud.stats_dismissed = not open
		hud.show_resident(selected,view))
	hud.mode_picked.connect(func(next: int): set_view(previous_view if next == -1 else next))
	hud.interacted.connect(interact)
	hud.zoomed.connect(change_zoom)
	hud.outfit_picked.connect(_wear_selected)
	hud.workwear_picked.connect(_set_selected_workwear)
	hud.turned.connect(_turn_dress_preview)
	hud.expression_picked.connect(_set_selected_expression)
	hud.coat_picked.connect(_set_selected_coat)
	add_child(home)
	home.friendship_changed.connect(_show_friendship_change)
	home.setup(editor,residents)
	editor.allow_layout_edit = _allow_structure_layout_edit
	if starting_new:
		starter_ready = _finish_starter_town(cottage)
	editor.layout_changed.connect(_refresh_room_lighting)
	_refresh_room_lighting()
	editor.layout_changed.connect(_refresh_workplace_signs)
	editor.layout_changed.connect(_close_bed_picker)
	editor.layout_changed.connect(_refresh_christmas_parcel)
	editor.christmas_season_changed.connect(_refresh_christmas_catalog)
	_refresh_workplace_signs()
	_refresh_christmas_parcel()
	marker.hide()
	add_child(outdoor_outline)
	var outdoor_size := Vector2(editor.STEP*6,editor.STEP*5)
	for side in [-1,1]:
		Art.box(outdoor_outline,Vector3(side*outdoor_size.x*.5,.10,0),Vector3(.025,.028,outdoor_size.y),"9dbd85")
		Art.box(outdoor_outline,Vector3(0,.10,side*outdoor_size.y*.5),Vector3(outdoor_size.x,.028,.025),"9dbd85")
	outdoor_outline.hide()
	for sign in [site_marker,case_marker]:
		add_child(sign)
		sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sign.font_size = 40
		sign.outline_size = 12
		sign.pixel_size = .007
		sign.hide()
	for kind: String in home.CASE_RESULTS:
		var prop := Node3D.new()
		case_props[kind] = prop
		add_child(prop)
		prop.hide()
	var parcel: Node3D = case_props[home.PARCEL_CASE]
	Art.box(parcel,Vector3(0,.10,0),Vector3(.25,.20,.24),"ca9a6e")
	Art.box(parcel,Vector3(0,.202,0),Vector3(.05,.01,.24),"f4dcb1")
	var book: Node3D = case_props["Lost library book"]
	Art.box(book,Vector3(0,.045,0),Vector3(.22,.07,.29),"f8e5bd")
	for height: float in [.01,.087]:
		Art.box(book,Vector3(-.012,height,0),Vector3(.25,.02,.32),"517f95")
	Art.box(book,Vector3(-.13,.047,0),Vector3(.026,.084,.32),"42677d")
	var basket: Node3D = case_props["Missing picnic basket"]
	Art.box(basket,Vector3(0,.105,0),Vector3(.33,.21,.24),"af7548")
	Art.box(basket,Vector3(0,.215,0),Vector3(.34,.04,.25),"e3ac63")
	for x: float in [-.12,.12]:
		Art.box(basket,Vector3(x,.27,0),Vector3(.028,.10,.037),"955d37")
	Art.box(basket,Vector3(0,.32,0),Vector3(.25,.032,.04),"955d37")
	var hat: Node3D = case_props["Runaway sunhat"]
	Art.disc(hat,Vector3(0,.029,0),Vector3(.39,.055,.39),"ebbd68")
	Art.oval(hat,Vector3(0,.083,0),Vector3(.23,.17,.23),"ebbd68")
	Art.disc(hat,Vector3(0,.078,0),Vector3(.24,.034,.24),"c86667")
	_update_camera()

func _build_starter_cottage() -> String:
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(-10,7)))
	editor.extend_road(editor.center(Vector2i(12,7)))
	editor.commit()
	var cottage := editor.structure_template(STARTER_COTTAGE,Facilities.HOME)
	if cottage.is_empty():
		return ""
	for piece in [
		["Bed",Vector2i(-4,1),1],["Chair",Vector2i(-4,4)],["Table",Vector2i(-2,3)],
		["Plant",Vector2i(-6,3)],["Bench",Vector2i(1,4)],["Crosswalk",Vector2i(1,7)],
	]:
		editor.tool = piece[0]
		editor.turns = piece[2] if piece.size() == 3 else 0
		editor.aim(editor.center(piece[1]))
		editor.commit()
		var layer := 0 if piece[0] == "Crosswalk" else 1
		if editor.pieces.get(Vector4i(0,piece[1].x,piece[1].y,layer),[""])[0] != piece[0]:
			return ""
	var garden := {
		"Path":[Vector2i(0,4),Vector2i(0,3),Vector2i(1,3),Vector2i(2,3),Vector2i(2,2),
			Vector2i(3,3),Vector2i(4,3),Vector2i(5,3),Vector2i(5,4)],
		"Cherry blossom":[Vector2i(-6,1),Vector2i(4,1)],
		"Lily fountain":[Vector2i(2,1)],
		"Daisy border":[Vector2i(-5,4),Vector2i(0,2)],
		"Lavender bed":[Vector2i(-2,4),Vector2i(1,2)],
		"Tulip planter":[Vector2i(3,2)],
		"Wildflower patch":[Vector2i(4,0)],
		"Clipped hedge":[Vector2i(2,0),Vector2i(3,0)],
		"Birdhouse":[Vector2i(4,2)],
		"Garden lantern":[Vector2i(-6,4),Vector2i(5,2)],
		"Capybara statue":[Vector2i(4,4)],
	}
	var landscaped := editor.pieces.duplicate()
	for item_name: String in garden:
		var layer := 0 if item_name == "Path" else 1
		var item := [item_name,0]
		for cell: Vector2i in garden[item_name]:
			var key := Vector4i(0,cell.x,cell.y,layer)
			if landscaped.has(key) or not editor.fits(key,item):
				return ""
			landscaped[key] = item
	editor.apply(landscaped)
	if editor.pieces != landscaped:
		return ""
	editor.history.clear()
	return cottage

func _finish_starter_town(cottage: String) -> bool:
	if cottage.is_empty() or not home.facility_ready(cottage):
		return false
	var beds := home.free_beds()
	if beds.size() != 2:
		return false
	home.add_resident(residents[0],beds[0])
	home.add_resident(residents[1],beds[1])
	town_focus = editor.center(Vector2i(-1,4))
	zoom = 15.0
	return _write_wardrobe() and home.save_state()

func _spawn_resident(id: String, label: String, coat: String, outfit: Vector2i, child: bool, at: Vector3) -> Resident:
	var resident := Resident.new()
	resident.name = id
	resident.resident_id = id
	add_child(resident)
	var clothes := _wardrobe_choice(wardrobe,id,"clothes",outfit.x,Resident.CLOTHES.size())
	var extra_choices := Resident.extra_choices()
	var extra := _wardrobe_choice(wardrobe,id,"extra",outfit.y,extra_choices.size())
	if extra_choices[extra].is_empty():
		extra = outfit.y
	resident.assemble(label,coat,"",Vector2i(clothes,extra),child)
	var workwear: Variant = wardrobe.get_value(id,"workwear",{})
	if workwear is Dictionary:
		resident.workwear_preferences = workwear
	resident.set_expression(_wardrobe_choice(wardrobe,id,"expression",0,Resident.EXPRESSIONS.size()))
	var makeup: Variant = wardrobe.get_value(id,"makeup",PackedByteArray())
	if makeup is PackedByteArray and not makeup.is_empty():
		var image := Image.new()
		if image.load_png_from_buffer(makeup) == OK and image.get_size() == Vector2i.ONE*Resident.MAKEUP_SIZE:
			image.convert(Image.FORMAT_RGBA8)
			resident.set_makeup(image)
	resident.position = at
	residents.append(resident)
	return resident

func _custom_spawn() -> Vector3:
	for x: float in [2.8,1.4,3.6,5.3,6.2,7.1,-1.0,-2.0,-3.1,-4.1]:
		var position_on_grass := Vector3(x,0,.39)
		if not residents.any(func(member): return member.position.distance_to(position_on_grass) < .72):
			return position_on_grass
	return Vector3(1.4,0,.94)

func _create_resident(bed: String, label: String, coat: String, clothes: int, extra: int, child := false) -> void:
	if not home.can_assign_bed(bed) or home.bed_owner(bed) != null:
		hud.confirm_creation.disabled = true
		hud.creator_error.text = "Could not save the bed assignment." if home.save_error else "Choose a free bed in a move-in-ready home."
		return
	label = label.strip_edges()
	if label.is_empty() or label.length() > 24:
		hud.creator_error.text = "Enter a name of up to 24 characters."
		return
	if residents.any(func(member): return member.resident_name.nocasecmp_to(label) == 0):
		hud.creator_error.text = "That name already belongs to a resident."
		return
	var id := CUSTOM_PREFIX + Crypto.new().generate_random_bytes(12).hex_encode()
	# Save the bed first so a published resident always has a reservation on reload.
	if not home.save_state({id:bed}):
		hud.creator_error.text = "Could not save the bed assignment."
		return
	wardrobe.set_value(id,"name",label)
	wardrobe.set_value(id,"coat",coat)
	wardrobe.set_value(id,"clothes",clothes)
	wardrobe.set_value(id,"extra",extra)
	wardrobe.set_value(id,"child",child)
	if not _write_wardrobe():
		wardrobe.erase_section(id)
		home.save_state()
		hud.creator_error.text = "Could not save the new capybara."
		return
	var resident := _spawn_resident(id,label,coat,Vector2i.ZERO,child,_custom_spawn())
	home.register_resident(resident)
	home.add_resident(resident,bed)
	hud.add_resident(resident,residents.size()-1)
	hud.creator.hide()
	if building:
		_build_action("Done")
	pick_resident(resident)
	set_view(View.DRESS)

func _open_creator() -> void:
	if not hud.bed_panel.visible or bed_resident != null:
		return
	var bed := bed_picker_id
	if not home.can_assign_bed(bed) or home.bed_owner(bed) != null:
		_update_bed_picker()
		return
	var key: Vector4i = home.bed_plot(bed).bed_locations[bed]
	set_view(View.TOWN)
	var taken_names: Array[String] = []
	for resident in residents:
		taken_names.append(resident.resident_name.to_lower())
	hud.open_creator(taken_names,bed,Vector2i(key.y,key.z))

func _open_resident_issues() -> void:
	for index in residents.size():
		if not home.routines[residents[index]].issue().is_empty():
			_open_residents(index)
			hud.profile_scroll.scroll_vertical = 0
			return

func _open_residents(index := -1) -> void:
	if hud.residents_window.visible and index < 0:
		hud.show_residents(false)
		return
	set_view(View.TOWN)
	if index >= 0 or selected == null:
		select_index(maxi(index,0))
	hud.show_residents(true)
	hud.reveal_resident(residents.find(selected))
	_update_resident_summaries()
	if hud.card.visible:
		_update_home_card()

func build_options(which: String) -> Array:
	if structure_type == Facilities.OUTDOORS and which not in ["Outdoors","Christmas"]:
		return []
	if structure_type == Facilities.FARM:
		return {
			"Floor":editor.FARM_GROUND,
			"Walls":editor.FARM_EDGES,
			"Appliances":[Facilities.CROP_BED],
			"Outdoors":["Bench","Water"] + editor.Landscape.ITEMS + Facilities.LIGHTS
		}.get(which,[])
	var options: Array = editor.CATALOG.get(which,[])
	if build_story > 0:
		if which in ["Outdoors","Christmas"]:
			return []
		if which == "Floor":
			return options.filter(func(item): return item != "Path")
	if which == "Outdoors":
		if structure_type in Facilities.TYPES and structure_type not in Facilities.OUTDOOR_VENUES:
			return []
		return options.filter(func(item):
			return (not _has_edit_scope() or item not in editor.STREETS) and (
				item != Facilities.WARM_POOL or structure_type == Facilities.SPRINGS) and (
				item not in Facilities.PLAY_EQUIPMENT or structure_type == Facilities.PLAYGROUND)) \
			+ (["Path"] if structure_type == Facilities.OUTDOORS else []) + Facilities.LIGHTS
	if which == "Christmas" and (not editor.christmas_unlocked or not editor.christmas_season):
		return []
	if which == "Walls":
		return options.filter(func(item):
			return (item not in editor.MAKEUP_POSTERS or structure_type == Facilities.MAKEUP) and (
				item not in Facilities.CLINIC_WALL_DECOR or structure_type == "Doctor"))
	if which not in ["Furniture","Appliances"]:
		return options
	if structure_type not in Facilities.TYPES:
		return []
	var data: Dictionary = Facilities.TYPES[structure_type]
	var allowed: Array = data.fixtures + data.get("furniture",[]) + ["Plant",Facilities.FERN]
	if structure_type not in Facilities.OUTDOOR_VENUES:
		allowed += Facilities.LAMPS + Facilities.LIGHTS
	if structure_type == Facilities.SUSHI:
		allowed.append_array(Facilities.TRACK)
	return options.filter(func(item): return Facilities.fixture_kind(item) in allowed)

func set_build_story(story: int) -> void:
	var ground_only := structure_type in [Facilities.FARM,Facilities.OUTDOORS]
	build_story = 0 if ground_only else clampi(story,0,editor.MAX_STORIES-1)
	editor.cancel()
	finish_key = editor.NONE
	pressed_piece = editor.NONE
	editor.grid.position.y = build_story*editor.STORY_HEIGHT
	town_focus.y = editor.grid.position.y
	hud.story_label.text = "Story %d" % (build_story+1)
	hud.story_down.disabled = build_story == 0
	hud.story_up.disabled = ground_only or build_story == editor.MAX_STORIES-1
	hud.enabled_categories = editor.CATALOG.keys().filter(func(label): return not build_options(label).is_empty())
	editor.show_story(build_story)
	_update_camera()

func _show_structure_picker(open: bool) -> void:
	hud.type_panel.visible = open
	hud.checklist_panel.visible = not open and structure_type in Facilities.TYPES

func use_structure(type: String, id := "") -> void:
	structure_type = type
	structure_id = id
	hud.farm_build = type == Facilities.FARM
	if editor.structures.has(id):
		set_build_story(editor.story_of(editor.structures[id].cell))
	elif type in Facilities.OUTDOOR_VENUES + [Facilities.OUTDOORS]:
		set_build_story(0)
	else:
		hud.story_up.disabled = build_story == editor.MAX_STORIES-1
	hud.enabled_categories = editor.CATALOG.keys().filter(func(label): return not build_options(label).is_empty())
	hud.type_panel.hide()
	hud.checklist_panel.visible = type in Facilities.TYPES
	hud.template_button.visible = type in Facilities.TYPES and id.is_empty()
	hud.manage_button.visible = not id.is_empty()
	hud.build_title.text = type
	if type in [Facilities.GARDEN,Facilities.PICNIC]:
		_build_action("Appliances")
	elif type in [Facilities.OUTDOORS,Facilities.SPRINGS,Facilities.PLAYGROUND]:
		_build_action("Outdoors")
	else:
		_build_action("Floor")

func structure_under_pointer(at: Vector2) -> String:
	var key := editor.pick(camera,at,build_story if building else -1)
	if key != editor.NONE:
		var room = home.graph.fixture_rooms.get(key)
		if room != null and room.structures.size() == 1:
			return room.structures[0]
		var cell := Vector2i(key.y,key.z)
		var id: String = home.graph.structure_id(cell)
		if not id.is_empty():
			return id
		if editor.is_wall_layer(key):
			id = home.graph.structure_id(cell-(Vector2i.RIGHT if key.w % 2 == 0 else Vector2i.DOWN))
			if not id.is_empty():
				return id
	return home.graph.structure_id(editor.cell_at(_ground(at)))

func _edit_structure(id: String) -> bool:
	if not editor.structures.has(id):
		return false
	var guest := selected
	if not building:
		town_focus = editor.center(editor.structures[id].cell)
		_build_action("Build")
	use_structure(home.facility_type(id),id)
	return _open_facility(id,guest)

func _has_edit_scope() -> bool:
	return building and editor.structures.has(structure_id)

func _structure_edit_owner(cell: Vector2i) -> String:
	var owner := home.graph.structure_id(cell)
	# A new story can be built directly over the current structure before its lift is connected.
	if structure_type not in Facilities.OUTDOOR_VENUES:
		while owner.is_empty() and editor.story_of(cell) > 0:
			cell -= editor.STORY_OFFSET
			owner = home.graph.structure_id(cell)
	if owner.is_empty() and not home.graph.structure_rooms.has(structure_id) and not home.graph.enclosed.has(cell):
		return structure_id
	return owner

func _piece_in_structure(key: Vector4i, item: Array, room_tiles := {}) -> bool:
	if item[0] in editor.STREETS:
		return false
	if editor.is_wall_layer(key):
		var cell := Vector2i(key.y,key.z)
		var neighbor := cell-(Vector2i.RIGHT if key.w % 2 == 0 else Vector2i.DOWN)
		var first := _structure_edit_owner(cell)
		var second := _structure_edit_owner(neighbor)
		if first.is_empty() and room_tiles.has(cell):
			first = structure_id
		if second.is_empty() and room_tiles.has(neighbor):
			second = structure_id
		return (first == structure_id and second in ["",structure_id]) or (second == structure_id and first.is_empty())
	return editor.cells(key,item).all(func(cell):
		var owner := _structure_edit_owner(cell)
		return owner == structure_id or (owner.is_empty() and room_tiles.has(cell)))

func _can_edit_piece(key: Vector4i) -> bool:
	return not _has_edit_scope() or (editor.pieces.has(key) and _piece_in_structure(key,editor.pieces[key]))

func _allow_structure_layout_edit(base: Dictionary, seasonal: Dictionary, sites: Dictionary, room_tiles: Dictionary) -> bool:
	if not _has_edit_scope():
		return true
	for id: String in editor.structures:
		if id != structure_id and editor.structures[id] != sites.get(id):
			return false
	for id: String in sites:
		if id != structure_id and not editor.structures.has(id):
			return false
	for pair: Array in [[editor.pieces,base],[editor.christmas_placements,seasonal]]:
		var previous: Dictionary = pair[0]
		var next: Dictionary = pair[1]
		for key: Vector4i in previous:
			if previous[key] != next.get(key) and not _piece_in_structure(key,previous[key],room_tiles):
				return false
		for key: Vector4i in next:
			if next[key] != previous.get(key) and not _piece_in_structure(key,next[key],room_tiles):
				return false
	return true

func _open_facility(id: String, guest: Resident = null) -> bool:
	if not editor.structures.has(id) or (_has_edit_scope() and id != structure_id):
		return false
	_close_furniture()
	inspected_facility = id
	facility_guest = guest if guest != null else (selected if selected != null else residents[0])
	_reset_workplace_page(facility_guest)
	hud.facility_staff.menu.visible = home.workplace_staff(id).is_empty()
	hud.facility_staff.worker_index = 0
	hud.facility_remove.text = "Delete venue (Undo available)"
	hud.facility_panel.show()
	_update_facility()
	return true

func _update_facility() -> void:
	var type: String = home.facility_type(inspected_facility)
	if type.is_empty():
		_close_furniture()
		return
	var data: Dictionary = Facilities.TYPES[type]
	var is_home := type == Facilities.HOME
	var staff := home.workplace_staff(inspected_facility)
	var ready := home.facility_ready(inspected_facility)
	var makeup := type == Facilities.MAKEUP
	hud.facility_title.text = type
	hud.facility_residents.visible = is_home
	hud.facility_resident_portraits.visible = is_home
	hud.facility_staff.visible = data.has("role")
	var status := "Ready" if ready else "Incomplete"
	if type == Facilities.MALL:
		status = ("Open" if ready else "Incomplete") + _visitor_stats(inspected_facility)
	if is_home:
		var members := home.home_residents(inspected_facility)
		hud.facility_residents.text = "No residents assigned" if members.is_empty() else "Residents"
		hud.show_resident_references(hud.facility_resident_portraits,members)
	elif data.has("role"):
		var room = home.graph.structure_rooms.get(inspected_facility)
		if room != null and home.graph.room_has_access(room):
			status = _workplace_status(inspected_facility,staff,ready)
		status += _visitor_stats(inspected_facility)
		hud.show_workplace_staff(hud.facility_staff,staff,home.staff_limit(inspected_facility),hud.facility_action.emit)
		var waiter := home.restaurant_waiter(inspected_facility)
		if type == Facilities.RESTAURANT:
			hud.facility_staff.staff_add.text = "Add waiter" if waiter == null else "Add chef"
		else:
			hud.facility_staff.staff_add.text = "Add worker"
		var worker_index := hud.facility_staff.worker_index
		if hud.facility_staff.menu.visible:
			_show_staff_target(hud.facility_picker,hud.facility_unassign,staff,worker_index)
			var role: String = data.role
			if type == Facilities.RESTAURANT and ((worker_index >= 0 and staff[worker_index] == waiter)
				or (worker_index < 0 and waiter == null and not staff.is_empty())):
				role = "Waiter"
			_show_workplace_residents(hud.facility_picker,inspected_facility,staff,role)
		hud.facility_unassign.visible = worker_index >= 0
		hud.facility_unassign.disabled = home.save_error
	else:
		status += _visitor_stats(inspected_facility)
	if type == Facilities.RESTAURANT and not staff.is_empty():
		var chef := home.facility_worker(inspected_facility)
		var waiter := home.restaurant_waiter(inspected_facility)
		status += "\nChef · " + (chef.resident_name if chef != null else "Unassigned")
		status += "\nWaiter · " + (waiter.resident_name if waiter != null else "Optional")
	if type == Facilities.FARM:
		status = _farm_status(inspected_facility,staff,ready)
	if not home.within_service_hours(inspected_facility):
		status = "Closed · Opens at 08:00" + _visitor_stats(inspected_facility)
	if type == Facilities.FARM and not staff.is_empty() and home.routines[staff[0]].happiness() < 50.0:
		var staffed_farms := home.graph.structure_types.keys().filter(func(id):
			return home.facility_type(id) == Facilities.FARM and home.facility_configured(id)).size()
		if residents.size() > staffed_farms * 20:
			status += "\nThe farmer is unhappy. Consider another farm. Aim for one farmer per 20 residents."
	if type in Facilities.STOCKED_MEAL_VENUES and ready and home.dining_stock(inspected_facility) == 0:
		status += "\nOut of food · Restock the fridge from the grocery store"
	if not ready and not home.facility_configured(inspected_facility):
		for line: String in home.building_checklist(inspected_facility,type):
			if not line.begins_with("✓"):
				status += "\n" + line
	if type == Facilities.POLICE and (home.crime.get("id") != inspected_facility or not ready):
		status += "\n" + home.crime_status
	if makeup:
		status += "\n%d interested in blush" % home.makeup_demand()
	if type == Facilities.ARCADE and home.leisure.top_score(inspected_facility) > 0:
		status += "\nHigh score · %d" % home.leisure.top_score(inspected_facility)
	hud.facility_status.text = status
	hud.facility_status.add_theme_color_override("font_color",HUD.INK if is_home else _workplace_color(ready))
	hud.facility_visit.visible = type == Facilities.GROCERY or data.has("activity")
	hud.facility_change_visitor.visible = hud.facility_visit.visible and residents.size() > 1
	hud.facility_makeup.visible = makeup
	hud.facility_makeup.disabled = not ready or not wardrobe_readable
	if hud.facility_visit.visible:
		var activity: String = "Shop" if type == Facilities.GROCERY else data.activity
		hud.facility_visit.text = "%s as %s" % [activity,facility_guest.resident_name]
		hud.facility_visit.tooltip_text = hud.facility_visit.text
		hud.facility_visit.disabled = not ready or facility_guest in staff or (type != Facilities.GROCERY and not home.can_visit(inspected_facility,facility_guest))
		if not hud.facility_visit.disabled and home.past_last_call(inspected_facility,facility_guest):
			hud.facility_visit.disabled = true
			hud.facility_visit.tooltip_text = "This visit can’t finish before midnight."
			hud.facility_status.text += "\n" + hud.facility_visit.tooltip_text
	hud.facility_report.visible = type == Facilities.POLICE
	hud.facility_report.disabled = not ready or not home.crime.is_empty() or home.save_error
	hud.facility_remove.disabled = not editor.save_ok

func _farm_status(id: String, staff: Array, ready: bool) -> String:
	var status := ", ".join(Facilities.CROPS)
	if home.bunny_farm == id:
		status += "\nA bunny is nibbling the vegetables!"
	if not ready:
		return status
	var farmer = home.routines[staff[0]]
	if not farmer.farm_task.is_empty():
		return status + "\n" + farmer.message
	var soonest := INF
	for bed: Dictionary in home.graph.structure_rooms[id].service_slots.get(Facilities.CROP_BED,[]):
		soonest = minf(soonest,home.crop_ready_at[bed.id]-home.game_time)
	if soonest > 0.0:
		return status + "\nGrowing · %d s until ripe" % ceili(soonest)
	var stores := home.graph.stores.keys().filter(func(register): return not home.farm_delivery_slot(register).is_empty())
	if stores.is_empty():
		return status + "\nRipe · Build a reachable grocery store"
	if not stores.any(home.low_on_produce):
		return status + "\nRipe · Grocery stores have enough produce"
	return status + "\nRipe · Waiting for the farmer"

func _facility_action(action: String) -> void:
	var id := inspected_facility
	var type: String = home.facility_type(id)
	match action:
		"Close":
			_close_furniture()
			return
		"Remove":
			if not editor.structures.has(id) or not editor.save_ok:
				return
			editor.remove_structure(id,_venue_pieces(id))
			if editor.structures.has(id):
				hud.facility_remove.text = editor.status
			else:
				_close_furniture()
				located_site.clear()
				if building and structure_id == id:
					use_structure(Facilities.OUTDOORS)
			return
		"Unassign":
			var staff := home.workplace_staff(id)
			var worker_index := hud.facility_staff.worker_index
			if worker_index >= 0 and worker_index < staff.size():
				home.assign_facility(id,staff[worker_index],false)
		"Change visitor":
			facility_guest = residents[(residents.find(facility_guest)+1)%residents.size()]
		"Visit":
			if hud.facility_visit.disabled:
				return
			if type == Facilities.GROCERY:
				var room = home.graph.structure_rooms.get(id)
				_close_furniture()
				if room != null and room.slots.has("Register") and _open_grocery(room.slots["Register"].key):
					grocery_buyer = residents.find(facility_guest)
					_update_grocery()
					return
			elif home.routines[facility_guest].visit_facility(id):
				_close_furniture()
				return
		"Makeup":
			if type == Facilities.MAKEUP and not hud.facility_makeup.disabled:
				_open_salon(id)
			return
		"Report":
			home.report_crime(id)
	_update_facility()

func _resident_salon(resident: Resident) -> String:
	var room := home.location_at(resident.position)
	if wardrobe_readable and room != null:
		for id: String in room.structures:
			if home.facility_type(id) == Facilities.MAKEUP and home.can_visit(id,resident):
				return id
	return ""

func _open_salon(id: String, guest: Resident = null) -> void:
	var guests := residents.filter(func(resident): return home.can_visit(id,resident))
	if guests.is_empty():
		return
	if building:
		_build_action("Done")
	if view == View.PLAY:
		set_view(View.FOLLOW)
	_close_furniture()
	_clear_pointers()
	salon_id = id
	salon.open(guests,selected)
	if guest != null:
		_call_salon_guest(guest)

func _call_salon_guest(guest: Resident) -> void:
	var room = home.graph.structure_rooms.get(salon_id)
	if room == null or not home.can_visit(salon_id,guest):
		salon.status.text = "The makeup shop is unavailable."
		return
	var routine = home.routines[guest]
	var action: String = home.Routine.FACILITY+salon_id
	var queued: bool = action in routine.queue
	if not queued and not room.makeup_slots.any(func(slot):
		return not home.town_route(guest.position,editor.center(slot.at)).is_empty()):
		salon.status.text = "There’s no route to the salon chair for " + guest.resident_name + "."
		return
	if routine.manual_seat != null:
		routine.stand_up()
	if not queued and not routine.visit_facility(salon_id):
		salon.status.text = "Could not call " + guest.resident_name + "."
		return
	salon_guest = guest
	salon_called_guest = not queued
	salon.waiting(guest)
	_update_salon()

func _update_salon() -> void:
	if salon_guest == null:
		return
	var routine = home.routines[salon_guest]
	if routine.visit_id == salon_id and salon_guest.sitting and routine.skin_care != null:
		salon.start(salon_guest)
	elif home.Routine.FACILITY+salon_id not in routine.queue:
		var guest := salon_guest
		salon_guest = null
		salon_called_guest = false
		salon.open(salon.candidates,guest)
		salon.status.text = guest.resident_name + " couldn’t reach the salon chair."

func _save_salon_makeup(image: Image) -> void:
	var id := salon_guest.resident_id
	var had_makeup := wardrobe.has_section_key(id,"makeup")
	var previous: Variant = wardrobe.get_value(id,"makeup",PackedByteArray())
	wardrobe.set_value(id,"makeup",image.save_png_to_buffer())
	if not _write_wardrobe():
		if had_makeup:
			wardrobe.set_value(id,"makeup",previous)
		else:
			wardrobe.erase_section_key(id,"makeup")
		salon.status.text = "Could not save makeup. Try again."
		return
	salon_guest.set_makeup(image)
	home.routines[salon_guest].finish(true)
	salon_called_guest = false
	_close_salon()

func _close_salon() -> void:
	if salon_called_guest and salon_guest != null:
		home.routines[salon_guest].cancel(home.Routine.FACILITY+salon_id)
	salon_guest = null
	salon_called_guest = false
	salon_id = ""
	salon.stop()
	_clear_pointers()

func _venue_pieces(id: String) -> Array[Vector4i]:
	var anchor: Vector2i = editor.structures[id].cell
	var tiles: Array = home.graph.structure_cells(id,anchor)
	var keys: Array[Vector4i] = []
	if tiles.is_empty():
		return keys
	var room = home.graph.structure_rooms.get(id)
	for key: Vector4i in editor.pieces:
		var item: Array = editor.pieces[key]
		var tile := Vector2i(key.y,key.z)
		if room != null and room.outdoors:
			var type := home.facility_type(id)
			var fixtures: Array = Facilities.TYPES[type].fixtures
			if tile in tiles and item[0] in fixtures + Facilities.TYPES[type].get("furniture",[]):
				keys.append(key)
			continue
		if key.w == 0 and tile in tiles and item[0] not in editor.STREETS:
			keys.append(key)
		elif key.w in [1,editor.COUNTERTOP_LAYER,editor.RUG_LAYER] and (editor.cells(key,item).all(func(cell): return cell in tiles)
				or (room != null and home.graph.fixture_rooms.get(key) == room)):
			keys.append(key)
		elif editor.is_wall_layer(key) and home.graph.enclosed.has(anchor):
			var other := tile-(Vector2i.RIGHT if key.w % 2 == 0 else Vector2i.DOWN)
			if (tile in tiles or other in tiles) and [tile,other].all(func(cell):
				return not home.graph.enclosed.has(cell) or home.graph.structure_id(cell) in ["",id]):
				keys.append(key)
	return keys

func _build_action(action: String) -> void:
	if action == "Choose structure":
		if building:
			_show_structure_picker(not hud.type_panel.visible)
		return
	if action in ["Previous story","Next story"]:
		if building:
			set_build_story(build_story+(-1 if action == "Previous story" else 1))
			if category not in ["Pan","Move","Demolish"]:
				if build_options(category).is_empty() or editor.tool not in build_options(category):
					_build_action("Floor")
				else:
					hud.show_tools(category,build_options(category),editor.tool)
			hud.build_status.text = "Build flooring directly above the story below" if build_story > 0 else "Tap a grid square"
			if not template.is_empty():
				hud.build_status.text = "Tap the back-left floor tile for the template"
		return
	if action == "Find Christmas parcel":
		_close_furniture()
		town_focus = christmas_parcel.position
		zoom = 7.0
		_update_camera()
		return
	_close_furniture(building)
	template = ""
	if action.begins_with("Type:"):
		var type := action.trim_prefix("Type:")
		if type == editor.APARTMENTS:
			use_structure(Facilities.HOME)
			template = type
			hud.build_title.text = type
			hud.build_status.text = "Tap the back-left tile to place two apartments with shared lifts"
		else:
			use_structure(type)
		return
	if action in ["Move","Demolish"]:
		if not building:
			_build_action("Build")
		if hud.type_panel.visible:
			_show_structure_picker(false)
	if action in editor.CATALOG or action in ["Move","Demolish","Pan"]:
		if structure_type.is_empty():
			return
		var options := build_options(action)
		if action in editor.CATALOG and options.is_empty():
			return
		category = action
		editor.cancel()
		editor.filling = false
		finish_key = editor.NONE
		if not options.is_empty():
			var default_tool: String = {"Walls":"Wall","Floor":"Oak floor"}.get(category,options[0])
			editor.tool = default_tool if default_tool in options else options[0]
			if category == "Outdoors" and structure_type == Facilities.SPRINGS:
				editor.tool = Facilities.WARM_POOL
			editor.turns = 0
			editor.rug_dimensions = Vector2i.ZERO
		hud.show_tools(category,options,editor.tool)
		hud.build_status.text = {
			"Move":"Drag a furnishing to move it or a room wall inward or outward to resize",
			"Pan":"Drag to look around the island",
			"Demolish":"Tap a piece or drag a box to demolish an area",
			"Floor":"Tap a tile or drag to paint an area",
			"Walls":"Drag straight for a fence run or diagonally to fence an area" if hud.farm_build else "Drag straight for a run or diagonally to enclose a room",
			"Outdoors":"Browse with the arrows. Tap to place a piece or drag to draw roads and water."
		}.get(category,"Choose a piece")
		return
	match action:
		"Build":
			building = true
			set_view(View.TOWN)
			selected = null
			hud.show_resident(null,View.TOWN)
			editor.open()
			zoom = minf(zoom,14.0)
			hud.roster.hide()
			hud.zoom_panel.hide()
			hud.build_entry.hide()
			hud.build_panel.show()
			use_structure(Facilities.OUTDOORS)
			_show_structure_picker(true)
			return
		"Done":
			building = false
			finish_key = editor.NONE
			editor.grid.position.y = 0
			town_focus.y *= .5
			zoom = maxf(zoom,town_focus.y*2.4)
			editor.show_story(-1)
			editor.cancel()
			hud.roster.show()
			hud.build_panel.hide()
			hud.type_panel.hide()
			hud.checklist_panel.hide()
			set_view(View.TOWN)
			return
		"Rotate":
			if category == "Move" and editor.is_resizable_edge(editor.source_key):
				return
			if category == "Move" and editor.moving and not editor.has_point and mouse_button != MOUSE_BUTTON_LEFT:
				editor.rotate_in_place()
			elif (category in ["Furniture","Appliances","Outdoors","Christmas"] and editor.tool != "Crosswalk") or editor.tool in editor.SOLID_WALL_DECOR or editor.moving:
				editor.rotate_piece()
		"Fill":
			if category not in ["Floor","Walls"] or editor.tool in editor.GATES:
				return
			editor.cancel()
			finish_key = editor.NONE
			editor.filling = not editor.filling
			if editor.filling and editor.tool in editor.PAVING + editor.OPENINGS + editor.LIFTS:
				editor.tool = "Wall" if category == "Walls" else "Oak floor"
			hud.show_tools(category,build_options(category),editor.tool)
			editor.status = "Choose a finish and tap the area to fill" if editor.filling else "Tap a grid square"
		"Undo":
			if finish_key != editor.NONE:
				finish_key = editor.NONE
				editor.cancel()
				hud.show_tools(category,build_options(category),editor.tool)
			editor.undo()
			if not structure_id.is_empty() and not editor.structures.has(structure_id):
				structure_id = ""
				hud.template_button.show()
				hud.manage_button.hide()
		"Manage":
			_open_facility(structure_id)
			return
		"Template":
			if structure_type in Facilities.TYPES and structure_id.is_empty():
				finish_key = editor.NONE
				editor.cancel()
				template = structure_type
				hud.rug_controls.hide()
				hud.build_status.text = "Tap the back-left floor tile for the template"
			return
		_:
			if action not in build_options(category):
				return
			editor.cancel()
			if finish_key != editor.NONE and action in editor.FLOOR_COLORS:
				var next := editor.pieces.duplicate()
				next[finish_key] = [action,0]
				if next != editor.pieces:
					editor.apply(next)
			finish_key = editor.NONE
			if action in editor.PAVING + editor.OPENINGS + editor.SOLID_WALL_DECOR + editor.LIFTS + editor.GATES:
				editor.filling = false
			if editor.tool != action:
				editor.turns = 0
				editor.rug_dimensions = Vector2i.ZERO
			editor.tool = action
			hud.show_tools(category,build_options(category),action)
			if action in editor.SOLID_WALL_DECOR:
				hud.build_status.text = "Tap a solid wall. Use Rotate to switch sides."
				return
	hud.show_rug_size(category)
	hud.build_status.text = {
		editor.LIFT:"Place a shared lift on the same tile on each story",
		editor.PRIVATE_LIFT:"Place matching private lifts to join rooms within one home",
		"Road":"Drag for a straight road. Use Rotate to set its direction",
		"Crosswalk":"Tap a straight road to place a crosswalk"
	}.get(action,editor.status if editor.status != "Tap a grid square" else editor.tool + " · Tap a square")
	if action == editor.tool and editor.status == "Tap a grid square" and not editor.style_family(action).is_empty():
		hud.build_status.text = action + " · Tap an empty square or matching piece"
	if action in editor.GATES:
		hud.build_status.text = "Tap a fence or an empty edge to place a gate"

func _resize_rug(delta: Vector2i) -> void:
	editor.resize_rug(delta)
	hud.show_rug_size(category)
	hud.build_status.text = editor.status

func select_index(index: int) -> void:
	_close_furniture()
	if building:
		_build_action("Done")
	pick_resident(residents[index])

func _inspect_resident(resident: Resident) -> void:
	select_index(residents.find(resident))
	set_view(View.FOLLOW)

func pick_resident(resident: Resident) -> void:
	_end_pickup()
	located_site.clear()
	if selected != resident:
		hud.chat_panel.hide()
		hud.show_activity_page(false)
		hud.profile_scroll.set_deferred("scroll_vertical",0)
		hud.friendship_scroll.scroll_vertical = 0
	if view == View.DRESS and selected != null and selected != resident:
		selected.preview_casual(false)
	if selected != resident and view == View.PLAY:
		set_view(View.TOWN)
	if selected != resident and view == View.DRESS and previous_view == View.PLAY:
		previous_view = View.TOWN
	selected = resident
	hud.stats_dismissed = false
	hud.show_resident(resident, view)
	_update_home_card()
	_update_camera()

func _set_selected_expression(index: int) -> void:
	if view == View.DRESS and selected != null:
		selected.set_expression(index)
		_save_wardrobe()
		hud.show_resident(selected, view)

func _wear_selected(accessory: bool, index: int) -> void:
	if view == View.DRESS and selected != null:
		if not editor.christmas_unlocked and index == (Resident.SANTA_HAT if accessory else Resident.CHRISTMAS_JUMPER):
			return
		selected.wear(accessory, index)
		_save_wardrobe()
		hud.show_resident(selected, view)

func _set_selected_workwear(index: int) -> void:
	if view != View.DRESS or selected == null:
		return
	var choices := selected.workwear_choices()
	if index < 0 or index >= choices.size():
		return
	var style: String = choices[index] if index > 0 else ""
	hud.wardrobe_error.text = ""
	if style != selected.uniform_style:
		var id := selected.resident_id
		var had_workwear := wardrobe.has_section_key(id,"workwear")
		var previous: Variant = wardrobe.get_value(id,"workwear",{})
		var preferences := selected.workwear_preferences.duplicate()
		preferences[selected.uniform_role] = style
		wardrobe.set_value(id,"workwear",preferences)
		if _write_wardrobe():
			selected.workwear_preferences = preferences
			selected.wear_uniform(selected.uniform,selected.uniform_extra,selected.uniform_role,style)
		else:
			if had_workwear:
				wardrobe.set_value(id,"workwear",previous)
			else:
				wardrobe.erase_section_key(id,"workwear")
			hud.wardrobe_error.text = "Could not save the work outfit."
	hud.show_resident(selected,view)

func _set_selected_coat(coat: String) -> void:
	if view != View.DRESS or selected == null or coat not in Resident.COATS.values():
		return
	hud.wardrobe_error.text = ""
	if selected.coat_color != coat:
		var id := selected.resident_id
		var had_coat := wardrobe.has_section_key(id,"coat")
		var previous: Variant = wardrobe.get_value(id,"coat",selected.coat_color)
		wardrobe.set_value(id,"coat",coat)
		if _write_wardrobe():
			selected.set_coat_color(coat)
			hud.resident_coat_icons[residents.find(selected)].self_modulate = Color(coat)
		else:
			if had_coat:
				wardrobe.set_value(id,"coat",previous)
			else:
				wardrobe.erase_section_key(id,"coat")
			hud.wardrobe_error.text = "Could not save the coat colour."
	hud.show_resident(selected, view)

func _wardrobe_choice(config: ConfigFile, key: String, item: String, fallback: int, count: int) -> int:
	var stored: Variant = config.get_value(key, item, fallback)
	return stored if stored is int and stored >= 0 and stored < count else fallback

func _save_wardrobe() -> void:
	for resident in residents:
		wardrobe.set_value(resident.resident_id, "clothes", resident.clothes)
		wardrobe.set_value(resident.resident_id, "extra", resident.extra)
		wardrobe.set_value(resident.resident_id, "expression", resident.expression)
	if not _write_wardrobe():
		push_warning("The wardrobe could not be saved.")

func _write_wardrobe() -> bool:
	var temporary := wardrobe_save_path + ".tmp"
	return wardrobe_readable and wardrobe.save(temporary) == OK and DirAccess.rename_absolute(temporary,wardrobe_save_path) == OK

func _turn_dress_preview() -> void:
	dress_angle = wrapf(dress_angle + PI * 0.5, -PI, PI)

func set_view(next: int) -> void:
	_end_pickup()
	located_site.clear()
	_close_furniture()
	hud.show_residents(false)
	if next != View.TOWN and selected == null:
		return
	if view == View.PLAY and next != View.PLAY and home.routines[selected].manual_seat != null:
		home.routines[selected].stand_up()
	if view == View.DRESS and next != View.DRESS and selected != null:
		selected.preview_casual(false)
	if next == View.DRESS and view != View.DRESS:
		previous_view = view
		dress_angle = 0.30
	if next == View.FOLLOW and view != View.FOLLOW:
		follow_zoom = 7.8
	if next == View.PLAY and view != View.PLAY:
		yaw = selected.visual.rotation.y + PI
		pitch = 0.37
	_clear_pointers()
	view = next
	home.controlled = selected if view == View.PLAY else null
	editor.grid.visible = view == View.TOWN
	hud.show_resident(selected, view)
	if selected != null:
		_update_home_card()
	_update_camera()

func _rotate_view(direction: int) -> void:
	overhead_angle = wrapf(overhead_angle + direction * PI/4, -PI, PI)
	editor.highlight(editor.NONE)
	_update_camera()

func _update_clinic_scales() -> void:
	var stepped_on: Dictionary[Vector4i, Node3D] = {}
	for resident in residents:
		if resident == carried or resident.sitting:
			continue
		var cell := editor.cell_at(resident.position)
		var key := Vector4i(0,cell.x,cell.y,1)
		if editor.pieces.get(key,[""])[0] != Facilities.PAW_SCALE:
			continue
		var scale_model: Node3D = editor.nodes[key]
		var local := scale_model.to_local(resident.position)
		if absf(local.x) < .30 and absf(local.z) < .29:
			if not stepped_on.has(key) and occupied_scales.get(key) != scale_model:
				editor.FacilityArt.Clinic.move_scale_needle(scale_model,true)
			stepped_on[key] = scale_model
	for key: Vector4i in occupied_scales:
		var scale_model = occupied_scales[key]
		if is_instance_valid(scale_model) and not stepped_on.has(key):
			editor.FacilityArt.Clinic.move_scale_needle(scale_model,false)
	occupied_scales = stepped_on

func change_zoom(amount: float) -> void:
	if view == View.FOLLOW:
		follow_zoom = clampf(follow_zoom * amount, 3.5, 16.0)
	elif view == View.TOWN:
		zoom = clampf(zoom * amount, 6.0, 54.0)

func _physics_process(delta: float) -> void:
	if salon.workspace.visible and salon.visible:
		return
	home.fade_trails(delta)
	var preview: Array[Resident] = []
	if (hud.chat_panel.visible and hud.chat_line.text.is_empty() and chat_target != null
		and home.chat_adjacent(selected,chat_target) and home.routines[selected].can_chat_in_place()
		and home.routines[chat_target].can_chat_in_place()):
		preview = [selected,chat_target]
		for member in preview:
			home.routines[member].chat_preview = true
	home.decide(delta)
	for resident in residents:
		if resident == carried:
			continue
		var direction := Vector3.ZERO
		if resident == selected and view == View.PLAY:
			var keyboard := Vector2(
				float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) -
				float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
				float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) -
				float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
			var movement := (keyboard + stick).limit_length()
			direction = Vector3(movement.x, 0, movement.y).rotated(Vector3.UP, yaw)
		if resident in preview:
			if direction.is_zero_approx():
				resident.velocity = Vector3.ZERO
				continue
			hud.chat_panel.hide()
		var previous := resident.sit_anchor if resident.sitting else resident.position
		var story := editor.story_at(previous.y)
		while story > 0 and not editor.floor_at(editor.pieces,editor.cell_at(previous)):
			story -= 1
			previous.y = story*editor.STORY_HEIGHT
			if resident.sitting:
				home.routines[resident].stand_up()
			resident.position = previous
			home.routines[resident].waypoints.clear()
		home.routines[resident].tick(delta,direction)
		if not direction.is_zero_approx():
			resident.position = constrain_street_step(previous,resident.position)
		resident.position = _keep_on_island(resident.position,.36)
		if direction.length_squared() > .01:
			home.record_walk(previous,resident.position)
	for member in preview:
		home.routines[member].chat_preview = false
	for routine in home.routines.values():
		routine.record_activity()
	_update_clinic_scales()
	home.close_farm_gates()
	home.tick_save(delta)
	_update_restaurant_ranges()
	_update_workplace_signs()
	marker.visible = selected != null and selected.visible and view != View.PLAY
	if marker.visible:
		var at := selected.visual.global_position
		marker.position = Vector3(at.x,editor.story_at(selected.position.y)*editor.STORY_HEIGHT+.057,at.z)
	hud.show_interaction(interaction_label())
	hud.lift_down.visible = hud.action.visible and hud.action.text == "Lift up" and _lift_destination(-1) != null
	hud.talk_button.visible = (view == View.PLAY and hud.action.visible and hud.action.text != "Talk"
		and not hud.lift_down.visible and _nearby_chat_guest() != null)
	_update_christmas_prompt(delta)
	_update_makeup_prompt()
	var building_site := building and editor.structures.has(structure_id)
	outdoor_outline.visible = building_site and structure_type in Facilities.OUTDOOR_VENUES
	if outdoor_outline.visible:
		outdoor_outline.position = editor.center(editor.structures[structure_id].cell)+Vector3(2.5,0,2)*editor.STEP
	site_marker.visible = building_site or not located_site.is_empty()
	if building_site:
		site_marker.position = editor.center(editor.structures[structure_id].cell) + Vector3.UP * 1.2
		site_marker.text = structure_type
	elif site_marker.visible:
		site_marker.position = editor.center(located_site.cell) + Vector3.UP * 2.1
		site_marker.text = located_site.label
	_update_case_marker()
	if building and hud.checklist_panel.visible:
		if not structure_id.is_empty() and not editor.structures.has(structure_id):
			use_structure(Facilities.OUTDOORS)
		else:
			hud.show_checklist(structure_type,home.building_checklist(structure_id,structure_type))
	if hud.facility_panel.visible:
		_update_facility()
	if hud.card.visible:
		_update_home_card()
	if hud.chat_panel.visible:
		_update_chat()
	if hud.roster.visible:
		_update_resident_summaries()
	if hud.fridge_panel.visible:
		_update_fridge()
	if hud.grocery_panel.visible:
		_update_grocery()
	if hud.stand_panel.visible:
		_update_stand()
	var seconds := fposmod(home.game_time,home.DAY)
	hud.clock_label.text = "DAY %d   ·   %02d:%02d" % [floori(home.game_time/home.DAY)+1,floori(seconds/home.HOUR),floori(fposmod(seconds,home.HOUR))]
	_update_daylight()
	_update_automatic_room_lights()
	_update_salon()

func _refresh_room_lighting() -> void:
	_close_light()
	editor.rebuild_room_lighting(home.graph.enclosed)
	_update_daylight(true)

func _room_for_light(key: Vector4i) -> Array:
	if editor.pieces.get(key,[""])[0] in Facilities.LAMPS + Facilities.LIGHTS:
		return home.graph.enclosed.get(Vector2i(key.y,key.z),[])
	return []

func _open_light(key: Vector4i) -> bool:
	if editor.pieces.get(key,[""])[0] not in Facilities.LAMPS + Facilities.LIGHTS:
		return false
	light_key = key
	editor.highlight(key)
	hud.light_error.hide()
	_update_light_panel()
	hud.light_panel.show()
	return true

func _update_light_panel() -> void:
	var lamp: OmniLight3D = editor.nodes[light_key].get_node("LampGlow")
	var intensity := roundi(lamp.light_energy / editor.MAX_LAMP_ENERGY * 100.0)
	hud.light_title.text = editor.pieces[light_key][0]
	hud.light_intensity.text = "Intensity  %d%%" % intensity
	hud.light_dim.disabled = intensity <= 10
	hud.light_brighten.disabled = intensity >= 100
	for colour: Color in hud.light_colours:
		hud.light_colours[colour].set_pressed_no_signal(lamp.light_color.is_equal_approx(colour))
	hud.light_switch.visible = not _room_for_light(light_key).is_empty()
	hud.light_switch.text = "Turn room lights off" if lamp.visible else "Turn room lights on"

func _light_action(action: String, value: Variant) -> void:
	if action == "Close":
		_close_light()
		return
	var saved := false
	if action == "Switch":
		saved = editor.toggle_room_lights(_room_for_light(light_key))
	else:
		var lamp: OmniLight3D = editor.nodes[light_key].get_node("LampGlow")
		var intensity := roundi(lamp.light_energy / editor.MAX_LAMP_ENERGY * 100.0)
		var colour := lamp.light_color
		if action == "Intensity":
			intensity = clampi(intensity + value,10,100)
		elif action == "Colour":
			colour = value
		saved = editor.update_fixture_light(light_key,intensity,colour)
	hud.light_error.visible = not saved
	_update_light_panel()

func _close_light() -> void:
	if light_key != editor.NONE:
		light_key = editor.NONE
		hud.light_panel.hide()
		editor.highlight(editor.NONE)

func _update_daylight(force := false) -> void:
	var hour := fposmod(home.game_time,home.DAY)/home.HOUR
	editor.update_bird_flight(hour >= 6.5 and hour < 22.75)
	var amount := 0.0 if home.time_of_day() == home.TimeOfDay.OVERNIGHT else lerpf(1.0,.30,smoothstep(17.0,18.0,hour))
	if not force and amount == daylight:
		return
	daylight = amount
	neighborhood.set_daylight(amount)
	editor.set_window_daylight(neighborhood.sun,amount)

func _update_automatic_room_lights() -> void:
	if editor.room_fixtures.is_empty():
		return
	var occupied := {}
	for resident in residents:
		if resident == carried or resident.visual.rotation.x < -1.0:
			continue
		var cell := editor.cell_at(resident.position)
		var room: Array = home.graph.enclosed.get(cell,[])
		if not room.is_empty():
			occupied[room[0]] = true
	editor.update_automatic_room_lights(occupied,daylight)
	if light_key != editor.NONE:
		_update_light_panel()

func _update_makeup_prompt() -> void:
	var has_shop: bool = Facilities.MAKEUP in home.graph.structure_types.values()
	var demand: int = home.makeup_demand()
	hud.makeup_prompt.visible = (view == View.TOWN and not building and not hud.residents_window.visible and not hud.creator.visible
		and not hud.christmas_panel.visible and demand > 0 and (has_shop or home.households.keys().any(func(member): return member.resident_id.begins_with(CUSTOM_PREFIX))))
	if hud.makeup_prompt.visible:
		var interest := "%d capybara%s would like to try blush" % [demand,"" if demand == 1 else "s"]
		hud.makeup_prompt_text.text = interest if has_shop else interest+"\nBuild a makeup shop"

func _process(_delta: float) -> void:
	_update_camera()
	_update_cutaways()
	_position_workplace_markers()
	_position_christmas_marker()
	_update_speech_bubbles()

func _update_speech_bubbles() -> void:
	for resident in residents:
		var routine = home.routines[resident]
		var bubble: PanelContainer = speech_bubbles.get(resident)
		var remaining: float = routine.chat_remaining if routine.nearby_chat else routine.timer
		if view == View.DRESS or routine.chat_tone.is_empty() or remaining <= 0.0:
			if bubble != null:
				bubble.hide()
			continue
		if bubble == null:
			bubble = hud.add_social_caption(true)
			speech_bubbles[resident] = bubble
		var replying: bool = remaining <= routine.ACTIVITY_SECONDS["Chat"]*.5
		var speaker: Resident = routine.chat_partner if replying else resident
		var label: Label = bubble.get_child(0)
		var line: String = routine.chat_exchange()[int(replying)]
		if label.text != line:
			label.text = line
		var head_height := 1.62 * speaker.visual.scale.y
		_position_social_caption(bubble,speaker.visual.global_position+Vector3.UP*head_height,11.0)

func _update_case_marker() -> void:
	var kind: String = home.crime.get("kind","")
	case_marker.visible = not building and view != View.DRESS and not kind.is_empty()
	for item: String in case_props:
		case_props[item].visible = case_marker.visible and item == kind
	if not case_marker.visible:
		return
	var prop: Node3D = case_props[kind]
	var owner := home.parcel_owner()
	if owner == null:
		prop.position = editor.center(home.crime.cell) + Vector3(.25,0,.25)
		prop.rotation.y = 0.0
		case_marker.position = prop.position + Vector3.UP * .8
		case_marker.text = kind
		return
	for officer: CharacterBody3D in home.workplace_staff(home.crime.id):
		var routine = home.routines[officer]
		if routine.work_id == home.crime.id and routine.investigating_crime:
			prop.rotation.y = officer.visual.rotation.y
			prop.position = officer.position + Vector3(.25,.57,.39).rotated(Vector3.UP,prop.rotation.y)
			case_marker.position = officer.position + Vector3.UP * 1.9
			case_marker.text = "Parcel for " + owner.resident_name
			return
	prop.hide()
	case_marker.hide()

func _show_friendship_change(at: Vector3, change: int) -> void:
	var caption := hud.add_social_caption(false,change)
	var anchor := at+Vector3.UP*1.6
	_position_social_caption(caption,anchor,10.0)
	var tween := create_tween()
	tween.tween_method(func(progress: float):
		caption.modulate.a = 1.0-smoothstep(.58,1.0,progress)
		_position_social_caption(caption,anchor,10.0+46.0*progress),0.0,1.0,2.35)
	tween.tween_callback(caption.queue_free)

func _position_social_caption(caption: PanelContainer, at: Vector3, rise: float) -> void:
	if view == View.DRESS or camera.is_position_behind(at):
		caption.hide()
		return
	var screen := camera.unproject_position(at)
	caption.visible = get_viewport().get_visible_rect().has_point(screen)
	caption.position = screen-Vector2(caption.size.x*.5,caption.size.y+rise)

func interaction_label() -> String:
	return interaction_target().get("label","")

func interaction_target() -> Dictionary:
	if view != View.PLAY or selected == null or hud.grocery_panel.visible or hud.fridge_panel.visible or hud.chat_panel.visible:
		return {}
	var routine = home.routines[selected]
	if routine.nearby_chat:
		return {}
	if routine.chat_bench != null and selected.sitting:
		return {"label":"Stand up","action":"Stand"}
	if not routine.queue.is_empty() and routine.queue[0] == home.Routine.TAKEAWAY:
		return {"label":"Stop eating" if routine.timer > 0 else "Cancel meal","action":"Cancel"}
	if not routine.queue.is_empty() and routine.queue[0] == home.Routine.BOBA_WALK:
		return {"label":"Finish boba","action":"Cancel"}
	if not routine.queue.is_empty() and routine.queue[0] in [home.Routine.LAUNDRY,home.Routine.PUT_AWAY]:
		return {"label":"Cancel laundry","action":"Cancel"}
	if routine.timer > 0:
		if not routine.visit_id.is_empty():
			return {"label":"Leave activity","action":"Cancel"}
		var label: String = {"Sleep":"Wake up","Eat":"Stop eating","Exercise":"Stop workout","Water plant":"Stop watering"}.get(routine.queue[0],"")
		if routine.kitchen != null:
			label = "Stop cooking"
		if routine.queue[0] == "Wash" and not routine.slot.is_empty():
			label = "Stop bathing"
		if not label.is_empty():
			return {"label":label,"action":"Cancel"}
		return {"label":"Talk","action":"Chat"} if _nearby_chat_guest() != null else {}
	if not routine.using_fridge.is_empty():
		return {"label":"Cancel meal","action":"Cancel"}
	if selected.sitting:
		return {"label":"Stand up","action":"Stand"}

	if christmas_parcel.visible and selected.position.distance_to(christmas_parcel.position) <= 1.05:
		return {"label":"Open Christmas parcel","action":"Christmas parcel"}
	var stand := nearby_stand()
	var access := editor.cell_at(selected.position)
	if _lift_destination(1) != null:
		return {"label":"Lift up","action":"Lift","direction":1}
	if _lift_destination(-1) != null:
		return {"label":"Lift down","action":"Lift","direction":-1}
	var venue: String = home.graph.structure_id(access)
	if not home.can_visit(venue,selected):
		venue = ""
	var target := {}
	var best := INF
	for step: Vector2i in editor.STEPS:
		var face := access + step
		var edge := editor.edge_key(access,face)
		var piece: Array = editor.pieces.get(edge,[""])
		var option := {}
		if piece[0] in editor.GATES:
			var label := "Keep gate open" if home.farm_gate_passages.has(edge) else "Open gate"
			if editor.gate_is_open(piece):
				label = "Close gate" if home.gate_can_close(edge) else "Clear the gate to close it"
			option = {"label":label,"action":"Gate","key":edge}
		elif home.graph.edge(access,face).is_empty() and editor.occupied_cells.has(face):
			var key: Vector4i = editor.occupied_cells[face]
			var attachment := key+editor.COUNTERTOP_OFFSET
			if editor.pieces.get(attachment,[""])[0] in Facilities.KITCHEN_APPLIANCES:
				key = attachment
			option = fixture_interaction(key,access,face,venue,stand)
		if option.is_empty():
			continue
		var offset := editor.center(face)-selected.position
		var forward := selected.visual.basis.z
		var distance := offset.length() - .18 * offset.normalized().dot(forward)
		if distance < best:
			best = distance
			target = option
	if target.is_empty() and _nearby_chat_guest() != null:
		return {"label":"Talk","action":"Chat"}
	return target

func _toggle_gate(key: Vector4i) -> void:
	if not editor.gate_is_open(editor.pieces[key]) or home.gate_can_close(key):
		editor.toggle_gate(key)

func fixture_interaction(key: Vector4i, access: Vector2i, face: Vector2i, venue: String, stand: String) -> Dictionary:
	var item: Array = editor.pieces[key]
	var kind := Facilities.fixture_kind(item[0])
	var routine = home.routines[selected]
	var lighting_room := _room_for_light(key)
	if not lighting_room.is_empty():
		var on: bool = editor.nodes[key].get_node("LampGlow").visible
		return {"label":"Turn room lights off" if on else "Turn room lights on","action":"Room lights","room":lighting_room}
	if kind == Christmas.TREE and routine.can_chat_in_place() and routine.can_start_direct_action():
		var spot := {"key":key,"at":access,"face":face}
		if spot in home.visit_options(Facilities.TREE_POSE,selected):
			return {"label":Facilities.TREE_POSE,"action":"Christmas pose","slot":spot}
	var node: Node3D = editor.nodes[key]
	if routine.available_to_chat():
		if kind in ["Bench","Picnic table"] and home.leisure.count(selected,"pastries") > 0:
			for spot: Dictionary in home.visit_options(Facilities.PASTRIES,selected):
				if spot.key == key and spot.at == access and spot.face == face:
					return {"label":"Eat pastries here","action":"Leisure","id":Facilities.PASTRIES,"slot":spot}
		if home.facility_type(venue) in Facilities.LEISURE_VENUES:
			var type: String = home.facility_type(venue)
			var fixtures: Array = [Facilities.TYPES[type].fixtures[1]]
			if type == Facilities.LIBRARY:
				fixtures.append_array(["Bookshelf","Story rug"])
			elif type == Facilities.ARCADE:
				fixtures.append_array(["Claw machine","Prize counter"])
			elif type == Facilities.PLAYGROUND:
				fixtures = Facilities.PLAY_EQUIPMENT
			if kind in fixtures:
				for spot: Dictionary in home.visit_options(venue,selected,false,kind):
					if spot.key == key and spot.at == access and spot.face == face:
						return {"label":home.leisure.action(type,spot,selected),"action":"Leisure","id":venue,"slot":spot}
	if not venue.is_empty():
		var type: String = home.facility_type(venue)
		if type in Facilities.LEISURE_VENUES or type == Facilities.FARM:
			return {}
		if home.past_last_call(venue,selected):
			return {}
		var room = home.graph.structure_rooms[venue]
		var fixture: String = Facilities.TYPES[type].fixtures[0 if type == "Doctor" else 1]
		var venue_seat: bool = room.guest_seats.any(func(slot): return slot.key == key and slot.at == access)
		if type == "Café" and kind == "Chair":
			venue_seat = room.service_slots.get(fixture,[]).any(func(slot): return slot.get("chair") == key and slot.at == access)
		if venue_seat or ((kind == fixture or kind in ["Clothes rack","Coffee counter","Weights rack"]) and room.service_slots.get(kind,[]).any(
			func(slot): return slot.key == key and slot.at == access)):
			return {"label":Facilities.TYPES[type].activity,"action":"Facility","id":venue}
	if not stand.is_empty() and home.stands[stand].key == key:
		var label: String = {"Fast food cart":"Order food",Facilities.BOBA_CART:"Buy boba"}.get(kind,"Buy groceries")
		return {"label":label,"action":"Stand visit","id":stand}
	var slot := {"key":key,"at":access,"face":face,"id":item[2] if item.size() > 2 else ""}
	match kind:
		Facilities.WASHER:
			var residence = routine.residence_room()
			if routine.can_start_direct_action() and routine.can_do_laundry() and slot in residence.service_slots.get(Facilities.WASHER,[]):
				return {"label":"Do laundry","action":home.Routine.LAUNDRY}
		var appliance when appliance in Facilities.KITCHEN_APPLIANCES:
			if (routine.can_start_direct_action() and node.to_local(selected.position).z > .29 and routine.appliance_free(key)):
				return {"label":Facilities.KITCHEN_USE[appliance],"action":home.Routine.COOK,"slot":slot}
		Facilities.COUCH:
			if node.to_local(selected.position).z <= .29:
				return {}
			var movie := Facilities.MOVIE_NIGHT
			var friend_available: bool = home.time_of_day() != home.TimeOfDay.OVERNIGHT and routine.available_to_chat() and home.routines.values().any(
				func(other): return other.can_chat_with(routine) and home.are_friends(selected,other.resident) and home.game_time >= other.next_outing.get(movie,0.0))
			for option: Dictionary in home.graph.movie_seats:
				if option.key == key and option.at == access and friend_available and not home.service_slot_taken(selected,option,movie):
					return {"label":"Invite a friend for movie night","action":movie,"slot":option}
			var index := int(face != Vector2i(key.y,key.z))
			slot["seat"] = face
			if home.bench_seat_free(node,index) and not home.service_slot_taken(selected,slot,movie):
				return {"label":"Sit on couch","action":"Sit","node":node,"seat":home.bench_seat(node,index)+Vector3.UP*.075,"angle":node.rotation.y}
		"Water","Pond":
			for spot: Dictionary in home.graph.fishing_spots:
				if home.services_open() and routine.available_to_chat() and spot.key == key and spot.at == access and spot.face == face and not home.service_slot_taken(selected,spot,Facilities.FISHING):
					return {"label":"Fish from the shore","action":"Fish","slot":spot}
		"Bed":
			if routine.can_start_direct_action() and routine.can_sleep_in(slot):
				return {"label":"Sleep in bed","action":"Sleep","slot":slot}
		Facilities.BATHTUB:
			if routine.can_start_direct_action() and slot in routine.home_bathtub_slots() and routine.bathtub_free(key):
				return {"label":"Take a bath","action":"Wash","slot":slot}
		"Fridge":
			if routine.can_start_direct_action() and routine.can_eat_from(slot,true) and not home.fridge_users.has(slot.id):
				return {"label":"Eat from fridge","action":"Eat","slot":slot}
			var room = home.graph.fixture_rooms.get(key)
			if room != null and room.register_id >= 0:
				return {"label":"Browse groceries","action":"Grocery","key":key}
			return {"label":"Check fridge","action":"Fridge","key":key}
		"Trolley return":
			if (home.services_open() or routine.has_trolley()) and routine.checkout_plot < 0 and not routine.groceries:
				return {"label":"Return trolley" if routine.has_trolley() else "Take a trolley","action":"Trolley","key":key}
		"Grocery shelf","Register":
			var room = home.graph.fixture_rooms.get(key)
			if room != null and room.register_id >= 0:
				return {"label":"Browse groceries" if kind == "Grocery shelf" else "Shop at register","action":"Grocery","key":key}
		"Exercise mat":
			if routine.can_start_direct_action():
				return {"label":"Work out","action":"Exercise","slot":slot}
		"Plant":
			if routine.can_start_direct_action():
				return {"label":"Water plant","action":"Water plant","slot":slot}
		"Mirror","Fitting mirror":
			if node.to_local(selected.position).z > .29:
				return {"label":"Check your outfit","action":"Dress"}
		_:
			if kind == "Bench" or kind in CHAIRS:
				if kind == Facilities.MAKEUP_CHAIR and home.facility_type(home.graph.structure_id(face)) == Facilities.MAKEUP:
					return {}
				var local := node.to_local(selected.position)
				var table: Vector4i = home.graph.table_at_chair(face,item[1]) if kind == "Chair" else editor.NONE
				if local.z < .29:
					var front_cell: Vector2i = face+editor.STEPS[posmod(2-item[1],4)]
					var belt_key := Vector4i(0,front_cell.x,front_cell.y,1)
					if table == editor.NONE and (kind != "Chair" or editor.pieces.get(belt_key,[""])[0] not in Facilities.TRACK
						or not home.graph.edge(face,front_cell).is_empty()):
						return {}
				var indices := ([0,1] if local.x < .4 else [1,0]) if kind == "Bench" else [0]
				for index: int in indices:
					var seat := home.bench_seat(node,index) if kind == "Bench" else node.to_global(Vector3(0,.30,.04))
					if table != editor.NONE:
						seat = node.position+Vector3.UP*.30
					var free := home.bench_seat_free(node,index) if kind == "Bench" else not residents.any(func(member): return member.sitting and member.position.distance_to(seat) < .3)
					if kind == "Chair":
						slot["seat"] = face
						free = free and not home.service_slot_taken(selected,slot,Facilities.HOME_MEAL)
					elif kind == "Waiting chair":
						free = free and not home.service_slot_taken(selected,slot,"Doctor")
					if free:
						var label: String = "Sit on bench" if kind == "Bench" else "Sit in "+str(item[0]).to_lower()
						var angle := node.rotation.y
						if table != editor.NONE:
							label = "Sit at "+str(editor.pieces[table][0]).to_lower()
							var toward := editor.center(Vector2i(table.y,table.z))-node.position
							angle = atan2(toward.x,toward.z)
						return {"label":label,"action":"Sit","node":node,"seat":seat,"angle":angle}
			elif kind in TABLES:
				var facing := editor.center(face)-selected.position
				var seat := selected.position + Vector3.UP * .12
				if not residents.any(func(member): return member.sitting and member.position.distance_to(seat) < .3):
					return {"label":"Sit at "+str(item[0]).to_lower(),"action":"Sit",
						"node":node,"seat":seat,"angle":atan2(facing.x,facing.z)}
	return {}

func _lift_destination(direction: int):
	if view != View.PLAY or selected == null:
		return null
	var cell := editor.cell_at(selected.position)
	var landing := cell+editor.STORY_OFFSET*direction
	return editor.center(landing) if landing in home.graph.lift_links.get(cell,[]) else null

func _use_lift(direction: int) -> void:
	var destination = _lift_destination(direction)
	if destination == null:
		return
	var routine = home.routines[selected]
	routine.waypoints.clear()
	selected.position = destination
	selected.velocity = Vector3.ZERO
	_update_camera()

func interact() -> void:
	var target := interaction_target()
	if target.is_empty():
		return
	var routine = home.routines[selected]
	match target.action:
		"Gate":
			_toggle_gate(target.key)
		"Room lights":
			editor.toggle_room_lights(target.room)
		"Lift":
			_use_lift(target.direction)
		"Christmas parcel":
			_claim_christmas()
		"Christmas pose":
			if not home.start_friendly_visit(routine,Facilities.TREE_POSE,target.slot):
				routine.start_outing(Facilities.TREE_POSE,target.slot)
		"Eat","Sleep","Wash","Exercise","Water plant",home.Routine.COOK:
			routine.use_nearby(target.action,target.slot)
		home.Routine.LAUNDRY:
			routine.request(target.action)
		Facilities.MOVIE_NIGHT:
			if not home.start_friendly_visit(routine,Facilities.MOVIE_NIGHT,target.slot):
				routine.message = "No friends are free to join movie night."
		"Cancel":
			routine.cancel(routine.queue[0])
		"Stand":
			routine.stand_up()
		"Sit":
			routine.take_seat(target.node,target.seat,target.angle,target.label)
		"Trolley":
			if not routine.has_trolley():
				var room = home.graph.fixture_rooms.get(target.key)
				if room != null and room.register_id >= 0:
					home.record_visitor(home.grocery_venue_id(room),selected)
			routine.toggle_trolley()
		"Grocery":
			if _open_grocery(target.key):
				var room = home.store(grocery_plot)
				if room != null and home.grocery_ready(room):
					home.record_visitor(home.grocery_venue_id(room),selected)
		"Fridge":
			_open_fridge(target.key)
		"Dress":
			set_view(View.DRESS)
		"Chat":
			_open_chat()
		"Fish":
			if routine.available_to_chat():
				routine.start_outing(Facilities.FISHING,target.slot)
		"Stand visit":
			routine.request(home.Routine.VISIT+target.id)
		"Facility":
			routine.visit_facility(target.id)
		"Leisure":
			routine.use_leisure_fixture(target.id,target.slot)

func _nearby_chat_guest() -> Resident:
	var nearest := INF
	var guest: Resident
	if selected == null or not home.routines[selected].can_chat_in_place():
		return null
	for resident in residents:
		if not home.routines[resident].can_chat_in_place() or not home.chat_adjacent(selected,resident):
			continue
		var distance := resident.position.distance_to(selected.position)
		if distance >= nearest:
			continue
		nearest = distance
		guest = resident
	return guest

func _available_chat_guests() -> Array[Resident]:
	var routine = home.routines[selected]
	var guests: Array[Resident] = []
	if not routine.can_chat_in_place():
		return guests
	for resident in residents:
		var other = home.routines[resident]
		var gap := (editor.cell_at(selected.position)-editor.cell_at(resident.position)).abs()
		if home.chat_adjacent(selected,resident) and other.can_chat_in_place():
			guests.append(resident)
		elif view != View.PLAY and gap.x+gap.y != 1 and routine.available_to_chat() and other.can_chat_with(routine):
			guests.append(resident)
	return guests

func _open_chat() -> void:
	if selected == null or building or carried != null:
		return
	var routine = home.routines[selected]
	var nearby := _nearby_chat_guest()
	_close_furniture()
	hud.show_residents(false)
	_clear_pointers()
	chat_target = routine.chat_partner if not routine.chat_tone.is_empty() else nearby
	chat_page = 0
	if routine.chat_tone.is_empty():
		routine.chat_response = ""
		hud.chat_line.text = ""
	else:
		hud.chat_line.text = "%s “%s”" % [selected.resident_name,routine.chat_exchange()[0]]
	hud.chat_panel.show()
	_update_chat()

func _pick_chat_target(slot: int) -> void:
	var index := chat_page*HUD.PAGE_SIZE+slot
	if index >= chat_guest_list.size() or chat_guest_list[index] not in _available_chat_guests():
		_update_chat()
		return
	chat_target = chat_guest_list[index]
	home.routines[selected].chat_response = ""
	hud.chat_line.text = ""
	_update_chat()

func _say_something(tone: String) -> void:
	if not hud.chat_panel.visible or chat_target == null or not home.CHAT_LINES.has(tone):
		return
	var routine = home.routines[selected]
	if chat_target in _available_chat_guests():
		var other = home.routines[chat_target]
		var started: bool = (home.start_nearby_chat(routine,other,tone) if home.chat_adjacent(selected,chat_target)
			else home.start_chat(routine,other,tone))
		if started:
			hud.chat_line.text = "%s “%s”" % [selected.resident_name,routine.chat_exchange()[0]]
		else:
			routine.chat_response = "Can’t reach a place to meet %s." % chat_target.resident_name
	_update_chat()

func _heart_text(count: int) -> String:
	return "♥".repeat(count)+"♡".repeat(home.MAX_HEARTS-count)

func _update_chat() -> void:
	var routine = home.routines[selected]
	var pending: bool = not routine.chat_tone.is_empty()
	chat_guest_list = _available_chat_guests()
	if pending:
		chat_target = routine.chat_partner
	elif chat_target not in chat_guest_list and hud.chat_line.text.is_empty():
		chat_target = chat_guest_list[0] if not chat_guest_list.is_empty() else null
	chat_page = clampi(chat_page,0,maxi(0,chat_guest_list.size()-1)/HUD.PAGE_SIZE)
	var picker := hud.chat_picker
	picker.visible = not pending and (chat_guest_list.size() > 1 or (not chat_guest_list.is_empty() and chat_target not in chat_guest_list))
	picker.previous.visible = chat_guest_list.size() > HUD.PAGE_SIZE
	picker.next.visible = picker.previous.visible
	picker.previous.disabled = pending or chat_page == 0
	picker.next.disabled = pending or (chat_page+1)*HUD.PAGE_SIZE >= chat_guest_list.size()
	for slot in picker.rows.size():
		var row := picker.rows[slot]
		var index := chat_page*HUD.PAGE_SIZE+slot
		row.visible = index < chat_guest_list.size()
		if row.visible:
			var resident := chat_guest_list[index]
			row.text = resident.resident_name + "  " + _heart_text(home.friendship_hearts(selected,resident))
			row.disabled = pending
			row.set_pressed_no_signal(resident == chat_target)
	if pending or chat_target in chat_guest_list:
		hud.chat_title.text = "%s %s  %s" % ["Talking to" if pending else "What will you say to",
			chat_target.resident_name,_heart_text(home.friendship_hearts(selected,chat_target))]
	elif routine.chat_partner != null:
		hud.chat_title.text = "%s is already talking." % selected.resident_name
	else:
		hud.chat_title.text = "Move next to a capybara to talk."
	for button: Button in hud.chat_choices.values():
		button.visible = not pending and chat_target in chat_guest_list
	hud.chat_line.visible = not hud.chat_line.text.is_empty()
	hud.chat_reply.text = ("Waiting for a reply…" if routine.nearby_chat else routine.message) if pending else routine.chat_response
	hud.chat_reply.visible = not hud.chat_reply.text.is_empty()

func nearby_stand() -> String:
	for id: String in home.stands:
		if home.workplace_ready(id) and selected not in home.workplace_staff(id) and selected.position.distance_to(home.stands[id].front) < .65:
			return id
	return ""

func _home_action(action: String) -> void:
	if selected == null:
		return
	if action in ["Find home","Find business"]:
		_locate_assignment(action)
	elif action == "Do makeup":
		var id := _resident_salon(selected)
		if not id.is_empty():
			_open_salon(id,selected)
	elif action == "Pick up":
		_begin_pickup()
	elif action == "Cancel pickup":
		_end_pickup()
	elif action == "Move in":
		_open_resident_beds()
	elif action == "Invite a friend to eat":
		var routine = home.routines[selected]
		var id := home.home_meal_id(selected)
		if not home.start_friendly_visit(routine,id):
			routine.message = "You need an available friend, two portions, and two free chairs or a two-seat couch at home."
	elif action == "Work":
		home.toggle_work(selected)
	else:
		home.routines[selected].request(action)
	_update_home_card()

func _business_location() -> Dictionary:
	var id: String = home.facility_jobs.get(selected.resident_id,"")
	var type := home.facility_type(id)
	if not type.is_empty():
		return {"cell":editor.structures[id].cell,"label":type}
	for stand: String in home.stand_workers:
		if home.stands.has(stand) and selected.resident_id in home.stand_workers[stand]:
			var key: Vector4i = home.stands[stand].key
			return {"cell":Vector2i(key.y,key.z),"label":home.stands[stand].name}
	if selected not in home.workers:
		return {}
	var closest := INF
	var location := {}
	for room in home.graph.rooms:
		if not home.is_workplace(room):
			continue
		for fridge: Dictionary in room.fridges.values():
			var distance := selected.position.distance_squared_to(editor.center(fridge.at))
			if distance < closest:
				closest = distance
				location = {"cell":fridge.at,"label":"Shop"}
	return location

func _locate_assignment(action: String) -> void:
	var location := _business_location() if action == "Find business" else {}
	if action == "Find home":
		var bed_id: String = home.routines[selected].bed_id
		var room = home.bed_plot(bed_id)
		if room != null:
			var bed: Vector4i = room.bed_locations[bed_id]
			location = {"cell":Vector2i(bed.y,bed.z),"label":"%s’s home" % selected.resident_name}
	if location.is_empty():
		return
	set_view(View.TOWN)
	located_site = location
	town_focus = editor.center(location.cell)
	zoom = minf(zoom,13.0)
	_update_camera()

func _begin_pickup() -> void:
	if building or carried != null:
		return
	set_view(View.TOWN)
	carried = selected
	if home.routines[carried].nearby_chat:
		home.routines[carried].resolve_chat(false)
	var routine = home.routines[carried]
	if routine.outing_partner != null:
		routine.finish(false)
	home.routines[carried].being_carried = true
	carry_visual_height = carried.visual.position.y
	carried.visual.position.y += .65
	hud.card.hide()
	hud.carry_status.text = "Choose a clear spot to drop %s." % carried.resident_name
	hud.carry_panel.show()

func _end_pickup() -> void:
	if carried == null:
		return
	home.routines[carried].being_carried = false
	carried.visual.position.y = carry_visual_height
	carried = null
	hud.carry_panel.hide()
	hud.show_resident(selected,view)

func _drop_at(at: Vector2) -> void:
	var ground = Plane(Vector3.UP,.06).intersects_ray(camera.project_ray_origin(at),camera.project_ray_normal(at))
	if ground == null:
		return
	var cell := editor.cell_at(ground)
	var spot := editor.center(cell)
	if (not editor.WORLD.has_point(cell) or not home.graph.nav.has_point(home.graph.id_at(cell))
			or residents.any(func(member): return member != carried and member.position.distance_squared_to(spot) < .64*.64)):
		hud.carry_status.text = "Choose a clear, walkable tile for %s." % carried.resident_name
		return
	var routine = home.routines[carried]
	_end_pickup()
	routine.relocate(spot)
	home.save_in = 0.0

func _update_resident_summaries() -> void:
	var issue_count := 0
	for index in residents.size():
		var routine = home.routines[residents[index]]
		var issue: String = routine.issue()
		if not issue.is_empty():
			issue_count += 1
		if hud.residents_window.visible:
			hud.show_summary(index,routine.happiness(),routine.need_rates()["Happiness"],issue)
	hud.show_issue_count(issue_count)

func _update_home_card() -> void:
	var routine = home.routines[selected]
	if hud.activity_page.visible:
		hud.show_activity_history(routine.activity_history,routine.activity_revision,home.game_time,home.HOUR,home.DAY)
		return
	hud.outfit.text = selected.outfit_name + (" · Rosy blush" if selected.has_blush and selected.makeup_image == null else "")
	hud.leisure_items.text = home.leisure.details(selected)
	hud.leisure_items.visible = not hud.leisure_items.text.is_empty()
	hud.home_buttons["Do makeup"].visible = not _resident_salon(selected).is_empty()
	hud.chat_button.disabled = routine.chat_tone.is_empty() and _available_chat_guests().is_empty()
	hud.chat_button.tooltip_text = "Move next to a capybara to talk." if hud.chat_button.disabled else ""
	var friend_hearts := {}
	for resident in residents:
		if resident != selected:
			var hearts := home.friendship_hearts(selected,resident)
			if hearts > 0:
				friend_hearts[resident] = hearts
	var friends := friend_hearts.keys()
	friends.sort_custom(func(first: Resident, second: Resident) -> bool:
		if friend_hearts[first] != friend_hearts[second]:
			return friend_hearts[first] > friend_hearts[second]
		return first.resident_name.naturalnocasecmp_to(second.resident_name) < 0)
	var friend_captions: Array[String] = []
	for friend: Resident in friends:
		friend_captions.append(friend.resident_name + " " + _heart_text(friend_hearts[friend]))
	hud.show_friends(friends,friend_captions)
	var residence = home.bed_plot(routine.bed_id)
	var has_bed: bool = residence != null
	var find_home := hud.location_buttons["Find home"]
	find_home.disabled = not has_bed
	find_home.tooltip_text = "Center the camera on the assigned home" if has_bed else "No assigned home"
	var find_business := hud.location_buttons["Find business"]
	find_business.disabled = _business_location().is_empty()
	find_business.tooltip_text = "Center the camera on the assigned workplace" if not find_business.disabled else "No assigned workplace"
	var move := hud.home_buttons["Move in"] as Button
	move.visible = not home.has_reachable_bed(selected)
	move.disabled = home.save_error or (move.visible and home.free_beds().is_empty())
	for action in ["Eat","Sleep"]:
		hud.home_buttons[action].disabled = action in routine.queue
	var laundry: Button = hud.home_buttons[home.Routine.LAUNDRY]
	laundry.visible = routine.can_do_laundry() or home.Routine.LAUNDRY in routine.queue
	laundry.disabled = home.Routine.LAUNDRY in routine.queue
	var invite: Button = hud.home_buttons["Invite a friend to eat"]
	invite.visible = has_bed
	invite.disabled = not routine.available_to_chat()
	var works := selected in home.workers
	var needs_bed := not works and not home.has_reachable_bed(selected)
	hud.work_button.visible = works or (not selected.is_child and home.has_workplace())
	hud.work_button.disabled = home.save_error or needs_bed
	hud.work_button.text = "Remove shop assignment" if works else "Assign to shop"
	hud.work_status.visible = hud.work_button.visible
	if hud.work_status.visible:
		hud.work_status.text = routine.bed_issue() if needs_bed else _workplace_summary(selected,"")
	var issue: String = routine.issue()
	if home.save_error:
		issue += ("\n" if not issue.is_empty() else "") + "Could not save town progress."
	hud.show_needs(routine.needs,routine.happiness(),routine.need_rates(),issue)
	hud.home_status.visible = has_bed or (move.visible and move.disabled and not home.save_error)
	hud.home_status.text = "Build a reachable home with a free bed."
	if has_bed:
		var bed: Vector4i = residence.bed_locations[routine.bed_id]
		hud.home_status.text = "Home · Bed at %d, %d" % [bed.y,bed.z]
	var tasks: Array[String] = []
	for action: String in routine.queue:
		if action.begins_with(home.Routine.LEAVE_MAKEUP):
			tasks.append("Show off rosy cheeks")
		elif action.begins_with(home.Routine.FACILITY):
			var type := home.facility_type(action.trim_prefix(home.Routine.FACILITY))
			tasks.append("Share a home meal" if type == Facilities.HOME_MEAL else "Visit " + type.to_lower())
		elif action.begins_with(home.Routine.REFILL):
			tasks.append("Refill fridge")
		elif action.begins_with(home.Routine.VISIT):
			tasks.append("Visit stand")
		elif action.begins_with(home.Routine.SHOPPING):
			tasks.append("Buy " + action.trim_prefix(home.Routine.SHOPPING).to_lower())
		else:
			tasks.append(action)
	var activity: String = routine.message
	if not tasks.is_empty():
		activity += "\nTo-do list · " + " → ".join(tasks)
	hud.queue_status.text = activity
	var activity_resident: Resident = routine.chat_partner
	if activity_resident == null and not routine.service_call.is_empty() and routine.message.begins_with("Waiting for "):
		activity_resident = home.called_worker(routine.service_call)
	hud.show_resident_reference(hud.activity_resident_reference,activity_resident)

func _open_grocery(key: Vector4i) -> bool:
	if not _can_edit_piece(key):
		return false
	var item := Facilities.fixture_kind(editor.pieces.get(key,[""])[0])
	var location = home.graph.fixture_rooms.get(key)
	if item not in ["Grocery shelf","Register","Trolley return","Fridge"] or location == null or location.register_id < 0:
		return false
	if not location.structures.is_empty() and home.facility_type(location.structures[0]) != Facilities.GROCERY:
		return false
	grocery_plot = editor.pieces[key][2] if item == "Register" else location.register_id
	grocery_buyer = maxi(0,residents.find(selected))
	editor.cancel()
	editor.highlight(key)
	hud.grocery_panel.show()
	_update_grocery()
	return true

func _update_grocery() -> void:
	var buyer := residents[grocery_buyer]
	var routine = home.routines[buyer]
	var location = home.store(grocery_plot)
	if location == null:
		_close_furniture()
		return
	var issue: String = location.grocery_problem
	if not home.services_open():
		issue = "Closed · Opens at 08:00"
	if location.structures.size() == 1:
		var id: String = location.structures[0]
		if issue.is_empty() and buyer in home.workplace_staff(id):
			issue = "Choose another resident to shop."
		if issue.is_empty() and not home.grocery_ready(location):
			issue = _workplace_status(id,home.workplace_staff(id),home.facility_ready(id))
	var bag: Dictionary = home.purchases.get(buyer.resident_id,{})
	hud.grocery_manage.visible = not location.structures.is_empty()
	hud.grocery_buyer.text = "Shop as " + buyer.resident_name + "  ›"
	for product: String in home.PRODUCTS:
		var button: Button = hud.grocery_choices[product]
		var quantity := home.product_stock(grocery_plot,product)
		button.text = "%s\n%d left" % [product,quantity]
		button.disabled = quantity == 0 or not issue.is_empty() or not routine.can_start_shopping() or home.save_error
		button.tooltip_text = "%d purchased by %s" % [bag.get(product,0),buyer.resident_name]
	var count := 0
	for quantity: int in bag.values():
		count += quantity
	var stocker := home.grocery_stocking_worker(grocery_plot)
	var status: String = routine.message if stocker == null else home.routines[stocker].message
	hud.show_resident_reference(hud.grocery_stocker_reference,stocker if issue.is_empty() else null)
	hud.grocery_status.text = issue if not issue.is_empty() else ("%s · %d purchased" % [status,count])
	hud.grocery_status.text += _visitor_stats(home.grocery_venue_id(location))

func _grocery_action(action: String) -> void:
	match action:
		"Close":
			_close_furniture()
			return
		"Buyer":
			grocery_buyer = (grocery_buyer+1)%residents.size()
		"Manage":
			var room = home.store(grocery_plot)
			if room != null and room.structures.size() == 1:
				_open_facility(room.structures[0])
			return
		"Restock":
			home.restock_grocery(grocery_plot)
		_:
			if action in home.PRODUCTS and not hud.grocery_choices[action].disabled:
				home.routines[residents[grocery_buyer]].buy(grocery_plot,action)
	_update_grocery()

func _open_stand(key: Vector4i) -> bool:
	if not _can_edit_piece(key):
		return false
	var item: Array = editor.pieces.get(key,[""])
	if item[0] not in editor.STANDS:
		return false
	_close_furniture()
	stand_id = item[2]
	stand_guest = selected if selected != null else residents[0]
	_reset_workplace_page(home.stand_worker(stand_id))
	editor.cancel()
	editor.highlight(key)
	hud.stand_staff.menu.visible = home.workplace_staff(stand_id).is_empty()
	hud.stand_staff.worker_index = 0
	hud.stand_delete.text = "Delete venue (Undo available)"
	hud.stand_delete.disabled = not editor.save_ok
	hud.stand_panel.show()
	_update_stand()
	return true

func _update_stand() -> void:
	if not home.stands.has(stand_id):
		_close_furniture()
		return
	var stand: Dictionary = home.stands[stand_id]
	var staff := home.workplace_staff(stand_id)
	var ready: bool = stand.front != null and stand.back != null
	hud.stand_title.text = stand.name
	hud.stand_status.text = _workplace_status(stand_id,staff,ready)
	hud.stand_status.text += _visitor_stats(stand_id)
	if not ready:
		hud.stand_status.text += "\nLeave clear squares in front and behind"
	hud.stand_status.add_theme_color_override("font_color",_workplace_color(home.workplace_ready(stand_id)))
	hud.show_workplace_staff(hud.stand_staff,staff,home.MAX_STAFF,hud.stand_action.emit)
	var worker_index := hud.stand_staff.worker_index
	if hud.stand_staff.menu.visible:
		_show_staff_target(hud.stand_picker,hud.stand_remove,staff,worker_index)
		_show_workplace_residents(hud.stand_picker,stand_id,staff,"Operator")
	hud.stand_remove.visible = worker_index >= 0
	hud.stand_remove.disabled = home.save_error
	var guest := customer_for(staff)
	hud.stand_visit.text = ("Buy boba as " if stand.name == Facilities.BOBA_CART else "Visit as ") + guest.resident_name
	hud.stand_visit.disabled = not home.workplace_ready(stand_id) or guest in staff or (home.Routine.VISIT+stand_id) in home.routines[guest].queue

func _refresh_workplace_signs() -> void:
	for entry: Dictionary in workplace_signs.values():
		for mesh: MeshInstance3D in entry.meshes:
			if is_instance_valid(mesh):
				mesh.material_override = entry.meshes[mesh]
		entry.sign.hide()
		entry.sign.queue_free()
	workplace_signs.clear()
	for id: String in editor.structures:
		var anchor: Vector2i = editor.structures[id].cell
		var cells: Array = home.graph.structure_cells(id,anchor)
		if cells.is_empty():
			cells = [anchor]
		var center := Vector3.ZERO
		for cell: Vector2i in cells:
			center += editor.center(cell)
		var pieces: Array[Node3D] = []
		if home.facility_type(id) != Facilities.HOME:
			for key: Vector4i in editor.nodes:
				var cell := Vector2i(key.y,key.z)
				if cell in cells or (editor.is_wall_layer(key) and cell-(Vector2i.RIGHT if key.w % 2 == 0 else Vector2i.DOWN) in cells):
					pieces.append(editor.nodes[key])
		_add_workplace_sign(id,center/cells.size()+Vector3.UP*1.12,pieces)
	for id: String in home.stands:
		var key: Vector4i = home.stands[id].key
		var piece: Node3D = editor.nodes[key]
		_add_workplace_sign(id,piece.position+Vector3.UP*.92,[piece])
	_update_workplace_signs()

func _add_workplace_sign(id: String, center: Vector3, pieces: Array[Node3D]) -> void:
	var caption: String = home.stands[id].name if home.stands.has(id) else home.facility_type(id)
	var sign := hud.add_workplace_marker("!",func():
		if home.stands.has(id):
			_open_stand(home.stands[id].key)
		else:
			_open_facility(id))
	sign.tooltip_text = caption + " · Needs attention"
	sign.accessibility_name = sign.tooltip_text
	sign.custom_minimum_size.x = 44
	sign.add_theme_font_size_override("font_size",28)
	sign.add_theme_color_override("font_color",Color("8d3336"))
	sign.reset_size()
	var meshes := {}
	for piece in pieces:
		for mesh: MeshInstance3D in piece.find_children("*","MeshInstance3D",true,false):
			if mesh.material_override is BaseMaterial3D:
				meshes[mesh] = mesh.material_override
	workplace_signs[id] = {"sign":sign,"center":center,"needs_attention":false,"meshes":meshes}

func _position_workplace_markers() -> void:
	var available := view == View.TOWN and (not building or (category == "Pan" and template.is_empty()))
	var viewport := get_viewport().get_visible_rect()
	var placed: Array[Rect2] = []
	for entry: Dictionary in workplace_signs.values():
		var sign: Button = entry.sign
		if not available or not entry.needs_attention or camera.is_position_behind(entry.center):
			sign.hide()
			continue
		var screen := camera.unproject_position(entry.center)
		var bounds := Rect2(screen-sign.size*.5,sign.size)
		if not viewport.has_point(screen):
			sign.hide()
			continue
		bounds.position = bounds.position.clamp(viewport.position,viewport.end-bounds.size)
		var base := bounds.position
		for step in range(placed.size()+1):
			bounds.position.y = base.y - (bounds.size.y+4)*step
			if viewport.encloses(bounds) and not placed.any(func(other): return other.intersects(bounds)):
				break
			bounds.position.y = base.y + (bounds.size.y+4)*step
			if viewport.encloses(bounds) and not placed.any(func(other): return other.intersects(bounds)):
				break
		sign.visible = viewport.encloses(bounds) and not placed.any(func(other): return other.intersects(bounds))
		if sign.visible:
			sign.position = bounds.position
			placed.append(bounds)

func _update_restaurant_ranges() -> void:
	var active: Array[Node3D] = []
	for id: String in home.graph.structure_types:
		if home.facility_type(id) != Facilities.RESTAURANT:
			continue
		var chef := home.serving_worker(id)
		if chef == null or chef == carried:
			continue
		var range_model: Node3D = editor.nodes[home.duty_slot(id).key]
		active.append(range_model)
		if range_model not in cooking_ranges:
			editor.FacilityArt.set_range_cooking(range_model,true)
	for range_model: Node3D in cooking_ranges:
		if is_instance_valid(range_model) and range_model not in active:
			editor.FacilityArt.set_range_cooking(range_model,false)
	cooking_ranges = active

func _update_workplace_signs() -> void:
	var changed := false
	for id: String in workplace_signs:
		var entry: Dictionary = workplace_signs[id]
		var needs_attention := not home.workplace_configured(id)
		if entry.needs_attention == needs_attention:
			continue
		changed = true
		entry.needs_attention = needs_attention
		if not needs_attention:
			for mesh: MeshInstance3D in entry.meshes:
				mesh.material_override = entry.meshes[mesh]
	if not changed:
		return
	for entry: Dictionary in workplace_signs.values():
		if not entry.needs_attention:
			continue
		for mesh: MeshInstance3D in entry.meshes:
			var original: BaseMaterial3D = entry.meshes[mesh]
			if not closed_materials.has(original):
				var muted: BaseMaterial3D = original.duplicate()
				muted.albedo_color = original.albedo_color.darkened(.58)
				closed_materials[original] = muted
			mesh.material_override = closed_materials[original]
	_position_workplace_markers()

func _workplace_status(id: String, staff: Array, ready: bool) -> String:
	if not home.within_service_hours(id):
		return "Closed · Opens at 08:00"
	if staff.is_empty():
		return "No staff assigned"
	if not ready:
		return "Needs clear access and equipment"
	if home.crime.get("id") == id:
		return home.crime_status
	var worker := home.serving_worker(id)
	if worker != null:
		return worker.resident_name + " is serving customers"
	worker = home.called_worker(id)
	if worker != null:
		return "%s has been called over" % worker.resident_name
	return "Ready for visitors · Staff on call"

func _visitor_stats(id: String) -> String:
	return "\nVisitors today · %d" % home.visitors_today(id)

func _workplace_color(ready: bool) -> Color:
	return Color("41604b") if ready else Color("8c4039")

func customer_for(staff: Array) -> Resident:
	if stand_guest not in staff:
		return stand_guest
	for resident in residents:
		if resident not in staff:
			return resident
	return stand_guest

func _stand_action(action: String) -> void:
	if action == "Close":
		_close_furniture()
		return
	if not home.stands.has(stand_id):
		return
	match action:
		"Unassign":
			var worker_index := hud.stand_staff.worker_index
			if worker_index >= 0:
				home.assign_stand(stand_id,null,worker_index)
		"Remove":
			var key: Vector4i = home.stands[stand_id].key
			editor.demolish(key)
			if editor.pieces.has(key):
				hud.stand_delete.text = "Could not save · Retry delete"
			else:
				_close_furniture()
			return
		"Visit":
			if not hud.stand_visit.disabled:
				var guest := customer_for(home.workplace_staff(stand_id))
				home.routines[guest].request(home.Routine.VISIT+stand_id)
	_update_stand()

func _workplace_candidates() -> Array[Resident]:
	if home.facility_type(inspected_facility) == Facilities.SCHOOL:
		return residents
	return residents.filter(func(resident: Resident) -> bool: return not resident.is_child)

func _reset_workplace_page(preferred: Resident) -> void:
	workplace_page = maxi(0,_workplace_candidates().find(preferred))/HUD.PAGE_SIZE

func _pick_workplace_resident(slot: int) -> void:
	var candidates := _workplace_candidates()
	var index := workplace_page*HUD.PAGE_SIZE+slot
	if index >= candidates.size():
		return
	var resident := candidates[index]
	if not inspected_facility.is_empty() and hud.facility_picker.rows[slot].is_visible_in_tree() and not hud.facility_picker.rows[slot].disabled:
		var assign: bool = home.facility_jobs.get(resident.resident_id) != inspected_facility
		home.assign_facility(inspected_facility,resident,assign,hud.facility_staff.worker_index)
		_update_facility()
	elif not stand_id.is_empty() and hud.stand_picker.rows[slot].is_visible_in_tree() and not hud.stand_picker.rows[slot].disabled:
		home.assign_stand(stand_id,resident,hud.stand_staff.worker_index)
		_update_stand()

func _page_workplace_residents(step: int) -> void:
	var last_page := maxi(0,_workplace_candidates().size()-1)/HUD.PAGE_SIZE
	workplace_page = clampi(workplace_page+step,0,last_page)
	if not inspected_facility.is_empty():
		_update_facility()
	elif not stand_id.is_empty():
		_update_stand()

func _show_staff_target(picker: HUD.WorkplacePicker, remove: Button, staff: Array, index: int) -> void:
	picker.caption.text = "Choose a capybara to assign" if index < 0 else "Replace " + staff[index].resident_name
	if index >= 0:
		remove.text = "Remove " + staff[index].resident_name
		remove.tooltip_text = remove.text

func _show_workplace_residents(picker: HUD.WorkplacePicker, id: String, staff: Array, role: String) -> void:
	var candidates := _workplace_candidates()
	if candidates.is_empty():
		picker.caption.text = "No adult capybaras available"
	var multiple_pages := candidates.size() > HUD.PAGE_SIZE
	picker.previous.visible = multiple_pages
	picker.next.visible = multiple_pages
	picker.previous.disabled = workplace_page == 0
	picker.next.disabled = (workplace_page+1)*HUD.PAGE_SIZE >= candidates.size()
	for slot in picker.rows.size():
		var index := workplace_page*HUD.PAGE_SIZE+slot
		var row := picker.rows[slot]
		row.visible = index < candidates.size()
		if not row.visible:
			continue
		var resident := candidates[index]
		var name_line := resident.resident_name + (" · Child" if resident.is_child else "")
		var bed_issue: String = home.routines[resident].bed_issue()
		var enrolled: bool = resident.is_child and home.facility_jobs.get(resident.resident_id) == id
		row.disabled = home.save_error or resident in staff or (not enrolled and not bed_issue.is_empty())
		if enrolled:
			name_line += " · Remove pupil"
		elif not row.disabled:
			name_line += " · " + _assignment_action(resident,id,"Pupil" if resident.is_child else role)
		row.text = name_line + "\n" + _workplace_summary(resident,id)
		if not bed_issue.is_empty():
			row.text += " · " + bed_issue
		row.tooltip_text = row.text

func _workplace_summary(resident: Resident, id: String) -> String:
	var assignments: Array[String] = []
	var workplace: String = home.facility_jobs.get(resident.resident_id,"")
	var type: String = home.facility_type(workplace)
	if not type.is_empty():
		var role: String = "Pupil" if resident.is_child else Facilities.TYPES[type].get("role","")
		if home.restaurant_waiter(workplace) == resident:
			role = "Waiter"
		var cell: Vector2i = editor.structures[workplace].cell
		assignments.append("Assigned here · " + role if workplace == id else "%s · %s · %s" % [type,_tile_label(cell),role])
	for stand: String in home.stand_workers:
		if resident.resident_id in home.stand_workers[stand] and home.stands.has(stand):
			var key: Vector4i = home.stands[stand].key
			assignments.append("Assigned here · Operator" if stand == id else "%s (%d, %d)" % [home.stands[stand].name,key.y,key.z])
	if resident in home.workers:
		assignments.append("Shop duty")
	return "Unassigned" if assignments.is_empty() else " / ".join(assignments)

func _assignment_action(resident: Resident, id: String, role: String) -> String:
	var workplace: String = home.facility_jobs.get(resident.resident_id,"")
	if not workplace.is_empty() and workplace != id and not home.facility_type(workplace).is_empty():
		return "Reassign as " + role.to_lower()
	for stand: String in home.stand_workers:
		if stand != id and resident.resident_id in home.stand_workers[stand] and home.stands.has(stand):
			return "Reassign as " + role.to_lower()
	return "Assign as " + role.to_lower()

func _open_fridge(key: Vector4i) -> bool:
	if not _can_edit_piece(key) or editor.pieces.get(key,[""])[0] not in Facilities.FRIDGES:
		return false
	editor.cancel()
	editor.highlight(key)
	fridge_key = key
	_update_fridge()
	hud.fridge_panel.show()
	return true

func _update_fridge() -> void:
	var piece: Array = editor.pieces.get(fridge_key,[])
	if piece.is_empty() or not _can_edit_piece(fridge_key) or piece[0] not in Facilities.FRIDGES:
		_close_fridge()
		return
	var id: String = piece[2]
	var portions := home.food_stock(id)
	var assigned := home.refill_assignee(id)
	var status := "%d / %d portions" % [portions,home.CAPACITY]
	var unavailable := false
	if assigned == null:
		if home.fridge_slot(id).is_empty():
			var room = home.graph.fridge_rooms.get(id)
			var access_issue: String = home.graph.room_access_issue(room) if room != null else ""
			status += " · " + (access_issue if not access_issue.is_empty() else "Fridge is unreachable")
			unavailable = true
		elif home.refill_members(id).is_empty():
			status += " · No household members or workers assigned"
			unavailable = true
		elif not home.refill_members(id).any(func(member): return not home.grocery_sources(member).is_empty()):
			status += " · No grocer with stock"
			unavailable = true
	hud.fridge_status.text = status
	hud.show_resident_reference(hud.fridge_assignee_reference,assigned,"%s will refill" % assigned.resident_name if assigned != null else "")
	hud.refill_button.visible = assigned == null
	hud.refill_button.disabled = unavailable or portions == home.CAPACITY

func _refill_clicked_fridge() -> void:
	if _can_edit_piece(fridge_key) and editor.pieces.get(fridge_key,[""])[0] in Facilities.FRIDGES:
		home.request_refill(editor.pieces[fridge_key][2])
		_update_fridge()

func _close_fridge() -> void:
	if fridge_key == editor.NONE:
		return
	fridge_key = editor.NONE
	hud.fridge_panel.hide()
	editor.highlight(editor.NONE)

func _close_furniture(keep_edited_facility := false) -> void:
	_close_light()
	hud.chat_panel.hide()
	if not inspected_facility.is_empty() and (not keep_edited_facility or inspected_facility != structure_id):
		inspected_facility = ""
		hud.facility_panel.hide()
	if not stand_id.is_empty():
		stand_id = ""
		hud.stand_panel.hide()
		editor.highlight(editor.NONE)
	if grocery_plot >= 0:
		grocery_plot = -1
		hud.grocery_panel.hide()
		editor.highlight(editor.NONE)
	_close_bed_picker()
	_close_fridge()

func _update_cutaways() -> void:
	var story := build_story if building else (editor.story_at(selected.position.y) if view != View.TOWN and selected != null else -1)
	if view == View.TOWN and not building and not located_site.is_empty():
		story = editor.story_of(located_site.cell)
	editor.show_story(story)
	for resident: Resident in residents:
		resident.visible = story < 0 or editor.story_at(resident.position.y) <= story
	if not building and view != View.FOLLOW:
		if not editor.lowered_walls.is_empty():
			editor.set_wall_cutaways({})
		return

	var point := selected.position if view == View.FOLLOW else town_focus
	if building:
		if editor.has_point and (structure_id.is_empty() or home.graph.structure_id(editor.cell_at(editor.point)) == structure_id):
			point = editor.point
		if editor.structures.has(structure_id) and editor.story_of(editor.structures[structure_id].cell) == build_story and home.graph.structure_id(editor.cell_at(point)) != structure_id:
			point = editor.center(editor.structures[structure_id].cell)

	var room: Array = home.graph.enclosed.get(editor.cell_at(point),[])
	var anchor = null if room.is_empty() else room[0]
	if cutaway_graph != home.graph or cutaway_room != anchor:
		cutaway_graph = home.graph
		cutaway_room = anchor
		cutaway_edges.clear()
		var inside := {}
		for cell: Vector2i in room:
			inside[cell] = true
		for cell: Vector2i in room:
			for step: Vector2i in editor.STEPS:
				var edge := editor.edge_key(cell,cell+step)
				if not inside.has(cell+step) and editor.pieces.has(edge):
					cutaway_edges[edge] = Vector2(step)

	var direction := camera.global_basis.z
	var horizontal := Vector2(direction.x,direction.z).normalized()
	var walls := {}
	for edge: Vector4i in cutaway_edges:
		if horizontal.dot(cutaway_edges[edge]) > .10:
			walls[edge] = true
	var sightline := Vector3(point.x,point.y+.16 if view == View.FOLLOW else build_story*editor.STORY_HEIGHT+.13,point.z)
	editor.covering_walls(sightline,direction,walls)
	if view == View.FOLLOW:
		var shoulder := camera.global_basis.x*.22
		editor.covering_walls(sightline-shoulder,direction,walls)
		editor.covering_walls(sightline+shoulder,direction,walls)
	editor.set_wall_cutaways(walls)

func _update_camera() -> void:
	if view == View.DRESS:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = 3.65
		var height := 0.37 if selected.is_child else 0.46
		var aim := selected.position + Vector3.UP * height
		var offset := Vector3(0, 1.32, 5.0).rotated(Vector3.UP, selected.visual.rotation.y + dress_angle)
		var desired := aim + offset
		var camera_ray := PhysicsRayQueryParameters3D.create(selected.position + Vector3.UP * height, desired, 1)
		var obstacle := get_world_3d().direct_space_state.intersect_ray(camera_ray)
		if not obstacle.is_empty():
			desired = (obstacle.position as Vector3) - offset.normalized() * 0.16
		camera.look_at_from_position(desired, aim)
		return
	if view != View.PLAY:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = zoom if view == View.TOWN else follow_zoom
		var target := town_focus if view == View.TOWN else selected.position + Vector3.UP * 0.45
		var offset := OVERHEAD_OFFSET
		var angle := overhead_angle
		if view == View.TOWN:
			offset = offset.rotated(OVERHEAD_OFFSET.cross(Vector3.UP).normalized(), town_orbit_tilt)
			angle += town_orbit_yaw
		offset = offset.rotated(Vector3.UP, angle)
		if building:
			target += Vector3(offset.x,0,offset.z).normalized() * zoom * .23
		camera.look_at_from_position(target + offset*maxf(1.0,camera.size/20.0), target)
		return
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	var target := selected.position + Vector3.UP * 1.20
	if is_equal_approx(selected.visual.rotation.x,-PI/2):
		target = selected.visual.global_position + Vector3.UP * .58
	var offset := Vector3(0, sin(pitch), cos(pitch)).rotated(Vector3.UP, yaw)
	var desired := target + offset * 4.20
	var ray := PhysicsRayQueryParameters3D.create(target, desired, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		var point: Vector3 = hit.position
		desired = target + offset * maxf(0.24, point.distance_to(target) - 0.19)
	camera.look_at_from_position(desired, target)

func _open_bed_picker(key: Vector4i) -> bool:
	if not _can_edit_piece(key):
		return false
	if editor.pieces.get(key,[""])[0] != "Bed":
		return false
	_close_furniture()
	editor.cancel()
	editor.highlight(key)
	bed_picker_id = editor.pieces[key][2]
	bed_page = 0
	_update_bed_picker()
	hud.bed_panel.move_to_front()
	hud.bed_panel.show()
	return true

func _open_resident_beds() -> void:
	if home.save_error or home.free_beds().is_empty():
		return
	set_view(View.TOWN)
	bed_resident = selected
	bed_page = 0
	_update_bed_picker()
	hud.bed_panel.move_to_front()
	hud.bed_panel.show()

func _tile_label(cell: Vector2i) -> String:
	var story := editor.story_of(cell)
	var tile := cell-editor.STORY_OFFSET*story
	return "Story %d (%d, %d)" % [story+1,tile.x,tile.y] if story > 0 else "(%d, %d)" % [tile.x,tile.y]

func _update_bed_picker() -> void:
	bed_targets.clear()
	bed_labels.clear()
	var owner: Resident
	var status := ""
	if bed_resident != null:
		hud.bed_owner_label.text = "Choose a bed for " + bed_resident.resident_name
		for bed: String in home.free_beds():
			var key: Vector4i = home.bed_plot(bed).bed_locations[bed]
			bed_targets.append(bed)
			var cell := Vector2i(key.y,key.z)
			bed_labels.append("Home · Bed at %s" % _tile_label(cell))
		if bed_targets.is_empty():
			status = "Build a reachable home with a free bed."
	else:
		hud.bed_owner_label.text = "Bed"
		owner = home.bed_owner(bed_picker_id)
		var location = home.bed_plot(bed_picker_id)
		if location == null:
			status = "Place the bed inside an enclosed home."
		elif not location.problem.is_empty():
			status = location.problem
		elif not location.beds.has(bed_picker_id):
			status = "Clear the tiles beside the bed so residents can reach it."
		else:
			status = "This bed is available." if owner == null else "Choose a resident to transfer or swap the bed."
			var housed: Array[Resident] = []
			for candidate in residents:
				if candidate == owner:
					continue
				if home.has_reachable_bed(candidate):
					housed.append(candidate)
				else:
					bed_targets.append(candidate)
					bed_labels.append(candidate.resident_name + " · Needs a bed" if owner == null
						else "Give to %s · %s will need a bed" % [candidate.resident_name,owner.resident_name])
			for candidate in housed:
				bed_targets.append(candidate)
				bed_labels.append("Move %s here · Frees their old bed" % candidate.resident_name if owner == null
					else "Swap with " + candidate.resident_name)
	if home.save_error:
		status = "Could not save the bed assignment."
		bed_targets.clear()
		bed_labels.clear()
	hud.bed_create_button.visible = bed_resident == null and owner == null and home.can_assign_bed(bed_picker_id)
	hud.bed_status.text = status
	hud.bed_status.visible = not status.is_empty()
	hud.show_resident_reference(hud.bed_owner_reference,owner,"Bed belongs to %s" % owner.resident_name if owner != null else "")
	bed_page = mini(bed_page,maxi(0,(bed_labels.size()-1)/HUD.PAGE_SIZE))
	hud.show_bed_choices(bed_labels,bed_page)

func _close_bed_picker() -> void:
	if not hud.bed_panel.visible:
		return
	bed_picker_id = ""
	bed_resident = null
	hud.bed_panel.hide()
	editor.highlight(editor.NONE)

func _assign_clicked_bed(slot: int) -> void:
	var index := bed_page*HUD.PAGE_SIZE+slot
	if not hud.bed_panel.visible or index >= bed_targets.size():
		return
	if bed_resident != null:
		var bed: String = bed_targets[index]
		if home.bed_owner(bed) == null and home.assign_bed(bed_resident,bed):
			_locate_assignment("Find home")
		else:
			_update_bed_picker()
	else:
		if home.assign_bed(bed_targets[index],bed_picker_id):
			bed_page = 0
		_update_bed_picker()
	_update_resident_summaries()
	if selected != null:
		_update_home_card()

func _select_at(at: Vector2) -> void:
	if carried != null:
		_drop_at(at)
		return
	located_site.clear()
	_close_furniture()
	var start := camera.project_ray_origin(at)
	var end := start + camera.project_ray_normal(at) * 150.0
	var hit := get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(start, end, 3))
	if view == View.TOWN and christmas_parcel.visible:
		var gift := AABB(christmas_parcel.position-Vector3(.30,0,.27),Vector3(.60,.63,.54))
		var gift_hit = gift.intersects_segment(start,end)
		if gift_hit != null and (hit.is_empty() or start.distance_to(gift_hit) < start.distance_to(hit.position)):
			_claim_christmas()
			return
	if not hit.is_empty() and hit.collider is Resident and hit.collider.visible:
		pick_resident(hit.collider)
	elif view in [View.TOWN,View.FOLLOW]:
		var picked := editor.pick(camera,at)
		if editor.pieces.get(picked,[""])[0] in editor.GATES:
			_toggle_gate(picked)
			return
		if _open_light(picked):
			return
		if view != View.TOWN:
			return
		var id := structure_under_pointer(at)
		if _open_stand(picked) or (home.facility_type(id) != Facilities.HOME and _edit_structure(id)):
			return
		if not (_open_bed_picker(picked) or _open_grocery(picked) or _open_fridge(picked)):
			_edit_structure(id)

func constrain_street_step(start: Vector3, end: Vector3) -> Vector3:
	var a := editor.cell_at(start)
	var b := editor.cell_at(end)
	if editor.story_of(a) > 0 and not editor.floor_at(editor.pieces,b):
		return start
	if a == b or (editor.asphalt.has(a) and not editor.crossings.has(a)):
		return end
	var across_x := Vector2i(b.x,a.y)
	if home.graph.street_allows(a,across_x) and home.graph.street_allows(across_x,b):
		return end
	var across_z := Vector2i(a.x,b.y)
	if home.graph.street_allows(a,across_z) and home.graph.street_allows(across_z,b):
		return end
	if home.graph.street_allows(a,across_x):
		return Vector3(end.x,end.y,start.z)
	if home.graph.street_allows(a,across_z):
		return Vector3(start.x,end.y,end.z)
	return start

func _keep_on_island(at: Vector3, inset: float) -> Vector3:
	var low := editor.center(editor.WORLD.position)-Vector3(.4-inset,0,.4-inset)
	var high := editor.center(editor.WORLD.end-Vector2i.ONE)+Vector3(.4-inset,0,.4-inset)
	return Vector3(clampf(at.x,low.x,high.x),at.y,clampf(at.z,low.z,high.z))

func _pan(change: Vector2) -> void:
	if view == View.FOLLOW:
		town_focus = selected.position
		view = View.TOWN
		editor.grid.show()
		hud.show_resident(selected, view)
	var basis := camera.global_basis
	var right := Vector3(basis.x.x, 0, basis.x.z).normalized()
	var depth := Vector3(basis.z.x, 0, basis.z.z).normalized()
	var units := zoom / get_viewport().get_visible_rect().size.y
	town_focus += (-right * change.x - depth * change.y) * units
	town_focus = _keep_on_island(town_focus,0)

func _look(change: Vector2) -> void:
	yaw = wrapf(yaw - change.x * 0.009, -PI, PI)
	pitch = clampf(pitch + change.y * 0.006, 0.04, 1.03)

func _clear_pointers() -> void:
	if building:
		editor.cancel()
	build_finger = -1
	touches.clear()
	touch_buttons.clear()
	scroll_pointer = -1
	touch_scroll = null
	tap_possible = false
	stick_pointer = -1
	look_pointer = -1
	stick = Vector2.ZERO
	mouse_button = MOUSE_BUTTON_NONE
	mouse_dragging = false
	hud.show_stick(false, Vector2.ZERO, Vector2.ZERO)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and hud != null:
		_clear_pointers()
		if salon != null and salon.visible:
			salon.release_input()

func _input(event: InputEvent) -> void:
	if hud == null:
		return
	if salon.visible:
		if event.device == InputEvent.DEVICE_ID_EMULATION or salon.handle_input(event):
			get_viewport().set_input_as_handled()
		return
	if hud.creator.visible:
		if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
			hud.creator.hide()
			get_viewport().set_input_as_handled()
		elif event is InputEventScreenTouch:
			if event.pressed and hud.creator_name.get_global_rect().has_point(event.position):
				hud.creator_name.grab_focus()
			_touch(event)
			get_viewport().set_input_as_handled()
		return
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch:
		if event.pressed and scroll_pointer == -1:
			if hud.residents_scroll.is_visible_in_tree() and hud.residents_scroll.get_global_rect().has_point(event.position):
				touch_scroll = hud.residents_scroll
			elif hud.type_scroll.is_visible_in_tree() and hud.type_scroll.get_global_rect().has_point(event.position):
				touch_scroll = hud.type_scroll
			elif (hud.profile_scroll.is_visible_in_tree() and hud.profile_scroll.get_global_rect().has_point(event.position)
					and not (hud.chat_panel.visible and hud.chat_panel.get_global_rect().has_point(event.position))):
				if (hud.friendship_scroll.is_visible_in_tree() and hud.friendship_scroll.get_v_scroll_bar().visible
						and hud.friendship_scroll.get_global_rect().has_point(event.position)):
					touch_scroll = hud.friendship_scroll
				elif hud.profile_scroll.get_v_scroll_bar().visible:
					touch_scroll = hud.profile_scroll
			if touch_scroll != null:
				scroll_pointer = event.index
				scroll_touch_start = event.position
				scroll_dragging = false
		elif not event.pressed and event.index == scroll_pointer:
			scroll_pointer = -1
			touch_scroll = null
	elif event is InputEventScreenDrag and event.index == scroll_pointer:
		var distance: Vector2 = event.position - scroll_touch_start
		if scroll_dragging:
			touch_scroll.get_v_scroll_bar().value -= event.relative.y
		elif distance.length() > 8.0:
			scroll_dragging = true
			touch_buttons.erase(event.index)
			touch_scroll.get_v_scroll_bar().value -= distance.y
		get_viewport().set_input_as_handled()
		return
	if hud.residents_window.visible:
		if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
			hud.show_residents(false)
			get_viewport().set_input_as_handled()
		elif event is InputEventScreenTouch:
			if not event.pressed or _over_residents_ui(event.position):
				_touch(event)
			get_viewport().set_input_as_handled()
		elif event is InputEventMouseButton and not _over_residents_ui(event.position):
			get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		get_viewport().set_input_as_handled()
		_touch(event)
	elif event is InputEventScreenDrag:
		get_viewport().set_input_as_handled()
		_drag(event)
	elif event is InputEventMouseButton:
		_mouse_button(event)
	elif event is InputEventMouseMotion and mouse_button != MOUSE_BUTTON_NONE:
		if event.position.distance_to(mouse_start) > 6:
			mouse_dragging = true
		if mouse_dragging:
			if building and mouse_button == MOUSE_BUTTON_LEFT and category != "Pan" and template.is_empty():
				_build_drag(mouse_start,event.position)
			elif view == View.PLAY:
				_look(event.relative)
			elif view == View.TOWN and mouse_button == MOUSE_BUTTON_MIDDLE:
				town_orbit_yaw = wrapf(town_orbit_yaw - event.relative.x * 0.009, -PI, PI)
				town_orbit_tilt = clampf(town_orbit_tilt + event.relative.y * 0.006, deg_to_rad(-25.0), deg_to_rad(45.0))
				editor.highlight(editor.NONE)
			else:
				_pan(event.relative)
	elif event is InputEventMouseMotion and building and template.is_empty():
		if category in ["Move","Demolish"]:
			var key := editor.NONE if hud.over_panel(event.position) else editor.pick(camera,event.position,build_story)
			if not _can_edit_piece(key):
				key = editor.NONE
			if category == "Move" and not editor.can_grab(key):
				key = editor.source_key
			editor.highlight(key)
		elif category == "Walls" and editor.tool in editor.OPENINGS:
			if hud.over_panel(event.position):
				editor.reset_preview()
				hud.build_status.text = "Choose a wall for the %s" % editor.tool.to_lower()
			else:
				_aim_build(event.position)
		elif finish_key == editor.NONE and not hud.over_panel(event.position) and (editor.filling or category in ["Furniture","Appliances","Outdoors","Christmas"]):
			_aim_build(event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_B:
				if not building and view == View.TOWN:
					_build_action("Build")
			KEY_E: interact()
			KEY_T:
				if view == View.PLAY and not hud.chat_panel.visible and _nearby_chat_guest() != null:
					_open_chat()
			KEY_ESCAPE:
				if carried != null:
					_end_pickup()
				elif hud.chat_panel.visible:
					hud.chat_panel.hide()
				elif hud.type_panel.visible:
					_show_structure_picker(false)
				elif hud.light_panel.visible or hud.bed_panel.visible or hud.fridge_panel.visible or hud.grocery_panel.visible or hud.stand_panel.visible or hud.facility_panel.visible:
					_close_furniture()
				elif hud.activity_page.is_visible_in_tree():
					hud.show_activity_page(false)
				elif building:
					_build_action("Done")
				else:
					set_view(previous_view if view == View.DRESS else View.TOWN)

func _over_residents_ui(at: Vector2) -> bool:
	return hud.residents_window.get_global_rect().has_point(at) or hud.roster.get_global_rect().has_point(at)

func _ground(at: Vector2) -> Vector3:
	return Plane(Vector3.UP,.06+(build_story*editor.STORY_HEIGHT if building else 0.0)).intersects_ray(camera.project_ray_origin(at),camera.project_ray_normal(at))

func _begin_build(at: Vector2) -> void:
	_close_furniture(true)
	if category == "Pan" or not template.is_empty():
		return
	if finish_key != editor.NONE:
		finish_key = editor.NONE
	editor.cancel()
	hud.show_tools(category,build_options(category),editor.tool)
	pressed_piece = editor.pick(camera,at,build_story)
	if category not in ["Move","Demolish"] and editor.tool in Facilities.RUGS and pressed_piece.w != editor.RUG_LAYER:
		pressed_piece = editor.NONE
	if pressed_piece != editor.NONE and not _can_edit_piece(pressed_piece):
		pressed_piece = editor.NONE
		hud.build_status.text = "Edit inside the selected structure"
		return
	if category == "Move":
		editor.grab(pressed_piece)
		if editor.moving and not editor.is_resizable_edge(pressed_piece):
			var anchor: Vector3 = editor.nodes[pressed_piece].position
			if pressed_piece.w == editor.RUG_LAYER:
				anchor = editor.center(Vector2i(pressed_piece.y,pressed_piece.z))
			grab_offset = anchor - _ground(at)
			grab_offset.y = 0
	elif category == "Demolish":
		editor.mark_for_deletion(pressed_piece)
	elif category == "Outdoors" and editor.tool == "Road":
		editor.start_road(_ground(at))
	else:
		_aim_build(at)
	hud.build_status.text = editor.status

func _aim_build(at: Vector2) -> void:
	if category in ["Furniture","Appliances","Outdoors"] and not editor.style_family(editor.tool).is_empty():
		var key := editor.pick(camera,at,build_story)
		if editor.can_replace_style(key,editor.tool) and _can_edit_piece(key):
			editor.reset_preview()
			editor.highlight(key)
			editor.status = "Tap to replace with " + editor.tool
			hud.build_status.text = editor.status
			return
		editor.highlight(editor.NONE)
	if editor.tool in Facilities.COUNTERTOP_FIXTURES + [Facilities.FERN] + Facilities.LIGHTS:
		_aim_countertop(at)
	elif editor.tool in editor.WALL_DECOR:
		var key := editor.pick(camera,at,build_story)
		if editor.is_wall_layer(key):
			editor.reset_preview()
			editor.aim_wall_decor(key)
		else:
			editor.aim(_ground(at))
	elif category == "Walls" and (editor.filling or editor.tool in editor.OPENINGS + editor.FARM_EDGES):
		var key := editor.pick(camera,at,build_story)
		if editor.tool in editor.FARM_EDGES and editor.pieces.get(key,[""])[0] in editor.FARM_EDGES:
			editor.aim_farm_edge(key)
		elif editor.filling and editor.is_wall_layer(key):
			editor.reset_preview()
			editor.preview_fill(key)
		elif editor.tool in editor.OPENINGS and editor.is_wall(key):
			editor.reset_preview()
			editor.target = key
			editor.draw_piece(editor.preview,key,[editor.tool,0],true)
			editor.status = "Preview · " + editor.tool
		else:
			editor.aim(_ground(at))
	else:
		editor.aim(_ground(at))
	hud.build_status.text = editor.status

func _aim_countertop(at: Vector2, ground_offset := Vector3.ZERO) -> void:
	var key := editor.pick(camera,at,build_story)
	if key.w == editor.COUNTERTOP_LAYER:
		key -= editor.COUNTERTOP_OFFSET
	if key.w == 1 and editor.supports_surface_item(editor.pieces.get(key,[""])[0],editor.tool):
		editor.aim(editor.center(Vector2i(key.y,key.z)))
	else:
		editor.aim(_ground(at)+ground_offset)

func _move_to(start: Vector2, at: Vector2) -> void:
	if editor.is_resizable_edge(editor.source_key):
		editor.preview_wall_resize(_ground(at)-_ground(start))
		return
	editor.nodes[editor.source_key].hide()
	if editor.source_key.w == 1 and editor.nodes.has(editor.source_key+editor.COUNTERTOP_OFFSET):
		editor.nodes[editor.source_key+editor.COUNTERTOP_OFFSET].hide()
	if editor.source_key.w == editor.COUNTERTOP_LAYER or editor.tool == Facilities.FERN:
		_aim_countertop(at)
	elif editor.tool in Facilities.LIGHTS:
		_aim_countertop(at,grab_offset)
	elif editor.tool in editor.SOLID_WALL_DECOR:
		_aim_build(at)
	else:
		editor.aim(_ground(at)+grab_offset)

func _commit_build(at: Vector2) -> void:
	var farm_edge := structure_type == Facilities.FARM and editor.tool in editor.FARM_EDGES and editor.target != editor.NONE
	if farm_edge and structure_id.is_empty():
		var key := editor.target
		var cell := Vector2i(key.y,key.z)
		var across := Vector2i.RIGHT if key.w == 2 else Vector2i.DOWN
		for neighbor in [cell,cell-across]:
			var owner := home.graph.structure_id(neighbor)
			if editor.structures.get(owner,{}).get("type") == Facilities.FARM:
				structure_id = owner
				break
	if not structure_id.is_empty() or structure_type not in Facilities.TYPES:
		editor.commit()
	else:
		structure_id = editor.commit(structure_type,editor.cell_at(_ground(at)))
	if farm_edge and editor.target != editor.NONE:
		var feedback := editor.status
		editor.reset_preview()
		editor.status = "Already placed" if feedback.begins_with("Preview") else feedback
	if not structure_id.is_empty() and (farm_edge or hud.template_button.visible):
		hud.template_button.hide()
		hud.manage_button.show()

func _finish_placement(at: Vector2, dragged: bool) -> void:
	var start := mouse_start if mouse_button == MOUSE_BUTTON_LEFT else tap_start
	if hud.over_panel(at):
		editor.cancel()
		return
	if not template.is_empty():
		if not dragged:
			var id := editor.structure_template(editor.cell_at(_ground(at)),template)
			if not id.is_empty():
				use_structure(home.facility_type(id),id)
			else:
				hud.build_status.text = editor.status
		return
	if not dragged and structure_type == Facilities.OUTDOORS and category not in ["Pan","Move","Demolish"]:
		var key := editor.pick(camera,at,build_story)
		var item: Array = editor.pieces.get(key,[""])
		if item[0] == "Bed" and _open_bed_picker(key):
			return
		if _edit_structure(structure_under_pointer(at)):
			return
	if category == "Pan":
		return
	var released_piece := editor.NONE
	if not dragged and (_has_edit_scope() or pressed_piece != editor.NONE):
		released_piece = editor.pick(camera,at,build_story)
		if released_piece != editor.NONE and not _can_edit_piece(released_piece):
			editor.cancel()
			hud.build_status.text = "Edit inside the selected structure"
			return
	if category == "Outdoors" and editor.tool in ["Road","Path","Water",Facilities.WARM_POOL]:
		if editor.tool == "Road":
			editor.extend_road(_ground(at))
		else:
			editor.paint_area(_ground(start),_ground(at))
		_commit_build(start)
	elif category == "Move":
		if editor.moving and dragged:
			_move_to(start,at)
			editor.commit()
			if editor.moving:
				var feedback := editor.status
				editor.cancel()
				editor.status = feedback
		elif editor.moving and not editor.is_resizable_edge(editor.source_key):
			editor.status = "Drag to move or use Rotate"
	elif category == "Demolish":
		if dragged:
			editor.preview_demolition(_ground(start),_ground(at))
		editor.demolish_stroke()
	elif editor.filling:
		_aim_build(at)
		_commit_build(at)
	elif released_piece == pressed_piece and editor.can_replace_style(released_piece,editor.tool):
		editor.replace_style(released_piece,editor.tool)
	elif released_piece != editor.NONE and released_piece == pressed_piece and (_open_stand(pressed_piece) or _open_bed_picker(pressed_piece) or _open_grocery(pressed_piece) or _open_fridge(pressed_piece)):
		return
	elif category == "Floor" and not dragged and editor.target.x >= 0 and editor.pieces.has(editor.target) and editor.pieces[editor.target][0] in editor.FLOOR_COLORS and editor.tool in editor.FLOOR_COLORS:
		finish_key = editor.target
		editor.reset_preview()
		editor.highlight(finish_key)
		hud.show_tools(category,editor.FARM_GROUND if hud.farm_build else editor.FLOOR_FINISHES,editor.pieces[finish_key][0])
		editor.status = "Choose flooring for this square"
	elif not dragged or category in ["Furniture","Appliances","Outdoors","Christmas"] or not editor.stroke.is_empty():
		if category in ["Furniture","Appliances","Outdoors","Christmas"]:
			_aim_build(at)
			_commit_build(at)
		else:
			if dragged:
				_build_drag(start,at)
			_commit_build(start)
	else:
		editor.reset_preview()
	hud.show_rug_size(category)
	hud.build_status.text = editor.status

func _build_drag(start: Vector2, end: Vector2) -> void:
	if category == "Demolish" and not hud.over_panel(end):
		editor.preview_demolition(_ground(start),_ground(end))
	elif hud.over_panel(end):
		if editor.tool != "Road" or category != "Outdoors":
			editor.cancel()
	elif category == "Move" and editor.moving:
		_move_to(start,end)
	elif category == "Outdoors" and editor.tool == "Road":
		editor.extend_road(_ground(end))
	elif category == "Outdoors" and editor.tool in ["Path","Water",Facilities.WARM_POOL]:
		editor.paint_area(_ground(start),_ground(end))
	elif editor.filling or category in ["Furniture","Appliances","Outdoors","Christmas"]:
		_aim_build(end)
	elif category == "Walls" and editor.tool in editor.WALL_FINISHES + editor.FENCES:
		editor.draw_wall_run(_ground(start),_ground(end))
	elif category == "Floor" and editor.tool not in editor.LIFTS:
		editor.paint_area(_ground(start),_ground(end))
	hud.build_status.text = editor.status

func _mouse_button(event: InputEventMouseButton) -> void:
	if not event.pressed:
		if mouse_button == event.button_index:
			if building and mouse_button == MOUSE_BUTTON_LEFT:
				_finish_placement(event.position,mouse_dragging)
			elif not mouse_dragging and view != View.PLAY and mouse_button == MOUSE_BUTTON_LEFT and not hud.over_panel(event.position):
				_select_at(event.position)
			mouse_button = MOUSE_BUTTON_NONE
		return
	if hud.over_panel(event.position) or view == View.DRESS:
		return
	if building and event.button_index == MOUSE_BUTTON_RIGHT and (category in ["Furniture","Appliances","Outdoors","Christmas","Move"] or (category == "Walls" and editor.tool in editor.SOLID_WALL_DECOR)) and (category == "Move" or editor.tool != "Crosswalk"):
		if category != "Move" and (editor.tool != "Road" or mouse_button != MOUSE_BUTTON_LEFT):
			_aim_build(event.position)
		elif category == "Move" and mouse_button != MOUSE_BUTTON_LEFT:
			var key := editor.pick(camera,event.position,build_story)
			if not _can_edit_piece(key):
				return
			editor.grab(key)
		_build_action("Rotate")
		get_viewport().set_input_as_handled()
		return
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			if view != View.PLAY:
				change_zoom(0.89 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 0.89)
		MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_RIGHT:
			mouse_button = event.button_index
			mouse_start = event.position
			if building and mouse_button == MOUSE_BUTTON_LEFT:
				_begin_build(event.position)
			mouse_dragging = false

func _touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		if hud.creator.visible and not hud.creator.get_global_rect().has_point(event.position):
			return
		if hud.over_panel(event.position):
			if building and not touches.is_empty():
				build_finger = -1
				tap_possible = false
				editor.cancel()
				hud.show_rug_size(category)
				return
			var button := hud.button_at(event.position)
			if button != null:
				touch_buttons[event.index] = button
			return
		if view == View.DRESS:
			return
		if view == View.PLAY:
			if event.position.x < get_viewport().get_visible_rect().size.x * 0.5:
				if stick_pointer == -1:
					stick_pointer = event.index
					stick_origin = event.position
					hud.show_stick(true, stick_origin, Vector2.ZERO)
			elif look_pointer == -1:
				look_pointer = event.index
		else:
			touches[event.index] = event.position
			build_finger = event.index if touches.size() == 1 else -1
			if building and touches.size() > 1:
				editor.cancel()
				hud.show_rug_size(category)
			tap_possible = touches.size() == 1
			tap_start = event.position
			if building and tap_possible:
				_begin_build(event.position)
	elif touch_buttons.has(event.index):
		var button: Button = touch_buttons[event.index]
		touch_buttons.erase(event.index)
		if not event.canceled and hud.button_at(event.position) == button:
			button.pressed.emit()
	else:
		if touches.has(event.index):
			if building and event.canceled:
				editor.cancel()
				hud.show_rug_size(category)
			elif building and event.index == build_finger:
				_finish_placement(event.position,not tap_possible)
			elif not building and not event.canceled and tap_possible and not hud.over_panel(event.position):
				_select_at(event.position)
			touches.erase(event.index)
			tap_possible = false
		if event.index == stick_pointer:
			stick_pointer = -1
			stick = Vector2.ZERO
			hud.show_stick(false, Vector2.ZERO, Vector2.ZERO)
		if event.index == look_pointer:
			look_pointer = -1

func _drag(event: InputEventScreenDrag) -> void:
	if touch_buttons.has(event.index) and hud.button_at(event.position) != touch_buttons[event.index]:
		touch_buttons.erase(event.index)
	if event.index == stick_pointer:
		stick = ((event.position - stick_origin) / 64.0).limit_length()
		hud.show_stick(true, stick_origin, stick)
	elif event.index == look_pointer:
		_look(event.relative)
	elif touches.has(event.index):
		var previous := touches[event.index]
		touches[event.index] = event.position
		if touches.size() == 2:
			var other: int = touches.keys()[0] if touches.keys()[0] != event.index else touches.keys()[1]
			if building:
				editor.cancel()
			var old_gap := previous.distance_to(touches[other])
			var new_gap := event.position.distance_to(touches[other])
			_pan(event.relative * 0.5)
			if old_gap > 12.0 and new_gap > 12.0:
				change_zoom(old_gap / new_gap)
		elif touches.size() == 1 and (not tap_possible or event.position.distance_to(tap_start) > 8.0):
			tap_possible = false
			if not building or category == "Pan" or not template.is_empty():
				_pan(event.relative)
			elif event.index == build_finger:
				_build_drag(tap_start,event.position)

func _refresh_christmas_catalog() -> void:
	if not building:
		return
	hud.enabled_categories = editor.CATALOG.keys().filter(func(label): return not build_options(label).is_empty())
	if category == "Christmas" and not editor.christmas_season:
		_build_action("Outdoors" if structure_type == Facilities.OUTDOORS else "Floor")
	else:
		hud.show_tools(category,build_options(category),editor.tool)

func _refresh_christmas_parcel() -> void:
	christmas_parcel.hide()
	christmas_marker.hide()
	if editor.christmas_unlocked:
		return
	var first: String = wardrobe.get_value("christmas_2026","mall","")
	if home.facility_type(first) != Facilities.MALL or not home.facility_ready(first):
		first = ""
		for id: String in editor.structures:
			if home.facility_type(id) == Facilities.MALL and home.facility_ready(id):
				first = id
				break
	if first.is_empty():
		return
	if wardrobe.get_value("christmas_2026","mall","") != first:
		wardrobe.set_value("christmas_2026","mall",first)
		_write_wardrobe()
	var room = home.graph.structure_rooms[first]
	var entrance: Vector2i = room.entrances[0]
	christmas_parcel.position = editor.center(entrance)
	for step: Vector2i in editor.STEPS:
		var neighbor := entrance+step
		if room.cells.has(neighbor) and home.graph.connected(entrance,neighbor):
			christmas_parcel.position = editor.center(neighbor)
			break
	christmas_parcel.show()

func _claim_christmas() -> void:
	if editor.christmas_unlocked or not christmas_parcel.visible:
		return
	wardrobe.set_value("christmas_2026","claimed",true)
	if not _write_wardrobe():
		wardrobe.erase_section_key("christmas_2026","claimed")
		hud.christmas_title.text = "Could not save the pack. Try opening it again."
		return
	editor.christmas_unlocked = true
	hud.unlock_christmas()
	christmas_notice = 6.0
	var ribbons := Node3D.new()
	add_child(ribbons)
	ribbons.position = christmas_parcel.position + Vector3.UP*.54
	var opening := ribbons.create_tween().set_parallel()
	for i in range(10):
		var angle := TAU*i/10.0
		var color: String = ["f4c96e","bf4355","fce7b4"][i%3]
		var ribbon := Art.box(ribbons,Vector3.ZERO,Vector3(.10,.024,.054),color)
		var end := Vector3(cos(angle)*.62,.31 + .30*sin(i*1.7),sin(angle)*.62)
		opening.tween_property(ribbon,"position",end,.52).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		opening.tween_property(ribbon,"rotation",end*6,.52)
		opening.tween_property(ribbon,"scale",Vector3.ZERO,.27).set_delay(.35)
	opening.chain().tween_callback(ribbons.queue_free)
	_refresh_christmas_parcel()

func _update_christmas_prompt(delta: float) -> void:
	christmas_notice = maxf(0,christmas_notice-delta)
	var overview := view == View.TOWN and not building and not hud.creator.visible and not hud.residents_window.visible
	hud.christmas_panel.visible = (overview and christmas_parcel.visible) or (view in [View.TOWN,View.PLAY] and not building and christmas_notice > 0)
	hud.christmas_find.visible = not editor.christmas_unlocked
	if christmas_notice > 0:
		hud.christmas_title.text = "Christmas Pack 2026 unlocked"
		if not editor.christmas_season:
			hud.christmas_title.text += "\nDecorations return in November"

func _position_christmas_marker() -> void:
	var overview := view == View.TOWN and not building and not hud.creator.visible and not hud.residents_window.visible
	var position := christmas_parcel.position + Vector3.UP*.74
	var point := camera.unproject_position(position)
	var bounds := Rect2(point-christmas_marker.size*.5,christmas_marker.size)
	christmas_marker.visible = overview and christmas_parcel.visible and not camera.is_position_behind(position) and get_viewport().get_visible_rect().encloses(bounds)
	if christmas_marker.visible:
		christmas_marker.position = bounds.position
