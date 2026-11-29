extends CanvasLayer

signal resident_picked(index: int)
signal resident_reference_opened(resident: Resident)
signal stats_toggled(open: bool)
signal residents_opened
signal issues_opened
signal bed_creation_requested
signal resident_created(bed: String, label: String, coat: String, clothes: int, extra: int, child: bool)
signal mode_picked(mode: int)
signal home_action(action: String)
signal chat_opened
signal chat_target_picked(slot: int)
signal chat_page_picked(step: int)
signal chat_tone_picked(tone: String)
signal bed_option_picked(slot: int)
signal bed_page_picked(step: int)
signal bed_picker_closed
signal grocery_action(action: String)
signal fridge_refill
signal fridge_closed
signal light_action(action: String, value: Variant)
signal facility_action(action: String)
signal stand_action(action: String)
signal workplace_resident_picked(slot: int)
signal workplace_page_picked(step: int)
signal lift_descended
signal interacted
signal zoomed(amount: float)
signal camera_turned(direction: int)
signal outfit_picked(accessory: bool, index: int)
signal workwear_picked(index: int)
signal build_action(action: String)
signal rug_resized(delta: Vector2i)
signal turned
signal expression_picked(index: int)
signal coat_picked(coat: String)

const Resident = preload("res://scripts/resident.gd")

const INK := Color("624b47")
const PAPER := Color("fff3dc")
const BORDER := Color("e4b99a")
const PAGE_SIZE := 3
const LIGHT_COLOURS := {
	"Warm": Color("ffdbaf"), "Neutral": Color("fff4e9"), "Cool": Color("cfdeff"),
	"Rose": Color("ffb9c7"), "Lavender": Color("d8c0ff"), "Mint": Color("bdebd6"),
}
const PALETTE_SIZE := 6
const BUILD_SYMBOLS := {"Floor":"▦","Walls":"▤","Appliances":"▣","Furniture":"▰","Outdoors":"♧","Christmas":"★"}
const FARM_LABELS := {"Floor":"Ground","Walls":"Fences","Appliances":"Crops"}
const WORKSHOP_ICONS = preload("res://assets/plot/workshop-icons.png")
const RESIDENT_ICONS = preload("res://assets/ui/resident-icons.png")
const NEED_LABELS := {"Happiness":"Happiness","Hunger":"Fullness","Tiredness":"Energy","Boredom":"Fun","Friendship":"Friendship","Hygiene":"Hygiene","Fitness":"Fitness","Health":"Health","Beauty":"Beauty","Skin care":"Skin care"}
const NEED_COLORS := ["bd655c","d49a59","8d82ad","cc895f","7e9b68","6b9d9a","aa84b1","8ba587","be7299","729d83"]
const NEED_SYMBOLS := {"Fitness":"◆","Health":"♥","Beauty":"✦","Skin care":"●"}
const CREATOR_NAMES := ["Maple","Mochi","Pebble","Fern","Biscuit","Juniper","Toffee","Wattle","Poppy","Fig","Hazel","Pudding","Pickle","Cloverleaf","Noodle","Honey","Pecan","Sunny","Olive","Miso","Bramble","Taro","Peaches","Wren"]

class WorkplacePicker extends VBoxContainer:
	var caption: Label
	var rows: Array[Button] = []
	var previous: Button
	var next: Button

class WorkplaceStaff extends VBoxContainer:
	var portraits: HFlowContainer
	var menu: VBoxContainer
	var toggle: Button
	var worker_choices: Array[Button] = []
	var staff_choices: HFlowContainer
	var staff_add: Button
	var worker_index := -1

var creator: PanelContainer
var creator_shade: ColorRect
var creator_bed := ""
var creator_home: Label
var creator_name: LineEdit
var creator_error: Label
var creator_view: SubViewport
var creator_model: Resident
var creator_taken_names: Array[String] = []
var random_name_button: Button
var residents_scroll: ScrollContainer
var roster_row: VBoxContainer
var creation_options := [0,0,0,0]
var creation_buttons: Array[Button] = []
var residents_button: Button
var issues_button: Button
var residents_window: PanelContainer
var resident_detail: HBoxContainer
var surface: Control
var workplace_markers: Control
var social_captions: Control
var happiness_bars: Array[ProgressBar] = []
var happiness_trends: Array[Label] = []
var resident_warnings: Array[TextureRect] = []
var confirm_creation: Button

var roster: PanelContainer
var build_panel: PanelContainer
var build_title: Label
var farm_build := false
var type_panel: PanelContainer
var type_scroll: ScrollContainer
var checklist_panel: PanelContainer
var checklist_title: Label
var checklist_text: RichTextLabel
var template_button: Button
var manage_button: Button
var facility_panel: PanelContainer
var facility_title: Label
var facility_status: Label
var facility_residents: Label
var facility_resident_portraits: HFlowContainer
var facility_staff: WorkplaceStaff
var facility_picker: WorkplacePicker
var facility_unassign: Button
var facility_visit: Button
var facility_change_visitor: Button
var facility_makeup: Button
var christmas_panel: PanelContainer
var christmas_title: Label
var christmas_find: Button
var christmas_unlocked := false
var makeup_prompt: PanelContainer
var makeup_prompt_text: Label
var facility_report: Button
var facility_remove: Button
var palette := HBoxContainer.new()
var palette_filters := HBoxContainer.new()
var palette_filter_buttons := {}
var palette_groups := {}
var palette_category := ""
var palette_filter := "All"
var palette_options: Array = []
var palette_page := 0
var palette_arrows: Array[Button] = []
var workshop_editor: Node3D
var edit_buttons := {}
var build_entry: PanelContainer
var home_buttons := {}
var bed_panel: PanelContainer
var bed_create_button: Button
var bed_owner_label: Label
var bed_owner_reference: Button
var bed_status: Label
var bed_options: WorkplacePicker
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
var chat_picker: WorkplacePicker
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
var stand_panel: PanelContainer
var stand_title: Label
var stand_status: Label
var stand_staff: WorkplaceStaff
var stand_picker: WorkplacePicker
var stand_remove: Button
var stand_delete: Button
var stand_visit: Button
var clock_label: Label
var fridge_panel: PanelContainer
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
var hint: PanelContainer
var choices := {}
var category_buttons := {}
var enabled_categories: Array = []
var build_status: Label
var story_label: Label
var story_down: Button
var story_up: Button
var rug_controls := HBoxContainer.new()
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
var talk_button: Button
var lift_down: Button
var follow: Button
var play: Button
var dress: Button
var wardrobe: PanelContainer
var wardrobe_title: Label
var wardrobe_error: Label
var resident_coat_icons: Array[TextureRect] = []
var wardrobe_categories: Dictionary[String, Button] = {}
var wardrobe_cards: Dictionary[String, Array] = {}
var wardrobe_items: HBoxContainer
var wardrobe_arrows: Array[Button] = []
var wardrobe_category := "Clothes"
var wardrobe_page := 0
var wardrobe_resident: Resident
var wardrobe_workwear_role := ""
var done: Button
var turn: Button
var zoom_panel: PanelContainer
var pad: Control
var pad_at := Vector2.ZERO
var pad_offset := Vector2.ZERO

