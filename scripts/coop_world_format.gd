extends RefCounted
## Shared saves travel between installations; only accept the game's data types.

const Format = preload("res://scripts/movie_format.gd")
const Editor = preload("res://scripts/plot_editor.gd")
const Resident = preload("res://scripts/resident.gd")
const Life = preload("res://scripts/home_life.gd")
const Document = preload("res://scripts/coop_document.gd")

# A single element describes a list, two describe the key and value of a map.
const COUNTS := [TYPE_STRING,TYPE_INT]
const NAMES := [TYPE_STRING]
const STRINGS := [TYPE_STRING,TYPE_STRING]
const HISTORY := {"at":TYPE_FLOAT,"activity":TYPE_STRING,"detail":TYPE_STRING,"gains":[TYPE_STRING,TYPE_FLOAT]}
const ROUTINE := {"needs":[TYPE_STRING,TYPE_FLOAT],"activity_history":[HISTORY],"recent_leisure":NAMES,
	"class_day":TYPE_INT,"laundry_contribution_day":TYPE_INT,"farm_deliveries":TYPE_VECTOR2I,
	"bedtime_day":TYPE_INT,"morning_day":TYPE_INT,"morning_action":TYPE_STRING,"evening_outing_day":TYPE_INT,
	"laundry_step":TYPE_INT,"laundry_collected":TYPE_BOOL,"boba_remaining":TYPE_FLOAT,"takeaway_bench":TYPE_STRING,
	"blush":TYPE_BOOL,"skincare_glow_day":TYPE_INT,"skincare_products":TYPE_VECTOR2I,"clinic_sticker":TYPE_INT,
	"queue":NAMES,"position":TYPE_VECTOR3,"groceries":TYPE_BOOL,"clothes_bag":TYPE_BOOL,"outfit_shopping":TYPE_STRING,"refill_trip":"trip",
	"refill_stops":[TYPE_VECTOR4I],"chat_partner":TYPE_STRING,"chat_tone":TYPE_STRING,"chat_line_index":TYPE_INT,
	"nearby_chat":TYPE_BOOL,"chat_remaining":TYPE_FLOAT,"chat_destination":"point"}
const INVENTORY := {"pots":TYPE_INT,"tokens":TYPE_INT,"prizes":TYPE_INT,"produce":TYPE_INT,"oranges":TYPE_INT,
	"pastries":TYPE_INT,"present":TYPE_BOOL,"plush":"plush","slimes":[TYPE_STRING,"slime_record"],"packed_plushes":["plush"],"plush_day":TYPE_INT,"book":TYPE_BOOL}
const LEISURE := {"people":[TYPE_STRING,INVENTORY],"crops":COUNTS,"scores":[TYPE_STRING,COUNTS],
	"roll_scores":[TYPE_STRING,COUNTS],"home_plushes":["toy"],"pottery_orders":[TYPE_STRING,[{"shape":TYPE_STRING,"studio":TYPE_STRING,"key":TYPE_VECTOR4I}]]}
const HOME := {
	"home":{"beds":STRINGS,"food":COUNTS,"workers":NAMES,"laundry_baskets":COUNTS,"laundry_piles":[TYPE_VECTOR2I],"routines":[TYPE_STRING,ROUTINE]},
	"venues":{"cinema_rubbish":[TYPE_VECTOR2I,NAMES],"cafe_spills":[TYPE_VECTOR4I],"shop_open_day":COUNTS,"pending_build_use":TYPE_STRING,
		"visitors":[TYPE_STRING,NAMES],"leisure":LEISURE,"bakery":{"stock":COUNTS,"orders":[TYPE_STRING,{"key":TYPE_VECTOR4I}]}},
	"town":{"mayor":TYPE_STRING,"mayor_interviews":NAMES,"last_present_shake_day":TYPE_INT,"amenity_uses":COUNTS,
		"scooter_parking":[TYPE_VECTOR3]},
	"stands":{"time":TYPE_FLOAT,"workers":[TYPE_STRING,NAMES]},
	"grocery":{"stock":["register",COUNTS],"purchases":[TYPE_STRING,COUNTS],"doorstep_parcels":NAMES},
	"garden":{"orange_harvests":COUNTS,"planter_due":[TYPE_VECTOR4I,TYPE_FLOAT],"watch_days":TYPE_VECTOR2I,"sunset_day":TYPE_INT},
	"farms":{"ready_at":[TYPE_STRING,TYPE_FLOAT],"beds_needing_compost":NAMES},
	"recycling":{"rubbish":COUNTS,"fertiliser":COUNTS,"batches":COUNTS,"processing":[TYPE_STRING,TYPE_FLOAT],
		"collection_at":[TYPE_STRING,TYPE_FLOAT],"full_since":[TYPE_STRING,TYPE_FLOAT],"last_round":[TYPE_STRING,"round"]},
	"facilities":{"jobs":STRINGS,"job_order":NAMES,"waiters":STRINGS,"gym_programs":[TYPE_STRING,NAMES],"gym_last_workouts":STRINGS,
		"crime":{"id":TYPE_STRING,"cell":TYPE_VECTOR2I,"kind":TYPE_STRING,"finder":TYPE_STRING,"officer":TYPE_STRING,"owner":TYPE_STRING,"witnesses":NAMES},
		"crime_day":TYPE_INT,"crime_status":TYPE_STRING},
	"social":{"friendships":COUNTS},"walking":{"trails":[TYPE_VECTOR4I,TYPE_INT],"trail_idle":[TYPE_VECTOR4I,TYPE_FLOAT]}}
