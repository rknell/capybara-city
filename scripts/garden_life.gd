extends Node3D

const Art = preload("res://scripts/toy_art.gd")
const Landscape = preload("res://scripts/landscape_art.gd")
enum Weather { CLEAR, RAIN, AFTER_RAIN }

var editor: Node3D
var ponds: Array[Dictionary] = []
var shower := CPUParticles3D.new()
var life := 0.0

static func weather_at(time: float, hour_length: float) -> Weather:
	var hours := time/hour_length
	if posmod(floori(hours/24.0),3) != 1:
		return Weather.CLEAR
	var hour := fposmod(hours,24.0)
	if hour >= 11.5 and hour < 13.0:
		return Weather.RAIN
	return Weather.AFTER_RAIN if hour >= 13.0 and hour < 16.0 else Weather.CLEAR

func setup(plot_editor: Node3D) -> void:
	editor = plot_editor
	shower.name = "SoftRain"
	shower.emitting = false
	shower.amount = 155
	shower.lifetime = 1.45
	shower.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	shower.emission_box_extents = Vector3(9.0,.3,9.0)
	shower.direction = Vector3(.13,-1,.06)
	shower.spread = 4.0
	shower.initial_velocity_min = 4.3
	shower.initial_velocity_max = 5.6
	shower.gravity = Vector3(0,-.9,0)
	shower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var drop := BoxMesh.new()
	drop.size = Vector3(.008,.23,.008)
	var rain := StandardMaterial3D.new()
	rain.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rain.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rain.albedo_color = Color("cadbe752")
	drop.material = rain
	shower.mesh = drop
	add_child(shower)
	editor.layout_changed.connect(rebuild)
	rebuild()

func rebuild() -> void:
	for pond: Dictionary in ponds:
		pond.root.queue_free()
		pond.root.hide()
	ponds.clear()
	var water := {}
	for key: Vector4i in editor.pieces:
		var item: Array = editor.pieces[key]
		if item[0] in ["Water","Pond"] and editor.story_of(Vector2i(key.y,key.z)) == 0:
			for cell: Vector2i in editor.cells(key,item):
				water[cell] = key
	var visited := {}
	for start: Vector2i in water:
		if visited.has(start):
			continue
		var cells: Array[Vector2i] = [start]
		visited[start] = true
		for tile: Vector2i in cells:
			for step: Vector2i in editor.STEPS:
				var next := tile+step
				if water.has(next) and not visited.has(next):
					cells.append(next)
					visited[next] = true
		var landing := start
		for tile: Vector2i in cells:
			if posmod(tile.x+2*tile.y,2) == 0:
				landing = tile
				break
		var key: Vector4i = water[landing]
		var model: Node3D = editor.nodes[key]
		var point: Vector3 = editor.center(landing)+Vector3(.07,.115,-.05)
		var ornamental: bool = editor.pieces[key][0] == "Pond"
		if ornamental:
			point = model.to_global(Vector3(.13,.117,.71))
		var root := Node3D.new()
		root.name = "PondWildlife"
		add_child(root)
		root.position = point
		var frog := make_frog(root)
		var flies := Node3D.new()
		flies.name = "Fireflies"
		root.add_child(flies)
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = Color("ffe68b")
		for i in 8:
			var fly := Art.oval(flies,Vector3.ZERO,Vector3.ONE*.041,"ffe68b")
			fly.material_override = glow
			fly.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pad: MeshInstance3D
		if not ornamental and posmod(landing.x+2*landing.y,2) != 0:
			pad = Art.piece(root,Landscape.lily_pad,Vector3.DOWN*.021,Vector3(.30,.33,.30),"7f9051")
			pad.hide()
		ponds.append({"root":root,"frog":frog,"flies":flies,"pad":pad,"offset":posmod(hash(start),93)*.13})
		frog.hide()
		flies.hide()