func assemble(residents: Array, editor: Node3D) -> void:
	workshop_editor = editor
	surface = Control.new()
	add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.theme = _theme()
	social_captions = Control.new()
	social_captions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.add_child(social_captions)
	workplace_markers = Control.new()
	workplace_markers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.add_child(workplace_markers)
	pad = Control.new()
	surface.add_child(pad)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.draw.connect(_draw_pad)
	pad.hide()

	var title := _panel(surface, Control.PRESET_TOP_LEFT, Rect2(26, 22, 0, 0))
	var title_stack := VBoxContainer.new()
	title_stack.add_theme_constant_override("separation", 2)
	title.add_child(title_stack)
	_label(title_stack, "Capybara City", 31)
	clock_label = _label(title_stack, "", 13)
	clock_label.add_theme_color_override("font_color", Color("916b60"))

	makeup_prompt = _panel(surface,Control.PRESET_CENTER_TOP,Rect2(-205,22,410,0))
	makeup_prompt_text = _label(makeup_prompt,"",16)
	makeup_prompt_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	makeup_prompt_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	makeup_prompt.hide()
	christmas_panel = _panel(surface,Control.PRESET_CENTER_TOP,Rect2(-200,22,400,0))
	var christmas_stack := VBoxContainer.new()
	christmas_panel.add_child(christmas_stack)
	christmas_title = _label(christmas_stack,"Your first mall is open!",19)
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

	zoom_panel = _panel(surface, Control.PRESET_BOTTOM_LEFT, Rect2(26, -92, 0, 0))
	zoom_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var zoom_row := HBoxContainer.new()
	zoom_panel.add_child(zoom_row)
	_camera_buttons(zoom_row)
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
	_build_icon_button(entry_tools,"Demolish",bulldozer)
	_build_icon_button(entry_tools,"Move",move_icon)
	_button(entry_tools,"Build",func(): build_action.emit("Build"))

	build_panel = _panel(surface, Control.PRESET_BOTTOM_LEFT, Rect2(26, -20, 0, 0))
	build_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var catalog := VBoxContainer.new()
	build_panel.add_child(catalog)
	var bar := HBoxContainer.new()
	edit_buttons["Demolish"] = _build_icon_button(bar,"Demolish",bulldozer)
	edit_buttons["Move"] = _build_icon_button(bar,"Move",move_icon)
	for action in ["Demolish","Move"]:
		edit_buttons[action].toggle_mode = true
	build_title = _label(bar, "Build", 18)
	build_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_camera_buttons(bar)
	var edit_tools := HBoxContainer.new()
	bar.add_child(edit_tools)
	var tool_icons := {"Rotate":2,"Undo":3,"Fill":4,"Pan":5}
	for entry: String in tool_icons:
		var button := _button(edit_tools,entry if entry == "Pan" else "",func(): build_action.emit(entry))
		if entry != "Pan":
			var icon := AtlasTexture.new()
			icon.atlas = WORKSHOP_ICONS
			icon.region = Rect2(tool_icons[entry]*24,0,24,24)
			button.icon = icon
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.tooltip_text = {"Rotate":"Rotate piece (right-click)","Fill":"Flood fill"}.get(entry,entry)
		button.accessibility_name = button.tooltip_text
		button.toggle_mode = entry in ["Fill","Pan"]
		edit_buttons[entry] = button
	story_down = _button(bar,"−",func(): build_action.emit("Previous story"))
	story_down.accessibility_name = "Previous story"
	story_label = _label(bar,"Story 1",14)
	story_up = _button(bar,"+",func(): build_action.emit("Next story"))
	story_up.accessibility_name = "Next story"
	_button(bar,"Structure type",func(): build_action.emit("Choose structure"))
	template_button = _button(bar,"Use template",func(): build_action.emit("Template"))
	manage_button = _button(bar,"Manage",func(): build_action.emit("Manage"))
	_button(bar,"Done",func(): build_action.emit("Done"))
	catalog.add_child(palette_filters)
	var filter_labels: Array = ["All"]
	for groups: Dictionary in editor.BUILD_GROUPS.values():
		for label: String in groups:
			if label not in filter_labels:
				filter_labels.append(label)
	for label: String in filter_labels:
		var filter := _button(palette_filters,label,func(): _filter_palette(label))
		filter.toggle_mode = true
		palette_filter_buttons[label] = filter
	palette_filters.hide()
	var row_tools := HBoxContainer.new()
	catalog.add_child(row_tools)
	var tools := GridContainer.new()
	tools.columns = 2
	row_tools.add_child(tools)
	for category: String in editor.CATALOG:
		var button := _button(tools,BUILD_SYMBOLS[category]+"  "+category,func(): build_action.emit(category))
		button.toggle_mode = true
		category_buttons[category] = button
	var previous := _button(row_tools,"‹",func(): _show_palette_page(palette_page-1))
	previous.tooltip_text = "Previous items"
	palette_arrows.append(previous)
	palette.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_tools.add_child(palette)
	for entry: String in editor.TOOLS:
		var button := _preview_card(palette,entry,func(): build_action.emit(entry))
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.hide()
		choices[entry] = button
	var next := _button(row_tools,"›",func(): _show_palette_page(palette_page+1))
	next.tooltip_text = "More items"
	palette_arrows.append(next)
	var feedback := HBoxContainer.new()
	catalog.add_child(feedback)
	build_status = _label(feedback, "", 14)
	build_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	catalog.add_child(rug_controls)
	rug_size_label = _label(rug_controls,"",16)
	var resize_captions := {Vector2i.LEFT:"Width −",Vector2i.RIGHT:"Width +",Vector2i.UP:"Length −",Vector2i.DOWN:"Length +"}
	for delta: Vector2i in resize_captions:
		rug_resize_buttons[delta] = _button(rug_controls,resize_captions[delta],func(): rug_resized.emit(delta))
	rug_controls.hide()
	catalog.add_child(bar)
	build_panel.hide()
	type_panel = _panel(surface,Control.PRESET_TOP_RIGHT,Rect2(-312,22,286,0))
	var picker := VBoxContainer.new()
	picker.add_theme_constant_override("separation",10)
	type_panel.add_child(picker)
	var picker_header := HBoxContainer.new()
	picker.add_child(picker_header)
	_label(picker_header,"Structure type",22).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_icon_button(picker_header,9,"Close structure picker",func(): build_action.emit("Choose structure"))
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
	for type: String in [editor.Facilities.OUTDOORS] + editor.Facilities.TYPES.keys() + [editor.APARTMENTS]:
		var type_button := _button(types,type,func(): build_action.emit("Type:"+type))
		type_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		type_button.custom_minimum_size.y = 52
		type_button.add_theme_constant_override("icon_max_width",48)
	type_panel.hide()
	type_panel.visibility_changed.connect(func():
		if not type_panel.is_visible_in_tree():
			return
		var icon_pieces := {
			editor.Facilities.OUTDOORS:"Tree",
			editor.APARTMENTS:editor.LIFT,
			editor.Facilities.MALL:"Fitting mirror",
			editor.Facilities.SUSHI:editor.Facilities.TRACK[0],
			editor.Facilities.CINEMA:"Movie screen",
			editor.Facilities.LIBRARY:"Bookshelf",
			editor.Facilities.SPRINGS:"Towel rack",
		}
		for row: Button in types.get_children():
			if row.icon == null:
				var piece: String = icon_pieces[row.text] if icon_pieces.has(row.text) else editor.Facilities.TYPES[row.text].fixtures[0]
				row.icon = _palette_icon(piece))

	checklist_panel = _panel(surface,Control.PRESET_TOP_RIGHT,Rect2(-330,22,304,0))
	var checklist := VBoxContainer.new()
	checklist_panel.add_child(checklist)
	checklist_title = _label(checklist,"",21)
	checklist_text = RichTextLabel.new()
	checklist_text.bbcode_enabled = true
	checklist_text.fit_content = true
	checklist_text.scroll_active = false
	checklist_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	checklist_text.add_theme_font_size_override("normal_font_size",16)
	checklist.add_child(checklist_text)
	checklist_panel.hide()

	facility_panel = _panel(surface,Control.PRESET_TOP_LEFT,Rect2(26,116,430,0))
	var facility := VBoxContainer.new()
	facility_panel.add_child(facility)
	var facility_header := HBoxContainer.new()
	facility.add_child(facility_header)
	facility_title = _label(facility_header,"",23)
	facility_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(facility_header,"Close",func(): facility_action.emit("Close"))
	facility_status = _label(facility,"",16)
	facility_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	facility_residents = _label(facility,"",16)
	facility_residents.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	facility_resident_portraits = HFlowContainer.new()
	facility.add_child(facility_resident_portraits)
	facility_staff = _workplace_staff(facility,facility_action.emit)
	facility_picker = _workplace_picker(facility_staff.menu)
	facility_unassign = _button(facility_staff.menu,"Remove worker",func(): facility_action.emit("Unassign"))
	facility_unassign.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var visit := HBoxContainer.new()
	facility.add_child(visit)
	facility_visit = _button(visit,"",func(): facility_action.emit("Visit"))
	facility_visit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	facility_visit.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	facility_change_visitor = _button(visit,"Change visitor",func(): facility_action.emit("Change visitor"))
	facility_makeup = _button(facility,"Paint Makeup",func(): facility_action.emit("Makeup"))
	facility_report = _button(facility,"Report a case",func(): facility_action.emit("Report"))
	facility_remove = _button(facility,"Delete venue (Undo available)",func(): facility_action.emit("Remove"))
	facility_remove.tooltip_text = "Remove this venue and its building pieces and furnishings"
	facility_panel.hide()

	hint = _panel(surface, Control.PRESET_BOTTOM_LEFT, Rect2(26, -56, 0, 36))
	controls = _label(hint, "", 15)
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
	var window_title := _label(window_header,"Residents",24)
	window_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_icon_button(window_header,9,"Close residents",func(): show_residents(false))
	resident_detail = HBoxContainer.new()
	resident_detail.add_theme_constant_override("separation",14)
	window_stack.add_child(resident_detail)
	var master := VBoxContainer.new()
	master.custom_minimum_size.x = 300
	resident_detail.add_child(master)
	var column_names := HBoxContainer.new()
	master.add_child(column_names)
	var name_heading := _label(column_names,"Resident",14)
	name_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var happiness_heading := _label(column_names,"Happiness",14)
	happiness_heading.custom_minimum_size.x = 104
	happiness_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_icon(column_names,8,25).tooltip_text = "Issues"
	residents_scroll = ScrollContainer.new()
	residents_scroll.custom_minimum_size.y = 344
	residents_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	residents_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	residents_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	residents_scroll.follow_focus = true
	master.add_child(residents_scroll)
	var column_end := Control.new()
	column_end.custom_minimum_size.x = residents_scroll.get_v_scroll_bar().get_combined_minimum_size().x + 2
	column_names.add_child(column_end)
	roster_row = VBoxContainer.new()
	roster_row.add_theme_constant_override("separation",8)
	roster_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	residents_scroll.add_child(roster_row)
	residents_window.hide()

	bed_panel = _panel(surface,Control.PRESET_CENTER_TOP,Rect2(-215,116,430,0))
	var bed_assignment := VBoxContainer.new()
	bed_panel.add_child(bed_assignment)
	var heading := HBoxContainer.new()
	bed_assignment.add_child(heading)
	bed_owner_label = _label(heading,"",19)
	bed_owner_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(heading,"Close",func(): bed_picker_closed.emit())
	bed_owner_reference = _resident_reference(bed_assignment)
	bed_status = _label(bed_assignment,"",16)
	bed_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bed_create_button = _button(bed_assignment,"Create capybara",bed_creation_requested.emit)
	bed_options = _resident_picker(bed_assignment,"",bed_page_picked.emit,bed_option_picked.emit)
	for row in bed_options.rows:
		row.toggle_mode = false
		row.button_group = null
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
	stand_picker = _workplace_picker(stand_staff.menu)
	stand_remove = _button(stand_staff.menu,"Remove operator",func(): stand_action.emit("Unassign"))
	stand_remove.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	stand_visit = _button(stand,"Visit",func(): stand_action.emit("Visit"))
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

	grocery_panel = _panel(surface,Control.PRESET_CENTER_TOP,Rect2(-255,142,510,0))
	var grocery := VBoxContainer.new()
	grocery_panel.add_child(grocery)
	var grocery_header := HBoxContainer.new()
	grocery.add_child(grocery_header)
	var grocery_title := _label(grocery_header,"Willow Lane Grocery",21)
	grocery_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(grocery_header,"Close",func(): grocery_action.emit("Close"))
	grocery_buyer = _button(grocery,"",func(): grocery_action.emit("Buyer"))
	for type in ["Shelf","Chilled","Farm produce"]:
		_label(grocery,type,15)
		var items := HBoxContainer.new()
		grocery.add_child(items)
		for product: String in preload("res://scripts/home_life.gd").PRODUCTS:
			var section := "Farm produce" if product in workshop_editor.Facilities.CROPS else (
				"Chilled" if product in preload("res://scripts/home_life.gd").CHILLED else "Shelf")
			if section != type:
				continue
			var button := _button(items,product,func(): grocery_action.emit(product))
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grocery_choices[product] = button
	grocery_status = _label(grocery,"",15)
	grocery_stocker_reference = _resident_reference(grocery)
	_button(grocery,"Restock shelves and fridge",func(): grocery_action.emit("Restock"))
	grocery_manage = _button(grocery,"Manage grocery",func(): grocery_action.emit("Manage"))
	grocery_panel.hide()

	wardrobe = _panel(surface, Control.PRESET_BOTTOM_WIDE, Rect2(26, -20, -52, 0))
	wardrobe.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var dressing := VBoxContainer.new()
	wardrobe.add_child(dressing)
	var wardrobe_row := HBoxContainer.new()
	dressing.add_child(wardrobe_row)
	var categories := VBoxContainer.new()
	wardrobe_row.add_child(categories)
	wardrobe_arrows.append(_button(wardrobe_row,"‹",func(): _show_wardrobe_page(wardrobe_page-1)))
	wardrobe_arrows[0].tooltip_text = "Previous items"
	var items := HBoxContainer.new()
	items.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wardrobe_row.add_child(items)
	wardrobe_items = items
	var extras := Resident.extra_choices()
	extras[Resident.SANTA_HAT] = ""
	var wardrobe_options := {"Clothes":Resident.default_clothes(),"Extras":extras,"Expression":Resident.EXPRESSIONS,"Coat":Resident.COATS.keys(),"Workwear":[]}
	for category: String in wardrobe_options:
		var category_button := _button(categories,category,func(): _choose_wardrobe_category(category))
		category_button.toggle_mode = true
		wardrobe_categories[category] = category_button
		wardrobe_cards[category] = []
		for index in wardrobe_options[category].size():
			var label: String = wardrobe_options[category][index]
			if not label.is_empty():
				_add_wardrobe_card(category,Resident.CLOTHES.find(label) if category == "Clothes" else index,label)
	wardrobe_arrows.append(_button(wardrobe_row,"›",func(): _show_wardrobe_page(wardrobe_page+1)))
	wardrobe_arrows[1].tooltip_text = "More items"
	var wardrobe_actions := HBoxContainer.new()
	dressing.add_child(wardrobe_actions)
	wardrobe_title = _label(wardrobe_actions, "", 18)
	wardrobe_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wardrobe_error = _label(wardrobe_actions, "", 16)
	turn = _button(wardrobe_actions, "Turn around", func(): turned.emit())
	done = _button(wardrobe_actions, "Done", func(): mode_picked.emit(-1))
	wardrobe.hide()

	action = _button(surface, "", func(): interacted.emit())
	action.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	action.offset_left = -105
	action.offset_right = 105
	action.offset_top = -120
	action.offset_bottom = -71
	panels.append(action)
	action.hide()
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
	chat_picker = _resident_picker(conversation,"Talk to",
		func(step: int): chat_page_picked.emit(step),func(slot: int): chat_target_picked.emit(slot))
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
	creator_shade = ColorRect.new()
	creator_shade.color = Color(.25,.16,.13,.42)
	surface.add_child(creator_shade)
	creator_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	creator = _panel(surface,Control.PRESET_CENTER,Rect2(-340,0,680,0))
	creator.grow_vertical = Control.GROW_DIRECTION_BOTH
	creator.visibility_changed.connect(func(): creator_shade.visible = creator.visible)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation",10)
	creator.add_child(content)
	_label(content,"Create a capybara",25)
	creator_home = _label(content,"",16)
	var creator_body := HBoxContainer.new()
	creator_body.add_theme_constant_override("separation",14)
	content.add_child(creator_body)
	var preview_panel := PanelContainer.new()
	preview_panel.add_theme_stylebox_override("panel",_style(Color("f5dfc2"),BORDER,12,0,0))
	creator_body.add_child(preview_panel)
	var preview := TextureRect.new()
	preview.custom_minimum_size = Vector2(242,278)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview_panel.add_child(preview)
	creator_view = _preview_viewport(preview)
	creator_view.size = Vector2i(242,278)
	creator_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	preview.texture = _preview_texture(creator_view,Vector3(0,.84,0),Vector3(.85,.32,3),1.96)
	var form := VBoxContainer.new()
	form.add_theme_constant_override("separation",8)
	form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	creator_body.add_child(form)
	_label(form,"Name",16)
	var name_row := HBoxContainer.new()
	form.add_child(name_row)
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
	var fields := GridContainer.new()
	fields.columns = 2
	form.add_child(fields)
	var categories_names := ["Coat","Clothes","Extra","Age"]
	for index in categories_names.size():
		_label(fields,categories_names[index],16)
		var choice := _button(fields,"",func(): _cycle_creation(index))
		choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		creation_buttons.append(choice)
	creator_error = _label(content,"",16)
	var actions := HBoxContainer.new()
	content.add_child(actions)
	_button(actions,"Cancel",func(): creator.hide())
	confirm_creation = _button(actions,"Create",_submit_creation)
	confirm_creation.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	creator_name.text_submitted.connect(func(_text): _submit_creation())
	creator.hide()
	show_resident(null, 0)

