extends CanvasLayer

signal resident_picked(index: int)
signal resident_reference_opened(resident: Resident)
signal stats_toggled(open: bool)
signal residents_opened
signal issues_opened
signal bed_creation_requested
signal resident_created(bed: String, label: String, coat: String, clothes: int, extra: int,
	child: bool, body_shape: Vector2, expression: int, shoes: int, croc_charms: Vector3i,
	fur_pattern: int, fur_accents: PackedColorArray, cape: int, scenario_outfits: Dictionary)
signal appearance_saved(model: Resident)
signal random_resident_requested(bed: String)
signal outfit_shopping_requested
signal dressing_closed
signal mode_picked(mode: int)
signal home_action(action: String)
signal chat_opened
signal chat_target_picked(resident: Resident)
signal chat_tone_picked(tone: String)
signal bed_option_picked(target: Variant)
signal bed_picker_closed
signal bedding_picked(bedding: String)
signal grocery_action(action: String)
signal fridge_refill
signal fridge_closed
signal plushes_recycled
signal light_action(action: String, value: Variant)
signal tree_light_choice(axis: int, index: int)
signal facility_action(action: String)
signal gym_activity_toggled(activity: String)
signal stand_action(action: String)
signal workplace_resident_picked(resident: Resident, stand: bool)
signal lift_descended
signal interacted
signal toy_mix_in(kind: String)
signal ambience_toggled
signal sky_opened
signal postcard_opened
signal movie_studio_opened
signal zoomed(amount: float)
signal camera_turned(direction: int)
signal camera_tilted(direction: int)
signal camera_reset
signal town_story_picked(step: int)
signal build_action(action: String)
signal intro_dismissed
signal browse_catalog_category(category: String)
signal rug_resized(delta: Vector2i)
signal shag_colour_chosen(colour: Color)

const Resident = preload("res://scripts/resident.gd")

const INK := Color("624b47")
const PAPER := Color("fff3dc")
const BORDER := Color("e4b99a")
const RESIDENT_ROW_HEIGHT := 54
const TOUCH_TARGET := 56.0
const PICKER_SEARCH_THRESHOLD := 6
const ZOOM_STEP := 0.89
const LIGHT_COLOURS := {
	"Warm": Color("ffdbaf"), "Neutral": Color("fff4e9"), "Cool": Color("cfdeff"),
	"Rose": Color("ffb9c7"), "Lavender": Color("d8c0ff"), "Mint": Color("bdebd6"),
}
const REQUIREMENT_PREFIX := "Requirement:"
const RECENT_FUR_LIMIT := 7
const BUILD_SYMBOLS := {"Required":"✓","Floor":"▦","Walls":"▤","Appliances":"▣","Furniture":"▰","Facilities":"▣","Street":"═","Outdoors":"♧","Signs":"⚑","Christmas":"★"}
const OUTDOOR_LABELS := {"Floor":"Ground","Walls":"Fences"}
const BUILD_CATEGORY_ORDER := ["Walls","Floor","Furniture","Appliances","Facilities","Outdoors","Street","Signs"]
const BUILD_RESULT_ORDER := ["Furniture","Appliances","Facilities","Floor","Walls","Outdoors","Street","Signs","Christmas"]
const WORKSHOP_ICONS = preload("res://assets/plot/workshop-icons.png")
const RESIDENT_ICONS = preload("res://assets/ui/resident-icons.png")
const NEED_LABELS := {"Happiness":"Happiness","Hunger":"Fullness","Tiredness":"Energy","Boredom":"Fun","Friendship":"Friendship","Hygiene":"Hygiene","Fitness":"Fitness","Health":"Health","Beauty":"Beauty","Skin care":"Skin care"}
const NEED_COLORS := ["bd655c","d49a59","8d82ad","cc895f","7e9b68","6b9d9a","aa84b1","8ba587","be7299","729d83"]
const NEED_SYMBOLS := {"Fitness":"◆","Health":"♥","Beauty":"✦","Skin care":"●"}
const CREATOR_NAMES := [
	"Maple", "Mochi", "Pebble", "Fern", "Biscuit", "Juniper", "Toffee", "Wattle",
	"Poppy", "Fig", "Hazel", "Pudding", "Pickle", "Cloverleaf", "Noodle", "Honey",
	"Pecan", "Sunny", "Olive", "Miso", "Bramble", "Taro", "Peaches", "Wren",
	"Acorn", "Alder", "Aspen", "Aster", "Basil", "Birch", "Blossom", "Briar",
	"Buttercup", "Button", "Cacao", "Caramel", "Cashew", "Chestnut", "Chia", "Chive",
	"Cinnamon", "Clementine", "Cocoa", "Coconut", "Cookie", "Coriander", "Crumpet", "Custard",
	"Daffodil", "Dahlia", "Daisy", "Dandelion", "Dewdrop", "Dill", "Domino", "Dumpling",
	"Elderberry", "Fable", "Fennel", "Flapjack", "Fleur", "Freckle", "Gooseberry", "Guava",
	"Heather", "Hickory", "Hibiscus", "Huckleberry", "Iris", "Ivy", "Jasmine", "Jellybean",
	"Kumquat", "Lavender", "Lemon", "Lilac", "Lotus", "Lychee", "Macadamia", "Marigold",
	"Marmalade", "Milkshake", "Mint", "Moonbeam", "Moss", "Muffin", "Mulberry", "Nutmeg",
	"Oatcake", "Orchid", "Pancake", "Papaya", "Parsley", "Pawpaw", "Peppermint", "Persimmon",
	"Petal", "Pippin", "Plum", "Pomelo", "Pretzel", "Pumpkin", "Quince", "Radish",
	"Ripple", "Rosebud", "Rosemary", "Saffron", "Sage", "Sesame", "Sorrel", "Sprout",
	"Starfruit", "Sugar Snap", "Sultana", "Tangerine", "Thistle", "Truffle", "Tulip", "Willow",
]

class ResidentPicker extends VBoxContainer:
	var caption: Label
	var search: LineEdit
	var scroll: ScrollContainer
	var list: VBoxContainer
	var empty: Label
	var rows: Array[Button] = []
	var buttons_by_target := {}
	var headings := {}
	var entries: Array[Dictionary] = []
	var selected: Resident
	var content_height := 0.0
	var pick: Callable

class WorkplaceStaff extends VBoxContainer:
	var portraits: HFlowContainer
	var menu: VBoxContainer
	var toggle: Button
	var worker_choice: Button
	var staff_choices: HFlowContainer
	var staff_add: Button
	var worker_index := -1

var creator: PanelContainer
var creator_shade: ColorRect
var creator_bed := ""
var creator_home: Label
var creator_title: Label
var creator_name_fields: VBoxContainer
var creator_resident: Resident
var creator_angle := 0.0
var creator_pitch := 0.0
var creator_preview: TextureRect
var creator_preview_finger := -1
var creator_preview_mouse := false
var creator_fur_colours := PackedColorArray()
var creator_alternate_accents := PackedColorArray()
var creator_fur_slot := 0
var creator_fur_pattern := 0
var creator_pattern_button: Button
var creator_pattern_grid: GridContainer
var creator_pattern_buttons: Array[Button] = []
var creator_fur_slots: Array[Button] = []
var creator_name: LineEdit
var creator_error: Label
var creator_view: SubViewport
var creator_lighting: Environment
var creator_model: Resident
var creator_unavailable_names: Array[String] = []
var creator_scroll: ScrollContainer
var creator_grid: GridContainer
var creator_categories: Dictionary[String, Button] = {}
var creator_cards: Dictionary[String, Array] = {}
var creator_choices := {"Clothes":0,"Capes":0,"Shoes":0,"Extras":0,"Body":0,"Expression":0,"Workwear":0}
var creator_category := "Clothes"
var creator_previews_queued := false
var creator_charms := Vector3i.ZERO
var creator_charm_slot := 0
var creator_charm_options: VBoxContainer
var creator_charm_slots: Array[Button] = []
var creator_charm_buttons: Array[Button] = []
var creator_body_options: VBoxContainer
var creator_fur_options: VBoxContainer
var creator_fur_swatch: ColorRect
var creator_fur_presets: Dictionary[String,Button] = {}
var creator_recent_buttons: Array[Button] = []
var creator_recent_empty: Label
var recent_fur := PackedStringArray()
var creator_sliders: Dictionary[String,HSlider] = {}
var creator_active_slider: HSlider
var creator_slider_pointer := -1
var random_name_button: Button
var random_resident_button: Button
var outfit_shopping_button: Button
var outfit_scenario: OptionButton
var residents_scroll: ScrollContainer
var roster_row: VBoxContainer
var residents_button: Button
var issues_button: Button
var residents_window: PanelContainer
var residents_title: Label
var choosing_mayor := false
var card_visible_before_mayor := false
var resident_detail: HBoxContainer
var surface: Control
var workplace_markers: Control
var social_captions: Control
var loose_item_panel: PanelContainer
var loose_item_label: Label
var happiness_bars: Array[ProgressBar] = []
var happiness_trends: Array[Label] = []
var resident_warnings: Array[TextureRect] = []
var confirm_creation: Button

var roster: PanelContainer
var build_panel: PanelContainer
var build_title: Label
var build_prompt_panel: PanelContainer
var build_prompt_title: Label
var build_prompt_step: Label
var build_prompt_instruction: Label
var build_prompt_warning: Label
var outdoor_build := false
var type_panel: PanelContainer
var type_scroll: ScrollContainer
var type_search: LineEdit
var type_empty: Label
var checklist_panel: PanelContainer
var checklist_text: RichTextLabel
var repair_boundary: Button
var relink_area: Button
var confirm_relink: Button
var cancel_venue_edit: Button
var template_button: Button
var type_button: Button
var done_building: Button
var redraw_button: Button
var path_later: Button
var shape_controls := HBoxContainer.new()
var shape_buttons: Dictionary[String,Button] = {}
var catalog_row := HBoxContainer.new()
var manage_button: Button
var facility_panel: PanelContainer
var facility_title: Label
var facility_status: Label
var facility_status_scroll: ScrollContainer
var facility_residents: Label
var facility_resident_portraits: HFlowContainer
var facility_staff: WorkplaceStaff
var facility_picker: ResidentPicker
var facility_unassign: Button
var facility_enroll: Button
var facility_visit: Button
var facility_outfit_shopping: Button
var gym_program: VBoxContainer
var gym_rotation: Label
var gym_activity_buttons := {}
var facility_change_visitor: Button
var facility_makeup: Button
var christmas_panel: PanelContainer
var christmas_title: Label
var christmas_find: Button
var christmas_unlocked := false
var tree_light_panel: PanelContainer
var tree_light_buttons: Array[Array] = []
var tree_light_error: Label
var makeup_prompt: PanelContainer
var makeup_prompt_text: Button
var mayor_prompt_content: VBoxContainer
var mayor_prompt_toggle: Button
var mayor_prompt_badge: Label
var mayor_prompt_placeholder: Texture2D
var mayor_portrait: Button
var mayor_report_title: Label
var mayor_alternate: Button
var mayor_appoint: Button
var facility_report: Button
var facility_remove: Button
var venue_delete_notice: PanelContainer
var venue_delete_timer: Timer
var palette_scroll := ScrollContainer.new()
var palette := VBoxContainer.new()
var palette_sections := {}
var palette_item_categories := {}
var palette_preview_queued := false
var catalog_empty: VBoxContainer
var catalog_search: LineEdit
var catalog_show_all: Button
var catalog_choices := {}
var catalog_areas := {}
var catalog_venue_name := ""
var catalog_area := ""
var catalog_all_items := false
var catalog_header := HBoxContainer.new()
var catalog_area_row := HFlowContainer.new()
var catalog_area_buttons := {}
var catalog_source_options: Array = []
var catalog_active := ""
var catalog_required_fixture := ""
var build_category_scroll := ScrollContainer.new()
var palette_filters := HFlowContainer.new()
var palette_filter_buttons := {}
var requirements_back: Button
var palette_groups := {}
var palette_category := ""
var palette_edit_mode := ""
var palette_filter := "All"
var palette_options: Array = []
var custom_wall_paint_button: Button
var wall_paint_popup := PopupPanel.new()
var wall_paint_picker := ColorPicker.new()
var workshop_editor: Node3D
var edit_buttons := {}
var build_entry: PanelContainer
var intro_panel: PanelContainer
var intro_title: Label
var intro_instruction: Label
var intro_button: Button
var intro_next: Button
var home_buttons := {}
var bed_panel: PanelContainer
var bed_create_button: Button
var bunk_switch: Button
var bed_owner_label: Label
var bed_owner_reference: Button
var bed_status: Label
var bed_options: ResidentPicker
var bed_assignment: VBoxContainer
var bedding_panel: VBoxContainer
var bedding_back: Button
var bedding_button: Button
var bedding_feedback: Label
var bedding_choices: Dictionary[String, Button] = {}
var home_status: Label
var need_bars := {}
var need_trends := {}
var alert_box: PanelContainer
var alert_label: Label
var queue_status: Label
var activity_resident_reference: Button
var activity_button: Button
var stats_page: VBoxContainer
var activity_page: VBoxContainer
var activity_log: Label
var activity_profile: Resident
var activity_revision := -1
var activity_window_clipped := false
var stats_scroll_position := 0
var friendship_status: Label
var friendship_scroll: ScrollContainer
var friendship_portraits: VBoxContainer
var chat_button: Button
var chat_panel: PanelContainer
var chat_picker: ResidentPicker
var chat_title: Label
var chat_line: Label
var chat_reply: Label
var chat_choices := {}
var work_status: Label
var work_button: Button
var grocery_panel: PanelContainer
var grocery_status: Label
var grocery_stocker_reference: Button
var grocery_buyer: Button
var grocery_manage: Button
var grocery_choices := {}
var grocery_butcher_section: VBoxContainer
var stand_panel: PanelContainer
var stand_title: Label
var stand_status: Label
var stand_staff: WorkplaceStaff
var stand_picker: ResidentPicker
var stand_remove: Button
var stand_delete: Button
var stand_visit: Button
var stand_change_visitor: Button
var clock_label: Label
var fridge_panel: PanelContainer
var orange_tree_panel: PanelContainer
var amenity_panel: PanelContainer
var amenity_title: Label
var amenity_status: Label
var orange_tree_status: Label
var light_panel: PanelContainer
var light_title: Label
var light_intensity: Label
var light_dim: Button
var light_brighten: Button
var light_colours := {}
var light_switch: Button
var light_error: Label
var fridge_status: Label
var fridge_assignee_reference: Button
var refill_button: Button
var plush_panel: PanelContainer
var plush_status: Label
var plush_error: Label
var recycle_button: Button
var hint: PanelContainer
var home_entry_notice: PanelContainer
var home_entry_message: Label
var choices := {}
var category_buttons := {}
var build_status: Label
var story_label: Label
var story_down: Button
var story_up: Button
var rug_controls := HBoxContainer.new()
var shag_colour_popup := PopupPanel.new()
var shag_colour_picker := ColorPicker.new()
var rug_size_label: Label
var rug_resize_buttons: Dictionary[Vector2i, Button] = {}
var panels: Array[Control] = []
var buttons: Array[Button] = []
var names: Array[Button] = []
var focus_name: Label
var outfit: Label
var leisure_items: Label
var card: PanelContainer
var profile_scroll: ScrollContainer
var location_buttons: Dictionary[String, Button] = {}
var carry_panel: PanelContainer
var carry_status: Label
var close_stats: Button
var restore_stats: PanelContainer
var stats_dismissed := false
var controls: Label
var action: Button
var toy_panel: PanelContainer
var toy_instructions: Label
var toy_mix_ins: HBoxContainer
var talk_button: Button
var lift_down: Button
var follow: Button
var play: Button
var dress: Button
var roster_faces: Array[TextureRect] = []
var roster_search: LineEdit
var roster_empty: Label
var resident_portraits := {}
var resident_pickers: Array[ResidentPicker] = []
var resident_dialog: ColorRect
var resident_dialog_panel: PanelContainer
var resident_dialog_picker: ResidentPicker
var resident_dialog_title: Label
var resident_confirmation: VBoxContainer
var resident_confirmation_message: Label
var resident_confirm: Button
var resident_dialog_action: Callable
var resident_dialog_close: Button
var focus_before_resident_dialog: Control
var done: Button
var town_story_panel: PanelContainer
var camera_menu: PanelContainer
var camera_button: Button
var camera_zoom_in: Button
var ambience_button: Button
var town_story_controls: HBoxContainer
var town_story_down: Button
var town_story_up: Button
var town_story_all: Button
var town_story_readout: Label
var type_picker_title: Label
var assign_room_button: Button
var type_choices := {}
var pad: Control
var pad_at := Vector2.ZERO
var pad_offset := Vector2.ZERO
var game_menu_button: Button
var save_warning: Label
var touch_layout := OS.has_feature("mobile")
var build_pan_button: Button
var build_clear_button: Button
var build_review: HBoxContainer
var build_confirm: Button
var keyboard_visible := false

