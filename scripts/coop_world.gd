extends RefCounted

const Document = preload("res://scripts/coop_document.gd")
const Save = preload("res://scripts/town_save.gd")
const Validation = preload("res://scripts/coop_world_format.gd")
const Resident = preload("res://scripts/resident.gd")

# Saved fields whose names differ from their in-memory properties.
const HOME_PROPERTIES := {
	"home":{"food":"stock","laundry_baskets":"laundry_baskets"},
	"town":{"amenity_uses":"amenity_uses","mayor":"mayor_id","last_present_shake_day":"last_present_shake_day"},
	"venues":{"shop_open_day":"shop_open_day","visitors":"venue_visitors","pending_build_use":"pending_build_venue","cinema_rubbish":"cinema_rubbish"},
	"stands":{"workers":"stand_workers"},"grocery":{"stock":"grocery_stock","purchases":"purchases"},
	"garden":{"orange_harvests":"orange_harvests","planter_due":"planter_due","watch_days":"garden_watch_days","sunset_day":"sunset_watch_day"},
	"farms":{"ready_at":"crop_ready_at"},"social":{"friendships":"friendships"},
	"facilities":{"jobs":"facility_jobs","waiters":"restaurant_waiters","gym_programs":"gym_programs","gym_last_workouts":"gym_last_workouts","crime":"crime","crime_day":"crime_day","crime_status":"crime_status"},
	"walking":{"trails":"trail_counts","trail_idle":"trail_idle"}
}

static func layout(editor) -> Dictionary:
	return {"world":{"pieces":editor.base_layout(editor.pieces),"building_shapes":true,"slime_furnishings":true,"gym_instructor_mats":true,"christmas":editor.christmas_placements,
		"structures":editor.structures,"venue_boundaries":editor.venue_boundaries},"lighting":{"unpowered_fixtures":editor.unpowered_fixtures.keys()}}

static func capture(town) -> Dictionary:
	return {"plots":layout(town.editor),"wardrobe":Document.sections(town.wardrobe),"home":Document.sections(town.home.snapshot_config())}.duplicate(true)

# Position, needs and the running clock travel with the authoritative movement updates.
static func editable(full: Dictionary) -> Dictionary:
	var result := full.duplicate(true)
	result.home.stands.erase("time")
	result.home.walking.clear()
	for routine in result.home.home.routines.values():
		for name_ in ["position","needs","chat_remaining","boba_remaining"]:
			routine.erase(name_)
	return result

static func write_initial(folder: String, name_: String, data: Dictionary) -> bool:
	if not valid_document(data) or not Save.name_city(folder,name_.strip_edges().left(Save.NAME_LIMIT)):
		return false
	for key in ["plots","home","wardrobe"]:
		var cfg := Document.as_config(data[key])
		if cfg == null or cfg.save(folder.path_join(key+".cfg")) != OK:
			return false
	return Save.checkpoint(folder,0) != 0

static func valid_document(data: Dictionary) -> bool:
	return Validation.valid(data)

static func apply_layout(editor, data: Dictionary) -> bool:
	var config := Document.as_config(data)
	if config == null or not Validation.layout(data):
		return false
	var old := layout(editor).duplicate(true)
	_load_layout(editor,config)
	if not editor.save_ok or not editor.save_current_layout(editor.pieces,editor.unpowered_fixtures):
		_load_layout(editor,Document.as_config(old))
		return false
	editor.layout_changed.emit()
	return true

static func _load_layout(editor, cfg: ConfigFile) -> void:
	editor.pieces = {}
	editor.christmas_placements = {}
	editor.structures = {}
	editor.venue_boundaries = {}
	editor.unpowered_fixtures = {}
	editor.save_ok = true
	editor.read_layout(cfg,OK)

static func apply(town, before: Dictionary, after: Dictionary) -> bool:
	if not valid_document(after):
		return false
	if before.plots != after.plots and not apply_layout(town.editor,after.plots):
		return false
	if before.wardrobe != after.wardrobe and not _apply_wardrobe(town,before.wardrobe,after.wardrobe):
		return false
	if before.home != after.home:
		return _apply_home(town,before.home,after.home)
	return true