func _fit_profile(profile: VBoxContainer) -> void:
	# Allow for the card header and, when docked, the Residents window header.
	var reserved_height := 176 if card.get_parent() == resident_detail else 108
	profile_scroll.custom_minimum_size.y = minf(profile.get_combined_minimum_size().y,maxf(0,surface.size.y-reserved_height))

func _fit_card() -> void:
	if card.get_parent() == surface:
		card.offset_top = card.offset_bottom - card.get_combined_minimum_size().y

func _center_residents_window() -> void:
	var half_height := residents_window.get_combined_minimum_size().y * .5
	residents_window.offset_top = -half_height
	residents_window.offset_bottom = half_height

func _camera_buttons(row: HBoxContainer) -> void:
	_button(row,"↶",func(): camera_turned.emit(-1)).tooltip_text = "Rotate view left"
	_button(row,"↷",func(): camera_turned.emit(1)).tooltip_text = "Rotate view right"
	_button(row,"−",func(): zoomed.emit(1.0 / 0.89)).tooltip_text = "Zoom out"
	_button(row,"+",func(): zoomed.emit(0.89)).tooltip_text = "Zoom in"

func _build_icon_button(row: HBoxContainer, action: String, icon: Texture2D) -> Button:
	var button := _button(row,"",func(): build_action.emit(action))
	button.icon = icon
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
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