func assemble(residents: Array, editor: Node3D, city_name := "Capybara City") -> void:
	workshop_editor = editor
	surface = Control.new()
	add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.theme = _theme()
	social_captions = Control.new()
	social_captions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.add_child(social_captions)
	loose_item_panel = PanelContainer.new()
	loose_item_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	social_captions.add_child(loose_item_panel)
	loose_item_label = _label(loose_item_panel,"",15)
	loose_item_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	loose_item_label.custom_minimum_size.x = 278.0
	loose_item_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	loose_item_panel.hide()
	workplace_markers = Control.new()
	workplace_markers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.add_child(workplace_markers)
	pad = Control.new()
	surface.add_child(pad)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.draw.connect(_draw_pad)
	pad.hide()

	var title := _panel(surface, Control.PRESET_TOP_LEFT, Rect2(26, 22, 0, 0))
	var title_row := HBoxContainer.new()
	title.add_child(title_row)
	var title_stack := VBoxContainer.new()
	title_stack.add_theme_constant_override("separation", 2)
	title_row.add_child(title_stack)
	var city_title := _label(title_stack, city_name, 31)
	city_title.custom_minimum_size.x = clampf(city_title.get_theme_font("font").get_string_size(
		city_name,HORIZONTAL_ALIGNMENT_LEFT,-1,31).x,175,330)
	city_title.clip_text = true
	city_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	city_title.tooltip_text = city_name
	clock_label = _label(title_stack, "", 13)
	clock_label.add_theme_color_override("font_color", Color("916b60"))
	save_warning = _label(title_stack,"Save failed · retry from Menu",13)
	save_warning.add_theme_color_override("font_color",Color("a23530"))
	save_warning.hide()
	camera_button = _button(title_row,"",_toggle_camera_menu)
	camera_button.icon = preload("res://assets/plot/camera.svg")
	camera_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	camera_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	camera_button.tooltip_text = "Camera controls"
	camera_button.accessibility_name = "Camera"
	camera_button.toggle_mode = true
	game_menu_button = _button(title_row,"Menu",Callable())
	game_menu_button.tooltip_text = "Quick save or exit"
	game_menu_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	game_menu_button.hide()

	intro_panel = _panel(surface,Control.PRESET_TOP_LEFT,Rect2(26,113,330,0))
	intro_panel.add_theme_stylebox_override("panel",_style(Color("eff9ef"),Color("72ac9e"),16,14,10))
	var intro_copy := VBoxContainer.new()
	intro_panel.add_child(intro_copy)
	intro_title = _label(intro_copy,"",20)
	intro_title.add_theme_color_override("font_color",Color("23534e"))
	intro_instruction = _label(intro_copy,"",17)
	intro_instruction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var intro_actions := HBoxContainer.new()
	intro_actions.alignment = BoxContainer.ALIGNMENT_END
	intro_copy.add_child(intro_actions)
	intro_next = _button(intro_actions,"",Callable())
	intro_next.hide()
	intro_button = _button(intro_actions,"Skip tutorial",func(): intro_dismissed.emit())
	intro_panel.minimum_size_changed.connect(_fit_panel_height.bind(intro_panel),CONNECT_DEFERRED)
	intro_panel.hide()

	makeup_prompt = _panel(surface,Control.PRESET_CENTER_TOP,Rect2(-205,22,410,0))
	makeup_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panels.erase(makeup_prompt)
	var prompt_layout := HBoxContainer.new()
	prompt_layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	makeup_prompt.add_child(prompt_layout)
	mayor_prompt_content = VBoxContainer.new()
	mayor_prompt_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mayor_prompt_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prompt_layout.add_child(mayor_prompt_content)
	var prompt_row := HBoxContainer.new()
	prompt_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mayor_prompt_content.add_child(prompt_row)
	mayor_portrait = _resident_reference(prompt_row)
	mayor_portrait.custom_minimum_size = Vector2(58,56)
	mayor_portrait.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mayor_portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var prompt_copy := VBoxContainer.new()
	prompt_copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prompt_copy.add_theme_constant_override("separation",2)
	prompt_row.add_child(prompt_copy)
	var mayor_heading := HBoxContainer.new()
	mayor_heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_copy.add_child(mayor_heading)
	mayor_report_title = _label(mayor_heading,"",13)
	mayor_report_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mayor_report_title.hide()
	mayor_alternate = _button(mayor_heading,"What else?",Callable())
	mayor_alternate.hide()
	makeup_prompt_text = _button(prompt_copy,"",Callable())
	makeup_prompt_text.custom_minimum_size = Vector2.ZERO
	makeup_prompt_text.add_theme_font_size_override("font_size",16)
	makeup_prompt_text.add_theme_color_override("font_disabled_color",INK)
	makeup_prompt_text.add_theme_color_override("font_hover_color",Color("865245"))
	for state: String in ["normal","hover","pressed","hover_pressed","disabled"]:
		makeup_prompt_text.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	makeup_prompt_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mayor_appoint = _button(mayor_prompt_content,"Select a capybara",Callable())
	mayor_appoint.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mayor_appoint.hide()
	mayor_prompt_toggle = _button(prompt_layout,"−",_toggle_mayor_prompt)
	mayor_prompt_toggle.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	mayor_prompt_toggle.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mayor_prompt_toggle.expand_icon = true
	mayor_prompt_toggle.tooltip_text = "Minimise mayor prompts"
	mayor_prompt_toggle.accessibility_name = mayor_prompt_toggle.tooltip_text
	mayor_prompt_placeholder = _icon_texture(0)
	mayor_prompt_badge = _label(mayor_prompt_toggle,"!",21)
	mayor_prompt_badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	mayor_prompt_badge.offset_left = -19
	mayor_prompt_badge.offset_right = -3
	mayor_prompt_badge.offset_top = -3
	mayor_prompt_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mayor_prompt_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mayor_prompt_badge.add_theme_color_override("font_color",Color("bc252d"))
	mayor_prompt_badge.add_theme_color_override("font_outline_color",Color("fff9ed"))
	mayor_prompt_badge.add_theme_constant_override("outline_size",4)
	mayor_prompt_badge.hide()
	makeup_prompt.minimum_size_changed.connect(_fit_town_prompt,CONNECT_DEFERRED)
	makeup_prompt.hide()
	christmas_panel = _panel(surface,Control.PRESET_CENTER_TOP,Rect2(-200,22,400,0))
	var christmas_stack := VBoxContainer.new()
	christmas_panel.add_child(christmas_stack)
	christmas_title = _label(christmas_stack,"Your first clothes shop is ready!",19)
	christmas_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	christmas_find = _button(christmas_stack,"Find the Christmas parcel",func(): build_action.emit("Find Christmas parcel"))
	christmas_panel.hide()

	roster = _panel(surface,Control.PRESET_TOP_RIGHT,Rect2(-26,22,0,0))
	roster.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var shortcuts := HBoxContainer.new()
	roster.add_child(shortcuts)
	issues_button = _icon_button(shortcuts,8,"Resident issues",func(): issues_opened.emit())
	issues_button.add_theme_color_override("font_color",Color("8d3336"))
	issues_button.custom_minimum_size.x = 60
	issues_button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	issues_button.add_theme_constant_override("icon_max_width",24)
	issues_button.hide()
	roster.minimum_size_changed.connect(_fit_roster,CONNECT_DEFERRED)
	residents_button = _icon_button(shortcuts,0,"Residents",func(): residents_opened.emit())
	residents_button.toggle_mode = true

	town_story_panel = _panel(surface, Control.PRESET_BOTTOM_LEFT, Rect2(26, -92, 0, 0))
	town_story_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	town_story_controls = HBoxContainer.new()
	town_story_panel.add_child(town_story_controls)
	town_story_down = _button(town_story_controls,"−",func(): town_story_picked.emit(-1))
	town_story_down.tooltip_text = "Show the story below"
	town_story_down.accessibility_name = town_story_down.tooltip_text
	town_story_readout = _label(town_story_controls,"Stories",15)
	town_story_readout.custom_minimum_size.x = 60
	town_story_readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	town_story_up = _button(town_story_controls,"+",func(): town_story_picked.emit(1))
	town_story_up.tooltip_text = "Show the story above"
	town_story_up.accessibility_name = town_story_up.tooltip_text
	town_story_all = _button(town_story_controls,"All",func(): town_story_picked.emit(0))
	town_story_all.tooltip_text = "Show all stories"
	town_story_all.accessibility_name = town_story_all.tooltip_text
	town_story_all.toggle_mode = true
	build_entry = _panel(surface, Control.PRESET_BOTTOM_LEFT, Rect2(26, -20, 0, 0))
	build_entry.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var entry_tools := HBoxContainer.new()
	build_entry.add_child(entry_tools)
	var bulldozer := AtlasTexture.new()
	bulldozer.atlas = WORKSHOP_ICONS
	bulldozer.region = Rect2(24,0,24,24)
	var move_icon := AtlasTexture.new()
	move_icon.atlas = WORKSHOP_ICONS
	move_icon.region = Rect2(0,0,24,24)
	_build_icon_button(entry_tools,"Demolish",bulldozer,touch_layout)
	_build_icon_button(entry_tools,"Move",move_icon,touch_layout)
	_button(entry_tools,"Build",func(): build_action.emit("Build"))

	build_panel = _panel(surface, Control.PRESET_BOTTOM_WIDE, Rect2(26, -20, -52, 0))
	build_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var catalog := VBoxContainer.new()
	build_panel.add_child(catalog)
	var bar := HBoxContainer.new()
	edit_buttons["Demolish"] = _build_icon_button(bar,"Demolish",bulldozer,touch_layout)
	edit_buttons["Move"] = _build_icon_button(bar,"Move",move_icon,touch_layout)
	for action in ["Demolish","Move"]:
		edit_buttons[action].toggle_mode = true
		edit_buttons[action].size_flags_vertical = Control.SIZE_SHRINK_END
	build_pan_button = _button(bar,"Pan",func(): build_action.emit("Pan"))
	build_pan_button.toggle_mode = true
	build_pan_button.tooltip_text = "Drag to pan the camera" if touch_layout else "Drag to pan, or Shift + left-drag with any build tool"
	build_pan_button.size_flags_vertical = Control.SIZE_SHRINK_END
	var build_info := VBoxContainer.new()
	build_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	build_info.alignment = BoxContainer.ALIGNMENT_CENTER
	build_info.add_theme_constant_override("separation",0)
	bar.add_child(build_info)
	build_title = _label(build_info,"Build",17)
	build_status = _label(build_info,"",14)
	build_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var edit_tools := HBoxContainer.new()
	edit_tools.size_flags_vertical = Control.SIZE_SHRINK_END
	bar.add_child(edit_tools)
	var tool_icons := {"Rotate":2,"Undo":3,"Fill":4}
	for entry: String in tool_icons:
		var icon := AtlasTexture.new()
		icon.atlas = WORKSHOP_ICONS
		icon.region = Rect2(tool_icons[entry]*24,0,24,24)
		var button := _build_icon_button(edit_tools,entry,icon,touch_layout and entry == "Rotate")
		button.tooltip_text = {"Rotate":"Rotate piece","Fill":"Flood fill"}.get(entry,entry)
		button.accessibility_name = button.tooltip_text
		button.toggle_mode = entry == "Fill"
		edit_buttons[entry] = button
	var eyedropper := _build_icon_button(edit_tools,"Eyedropper",preload("res://assets/plot/eyedropper.svg"))
	eyedropper.tooltip_text = "Sample a finish, furnishing or decoration"
	eyedropper.toggle_mode = true
	edit_buttons["Eyedropper"] = eyedropper
	path_later = _button(edit_tools,"Path later",func(): build_action.emit("Finish entrance"))
	path_later.hide()
	story_down = _button(edit_tools,"−",func(): build_action.emit("Previous story"))
	story_down.accessibility_name = "Previous story"
	story_label = _label(edit_tools,"Story 1",14)
	story_up = _button(edit_tools,"+",func(): build_action.emit("Next story"))
	story_up.accessibility_name = "Next story"
	story_down.visible = editor.multi_story_building_enabled
	story_label.visible = editor.multi_story_building_enabled
	story_up.visible = editor.multi_story_building_enabled
	type_button = _button(edit_tools,"Structure type",func(): build_action.emit("Choose structure"))
	template_button = _button(edit_tools,"Use template",func(): build_action.emit("Template"))
	redraw_button = _button(edit_tools,"Redraw shape",func(): build_action.emit("Redraw shape"))
	redraw_button.hide()
	relink_area = _button(edit_tools,"Relink area",func(): build_action.emit("Relink area"))
	relink_area.tooltip_text = "Keep this venue's assignments and settings in a different area"
	relink_area.hide()
	manage_button = _button(edit_tools,"Manage",func(): build_action.emit("Manage"))
	done_building = _button(edit_tools,"Done",func(): build_action.emit("Done"))
	if touch_layout:
		build_clear_button = _button(edit_tools,"Clear tool",func(): build_action.emit("Clear build tool"))
		edit_tools.move_child(build_clear_button,edit_tools.get_child_count()-2)
		build_review = HBoxContainer.new()
		build_review.alignment = BoxContainer.ALIGNMENT_END
		catalog.add_child(build_review)
		_button(build_review,"Cancel",func(): build_action.emit("Cancel build preview"))
		build_confirm = _button(build_review,"Place",func(): build_action.emit("Confirm build preview"))
		build_review.hide()
	catalog.add_child(catalog_header)
	catalog_area_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	catalog_header.add_child(catalog_area_row)
	var required := _button(catalog_header,"✓  Required",func(): _select_catalog_category("Required"))
	required.toggle_mode = true
	required.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	category_buttons["Required"] = required
	catalog_header.hide()
	var filter_labels: Array = ["All","Freestanding","Placards","Chalkboards"]
	for groups: Dictionary in editor.BUILD_GROUPS.values():
		for label: String in groups:
			if label not in filter_labels:
				filter_labels.append(label)
	for label: String in filter_labels:
		var filter := _button(palette_filters,label,func(): _filter_palette(label))
		filter.add_theme_font_size_override("font_size",16)
		filter.toggle_mode = true
		palette_filter_buttons[label] = filter
	custom_wall_paint_button = _button(palette_filters,"Mix…",func(): wall_paint_popup.popup_centered())
	custom_wall_paint_button.tooltip_text = "Mix a custom wall paint colour"
	custom_wall_paint_button.accessibility_name = custom_wall_paint_button.tooltip_text
	custom_wall_paint_button.toggle_mode = true
	custom_wall_paint_button.hide()
	requirements_back = _button(palette_filters,"‹ Requirements",func(): build_action.emit("Required"))
	requirements_back.hide()
	palette_filters.hide()
	var row_tools := catalog_row
	catalog.add_child(row_tools)
	build_category_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	build_category_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	build_category_scroll.follow_focus = true
	row_tools.add_child(build_category_scroll)
	var tools := VBoxContainer.new()
	tools.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	build_category_scroll.add_child(tools)
	for category: String in ["All items"] + BUILD_CATEGORY_ORDER + ["Christmas"]:
		var caption: String = category if category == "All items" else BUILD_SYMBOLS[category]+"  "+category
		var button := _button(tools,caption,
			func(): _select_catalog_category(category))
		button.toggle_mode = true
		if not touch_layout:
			button.custom_minimum_size.y = 36
		category_buttons[category] = button

	var results := VBoxContainer.new()
	results.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	results.custom_minimum_size.y = 240
	row_tools.add_child(results)
	catalog_search = _search_field(results,"Search build items",func(_query):
		palette_scroll.scroll_vertical = 0
		_refresh_catalog())
	catalog_search.text_submitted.connect(func(_query): catalog_search.release_focus())
	palette_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	palette_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	palette_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	palette_scroll.follow_focus = true
	results.add_child(palette_scroll)
	palette.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	palette.add_theme_constant_override("separation",10)
	palette_scroll.add_child(palette)
	palette.add_child(palette_filters)
	palette_scroll.get_v_scroll_bar().value_changed.connect(func(_value: float): _queue_palette_previews())
	palette_scroll.get_v_scroll_bar().changed.connect(_queue_palette_previews)
	palette_scroll.resized.connect(_queue_palette_previews)
	catalog_empty = VBoxContainer.new()
	palette.add_child(catalog_empty)
	_label(catalog_empty,"No matching build items.",17)
	catalog_show_all = _button(catalog_empty,"Show all areas",func(): _select_catalog_area(_default_catalog_area()))
	catalog_show_all.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	catalog_empty.hide()
	for category: String in [""] + BUILD_RESULT_ORDER:
		var section := VBoxContainer.new()
		palette.add_child(section)
		if not category.is_empty():
			_label(section,category,17)
		var cards := HFlowContainer.new()
		section.add_child(cards)
		cards.sort_children.connect(_queue_palette_previews)
		palette_sections[category] = cards
		section.hide()
	var default_cards: HFlowContainer = palette_sections[""]
	for entry: String in editor.TOOLS + editor.EntranceSigns.designs.keys() + editor.EntranceSigns.placards.keys():
		if choices.has(entry):
			continue
		var button := _catalog_card(default_cards,entry,func(): _pick_catalog_item(entry))
		button.hide()
		choices[entry] = button
	var requirements := [editor.Facilities.PLAY_EQUIPMENT_REQUIREMENT]
	for data: Dictionary in editor.Facilities.TYPES.values():
		for fixture: String in data.fixtures:
			if fixture not in requirements:
				requirements.append(fixture)
	for fixture: String in requirements:
		var action := REQUIREMENT_PREFIX + fixture
		var button := _catalog_card(default_cards,fixture + " ›",func(): _pick_catalog_item(action))
		button.toggle_mode = false
		button.tooltip_text = "Browse options for " + fixture
		button.accessibility_name = button.tooltip_text
		button.hide()
		choices[action] = button
	catalog.add_child(shape_controls)
	var shape_icons := {"Add space":7,"Trim space":8,"Undo shape":3,"Use shape":9,"Cancel shape":10}
	for caption: String in shape_icons:
		var button := _button(edit_tools if caption == "Use shape" else shape_controls,
			caption,func(): build_action.emit(caption))
		var icon := AtlasTexture.new()
		icon.atlas = WORKSHOP_ICONS
		icon.region = Rect2(shape_icons[caption]*24,0,24,24)
		button.icon = icon
		button.toggle_mode = caption in ["Add space","Trim space"]
		shape_buttons[caption] = button
	shape_buttons["Trim space"].tooltip_text = "Trim space"
	shape_buttons["Use shape"].add_theme_stylebox_override("normal",_style(Color("b7e7c8"),Color("74b897"),12,12,5))
	hide_shape_tools()
	_setup_wall_paint_picker()
	_setup_shag_colour_picker()
	catalog.add_child(rug_controls)
	rug_size_label = _label(rug_controls,"",16)
	var resize_captions := {Vector2i.LEFT:"Width −",Vector2i.RIGHT:"Width +",Vector2i.UP:"Length −",Vector2i.DOWN:"Length +"}
	for delta: Vector2i in resize_captions:
		rug_resize_buttons[delta] = _button(rug_controls,resize_captions[delta],func(): rug_resized.emit(delta))
	rug_controls.hide()
	catalog.add_child(bar)
	build_panel.hide()
	build_panel.visibility_changed.connect(func():
		if not build_panel.is_visible_in_tree():
			catalog_search.text = "")
	var prompt_width := 410.0
	build_prompt_panel = _panel(surface,Control.PRESET_CENTER_TOP,Rect2(-prompt_width/2.0,22,prompt_width,0))
	var prompt_style := _style(Color("eff9ef"),Color("72ac9e"),16,16,10)
	prompt_style.shadow_color = Color(0.17,0.32,0.27,0.22)
	prompt_style.shadow_size = 4
	prompt_style.shadow_offset = Vector2(0,3)
	build_prompt_panel.add_theme_stylebox_override("panel",prompt_style)
	var build_prompt_copy := VBoxContainer.new()
	build_prompt_copy.add_theme_constant_override("separation",3)
	build_prompt_panel.add_child(build_prompt_copy)
	var build_prompt_header := HBoxContainer.new()
	build_prompt_copy.add_child(build_prompt_header)
	build_prompt_title = _label(build_prompt_header,"",28)
	build_prompt_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	build_prompt_title.add_theme_color_override("font_color",Color("23534e"))
	build_prompt_step = _label(build_prompt_header,"",15)
	build_prompt_step.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	build_prompt_step.add_theme_color_override("font_color",Color("40685e"))
	build_prompt_instruction = _label(build_prompt_copy,"",18)
	build_prompt_instruction.add_theme_color_override("font_color",Color("314b49"))
	# Give word wrap its width before the first container layout.
	build_prompt_instruction.size.x = prompt_width-prompt_style.get_minimum_size().x
	build_prompt_instruction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	build_prompt_warning = _label(build_prompt_copy,"",18)
	build_prompt_warning.add_theme_color_override("font_color",Color("8f412c"))
	build_prompt_warning.size.x = build_prompt_instruction.size.x
	build_prompt_warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	build_prompt_warning.hide()
	build_prompt_panel.minimum_size_changed.connect(func():
		build_prompt_panel.size.y = build_prompt_panel.get_combined_minimum_size().y,CONNECT_DEFERRED)
	build_prompt_panel.hide()
	type_panel = _panel(surface,Control.PRESET_TOP_RIGHT,Rect2(-312,22,286,0))
	var picker := VBoxContainer.new()
	picker.add_theme_constant_override("separation",10)
	type_panel.add_child(picker)
	var picker_header := HBoxContainer.new()
	picker.add_child(picker_header)
	type_picker_title = _label(picker_header,"Structure type",22)
	type_picker_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_icon_button(picker_header,9,"Close structure picker",func(): build_action.emit("Choose structure"))
	assign_room_button = _button(picker,"Assign to room",func(): build_action.emit("Assign room type"))
	assign_room_button.toggle_mode = true
	type_search = _search_field(picker,"Search building types",func(_query):
		show_type_picker(editor,assign_room_button.button_pressed))
	type_search.text_submitted.connect(func(_query): type_search.release_focus())
	type_scroll = ScrollContainer.new()
	type_scroll.custom_minimum_size.y = 350
	type_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	type_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	type_scroll.follow_focus = true
	picker.add_child(type_scroll)
	var types := VBoxContainer.new()
	types.add_theme_constant_override("separation",8)
	types.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	type_scroll.add_child(types)
	var structure_names: Array = [editor.Facilities.OUTDOORS] + editor.Facilities.TYPES.keys() + [editor.APARTMENTS]
	structure_names.sort_custom(func(a: String, b: String): return a.naturalnocasecmp_to(b) < 0)
	structure_names.erase(editor.Facilities.HOME)
	structure_names.push_front(editor.Facilities.HOME)
	for type: String in structure_names:
		var caption: String = {
			editor.APARTMENTS:"Apartment block\nTwo furnished homes",
			editor.Facilities.SHARED_LOBBY:"Shared lobby\nEntrance for upstairs",
		}.get(type,type)
		var type_button := _button(types,caption,func(): build_action.emit("Type:"+type))
		type_choices[type] = type_button
		type_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		type_button.custom_minimum_size.y = 52
		type_button.add_theme_constant_override("icon_max_width",48)
	type_empty = _label(types,"No matching building types.",16)
	type_panel.hide()
	type_panel.visibility_changed.connect(func():
		if not type_panel.is_visible_in_tree():
			type_search.text = ""
			return
		var icon_pieces := {
			editor.Facilities.SHARED_LOBBY:editor.LIFT,
			editor.Facilities.OUTDOORS:"Tree",
			editor.APARTMENTS:editor.LIFT,
			editor.Facilities.CLOTHES_SHOP:"Fitting mirror",
			editor.Facilities.SUSHI:editor.Facilities.TRACK[0],
			editor.Facilities.CINEMA:"Movie screen",
			editor.Facilities.LIBRARY:"Bookshelf",
			editor.Facilities.SPRINGS:"Towel rack",
		}
		for type: String in type_choices:
			var row: Button = type_choices[type]
			if row.icon == null:
				if type == editor.Facilities.BUS_DEPOT:
					var view := _preview_viewport(row)
					var bus := Node3D.new()
					view.add_child(bus)
					preload("res://scripts/town_bus.gd").draw_bus(bus)
					row.icon = _preview_texture(view,Vector3.UP*.45,Vector3(1,.7,1.5),1.52)
				elif type in editor.Facilities.SPORTS:
					var view := _preview_viewport(row)
					var size: Vector2i = editor.Facilities.SPORTS[type]
					editor.SportsArt.build(view,type,Vector3.ZERO)
					row.icon = _preview_texture(view,Vector3.ZERO,Vector3(1,7,3),maxi(size.x,size.y)*editor.STEP*1.04)
				else:
					var piece: String = icon_pieces[type] if icon_pieces.has(type) else editor.Facilities.TYPES[type].fixtures[0]
					row.icon = _piece_preview(editor,piece,row)
				_cache_preview(row))

	checklist_panel = _panel(surface,Control.PRESET_TOP_RIGHT,Rect2(-330,22,304,0))
	var checklist := VBoxContainer.new()
	checklist_panel.add_child(checklist)
	_label(checklist,"Required",21)
	checklist_text = RichTextLabel.new()
	checklist_text.bbcode_enabled = true
	checklist_text.fit_content = true
	checklist_text.scroll_active = false
	checklist_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	checklist_text.add_theme_font_size_override("normal_font_size",16)
	checklist.add_child(checklist_text)
	repair_boundary = _button(checklist,"Repair boundary",func(): build_action.emit("Repair boundary"))
	confirm_relink = _button(checklist,"Confirm relink",func(): build_action.emit("Confirm relink"))
	cancel_venue_edit = _button(checklist,"Cancel",func(): build_action.emit("Cancel venue edit"))
	checklist_panel.hide()

	facility_panel = _panel(surface,Control.PRESET_TOP_LEFT,Rect2(26,116,430,0))
	var facility := VBoxContainer.new()
	facility_panel.add_child(facility)
	var facility_header := HBoxContainer.new()
	facility.add_child(facility_header)
	facility_title = _label(facility_header,"",23)
	facility_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(facility_header,"Close",func(): facility_action.emit("Close"))
	facility_status_scroll = _resident_scroll(facility)
	facility_status = _label(facility_status_scroll,"",16)
	facility_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	facility_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	facility_status.minimum_size_changed.connect(_fit_facility_panel,CONNECT_DEFERRED)
	facility_panel.minimum_size_changed.connect(_fit_facility_panel,CONNECT_DEFERRED)
	surface.resized.connect(_fit_facility_panel,CONNECT_DEFERRED)
	build_panel.item_rect_changed.connect(_fit_facility_panel,CONNECT_DEFERRED)
	build_panel.visibility_changed.connect(_fit_facility_panel,CONNECT_DEFERRED)
	facility_residents = _label(facility,"",16)
	facility_residents.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	facility_resident_portraits = HFlowContainer.new()
	facility.add_child(facility_resident_portraits)
	facility_change_visitor = _button(facility,"",func(): facility_action.emit("Change visitor"))
	facility_change_visitor.alignment = HORIZONTAL_ALIGNMENT_LEFT
	facility_change_visitor.flat = true
	facility_change_visitor.expand_icon = true
	facility_change_visitor.add_theme_constant_override("icon_max_width",34)
	facility_change_visitor.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	facility_visit = _button(facility,"",func(): facility_action.emit("Visit"))
	facility_visit.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	facility_outfit_shopping = _button(facility,"Shop for outfits",func(): facility_action.emit("Shop for outfits"))
	facility_staff = _workplace_staff(facility,facility_action.emit,true)
	facility_picker = _resident_picker(facility_staff.menu,"",func(resident): workplace_resident_picked.emit(resident,false))
	facility_enroll = _button(facility,"Enroll pupil",func(): facility_action.emit("Pupils"))
	facility_unassign = _button(facility_staff.menu,"Remove worker",func(): facility_action.emit("Unassign"))
	facility_unassign.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	gym_program = VBoxContainer.new()
	facility.add_child(gym_program)
	gym_rotation = _label(gym_program,"",16)
	var activities := GridContainer.new()
	activities.columns = 2
	gym_program.add_child(activities)
	for activity: String in editor.Facilities.GYM_ACTIVITIES:
		var toggle := CheckButton.new()
		toggle.text = activity
		toggle.custom_minimum_size.y = 44
		toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		toggle.pressed.connect(func(): gym_activity_toggled.emit(activity))
		buttons.append(toggle)
		activities.add_child(toggle)
		gym_activity_buttons[activity] = toggle
	facility_makeup = _button(facility,"Paint Makeup",func(): facility_action.emit("Makeup"))
	facility_report = _button(facility,"Report a case",func(): facility_action.emit("Report"))
	facility_remove = _button(facility,"Delete venue",func(): facility_action.emit("Remove"))
	facility_remove.size_flags_horizontal = Control.SIZE_SHRINK_END
	facility_remove.add_theme_font_size_override("font_size",15)
	facility_remove.flat = true
	facility_remove.tooltip_text = "Remove this venue and its building pieces and furnishings. Undo is available in Build."
	facility_panel.hide()

	venue_delete_notice = _panel(surface,Control.PRESET_CENTER_TOP,Rect2(-145,76,290,0))
	venue_delete_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panels.erase(venue_delete_notice)
	var delete_message := _label(venue_delete_notice,"Venue deleted · Undo in Build",16)
	delete_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	venue_delete_notice.hide()
	venue_delete_timer = Timer.new()
	venue_delete_timer.one_shot = true
	venue_delete_timer.timeout.connect(venue_delete_notice.hide)
	add_child(venue_delete_timer)

	hint = _panel(surface, Control.PRESET_BOTTOM_LEFT, Rect2(26, -56, 0, 36))
	controls = _label(hint, "", 15)
	home_entry_notice = _panel(surface,Control.PRESET_CENTER_TOP,Rect2(-180,76,360,0))
	panels.erase(home_entry_notice)
	home_entry_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	home_entry_message = _label(home_entry_notice,"",16)
	home_entry_message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	home_entry_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	home_entry_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	home_entry_notice.hide()
	card = _panel(surface,Control.PRESET_BOTTOM_RIGHT,Rect2(-390,-20,365,0))
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var card_stack := VBoxContainer.new()
	card.add_child(card_stack)
	var profile_header := HBoxContainer.new()
	card_stack.add_child(profile_header)
	focus_name = _label(profile_header, "", 23)
	focus_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	focus_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	activity_button = _button(profile_header,"Activities",func(): show_activity_page(not activity_page.visible))
	close_stats = _icon_button(profile_header,9,"Close stats",func(): stats_toggled.emit(false))
	profile_scroll = ScrollContainer.new()
	profile_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	profile_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	profile_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	profile_scroll.follow_focus = true
	card_stack.add_child(profile_scroll)
	var pages := VBoxContainer.new()
	pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	profile_scroll.add_child(pages)
	var fit_profile := _fit_profile.bind(pages)
	pages.minimum_size_changed.connect(fit_profile,CONNECT_DEFERRED)
	surface.resized.connect(fit_profile,CONNECT_DEFERRED)
	card.minimum_size_changed.connect(_fit_card,CONNECT_DEFERRED)
	activity_page = VBoxContainer.new()
	pages.add_child(activity_page)
	_label(activity_page,"Past 24 in-game hours",17)
	activity_log = _label(activity_page,"No activity recorded yet.",15)
	activity_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	activity_page.hide()
	var profile := VBoxContainer.new()
	stats_page = profile
	pages.add_child(profile)
	outfit = _label(profile, "", 15)
	outfit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	leisure_items = _label(profile,"",14)
	leisure_items.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	leisure_items.hide()
	outfit.add_theme_color_override("font_color", Color("8b6659"))
	var modes := HBoxContainer.new()
	profile.add_child(modes)
	_button(modes, "Town", func(): mode_picked.emit(0))
	follow = _button(modes, "Follow", func(): mode_picked.emit(1))
	play = _button(modes, "Play as", func(): mode_picked.emit(2))
	dress = _button(modes, "Dress", func(): mode_picked.emit(3))
	for button in modes.get_children():
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	home_buttons["Do makeup"] = _button(profile,"Do makeup",func(): home_action.emit("Do makeup"))
	home_buttons["Do makeup"].hide()

	var locations := HBoxContainer.new()
	locations.add_theme_constant_override("separation",5)
	profile.add_child(locations)
	for entry in ["Find home","Find business","Pick up"]:
		var button := _button(locations,entry,func(): home_action.emit(entry))
		button.add_theme_font_size_override("font_size",16)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		location_buttons[entry] = button

	alert_box = PanelContainer.new()
	alert_box.add_theme_stylebox_override("panel",_style(Color("ffe3de"),Color("c46761"),10,8,6))
	profile.add_child(alert_box)
	var warning := HBoxContainer.new()
	alert_box.add_child(warning)
	_icon(warning,8,24)
	alert_label = _label(warning,"",14)
	alert_label.add_theme_color_override("font_color",Color("8d3336"))
	alert_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	alert_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	alert_box.hide()
	home_status = _label(profile,"",14)
	home_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	home_buttons["Move in"] = _button(profile,"Assign bed",func(): home_action.emit("Move in"))
	var graph := GridContainer.new()
	graph.columns = 8
	graph.add_theme_constant_override("h_separation",4)
	graph.add_theme_constant_override("v_separation",2)
	profile.add_child(graph)
	var need_index := 0
	for need: String in NEED_LABELS:
		if need_index < 6:
			_icon(graph,need_index+2,18)
		else:
			var symbol := _label(graph,NEED_SYMBOLS[need],17)
			symbol.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			symbol.add_theme_color_override("font_color",Color(NEED_COLORS[need_index]))
		_label(graph,NEED_LABELS[need],13)
		var meter := _meter(graph,NEED_COLORS[need_index])
		meter.custom_minimum_size.x = 30
		meter.accessibility_name = NEED_LABELS[need]
		need_bars[need] = meter
		var trend := _trend_indicator(graph)
		trend.custom_minimum_size.x = 25
		trend.add_theme_font_size_override("font_size",13)
		need_trends[need] = trend
		need_index += 1
	queue_status = _label(profile,"",14)
	queue_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	activity_resident_reference = _resident_reference(profile)
	friendship_status = _label(profile,"Relationships",14)
	friendship_status.add_theme_color_override("font_color",Color("a14c58"))
	friendship_scroll = ScrollContainer.new()
	friendship_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	friendship_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	friendship_scroll.follow_focus = true
	friendship_scroll.hide()
	profile.add_child(friendship_scroll)
	friendship_portraits = VBoxContainer.new()
	friendship_portraits.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	friendship_scroll.add_child(friendship_portraits)
	var care := HBoxContainer.new()
	profile.add_child(care)
	chat_button = _button(care,"Chat",func(): chat_opened.emit())
	chat_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for entry: String in ["Eat","Sleep","Laundry"]:
		var button := _button(care,entry,func(): home_action.emit(entry))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		home_buttons[entry] = button
	var toy_action: String = editor.Toys.PLAY
	home_buttons[toy_action] = _button(profile,toy_action,func(): home_action.emit(toy_action))
	home_buttons[toy_action].hide()
	home_buttons["Invite a friend to eat"] = _button(profile,"Invite a friend to eat",func(): home_action.emit("Invite a friend to eat"))
	work_status = _label(profile,"",14)
	work_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	work_button = _button(profile,"Assign to shop",func(): home_action.emit("Work"))
	restore_stats = _panel(surface,Control.PRESET_BOTTOM_RIGHT,Rect2(-154,-20,129,0))
	restore_stats.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_button(restore_stats,"Show stats",func(): stats_toggled.emit(true))

	residents_window = _panel(surface,Control.PRESET_CENTER,Rect2(-382,0,764,0))
	residents_window.grow_vertical = Control.GROW_DIRECTION_BOTH
	residents_window.visibility_changed.connect(fit_profile,CONNECT_DEFERRED)
	residents_window.minimum_size_changed.connect(_center_residents_window,CONNECT_DEFERRED)
	var window_stack := VBoxContainer.new()
	window_stack.add_theme_constant_override("separation",12)
	residents_window.add_child(window_stack)
	var window_header := HBoxContainer.new()
	window_stack.add_child(window_header)
	_icon(window_header,0,32)
	residents_title = _label(window_header,"Residents",24)
	residents_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_icon_button(window_header,9,"Close residents",func(): show_residents(false))
	resident_detail = HBoxContainer.new()
	resident_detail.add_theme_constant_override("separation",14)
	resident_detail.alignment = BoxContainer.ALIGNMENT_CENTER
	window_stack.add_child(resident_detail)
	var master := VBoxContainer.new()
	master.custom_minimum_size.x = 300
	resident_detail.add_child(master)
	var column_names := HBoxContainer.new()
	roster_search = _resident_search(master,_filter_roster)
	master.add_child(column_names)
	var name_heading := _label(column_names,"Resident",14)
	name_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var happiness_heading := _label(column_names,"Happiness",14)
	happiness_heading.custom_minimum_size.x = 104
	happiness_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_icon(column_names,8,25).tooltip_text = "Issues"
	residents_scroll = _resident_scroll(master)
	residents_scroll.custom_minimum_size.y = 344
	var column_end := Control.new()
	column_end.custom_minimum_size.x = residents_scroll.get_v_scroll_bar().get_combined_minimum_size().x + 2
	column_names.add_child(column_end)
	roster_row = VBoxContainer.new()
	roster_row.add_theme_constant_override("separation",8)
	roster_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	residents_scroll.add_child(roster_row)
	roster_empty = _label(master,"No residents match your search.",15)
	roster_empty.hide()
	residents_window.hide()

	var bed_width := 640.0
	bed_panel = _panel(surface,Control.PRESET_CENTER_TOP,Rect2(-bed_width/2.0,116,bed_width,0))
	bed_panel.custom_minimum_size.x = bed_width
	var bed_contents := VBoxContainer.new()
	bed_panel.add_child(bed_contents)
	var heading := HBoxContainer.new()
	bed_contents.add_child(heading)
	bed_owner_label = _label(heading,"",19)
	bed_owner_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bed_owner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bedding_back = _button(heading,"Back",_show_bedding.bind(false))
	_button(heading,"Close",func(): bed_picker_closed.emit())
	bed_assignment = VBoxContainer.new()
	bed_contents.add_child(bed_assignment)
	bed_owner_reference = _resident_reference(bed_assignment)
	bunk_switch = _button(bed_assignment,"",Callable())
	bed_status = _label(bed_assignment,"",16)
	bed_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bedding_button = _button(bed_assignment,"Change bedding",_show_bedding.bind(true))
	bed_create_button = _button(bed_assignment,"Create capybara",bed_creation_requested.emit)
	bed_options = _resident_picker(bed_assignment,"",bed_option_picked.emit)
	bedding_panel = VBoxContainer.new()
	bed_contents.add_child(bedding_panel)
	var bedding_group := ButtonGroup.new()
	for section: String in ["Plain sheet sets","Themed bedspreads"]:
		_label(bedding_panel,section,16)
		var choices := GridContainer.new()
		choices.columns = 2
		bedding_panel.add_child(choices)
		var art = editor.HomeArt
		var names: Array = art.PLAIN_SHEETS + [""] if section == "Plain sheet sets" else art.BEDSPREADS
		for bedding: String in names:
			var button := _button(choices,bedding if not bedding.is_empty() else "Frame default",bedding_picked.emit.bind(bedding))
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.toggle_mode = true
			button.button_group = bedding_group
			button.add_theme_font_size_override("font_size",15)
			button.add_theme_constant_override("icon_max_width",24)
			if not bedding.is_empty():
				button.icon = art.bedding_swatch(bedding)
			bedding_choices[bedding] = button
	bedding_feedback = _label(bedding_panel,"",15)
	bed_panel.minimum_size_changed.connect(_fit_bed_panel,CONNECT_DEFERRED)
	bed_panel.visibility_changed.connect(_fit_bed_panel,CONNECT_DEFERRED)
	surface.resized.connect(_fit_bed_panel,CONNECT_DEFERRED)
	build_panel.item_rect_changed.connect(_fit_bed_panel,CONNECT_DEFERRED)
	build_panel.visibility_changed.connect(_fit_bed_panel,CONNECT_DEFERRED)
	_show_bedding(false)
	for index in residents.size():
		add_resident(residents[index],index)
	bed_panel.hide()

	stand_panel = _panel(surface,Control.PRESET_CENTER_TOP,Rect2(-247,116,494,0))
	var stand := VBoxContainer.new()
	stand_panel.add_child(stand)
	var stand_heading := HBoxContainer.new()
	stand.add_child(stand_heading)
	stand_title = _label(stand_heading,"",19)
	stand_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(stand_heading,"Close",func(): stand_action.emit("Close"))
	stand_status = _label(stand,"",15)
	stand_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stand_staff = _workplace_staff(stand,stand_action.emit)
	stand_staff.staff_add.text = "Add operator"
	stand_picker = _resident_picker(stand_staff.menu,"",func(resident): workplace_resident_picked.emit(resident,true))
	stand_remove = _button(stand_staff.menu,"Remove operator",func(): stand_action.emit("Unassign"))
	stand_remove.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var stand_actions := HBoxContainer.new()
	stand.add_child(stand_actions)
	stand_visit = _button(stand_actions,"Visit",func(): stand_action.emit("Visit"))
	stand_visit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stand_visit.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	stand_change_visitor = _button(stand_actions,"Change visitor",func(): stand_action.emit("Change visitor"))
	stand_delete = _button(stand,"Delete venue (Undo available)",func(): stand_action.emit("Remove"))
	stand_panel.hide()

	fridge_panel = _panel(surface,Control.PRESET_CENTER_TOP,Rect2(-245,142,490,0))
	var fridge := VBoxContainer.new()
	fridge_panel.add_child(fridge)
	var fridge_heading := HBoxContainer.new()
	fridge.add_child(fridge_heading)
	var fridge_title := _label(fridge_heading,"Fridge",19)
	fridge_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(fridge_heading,"Close",func(): fridge_closed.emit())
	fridge_status = _label(fridge,"",15)
	fridge_assignee_reference = _resident_reference(fridge)
	refill_button = _button(fridge,"Refill fridge",func(): fridge_refill.emit())
	fridge_panel.hide()

	orange_tree_panel = _panel(surface,Control.PRESET_CENTER_TOP,Rect2(-145,142,290,0))
	var orange_tree := VBoxContainer.new()
	orange_tree_panel.add_child(orange_tree)
	var tree_heading := HBoxContainer.new()
	orange_tree.add_child(tree_heading)
	var tree_title := _label(tree_heading,"Orange tree",19)
	tree_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(tree_heading,"Close",orange_tree_panel.hide)
	orange_tree_status = _label(orange_tree,"",15)
	orange_tree_panel.hide()

	amenity_panel = _panel(surface,Control.PRESET_CENTER_TOP,Rect2(-165,142,330,0))
	var amenity := VBoxContainer.new()
	amenity_panel.add_child(amenity)
	var amenity_heading := HBoxContainer.new()
	amenity.add_child(amenity_heading)
	amenity_title = _label(amenity_heading,"",19)
	amenity_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(amenity_heading,"Close",amenity_panel.hide)
	amenity_status = _label(amenity,"",15)
	amenity_panel.hide()

	plush_panel = _panel(surface,Control.PRESET_CENTER_TOP,Rect2(-155,142,310,0))
	var plushes := VBoxContainer.new()
	plush_panel.add_child(plushes)
	var plush_heading := HBoxContainer.new()
	plushes.add_child(plush_heading)
	var plush_title := _label(plush_heading,"Plushie pile",19)
	plush_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(plush_heading,"Close",plush_panel.hide)
	plush_status = _label(plushes,"",15)
	var plush_help := _label(plushes,"The tables are full. Add a side table or recycle the extras.",15)
	plush_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	plush_error = _label(plushes,"Could not save the change.",15)
	recycle_button = _button(plushes,"Recycle plushies",func(): plushes_recycled.emit())
	plush_panel.hide()

	light_panel = _panel(surface,Control.PRESET_CENTER_BOTTOM,Rect2(-325,-20,650,0))
	light_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var lighting := VBoxContainer.new()
	light_panel.add_child(lighting)
	var light_heading := HBoxContainer.new()
	lighting.add_child(light_heading)
	light_title = _label(light_heading,"",19)
	light_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(light_heading,"Close",func(): light_action.emit("Close",null))
	var intensity_row := HBoxContainer.new()
	lighting.add_child(intensity_row)
	light_intensity = _label(intensity_row,"",16)
	light_intensity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	light_dim = _button(intensity_row,"−",func(): light_action.emit("Intensity",-10))
	light_dim.accessibility_name = "Dim light"
	light_brighten = _button(intensity_row,"+",func(): light_action.emit("Intensity",10))
	light_brighten.accessibility_name = "Brighten light"
	light_switch = _button(intensity_row,"",func(): light_action.emit("Switch",null))
	var swatches := HBoxContainer.new()
	lighting.add_child(swatches)
	_label(swatches,"Colour",16)
	for name_: String in LIGHT_COLOURS:
		var colour: Color = LIGHT_COLOURS[name_]
		var choice := _button(swatches,name_,func(): light_action.emit("Colour",colour))
		choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choice.toggle_mode = true
		var swatch := Image.create_empty(16,16,false,Image.FORMAT_RGBA8)
		swatch.fill(colour)
		choice.icon = ImageTexture.create_from_image(swatch)
		light_colours[colour] = choice
	light_error = _label(lighting,"Could not save lighting changes",15)
	light_error.hide()
	light_panel.hide()

	tree_light_panel = _panel(surface,Control.PRESET_CENTER_BOTTOM,Rect2(-300,-80,600,0))
	tree_light_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var tree_lighting := VBoxContainer.new()
	tree_light_panel.add_child(tree_lighting)
	var tree_lighting_heading := HBoxContainer.new()
	tree_lighting.add_child(tree_lighting_heading)
	_label(tree_lighting_heading,"Christmas tree lights",19).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(tree_lighting_heading,"Close",func(): tree_light_choice.emit(-1,0))
	var christmas = workshop_editor.Christmas
	for names: Array in [christmas.PATTERNS,christmas.PALETTES.keys()]:
		var axis := tree_light_buttons.size()
		var row := HBoxContainer.new()
		tree_lighting.add_child(row)
		_label(row,"Pattern" if axis == 0 else "Colours",16).custom_minimum_size.x = 76
		var choices: Array[Button] = []
		for index in names.size():
			var button := _button(row,names[index],func(): tree_light_choice.emit(axis,index))
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button.toggle_mode = true
			choices.append(button)
		tree_light_buttons.append(choices)
	tree_light_error = _label(tree_lighting,"Could not save the tree lights.",15)
	tree_light_panel.hide()

	grocery_panel = _panel(surface,Control.PRESET_CENTER_TOP,Rect2(-255,142,510,0))
	var grocery := VBoxContainer.new()
	grocery_panel.add_child(grocery)
	var grocery_header := HBoxContainer.new()
	grocery.add_child(grocery_header)
	var grocery_title := _label(grocery_header,"Willow Lane Grocery",21)
	grocery_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(grocery_header,"Close",func(): grocery_action.emit("Close"))
	grocery_buyer = _button(grocery,"",func(): grocery_action.emit("Buyer"))
	const Market = preload("res://scripts/home_life.gd")
	for type in ["Shelf","Chilled","Produce","Butcher"]:
		var section_group := VBoxContainer.new()
		grocery.add_child(section_group)
		_label(section_group,type,15)
		if type == "Butcher":
			grocery_butcher_section = section_group
		var items: Container
		if type == "Produce":
			var rows := GridContainer.new()
			rows.columns = 4
			items = rows
		else:
			items = HBoxContainer.new()
		section_group.add_child(items)
		for product: String in Market.PRODUCTS:
			var section := "Produce" if product in workshop_editor.Facilities.CROPS or product == workshop_editor.Facilities.ORANGES else (
				"Chilled" if product in Market.CHILLED else ("Butcher" if product in Market.BUTCHER_PRODUCTS else "Shelf"))
			if section != type:
				continue
			var button := _button(items,product,func(): grocery_action.emit(product))
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grocery_choices[product] = button
	grocery_status = _label(grocery,"",15)
	grocery_stocker_reference = _resident_reference(grocery)
	_button(grocery,"Restock displays",func(): grocery_action.emit("Restock"))
	grocery_manage = _button(grocery,"Manage grocery",func(): grocery_action.emit("Manage"))
	grocery_panel.hide()

	action = _button(surface, "", func(): interacted.emit())
	action.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	action.offset_left = -105
	action.offset_right = 105
	action.offset_top = -120
	action.offset_bottom = -71
	panels.append(action)
	action.hide()
	toy_panel = _panel(surface,Control.PRESET_CENTER_BOTTOM,Rect2(-238,-225,476,0))
	var toy_controls := VBoxContainer.new()
	toy_panel.add_child(toy_controls)
	toy_instructions = _label(toy_controls,"",15)
	toy_instructions.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toy_instructions.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toy_mix_ins = HBoxContainer.new()
	toy_mix_ins.alignment = BoxContainer.ALIGNMENT_CENTER
	toy_controls.add_child(toy_mix_ins)
	for kind: String in editor.Toys.MIX_INS:
		_button(toy_mix_ins,kind,func(): toy_mix_in.emit(kind))
	toy_panel.hide()
	talk_button = _button(surface,"Talk",func(): chat_opened.emit())
	talk_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	talk_button.offset_left = -105
	talk_button.offset_right = 105
	talk_button.offset_top = -173
	talk_button.offset_bottom = -124
	panels.append(talk_button)
	talk_button.hide()
	lift_down = _button(surface,"Lift down",func(): lift_descended.emit())
	lift_down.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	lift_down.offset_left = -105
	lift_down.offset_right = 105
	lift_down.offset_top = -173
	lift_down.offset_bottom = -124
	panels.append(lift_down)
	lift_down.hide()
	carry_panel = _panel(surface,Control.PRESET_CENTER_BOTTOM,Rect2(-224,-100,448,0))
	var placement := HBoxContainer.new()
	carry_panel.add_child(placement)
	carry_status = _label(placement,"",16)
	carry_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	carry_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_button(placement,"Cancel",func(): home_action.emit("Cancel pickup"))
	carry_panel.hide()
	chat_panel = _panel(surface,Control.PRESET_TOP_LEFT,Rect2(26,111,358,0))
	var conversation := VBoxContainer.new()
	chat_panel.add_child(conversation)
	var chat_header := HBoxContainer.new()
	conversation.add_child(chat_header)
	_label(chat_header,"Chat",22).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(chat_header,"Done",chat_panel.hide)
	chat_picker = _resident_picker(conversation,"Talk to",chat_target_picked.emit)
	chat_title = _label(conversation,"",16)
	chat_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var tones := HBoxContainer.new()
	conversation.add_child(tones)
	for tone: String in ["Nice","Funny","Mean","Flirty"]:
		var choice := _button(tones,tone,func(): chat_tone_picked.emit(tone))
		choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chat_choices[tone] = choice
	chat_line = _label(conversation,"",15)
	chat_reply = _label(conversation,"",16)
	for line: Label in [chat_line,chat_reply]:
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chat_panel.hide()
	_setup_resident_dialog()
	creator_shade = ColorRect.new()
	creator_shade.color = Color(.25,.16,.13,.42)
	surface.add_child(creator_shade)
	creator_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	creator = _panel(surface,Control.PRESET_CENTER,Rect2(-450,0,900,0))
	creator.grow_vertical = Control.GROW_DIRECTION_BOTH
	if touch_layout:
		creator.minimum_size_changed.connect(_center_creator,CONNECT_DEFERRED)
	creator.visibility_changed.connect(func():
		creator_shade.visible = creator.visible
		release_creator_input())
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation",10)
	creator.add_child(content)
	creator_title = _label(content,"Create a capybara",25)
	creator_home = _label(content,"",16)
	var creator_body := HBoxContainer.new()
	creator_body.add_theme_constant_override("separation",14)
	content.add_child(creator_body)
	var preview_column := VBoxContainer.new()
	creator_body.add_child(preview_column)
	var preview_panel := PanelContainer.new()
	preview_panel.add_theme_stylebox_override("panel",_style(Color("f5dfc2"),BORDER,12,0,0))
	preview_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview_column.add_child(preview_panel)
	creator_preview = TextureRect.new()
	var preview := creator_preview
	preview.custom_minimum_size = Vector2(242,278)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.mouse_default_cursor_shape = Control.CURSOR_DRAG
	preview.focus_mode = Control.FOCUS_ALL
	preview.accessibility_name = "Capybara preview. Use the arrow keys to rotate."
	preview.gui_input.connect(_creator_preview_keys)
	preview_panel.add_child(preview)
	_label(preview_column,"Drag to rotate",14).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	creator_view = _preview_viewport(preview,true)
	creator_view.size = Vector2i(242,278)
	creator_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	preview.texture = _preview_texture(creator_view,Vector3(0,.84,0),Vector3(.85,.32,3),1.96)
	var form := VBoxContainer.new()
	form.add_theme_constant_override("separation",8)
	form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	creator_body.add_child(form)
	creator_name_fields = VBoxContainer.new()
	form.add_child(creator_name_fields)
	_label(creator_name_fields,"Name",16)
	var name_row := HBoxContainer.new()
	creator_name_fields.add_child(name_row)
	creator_name = LineEdit.new()
	creator_name.placeholder_text = "e.g. Maple"
	creator_name.accessibility_name = "Capybara name"
	creator_name.max_length = 24
	creator_name.custom_minimum_size.y = 44
	creator_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(creator_name)
	random_name_button = _button(name_row,"Random name",_random_creator_name)
	creator_name.text_changed.connect(func(_text):
		if not confirm_creation.disabled:
			creator_error.text = "")
	var tabs := HBoxContainer.new()
	form.add_child(tabs)
	creator_scroll = ScrollContainer.new()
	creator_scroll.custom_minimum_size.y = 342
	creator_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	creator_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	creator_scroll.follow_focus = true
	creator_scroll.get_v_scroll_bar().value_changed.connect(func(_value: float): _queue_creator_previews())
	creator_scroll.resized.connect(_queue_creator_previews)
	form.add_child(creator_scroll)
	outfit_scenario = OptionButton.new()
	outfit_scenario.accessibility_name = "Outfit scenario"
	outfit_scenario.custom_minimum_size.y = 44
	for scenario: String in Resident.OUTFIT_SCENARIOS:
		outfit_scenario.add_item(scenario)
	outfit_scenario.item_selected.connect(func(_index): _show_creator_category("Clothes"))
	form.add_child(outfit_scenario)
	form.move_child(outfit_scenario,creator_scroll.get_index())
	var appearance := VBoxContainer.new()
	appearance.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	appearance.add_theme_constant_override("separation",10)
	creator_scroll.add_child(appearance)
	creator_charm_options = VBoxContainer.new()
	appearance.add_child(creator_charm_options)
	var positions := HBoxContainer.new()
	creator_charm_options.add_child(positions)
	var charm_label := _label(positions,"Croc charms",16)
	charm_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for caption in ["Left","Centre","Right"]:
		var slot := creator_charm_slots.size()
		var choice := _button(positions,caption,func():
			creator_charm_slot = slot
			_show_croc_charms())
		choice.toggle_mode = true
		choice.accessibility_name = caption + " charm position"
		creator_charm_slots.append(choice)
	var charms := HBoxContainer.new()
	creator_charm_options.add_child(charms)
	for caption: String in Resident.Shoes.CHARMS:
		var index := creator_charm_buttons.size()
		var choice := _button(charms,caption,func():
			creator_charms[creator_charm_slot] = index
			creator_model.wear_shoes(Resident.Shoes.CROCS,creator_charms)
			_show_croc_charms()
			_frame_creator_preview())
		choice.toggle_mode = true
		choice.add_theme_font_size_override("font_size",14)
		choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choice.accessibility_name = caption + " charm" if index > 0 else "Remove charm"
		creator_charm_buttons.append(choice)
	creator_charm_options.hide()
	creator_grid = GridContainer.new()
	creator_grid.columns = 4
	appearance.add_child(creator_grid)
	for category: String in ["Clothes","Capes","Shoes","Extras","Fur","Body","Expression","Workwear"]:
		var tab := _button(tabs,category,func():
			creator_categories[category].grab_focus()
			_show_creator_category(category))
		tab.toggle_mode = true
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		creator_categories[category] = tab
		creator_cards[category] = []
	for label: String in Resident.scenario_choices("Casual"):
		_add_creator_card("Clothes",Resident.CLOTHES.find(label),label)
	for scenario: String in Resident.OUTFIT_SCENARIOS.slice(1):
		creator_cards[scenario] = []
		_add_creator_card(scenario,-1,"Default")
		for label: String in Resident.scenario_choices(scenario):
			_add_creator_card(scenario,Resident.CLOTHES.find(label),label)
	for index in Resident.CAPE_CHOICES.size():
		_add_creator_card("Capes",index,Resident.CAPE_CHOICES[index])
	for index in Resident.Shoes.STYLES.size():
		_add_creator_card("Shoes",index,Resident.Shoes.STYLES[index])
	var extras := Resident.extra_choices()
	for index in extras.size():
		if index != Resident.SANTA_HAT and not extras[index].is_empty():
			_add_creator_card("Extras",index,extras[index])
	for index in Resident.EXPRESSIONS.size():
		_add_creator_card("Expression",index,Resident.EXPRESSIONS[index])
	_add_creator_card("Body",0,"Adult")
	_add_creator_card("Body",1,"Child")
	creator_body_options = VBoxContainer.new()
	appearance.add_child(creator_body_options)
	_add_creator_slider(creator_body_options,"Height",Resident.BODY_SHAPE_MIN,Resident.BODY_SHAPE_MAX)
	_add_creator_slider(creator_body_options,"Width",Resident.BODY_SHAPE_MIN,Resident.BODY_SHAPE_MAX)
	creator_fur_options = VBoxContainer.new()
	appearance.add_child(creator_fur_options)
	_build_creator_patterns()
	_label(creator_fur_options,"Presets",16)
	var presets := HBoxContainer.new()
	creator_fur_options.add_child(presets)
	for label: String in Resident.COATS:
		var chip := _add_fur_chip(presets)
		_set_fur_chip(chip,Resident.COATS[label],label)
		creator_fur_presets[label] = chip
	_label(creator_fur_options,"Recent colours",16)
	var recents := HBoxContainer.new()
	creator_fur_options.add_child(recents)
	creator_recent_empty = _label(recents,"Saved colours will appear here.",14)
	creator_recent_empty.custom_minimum_size.y = 44
	creator_recent_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for index in RECENT_FUR_LIMIT:
		var chip := _add_fur_chip(recents)
		chip.custom_minimum_size.x = 68
		chip.size_flags_horizontal = Control.SIZE_FILL
		creator_recent_buttons.append(chip)
		chip.hide()
	var custom_colour := HBoxContainer.new()
	creator_fur_options.add_child(custom_colour)
	_label(custom_colour,"Custom colour",16)
	creator_fur_swatch = ColorRect.new()
	creator_fur_swatch.custom_minimum_size = Vector2(45,24)
	creator_fur_swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_colour.add_child(creator_fur_swatch)
	_add_creator_slider(creator_fur_options,"Hue",0,1)
	_add_creator_slider(creator_fur_options,"Saturation",0,1)
	_add_creator_slider(creator_fur_options,"Brightness",0,1)
	var hue := _creator_colour_track(creator_sliders["Hue"])
	hue.set_color(0,Color.RED)
	hue.set_color(1,Color.RED)
	for stop in range(1,6):
		hue.add_point(stop/6.0,Color.from_hsv(stop/6.0,1,1))
	_creator_colour_track(creator_sliders["Saturation"])
	_creator_colour_track(creator_sliders["Brightness"])
	creator_error = _label(content,"",16)
	var actions := HBoxContainer.new()
	content.add_child(actions)
	_button(actions,"Cancel",close_appearance)
	random_resident_button = _button(actions,"Random capybara",func(): random_resident_requested.emit(creator_bed))
	outfit_shopping_button = _button(actions,"Shop for outfits",func(): outfit_shopping_requested.emit())
	confirm_creation = _button(actions,"Create",_submit_creation)
	confirm_creation.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	done = _button(actions,"Save changes",func(): appearance_saved.emit(creator_model))
	done.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	creator_name.text_submitted.connect(func(_text): _submit_creation())
	creator.hide()
	camera_menu = _panel(surface,Control.PRESET_TOP_LEFT,Rect2())
	var camera_controls: Container
	if touch_layout:
		var grid := GridContainer.new()
		grid.columns = 2
		camera_controls = grid
	else:
		camera_controls = VBoxContainer.new()
	camera_menu.add_child(camera_controls)
	camera_zoom_in = _button(camera_controls,"+  Zoom in",func(): zoomed.emit(ZOOM_STEP))
	camera_zoom_in.accessibility_name = "Zoom in"
	_button(camera_controls,"−  Zoom out",func(): zoomed.emit(1.0 / ZOOM_STEP)).accessibility_name = "Zoom out"
	_button(camera_controls,"↶  Rotate left",func(): camera_turned.emit(-1))
	_button(camera_controls,"↷  Rotate right",func(): camera_turned.emit(1))
	if touch_layout:
		_button(camera_controls,"Tilt up",func(): camera_tilted.emit(1))
		_button(camera_controls,"Tilt down",func(): camera_tilted.emit(-1))
		_button(camera_controls,"Reset angle",func(): camera_reset.emit())
	_button(camera_controls,"Postcard camera",func(): postcard_opened.emit())
	_button(camera_controls,"Movie Studio",func(): movie_studio_opened.emit())
	_button(camera_controls,"Look at the sky",func(): sky_opened.emit())
	ambience_button = _button(camera_controls,"Mute ambience",func(): ambience_toggled.emit())
	var pan := _button(camera_controls,"Pan",func():
		close_camera_menu()
		build_action.emit("Pan"))
	pan.toggle_mode = true
	pan.tooltip_text = "Pan the camera by dragging"
	edit_buttons["Pan"] = pan
	camera_menu.hide()
	surface.resized.connect(_position_camera_menu,CONNECT_DEFERRED)
	show_resident(null, 0)
	set_process(touch_layout)