const WARDROBE := {"name":TYPE_STRING,"coat":TYPE_STRING,"child":TYPE_BOOL,"clothes":TYPE_INT,"cape":TYPE_INT,"extra":TYPE_INT,"shoes":TYPE_INT,
	"croc_charms":TYPE_VECTOR3I,"body_shape":TYPE_VECTOR2,"fur_pattern":TYPE_INT,"fur_accents":TYPE_PACKED_COLOR_ARRAY,
	"expression":TYPE_INT,"workwear":STRINGS,"scenario_outfits":COUNTS,"makeup":TYPE_PACKED_BYTE_ARRAY}

static func matches(value: Variant, spec: Variant) -> bool:
	if spec is int:
		match spec:
			TYPE_FLOAT: return (value is float or value is int) and is_finite(float(value)) and absf(value) < 1e12
			TYPE_INT: return value is int and absi(value) < 1000000000
			TYPE_STRING: return value is String and value.length() <= 4096
			TYPE_VECTOR3: return Format._position(value)
			TYPE_VECTOR2: return value is Vector2 and value.is_finite()
			_: return typeof(value) == spec
	if spec is String:
		match spec:
			"register": return value is int and value >= 0
			"trip": return value is Array and (value.is_empty() or (value.size() == 3 and value[0] is int and value[1] in [0,1,2,3] and value[2] in Life.PRODUCTS))
			"point": return value == null or Format._position(value)
			"slime_record": return Life.Leisure.Slimes.valid_record(value)
			"plush": return value is int and value >= 0 and value < Life.Leisure.Plush.NAMES.size()
			"toy": return value is Array and value.size() == 2 and value[0] is String and matches(value[1],"plush")
			"round": return value is Array and value.size() == 2 and value[0] is int and value[1] is String
			"colours": return value is PackedStringArray or (value is Array and matches(value,NAMES))
		return false
	if spec is Array:
		if spec.size() == 1:
			if not value is Array or value.size() > 30000:
				return false
			for entry in value:
				if not matches(entry,spec[0]): return false
		else:
			if not value is Dictionary or value.size() > 30000:
				return false
			for key in value:
				if not matches(key,spec[0]) or not matches(value[key],spec[1]): return false
		return true
	if not value is Dictionary or value.size() > spec.size():
		return false
	for key in value:
		if not spec.has(key) or not matches(value[key],spec[key]):
			return false
	return true

static func layout(data: Dictionary) -> bool:
	var w: Variant = data.get("world")
	if not w is Dictionary or not w.get("structures") is Dictionary or w.structures.size() > 1024 or not w.get("venue_boundaries") is Dictionary:
		return false
	var sets := {}
	for id in w.structures:
		var site: Variant = w.structures[id]
		if not matches(site,{"type":TYPE_STRING,"cell":TYPE_VECTOR2I,"footprint":[TYPE_VECTOR2I,TYPE_BOOL]}):
			return false
		sets[id] = site.merged({"footprint":{}})
	var lights: Variant = data.get("lighting")
	if not lights is Dictionary or not matches(lights.get("unpowered_fixtures"),[TYPE_VECTOR4I]):
		return false
	var set_ := {"pieces":w.get("pieces"),"structures":sets,"off":{},"time":8.0,"light":1.0,"rain":false,"forest":false,"focus":Vector3.ZERO}
	if not Format._valid_set(set_) or not w.get("christmas") is Dictionary or w.christmas.size() > 30000:
		return false
	for key in w.christmas:
		if not Format._board_key(key) or not Format._piece(w.christmas[key]) or w.christmas[key][0] not in Editor.Christmas.DECOR:
			return false
	for id in w.venue_boundaries:
		var bounds: Variant = w.venue_boundaries[id]
		if not w.structures.has(id) or not bounds is Dictionary or not matches(bounds.get("tiles"),[TYPE_VECTOR2I,TYPE_BOOL]) or not bounds.get("edges") is Dictionary or bounds.edges.size() > 30000:
			return false
		for edge in bounds.edges:
			if not Format._board_key(edge) or not Format._piece(bounds.edges[edge]):
				return false
	return true