func _preview_viewport(parent: Control) -> SubViewport:
	var view := SubViewport.new()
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
	if entry in editor.WALL_DECOR:
		layer = 5
	editor.draw_piece(stage,Vector4i(0,0,0,layer),[entry,0],false,true)
	stage.get_child(0).position = Vector3.ZERO
	if entry in editor.Facilities.RUGS:
		var rug_size: Vector2i = editor.Facilities.rug_size(entry)
		return _preview_texture(view,Vector3.ZERO,Vector3(1,5,1),rug_size.y*editor.STEP*1.25)
	if entry in editor.Facilities.PLAY_EQUIPMENT:
		var playground = editor.FacilityArt.Playground
		var size: Vector2i = playground.footprint(entry)
		var height: float = playground.HEIGHTS[entry]
		var center := Vector3((size.x-1)*editor.STEP,height,(size.y-1)*editor.STEP)*.5
		return _preview_texture(view,center,Vector3(2,1.7,3),1.35*maxf(height,maxi(size.x,size.y)*editor.STEP))
	var bed_sized := entry in ["Bed",workshop_editor.Facilities.EXAM_TABLE]
	var tall: bool = layer >= 3 or entry in ["Mirror","Clothes rack","Fitting mirror","Evidence locker"] + workshop_editor.Facilities.FRIDGES + workshop_editor.Facilities.LAMPS
	var target := Vector3(0,.51 if tall else .20, .33 if bed_sized else 0.0)
	if entry in editor.SOLID_WALL_DECOR:
		return _preview_texture(view,Vector3(0,.595,0),Vector3(.25,.2,3),.78 if entry in editor.Facilities.CLINIC_WALL_DECOR else .63)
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
	elif entry in editor.Landscape.ITEMS:
		target.y = .42 if entry in editor.Landscape.FOUNTAINS + ["Garden lantern","Birdhouse",editor.Facilities.FERN] else .22
		return _preview_texture(view,target,Vector3(2.0,2.0,3),1.32)
	var wide: bool = entry in editor.Landscape.TREES + ["Bench","Pond",editor.Christmas.TREE] + editor.STANDS + workshop_editor.Facilities.COUCHES
	var size := 2.05 if bed_sized or wide else (1.70 if tall or entry in workshop_editor.Facilities.FIXTURES else 1.45)
	return _preview_texture(view,target,Vector3(2.0,2.0,3),size)