func _process(_delta: float) -> void:
	var keyboard := DisplayServer.virtual_keyboard_get_height() if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) else 0
	_layout_touch_hud(keyboard)

func _layout_touch_hud(keyboard: int) -> void:
	fit_touch_surface(surface,keyboard)
	if keyboard_visible != (keyboard > 0):
		keyboard_visible = keyboard > 0
		creator_scroll.custom_minimum_size.y = 104 if keyboard_visible else 342
		creator_preview.custom_minimum_size.y = 180 if keyboard_visible else 278
		residents_scroll.custom_minimum_size.y = 140 if keyboard_visible else 344
		(catalog_search.get_parent() as Control).custom_minimum_size.y = 104 if keyboard_visible else 240
		type_scroll.custom_minimum_size.y = 140 if keyboard_visible else 350
		_fit_panel_height.call_deferred(type_panel)
		_center_creator.call_deferred()

func _center_creator() -> void:
	var half := creator.get_combined_minimum_size()/2
	var half_width := maxf(450,half.x)
	creator.offset_left = -half_width
	creator.offset_right = half_width
	creator.offset_top = -half.y
	creator.offset_bottom = half.y

static func fit_touch_surface(control: Control, keyboard := 0) -> void:
	var viewport := control.get_viewport()
	var full := viewport.get_visible_rect()
	var window_rect := Rect2(Vector2.ZERO,Vector2(control.get_window().size))
	var safe := window_rect.intersection(Rect2(DisplayServer.get_display_safe_area()))
	if not safe.has_area():
		safe = window_rect
	if keyboard > 0:
		safe.end.y = minf(safe.end.y,maxf(safe.position.y,window_rect.end.y-keyboard))
	var region := (viewport.get_stretch_transform().affine_inverse()*safe).intersection(full)
	if not region.has_area():
		return
	control.offset_left = region.position.x
	control.offset_top = region.position.y
	control.offset_right = region.end.x-full.end.x
	control.offset_bottom = region.end.y-full.end.y

