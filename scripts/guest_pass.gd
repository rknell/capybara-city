extends Node

signal updated
signal hosting_proof(proof: Dictionary)
signal problem(message: String)

var store := "playtest"
var full_game := true
var steam: Object
var apple: Object
var steam_ticket := 0
var relay_url := ""
var dlc := 0
var product := ""
var last_apple_state := ""

func _ready() -> void:
	var cfg := ConfigFile.new()
	if FileAccess.file_exists("res://store.cfg"):
		cfg.load("res://store.cfg")
	relay_url = cfg.get_value("coop","relay","")
	product = cfg.get_value("apple","full_product","")
	dlc = cfg.get_value("steam","full_dlc",0)
	if OS.has_feature("capy_steam"):
		store = "steam"
		full_game = false
		if Engine.has_singleton("Steam"):
			steam = Engine.get_singleton("Steam")
			var result = steam.call("steamInitEx",int(cfg.get_value("steam","app_id",0)),false)
			if result is Dictionary and result.get("status") == 0 and dlc > 0:
				steam.connect("get_ticket_for_web_api",_steam_proof)
				full_game = steam.call("isSubscribedApp",dlc)
			else:
				steam = null
	elif OS.has_feature("capy_apple"):
		store = "apple"
		full_game = false
		if ClassDB.class_exists(&"CapyPurchases") and not product.is_empty():
			apple = ClassDB.instantiate(&"CapyPurchases")
			apple.call("configure",product)
	else:
		relay_url = OS.get_environment("CAPY_RELAY_URL") if OS.has_environment("CAPY_RELAY_URL") else relay_url
		if relay_url.is_empty():
			relay_url = "lan://"
		full_game = "--guest-pass" not in OS.get_cmdline_user_args()
	updated.emit()

func _process(_delta: float) -> void:
	if steam:
		steam.call("run_callbacks")
		var owned: bool = steam.call("isSubscribedApp",dlc)
		if owned != full_game:
			full_game = owned
			updated.emit()
	if apple:
		var state: String = apple.call("status")
		if state == last_apple_state:
			return
		last_apple_state = state
		var result = JSON.parse_string(state)
		if result is Dictionary:
			full_game = result.get("owned",false)
			updated.emit()
			if not str(result.get("error","")).is_empty():
				problem.emit(result.error)

func can_go_online() -> bool:
	return not relay_url.is_empty() and (store != "apple" or (apple != null and not apple.call("multiplayer_restricted")))

func can_share_voice() -> bool:
	return store != "apple" or (apple != null and not apple.call("communication_restricted"))

func purchase() -> void:
	if steam:
		steam.call("activateGameOverlayToStore",dlc,0)
	elif apple:
		apple.call("purchase")
	else:
		problem.emit("Full Game purchases are available in the Steam and App Store editions.")

func restore() -> void:
	if apple:
		apple.call("restore")
	elif steam:
		full_game = steam.call("isSubscribedApp",dlc)
		updated.emit()

func request_proof() -> void:
	if not full_game or not can_go_online():
		problem.emit("Hosting needs the Full Game and multiplayer access.")
		return
	if store == "playtest":
		hosting_proof.emit({"store":"playtest"})
	elif steam:
		if steam_ticket:
			steam.call("cancelAuthTicket",steam_ticket)
		steam_ticket = steam.call("getAuthTicketForWebApi","capy-city-coop")
		if not steam_ticket:
			problem.emit("Steam could not verify ownership. Reopen Steam and try again.")
	elif apple:
		var status = JSON.parse_string(apple.call("status"))
		if status is Dictionary and not str(status.get("jws","")).is_empty():
			hosting_proof.emit({"store":"apple","transaction":status.jws})

func _steam_proof(ticket: int, result: int, size: int, data: Variant) -> void:
	if ticket != steam_ticket:
		return
	if result != 1 or size <= 0 or size > 4096:
		problem.emit("Steam could not verify the Full Game purchase.")
		return
	hosting_proof.emit({"store":"steam","ticket":PackedByteArray(data).slice(0,size).hex_encode()})

func _exit_tree() -> void:
	if steam and steam_ticket:
		steam.call("cancelAuthTicket",steam_ticket)
	apple = null