func _wardrobe_preview(category: String, index: int, button: Button) -> Texture2D:
	var view := _preview_viewport(button)
	view.size = Vector2i(112,78)
	var model := Resident.new()
	view.add_child(model)
	var clothes := index if category == "Clothes" else 0
	var extra := index if category == "Extras" else 0
	var coat: String = Resident.COATS.values()[index] if category == "Coat" else Resident.COATS["Honey"]
	var child := category == "Workwear" and wardrobe_resident.is_child
	model.assemble("Preview",coat,"",Vector2i(clothes,extra),child)
	if category == "Workwear":
		var style: String = wardrobe_resident.workwear_choices()[index] if index > 0 else ""
		model.wear_uniform(wardrobe_resident.uniform,wardrobe_resident.uniform_extra,wardrobe_resident.uniform_role,style)
		return _preview_texture(view,Vector3(0,.43 if child else .56,.10),Vector3(.7,.25,3),.88 if child else 1.14)
	if category in ["Coat","Expression"]:
		if category == "Expression":
			model.set_expression(index)
		return _preview_texture(view,Vector3(0,1.22,.18),Vector3(0,.1,3),.82)
	if extra >= Resident.FIRST_HAT:
		var label: String = Resident.extra_choices()[extra]
		if label == Resident.STETHOSCOPE:
			return _preview_texture(view,Vector3(0,.68,.20),Vector3(.25,.12,3),.73)
		var height := 1.61 if label == "Boba tea hat" else 1.49
		var angle := Vector3(1.65,.85,3) if label.ends_with("trucker cap") else Vector3(.85,.48,3)
		return _preview_texture(view,Vector3(0,height,.14),angle,.94)
	if extra >= 2:
		return _preview_texture(view,Vector3(0,1.52 if extra == Resident.SANTA_HAT else 1.43,.12),Vector3(.7,.35,3),.95)
	if extra == 1:
		return _preview_texture(view,Vector3(0,.84,.12),Vector3(.7,.2,3),.95)
	if clothes > 0:
		return _preview_texture(view,Vector3(0,.56,.10),Vector3(.7,.25,3),1.14)
	return _preview_texture(view,Vector3(0,.83,0),Vector3(.7,.3,3),1.88)

func add_resident(resident: Resident, index: int) -> void:
	var button := _button(roster_row,"",func(): resident_picked.emit(index))
	button.custom_minimum_size.y = 54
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
	resident_coat_icons.append(_icon(row,10,26))
	resident_coat_icons[index].self_modulate = Color(resident.coat_color)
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

func _workplace_staff(parent: Control, action: Callable) -> WorkplaceStaff:
	var staff := WorkplaceStaff.new()
	parent.add_child(staff)
	staff.portraits = HFlowContainer.new()
	staff.add_child(staff.portraits)
	staff.toggle = _button(staff,"",func():
		staff.menu.visible = not staff.menu.visible
		action.call("Staff menu"))
	staff.menu = VBoxContainer.new()
	staff.add_child(staff.menu)
	staff.staff_choices = HFlowContainer.new()
	staff.menu.add_child(staff.staff_choices)
	var group := ButtonGroup.new()
	staff.staff_add = _button(staff.staff_choices,"Add worker",func():
		staff.worker_index = -1
		action.call("Staff selection"))
	staff.staff_add.toggle_mode = true
	staff.staff_add.button_group = group
	staff.menu.hide()
	return staff