func _fit_profile(profile: VBoxContainer) -> void:
	# Allow for the card header and, when docked, the Residents window header.
	var reserved_height := 176 if card.get_parent() == resident_detail else 108
	profile_scroll.custom_minimum_size.y = minf(profile.get_combined_minimum_size().y,maxf(0,surface.size.y-reserved_height))

func _fit_card() -> void:
	if card.get_parent() == surface:
		card.offset_top = card.offset_bottom - card.get_combined_minimum_size().y

func _fit_town_prompt() -> void:
	var minimum := makeup_prompt.get_combined_minimum_size()
	if mayor_prompt_content.visible:
		var half_width := maxf(410,minimum.x)*.5
		makeup_prompt.offset_left = -half_width
		makeup_prompt.offset_right = half_width
	else:
		makeup_prompt.offset_left = -26 - minimum.x
		makeup_prompt.offset_right = -26
	makeup_prompt.size.y = minimum.y

func _toggle_mayor_prompt() -> void:
	var minimised := mayor_prompt_content.visible
	mayor_prompt_content.visible = not minimised
	mayor_prompt_toggle.text = "" if minimised else "−"
	mayor_prompt_toggle.custom_minimum_size = Vector2.ONE*TOUCH_TARGET if minimised or touch_layout else Vector2(45,44)
	mayor_prompt_toggle.tooltip_text = "Open mayor messages" if minimised else "Minimise mayor prompts"
	mayor_prompt_toggle.accessibility_name = mayor_prompt_toggle.tooltip_text
	mayor_prompt_badge.visible = minimised
	_update_mayor_prompt_icon()
	if minimised:
		makeup_prompt.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	else:
		makeup_prompt.remove_theme_stylebox_override("panel")
	makeup_prompt.set_anchors_preset(Control.PRESET_TOP_RIGHT if minimised else Control.PRESET_CENTER_TOP)
	makeup_prompt.offset_top = 100 if minimised else 22
	_fit_town_prompt()

func show_mayor_portrait(mayor: Resident) -> void:
	show_resident_reference(mayor_portrait,mayor,"",true)
	_update_mayor_prompt_icon()

func _update_mayor_prompt_icon() -> void:
	if mayor_prompt_content.visible:
		mayor_prompt_toggle.icon = null
	else:
		mayor_prompt_toggle.icon = mayor_portrait.icon if mayor_portrait.visible else mayor_prompt_placeholder

func _center_residents_window() -> void:
	var half_height := residents_window.get_combined_minimum_size().y * .5
	residents_window.offset_top = -half_height
	residents_window.offset_bottom = half_height

func _toggle_camera_menu() -> void:
	if camera_menu.visible:
		close_camera_menu()
		return
	edit_buttons["Pan"].visible = build_panel.visible and not touch_layout
	camera_button.set_pressed_no_signal(true)
	camera_menu.show()
	camera_menu.move_to_front()
	_position_camera_menu()
	camera_zoom_in.grab_focus()

func _position_camera_menu() -> void:
	if not camera_menu.visible:
		return
	camera_menu.reset_size()
	var anchor := camera_button.get_global_rect()
	var bounds := surface.get_global_rect()
	camera_menu.global_position = Vector2(clampf(anchor.position.x,bounds.position.x,bounds.end.x-camera_menu.size.x),
		clampf(anchor.end.y+10,bounds.position.y,maxf(bounds.position.y,bounds.end.y-camera_menu.size.y)))

func close_camera_menu() -> void:
	if camera_menu.visible:
		var focused := get_viewport().gui_get_focus_owner()
		camera_menu.hide()
		camera_button.set_pressed_no_signal(false)
		if focused != null and camera_menu.is_ancestor_of(focused) and camera_button.is_visible_in_tree():
			camera_button.grab_focus()

func over_camera_menu(at: Vector2) -> bool:
	return camera_menu.get_global_rect().has_point(at) or camera_button.get_global_rect().has_point(at)

func _build_icon_button(row: HBoxContainer, action: String, icon: Texture2D, show_label := false) -> Button:
	var button := _button(row,action if show_label else "",func(): build_action.emit(action))
	button.icon = icon
	button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT if show_label else HORIZONTAL_ALIGNMENT_CENTER
	button.tooltip_text = action
	button.accessibility_name = action
	return button

func _preview_card(parent: Control, entry: String, callback: Callable) -> Button:
	var button := _button(parent,entry,callback)
	button.toggle_mode = true
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size = Vector2(122,94)
	button.add_theme_font_size_override("font_size",14)
	button.add_theme_constant_override("icon_max_width",88)
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.tooltip_text = entry
	return button

func _catalog_card(parent: Control, caption: String, callback: Callable) -> Button:
	var button := _preview_card(parent,caption,callback)
	button.custom_minimum_size.y = 132
	button.expand_icon = true
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return button

func _preview_viewport(parent: Control, appearance := false) -> SubViewport:
	var view := SubViewport.new()
	if appearance:
		if creator_lighting == null:
			creator_lighting = Environment.new()
			creator_lighting.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			creator_lighting.ambient_light_color = Color("fff0df")
			creator_lighting.ambient_light_energy = .38
		view.world_3d = World3D.new()
		view.world_3d.environment = creator_lighting
	else:
		view.own_world_3d = true
	view.transparent_bg = true
	view.size = Vector2i(88,62)
	view.msaa_3d = Viewport.MSAA_2X
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	parent.add_child(view)
	return view

func _preview_texture(view: SubViewport, target: Vector3, offset: Vector3, size: float) -> Texture2D:
	var lens := Camera3D.new()
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.size = size
	view.add_child(lens)
	lens.look_at_from_position(target+offset,target)
	lens.current = true
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = Vector3(-48,-33,0)
	view.add_child(lamp)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-32,132,0)
	fill.light_energy = .52
	view.add_child(fill)
	return view.get_texture()

