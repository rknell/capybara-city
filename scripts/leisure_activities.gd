extends RefCounted

const Facilities = preload("res://scripts/facilities.gd")
const Art = preload("res://scripts/toy_art.gd")
const COUNTS := ["pastries","produce","pots","tokens","prizes"]
const GARDEN_ACTIONS := ["Planting seeds","Watering seedlings","Harvesting vegetables"]

var home: Node
var people := {}
var crops := {}
var scores := {}

func _init(world: Node) -> void:
	home = world

func inventory(member: CharacterBody3D) -> Dictionary:
	return people.get_or_add(member.resident_id,{})

func count(member: CharacterBody3D, item: String) -> int:
	return inventory(member).get(item,0)

func add(member: CharacterBody3D, item: String, amount: int) -> void:
	inventory(member)[item] = maxi(0,count(member,item)+amount)
	home.save_in = 0.0

func details(member: CharacterBody3D) -> String:
	var items: Array[String] = []
	var labels := ["pastries","garden portions","pots","arcade tokens","arcade prizes"]
	for i in COUNTS.size():
		var quantity := count(member,COUNTS[i])
		if quantity > 0:
			items.append("%d %s" % [quantity,labels[i]])
	if inventory(member).get("book",false):
		items.append("Library book")
	return " · ".join(items)

func restore(saved) -> void:
	if not saved is Dictionary:
		return
	var saved_people = saved.get("people",{})
	if saved_people is Dictionary:
		for id in saved_people:
			var entry = saved_people[id]
			if not home.residents_by_id.has(id) or not entry is Dictionary:
				continue
			for item in COUNTS:
				if entry.get(item) is int and entry[item] > 0:
					inventory(home.residents_by_id[id])[item] = entry[item]
			if entry.get("book") == true:
				inventory(home.residents_by_id[id])["book"] = true
	var saved_crops = saved.get("crops",{})
	if saved_crops is Dictionary:
		for id in saved_crops:
			if id is String and saved_crops[id] in [1,2]:
				crops[id] = saved_crops[id]
	var saved_scores = saved.get("scores",{})
	if saved_scores is Dictionary:
		for venue in saved_scores:
			if venue is String and saved_scores[venue] is Dictionary:
				scores[venue] = {}
				for team in saved_scores[venue]:
					var points = saved_scores[venue][team]
					if team is String and points is int and points > 0:
						scores[venue][team] = points
	sync_art()

func snapshot() -> Dictionary:
	return {"people":people,"crops":crops,"scores":scores}

func action(type: String, slot: Dictionary, resident: CharacterBody3D) -> String:
	match slot.get("activity",""):
		"Bookshelf":
			return "Returning a book" if inventory(resident).get("book",false) else "Borrowing a book"
		"Reading chair":
			return "Reading"
		"Story rug":
			return "Listening to story time"
		"Raised bed":
			return GARDEN_ACTIONS[crops.get(slot.id,0)]
		"Two-player cabinet":
			return "Playing a cabinet game"
		"Claw machine":
			return "Trying the claw machine"
		"Prize counter":
			return "Redeeming a prize"
		"Slide":
			return "Go down the slide"
		"Enclosed slide":
			return "Go down the enclosed slide"
		"Swings":
			return "Use the swings"
		"Flying fox":
			return "Ride the flying fox"
		"Seesaw":
			return "Ride the seesaw"
	return Facilities.TYPES.get(type,{}).get("activity","Sharing pastries")

func finish_visit(type: String, id: String, slot: Dictionary, resident: CharacterBody3D, friend: CharacterBody3D) -> String:
	var result := ""
	match type:
		Facilities.BAKERY:
			add(resident,"pastries",2)
			if friend != null:
				add(friend,"pastries",2)
			result = "Picked up pastries to share"
		Facilities.PASTRIES:
			var holder := resident if count(resident,"pastries") >= (1 if friend == null else 2) else friend
			if holder != null:
				add(holder,"pastries",-2 if friend != null else -1)
			result = "Finished the pastries"
		Facilities.LIBRARY:
			if slot.activity == "Bookshelf":
				var checked_out: bool = inventory(resident).get("book",false)
				inventory(resident)["book"] = not checked_out
				result = "Returned a library book" if checked_out else "Borrowed a library book"
		Facilities.GARDEN:
			var stage: int = crops.get(slot.id,0)
			if stage == 2:
				crops.erase(slot.id)
				add(resident,"produce",2)
				if friend != null:
					add(friend,"produce",2)
				result = "Harvested vegetables to take home"
			else:
				crops[slot.id] = stage+1
				result = ["Planted seeds","Watered the garden"][stage]
			sync_art()
		Facilities.ARCADE:
			match slot.activity:
				"Two-player cabinet":
					var team: String = resident.resident_id if friend == null else home.friendship_key(resident,friend)
					var board: Dictionary = scores.get_or_add(id,{})
					var points := randi_range(120,460)+(randi_range(120,460) if friend != null else 0)
					board[team] = maxi(board.get(team,0),points)
					result = "Score %d · Best %d" % [points,board[team]]
				"Claw machine":
					add(resident,"tokens",1)
					result = "Won a prize token"
				"Prize counter":
					if count(resident,"tokens") > 0:
						add(resident,"tokens",-1)
						add(resident,"prizes",1)
						result = "Redeemed a prize"
		Facilities.PICNIC:
			for diner in [resident,friend]:
				if diner != null and count(diner,"produce") > 0:
					add(diner,"produce",-1)
			result = "Finished a barbecue picnic"
		Facilities.POTTERY:
			add(resident,"pots",1)
			if friend != null:
				add(friend,"pots",1)
			sync_art()
			result = "Made a pot to display at home"
	return result

func top_score(id: String) -> int:
	var result := 0
	for score: int in scores.get(id,{}).values():
		result = maxi(result,score)
	return result

func sync_art() -> void:
	for key: Vector4i in home.editor.pieces:
		var item: Array = home.editor.pieces[key]
		if item[0] not in ["Raised bed","Pottery shelf"]:
			continue
		var node: Node3D = home.editor.nodes[key]
		var previous := node.get_node_or_null("ActivityItems")
		if previous != null:
			node.remove_child(previous)
			previous.queue_free()
		var items := Node3D.new()
		items.name = "ActivityItems"
		node.add_child(items)
		if item[0] == "Raised bed":
			var stage: int = crops.get(item[2],0)
			if stage == 0:
				continue
			for x in [-.17,.17]:
				for z in [-.16,.16]:
					Art.oval(items,Vector3(x,.37,z),Vector3(.11,.12,.13),"81a771")
					if stage == 2:
						Art.oval(items,Vector3(x,.43,z),Vector3(.10,.14,.10),"d98d60")
			continue
		var room = home.graph.fixture_rooms.get(key)
		var pots := 0
		for member in home.households:
			if home.bed_plot(home.households[member].bed_id) == room and room != null:
				pots += count(member,"pots")
		for index in mini(pots,6):
			var at := Vector3(-.17 if index%2 == 0 else .17,[.2,.53,.87][index/2],.03)
			Art.disc(items,at+Vector3.UP*.07,Vector3(.15,.14,.14),["ca8f73","8fa9a8","d6af72"][index%3])
			Art.disc(items,at+Vector3.UP*.148,Vector3(.16,.025,.15),"e4c3a6")