static func wardrobe(looks: Dictionary) -> bool:
	if looks.size() > 260:
		return false
	for id in looks:
		var a: Variant = looks[id]
		if not a is Dictionary or not id is String: return false
		match id:
			"appearance":
				if not matches(a,{"recent_fur":"colours","recent_makeup_colours":"colours"}): return false
			"christmas_2026":
				if not matches(a,{"claimed":TYPE_BOOL,"shop":TYPE_STRING,"mall":TYPE_STRING}): return false
			"tutorial":
				if not matches(a,{"bean_home_pending":TYPE_BOOL,"building_pending":TYPE_BOOL}): return false
			_:
				if not matches(a,WARDROBE): return false
				if id not in ["Pip","Clover","Bean"] and (not id.begins_with("custom-") or not a.has("name") or not a.has("coat")): return false
				if not Color.html_is_valid(a.get("coat","ecc38e")) or (a.has("fur_accents") and a.fur_accents.size() != 2): return false
				var bytes: PackedByteArray = a.get("makeup",PackedByteArray())
				var size := Resident.MAKEUP_SIZE
				if not bytes.is_empty() and (bytes.size() > size*size*5 or bytes.slice(16,24) != PackedByteArray([0,0,size>>8,size&255,0,0,size>>8,size&255])): return false
	return true

static func valid(data: Dictionary) -> bool:
	if data.size() != 3 or not data.get("plots") is Dictionary or not data.get("home") is Dictionary or not data.get("wardrobe") is Dictionary:
		return false
	var home: Dictionary = data.home
	var optional := {"town":["mayor","mayor_interviews","scooter_parking"],"stands":["time"],"walking":["trails","trail_idle"],"venues":["visitors","pending_build_use"]}
	for section in HOME:
		if not home.get(section) is Dictionary:
			return false
		for field in HOME[section]:
			if not home[section].has(field) and field not in optional.get(section,[]):
				return false
	if not layout(data.plots) or not wardrobe(data.wardrobe) or not matches(home,HOME):
		return false
	for key in data:
		if Document.as_config(data[key]) == null:
			return false
	if not home.venues.leisure.has_all(LEISURE.keys()) or not home.venues.bakery.has_all(["stock","orders"]):
		return false
	for id in home.home.routines:
		var state: Dictionary = home.home.routines[id]
		for field in ROUTINE:
			if not state.has(field) and field not in ["position","needs","chat_remaining","boba_remaining"]:
				return false
		if state.queue.size() > 512 or state.clinic_sticker < 0 or state.clinic_sticker > Resident.Clinic.STICKERS.size(): return false
		var tone: String = state.chat_tone
		if not tone.is_empty() and (not Life.CHAT_LINES.has(tone) or state.chat_line_index < 0 or state.chat_line_index >= Life.CHAT_LINES[tone].size()): return false
		for entry in state.activity_history:
			if not entry.has_all(HISTORY.keys()): return false
	var slime_ids := {}
	for id in home.venues.leisure.people:
		var inventory: Dictionary = home.venues.leisure.people[id]
		for batch_id in inventory.get("slimes",{}):
			if inventory.slimes[batch_id].recipe.id != batch_id or slime_ids.has(batch_id): return false
			slime_ids[batch_id] = true
		if inventory.has("plush") and not inventory.has("plush_day"): return false
	for id in home.venues.leisure.pottery_orders:
		for order in home.venues.leisure.pottery_orders[id]:
			if not order.has_all(["shape","studio","key"]) or order.shape not in ["cup","plate"]: return false
	for cell in home.venues.cinema_rubbish:
		if not Editor.on_board(cell) or home.venues.cinema_rubbish[cell].size() > Life.CINEMA_RUBBISH_LIMIT: return false
	for id in home.venues.bakery.stock:
		if not Format._integer(home.venues.bakery.stock[id],0,Life.Bakery.BATCH+Life.Bakery.LOW_STOCK): return false
	for value in home.home.laundry_baskets.values():
		if not Format._integer(value,0,Editor.Facilities.LAUNDRY_CAPACITY): return false
	var crime: Dictionary = home.facilities.get("crime",{})
	if not crime.is_empty() and (not crime.has_all(["id","kind","cell"]) or not Life.CASE_RESULTS.has(crime.kind)): return false
	return true