static func _apply_wardrobe(town, before: Dictionary, after: Dictionary) -> bool:
	var previous: ConfigFile = town.wardrobe
	town.wardrobe = Document.as_config(after)
	if not town._write_wardrobe():
		town.wardrobe = previous
		return false
	for id in after:
		if before.get(id) == after[id]:
			continue
		var member: Resident = town.home.residents_by_id.get(id)
		var look: Dictionary = after[id]
		var coat = look.get("coat","ecc38e")
		if not coat is String or not Color.html_is_valid(coat):
			continue
		if member == null and id.begins_with(town.CUSTOM_PREFIX) and look.get("name") is String:
			member = town._spawn_resident(id,look.name.left(24),coat,Vector2i.ZERO,look.get("child",false) == true,town._custom_spawn())
			town.home.register_resident(member)
			town.hud.add_resident(member,town.residents.size()-1)
		elif member != null:
			if look.has("name"):
				member.resident_name = look.name
			if look.has("coat"):
				member.set_coat_color(coat)
			var clothes: int = town._wardrobe_choice(town.wardrobe,id,"clothes",member.clothes,Resident.CLOTHES.size())
			member.wear(false,clothes)
			member.wear_cape(town._wardrobe_choice(town.wardrobe,id,"cape",Resident.legacy_cape(clothes),Resident.CAPE_CHOICES.size()))
			member.wear(true,town._wardrobe_choice(town.wardrobe,id,"extra",member.extra,Resident.extra_choices().size()))
			member.set_expression(town._wardrobe_choice(town.wardrobe,id,"expression",member.expression,Resident.EXPRESSIONS.size()))
			if look.get("body_shape") is Vector2:
				member.set_body_shape(look.body_shape)
			if look.get("fur_accents") is PackedColorArray and look.get("fur_pattern") is int:
				member.set_fur_pattern(look.fur_pattern,look.fur_accents)
			if look.get("croc_charms") is Vector3i and look.get("shoes") is int:
				member.wear_shoes(look.shoes,look.croc_charms)
			member.set_scenario_outfits(look.get("scenario_outfits",{}))
			if look.get("workwear") is Dictionary:
				member.workwear_preferences = look.workwear
			if look.get("makeup") is PackedByteArray and not look.makeup.is_empty():
				var image := Image.new()
				if image.load_png_from_buffer(look.makeup) == OK and image.get_size() == Vector2i.ONE*Resident.MAKEUP_SIZE:
					image.convert(Image.FORMAT_RGBA8)
					member.set_makeup(image)
	if before.get("tutorial",{}) != after.get("tutorial",{}):
		town.intro_active = after.get("tutorial",{}).get("bean_home_pending",false)
	if before.get("christmas_2026",{}) != after.get("christmas_2026",{}):
		town.editor.christmas_unlocked = after.get("christmas_2026",{}).get("claimed",false)
	if before.get("appearance",{}) != after.get("appearance",{}):
		town.hud.set_recent_fur(after.get("appearance",{}).get("recent_fur",[]))
		town.salon.set_recent_colours(after.get("appearance",{}).get("recent_makeup_colours",[]))
	town.home.update_uniforms()
	town._update_resident_summaries()
	return true