func make_frog(parent: Node3D) -> Node3D:
	var frog := Node3D.new()
	frog.name = "PondFrog"
	parent.add_child(frog)
	Art.oval(frog,Vector3(0,.068,-.023),Vector3(.20,.126,.20),"78864b")
	Art.oval(frog,Vector3(0,.099,.070),Vector3(.185,.107,.14),"9fa75c")
	for side in [-1,1]:
		Art.oval(frog,Vector3(side*.078,.030,-.056),Vector3(.11,.062,.104),"879650")
		Art.oval(frog,Vector3(side*.054,.15,.085),Vector3(.062,.063,.054),"aab36e")
		Art.oval(frog,Vector3(side*.055,.156,.109),Vector3(.028,.034,.021),"423933")
	return frog

func step(delta: float, time: float, hour_length: float, focus: Vector3, rain_visible: bool) -> void:
	life += delta
	var weather := weather_at(time,hour_length)
	var hour := fposmod(time/hour_length,24.0)
	shower.position = Vector3(focus.x,5.9,focus.z)
	var rain := rain_visible and weather == Weather.RAIN
	if shower.emitting != rain:
		shower.emitting = rain
		shower.visible = rain
	for pond: Dictionary in ponds:
		var nearby: bool = pond.root.position.distance_squared_to(focus) < 50.0*50.0
		var frog: Node3D = pond.frog
		frog.visible = nearby and weather == Weather.AFTER_RAIN
		if pond.pad != null:
			pond.pad.visible = frog.visible
		if frog.visible:
			var hop := fposmod(life+float(pond.offset),7.5)
			var progress := smoothstep(0.0,.64,hop)
			var landing := Vector3(-.34,0,.11).lerp(Vector3.ZERO,progress)
			landing.y = sin(progress*PI)*.23
			if hop > 6.8:
				landing = Vector3.ZERO.lerp(Vector3(.29,-.13,.17),smoothstep(6.8,7.5,hop))
				landing.y += sin(smoothstep(6.8,7.5,hop)*PI)*.18
			frog.position = landing
			frog.rotation.y = lerpf(-.7,.68,progress)
		var flies: Node3D = pond.flies
		flies.visible = nearby and (hour >= 18.35 or hour < 6.5)
		if not flies.visible:
			continue
		for fly: MeshInstance3D in flies.get_children():
			var index := float(fly.get_index())
			var t: float = life*(.48+index*.025)+float(pond.offset)+index*1.81
			fly.position = Vector3(.68*sin(t)+.24*cos(t*.73),.25+.66*pow(sin(t*.67+index),2),.61*cos(t*.86))
			fly.scale = Vector3.ONE*(.039*(.22+.78*pow(maxf(0.0,sin(t*3.3)),4)))

func falling_petal(at: Vector3) -> void:
	var petal := Art.piece(self,Landscape.falling_petal,at+Vector3(-.35,.94,-.12),Vector3.ONE*1.2,"f4aeab")
	petal.name = "PondPetal"
	var arc := create_tween()
	arc.tween_method(func(t: float):
		petal.position = at+Vector3(-.35*(1.0-t)+sin(t*TAU*1.7)*.09,.94*(1.0-t),-.12*(1.0-t))
		petal.rotation = Vector3(t*3.9,t*7.0,t*4.5),0.0,1.0,2.1)
	arc.tween_callback(func(): ripple(at))
	arc.tween_interval(.45)
	arc.tween_property(petal,"scale",Vector3.ZERO,.45)
	arc.tween_callback(petal.queue_free)


func ripple(at: Vector3) -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = .36
	ring.outer_radius = .39
	ring.rings = 20
	ring.ring_segments = 5
	var ripple := Art.piece(self,ring,at,Vector3(.2,.12,.2),"cce7cc")
	var material := ripple.material_override.duplicate() as StandardMaterial3D
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color.a = .65
	ripple.material_override = material
	ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var spread := create_tween().set_parallel()
	spread.tween_property(ripple,"scale",Vector3(.55,.08,.55),1.05)
	spread.tween_property(material,"albedo_color:a",0.0,1.05)
	spread.chain().tween_callback(ripple.queue_free)
