extends Node3D

const Garden = preload("res://scripts/garden_life.gd")
const Landscape = preload("res://scripts/landscape_art.gd")
const WATER = preload("res://assets/audio/pond-trickle.ogg")
const RAIN = preload("res://assets/audio/rain-in-the-garden.ogg")
const CALLS := [
	preload("res://assets/audio/bird-call-1.ogg"),
	preload("res://assets/audio/bird-call-2.ogg"),
	preload("res://assets/audio/bird-call-3.ogg"),
]

var editor: Node3D
var garden: Node3D
var listener := AudioListener3D.new()
var water := AudioStreamPlayer3D.new()
var birds := AudioStreamPlayer3D.new()
var rain := AudioStreamPlayer.new()
var water_sources: Array[Vector3] = []
var bird_sources: Array[Vector3] = []
var mix := Vector3.ZERO
var last_call := -1
var next_call := 1.4
var level := 2
var has_water_source := false

func setup(plot_editor: Node3D, wildlife: Node3D) -> void:
	editor = plot_editor
	garden = wildlife
	add_child(listener)
	listener.make_current()
	for emitter: AudioStreamPlayer3D in [water,birds]:
		emitter.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		emitter.panning_strength = .55
		emitter.volume_db = -80.0
		add_child(emitter)
	var water_loop := WATER.duplicate() as AudioStreamOggVorbis
	water_loop.loop = true
	water.stream = water_loop
	var rain_loop := RAIN.duplicate() as AudioStreamOggVorbis
	rain_loop.loop = true
	rain.stream = rain_loop
	rain.volume_db = -80.0
	add_child(rain)
	editor.layout_changed.connect(rebuild_sources)
	rebuild_sources()

func rebuild_sources() -> void:
	water_sources.clear()
	bird_sources.clear()
	for pond: Dictionary in garden.ponds:
		water_sources.append(pond.root.position)
	for key: Vector4i in editor.pieces:
		var item: String = editor.pieces[key][0]
		if item in Landscape.FOUNTAINS:
			water_sources.append(editor.nodes[key].position+Vector3.UP*.38)
		elif item in Landscape.TREES or item == "Birdhouse":
			bird_sources.append(editor.nodes[key].position+Vector3.UP*1.22)

func step(delta: float, focus: Vector3, direction: Vector3, time: float, hour_length: float, indoors: bool, quiet: bool) -> void:
	if not is_instance_valid(editor):
		return
	var facing := Vector3(direction.x,0,direction.z)
	if facing.length_squared() > .0001:
		listener.look_at_from_position(focus+Vector3.UP*1.05,focus+Vector3.UP*1.05+facing)
	var amount: float = [0.0,.48,1.0][level]
	var weather := Garden.weather_at(time,hour_length)
	var raining := weather == Garden.Weather.RAIN
	var hour := fposmod(time/hour_length,24.0)
	var nearest := Vector3.ZERO
	var water_distance := INF
	for source: Vector3 in water_sources:
		var distance := focus.distance_squared_to(source)
		if distance < water_distance:
			water_distance = distance
			nearest = source
	if water_distance < INF:
		var swivel := 1.0-exp(-delta*5.0) if has_water_source else 1.0
		water.position = water.position.lerp(nearest,swivel)
	has_water_source = water_distance < INF
	var water_gain := .26*(1.0-smoothstep(1.0,7.8,sqrt(water_distance)))
	var rain_gain := .36 if raining else 0.0
	var bird_gain := .46*(1.0-smoothstep(1.5,11.0,focus.distance_to(birds.position))) if not raining and hour >= 6.5 and hour < 18.2 else 0.0
	var targets := Vector3(water_gain, rain_gain, bird_gain) * amount
	if indoors:
		targets *= Vector3(.22,.31,.22)
	if quiet:
		targets *= 0.0
	mix = mix.lerp(targets,1.0-exp(-delta*4.8))
	water.volume_db = linear_to_db(maxf(.0001,mix.x))
	rain.volume_db = linear_to_db(maxf(.0001,mix.y))
	birds.volume_db = linear_to_db(maxf(.0001,mix.z))
	if DisplayServer.get_name() == "headless":
		return
	if targets.x > .001 and not water.playing:
		water.play()
	elif targets.x == 0.0 and mix.x < .0003:
		water.stop()
	if targets.y > .001 and not rain.playing:
		rain.play()
	elif targets.y == 0.0 and mix.y < .0003:
		rain.stop()
	if amount <= 0 or quiet or raining or hour < 6.5 or hour >= 18.2:
		return
	next_call -= delta
	if next_call > 0.0 or birds.playing:
		return
	var trees := bird_sources.filter(func(source): return focus.distance_squared_to(source) < 9.5*9.5)
	if trees.is_empty():
		next_call = .8
		return
	birds.position = trees.pick_random()
	last_call = posmod(last_call+randi_range(1,CALLS.size()-1),CALLS.size())
	birds.stream = CALLS[last_call]
	birds.play()
	next_call = randf_range(7.0,15.0) if hour < 10.5 else randf_range(11.0,22.0)