static func _apply_home(town, before: Dictionary, after: Dictionary) -> bool:
	var home = town.home
	for section in HOME_PROPERTIES:
		var values: Dictionary = after.get(section,{})
		for key in HOME_PROPERTIES[section]:
			var val = values.get(key)
			if val == before.get(section,{}).get(key):
				continue
			var property: String = HOME_PROPERTIES[section][key]
			var current = home.get(property)
			if current is Dictionary and val is Dictionary:
				current.assign(val.duplicate(true))
			elif typeof(val) == typeof(current):
				home.set(property,val)
			elif val == null and current is String:
				home.set(property,"")
	var duties: Dictionary = after.home
	if before.home.get("beds") != duties.get("beds") and duties.get("beds") is Dictionary:
		home.households.clear()
		for id in home.residents_by_id:
			var resident = home.residents_by_id[id]
			var bed = duties.beds.get(id,"")
			if not bed.is_empty():
				home.households[resident] = home.routines[resident]
		for id in _changed_keys(before.home.beds,duties.beds):
			var resident = home.residents_by_id.get(id)
			if resident != null:
				home.routines[resident].reassign_bed(duties.beds.get(id,""))
		home.update_bed_assignment_hints()
	if before.home.get("workers") != duties.get("workers") and duties.get("workers") is Array:
		home.workers.clear()
		for id in duties.workers:
			if home.residents_by_id.has(id):
				home.workers.append(home.residents_by_id[id])
	var changed := Document.differences(before,after)
	var touched := {}
	for edit in changed:
		var path: Array = edit[0]
		if path.size() >= 2:
			touched[str(path[0])+"/"+str(path[1])] = true
	for entry in [["town/mayor_interviews",home.mayor_interviews],["farms/beds_needing_compost",home.beds_needing_compost]]:
		if touched.has(entry[0]):
			var keys: PackedStringArray = str(entry[0]).split("/")
			entry[1].clear()
			for key in after.get(keys[0],{}).get(keys[1],[]):
				entry[1][key] = true
	if touched.has("home/laundry_piles"):
		home.laundry_piles.clear()
		for tile in duties.get("laundry_piles",[]):
			if tile is Vector2i:
				home.laundry_piles[tile] = 1+int(home.laundry_piles.get(tile,0))
		home.draw_laundry_piles()
	if touched.has("grocery/doorstep_parcels"):
		home.grocery_drone.paid.assign(after.grocery.doorstep_parcels)
	if touched.has("home/laundry_baskets"):
		home.draw_laundry_baskets()
	if touched.has("facilities/job_order"):
		var ordered := {}
		for id in after.facilities.job_order:
			if home.facility_jobs.has(id):
				ordered[id] = home.facility_jobs[id]
		ordered.merge(home.facility_jobs)
		home.facility_jobs = ordered
	if touched.has("venues/visitors"):
		home.visitor_day = floori(home.game_time/home.DAY) if after.venues.has("visitors") else -1
		if home.visitor_day < 0:
			home.venue_visitors.clear()
	if touched.has("venues/cafe_spills"):
		for key in home.cafe_spills.keys():
			if not key in after.venues.cafe_spills:
				var table: Node3D = town.editor.nodes.get(key)
				var spill := table.get_node_or_null("CoffeeSpill") if table != null else null
				if spill != null:
					spill.free()
				home.cafe_spills.erase(key)
		for key in after.venues.cafe_spills:
			if town.editor.pieces.get(key,[""])[0] in town.Facilities.CAFE_TABLES:
				home.spill_cafe_coffee(key)
	if touched.has("venues/cinema_rubbish"):
		for cell in _changed_keys(before.venues.cinema_rubbish,after.venues.cinema_rubbish):
			var model: Node3D = home.cinema_rubbish_model(cell)
			if model != null:
				model.free()
			if home.cinema_rubbish.has(cell):
				home.draw_cinema_rubbish(cell)
	if touched.has("venues/leisure"):
		var leisure = home.leisure
		for member in leisure.held_plush.keys():
			var id: String = member.resident_id
			if before.venues.leisure.people.get(id) != after.venues.leisure.people.get(id):
				leisure.held_plush[member].free()
				leisure.held_plush.erase(member)
		for property in ["people","crops","scores","roll_scores","pottery_orders"]:
			leisure.get(property).assign(after.venues.leisure[property].duplicate(true))
		leisure.home_plushes.assign(after.venues.leisure.home_plushes.duplicate(true))
		for id in _changed_keys(before.venues.leisure.people,after.venues.leisure.people):
			var kind: int = leisure.people.get(id,{}).get("plush",-1)
			if kind >= 0 and home.residents_by_id.has(id):
				leisure.show_plush(home.residents_by_id[id],kind)
		leisure.sync_art()
	if touched.has("venues/bakery"):
		var bakery = home.bakery
		bakery.stock.assign(after.venues.bakery.stock)
		bakery.orders.assign(after.venues.bakery.orders.duplicate(true))
		for id in _changed_keys(before.venues.bakery.stock,after.venues.bakery.stock):
			bakery.draw_stock(id)
		for id in _changed_keys(before.venues.bakery.orders,after.venues.bakery.orders):
			if bakery.orders.has(id):
				bakery.draw_stored(id)
			elif bakery.stored_art.has(id):
				if is_instance_valid(bakery.stored_art[id]):
					bakery.stored_art[id].free()
				bakery.stored_art.erase(id)
	if before.get("recycling") != after.get("recycling"):
		for key in ["rubbish","fertiliser","batches","processing","collection_at","full_since","last_round"]:
			home.recycling.get(key).clear()
		home.recycling.load_state(Document.as_config(after))
	if touched.has("home/routines"):
		for id in duties.routines:
			var previous: Dictionary = before.home.routines.get(id,{})
			var next: Dictionary = duties.routines[id]
			if previous != next and home.residents_by_id.has(id):
				var member = home.residents_by_id[id]
				_apply_routine(home.routines[member],previous,next,home)
	if touched.has("facilities/jobs") or touched.has("facilities/job_order") or touched.has("facilities/waiters") or touched.has("stands/workers") or touched.has("home/workers"):
		home.update_uniforms()
	if touched.has("venues/shop_open_day"):
		home.update_shop_locks()
	if touched.has("farms/ready_at") or touched.has("farms/beds_needing_compost"):
		home.update_crop_art()
	if touched.has("home/beds") or touched.has("home/routines"):
		home.draw_skincare_products()
	if touched.has("home/beds"):
		home.leisure.sync_art()
	return home.save_state()