func _piece_preview(editor: Node3D, entry: String, button: Button) -> Texture2D:
	var view := _preview_viewport(button)
	var stage := Node3D.new()
	view.add_child(stage)
	var layer := 3 if entry in editor.WALLS else 0
	if editor.is_wall_decoration(entry):
		layer = 5
	editor.draw_piece(stage,Vector4i(0,0,0,layer),[entry,0],false,true)
	stage.get_child(0).position = Vector3.ZERO
	if entry == editor.SCOOTER_RAMP:
		return _preview_texture(view,Vector3.UP*.14,Vector3(.8,.9,1.6),.96)
	if entry in editor.Toys.ITEMS:
		return _preview_texture(view,Vector3.UP*.15,Vector3(.40,.50,1),.49)
	if entry in editor.Facilities.CEILING_LIGHTS:
		return _preview_texture(view,Vector3(0,-.14,0),Vector3(1,-1.15,2),.83)
	if entry in editor.Facilities.HOME_DECOR:
		var tall_decor: bool = entry in [editor.Facilities.VENUS,"Grandfather clock","Folding screen"]
		return _preview_texture(view,Vector3(0,.58 if tall_decor else .34,0),Vector3(.8,.65,3),1.43 if tall_decor else .99)
	if entry in editor.Landscape.NATURAL:
		return _preview_texture(view,Vector3.UP*.18,Vector3(.8,.9,1.6),.78)
	if editor.EntranceSigns.placards.has(entry):
		return _preview_texture(view,Vector3(0,.59,.09),Vector3(.28,.20,3),.72)
	if editor.EntranceSigns.designs.has(entry):
		return _preview_texture(view,Vector3(0,.64,0),Vector3(.29,.22,3),1.34)
	if entry in editor.Signs.CUSTOM:
		var mounted: bool = editor.is_wall_decoration(entry)
		return _preview_texture(view,Vector3(0,.66 if mounted else .47,0),
			Vector3(.35,.25,3),.70 if mounted else 1.02)
	if entry in editor.Facilities.RUG_STYLES:
		var rug_size: Vector2i = editor.Facilities.rug_size(entry)
		return _preview_texture(view,Vector3.ZERO,Vector3(1,5,1),rug_size.y*editor.STEP*1.25)
	if entry == editor.Facilities.SPA_TUB:
		return _preview_texture(view,Vector3.UP*.23,Vector3(1.6,2.6,3),1.95)
	if entry == editor.Facilities.SQUARE_CAFE_TABLE:
		return _preview_texture(view,Vector3.UP*.29,Vector3(2,2,3),2.23)
	if entry in editor.MATERIAL_FLOORS:
		return _preview_texture(view,Vector3.ZERO,Vector3(.6,4,1),1.04)
	if entry in editor.Facilities.PLAY_EQUIPMENT:
		var playground = editor.FacilityArt.Playground
		var size: Vector2i = playground.footprint(entry)
		var height: float = playground.HEIGHTS[entry]
		var center := Vector3((size.x-1)*editor.STEP,height,(size.y-1)*editor.STEP)*.5
		return _preview_texture(view,center,Vector3(2,1.7,3),1.35*maxf(height,maxi(size.x,size.y)*editor.STEP))
	if entry in editor.Facilities.BUNK_BEDS and entry != editor.Facilities.BUNK_BED:
		return _preview_texture(view,Vector3(0,.77,.40),Vector3(2,1.6,3),2.50)
	if entry in editor.Facilities.TALL_BEDS:
		return _preview_texture(view,Vector3(0,.64,.40),Vector3(2,1.6,3),2.25)
	if entry in [editor.Facilities.PRINCESS_BED,editor.Facilities.CLOUD_BED,editor.Facilities.BOAT_BED]:
		return _preview_texture(view,Vector3(0,.48,.38),Vector3(1.65,1.6,3),1.90)
	var bed_sized: bool = entry in editor.Facilities.BEDS or entry == editor.Facilities.EXAM_TABLE
	var tall: bool = layer >= 3 or entry in ["Mirror","Clothes rack","Fitting mirror",workshop_editor.Facilities.FITTING_BOOTH,"Evidence locker"] + workshop_editor.Facilities.FRIDGES + workshop_editor.Facilities.LAMPS
	var target := Vector3(0,.51 if tall else .20, .33 if bed_sized else 0.0)
	if entry in editor.SOLID_WALL_DECOR:
		return _preview_texture(view,Vector3(0,.595,0),Vector3(.25,.2,3),.78 if entry in editor.Facilities.CLINIC_WALL_DECOR else .63)
	if entry in editor.MATERIAL_WALLS:
		return _preview_texture(view,Vector3(0,.46,0),Vector3(.65,.4,3),1.08)
	if entry == editor.Facilities.PAW_SCALE:
		return _preview_texture(view,Vector3.ZERO,Vector3(.45,3,1),.88)
	if entry == "Frosted privacy screen":
		return _preview_texture(view,Vector3(0,.60,0),Vector3(1,1,3),1.45)
	if entry == editor.Facilities.CROP_BED:
		return _preview_texture(view,Vector3(.4,.2,.4),Vector3(2,2,3),2.20)
	if entry in ["Bench","Pond"] + editor.STANDS + workshop_editor.Facilities.COUCHES:
		target += Vector3(.4,.2,.4 if entry == "Pond" else 0.0)
	elif entry in editor.Landscape.TREES + [editor.Christmas.TREE]:
		target.y = .8
	elif entry == editor.Christmas.LIGHTS:
		target.y = .82
	elif entry == editor.Facilities.DELIVERY_DRONE:
		target.y = .52
	elif entry == editor.Facilities.DRINKING_FOUNTAIN:
		target.y = .45
	elif entry in editor.Landscape.ITEMS:
		target.y = .42 if entry in editor.Landscape.FOUNTAINS + ["Garden lantern","Birdhouse",editor.Facilities.FERN] else .22
		return _preview_texture(view,target,Vector3(2.0,2.0,3),1.32)
	var wide: bool = entry in editor.Landscape.TREES + ["Bench","Pond",editor.Christmas.TREE] + editor.STANDS + workshop_editor.Facilities.COUCHES
	var size := 2.05 if bed_sized or wide else (1.70 if tall or entry in workshop_editor.Facilities.FIXTURES else 1.45)
	return _preview_texture(view,target,Vector3(2.0,2.0,3),size)

func _appearance_thumbnail(category: String, index: int, button: Button) -> Texture2D:
	var view := _preview_viewport(button,true)
	view.size = Vector2i(112,78)
	var model := Resident.new()
	view.add_child(model)
	var clothes := maxi(0,index) if category == "Clothes" or category in Resident.OUTFIT_SCENARIOS else 0
	var extra := index if category == "Extras" else 0
	var coat: String = Resident.COATS["Honey"]
	var child := (category == "Workwear" and creator_resident.is_child) or (category == "Body" and index == 1)
	model.assemble("Preview",coat,"",Vector2i(clothes,extra),child)
	if category == "Swim" and index == -1:
		model.wear_swimsuit(true)
		return _preview_texture(view,Vector3(0,.56,.10),Vector3(.7,.25,3),1.14)
	if category == "Shoes":
		model.wear_shoes(index,Vector3i.ZERO)
		_show_shoe_detail(model,true)
		model.legs[0].hide()
		return _preview_texture(view,Vector3(model.shoe_mounts[1].global_position.x,.115,.07),Vector3(1.35,1.16,3),.34)
	if category == "Workwear":
		var style: String = creator_resident.workwear_choices()[index] if index > 0 else ""
		if style == Resident.NO_WORKWEAR:
			model.wear(false,creator_choices["Clothes"])
			model.wear(true,creator_choices["Extras"])
			model.wear_cape(creator_choices["Capes"])
			model.wear_shoes(creator_choices["Shoes"],creator_charms)
		model.wear_uniform(creator_resident.uniform,creator_resident.uniform_extra,creator_resident.uniform_role,style)
		return _preview_texture(view,Vector3(0,.43 if child else .56,.10),Vector3(.7,.25,3),.88 if child else 1.14)
	if category == "Expression":
		model.set_expression(index)
		return _preview_texture(view,model.head_space.to_global(Vector3(0,1.22,.18)),Vector3(0,.1,3),.88)
	if extra >= Resident.FIRST_HAT:
		var label: String = Resident.extra_choices()[extra]
		if label == Resident.STETHOSCOPE:
			return _preview_texture(view,Vector3(0,.68,.20),Vector3(.25,.12,3),.73)
		var height := 1.61 if label == "Boba tea hat" else 1.49
		var angle := Vector3(1.65,.85,3) if label.ends_with("trucker cap") else Vector3(.85,.48,3)
		return _preview_texture(view,model.head_space.to_global(Vector3(0,height,.14)),angle,.98)
	if extra >= 2:
		return _preview_texture(view,model.head_space.to_global(Vector3(0,1.52 if extra == Resident.SANTA_HAT else 1.43,.12)),Vector3(.7,.35,3),.98)
	if extra == 1:
		return _preview_texture(view,Vector3(0,.84,.12),Vector3(.7,.2,3),.95)
	if clothes > 0 and Resident.CLOTHES[clothes] in Resident.Wardrobe.ANIMAL_SUITS:
		return _preview_texture(view,Vector3(0,.91,0),Vector3(.7,.3,3),2.02)
	if category == "Capes":
		model.wear_cape(index)
		return _preview_texture(view,Vector3(0,.56,-.12),Vector3(1.5,.45,-3),1.14)
	if clothes > 0:
		return _preview_texture(view,Vector3(0,.56,.10),Vector3(.7,.25,3),1.14)
	return _preview_texture(view,Vector3(0,.83,0),Vector3(.7,.3,3),1.88)

func add_resident(resident: Resident, index: int) -> void:
	var button := _button(roster_row,"",func(): resident_picked.emit(index))
	button.custom_minimum_size.y = RESIDENT_ROW_HEIGHT
	button.toggle_mode = true
	button.tooltip_text = resident.resident_name
	button.accessibility_name = resident.resident_name
	var inset := MarginContainer.new()
	button.add_child(inset)
	inset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right"]:
		inset.add_theme_constant_override("margin_"+side,9)
	inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inset.add_child(row)
	var face := TextureRect.new()
	face.custom_minimum_size = Vector2(46,46)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(face)
	roster_faces.append(face)
	var name_label := _label(row,resident.resident_name,16)
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var meter := _meter(row,NEED_COLORS[0])
	meter.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	meter.accessibility_name = "Happiness"
	happiness_bars.append(meter)
	happiness_trends.append(_trend_indicator(row))
	var warning := _icon(row,8,26)
	warning.self_modulate.a = 0.0
	resident_warnings.append(warning)
	names.append(button)
	_filter_roster(roster_search.text)

func _workplace_staff(parent: Control, action: Callable, compact := false) -> WorkplaceStaff:
	var staff := WorkplaceStaff.new()
	parent.add_child(staff)
	var summary: Container = staff
	if compact:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_END
		staff.add_child(row)
		summary = row
	staff.portraits = HFlowContainer.new()
	staff.portraits.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary.add_child(staff.portraits)
	staff.toggle = _button(summary,"",func():
		staff.menu.visible = not staff.menu.visible
		action.call("Staff menu"))
	staff.toggle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	staff.menu = VBoxContainer.new()
	staff.add_child(staff.menu)
	staff.staff_choices = HFlowContainer.new()
	staff.menu.add_child(staff.staff_choices)
	staff.worker_choice = _button(staff.staff_choices,"",func(): action.call("Choose worker"))
	staff.worker_choice.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	staff.worker_choice.expand_icon = true
	staff.worker_choice.add_theme_constant_override("icon_max_width",34)
	staff.staff_add = _button(staff.staff_choices,"Add worker",func():
		staff.worker_index = -1
		action.call("Staff selection"))
	staff.staff_add.toggle_mode = true
	staff.menu.hide()
	return staff

func show_workplace_staff(panel: WorkplaceStaff, staff: Array, max_staff: int) -> void:
	if staff.is_empty():
		panel.menu.show()
	elif not panel.toggle.visible:
		# The first assignment ends the automatic picker.
		panel.menu.hide()
		panel.worker_index = 0
	panel.toggle.visible = not staff.is_empty()
	panel.toggle.text = "Hide staffing" if panel.menu.visible else "Manage staff"
	panel.portraits.visible = not staff.is_empty() and not panel.menu.visible
	panel.staff_choices.visible = not staff.is_empty()
	show_resident_references(panel.portraits,staff)
	if panel == facility_staff:
		for portrait: Button in panel.portraits.get_children():
			portrait.custom_minimum_size.x = minf(portrait.custom_minimum_size.x,230)
	panel.staff_add.visible = not staff.is_empty() and staff.size() < max_staff
	if panel.worker_index >= staff.size() or (panel.worker_index < 0 and staff.size() >= max_staff):
		panel.worker_index = staff.size()-1
	panel.staff_add.set_pressed_no_signal(panel.worker_index < 0)
	panel.worker_choice.visible = not staff.is_empty()
	panel.worker_choice.disabled = staff.size() == 1 and panel.worker_index >= 0
	panel.worker_choice.text = "Choose worker" if panel.worker_index < 0 else staff[panel.worker_index].resident_name
	panel.worker_choice.accessibility_name = "Choose worker" if panel.worker_index < 0 else "Current worker is " + panel.worker_choice.text
	if not panel.worker_choice.disabled:
		panel.worker_choice.text += "  ›"
	if panel.worker_index >= 0:
		panel.worker_choice.icon = resident_portrait(staff[panel.worker_index])
	else:
		panel.worker_choice.icon = null

func _resident_reference(parent: Control) -> Button:
	var button := _button(parent,"",Callable())
	button.pressed.connect(func(): resident_reference_opened.emit(button.get_meta("resident")))
	button.custom_minimum_size = Vector2(125,56)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width",50)
	button.add_theme_font_size_override("font_size",15)
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.hide()
	return button

func show_resident_references(parent: Container, residents: Array, captions: Array[String] = []) -> void:
	while parent.get_child_count() < residents.size():
		_resident_reference(parent)
	for index in parent.get_child_count():
		var resident: Resident = residents[index] if index < residents.size() else null
		show_resident_reference(parent.get_child(index),resident,captions[index] if index < captions.size() else "")

func show_friends(friends: Array, captions: Array[String]) -> void:
	friendship_status.visible = not friends.is_empty()
	friendship_scroll.visible = friendship_status.visible
	show_resident_references(friendship_portraits,friends,captions)
	if friendship_scroll.visible:
		var row_height: float = friendship_portraits.get_child(0).get_combined_minimum_size().y
		var rows := mini(friends.size(),2)
		friendship_scroll.custom_minimum_size.y = rows * row_height + (rows - 1) * friendship_portraits.get_theme_constant("separation")

func show_resident_reference(button: Button, resident: Resident, caption := "", portrait_only := false) -> void:
	button.visible = resident != null
	if resident == null:
		return
	var text := "" if portrait_only else (resident.resident_name if caption.is_empty() else caption) + "  ›"
	if button.text != text:
		button.text = text
		if button.get_parent() is HFlowContainer:
			var font := button.get_theme_font("font")
			var width := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,button.get_theme_font_size("font_size")).x
			button.custom_minimum_size.x = clampf(width + 76,125,310)
	button.tooltip_text = "Inspect " + resident.resident_name
	button.accessibility_name = button.tooltip_text
	button.set_meta("resident",resident)
	button.icon = resident_portrait(resident)

func resident_portrait(resident: Resident) -> Texture2D:
	var appearance := [resident.coat_color,resident.fur_pattern,resident.fur_accents,resident.body_shape,resident.clothes,resident.extra,
		resident.uniform,resident.uniform_extra,resident.uniform_role,resident.uniform_style,
		resident.wearing_casual,resident.expression,resident.has_blush,resident.makeup_image]
	var cached: Dictionary = resident_portraits.get(resident,{})
	if cached.get("appearance") == appearance:
		return cached.texture
	if not cached.is_empty():
		cached.view.queue_free()
	var photo := _preview_viewport(surface)
	photo.size = Vector2i(112,112)
	var model := Resident.new()
	photo.add_child(model)
	model.assemble("",resident.coat_color,"",Vector2i(resident.clothes,resident.extra),resident.is_child)
	model.set_fur_pattern(resident.fur_pattern,resident.fur_accents)
	model.set_body_shape(resident.body_shape)
	model.wear_uniform(resident.uniform,resident.uniform_extra,resident.uniform_role,resident.uniform_style)
	model.preview_casual(resident.wearing_casual)
	model.set_expression(resident.expression)
	if resident.makeup_image != null:
		model.set_makeup(resident.makeup_image)
	elif resident.has_blush:
		model.apply_blush()
	var face_center := model.head_space.to_global(Vector3(0,1.31,.10))
	var texture := _preview_texture(photo,face_center,Vector3(.68,.10,3),.91 if resident.is_child else 1.07)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-18,10,0)
	light.light_energy = .65
	photo.add_child(light)
	resident_portraits[resident] = {"view":photo,"appearance":appearance,"texture":texture}
	return texture

func _resident_search(parent: Control, changed: Callable) -> LineEdit:
	var search := _search_field(parent,"Search by name",changed)
	search.hide()
	return search

func _search_field(parent: Control, placeholder: String, changed: Callable) -> LineEdit:
	var search := LineEdit.new()
	search.placeholder_text = placeholder
	search.accessibility_name = placeholder
	search.clear_button_enabled = true
	search.text_changed.connect(changed)
	parent.add_child(search)
	return search

func _resident_scroll(parent: Control) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	scroll.follow_focus = true
	parent.add_child(scroll)
	return scroll

func _filter_roster(text: String) -> void:
	roster_search.visible = names.size() > PICKER_SEARCH_THRESHOLD
	var query := text.strip_edges()
	var matches := 0
	for row in names:
		row.visible = query.is_empty() or row.accessibility_name.containsn(query)
		matches += int(row.visible)
	roster_empty.visible = matches == 0
	residents_scroll.scroll_vertical = 0

func _resident_picker(parent: Control, caption: String, pick: Callable) -> ResidentPicker:
	var picker := ResidentPicker.new()
	parent.add_child(picker)
	resident_pickers.append(picker)
	picker.caption = _label(picker,caption,17)
	picker.caption.visible = not caption.is_empty()
	picker.search = _resident_search(picker,func(_query):
		_filter_picker(picker)
		picker.scroll.scroll_vertical = 0)
	picker.empty = _label(picker,"",15)
	picker.empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	picker.empty.hide()
	picker.scroll = _resident_scroll(picker)
	picker.scroll.hide()
	picker.list = VBoxContainer.new()
	picker.list.add_theme_constant_override("separation",6)
	picker.list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.scroll.add_child(picker.list)
	picker.pick = pick
	return picker

func picker_entry(target: Variant, detail := "", section := "", blocked := false) -> Dictionary:
	return {"target":target,"name":target.resident_name if target is Resident else detail,
		"detail":detail if target is Resident else "","section":section,"blocked":blocked}

func show_picker(picker: ResidentPicker, entries: Array[Dictionary], selected: Resident = null, empty := "") -> void:
	picker.selected = selected
	if picker.entries != entries or picker.get_meta("empty","") != empty:
		picker.entries = entries
		picker.set_meta("empty",empty)
		_filter_picker(picker)
	if not picker.is_visible_in_tree():
		return
	for row in picker.rows:
		if not row.visible:
			continue
		var target = row.get_meta("target")
		if target is Resident:
			row.icon = resident_portrait(target)
		row.set_pressed_no_signal(target is Resident and target == selected)

func _filter_picker(picker: ResidentPicker) -> void:
	for row: Button in picker.buttons_by_target.values():
		row.hide()
	for heading: Label in picker.headings.values():
		heading.hide()
	picker.rows.clear()
	var index := 0
	var content_height := 0.0
	var query := picker.search.text.strip_edges()
	picker.search.visible = picker.entries.size() > PICKER_SEARCH_THRESHOLD or not query.is_empty()
	for entry in picker.entries:
		var target = entry.target
		var row: Button = picker.buttons_by_target.get(target)
		if row == null:
			row = _button(picker.list,"",Callable())
			var option := row
			row.pressed.connect(func():
				if option.is_visible_in_tree() and not option.disabled:
					picker.pick.call(target))
			row.set_meta("target",target)
			row.alignment = HORIZONTAL_ALIGNMENT_LEFT
			row.expand_icon = true
			row.add_theme_constant_override("icon_max_width",46)
			row.add_theme_color_override("font_disabled_color",Color("806458"))
			row.add_theme_color_override("icon_disabled_color",Color(1,1,1,.74))
			row.add_theme_font_size_override("font_size",15)
			row.custom_minimum_size.y = RESIDENT_ROW_HEIGHT
			row.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			row.toggle_mode = true
			picker.buttons_by_target[target] = row
		picker.rows.append(row)
		row.text = entry.name + ("\n" + entry.detail if not entry.detail.is_empty() else "")
		row.tooltip_text = row.text
		row.accessibility_name = row.text.replace("\n",", ")
		row.disabled = entry.blocked
		if not query.is_empty() and not entry.name.containsn(query):
			continue
		if not entry.section.is_empty():
			var heading: Label = picker.headings.get(entry.section)
			if heading == null:
				heading = _label(picker.list,entry.section,15)
				picker.headings[entry.section] = heading
				heading.hide()
			if not heading.visible:
				heading.show()
				picker.list.move_child(heading,index)
				content_height += heading.get_combined_minimum_size().y
				index += 1
		row.show()
		picker.list.move_child(row,index)
		content_height += row.get_combined_minimum_size().y
		index += 1
		if target is Resident:
			row.icon = resident_portrait(target)
		row.set_pressed_no_signal(target is Resident and target == picker.selected)
	picker.scroll.visible = index > 0
	picker.content_height = minf(220,content_height+maxi(0,index-1)*picker.list.get_theme_constant("separation"))
	if picker == facility_picker:
		_fit_facility_panel.call_deferred()
	elif picker != bed_options:
		picker.scroll.custom_minimum_size.y = picker.content_height
	var empty: String = picker.get_meta("empty","")
	picker.empty.text = empty if query.is_empty() else ("No matches." if index == 0 else "")
	picker.empty.visible = not picker.empty.text.is_empty()
	if picker == bed_options:
		_fit_bed_panel.call_deferred()
		return
	var host: Node = picker
	while host != null and not host is PanelContainer:
		host = host.get_parent()
	if host is PanelContainer and host != facility_panel:
		_fit_panel_height.call_deferred(host)

func _fit_panel_height(panel: PanelContainer) -> void:
	panel.size.y = panel.get_combined_minimum_size().y

func _fit_bed_panel() -> void:
	if not bed_panel.is_visible_in_tree():
		return
	var scroll := bed_options.scroll
	if scroll.is_visible_in_tree():
		var fixed_height := bed_panel.get_combined_minimum_size().y - scroll.get_combined_minimum_size().y
		var bottom := build_panel.position.y if build_panel.is_visible_in_tree() else surface.size.y
		var room := maxf(0.0,bottom-bed_panel.position.y-18.0-fixed_height)
		scroll.custom_minimum_size.y = minf(bed_options.list.get_combined_minimum_size().y,room)
	_fit_panel_height(bed_panel)

func _fit_facility_panel() -> void:
	if not facility_panel.is_visible_in_tree():
		return
	var status_height := minf(132,facility_status.get_combined_minimum_size().y)
	var fixed_height := facility_panel.get_combined_minimum_size().y - facility_status_scroll.custom_minimum_size.y
	if facility_picker.scroll.is_visible_in_tree():
		fixed_height -= facility_picker.scroll.custom_minimum_size.y
		var bottom := build_panel.position.y if build_panel.is_visible_in_tree() else surface.size.y
		var room := maxf(0.0,bottom-facility_panel.position.y-18.0-fixed_height)
		status_height = clampf(room-minf(180,facility_picker.content_height),minf(52,status_height),status_height)
		facility_picker.scroll.custom_minimum_size.y = minf(facility_picker.content_height,maxf(108,room-status_height))
	facility_status_scroll.custom_minimum_size.y = status_height
	_fit_panel_height.call_deferred(facility_panel)

func reset_picker(picker: ResidentPicker) -> void:
	picker.search.clear()
	_filter_picker(picker)
	picker.scroll.scroll_vertical = 0

func picker_scroll_at(at: Vector2, scope: Control = null) -> ScrollContainer:
	if scope == null:
		scope = _top_panel_at(at)
	if scope == null:
		return null
	var top: ScrollContainer
	for scroll: ScrollContainer in scope.find_children("*","ScrollContainer",true,false):
		if scroll.get_v_scroll_bar().is_visible_in_tree() and _control_contains(scroll,at,scope) \
				and (top == null or scroll.is_greater_than(top)):
			top = scroll
	return top

