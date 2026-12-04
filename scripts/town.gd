extends Node3D

signal ambience_changed(volume: int)
signal game_menu_requested
signal capybara_created

const Art = preload("res://scripts/toy_art.gd")
const Ambience = preload("res://scripts/town_ambience.gd")
const Save = preload("res://scripts/town_save.gd")
const Garden = preload("res://scripts/garden_life.gd")
const Postcard = preload("res://scripts/postcard_camera.gd")
const TownSky = preload("res://scripts/town_sky.gd")
const Neighborhood = preload("res://scripts/neighborhood.gd")
const Resident = preload("res://scripts/resident.gd")
const Facilities = preload("res://scripts/facilities.gd")
const Christmas = preload("res://scripts/christmas_art.gd")
const ArcadeGames = preload("res://scripts/arcade_games.gd")
const HUD = preload("res://scripts/town_hud.gd")
const Salon = preload("res://scripts/salon.gd")
const CustomSignEditor = preload("res://scripts/custom_sign_editor.gd")
const RESIDENTS := [
	["Pip", Resident.COATS["Honey"], "b18458", Vector2i(3, 2), false, Vector3(-5.48, 0.0, 0.15)],
	["Clover", Resident.COATS["Chestnut"], "a47b4b", Vector2i(4, 3), false, Vector3(-2.72, 0.0, 5.02)],
	["Bean", Resident.COATS["Cream"], "ac8453", Vector2i(5, 4), true, Vector3(4.39, 0.0, 0.30)],
]
const STARTER_COTTAGE := Vector2i(-5,1)
const STARTER_SPAWNS := [Vector2i(-3,5),Vector2i(-1,5),Vector2i(5,4)]
const INTRO_HOME_SITE := Vector2i(7,1)
const CUSTOM_PREFIX := "custom-"
const OVERHEAD_OFFSET := Vector3(8.4, 16, 22)
const INITIAL_ZOOM := 31.0
const SCOOTER_HOP_SECONDS := .42
const ROOF_ZOOM := 19.0 * (1.0 / HUD.ZOOM_STEP) * (1.0 / HUD.ZOOM_STEP)
const BUILD_EDIT_MODES := ["Move","Demolish","Pan","Eyedropper"]
const PIECE_CATEGORIES := ["Required","Furniture","Appliances","Facilities","Outdoors","Street","Signs","Christmas"]
const CHAIRS := ["Chair","Salon chair","Waiting chair"]
const TABLES := ["Table","Café table","Dining table","Teacher desk","Student desk","Dispatch desk"]
const MayorProjects = preload("res://scripts/mayor_projects.gd")

enum View { TOWN, FOLLOW, PLAY, DRESS }
enum BuildPreview { NONE, MOVE, DEMOLISH }

var home := preload("res://scripts/home_life.gd").new()
var editor := preload("res://scripts/plot_editor.gd").new()
var resident_clipping := preload("res://scripts/resident_clipping.gd").new()
var neighborhood := Neighborhood.new()
var daylight := -1.0
var mayor_build_type := ""
var mayor_projects: Array[Dictionary] = []
var mayor_alternate := ""
var mayor_refresh_in := 0.0
var mayor_pending := ""
var mayor_survey_in := 0.0
var known_structure_types := {}
var occupied_scales: Dictionary[Vector4i, Node3D] = {}
var build_finger := -1
var touch_build_preview := BuildPreview.NONE
var touch_layout := OS.has_feature("mobile")
var build_story := 0
var shape_draft := preload("res://scripts/building_shape_draft.gd").new()
var last_shape_stroke := Rect2i()
var build_preview_cell: Variant = null
var shape_removal_count := 0
var entrance_step := ""
var entrance_doorways := {}
var doorstep := Vector2i.ZERO
var entrance_panning := false
var town_story := -1
var category := "Floor"
var required_fixture := ""
var placement_category := ""
var placement_tool := ""
var sampled_tool := ""
var sampled_piece: Array = []
var placement_turns := 0
var placement_rug_dimensions := Vector2i.ZERO
var bed_picker_id := ""
var bed_picker_key: Vector4i
var bed_resident: Resident
var grocery_plot := -1
var stand_id := ""
var chat_target: Resident
var chat_guest_list: Array[Resident] = []
var speech_bubbles: Dictionary[Resident, PanelContainer] = {}
var stand_guest: Resident
var grocery_buyer := 0
var fridge_key := Vector4i(-1,0,0,0)
var orange_tree_key := Vector4i(-1,0,0,0)
var amenity_key := Vector4i(-1,0,0,0)
var light_key := Vector4i(-1,0,0,0)
var tree_light_key := Vector4i(-1,0,0,0)
var plush_pile_key := Vector4i(-1,0,0,0)
var finish_key := Vector4i(-1,0,0,0)
var shag_colour_key := Vector4i(-1,0,0,0)
var pressed_piece := Vector4i(-1,0,0,0)
var selected_build_piece := Vector4i(-1,0,0,0)
var grab_offset := Vector3.ZERO
var building := false
var overhead_angle := 0.0
var town_orbit_yaw := 0.0
var town_orbit_tilt := 0.0
var template := ""
var template_turn := 0
var facility_sport_notice := ""
var choosing_room_type := false
var room_assignment_type := ""
var venue_edit_mode := ""
var relink_tiles := {}
var relink_cell := Vector2i.ZERO
var structure_type := ""
var structure_id := ""
var keep_completed_checklist := false
var inspected_facility := ""
var facility_guest: Resident
var arcade_games: ArcadeGames
const SlimeControls = preload("res://scripts/slime_controls.gd")
const SlimeSession = SlimeControls.Session
var slime_controls := SlimeControls.new()
var home_slime: SlimeSession
var open_bucket: Node3D
var slime_actor: Resident
var arcade_venue := ""
var arcade_entry_position: Vector3
var arcade_actor: Resident
var arcade_prize := false
var arcade_fade: Tween
var arcade_control: Node3D
var salon: Salon
var custom_sign_editor: CustomSignEditor
var custom_sign_key := Vector4i(-1,0,0,0)
var sign_text_modal: ColorRect
var poster_modal: ColorRect
var poster_title: Label
var poster_image: TextureRect
var poster_close: Button
var sign_text_field: LineEdit
var sign_text_status: Label
var sign_text_key := Vector4i(-1,0,0,0)
var salon_id := ""
var salon_guest: Resident
var salon_called_guest := false
var workplace_signs := {}
var cooking_ranges: Array[Node3D] = []
var closed_materials := {}
var site_marker := Label3D.new()
var case_marker := Label3D.new()
var case_props := {}
var residents: Array[Resident] = []
var selected: Resident
var carried: Resident
var carry_visual_height := 0.0
var located_site := {}
var view := View.TOWN
var wardrobe := ConfigFile.new()
var fitting_arrivals := {}
var wardrobe_readable := true
var christmas_parcel := Node3D.new()
var opening_parcel: Node3D
var christmas_marker: Button
var christmas_notice := 0.0
var starting_new := false
var starter_ready := false
var intro_active := false
var intro_home_id := ""
var intro_site_clear := false
var city_name := "Capybara City"
var showcasing := false
var wardrobe_save_path := "user://wardrobe.cfg"
var shared_guest := false
var remote_pickup: Resident
var shared_activity: Callable
var shared_pong_result: Callable
var shared_sport: Callable
var shared_actor_driver: Callable
var checkpoint_folder := ""
var checkpoint_sequence := 0
var previous_view := View.TOWN
var ambience: Ambience
var ambience_volume := 100
var last_audible_ambience := 100
var garden := Garden.new()
var postcard := Postcard.new()
var movie_studio
var camera: Camera3D
var play_camera_anchor := Vector3.ZERO
var play_camera_reach := 0.0
var play_camera_room_mix := 0.0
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
var framed_handle: Node3D
var lift_platform: Node3D
var seat_camera_resident: Resident
var seat_camera_angle := INF
var seat_camera_facing := 0.0
var gym_camera_resident: Resident
var gym_camera_angle := 0.0
var first_person_mesh_root: Node3D
var first_person_mesh_layers := {}
var framed_activity: Node3D
var framed_after_settling := false
var dining_camera_eye := Vector3.ZERO
var meal_camera_ladder: Node3D
var meal_camera_diner: Node3D
var last_meal_camera_target := Vector3.ZERO
var framed_boba_order: Node3D
var first_person_resident: Resident
var touches: Dictionary[int, Vector2] = {}
var touch_buttons: Dictionary[int, Button] = {}
var button_touch_starts: Dictionary[int, Vector2] = {}
var scroll_pointer := -1
var touch_scroll: ScrollContainer
var scroll_touch_start := Vector2.ZERO
var scroll_dragging := false
var tap_start := Vector2.ZERO
var tap_possible := false
var stick_pointer := -1
var look_pointer := -1
var toy_pointer := -2
var toy_start := Vector2.ZERO
var mouse_start := Vector2.ZERO
var mouse_dragging := false
var mouse_panning := false
var mouse_button := MOUSE_BUTTON_NONE
var stick_origin := Vector2.ZERO
var stick := Vector2.ZERO
var inspected_loose_item: Node3D
var loose_item_anchor := Vector3.ZERO
var scooter_rides: Dictionary[Resident, Dictionary] = {}
var scooter_pickups: Dictionary[Resident, Vector2i] = {}

func _ready() -> void:
	add_child(neighborhood)
	neighborhood.assemble()
	add_child(editor)
	add_child(resident_clipping)
	add_child(shape_draft)
	editor.set_build_preview_sun(neighborhood.sun)
	editor.open()
	editor.grid.hide()
	var cottage := _build_starter_cottage() if starting_new else ""
	var load_result := ERR_FILE_NOT_FOUND if showcasing else wardrobe.load(wardrobe_save_path)
	wardrobe_readable = load_result in [OK,ERR_FILE_NOT_FOUND]
	if not wardrobe_readable:
		push_warning("The wardrobe save could not be read. Using the starter outfits.")
		wardrobe.clear()
	if starting_new:
		wardrobe.set_value("Bean","child",false)
		var names := HUD.CREATOR_NAMES.duplicate()
		names.shuffle()
		for index in RESIDENTS.size():
			wardrobe.set_value(RESIDENTS[index][0],"name",names[index])
	editor.christmas_unlocked = wardrobe.get_value("christmas_2026","claimed",false) == true
	for index in RESIDENTS.size():
		var data: Array = RESIDENTS[index]
		var child: bool = wardrobe.get_value(data[0],"child",data[4]) == true
		var saved_coat: Variant = wardrobe.get_value(data[0],"coat",data[1])
		var coat: String = saved_coat if saved_coat is String and Color.html_is_valid(saved_coat) else data[1]
		var at: Vector3 = editor.center(STARTER_SPAWNS[index]) if starting_new else data[5]
		var label: Variant = wardrobe.get_value(data[0],"name",data[0])
		_spawn_resident(data[0],label if label is String and not label.strip_edges().is_empty() else data[0],coat,data[3],child,at)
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
	marker.set_layer_mask_value(Postcard.MARKER_LAYER,true)
	marker.set_layer_mask_value(1,false)
	hud = HUD.new()
	hud.touch_layout = touch_layout
	add_child(hud)
	add_child(slime_controls)
	slime_controls.on_leave = _leave_slime
	hud.assemble(residents,editor,city_name)
	add_child(postcard)
	postcard.assemble(hud)
	postcard.closed.connect(_close_postcard)
	hud.postcard_opened.connect(_open_postcard)
	hud.movie_studio_opened.connect(_open_movie_studio)
	hud.sky_opened.connect(_open_sky_postcard)
	hud.ambience_toggled.connect(_toggle_ambience)
	arcade_games = ArcadeGames.new()
	arcade_games.touch_layout = touch_layout
	arcade_games.assemble(hud.surface)
	arcade_games.pong_finished.connect(_finish_pong)
	arcade_games.mandarin_finished.connect(_finish_mandarin_roll)
	arcade_games.claw_won.connect(_finish_claw)
	arcade_games.cabinet_closed.connect(_leave_arcade_controls)
	if showcasing:
		hud.hide()
		editor.grid.hide()
	hud.set_recent_fur(wardrobe.get_value("appearance","recent_fur",[]))
	salon = Salon.new()
	salon.assemble(hud)
	salon.set_recent_colours(wardrobe.get_value("appearance","recent_makeup_colours",[]))
	salon.called.connect(_call_salon_guest)
	salon.saved.connect(_save_salon_makeup)
	salon.closed.connect(_close_salon)
	custom_sign_editor = CustomSignEditor.new()
	custom_sign_editor.assemble(hud)
	custom_sign_editor.submitted.connect(_save_custom_sign)
	_assemble_sign_text_modal()
	_assemble_poster_modal()
	if editor.christmas_unlocked:
		hud.unlock_christmas()
	add_child(christmas_parcel)
	Christmas.reward_box(christmas_parcel)
	christmas_marker = hud.add_workplace_marker("Open Christmas parcel",_claim_christmas)
	hud.residents_opened.connect(_open_residents)
	hud.issues_opened.connect(_open_resident_issues)
	hud.resident_created.connect(_create_resident)
	hud.random_resident_requested.connect(_create_random_resident)
	hud.outfit_shopping_requested.connect(_send_outfit_shopper)
	home.save_shopped_outfits = _save_shopped_outfits
	hud.bed_creation_requested.connect(_open_creator)
	hud.bunk_switch.pressed.connect(_switch_bunk)
	hud.bedding_back.pressed.connect(_update_bed_picker)
	hud.camera_turned.connect(_rotate_view)
	hud.camera_tilted.connect(_tilt_view)
	hud.camera_reset.connect(_reset_camera_view)
	hud.home_action.connect(_home_action)
	hud.chat_opened.connect(_open_chat)
	hud.chat_target_picked.connect(_pick_chat_target)
	hud.chat_tone_picked.connect(_say_something)
	hud.bed_option_picked.connect(_assign_clicked_bed)
	hud.bedding_picked.connect(_change_bedding)
	hud.bed_picker_closed.connect(_close_bed_picker)
	hud.grocery_action.connect(_grocery_action)
	hud.fridge_closed.connect(_close_fridge)
	hud.light_action.connect(_light_action)
	hud.tree_light_choice.connect(_tree_light_choice)
	hud.stand_action.connect(_stand_action)
	hud.facility_action.connect(_facility_action)
	hud.gym_activity_toggled.connect(_gym_activity_toggled)
	hud.workplace_resident_picked.connect(_pick_workplace_resident)
	hud.fridge_refill.connect(_refill_clicked_fridge)
	hud.plushes_recycled.connect(_recycle_clicked_plushes)
	hud.build_action.connect(_build_action)
	get_viewport().size_changed.connect(_release_controls)
	hud.intro_dismissed.connect(_dismiss_intro)
	hud.intro_next.pressed.connect(_continue_building_intro)
	hud.browse_catalog_category.connect(func(kind: String): _build_action(kind,true,true))
	hud.town_story_picked.connect(_pick_town_story)
	hud.lift_descended.connect(func(): _use_lift(-1))
	hud.rug_resized.connect(_resize_rug)
	hud.shag_colour_chosen.connect(_set_shag_colour)
	hud.resident_picked.connect(_pick_roster_resident)
	hud.resident_reference_opened.connect(_inspect_resident)
	hud.mayor_appoint.pressed.connect(_open_mayor_picker)
	hud.mayor_alternate.pressed.connect(_next_mayor_project)
	hud.makeup_prompt_text.pressed.connect(_locate_mayor_project)
	hud.stats_toggled.connect(func(open: bool):
		hud.stats_dismissed = not open
		hud.show_resident(selected,view))
	hud.mode_picked.connect(set_view)
	hud.interacted.connect(interact)
	hud.toy_mix_in.connect(_add_toy_mix_in)
	hud.zoomed.connect(change_zoom)
	hud.appearance_saved.connect(_save_appearance)
	hud.dressing_closed.connect(func(): set_view(previous_view))
	add_child(home)
	home.friendship_changed.connect(_show_friendship_change)
	home.clinic_sticker_awarded.connect(_show_clinic_sticker)
	home.forest_bounds = neighborhood.forest_bounds
	home.setup(editor,residents)
	home.scooter_route_step = _scooter_route_step
	if not checkpoint_folder.is_empty():
		home.checkpoint_save = quick_save
		hud.game_menu_button.show()
		hud.game_menu_button.pressed.connect(game_menu_requested.emit)
	add_child(garden)
	garden.setup(editor)
	if not showcasing:
		ambience = Ambience.new()
		add_child(ambience)
		ambience.setup(editor,garden)
		_set_ambience_volume(ambience_volume)
	home.pond_petal_watched.connect(garden.falling_petal)
	editor.allow_layout_edit = _allow_structure_layout_edit
	editor.placement_scope_error = _placement_scope_error
	editor.allow_wall_paint = _can_paint_wall_face
	if starting_new:
		starter_ready = _finish_starter_town(cottage)
	if not showcasing:
		neighborhood.grow_forest(editor)
	var previous_intro_pending: bool = wardrobe.get_value("tutorial","building_pending",false) == true
	intro_active = wardrobe.get_value("tutorial","bean_home_pending",previous_intro_pending) == true
	known_structure_types = home.graph.structure_types
	_refresh_intro_home()
	_refresh_mayor_projects()
	editor.layout_changed.connect(_track_suggested_build)
	editor.layout_changed.connect(_refresh_room_lighting)
	_refresh_room_lighting()
	editor.layout_changed.connect(_refresh_workplace_signs)
	editor.layout_changed.connect(_close_bed_picker)
	editor.layout_changed.connect(_refresh_christmas_parcel)
	editor.layout_changed.connect(_refresh_tree_lights)
	editor.layout_changed.connect(_refresh_town_story)
	editor.layout_changed.connect(_refresh_venue_guide)
	_refresh_town_story()
	editor.christmas_season_changed.connect(_refresh_christmas_catalog)
	_refresh_workplace_signs()
	_refresh_christmas_parcel()
	marker.hide()
	for sign in [site_marker,case_marker]:
		add_child(sign)
		sign.layers = 1 << (Postcard.MARKER_LAYER-1)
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
	if intro_active:
		_update_town_prompt(0.0)

func _build_starter_cottage() -> String:
	editor.tool = "Road"
	editor.start_road(editor.center(Vector2i(-10,7)))
	editor.extend_road(editor.center(Vector2i(12,7)))
	editor.commit()
	# Extend the cottage behind its original street frontage.
	var bounds := Rect2i(-5,-4,4,8)
	var layout := editor.pieces.duplicate()
	if not editor.place_template(layout,bounds.position,Facilities.HOME,0,{},bounds.size):
		return ""
	layout[Vector4i(0,-2,-4,1)][1] = 3
	for z in [-3,-2]:
		layout[Vector4i(0,-2,z,1)] = [Facilities.COUNTERS[0],3]
	layout[Vector4i(0,-2,-3,editor.COUNTERTOP_LAYER)] = ["Air fryer",3]
	# The west wing has two private rooms opening onto a six-by-four lounge.
	for room in [Rect2i(-11,-7,3,4),Rect2i(-8,-7,3,4),Rect2i(-11,-3,6,4)]:
		for x in range(room.position.x,room.end.x):
			for z in range(room.position.y,room.end.y):
				var finish := "Tile floor" if x >= -8 and z < -3 else "Oak herringbone"
				layout[Vector4i(0,x,z,0)] = [finish,0]
			for z in [room.position.y,room.end.y]:
				layout[Vector4i(0,x,z,3)] = ["Wall",0]
		for z in range(room.position.y,room.end.y):
			for x in [room.position.x,room.end.x]:
				layout[Vector4i(0,x,z,2)] = ["Wall",0]
	for x in [-10,-7]:
		layout[Vector4i(0,x,-3,3)] = ["Door",0]
	layout[Vector4i(0,-5,0,2)] = ["Door",0]
	layout[Vector4i(0,-11,-7,1)] = layout[Vector4i(0,-5,-4,1)]
	layout.erase(Vector4i(0,-5,-4,1))
	layout[Vector4i(0,-9,-7,1)] = ["Lavender quilt bed",0,editor.new_piece_id()]
	layout[Vector4i(0,-11,-4,1)] = ["Oak wardrobe",1]
	layout[Vector4i(0,-11,-5,2)] = ["Rose planter window",0,["Wall","Wall"]]
	layout[Vector4i(0,-10,-7,5)] = ["Princess of the Pond poster",0]
	layout.erase(Vector4i(0,-5,-2,1))
	layout.erase(Vector4i(0,-4,-4,1))
	layout[Vector4i(0,-8,-7,1)] = [Facilities.SPA_TUB,0]
	layout[Vector4i(0,-6,-4,1)] = ["Sage bathroom vanity",3]
	layout[Vector4i(0,-6,-6,1)] = [Facilities.TOWEL_RACK,3]
	layout[Vector4i(0,-8,-4,1)] = [Facilities.FERN,0]
	layout[Vector4i(0,-6,-7,3)] = ["Circle window",0,["Wall","Wall"]]
	layout[Vector4i(0,-8,-5,4)] = ["Mona Capy painting",0]
	layout[Vector4i(0,-11,-1,1)] = [Facilities.TV,1]
	layout[Vector4i(0,-10,-3,editor.RUG_LAYER)] = ["Blue medallion rug",0,Vector2i(4,4)]
	layout[Vector4i(0,-11,0,1)] = ["Record cabinet",1]
	layout[Vector4i(0,-9,-3,5)] = ["The Pond Tones band poster",0]
	layout[Vector4i(0,-6,1,3)] = ["Window",0,["Wall","Wall"]]
	# Enclose the six laundry tiles beside the entrance.
	for x in [-5,-4]:
		layout[Vector4i(0,x,1,3)] = ["Wall",0]
		for z in [1,2,3]:
			layout[Vector4i(0,x,z,0)] = ["Tile floor",0]
	for z in [1,2,3]:
		layout[Vector4i(0,-3,z,2)] = ["Door" if z == 2 else "Wall",0]
	var cottage := editor.designate(Facilities.HOME,STARTER_COTTAGE,layout)
	if cottage.is_empty():
		return ""
	for piece in [
		[Facilities.FERN,Vector2i(-6,3)],["Bench",Vector2i(1,4),2],["Crosswalk",Vector2i(1,7)],
		[Facilities.DRINKING_FOUNTAIN,Vector2i(3,4)],
	]:
		editor.tool = piece[0]
		editor.turns = piece[2] if piece.size() == 3 else 0
		editor.aim(editor.center(piece[1]))
		editor.commit()
		var layer := 0 if piece[0] == "Crosswalk" else 1
		if editor.pieces.get(Vector4i(0,piece[1].x,piece[1].y,layer),[""])[0] != piece[0]:
			return ""
	var garden := {
		"Path":[Vector2i(0,3),Vector2i(1,3),Vector2i(2,3),
			Vector2i(3,3),Vector2i(4,3),Vector2i(5,3),Vector2i(5,4)],
		editor.MEADOW_STONES:[Vector2i(0,5),Vector2i(2,2)],
		editor.FLOWER_VERGE:[Vector2i(-1,3)],
		"Water":[Vector2i(0,1),Vector2i(1,1),Vector2i(0,2),Vector2i(1,2)],
		"Cherry blossom":[Vector2i(-6,2),Vector2i(1,0)],
		editor.Landscape.ORANGE_TREE:[Vector2i(5,1)],
		"Lily fountain":[Vector2i(2,1)],
		"Daisy border":[Vector2i(-5,4),Vector2i(-1,2),Vector2i(0,0)],
		"Lavender bed":[Vector2i(-2,4),Vector2i(-1,1)],
		"Tulip planter":[Vector2i(3,2)],
		"Wildflower patch":[Vector2i(4,0)],
		"Clipped hedge":[Vector2i(2,0),Vector2i(3,0)],
		"Birdhouse":[Vector2i(4,2)],
		"Garden lantern":[Vector2i(-6,4),Vector2i(5,2)],
		"Capybara statue":[Vector2i(4,4)],
	}
	var landscaped := editor.pieces.duplicate()
	landscaped[Vector4i(0,bounds.position.x+1,bounds.end.y,5)] = [editor.Cottage.LIGHTS[0],0]
	for item_name: String in garden:
		var layer := 0 if item_name in editor.OUTDOOR_PATHS + ["Water"] else 1
		for cell: Vector2i in garden[item_name]:
			var item := [item_name,0]
			if item_name == editor.Landscape.ORANGE_TREE:
				item.append(editor.new_piece_id())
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
	town_focus = editor.center(Vector2i(-1,3))
	town_orbit_tilt = deg_to_rad(-6.0)
	zoom = 11.0
	wardrobe.set_value("tutorial","bean_home_pending",true)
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
	var shape: Variant = wardrobe.get_value(id,"body_shape",false)
	# Migrate the old named Cream swatch while allowing that exact custom colour.
	if not shape is Vector2 and Color(coat) == Color("f4e5cb"):
		coat = Resident.COATS["Cream"]
	resident.assemble(label,coat,"",Vector2i(clothes,extra),child)
	resident.wear_cape(_wardrobe_choice(wardrobe,id,"cape",resident.cape,Resident.CAPE_CHOICES.size()))
	var pattern := _wardrobe_choice(wardrobe,id,"fur_pattern",0,Resident.FUR_PATTERNS.size())
	var accents: Variant = wardrobe.get_value(id,"fur_accents",false)
	resident.set_fur_pattern(pattern,accents if accents is PackedColorArray and accents.size() == 2
		else PackedColorArray(Resident.DEFAULT_FUR_ACCENTS))
	var shoes := _wardrobe_choice(wardrobe,id,"shoes",Resident.Shoes.BARE,Resident.Shoes.STYLES.size())
	var charms: Variant = wardrobe.get_value(id,"croc_charms",Vector3i.ZERO)
	resident.wear_shoes(shoes,charms if charms is Vector3i else Vector3i.ZERO)
	if shape is Vector2:
		resident.set_body_shape(shape)
	resident.set_scenario_outfits(wardrobe.get_value(id,"scenario_outfits",{}))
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

func _create_resident(bed: String, label: String, coat: String, clothes: int, extra: int, child := false,
		body_shape := Vector2.ONE, expression := 0, shoes := 0, croc_charms := Vector3i.ZERO,
		fur_pattern := 0, fur_accents: PackedColorArray = PackedColorArray(Resident.DEFAULT_FUR_ACCENTS), cape := 0,
		scenario_outfits := {}, fitting_booth := {}) -> void:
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
	if not fitting_booth.is_empty():
		for scenario: String in Resident.OUTFIT_SCENARIOS:
			scenario_outfits[scenario] = home.Routine.ClothesVisit.outfit_trials(scenario,id).back()
		clothes = scenario_outfits["Casual"]
		scenario_outfits.erase("Casual")
	# Save the bed first so a published resident always has a reservation on reload.
	if not home.save_state({id:bed}):
		hud.creator_error.text = "Could not save the bed assignment."
		return
	wardrobe.set_value(id,"name",label)
	wardrobe.set_value(id,"coat",coat)
	wardrobe.set_value(id,"fur_pattern",fur_pattern)
	wardrobe.set_value(id,"fur_accents",fur_accents)
	wardrobe.set_value(id,"clothes",clothes)
	wardrobe.set_value(id,"scenario_outfits",scenario_outfits)
	wardrobe.set_value(id,"extra",extra)
	wardrobe.set_value(id,"child",child)
	wardrobe.set_value(id,"body_shape",body_shape)
	wardrobe.set_value(id,"expression",expression)
	wardrobe.set_value(id,"cape",cape)
	wardrobe.set_value(id,"shoes",shoes)
	wardrobe.set_value(id,"croc_charms",croc_charms)
	var changed_colours := _changed_fur_accents(fur_pattern,fur_accents,PackedColorArray(Resident.DEFAULT_FUR_ACCENTS))
	changed_colours.append(Color(coat))
	if not _write_appearance(changed_colours):
		wardrobe.erase_section(id)
		home.save_state()
		hud.creator_error.text = "Could not save the new capybara."
		return
	var at := _custom_spawn() if fitting_booth.is_empty() else editor.center(fitting_booth.at)
	var resident := _spawn_resident(id,label,coat,Vector2i.ZERO,child,at)
	if not fitting_booth.is_empty():
		var booth: Node3D = editor.nodes[fitting_booth.key]
		fitting_arrivals[resident] = {"fixture":booth,"time":0.0}
		booth.set_meta("move_in_arrival",true)
		resident.visual.hide()
	home.register_resident(resident)
	home.add_resident(resident,bed)
	hud.add_resident(resident,residents.size()-1)
	hud.creator.hide()
	if building:
		_build_action("Done")
	pick_resident(resident)
	set_view(View.TOWN if fitting_booth.is_empty() else View.FOLLOW)
	capybara_created.emit()

func _random_resident_booth() -> Dictionary:
	if not wardrobe_readable or shared_guest:
		return {}
	for id: String in home.graph.structure_rooms:
		if home.facility_type(id) != Facilities.CLOTHES_SHOP or not editor.venue_gaps(id).is_empty():
			continue
		var room = home.graph.structure_rooms[id]
		if room.fitting.is_empty() or not home.graph.room_problem(room,Facilities.CLOTHES_SHOP).is_empty():
			continue
		var booth: Dictionary = room.fitting.booth
		if not editor.nodes[booth.key].has_meta("move_in_arrival") and not home.routines.values().any(
				func(routine): return routine.visit_id == id and routine.fitting != null):
			return booth
	return {}

func _create_random_resident(bed: String) -> void:
	var booth := _random_resident_booth()
	if booth.is_empty():
		hud.creator_error.text = "A reachable Clothes shop fitting booth must be free."
		return
	hud._random_creator_name()
	var coat: String = Resident.COATS.values().pick_random()
	_create_resident(bed,hud.creator_name.text,coat,0,0,randf() < .25,
		Vector2(randf_range(.90,1.10),randf_range(.90,1.10)),randi_range(0,Resident.EXPRESSIONS.size()-1),
		0,Vector3i.ZERO,randi_range(0,3),PackedColorArray(Resident.DEFAULT_FUR_ACCENTS),0,{},booth)

func _outfit_shop(resident: Resident) -> String:
	if not wardrobe_readable:
		return ""
	var nearest := INF
	var shop := ""
	for id: String in home.graph.structure_rooms:
		if not _can_shop_for_outfits(id,resident):
			continue
		var room = home.graph.structure_rooms[id]
		var distance := resident.position.distance_squared_to(editor.center(room.fitting.booth.at))
		if distance < nearest:
			nearest = distance
			shop = id
	return shop

func _can_shop_for_outfits(id: String, resident: Resident) -> bool:
	if not wardrobe_readable or resident == null or home.facility_type(id) != Facilities.CLOTHES_SHOP or not home.can_visit(id,resident):
		return false
	return (home.Routine.FACILITY+id not in home.routines[resident].queue
		and not home.visit_slot(id,resident).is_empty())

func _send_outfit_shopper() -> void:
	if view != View.DRESS or selected == null:
		return
	var shop := _outfit_shop(selected)
	if shop.is_empty() or not (_shared_request(selected,"outfit_shop",shop) or home.routines[selected].shop_for_outfits(shop)):
		hud.creator_error.text = "Choose a resident who can visit an open Clothes shop."
		return
	set_view(View.FOLLOW)

func _save_shopped_outfits(resident: Resident, outfits: Dictionary) -> bool:
	var id := resident.resident_id
	var scenarios := outfits.duplicate()
	var casual: int = scenarios["Casual"]
	scenarios.erase("Casual")
	var previous := {}
	for key in ["scenario_outfits","clothes"]:
		if wardrobe.has_section_key(id,key):
			previous[key] = wardrobe.get_value(id,key)
	wardrobe.set_value(id,"scenario_outfits",scenarios)
	wardrobe.set_value(id,"clothes",casual)
	if not _write_wardrobe():
		for key in ["scenario_outfits","clothes"]:
			if previous.has(key):
				wardrobe.set_value(id,key,previous[key])
			else:
				wardrobe.erase_section_key(id,key)
		return false
	resident.set_scenario_outfits(scenarios)
	resident.wear(false,casual)
	return true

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
	hud.open_creator(taken_names,bed,Vector2i(key.y,key.z),not _random_resident_booth().is_empty())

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
	if which == "Outdoors" and structure_type not in Facilities.OUTDOOR_VENUES + [Facilities.OUTDOORS]:
		return [editor.GARDEN_LANTERN] + Facilities.BENCHES if build_story == 0 else []
	if structure_type == editor.BLANK_ROOM and which not in ["Floor","Walls"]:
		return editor.LIFTS if which == "Appliances" and editor.multi_story_building_enabled else []
	if which == "Signs":
		var venue: String = editor.Signs.FISHING_POND if structure_type == Facilities.OUTDOORS else structure_type
		var options: Array = editor.EntranceSigns.options_by_venue.get(venue,[])
		if venue == Facilities.HOME and editor.multi_story_building_enabled:
			options = options + editor.EntranceSigns.options_by_venue[editor.APARTMENTS]
		var placards := options.map(func(option): return option + editor.EntranceSigns.PLACARD_SUFFIX)
		if build_story > 0:
			return placards + editor.Signs.WALL_CUSTOM
		return options + placards + editor.Signs.CUSTOM
	if which == "Required":
		if structure_type not in Facilities.TYPES:
			return []
		if structure_type == Facilities.PLAYGROUND:
			return [Facilities.PLAY_EQUIPMENT_REQUIREMENT]
		return Facilities.TYPES[structure_type].fixtures
	if which == "Christmas" and (structure_type == Facilities.FARM or not editor.christmas_unlocked or not editor.christmas_season or build_story > 0):
		return []
	if structure_type in Facilities.OUTDOOR_VENUES + [Facilities.OUTDOORS]:
		match which:
			"Floor":
				var surfaces: Array = editor.OUTDOOR_SURFACES.keys()
				if structure_type == Facilities.FARM:
					return ["Dirt","Concrete"] + surfaces.filter(func(item): return item not in ["Dirt","Concrete"])
				return surfaces
			"Walls":
				return editor.FARM_EDGES
			"Facilities":
				var venue: Dictionary = Facilities.TYPES.get(structure_type,{})
				var extras: Array = venue.get("furniture",[])
				return venue.get("fixtures",[]) + extras + Facilities.BENCHES + [Facilities.DRINKING_FOUNTAIN,Facilities.SIDE_TABLE] + Facilities.BINS + editor.Toys.ITEMS
			"Outdoors","Christmas":
				return editor.CATALOG[which]
			"Street":
				return editor.CATALOG[which] if structure_type == Facilities.OUTDOORS else []
		return []
	if which in ["Facilities","Outdoors","Street"]:
		return []
	var options: Array = editor.CATALOG.get(which,[])
	if build_story > 0 and which == "Floor":
		return options.filter(func(item): return item not in editor.OUTDOOR_SURFACES)
	if which == "Walls":
		return options.filter(func(item):
			return (item != Facilities.ROLLER_DOOR or structure_type == Facilities.RECYCLING) \
				and (item not in Facilities.CLINIC_WALL_DECOR or structure_type == "Doctor") \
				and (item not in editor.MAKEUP_POSTERS or structure_type == Facilities.MAKEUP) \
				and (item not in editor.MOVIE_POSTERS or structure_type == Facilities.CINEMA) \
				and (item not in editor.CAFE_POSTERS or structure_type == Facilities.CAFE) \
				and (item not in editor.HOME_POSTERS or structure_type == Facilities.HOME))
	if which not in ["Furniture","Appliances"]:
		return options
	if structure_type not in Facilities.TYPES:
		return []
	var data: Dictionary = Facilities.TYPES[structure_type]
	var allowed: Array = data.fixtures + data.get("furniture",[]) + [Facilities.FERN,Facilities.CINEMA_BIN,Facilities.SIDE_TABLE] + editor.Toys.ITEMS
	if which == "Appliances" and editor.multi_story_building_enabled:
		allowed += editor.LIFTS
	if structure_type not in Facilities.OUTDOOR_VENUES:
		allowed += editor.LIGHTING
	if structure_type == Facilities.SUSHI:
		allowed.append_array(Facilities.TRACK)
	var available := options.filter(func(item): return Facilities.fixture_kind(item) in allowed)
	if structure_type == Facilities.CAFE:
		var standard := "Fridge" if which == "Appliances" else "Chair"
		var style := Facilities.GLASS_DOOR_FRIDGE if which == "Appliances" else Facilities.BISTRO_CHAIR
		available.erase(style)
		available.insert(available.find(standard),style)
	if structure_type == Facilities.HOME:
		return available
	var venue_group := "Venue equipment" if which == "Appliances" else "Other furniture"
	var venue_items: Array = editor.BUILD_GROUPS[which][venue_group]
	return available.filter(func(item): return item in venue_items) \
		+ available.filter(func(item): return item not in venue_items)

func _refresh_build_catalog_options() -> void:
	hud.catalog_choices.clear()
	for kind: String in editor.CATALOG:
		var options := build_options(kind)
		if not options.is_empty():
			hud.catalog_choices[kind] = options
	hud.catalog_areas = _build_catalog_areas(hud.catalog_choices)
	hud.catalog_venue_name = structure_type

func _build_catalog_areas(options: Dictionary) -> Dictionary:
	var outdoor := structure_type in Facilities.OUTDOOR_VENUES + [Facilities.OUTDOORS]
	var exterior: Array = []
	for kind: String in options:
		if kind in ["Required","Christmas"]:
			continue
		for item: String in options[kind]:
			if outdoor or item in editor.EXTERIOR_WALL_FINISHES + editor.EXTERIOR_DOORS + editor.WINDOWS \
					+ editor.EXTERIOR_LIGHTS + editor.OUTDOOR_PATHS + editor.TERRAIN + Facilities.BENCHES or (kind == "Signs" and item not in editor.Signs.WALL_CUSTOM):
				if item not in exterior:
					exterior.append(item)
	if structure_type == Facilities.HOME:
		var seating: Array = ["Table","Chair"] + Facilities.TABLE_VARIANTS + Facilities.CHAIR_VARIANTS
		return {
			"All rooms": [],
			"Exterior": exterior,
			"Kitchen": editor.KITCHEN + Facilities.BINS + Facilities.COUNTERS + seating + editor.TILE_FLOORS + editor.TILED_WALLS,
			"Bathroom": Facilities.BATHTUBS + Facilities.VANITIES + ["Mirror",Facilities.LAUNDRY_BASKET]
				+ editor.TILE_FLOORS + editor.TILED_WALLS,
			"Lounge": Facilities.COUCHES + Facilities.TVS + seating + [Facilities.SIDE_TABLE] + editor.DECOR
				+ editor.LIGHTING + Facilities.RUG_STYLES + editor.WOOD_FLOORS + editor.SOFT_FLOORS + editor.Toys.ITEMS
				+ editor.HOME_POSTERS,
			"Bedroom": editor.BEDROOM + [Facilities.SIDE_TABLE,"Mirror"] + Facilities.LAMPS
				+ Facilities.RUG_STYLES + editor.SOFT_FLOORS + editor.PATTERNS + editor.Toys.ITEMS + editor.HOME_POSTERS,
			"Laundry": Facilities.LAUNDRY_FIXTURES + Facilities.WARDROBES + editor.UTILITY_FLOORS + editor.TILE_FLOORS,
		}
	var areas := {"All areas": [],"Exterior": exterior}
	var venue: Dictionary = Facilities.TYPES.get(structure_type,{})
	var shared_families := ["Fridge","Chair","Table",Facilities.SIDE_TABLE,"Mirror",Facilities.CINEMA_BIN,
		"Bench",Facilities.DRINKING_FOUNTAIN,Facilities.FERN]
	var venue_families: Array = venue.get("fixtures",[]) + venue.get("furniture",[])
	var venue_extras: Array = {
		Facilities.SUSHI: Facilities.TRACK,
		Facilities.CAFE: editor.CAFE_POSTERS + editor.Signs.CHALK_BOARDS,
		Facilities.CINEMA: editor.MOVIE_POSTERS,
		"Doctor": Facilities.CLINIC_WALL_DECOR,
		Facilities.MAKEUP: editor.MAKEUP_POSTERS,
		Facilities.RECYCLING: [Facilities.ROLLER_DOOR],
	}.get(structure_type,[])
	var specialised: Array = []
	var shared: Array = []
	for kind: String in options:
		if kind in ["Required","Christmas"]:
			continue
		for item: String in options[kind]:
			var family := Facilities.fixture_kind(item)
			var venue_item := (family in venue_families and family not in shared_families) or item in venue_extras \
				or (kind == "Signs" and not venue.is_empty() and item not in editor.Signs.CUSTOM)
			if venue_item and item not in specialised:
				specialised.append(item)
			elif not venue_item and item not in editor.EXTERIOR_LIGHTS and item not in shared:
				shared.append(item)
	if not specialised.is_empty():
		areas["Venue items"] = specialised
	if structure_type == Facilities.CAFE:
		areas["Service counter"] = [Facilities.ESPRESSO_MACHINE,Facilities.CAKE_DISPLAY,"Register",editor.Signs.CHALKBOARD] + Facilities.BINS + Facilities.FRIDGES
		areas["Seating"] = Facilities.CAFE_TABLES + ["Chair"] + Facilities.CHAIR_VARIANTS + editor.CAFE_POSTERS
	elif structure_type == Facilities.CINEMA:
		areas["Screening room"] = ["Movie screen","Cinema seat"] + editor.MOVIE_POSTERS
		areas["Concessions"] = [Facilities.CINEMA_SNACK_STAND,"Ticket counter"] + Facilities.BINS
	if not specialised.is_empty() and not shared.is_empty():
		areas["Shared items"] = shared
	return areas

func _build_palette_options(which: String) -> Array:
	if which != "Required":
		return build_options(which)
	var available := build_options("Appliances") + build_options("Furniture") + build_options("Facilities")
	if not required_fixture.is_empty():
		return _required_item_options(required_fixture,available)
	var palette_options := []
	for fixture: String in build_options("Required"):
		var items := _required_item_options(fixture,available)
		if not items.is_empty():
			palette_options.append(items[0] if items.size() == 1 else HUD.REQUIREMENT_PREFIX + fixture)
	return palette_options

func _required_item_options(fixture: String, available: Array) -> Array:
	return available.filter(func(item: String):
		return Facilities.fixture_kind(item) == fixture \
			or (fixture == "Fridge" and structure_type == Facilities.GROCERY and item == Facilities.GLASS_FRIDGE) \
			or (fixture == "Sushi belt" and item in Facilities.TRACK) \
			or (fixture == Facilities.PLAY_EQUIPMENT_REQUIREMENT and item in Facilities.PLAY_EQUIPMENT))

func set_build_story(story: int) -> void:
	var ground_only := structure_type in Facilities.OUTDOOR_VENUES + [Facilities.OUTDOORS,Facilities.RECYCLING]
	build_story = 0 if ground_only else clampi(story,0,editor.MAX_STORIES-1)
	editor.cancel()
	finish_key = editor.NONE
	pressed_piece = editor.NONE
	selected_build_piece = editor.NONE
	editor.grid.position.y = build_story*editor.STORY_HEIGHT
	town_focus.y = editor.grid.position.y
	hud.story_label.text = "Story %d" % (build_story+1)
	hud.story_down.disabled = build_story == 0
	hud.story_up.disabled = ground_only or build_story == editor.MAX_STORIES-1
	_refresh_build_catalog_options()
	editor.show_story(build_story)
	_refresh_venue_guide()
	_update_camera()

func _prepare_next_story() -> bool:
	if build_story == editor.MAX_STORIES-1 or structure_type in Facilities.OUTDOOR_VENUES + [Facilities.OUTDOORS,Facilities.RECYCLING]:
		return false
	var scoped := _has_edit_scope()
	for tile: Vector2i in editor.roof_at(build_story):
		if not scoped or _structure_edit_owner(tile) == structure_id:
			return true
	var message := "Finish this shape to build another story above it."
	if category == "Shape":
		_show_shape_tools(message)
	else:
		hud.build_status.text = message
	return false

func _show_structure_picker(open: bool) -> void:
	if open:
		hud.show_type_picker(editor,choosing_room_type)
	else:
		choosing_room_type = false
	hud.type_panel.visible = open
	if category == "Shape":
		if open or not room_assignment_type.is_empty():
			hud.hide_build_prompt()
		else:
			_show_shape_tools()
	_update_build_checklist()

func _update_build_checklist() -> bool:
	hud.relink_area.visible = _has_edit_scope() and _indoor_structure() and category != "Shape" \
		and entrance_step.is_empty() and not hud.type_panel.visible and venue_edit_mode.is_empty() and not _building_intro_home()
	hud.relink_area.disabled = not editor.save_ok
	if category == "Shape" or not entrance_step.is_empty() or hud.type_panel.visible or structure_type not in Facilities.TYPES:
		hud.checklist_panel.hide()
		return false
	var lines := home.building_checklist(structure_id,structure_type,build_story)
	var gaps := editor.venue_gaps(structure_id)
	hud.repair_boundary.visible = not gaps.is_empty() and venue_edit_mode.is_empty()
	hud.repair_boundary.disabled = not editor.save_ok
	hud.confirm_relink.visible = venue_edit_mode == "Relink area"
	hud.confirm_relink.disabled = relink_tiles.is_empty() or not editor.save_ok
	hud.cancel_venue_edit.visible = not venue_edit_mode.is_empty()
	if not venue_edit_mode.is_empty():
		hud.checklist_panel.show()
		if venue_edit_mode == "Repair boundary":
			hud.show_checklist(["Tap an orange gap to restore its original boundary."])
		elif relink_tiles.is_empty():
			hud.show_checklist(["Tap the new area. The venue keeps its staff and settings."])
		else:
			hud.show_checklist(["Review the highlighted area, then confirm the relink."])
		return false
	if not gaps.is_empty():
		lines = ["! Needs repair · %d boundary %s" % [gaps.size(),"gap" if gaps.size() == 1 else "gaps"],
			"Restore the orange gaps or relink this venue to a rebuilt area."]
	var complete := not structure_id.is_empty() and not lines.any(func(line: String):
		return line.begins_with("○") or line.begins_with("!"))
	keep_completed_checklist = keep_completed_checklist or not complete
	hud.checklist_panel.visible = keep_completed_checklist
	if keep_completed_checklist:
		if complete:
			lines.append("✓ All requirements met")
		hud.show_checklist(lines)
	return complete

func use_structure(type: String, id := "", just_built := false, story := -1, opening_existing := false) -> void:
	entrance_step = ""
	shape_draft.hide()
	build_preview_cell = null
	template = ""
	category = ""
	required_fixture = ""
	venue_edit_mode = ""
	relink_tiles.clear()
	var previous_id := structure_id
	if opening_existing or structure_type != type or previous_id != id:
		hud.reset_catalog_browse()
	structure_type = type
	structure_id = id
	if previous_id != id:
		_refresh_room_lighting()
	keep_completed_checklist = just_built
	placement_category = ""
	hud.outdoor_build = type in Facilities.OUTDOOR_VENUES + [Facilities.OUTDOORS]
	if editor.structures.has(id):
		set_build_story(editor.story_of(editor.structures[id].cell) if story < 0 else story)
	elif type in Facilities.OUTDOOR_VENUES + [Facilities.OUTDOORS,Facilities.RECYCLING]:
		set_build_story(0)
	else:
		hud.story_up.disabled = build_story == editor.MAX_STORIES-1
	_refresh_build_catalog_options()
	hud.type_panel.hide()
	var requirements_met := _update_build_checklist()
	var show_required := opening_existing and not requirements_met and hud.catalog_choices.has("Required")
	hud.template_button.visible = editor.furnished_templates_enabled and type in Facilities.TYPES and id.is_empty()
	hud.template_button.text = "Use template" if hud.outdoor_build else "Furnished template"
	hud.redraw_button.visible = _uses_shape() and not id.is_empty()
	hud.manage_button.visible = not id.is_empty() and not _building_intro_home()
	hud.build_title.text = type
	_refresh_venue_guide()
	if not editor.venue_gaps(id).is_empty():
		_build_action("Required" if show_required else "Walls")
		hud.build_status.text = "Choose Repair boundary to restore the highlighted gaps"
		return
	if _uses_shape() and editor.building_shape(id,build_story).is_empty():
		_start_shape()
		if editor.furnished_templates_enabled and type in [Facilities.RECYCLING,Facilities.BUS_DEPOT] and id.is_empty():
			_start_furnished(type)
		return
	if _activate_sampled_tool():
		return
	if show_required:
		_build_action("Required")
	elif type in Facilities.OUTDOOR_VENUES and type != Facilities.FARM:
		_build_action("Facilities",true,opening_existing)
	elif type == Facilities.OUTDOORS:
		_build_action("Outdoors")
	else:
		_build_action("Floor",true,opening_existing)

func _uses_shape() -> bool:
	return _indoor_structure() or structure_type in Facilities.OUTDOOR_VENUES

func _indoor_structure() -> bool:
	return structure_type == editor.BLANK_ROOM or (structure_type in Facilities.TYPES and structure_type not in Facilities.OUTDOOR_VENUES)

func _start_shape() -> void:
	_close_furniture()
	editor.cancel()
	editor.tool = ""
	editor.filling = false
	selected_build_piece = editor.NONE
	pressed_piece = editor.NONE
	finish_key = editor.NONE
	placement_category = ""
	category = "Shape"
	template = ""
	room_assignment_type = ""
	last_shape_stroke = Rect2i()
	shape_removal_count = 0
	shape_draft.start(editor.building_shape(structure_id,build_story))
	if _drawing_intro_home():
		var tiles := editor.rectangle_tiles(Rect2i(INTRO_HOME_SITE,Vector2i(4,3)))
		intro_site_clear = editor.shape_changes("",tiles,0,Facilities.HOME).error.is_empty()
		if intro_site_clear:
			town_focus = editor.center(INTRO_HOME_SITE+Vector2i.ONE)
			_update_camera()
	_refresh_venue_guide()
	_show_shape_tools()

func _show_shape_tools(message := "") -> void:
	var has_tiles := not shape_draft.tiles.is_empty()
	var edited := shape_draft.tiles != shape_draft.original
	var furnished := not template.is_empty()
	var outdoor := structure_type in Facilities.OUTDOOR_VENUES
	var starter := structure_id.is_empty() and build_story == 0 and not outdoor
	var warning := ""
	if shape_removal_count > 0:
		var quantity := "%d item%s" % [shape_removal_count,"" if shape_removal_count == 1 else "s"]
		warning = "Saving will remove %s." % quantity
	hud.shape_buttons["Use shape"].text = "Save area" if outdoor else "Save shape"
	hud.show_shape_tools("Pan" if shape_draft.panning else shape_draft.brush,has_tiles,not shape_draft.history.is_empty(),
		has_tiles and edited and editor.save_ok,furnished)
	if template == editor.APARTMENTS:
		hud.shape_buttons["Cancel shape"].text = "Back"
	hud.template_button.visible = editor.furnished_templates_enabled and not furnished and structure_id.is_empty() and structure_type in Facilities.TYPES \
		and not _drawing_intro_home()
	hud.template_button.disabled = edited
	hud.type_button.disabled = edited
	hud.done_building.disabled = edited
	hud.story_up.disabled = edited or outdoor or structure_type == Facilities.RECYCLING \
		or template == editor.APARTMENTS or build_story == editor.MAX_STORIES-1
	hud.story_down.disabled = edited or build_story == 0
	hud.checklist_panel.hide()
	if hud.type_panel.visible or not room_assignment_type.is_empty():
		return
	var heading := "Draw shape" if shape_draft.original.is_empty() else "Redraw shape"
	if furnished:
		heading = "Place template"
	elif outdoor:
		heading = "Draw area" if shape_draft.original.is_empty() else "Redraw area"
	if message.is_empty():
		var minimum := editor.shape_minimum(structure_type,build_story)
		if shape_draft.panning:
			message = "Drag to look around. Select Pan again to keep building."
		elif furnished:
			if template == Facilities.RECYCLING:
				message = "Leave one sidewalk tile between the garage and a straight road."
			elif template == Facilities.BUS_DEPOT:
				message = "Choose a 3 × 3 site along a straight road with room to park behind the sidewalk."
			elif template == editor.APARTMENTS:
				message = "Place two furnished homes, one per story. Rotate to face the sidewalk."
			else:
				message = "Choose clear tiles for the furnished %s." % template.to_lower()
			message += " Tap to preview, then tap the same tile to place." if touch_layout else " Click to place."
		elif not has_tiles and structure_type == Facilities.BUS_DEPOT:
			message = "Draw a 3 × 3 area beside the sidewalk on a straight road, with room to park behind the sidewalk."
		elif not has_tiles and structure_type == Facilities.RECYCLING:
			message = "Draw a 4 × 3 rectangle beside the sidewalk on a straight road. Add a road-facing Roller door after saving the shape."
		elif not has_tiles and minimum != Vector2i.ZERO:
			message = "Tap for a %d × %d rectangle, or drag to draw a larger shape." % [minimum.x,minimum.y]
		elif not has_tiles:
			message = "Tap for a rectangle, or drag to draw the outdoor area." if outdoor else "Tap for a rectangle, or drag to draw."
		elif shape_draft.brush == "Trim space":
			message = "Tap or drag along an edge to trim."
		else:
			message = "Tap or drag to add space. Choose Trim space to cut a corner."
	hud.show_build_prompt(heading,message,1 if starter and not furnished else 0,warning)

func _shape_stroke(start: Vector2, end: Vector2, tap: bool, released: bool) -> void:
	if shape_draft.panning:
		return
	var trimming := shape_draft.brush == "Trim space" or mouse_button == MOUSE_BUTTON_RIGHT
	if trimming and shape_draft.tiles.is_empty():
		return
	var first := editor.cell_at(_ground(start))
	var last := editor.cell_at(_ground(end))
	var stroke := Rect2i(first,last-first)
	if not released and last_shape_stroke == stroke and last_shape_stroke != Rect2i():
		return
	last_shape_stroke = Rect2i() if released else stroke
	if not editor.story_bounds(build_story).has_point(first) or not editor.story_bounds(build_story).has_point(last):
		shape_draft.display(shape_draft.tiles)
		_show_shape_tools("Draw inside the island grid.")
		return
	var candidate := shape_draft.stroke(first,last,tap,editor.template_size(structure_type,build_story),trimming)
	var changes := editor.shape_changes(structure_id,candidate,build_story,structure_type)
	var problem: String = changes.error
	if released:
		if problem.is_empty():
			shape_draft.accept(candidate)
			shape_removal_count = changes.removal_count
		shape_draft.display(shape_draft.tiles)
		_show_shape_tools(problem)
	else:
		shape_draft.display(candidate,problem.is_empty())
		_show_shape_tools(problem if not problem.is_empty() else "%d tiles · Lift to finish drawing." % candidate.size())

func _shape_action(action: String) -> bool:
	if action == "Redraw shape" and building and _uses_shape():
		_start_shape()
		return true
	if category != "Shape":
		return false
	match action:
		"Pan":
			shape_draft.panning = not shape_draft.panning
			_show_shape_tools()
		"Add space","Trim space":
			shape_draft.panning = false
			shape_draft.brush = action
			_show_shape_tools()
		"Undo shape":
			shape_draft.undo()
			shape_removal_count = editor.shape_changes(structure_id,shape_draft.tiles,build_story,structure_type).removal_count
			if shape_draft.tiles.is_empty():
				shape_draft.brush = "Add space"
			_show_shape_tools()
		"Use shape":
			if shape_draft.tiles.is_empty() or shape_draft.tiles == shape_draft.original:
				return true
			var outdoor := structure_type in Facilities.OUTDOOR_VENUES
			var choose_door := structure_id.is_empty() and build_story == 0 and not outdoor
			var id := editor.commit_outdoor_shape(structure_type,structure_id,shape_draft.tiles) if outdoor else \
				editor.commit_building_shape(structure_type,structure_id,shape_draft.tiles,build_story,not choose_door,shape_removal_count)
			if id.is_empty():
				var changes := editor.shape_changes(structure_id,shape_draft.tiles,build_story,structure_type)
				shape_removal_count = changes.removal_count if changes.error.is_empty() else 0
				_show_shape_tools(editor.status)
			else:
				use_structure(structure_type,id,true,build_story)
				if choose_door:
					_start_entrance()
					return true
				if outdoor:
					hud.build_status.text = "Area saved. Add equipment and leave a clear way in."
					return true
				hud.build_status.text = "Shape saved. Choose Structure type to give this room a purpose." if structure_type == editor.BLANK_ROOM else "Your walls and floor are ready. Choose a finish or add furniture."
		"Cancel shape":
			if template == editor.APARTMENTS:
				use_structure(Facilities.OUTDOORS)
				_show_structure_picker(true)
			elif not template.is_empty():
				template = ""
				hud.build_title.text = structure_type
				shape_draft.display(shape_draft.tiles)
				_show_shape_tools()
			elif structure_id.is_empty() or (shape_draft.original.is_empty() and editor.story_of(editor.structures[structure_id].cell) == build_story):
				use_structure(Facilities.OUTDOORS)
				_show_structure_picker(true)
			else:
				use_structure(structure_type,structure_id,false,build_story if not shape_draft.original.is_empty() else -1)
		"Template":
			if structure_id.is_empty() and structure_type in Facilities.TYPES and not _drawing_intro_home():
				_start_furnished(structure_type)
		"Rotate":
			if not template.is_empty():
				_rotate_furnished()
		"Previous story","Next story":
			return template == editor.APARTMENTS or shape_draft.tiles != shape_draft.original
		"Choose structure","Assign room type","Done","Build":
			return false
		_:
			return not action.begins_with("Type:")
	return true

func _start_entrance() -> void:
	var tiles := editor.building_shape(structure_id,0)
	entrance_doorways = editor.shape_doorways(tiles,editor.venue_outline(tiles))
	entrance_step = "Door"
	for edge: Vector4i in entrance_doorways:
		if editor.pieces.get(edge,[""])[0] in editor.Cottage.DOORS:
			doorstep = entrance_doorways[edge]
			entrance_step = "Path"
			break
	entrance_panning = false
	_show_entrance_step()

func _show_entrance_step() -> void:
	editor.cancel()
	editor.tool = entrance_step
	editor.turns = 0
	hud.hide_build_catalog()
	hud.hide_shape_tools()
	hud.checklist_panel.hide()
	hud.type_button.disabled = true
	hud.story_down.disabled = true
	hud.story_up.disabled = true
	hud.path_later.visible = entrance_step == "Path"
	hud.edit_buttons["Undo"].visible = entrance_step == "Door"
	hud.show_pan_active(entrance_panning)
	_refresh_venue_guide()
	if entrance_step == "Path":
		build_preview_cell = null
		shape_draft.start({doorstep:true})
	_show_entrance_prompt()

func _show_entrance_prompt(message := "") -> void:
	var placing_door := entrance_step == "Door"
	if message.is_empty():
		if entrance_panning:
			message = "Drag to look around. Tap Pan again to build."
		elif placing_door:
			message = "Tap a blue wall edge for your front door."
		elif editor.sidewalks.is_empty():
			message = "Tap open ground to lay your path."
		else:
			message = "Tap a sidewalk to connect your door."
	var step := 0 if entrance_doorways.is_empty() else (2 if placing_door else 3)
	hud.show_build_prompt("Place door" if placing_door else "Connect path",message,step)

func _finish_entrance() -> void:
	entrance_step = ""
	use_structure(structure_type,structure_id,true,build_story)
	if not build_options("Required").is_empty():
		_build_action("Required")
	elif structure_type == editor.BLANK_ROOM:
		hud.build_status.text = "Choose Structure type to give this room a purpose."

func _aim_entrance_door(at: Vector2) -> void:
	editor.reset_preview()
	var edge := editor.NONE
	var best_distance := 12.0
	for candidate: Vector4i in entrance_doorways:
		var middle := editor.venue_edge_point(candidate)
		var along := (Vector3.BACK if candidate.w == 2 else Vector3.RIGHT)*editor.STEP*.48
		var first := camera.unproject_position(middle-along)
		var last := camera.unproject_position(middle+along)
		var distance := at.distance_to(Geometry2D.get_closest_point_to_segment(at,first,last))
		if distance < best_distance:
			best_distance = distance
			edge = candidate
	if edge == editor.NONE:
		edge = editor.pick(camera,at,build_story)
	if entrance_doorways.has(edge) and editor.can_place_opening(edge):
		editor.aim_opening(edge)

func _place_entrance(at: Vector2) -> void:
	if entrance_panning:
		return
	if entrance_step == "Door":
		_aim_entrance_door(at)
		var edge := editor.target
		if edge == editor.NONE:
			_show_entrance_prompt("Choose one of the blue wall edges.")
			return
		editor.commit()
		if editor.pieces.get(edge,[""])[0] not in editor.Cottage.DOORS:
			_show_entrance_prompt(editor.status)
			return
		doorstep = entrance_doorways[edge]
		if home.graph.paving.has(doorstep):
			_finish_entrance()
		else:
			entrance_step = "Path"
			_show_entrance_step()
		return
	var destination := editor.cell_at(_ground(at))
	var next := editor.pieces.duplicate()
	var previous := editor.pieces
	var cells := _entrance_path(destination)
	if cells.is_empty():
		_show_entrance_prompt("Choose a sidewalk or open ground the path can reach.")
		return
	var cleared_tiles := {}
	for cell: Vector2i in cells:
		if editor.clear_landscaping(next,cell):
			cleared_tiles[cell] = true
		var key := Vector4i(0,cell.x,cell.y,0)
		if not editor.sidewalks.has(cell) and not next.has(key):
			next[key] = ["Path",0]
	if next != previous:
		editor.apply(next,false,null,cleared_tiles)
		if is_same(editor.pieces,previous):
			_show_entrance_prompt(editor.status)
			return
	_finish_entrance()

func _preview_entrance_path(at: Vector2) -> void:
	var destination := editor.cell_at(_ground(at))
	if destination == build_preview_cell:
		return
	build_preview_cell = destination
	var tiles := {doorstep:true}
	for cell: Vector2i in _entrance_path(destination):
		tiles[cell] = true
	shape_draft.display(tiles)

func _entrance_path(destination: Vector2i) -> Array[Vector2i]:
	if not _entrance_path_tile(destination) or not _entrance_path_tile(doorstep):
		return []
	var queue: Array[Vector2i] = [doorstep]
	var from := {doorstep:doorstep}
	for cell: Vector2i in queue:
		if cell == destination:
			var route: Array[Vector2i] = [cell]
			while route.back() != doorstep:
				route.append(from[route.back()])
			return route
		for step: Vector2i in editor.STEPS:
			var neighbor := cell+step
			if not from.has(neighbor) and _entrance_path_tile(neighbor) and home.graph.edge(cell,neighbor).is_empty():
				from[neighbor] = cell
				queue.append(neighbor)
	return []

func _entrance_path_tile(cell: Vector2i) -> bool:
	if not editor.WORLD.has_point(cell) or editor.asphalt.has(cell) or home.graph.enclosed.has(cell) \
			or editor.building_owner_at.has(cell) or (home.graph.blocked(cell) and
				not editor.is_clearable_landscaping(Vector4i(0,cell.x,cell.y,1),editor.pieces)):
		return false
	var surface := home.graph.surface(cell)
	return surface.is_empty() or surface in editor.OUTDOOR_SURFACES

func _start_furnished(type: String) -> void:
	template = type
	template_turn = 0
	build_preview_cell = null
	shape_draft.mesh = null
	_show_shape_tools()

func _rotate_furnished() -> void:
	template_turn = (template_turn+1)%4
	if build_preview_cell != null:
		_preview_furnished_cell(build_preview_cell)

func _preview_furnished(at: Vector2) -> void:
	if not hud.over_panel(at):
		var cell := editor.cell_at(_ground(at))
		if build_preview_cell != cell:
			_preview_furnished_cell(cell)

func _preview_furnished_cell(cell: Vector2i) -> void:
	build_preview_cell = cell
	var type := Facilities.HOME if template == editor.APARTMENTS else template
	var tiles := editor.rectangle_tiles(editor.template_bounds(cell,type,template_turn))
	var layout := editor.pieces.duplicate()
	var access := {}
	var fits := editor.place_template(layout,cell,type,template_turn,access)
	if fits and template == editor.APARTMENTS:
		fits = editor.place_template(layout,cell+editor.STORY_OFFSET,type,template_turn)
	shape_draft.display(tiles,fits,access)
	_show_shape_tools("" if fits else editor.status)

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
		id = editor.repair_owner(cell)
		if not id.is_empty():
			return id
	var tile := editor.cell_at(_ground(at))
	var owner := home.graph.structure_id(tile)
	return editor.repair_owner(tile) if owner.is_empty() else owner

func _edit_structure(id: String) -> bool:
	if not editor.structures.has(id):
		return false
	var guest := selected
	if not building:
		town_focus = editor.center(editor.structures[id].cell)
		_build_action("Build")
	use_structure(home.facility_type(id),id,false,-1,true)
	if not editor.venue_gaps(id).is_empty():
		return true
	return _open_facility(id,guest)

func _has_edit_scope() -> bool:
	return building and editor.structures.has(structure_id)

func _structure_edit_owner(cell: Vector2i) -> String:
	var owner := home.graph.structure_id(cell)
	if owner.is_empty():
		owner = editor.repair_owner(cell)
	if _has_edit_scope() and editor.structures[structure_id].has("footprint"):
		return owner
	# A new story can be built directly over the current structure before its lift is connected.
	if _has_edit_scope() and structure_type not in Facilities.OUTDOOR_VENUES:
		while owner.is_empty() and editor.story_of(cell) > 0:
			cell -= editor.STORY_OFFSET
			owner = home.graph.structure_id(cell)
	if owner.is_empty() and _has_edit_scope() and not home.graph.structure_rooms.has(structure_id) and not home.graph.enclosed.has(cell):
		return structure_id
	return owner

func _piece_in_structure(key: Vector4i, item: Array, room_tiles := {}) -> bool:
	if not _has_edit_scope():
		var tiles := editor.cells(key,item)
		if editor.is_wall_layer(key):
			tiles.append(tiles[0]-(Vector2i.RIGHT if key.w % 2 == 0 else Vector2i.DOWN))
		return tiles.all(func(cell):
			var room = home.graph.room_at.get(cell)
			return _structure_edit_owner(cell).is_empty() and (room == null or room.structures.is_empty()))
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
		if item[0] in editor.Cottage.LIGHTS and editor.exterior_side(key) != 0:
			return (second if editor.exterior_side(key) > 0 else first) == structure_id
		return (first == structure_id and second in ["",structure_id]) or (second == structure_id and first.is_empty())
	return editor.cells(key,item).all(func(cell):
		var owner := _structure_edit_owner(cell)
		var exterior_fixture: bool = item[0] == editor.GARDEN_LANTERN or (item[0] in Facilities.BENCHES and owner.is_empty())
		if exterior_fixture and structure_type not in Facilities.OUTDOOR_VENUES:
			return editor.story_of(cell) == 0 and owner.is_empty() and not home.graph.enclosed.has(cell) \
				and editor.STEPS.any(func(step): return home.graph.enclosed.has(cell+step) \
					and _structure_edit_owner(cell+step) == structure_id)
		if (item[0] in editor.OUTDOOR_SURFACES or item[0] in editor.Signs.GROUND_CUSTOM or editor.EntranceSigns.designs.has(item[0])) and owner.is_empty() and editor.story_of(cell) == 0 and not home.graph.enclosed.has(cell):
			return true
		return owner == structure_id or (owner.is_empty() and room_tiles.has(cell)))

func _can_edit_piece(key: Vector4i) -> bool:
	return not building or (editor.pieces.has(key) and _piece_in_structure(key,editor.pieces[key]))

func _placement_scope_error(key: Vector4i, item: Array) -> String:
	if item[0] in editor.MAKEUP_POSTERS:
		var tile := Vector2i(key.y,key.z)
		var neighbor := tile-(Vector2i.RIGHT if key.w == 4 else Vector2i.DOWN)
		if not [tile,neighbor].any(func(cell): return home.facility_type(_structure_edit_owner(cell)) == Facilities.MAKEUP):
			return "Place this poster at the makeup shop"
	if not building or _piece_in_structure(key,item):
		return ""
	if _has_edit_scope():
		if item[0] in [editor.GARDEN_LANTERN] + Facilities.BENCHES and structure_type not in Facilities.OUTDOOR_VENUES:
			return "Place this beside the selected building"
		return "Place this inside the selected %s" % structure_type
	return "Open the venue to place items here"

func _can_demolish_piece(key: Vector4i, item: Array, room_tiles := {}) -> bool:
	return (_has_edit_scope() and structure_type == Facilities.FARM and item[0] == Facilities.CROP_BED
		and editor.outdoor_areas.get(structure_id,{}).has(Vector2i(key.y,key.z))) or _piece_in_structure(key,item,room_tiles)

func _can_target_build_piece(key: Vector4i) -> bool:
	if category == "Demolish":
		return editor.pieces.has(key) and _can_demolish_piece(key,editor.pieces[key])
	if not _has_edit_scope() and structure_type == Facilities.OUTDOORS and editor.tool.is_empty() and category not in BUILD_EDIT_MODES:
		return true
	if (structure_id.is_empty() and structure_type == Facilities.FARM and category == "Walls"
			and editor.tool in editor.FARM_EDGES and editor.pieces.get(key,[""])[0] in editor.FARM_EDGES):
		return true
	return (_painting_wall_face(key) and editor.is_wall_layer(key)) or _can_edit_piece(key) or (
		category == "Walls" and _can_share_fence_wall(key,editor.pieces.get(key,[""])[0],editor.tool))

func _can_share_fence_wall(key: Vector4i, before: String, after: String) -> bool:
	if key.w not in [2,3] or structure_type not in Facilities.TYPES or structure_type in Facilities.OUTDOOR_VENUES:
		return false
	if not ((before in editor.FENCES and editor.is_wall_finish(after)) or
			(after in editor.FENCES and editor.is_wall_finish(before))):
		return false
	var cell := Vector2i(key.y,key.z)
	var neighbor := cell-(Vector2i.RIGHT if key.w == 2 else Vector2i.DOWN)
	var first := _structure_edit_owner(cell)
	var second := _structure_edit_owner(neighbor)
	return (first == structure_id and home.facility_type(second) in Facilities.OUTDOOR_VENUES) or (
		second == structure_id and home.facility_type(first) in Facilities.OUTDOOR_VENUES)

func _can_paint_wall_face(key: Vector4i, face: int) -> bool:
	if not _has_edit_scope():
		return not building or _can_edit_piece(key)
	var positive := Vector2i(key.y,key.z)
	var negative := positive-(Vector2i.RIGHT if key.w == 2 else Vector2i.DOWN)
	var cell := positive if face > 0 else negative
	var other := negative if face > 0 else positive
	var owner := _structure_edit_owner(cell)
	return owner == structure_id or (not home.graph.enclosed.has(cell) and _structure_edit_owner(other) == structure_id \
		and (owner.is_empty() or home.facility_type(owner) in Facilities.OUTDOOR_VENUES))

func _wall_finish_change_allowed(key: Vector4i, before: Array, after: Array) -> bool:
	if key.w not in [2,3] or before.is_empty() or after.is_empty() or before[1] != after[1]:
		return false
	var solid := editor.is_wall_finish(before[0]) and editor.is_wall_finish(after[0])
	var window: bool = before[0] in editor.WINDOWS and before[0] == after[0]
	if not solid and not window:
		return false
	return [-1,1].all(func(face): return editor.wall_finish(before,face) == editor.wall_finish(after,face) or _can_paint_wall_face(key,face))

func _allow_structure_layout_edit(base: Dictionary, seasonal: Dictionary, sites: Dictionary, room_tiles: Dictionary, undoing: bool) -> bool:
	var scoped := _has_edit_scope()
	# The edit that created the selected site may also have split its parent or created a paired apartment.
	if not building or (undoing and (not scoped or not sites.has(structure_id))):
		return true
	var previous_base := editor.base_layout(editor.pieces)
	if not room_assignment_type.is_empty() and base == previous_base and seasonal == editor.christmas_placements:
		return true
	for id: String in editor.structures:
		if (not scoped or id != structure_id) and editor.structures[id] != sites.get(id):
			return false
	if scoped:
		for id: String in sites:
			if id != structure_id and not editor.structures.has(id):
				return false
	for pair: Array in [[previous_base,base],[editor.christmas_placements,seasonal]]:
		var previous: Dictionary = pair[0]
		var next: Dictionary = pair[1]
		for key: Vector4i in previous:
			var after: Array = next.get(key,[])
			if previous[key] == after or _wall_finish_change_allowed(key,previous[key],after) or (
					not after.is_empty() and _can_share_fence_wall(key,previous[key][0],after[0])) or (
					venue_edit_mode == "Repair boundary" and editor.venue_gaps(structure_id).get(key,[]) == after and not after.is_empty()):
				continue
			var can_remove := _can_demolish_piece(key,previous[key],room_tiles) if after.is_empty() else _piece_in_structure(key,previous[key],room_tiles)
			if not can_remove or (not after.is_empty() and not _piece_in_structure(key,after,room_tiles)):
				return false
		for key: Vector4i in next:
			if not previous.has(key) and not _piece_in_structure(key,next[key],room_tiles) and not (
					(undoing and _can_demolish_piece(key,next[key],room_tiles))
					or (venue_edit_mode == "Repair boundary" and editor.venue_gaps(structure_id).get(key) == next[key])):
				return false
	return true

func _open_facility(id: String, guest: Resident = null) -> bool:
	if not editor.structures.has(id) or (_has_edit_scope() and id != structure_id):
		return false
	_close_furniture()
	inspected_facility = id
	facility_sport_notice = ""
	facility_guest = guest if guest != null else (selected if selected != null else residents[0])
	hud.reset_picker(hud.facility_picker)
	hud.facility_status_scroll.scroll_vertical = 0
	hud.facility_staff.menu.hide()
	hud.facility_staff.worker_index = 0 if not home.workplace_staff(id).is_empty() else -1
	hud.facility_remove.text = "Delete venue"
	hud.facility_panel.show()
	_update_facility()
	return true

func _update_facility() -> void:
	var type: String = home.facility_type(inspected_facility)
	if type.is_empty():
		_close_furniture()
		return
	var data: Dictionary = Facilities.TYPES.get(type,{})
	var is_home := type == Facilities.HOME
	var staff := home.workplace_staff(inspected_facility)
	var needs_staff := data.has("role") and staff.is_empty()
	var ready := home.facility_ready(inspected_facility)
	var makeup := type == Facilities.MAKEUP
	hud.facility_title.text = type
	hud.facility_residents.visible = is_home
	hud.facility_resident_portraits.visible = is_home
	hud.facility_staff.visible = data.has("role")
	hud.facility_enroll.visible = type == Facilities.SCHOOL and not needs_staff
	var status := "Ready" if ready else "Incomplete"
	if not data.has("role") and home.closed_shops.has(inspected_facility):
		status = _closed_workplace_status(type)
	if is_home:
		var members := home.home_residents(inspected_facility)
		hud.facility_residents.text = "No residents assigned" if members.is_empty() else "Residents"
		hud.show_resident_references(hud.facility_resident_portraits,members)
	elif data.has("role"):
		var room = home.graph.structure_rooms.get(inspected_facility)
		if needs_staff:
			status = "No staff assigned"
		else:
			if type != Facilities.BUS_DEPOT and room != null and home.graph.room_has_access(room):
				status = _workplace_status(inspected_facility,staff,ready)
			if room != null and type in [Facilities.MAKEUP,Facilities.GROCERY]:
				status += "\n%d of %d %s staffed" % [mini(staff.size(),room.service_stations.size()),
					room.service_stations.size(),"salon chairs" if makeup else "checkouts"]
			status += _visitor_stats(inspected_facility)
		hud.show_workplace_staff(hud.facility_staff,staff,home.staff_limit(inspected_facility))
		if type == Facilities.SCHOOL:
			hud.facility_staff.toggle.text = "Hide teacher staffing" if hud.facility_staff.menu.visible else "Manage teachers"
		elif type == Facilities.BUS_DEPOT:
			hud.facility_staff.toggle.text = "Hide driver assignment" if hud.facility_staff.menu.visible else "Manage driver"
		var waiter := home.restaurant_waiter(inspected_facility)
		if type == Facilities.RESTAURANT:
			hud.facility_staff.staff_add.text = "Add waiter" if waiter == null else "Add chef"
		else:
			hud.facility_staff.staff_add.text = "Add teacher" if type == Facilities.SCHOOL else "Add worker"
		var worker_index := hud.facility_staff.worker_index
		if hud.facility_staff.menu.visible:
			var role: String = data.role
			if type == Facilities.RESTAURANT and ((worker_index >= 0 and staff[worker_index] == waiter)
				or (worker_index < 0 and waiter == null and not staff.is_empty())):
				role = "Waiter"
			_show_workplace_residents(hud.facility_picker,hud.facility_unassign,inspected_facility,staff,worker_index,role)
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
	elif type == Facilities.RECYCLING:
		status = home.recycling.centre_status(inspected_facility,staff)
	elif type == Facilities.BUS_DEPOT:
		status = home.bus.status(inspected_facility)
	elif type == Facilities.GARDEN and home.recycling.local_piles.has(inspected_facility):
		status += "\nCompost pile · %d bed portions" % home.recycling.compost_available(inspected_facility)
	if not needs_staff and not home.within_service_hours(inspected_facility):
		var closed := _closed_workplace_status(type) + _visitor_stats(inspected_facility)
		status = closed + "\n" + status if type == Facilities.RECYCLING else closed
	var waste: String = home.recycling.waste_status(inspected_facility)
	if not waste.is_empty():
		status += "\n" + waste
	if not needs_staff and home.SERVICE_HOURS.has(type):
		var hours: Array = home.SERVICE_HOURS[type]
		status += "\nHours · %s–%s" % [home.clock_time_label(hours[0]),home.clock_time_label(hours[1])]
	if type == Facilities.FARM and not staff.is_empty() and home.routines[staff[0]].happiness() < 50.0:
		var staffed_farms := home.graph.structure_types.keys().filter(func(id):
			return home.facility_type(id) == Facilities.FARM and home.facility_configured(id)).size()
		if residents.size() > staffed_farms * 20:
			status += "\nThe farmer is unhappy. Consider another farm. Aim for one farmer per 20 residents."
	if (type in Facilities.STOCKED_MEAL_VENUES and home.facility_configured(inspected_facility)
			and home.dining_stock(inspected_facility) == 0 and not home.cafe_serves_coffee_only(inspected_facility)):
		status += "\n" + MayorProjects.dining_supply_issue(home,inspected_facility,type.to_lower())
	var checklist_shown := building and structure_id == inspected_facility and hud.checklist_panel.visible
	if type == editor.BLANK_ROOM:
		status = "Choose Structure type to give this room a purpose."
	elif type != Facilities.BUS_DEPOT and not checklist_shown and not ready and not home.facility_configured(inspected_facility):
		for line: String in home.building_checklist(inspected_facility,type):
			if not line.begins_with("✓"):
				status += "\n" + line
	if not needs_staff and type == Facilities.POLICE and (home.crime.get("id") != inspected_facility or not ready):
		status += "\n" + home.crime_status
	if makeup and not needs_staff:
		status += "\n%d interested in blush" % home.makeup_demand()
	if type == Facilities.GYM and not needs_staff:
		status += "\nWorkout capacity · %d" % home.gym_capacity(inspected_facility)
	if type in Facilities.SPORTS:
		status += "\n"+home.Sports.FORMAT[type]
		var sport_status := home.sports.status(inspected_facility)
		if not sport_status.is_empty():
			status += "\n"+sport_status
		elif not facility_sport_notice.is_empty():
			status += "\n"+facility_sport_notice
	if type == Facilities.ARCADE:
		if home.leisure.top_score(inspected_facility) > 0:
			status += "\nPong high score · %d" % home.leisure.top_score(inspected_facility)
		if home.leisure.top_score(inspected_facility,true) > 0:
			status += "\nMandarin Roll high score · %d" % home.leisure.top_score(inspected_facility,true)
	if not editor.venue_gaps(inspected_facility).is_empty():
		status = "Needs repair\n" + status
	hud.facility_status.text = status
	hud.facility_status.add_theme_color_override("font_color",HUD.INK if is_home else _workplace_color(ready))
	hud.facility_visit.visible = not needs_staff and (type == Facilities.GROCERY or data.has("activity"))
	hud.facility_outfit_shopping.visible = not needs_staff and type == Facilities.CLOTHES_SHOP
	hud.facility_outfit_shopping.disabled = not _can_shop_for_outfits(inspected_facility,facility_guest)
	hud.gym_program.visible = type == Facilities.GYM and not needs_staff
	if hud.gym_program.visible:
		var next_workout := home.next_gym_activity(inspected_facility)
		hud.gym_rotation.text = "Workout rotation · Next: " + next_workout if not next_workout.is_empty() else "Workout rotation · Paused"
		if home.gym_classes.has(inspected_facility):
			hud.gym_rotation.text = "In class · " + home.gym_classes[inspected_facility].activity
		var enabled := home.gym_activities(inspected_facility)
		for activity: String in hud.gym_activity_buttons:
			var toggle: CheckButton = hud.gym_activity_buttons[activity]
			toggle.set_pressed_no_signal(activity in enabled)
			toggle.disabled = home.save_error
	hud.facility_change_visitor.visible = hud.facility_visit.visible
	hud.facility_makeup.visible = makeup and not needs_staff
	hud.facility_makeup.disabled = needs_staff or not ready or not wardrobe_readable
	if hud.facility_visit.visible:
		var activity: String = "Shop" if type == Facilities.GROCERY else data.activity
		var visitor_name := facility_guest.resident_name
		var can_change := residents.size() > 1
		hud.facility_change_visitor.text = "Visitor · " + visitor_name + ("  ▾" if can_change else "")
		hud.facility_change_visitor.icon = hud.resident_portrait(facility_guest)
		hud.facility_change_visitor.disabled = not can_change
		hud.facility_change_visitor.tooltip_text = "Choose a visitor · " + visitor_name if can_change else visitor_name
		hud.facility_change_visitor.accessibility_name = hud.facility_change_visitor.tooltip_text
		hud.facility_visit.text = activity
		hud.facility_visit.tooltip_text = activity
		hud.facility_visit.disabled = not ready or facility_guest in staff or (type != Facilities.GROCERY and not home.can_visit(inspected_facility,facility_guest))
		if type in Facilities.SPORTS and home.sports.sessions.has(inspected_facility):
			hud.facility_visit.disabled = true
		if type == Facilities.CAFE and not hud.facility_visit.disabled and home.visit_slot(inspected_facility,facility_guest).is_empty():
			hud.facility_visit.disabled = true
			hud.facility_visit.tooltip_text = "No café seat is available."
		if type == Facilities.GYM and home.gym_activities(inspected_facility).is_empty():
			hud.facility_visit.disabled = true
			hud.facility_visit.tooltip_text = "Enable a workout to visit the gym."
		if not hud.facility_visit.disabled and home.past_last_call(inspected_facility,facility_guest):
			hud.facility_visit.disabled = true
			hud.facility_visit.tooltip_text = home.last_call_message(inspected_facility)
			hud.facility_status.text += "\n" + hud.facility_visit.tooltip_text
	else:
		hud.facility_visit.disabled = true
	hud.facility_report.visible = type == Facilities.POLICE and not needs_staff
	hud.facility_report.disabled = needs_staff or not ready or not home.crime.is_empty() or home.save_error
	hud.facility_remove.disabled = not editor.save_ok

func _farm_status(id: String, staff: Array, ready: bool) -> String:
	var status := ", ".join(Facilities.CROPS)
	if home.recycling.local_piles.has(id):
		status += "\nFarm compost pile · %d/%d bed portions" % [home.recycling.compost_available(id),home.recycling.FARM_COMPOST_CAPACITY]
	if home.bunny_farm == id:
		status += "\nA bunny is nibbling the vegetables!"
	if not ready:
		return status
	var farmer = home.routines[staff[0]]
	if not farmer.farm_task.is_empty() or home.recycling.fertilising.has(farmer.resident):
		return status + "\n" + farmer.message
	var soonest := INF
	var waiting_for_compost := false
	for bed: Dictionary in home.graph.structure_rooms[id].service_slots.get(Facilities.CROP_BED,[]):
		if home.beds_needing_compost.has(bed.id):
			waiting_for_compost = true
			continue
		soonest = minf(soonest,home.crop_ready_at[bed.id]-home.game_time)
	if waiting_for_compost:
		status += "\nHarvested beds · Waiting for compost at the farm"
	if soonest == INF:
		return status
	if soonest > 0.0:
		return status + "\nGrowing · %d s until ripe" % ceili(soonest)
	var stores := home.grocery_registers().filter(func(register): return not home.farm_delivery_slot(register).is_empty())
	if stores.is_empty():
		return status + "\nRipe · Build a reachable grocery store"
	if not stores.any(home.low_on_produce):
		return status + "\nRipe · Grocery stores have enough produce"
	if farmer.farm_deliveries_today() >= home.FARM_DELIVERY_LIMIT:
		return status + "\nRipe · Daily delivery limit reached"
	return status + "\nRipe · Waiting for the farmer"

func _gym_activity_toggled(activity: String) -> void:
	home.set_gym_activity(inspected_facility,activity,activity not in home.gym_activities(inspected_facility))
	_update_facility()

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
				hud.venue_delete_notice.show()
				hud.venue_delete_timer.start(4.0)
			return
		"Unassign":
			_confirm_worker_removal(id,hud.facility_staff,false)
		"Choose worker":
			_choose_worker(id,hud.facility_staff,false)
		"Staff menu","Staff selection":
			hud.reset_picker(hud.facility_picker)
		"Pupils":
			_open_pupils(id)
		"Change visitor":
			_open_visitor_picker(false)
		"Shop for outfits":
			if not hud.facility_outfit_shopping.disabled and (_shared_request(facility_guest,"outfit_shop",id)
					or home.routines[facility_guest].shop_for_outfits(id)):
				var shopper := facility_guest
				if building:
					_build_action("Done")
				pick_resident(shopper)
				set_view(View.FOLLOW)
				return
		"Visit":
			if hud.facility_visit.disabled:
				return
			if type != Facilities.GROCERY and _shared_request(facility_guest,"sport" if type in Facilities.SPORTS else "visit",id):
				_close_furniture()
				return
			if type in Facilities.SPORTS:
				facility_sport_notice = home.sports.start(id,facility_guest)
				if facility_sport_notice.is_empty():
					if building:
						_build_action("Done")
					_close_furniture()
					return
			elif type == Facilities.GROCERY:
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
	if not queued and not home.staffed_stations(salon_id).any(func(station):
		return not home.town_route(guest.position,editor.center(station.guest.at),guest).is_empty()):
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
	var previous_colours: Variant = wardrobe.get_value("appearance","recent_makeup_colours",false)
	wardrobe.set_value(id,"makeup",image.save_png_to_buffer())
	wardrobe.set_value("appearance","recent_makeup_colours",salon.recent_colours.duplicate())
	if not _write_wardrobe():
		if had_makeup:
			wardrobe.set_value(id,"makeup",previous)
		else:
			wardrobe.erase_section_key(id,"makeup")
		if previous_colours is bool:
			wardrobe.erase_section_key("appearance","recent_makeup_colours")
		else:
			wardrobe.set_value("appearance","recent_makeup_colours",previous_colours)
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
			if key.w in [2,3] and item[0] in editor.FARM_EDGES:
				var neighbor := tile-(Vector2i.RIGHT if key.w == 2 else Vector2i.DOWN)
				if (tile in tiles or neighbor in tiles) and home.graph.structure_id(tile) in ["",id] and home.graph.structure_id(neighbor) in ["",id]:
					keys.append(key)
			var type := home.facility_type(id)
			var fixtures: Array = Facilities.TYPES[type].fixtures
			if tile in tiles and item[0] in fixtures + Facilities.TYPES[type].get("furniture",[]):
				keys.append(key)
			continue
		if key.w == 0 and tile in tiles and item[0] not in editor.STREETS:
			keys.append(key)
		elif key.w in [1,editor.COUNTERTOP_LAYER,editor.RUG_LAYER,editor.CEILING_LAYER] and (editor.cells(key,item).all(func(cell): return cell in tiles)
				or (room != null and home.graph.fixture_rooms.get(key) == room)):
			keys.append(key)
		elif editor.is_wall_layer(key) and home.graph.enclosed.has(anchor):
			var other := tile-(Vector2i.RIGHT if key.w % 2 == 0 else Vector2i.DOWN)
			if (tile in tiles or other in tiles) and [tile,other].all(func(cell):
				return home.graph.structure_id(cell) in ["",id]):
				keys.append(key)
	return keys

func _build_tool_available(tool: String, options: Array) -> bool:
	return tool in options or (editor.is_custom_wall_paint(tool) and editor.BLACK_WALL in options)

func _refresh_venue_guide() -> void:
	var gaps := editor.venue_gaps(structure_id) if building else {}
	var edges := {}
	if entrance_step == "Door":
		edges = entrance_doorways
	elif venue_edit_mode == "Relink area" and not relink_tiles.is_empty():
		gaps = {}
		edges = editor.venue_outline(relink_tiles)
	elif venue_edit_mode != "Relink area" and not gaps.is_empty():
		edges = editor.venue_boundaries[structure_id].edges
	elif building and category != "Shape" and editor.outdoor_areas.has(structure_id):
		edges = editor.venue_outline(editor.outdoor_areas[structure_id])
	editor.show_venue_guide(edges,gaps,build_story,.09 if entrance_step == "Door" else .035)

func _finish_venue_edit(message: String) -> void:
	venue_edit_mode = ""
	relink_tiles.clear()
	editor.cancel()
	_refresh_venue_guide()
	_update_build_checklist()
	hud.build_status.text = message

func _venue_edit_at(cell: Vector2i, point: Vector3) -> void:
	if venue_edit_mode == "Relink area":
		relink_tiles = editor.relink_target(structure_id,cell)
		relink_cell = cell
		hud.build_status.text = editor.status if relink_tiles.is_empty() else "Review the highlighted area, then confirm"
	else:
		var closest: Vector4i = editor.NONE
		var distance := editor.STEP*.55
		for edge: Vector4i in editor.venue_gaps(structure_id):
			var gap := editor.venue_edge_point(edge)
			var offset := Vector2(gap.x-point.x,gap.z-point.z).length()
			if editor.story_of(Vector2i(edge.y,edge.z)) == build_story and offset < distance:
				closest = edge
				distance = offset
		if closest == editor.NONE:
			hud.build_status.text = "Tap an orange gap"
			return
		if editor.repair_venue_gap(structure_id,closest) and editor.venue_gaps(structure_id).is_empty():
			_finish_venue_edit("Boundary repaired")
			return
		hud.build_status.text = editor.status
	_refresh_venue_guide()
	_update_build_checklist()

func _build_action(action: String, choose_shag_colour := true, browse_all := false) -> void:
	if not editor.furnished_templates_enabled and action in ["Template","Type:"+editor.APARTMENTS]:
		return
	if not editor.multi_story_building_enabled and action in [
		"Previous story","Next story","Type:"+editor.APARTMENTS,"Type:"+Facilities.SHARED_LOBBY,
	]:
		return
	if action == "Confirm build preview":
		_confirm_touch_build()
		return
	if action == "Cancel build preview":
		_cancel_touch_build()
		return
	if action == "Clear build tool":
		_clear_build_tool()
		return
	if building and action != "Rotate" and (build_finger != -1 or touch_build_preview != BuildPreview.NONE):
		_cancel_touch_build()
	if not entrance_step.is_empty():
		match action:
			"Pan":
				entrance_panning = not entrance_panning
				hud.show_pan_active(entrance_panning)
				_cancel_build_gesture()
				_show_entrance_prompt()
				return
			"Finish entrance":
				if entrance_step == "Path":
					_finish_entrance()
				return
			"Undo":
				if entrance_step != "Door":
					return
				entrance_step = ""
			"Done":
				entrance_step = ""
			_:
				return
	if _shape_action(action):
		return
	if action in ["Repair boundary","Relink area"]:
		if not _has_edit_scope() or not editor.save_ok:
			return
		if action == "Repair boundary" and editor.venue_gaps(structure_id).is_empty():
			return
		if action == "Relink area" and not _indoor_structure():
			return
		_close_furniture()
		editor.cancel()
		relink_tiles.clear()
		venue_edit_mode = action
		_refresh_venue_guide()
		_update_build_checklist()
		hud.build_status.text = "Tap an orange gap" if action == "Repair boundary" else "Tap the new area"
		return
	if action == "Confirm relink":
		if venue_edit_mode == "Relink area" and not relink_tiles.is_empty():
			if editor.relink_venue(structure_id,relink_cell):
				_finish_venue_edit("Area relinked")
			else:
				hud.build_status.text = editor.status
		return
	if action == "Cancel venue edit":
		_finish_venue_edit("Returned to Build")
		return
	if not venue_edit_mode.is_empty() and action not in ["Previous story","Next story"]:
		_finish_venue_edit("Returned to Build")
	if action != "Rotate":
		selected_build_piece = editor.NONE
		editor.clear(editor.selected_access)
		if editor.moving and category != "Move":
			editor.cancel()
	if action == "Choose structure":
		if building:
			room_assignment_type = ""
			choosing_room_type = structure_type == editor.BLANK_ROOM
			_show_structure_picker(not hud.type_panel.visible)
		return
	if action == "Assign room type":
		if building and hud.type_panel.visible:
			choosing_room_type = not choosing_room_type
			hud.show_type_picker(editor,choosing_room_type)
		return
	if action in ["Previous story","Next story"]:
		if building:
			if action == "Next story" and venue_edit_mode.is_empty() and not _prepare_next_story():
				return
			set_build_story(build_story+(-1 if action == "Previous story" else 1))
			if _indoor_structure() and room_assignment_type.is_empty() and venue_edit_mode.is_empty():
				if editor.building_shape(structure_id,build_story).is_empty():
					_start_shape()
					return
				if category == "Shape":
					shape_draft.hide()
					category = ""
					_build_action("Floor")
				hud.redraw_button.show()
				hud.manage_button.visible = not structure_id.is_empty()
			if room_assignment_type.is_empty() and category not in BUILD_EDIT_MODES:
				if not editor.tool.is_empty() and not _build_tool_available(editor.tool,_build_palette_options(category)):
					_build_action("Floor")
				else:
					_show_build_tools()
			else:
				_show_build_tools()
			hud.build_status.text = "Build walls on the roof floor" if build_story > 0 else "Tap a grid square"
			if editor.tool.is_empty() and not category in BUILD_EDIT_MODES:
				hud.build_status.text = _build_browse_hint()
			if not room_assignment_type.is_empty():
				hud.build_status.text = "Tap inside an enclosed room to assign " + room_assignment_type
		return
	if action == "Find Christmas parcel":
		_close_furniture()
		town_focus = christmas_parcel.position
		zoom = 7.0
		_update_camera()
		return
	_close_furniture(building)
	template = ""
	room_assignment_type = ""
	if (action in editor.CATALOG or action in BUILD_EDIT_MODES + ["Done"] or action.begins_with("Type:")
			or (category == "Signs" and action in build_options("Signs"))):
		editor.custom_sign_copy.clear()
	if action.begins_with("Type:"):
		var type := action.trim_prefix("Type:")
		if choosing_room_type and type in Facilities.TYPES and type not in Facilities.OUTDOOR_VENUES:
			room_assignment_type = type
			editor.cancel()
			_show_structure_picker(false)
			hud.build_status.text = "Tap inside an enclosed room to assign " + type
		elif type == editor.APARTMENTS:
			choosing_room_type = false
			set_build_story(0)
			use_structure(Facilities.HOME)
			hud.build_title.text = type
			_start_furnished(type)
		else:
			choosing_room_type = false
			use_structure(type)
		return
	if action.begins_with(HUD.REQUIREMENT_PREFIX):
		if (category == "Required" or placement_category == "Required") and action in _build_palette_options("Required"):
			hud.catalog_all_items = false
			category = "Required"
			placement_category = ""
			required_fixture = action.trim_prefix(HUD.REQUIREMENT_PREFIX)
			_deselect_build_tool()
		return
	var editing := action in BUILD_EDIT_MODES
	var closing_picker := false
	if action in ["Move","Demolish","Eyedropper"]:
		if not building:
			_build_action("Build")
		if hud.type_panel.visible:
			closing_picker = true
			_show_structure_picker(false)
	if editing or action in editor.CATALOG:
		if structure_type.is_empty():
			return
		var restore := not placement_category.is_empty() and category == action and not closing_picker
		if restore:
			action = placement_category
			editing = false
			if build_options(action).is_empty():
				action = "Outdoors" if structure_type == Facilities.OUTDOORS else "Floor"
		var options := _build_palette_options(action) if restore else build_options(action)
		if not editing and options.is_empty():
			return
		if not editing and not restore:
			hud.catalog_all_items = browse_all and action != "Required"
		if editing and placement_category.is_empty():
			placement_category = category
			placement_tool = editor.tool
			placement_turns = editor.turns
			placement_rug_dimensions = editor.rug_dimensions
		category = action
		editor.cancel()
		editor.filling = false
		finish_key = editor.NONE
		if restore and (placement_tool.is_empty() or (_build_tool_available(placement_tool,options) \
				and _build_tool_available(placement_tool,hud.palette_options))):
			editor.tool = placement_tool
			editor.turns = placement_turns
			editor.rug_dimensions = placement_rug_dimensions
		elif not editing:
			editor.tool = ""
			editor.turns = 0
			editor.rug_dimensions = Vector2i.ZERO
		if not editing:
			placement_category = ""
		if not editing and not restore:
			required_fixture = ""
			hud.palette_filter = "All"
		_show_build_tools()
		hud.build_status.text = {
			"Move":"Drag a furnishing or a fence to move it." if hud.outdoor_build else "Drag furniture or an inside wall. Use Redraw shape to move the outside walls.",
			"Pan":"Drag to look around the island",
			"Eyedropper":"Tap a finish, furnishing or decoration to sample it",
			"Demolish":"Tap a piece or drag a box to demolish an area",
			"Signs":_build_browse_hint() if editor.tool.is_empty() else _sign_placement_hint()
		}.get(category,_build_browse_hint() if editor.tool.is_empty() else editor.tool + " · Tap a square")
		return
	match action:
		"Deselect build tool":
			_deselect_build_tool()
			return
		"Build":
			for rider: Resident in scooter_rides.keys():
				_park_scooter(rider)
			building = true
			set_view(View.TOWN)
			selected = null
			hud.show_resident(null,View.TOWN)
			editor.open()
			zoom = minf(zoom,14.0)
			hud.roster.hide()
			hud.build_entry.hide()
			hud.build_panel.show()
			use_structure(Facilities.OUTDOORS)
			_show_structure_picker(true)
			return
		"Done":
			building = false
			hud.hide_build_prompt()
			shape_draft.hide()
			category = ""
			_refresh_venue_guide()
			if not editor.build_light_tiles.is_empty():
				_refresh_room_lighting()
				_update_automatic_room_lights()
			finish_key = editor.NONE
			editor.grid.position.y = 0
			town_focus.y *= .5
			zoom = maxf(zoom,town_focus.y*2.4)
			editor.cancel()
			hud.roster.show()
			hud.build_panel.hide()
			hud.type_panel.hide()
			hud.checklist_panel.hide()
			set_view(View.TOWN)
			return
		"Rotate":
			_rotate_build_piece()
			return
		"Fill":
			if hud.catalog_all_items and editor.tool.is_empty():
				return
			if category not in ["Floor","Walls"] or _placing_rug() or editor.tool in editor.GATES:
				return
			editor.cancel()
			finish_key = editor.NONE
			editor.filling = not editor.filling
			if editor.filling and (editor.tool in editor.OPENINGS or (not hud.outdoor_build and editor.tool in editor.OUTDOOR_SURFACES)):
				_deselect_build_tool()
			hud.show_tools(category,build_options(category),editor.tool)
			editor.status = _build_browse_hint() if editor.filling else "Tap a grid square"
			if editor.filling and editor.is_wall_finish(editor.tool):
				editor.status = "Choose a finish and tap an inside or outside wall face"
		"Undo":
			if finish_key != editor.NONE:
				finish_key = editor.NONE
				editor.cancel()
				_show_build_tools()
			var selected_site: Dictionary = editor.structures.get(structure_id,{})
			editor.undo()
			hud.venue_delete_notice.hide()
			_refresh_venue_guide()
			if not structure_id.is_empty() and not editor.structures.has(structure_id):
				var owner := home.graph.structure_id(selected_site.cell) if selected_site.has("cell") else ""
				use_structure(structure_type if owner.is_empty() else home.facility_type(owner),owner)
				return
			elif not structure_id.is_empty() and structure_type != home.facility_type(structure_id):
				use_structure(home.facility_type(structure_id),structure_id)
			elif _uses_shape() and editor.building_shape(structure_id,build_story).is_empty():
				_start_shape()
				return
		"Manage":
			_open_facility(structure_id)
			return
		"Template":
			if structure_type in Facilities.TYPES and structure_id.is_empty():
				_start_shape()
				_start_furnished(structure_type)
			return
		_:
			if structure_type == Facilities.OUTDOORS and placement_category.is_empty() and action == editor.tool:
				_deselect_build_tool()
				return
			if not placement_category.is_empty() and action in _build_palette_options(placement_category):
				_build_action(category if placement_category == "Required" else placement_category)
			if not _build_tool_available(action,_build_palette_options(category)):
				return
			if action != sampled_tool:
				sampled_tool = ""
				sampled_piece.clear()
			editor.cancel()
			if finish_key != editor.NONE and action in editor.FLOOR_FINISHES:
				var next := editor.pieces.duplicate()
				next[finish_key] = [action,0]
				if next != editor.pieces:
					editor.apply(next)
			finish_key = editor.NONE
			if action in editor.STREETS + editor.OPENINGS + editor.SOLID_WALL_DECOR + editor.Cottage.LIGHTS + editor.LIFTS + editor.GATES + Facilities.RUG_STYLES:
				editor.filling = false
			if editor.tool != action:
				editor.turns = 0
				editor.rug_dimensions = Vector2i.ZERO
			editor.tool = action
			_show_build_tools()
			if category == "Signs":
				hud.build_status.text = _sign_placement_hint()
				return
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
	if action in editor.Toys.ITEMS:
		hud.build_status.text = "Tap a table or counter to place the toy."
	elif action in editor.Landscape.WILDFLOWERS:
		hud.build_status.text = "Tap to plant or drag to fill a patch of wildflowers."
	elif action in editor.Landscape.PATH_EDGING:
		hud.build_status.text = "Place edging on or beside a path."
	elif action == editor.Landscape.LILY_PADS:
		hud.build_status.text = "Tap water to plant lily pads."
	elif action in editor.PASSAGEWAYS:
		hud.build_status.text = "Tap a partition between indoor spaces."
	elif _painting_wall_face() and not editor.filling:
		hud.build_status.text = editor.tool + " · Tap a wall face"
	elif action in editor.OUTDOOR_SURFACES and editor.filling:
		hud.build_status.text = _build_browse_hint()
	elif action in Facilities.RUG_STYLES:
		hud.build_status.text = "Tap to place or change the style. Drag to set the size."
		if action == Facilities.SHAG_RUG and choose_shag_colour:
			_open_shag_colour(editor.NONE)
	elif action == editor.tool and editor.status == "Tap a grid square" and not editor.style_family(action).is_empty():
		hud.build_status.text = action + " · Tap an empty square or matching piece"
	if action in editor.GATES:
		hud.build_status.text = "Tap a fence or an empty edge to place a gate"

func _build_browse_hint() -> String:
	if editor.filling:
		if category == "Floor" and hud.outdoor_build:
			return "Choose a ground finish and tap a road border or an area to fill"
		return "Choose a finish and tap the area to fill"
	if category == "Required":
		return "Choose an item or browse styles" if required_fixture.is_empty() else required_fixture + " · Choose an item"
	return "Choose a piece or tap a building to edit it" if structure_type == Facilities.OUTDOORS else "Choose a piece"

func _clear_build_tool() -> void:
	_clear_pointers()
	template = ""
	room_assignment_type = ""
	editor.filling = false
	if not placement_category.is_empty():
		_build_action(placement_category)
	_deselect_build_tool()

func _deselect_build_tool() -> void:
	editor.cancel()
	editor.tool = ""
	editor.turns = 0
	editor.rug_dimensions = Vector2i.ZERO
	editor.custom_sign_copy.clear()
	sampled_tool = ""
	sampled_piece.clear()
	pressed_piece = editor.NONE
	selected_build_piece = editor.NONE
	finish_key = editor.NONE
	_show_build_tools()
	hud.build_status.text = _build_browse_hint()

func _show_build_tools() -> void:
	if not entrance_step.is_empty():
		return
	if category == "Shape":
		_show_shape_tools()
		return
	if placement_category.is_empty():
		hud.show_tools(category,_build_palette_options(category),editor.tool,"",required_fixture)
	else:
		hud.show_tools(placement_category,_build_palette_options(placement_category),placement_tool,category,required_fixture)
	_refresh_build_rotation()

func _sign_placement_hint() -> String:
	if editor.tool == editor.Signs.A_FRAME:
		return "Tap a clear sidewalk or outdoor tile. Tap the A-frame to draw."
	if editor.tool == editor.Signs.CHALKBOARD:
		return "Tap a solid wall. Rotate to switch sides. Tap the chalkboard to draw."
	if editor.tool == editor.Signs.CUSTOM_POSTER or editor.EntranceSigns.placards.has(editor.tool):
		return "Tap a solid wall. Use Rotate to switch sides."
	if editor.tool == editor.Signs.CUSTOM_GROUND:
		return "Tap a clear tile. Use Rotate to turn the sign."
	if editor.is_wall_decoration(editor.tool):
		return "Tap a wall or door. Use Rotate to switch sides."
	return "Tap a clear tile beside the entrance. Use Rotate to turn the sign."

func _resize_rug(delta: Vector2i) -> void:
	editor.resize_rug(delta)
	hud.show_rug_size(category)
	hud.build_status.text = editor.status

func _open_shag_colour(key: Vector4i) -> bool:
	var item: Array = editor.pieces.get(key,[""])
	if key != editor.NONE and item[0] != Facilities.SHAG_RUG:
		return false
	shag_colour_key = key
	hud.show_shag_colour(editor.shag_colour if key == editor.NONE else editor.rug_colour(item))
	return true

func _set_shag_colour(colour: Color) -> void:
	if shag_colour_key == editor.NONE:
		editor.shag_colour = colour
	else:
		editor.set_shag_colour(shag_colour_key,colour)
		if building:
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
		_leave_slime()
		hud.chat_panel.hide()
		hud.show_activity_page(false)
		hud.profile_scroll.set_deferred("scroll_vertical",0)
		hud.friendship_scroll.scroll_vertical = 0
	if selected != resident and view == View.PLAY:
		set_view(View.TOWN)
	if selected != resident and view == View.DRESS and previous_view == View.PLAY:
		previous_view = View.TOWN
	selected = resident
	hud.stats_dismissed = false
	hud.show_resident(resident, view)
	if view == View.DRESS:
		hud.set_outfit_shop_available(not _outfit_shop(resident).is_empty())
	_update_home_card()
	_update_camera()

func _save_appearance(model: Resident) -> void:
	if view != View.DRESS or selected == null:
		return
	var change_workwear := not selected.uniform_role.is_empty() and selected.uniform_role == model.uniform_role \
		and selected.uniform_style != model.uniform_style
	var change_fur := Color(selected.coat_color) != Color(model.coat_color)
	if selected.clothes == model.clothes and selected.extra == model.extra and selected.expression == model.expression \
			and selected.cape == model.cape and selected.shoes == model.shoes and selected.croc_charms == model.croc_charms \
			and not change_fur and selected.fur_pattern == model.fur_pattern and selected.fur_accents == model.fur_accents \
			and selected.body_shape.is_equal_approx(model.body_shape) \
			and not change_workwear and selected.scenario_outfits == model.scenario_outfits:
		set_view(previous_view)
		return

	var id := selected.resident_id
	var changes := {"clothes":model.clothes,"cape":model.cape,"extra":model.extra,"expression":model.expression,
		"coat":model.coat_color,"fur_pattern":model.fur_pattern,"fur_accents":model.fur_accents,
		"body_shape":model.body_shape,"shoes":model.shoes,"croc_charms":model.croc_charms,"scenario_outfits":model.scenario_outfits}
	var workwear := selected.workwear_preferences
	if change_workwear:
		workwear = workwear.duplicate()
		if model.uniform_style == Resident.NO_WORKWEAR:
			workwear["*"] = Resident.NO_WORKWEAR
		else:
			workwear.erase("*")
			workwear[selected.uniform_role] = model.uniform_style
		changes["workwear"] = workwear
	var previous := {}
	for key: String in changes:
		if wardrobe.has_section_key(id,key):
			previous[key] = wardrobe.get_value(id,key)
		wardrobe.set_value(id,key,changes[key])
	var changed_colours := _changed_fur_accents(model.fur_pattern,model.fur_accents,selected.fur_accents)
	if change_fur:
		changed_colours.append(Color(model.coat_color))
	if not _write_appearance(changed_colours):
		for key: String in changes:
			if previous.has(key):
				wardrobe.set_value(id,key,previous[key])
			else:
				wardrobe.erase_section_key(id,key)
		hud.creator_error.text = "Could not save the appearance. Please try again."
		return

	home.sports.finish(home.routines[selected].sport_id)
	selected.set_scenario_outfits(model.scenario_outfits)
	if selected.clothes != model.clothes:
		selected.wear(false,model.clothes)
	if selected.extra != model.extra:
		selected.wear(true,model.extra)
	selected.wear_cape(model.cape)
	selected.wear_shoes(model.shoes,model.croc_charms)
	selected.set_expression(model.expression)
	selected.set_coat_color(model.coat_color)
	selected.set_fur_pattern(model.fur_pattern,model.fur_accents)
	if not selected.body_shape.is_equal_approx(model.body_shape):
		selected.set_body_shape(model.body_shape)
	if change_workwear:
		selected.workwear_preferences = workwear
		selected.wear_uniform(selected.uniform,selected.uniform_extra,selected.uniform_role,model.uniform_style)
	set_view(previous_view)

func _changed_fur_accents(pattern: int, accents: PackedColorArray, previous: PackedColorArray) -> PackedColorArray:
	var changed := PackedColorArray()
	for index in range(Resident.FUR_PATTERNS[pattern][1] - 1):
		if accents[index] != previous[index]:
			changed.append(accents[index])
	return changed

func _write_appearance(colours: PackedColorArray) -> bool:
	if colours.is_empty():
		return _write_wardrobe()
	var recent := hud.recent_fur.duplicate()
	for colour in colours:
		var hex := colour.to_html(false)
		var index := recent.find(hex)
		if index >= 0:
			recent.remove_at(index)
		recent.insert(0,hex)
	if recent.size() > HUD.RECENT_FUR_LIMIT:
		recent.resize(HUD.RECENT_FUR_LIMIT)
	var previous: Variant = wardrobe.get_value("appearance","recent_fur",false)
	wardrobe.set_value("appearance","recent_fur",recent)
	if not _write_wardrobe():
		if previous is bool:
			wardrobe.erase_section_key("appearance","recent_fur")
		else:
			wardrobe.set_value("appearance","recent_fur",previous)
		return false
	hud.set_recent_fur(recent)
	return true

func _wardrobe_choice(config: ConfigFile, key: String, item: String, fallback: int, count: int) -> int:
	var stored: Variant = config.get_value(key, item, fallback)
	return stored if stored is int and stored >= 0 and stored < count else fallback

func _write_wardrobe() -> bool:
	if showcasing:
		return true
	var temporary := wardrobe_save_path + ".tmp"
	return wardrobe_readable and wardrobe.save(temporary) == OK and DirAccess.rename_absolute(temporary,wardrobe_save_path) == OK

func quick_save() -> bool:
	home.save_in = home.SAVE_INTERVAL
	var next := 0
	if not checkpoint_folder.is_empty() and not home.invalid_save_data and wardrobe_readable \
			and editor.save_current_layout(editor.pieces,editor.unpowered_fixtures) and _write_wardrobe() and home.save_state():
		next = Save.checkpoint(checkpoint_folder,checkpoint_sequence)
	hud.save_warning.text = "Save failed · retry from Menu"
	hud.save_warning.visible = next == 0
	if next == 0:
		return false
	checkpoint_sequence = next
	return true

func set_view(next: int) -> void:
	if next in [View.PLAY,View.DRESS] and selected != null and selected == home.remote_controlled:
		hud.save_warning.text = "Your friend is using this capybara"
		hud.save_warning.show()
		return
	_end_pickup()
	located_site.clear()
	_close_furniture()
	hud.show_residents(false)
	if next != View.TOWN and selected == null:
		return
	if view == View.PLAY and next != View.PLAY:
		_leave_slime()
		_end_manual_toy()
		_park_scooter(selected)
	if view == View.PLAY and next != View.PLAY and home.routines[selected].manual_seat != null:
		home.routines[selected].stand_up()
	if next == View.DRESS and view != View.DRESS:
		previous_view = view
	if next == View.FOLLOW and view != View.FOLLOW:
		follow_zoom = 7.8
	if next == View.PLAY and view != View.PLAY:
		yaw = selected.visual.rotation.y + PI
		pitch = 0.37
	_clear_pointers()
	hud.close_camera_menu()
	view = next
	home.controlled = selected if view == View.PLAY else null
	if view == View.PLAY:
		home.routines[selected].cancel(home.Routine.FACILITY+Facilities.PRESENT_SHAKE)
	editor.grid.visible = building and view == View.TOWN
	hud.show_resident(selected, view)
	if view == View.DRESS:
		hud.set_outfit_shop_available(not _outfit_shop(selected).is_empty())
	_refresh_town_story()
	if selected != null:
		_update_home_card()
	_update_camera()
	_update_cutaways()

func _set_ambience_volume(value: int) -> void:
	ambience_volume = clampi(value,0,100)
	if ambience_volume > 0:
		last_audible_ambience = ambience_volume
	if ambience != null:
		ambience.volume = ambience_volume
	hud.ambience_button.text = "Mute ambience" if ambience_volume > 0 else "Unmute ambience"

func _toggle_ambience() -> void:
	_set_ambience_volume(0 if ambience_volume > 0 else last_audible_ambience)
	ambience_changed.emit(ambience_volume)

func _open_movie_studio(read_only := false) -> void:
	if showcasing or is_instance_valid(movie_studio):
		return
	_clear_pointers()
	hud.close_camera_menu()
	hud.hide()
	var previous_mode := process_mode
	var shell = get_parent()
	var shared = shell.coop_session if shell != null and "coop_session" in shell else null
	if not is_instance_valid(shared) or not shared.active:
		process_mode = PROCESS_MODE_DISABLED
	movie_studio = preload("res://scripts/movie_studio.gd").new()
	movie_studio.process_mode = PROCESS_MODE_ALWAYS
	add_child(movie_studio)
	movie_studio.closed.connect(func():
		var finished = movie_studio
		movie_studio = null
		finished.queue_free()
		process_mode = PROCESS_MODE_DISABLED if is_instance_valid(shared) and shared.role=="guest" and not shared.active else previous_mode
		hud.show()
		_update_camera()
		_update_cutaways())
	movie_studio.enter(self,read_only)

func _open_postcard() -> void:
	if postcard.active or showcasing or view not in [View.TOWN,View.FOLLOW]:
		return
	if building:
		_build_action("Done")
	_close_furniture()
	hud.close_camera_menu()
	editor.highlight(editor.NONE)
	_clear_pointers()
	var focus := selected.position if view == View.FOLLOW else town_focus
	focus.y = _view_story()*editor.STORY_HEIGHT+.65 if _view_story() >= 0 else .65
	hud.hide()
	neighborhood.set_postcard_scenery(true)
	postcard.enter(camera,focus,overhead_angle+town_orbit_yaw+.35)
	_update_cutaways()

func _open_sky_postcard() -> void:
	_open_postcard()
	if not postcard.active:
		return
	for routine in home.routines.values():
		var key: Vector4i = routine.slot.get("key",editor.NONE)
		if routine.slot.has("sunset_partner") and editor.nodes.has(key):
			var bench: Node3D = editor.nodes[key]
			var seat_center := home.bench_seat(bench,0).lerp(home.bench_seat(bench,1),.5)
			postcard.frame_sunset(seat_center,TownSky.WEST)
			return
	var phase := TownSky.phase_at(home.game_time/home.DAY)
	var direction := neighborhood.solar_direction
	if direction.y <= TownSky.solar_direction(TownSky.SUNSET_HOUR).y:
		postcard.target.y = maxf(postcard.target.y,2.7)
		direction = neighborhood.lunar_direction
		if direction.y < .10 or minf(phase,1.0-phase) < .035:
			direction = (TownSky.WEST+Vector3.UP*.55).normalized()
		postcard.feedback.text = TownSky.phase_name(phase) + "  ·  Drag to look around"
	postcard.look_toward(direction)

func _close_postcard() -> void:
	neighborhood.set_postcard_scenery(false)
	hud.show()
	_update_camera()
	_update_cutaways()

func _rotate_view(direction: int) -> void:
	overhead_angle = wrapf(overhead_angle + direction * PI/4, -PI, PI)
	editor.highlight(editor.NONE)
	_update_camera()

func _tilt_view(direction: int) -> void:
	town_orbit_tilt = clampf(town_orbit_tilt + direction * deg_to_rad(10.0),deg_to_rad(-25.0),deg_to_rad(45.0))
	_update_camera()

func _reset_camera_view() -> void:
	overhead_angle = 0.0
	town_orbit_yaw = 0.0
	town_orbit_tilt = 0.0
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
	if arcade_games.visible and not shared_activity.is_valid():
		home.tick_save(delta)
		return
	if salon.workspace.visible and salon.visible:
		return
	if shared_guest or shared_activity.is_valid():
		for rider: Resident in scooter_rides.keys():
			_park_scooter(rider)
	home.fade_trails(delta)
	var preview: Array[Resident] = []
	if (hud.chat_panel.visible and hud.chat_line.text.is_empty() and chat_target != null
		and home.chat_adjacent(selected,chat_target) and home.routines[selected].can_chat_in_place()
		and home.routines[chat_target].can_chat_in_place()):
		preview = [selected,chat_target]
		for member in preview:
			home.routines[member].chat_preview = true
	if not shared_guest:
		home.decide(delta)
	var can_steer := _active_slime() == null and not is_instance_valid(movie_studio) and not postcard.active and view == View.PLAY and not poster_modal.visible and not hud.resident_dialog.visible \
		and not custom_sign_editor.visible and not get_viewport().gui_get_focus_owner() is LineEdit
	for resident in residents:
		if fitting_arrivals.has(resident):
			_step_fitting_arrival(resident,delta)
			continue
		resident.release_sleeping_paw()
		var host_activity := shared_actor_driver.is_valid() and bool(shared_actor_driver.call(resident))
		if resident == carried or resident == remote_pickup or (resident == home.remote_controlled and not host_activity) or (shared_guest and (resident != home.controlled or host_activity)):
			continue
		var direction := Vector3.ZERO
		if resident == selected and can_steer:
			var routine = home.routines[resident]
			var arrows := Vector2(
				float(Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_LEFT)),
				float(Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_UP)))
			routine.toy_keys = arrows if routine.toy_contact else Vector2.ZERO
			var keyboard := Vector2(
				float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),
				float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
			if not routine.toy_contact:
				keyboard += arrows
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
		resident.visual_base.position.y = 0.0
		if resident.riding_scooter:
			scooter_rides[resident].route_step = false
		resident.walked_this_tick = false
		if is_instance_valid(home_slime) and resident == home_slime.resident:
			resident.walk(Vector3.ZERO,delta)
			home_slime.tick(delta)
		else:
			var session: SlimeSession = home.routines[resident].slime_session
			if is_instance_valid(session): session.audio_level = ambience_volume/100.0
			home.routines[resident].tick(delta,direction)
		if not direction.is_zero_approx():
			resident.position = constrain_street_step(previous,resident.position)
		resident.position = _keep_on_island(resident.position,.36)
		if is_instance_valid(resident.cinema_chair) or resident.leaving_cinema_chair:
			var standing := 1.0 - smoothstep(0.0,Resident.CINEMA_SIT_DOWN_SECONDS,resident.sit_elapsed)
			resident.visual_base.position.y = editor.walking_rise(resident.sit_anchor)*standing
		elif not resident.sitting and resident.visual.rotation.x > -1.0:
			resident.visual_base.position.y = editor.walking_rise(resident.position)
		if resident.riding_scooter:
			var ride := scooter_rides[resident]
			if editor.roof_at(0).has(editor.cell_at(resident.position)):
				_park_scooter(resident)
			else:
				var lift := _scooter_ramp_lift(ride,previous,resident.position,delta)
				if resident != home.controlled and not ride.route_step and ride.hop_left == 0.0:
					_park_scooter(resident)
				else:
					resident.visual_base.position.y += lift
					var scooter: Node3D = ride.model
					scooter.position = resident.position + Vector3.UP * resident.visual_base.position.y
					scooter.rotation.y = resident.visual.rotation.y
					var bar := scooter.get_node("Handlebar") as Node3D
					for paw: Node3D in resident.arms:
						var grip := bar.to_global(Vector3(signf(paw.position.x)*.41,0,0))
						Resident.pose_reaching_paw(paw,grip,smoothstep(.0,.28,resident.scooter_phase),2.45)
		home.routines[resident].update_clothes_bag()
		home.leisure.update_plush(resident)
		home.bakery.update_carry(home.routines[resident])
		home.routines[resident].update_picked_orange_pile()
		if resident.walked_this_tick and not resident.riding_scooter:
			garden.track_mud(resident,previous)
		if direction.length_squared() > .01:
			home.record_walk(previous,resident.position)
	home.recycling.tick_machines(delta)
	home.grocery_drone.tick(delta)
	home.tick_gym_classes(delta)
	home.sports.tick(delta)
	home.pose_sleeping_pairs()
	home.bakery.pose_handoffs()
	for member in preview:
		home.routines[member].chat_preview = false
	for routine in home.routines.values():
		if routine.resident != home.remote_controlled and (not shared_guest or routine.resident == home.controlled):
			routine.record_activity()
	_update_clinic_scales()
	editor.animate_cottage_doors(residents,delta)
	home.close_farm_gates()
	home.tick_save(delta)
	_update_restaurant_ranges()
	if showcasing:
		_update_daylight()
		_update_automatic_room_lights()
		return
	_update_workplace_signs()
	marker.visible = selected != null and selected.visible and view != View.PLAY
	if marker.visible:
		var at := selected.visual.global_position
		marker.position = Vector3(at.x,editor.story_at(selected.position.y)*editor.STORY_HEIGHT+.057+editor.walking_rise(selected.position),at.z)
	var toy_kind := _manual_toy_kind()
	var toy_contact: bool = not toy_kind.is_empty() and home.routines[selected].toy_contact
	hud.show_toy_controls(not toy_kind.is_empty(),toy_contact,toy_kind == editor.Toys.SLIME,view == View.PLAY)
	if not toy_contact:
		toy_pointer = -2
	hud.show_interaction(interaction_label())
	hud.show_home_entry_issue(nearby_home_entry_issue() if can_steer and not toy_contact else "")
	hud.lift_down.visible = hud.action.visible and hud.action.text == "Lift up" and _lift_destination(-1) != null
	hud.talk_button.visible = (view == View.PLAY and hud.action.visible and hud.action.text != "Talk"
		and toy_kind.is_empty() and not hud.lift_down.visible and _nearby_chat_guest() != null)
	_update_christmas_prompt(delta)
	_update_town_prompt(delta)
	var building_site := building and editor.structures.has(structure_id)
	var intro_site := _drawing_intro_home() and intro_site_clear and shape_draft.tiles.is_empty() and not hud.type_panel.visible
	site_marker.visible = (building_site and venue_edit_mode != "Relink area") or not located_site.is_empty() or intro_site
	if building_site:
		site_marker.position = editor.center(editor.structures[structure_id].cell) + Vector3.UP * 1.2
		site_marker.text = structure_type if editor.venue_gaps(structure_id).is_empty() else structure_type + " · Needs repair"
	elif intro_site:
		site_marker.position = editor.center(INTRO_HOME_SITE) + Vector3.UP*.48
		site_marker.text = "Start here\n↓"
	elif site_marker.visible:
		site_marker.position = editor.center(located_site.cell) + Vector3.UP * 2.1
		site_marker.text = located_site.label
	_update_case_marker()
	if building and not hud.type_panel.visible and structure_type in Facilities.TYPES:
		if not structure_id.is_empty() and not editor.structures.has(structure_id):
			use_structure(Facilities.OUTDOORS)
		else:
			_update_build_checklist()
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
	if hud.orange_tree_panel.visible:
		_update_orange_tree()
	if hud.amenity_panel.visible:
		_update_amenity()
	if hud.plush_panel.visible:
		_update_plush_pile()
	if hud.grocery_panel.visible:
		_update_grocery()
	if hud.stand_panel.visible:
		_update_stand()
	var seconds := fposmod(home.game_time,home.DAY)
	hud.clock_label.text = "DAY %d   ·   %s" % [floori(home.game_time/home.DAY)+1,home.clock_time_label(seconds)]
	_update_daylight()
	_update_automatic_room_lights()
	_update_salon()

func _refresh_room_lighting() -> void:
	_close_light()
	var build_tiles := []
	if _has_edit_scope():
		var site: Dictionary = editor.structures[structure_id]
		if site.type in Facilities.TYPES and site.type not in Facilities.OUTDOOR_VENUES + [Facilities.HOME,Facilities.SHARED_LOBBY]:
			build_tiles = home.graph.structure_cells(structure_id,site.cell)
	editor.rebuild_room_lighting(home.graph.enclosed,build_tiles)
	_update_daylight(true)

func _room_for_light(key: Vector4i) -> Array:
	if editor.pieces.get(key,[""])[0] in editor.LIGHTING:
		return home.graph.enclosed.get(Vector2i(key.y,key.z),[])
	return []

func _room_light_interaction(key: Vector4i, room: Array) -> Dictionary:
	var on: bool = editor.nodes[key].get_node("LampGlow").visible
	return {"label":"Turn room lights off" if on else "Turn room lights on","action":"Room lights","room":room}

func _open_light(key: Vector4i) -> bool:
	if editor.fixture_light(key) == null:
		return false
	light_key = key
	editor.highlight(key)
	hud.light_error.hide()
	_update_light_panel()
	hud.light_panel.show()
	return true

func _update_light_panel() -> void:
	var lamp := editor.fixture_light(light_key)
	if lamp == null:
		_close_light()
		return
	var intensity := editor.fixture_intensity(lamp)
	hud.light_title.text = editor.pieces[light_key][0]
	hud.light_intensity.text = "Intensity  %d%%" % intensity
	hud.light_dim.disabled = intensity <= 10
	hud.light_brighten.disabled = intensity >= 100
	for colour: Color in hud.light_colours:
		hud.light_colours[colour].set_pressed_no_signal(lamp.light_color.is_equal_approx(colour))
	var subject := "light" if _room_for_light(light_key).is_empty() else "room lights"
	hud.light_switch.text = "Turn %s %s" % [subject,"off" if lamp.visible else "on"]
	hud.light_switch.show()

func _light_action(action: String, value: Variant) -> void:
	if action == "Close":
		_close_light()
		return
	var saved := false
	if action == "Switch":
		var room := _room_for_light(light_key)
		saved = editor.toggle_fixture_light(light_key) if room.is_empty() else editor.toggle_room_lights(room)
	else:
		var lamp := editor.fixture_light(light_key)
		if lamp == null:
			_close_light()
			return
		var intensity := editor.fixture_intensity(lamp)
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

func _open_tree_lights(key: Vector4i) -> bool:
	if editor.pieces.get(key,[""])[0] != Christmas.TREE:
		return false
	_close_furniture()
	tree_light_key = key
	hud.tree_light_error.hide()
	hud.tree_light_panel.show()
	_refresh_tree_lights()
	return true

func _refresh_tree_lights() -> void:
	if tree_light_key == editor.NONE:
		return
	var item: Array = editor.pieces.get(tree_light_key,[""])
	if item[0] != Christmas.TREE:
		_close_tree_lights()
		return
	var settings := Christmas.light_settings(item)
	for axis in hud.tree_light_buttons.size():
		var choices: Array = hud.tree_light_buttons[axis]
		for index in choices.size():
			choices[index].set_pressed_no_signal(index == settings[axis])

func _tree_light_choice(axis: int, index: int) -> void:
	if axis < 0:
		_close_tree_lights()
		return
	var item: Array = editor.pieces.get(tree_light_key,[""])
	if item[0] != Christmas.TREE:
		_close_tree_lights()
		return
	var settings := Christmas.light_settings(item)
	if settings[axis] != index:
		settings[axis] = index
		var next := editor.pieces.duplicate()
		next[tree_light_key] = item.slice(0,2) + [settings]
		editor.apply(next)
	hud.tree_light_error.visible = Christmas.light_settings(editor.pieces[tree_light_key]) != settings
	_refresh_tree_lights()

func _close_tree_lights() -> void:
	tree_light_key = editor.NONE
	hud.tree_light_panel.hide()

func _update_daylight(force := false) -> void:
	var hour := fposmod(home.game_time,home.DAY)/home.HOUR
	editor.update_bird_flight(hour >= 6.5 and hour < 22.75)
	var amount := 0.0 if home.time_of_day() == home.TimeOfDay.OVERNIGHT else lerpf(1.0,.30,smoothstep(17.0,18.0,hour))
	var raining := Garden.weather_at(home.game_time,home.HOUR) == Garden.Weather.RAIN
	if raining:
		amount *= .67
	neighborhood.update_sky(home.game_time,home.HOUR,raining,force)
	if not force and amount == daylight:
		editor.window_light.rotation = neighborhood.sun.rotation
		return
	daylight = amount
	neighborhood.set_daylight(amount)
	if showcasing:
		neighborhood.environment.ambient_light_energy += .10
		neighborhood.sun.light_energy *= .82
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

func _track_suggested_build() -> void:
	var structures: Dictionary = home.graph.structure_types
	var pending: String = home.pending_build_venue
	if not pending.is_empty() and structures.get(pending) != known_structure_types.get(pending):
		home.finish_build_use(pending)
		pending = ""
	if pending.is_empty() and not home.mayor_id.is_empty():
		for id: String in structures:
			if structures[id] == mayor_build_type and known_structure_types.get(id) != mayor_build_type:
				if MayorProjects.waits_for_use(mayor_build_type):
					home.pending_build_venue = id
				home.mayor_interviews.clear()
				home.save_in = 0.0
				mayor_alternate = ""
				break
	known_structure_types = structures
	mayor_refresh_in = 0.0
	_refresh_intro_home()

func _refresh_intro_home() -> void:
	if not intro_active:
		return
	if editor.structures.get(intro_home_id,{}).get("type") == Facilities.HOME:
		return
	intro_home_id = ""
	for id: String in editor.structures:
		var site: Dictionary = editor.structures[id]
		if site.type == Facilities.HOME and site.cell != STARTER_COTTAGE and editor.story_of(site.cell) == 0:
			intro_home_id = id
			return

func _drawing_intro_home() -> bool:
	return intro_active and intro_home_id.is_empty() and building and category == "Shape" \
		and structure_type == Facilities.HOME and structure_id.is_empty() and build_story == 0

func _building_intro_home() -> bool:
	return intro_active and building and not intro_home_id.is_empty() and structure_id == intro_home_id

func _intro_bed_key() -> Vector4i:
	var room = home.graph.structure_rooms.get(intro_home_id)
	if room != null and room.problem.is_empty():
		for bed: String in room.beds:
			if home.bed_owner(bed) == null:
				return room.bed_locations[bed]
	return editor.NONE

func _continue_building_intro() -> void:
	var key := _intro_bed_key()
	if key != editor.NONE and (not building or structure_id == intro_home_id):
		_open_bed_picker(key)
		return
	if not editor.structures.has(intro_home_id):
		return
	if not building:
		_build_action("Build")
	var site: Dictionary = editor.structures[intro_home_id]
	town_focus = editor.center(site.cell+Vector2i.ONE)
	use_structure(Facilities.HOME,intro_home_id)
	var room = home.graph.structure_rooms.get(intro_home_id)
	if not editor.building_shape(intro_home_id,0).is_empty() and editor.venue_gaps(intro_home_id).is_empty():
		if room != null and home.graph.room_has_access(room):
			_build_action("Required")
		else:
			_start_entrance()
	_update_camera()

func _dismiss_intro() -> void:
	var restore_manage := _building_intro_home() and category != "Shape" and entrance_step.is_empty()
	intro_active = false
	hud.intro_panel.hide()
	if building and category == "Shape":
		_show_shape_tools()
	if restore_manage:
		hud.manage_button.show()
		_update_build_checklist()
	wardrobe.set_value("tutorial","bean_home_pending",false)
	_write_wardrobe()
	_update_town_prompt(0.0)

func _update_building_intro() -> void:
	hud.intro_panel.visible = intro_active and view == View.TOWN and not postcard.active \
		and not hud.camera_menu.visible and not hud.residents_window.visible and not hud.facility_panel.visible \
		and not hud.christmas_panel.visible and not hud.grocery_panel.visible and not hud.bed_panel.visible
	if not hud.intro_panel.visible:
		return
	var resident: Resident = home.residents_by_id["Bean"]
	var finished: bool = home.has_reachable_bed(resident)
	var message := "%s needs a bed. Choose Build, then Home." % resident.resident_name
	var next := ""
	if finished:
		message = "Build more places and explore what your capybaras get up to."
	elif _intro_bed_key() != editor.NONE and (not building or (structure_id == intro_home_id and entrance_step.is_empty() and category != "Shape")):
		message = "The home is ready. Choose %s to give them the bed." % resident.resident_name
		next = "Assign bed"
	elif not intro_home_id.is_empty():
		if not building or structure_id != intro_home_id:
			message = "Keep working on %s’s home." % resident.resident_name
			if not building or category != "Shape":
				next = "Continue building"
		elif entrance_step == "Door":
			message = "Choose a blue wall edge facing the road for the front door."
		elif entrance_step == "Path":
			message = "Choose the sidewalk to connect %s’s door to the road." % resident.resident_name
		elif category == "Shape":
			message = "Leave enough room for a bed, fridge and bathtub, then save the shape."
		else:
			message = "Add a bed, fridge and bathtub from Required. Leave room to walk around them."
	elif building:
		if _drawing_intro_home() and not hud.type_panel.visible:
			if shape_draft.tiles.is_empty():
				message = "Drag out a room about 4 × 3 tiles, starting at the marker." if intro_site_clear \
					else "Draw a room about 4 × 3 tiles on clear ground near a road."
			else:
				message = "Choose Save shape to build the walls and floor."
		else:
			message = "Choose Home under Structure type."
	hud.intro_title.text = ("%s has a home!" if finished else "Build a home for %s") % resident.resident_name
	hud.intro_instruction.text = message
	hud.intro_next.text = next
	hud.intro_next.visible = not next.is_empty()
	hud.intro_button.text = "Start exploring" if finished else "Skip tutorial"

func _refresh_mayor_projects() -> void:
	mayor_refresh_in = 4.0
	var previous_first: String = "" if mayor_projects.is_empty() else mayor_projects.front().type
	mayor_projects.clear()
	mayor_build_type = ""
	mayor_pending = home.pending_build_venue
	if home.mayor_id.is_empty():
		return
	mayor_projects = MayorProjects.scan(home)
	var first: String = mayor_projects.front().type
	if first != previous_first and first.begins_with("blocked:"):
		mayor_alternate = ""
	var index := mayor_projects.find_custom(func(project): return project.type == mayor_alternate)
	if index < 0:
		mayor_alternate = ""
		index = 0
	if not mayor_projects.is_empty():
		mayor_build_type = mayor_projects[index].type

func _next_mayor_project() -> void:
	if mayor_projects.size() < 2:
		return
	var index := mayor_projects.find_custom(func(project): return project.type == mayor_build_type)
	mayor_alternate = mayor_projects[(index+1) % mayor_projects.size()].type
	mayor_build_type = mayor_alternate
	_update_town_prompt(0.0)

func _locate_mayor_project() -> void:
	var index := mayor_projects.find_custom(func(project): return project.type == mayor_build_type)
	if index < 0 or not mayor_projects[index].has("location"):
		return
	var project := mayor_projects[index]
	var location: Dictionary = project.location
	var owner := home.graph.structure_id(location.cell) if project.get("edit",false) else ""
	if not editor.structures.has(owner):
		_focus_location(location)
		return
	if not building:
		_build_action("Build")
	_focus_location(location)
	use_structure(home.facility_type(owner),owner,false,editor.story_of(location.cell))
	var item: String = project.get("place_item","")
	if not item.is_empty():
		var catalog := "Furniture" if item in build_options("Furniture") else "Appliances"
		_build_action("Facilities" if hud.outdoor_build else catalog)
		_build_action(item)
		hud.reveal_catalog_tool(item)
	hud.makeup_prompt.hide()

func _open_mayor_picker() -> void:
	hud.show_residents(true,true)
	_update_resident_summaries()
	_update_town_prompt(0.0)

func _pick_roster_resident(index: int) -> void:
	if not hud.choosing_mayor:
		select_index(index)
		return
	if not home.appoint_mayor(residents[index]):
		hud.residents_title.text = "Couldn’t save the mayor"
		return
	hud.show_residents(false)
	mayor_survey_in = 0.0
	mayor_refresh_in = 0.0
	_update_town_prompt(0.0)

func _update_town_prompt(delta: float) -> void:
	_update_building_intro()
	if hud.intro_panel.visible:
		hud.makeup_prompt.hide()
		return
	var mayor: Resident = home.residents_by_id.get(home.mayor_id)
	var waiting := not home.pending_build_venue.is_empty()
	mayor_refresh_in -= delta
	if not building and (mayor_refresh_in <= 0.0 or mayor_pending != home.pending_build_venue):
		_refresh_mayor_projects()
	mayor_survey_in -= delta
	if mayor != null and not waiting and not mayor_build_type.is_empty() and home.mayor_interviews.is_empty() and mayor_survey_in <= 0.0:
		mayor_survey_in = 1.0
		home.request_mayor_interview()
	if view != View.TOWN or building or hud.residents_window.visible or hud.creator.visible or hud.christmas_panel.visible:
		hud.makeup_prompt.hide()
		return
	var message := ""
	var has_location := false
	if mayor == null:
		message = "Appoint a mayor to get your next town project."
	elif not mayor_build_type.is_empty():
		var project: Dictionary = mayor_projects[mayor_projects.find_custom(func(candidate): return candidate.type == mayor_build_type)]
		has_location = project.has("location")
		if project.has("message"):
			message = project.message
		else:
			var name_ := MayorProjects.build_name(mayor_build_type)
			var person: Dictionary = project.people.values()[0]
			if project.count > 0:
				message = "Build another %s near %s. %s %s." % [
					name_.split(" ",false,1)[1],_tile_label(person.cell),person.name,person.reason]
			else:
				message = "Build %s. %s %s." % [name_,person.name,person.reason]
	if hud.makeup_prompt_text.text != message:
		hud.makeup_prompt_text.text = message
	hud.mayor_appoint.visible = mayor == null
	hud.mayor_appoint.disabled = home.save_error
	var reporting := mayor != null and not message.is_empty()
	hud.mayor_alternate.visible = reporting and mayor_projects.size() > 1
	hud.mayor_report_title.visible = reporting
	if reporting:
		hud.mayor_report_title.text = "Mayor " + mayor.resident_name
	hud.show_mayor_portrait(mayor if reporting else null)
	hud.makeup_prompt_text.alignment = HORIZONTAL_ALIGNMENT_LEFT if reporting else HORIZONTAL_ALIGNMENT_CENTER
	hud.makeup_prompt_text.disabled = not has_location
	hud.makeup_prompt_text.mouse_filter = Control.MOUSE_FILTER_STOP if has_location else Control.MOUSE_FILTER_IGNORE
	hud.makeup_prompt_text.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if has_location else Control.CURSOR_ARROW
	hud.makeup_prompt_text.tooltip_text = "Show location" if has_location else ""
	hud.makeup_prompt.visible = not message.is_empty()

func _process(delta: float) -> void:
	var focus := postcard.target if postcard.active else (town_focus if view == View.TOWN or selected == null else selected.position)
	var indoors: bool = view == View.PLAY and home.graph.enclosed.has(editor.cell_at(focus))
	garden.step(delta,home.game_time,home.HOUR,focus,not indoors and not building and view != View.DRESS)
	if ambience != null:
		ambience.step(delta,focus,-camera.global_basis.z,home.game_time,home.HOUR,indoors,
			is_instance_valid(movie_studio) or view == View.DRESS or arcade_games.visible or salon.visible or _active_slime() != null)
	if showcasing:
		return
	_sync_slime_view()
	_update_camera(delta)
	_update_cutaways()
	_update_resident_clipping(delta)
	_position_workplace_markers()
	_position_christmas_marker()
	_update_speech_bubbles()
	_position_loose_item_hint()

func _update_speech_bubbles() -> void:
	var contact := home.case_contact()
	var sunset_subtitle := ""
	for resident in residents:
		var routine = home.routines[resident]
		var bubble: PanelContainer = speech_bubbles.get(resident)
		var remaining: float = routine.chat_remaining if routine.nearby_chat else routine.timer
		var questioning: bool = contact != null and routine.questioning_case_contact()
		var gossip: String = routine.cafe_gossip()
		var calling_drone: bool = home.grocery_drone.call_captions.has(resident)
		var compliment: String = routine.fitting_compliment
		var sunset: String = routine.sunset_caption()
		if postcard.active and postcard.sunset_framed and routine.slot.has("sunset_partner") and not sunset.is_empty():
			sunset_subtitle = "%s: %s" % [resident.resident_name,sunset]
		if view == View.DRESS or (not questioning and gossip.is_empty() and compliment.is_empty() and sunset.is_empty()
				and not calling_drone and (routine.chat_tone.is_empty() or remaining <= 0.0)):
			if bubble != null:
				bubble.hide()
			continue
		if bubble == null:
			bubble = hud.add_social_caption(true)
			speech_bubbles[resident] = bubble
		var speaker: Resident = resident
		var line: String
		if questioning:
			line = "Is this yours?"
			if routine.investigation_time >= routine.CASE_QUESTION_SECONDS*.5:
				speaker = contact
				line = "Yes, that's mine! Thank you!" if contact == home.case_owner() else "No, sorry!"
		elif not compliment.is_empty():
			line = compliment
		elif not gossip.is_empty():
			line = gossip
		elif not sunset.is_empty():
			line = sunset
		elif calling_drone and (routine.chat_tone.is_empty() or remaining <= 0.0):
			line = "Groceries by drone, please!"
		else:
			var replying: bool = remaining <= routine.ACTIVITY_SECONDS["Chat"]*.5
			speaker = routine.chat_partner if replying else resident
			line = routine.chat_exchange()[int(replying)]
			if replying and routine.chat_tone == home.MAYOR_SURVEY and home.pending_build_venue.is_empty() and Facilities.TYPES.has(mayor_build_type):
				line = "Could we build %s?" % MayorProjects.build_name(mayor_build_type)
		if not speaker.visible:
			bubble.hide()
			continue
		var label: Label = bubble.get_child(0)
		if label.text != line:
			label.text = line
		var head_height := 1.62 * speaker.visual.scale.y
		_position_social_caption(bubble,speaker.visual.global_position+Vector3.UP*head_height,11.0)
	if postcard.active:
		postcard.sunset_subtitle.text = sunset_subtitle
		postcard.sunset_subtitle.visible = not sunset_subtitle.is_empty()

func _update_case_marker() -> void:
	var kind: String = home.crime.get("kind","")
	case_marker.visible = not building and view != View.DRESS and not kind.is_empty()
	for item: String in case_props:
		case_props[item].visible = case_marker.visible and item == kind
	if not case_marker.visible:
		return
	var prop: Node3D = case_props[kind]
	var carrier: CharacterBody3D = home.residents_by_id.get(home.crime.get("finder",""))
	case_marker.text = "Taking the item to the police station"
	if home.case_owner() != null:
		carrier = home.residents_by_id.get(home.crime.get("officer",""))
		if carrier == null:
			prop.hide()
			case_marker.hide()
			return
		case_marker.text = "Looking for the owner"
	if carrier == null:
		prop.position = editor.center(home.crime.cell) + Vector3(.25,0,.25)
		prop.rotation.y = 0.0
		case_marker.position = prop.position + Vector3.UP * .8
		case_marker.text = kind
	else:
		prop.rotation.y = carrier.visual.rotation.y
		prop.global_position = carrier.visual.to_global(Vector3(.25,.57,.39))
		carrier.arms[1].rotation.x = -.85
		case_marker.position = carrier.position + Vector3.UP * 1.9 * carrier.visual.scale.y

func _show_friendship_change(at: Vector3, change: int) -> void:
	_animate_caption(hud.add_social_caption(false,change),at+Vector3.UP*1.6)

func _show_clinic_sticker(patient: CharacterBody3D, sticker_name: String) -> void:
	var caption := hud.add_social_caption(false,1,"Got a sticker · " + sticker_name)
	_animate_caption(caption,patient.position+Vector3.UP*(1.6*patient.visual.scale.y))

func _animate_caption(caption: PanelContainer, anchor: Vector3) -> void:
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
	caption.global_position = screen-Vector2(caption.size.x*.5,caption.size.y+rise)

func interaction_label() -> String:
	return interaction_target().get("label","")

func nearby_home_entry_issue() -> String:
	if view != View.PLAY or selected == null:
		return ""
	var cell := editor.cell_at(selected.position)
	var at := Vector2(selected.position.x,selected.position.z)
	var nearest := .53*.53
	var message := ""
	for step: Vector2i in editor.STEPS:
		var inner := cell+step
		if editor.pieces.get(editor.edge_key(cell,inner),[""])[0] not in editor.WALKTHROUGH_DOORS:
			continue
		var doorway := editor.center(cell).lerp(editor.center(inner),.5)
		var distance := at.distance_squared_to(Vector2(doorway.x,doorway.z))
		if distance >= nearest or home.graph.nav.blocks_shop_entry(home.graph.id_at(cell),home.graph.id_at(inner)):
			continue
		var issue := home.home_crossing_issue(selected,cell,inner)
		if not issue.is_empty():
			nearest = distance
			message = issue
	return message

func _nearby_scooter(rider: Resident, same_tile_only := false) -> Vector4i:
	if showcasing or building or shared_guest or shared_activity.is_valid():
		return editor.NONE
	var routine = home.routines[rider]
	if rider.sitting or not routine.can_chat_in_place() or routine.has_trolley() or routine.groceries:
		return editor.NONE
	var cell := editor.cell_at(rider.position)
	if editor.story_of(cell) != 0 or editor.roof_at(0).has(cell):
		return editor.NONE
	var nearest := editor.NONE
	var best := INF if same_tile_only else .92*.92
	# Parked scooters keep their exact position, which can be across a corner
	# or two tile boundaries while still within pickup distance. Search the
	# reachable neighborhood rather than only the four adjacent tile centers.
	var reachable := {cell:0}
	var spots: Array[Vector2i] = [cell]
	var cursor := 0
	while not same_tile_only and cursor < spots.size():
		var spot := spots[cursor]
		cursor += 1
		if reachable[spot] >= 3:
			continue
		for step: Vector2i in editor.STEPS:
			var neighbor := spot+step
			if not reachable.has(neighbor) and home.graph.connected(spot,neighbor) \
					and home.graph.edge(spot,neighbor).is_empty() and not editor.roof_at(0).has(neighbor):
				reachable[neighbor] = reachable[spot]+1
				spots.append(neighbor)
	for spot: Vector2i in spots:
		var key := Vector4i(0,spot.x,spot.y,1)
		if editor.ridden_scooter_keys.has(key) or editor.pieces.get(key,[""])[0] not in editor.SCOOTERS:
			continue
		var distance := rider.position.distance_squared_to(editor.nodes[key].position)
		if distance < best:
			nearest = key
			best = distance
	return nearest

func _mount_scooter(rider: Resident, key: Vector4i, step_on := false) -> void:
	scooter_pickups.erase(rider)
	var scooter := Node3D.new()
	add_child(scooter)
	scooter.transform = editor.nodes[key].transform
	editor.draw_scooter(scooter,editor.pieces[key][0])
	scooter_rides[rider] = {"source":key,"model":scooter,"route_step":false,"ramp":editor.NONE,"hop_left":0.0}
	editor.ridden_scooter_keys[key] = true
	editor.update_piece_visibility(key)
	var start := rider.visual.global_position
	var facing := rider.visual.global_rotation.y
	if step_on:
		rider.position.x = scooter.position.x
		rider.position.z = scooter.position.z
		rider.visual.rotation.y = scooter.rotation.y
	rider.mount_scooter()
	if step_on: rider.transition_from(start,facing,.32)

func _scooter_ramp_lift(ride: Dictionary, previous: Vector3, position_now: Vector3, delta: float) -> float:
	if ride.hop_left > 0.0:
		ride.hop_left = maxf(0.0,ride.hop_left-delta)
		var progress := 1.0-float(ride.hop_left)/float(ride.hop_seconds)
		return (ride.hop_height+ride.hop_arc*4.0*progress)*(1.0-progress)

	var cell := editor.cell_at(position_now)
	var key: Vector4i = ride.ramp
	var climbing := key != editor.NONE
	if not climbing:
		key = editor.occupied_cells.get(cell,editor.NONE)
	var style: String = editor.pieces.get(key,[""])[0]
	var ramp: Node3D = editor.nodes.get(key)
	if style not in editor.RAMP_RISE or not is_instance_valid(ramp):
		ride.ramp = editor.NONE
		return 0.0
	var start := ramp.to_local(previous)
	var end := ramp.to_local(position_now)
	var long_ramp := style == editor.LONG_SCOOTER_RAMP
	var edge := editor.STEP if long_ramp else editor.STEP/2.0
	var rise: float = editor.RAMP_RISE[style]
	if climbing and start.z < edge and end.z >= edge:
		var lip_x := lerpf(start.x,end.x,(edge-start.z)/(end.z-start.z))
		if absf(lip_x) < editor.RAMP_WIDTH/2.0:
			ride.ramp = editor.NONE
			ride.hop_seconds = .58 if long_ramp else SCOOTER_HOP_SECONDS
			ride.hop_left = ride.hop_seconds
			ride.hop_height = editor.RAMP_BASE+rise
			ride.hop_arc = .48 if long_ramp else .36
			return ride.hop_height
	if absf(end.x) >= editor.RAMP_WIDTH/2.0 or end.z < -edge or end.z >= edge or (not climbing and start.z > -edge):
		ride.ramp = editor.NONE
		return 0.0
	ride.ramp = key
	return editor.RAMP_BASE+rise*inverse_lerp(-edge,edge,end.z)

func _scooter_route_step(rider: Resident, target: Vector2i) -> bool:
	var routine = home.routines[rider]
	if building or editor.story_of(target) != 0 or editor.roof_at(0).has(target) \
			or routine.has_trolley() or routine.groceries or is_instance_valid(routine.food):
		_park_scooter(rider)
		return false
	if not rider.riding_scooter:
		# Keep the five-square minimum on the existing journey, before adding
		# any pickup detour. A pickup never searches beyond an adjacent tile.
		var remaining := 0.0
		var previous := rider.position
		for waypoint: Vector3 in routine.waypoints:
			remaining += previous.distance_to(waypoint)
			previous = waypoint
		if remaining <= editor.STEP*5.0+.0001:
			return false
		var scooter := _nearby_scooter(rider,true)
		if scooter == editor.NONE:
			return _scooter_pickup_detour(rider,target)
		_mount_scooter(rider,scooter)
	scooter_rides[rider].route_step = true
	return false

func _scooter_pickup_detour(rider: Resident, target: Vector2i) -> bool:
	var routine = home.routines[rider]
	if scooter_pickups.has(rider):
		if routine.waypoints.has(editor.center(scooter_pickups[rider])):
			return false
		scooter_pickups.erase(rider)
	if showcasing or building or shared_guest or shared_activity.is_valid() \
			or rider.sitting or not routine.can_chat_in_place():
		return false
	var cell := editor.cell_at(rider.position)
	if editor.story_of(cell) != 0 or editor.roof_at(0).has(cell):
		return false
	for step: Vector2i in editor.STEPS:
		var neighbor := cell+step
		var key := Vector4i(0,neighbor.x,neighbor.y,1)
		if editor.pieces.get(key,[""])[0] not in editor.SCOOTERS or editor.ridden_scooter_keys.has(key) \
				or editor.roof_at(0).has(neighbor) or not home.graph.connected(cell,neighbor) \
				or not home.graph.edge(cell,neighbor).is_empty():
			continue
		# If the scooter is already on the next step, simply keep walking.
		if neighbor == target:
			return false
		var pickup := editor.center(neighbor)
		var rejoin := editor.center(cell)
		var detour: Array[Vector3] = [rejoin,pickup,rejoin]
		routine.waypoints = detour+routine.waypoints
		scooter_pickups[rider] = neighbor
		return true
	return false

func _park_scooter(rider: Resident, step_aside := false) -> void:
	if not scooter_rides.has(rider):
		return
	var ride: Dictionary = scooter_rides[rider]
	var source: Vector4i = ride.source
	var scooter: Node3D = ride.model
	var at := scooter.position
	var heading := wrapf(scooter.rotation.y,-PI,PI)
	scooter.queue_free()
	scooter_rides.erase(rider)
	editor.ridden_scooter_keys.erase(source)
	var dismount_start := rider.visual.global_position
	rider.riding_scooter = false
	for paw: Node3D in rider.arms: paw.basis = Basis.IDENTITY
	if step_aside:
		for side in [1.0,-1.0]:
			var foot := constrain_street_step(rider.position,rider.position+scooter.global_basis.x*.51*float(side))
			if foot.distance_to(rider.position) > .38:
				rider.position = foot
				break
	if ride.ramp != editor.NONE or ride.hop_left > 0.0:
		at.y = rider.position.y
		rider.visual_base.position.y = editor.walking_rise(rider.position)
	if not rider.sitting and rider.visual.rotation.x > -1.0:
		rider.animate_walk(false,0.0)
		rider.transition_from(dismount_start,rider.visual.rotation.y,.32)
		if step_aside:
			rider.perch_transition.tween_method(func(t: float):
				rider.legs[0].rotation.x = -.41*sin(t*PI)
				rider.legs[1].rotation.x = .18*sin(t*PI),0.0,1.0,.32)
	var style: String = editor.pieces.get(source,[""])[0]
	if style not in editor.SCOOTERS:
		return
	editor.update_piece_visibility(source)
	if shared_guest or shared_activity.is_valid():
		return
	var cell := editor.cell_at(at)
	var turn := posmod(roundi(heading/(PI/2.0)),4)
	var item := [style,turn]
	var spot := cell
	var destination := Vector4i(0,cell.x,cell.y,1)
	if not editor.fits(destination,item,source) or home.graph.bus_parking.has(cell):
		var nearest := INF
		for y in range(editor.WORLD.position.y,editor.WORLD.end.y):
			for x in range(editor.WORLD.position.x,editor.WORLD.end.x):
				var candidate := Vector4i(0,x,y,1)
				var tile := Vector2i(x,y)
				var distance := at.distance_squared_to(editor.center(tile))
				if distance < nearest and editor.fits(candidate,item,source) and not home.graph.bus_parking.has(tile):
					destination = candidate
					spot = tile
					nearest = distance
		if nearest == INF:
			home.routines[rider].message = "The e-scooter was returned to its last parking spot."
			return
	var offset := at-editor.center(spot) if spot == cell else Vector3.ZERO
	item.append(Vector3(offset.x,heading,offset.z))
	if not editor.park_scooter(source,destination,item):
		home.routines[rider].message = "The e-scooter was returned to its last parking spot."

func interaction_target() -> Dictionary:
	if shared_guest and selected != null and view == View.PLAY and shared_sport.is_valid():
		var field: String = shared_sport.call(selected)
		if not field.is_empty():
			return {"action":"Leave sport","id":field,"label":"Leave game"}
		if shared_actor_driver.is_valid() and shared_actor_driver.call(selected):
			return {"action":"Cancel shared shopping","label":"Cancel shopping"}
	if view != View.PLAY or selected == null or hud.grocery_panel.visible or hud.fridge_panel.visible or hud.chat_panel.visible:
		return {}
	if selected.riding_scooter:
		return {"label":"Park e-scooter","action":"Park scooter"}
	if selected.leaving_cinema_chair:
		return {}
	var routine = home.routines[selected]
	if routine.manual_toy:
		return {"label":"Done playing","action":"Finish toy"}
	if routine.nearby_chat:
		return {}
	if not routine.sport_id.is_empty():
		return {"label":"Leave sports session","action":"Leave sport"}
	if routine.chat_bench != null and selected.sitting:
		return {"label":"Stand up","action":"Stand"}
	if not routine.queue.is_empty() and routine.queue[0] == home.Routine.TAKEAWAY:
		return {"label":"Stop eating" if routine.timer > 0 else "Cancel meal","action":"Cancel"}
	if not routine.queue.is_empty() and routine.queue[0] == home.Routine.BOBA_WALK:
		return {"label":"Finish boba","action":"Finish boba"} if routine.boba_remaining > 0 else {}
	if is_instance_valid(routine.boba_order):
		return {"label":"Cancel order","action":"Cancel"}
	if not routine.queue.is_empty() and routine.queue[0] in [home.Routine.LAUNDRY,home.Routine.PUT_AWAY]:
		return {"label":"Cancel laundry","action":"Cancel"}
	if routine.playground_single and not routine.visit_id.is_empty():
		return {"label":"Leave activity" if routine.timer > 0 else "Cancel ride","action":"Cancel"}
	if routine.timer > 0:
		if not routine.visit_id.is_empty():
			return {"label":"Leave activity","action":"Cancel"}
		var label: String = {editor.Toys.PLAY:"Stop playing","Sleep":"Wake up","Eat":"Stop eating","Exercise":"Stop workout","Water plant":"Stop watering",
			Facilities.PICK_ORANGES:"Stop picking",home.Routine.DROP_ORANGES:"Cancel drop-off"}.get(routine.queue[0],"")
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
	var sport: String = home.facility_type(venue)
	if sport == Facilities.SLIME and routine.can_start_direct_action() and routine.visit_id.is_empty():
		var room = home.graph.structure_rooms.get(venue)
		var nearest := {}
		var reach := pow(editor.STEP*2.25,2)
		if room != null and home.within_service_hours(venue) and not home.closed_shops.has(venue) and home.can_visit(venue,selected):
			for tv: Dictionary in room.service_slots.get(Facilities.SLIME_TV,[]):
				if access == tv.at: return {"label":"Watch tutorial on YouTube","action":"Slime tutorial","key":tv.key}
			for spot: Dictionary in room.service_slots.get(Facilities.SLIME_BENCH,[]):
				var distance := selected.position.distance_squared_to(editor.center(spot.face))
				if distance <= reach and not home.service_slot_taken(selected,spot,sport):
					nearest = spot
					reach = distance
			if not nearest.is_empty():
				return {"label":"Make slime","action":"Leisure","id":venue,"slot":nearest.merged({"activity":Facilities.SLIME_BENCH})}
	if sport in Facilities.SPORTS and home.facility_ready(venue) and not home.sports.sessions.has(venue) and home.sports.eligible(routine,false):
		return {"label":Facilities.TYPES[sport].activity,"action":"Start sport","id":venue}
	if not home.can_visit(venue,selected):
		venue = ""
	var scooter := _nearby_scooter(selected)
	if scooter != editor.NONE:
		return {"label":"Ride e-scooter","action":"Ride scooter","key":scooter}
	var target := {}
	var best := INF
	for step: Vector2i in editor.STEPS:
		var face := access + step
		if not home.can_cross_room(selected,access,face):
			continue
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
			var toy: String = editor.pieces.get(attachment,[""])[0]
			var toy_spot := {"key":attachment,"at":access,"face":face}
			if (toy in editor.Toys.ITEMS and toy_spot in home.graph.toy_spots.get(attachment,[])
					and routine.can_start_direct_action() and routine.toy_available(toy_spot)):
				option = {"label":editor.Toys.prompt(toy),"action":editor.Toys.PLAY,"slot":toy_spot}
			else:
				if toy in Facilities.KITCHEN_APPLIANCES:
					key = attachment
				option = fixture_interaction(key,access,face,venue,stand)
		if option.is_empty():
			continue
		var offset := editor.center(face)-selected.position
		var forward := selected.visual.basis.z
		var distance := offset.length() - .18 * offset.normalized().dot(forward)
		if option.action == home.Routine.DROP_ORANGES:
			distance -= .4
		if distance < best:
			best = distance
			target = option
	if target.is_empty() and _nearby_chat_guest() != null:
		return {"label":"Talk","action":"Chat"}
	if target.is_empty():
		var room: Array = home.graph.enclosed.get(access,[])
		if not room.is_empty():
			for key: Vector4i in editor.room_fixtures.get(room[0],[]):
				var offset := Vector2i(key.y,key.z)-access
				if key.w == editor.CEILING_LAYER and absi(offset.x)+absi(offset.y) <= 1:
					return _room_light_interaction(key,room)
	return target

func _toggle_gate(key: Vector4i) -> void:
	if not editor.gate_is_open(editor.pieces[key]) or home.gate_can_close(key):
		var using_paw := view == View.PLAY and selected != null
		editor.toggle_gate(key,.06 if using_paw else 0.0)
		if using_paw:
			framed_handle = editor.nodes[key].get_node("Latch")
			selected.reach_for_handle(framed_handle,.36)

func fixture_interaction(key: Vector4i, access: Vector2i, face: Vector2i, venue: String, stand: String) -> Dictionary:
	var item: Array = editor.pieces[key]
	var kind := Facilities.fixture_kind(item[0])
	var routine = home.routines[selected]
	if home.leisure.slimes.surfaces.has(key) and routine.can_start_direct_action():
		return {"label":"Open slime bucket","action":"Open slime","key":key}
	if home.leisure.slimes.can_place(routine,key,access):
		return {"label":"Set down slime bucket","action":"Place slime","key":key,"at":access}
	var lighting_room := _room_for_light(key)
	if not lighting_room.is_empty():
		return _room_light_interaction(key,lighting_room)
	if kind == Christmas.TREE and routine.can_chat_in_place() and routine.can_start_direct_action():
		var spot := {"key":key,"at":access,"face":face}
		if spot in home.visit_options(Facilities.TREE_POSE,selected):
			return {"label":Facilities.TREE_POSE,"action":"Christmas pose","slot":spot}
	if (kind == editor.Landscape.ORANGE_TREE and home.leisure.count(selected,"oranges") == 0
			and routine.can_chat_in_place() and routine.can_start_direct_action()):
		var spot := {"key":key,"at":access,"face":face}
		if spot in home.graph.orange_tree_spots:
			return {"label":Facilities.PICK_ORANGES,"action":Facilities.PICK_ORANGES,"slot":spot}
	if (kind in ["Fridge","Grocery shelf"]+Facilities.GROCERY_DISPLAYS
			and routine.can_chat_in_place() and routine.can_start_direct_action()):
		var spot := {"key":key,"at":access,"face":face}
		if not home.orange_dropoff(selected,spot).is_empty():
			return {"label":home.Routine.DROP_ORANGES,"action":home.Routine.DROP_ORANGES,"slot":spot}
	if kind in Facilities.PLAY_EQUIPMENT and routine.available_to_chat(true):
		var playground := venue if home.facility_type(venue) == Facilities.PLAYGROUND else Facilities.PLAYGROUND
		for spot: Dictionary in home.visit_options(playground,selected,false,kind):
			if spot.key == key and spot.at == access and spot.face == face:
				return {"label":home.leisure.action(Facilities.PLAYGROUND,spot,selected),"action":"Leisure","id":playground,"slot":spot}
	var game: String = {"Two-player cabinet":"Play Pong","Claw machine":"Play the claw machine",
		Facilities.MANDARIN_ROLL:"Play Mandarin Roll"}.get(kind,"")
	if not game.is_empty():
		# A nearby player doesn't need a route from the street to use the cabinet.
		var room = home.graph.fixture_rooms.get(key)
		if (room == null or room.structures.size() != 1 or not room.cells.has(access)
			or access-face != editor.front_step(item[1]) or not routine.can_chat_in_place() or not routine.can_start_direct_action()):
			return {}
		var arcade: String = room.structures[0]
		if home.facility_type(arcade) != Facilities.ARCADE or not home.within_service_hours(arcade) or home.closed_shops.has(arcade):
			return {}
		var spot := {"key":key,"at":access,"face":face,"activity":kind}
		if not home.service_slot_taken(selected,spot,Facilities.ARCADE):
			return {"label":game,"action":"Arcade game","id":arcade,"slot":spot}
		return {}
	var node: Node3D = editor.nodes[key]
	if routine.available_to_chat():
		if kind == Facilities.DRINKING_FOUNTAIN:
			for spot: Dictionary in home.visit_options(Facilities.DRINK_WATER,selected):
				if spot.key == key and spot.at == access:
					return {"label":Facilities.DRINK_WATER,"action":"Leisure","id":Facilities.DRINK_WATER,"slot":spot}
		if kind in ["Bench","Picnic table"] and home.leisure.count(selected,"pastries") > 0:
			for spot: Dictionary in home.visit_options(Facilities.PASTRIES,selected):
				if spot.key == key and spot.at == access and spot.face == face:
					return {"label":"Eat pastries here","action":"Leisure","id":Facilities.PASTRIES,"slot":spot}
		var type := home.facility_type(venue)
		if type in Facilities.LEISURE_VENUES and type not in [Facilities.PLAYGROUND,Facilities.SLIME]:
			var fixtures: Array = [Facilities.TYPES[type].fixtures[1]]
			if type == Facilities.LIBRARY:
				fixtures.append_array(["Bookshelf","Story rug"])
			elif type == Facilities.ARCADE:
				fixtures = ["Prize counter"]
				if kind == "Prize counter" and home.leisure.count(selected,"tokens") == 0:
					var seats: Array = home.graph.structure_rooms[venue].service_slots.get(kind,[])
					if seats.any(func(spot): return spot.key == key and spot.at == access and spot.face == face):
						return {"label":"Check prize counter","action":"Check prize counter","key":key}
			if kind in fixtures:
				for spot: Dictionary in home.visit_options(venue,selected,false,kind):
					if spot.key == key and spot.at == access and spot.face == face:
						return {"label":home.leisure.action(type,spot,selected),"action":"Leisure","id":venue,"slot":spot}
	if not venue.is_empty() and home.facility_type(venue) not in Facilities.SPORTS:
		var type: String = home.facility_type(venue)
		if type in Facilities.LEISURE_VENUES or type == Facilities.FARM:
			return {}
		if home.past_last_call(venue,selected):
			return {}
		var room = home.graph.structure_rooms[venue]
		if type == Facilities.GYM and kind == Facilities.EXERCISE_MAT:
			return {"label":"Work out","action":"Facility","id":venue} if room.service_slots.get(kind,[]).any(
				func(mat): return mat.key == key) else {}
		var fixture: String = Facilities.TYPES[type].fixtures[0 if type == "Doctor" else 1]
		var venue_seat: bool = room.guest_seats.any(func(slot): return slot.key == key and slot.at == access)
		if type == Facilities.CLOTHES_SHOP and kind in Facilities.TYPES[type].fixtures:
			return {"label":Facilities.TYPES[type].activity,"action":"Facility","id":venue} \
				if not home.visit_slot(venue,selected).is_empty() else {}
		if type == Facilities.SKINCARE and kind in Facilities.SKINCARE_STATIONS:
			return {"label":Facilities.TYPES[type].activity,"action":"Facility","id":venue} \
				if home.can_visit(venue,selected) else {}
		if type == Facilities.CAFE and kind in ["Register",Facilities.ESPRESSO_MACHINE,"Chair","Café table"]:
			return {"label":Facilities.TYPES[type].activity,"action":"Facility","id":venue} \
				if not home.visit_slot(venue,selected).is_empty() else {}
		if venue_seat or ((kind == fixture or kind in ["Clothes rack","Weights rack"]) and room.service_slots.get(kind,[]).any(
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
			if routine.can_start_direct_action():
				var beds := Facilities.bed_ids(item)
				if routine.bed_id in beds:
					beds.erase(routine.bed_id)
					beds.push_front(routine.bed_id)
				for bed: String in beds:
					slot.id = bed
					if routine.can_sleep_in(slot):
						var label := "Sleep in bed" if beds.size() == 1 else "Sleep in " + _bunk_name(bed).to_lower()
						return {"label":label,"action":"Sleep","slot":slot}
		Facilities.BATHTUB:
			if routine.can_start_direct_action() and slot in routine.home_bathtub_slots() and routine.bathtub_free(key):
				return {"label":"Soak in the spa tub" if item[0] == Facilities.SPA_TUB else "Take a bath","action":"Wash","slot":slot}
		"Fridge":
			if routine.can_start_direct_action() and routine.can_eat_from(slot,true) and routine.fridge_turn(slot):
				return {"label":"Eat from fridge","action":"Eat","slot":slot}
			var room = home.graph.fixture_rooms.get(key)
			if room != null and room.register_id >= 0:
				return {"label":"Browse groceries","action":"Grocery","key":key}
			return {"label":"Check fridge","action":"Fridge","key":key}
		"Trolley return":
			if (home.services_open() or routine.has_trolley()) and routine.checkout_plot < 0 and not routine.groceries:
				return {"label":"Return trolley" if routine.has_trolley() else "Take a trolley","action":"Trolley","key":key}
		var display when display in ["Register","Grocery shelf"] + Facilities.GROCERY_DISPLAYS:
			var room = home.graph.fixture_rooms.get(key)
			if room != null and room.register_id >= 0:
				return {"label":"Shop at register" if kind == "Register" else "Browse groceries","action":"Grocery","key":key}
		Facilities.EXERCISE_MAT:
			if home.facility_type(home.graph.structure_id(face)) != Facilities.GYM and routine.can_start_direct_action():
				return {"label":"Work out","action":"Exercise","slot":slot}
		Facilities.FERN:
			if routine.can_start_direct_action():
				return {"label":"Water fern","action":"Water plant","slot":slot}
		"Mirror","Fitting mirror":
			if node.to_local(selected.position).z > .29:
				return {"label":"Check your outfit","action":"Dress","key":key}
		_:
			if kind == "Bench" or kind in CHAIRS:
				if kind == Facilities.MAKEUP_CHAIR and home.facility_type(home.graph.structure_id(face)) == Facilities.MAKEUP:
					return {}
				var local := node.to_local(selected.position)
				var table_tile: Vector4i = home.graph.table_tile_at_chair(face,item[1]) if kind == "Chair" else editor.NONE
				if local.z < .29:
					var front_cell: Vector2i = face+editor.STEPS[posmod(2-item[1],4)]
					var belt_key := Vector4i(0,front_cell.x,front_cell.y,1)
					if table_tile == editor.NONE and (kind != "Chair" or editor.pieces.get(belt_key,[""])[0] not in Facilities.TRACK
						or not home.graph.edge(face,front_cell).is_empty()):
						return {}
				var indices := ([0,1] if local.x < .4 else [1,0]) if kind == "Bench" else [0]
				for index: int in indices:
					var seat := home.bench_seat(node,index) if kind == "Bench" else node.to_global(Vector3(0,.30,.04))
					if table_tile != editor.NONE:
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
						if table_tile != editor.NONE:
							var tile := Vector2i(table_tile.y,table_tile.z)
							label = "Sit at "+str(editor.pieces[editor.occupied_cells[tile]][0]).to_lower()
							var toward := editor.center(tile)-node.position
							angle = atan2(toward.x,toward.z)
						return {"label":label,"action":"Sit","node":node,"seat":seat,"angle":angle,"key":key}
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
	if landing in home.graph.lift_links.get(cell,[]) and home.can_cross_room(selected,cell,landing):
		return editor.center(landing)
	return null

func _use_lift(direction: int) -> void:
	var destination = _lift_destination(direction)
	if destination == null:
		return
	var routine = home.routines[selected]
	routine.waypoints.clear()
	var departure := selected.visual.global_position
	if is_instance_valid(lift_platform):
		lift_platform.hide()
		lift_platform.queue_free()
	var cell := editor.cell_at(selected.position)
	var fixture: Node3D = editor.nodes[Vector4i(0,cell.x,cell.y,1)]
	var rider := selected
	rider.position = destination
	rider.transition_from(departure,rider.visual.global_rotation.y,.69,.16)
	var car := fixture.get_node("LiftPlatform").duplicate() as Node3D
	rider.seat_motion.add_child(car)
	car.show()
	car.rotation.y = fixture.rotation.y
	var landing := editor.cell_at(destination)
	var platforms: Array[Node3D] = [fixture.get_node("LiftPlatform"),editor.nodes[Vector4i(0,landing.x,landing.y,1)].get_node("LiftPlatform")]
	var trip_id := car.get_instance_id()
	for platform in platforms:
		platform.hide()
		platform.set_meta("lift_ride",trip_id)
	car.tree_exiting.connect(func():
		for platform in platforms:
			if is_instance_valid(platform) and platform.get_meta("lift_ride",0) == trip_id:
				platform.remove_meta("lift_ride")
				platform.show())
	lift_platform = car
	var button := car.get_node("FloorButton") as Node3D
	rider.reach_for_handle(button,.54)
	var readout := Label3D.new()
	readout.text = str(editor.story_of(cell)+1)
	readout.pixel_size = .0011
	readout.font_size = 44
	readout.outline_size = 0
	button.get_parent_node_3d().add_child(readout)
	readout.position = Vector3(.27,1.005,-.015)
	Art.box(car,Vector3(.27,1.005,-.047),Vector3(.14,.088,.045),"3f565a")
	var trip := car.create_tween()
	trip.tween_method(func(t: float):
		rider.legs[0].rotation.x = -.21*sin(PI*t)
		rider.legs[1].rotation.x = .14*sin(PI*t),0.0,1.0,.17)
	trip.tween_interval(.32)
	trip.tween_callback(func(): readout.text = str(editor.story_at(destination.y)+1))
	trip.tween_interval(.31)
	trip.tween_method(func(t: float):
		for leg: Node3D in rider.legs: leg.rotation.x = -.17*sin(t*PI),0.0,1.0,.21)
	trip.tween_callback(car.queue_free)
	selected.velocity = Vector3.ZERO
	_update_camera()
	_update_cutaways()

func interact() -> void:
	var target := interaction_target()
	if target.is_empty():
		return
	var routine = home.routines[selected]
	match target.action:
		"Ride scooter":
			_mount_scooter(selected,target.key,true)
			routine.waypoints.clear()
		"Park scooter":
			_park_scooter(selected,true)
			selected.velocity = Vector3.ZERO
		"Start sport":
			if _shared_request(selected,"sport",target.id):
				return
			var notice := home.sports.start(target.id,selected)
			if not notice.is_empty():
				routine.activity_error = notice
		"Leave sport":
			if not _shared_request(selected,"leave_sport",target.get("id",routine.sport_id)):
				home.sports.finish(routine.sport_id)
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
		editor.Toys.PLAY:
			_clear_pointers()
			routine.use_nearby(target.action,target.slot,true)
		"Finish toy":
			_end_manual_toy()
		"Eat","Sleep","Wash","Exercise","Water plant",home.Routine.COOK,Facilities.PICK_ORANGES,home.Routine.DROP_ORANGES:
			routine.use_nearby(target.action,target.slot)
		home.Routine.LAUNDRY:
			routine.request(target.action)
		Facilities.MOVIE_NIGHT:
			if not home.start_friendly_visit(routine,Facilities.MOVIE_NIGHT,target.slot):
				routine.message = "No friends are free to join movie night."
		"Cancel shared shopping":
			_shared_request(selected,"cancel_buy")
		"Finish boba":
			routine.plan_boba_disposal()
		"Cancel":
			routine.cancel(routine.queue[0])
		"Stand":
			routine.stand_up()
		"Sit":
			routine.take_seat(target.node,target.seat,target.angle,target.label)
			home.record_amenity_use(target.get("key",editor.NONE))
		"Trolley":
			if not routine.has_trolley():
				var room = home.graph.fixture_rooms.get(target.key)
				if room != null and room.register_id >= 0:
					home.record_visitor(home.grocery_venue_id(room),selected)
			routine.toggle_trolley(editor.nodes[target.key])
		"Grocery":
			if _open_grocery(target.key):
				var room = home.store(grocery_plot)
				if room != null and home.grocery_ready(room):
					home.record_visitor(home.grocery_venue_id(room),selected)
		"Fridge":
			_open_fridge(target.key)
		"Dress":
			var reflection: Vector3 = editor.nodes[target.key].global_position-selected.position
			selected.visual.rotation.y = atan2(reflection.x,reflection.z)
			set_view(View.DRESS)
			if view == View.DRESS: hud.glance_in_mirror()
		"Chat":
			_open_chat()
		"Fish":
			if routine.available_to_chat():
				routine.start_outing(Facilities.FISHING,target.slot)
		"Stand visit":
			routine.request(home.Routine.VISIT+target.id)
		"Facility":
			routine.visit_facility(target.id)
		"Slime tutorial":
			framed_handle = editor.nodes[target.key].get_node("TutorialButton")
			selected.reach_for_handle(framed_handle,.84)
			if OS.shell_open(preload("res://scripts/slime_fixtures.gd").LESSON_URL) != OK:
				routine.activity_error = "Couldn’t open the tutorial in your browser."
		"Open slime":
			_open_home_slime(target.key)
		"Place slime":
			if home.leisure.slimes.place(routine,target.key,target.at):
				var recipe: Dictionary = home.leisure.slimes.surfaces[target.key]
				framed_handle = home.leisure.slimes.displays[recipe.id]
		"Leisure":
			if home.facility_type(target.id) == Facilities.SLIME:
				routine.start_outing(target.id,target.slot)
				routine.manual_slime = true
			else:
				routine.use_leisure_fixture(target.id,target.slot)
		"Check prize counter":
			routine.message = "A prize costs one token"
			var tray: Node3D = editor.nodes[target.key].get_node("TokenTray")
			selected.reach_for_handle(tray,.56)
			framed_handle = tray
		"Arcade game":
			_open_arcade_game(target.id,target.slot)

func _open_arcade_game(id: String, seat: Dictionary) -> void:
	_clear_pointers()
	var player := selected
	var routine = home.routines[player]
	routine.stop_night()
	player.velocity = Vector3.ZERO
	var facing := editor.center(seat.face)-player.position
	player.visual.rotation.y = atan2(facing.x,facing.z)
	arcade_venue = id
	home.record_visitor(id,player)
	arcade_actor = player
	arcade_entry_position = player.global_position
	arcade_prize = false
	var cabinet: Node3D = editor.nodes[seat.key]
	var control := "Control0"
	if seat.activity == Facilities.MANDARIN_ROLL:
		control = "Mandarin"
	elif seat.activity == "Two-player cabinet" and cabinet.to_local(editor.center(seat.face)).x > .4:
		control = "Control1"
	arcade_control = cabinet.get_node(control)
	var stance := cabinet.to_global(Vector3(arcade_control.position.x,0,1.12))
	stance.y = player.global_position.y
	if editor.cell_at(stance) == editor.cell_at(player.global_position):
		player.global_position = stance
	framed_handle = arcade_control
	arcade_games.open(seat.activity)
	hud.action.hide()
	if arcade_fade != null: arcade_fade.kill()
	arcade_games.modulate.a = 0.0
	arcade_fade = arcade_games.create_tween()
	var roll_intro: bool = seat.activity == Facilities.MANDARIN_ROLL
	arcade_fade.tween_property(arcade_games,"modulate:a",1.0,.24).set_delay(.58 if roll_intro else .25)
	if roll_intro:
		var lifted := cabinet.to_local(player.visual.to_global(Vector3(.52,.85,.48)))
		arcade_fade.parallel().tween_property(arcade_control,"position",lifted,.16).set_delay(.15).set_trans(Tween.TRANS_SINE)
		arcade_fade.parallel().tween_property(arcade_control,"position",Vector3(0,.72,-.14),.26).set_delay(.33).from(lifted).set_trans(Tween.TRANS_SINE)
		arcade_fade.tween_property(arcade_control,"position",Vector3(0,.56,.22),0.0)
	else:
		arcade_fade.parallel().tween_property(arcade_control,"position:y",.587,.08).set_delay(.10)
		arcade_fade.parallel().tween_property(arcade_control,"position:y",.61,.10).set_delay(.27).from(.587)

	player.reach_for_handle(arcade_control,.48,-.86)

func _leave_arcade_controls() -> void:
	if not is_instance_valid(arcade_actor): return
	arcade_actor.global_position = arcade_entry_position
	if arcade_fade != null: arcade_fade.kill()
	arcade_games.modulate.a = 1.0
	if is_instance_valid(arcade_control):
		if arcade_control.name == &"Mandarin": arcade_control.position = Vector3(0,.56,.22)
		else: arcade_control.position.y = .61
	var near_miss := arcade_games.claw and not arcade_games.claw_view.moved_toys.is_empty()
	var scored := arcade_games.finished and (arcade_games.roll.points > 0 if arcade_games.roll != null else arcade_games.score.x > arcade_games.score.y)
	var result := arcade_prize or near_miss or (not arcade_games.claw and arcade_games.finished)
	if result:
		var prize: Node3D = home.leisure.held_plush.get(arcade_actor) if arcade_prize else null
		arcade_actor.react_to_arcade(scored and not arcade_games.claw,near_miss,prize,camera)
		framed_handle = arcade_control
	arcade_actor = null
	arcade_control = null

func _finish_pong(points: int) -> void:
	if arcade_games.network_side != 0 and shared_pong_result.is_valid():
		shared_pong_result.call(points)
		return
	var routine = home.routines[selected]
	routine.needs.Boredom = 100.0
	if arcade_games.two_players:
		routine.needs.Friendship = 100.0
	routine.message = home.leisure.record_score(arcade_venue,selected.resident_id,points)

func _finish_mandarin_roll(points: int) -> void:
	var routine = home.routines[selected]
	routine.needs.Boredom = 100.0
	routine.message = home.leisure.record_score(arcade_venue,selected.resident_id,points,true)

func _finish_claw(kind: int) -> void:
	arcade_prize = true
	var routine = home.routines[selected]
	routine.needs.Boredom = 100.0
	routine.message = home.leisure.award_plush(selected,kind)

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
	if selected == null or building or carried != null or selected.riding_scooter:
		return
	var routine = home.routines[selected]
	var nearby := _nearby_chat_guest()
	_close_furniture()
	hud.show_residents(false)
	_clear_pointers()
	chat_target = routine.chat_partner if not routine.chat_tone.is_empty() else nearby
	hud.reset_picker(hud.chat_picker)
	if routine.chat_tone.is_empty():
		routine.chat_response = ""
		hud.chat_line.text = ""
	else:
		hud.chat_line.text = "%s “%s”" % [selected.resident_name,routine.chat_exchange()[0]]
	hud.chat_panel.show()
	_update_chat()

func _pick_chat_target(resident: Resident) -> void:
	if resident not in _available_chat_guests():
		_update_chat()
		return
	chat_target = resident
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
	var picker := hud.chat_picker
	picker.visible = not pending and (chat_guest_list.size() > 1 or (not chat_guest_list.is_empty() and chat_target not in chat_guest_list))
	if picker.visible:
		var entries: Array[Dictionary] = []
		for resident in chat_guest_list:
			entries.append(hud.picker_entry(resident,_heart_text(home.friendship_hearts(selected,resident))))
		hud.show_picker(picker,entries,chat_target)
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

func _shared_request(member: Resident, action: String, target: Variant = null) -> bool:
	return shared_activity.is_valid() and shared_activity.call(member,action,target)

func _home_action(action: String) -> void:
	if selected == null:
		return
	_park_scooter(selected)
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
	elif action in home.Routine.ACTIVITIES.values() + ["Invite a friend to eat","Work",home.Routine.LAUNDRY,editor.Toys.PLAY] and _shared_request(selected,"home",action):
		pass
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
	if not location.is_empty():
		_focus_location(location)

func _focus_location(location: Dictionary) -> void:
	set_view(View.TOWN)
	located_site = location.duplicate()
	town_focus = editor.center(location.cell)
	var story := editor.story_of(location.cell)
	if story > 0 or town_story >= 0:
		town_story = story
		_refresh_town_story()
	zoom = minf(zoom,13.0)
	_update_camera()
	_update_cutaways()

func _begin_pickup() -> void:
	if building or carried != null or selected == home.remote_controlled or selected == remote_pickup:
		return
	set_view(View.TOWN)
	_park_scooter(selected)
	home.bus.dismount(selected)
	home.recycling.cancel(selected)
	home.sports.finish(home.routines[selected].sport_id)
	carried = selected
	_shared_request(carried,"pickup",true)
	if home.routines[carried].nearby_chat:
		home.routines[carried].resolve_chat(false)
	var routine = home.routines[carried]
	var boba_customer = home.boba_customer(carried)
	if boba_customer != null:
		boba_customer.finish(false)
	routine.cancel(home.Routine.WATER_PLANTER)
	routine.cancel(home.Routine.WATCH_GARDEN)
	routine.cancel(home.Routine.WATCH_SUNSET)
	var skincare_customer = home.skincare_customer(routine.work_id)
	if skincare_customer != null and skincare_customer.skincare_visit != null and skincare_customer.skincare_visit.attendant == carried:
		skincare_customer.stop_using()
	var visit_type: String = home.facility_type(routine.visit_id)
	if is_instance_valid(routine.boba_order) or routine.fitting != null or routine.outing_partner != null or (carried.sitting and visit_type == Facilities.CINEMA) \
			or visit_type in [Facilities.GYM,Facilities.SKINCARE]:
		routine.finish(false)
	elif not routine.gym_activity.is_empty():
		routine.stop_using()
	if routine.sticker_doctor != null:
		routine.finish(true)
	elif routine.sticker_patient != null:
		routine.stop_sticker_handoff()
	if home.facility_type(routine.work_id) == Facilities.CLOTHES_SHOP:
		routine.ClothesVisit.reset_pose(carried)
		routine.fitting_compliment = ""
	carried.finish_cinema_exit()
	routine.being_carried = true
	carry_visual_height = carried.visual.position.y
	carried.visual.position.y += .65
	hud.card.hide()
	hud.carry_status.text = "Choose a clear spot to drop %s." % carried.resident_name
	hud.carry_panel.show()

func _end_pickup() -> void:
	if carried == null:
		return
	_shared_request(carried,"pickup",false)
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
	if not home.can_cross_room(carried,editor.cell_at(carried.position),cell):
		hud.carry_status.text = "%s can only visit homes where they’re friends with everyone." % carried.resident_name
		return
	var routine = home.routines[carried]
	var routed := _shared_request(carried,"drop",cell)
	_end_pickup()
	if not routed:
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
			if hud.names[index].visible:
				hud.roster_faces[index].texture = hud.resident_portrait(residents[index])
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
	var laundry_room = routine.residence_room()
	var basket: Dictionary = routine.fullest_laundry_basket(laundry_room) if laundry_room != null else {}
	var doing_laundry: bool = home.Routine.LAUNDRY in routine.queue
	var can_do_laundry: bool = routine.can_do_laundry()
	laundry.visible = not basket.is_empty() or can_do_laundry or doing_laundry
	laundry.disabled = not can_do_laundry or doing_laundry
	laundry.text = "Laundry"
	if not basket.is_empty() and routine.laundry_step == home.Routine.LaundryStep.WASH and not routine.laundry_collected and not doing_laundry:
		laundry.text = "Laundry %d/%d" % [home.laundry_baskets.get(basket.id,0),Facilities.LAUNDRY_CAPACITY]
	var toy_button: Button = hud.home_buttons[editor.Toys.PLAY]
	toy_button.visible = not home.graph.toy_spots.is_empty()
	toy_button.disabled = editor.Toys.PLAY in routine.queue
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
		var item: Array = editor.pieces[bed]
		var label := _bunk_name(routine.bed_id) if item[0] in Facilities.BUNK_BEDS else "Bed"
		hud.home_status.text = "Home · %s at %d, %d" % [label,bed.y,bed.z]
	var tasks: Array[String] = []
	for action: String in routine.queue:
		if action.begins_with(home.Routine.LEAVE_MAKEUP):
			tasks.append("Show off rosy cheeks")
		elif action.begins_with(home.Routine.LEAVE_CINEMA):
			tasks.append("Throw away cinema empties")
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
	if not routine.sport_id.is_empty() and home.sports.sessions[routine.sport_id].game != null:
		activity += "\n" + home.sports.status(routine.sport_id)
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
	if item not in ["Register","Trolley return"] + Facilities.GROCERY_BROWSING or location == null or location.register_id < 0:
		return false
	if not location.structures.is_empty() and home.facility_type(location.structures[0]) != Facilities.GROCERY:
		return false
	grocery_plot = editor.pieces[key][2] if item == "Register" and location.structures.is_empty() else location.register_id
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
		issue = _closed_workplace_status("")
	if location.structures.size() == 1:
		var id: String = location.structures[0]
		if issue.is_empty() and buyer in home.workplace_staff(id):
			issue = "Choose another resident to shop."
		if issue.is_empty() and not home.grocery_ready(location):
			issue = _workplace_status(id,home.workplace_staff(id),home.facility_ready(id))
	var bag: Dictionary = home.purchases.get(buyer.resident_id,{})
	hud.grocery_manage.visible = not location.structures.is_empty()
	hud.grocery_butcher_section.visible = location.slots.has(Facilities.BUTCHER_COUNTER)
	hud.grocery_buyer.text = "Shop as " + buyer.resident_name + "  ›"
	for product: String in home.PRODUCTS:
		var button: Button = hud.grocery_choices[product]
		var quantity := home.product_stock(grocery_plot,product)
		var ordered: int = routine.shopping_order.count(product) if routine.checkout_plot == grocery_plot and routine.shopping_step < 3 else 0
		button.visible = not home.grocery_product_slots(location,product).is_empty()
		button.text = "%s\n%d left" % [product,quantity] if ordered == 0 else "%s\n%d selected" % [product,ordered]
		button.disabled = not button.visible or not issue.is_empty() or not routine.can_add_grocery(grocery_plot,product) or home.save_error
		button.tooltip_text = "%d purchased by %s" % [bag.get(product,0),buyer.resident_name]
	var count := 0
	for quantity: int in bag.values():
		count += quantity
	var stocker := home.grocery_stocking_worker(grocery_plot)
	var status: String = routine.message if stocker == null or routine.checkout_plot == grocery_plot else home.routines[stocker].message
	hud.show_resident_reference(hud.grocery_stocker_reference,stocker if issue.is_empty() else null)
	hud.grocery_status.text = issue if not issue.is_empty() else ("%s · %d purchased" % [status,count])
	hud.grocery_status.text += _visitor_stats(home.grocery_venue_id(location))

func _grocery_action(action: String) -> void:
	match action:
		"Close":
			_close_furniture()
			return
		"Buyer":
			var location = home.store(grocery_plot)
			if location != null:
				var id: String = home.grocery_venue_id(location)
				hud.open_resident_dialog("Choose a shopper",_visitor_entries(id,true),func(resident: Resident):
					grocery_buyer = residents.find(resident)
					_update_grocery(),residents[grocery_buyer])
		"Manage":
			var room = home.store(grocery_plot)
			if room != null and room.structures.size() == 1:
				_open_facility(room.structures[0])
			return
		"Restock":
			home.restock_grocery(grocery_plot)
		_:
			if action in home.PRODUCTS and not hud.grocery_choices[action].disabled:
				if not _shared_request(residents[grocery_buyer],"buy",[grocery_plot,action]):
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
	hud.reset_picker(hud.stand_picker)
	editor.cancel()
	editor.highlight(key)
	hud.stand_staff.menu.hide()
	hud.stand_staff.worker_index = 0 if not home.workplace_staff(stand_id).is_empty() else -1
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
	hud.stand_status.text = "No operator assigned" if staff.is_empty() else _workplace_status(stand_id,staff,ready) + _visitor_stats(stand_id)
	if not ready:
		hud.stand_status.text += "\nLeave clear squares in front and behind"
	hud.stand_status.add_theme_color_override("font_color",_workplace_color(home.workplace_ready(stand_id)))
	hud.show_workplace_staff(hud.stand_staff,staff,home.MAX_STAFF)
	var worker_index := hud.stand_staff.worker_index
	if hud.stand_staff.menu.visible:
		_show_workplace_residents(hud.stand_picker,hud.stand_remove,stand_id,staff,worker_index,"Operator")
	hud.stand_remove.visible = worker_index >= 0
	hud.stand_remove.disabled = home.save_error
	var guest := stand_guest
	hud.stand_visit.visible = not staff.is_empty()
	hud.stand_change_visitor.visible = hud.stand_visit.visible and residents.size() > 1
	hud.stand_visit.text = ("Buy boba as " if stand.name == Facilities.BOBA_CART else "Visit as ") + guest.resident_name
	hud.stand_visit.disabled = not home.workplace_ready(stand_id) or guest in staff or (home.Routine.VISIT+stand_id) in home.routines[guest].queue

func _refresh_workplace_signs() -> void:
	for entry: Dictionary in workplace_signs.values():
		for mesh in entry.meshes:
			if is_instance_valid(mesh):
				mesh.material_override = entry.meshes[mesh]
		entry.sign.hide()
		entry.sign.queue_free()
	workplace_signs.clear()
	for id: String in editor.structures:
		if editor.structures[id].type == editor.BLANK_ROOM:
			continue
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
				if editor.EntranceSigns.placards.has(editor.pieces[key][0]):
					continue
				var cell := Vector2i(key.y,key.z)
				if cell in cells or (editor.is_wall_layer(key) and cell-(Vector2i.RIGHT if key.w % 2 == 0 else Vector2i.DOWN) in cells):
					pieces.append(editor.nodes[key])
		_add_workplace_sign(id,center/cells.size()+Vector3.UP*1.12,pieces,editor.story_of(anchor))
	for id: String in home.stands:
		var key: Vector4i = home.stands[id].key
		var piece: Node3D = editor.nodes[key]
		_add_workplace_sign(id,piece.position+Vector3.UP*.92,[piece],editor.story_of(Vector2i(key.y,key.z)))
	_update_workplace_signs()

func _add_workplace_sign(id: String, center: Vector3, pieces: Array[Node3D], story: int) -> void:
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
	workplace_signs[id] = {"sign":sign,"center":center,"story":story,"needs_attention":false,"meshes":meshes}

func _position_workplace_markers() -> void:
	var available := view == View.TOWN and (not building or (category == "Pan" and template.is_empty()))
	var viewport := hud.surface.get_global_rect()
	var placed: Array[Rect2] = []
	var story := _view_story()
	for entry: Dictionary in workplace_signs.values():
		var sign: Button = entry.sign
		if not available or not entry.needs_attention or (story >= 0 and entry.story > story) or camera.is_position_behind(entry.center):
			sign.hide()
			continue
		var at: Vector3 = entry.center
		if editor.roofs_visible:
			var roof: Node3D = editor.roof_for_cell.get(editor.cell_at(at-Vector3.UP*1.12))
			if roof != null:
				at.y = roof.position.y+roof.get_meta("peak")+.78
		var screen := camera.unproject_position(at)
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
			sign.global_position = bounds.position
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
			for mesh in entry.meshes:
				if is_instance_valid(mesh):
					mesh.material_override = entry.meshes[mesh]
	if not changed:
		return
	for entry: Dictionary in workplace_signs.values():
		if not entry.needs_attention:
			continue
		for mesh in entry.meshes:
			if not is_instance_valid(mesh):
				continue
			var original: BaseMaterial3D = entry.meshes[mesh]
			if not closed_materials.has(original):
				var muted: BaseMaterial3D = original.duplicate()
				muted.albedo_color = original.albedo_color.darkened(.58)
				closed_materials[original] = muted
			mesh.material_override = closed_materials[original]
	_position_workplace_markers()

func _workplace_status(id: String, staff: Array, ready: bool) -> String:
	if not home.within_service_hours(id):
		return _closed_workplace_status(home.facility_type(id))
	if staff.is_empty():
		return "No staff assigned"
	if home.closed_shops.has(id):
		var opener := home.shop_opener(id)
		if opener != null:
			return "Closed · Waiting for %s to open" % opener.resident_name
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

func _closed_workplace_status(type: String) -> String:
	var opening: float = home.SERVICE_HOURS[type][0] if home.SERVICE_HOURS.has(type) else home.SHOP_OPEN
	return "Closed · Opens at " + home.clock_time_label(opening)

func _visitor_stats(id: String) -> String:
	return "\nVisitors today · %d" % home.visitors_today(id)

func _workplace_color(ready: bool) -> Color:
	return Color("41604b") if ready else Color("8c4039")

func _stand_action(action: String) -> void:
	if action == "Close":
		_close_furniture()
		return
	if not home.stands.has(stand_id):
		return
	match action:
		"Unassign":
			_confirm_worker_removal(stand_id,hud.stand_staff,true)
		"Choose worker":
			_choose_worker(stand_id,hud.stand_staff,true)
		"Staff menu","Staff selection":
			hud.reset_picker(hud.stand_picker)
		"Change visitor":
			_open_visitor_picker(true)
		"Remove":
			var key: Vector4i = home.stands[stand_id].key
			editor.demolish(key)
			if editor.pieces.has(key):
				hud.stand_delete.text = "Could not save · Retry delete"
			else:
				_close_furniture()
			return
		"Visit":
			if not hud.stand_visit.disabled and not _shared_request(stand_guest,"stand",stand_id):
				home.routines[stand_guest].request(home.Routine.VISIT+stand_id)
				if view == View.PLAY and stand_guest == selected:
					_close_furniture()
					return
	_update_stand()

func _visitor_entries(id: String, shopping_or_stand: bool) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var staff := home.workplace_staff(id)
	var check_eligibility := not shopping_or_stand and home.facility_ready(id)
	for resident in residents:
		var detail := ""
		if resident in staff:
			detail = "Working here"
		elif check_eligibility and not home.can_visit(id,resident):
			detail = "Can't visit right now"
		entries.append(hud.picker_entry(resident,detail,"",not detail.is_empty()))
	return entries

func _open_visitor_picker(stand: bool) -> void:
	var id := stand_id if stand else inspected_facility
	var selected_guest := stand_guest if stand else facility_guest
	hud.open_resident_dialog("Choose a visitor",_visitor_entries(id,stand or home.facility_type(id) == Facilities.GROCERY),
		_set_visitor.bind(stand),selected_guest)

func _set_visitor(resident: Resident, stand: bool) -> void:
	if stand:
		stand_guest = resident
		_update_stand()
	else:
		facility_guest = resident
		facility_sport_notice = ""
		_update_facility()

func _choose_worker(id: String, panel: HUD.WorkplaceStaff, stand: bool) -> void:
	var staff := home.workplace_staff(id)
	var entries: Array[Dictionary] = []
	for member: Resident in staff:
		entries.append(hud.picker_entry(member,_workplace_summary(member,id)))
	var current: Resident = staff[panel.worker_index] if panel.worker_index >= 0 and panel.worker_index < staff.size() else null
	var choose := func(member: Resident):
		var index := home.workplace_staff(id).find(member)
		if index < 0:
			return
		panel.worker_index = index
		if stand:
			hud.reset_picker(hud.stand_picker)
			_update_stand()
		else:
			hud.reset_picker(hud.facility_picker)
			_update_facility()
	hud.open_resident_dialog("Choose a worker",entries,choose,current)

func _confirm_worker_removal(id: String, panel: HUD.WorkplaceStaff, stand: bool) -> void:
	var staff := home.workplace_staff(id)
	if panel.worker_index < 0 or panel.worker_index >= staff.size():
		return
	var member: Resident = staff[panel.worker_index]
	hud.confirm_resident_action("Remove worker","%s will no longer work at %s." % [member.resident_name,_workplace_name(id)],func(_target):
		var index := home.workplace_staff(id).find(member)
		if index < 0:
			return
		if stand:
			home.assign_stand(id,null,index)
			_update_stand()
		else:
			home.assign_facility(id,member,false)
			_update_facility())

func _pick_workplace_resident(resident: Resident, stand: bool) -> void:
	var id := stand_id if stand else inspected_facility
	var staff := home.workplace_staff(id)
	if id.is_empty() or home.save_error or resident.is_child or resident in staff or not home.has_reachable_bed(resident):
		return
	var index := hud.stand_staff.worker_index if stand else hud.facility_staff.worker_index
	if index >= staff.size():
		return
	var replaced: Resident = staff[index] if index >= 0 else null
	var old_id := _assigned_workplace(resident)
	var assign := func(_target):
		var current := home.workplace_staff(id)
		if _assigned_workplace(resident) != old_id or (index >= 0 and (index >= current.size() or current[index] != replaced)):
			return
		if stand:
			home.assign_stand(id,resident,index)
			_update_stand()
		else:
			home.assign_facility(id,resident,true,index)
			_update_facility()
	if replaced == null and old_id.is_empty():
		assign.call(null)
	else:
		var message := "%s will work at %s." % [resident.resident_name,_workplace_name(id)]
		if not old_id.is_empty():
			message = "%s will move from %s to %s." % [resident.resident_name,_workplace_name(old_id),_workplace_name(id)]
		if replaced != null:
			message += "\n%s will lose this assignment." % replaced.resident_name
		hud.confirm_resident_action("Confirm staffing change",message,assign)

func _show_workplace_residents(picker: HUD.ResidentPicker, remove: Button, id: String, staff: Array, index: int, role: String) -> void:
	picker.caption.text = "Choose " + role.to_lower() if index < 0 else "Replace " + staff[index].resident_name
	picker.caption.show()
	if index >= 0:
		remove.text = "Remove " + staff[index].resident_name
		remove.tooltip_text = remove.text
	var entries := _assignment_entries(id,staff,role,false)
	hud.show_picker(picker,entries,null,_assignment_empty(entries))

func _assignment_entries(id: String, staff: Array, role: String, pupils: bool) -> Array[Dictionary]:
	var groups := {"Ready to assign":[],"Currently assigned":[],"Enrolled here":[],"Unavailable":[]}
	for resident in residents:
		var old_id := _assigned_workplace(resident)
		var enrolled := pupils and old_id == id
		var issue: String = home.routines[resident].bed_issue()
		if resident.is_child != pupils:
			issue = "Only children can enroll" if pupils else "Children can't work here"
		elif home.save_error:
			issue = "Assignments can't be saved right now."
		elif resident in staff:
			issue = "Already works here"
		elif enrolled:
			issue = ""
		var summary := _workplace_summary(resident,id)
		var section := "Ready to assign"
		var detail := "Unassigned · " + ("Enroll pupil" if pupils else "Assign as " + role.to_lower())
		if not issue.is_empty():
			section = "Unavailable"
			detail = "Needs a bed" if issue == "No bed assigned." else issue
		elif enrolled:
			section = "Enrolled here"
			detail = "Remove pupil"
		elif summary != "Unassigned":
			section = "Currently assigned"
			detail = summary
		groups[section].append(hud.picker_entry(resident,detail,section,not issue.is_empty()))
	var entries: Array[Dictionary] = []
	for group in groups.values():
		entries.append_array(group)
	return entries

func _assignment_empty(entries: Array[Dictionary]) -> String:
	if entries.is_empty():
		return "No capybaras live in town yet."
	if entries[0].section == "Ready to assign":
		return ""
	if entries[0].section == "Unavailable":
		return "No capybaras can be assigned right now. See the reasons below."
	return "No unassigned capybaras are ready."

func _open_pupils(id: String) -> void:
	var entries := _assignment_entries(id,[],"Pupil",true)
	hud.open_resident_dialog("Enroll pupils",entries,_pick_pupil.bind(id),null,_assignment_empty(entries))

func _pick_pupil(resident: Resident, id: String) -> void:
	if not resident.is_child or home.facility_type(id) != Facilities.SCHOOL:
		return
	var old_id := _assigned_workplace(resident)
	var assign := func(_target):
		if _assigned_workplace(resident) == old_id:
			home.assign_facility(id,resident,old_id != id)
		_update_facility()
		if inspected_facility == id:
			_open_pupils(id)
	if old_id.is_empty():
		assign.call(null)
	else:
		var message := "%s will leave this school." % resident.resident_name if old_id == id else (
			"%s will move from %s to %s." % [resident.resident_name,_workplace_name(old_id),_workplace_name(id)])
		hud.confirm_resident_action("Confirm enrollment change",message,assign)

func _assigned_workplace(resident: Resident) -> String:
	var id: String = home.facility_jobs.get(resident.resident_id,"")
	if not home.facility_type(id).is_empty():
		return id
	for stand: String in home.stand_workers:
		if resident.resident_id in home.stand_workers[stand] and home.stands.has(stand):
			return stand
	return ""

func _workplace_name(id: String) -> String:
	if home.stands.has(id):
		var key: Vector4i = home.stands[id].key
		return "%s · %s" % [home.stands[id].name,_tile_label(Vector2i(key.y,key.z))]
	var name_: String = home.facility_type(id)
	return "%s · %s" % [name_,_tile_label(editor.structures[id].cell)] if editor.structures.has(id) else name_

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

func _open_orange_tree(key: Vector4i) -> bool:
	if editor.pieces.get(key,[""])[0] != editor.Landscape.ORANGE_TREE:
		return false
	_close_furniture()
	orange_tree_key = key
	_update_orange_tree()
	hud.orange_tree_panel.move_to_front()
	hud.orange_tree_panel.show()
	var tree: Node3D = editor.nodes[key]
	var direction := camera.global_basis.x * (-1.0 if randf() < .5 else 1.0)
	direction.y = 0.0
	var bird := editor.Bird.new()
	bird.name = "TreeBird"
	bird.index = randi_range(0,1)
	tree.add_child(bird)
	bird.flee_tree((tree.global_basis.inverse()*direction).normalized())
	return true

func _update_orange_tree() -> void:
	if editor.pieces.get(orange_tree_key,[""])[0] != editor.Landscape.ORANGE_TREE:
		hud.orange_tree_panel.hide()
		return
	var total := home.orange_tree_total(orange_tree_key)
	hud.orange_tree_status.text = "%d orange%s harvested" % [total,"" if total == 1 else "s"]

func _open_amenity(key: Vector4i) -> bool:
	if home.amenity_id(key).is_empty():
		return false
	_close_furniture()
	amenity_key = key
	_update_amenity()
	hud.amenity_panel.move_to_front()
	hud.amenity_panel.show()
	return true

func _update_amenity() -> void:
	var id := home.amenity_id(amenity_key)
	if id.is_empty():
		hud.amenity_panel.hide()
		return
	var kind: String = editor.pieces[amenity_key][0]
	var total: int = home.amenity_uses.get(id,0)
	hud.amenity_title.text = kind
	hud.amenity_status.text = ("Drinks taken · %d" if kind == Facilities.DRINKING_FOUNTAIN else "Times used · %d") % total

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
	var delivery := home.grocery_drone.status(id)
	if not delivery.is_empty():
		status += " · " + delivery
	var unavailable := false
	if assigned == null and delivery.is_empty():
		if home.fridge_slot(id).is_empty():
			var room = home.graph.fridge_rooms.get(id)
			var access_issue: String = home.graph.room_access_issue(room) if room != null else ""
			status += " · " + (access_issue if not access_issue.is_empty() else "Fridge is unreachable")
			unavailable = true
		elif home.refill_members(id).is_empty():
			status += " · No household members or workers assigned"
			unavailable = true
		elif not home.closed_fridge_shop(id).is_empty():
			status += " · Refills resume when the shop opens"
			unavailable = true
		elif not home.refill_members(id).any(func(member): return not home.grocery_sources(member).is_empty()):
			status += " · No grocer with stock"
			unavailable = true
	hud.fridge_status.text = status
	hud.show_resident_reference(hud.fridge_assignee_reference,assigned,"%s will refill" % assigned.resident_name if assigned != null else "")
	hud.refill_button.visible = assigned == null and delivery.is_empty()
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

func _update_plush_pile() -> void:
	var pile: Node3D = home.leisure.plush_piles.get(plush_pile_key)
	if not is_instance_valid(pile) or not pile.is_visible_in_tree():
		hud.plush_panel.hide()
		return
	var count: int = pile.get_meta("overflow").size()
	hud.plush_status.text = "1 plushie" if count == 1 else "%d plushies" % count

func _recycle_clicked_plushes() -> void:
	if home.leisure.recycle_plushes(plush_pile_key):
		hud.plush_panel.hide()
	else:
		hud.plush_error.show()

func _close_furniture(keep_edited_facility := false) -> void:
	_hide_loose_item_hint()
	hud.close_resident_dialog()
	_close_light()
	_close_tree_lights()
	hud.orange_tree_panel.hide()
	hud.amenity_panel.hide()
	hud.plush_panel.hide()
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

func _refresh_town_story() -> void:
	town_story = mini(town_story,editor.highest_story)
	hud.show_town_story(town_story,editor.highest_story,view == View.TOWN and not building)

func _pick_town_story(step: int) -> void:
	if view != View.TOWN or building or (not editor.multi_story_building_enabled and editor.highest_story == 0):
		return
	located_site.clear()
	_close_furniture()
	town_story = -1 if step == 0 else clampi(town_story+step,-1,editor.highest_story)
	_refresh_town_story()
	_update_camera()
	_update_cutaways()
	_update_resident_clipping(0.0)
	_position_workplace_markers()

func _view_story() -> int:
	if building:
		return build_story
	if view == View.TOWN or selected == null:
		return town_story
	return editor.story_at(selected.sit_anchor.y if selected.sitting else selected.position.y)

func _update_cutaways() -> void:
	var story := -1 if showcasing or postcard.active else _view_story()
	var show_roofs := postcard.active or not showcasing and not building and view == View.TOWN and story < 0 and zoom >= ROOF_ZOOM
	var play_roofs := view == View.PLAY and not showcasing and not postcard.active
	var indoor_play := play_roofs and selected != null and editor.roof_for_cell.has(editor.cell_at(selected.sit_anchor if selected.sitting else selected.position))
	editor.show_play_roofs(play_roofs)
	editor.show_roofs(show_roofs)
	var visible_story := -1 if play_roofs and not indoor_play else story
	editor.show_story(visible_story)
	for resident: Resident in residents:
		resident.visible = (visible_story < 0 or editor.story_at(resident.sit_anchor.y if resident.sitting else resident.position.y) <= visible_story) \
			and (not show_roofs or not editor.roof_for_cell.has(editor.cell_at(resident.position)))
	var resident_view := not postcard.active and view in [View.FOLLOW,View.DRESS]
	var town_cutaway := not building and view == View.TOWN and story >= 0
	if (not building and not resident_view and not town_cutaway) or (building and (category == "Signs" or _placing_wall_decoration())):
		if not editor.lowered_walls.is_empty():
			editor.set_wall_cutaways({})
		return

	var point := selected.position if resident_view else town_focus
	if town_cutaway or showcasing:
		point.y = maxf(story,0)*editor.STORY_HEIGHT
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
	var sightline := point+Vector3.UP*.16 if resident_view else Vector3(point.x,story*editor.STORY_HEIGHT+.13,point.z)
	editor.covering_walls(sightline,direction,walls)
	if resident_view:
		var shoulder := camera.global_basis.x*.22
		editor.covering_walls(sightline-shoulder,direction,walls)
		editor.covering_walls(sightline+shoulder,direction,walls)
	if building and category in ["Move","Demolish"]:
		for edge: Vector4i in walls.keys():
			var decor: String = editor.pieces.get(edge+Vector4i(0,0,0,2),[""])[0]
			if editor.Signs.designs.has(decor) or editor.EntranceSigns.placards.has(decor) or decor in editor.SOLID_WALL_DECOR + editor.Cottage.LIGHTS:
				walls.erase(edge)
	editor.set_wall_cutaways(walls)

func _active_slime() -> SlimeSession:
	if view != View.PLAY or selected == null or not home.routines.has(selected): return null
	if is_instance_valid(home_slime) and selected == home_slime.resident: return home_slime
	var session: SlimeSession = home.routines[selected].slime_session
	return session if is_instance_valid(session) and session.manual else null

func _sync_slime_view() -> void:
	if is_instance_valid(home_slime) and (not is_instance_valid(open_bucket) or open_bucket.is_queued_for_deletion()):
		home_slime.cleanup()
		home_slime = null
	var session := _active_slime()
	if session != null:
		if slime_actor == null:
			_clear_pointers()
			slime_actor = selected
			slime_actor.visual.hide()
			hud.hide()
		session.audio_level = ambience_volume/100.0
		slime_controls.update(session)
	elif slime_actor != null:
		slime_actor.visual.show()
		slime_actor = null
		hud.show()
		camera.fov = 61.0
		slime_controls.update(null)
		if is_instance_valid(open_bucket): open_bucket.show()
		open_bucket = null

func _leave_slime() -> void:
	if is_instance_valid(home_slime):
		home_slime.cleanup()
		home_slime = null
		if is_instance_valid(open_bucket): open_bucket.show()
	elif selected != null and home.routines.has(selected) and home.routines[selected].manual_slime:
		home.routines[selected].finish(false)
	_sync_slime_view()

func _open_home_slime(key: Vector4i) -> void:
	var recipe: Dictionary = home.leisure.slimes.surfaces.get(key,{})
	if recipe.is_empty(): return
	open_bucket = home.leisure.slimes.displays.get(recipe.id)
	if not is_instance_valid(open_bucket): return
	var shelf: Node3D = editor.nodes[key]
	var top := shelf.global_position+Vector3.UP*editor.surface_height(editor.pieces[key][0])
	var toward := top-selected.position
	selected.visual.rotation.y = atan2(toward.x,toward.z)
	home_slime = SlimeSession.new()
	editor.nodes[key].add_child(home_slime)
	home_slime.global_rotation.y = selected.visual.global_rotation.y+PI
	home_slime.global_position = top-home_slime.global_basis*SlimeSession.Model.BOWL+Vector3.UP*.045
	open_bucket.hide()
	home_slime.audio_level = ambience_volume/100.0
	home_slime.setup(selected,true,recipe)
	_sync_slime_view()

func _frame_concessions(meal) -> void:
	var prop: Node3D = meal.cinema_serving_prop
	var fixture: Node3D = editor.nodes.get(meal.cinema_snack_stop.get("key"))
	var surface := fixture.to_global(Vector3(0,.85,.04)) if fixture != null else prop.global_position
	var focus := surface.lerp(prop.global_position,.38)
	var toward_guest := -selected.visual.global_basis.z.normalized()
	var across := selected.visual.global_basis.x.normalized()
	var best := -INF
	var eye := surface+Vector3.UP*.60
	for side: float in [-1.0,1.0]:
		var offset := toward_guest*.40+across*.68*side
		var space := editor.play_camera_wall_limit(surface,surface+offset,selected.position.y)
		var candidate := surface+offset.normalized()*maxf(.07,space-.08)+Vector3.UP*.61
		var score := space
		for person: Node3D in residents:
			if person == selected: continue
			var head: Vector3 = person.visual.to_global(Vector3(0,.95,.12))
			if Geometry3D.get_closest_point_to_segment(head,surface,candidate).distance_to(head) < .45: score -= .90
		if score > best:
			best = score
			eye = candidate
	camera.fov = 82.0
	camera.look_at_from_position(eye,focus)
	camera.h_offset = .13

func _frame_diner(meal) -> void:
	var seat: Node3D = editor.nodes.get(meal.slot.get("chair",meal.slot.key))
	var table := editor.center(meal.slot.face)
	var toward := Vector3(table.x-seat.global_position.x,0,table.z-seat.global_position.z).normalized()
	var across := Vector3.UP.cross(toward)
	var focus := seat.global_position+toward*.43+Vector3.UP*.97
	var companion: Node3D = meal.outing_partner
	if is_instance_valid(companion) and companion.sitting:
		focus = focus.lerp(companion.visual.to_global(Vector3(0,.82,.39)),.30)
	var robot: Node3D = meal.food.get_meta("delivery_robot").get_ref() if meal.food.has_meta("delivery_robot") else null
	if framed_activity != meal.food:
		framed_activity = meal.food
		var best := -INF
		var cell := editor.cell_at(selected.sit_anchor)
		var ceiling := float(editor.play_ceiling_heights.get(cell,INF))-editor.CEILING_BEAM_DEPTH-.10
		var center := focus-toward*.28 if is_instance_valid(robot) else focus
		for side: float in [1.0,-1.0]:
			for depth: float in [.38,.90,-.80,-1.28]:
				var offset := across*side*1.32+toward*depth
				var clearance := minf(offset.length(),editor.play_camera_wall_limit(center,center+offset,selected.position.y))
				var candidate := center+offset.normalized()*maxf(.10,clearance-.09)+Vector3.UP*.72
				candidate.y = minf(candidate.y,ceiling)
				var score := minf(1.65,clearance)*2.0-absf(depth-.45)*.18
				if is_instance_valid(robot): score -= side*.85+absf(depth)*.20
				for other: Node3D in residents:
					var head: Vector3 = other.visual.to_global(Vector3(0,.90,.12))
					if Geometry3D.get_closest_point_to_segment(head,center.lerp(candidate,.30),candidate).distance_to(head) < .42: score -= 1.05
				if score > best:
					best = score
					dining_camera_eye = candidate
	if is_instance_valid(robot):
		var transfer := 1.0-smoothstep(.34,1.14,float(meal.food.get_meta("received_at",meal.timer))-meal.timer)
		var tray := robot.get_node("Order") as Node3D
		var handover: Vector3 = meal.food.global_position if meal.food.visible else tray.global_position
		focus = focus.lerp(handover,.54*transfer)
	camera.fov = 76.0
	camera.look_at_from_position(dining_camera_eye,focus)
	camera.h_offset = .16

func _frame_grocery_trip(meal) -> void:
	var eye := selected.visual.to_global(Vector3(-.38,1.43,.44))
	var focus: Vector3 = meal.trolley.to_global(Vector3(0,.27,.06))
	if meal.shopping_step in [0,3] and meal.timer > 0.0 and meal.slot.has("key"):
		var bay: Node3D = editor.nodes.get(meal.slot.key)
		if bay != null:
			focus = meal.trolley.to_global(Vector3(0,.35,-.12)).lerp(bay.to_global(Vector3(0,.26,0)),.22)
			eye = focus+selected.visual.global_basis*Vector3(-.74,.67,-.17)
	elif is_instance_valid(meal.grocery_pickup):
		var side := signf(selected.visual.to_local(focus).x)
		focus = focus.lerp(meal.grocery_pickup.global_position,.72)
		eye = focus+selected.visual.global_basis*Vector3(side*.45,.72,-.15)
	elif is_instance_valid(meal.bakery_loaf):
		focus = meal.bakery_loaf.global_position
	elif meal.shopping_step == 2 and meal.timer > 0.0 and meal.slot.has("key"):
		var till: Node3D = editor.nodes.get(meal.slot.key)
		if till != null:
			var bag := meal.trolley.get_node_or_null("CheckoutBag") as Node3D
			var scanner := till.to_global(Vector3(-.18,.75,.06))
			focus = scanner.lerp(bag.global_position,.78*smoothstep(.56,.92,1.0-meal.timer)) if bag != null else scanner
			var basket: Vector3 = meal.trolley.to_global(Vector3(0,.33,.07))
			var center := scanner.lerp(basket,.40)
			if meal.trolley.has_meta("checkout_camera"):
				eye = meal.trolley.get_meta("checkout_camera")
			else:
				var best := -INF
				for angle: float in [-.78,.78,-1.46,1.46,0.0,PI]:
					var offset := selected.visual.global_basis*Vector3(sin(angle)*.40,.95,-cos(angle)*.40)
					var candidate := center+offset
					var score := minf(editor.play_camera_wall_limit(center,candidate,selected.position.y),.42)
					for person: Node3D in residents:
						if person.global_position.distance_squared_to(center) > 4.0: continue
						var torso: Vector3 = person.visual.to_global(Vector3(0,.74,.06))
						var head: Vector3 = person.visual.to_global(Vector3(0,1.12,.24))
						for subject: Vector3 in [scanner,basket]:
							if Geometry3D.get_closest_point_to_segment(torso,subject,candidate).distance_to(torso)<.36: score -= 1.5
							if person != selected and Geometry3D.get_closest_point_to_segment(head,subject,candidate).distance_to(head)<.49: score -= 2.0
					if score > best:
						best = score
						eye = candidate
				meal.trolley.set_meta("checkout_camera",eye)
	elif meal.timer <= 0.0:
		focus += selected.visual.global_basis.z.normalized()*.63+Vector3.UP*.18
	camera.fov = 84.0
	camera.look_at_from_position(eye,focus)

func _frame_oranges(meal, picking: bool) -> void:
	var pile: Node3D = meal.food if picking else meal.picked_orange_pile
	var top := selected.orange_pile_mount.global_position
	var fixture: Node3D = editor.nodes.get(meal.slot.get("key"))
	var ends := selected.visual.to_global(Vector3(0,1.04,.48))
	if not picking and fixture != null:
		ends = fixture.to_global(Vector3(.10,.76,.16))
	var focus := top.lerp(ends,.48)
	if not pile.has_meta("orange_angle") or pile.get_meta("orange_fixture",-1) != fixture.get_instance_id():
		var best := -INF
		for angle: float in [.98,-.98,1.36,-1.36,.64,-.64,1.76,-1.76]:
			var offset := selected.visual.global_basis*Vector3(sin(angle)*1.07,.39,cos(angle)*1.07)
			var eye := focus+offset
			var score := minf(editor.play_camera_wall_limit(focus,eye,selected.position.y),1.10)-absf(angle-.98)*.025
			for subject: Vector3 in [top,ends]:
				for id: int in RenderingServer.instances_cull_ray(subject,eye,get_world_3d().scenario):
					var mesh := instance_from_id(id) as MeshInstance3D
					if mesh != null and mesh.is_visible_in_tree() and not selected.is_ancestor_of(mesh):
						score -= .32
				score -= _foliage_on_camera_path(subject,eye)
			if score > best:
				best = score
				pile.set_meta("orange_angle",angle)
		pile.set_meta("orange_fixture",fixture.get_instance_id())
	var angle: float = pile.get_meta("orange_angle")
	var eye := focus+selected.visual.global_basis*Vector3(sin(angle)*1.07,.39,cos(angle)*1.07)
	camera.fov = 80.0
	camera.look_at_from_position(eye,focus)
	camera.h_offset = .16

func _foliage_on_camera_path(focus: Vector3, eye: Vector3) -> float:
	var blocked := 0.0
	var tile := editor.cell_at(Vector3(focus.x,0,focus.z))
	for x in range(-3,4):
		for z in range(-3,4):
			var cell := tile+Vector2i(x,z)
			if neighborhood.forest_bounds.has(cell):
				var bounds: AABB = neighborhood.forest_bounds[cell]
				for fraction: float in [.25,.50,.75,1.0]:
					if bounds.has_point(focus.lerp(eye,fraction)): blocked += 2.0
	return blocked

func _activity_camera_angle(focus: Vector3, facing: float, radius: float, height: float, preferred: float, subject: Node3D = null) -> float:
	var best := -INF
	var chosen := preferred
	for offset: float in [0.0,.50,-.50,1.0,-1.0,1.6,-1.6,2.3,-2.3,PI]:
		var angle := facing+preferred+offset
		var eye := focus+Vector3(sin(angle)*radius,height,cos(angle)*radius)
		var clearance := editor.play_camera_wall_limit(focus,eye,selected.position.y)
		var score := minf(clearance,radius)*2.0-absf(offset)*.12
		for id: int in RenderingServer.instances_cull_ray(focus,eye,get_world_3d().scenario):
			var mesh := instance_from_id(id) as MeshInstance3D
			if mesh != null and mesh.is_visible_in_tree() and (subject == null or not subject.is_ancestor_of(mesh)):
				score -= .65
		if score > best:
			best = score
			chosen = angle
	return chosen

func _frame_handheld_meal(meal) -> void:
	var focus := selected.visual.to_global(Vector3(0,.81,.32))
	var food: Node3D = meal.food
	var axis := Vector3.ZERO
	var paired: bool = meal.visit_id == Facilities.PASTRIES and is_instance_valid(meal.outing_partner)
	if paired:
		var companion: Vector3 = meal.outing_partner.visual.to_global(Vector3(0,.81,.32))
		focus = focus.lerp(companion,.43)
		axis = selected.position.direction_to(meal.outing_partner.position)
	var radius := 1.63 if paired else 1.16
	var height := .46 if paired else .23
	if not food.has_meta("meal_angle"):
		var best := -INF
		for angle: float in [-.40,.40,-.86,.86,-1.30,1.30,-1.75,1.75]:
			var offset := Vector3(sin(angle)*radius,height,cos(angle)*radius)
			var eye := focus+selected.visual.global_basis*offset
			var blocked := 0
			for object_id: int in RenderingServer.instances_cull_ray(focus,eye,get_world_3d().scenario):
				var mesh := instance_from_id(object_id) as MeshInstance3D
				if mesh != null and mesh.is_visible_in_tree() and not selected.is_ancestor_of(mesh):
					blocked += 1
			var score := -float(blocked)-absf(angle+.40)*.05-absf(axis.dot(focus.direction_to(eye)))*2.0
			score -= _foliage_on_camera_path(focus,eye)
			if score > best:
				best = score
				food.set_meta("meal_angle",angle)
	var angle: float = food.get_meta("meal_angle")
	var eye := focus+selected.visual.global_basis*Vector3(sin(angle)*radius,height,cos(angle)*radius)
	camera.fov = 76.0
	camera.look_at_from_position(eye,focus)
	camera.h_offset = .15

func _step_fitting_arrival(resident: Resident, delta: float) -> void:
	var arrival: Dictionary = fitting_arrivals[resident]
	var booth: Node3D = arrival.fixture if is_instance_valid(arrival.fixture) else null
	arrival.time += delta
	if booth == null or booth.is_queued_for_deletion() or arrival.time >= 1.1:
		if booth != null:
			booth.remove_meta("move_in_arrival")
		home.Routine.ClothesVisit.leave_booth(resident,booth)
		fitting_arrivals.erase(resident)
		return
	var elapsed: float = arrival.time
	var door: Node3D = booth.get_node("FittingDoor")
	door.rotation.y = -1.65*smoothstep(.10,.30,elapsed)*(1.0-smoothstep(.79,1.10,elapsed))
	var toward := resident.position-booth.global_position
	resident.visual.rotation.y = atan2(toward.x,toward.z)
	resident.visual.position = -toward*(1.0-smoothstep(.34,.91,elapsed))
	resident.visual.visible = elapsed >= .29
	resident.animate_walk(elapsed >= .34 and elapsed < .91,delta)

func _update_camera(delta := 0.0) -> void:
	camera.h_offset = 0.0
	if not postcard.active:
		camera.set_cull_mask_value(Postcard.MARKER_LAYER,true)
	var session := _active_slime()
	var toy_view: bool = not _manual_toy_kind().is_empty() and home.routines[selected].toy_contact
	var meal = home.routines.get(selected)
	var tasting: bool = meal != null and meal.kitchen != null and not meal.queue.is_empty() and meal.queue[0] == meal.COOK and meal.timer <= meal.SNACK_SECONDS
	var preparing: bool = view == View.PLAY and meal != null and (meal.fridge_reach > 0.0 or (meal.kitchen != null and not tasting))
	var carrying_meal: bool = view == View.PLAY and meal != null and not meal.using_fridge.is_empty() and not selected.sitting and not preparing and not meal.waypoints.is_empty()
	var placing_slime := view == View.PLAY and is_instance_valid(selected) and is_instance_valid(framed_handle) and framed_handle.name == &"Bucket" and selected.reach_gesture != null and selected.reach_gesture.is_running()
	var ticket_exchange: bool = meal != null and meal.collecting_ticket and is_instance_valid(meal.food) and meal.food.name == &"CinemaTicket"
	var concessions: bool = meal != null and is_instance_valid(meal.cinema_serving_prop)
	var empties: bool = meal != null and is_instance_valid(meal.cinema_refreshments) and meal.timer > 0.0 and not meal.queue.is_empty() and meal.queue[0].begins_with(meal.LEAVE_CINEMA)
	var grocery_trip: bool = meal != null and meal.checkout_plot >= 0 and meal.has_trolley()
	var shared_table: bool = meal != null and is_instance_valid(meal.outing_partner) and selected.sitting and is_instance_valid(meal.food) and home.facility_type(meal.visit_id) in [Facilities.CAFE,Facilities.RESTAURANT]
	var bread_service := {}
	if meal != null and home.facility_type(meal.visit_id) == Facilities.BAKERY:
		for order: Dictionary in home.bakery.work.values():
			if order.get("guest") == meal:
				bread_service = order
				break
	var carrying_bread: bool = is_instance_valid(selected) and home.bakery.carried.has(selected)
	var studying: bool = meal != null and is_instance_valid(meal.food) and meal.food.name == &"SchoolBook"
	var taking_bread: bool = not bread_service.is_empty() and meal.message == "Receiving a fresh baguette"
	var grilling: bool = meal != null and is_instance_valid(meal.picnic_cooking)
	var picnic_carry: bool = meal != null and meal.picnic_cooked and is_instance_valid(meal.food) and not selected.sitting
	var doing_laundry: bool = meal != null and not meal.queue.is_empty() and meal.queue[0] in [meal.LAUNDRY,meal.PUT_AWAY] and (meal.timer > 0.0 or is_instance_valid(meal.food))
	var watching_movie: bool = meal != null and selected.sitting and is_instance_valid(selected.cinema_chair) and meal.timer < 6.1 and meal.timer > .56
	var stocking_fridge: bool = meal != null and meal.timer > 0.0 and not meal.queue.is_empty() and meal.queue[0] == meal.DROP_ORANGES and meal.slot.has("key") and editor.nodes.has(meal.slot.key) and editor.nodes[meal.slot.key].has_node("FridgeDoor")
	var hidden_root: Node3D
	if view == View.PLAY and not postcard.active and session == null:
		var close_sticker: bool = meal != null and is_instance_valid(meal.sticker_doctor) and meal.sticker_step == meal.StickerStep.APPLY
		var checkout: bool = meal != null and meal.fitting != null and meal.fitting.stage == meal.fitting.Stage.PACKING
		if doing_laundry or taking_bread or close_sticker or checkout or (meal != null and meal.pottery != null):
			hidden_root = selected.body
		elif stocking_fridge:
			hidden_root = selected.head_joint
	if hidden_root != first_person_mesh_root:
		for id: int in first_person_mesh_layers:
			var mesh := instance_from_id(id) as MeshInstance3D
			if mesh != null: mesh.layers = first_person_mesh_layers[id]
		first_person_mesh_layers.clear()
		first_person_mesh_root = hidden_root
		if hidden_root != null:
			for mesh: MeshInstance3D in hidden_root.find_children("*","MeshInstance3D",true,false):
				if selected.orange_pile_mount.is_ancestor_of(mesh) or selected.arms[0].is_ancestor_of(mesh) or selected.arms[1].is_ancestor_of(mesh):
					continue
				first_person_mesh_layers[mesh.get_instance_id()] = mesh.layers
				mesh.layers = 0
	var riding_lift: bool = is_instance_valid(lift_platform) and is_instance_valid(selected) and selected.seat_motion.is_ancestor_of(lift_platform)
	var watching_tutorial: bool = is_instance_valid(framed_handle) and framed_handle.name == &"TutorialButton" and selected.reach_gesture != null and selected.reach_gesture.is_running()
	var first_person: bool = not postcard.active and session == null and view == View.PLAY and (toy_view or riding_lift or grilling or studying or carrying_bread or picnic_carry or doing_laundry or watching_tutorial or preparing or carrying_meal or ticket_exchange or is_instance_valid(meal.stand_bag) or (is_instance_valid(meal.stand_departure_bag) and meal.queue.is_empty()) or concessions or empties or grocery_trip or shared_table or watching_movie)
	if is_instance_valid(first_person_resident) and (not first_person or first_person_resident != selected):
		first_person_resident.head_joint.show()
		first_person_resident = null
	if first_person and first_person_resident != selected:
		first_person_resident = selected
		selected.head_joint.hide()
		if toy_view: yaw = selected.visual.rotation.y+PI
	if session != null:
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = 52.0
		var eye := session.to_global(Vector3(0,1.43,.66))
		camera.look_at_from_position(eye,session.to_global(Vector3(0,.74,.035)))
		return
	if postcard.active:
		return
	if view == View.FOLLOW and fitting_arrivals.has(selected):
		var booth = fitting_arrivals[selected].fixture
		if is_instance_valid(booth):
			var target := selected.position.lerp(booth.global_position,.55)+Vector3.UP*.66
			var offset: Vector3 = booth.global_basis*Vector3(-.55,2.05,4.0)
			camera.projection = Camera3D.PROJECTION_ORTHOGONAL
			camera.size = 3.7
			camera.look_at_from_position(target+offset,target)
			return
	if view != View.PLAY:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = zoom if view == View.TOWN else follow_zoom
		var target := town_focus if view == View.TOWN else selected.position + Vector3.UP * 0.45
		if view == View.TOWN and not building and town_story >= 0:
			target.y = town_story*editor.STORY_HEIGHT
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
	camera.fov = 61.0
	if arcade_games.visible and arcade_actor == selected and is_instance_valid(arcade_control):
		var fixture := arcade_control.get_parent_node_3d()
		var x := 0.0 if arcade_control.name == &"Mandarin" else arcade_control.position.x
		var base := fixture.to_global(Vector3(x,.61,.38))
		var eye := base+fixture.global_basis*Vector3(-.61,.62,.51)
		var focus := base.lerp(selected.visual.to_global(Vector3(0,.90,.18)),.30)
		camera.fov = 80.0
		camera.look_at_from_position(eye,focus)
		return
	if is_instance_valid(meal.sleep_bed) and meal.sleep_bed.is_inside_tree() and (is_equal_approx(selected.visual.rotation.x,-PI/2) or (meal.sleep_step != null and meal.sleep_step.is_running())):
		var bed: Node3D = meal.sleep_bed
		var rise := maxf(0.0,meal.bed_pillow.y-bed.global_position.y-.65)
		var mattress := bed.to_global(Vector3(0,.66+rise,.46))
		var head := selected.head_joint.global_position
		var focus := mattress.lerp(head,.43)
		var best := -INF
		var eye := focus
		var angles := [meal.bed_camera_angle] if is_finite(meal.bed_camera_angle) else [1.39,-1.39,1.94,-1.94,2.32,-2.32,2.78,-2.78,.93,-.93,.54,-.54]
		for angle: float in angles:
			var side := bed.global_basis*Vector3(sin(angle),0,cos(angle))
			var lift := .16 if bed.has_node("BunkLadder") and rise < .5 else .59
			var desired := focus+side*1.90+Vector3.UP*lift
			var clearance := editor.play_camera_wall_limit(focus,desired,selected.position.y)
			var distance := clampf(clearance-.08,.22,1.90)
			var candidate := focus+side*distance+Vector3.UP*lift
			var score := distance-absf(absf(angle)-1.39)*.16
			for other: Resident in residents:
				var a := other.visual.global_position+Vector3.UP*.71
				if other != selected and Geometry3D.get_closest_point_to_segment(a,focus,candidate).distance_to(a) < .48:
					score -= 1.6
			score -= maxf(0.0,.91-candidate.distance_to(head))*2.0
			if angles.size() > 1:
				for id: int in RenderingServer.instances_cull_ray(head,candidate,get_world_3d().scenario):
					var mesh := instance_from_id(id) as MeshInstance3D
					if mesh != null and mesh.is_visible_in_tree() and not selected.is_ancestor_of(mesh):
						score -= .70
			if score > best:
				best = score
				meal.bed_camera_angle = angle
				eye = candidate
		camera.set_cull_mask_value(Postcard.MARKER_LAYER,false)
		camera.fov = 84.0
		camera.look_at_from_position(eye,focus)
		camera.h_offset = .15
		return
	var manual_chair := is_instance_valid(meal.manual_seat)
	var school_chair: bool = home.facility_type(meal.visit_id) == Facilities.SCHOOL and meal.slot.has("key")
	var chair_exit := seat_camera_resident == selected and selected.perch_transition != null and selected.perch_transition.is_running()
	if manual_chair or school_chair or chair_exit:
		if seat_camera_resident != selected or not is_finite(seat_camera_angle):
			seat_camera_resident = selected
			seat_camera_facing = selected.visual.rotation.y
			if school_chair:
				var toward: Vector3 = editor.center(meal.slot.face)-editor.center(meal.slot.at)
				seat_camera_facing = atan2(toward.x,toward.z)
			var seat_focus := selected.visual.global_position+Vector3.UP*.61
			seat_camera_angle = _activity_camera_angle(seat_focus,seat_camera_facing,1.80,.44,.99,selected)
		if not studying:
			var focus := selected.visual.global_position+Vector3.UP*.65
			var offset := Vector3(sin(seat_camera_angle)*1.80,.44,cos(seat_camera_angle)*1.80)
			var clearance := editor.play_camera_wall_limit(focus,focus+offset,selected.position.y)
			var eye := focus+offset*clampf((clearance-.04)/1.80,.28,1.0)
			camera.fov = 76.0
			camera.look_at_from_position(eye,focus)
			camera.h_offset = .14
			return
	else:
		seat_camera_resident = null
		seat_camera_angle = INF
	if studying:
		var eye := selected.visual.to_global(Vector3(-.075,1.25,.17))
		var page: Node3D = meal.food
		var board: Node3D = editor.nodes[home.duty_slot(meal.visit_id).key].get_node("Blackboard")
		var elapsed: float = home.game_time-home.school_lessons.get(meal.visit_id,home.game_time)
		var phase := fposmod(elapsed,3.0)
		var writing := smoothstep(.78,1.38,phase)*(1.0-smoothstep(2.73,3.0,phase))
		eye = eye.lerp(page.to_global(Vector3(.25,.39,-.21)),writing)
		var look := eye.direction_to(board.global_position+Vector3.UP*.23).slerp(eye.direction_to(page.global_position),writing)
		camera.fov = 73
		camera.look_at_from_position(eye,eye+look)
		return
	if not bread_service.is_empty() and is_instance_valid(bread_service.get("prop")):
		var loaf: Node3D = bread_service.prop
		var focus := loaf.global_position
		var eye: Vector3
		var phase := "receive_angle" if taking_bread else "pickup_angle"
		var shelf: Node3D = home.bakery.display(bread_service.id)
		if not loaf.has_meta(phase):
			loaf.set_meta(phase,_activity_camera_angle(focus,shelf.global_rotation.y,1.03,.47,1.33,loaf))
		var angle: float = loaf.get_meta(phase)
		var offset := Vector3(sin(angle)*1.03,.47,cos(angle)*1.03)
		if taking_bread:
			offset = selected.visual.to_global(Vector3(.07,1.43,.09))-focus
		var clearance := editor.play_camera_wall_limit(focus,focus+offset,selected.position.y)
		eye = focus+offset if taking_bread else focus+offset*clampf((clearance-.03)/1.03,.30,1.0)
		camera.fov = 80
		camera.look_at_from_position(eye,focus)
		camera.h_offset = .13
		return
	if carrying_bread:
		var loaf: Node3D = home.bakery.carried[selected]
		var delivery: Dictionary = home.bakery.deliveries.get(meal,{})
		var focus := selected.visual.to_global(Vector3(0,.62,1.12))
		if delivery.get("elapsed",0.0) > 0.0: focus = loaf.global_position
		camera.fov = 79
		camera.look_at_from_position(selected.visual.to_global(Vector3(.12,1.35,.14)),focus)
		return
	if not meal.sport_id.is_empty() and home.sports.sessions.has(meal.sport_id):
		var match_game = home.sports.sessions[meal.sport_id].game
		if match_game != null:
			var focus := selected.visual.global_position+Vector3.UP*.68
			var span := 0.0
			if is_instance_valid(match_game.ball) and match_game.ball.visible:
				span = focus.distance_to(match_game.ball.global_position)
				focus = focus.lerp(match_game.ball.global_position,.37)
			if match_game.type == Facilities.SWIMMING: focus.y = selected.global_position.y+.35
			var direction := Vector3(.73,.53,.72).normalized()
			match match_game.type:
				Facilities.BASEBALL: direction = Vector3(-.84,.64,-.61).normalized()
				Facilities.TENNIS: direction = Vector3(.72,.57,-.92).normalized()
				Facilities.SWIMMING: direction = Vector3(-1,.56,.23).normalized()
				Facilities.SKATING: direction = (selected.visual.global_basis.orthonormalized()*Vector3(.82,.50,.78)).normalized()
			var distance := clampf(2.45+span*.55,2.45,5.6)
			camera.fov = 76
			camera.look_at_from_position(focus+direction*distance,focus)
			camera.h_offset = .19
			return
	if meal.message == "Leaving with a shopping bag" and is_instance_valid(meal.clothes_bag):
		var focus := selected.visual.to_global(Vector3(0,.70,0))
		var eye := focus+selected.visual.global_basis.orthonormalized()*Vector3(1.16,.41,.84)
		var reach := editor.play_camera_wall_limit(focus,eye,selected.position.y)
		camera.fov = 78
		camera.look_at_from_position(focus.lerp(eye,clampf(reach/1.43,.55,1.0)),focus)
		camera.h_offset = .14
		return
	if meal.fitting != null:
		var fitting = meal.fitting
		var spot: Dictionary = fitting.layout.booth if fitting.stage < fitting.Stage.TO_MIRROR else (fitting.layout.mirror if fitting.stage <= fitting.Stage.REVIEW else fitting.layout.register)
		var fixture: Node3D = editor.nodes[spot.key]
		var focus := selected.visual.global_position+Vector3.UP*.72
		var eye := selected.visual.to_global(Vector3(-.85,1.36,1.12))
		if fitting.stage == fitting.Stage.CHANGING:
			focus = fixture.to_global(Vector3(0,.92,.30))
			eye = fixture.to_global(Vector3(-.54,1.35,1.62))
		elif fitting.stage == fitting.Stage.REVIEW:
			focus = selected.visual.to_global(Vector3(0,.86,.0))
			eye = focus+selected.visual.global_basis.orthonormalized()*Vector3(.68,.17,.94)
		elif fitting.stage == fitting.Stage.PACKING and is_instance_valid(fitting.packing_bag):
			focus = fitting.folded_outfit.global_position.lerp(fitting.packing_bag.global_position,.66) if fitting.folded_outfit.visible else fitting.packing_bag.to_global(Vector3(0,.12,0))
			var toward := focus.direction_to(selected.global_position)
			toward.y = 0
			eye = focus+Vector3.UP*.62+toward.normalized()*.16+toward.cross(Vector3.UP)*.16
		else:
			var direction := selected.visual.global_position.direction_to(fixture.global_position)
			focus = focus.lerp(fixture.global_position+Vector3.UP*.66,.24)
			eye = focus-direction*.74+direction.cross(Vector3.UP)*.73+Vector3.UP*.58
		var clearance := editor.play_camera_wall_limit(focus,eye,selected.position.y)
		var planar := Vector2(eye.x-focus.x,eye.z-focus.z).length()
		eye = focus.lerp(eye,clampf((clearance-.035)/maxf(planar,.1),.45,1.0))
		camera.fov = 78
		camera.look_at_from_position(eye,focus)
		camera.h_offset = .14
		return
	if not meal.gym_activity.is_empty() or (meal.message == "Leaving the workout mat" and not meal.waypoints.is_empty()):
		var focus := selected.visual.global_position+Vector3.UP*.71
		if gym_camera_resident != selected:
			gym_camera_resident = selected
			gym_camera_angle = _activity_camera_angle(focus,meal.gym_facing,1.62,.66,-.86,selected)
		var offset := Vector3(sin(gym_camera_angle)*1.62,.66,cos(gym_camera_angle)*1.62)
		var clearance := editor.play_camera_wall_limit(focus,focus+offset,selected.position.y)
		var eye := focus+offset*clampf((clearance-.04)/1.62,.42,1.0)
		camera.fov = 76
		camera.look_at_from_position(eye,focus)
		camera.h_offset = .14
		return
	gym_camera_resident = null
	if is_instance_valid(meal.skin_care) or is_instance_valid(meal.skincare_visit):
		var face := selected.head_space.to_global(selected.head_point(0.0,1.27))
		var worker: Resident = meal.skin_care.artist if meal.skin_care != null else meal.skincare_visit.attendant
		var side := signf(selected.visual.to_local(worker.visual.global_position).x)
		var offset := Vector3(-side*.28,.40,.77)
		if meal.skin_care != null and meal.skin_care.brush.visible:
			face = face.lerp(meal.skin_care.brush.global_position,.70)
			offset = Vector3(-side*.23,.18,.63)
		elif meal.skincare_visit != null and is_instance_valid(meal.skincare_visit.tool) and meal.skincare_visit.tool.visible:
			face = face.lerp(meal.skincare_visit.tool.global_position,.38)
			offset = Vector3(-side*.20,.25,.75)
		var eye := face+selected.visual.global_basis.orthonormalized()*offset
		camera.fov = 72
		camera.look_at_from_position(eye,face)
		camera.h_offset = .14
		return
	if is_instance_valid(meal.exam):
		var exam = meal.exam
		var table: Node3D = editor.nodes[meal.slot.key]
		var feature: Node3D = exam.syringe if exam.syringe.visible else (exam.hammer if exam.hammer.visible else exam.tongue)
		var focus := feature.global_position.lerp(selected.head_joint.global_position,.24)
		var offset := table.global_basis*Vector3(-exam.side*.19,.78,.18)
		camera.fov = 75
		camera.look_at_from_position(focus+offset,focus)
		camera.h_offset = .13
		return
	if is_instance_valid(meal.sticker_doctor) and is_instance_valid(meal.sticker_prop):
		var sticker: Node3D = meal.sticker_prop
		var focus := sticker.global_position
		var doctor: Node3D = meal.sticker_doctor
		var toward := doctor.global_position.direction_to(selected.global_position)
		var offset := toward.cross(Vector3.UP)*.34+Vector3.UP*.77+toward*.04
		if meal.sticker_step == meal.StickerStep.APPLY:
			var wrist: Node3D = selected.clinic_sticker_wrist
			offset = wrist.global_basis.orthonormalized()*Vector3(-.055,.075,.255)
		elif meal.sticker_step == meal.StickerStep.DISPENSE:
			offset = meal.sticker_dispenser.global_basis*Vector3(.40,.46,.64)
		camera.fov = 75
		camera.look_at_from_position(focus+offset,focus)
		camera.h_offset = .025 if meal.sticker_step == meal.StickerStep.APPLY else .11
		return
	if meal.pottery != null and is_instance_valid(meal.pottery.prop):
		var visit = meal.pottery
		var eye := selected.visual.to_global(Vector3(.10,1.31,.16))
		var focus: Vector3 = visit.prop.global_position+Vector3.UP*.055
		if not meal.waypoints.is_empty():
			focus = selected.visual.to_global(Vector3(0,.64,1.0))
		elif visit.step == visit.Step.SHAPE:
			eye = focus+selected.visual.global_basis.orthonormalized()*Vector3(.20,.54,.23)
		elif visit.step == visit.Step.FIRE:
			var kiln: Node3D = editor.nodes[meal.slot.key]
			var shelf: Node3D = kiln.get_node("KilnShelf")
			eye = shelf.global_position+kiln.global_basis*Vector3(.40,.37,.77)
			focus = shelf.global_position+Vector3.UP*.17
			if visit.elapsed > 4.45: focus = focus.lerp(visit.prop.global_position,.65)
		camera.fov = 81
		camera.look_at_from_position(eye,focus)
		return
	if meal.springs != null:
		var swim = meal.springs
		var stage: int = swim.stage
		if stage in [swim.Stage.ENTER,swim.Stage.SWIM,swim.Stage.EXIT,swim.Stage.DRY]:
			var focus := selected.visual.global_position+Vector3.UP*(.80*selected.visual.scale.y)
			if stage == swim.Stage.DRY and is_instance_valid(swim.cloth):
				focus = focus.lerp(swim.cloth.global_position,.46)
			if stage == swim.Stage.DRY:
				var rack: Node3D = editor.nodes[swim.rack.key]
				var forward: Vector3 = selected.global_position.direction_to(rack.global_position)
				forward.y = 0
				var eye := focus+forward.normalized()*1.06-forward.cross(Vector3.UP).normalized()*.32+Vector3.UP*1.04
				camera.fov = 72
				camera.look_at_from_position(eye,focus)
				camera.h_offset = .13
				return
			var radius := 2.10
			var height := .97
			if swim.camera_stage != stage:
				swim.camera_angle = _activity_camera_angle(focus,selected.visual.global_rotation.y,radius,height,1.05,selected)
				swim.camera_stage = stage
			var angle: float = swim.camera_angle
			camera.fov = 76
			camera.look_at_from_position(focus+Vector3(sin(angle)*radius,height,cos(angle)*radius),focus)
			camera.h_offset = .14
			return
	if grilling:
		var grill: Node3D = meal.picnic_cooking
		var target := grill.global_position.lerp(meal.picnic_serving.global_position,.38)
		var eyes := selected.visual.to_global(Vector3(.09,1.45,.18))
		camera.fov = 78
		camera.look_at_from_position(eyes,target)
		return
	if picnic_carry:
		var eye := selected.visual.to_global(Vector3(.11,1.37,-.03))
		camera.look_at_from_position(eye,selected.visual.to_global(Vector3(0,.69,1.06)))
		camera.fov = 78
		return
	if meal != null and selected.sitting and is_instance_valid(meal.food) and home.facility_type(meal.visit_id) == Facilities.PICNIC:
		var focus: Vector3 = meal.food.global_position.lerp(meal.mouth_position(),.56)
		var eye := focus+selected.visual.global_basis*Vector3(.62,.22,.70)
		camera.fov = 75
		camera.look_at_from_position(eye,focus)
		camera.h_offset = .10
		return
	if doing_laundry:
		var eyes := selected.visual.to_global(Vector3(.055,1.20,.23))
		var focus := selected.visual.to_global(Vector3(0,.48,.72))
		if meal.timer > 0.0:
			var fixture: Node3D = editor.nodes.get(meal.slot.get("key"))
			if meal.queue[0] == meal.PUT_AWAY and meal.slot.has("pickup") and not is_instance_valid(meal.held_shirt):
				focus = home.laundry_pile_position(meal.slot.pickup)
			elif is_instance_valid(fixture):
				if fixture.has_node("LaundryDrum"):
					focus = fixture.get_node("LaundryDrum").global_position
					eyes = selected.visual.to_global(Vector3(.04,1.13,.18)) if is_instance_valid(meal.food) and meal.food.visible else fixture.to_global(Vector3(.13,.73,.81))
				elif fixture.has_node("ClothesDrawer"):
					eyes = selected.visual.to_global(Vector3(.08,1.28,.10))
					focus = fixture.to_global(Vector3(0,.86 if is_instance_valid(meal.held_shirt) and meal.held_shirt.visible else .44,.22))
				elif fixture.has_node("BasketClothes"):
					focus = fixture.get_node("BasketClothes").global_position
			if is_instance_valid(meal.food) and meal.food.visible:
				focus = focus.lerp(meal.food.global_position,.60)
		camera.fov = 79.0
		camera.look_at_from_position(eyes,focus)
		camera.set_cull_mask_value(Postcard.MARKER_LAYER,false)
		return
	if stocking_fridge:
		var fridge: Node3D = editor.nodes[meal.slot.key]
		var shelf := fridge.to_global(Vector3(.12,.66,.19))
		var eyes := selected.visual.to_global(Vector3(.16,1.18,-.05))
		camera.fov = 81
		camera.look_at_from_position(eyes,shelf.lerp(selected.visual.to_global(Vector3(.34,.88,.44)),.20))
		return
	if is_instance_valid(meal.bath_fixture) and (meal.bath_seat >= 0 or (meal.bath_step != null and meal.bath_step.is_running())):
		camera.set_cull_mask_value(Postcard.MARKER_LAYER,false)
		var tub: Node3D = meal.bath_fixture
		var focus := (tub.global_position+Vector3.UP*.52).lerp(selected.head_joint.global_position+Vector3.UP*.27,.60)
		var eye: Vector3 = focus+tub.global_basis*meal.bath_camera_offset
		camera.fov = 83.0
		camera.look_at_from_position(eye,focus)
		camera.h_offset = .15
		return
	if riding_lift:
		var center := lift_platform.to_global(Vector3(.22,.82,-.06))
		var eye := lift_platform.to_global(Vector3(.34,1.07,.34))
		camera.fov = 81.0
		camera.look_at_from_position(eye,center)
		camera.h_offset = 0.0
		return
	if watching_tutorial:
		var tv := framed_handle.get_parent_node_3d()
		camera.fov = 76.0
		camera.look_at_from_position(tv.to_global(Vector3(-.15,1.06,.53)),tv.to_global(Vector3(.03,.94,-.06)))
		return
	if meal.timer > 0 and not meal.queue.is_empty() and meal.slot.has("key") and editor.nodes.has(meal.slot.key):
		if meal.queue[0] == Facilities.PICK_ORANGES and is_instance_valid(meal.food):
			_frame_oranges(meal,true)
			return
		if meal.queue[0] == meal.DROP_ORANGES and is_instance_valid(meal.picked_orange_pile):
			_frame_oranges(meal,false)
			return
	if meal.visit_id == Facilities.FISHING and is_instance_valid(meal.food):
		var bank := editor.center(meal.slot.face)
		var focus := selected.visual.to_global(Vector3(0,.72,.43)).lerp(bank+Vector3.UP*.32,.35)
		var eye := focus+selected.visual.global_basis*Vector3(1.35,.54,-.25)
		camera.fov = 80.0
		camera.look_at_from_position(eye,focus)
		camera.h_offset = .18
		return
	if grocery_trip:
		_frame_grocery_trip(meal)
		return
	if is_instance_valid(meal.stand_bag):
		var cart: Node3D = editor.nodes[home.stands[meal.stand_visit].key]
		var bag: Vector3 = meal.stand_bag.global_position
		var focus := cart.to_global(Vector3(-.05,1.04,.13)).lerp(bag,.50)
		var eye := cart.to_global(Vector3(-.69,1.19,.10))
		var take := smoothstep(.49,.97,1.0-meal.timer/meal.PACK_BAG_SECONDS)
		eye = eye.lerp(selected.visual.to_global(Vector3(.74,1.09,.78)),take)
		focus = focus.lerp(bag-Vector3.UP*.10,take)
		camera.fov = 83.0
		camera.look_at_from_position(eye,focus)
		return
	if is_instance_valid(meal.stand_departure_bag) and meal.queue.is_empty():
		var bag: Node3D = meal.stand_departure_bag
		var focus := bag.to_global(Vector3(0,-.10,0))
		var eye := focus+selected.visual.global_basis*Vector3(.49,.23,.46)
		camera.fov = 82.0
		camera.look_at_from_position(eye,focus)
		return
	if is_instance_valid(meal.takeaway_bite) or (meal.visit_id == Facilities.PASTRIES and is_instance_valid(meal.food)):
		_frame_handheld_meal(meal)
		return
	if ticket_exchange:
		var eye := selected.visual.to_global(Vector3(-.23,1.39,.17))
		camera.fov = 83.0
		camera.look_at_from_position(eye,meal.food.global_position)
		camera.h_offset = .12
		return
	if empties:
		var fixture: Node3D = editor.nodes.get(meal.slot.get("key"))
		var landing: Vector3 = meal.slot.get("drop",meal.cinema_refreshments.global_position)
		if fixture != null and fixture.has_node("BinOpening"): landing = fixture.get_node("BinOpening").global_position
		var focus := landing.lerp(selected.arms[0].global_position,.19)
		var away := Vector3(landing.x-selected.position.x,0,landing.z-selected.position.z).normalized()
		var eye := landing+Vector3.UP*1.10
		var best := -INF
		var doors: Array[MeshInstance3D] = []
		for key: Vector4i in editor.cottage_doors:
			var door: Node3D = editor.nodes[key]
			if door.global_position.distance_to(landing) < 1.65:
				for panel in door.get_node("CottageDoorLeaf").find_children("*","MeshInstance3D",true,false):
					if panel.is_visible_in_tree(): doors.append(panel)
		for angle: float in [0.0,.60,-.60,1.1,-1.1,1.85,-1.85,2.5,-2.5,PI]:
			var offset := away.rotated(Vector3.UP,angle)*.52
			var space := editor.play_camera_wall_limit(landing,landing+offset,selected.position.y)
			var candidate := landing+offset.normalized()*maxf(.04,space-.07)+Vector3.UP*.74
			var cell := editor.cell_at(selected.position)
			candidate.y = minf(candidate.y,float(editor.play_ceiling_heights.get(cell,INF))-.10)
			var score := space-absf(angle)*.1
			if home.graph.room_at.get(editor.cell_at(candidate)) != home.graph.room_at.get(meal.slot.at):
				score -= 3.0
			for panel in doors:
				if panel.get_aabb().grow(.04).intersects_segment(panel.to_local(landing),panel.to_local(candidate)) != null:
					score -= 4.0
					break
			var ray := PhysicsRayQueryParameters3D.create(landing+Vector3.UP*.07,candidate,1)
			if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): score -= 1.2
			for person: Node3D in residents:
				var torso: Vector3 = person.visual.to_global(Vector3(0,.71,.07))
				if Geometry3D.get_closest_point_to_segment(torso,landing,candidate).distance_to(torso) < .34: score -= .84
			if score > best:
				best = score
				eye = candidate
		camera.fov = 83.0
		camera.look_at_from_position(eye,focus)
		return
	if concessions:
		_frame_concessions(meal)
		return
	if is_instance_valid(selected.cinema_chair):
		var chair := selected.cinema_chair
		var focus := chair.to_global(Vector3(0,.94,.23))
		var left := chair.global_basis.x.normalized()*1.20
		var front := chair.global_basis.z.normalized()*.09
		var eye := focus+left+front
		var other_eye := eye-left*2.0
		var space := editor.play_camera_wall_limit(focus,eye,selected.sit_anchor.y)
		if editor.play_camera_wall_limit(focus,other_eye,selected.sit_anchor.y) > space+.08:
			eye = other_eye
			space = editor.play_camera_wall_limit(focus,eye,selected.sit_anchor.y)
		eye = focus+focus.direction_to(eye)*maxf(.15,space-.09)+Vector3.UP*.54
		if selected.sitting and meal.slot.has("group"):
			var key := Vector4i(0,meal.slot.group.x,meal.slot.group.y,1)
			var screen: Node3D = editor.nodes.get(key)
			var picture := screen.get_node_or_null("CinemaPicture") as Node3D if screen != null else null
			if watching_movie and is_instance_valid(picture):
				var viewer := selected.visual.to_global(Vector3(0,1.14,.18))
				camera.fov = 78.0
				camera.look_at_from_position(viewer,picture.global_position)
				return
		camera.fov = 76.0
		camera.look_at_from_position(eye,focus)
		camera.h_offset = .14
		return
	if shared_table:
		var tabletop := editor.center(meal.slot.face)+Vector3.UP*.87
		var partner: Node3D = meal.outing_partner
		var face: Vector3 = partner.visual.to_global(Vector3(0,.99,.37))
		var eye := selected.visual.to_global(Vector3(.025,1.40,-.12))
		camera.fov = 80.0
		camera.look_at_from_position(eye,tabletop.lerp(face,.38))
		camera.h_offset = .07
		return
	if selected.sitting and meal != null and is_instance_valid(meal.food) and home.facility_type(meal.visit_id) in [Facilities.CAFE,Facilities.RESTAURANT,Facilities.SUSHI] and editor.nodes.has(meal.slot.get("chair",meal.slot.key)):
		_frame_diner(meal)
		return
	if meal != null and meal.visit_id == Facilities.DRINK_WATER and is_instance_valid(meal.food):
		var fixture: Node3D = meal.food.get_parent_node_3d()
		var focus := fixture.to_global(Vector3(.04,.77,.25))
		camera.look_at_from_position(focus+fixture.global_basis*Vector3(1.45,.67,.39),focus)
		return
	if placing_slime:
		var toward := selected.visual.global_basis.z.normalized()
		var across := selected.visual.global_basis.x.normalized()
		var table := framed_handle.get_parent_node_3d().global_position+Vector3.UP*.55
		var focus := table.lerp(selected.visual.to_global(Vector3(-.31,.54,.05)),.48)
		var eye := focus+Vector3.UP*.85
		for offset: Vector3 in [toward*.85+across*.18,toward*.82-across*.24,toward*.55+across*.50,across*.85]:
			if editor.play_camera_wall_limit(focus,focus+offset,selected.position.y) >= offset.length()-.02:
				eye += offset
				break
		if Vector2(eye.x-focus.x,eye.z-focus.z).length() < .05: eye += toward*.10
		camera.fov = 76.0
		camera.look_at_from_position(eye,focus)
		camera.h_offset = .16
		return
	if carrying_meal:
		var eyes := selected.visual.to_global(Vector3(-.12,1.32,.16))
		var focus := selected.visual.to_global(Vector3(.19,.64,.81))
		camera.set_cull_mask_value(Postcard.MARKER_LAYER,false)
		camera.fov = 79.0
		camera.look_at_from_position(eyes,focus)
		return
	if preparing:
		var fixture: Node3D = meal.kitchen.appliance if meal.kitchen != null else editor.nodes.get(meal.slot.get("key"))
		if is_instance_valid(fixture):
			var worktop: Vector3 = meal.kitchen.prop.global_position if meal.kitchen != null else fixture.to_global(Vector3(.04,.65,.24))
			var eyes := selected.visual.to_global(Vector3(.08,1.37,-.04))
			var grip := selected.visual.to_global(meal.MEAL_CARRY_GRIP)
			camera.fov = 79.0
			camera.set_cull_mask_value(Postcard.MARKER_LAYER,false)
			camera.look_at_from_position(eyes,worktop.lerp(grip,.23))
			return
	if toy_view:
		var routine = home.routines[selected]
		var tabletop: Vector3 = routine.playing_toy.get_parent_node_3d().global_position
		var eyes := selected.visual.to_global(Vector3(0,1.43,.10))
		camera.look_at_from_position(eyes,tabletop+Vector3.UP*.23)
		play_camera_reach = 0.0
		return
	var at := selected.position
	var snap := delta <= 0.0 or absf(play_camera_anchor.y-at.y) > .70 or play_camera_anchor.distance_squared_to(at) > 1.0
	var follow_weight := 1.0 if snap else 1.0-exp(-26.0*delta)
	play_camera_anchor = play_camera_anchor.lerp(at,follow_weight)
	# Keep the interpolated follow point on the player's side of doorways.
	if editor.play_camera_wall_limit(at,play_camera_anchor,at.y) < Vector2(at.x-play_camera_anchor.x,at.z-play_camera_anchor.z).length():
		play_camera_anchor = at
	var target := play_camera_anchor + Vector3.UP * 1.20
	var distance := 4.20
	var floor_y := selected.sit_anchor.y if selected.sitting else at.y
	var cell := editor.cell_at(Vector3(at.x,floor_y,at.z))
	var indoors := editor.roof_for_cell.has(cell)
	var camera_top := INF
	if indoors:
		camera_top = editor.ceiling_y(cell)-editor.CEILING_BEAM_DEPTH-.16
	var eating: bool = selected.sitting and is_instance_valid(meal.food) and not meal.meal_seat.is_empty()
	if eating:
		meal_camera_diner = selected
		meal_camera_ladder = selected.bunk_ladder
	var leaving_meal := not selected.sitting and meal_camera_diner == selected and selected.perch_transition != null and selected.perch_transition.is_running()
	if not eating and not leaving_meal:
		meal_camera_diner = null
		meal_camera_ladder = null
	var staged_fixture: bool = meal.timer > 0.0 and meal.slot.get("activity","") in ["Bookshelf","Reading chair","Story rug","Prize counter","Raised bed"]
	var dining_visit: bool = selected.sitting and meal.timer > 0.0 and is_instance_valid(meal.food) and home.facility_type(meal.visit_id) in [Facilities.HOME_MEAL,Facilities.MOVIE_NIGHT,Facilities.RESTAURANT,Facilities.SUSHI,Facilities.PASTRIES]
	var on_ride: bool = meal.timer > 0.0 and home.facility_type(meal.visit_id) == Facilities.PLAYGROUND
	var home_exercise: bool = meal.timer > 0.0 and not meal.queue.is_empty() and meal.queue[0] == "Exercise"
	var fern: bool = meal.timer > 0.0 and not meal.queue.is_empty() and meal.queue[0] == "Water plant"
	var chatting: bool = meal.nearby_chat or (meal.timer > 0.0 and not meal.queue.is_empty() and meal.queue[0] == "Chat")
	var tree_pose: bool = meal.visit_id == Facilities.TREE_POSE and meal.timer > 0.0
	if not is_instance_valid(framed_handle) or selected.reach_gesture == null or not selected.reach_gesture.is_running():
		framed_handle = null
	var at_cabinet := framed_handle != null and framed_handle.name in [&"Control0",&"Control1",&"Mandarin"]
	var gift_open := is_instance_valid(opening_parcel)
	var partner: Node3D = meal.chat_partner if chatting else (meal.outing_partner if tree_pose or dining_visit or (on_ride and meal.slot.get("activity") == "Seesaw") else null)
	if tasting or eating or leaving_meal or dining_visit:
		camera.set_cull_mask_value(Postcard.MARKER_LAYER,false)
	if leaving_meal and is_instance_valid(meal_camera_ladder):
		var focus := meal_camera_ladder.to_global(Vector3(0,.98,.22))
		var eye := focus
		var best := -INF
		for angle: float in [.67,-.67,0.0,1.32,-1.32]:
			var direction := meal_camera_ladder.global_basis.z.normalized().rotated(Vector3.UP,angle)
			var desired := focus+direction*2.10+Vector3.UP*1.16
			var clearance := editor.play_camera_wall_limit(focus,desired,floor_y)
			var ray := PhysicsRayQueryParameters3D.create(focus,desired,1,[selected.get_rid()])
			var hit := get_world_3d().direct_space_state.intersect_ray(ray)
			if not hit.is_empty():
				clearance = minf(clearance,focus.distance_to(hit.position)-.10)
			var score := clearance-.10*absf(absf(angle)-.67)
			if score > best:
				best = score
				eye = focus.lerp(desired,clampf((clearance-.08)/2.10,.10,1.0))
		camera.fov = 84.0
		camera.look_at_from_position(eye,focus)
		return
	if meal.timer > 0.0 and meal.slot.get("activity") == "Reading chair" and is_instance_valid(meal.food):
		var focus: Vector3 = meal.food.global_position
		var companion: Resident = meal.outing_partner
		if is_instance_valid(companion) and is_instance_valid(home.routines[companion].food):
			focus = focus.lerp(home.routines[companion].food.global_position,.42)
		var face := selected.visual.global_basis.z.normalized()
		var eye := focus+face*.65+Vector3.UP*.82
		var clearance := editor.play_camera_wall_limit(focus,eye,floor_y)
		eye = focus.lerp(eye,clampf((clearance-.07)/.65,.25,1.0))
		camera.fov = 82.0
		camera.look_at_from_position(eye,focus)
		return
	if meal.timer > 0.0 and meal.slot.get("activity") == "Story rug":
		var teller: Resident = home.facility_worker(meal.visit_id)
		if is_instance_valid(teller) and is_instance_valid(home.routines[teller].food) and home.routines[teller].food.visible:
			var page: Vector3 = home.routines[teller].food.global_position
			var eyes := selected.visual.to_global(Vector3(0,1.05,.12))
			var side: Vector3 = teller.visual.global_basis.x.normalized()*signf(home.routines[teller].food.position.x)
			var focus := page.lerp(eyes,.12)
			var front := teller.visual.global_basis.z.normalized()
			var eye := focus+side*.87+front*.49+Vector3.UP*.60
			var space := editor.play_camera_wall_limit(focus,eye,floor_y)
			eye = focus.lerp(eye,clampf((space-.05)/1.0,.25,1.0))
			camera.fov = 76.0
			camera.look_at_from_position(eye,focus)
			return
	var close_action := tasting or framed_handle != null or gift_open or tree_pose or leaving_meal or eating or staged_fixture or dining_visit or on_ride or chatting or home_exercise or fern
	if close_action:
		target = selected.visual.to_global(Vector3(.05,.87,.22))
		distance = 2.05 if eating or leaving_meal or tasting else 2.90
		if eating:
			last_meal_camera_target = target
		elif leaving_meal:
			target = last_meal_camera_target.lerp(selected.position+Vector3.UP*.80,.42)
			distance = 2.70
		if is_instance_valid(partner):
			var companion: Vector3 = partner.visual.to_global(Vector3(0,.85,.20))
			if target.distance_to(companion) < 2.40:
				target = target.lerp(companion,.36)
				distance = 3.0
		if on_ride:
			target = selected.visual.to_global(Vector3(0,.66,.09))
			distance = 3.65
		if on_ride and meal.slot.activity in ["Swings","Seesaw","Capybara spring rider","Merry-go-round","Flying fox"]:
			var ride: Node3D = editor.nodes[meal.slot.key]
			var center := Vector3(0,.98,0)
			match meal.slot.activity:
				"Flying fox": center = Vector3(0,1.46,.80)
				"Swings": center.x = 0.0 if ride.to_local(selected.sit_anchor).x < .4 else .8
				"Seesaw": center = Vector3(.4,.82,0)
				"Merry-go-round": center = Vector3(.4,.84,.4)
			target = ride.to_global(center)
			distance = 4.1 if meal.slot.activity == "Flying fox" else 3.35
		if staged_fixture or fern:
			target = selected.visual.to_global(Vector3(0,.76,.41))
		var subject: Node3D = meal.food if is_instance_valid(meal.food) else editor.nodes.get(meal.slot.get("key"))
		if tree_pose:
			target = target.lerp(subject.global_position+Vector3.UP*1.05,.28)
			distance = 3.5
		if framed_handle != null:
			subject = framed_handle
			target = target.lerp(framed_handle.get_parent_node_3d().global_position+Vector3.UP*.45,.50)
			distance = 2.70
			if at_cabinet:
				target = selected.global_position+Vector3.UP*1.03
				distance = 2.45
		if gift_open:
			subject = opening_parcel
			target = target.lerp(opening_parcel.global_position+Vector3.UP*.60,.65)
			distance = 2.65
		if chatting: subject = partner
		if home_exercise:
			target = selected.visual.to_global(Vector3(0,.68,.05))
			distance = 2.8
		var settled := selected.seat_motion.position.length_squared() < .0005
		if not leaving_meal and (framed_activity != subject or (settled and not framed_after_settling)):
			framed_activity = subject
			framed_after_settling = settled
			var pair_axis := Vector3.ZERO
			if is_instance_valid(partner):
				pair_axis = selected.global_position.direction_to(partner.global_position)
			var foliage: Array[AABB] = []
			var radius := ceili(distance/editor.STEP)+1
			var focus_cell := editor.cell_at(Vector3(target.x,0.0,target.z))
			for x in range(-radius,radius+1):
				for z in range(-radius,radius+1):
					var tile := focus_cell+Vector2i(x,z)
					if neighborhood.forest_bounds.has(tile):
						foliage.append(neighborhood.forest_bounds[tile])
			var muzzle_direction := Vector3.ZERO
			if eating or tasting:
				muzzle_direction = selected.head_joint.global_position.direction_to(meal.mouth_position())
			var best := -INF
			var angles := [.72,-.72,1.2,-1.2,0.0,1.56,-1.56,2.0,-2.0]
			if tree_pose: angles = [0.0,.34,-.34,.68,-.68,1.20,-1.20]
			if at_cabinet: angles = [-1.0,1.0,-.74,.74,-1.24,1.24]
			for angle: float in angles:
				var candidate: float = (meal.tree_pose_yaw if tree_pose else selected.visual.rotation.y)+angle
				if at_cabinet: candidate = framed_handle.get_parent_node_3d().global_rotation.y+angle
				for elevation: float in [.24,.52,.80]:
					var camera_offset := Vector3(0,sin(elevation),cos(elevation)).rotated(Vector3.UP,candidate)
					var desired_eye := target+camera_offset*distance
					desired_eye.y = minf(desired_eye.y,camera_top)
					var clearance := editor.play_camera_wall_limit(target,desired_eye,floor_y)/cos(elevation)
					var ray := PhysicsRayQueryParameters3D.create(target,desired_eye,1)
					var obstruction := get_world_3d().direct_space_state.intersect_ray(ray)
					if not obstruction.is_empty():
						clearance = minf(clearance,target.distance_to(obstruction.position)-.20)
					var score := minf(clearance,distance)-absf(angle-(.75 if eating else 1.12))*.085-elevation*.10
					if eating or tasting:
						score += 2.1*camera_offset.dot(muzzle_direction) + .5*camera_offset.dot(selected.visual.global_basis.x.normalized())
					if tree_pose: score -= absf(angle)*.7
					if at_cabinet: score -= absf(elevation-.48)*.90+absf(angle-1.15)*.85
					score -= absf(camera_offset.dot(pair_axis))*2.6
					var eye := target+camera_offset*minf(distance,maxf(.04,clearance))
					for canopy in foliage:
						if canopy.intersects_segment(target,eye) != null:
							score -= 2.0
						if is_instance_valid(partner) and canopy.intersects_segment(partner.visual.to_global(Vector3(0,.85,0)),eye) != null:
							score -= 1.5
					for other: Node3D in residents:
						if other == selected or other == partner: continue
						var head: Vector3 = other.visual.to_global(Vector3(0,.90,.05))
						var nearest := Geometry3D.get_closest_point_to_segment(head,target,desired_eye)
						if nearest.distance_to(head) < .46:
							score -= 1.15
					if score > best:
						best = score
						yaw = candidate
						pitch = elevation
	else:
		framed_activity = null
	var order = home.routines[selected].boba_order
	if is_instance_valid(order):
		if framed_boba_order != order:
			framed_boba_order = order
			yaw = order.global_rotation.y-1.42
			pitch = .38
		var close_up := 1.0-smoothstep(order.SECONDS-.42,order.SECONDS,order.elapsed)
		target = target.lerp(order.to_global(Vector3(0,.90,0)),close_up)
		distance = lerpf(distance,2.70,close_up)
	var lying_down := is_equal_approx(selected.visual.rotation.x,-PI/2)
	if lying_down:
		target = selected.visual.global_position + Vector3.UP * .58
	var offset := Vector3(0, sin(pitch), cos(pitch)).rotated(Vector3.UP, yaw)
	var desired := target + offset * distance
	var high_ceiling := indoors and editor.ceiling_y(cell)-at.y > editor.STORY_HEIGHT
	var room_view := high_ceiling and not close_action and not lying_down and not is_instance_valid(order)
	var recovery := 1.0 if snap else 1.0-exp(-10.0*delta)
	play_camera_room_mix = lerpf(play_camera_room_mix,1.0 if room_view else 0.0,recovery)
	var horizontal := Vector3(offset.x,0,offset.z).normalized()
	var indoor_mix := 0.0 if close_action else (1.0 if indoors and not high_ceiling else play_camera_room_mix)
	target.y = minf(target.y-.24*indoor_mix,camera_top)
	desired.y = minf(lerpf(desired.y,lerpf(target.y,desired.y,.45),indoor_mix),camera_top)
	var full_reach := distance*cos(pitch)
	var allowed := editor.play_camera_wall_limit(target,desired,floor_y)
	if not indoors and not on_ride:
		# Start retracting on the approach so crossing the threshold doesn't snap the camera forward.
		var doorway := editor.play_camera_wall_limit(at,at-horizontal*2.0,at.y,true)
		allowed = minf(allowed,lerpf(.04,full_reach,smoothstep(.02,1.80,doorway)))
	var ray := PhysicsRayQueryParameters3D.create(target, desired, 1)
	var room_camera_height := at.y+1.73
	ray.from.y = minf(lerpf(target.y,maxf(target.y,room_camera_height),play_camera_room_mix),camera_top)
	ray.to.y = minf(lerpf(desired.y,maxf(desired.y,room_camera_height),play_camera_room_mix),camera_top)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		var point: Vector3 = hit.position
		var clearance := maxf(.04,Vector2(point.x-target.x,point.z-target.z).length()-.19)
		allowed = minf(allowed,clearance)
	# Retract immediately at walls and ease back out after clearing an obstruction.
	play_camera_reach = minf(allowed,lerpf(play_camera_reach,allowed,recovery))
	if close_action:
		camera.fov = lerpf(83.0,61.0,smoothstep(.55,1.80,play_camera_reach))
	desired = target.lerp(desired,play_camera_reach/full_reach)
	desired.y = lerpf(desired.y,maxf(desired.y,room_camera_height),play_camera_room_mix)
	desired.y = minf(desired.y,camera_top)
	target -= horizontal*.90*play_camera_room_mix
	target.y = lerpf(target.y,lerpf(desired.y+.10,target.y,smoothstep(.30,.95,pitch)),play_camera_room_mix)
	if is_instance_valid(meal.home_plate):
		var right := desired.direction_to(target).cross(Vector3.UP).normalized()
		target += right*desired.distance_to(target)*.21
	camera.look_at_from_position(desired, target)

func _open_bed_picker(key: Vector4i) -> bool:
	if not _can_edit_piece(key):
		return false
	if editor.pieces.get(key,[""])[0] not in Facilities.BEDS:
		return false
	_close_furniture()
	editor.cancel()
	editor.highlight(key)
	bed_picker_key = key
	var item: Array = editor.pieces[key]
	var beds := Facilities.bed_ids(item)
	bed_picker_id = beds[0]
	for bed: String in beds:
		if home.bed_owner(bed) == null:
			bed_picker_id = bed
			break
	bed_resident = null
	hud.bedding_button.show()
	hud.show_bedding_choice(item[3] if item.size() == 4 else "")
	hud.reset_picker(hud.bed_options)
	_update_bed_picker()
	hud.bed_panel.move_to_front()
	hud.bed_panel.show()
	return true

func _open_resident_beds() -> void:
	if home.save_error or home.free_beds().is_empty():
		return
	set_view(View.TOWN)
	bed_resident = selected
	hud.bedding_button.hide()
	hud.reset_picker(hud.bed_options)
	_update_bed_picker()
	hud.bed_panel.move_to_front()
	hud.bed_panel.show()

func _change_bedding(bedding: String) -> void:
	if not hud.bedding_panel.is_visible_in_tree() or not _can_edit_piece(bed_picker_key):
		return
	var key := bed_picker_key
	if editor.set_bedding(key,bedding):
		hud.show_bedding_choice(bedding)
		hud.bedding_feedback.hide()
	else:
		var item: Array = editor.pieces[key]
		hud.show_bedding_choice(item[3] if item.size() == 4 else "")
		hud.bedding_feedback.text = "Could not save the bedding."
		hud.bedding_feedback.show()

func _tile_label(cell: Vector2i) -> String:
	var story := editor.story_of(cell)
	var tile := cell-editor.STORY_OFFSET*story
	return "Story %d (%d, %d)" % [story+1,tile.x,tile.y] if story > 0 else "(%d, %d)" % [tile.x,tile.y]

func _bunk_name(bed: String) -> String:
	return "Upper bunk" if bed.ends_with(Facilities.UPPER_BUNK_SUFFIX) else "Lower bunk"

func _switch_bunk() -> void:
	var item: Array = editor.pieces.get(bed_picker_key,[""])
	if bed_resident != null or item[0] not in Facilities.BUNK_BEDS:
		return
	var beds := Facilities.bed_ids(item)
	bed_picker_id = beds[1] if bed_picker_id == beds[0] else beds[0]
	hud.reset_picker(hud.bed_options)
	_update_bed_picker()

func _update_bed_picker() -> void:
	var entries: Array[Dictionary] = []
	var owner: Resident
	var status := ""
	var item: Array = editor.pieces.get(bed_picker_key,[""])
	var bunk: bool = bed_resident == null and item[0] in Facilities.BUNK_BEDS
	hud.bunk_switch.visible = bunk
	if bunk:
		var beds := Facilities.bed_ids(item)
		var other: String = beds[1] if bed_picker_id == beds[0] else beds[0]
		var other_owner := home.bed_owner(other)
		hud.bunk_switch.text = "%s · %s" % [_bunk_name(other),other_owner.resident_name if other_owner != null else "Unassigned"]
	if bed_resident != null:
		hud.bed_owner_label.text = "Choose a bed for " + bed_resident.resident_name
		for bed: String in home.free_beds():
			var key: Vector4i = home.bed_plot(bed).bed_locations[bed]
			var label := _bunk_name(bed) if editor.pieces[key][0] in Facilities.BUNK_BEDS else "Bed"
			entries.append(hud.picker_entry(bed,"Home · %s at %s" % [label,_tile_label(Vector2i(key.y,key.z))]))
		if entries.is_empty():
			status = "Build a reachable home with a free bed."
	else:
		hud.bed_owner_label.text = _bunk_name(bed_picker_id) if bunk else "Bed"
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
			var housed: Array[Dictionary] = []
			for candidate in residents:
				if candidate == owner:
					continue
				if home.has_reachable_bed(candidate):
					var detail := "Move here · Frees their old bed" if owner == null else "Swap beds with " + owner.resident_name
					housed.append(hud.picker_entry(candidate,detail,"Already have a bed"))
				else:
					var detail := "Needs a bed" if owner == null else "Give bed · %s will need a bed" % owner.resident_name
					entries.append(hud.picker_entry(candidate,detail,"Need a bed"))
			entries.append_array(housed)
	if home.save_error:
		status = "Could not save the bed assignment."
		entries.clear()
	hud.bed_create_button.visible = bed_resident == null and owner == null and home.can_assign_bed(bed_picker_id)
	hud.bed_status.text = status
	hud.bed_status.visible = not status.is_empty()
	hud.show_resident_reference(hud.bed_owner_reference,owner,"Bed belongs to %s" % owner.resident_name if owner != null else "")
	hud.bed_options.visible = not entries.is_empty()
	hud.show_picker(hud.bed_options,entries)

func _close_bed_picker() -> void:
	if not hud.bed_panel.visible:
		return
	hud.close_resident_dialog()
	bed_picker_id = ""
	bed_resident = null
	hud._show_bedding(false)
	hud.bed_panel.hide()
	editor.highlight(editor.NONE)

func _assign_clicked_bed(target: Variant) -> void:
	if not hud.bed_panel.visible:
		return
	var from_profile := bed_resident != null
	var candidate: Resident = bed_resident if from_profile else target
	var bed: String = target if from_profile else bed_picker_id
	var owner: Resident = home.bed_owner(bed)
	if from_profile and owner != null:
		_update_bed_picker()
		return
	var previous_bed: String = home.routines[candidate].bed_id
	var reachable: bool = home.has_reachable_bed(candidate)
	var assign := func(_choice):
		var same_picker := bed_resident == candidate if from_profile else bed == bed_picker_id
		var same_assignments: bool = (home.bed_owner(bed) == owner and home.routines[candidate].bed_id == previous_bed
			and home.has_reachable_bed(candidate) == reachable)
		var saved: bool = same_picker and same_assignments and home.assign_bed(candidate,bed)
		if saved and intro_active and candidate.resident_id == "Bean":
			_close_bed_picker()
			if building:
				_build_action("Done")
			_update_town_prompt(0.0)
		elif from_profile and saved:
			_locate_assignment("Find home")
		else:
			_update_bed_picker()
		_update_resident_summaries()
		if selected != null:
			_update_home_card()
	if owner == null and previous_bed.is_empty():
		assign.call(null)
	else:
		var message := "%s will move here and give up their previous bed assignment." % candidate.resident_name
		if owner != null:
			message = "%s and %s will swap beds." % [candidate.resident_name,owner.resident_name] if reachable else (
				"%s will take this bed. %s will need a bed." % [candidate.resident_name,owner.resident_name])
		hud.confirm_resident_action("Confirm bed assignment",message,assign)

func _loose_item_at(at: Vector2) -> Node3D:
	var props := {}
	for model: Node3D in get_tree().get_nodes_in_group("inspectable_loose_items"):
		if not is_ancestor_of(model) or not _loose_item_visible(model):
			continue
		var cell := editor.cell_at(model.global_position)
		props[Vector4i(props.size()+1,cell.x,cell.y,0)] = model
	if props.is_empty() or editor.pick(camera,at,-1,false,false,props,true) == editor.NONE:
		return null
	return props.get(editor.pick(camera,at,-1,false,false,props))

func _loose_item_visible(model: Node3D) -> bool:
	return is_instance_valid(model) and model.is_inside_tree() and model.is_visible_in_tree() \
		and (editor.visible_story < 0 or editor.story_at(model.global_position.y) <= editor.visible_story)

func _hide_loose_item_hint() -> void:
	inspected_loose_item = null
	hud.loose_item_panel.hide()

func _show_loose_item_hint(model: Node3D, at: Vector2) -> void:
	if inspected_loose_item != model:
		inspected_loose_item = model
		hud.loose_item_label.text = model.get_meta("loose_item_hint").call()
		hud.loose_item_panel.reset_size()
	loose_item_anchor = camera.project_position(at,-camera.to_local(model.global_position).z)
	_position_loose_item_hint()

func _position_loose_item_hint() -> void:
	if not is_instance_valid(inspected_loose_item) or not _loose_item_visible(inspected_loose_item) \
			or camera.is_position_behind(loose_item_anchor):
		_hide_loose_item_hint()
		return
	var bounds := hud.surface.get_global_rect().grow(-8)
	var screen := camera.unproject_position(loose_item_anchor)
	var panel := hud.loose_item_panel
	panel.visible = bounds.has_point(screen)
	var above := screen-Vector2(panel.size.x*.5,panel.size.y+12)
	if above.y < bounds.position.y:
		above.y = screen.y+12
	panel.global_position = above.clamp(bounds.position,(bounds.end-panel.size).max(bounds.position))

func _inspect_loose_item(at: Vector2) -> bool:
	var model := _loose_item_at(at)
	if model == null:
		return false
	if model.has_meta("plush_pile_key"):
		plush_pile_key = model.get_meta("plush_pile_key")
		hud.plush_error.hide()
		hud.plush_panel.show()
		_update_plush_pile()
	else:
		_show_loose_item_hint(model,at)
	return true

func _select_at(at: Vector2) -> void:
	if view == View.PLAY:
		_hide_loose_item_hint()
		if _inspect_loose_item(at):
			return
		var picked := editor.pick(camera,at)
		if _open_tree_lights(picked):
			_close_light()
			return
		_close_tree_lights()
		if _open_light(picked):
			return
		_close_light()
		if not _open_poster(picked) and not _open_custom_sign(picked) and not _open_amenity(picked) and not _open_orange_tree(picked):
			hud.orange_tree_panel.hide()
			hud.amenity_panel.hide()
		return
	if carried != null:
		_drop_at(at)
		return
	located_site.clear()
	_close_furniture()
	var roof_bed := editor.pick_roof_bed(camera,at)
	if roof_bed != editor.NONE and _open_bed_picker(roof_bed):
		return
	var start := camera.project_ray_origin(at)
	var end := start + camera.project_ray_normal(at) * 150.0
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(start,end,3)
	var excluded: Array[RID] = []
	var hit := space.intersect_ray(query)
	while not hit.is_empty() and hit.collider is Node3D and not hit.collider.is_visible_in_tree():
		excluded.append(hit.rid)
		query.exclude = excluded
		hit = space.intersect_ray(query)
	if view == View.TOWN and christmas_parcel.visible:
		var gift := AABB(christmas_parcel.position-Vector3(.30,0,.27),Vector3(.60,.63,.54))
		var gift_hit = gift.intersects_segment(start,end)
		if gift_hit != null and (hit.is_empty() or start.distance_to(gift_hit) < start.distance_to(hit.position)):
			_claim_christmas()
			return
	if not hit.is_empty() and hit.collider is Resident and hit.collider.visible:
		pick_resident(hit.collider)
	elif view in [View.TOWN,View.FOLLOW]:
		if _inspect_loose_item(at):
			return
		var picked := editor.pick(camera,at)
		if _open_tree_lights(picked):
			return
		if _open_poster(picked) or _open_amenity(picked) or _open_orange_tree(picked) or _open_custom_sign(picked) or _open_sign_text(picked):
			return
		if editor.pieces.get(picked,[""])[0] in editor.GATES:
			_toggle_gate(picked)
			return
		if _open_light(picked) or (picked != editor.NONE and _open_shag_colour(picked)):
			return
		if view != View.TOWN:
			return
		var id := structure_under_pointer(at)
		if _open_stand(picked) or (home.facility_type(id) != Facilities.HOME and _edit_structure(id)):
			return
		if not (_open_bed_picker(picked) or _open_grocery(picked) or _open_fridge(picked)):
			_edit_structure(id)

func _assemble_poster_modal() -> void:
	poster_modal = ColorRect.new()
	poster_modal.color = Color("382329cc")
	hud.surface.add_child(poster_modal)
	poster_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	poster_modal.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := hud._panel(center,Control.PRESET_TOP_LEFT,Rect2())
	var content := VBoxContainer.new()
	panel.add_child(content)
	var header := HBoxContainer.new()
	content.add_child(header)
	poster_title = hud._label(header,"",24)
	poster_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	poster_close = hud._button(header,"Close",_close_poster)
	poster_close.focus_next = NodePath(".")
	poster_close.focus_previous = NodePath(".")
	poster_image = TextureRect.new()
	poster_image.custom_minimum_size = Vector2(800,620)
	poster_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	poster_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	content.add_child(poster_image)
	poster_modal.hide()

func _open_poster(key: Vector4i) -> bool:
	var item: Array = editor.pieces.get(key,[""])
	if item[0] not in editor.PRINTED_WALL_DECOR and item[0] != editor.Signs.CUSTOM_POSTER:
		return false
	_clear_pointers()
	poster_title.text = item[0]
	var index: int = editor.TEXTURED_POSTERS.find(item[0])
	if index >= 0:
		poster_image.texture = editor.POSTER_TEXTURES[index]
	else:
		var preview := hud._preview_viewport(poster_image)
		preview.size = Vector2i(poster_image.custom_minimum_size)
		var stage := Node3D.new()
		preview.add_child(stage)
		if item[0] == editor.Signs.CUSTOM_POSTER:
			var front := item.duplicate()
			front[1] = 0
			editor.Signs.draw_custom(stage,front)
		else:
			editor.FacilityArt.Clinic.draw_wall(stage,item[0],0)
		var size := .50 if item[0] == editor.Signs.CUSTOM_POSTER else .72
		poster_image.texture = hud._preview_texture(preview,Vector3(0,.595,0),Vector3.BACK*3,size)
	poster_modal.move_to_front()
	poster_modal.show()
	poster_close.grab_focus()
	return true

func _close_poster() -> void:
	touch_buttons.clear()
	poster_modal.hide()
	poster_image.texture = null
	for preview in poster_image.get_children():
		preview.queue_free()

func _assemble_sign_text_modal() -> void:
	sign_text_modal = ColorRect.new()
	hud.surface.add_child(sign_text_modal)
	sign_text_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sign_text_modal.color = Color("38232990")
	var center := CenterContainer.new()
	sign_text_modal.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := hud._panel(center,Control.PRESET_TOP_LEFT,Rect2())
	panel.custom_minimum_size.x = 360
	var body := VBoxContainer.new()
	panel.add_child(body)
	hud._label(body,"Edit sign text",24)
	sign_text_field = LineEdit.new()
	sign_text_field.custom_minimum_size.y = 44
	sign_text_field.max_length = editor.Signs.CAPTION_LIMIT
	sign_text_field.accessibility_name = "Sign text"
	sign_text_field.select_all_on_focus = true
	sign_text_field.text_submitted.connect(func(_caption): _save_sign_text())
	body.add_child(sign_text_field)
	sign_text_status = hud._label(body,"",15)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	body.add_child(actions)
	var reset := hud._button(actions,"Use default",func(): sign_text_field.clear())
	var cancel := hud._button(actions,"Cancel",sign_text_modal.hide)
	var save := hud._button(actions,"Save",_save_sign_text)
	var controls := [sign_text_field,reset,cancel,save]
	for i in controls.size():
		controls[i].focus_next = controls[i].get_path_to(controls[(i+1)%controls.size()])
		controls[i].focus_previous = controls[i].get_path_to(controls[posmod(i-1,controls.size())])
	sign_text_modal.hide()

func _open_sign_text(key: Vector4i) -> bool:
	var item: Array = editor.pieces.get(key,[""])
	var default_text := editor.default_sign_text(item[0])
	if default_text.is_empty():
		return false
	_clear_pointers()
	sign_text_key = key
	sign_text_field.text = item[2] if item.size() == 3 else default_text
	sign_text_field.placeholder_text = default_text
	sign_text_status.hide()
	sign_text_modal.show()
	sign_text_field.caret_column = sign_text_field.text.length()
	sign_text_field.grab_focus()
	return true

func _save_sign_text() -> void:
	if editor.save_sign_text(sign_text_key,sign_text_field.text):
		sign_text_modal.hide()
		if building:
			hud.build_status.text = "Sign text saved"
	else:
		sign_text_status.text = "Could not save this sign. Try again."
		sign_text_status.show()

func _open_custom_sign(key: Vector4i) -> bool:
	var item: Array = editor.pieces.get(key,[""])
	if item[0] not in editor.Signs.CUSTOM:
		return false
	_clear_pointers()
	custom_sign_key = key
	custom_sign_editor.open(item)
	return true

func _save_custom_sign(design: Dictionary, duplicate: bool) -> void:
	if not editor.save_custom_sign(custom_sign_key,design):
		custom_sign_editor.status.text = "Could not save this sign. Try again."
		return
	custom_sign_editor.close()
	if not duplicate:
		return
	var item: Array = editor.pieces[custom_sign_key]
	if not building:
		_build_action("Build")
	var mounted: bool = item[0] in editor.Signs.WALL_CUSTOM
	var owner := ""
	if mounted:
		var tile := Vector2i(custom_sign_key.y,custom_sign_key.z)
		owner = home.graph.structure_id(tile)
		if owner.is_empty():
			owner = home.graph.structure_id(tile-(Vector2i.RIGHT if custom_sign_key.w == 4 else Vector2i.DOWN))
	use_structure(home.facility_type(owner) if not owner.is_empty() else Facilities.OUTDOORS,owner)
	if mounted:
		set_build_story(editor.story_of(Vector2i(custom_sign_key.y,custom_sign_key.z)))
	_build_action("Signs")
	_build_action(item[0])
	editor.custom_sign_copy = design.duplicate()
	hud.build_status.text = "Place copies on solid walls, or choose Done." if mounted else "Place copies on clear tiles, or choose Done."

func constrain_street_step(start: Vector3, end: Vector3) -> Vector3:
	var a := editor.cell_at(start)
	var b := editor.cell_at(end)
	if editor.story_of(a) > 0 and not editor.floor_at(editor.pieces,b):
		return start
	if a == b or (editor.asphalt.has(a) and not editor.crossings.has(a) and home.can_cross_room(selected,a,b)):
		return end
	var across_x := Vector2i(b.x,a.y)
	var across_z := Vector2i(a.x,b.y)
	var can_move_x := walking_step_allowed(a,across_x)
	var can_move_z := walking_step_allowed(a,across_z)
	if can_move_x and walking_step_allowed(across_x,b):
		return end
	if can_move_z and walking_step_allowed(across_z,b):
		return end
	if can_move_x:
		return Vector3(end.x,end.y,start.z)
	if can_move_z:
		return Vector3(start.x,end.y,end.z)
	return start

func walking_step_allowed(from: Vector2i, to: Vector2i) -> bool:
	return home.graph.street_allows(from,to) and home.can_cross_room(selected,from,to)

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
		_refresh_town_story()
	var basis := camera.global_basis
	var right := Vector3(basis.x.x, 0, basis.x.z).normalized()
	var depth := Vector3(basis.z.x, 0, basis.z.z).normalized()
	var units := zoom / get_viewport().get_visible_rect().size.y
	town_focus += (-right * change.x - depth * change.y) * units
	town_focus = _keep_on_island(town_focus,0)

func _look(change: Vector2) -> void:
	yaw = wrapf(yaw - change.x * 0.009, -PI, PI)
	pitch = clampf(pitch + change.y * 0.006, 0.04, 1.03)

func _manual_toy_kind() -> String:
	if view != View.PLAY or selected == null:
		return ""
	var routine = home.routines[selected]
	return str(editor.pieces.get(routine.slot.get("key"),[""])[0]) if routine.manual_toy else ""

func _add_toy_mix_in(kind: String) -> void:
	if _manual_toy_kind() == editor.Toys.SLIME and kind in editor.Toys.MIX_INS:
		var routine = home.routines[selected]
		if not routine.toy_contact:
			return
		if editor.add_slime_mix_in(routine.slot.key,kind):
			routine.toy_used = true
		else:
			routine.activity_error = "Could not save the slime mix-in."

func _end_manual_toy() -> void:
	if not _manual_toy_kind().is_empty():
		var routine = home.routines[selected]
		routine.finish(routine.toy_used)
		hud.show_toy_controls(false,false,false,view == View.PLAY)
	toy_pointer = -2

func _toy_pointer_input(event: InputEvent) -> bool:
	var routine = home.routines[selected]
	var pointer := -2
	var pressed := false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pointer = -1
		pressed = event.pressed
	elif event is InputEventScreenTouch:
		pointer = event.index
		pressed = event.pressed and not event.canceled
	if pointer != -2:
		var walking_zone: bool = pointer >= 0 and event.position.x < get_viewport().get_visible_rect().size.x*.34
		if pressed and routine.toy_contact and not walking_zone and toy_pointer == -2 and not hud.over_panel(event.position):
			toy_pointer = pointer
			toy_start = event.position
			routine.toy_pull = Vector2(0,.32)
			routine.toy_shape.y = maxf(.22,routine.toy_shape.y)
			routine.toy_used = true
			return true
		if not pressed and toy_pointer == pointer:
			toy_pointer = -2
			routine.toy_pull = Vector2.ZERO
			return true
		return false
	if (event is InputEventMouseMotion and toy_pointer == -1) or (event is InputEventScreenDrag and toy_pointer == event.index):
		var travel: Vector2 = (event.position-toy_start)/maxf(40.0,get_viewport().get_visible_rect().size.y*.12)
		routine.toy_pull = travel.limit_length()
		return true
	return false

func _clear_pointers() -> void:
	if not _manual_toy_kind().is_empty():
		home.routines[selected].toy_pull = Vector2.ZERO
	toy_pointer = -2
	_hide_loose_item_hint()
	if building:
		_cancel_build_gesture()
	build_finger = -1
	touches.clear()
	touch_buttons.clear()
	button_touch_starts.clear()
	scroll_pointer = -1
	touch_scroll = null
	hud.release_creator_input()
	tap_possible = false
	stick_pointer = -1
	look_pointer = -1
	stick = Vector2.ZERO
	mouse_button = MOUSE_BUTTON_NONE
	mouse_dragging = false
	mouse_panning = false
	hud.show_stick(false, Vector2.ZERO, Vector2.ZERO)

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		_release_controls()

func _release_controls() -> void:
	if hud == null or not is_node_ready():
		return
	slime_controls.reset_input()
	postcard.release_input()
	_clear_pointers()
	if arcade_games.visible:
		arcade_games.release_input()
	if salon.visible:
		salon.release_input()
	if custom_sign_editor.visible:
		custom_sign_editor.release_input()

func _input(event: InputEvent) -> void:
	if slime_controls.visible and is_instance_valid(slime_controls.bench):
		slime_controls.handle(event,camera)
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(movie_studio): return
	if hud != null and ((event is InputEventMouseButton and event.pressed)
			or (event is InputEventScreenTouch and event.pressed)
			or event is InputEventMagnifyGesture or event is InputEventPanGesture):
		_hide_loose_item_hint()
	if showcasing or hud == null or hud.wall_paint_popup.visible or hud.shag_colour_popup.visible:
		return
	if postcard.active:
		if postcard.handle(event):
			get_viewport().set_input_as_handled()
		return
	if poster_modal.visible:
		if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
			_close_poster()
			get_viewport().set_input_as_handled()
		elif event is InputEventScreenTouch:
			get_viewport().set_input_as_handled()
			if event.pressed and poster_close.get_global_rect().has_point(event.position):
				touch_buttons[event.index] = poster_close
			elif not event.pressed and touch_buttons.erase(event.index) and not event.canceled \
					and poster_close.get_global_rect().has_point(event.position):
				_close_poster()
		elif event is InputEventScreenDrag and not poster_close.get_global_rect().has_point(event.position):
			touch_buttons.erase(event.index)
		return
	if arcade_games.visible:
		if event.device == InputEvent.DEVICE_ID_EMULATION or arcade_games.handle_input(event):
			get_viewport().set_input_as_handled()
		return
	if sign_text_modal.visible:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			get_viewport().set_input_as_handled()
		elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
			sign_text_modal.hide()
			get_viewport().set_input_as_handled()
		elif event is InputEventScreenTouch:
			get_viewport().set_input_as_handled()
			if event.pressed:
				if sign_text_field.get_global_rect().has_point(event.position):
					HUD.focus_touch_field(sign_text_field)
				else:
					var button := hud.button_at(event.position,sign_text_modal)
					if button != null:
						touch_buttons[event.index] = button
			elif touch_buttons.has(event.index):
				var button: Button = touch_buttons[event.index]
				touch_buttons.erase(event.index)
				if not event.canceled and hud.button_at(event.position,sign_text_modal) == button:
					touch_buttons.clear()
					button.pressed.emit()
		elif event is InputEventScreenDrag:
			get_viewport().set_input_as_handled()
			if touch_buttons.has(event.index) and hud.button_at(event.position,sign_text_modal) != touch_buttons[event.index]:
				touch_buttons.erase(event.index)
		return
	if custom_sign_editor.visible:
		if event.device == InputEvent.DEVICE_ID_EMULATION or custom_sign_editor.handle_input(event):
			get_viewport().set_input_as_handled()
		return
	if salon.visible:
		if salon.colour_popup.visible:
			return
		if event.device == InputEvent.DEVICE_ID_EMULATION or _handle_resident_scroll(event,salon.panel) or salon.handle_input(event):
			get_viewport().set_input_as_handled()
		return
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion and (not touches.is_empty() or touch_build_preview != BuildPreview.NONE):
		return
	if hud.creator.visible and (hud.handle_creator_preview_input(event) or hud.handle_creator_slider_touch(event)):
		get_viewport().set_input_as_handled()
		return
	if _handle_resident_scroll(event,hud.resident_dialog_panel if hud.resident_dialog.visible else null):
		get_viewport().set_input_as_handled()
		return
	if hud.resident_dialog.visible:
		if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
			hud.close_resident_dialog()
			get_viewport().set_input_as_handled()
		elif event is InputEventScreenTouch:
			if not event.pressed or hud.resident_dialog_panel.get_global_rect().has_point(event.position):
				_touch(event)
			get_viewport().set_input_as_handled()
		elif event is InputEventScreenDrag:
			_drag(event)
			get_viewport().set_input_as_handled()
		elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_TAB:
			if hud.keep_resident_dialog_focus(event.shift_pressed):
				get_viewport().set_input_as_handled()
		elif event is InputEventMouseButton and not hud.resident_dialog_panel.get_global_rect().has_point(event.position):
			get_viewport().set_input_as_handled()
		return
	if hud.creator.visible:
		if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
			hud.close_appearance()
			get_viewport().set_input_as_handled()
		elif event is InputEventScreenTouch:
			if event.pressed and hud.creator_name.is_visible_in_tree() and hud.creator_name.get_global_rect().has_point(event.position):
				HUD.focus_touch_field(hud.creator_name)
			_touch(event)
			get_viewport().set_input_as_handled()
		elif event is InputEventScreenDrag:
			_drag(event)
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
		elif event is InputEventScreenDrag:
			_drag(event)
			get_viewport().set_input_as_handled()
		elif event is InputEventMouseButton and not _over_residents_ui(event.position):
			get_viewport().set_input_as_handled()
		return
	if hud.camera_menu.visible and ((event is InputEventScreenTouch and event.pressed)
			or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)):
		if not hud.over_camera_menu(event.position):
			hud.close_camera_menu()
			get_viewport().set_input_as_handled()
			return
	if not _manual_toy_kind().is_empty() and _toy_pointer_input(event):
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
	elif event is InputEventMagnifyGesture or event is InputEventPanGesture:
		if view not in [View.TOWN,View.FOLLOW] or hud.over_panel(event.position) or not touches.is_empty():
			return
		if event is InputEventMagnifyGesture and event.factor > 0.0:
			change_zoom(1.0 / event.factor)
			get_viewport().set_input_as_handled()
		elif event is InputEventPanGesture and absf(event.delta.y) > absf(event.delta.x):
			change_zoom(pow(HUD.ZOOM_STEP,-event.delta.y))
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and mouse_button != MOUSE_BUTTON_NONE:
		if event.position.distance_to(mouse_start) > 6:
			mouse_dragging = true
		if mouse_dragging:
			if _mouse_builds() and template.is_empty():
				_build_drag(mouse_start,event.position)
			elif view == View.PLAY:
				_look(event.relative)
			elif view == View.TOWN and mouse_button == MOUSE_BUTTON_MIDDLE:
				town_orbit_yaw = wrapf(town_orbit_yaw - event.relative.x * 0.009, -PI, PI)
				town_orbit_tilt = clampf(town_orbit_tilt + event.relative.y * 0.006, deg_to_rad(-25.0), deg_to_rad(45.0))
				editor.highlight(editor.NONE)
			else:
				_pan(event.relative)
	elif event is InputEventMouseMotion and building and not entrance_step.is_empty():
		if hud.over_panel(event.position):
			if editor.target != editor.NONE or build_preview_cell != null:
				_cancel_build_gesture()
		elif not entrance_panning:
			if entrance_step == "Door":
				_aim_entrance_door(event.position)
			else:
				_preview_entrance_path(event.position)
	elif event is InputEventMouseMotion and building and category == "Shape" and not template.is_empty():
		_preview_furnished(event.position)
	elif event is InputEventMouseMotion and building and template.is_empty() and venue_edit_mode.is_empty():
		if category in ["Move","Demolish"]:
			var key := editor.NONE if hud.over_panel(event.position) else editor.pick(camera,event.position,build_story)
			if not _can_target_build_piece(key):
				key = editor.NONE
			if category == "Move" and not editor.can_grab(key):
				key = editor.source_key
			editor.highlight(key)
		elif _placing_wall_decoration() or (category == "Walls" and editor.tool in editor.OPENINGS):
			if hud.over_panel(event.position):
				editor.reset_preview()
				hud.build_status.text = "Choose a solid wall" if _placing_wall_decoration() else "Choose a wall for the %s" % editor.tool.to_lower()
			else:
				_aim_build(event.position)
		elif finish_key == editor.NONE and not hud.over_panel(event.position) and (editor.filling or _painting_wall_face() or category in PIECE_CATEGORIES or _placing_rug()):
			_aim_build(event.position)
	elif event is InputEventMouseMotion:
		var item: Node3D
		if not building and view != View.DRESS and carried == null and not hud.over_panel(event.position):
			item = _loose_item_at(event.position)
		if item == null:
			_hide_loose_item_hint()
		else:
			_show_loose_item_hint(item,event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		if get_viewport().gui_get_focus_owner() is LineEdit and event.physical_keycode != KEY_ESCAPE:
			return
		match event.physical_keycode:
			KEY_F5:
				if not checkpoint_folder.is_empty():
					quick_save()
					get_viewport().set_input_as_handled()
			KEY_B:
				if not building and view == View.TOWN:
					_build_action("Build")
			KEY_E: interact()
			KEY_T:
				if view == View.PLAY and _manual_toy_kind().is_empty() and not hud.chat_panel.visible and _nearby_chat_guest() != null:
					_open_chat()
			KEY_ESCAPE:
				if hud.camera_menu.visible:
					hud.close_camera_menu()
					get_viewport().set_input_as_handled()
				elif not _manual_toy_kind().is_empty():
					_end_manual_toy()
					get_viewport().set_input_as_handled()
				elif carried != null:
					_end_pickup()
				elif hud.chat_panel.visible:
					hud.chat_panel.hide()
				elif not venue_edit_mode.is_empty():
					_finish_venue_edit("Returned to Build")
					get_viewport().set_input_as_handled()
				elif not room_assignment_type.is_empty():
					room_assignment_type = ""
					if category == "Shape":
						_show_shape_tools()
					else:
						hud.build_status.text = "Room assignment canceled"
				elif building and not entrance_step.is_empty():
					if entrance_step == "Path":
						_finish_entrance()
					get_viewport().set_input_as_handled()
				elif building and category == "Shape":
					_build_action("Cancel shape")
					get_viewport().set_input_as_handled()
				elif building and (category in BUILD_EDIT_MODES or not editor.tool.is_empty() or editor.filling \
						or selected_build_piece != editor.NONE or finish_key != editor.NONE or not template.is_empty()):
					_clear_build_tool()
					get_viewport().set_input_as_handled()
				elif (hud.light_panel.visible or hud.tree_light_panel.visible or hud.bed_panel.visible or hud.fridge_panel.visible or hud.plush_panel.visible or hud.orange_tree_panel.visible or hud.amenity_panel.visible
						or hud.grocery_panel.visible or hud.stand_panel.visible or hud.facility_panel.visible):
					_close_furniture()
				elif hud.activity_page.is_visible_in_tree():
					hud.show_activity_page(false)
				elif hud.type_panel.visible:
					_show_structure_picker(false)
				elif building:
					_build_action("Done")
				elif view == View.TOWN and not checkpoint_folder.is_empty():
					game_menu_requested.emit()
					get_viewport().set_input_as_handled()
				else:
					set_view(previous_view if view == View.DRESS else View.TOWN)

func _handle_resident_scroll(event: InputEvent, scope: Control) -> bool:
	if event is InputEventPanGesture:
		var scroll := hud.picker_scroll_at(event.position,scope)
		if scroll != null:
			scroll.get_v_scroll_bar().value += event.delta.y*HUD.RESIDENT_ROW_HEIGHT
			return true
	if event is InputEventScreenTouch:
		if event.pressed and scroll_pointer == -1:
			hud.focus_picker_search(event.position,scope)
			touch_scroll = hud.picker_scroll_at(event.position,scope)
			if touch_scroll != null:
				scroll_pointer = event.index
				scroll_touch_start = event.position
				scroll_dragging = false
		elif not event.pressed and event.index == scroll_pointer:
			scroll_pointer = -1
			touch_scroll = null
	elif event is InputEventScreenDrag and event.index == scroll_pointer:
		if not is_instance_valid(touch_scroll) or not touch_scroll.is_visible_in_tree():
			return true
		var distance: Vector2 = event.position - scroll_touch_start
		if scroll_dragging:
			touch_scroll.get_v_scroll_bar().value -= event.relative.y
		elif distance.length() > 8.0:
			scroll_dragging = true
			touch_buttons.erase(event.index)
			button_touch_starts.erase(event.index)
			if salon.visible:
				salon.release_input()
			touch_scroll.get_v_scroll_bar().value -= distance.y
		return true
	return false

func _over_residents_ui(at: Vector2) -> bool:
	return hud.residents_window.get_global_rect().has_point(at) or hud.roster.get_global_rect().has_point(at)

func _ground(at: Vector2) -> Vector3:
	return Plane(Vector3.UP,.06+maxi(0,_view_story())*editor.STORY_HEIGHT).intersects_ray(camera.project_ray_origin(at),camera.project_ray_normal(at))

func _begin_build(at: Vector2) -> void:
	if not venue_edit_mode.is_empty():
		return
	_close_furniture(true)
	if not entrance_step.is_empty():
		if not entrance_panning:
			if entrance_step == "Door":
				_aim_entrance_door(at)
			else:
				_preview_entrance_path(at)
		return
	if category == "Shape" and room_assignment_type.is_empty():
		if template.is_empty():
			last_shape_stroke = Rect2i()
			_shape_stroke(at,at,true,false)
		else:
			_preview_furnished(at)
		return
	if category in ["Pan","Eyedropper"] or not template.is_empty() or not room_assignment_type.is_empty():
		return
	if finish_key != editor.NONE:
		finish_key = editor.NONE
	editor.cancel()
	_show_build_tools()
	pressed_piece = editor.pick(camera,at,build_story)
	if category == "Floor" and editor.tool in editor.OUTDOOR_SURFACES:
		pressed_piece = editor.NONE
	if _placing_rug() and pressed_piece.w != editor.RUG_LAYER:
		pressed_piece = editor.NONE
	if pressed_piece != editor.NONE and not _can_target_build_piece(pressed_piece):
		pressed_piece = editor.NONE
		_show_blocked_build_pick(at)
		return
	if category == "Move":
		_grab_build_piece(at)
	elif category == "Demolish":
		editor.mark_for_deletion(pressed_piece)
	elif category == "Street" and editor.tool == "Road":
		editor.start_road(_ground(at))
	else:
		_aim_build(at)
	_refresh_build_rotation()
	hud.build_status.text = _build_browse_hint() if editor.tool.is_empty() and category not in BUILD_EDIT_MODES else editor.status

func _grab_build_piece(at: Vector2, keep_tool := false) -> void:
	editor.grab(pressed_piece,keep_tool)
	if editor.moving and not editor.is_resizable_edge(pressed_piece):
		var anchor: Vector3 = editor.nodes[pressed_piece].position
		if pressed_piece.w == editor.RUG_LAYER or editor.tool == Facilities.SPA_TUB:
			anchor = editor.center(Vector2i(pressed_piece.y,pressed_piece.z))
		grab_offset = anchor - _ground(at)
		grab_offset.y = 0

func _dragging_selected_piece() -> bool:
	return category not in BUILD_EDIT_MODES and pressed_piece == selected_build_piece \
		and editor.can_grab(pressed_piece) and not editor.is_resizable_edge(pressed_piece) and _can_edit_piece(pressed_piece)

func _placing_wall_decoration() -> bool:
	return category == "Walls" and editor.tool in editor.SOLID_WALL_DECOR + editor.Cottage.LIGHTS

func _placing_rug() -> bool:
	return category == "Floor" and editor.tool in Facilities.RUG_STYLES

func _painting_exterior() -> bool:
	return category == "Walls" and hud.catalog_area == "Exterior" and editor.is_wall_finish(editor.tool)

func _painting_wall_face(key := Vector4i(-1,0,0,0)) -> bool:
	return category == "Walls" and editor.is_wall_finish(editor.tool) and (editor.tool == editor.BLACK_WALL
		or editor.is_custom_wall_paint(editor.tool) or editor.filling or editor.tool == sampled_tool
		or _painting_exterior() or editor.pieces.get(key,[""])[0] in editor.WINDOWS)

func _aim_build(at: Vector2) -> void:
	if editor.tool.is_empty() or not room_assignment_type.is_empty():
		return
	if not editor.moving and (category in PIECE_CATEGORIES or _placing_rug()) and not editor.style_family(editor.tool).is_empty():
		var key := editor.pick(camera,at,build_story)
		if editor.can_replace_style(key,editor.tool) and _can_edit_piece(key):
			editor.reset_preview()
			editor.highlight(key)
			editor.status = "Tap to replace with " + editor.tool
			hud.build_status.text = editor.status
			return
		editor.highlight(selected_build_piece)
	if editor.tool in Facilities.COUNTERTOP_FIXTURES + [Facilities.FERN] + Facilities.LIGHTS + editor.Toys.ITEMS:
		_aim_countertop(at)
	elif editor.is_wall_decoration(editor.tool):
		var key := editor.pick(camera,at,build_story,editor.moving)
		var toward_camera := -camera.project_ray_normal(at) if category == "Signs" or _placing_wall_decoration() else Vector3.ZERO
		if editor.is_wall_layer(key):
			editor.reset_preview()
			editor.aim_wall_decor(key,toward_camera)
		else:
			editor.aim(_ground(at),toward_camera)
	elif _painting_exterior():
		editor.reset_preview()
		var key := editor.pick(camera,at,build_story)
		if key.w in [4,5]:
			key.w -= 2
		var face := editor.exterior_side(key) if editor.is_paintable_wall(key) else 0
		if face == 0:
			editor.status = "Choose an exterior wall or window"
		else:
			var outward := (Vector3.RIGHT if key.w == 2 else Vector3.BACK) * face
			if editor.filling:
				editor.preview_fill(key,outward)
			else:
				editor.aim_wall_paint(key,outward)
	elif category == "Walls" and (editor.filling or editor.is_wall_finish(editor.tool) or editor.tool in editor.OPENINGS + editor.FARM_EDGES):
		var key := editor.pick(camera,at,build_story)
		if editor.tool in editor.FARM_EDGES and editor.pieces.get(key,[""])[0] in editor.FARM_EDGES:
			editor.aim_farm_edge(key)
		elif editor.filling and editor.is_wall_layer(key):
			editor.reset_preview()
			editor.preview_fill(key,-camera.project_ray_normal(at))
		elif _painting_wall_face(key) and editor.is_wall_layer(key):
			editor.aim_wall_paint(key,-camera.project_ray_normal(at))
		elif editor.tool in editor.OPENINGS and editor.can_place_opening(key):
			editor.reset_preview()
			editor.aim_opening(key)
		else:
			editor.aim(_ground(at))
	else:
		editor.aim(_ground(at))
	if not editor.moving and editor.target.w in [1,editor.RUG_LAYER,editor.CEILING_LAYER,editor.COUNTERTOP_LAYER]:
		var picked := editor.pick(camera,at,build_story)
		if picked != editor.NONE and not _can_target_build_piece(picked):
			editor.block_footprint("%s is outside the current build area" % editor.pieces[picked][0])
	hud.build_status.text = editor.status

func _show_blocked_build_pick(at: Vector2) -> void:
	if category in PIECE_CATEGORIES or _placing_rug():
		_aim_build(at)
		if editor.blocked_footprint:
			return
	editor.reset_preview()
	hud.build_status.text = "Edit inside the selected structure"

func _aim_countertop(at: Vector2, ground_offset := Vector3.ZERO) -> void:
	var key := editor.pick(camera,at,build_story,editor.moving,true)
	if key.w == editor.COUNTERTOP_LAYER:
		key -= editor.COUNTERTOP_OFFSET
	if key.w == 1 and editor.supports_surface_item(editor.pieces.get(key,[""])[0],editor.tool):
		editor.aim(editor.center(Vector2i(key.y,key.z)))
	else:
		editor.aim(_ground(at)+ground_offset)

func _move_to(start: Vector2, at: Vector2) -> void:
	editor.clear(editor.selected_access)
	if not editor.moving:
		_grab_build_piece(start,true)
	if editor.is_resizable_edge(editor.source_key):
		editor.preview_wall_resize(_ground(at)-_ground(start))
		return
	if editor.source_key.w == editor.COUNTERTOP_LAYER or editor.tool == Facilities.FERN:
		_aim_countertop(at)
	elif editor.tool in Facilities.LIGHTS:
		_aim_countertop(at,grab_offset)
	elif (editor.tool in editor.SOLID_WALL_DECOR + editor.Cottage.LIGHTS or editor.EntranceSigns.placards.has(editor.tool)
			or (editor.Signs.designs.has(editor.tool) and editor.is_wall_decoration(editor.tool))):
		_aim_build(at)
	else:
		editor.aim(_ground(at)+grab_offset)

func _drop_build_piece(start: Vector2, at: Vector2) -> void:
	_move_to(start,at)
	_commit_move_preview()

func _commit_move_preview() -> void:
	var destination := editor.target
	editor.commit()
	if editor.moving:
		var feedback := editor.status
		editor.cancel()
		editor.status = feedback
	elif category != "Move":
		selected_build_piece = destination if editor.can_grab(destination) else editor.NONE
	if category != "Move":
		editor.highlight(selected_build_piece)
		editor.show_selected_access(selected_build_piece)
	_refresh_build_rotation()
	hud.show_rug_size(category)
	hud.build_status.text = editor.status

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
	if editor.tool in editor.OUTDOOR_SURFACES or category == "Signs" or not structure_id.is_empty() or structure_type not in Facilities.TYPES:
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

func _activate_sampled_tool() -> bool:
	if sampled_tool.is_empty():
		return false
	for tool_category: String in editor.CATALOG:
		if tool_category == "Required" or not _build_tool_available(sampled_tool,build_options(tool_category)):
			continue
		hud.reset_catalog_browse()
		_build_action(tool_category)
		if editor.tool != sampled_tool:
			_build_action(sampled_tool,false)
		hud.reveal_catalog_tool(sampled_tool)
		if sampled_piece.is_empty():
			hud.build_status.text = "Sampled %s · Tap a %s to apply" % [
				sampled_tool,"wall face" if tool_category == "Walls" else "floor tile"]
		else:
			editor.turns = sampled_piece[1]
			if sampled_tool in Facilities.RUG_STYLES:
				editor.rug_dimensions = editor.rug_size(sampled_piece)
				if sampled_tool == Facilities.SHAG_RUG:
					editor.shag_colour = editor.rug_colour(sampled_piece)
				hud.show_rug_size(category)
			if sampled_tool in editor.Signs.CUSTOM and sampled_piece.size() == 3:
				editor.custom_sign_copy = sampled_piece[2].duplicate(true)
			hud.build_status.text = "Sampled %s · Tap to place another" % sampled_tool
		return true
	return false

func _sample_build_tool(at: Vector2) -> void:
	var key := editor.pick(camera,at,build_story)
	var item: Array = editor.pieces.get(key,[""])
	var is_piece: bool = key.w in [1,4,5,editor.COUNTERTOP_LAYER,editor.RUG_LAYER,editor.CEILING_LAYER] and (
		item[0] in editor.TOOLS or editor.EntranceSigns.designs.has(item[0]) or editor.EntranceSigns.placards.has(item[0]))
	var tool: String = item[0] if is_piece else editor.sample_finish(key,-camera.project_ray_normal(at))
	if tool == editor.LONG_SCOOTER_RAMP:
		tool = editor.SCOOTER_RAMP
	if tool.is_empty():
		hud.build_status.text = "Choose a finish, furnishing or decoration"
		return
	sampled_tool = tool
	sampled_piece = item.duplicate(true) if is_piece else []
	if key.w == editor.COUNTERTOP_LAYER and is_piece:
		var support: Array = editor.pieces.get(key-editor.COUNTERTOP_OFFSET,["",0])
		sampled_piece[1] = posmod(item[1]-support[1],4)
	elif is_piece and editor.is_wall_decoration(tool):
		sampled_piece[1] = 0
	if not _activate_sampled_tool():
		_build_action("Eyedropper")
		hud.build_status.text = "Sampled %s · Open a compatible structure to reuse it" % tool

func _finish_placement(at: Vector2, dragged: bool, by_touch := false) -> void:
	var start := mouse_start if _mouse_builds() else tap_start
	if hud.over_panel(at):
		_cancel_build_gesture()
		if category == "Shape":
			return
		hud.show_rug_size(category)
		return
	if not entrance_step.is_empty():
		_place_entrance(at)
		return
	if not venue_edit_mode.is_empty():
		if not dragged:
			var point := _ground(at)
			_venue_edit_at(editor.cell_at(point),point)
		return
	if category == "Eyedropper":
		if not dragged:
			_sample_build_tool(at)
		return
	if not room_assignment_type.is_empty():
		if not dragged:
			var previous := structure_id
			var previous_sites := editor.structures
			var cell := editor.cell_at(_ground(at))
			if home.graph.structure_id(cell) != structure_id:
				structure_id = ""
			var id := editor.assign_room_type(room_assignment_type,cell)
			if id.is_empty():
				structure_id = previous
				hud.build_status.text = editor.status
			else:
				var type := room_assignment_type
				use_structure(type,id,not is_same(editor.structures,previous_sites))
				hud.build_status.text = "Room type set to " + type
		return
	if not template.is_empty():
		if dragged:
			_cancel_build_gesture()
			return
		var apartments := template == editor.APARTMENTS
		var guide := {}
		var id := editor.structure_template(editor.cell_at(_ground(at)),template,true,template_turn,guide)
		if not id.is_empty():
			use_structure(home.facility_type(id),id,true)
			if apartments and not home.graph.room_has_access(home.graph.structure_rooms[id]):
				entrance_doorways = {}
				doorstep = guide.path[0]
				entrance_step = "Path"
				entrance_panning = false
				_show_entrance_step()
		else:
			var failure := editor.status
			_preview_furnished(at)
			_show_shape_tools(failure)
		return
	if category == "Shape":
		_shape_stroke(start if dragged else at,at,not dragged,true)
		return
	if dragged and ((category == "Move" and editor.moving) or _dragging_selected_piece()):
		if by_touch and touch_layout:
			_move_to(start,at)
			touch_build_preview = BuildPreview.MOVE
			_show_touch_build_review()
		else:
			_drop_build_piece(start,at)
		return
	var released_piece := editor.NONE
	var painting_path := category == "Floor" and editor.tool in editor.OUTDOOR_SURFACES
	if not dragged and category != "Pan" and not painting_path and (_has_edit_scope() or pressed_piece != editor.NONE):
		released_piece = editor.pick(camera,at,build_story)
		if released_piece != editor.NONE and not _can_target_build_piece(released_piece):
			editor.cancel()
			selected_build_piece = editor.NONE
			_show_blocked_build_pick(at)
			return
	if not dragged and category not in BUILD_EDIT_MODES:
		var placing_over_rug := released_piece.w == editor.RUG_LAYER and category in PIECE_CATEGORIES and not editor.tool.is_empty()
		selected_build_piece = released_piece if released_piece == pressed_piece and editor.can_grab(released_piece) \
			and not placing_over_rug and not editor.is_resizable_edge(released_piece) \
			and (not _has_edit_scope() or _can_edit_piece(released_piece)) else editor.NONE
		_refresh_build_rotation()
	if not dragged and category == "Signs" and editor.custom_sign_copy.is_empty() and pressed_piece != editor.NONE \
			and released_piece == pressed_piece:
		var picked_name: String = editor.pieces[pressed_piece][0]
		var replacing_placard: bool = editor.target == pressed_piece and picked_name != editor.tool \
			and editor.EntranceSigns.placards.has(picked_name) and editor.EntranceSigns.placards.has(editor.tool)
		if _open_custom_sign(pressed_piece) or (not replacing_placard and not editor.can_replace_style(pressed_piece,editor.tool) and _open_sign_text(pressed_piece)):
			return
	if not dragged and category not in BUILD_EDIT_MODES and editor.tool.is_empty() \
			and released_piece == pressed_piece and (_open_poster(released_piece) or _open_custom_sign(released_piece) or _open_light(released_piece)):
		return
	if not dragged and category not in BUILD_EDIT_MODES and selected_build_piece != editor.NONE \
			and not editor.can_replace_style(selected_build_piece,editor.tool) and _open_shag_colour(selected_build_piece):
		_show_selected_build_piece()
		return
	if not dragged and structure_type == Facilities.OUTDOORS and category not in BUILD_EDIT_MODES \
			and not (category == "Signs" and (editor.tool in editor.Signs.CUSTOM or editor.EntranceSigns.placards.has(editor.tool))):
		if home.graph.unreachable_fixtures.has(selected_build_piece):
			_show_selected_build_piece()
			return
		if editor.tool.is_empty():
			var owner := structure_under_pointer(at)
			if editor.structures.has(owner) and editor.pieces.get(released_piece,[""])[0] in Facilities.BEDS:
				use_structure(home.facility_type(owner),owner,false,-1,true)
			if not _open_bed_picker(released_piece) and not _edit_structure(owner):
				_show_selected_build_piece()
			return
		if not structure_under_pointer(at).is_empty():
			editor.cancel()
			hud.build_status.text = "Select the item again or choose Done to open a building."
			return
	if category == "Pan":
		return
	if (category == "Street" and editor.tool == "Road") or (category == "Outdoors" and (
			editor.tool == "Water" or (dragged and editor.tool in editor.Landscape.WILDFLOWERS))) \
			or (category in ["Required","Facilities"] and editor.tool == Facilities.WARM_POOL):
		if editor.tool == "Road":
			editor.extend_road(_ground(at))
		else:
			editor.paint_area(_ground(start),_ground(at))
		_commit_build(start)
	elif category == "Move":
		if editor.moving and not editor.is_resizable_edge(editor.source_key):
			editor.show_selected_access(editor.source_key)
			editor.status = "Drag to move, or choose Rotate."
	elif category == "Demolish":
		if dragged:
			editor.preview_demolition(_ground(start),_ground(at),_can_demolish_piece)
			if by_touch and touch_layout and not editor.deletion.is_empty():
				touch_build_preview = BuildPreview.DEMOLISH
				_show_touch_build_review()
				return
		editor.demolish_stroke(_can_demolish_piece)
	elif dragged and _placing_rug():
		_build_drag(start,at)
		if editor.target != editor.NONE:
			_commit_build(start)
	elif not editor.tool.is_empty() and (editor.filling or _painting_exterior() or (not dragged and _painting_wall_face(released_piece) and editor.is_wall_layer(released_piece))):
		_aim_build(at)
		_commit_build(at)
	elif released_piece == pressed_piece and editor.can_replace_style(released_piece,editor.tool):
		editor.replace_style(released_piece,editor.tool)
	elif released_piece != editor.NONE and released_piece == pressed_piece and (_open_stand(pressed_piece) or _open_bed_picker(pressed_piece) or _open_grocery(pressed_piece) or _open_fridge(pressed_piece)):
		editor.show_selected_access(selected_build_piece)
		return
	elif editor.tool.is_empty():
		_show_selected_build_piece()
		return
	elif not dragged and selected_build_piece != editor.NONE \
			and editor.target.w not in [editor.COUNTERTOP_LAYER,editor.CEILING_LAYER] and not editor.is_wall_decoration(editor.tool):
		_show_selected_build_piece()
	elif category == "Floor" and not dragged and editor.tool == sampled_tool and sampled_piece.is_empty():
		_aim_build(at)
		_commit_build(at)
	elif category == "Floor" and not dragged and editor.target.x >= 0 and editor.pieces.has(editor.target) and editor.pieces[editor.target][0] in editor.FLOOR_FINISHES and editor.tool in editor.FLOOR_FINISHES:
		finish_key = editor.target
		editor.reset_preview()
		editor.highlight(finish_key)
		hud.catalog_all_items = false
		hud.show_tools(category,editor.FLOOR_FINISHES,editor.pieces[finish_key][0])
		editor.status = "Choose flooring for this square"
	elif not dragged or category in PIECE_CATEGORIES or _placing_wall_decoration() or not editor.stroke.is_empty():
		if category in PIECE_CATEGORIES or _placing_wall_decoration() or _placing_rug():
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

func _show_selected_build_piece() -> void:
	if selected_build_piece != editor.NONE:
		editor.highlight(selected_build_piece)
		editor.show_selected_access(selected_build_piece)
		if not editor.blocked_footprint:
			editor.reset_preview()
			editor.status = "Drag to move, or choose Rotate." if _can_edit_piece(selected_build_piece) else "Open the venue to edit this piece"
		hud.build_status.text = editor.status

func _build_drag(start: Vector2, end: Vector2) -> void:
	if not entrance_step.is_empty():
		if hud.over_panel(end):
			_cancel_build_gesture()
		elif entrance_step == "Path":
			_preview_entrance_path(end)
		return
	if category == "Eyedropper" or not room_assignment_type.is_empty() or not venue_edit_mode.is_empty():
		return
	if category == "Shape":
		if hud.over_panel(end):
			shape_draft.display(shape_draft.tiles)
		else:
			_shape_stroke(start,end,false,false)
		return
	if category == "Demolish" and not hud.over_panel(end):
		editor.preview_demolition(_ground(start),_ground(end),_can_demolish_piece)
	elif hud.over_panel(end):
		if editor.tool != "Road" or category != "Outdoors":
			editor.cancel()
	elif (category == "Move" and editor.moving) or _dragging_selected_piece():
		_move_to(start,end)
		_refresh_build_rotation()
	elif editor.tool.is_empty():
		return
	elif category == "Street" and editor.tool == "Road":
		editor.extend_road(_ground(end))
	elif (category == "Outdoors" and editor.tool in ["Water"] + editor.Landscape.WILDFLOWERS) \
			or (category in ["Required","Facilities"] and editor.tool == Facilities.WARM_POOL):
		editor.paint_area(_ground(start),_ground(end))
	elif _placing_rug():
		editor.highlight(editor.NONE)
		editor.preview_rug_drag(_ground(start),_ground(end))
	elif editor.filling or _painting_exterior() or category in PIECE_CATEGORIES or _placing_wall_decoration():
		_aim_build(end)
	elif category == "Walls" and (editor.is_wall_finish(editor.tool) or editor.tool in editor.FENCES):
		var finishes: Array = Facilities.TYPES.get(structure_type,{}).get("finish",["Oak floor","Wall"])
		var floor_finish: String = "" if structure_type in Facilities.OUTDOOR_VENUES else finishes[0]
		editor.draw_wall_run(_ground(start),_ground(end),floor_finish)
	elif category == "Floor":
		editor.paint_area(_ground(start),_ground(end))
	if _placing_rug():
		hud.show_rug_size(category)
	hud.build_status.text = editor.status

func _mouse_builds() -> bool:
	return building and not mouse_panning and (mouse_button == MOUSE_BUTTON_LEFT or (
		mouse_button == MOUSE_BUTTON_RIGHT and category == "Shape" and not _build_panning()
		and template.is_empty() and room_assignment_type.is_empty() and venue_edit_mode.is_empty()))

func _mouse_button(event: InputEventMouseButton) -> void:
	if not touches.is_empty():
		return
	if not event.pressed:
		if mouse_button == event.button_index:
			var build_gesture := _mouse_builds()
			if build_gesture:
				if event.canceled:
					_cancel_build_gesture()
				else:
					_finish_placement(event.position,mouse_dragging)
			elif not building and not event.canceled and not mouse_dragging and mouse_button == MOUSE_BUTTON_LEFT and not hud.over_panel(event.position):
				_select_at(event.position)
			mouse_button = MOUSE_BUTTON_NONE
			mouse_panning = false
			if event.button_index == MOUSE_BUTTON_RIGHT and not build_gesture and not event.canceled and not mouse_dragging \
					and event.position.distance_to(mouse_start) <= 6 and not hud.over_panel(event.position):
				_rotate_at(event.position)
		return
	if hud.over_panel(event.position) or view == View.DRESS:
		return
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			if view != View.PLAY:
				change_zoom(HUD.ZOOM_STEP if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / HUD.ZOOM_STEP)
		MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_RIGHT:
			if mouse_panning:
				return
			if event.button_index == MOUSE_BUTTON_RIGHT and mouse_button == MOUSE_BUTTON_LEFT:
				_rotate_at(event.position)
				get_viewport().set_input_as_handled()
				return
			mouse_panning = building and event.button_index == MOUSE_BUTTON_LEFT and (event.shift_pressed or _build_panning())
			if touch_build_preview != BuildPreview.NONE and not mouse_panning:
				_cancel_touch_build()
			mouse_button = event.button_index
			mouse_start = event.position
			if _mouse_builds():
				_begin_build(event.position)
			mouse_dragging = false

func _rotate_at(at: Vector2) -> void:
	if not building:
		return
	if not template.is_empty():
		build_preview_cell = editor.cell_at(_ground(at))
		_rotate_furnished()
		return
	if category == "Move" or editor.moving:
		if not editor.moving and mouse_button != MOUSE_BUTTON_LEFT:
			var key := editor.pick(camera,at,build_story)
			if not _can_edit_piece(key):
				return
			editor.grab(key)
	elif mouse_button == MOUSE_BUTTON_LEFT or not _can_rotate_selected_piece():
		if editor.tool.is_empty() or editor.tool == "Crosswalk" \
				or not (category in PIECE_CATEGORIES or _placing_wall_decoration() or _placing_rug()):
			return
		if editor.tool != "Road" or mouse_button != MOUSE_BUTTON_LEFT:
			_aim_build(at)
	_build_action("Rotate")

func _can_rotate_selected_piece() -> bool:
	return editor.can_grab(selected_build_piece) and not editor.is_resizable_edge(selected_build_piece) \
		and _can_edit_piece(selected_build_piece)

func _refresh_build_rotation() -> void:
	if editor.moving or category == "Move":
		hud.edit_buttons["Rotate"].disabled = not editor.moving or editor.is_resizable_edge(editor.source_key)
	elif _can_rotate_selected_piece():
		hud.edit_buttons["Rotate"].disabled = false

func _rotate_build_piece() -> void:
	var aiming := build_finger != -1 or mouse_button == MOUSE_BUTTON_LEFT or touch_build_preview == BuildPreview.MOVE
	if editor.moving:
		if editor.is_resizable_edge(editor.source_key):
			return
		if aiming:
			editor.rotate_piece()
		else:
			editor.rotate_in_place()
	elif not aiming and _can_rotate_selected_piece():
		editor.grab(selected_build_piece,true)
		editor.rotate_in_place()
		selected_build_piece = editor.source_key
		var feedback := editor.status
		editor.cancel()
		editor.highlight(selected_build_piece)
		editor.show_selected_access(selected_build_piece)
		editor.status = feedback
	elif not editor.tool.is_empty() and ((category in PIECE_CATEGORIES and editor.tool != "Crosswalk") \
			or _placing_rug() or editor.tool in editor.SOLID_WALL_DECOR):
		editor.rotate_piece()
	else:
		return
	hud.show_rug_size(category)
	if touch_build_preview != BuildPreview.NONE:
		_show_touch_build_review()
	else:
		hud.build_status.text = editor.status

func _show_touch_build_review() -> void:
	if touch_build_preview == BuildPreview.MOVE:
		var valid := editor.moving and (editor.target != editor.NONE or not editor.room_resize_plan.is_empty() \
			or not editor.stroke.is_empty() or not editor.deletion.is_empty())
		hud.show_build_review("Place",valid)
	else:
		hud.show_build_review("Demolish %d" % editor.deletion.size())
	hud.build_status.text = editor.status

func _confirm_touch_build() -> void:
	if touch_build_preview == BuildPreview.NONE or hud.build_confirm.disabled:
		return
	var preview := touch_build_preview
	touch_build_preview = BuildPreview.NONE
	hud.show_build_review()
	if preview == BuildPreview.MOVE:
		_commit_move_preview()
	else:
		editor.demolish_stroke(_can_demolish_piece)
		hud.build_status.text = editor.status

func _cancel_touch_build() -> void:
	build_finger = -1
	tap_possible = false
	_cancel_build_gesture()
	hud.show_rug_size(category)

func _touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		if hud.creator.visible and not hud.creator.get_global_rect().has_point(event.position):
			return
		if hud.over_panel(event.position):
			var button := hud.button_at(event.position)
			if button != null:
				touch_buttons[event.index] = button
				button_touch_starts[event.index] = event.position
			return
		if view == View.DRESS or mouse_button != MOUSE_BUTTON_NONE or touches.size() >= 2:
			return
		if view == View.PLAY:
			var toy_contact: bool = not _manual_toy_kind().is_empty() and home.routines[selected].toy_contact
			var walk_width := .34 if toy_contact else .5
			if event.position.x < get_viewport().get_visible_rect().size.x * walk_width:
				if stick_pointer != -1:
					return
				stick_pointer = event.index
				stick_origin = event.position
				hud.show_stick(true, stick_origin, Vector2.ZERO)
			else:
				if look_pointer != -1:
					return
				look_pointer = event.index
			tap_possible = touches.is_empty()
			touches[event.index] = event.position
		else:
			touches[event.index] = event.position
			if building and touches.size() > 1:
				_cancel_touch_build()
			tap_possible = touches.size() == 1
			tap_start = event.position
			if building and tap_possible and not _build_panning() and touch_build_preview == BuildPreview.NONE:
				build_finger = event.index
				if template.is_empty():
					_begin_build(event.position)
	elif touch_buttons.has(event.index):
		var button: Button = touch_buttons[event.index]
		touch_buttons.erase(event.index)
		var start: Vector2 = button_touch_starts.get(event.index,event.position)
		button_touch_starts.erase(event.index)
		if not event.canceled and start.distance_to(event.position) <= 12.0 \
				and is_instance_valid(button) and hud.button_at(event.position) == button:
			if building and button != hud.edit_buttons["Rotate"]:
				if build_finger != -1 or _mouse_builds():
					_cancel_touch_build()
					mouse_button = MOUSE_BUTTON_NONE
			button.pressed.emit()
	else:
		button_touch_starts.erase(event.index)
		if touches.has(event.index):
			var finishing_build := building and event.index == build_finger
			var tap := tap_possible and tap_start.distance_to(event.position) <= 8.0
			if view == View.PLAY:
				tap = tap_possible and event.position.distance_to(touches[event.index]) <= 8.0
			touches.erase(event.index)
			tap_possible = false
			if finishing_build:
				build_finger = -1
				if event.canceled:
					_cancel_touch_build()
					return
				if not template.is_empty() and tap and not hud.over_panel(event.position) \
						and build_preview_cell != editor.cell_at(_ground(event.position)):
					_preview_furnished(event.position)
				else:
					_finish_placement(event.position,not tap,true)
			elif not building and not event.canceled and tap and not hud.over_panel(event.position):
				_select_at(event.position)
		if event.index == stick_pointer:
			stick_pointer = -1
			stick = Vector2.ZERO
			hud.show_stick(false, Vector2.ZERO, Vector2.ZERO)
		if event.index == look_pointer:
			look_pointer = -1

func _drag(event: InputEventScreenDrag) -> void:
	if touch_buttons.has(event.index):
		var start: Vector2 = button_touch_starts.get(event.index,event.position)
		if start.distance_to(event.position) > 12.0 or hud.button_at(event.position) != touch_buttons[event.index]:
			touch_buttons.erase(event.index)
			button_touch_starts.erase(event.index)
		return
	if view == View.PLAY and touches.has(event.index) and event.position.distance_to(touches[event.index]) > 8.0:
		tap_possible = false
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
			var old_gap := previous.distance_to(touches[other])
			var new_gap := event.position.distance_to(touches[other])
			_pan(event.relative * 0.5)
			if old_gap > 12.0 and new_gap > 12.0:
				change_zoom(old_gap / new_gap)
		elif touches.size() == 1 and (not tap_possible or event.position.distance_to(tap_start) > 8.0):
			tap_possible = false
			if not building or _build_panning() or not template.is_empty() or touch_build_preview != BuildPreview.NONE:
				_pan(event.relative)
			elif event.index == build_finger:
				_build_drag(tap_start,event.position)

func _build_panning() -> bool:
	return category == "Pan" or (category == "Shape" and shape_draft.panning) or (not entrance_step.is_empty() and entrance_panning)

func _cancel_build_gesture() -> void:
	editor.cancel()
	touch_build_preview = BuildPreview.NONE
	hud.show_build_review()
	_refresh_build_rotation()
	if entrance_step == "Path" and build_preview_cell != null:
		build_preview_cell = null
		shape_draft.display(shape_draft.tiles)
	if category == "Shape":
		if template.is_empty():
			shape_draft.display(shape_draft.tiles)
		else:
			build_preview_cell = null
			shape_draft.mesh = null
		_show_shape_tools()

func _refresh_christmas_catalog() -> void:
	if not building:
		return
	_refresh_build_catalog_options()
	if category == "Christmas" and not editor.christmas_season:
		_build_action("Outdoors" if structure_type == Facilities.OUTDOORS else "Floor")
	else:
		_show_build_tools()

func _refresh_christmas_parcel() -> void:
	christmas_parcel.hide()
	christmas_marker.hide()
	if editor.christmas_unlocked:
		return
	var saved_shop: String = wardrobe.get_value("christmas_2026","shop",wardrobe.get_value("christmas_2026","mall",""))
	var first := ""
	for id: String in [saved_shop] + editor.structures.keys():
		if home.facility_type(id) != Facilities.CLOTHES_SHOP:
			continue
		var shop = home.graph.structure_rooms.get(id)
		if shop != null and editor.venue_gaps(id).is_empty() and home.graph.room_problem(shop,Facilities.CLOTHES_SHOP).is_empty():
			first = id
			break
	if first.is_empty():
		return
	if saved_shop != first:
		wardrobe.set_value("christmas_2026","shop",first)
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
	opening_parcel = christmas_parcel.duplicate() as Node3D
	opening_parcel.name = "OpeningChristmasParcel"
	add_child(opening_parcel)
	var lid := opening_parcel.get_node("Lid") as Node3D
	if view == View.PLAY and selected != null:
		selected.reach_for_handle(lid,.59)
	var lift := opening_parcel.create_tween().set_parallel()
	lift.tween_property(lid,"position",Vector3(.14,.89,0),.35).set_delay(.14)
	lift.tween_property(lid,"rotation:z",-.57,.35).set_delay(.14)
	lift.tween_callback(func(): christmas_notice = 6.0).set_delay(.48)
	var ribbons := Node3D.new()
	opening_parcel.add_child(ribbons)
	ribbons.position.y = .52
	var opening := opening_parcel.create_tween().set_parallel()
	for i in range(10):
		var angle := TAU*i/10.0
		var color: String = ["f4c96e","bf4355","fce7b4"][i%3]
		var ribbon := Art.box(ribbons,Vector3.ZERO,Vector3(.10,.024,.054),color)
		ribbon.hide()
		opening.tween_callback(ribbon.show).set_delay(.47)
		var end := Vector3(cos(angle)*.62,.31 + .30*sin(i*1.7),sin(angle)*.62)
		opening.tween_property(ribbon,"position",end,.52).set_delay(.47).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		opening.tween_property(ribbon,"rotation",end*6,.52).set_delay(.47)
		opening.tween_property(ribbon,"scale",Vector3.ZERO,.27).set_delay(.78)
	opening.chain().tween_property(opening_parcel,"scale",Vector3.ONE*.001,.18)
	opening.chain().tween_callback(opening_parcel.queue_free)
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
	christmas_marker.visible = overview and christmas_parcel.visible and not camera.is_position_behind(position) and hud.surface.get_global_rect().encloses(bounds)
	if christmas_marker.visible:
		christmas_marker.global_position = bounds.position

func _update_resident_clipping(delta: float) -> void:
	for resident in residents:
		var routine = home.routines[resident]
		var contacts := []
		if routine.timer > 0.0 and routine.waypoints.is_empty() and routine.slot.has("key"):
			contacts.append(editor.nodes.get(routine.slot.key))
		if is_instance_valid(routine.manual_seat):
			contacts.append(routine.manual_seat)
		if is_instance_valid(resident.cinema_chair):
			contacts.append(resident.cinema_chair)
		var waterline := -INF
		if is_instance_valid(routine.bath_water) and routine.bath_water.is_inside_tree() and (routine.bath_seat >= 0 or (routine.bath_step != null and routine.bath_step.is_running())):
			var tub: Node3D = routine.bath_fixture
			var local := tub.to_local(resident.visual.global_position)
			var spa := tub.has_node("BathSteam0")
			if Vector2(local.x,local.z).length() < (.69 if spa else .36):
				waterline = routine.bath_water.global_position.y
		resident_clipping.update_resident(resident,editor,delta,contacts,waterline)