func show_workplace_staff(panel: WorkplaceStaff, staff: Array, max_staff: int, action: Callable) -> void:
	panel.toggle.text = "Hide staffing" if panel.menu.visible else "Manage staff"
	panel.portraits.visible = not panel.menu.visible
	show_resident_references(panel.portraits,staff)
	panel.staff_add.visible = not staff.is_empty() and staff.size() < max_staff
	if panel.worker_index >= staff.size() or (panel.worker_index < 0 and staff.size() >= max_staff):
		panel.worker_index = staff.size()-1
	panel.staff_add.set_pressed_no_signal(panel.worker_index < 0)
	while panel.worker_choices.size() < staff.size():
		var index := panel.worker_choices.size()
		var button := _button(panel.staff_choices,"",func():
			panel.worker_index = index
			action.call("Staff selection"))
		button.toggle_mode = true
		button.button_group = panel.staff_add.button_group
		panel.staff_choices.move_child(button,index)
		panel.worker_choices.append(button)
	for index in panel.worker_choices.size():
		var button := panel.worker_choices[index]
		button.visible = index < staff.size()
		if button.visible:
			button.text = staff[index].resident_name
			button.accessibility_name = "Manage " + button.text
			button.set_pressed_no_signal(panel.worker_index == index)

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

func show_resident_reference(button: Button, resident: Resident, caption := "") -> void:
	button.visible = resident != null
	if resident == null:
		return
	var text := (resident.resident_name if caption.is_empty() else caption) + "  ›"
	if button.text != text:
		button.text = text
		if button.get_parent() is HFlowContainer:
			var font := button.get_theme_font("font")
			var width := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,button.get_theme_font_size("font_size")).x
			button.custom_minimum_size.x = clampf(width + 76,125,310)
	button.tooltip_text = "Inspect " + resident.resident_name
	button.accessibility_name = button.tooltip_text
	var appearance := [resident,resident.coat_color,resident.clothes,resident.extra,resident.uniform,resident.uniform_extra,resident.uniform_style,resident.expression,resident.has_blush]
	if button.get_meta("appearance",[]) == appearance:
		return
	button.set_meta("resident",resident)
	button.set_meta("appearance",appearance)
	button.icon = null
	for child in button.get_children():
		button.remove_child(child)
		child.queue_free()
	var photo := _preview_viewport(button)
	photo.size = Vector2i(92,86)
	var model := Resident.new()
	photo.add_child(model)
	model.assemble("",resident.coat_color,"",Vector2i(resident.clothes,resident.extra),resident.is_child)
	model.wear_uniform(resident.uniform,resident.uniform_extra,resident.uniform_role,resident.uniform_style)
	model.set_expression(resident.expression)
	if resident.has_blush:
		model.apply_blush()
	var height := 0.94 if resident.is_child else 1.22
	button.icon = _preview_texture(photo,Vector3(0,height,.12),Vector3(.65,.15,3),1.02)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-18,10,0)
	light.light_energy = .65
	photo.add_child(light)

func _workplace_picker(parent: Control) -> WorkplacePicker:
	var picker := _resident_picker(parent,"",
		func(step: int): workplace_page_picked.emit(step),func(slot: int): workplace_resident_picked.emit(slot))
	for row in picker.rows:
		row.button_group = null
		row.toggle_mode = false
	return picker

func _resident_picker(parent: Control, caption: String, page: Callable, pick: Callable) -> WorkplacePicker:
	var picker := WorkplacePicker.new()
	parent.add_child(picker)
	var heading := HBoxContainer.new()
	picker.add_child(heading)
	picker.caption = _label(heading,caption,15)
	picker.caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.previous = _button(heading,"‹",page.bind(-1))
	picker.previous.accessibility_name = "Previous capybaras"
	picker.next = _button(heading,"›",page.bind(1))
	picker.next.accessibility_name = "More capybaras"
	var group := ButtonGroup.new()
	for slot in PAGE_SIZE:
		var row := _button(picker,"",pick.bind(slot))
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_theme_font_size_override("font_size",15)
		row.custom_minimum_size.y = 53
		row.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.toggle_mode = true
		row.button_group = group
		picker.rows.append(row)
	return picker

func show_bed_choices(labels: Array[String], page: int) -> void:
	bed_options.visible = not labels.is_empty()
	bed_options.caption.text = "%d–%d of %d" % [page*PAGE_SIZE+1,mini((page+1)*PAGE_SIZE,labels.size()),labels.size()]
	bed_options.caption.visible = labels.size() > PAGE_SIZE
	bed_options.previous.visible = labels.size() > PAGE_SIZE
	bed_options.next.visible = bed_options.previous.visible
	bed_options.previous.disabled = page == 0
	bed_options.next.disabled = (page+1)*PAGE_SIZE >= labels.size()
	for slot in bed_options.rows.size():
		var row := bed_options.rows[slot]
		var index := page*PAGE_SIZE+slot
		row.visible = index < labels.size()
		if row.visible:
			row.text = labels[index]
			row.tooltip_text = row.text

func reveal_resident(index: int) -> void:
	await get_tree().process_frame
	if residents_window.visible:
		residents_scroll.ensure_control_visible(names[index])

func open_creator(taken_names: Array[String], bed: String, cell: Vector2i) -> void:
	creator_taken_names = taken_names
	creator_bed = bed
	creator_home.text = "Moving into the bed at %d, %d" % [cell.x,cell.y]
	confirm_creation.disabled = false
	creation_options = [0,0,0,0]
	creator_name.clear()
	creator_error.text = ""
	for index in creation_options.size():
		_show_creation_option(index)
	creator.show()
	_update_creator_preview()
	creator_name.grab_focus()

func _random_creator_name() -> void:
	var unavailable := creator_taken_names.duplicate()
	unavailable.append(creator_name.text.strip_edges().to_lower())
	var available := CREATOR_NAMES.filter(func(candidate: String): return candidate.to_lower() not in unavailable)
	var suggestion: String
	if available.is_empty():
		var base: String = CREATOR_NAMES.pick_random()
		var suffix := 2
		suggestion = "%s %d" % [base,suffix]
		while suggestion.to_lower() in unavailable:
			suffix += 1
			suggestion = "%s %d" % [base,suffix]
	else:
		suggestion = available.pick_random()
	creator_name.text = suggestion
	creator_name.caret_column = suggestion.length()
	if not confirm_creation.disabled:
		creator_error.text = ""

func _creation_choices(index: int) -> Array:
	var extras := Resident.extra_choices()
	extras.remove_at(Resident.SANTA_HAT)
	return [Resident.COATS.keys(),Resident.default_clothes(),extras.filter(func(label): return not label.is_empty()),["Adult","Child"]][index]

func _cycle_creation(index: int) -> void:
	creation_options[index] = (creation_options[index]+1)%_creation_choices(index).size()
	_show_creation_option(index)
	_update_creator_preview()

func _show_creation_option(index: int) -> void:
	creation_buttons[index].text = _creation_choices(index)[creation_options[index]] + "  ›"