func focus_picker_search(at: Vector2, scope: Control = null) -> void:
	if scope == null:
		scope = _top_panel_at(at)
	if scope == null:
		return
	if scope == build_panel:
		_focus_search(catalog_search,at)
	elif scope == type_panel:
		_focus_search(type_search,at)
	for picker in resident_pickers:
		if scope.is_ancestor_of(picker) and _focus_search(picker.search,at):
			return
	if scope.is_ancestor_of(roster_search):
		_focus_search(roster_search,at)

func _focus_search(search: LineEdit, at: Vector2) -> bool:
	if not _control_contains(search,at):
		return false
	var clear_width := search.get_theme_icon("clear").get_width() + search.get_theme_stylebox("normal").get_margin(SIDE_RIGHT)
	if not search.text.is_empty() and at.x >= search.get_global_rect().end.x-clear_width:
		search.clear()
	focus_touch_field(search)
	return true

static func focus_touch_field(field: LineEdit) -> void:
	field.deselect()
	field.caret_column = field.text.length()
	if field.has_focus() and DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		DisplayServer.virtual_keyboard_show(field.text,field.get_global_rect(),field.virtual_keyboard_type as DisplayServer.VirtualKeyboardType,
			field.max_length,field.caret_column)
	else:
		field.grab_focus()

func _setup_resident_dialog() -> void:
	resident_dialog = ColorRect.new()
	resident_dialog.color = Color("38232990")
	surface.add_child(resident_dialog)
	resident_dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	resident_dialog.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resident_dialog_panel = _panel(center,Control.PRESET_TOP_LEFT,Rect2())
	resident_dialog_panel.custom_minimum_size.x = 380
	var content := VBoxContainer.new()
	resident_dialog_panel.add_child(content)
	var header := HBoxContainer.new()
	content.add_child(header)
	resident_dialog_title = _label(header,"",23)
	resident_dialog_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resident_dialog_close = _icon_button(header,9,"Close picker",close_resident_dialog)
	resident_dialog_picker = _resident_picker(content,"",_finish_resident_dialog)
	resident_confirmation = VBoxContainer.new()
	content.add_child(resident_confirmation)
	resident_confirmation_message = _label(resident_confirmation,"",17)
	resident_confirmation_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	resident_confirmation.add_child(actions)
	_button(actions,"Cancel",close_resident_dialog)
	resident_confirm = _button(actions,"Confirm",func(): _finish_resident_dialog(null))
	resident_dialog.hide()

func open_resident_dialog(title: String, entries: Array[Dictionary], action: Callable, selected: Resident = null, empty := "") -> void:
	resident_dialog_title.text = title
	resident_dialog_action = action
	resident_confirmation.hide()
	resident_dialog_picker.show()
	_show_resident_dialog()
	show_picker(resident_dialog_picker,entries,selected,"No capybaras available." if entries.is_empty() and empty.is_empty() else empty)
	reset_picker(resident_dialog_picker)

func confirm_resident_action(title: String, message: String, action: Callable) -> void:
	resident_dialog_title.text = title
	resident_dialog_action = action
	resident_dialog_picker.hide()
	resident_confirmation_message.text = message
	resident_confirmation.show()
	_show_resident_dialog()

func _show_resident_dialog() -> void:
	if not resident_dialog.visible:
		focus_before_resident_dialog = get_viewport().gui_get_focus_owner()
	resident_dialog.move_to_front()
	resident_dialog.show()
	resident_dialog_close.grab_focus()

func keep_resident_dialog_focus(backwards: bool) -> bool:
	var current := get_viewport().gui_get_focus_owner()
	if current == null:
		resident_dialog_close.grab_focus()
		return true
	var next := current.find_prev_valid_focus() if backwards else current.find_next_valid_focus()
	if next != null and resident_dialog_panel.is_ancestor_of(next):
		return false
	var edge: Control = resident_dialog_close
	if backwards:
		var candidate := edge.find_next_valid_focus()
		while candidate != null and candidate != resident_dialog_close and resident_dialog_panel.is_ancestor_of(candidate):
			edge = candidate
			candidate = edge.find_next_valid_focus()
	edge.grab_focus()
	return true

func close_resident_dialog() -> void:
	if not resident_dialog.visible:
		return
	resident_dialog.hide()
	resident_dialog_action = Callable()
	if is_instance_valid(focus_before_resident_dialog) and focus_before_resident_dialog.is_visible_in_tree():
		focus_before_resident_dialog.grab_focus()
	focus_before_resident_dialog = null

func _finish_resident_dialog(target: Variant) -> void:
	var action := resident_dialog_action
	close_resident_dialog()
	if action.is_valid():
		action.call(target)

func _show_bedding(open: bool) -> void:
	bed_assignment.visible = not open
	bedding_panel.visible = open
	bedding_back.visible = open
	bed_owner_label.text = "Bedding" if open else "Bed"
	bedding_feedback.hide()
	_fit_bed_panel.call_deferred()

func show_bedding_choice(bedding: String) -> void:
	bedding_choices[bedding].set_pressed_no_signal(true)
	bedding_button.text = "Change bedding" if bedding.is_empty() else "Change bedding · " + bedding

func reveal_resident(index: int) -> void:
	await get_tree().process_frame
	if residents_window.visible:
		if names[index].visible:
			residents_scroll.ensure_control_visible(names[index])

func open_creator(taken_names: Array[String], bed: String, cell: Vector2i, random_available := false) -> void:
	random_resident_button.disabled = not random_available
	random_resident_button.text = "Random capybara" if random_available else "Random · Build a clothes shop"
	random_resident_button.tooltip_text = "" if random_available else "Build a reachable Clothes shop with a fitting booth to unlock Random."
	creator_unavailable_names = taken_names.duplicate()
	creator_bed = bed
	creator_home.text = "Moving into the bed at %d, %d" % [cell.x,cell.y]
	creator_name.clear()
	_open_appearance(null)
	creator_name.grab_focus()

func set_outfit_shop_available(available: bool) -> void:
	outfit_shopping_button.disabled = not available
	outfit_shopping_button.tooltip_text = "" if available else "An open Clothes shop with an assistant is needed."

func _open_appearance(resident: Resident) -> void:
	creator_resident = resident
	var creating := resident == null
	creator_title.text = "Create a capybara" if creating else "Dress " + resident.resident_name
	if not creating:
		creator_home.text = "Child" if resident.is_child else "Adult"
	creator_name_fields.visible = creating
	confirm_creation.visible = creating
	random_resident_button.visible = creating
	outfit_shopping_button.visible = not creating
	outfit_scenario.select(0)
	confirm_creation.disabled = false
	done.visible = not creating
	creator_error.text = ""
	creator_angle = 0.0
	creator_pitch = 0.0
	creator_choices["Clothes"] = 0 if creating else resident.clothes
	for scenario: String in Resident.OUTFIT_SCENARIOS.slice(1):
		creator_choices[scenario] = -1 if creating else resident.scenario_outfits.get(scenario,-1)
	creator_choices["Capes"] = 0 if creating else resident.cape
	creator_choices["Shoes"] = Resident.Shoes.BARE if creating else resident.shoes
	creator_charms = Vector3i.ZERO if creating else resident.croc_charms
	creator_charm_slot = 0
	creator_choices["Extras"] = 0 if creating else resident.extra
	creator_choices["Body"] = int(not creating and resident.is_child)
	creator_choices["Expression"] = 0 if creating else resident.expression
	creator_fur_colours = PackedColorArray([Color(Resident.COATS["Honey"])]) if creating else resident.fur_colours()
	if creating:
		creator_fur_colours.append_array(Resident.DEFAULT_FUR_ACCENTS)
	creator_fur_pattern = 0 if creating else resident.fur_pattern
	# Keep the solar palette and the regular markings independently editable while browsing.
	creator_alternate_accents = PackedColorArray(Resident.DEFAULT_FUR_ACCENTS if creator_fur_pattern == Resident.NEON_SUN_FUR else Resident.NEON_SUN_ACCENTS)
	creator_fur_slot = 0
	creator_pattern_grid.hide()
	_sync_creator_patterns()
	_set_creator_fur(creator_fur_colours[0])
	var shape := Vector2.ONE if creating else resident.body_shape
	creator_sliders["Height"].set_value_no_signal(shape.y)
	creator_sliders["Width"].set_value_no_signal(shape.x)
	_sync_workwear_cards()
	creator.show()
	_update_creator_preview()
	_show_creator_category("Clothes")
	if not creating:
		creator_categories["Clothes"].grab_focus()

func close_appearance() -> void:
	if creator_resident == null:
		creator.hide()
	else:
		dressing_closed.emit()

func _random_creator_name() -> void:
	_suggest_name(creator_name,CREATOR_NAMES,creator_unavailable_names)

static func _suggest_name(field: LineEdit, candidates: Array, unavailable: Array[String]) -> void:
	var current := field.text.strip_edges().to_lower()
	var available := candidates.filter(func(candidate: String):
		var normalized := candidate.to_lower()
		return normalized != current and normalized not in unavailable)
	var suggestion: String
	if available.is_empty():
		var base: String = candidates.pick_random()
		var suffix := 2
		suggestion = "%s %d" % [base,suffix]
		while suggestion.to_lower() == current or suggestion.to_lower() in unavailable:
			suffix += 1
			suggestion = "%s %d" % [base,suffix]
	else:
		suggestion = available.pick_random()
	unavailable.append(suggestion.to_lower())
	field.text = suggestion
	field.caret_column = suggestion.length()
	field.text_changed.emit(suggestion)

func _creator_card_category() -> String:
	if creator_category == "Clothes" and outfit_scenario.selected > 0:
		return Resident.OUTFIT_SCENARIOS[outfit_scenario.selected]
	return creator_category

func _preview_outfit_scenario() -> void:
	var category := _creator_card_category()
	var preview: int = creator_model.scenario_outfits.get(category,-1)
	creator_model.preview_casual(category != "Workwear" and category != "Work")
	creator_model.preview_fitting_outfit(preview)
	creator_model.wear_swimsuit(category == "Swim")

func _add_creator_card(category: String, index: int, label: String) -> void:
	var choice := _preview_card(creator_grid,label,func():
		creator_choices[category] = index
		if category in Resident.OUTFIT_SCENARIOS:
			if index < 0:
				creator_model.scenario_outfits.erase(category)
			else:
				creator_model.scenario_outfits[category] = index
			_preview_outfit_scenario()
		_show_creator_selection()
		match category:
			"Body":
				_update_creator_preview()
			"Capes":
				creator_model.wear_cape(index)
			"Shoes":
				creator_model.wear_shoes(index,creator_charms)
				_show_croc_charms()
			"Expression":
				creator_model.set_expression(index)
			"Workwear":
				var style := "" if index == 0 else label
				creator_model.wear_uniform(creator_model.uniform,creator_model.uniform_extra,creator_model.uniform_role,style)
			"Clothes","Extras":
				creator_model.wear(category == "Extras",index)
		_frame_creator_preview()
	)
	choice.set_meta("choice_index",index)
	# Reserve the image and wrapped label space so cards do not shift under a tap.
	choice.custom_minimum_size = Vector2(136,132)
	choice.accessibility_name = label
	if category in ["Clothes","Shoes","Workwear"]:
		choice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choice.hide()
	creator_cards[category].append(choice)

func _show_creator_category(category: String) -> void:
	creator_category = category
	creator_active_slider = null
	creator_scroll.scroll_vertical = 0
	creator_grid.visible = category != "Fur" and (category != "Body" or creator_resident == null)
	creator_body_options.visible = category == "Body"
	creator_fur_options.visible = category == "Fur"
	outfit_scenario.visible = category == "Clothes"
	for tab: String in creator_categories:
		creator_categories[tab].set_pressed_no_signal(tab == category)
	var shown := _creator_card_category()
	for tab: String in creator_cards:
		for choice: Button in creator_cards[tab]:
			choice.visible = tab == shown and (tab != "Body" or creator_resident == null)
	_show_creator_selection()
	_show_croc_charms()
	_preview_outfit_scenario()
	_frame_creator_preview()
	if creator_resident != null:
		await get_tree().process_frame
		if creator.visible and creator_category == category:
			for choice: Button in creator_cards[shown]:
				if choice.is_visible_in_tree() and choice.button_pressed:
					creator_scroll.ensure_control_visible(choice)
					break
	_queue_creator_previews()

func _queue_creator_previews() -> void:
	if creator_previews_queued or not creator_scroll.is_visible_in_tree():
		return
	creator_previews_queued = true
	get_tree().process_frame.connect(_load_visible_creator_preview,CONNECT_ONE_SHOT)

func _load_visible_creator_preview() -> void:
	creator_previews_queued = false
	if not creator_scroll.is_visible_in_tree() or not creator_grid.is_visible_in_tree():
		return
	var category := _creator_card_category()
	var bounds := creator_scroll.get_global_rect()
	for choice: Button in creator_cards[category]:
		if choice.is_visible_in_tree() and choice.icon == null and bounds.intersects(choice.get_global_rect()):
			# A thumbnail assembles a full resident. Yield between each one so input,
			# layout and rendering can run, and never build cards outside the scroll area.
			choice.icon = _appearance_thumbnail(category,choice.get_meta("choice_index"),choice)
			_cache_preview(choice)
			_queue_creator_previews.call_deferred()
			return

func _show_creator_selection() -> void:
	var category := _creator_card_category()
	for choice: Button in creator_cards[category]:
		choice.set_pressed_no_signal(choice.get_meta("choice_index") == creator_choices[category])

func _show_croc_charms() -> void:
	creator_charm_options.visible = creator_category == "Shoes" and creator_choices["Shoes"] == Resident.Shoes.CROCS
	if creator_charm_options.visible:
		for index in creator_charm_slots.size():
			creator_charm_slots[index].set_pressed_no_signal(index == creator_charm_slot)
		for index in creator_charm_buttons.size():
			creator_charm_buttons[index].set_pressed_no_signal(index == creator_charms[creator_charm_slot])

func _add_creator_slider(parent: VBoxContainer, caption: String, minimum: float, maximum: float) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	_label(row,caption,16).custom_minimum_size.x = 104
	var slider := HSlider.new()
	slider.accessibility_name = caption
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = 0.001
	slider.custom_minimum_size.y = 40
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(slider)
	creator_sliders[caption] = slider
	slider.value_changed.connect(func(_value):
		if caption not in ["Width","Height"]:
			creator_fur_colours[creator_fur_slot] = Color.from_hsv(creator_sliders["Hue"].value,
				creator_sliders["Saturation"].value,creator_sliders["Brightness"].value)
		_refresh_creator_appearance())

func _build_creator_patterns() -> void:
	var row := HBoxContainer.new()
	creator_fur_options.add_child(row)
	_label(row,"Pattern",16)
	creator_pattern_grid = GridContainer.new()
	creator_pattern_grid.columns = 3
	creator_pattern_button = _button(row,"Solid",func():
		creator_pattern_grid.visible = not creator_pattern_grid.visible)
	creator_pattern_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	creator_fur_options.add_child(creator_pattern_grid)
	for index in Resident.FUR_PATTERNS.size():
		var choice := _button(creator_pattern_grid,Resident.FUR_PATTERNS[index][0],func():
			if (index == Resident.NEON_SUN_FUR) != (creator_fur_pattern == Resident.NEON_SUN_FUR):
				var previous_accents := creator_fur_colours.slice(1)
				creator_fur_colours.resize(1)
				creator_fur_colours.append_array(creator_alternate_accents)
				creator_alternate_accents = previous_accents
			creator_fur_pattern = index
			if creator_fur_slot >= Resident.FUR_PATTERNS[index][1]:
				creator_fur_slot = 0
			creator_pattern_grid.hide()
			creator_pattern_button.grab_focus()
			_sync_creator_patterns()
			_set_creator_fur(creator_fur_colours[creator_fur_slot])
			_refresh_creator_appearance())
		choice.toggle_mode = true
		choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		creator_pattern_buttons.append(choice)
	creator_pattern_grid.hide()
	var slots := HBoxContainer.new()
	creator_fur_options.add_child(slots)
	_label(slots,"Edit colour",16)
	for caption in ["Base","Markings","Accent"]:
		var index := creator_fur_slots.size()
		var slot := _button(slots,caption,func():
			creator_fur_slot = index
			_sync_creator_patterns()
			_set_creator_fur(creator_fur_colours[index])
			_refresh_creator_appearance())
		slot.toggle_mode = true
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		creator_fur_slots.append(slot)
	slots.hide()

func _sync_creator_patterns() -> void:
	var pattern: Array = Resident.FUR_PATTERNS[creator_fur_pattern]
	creator_pattern_button.text = pattern[0]
	creator_pattern_button.accessibility_name = "Fur pattern, " + pattern[0]
	for index in creator_pattern_buttons.size():
		creator_pattern_buttons[index].set_pressed_no_signal(index == creator_fur_pattern)
	creator_fur_slots[0].get_parent().visible = pattern[1] > 1
	for index in creator_fur_slots.size():
		creator_fur_slots[index].visible = index < pattern[1]
		creator_fur_slots[index].set_pressed_no_signal(index == creator_fur_slot)

func _add_fur_chip(row: HBoxContainer) -> Button:
	var chip := _button(row,"",Callable())
	chip.toggle_mode = true
	chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chip.pressed.connect(func():
		_set_creator_fur(Color(chip.get_meta("fur")))
		_refresh_creator_appearance())
	return chip

func _set_fur_chip(chip: Button, hex: String, label: String) -> void:
	chip.set_meta("fur",hex)
	chip.tooltip_text = label
	chip.accessibility_name = label
	var tint := Color(hex)
	var outline := INK if tint.get_luminance() > .4 else Color.WHITE
	chip.add_theme_stylebox_override("normal",_style(tint,BORDER,8,0,0))
	chip.add_theme_stylebox_override("hover",_style(tint,outline,8,0,0))
	var selected := _style(tint,outline,8,0,0)
	selected.set_border_width_all(4)
	chip.add_theme_stylebox_override("pressed",selected)
	chip.add_theme_stylebox_override("hover_pressed",selected)

func set_recent_fur(colours: Variant) -> void:
	recent_fur.clear()
	if colours is Array or colours is PackedStringArray:
		for value in colours:
			if value is String and Color.html_is_valid(value):
				var hex := Color(value).to_html(false)
				if hex not in recent_fur:
					recent_fur.append(hex)
					if recent_fur.size() == RECENT_FUR_LIMIT:
						break
	creator_recent_empty.visible = recent_fur.is_empty()
	for index in creator_recent_buttons.size():
		var chip := creator_recent_buttons[index]
		chip.visible = index < recent_fur.size()
		if chip.visible:
			_set_fur_chip(chip,recent_fur[index],"Recent colour #" + recent_fur[index].to_upper())

func _set_creator_fur(colour: Color) -> void:
	creator_fur_colours[creator_fur_slot] = colour
	creator_sliders["Hue"].set_value_no_signal(colour.h)
	creator_sliders["Saturation"].set_value_no_signal(colour.s)
	creator_sliders["Brightness"].set_value_no_signal(colour.v)

func _creator_colour_track(slider: HSlider) -> Gradient:
	var texture := GradientTexture2D.new()
	texture.width = 256
	texture.height = 8
	texture.gradient = Gradient.new()
	var track := StyleBoxTexture.new()
	track.texture = texture
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	slider.add_theme_stylebox_override("slider",track)
	slider.add_theme_stylebox_override("grabber_area",StyleBoxEmpty.new())
	slider.add_theme_stylebox_override("grabber_area_highlight",StyleBoxEmpty.new())
	return texture.gradient

func release_creator_input() -> void:
	creator_active_slider = null
	creator_preview_mouse = false
	creator_preview_finger = -1

func handle_creator_preview_input(event: InputEvent) -> bool:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and creator_preview_finger == -1 and creator_preview.get_global_rect().has_point(event.position):
			creator_preview_mouse = true
			creator_preview.grab_focus()
			return true
		if not event.pressed and creator_preview_mouse:
			creator_preview_mouse = false
			return true
	if event is InputEventMouseMotion and creator_preview_mouse:
		_rotate_creator_preview(event.relative)
		return true
	if event is InputEventScreenTouch:
		if event.pressed and not creator_preview_mouse and creator_preview_finger == -1 \
				and creator_preview.get_global_rect().has_point(event.position):
			creator_preview_finger = event.index
			return true
		if not event.pressed and event.index == creator_preview_finger:
			creator_preview_finger = -1
			return true
	if event is InputEventScreenDrag and event.index == creator_preview_finger:
		_rotate_creator_preview(event.relative)
		return true
	return false

func _creator_preview_keys(event: InputEvent) -> void:
	var directions := {"ui_left":Vector2.LEFT,"ui_right":Vector2.RIGHT,"ui_up":Vector2.UP,"ui_down":Vector2.DOWN}
	for action: String in directions:
		if event.is_action_pressed(action,true):
			_rotate_creator_preview(directions[action]*18)
			creator_preview.accept_event()
			return

func _rotate_creator_preview(delta: Vector2) -> void:
	creator_angle = wrapf(creator_angle - delta.x*.012,-PI,PI)
	creator_pitch = clampf(creator_pitch + delta.y*.009,-.5,.5)
	_frame_creator_preview()

func handle_creator_slider_touch(event: InputEvent) -> bool:
	if creator_active_slider == null and event is InputEventScreenTouch and event.pressed:
		for slider in creator_sliders.values():
			if slider.is_visible_in_tree() and slider.get_global_rect().has_point(event.position):
				creator_active_slider = slider
				creator_slider_pointer = event.index
				slider.grab_focus()
				break
	if creator_active_slider == null or not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return false
	if event.index != creator_slider_pointer:
		return false
	if not event is InputEventScreenTouch or not event.canceled:
		var bounds := creator_active_slider.get_global_rect()
		creator_active_slider.ratio = (event.position.x - bounds.position.x) / bounds.size.x
	if event is InputEventScreenTouch and not event.pressed:
		creator_active_slider = null
	return true

