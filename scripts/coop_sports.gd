extends RefCounted
## Field sports run on the host. The visiting machine draws the same equipment
## with the regular sports art and receives performers via the shared motion stream.

const Sport = preload("res://scripts/sports.gd")
const Match = Sport.Match
const Resident = Sport.Resident

var games := {}
var participants := {}

static func _props(game: Match) -> Array:
	return [game.ball,game.bat,game.tongue,game.held_jersey,game.ripple]+game.gear

static func capture(town) -> Dictionary:
	var result := {}
	for id in town.home.sports.sessions:
		var session: Dictionary = town.home.sports.sessions[id]
		var team: Array = session.team.map(func(actor): return actor.resident_id)
		var game: Match = session.game
		var data := {"team":team,"official":session.official.resident_id if session.official else "","live":game != null}
		if game != null:
			var props := []
			for item in _props(game):
				props.append([item.global_transform,item.visible] if is_instance_valid(item) else [])
			data.props = props
			data.status = game.status
		result[id] = data
	return result

func update(town, states: Dictionary) -> void:
	if states.size() > 64:
		return
	var active := {}
	var players := {}
	for id in states:
		if not id is String or not town.editor.sports_sites.has(id):
			continue
		var type: String = town.home.facility_type(id)
		var data: Variant = states[id]
		if not Sport.GROUP_SIZE.has(type) or not data is Dictionary or not data.get("team") is Array or not data.get("live") is bool or not data.get("official") is String:
			continue
		if data.team.size() < Sport.GROUP_SIZE[type] or data.team.size() > 4:
			continue
		var team: Array[Resident] = []
		for resident_id in data.team:
			var actor: Resident = town.home.residents_by_id.get(resident_id)
			if actor != null and not actor in team:
				team.append(actor)
		if team.size() != data.team.size():
			continue
		var official: Resident = town.home.residents_by_id.get(data.official)
		if not data.official.is_empty() and (official == null or official in team):
			continue
		for actor in team:
			players[actor] = id
		if official != null:
			players[official] = id
		if not data.live:
			continue
		if not data.get("props") is Array or data.props.size() > 16 or not data.get("status") is String:
			continue
		active[id] = true
		if not games.has(id):
			var origin: Vector3 = town.editor.sports_origin(town.editor.sports_sites[id])
			var fresh := Match.new(type,origin,team,official)
			fresh.begin(town.home)
			games[id] = fresh
		var game: Match = games[id]
		game.set_status(data.status.left(160))
		var parts := _props(game)
		for i in mini(parts.size(),data.props.size()):
			var packet: Variant = data.props[i]
			if is_instance_valid(parts[i]) and packet is Array and packet.size() == 2 and packet[0] is Transform3D and packet[0].is_finite() and packet[1] is bool:
				parts[i].global_transform = packet[0]
				parts[i].visible = packet[1]
	for id in games.keys():
		if not active.has(id):
			games[id].close()
			games.erase(id)
	participants = players

func close() -> void:
	for game: Match in games.values():
		game.close()
	games.clear()
	participants.clear()