func _update_creator_preview() -> void:
	if creator_model != null:
		creator_view.remove_child(creator_model)
		creator_model.queue_free()
	creator_model = Resident.new()
	creator_view.add_child(creator_model)
	var coat: String = Resident.COATS.values()[creation_options[0]]
	var extra := Resident.extra_choices().find(_creation_choices(2)[creation_options[2]])
	var clothes := Resident.CLOTHES.find(_creation_choices(1)[creation_options[1]])
	var outfit := Vector2i(clothes,extra)
	creator_model.assemble("Preview",coat,"",outfit,creation_options[3] == 1)
	var camera := creator_view.get_camera_3d()
	var tall_hat: bool = extra >= Resident.FIRST_HAT and Resident.extra_choices()[extra] != Resident.STETHOSCOPE and not creator_model.is_child
	var target := Vector3(0,.98 if tall_hat else .84,0)
	camera.size = 2.13 if tall_hat else 1.96
	camera.look_at_from_position(target+Vector3(.85,.32,3),target)
	creator_view.render_target_update_mode = SubViewport.UPDATE_ONCE

func _submit_creation() -> void:
	if creator.visible and not confirm_creation.disabled:
		resident_created.emit(creator_bed,creator_name.text,creator_model.coat_color,creator_model.clothes,creator_model.extra,creator_model.is_child)

func show_checklist(type: String, lines: Array[String]) -> void:
	checklist_title.text = type
	var formatted: Array[String] = []
	for line in lines:
		var color := "42805a" if line.begins_with("✓") else ("a75a43" if line.begins_with("!") else "796257")
		formatted.append("[color=#%s]%s[/color]" % [color,line.replace("[","[lb]")])
	var content := "\n".join(formatted)
	if checklist_text.text != content:
		checklist_text.text = content

func show_tools(category: String, options: Array, active: String) -> void:
	if palette_category != category or palette_groups.get("All",[]) != options:
		palette_category = category
		palette_filter = "All"
		palette_groups = {"All": options}
		var groups: Dictionary = workshop_editor.BUILD_GROUPS.get(category,{})
		for label: String in groups:
			var matches := options.filter(func(item): return item in groups[label])
			if not matches.is_empty() and matches.size() < options.size():
				palette_groups[label] = matches
		palette_filters.visible = palette_groups.size() > 1
		for label: String in palette_filter_buttons:
			palette_filter_buttons[label].visible = palette_groups.has(label)
		for label: String in palette_groups:
			palette_filters.move_child(palette_filter_buttons[label],-1)
	if active in options and active not in palette_groups.get(palette_filter,options):
		palette_filter = "All"
	var filtered: Array = palette_groups.get(palette_filter,options)
	if palette_options != filtered:
		palette_options = filtered
		palette_page = maxi(0,filtered.find(active))/PALETTE_SIZE
	for label: String in palette_filter_buttons:
		palette_filter_buttons[label].set_pressed_no_signal(label == palette_filter)
	_show_palette_page(palette_page)
	for label in choices:
		choices[label].set_pressed_no_signal(label == active)
	var outdoor_mode: bool = build_title.text == workshop_editor.Facilities.OUTDOORS
	for label in category_buttons:
		var button: Button = category_buttons[label]
		button.disabled = label not in enabled_categories
		button.text = BUILD_SYMBOLS[label]+"  "+(FARM_LABELS.get(label,label) if farm_build else label)
		button.visible = (not outdoor_mode and not farm_build and label != "Outdoors") or label in enabled_categories
		if label == "Christmas":
			button.visible = not farm_build and christmas_unlocked and workshop_editor.christmas_season
		button.set_pressed_no_signal(label == category)
	for action in ["Move","Demolish","Pan"]:
		edit_buttons[action].set_pressed_no_signal(action == category)
	var poster: bool = category == "Walls" and active in workshop_editor.SOLID_WALL_DECOR
	edit_buttons["Fill"].disabled = poster or active in workshop_editor.GATES or category not in ["Floor","Walls"]
	edit_buttons["Fill"].set_pressed_no_signal(workshop_editor.filling)
	edit_buttons["Rotate"].disabled = (not poster and category not in ["Furniture","Appliances","Outdoors","Christmas","Move"]) or (category == "Outdoors" and active == "Crosswalk")
	show_rug_size(category)

func _filter_palette(label: String) -> void:
	palette_filter = label
	var items: Array = palette_groups[label]
	var active: String = workshop_editor.tool
	if active in items:
		show_tools(palette_category,palette_groups["All"],active)
	else:
		build_action.emit(items[0])

func show_rug_size(category: String) -> void:
	rug_controls.visible = (category in ["Furniture","Appliances"] and workshop_editor.tool in workshop_editor.Facilities.RUGS) or (
		category == "Move" and workshop_editor.source_key.w == workshop_editor.RUG_LAYER)
	if rug_controls.visible:
		var size: Vector2i = workshop_editor.active_rug_size()
		rug_size_label.text = "Rug  %d × %d tiles" % [size.x,size.y]
		for delta in rug_resize_buttons:
			rug_resize_buttons[delta].disabled = workshop_editor.clamp_rug_size(size+delta) == size

func _show_palette_page(page: int) -> void:
	var last := maxi(0,(palette_options.size()-1)/PALETTE_SIZE)
	palette_page = clampi(page,0,last)
	var visible_options := palette_options.slice(palette_page*PALETTE_SIZE,(palette_page+1)*PALETTE_SIZE)
	for label in choices:
		var button: Button = choices[label]
		button.visible = label in visible_options
	for label in visible_options:
		var button: Button = choices[label]
		palette.move_child(button,-1)
		_palette_icon(label)
	for arrow in palette_arrows:
		arrow.visible = last > 0
	palette_arrows[0].disabled = palette_page == 0
	palette_arrows[1].disabled = palette_page == last

func _palette_icon(piece: String) -> Texture2D:
	var button: Button = choices[piece]
	if button.icon == null:
		button.icon = _piece_preview(workshop_editor,piece,button)
	return button.icon

func _choose_wardrobe_category(category: String) -> void:
	wardrobe_category = category
	wardrobe_resident.preview_casual(category != "Workwear")
	var active: int = _equipped_wardrobe_items(wardrobe_resident)[category]
	var cards: Array = wardrobe_cards[category]
	var page := cards.find_custom(func(button): return button.get_meta("choice_index") == active)
	_show_wardrobe_page(maxi(0,page)/PALETTE_SIZE)

func unlock_christmas() -> void:
	if christmas_unlocked:
		return
	christmas_unlocked = true
	_add_wardrobe_card("Clothes",Resident.CHRISTMAS_JUMPER,Resident.CLOTHES[Resident.CHRISTMAS_JUMPER])
	_add_wardrobe_card("Extras",Resident.SANTA_HAT,Resident.extra_choices()[Resident.SANTA_HAT])