func _update_creator_preview() -> void:
	if creator_model != null:
		creator_view.remove_child(creator_model)
		creator_model.queue_free()
	creator_model = Resident.new()
	creator_view.add_child(creator_model)
	var extra: int = creator_choices["Extras"]
	var clothes: int = creator_choices["Clothes"]
	var outfit := Vector2i(clothes,extra)
	creator_model.assemble("Preview",creator_fur_colours[0].to_html(false),"",outfit,creator_choices["Body"] == 1)
	for scenario: String in Resident.OUTFIT_SCENARIOS.slice(1):
		if creator_choices[scenario] >= 0:
			creator_model.scenario_outfits[scenario] = creator_choices[scenario]
	creator_model.wear_cape(creator_choices["Capes"])
	creator_model.wear_shoes(creator_choices["Shoes"],creator_charms)
	creator_model.set_expression(creator_choices["Expression"])
	if creator_resident != null:
		creator_model.wear_uniform(creator_resident.uniform,creator_resident.uniform_extra,
			creator_resident.uniform_role,creator_resident.uniform_style)
		if creator_resident.makeup_image != null:
			creator_model.set_makeup(creator_resident.makeup_image)
		elif creator_resident.has_blush:
			creator_model.apply_blush()
		creator_model.set_clinic_sticker(creator_resident.clinic_sticker)
	_refresh_creator_appearance()

func _refresh_creator_appearance() -> void:
	var hue := creator_sliders["Hue"].value
	var saturation := creator_sliders["Saturation"].value
	var brightness := creator_sliders["Brightness"].value
	creator_fur_swatch.color = creator_fur_colours[creator_fur_slot]
	var hex := creator_fur_swatch.color.to_html(false)
	for chip: Button in creator_fur_presets.values() + creator_recent_buttons:
		chip.set_pressed_no_signal(chip.get_meta("fur","") == hex)
	var saturation_track: GradientTexture2D = creator_sliders["Saturation"].get_theme_stylebox("slider").texture
	saturation_track.gradient.set_color(0,Color.from_hsv(hue,0,brightness))
	saturation_track.gradient.set_color(1,Color.from_hsv(hue,1,brightness))
	var brightness_track: GradientTexture2D = creator_sliders["Brightness"].get_theme_stylebox("slider").texture
	brightness_track.gradient.set_color(1,Color.from_hsv(hue,saturation,1))
	creator_model.set_coat_color(creator_fur_colours[0].to_html(false))
	creator_model.set_fur_pattern(creator_fur_pattern,creator_fur_colours.slice(1))
	creator_model.set_body_shape(Vector2(creator_sliders["Width"].value,creator_sliders["Height"].value))
	_frame_creator_preview()

func glance_in_mirror() -> void:
	var model := creator_model
	var head := model.head_joint
	var rest := head.rotation
	var glance := model.create_tween()
	glance.tween_method(func(t: float):
		var look := smoothstep(0.0,.33,t)*(1.0-smoothstep(.56,1.0,t))
		head.rotation = rest+Vector3(.23,-.31,-.08)*look
		if not model.has_animated_fur(): creator_view.render_target_update_mode = SubViewport.UPDATE_ONCE,
		0.0,1.0,.76)

func _frame_creator_preview() -> void:
	var height := creator_model.body_shape.y
	var camera := creator_view.get_camera_3d()
	var extra := creator_model.extra if creator_model.wearing_casual or creator_model.uniform_style == Resident.NO_WORKWEAR or creator_model.uniform < 0 else creator_model.uniform_extra
	var tall_hat: bool = extra >= Resident.FIRST_HAT and Resident.extra_choices()[extra] != Resident.STETHOSCOPE and not creator_model.is_child
	var target := Vector3(0,(.87 if tall_hat else .73) * creator_model.visual.scale.y,0)
	camera.size = (2.05 if tall_hat else 1.83) * maxf(1.0,height)
	var angle := Vector3(-2.10,.48,-3 if creator_category == "Capes" else 3)
	_show_shoe_detail(creator_model,creator_category == "Shoes")
	if creator_category == "Shoes":
		target = Vector3(0,.11,.07) * creator_model.visual.scale
		camera.size = 1.10 * maxf(creator_model.visual.scale.x,creator_model.visual.scale.y)
		angle = Vector3(.62,1.15,3)
	var offset := angle.rotated(Vector3.RIGHT,creator_pitch).rotated(Vector3.UP,creator_angle)
	camera.look_at_from_position(target+offset,target)
	creator_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if creator_model.has_animated_fur() else SubViewport.UPDATE_ONCE

func _show_shoe_detail(model: Resident, detail: bool) -> void:
	var show_paws := not detail or model.shoes in [Resident.Shoes.BARE,Resident.Shoes.FLIP_FLOPS,Resident.Shoes.JELLY]
	for part: Node3D in model.arms + [model.body.get_node("Torso"),model.head_joint,model.clothing_mesh,model.accessory_mesh]:
		part.visible = not detail
	for leg in model.legs:
		leg.get_node("Rest/Haunch" + String(leg.name).right(1)).visible = show_paws
		leg.position.x = signf(leg.position.x) * (Resident.HIP_SPACING + (.072 if not show_paws else 0.0))

func _submit_creation() -> void:
	if creator.visible and confirm_creation.visible and not confirm_creation.disabled:
		resident_created.emit(creator_bed,creator_name.text,creator_model.coat_color,creator_model.clothes,
			creator_model.extra,creator_model.is_child,creator_model.body_shape,creator_model.expression,
			creator_model.shoes,creator_model.croc_charms,creator_model.fur_pattern,creator_model.fur_accents,creator_model.cape,creator_model.scenario_outfits)

func show_checklist(lines: Array[String]) -> void:
	var formatted: Array[String] = []
	for line in lines:
		var color := "42805a" if line.begins_with("✓") else ("a75a43" if line.begins_with("!") else "796257")
		formatted.append("[color=#%s]%s[/color]" % [color,line.replace("[","[lb]")])
	var content := "\n".join(formatted)
	if checklist_text.text != content:
		checklist_text.text = content

func show_build_prompt(heading: String, instruction: String, step := 0, warning := "") -> void:
	build_prompt_title.text = heading
	build_prompt_instruction.text = instruction
	build_prompt_warning.text = warning
	build_prompt_warning.visible = not warning.is_empty()
	build_prompt_step.visible = step > 0
	if step > 0:
		build_prompt_step.text = "%d of 3" % step
	build_status.hide()
	build_prompt_panel.show()

func hide_build_prompt() -> void:
	build_prompt_panel.hide()
	build_status.show()

func show_tools(category: String, options: Array, active: String, edit_mode := "", required_fixture := "") -> void:
	hide_build_prompt()
	path_later.hide()
	type_button.disabled = false
	done_building.disabled = false
	template_button.disabled = false
	catalog_row.show()
	hide_shape_tools()
	for action in ["Move","Demolish","Eyedropper","Undo","Rotate","Fill"]:
		edit_buttons[action].show()
	if palette_category != category or catalog_source_options != options:
		palette_filter = "All"
		if not catalog_all_items and category_buttons.has(category):
			_reveal_catalog_category.call_deferred(category)
	palette_category = category
	catalog_source_options = options
	catalog_active = active
	catalog_required_fixture = required_fixture
	palette_edit_mode = edit_mode
	_refresh_catalog()
	for action in ["Move","Demolish","Eyedropper"]:
		edit_buttons[action].set_pressed_no_signal(action == edit_mode)
	show_pan_active(edit_mode == "Pan")
	if build_clear_button != null:
		build_clear_button.show()
	var wall_decoration: bool = category == "Walls" and active in workshop_editor.SOLID_WALL_DECOR + workshop_editor.Cottage.LIGHTS
	var rug: bool = category == "Floor" and active in workshop_editor.Facilities.RUG_STYLES
	edit_buttons["Fill"].disabled = not edit_mode.is_empty() or wall_decoration or rug or active in workshop_editor.GATES \
		or category not in ["Floor","Walls"] or (catalog_all_items and active.is_empty())
	edit_buttons["Fill"].set_pressed_no_signal(workshop_editor.filling)
	edit_buttons["Rotate"].disabled = active.is_empty() or ((not wall_decoration or active in workshop_editor.Cottage.LIGHTS) and not rug and category not in ["Required","Furniture","Appliances","Facilities","Outdoors","Street","Signs","Christmas"]) or active == "Crosswalk"
	edit_buttons["Rotate"].tooltip_text = "Rotate piece"
	edit_buttons["Rotate"].accessibility_name = edit_buttons["Rotate"].tooltip_text
	if not edit_mode.is_empty():
		edit_buttons["Rotate"].disabled = edit_mode != "Move"
	show_rug_size(category if edit_mode.is_empty() else edit_mode)

func show_pan_active(active: bool) -> void:
	edit_buttons["Pan"].set_pressed_no_signal(active)
	build_pan_button.set_pressed_no_signal(active)

func show_build_review(confirmation := "", allowed := true) -> void:
	if build_review == null:
		return
	build_review.visible = not confirmation.is_empty()
	build_confirm.text = confirmation
	build_confirm.disabled = not allowed

func hide_build_catalog() -> void:
	catalog_header.hide()
	catalog_row.hide()
	palette_filters.hide()
	rug_controls.hide()
	custom_wall_paint_button.hide()
	redraw_button.hide()
	relink_area.hide()
	manage_button.hide()
	if build_clear_button != null:
		build_clear_button.hide()
	for action in ["Move","Demolish","Eyedropper","Undo","Rotate","Fill"]:
		edit_buttons[action].hide()

func hide_shape_tools() -> void:
	shape_controls.hide()
	shape_buttons["Use shape"].hide()
	done_building.show()

func show_shape_tools(brush: String, has_tiles: bool, has_undo: bool, can_apply: bool, furnished: bool) -> void:
	hide_build_catalog()
	path_later.hide()
	done_building.visible = furnished
	if furnished:
		var rotate: Button = edit_buttons["Rotate"]
		rotate.show()
		rotate.disabled = false
		rotate.tooltip_text = "Rotate template"
		rotate.accessibility_name = rotate.tooltip_text
	show_pan_active(brush == "Pan")
	shape_controls.show()
	for action: String in shape_buttons:
		shape_buttons[action].visible = not furnished or action == "Cancel shape"
		shape_buttons[action].set_pressed_no_signal(action == brush)
	shape_buttons["Cancel shape"].text = "Draw shape" if furnished else "Cancel"
	var cancel_icon := shape_buttons["Cancel shape"].icon as AtlasTexture
	cancel_icon.region.position.x = (7 if furnished else 10)*24
	shape_buttons["Trim space"].disabled = not has_tiles
	shape_buttons["Undo shape"].disabled = not has_undo
	shape_buttons["Use shape"].disabled = not can_apply

func reveal_catalog_tool(tool: String) -> void:
	if tool in palette_options:
		_palette_icon(tool)
		_reveal_catalog_card.call_deferred(choices[tool])
	elif workshop_editor.is_custom_wall_paint(tool):
		wall_paint_picker.color = Color(workshop_editor.wall_color(tool))

func _reveal_catalog_card(button: Button) -> void:
	await get_tree().process_frame
	if button.is_visible_in_tree():
		palette_scroll.ensure_control_visible(button)

func _setup_wall_paint_picker() -> void:
	surface.add_child(wall_paint_popup)
	wall_paint_popup.theme = surface.theme
	wall_paint_popup.visibility_changed.connect(func():
		Input.emulate_mouse_from_touch = wall_paint_popup.visible
		if not wall_paint_popup.visible:
			custom_wall_paint_button.set_pressed_no_signal(
				workshop_editor.is_custom_wall_paint(workshop_editor.tool)))
	var box := VBoxContainer.new()
	wall_paint_popup.add_child(box)
	_label(box,"Custom wall paint",18)
	wall_paint_picker.color = Color("edbc99")
	wall_paint_picker.edit_alpha = false
	wall_paint_picker.edit_intensity = false
	wall_paint_picker.sampler_visible = false
	wall_paint_picker.set_modes_visible(false)
	wall_paint_picker.set_presets_visible(false)
	box.add_child(wall_paint_picker)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	box.add_child(actions)
	var cancel := _button(actions,"Cancel",wall_paint_popup.hide)
	buttons.erase(cancel)
	var apply := Button.new()
	apply.text = "Use colour"
	apply.custom_minimum_size.y = 44
	actions.add_child(apply)
	apply.pressed.connect(func():
		wall_paint_popup.hide()
		build_action.emit(workshop_editor.CUSTOM_WALL_PAINT_PREFIX + wall_paint_picker.color.to_html(false)))

func _setup_shag_colour_picker() -> void:
	surface.add_child(shag_colour_popup)
	shag_colour_popup.theme = surface.theme
	shag_colour_popup.visibility_changed.connect(func():
		Input.emulate_mouse_from_touch = shag_colour_popup.visible)
	var box := VBoxContainer.new()
	shag_colour_popup.add_child(box)
	_label(box,"Shag carpet colour",18)
	shag_colour_picker.edit_alpha = false
	shag_colour_picker.edit_intensity = false
	shag_colour_picker.sampler_visible = false
	shag_colour_picker.set_modes_visible(false)
	shag_colour_picker.set_presets_visible(false)
	box.add_child(shag_colour_picker)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	box.add_child(actions)
	buttons.erase(_button(actions,"Cancel",shag_colour_popup.hide))
	buttons.erase(_button(actions,"Use colour",func():
		shag_colour_popup.hide()
		shag_colour_chosen.emit(shag_colour_picker.color)))

func show_shag_colour(colour: Color) -> void:
	shag_colour_picker.color = colour
	shag_colour_popup.popup_centered()

func reset_catalog_browse() -> void:
	catalog_search.text = ""
	catalog_area = ""
	catalog_all_items = false
	palette_filter = "All"
	palette_scroll.scroll_vertical = 0
	build_category_scroll.scroll_vertical = 0

func _default_catalog_area() -> String:
	return "" if catalog_areas.is_empty() else catalog_areas.keys()[0]

func _select_catalog_category(category: String) -> void:
	catalog_search.text = ""
	catalog_search.release_focus()
	palette_scroll.scroll_vertical = 0
	palette_filter = "All"
	if category == "All items":
		catalog_all_items = true
		if palette_category == "Required":
			for kind: String in catalog_choices:
				if kind != "Required":
					browse_catalog_category.emit(kind)
					return
		show_tools(palette_category,catalog_source_options,catalog_active,palette_edit_mode,catalog_required_fixture)
		return
	catalog_all_items = false
	build_action.emit(category)
	_reveal_catalog_category.call_deferred(category)

func _reveal_catalog_category(category: String) -> void:
	var button: Button = category_buttons[category]
	if button.is_visible_in_tree() and build_category_scroll.is_ancestor_of(button):
		build_category_scroll.ensure_control_visible(button)

func _select_catalog_area(area: String) -> void:
	if not catalog_areas.has(area):
		return
	var was_searching := not catalog_search.text.strip_edges().is_empty()
	catalog_search.text = ""
	catalog_search.release_focus()
	if palette_category == "Required":
		catalog_area = area
		_select_catalog_category("All items")
		return
	if area == catalog_area:
		if was_searching:
			_refresh_catalog_selection()
		return
	catalog_area = area
	if area == "Exterior" and not catalog_all_items and _area_items(palette_category,catalog_source_options).is_empty():
		_select_catalog_category("All items")
		_refresh_catalog_selection()
		return
	palette_filter = "All"
	_refresh_catalog_selection()

func _filter_palette(label: String) -> void:
	if not palette_groups.has(label):
		return
	palette_filter = label
	_refresh_catalog_selection()

func _refresh_catalog_selection() -> void:
	palette_scroll.scroll_vertical = 0
	var active: String = workshop_editor.tool
	if palette_category == "Floor" and catalog_source_options == workshop_editor.FLOOR_FINISHES:
		_refresh_catalog()
		if active not in palette_options:
			catalog_active = ""
			_refresh_catalog()
		return
	_refresh_catalog()
	if palette_edit_mode.is_empty() and not active.is_empty() and active not in palette_options and not (
			workshop_editor.is_custom_wall_paint(active) and custom_wall_paint_button.visible):
		build_action.emit("Deselect build tool")

func _pick_catalog_item(item: String) -> void:
	var category: String = palette_item_categories.get(item,palette_category)
	var searching := not catalog_search.text.strip_edges().is_empty()
	catalog_search.release_focus()
	if (catalog_all_items or searching) and not category.is_empty() and category != palette_category:
		var exterior_filter := palette_filter if catalog_area == "Exterior" else "All"
		browse_catalog_category.emit(category)
		if palette_groups.has(exterior_filter) and palette_filter != exterior_filter:
			palette_filter = exterior_filter
			_refresh_catalog()
	build_action.emit(item)

func _area_items(category: String, options: Array) -> Array:
	if catalog_area == _default_catalog_area() or category == "Required":
		return options
	if category == "Christmas":
		return [] if catalog_area == "Exterior" else options
	var preferred: Array = catalog_areas.get(catalog_area,[])
	var matches := options.filter(func(item): return item in preferred)
	if catalog_area not in ["Venue items","Shared items","Exterior"] and category in ["Walls","Floor"]:
		var basics: Array = workshop_editor.DOORS + workshop_editor.WINDOWS + workshop_editor.WALL_FINISHES \
			if category == "Walls" else workshop_editor.FLOOR_FINISHES
		matches.append_array(options.filter(func(item): return item in basics and item not in matches))
	return matches

func _refresh_catalog() -> void:
	var query := catalog_search.text.strip_edges()
	var searching := not query.is_empty()
	var searching_all: bool = searching and not (palette_category == "Floor" and catalog_source_options == workshop_editor.FLOOR_FINISHES)
	var all_items := catalog_all_items and palette_category != "Required"
	if not catalog_areas.has(catalog_area):
		catalog_area = _default_catalog_area()
	var show_areas := catalog_areas.size() > 1
	var area_index := 0
	for area: String in catalog_areas:
		if not catalog_area_buttons.has(area):
			var button := _button(catalog_area_row,area,func(): _select_catalog_area(area))
			button.toggle_mode = true
			catalog_area_buttons[area] = button
		var button: Button = catalog_area_buttons[area]
		if area == "Venue items":
			button.text = catalog_venue_name + " items"
		if button.get_index() != area_index:
			catalog_area_row.move_child(button,area_index)
		area_index += 1
	for area: String in catalog_area_buttons:
		var button: Button = catalog_area_buttons[area]
		button.visible = show_areas and catalog_areas.has(area)
		button.set_pressed_no_signal(not searching and area == catalog_area)
	catalog_header.visible = show_areas or catalog_choices.has("Required")

	var exterior_all := all_items and catalog_area == "Exterior"
	var options := _area_items(palette_category,catalog_source_options)
	if exterior_all:
		options = catalog_areas["Exterior"]
	palette_groups = {"All": options}
	if exterior_all or not all_items:
		var groups: Dictionary = workshop_editor.BUILD_GROUPS.get(palette_category,{})
		if exterior_all:
			var lights: Array = workshop_editor.EXTERIOR_LIGHTS
			if outdoor_build:
				lights = lights + workshop_editor.OUTDOOR_LIGHTS
			groups = {
				"Exterior lights": lights, "Exterior wall coverings": workshop_editor.EXTERIOR_WALL_FINISHES,
				"Doors": workshop_editor.EXTERIOR_DOORS, "Windows": workshop_editor.WINDOWS,
			}
		elif palette_category == "Appliances" and _default_catalog_area() == "All rooms":
			groups = groups.duplicate()
			groups["Kitchen"] = groups["Kitchen"] + groups["Bins"]
			groups.erase("Bins")
		elif catalog_area == "Exterior" and palette_category == "Walls" and not outdoor_build:
			groups = {
				"Doors": workshop_editor.EXTERIOR_DOORS, "Windows": workshop_editor.WINDOWS,
				"Exterior wall coverings": workshop_editor.EXTERIOR_WALL_FINISHES,
				"Exterior lights": workshop_editor.Cottage.LIGHTS,
			}
		elif palette_category == "Signs":
			groups = {"Freestanding":workshop_editor.EntranceSigns.designs.keys() + workshop_editor.Signs.GROUND_CUSTOM,
				"Placards":workshop_editor.EntranceSigns.placards.keys(),"Chalkboards":workshop_editor.Signs.CHALK_BOARDS}
		for label: String in groups:
			var matches := options.filter(func(item): return item in groups[label])
			if not matches.is_empty() and matches.size() < options.size():
				palette_groups[label] = matches
	if not palette_groups.has(palette_filter):
		palette_filter = "All"
	for label: String in palette_filter_buttons:
		var button: Button = palette_filter_buttons[label]
		button.visible = palette_groups.has(label) and (exterior_all or not all_items) and palette_category != "Required"
		button.set_pressed_no_signal(label == palette_filter)
	for label: String in palette_groups:
		palette_filters.move_child(palette_filter_buttons[label],-1)
		if label == "Paint":
			palette_filters.move_child(custom_wall_paint_button,-1)

	var sections := {}
	if searching_all:
		for kind: String in BUILD_RESULT_ORDER:
			sections[kind] = catalog_choices.get(kind,[]).filter(func(item: String): return item.containsn(query))
	elif searching:
		sections[""] = catalog_source_options.filter(func(item: String): return item.containsn(query))
	elif all_items:
		for kind: String in BUILD_RESULT_ORDER:
			if kind == "Christmas" and catalog_area != _default_catalog_area():
				continue
			if catalog_choices.has(kind):
				var matches := _area_items(kind,catalog_choices[kind])
				if exterior_all and palette_filter != "All":
					matches = matches.filter(func(item): return item in palette_groups[palette_filter])
				sections[kind] = matches
	else:
		sections[""] = palette_groups[palette_filter]
	_show_catalog_results(sections)
	custom_wall_paint_button.visible = not searching and not all_items and palette_edit_mode.is_empty() \
		and palette_category == "Walls" and workshop_editor.BLACK_WALL in palette_options
	custom_wall_paint_button.set_pressed_no_signal(workshop_editor.is_custom_wall_paint(catalog_active))
	requirements_back.visible = palette_category == "Required" and not catalog_required_fixture.is_empty()
	palette_filters.visible = not searching and ((exterior_all or not all_items) \
		and (palette_groups.size() > 1 or requirements_back.visible) or custom_wall_paint_button.visible)
	var all_category: Button = category_buttons["All items"]
	all_category.visible = not catalog_choices.is_empty()
	all_category.set_pressed_no_signal(all_items and not searching)
	for label: String in workshop_editor.CATALOG:
		var button: Button = category_buttons[label]
		button.disabled = not catalog_choices.has(label)
		if catalog_area == "Exterior" and label != "Required":
			button.disabled = _area_items(label,catalog_choices.get(label,[])).is_empty()
		var caption: String = OUTDOOR_LABELS.get(label,label) if outdoor_build else ("Floors" if label == "Floor" else label)
		button.text = BUILD_SYMBOLS[label]+"  "+caption
		button.visible = not button.disabled
		button.set_pressed_no_signal(not searching and not all_items and label == palette_category)

