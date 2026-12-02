extends Node

const Home = preload("res://scripts/home_life.gd")
const BUS := &"Music"
const CROSSFADE := 2.4
enum Period { MORNING, DAY, EVENING, NIGHT }
const PLAYLISTS := [
	[preload("res://assets/audio/score/first-light.ogg"),preload("res://assets/audio/score/morning-market.ogg")],
	[preload("res://assets/audio/score/blossom-crossing.ogg"),preload("res://assets/audio/score/pondside-picnic.ogg")],
	[preload("res://assets/audio/score/lantern-walk.ogg"),preload("res://assets/audio/score/last-bus-home.ogg")],
	[preload("res://assets/audio/score/under-the-moon.ogg"),preload("res://assets/audio/score/willow-lullaby.ogg")],
]

var players: Array[AudioStreamPlayer] = []
var active := 0
var current_period := -1
var next_cue := [0,0,0,0]
var fade: Tween

func _ready() -> void:
	for _index in 2:
		var player := AudioStreamPlayer.new()
		player.bus = BUS
		add_child(player)
		players.append(player)

static func period_at(game_time: float, day_start: float) -> Period:
	var time := fposmod(game_time,Home.DAY)
	if time < day_start:
		return Period.NIGHT
	if time < 11.0*Home.HOUR:
		return Period.MORNING
	return Period.DAY if time < Home.CLOSING else Period.EVENING

func step(game_time: float, day_start: float) -> void:
	if fade != null and fade.is_running():
		return
	var period := period_at(game_time,day_start)
	var player := players[active]
	if period != current_period or not player.playing \
			or player.get_playback_position() >= player.stream.get_length()-CROSSFADE:
		_play_next(period)

func _play_next(period: Period) -> void:
	var outgoing := players[active]
	active = 1-active
	var incoming := players[active]
	var playlist: Array = PLAYLISTS[period]
	incoming.stream = playlist[next_cue[period]]
	next_cue[period] = (next_cue[period]+1)%playlist.size()
	current_period = period
	incoming.volume_db = -80.0
	incoming.play()
	fade = create_tween()
	fade.tween_method(_mix.bind(incoming,outgoing),0.0,1.0,CROSSFADE if outgoing.playing else .85)
	fade.tween_callback(outgoing.stop)

func _mix(progress: float, incoming: AudioStreamPlayer, outgoing: AudioStreamPlayer) -> void:
	incoming.volume_db = linear_to_db(maxf(.0001,sin(progress*PI*.5)))
	outgoing.volume_db = linear_to_db(maxf(.0001,cos(progress*PI*.5)))