static func _changed_keys(previous: Dictionary, next: Dictionary) -> Array:
	var changed := []
	for key in previous:
		if previous[key] != next.get(key) or not next.has(key):
			changed.append(key)
	for key in next:
		if not previous.has(key):
			changed.append(key)
	return changed

# Only touched save fields are replaced; the local simulation keeps the active
# gesture, timers, claims and navigation path when another player edits a tail.
static func _apply_routine(r, previous: Dictionary, next: Dictionary, home) -> void:
	var fields := _changed_keys(previous,next)
	var replan := false
	if "queue" in fields:
		var ongoing: String = "" if r.queue.is_empty() else r.queue[0]
		var keep_direct: bool = not ongoing.is_empty() and ongoing not in previous.get("queue",[]) and ongoing not in next.queue
		var actions: Array = [ongoing] if keep_direct else []
		actions.append_array(next.queue)
		replan = ongoing != ("" if actions.is_empty() else actions[0])
		if replan:
			r.stop_using()
			r.waypoints.clear()
			r.timer = 0.0
		r.queue.assign(actions)
	for key in fields:
		var value: Variant = next.get(key)
		match key:
			"activity_history","recent_leisure":
				r.get(key).assign(value.duplicate(true))
				if key == "activity_history":
					r.activity_revision += 1
			"class_day": r.last_class_day = value
			"takeaway_bench": r.takeaway_bench_id = value
			"needs": r.needs.merge(value,true)
			"position": r.resident.position = value
			"skincare_glow_day":
				r.skincare_glow_day = value
				r.resident.set_skin_glow(value == floori(home.game_time/home.DAY))
			"skincare_products":
				r.skincare_in_hand = value.x
				r.skincare_stored = value.y
			"blush":
				if value:
					r.resident.apply_blush()
				elif r.resident.has_blush:
					r.resident.has_blush = false
					var old: Node = r.resident.head_space.get_node_or_null("Blush")
					if old != null: old.free()
			"clinic_sticker": r.resident.set_clinic_sticker(value)
			"chat_partner": r.chat_partner = home.residents_by_id.get(value)
			"refill_stops": r.shopping_stops.assign(value)
			"refill_trip":
				if value.is_empty():
					r.clear_shopping()
				else:
					r.checkout_plot = value[0]
					r.shopping_step = value[1]
					r.refill_product = value[2]
					if r.shopping_step > 0 and not r.has_trolley(): r.show_trolley()
			"groceries":
				r.groceries = value
				if value and not is_instance_valid(r.grocery_bag):
					r.show_grocery_bag()
				elif not value and is_instance_valid(r.grocery_bag):
					r.grocery_bag.free()
					r.grocery_bag = null
			"clothes_bag":
				if value: r.receive_clothes_bag()
				elif is_instance_valid(r.clothes_bag):
					r.clothes_bag.free()
					r.clothes_bag = null
			"laundry_contribution_day","farm_deliveries","bedtime_day","morning_day","morning_action","evening_outing_day","laundry_step","laundry_collected","boba_remaining","chat_tone","chat_line_index","nearby_chat","chat_remaining","chat_destination":
				r.set(key,value)
	if replan:
		r.plan()