func show_rug_size(category: String) -> void:
	rug_controls.visible = (category == "Floor" and workshop_editor.tool in workshop_editor.Facilities.RUG_STYLES) or (
		category == "Move" and workshop_editor.source_key.w == workshop_editor.RUG_LAYER)
	if rug_controls.visible:
		var size: Vector2i = workshop_editor.active_rug_size()
		var label := "Runner" if workshop_editor.tool in workshop_editor.Facilities.RUNNERS else "Rug"
		rug_size_label.text = "%s  %d × %d tiles" % [label,size.x,size.y]
		for delta in rug_resize_buttons:
			rug_resize_buttons[delta].disabled = workshop_editor.clamp_rug_size(size+delta,workshop_editor.tool) == size

func _show_catalog_results(sections: Dictionary) -> void:
	var routes := {}
	var ordered: Array = []
	for category: String in sections:
		for item: String in sections[category]:
			if choices.has(item) and not routes.has(item):
				routes[item] = category
				ordered.append(item)
	if palette_options != ordered or palette_item_categories != routes:
		palette_options = ordered
		palette_item_categories = routes
		for item: String in choices:
			var button: Button = choices[item]
			button.visible = routes.has(item)
		for item: String in ordered:
			var button: Button = choices[item]
			var cards: HFlowContainer = palette_sections[routes[item]]
			if button.get_parent() != cards:
				var had_focus := button.has_focus()
				button.reparent(cards,false)
				if had_focus:
					button.grab_focus()
			cards.move_child(button,-1)
		palette_scroll.scroll_vertical = 0
	for category: String in palette_sections:
		var cards: HFlowContainer = palette_sections[category]
		var section := cards.get_parent() as VBoxContainer
		section.visible = not sections.get(category,[]).is_empty() and cards.get_children().any(
			func(button: Button): return button.visible)
		if not category.is_empty():
			section.get_child(0).text = OUTDOOR_LABELS.get(category,category) if outdoor_build else \
				("Floors" if category == "Floor" else category)
	for item: String in ordered:
		choices[item].set_pressed_no_signal(palette_edit_mode.is_empty() and item == catalog_active)
	catalog_empty.visible = ordered.is_empty()
	catalog_show_all.visible = catalog_search.text.strip_edges().is_empty() and catalog_area != _default_catalog_area()
	catalog_show_all.text = "Show all rooms" if _default_catalog_area() == "All rooms" else "Show all areas"
	_queue_palette_previews()

func _queue_palette_previews() -> void:
	if palette_preview_queued or not palette_scroll.is_visible_in_tree():
		return
	palette_preview_queued = true
	get_tree().process_frame.connect(_load_visible_palette_previews,CONNECT_ONE_SHOT)

func _load_visible_palette_previews() -> void:
	palette_preview_queued = false
	if not palette_scroll.is_visible_in_tree():
		return
	var viewport_bounds := palette_scroll.get_global_rect()
	var remaining := 12
	for item: String in palette_options:
		var button: Button = choices[item]
		if button.icon == null and viewport_bounds.intersects(button.get_global_rect()):
			_palette_icon(item)
			remaining -= 1
			if remaining == 0:
				_queue_palette_previews.call_deferred()
				break

func _palette_icon(piece: String) -> Texture2D:
	var button: Button = choices[piece]
	if button.icon != null:
		return button.icon
	var preview_piece := piece
	if piece.begins_with(REQUIREMENT_PREFIX):
		var fixture := piece.trim_prefix(REQUIREMENT_PREFIX)
		var facilities = workshop_editor.Facilities
		preview_piece = {
			facilities.BATHTUB: facilities.BATHTUBS[0],
			"Sushi belt": facilities.TRACK[0],
			facilities.PLAY_EQUIPMENT_REQUIREMENT: facilities.PLAY_EQUIPMENT[0],
		}.get(fixture,fixture)
	button.icon = _piece_preview(workshop_editor,preview_piece,button)
	_cache_preview(button)
	return button.icon

func _cache_preview(button: Button) -> void:
	if DisplayServer.get_name() != "headless":
		var preview: WeakRef = weakref(button.get_child(-1))
		RenderingServer.frame_post_draw.connect(func():
			var view := preview.get_ref() as SubViewport
			if view == null:
				return
			var pixels := view.get_texture().get_image()
			if pixels != null and not pixels.is_empty():
				var owner_button := view.get_parent() as Button
				owner_button.icon = ImageTexture.create_from_image(pixels)
				view.queue_free(),CONNECT_ONE_SHOT)

func unlock_christmas() -> void:
	if christmas_unlocked:
		return
	christmas_unlocked = true
	_add_creator_card("Clothes",Resident.CHRISTMAS_JUMPER,Resident.CLOTHES[Resident.CHRISTMAS_JUMPER])
	_add_creator_card("Extras",Resident.SANTA_HAT,Resident.extra_choices()[Resident.SANTA_HAT])

func _sync_workwear_cards() -> void:
	for button: Button in creator_cards["Workwear"]:
		buttons.erase(button)
		creator_grid.remove_child(button)
		button.queue_free()
	creator_cards["Workwear"].clear()
	var choices := creator_resident.workwear_choices() if creator_resident != null else []
	creator_categories["Workwear"].visible = not choices.is_empty()
	creator_choices["Workwear"] = 0
	if not choices.is_empty():
		creator_choices["Workwear"] = maxi(0,choices.find(creator_resident.uniform_style))
		for index in choices.size():
			_add_creator_card("Workwear",index,choices[index])

func show_resident(resident, mode: int) -> void:
	if activity_profile != resident or mode == 3 or stats_dismissed:
		show_activity_page(false)
	activity_profile = resident
	if mode == 3 and resident != null:
		if creator_resident != resident or not creator.visible:
			_open_appearance(resident)
	elif creator_resident != null:
		creator.hide()
		creator_resident = null
	card.visible = resident != null and mode != 3 and not stats_dismissed
	restore_stats.visible = resident != null and mode in [1,2] and stats_dismissed
	camera_button.visible = mode < 2
	build_entry.visible = mode == 0 and not build_panel.visible
	hint.visible = mode == 2
	if mode != 2:
		home_entry_notice.hide()
	for button in names:
		button.set_pressed_no_signal(resident != null and button.accessibility_name == resident.resident_name)
	if resident != null:
		focus_name.text = resident.resident_name + ("  ·  Child" if resident.is_child else "")
		outfit.text = resident.outfit_name
		follow.disabled = mode == 1
		play.disabled = mode == 2
	if mode == 2:
		controls.text = "Left thumb to walk · Right side to look" if touch_layout else "WASD to walk    ·    Drag to look    ·    E to interact    ·    T to talk"

func show_town_story(story: int, highest: int, in_town: bool) -> void:
	town_story_panel.visible = in_town and (workshop_editor.multi_story_building_enabled or highest > 0)
	town_story_readout.text = "Stories" if story < 0 else "Story %d" % (story+1)
	town_story_all.set_pressed_no_signal(story < 0)
	town_story_down.disabled = story < 0
	town_story_up.disabled = story >= highest

func show_type_picker(editor, assigning: bool) -> void:
	type_picker_title.text = "Assign room type" if assigning else "Structure type"
	assign_room_button.set_pressed_no_signal(assigning)
	var query := type_search.text.strip_edges()
	var any_visible := false
	for type: String in type_choices:
		var parked: bool = not editor.multi_story_building_enabled and type in [editor.APARTMENTS,editor.Facilities.SHARED_LOBBY]
		parked = parked or (type == editor.APARTMENTS and not editor.furnished_templates_enabled)
		var button: Button = type_choices[type]
		button.visible = not parked and (not assigning or (type in editor.Facilities.TYPES and type not in editor.Facilities.OUTDOOR_VENUES)) \
			and (query.is_empty() or type.containsn(query) or button.text.containsn(query))
		any_visible = any_visible or button.visible
	type_empty.visible = not any_visible
	type_scroll.scroll_vertical = 0

func show_activity_page(open: bool) -> void:
	if activity_page.visible == open:
		return
	if open:
		stats_scroll_position = profile_scroll.scroll_vertical
		activity_revision = -1
		activity_log.text = "No activity recorded yet."
	activity_page.visible = open
	stats_page.visible = not open
	activity_button.text = "Back to stats" if open else "Activities"
	profile_scroll.set_deferred("scroll_vertical",0 if open else stats_scroll_position)

func show_activity_history(history: Array[Dictionary], revision: int, now: float, hour: float, day: float) -> void:
	var clipped: bool = not history.is_empty() and history.front().at < now-day
	if activity_revision == revision and activity_window_clipped == clipped:
		return
	activity_revision = revision
	activity_window_clipped = clipped
	var rows: Array[String] = []
	for index in range(history.size()-1,-1,-1):
		var entry := history[index]
		var time := fposmod(entry.at,day)
		var stamp := "Day %d · %02d:%02d" % [floori(entry.at/day)+1,floori(time/hour),floori(fposmod(time,hour))]
		if index == 0 and clipped:
			stamp = "At start of window"
		var row: String = stamp + " · " + entry.activity
		if index == history.size()-1:
			row += " (ongoing)"
		if not entry.detail.is_empty():
			row += "\n" + entry.detail
		var gains: Array[String] = []
		if index != 0 or not clipped:
			for need: String in entry.gains:
				var points := floori(entry.gains[need])
				if points > 0:
					gains.append("+%d %s" % [points,NEED_LABELS[need]])
		if not gains.is_empty():
			row += "\n" + " · ".join(gains)
		rows.append(row)
	activity_log.text = "No activity recorded yet." if rows.is_empty() else "\n\n".join(rows)

func show_residents(open: bool, pick_mayor := false) -> void:
	if residents_window.visible == open:
		return
	residents_window.visible = open
	residents_button.set_pressed_no_signal(open)
	if open:
		roster_search.clear()
		_filter_roster("")
		choosing_mayor = pick_mayor
		card.reparent(resident_detail,false)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if choosing_mayor:
			card_visible_before_mayor = card.visible
			card.hide()
			residents_title.text = "Select a mayor"
			residents_window.offset_left = -180
			residents_window.offset_right = 180
			residents_scroll.scroll_vertical = 0
	else:
		card.reparent(surface,false)
		card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		card.offset_left = -390
		card.offset_right = -25
		card.offset_bottom = -20
		card.offset_top = card.offset_bottom - card.get_combined_minimum_size().y
		card.grow_vertical = Control.GROW_DIRECTION_BEGIN
		if choosing_mayor:
			choosing_mayor = false
			card.visible = card_visible_before_mayor
			residents_title.text = "Residents"
			residents_window.offset_left = -382
			residents_window.offset_right = 382

func _fit_roster() -> void:
	roster.offset_left = roster.offset_right - roster.get_combined_minimum_size().x

func show_issue_count(count: int) -> void:
	issues_button.visible = count > 0
	issues_button.text = str(count)
	var caption := "1 resident needs attention" if count == 1 else "%d residents need attention" % count
	issues_button.tooltip_text = caption
	issues_button.accessibility_name = caption

func show_summary(index: int, happiness: float, rate: float, issue: String) -> void:
	happiness_bars[index].value = happiness
	_show_trend(happiness_trends[index],rate)
	resident_warnings[index].self_modulate.a = 0.0 if issue.is_empty() else 1.0
	names[index].tooltip_text = names[index].accessibility_name + ("" if issue.is_empty() else "\n"+issue)
	names[index].accessibility_description = issue

func show_needs(needs: Dictionary, happiness: float, rates: Dictionary, issue: String) -> void:
	for need: String in need_bars:
		need_bars[need].value = happiness if need == "Happiness" else needs[need]
		_show_trend(need_trends[need],rates[need])
	alert_label.text = issue
	alert_box.visible = not issue.is_empty()

func _trend_indicator(parent: Control) -> Label:
	var indicator := _label(parent,"",15)
	indicator.custom_minimum_size.x = 32
	indicator.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return indicator

func _show_trend(indicator: Label, rate: float) -> void:
	var speed := absf(rate)
	var count := 0
	if speed >= 12:
		count = 3
	elif speed >= 4:
		count = 2
	elif speed >= .1:
		count = 1
	var chevrons := (">" if rate > 0 else "<").repeat(count)
	if indicator.text == chevrons:
		return
	indicator.text = chevrons
	indicator.add_theme_color_override("font_color",Color("376545") if rate > 0 else Color("9a5141"))
	var direction := "Rising" if rate > 0 else "Falling"
	indicator.accessibility_name = "" if count == 0 else direction + (" quickly" if count == 3 else "")

func _meter(parent: Control, tint: String) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(58,11)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background",_style(Color("ead8c0"),Color("ead8c0"),5,0,0))
	bar.add_theme_stylebox_override("fill",_style(Color(tint),Color(tint),5,0,0))
	parent.add_child(bar)
	return bar

func _icon_texture(index: int) -> Texture2D:
	var texture := AtlasTexture.new()
	texture.atlas = RESIDENT_ICONS
	texture.region = Rect2(index*64,0,64,64)
	texture.filter_clip = true
	return texture

func _icon(parent: Control, index: int, icon_size: int) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = _icon_texture(index)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(icon_size,icon_size)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)
	return icon

func _icon_button(parent: Control, index: int, caption: String, callback: Callable) -> Button:
	var button := _button(parent,"",callback)
	button.icon = _icon_texture(index)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width",32)
	for state in ["normal","hover","pressed","hover_pressed"]:
		var appearance := button.get_theme_stylebox(state).duplicate() as StyleBoxFlat
		appearance.content_margin_left = 5
		appearance.content_margin_right = 5
		button.add_theme_stylebox_override(state,appearance)
	button.tooltip_text = caption
	button.accessibility_name = caption
	return button

func show_toy_controls(active: bool, in_reach: bool, slime: bool, playing: bool) -> void:
	toy_panel.visible = active
	hint.visible = playing and not active
	if active:
		toy_mix_ins.visible = slime and in_reach
		if not in_reach:
			toy_instructions.text = "Walk back to the toy to keep playing"
			return
		var control := "Left thumb to walk · Drag" if touch_layout else "WASD to walk · Drag or arrows"
		var down := "Poke" if slime else "Squeeze"
		toy_instructions.text = control + " · ↓ " + down + " · ↑ Stretch" + (" · ↔ Stir" if slime else "")

func show_interaction(label: String) -> void:
	action.visible = not label.is_empty()
	if action.visible:
		action.text = label

func show_home_entry_issue(message: String) -> void:
	home_entry_notice.visible = not message.is_empty()
	if home_entry_notice.visible:
		home_entry_message.text = message

func show_stick(active: bool, at: Vector2, offset: Vector2) -> void:
	pad.visible = active
	pad_at = at - surface.global_position
	pad_offset = offset
	pad.queue_redraw()

func over_panel(at: Vector2) -> bool:
	if not makeup_prompt_text.disabled and makeup_prompt_text.is_visible_in_tree() and makeup_prompt_text.get_global_rect().has_point(at):
		return true
	for control: Control in [mayor_appoint,mayor_portrait,mayor_alternate,mayor_prompt_toggle]:
		if control.is_visible_in_tree() and control.get_global_rect().has_point(at):
			return true
	return _top_panel_at(at) != null or _workplace_marker_at(at) != null

func _top_panel_at(at: Vector2) -> Control:
	var top: Control
	for panel in panels:
		if panel.is_visible_in_tree() and panel.get_global_rect().has_point(at) \
				and (top == null or panel.is_greater_than(top)):
			top = panel
	return top

func button_at(at: Vector2, scope: Control = null) -> Button:
	if scope == null and resident_dialog.visible:
		scope = resident_dialog_panel
	if scope == null and creator.visible:
		scope = creator
	if scope == null:
		scope = _top_panel_at(at)
	var top: Button
	for button in buttons:
		if not is_instance_valid(button) or button.disabled \
				or (scope != null and scope != button and not scope.is_ancestor_of(button)):
			continue
		if _control_contains(button,at,scope) and (top == null or button.is_greater_than(top)):
			top = button
	if top != null or scope != null:
		return top
	return _workplace_marker_at(at)

func _control_contains(control: Control, at: Vector2, scope: Control = null) -> bool:
	if not control.is_visible_in_tree() or not control.get_global_rect().has_point(at):
		return false
	var ancestor := control.get_parent() as Control
	while ancestor != null and ancestor != scope:
		if (ancestor.clip_contents or ancestor is ScrollContainer) and not ancestor.get_global_rect().has_point(at):
			return false
		ancestor = ancestor.get_parent() as Control
	return true

func _workplace_marker_at(at: Vector2) -> Button:
	for marker: Button in workplace_markers.get_children():
		if marker.visible and marker.get_global_rect().has_point(at):
			return marker
	return null

func add_workplace_marker(caption: String, callback: Callable) -> Button:
	var marker := Button.new()
	marker.text = caption
	marker.custom_minimum_size.y = 44
	marker.add_theme_font_size_override("font_size",15)
	marker.pressed.connect(callback)
	marker.hide()
	workplace_markers.add_child(marker)
	marker.reset_size()
	return marker

func add_social_caption(speech: bool, change := 0, text := "") -> PanelContainer:
	var caption := PanelContainer.new()
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := Color("fffaf0")
	var stroke := BORDER
	var ink := INK
	if change > 0:
		fill = Color("eef6dd")
		stroke = Color("abbd83")
		ink = Color("41613a")
	elif change < 0:
		fill = Color("ffebe3")
		stroke = Color("df9a89")
		ink = Color("983e37")
	var style := _style(fill,stroke,13,12,7)
	style.shadow_size = 3
	style.shadow_offset = Vector2(0,2)
	style.shadow_color = Color(0.26,0.18,0.13,0.23)
	caption.add_theme_stylebox_override("panel",style)
	social_captions.add_child(caption)
	var label := _label(caption,"",17 if speech else 20)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color",ink)
	if speech:
		label.custom_minimum_size.x = 174.0
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		caption.size.x = 198.0
		caption.minimum_size_changed.connect(caption.reset_size,CONNECT_DEFERRED)
		var tail := Polygon2D.new()
		tail.color = fill
		tail.polygon = PackedVector2Array([Vector2(-7,-2),Vector2(7,-2),Vector2(0,7)])
		caption.add_child(tail)
		var position_tail := func(): tail.position = Vector2(caption.size.x*.5,caption.size.y-1)
		caption.resized.connect(position_tail)
		position_tail.call()
	else:
		label.text = text if not text.is_empty() else ("Friendship ++" if change > 0 else "Friendship −")
		caption.reset_size()
	return caption

func _draw_pad() -> void:
	pad.draw_circle(pad_at, 53, Color(0.99, 0.94, 0.82, 0.52), true, -1, true)
	pad.draw_arc(pad_at, 53, 0, TAU, 48, Color(0.42, 0.29, 0.25, 0.62), 2, true)
	pad.draw_circle(pad_at + pad_offset * 36.0, 20, Color(0.59, 0.41, 0.36, 0.84), true, -1, true)

func _panel(parent: Control, preset: int, bounds: Rect2) -> PanelContainer:
	var panel := PanelContainer.new()
	parent.add_child(panel)
	panel.set_anchors_and_offsets_preset(preset)
	panel.offset_left = bounds.position.x
	panel.offset_top = bounds.position.y
	panel.offset_right = bounds.end.x
	panel.offset_bottom = bounds.end.y
	panels.append(panel)
	return panel

func _button(parent: Control, caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2.ONE*TOUCH_TARGET if touch_layout else Vector2(45,44)
	if callback.is_valid():
		button.pressed.connect(callback)
	buttons.append(button)
	parent.add_child(button)
	return button

func _label(parent: Control, caption: String, size: int) -> Label:
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size", size)
	parent.add_child(label)
	return label

static func _theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 17
	theme.set_constant("separation", "HBoxContainer", 7)
	theme.set_color("font_color", "Label", INK)
	theme.set_color("font_color", "LineEdit", INK)
	theme.set_color("font_placeholder_color", "LineEdit", Color("8b716b"))
	theme.set_color("caret_color", "LineEdit", INK)
	theme.set_stylebox("normal", "LineEdit", _style(Color("fff9ed"), BORDER, 10, 12, 7))
	theme.set_color("font_color", "Button", INK)
	theme.set_color("font_pressed_color", "Button", INK)
	theme.set_color("font_hover_color", "Button", INK)
	theme.set_color("font_hover_pressed_color", "Button", INK)
	theme.set_color("font_focus_color", "Button", INK)
	theme.set_color("font_disabled_color", "Button", Color("8b716b"))
	var panel := _style(PAPER, BORDER, 19, 13, 10)
	theme.set_stylebox("panel", "PopupPanel", panel)
	panel.shadow_color = Color(0.40, 0.26, 0.22, 0.15)
	panel.shadow_size = 4
	panel.shadow_offset = Vector2(0, 3)
	theme.set_stylebox("panel", "PanelContainer", panel)
	theme.set_stylebox("normal", "Button", _style(Color("f5dfc2"), Color("e9c2a5"), 12, 12, 5))
	theme.set_stylebox("hover", "Button", _style(Color("f9e8cf"), Color("dba98c"), 12, 12, 5))
	theme.set_stylebox("pressed", "Button", _style(Color("f2c3a9"), Color("d99a82"), 12, 12, 5))
	theme.set_stylebox("hover_pressed", "Button", theme.get_stylebox("pressed", "Button"))
	theme.set_stylebox("disabled", "Button", _style(Color("f5e9d4"), Color("eed5b8"), 12, 12, 5))
	var focus := _style(Color.TRANSPARENT, Color("a96959"), 12, 0, 0)
	theme.set_stylebox("focus", "Button", focus)
	theme.set_stylebox("focus", "LineEdit", focus)
	return theme

static func _style(fill: Color, stroke: Color, radius: int, horizontal: int, vertical: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = stroke
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	style.content_margin_left = horizontal
	style.content_margin_right = horizontal
	style.content_margin_top = vertical
	style.content_margin_bottom = vertical
	return style