func _add_wardrobe_card(category: String, index: int, label: String) -> void:
	var choice := _preview_card(wardrobe_items,label,func():
		match category:
			"Coat": coat_picked.emit(Resident.COATS.values()[index])
			"Expression": expression_picked.emit(index)
			"Workwear": workwear_picked.emit(index)
			_: outfit_picked.emit(category == "Extras",index)
	)
	choice.set_meta("choice_index",index)
	choice.custom_minimum_size.x = 150
	choice.add_theme_constant_override("icon_max_width",112)
	choice.hide()
	wardrobe_cards[category].append(choice)

func _equipped_wardrobe_items(resident: Resident) -> Dictionary:
	return {
		"Clothes": resident.clothes,
		"Extras": resident.extra,
		"Expression": resident.expression,
		"Coat": Resident.COATS.values().find(Color(resident.coat_color).to_html(false)),
		"Workwear": 0 if resident.uniform_style.is_empty() else resident.workwear_choices().find(resident.uniform_style),
	}

func _sync_workwear_cards(resident: Resident) -> void:
	wardrobe_categories["Workwear"].visible = not resident.uniform_role.is_empty()
	if wardrobe_workwear_role == resident.uniform_role:
		return
	wardrobe_workwear_role = resident.uniform_role
	for button: Button in wardrobe_cards["Workwear"]:
		wardrobe_items.remove_child(button)
		button.queue_free()
	wardrobe_cards["Workwear"].clear()
	var choices := resident.workwear_choices()
	for index in choices.size():
		_add_wardrobe_card("Workwear",index,choices[index])

func _show_wardrobe_page(page: int) -> void:
	var last := (wardrobe_cards[wardrobe_category].size()-1)/PALETTE_SIZE
	wardrobe_page = clampi(page,0,last)
	for category: String in wardrobe_cards:
		var chosen := category == wardrobe_category
		wardrobe_categories[category].set_pressed_no_signal(chosen)
		var cards := wardrobe_cards[category]
		for index in cards.size():
			var button: Button = cards[index]
			button.visible = chosen and index/PALETTE_SIZE == wardrobe_page
			if button.visible and button.icon == null:
				button.icon = _wardrobe_preview(category,button.get_meta("choice_index"),button)
	for arrow in wardrobe_arrows:
		arrow.visible = last > 0
	wardrobe_arrows[0].disabled = wardrobe_page == 0
	wardrobe_arrows[1].disabled = wardrobe_page == last

func show_resident(resident, mode: int) -> void:
	if activity_profile != resident or mode == 3 or stats_dismissed:
		show_activity_page(false)
	activity_profile = resident
	var opening_wardrobe: bool = not wardrobe.visible or wardrobe_resident != resident
	wardrobe.visible = resident != null and mode == 3
	card.visible = resident != null and mode != 3 and not stats_dismissed
	restore_stats.visible = resident != null and mode in [1,2] and stats_dismissed
	zoom_panel.visible = mode < 2
	build_entry.visible = mode == 0 and not build_panel.visible
	hint.visible = mode == 2
	for button in names:
		button.set_pressed_no_signal(resident != null and button.accessibility_name == resident.resident_name)
	if resident != null:
		focus_name.text = resident.resident_name + ("  ·  Child" if resident.is_child else "")
		outfit.text = resident.outfit_name
		follow.disabled = mode == 1
		play.disabled = mode == 2
		if wardrobe.visible:
			wardrobe_title.text = "Dress " + resident.resident_name
			wardrobe_resident = resident
			var role_changed: bool = wardrobe_workwear_role != resident.uniform_role
			_sync_workwear_cards(resident)
			if opening_wardrobe:
				wardrobe_error.text = ""
				_choose_wardrobe_category("Clothes")
			elif role_changed and wardrobe_category == "Workwear":
				_choose_wardrobe_category("Workwear" if not resident.uniform_role.is_empty() else "Clothes")
			var equipped := _equipped_wardrobe_items(resident)
			for category: String in wardrobe_cards:
				var cards := wardrobe_cards[category]
				for index in cards.size():
					cards[index].set_pressed_no_signal(cards[index].get_meta("choice_index") == equipped[category])
	if mode == 2:
		controls.text = "Left thumb to walk    ·    Right side to look" if OS.has_feature("mobile") else "WASD to walk    ·    Drag to look    ·    E to interact    ·    T to talk"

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

func show_residents(open: bool) -> void:
	if residents_window.visible == open:
		return
	residents_window.visible = open
	residents_button.set_pressed_no_signal(open)
	if open:
		card.reparent(resident_detail,false)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		card.reparent(surface,false)
		card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		card.offset_left = -390
		card.offset_right = -25
		card.offset_bottom = -20
		card.offset_top = card.offset_bottom - card.get_combined_minimum_size().y
		card.grow_vertical = Control.GROW_DIRECTION_BEGIN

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

func show_interaction(label: String) -> void:
	action.visible = not label.is_empty()
	if action.visible:
		action.text = label

func show_stick(active: bool, at: Vector2, offset: Vector2) -> void:
	pad.visible = active
	pad_at = at
	pad_offset = offset
	pad.queue_redraw()

func over_panel(at: Vector2) -> bool:
	for panel in panels:
		if panel.is_visible_in_tree() and panel.get_global_rect().has_point(at):
			return true
	return _workplace_marker_at(at) != null

func button_at(at: Vector2, scope: Control = null) -> Button:
	if scope == null and creator.visible:
		scope = creator
	var popup := light_panel if light_panel.visible else (bed_panel if bed_panel.visible else chat_panel)
	var in_popup := popup.visible and popup.get_global_rect().has_point(at)
	for button in buttons:
		if button.is_visible_in_tree() and not button.disabled and button.get_global_rect().has_point(at):
			if scope != null and not scope.is_ancestor_of(button):
				continue
			if in_popup and not popup.is_ancestor_of(button):
				continue
			if button.get_parent() == roster_row and not residents_scroll.get_global_rect().has_point(at):
				continue
			if type_scroll.is_ancestor_of(button) and not type_scroll.get_global_rect().has_point(at):
				continue
			if button.get_parent() == friendship_portraits and not friendship_scroll.get_global_rect().has_point(at):
				continue
			if profile_scroll.is_ancestor_of(button) and not profile_scroll.get_global_rect().has_point(at):
				continue
			return button
	for panel in panels:
		if panel.is_visible_in_tree() and panel.get_global_rect().has_point(at):
			return null
	return _workplace_marker_at(at) if scope == null else null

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

func add_social_caption(speech: bool, change := 0) -> PanelContainer:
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
		label.text = "Friendship ++" if change > 0 else "Friendship −"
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
	button.custom_minimum_size = Vector2(45, 44)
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
