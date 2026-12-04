extends Node3D
## The same bench, tools and paw choreography serve first-person and town views.
const Model = preload("res://scripts/slime_art.gd")
const Art = Model.Art
enum Step { GLUE, ACTIVATE, STIR, PLAY, PACK, DONE }
var step := Step.GLUE
var recipe := {}
var manual := false
var at_home := false
var keep := false
var resident: CharacterBody3D
var jelly: Node3D
var spatula: Node3D
var strand: MeshInstance3D
var stream: MeshInstance3D
var stretched := false
var moving_tool: Node3D
var tool_origin := Vector3.ZERO
var tool_name := ""
var time := 0.0
var progress := 0.0
var clock := 0.0
var angle := 0.0
var contact := Vector2.ZERO
var pull := Vector3.ZERO
var shape := Vector3.ZERO
var pressed := false
var last_point := Vector2.ZERO
var finger := -2
var bubbles := 0
var bubble: MeshInstance3D
var sprinkling := -1
var scoops_left := 0
var auto_base: String = ["Clear","PVA"].pick_random()
var auto_foam := false
var paws: Array[Node3D] = []
const Forepaw = preload("res://assets/characters/workshop-forepaw.glb")
const PawShader = preload("res://scripts/workshop_forepaw.gdshader")
var paw_materials: Array[ShaderMaterial] = []
var smock_sleeves: Array[MeshInstance3D] = []
var smock_cuffs: Array[MeshInstance3D] = []
var bench_layers := 1
var return_tweens := {}
var foam_ribbon: Array[Node3D] = []
var cooldown := 0.0
var last_sound := ""
var activity := ""
var reach := Model.BOWL
const SOUNDS := {
	"glue":preload("res://assets/audio/slime/glue.wav"), "drops":preload("res://assets/audio/slime/drops.wav"),
	"stir":preload("res://assets/audio/slime/stir.wav"), "foam":preload("res://assets/audio/slime/foam.wav"),
	"charms":preload("res://assets/audio/slime/charms.wav"), "pull":preload("res://assets/audio/slime/pull.wav"),
	"pop":preload("res://assets/audio/slime/pop.wav"), "lid":preload("res://assets/audio/slime/lid.wav"),
	"plop":preload("res://assets/audio/slime/plop.wav")
}
var player: AudioStreamPlayer3D
var opening_lid: Node3D
var scoop_contents: Node3D
var sound_serial := 0
var audio_level := 1.0

func setup(actor: CharacterBody3D, controlled: bool, batch: Dictionary = {}) -> void:
	resident = actor
	manual = controlled
	at_home = not batch.is_empty()
	recipe = batch.duplicate(true) if at_home else {"id":Crypto.new().generate_random_bytes(12).hex_encode(),"base":"Clear","foam":false,"mix":[0,0,0,0,0,0,0,0,0,0]}
	jelly = Model.blob(self,Model.BOWL+Vector3.UP*.024,recipe)
	jelly.visible = at_home
	spatula = Model.group(self,"Spatula",Model.BOWL+Vector3(.10,.03,.01))
	Art.box(spatula,Vector3.UP*.08,Vector3(.016,.18,.013),"b59874")
	Art.oval(spatula,Vector3.ZERO,Vector3(.048,.065,.02),"e6b6c8")
	Art.oval(spatula,Vector3(0,-.012,0),Vector3(.048,.014,.057),"e5bad7")
	scoop_contents = Model.group(spatula,"ScoopContents",Vector3.ZERO)
	spatula.rotation.z = -.45
	spatula.visible = not at_home
	stream = Art.oval(self,Vector3.ZERO,Vector3(.019,.15,.019),"d7f6e7")
	stream.hide()
	strand = Art.oval(self,Vector3.ZERO,Vector3(.016,.09,.016),"d6ebdb")
	strand.hide()
	bubble = Art.oval(self,Vector3.ZERO,Vector3(.045,.033,.044),"d6f7ec")
	bubble.hide()
	player = AudioStreamPlayer3D.new()
	player.unit_size = 1.1
	player.max_distance = 5
	add_child(player)
	player.position = Model.BOWL
	auto_foam = randf() < .55
	scoops_left = randi_range(1,Model.PORTIONS)
	if at_home:
		step = Step.PLAY
		var pot := Model.bucket(self,Model.BOWL+Vector3(-.18,-.025,-.12),{},true)
		var lid := pot.get_node("Lid") as Node3D
		opening_lid = lid
		var opening := lid.create_tween().set_trans(Tween.TRANS_SINE)
		opening.tween_interval(.18)
		opening.tween_property(lid,"position",Vector3(-.025,.205,-.035),.19)
		opening.parallel().tween_property(lid,"rotation:x",-.65,.19)
		opening.tween_property(lid,"position",Vector3(-.120,.028,.015),.25)
		opening.parallel().tween_property(lid,"rotation:x",0.0,.25)
		var packed := pot.position+Vector3.UP*.05
		var surface := jelly.position
		jelly.position = packed
		jelly.scale = Vector3.ONE*.36
		opening.parallel().tween_method(func(t: float):
			jelly.position = packed.lerp(surface,t)+Vector3.UP*.115*sin(PI*t)
			jelly.scale = Vector3.ONE*lerpf(.36,1.0,t)
			jelly.scale.y += .26*sin(PI*t),0.0,1.0,.43).set_delay(.08)
		opening.tween_callback(func(): opening_lid = null)
		sound("lid",.55)
	if manual:
		for side in [-1,1]:
			var paw := Model.group(self,"WorkingPaw",Model.BOWL+Vector3(side*.17,.025,.12))
			var model := Forepaw.instantiate() as Node3D
			paw.add_child(model)
			model.scale.x = side
			for part: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
				var mat := ShaderMaterial.new()
				mat.shader = PawShader
				mat.set_shader_parameter("coat",Color(actor.coat_color))
				mat.set_shader_parameter("nail",part.name == &"Nails")
				part.material_override = mat
				paw_materials.append(mat)
			var sleeve := Art.disc(self,Vector3.ZERO,Vector3.ONE,"779b91")
			var tube := CylinderMesh.new()
			tube.height = 1.0
			tube.top_radius = .70
			tube.bottom_radius = .49
			sleeve.mesh = tube
			smock_sleeves.append(sleeve)
			smock_cuffs.append(Art.oval(self,Vector3.ZERO,Vector3.ONE,"a9c7b3"))
			paws.append(paw)
	var support_mesh := get_parent().find_children("*","MeshInstance3D",true,false)
	if not support_mesh.is_empty(): bench_layers = support_mesh.front().layers
	light_prop(self)
	player.max_polyphony = 3
	activity = hint()

func light_prop(node: Node3D) -> void:
	if node is MeshInstance3D: node.layers = bench_layers
	for mesh: MeshInstance3D in node.find_children("*","MeshInstance3D",true,false):
		mesh.layers = bench_layers

func hint() -> String:
	match step:
		Step.GLUE: return "Hold the "+recipe.base+" bottle to finish pouring" if progress > 0 else "Hold a glue bottle to pour"
		Step.ACTIVATE: return "Hold the activator to squeeze it in"
		Step.STIR: return "Drag circles in the bowl to mix"
		Step.PLAY:
			if at_home: return "Poke, stretch and fold • tap a bubble to pop it"
			return "Scoop a topping or add foam • drag the slime to stretch and fold"
		Step.PACK: return "Tucking the slime away" if keep else "Dropping the slime in the bin"
	return ""

func sound(which: String, intensity := 1.0) -> void:
	if audio_level <= 0 or (cooldown > 0 and last_sound == which): return
	last_sound = which
	sound_serial += 1
	player.stream = SOUNDS[which]
	player.pitch_scale = randf_range(.92,1.08)
	player.volume_db = linear_to_db(audio_level*clampf(intensity,.2,1.0)) - (4 if manual else 16)
	player.play()
	cooldown = .18 if which in ["pop","drops"] else .34

func start_tool(which: String) -> void:
	if at_home or is_instance_valid(moving_tool): return
	if step == Step.GLUE and progress > 0 and recipe.base != which: return
	if (step == Step.GLUE and which in ["Clear","PVA"]) or (step == Step.ACTIVATE and which == "Activator") or (step == Step.PLAY and which == "Foam" and not recipe.foam):
		moving_tool = get_parent().get_node_or_null(which)
		if moving_tool == null: return
		tool_name = which
		if return_tweens.has(which):
			return_tweens[which].kill()
			return_tweens.erase(which)
		tool_origin = Model.JARS[Model.TOOLS.find(which)]
		if step == Step.GLUE:
			recipe.base = which
			Model.finish_material(jelly,recipe)
		time = 0
		pressed = true

func release() -> void:
	finger = -2
	pressed = false
	if step == Step.PLAY and stretched:
		bubbles = mini(3,bubbles+1)
		bubble.position = jelly.position+Vector3(contact.x*.30,.052,contact.y*.255)
		bubble.show()
	stretched = false
	pull = Vector3.ZERO
	if is_instance_valid(moving_tool): return_tool()
	stream.hide()

func return_tool() -> void:
	var tween := moving_tool.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(moving_tool,"position",tool_origin,.22)
	tween.tween_property(moving_tool,"rotation",Vector3.ZERO,.22)
	return_tweens[tool_name] = tween
	moving_tool = null
	tool_name = ""

func add_dye(i: int) -> void:
	if step != Step.PLAY or at_home or i < 0 or i >= Model.DYES.size(): return
	var drops: Array = recipe.get_or_add("dyes",[0,0,0,0,0,0])
	if drops[i] >= Model.PORTIONS: return
	drops[i] += 1
	Model.finish_material(jelly,recipe)
	var ink := Art.oval(self,jelly.position+Vector3(0,.14,0),Vector3(.018,.027,.018),Model.SWATCHES[i])
	light_prop(ink)
	var drip := ink.create_tween()
	drip.tween_property(ink,"position:y",jelly.position.y+.04,.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	drip.tween_property(ink,"scale",Vector3(.071,.002,.035),.16)
	drip.tween_property(ink,"scale",Vector3.ONE*.001,.24)
	drip.tween_callback(ink.queue_free)
	sound("drops")

func scoop(i: int) -> void:
	if step != Step.PLAY or at_home or sprinkling >= 0 or i < 0 or i >= 10: return
	if recipe.mix[i] >= Model.PORTIONS: return
	sprinkling = i
	for j in 2: light_prop(Model.ingredient(scoop_contents,Vector3((j-.5)*.016,.018,.007),i,j))
	time = 0
	activity = "Scooping "+Model.NAMES[i].to_lower()
	spatula.show()

func pack(save: bool) -> void:
	if step != Step.PLAY or sprinkling >= 0: return
	release()
	keep = save
	step = Step.PACK
	spatula.hide()
	bubble.hide()
	time = 0

func poke(point: Vector2) -> void:
	pressed = true
	last_point = point
	contact = (point*0.48).limit_length(.48)
	pull = Vector3(0,-.38,0)
	if bubbles and bubble.position.distance_to(jelly.position+Vector3(contact.x*.30,.043,contact.y*.255)) < .085:
		bubbles -= 1
		bubble.visible = bubbles > 0
		sound("pop")
	else: sound("plop",.65)

func drag(point: Vector2) -> void:
	if not pressed: return
	if step == Step.STIR:
		var turn := last_point.angle_to(point) if last_point.length()>.13 and point.length()>.13 else 0.0
		angle += clampf(turn,-.8,.8)
		progress += absf(clampf(turn,-.8,.8))/TAU
		if absf(turn) > .018: sound("stir")
	elif step == Step.PLAY:
		var dist := (point*.48-contact).limit_length(1.4)
		pull = Vector3(dist.x*.85,clampf(-dist.y*2.2-.16,-.55,1.8),dist.y*.7)
		if pull.y > .45: stretched = true
		if stretched and dist.length() < .20:
			bubbles = mini(3,bubbles+1)
			bubble.position = jelly.position+Vector3(contact.x*.30,.052,contact.y*.255)
			bubble.show()
			stretched = false
			sound("plop",.6)
		if dist.length() > .24: sound("pull",minf(1,dist.length()))
	last_point = point

func point_on_bowl(pos: Vector2, camera: Camera3D) -> Vector2:
	var center := camera.unproject_position(to_global(Model.BOWL))
	var span := camera.unproject_position(to_global(Model.BOWL+Vector3.RIGHT*.15)).distance_to(center)
	return (pos-center)/maxf(16.0,span)

func handle(event: InputEvent,camera: Camera3D) -> void:
	var touch := event is InputEventScreenTouch
	if touch or event is InputEventMouseButton:
		if not touch and event.button_index != MOUSE_BUTTON_LEFT: return
		var id: int = event.index if touch else -1
		if not event.pressed:
			if id == finger: release()
			return
		if finger != -2: return
		finger = id
		var pos: Vector2 = event.position
		var options := {}
		if step == Step.GLUE: options = {"Clear":Model.JARS[0],"PVA":Model.JARS[1]}
		if step == Step.ACTIVATE: options = {"Activator":Model.JARS[2]}
		if step == Step.PLAY and not at_home:
			for i in 10: options[i] = Model.shelf_pos(i)+Vector3.UP*.039
			if not recipe.foam: options["Foam"] = Model.JARS[3]
			options["Bucket"] = Model.BUCKET+Vector3.UP*.08
			options["Bin"] = Model.BIN+Vector3.UP*.08
		var closest: Variant = null
		var gap := maxf(30.0,get_viewport().get_visible_rect().size.y*.058)
		for key in options:
			var at: Vector3 = options[key]
			if key in Model.TOOLS: at.y += .08
			var dist := camera.unproject_position(to_global(at)).distance_to(pos)
			if dist < gap:
				closest = key
				gap = dist
		if closest is int: scoop(closest)
		elif closest in Model.TOOLS: start_tool(closest)
		elif closest in ["Bucket","Bin"]: pack(closest == "Bucket")
		else:
			var point := point_on_bowl(pos,camera)
			if point.length() <= 1.6:
				if step == Step.PLAY: poke(point)
				elif step == Step.STIR:
					pressed = true
					last_point = point
	elif (event is InputEventMouseMotion and finger == -1) or (event is InputEventScreenDrag and finger == event.index):
		drag(point_on_bowl(event.position,camera))

func tick(delta: float) -> void:
	clock += delta
	time += delta
	cooldown -= delta
	if not manual: automatic(delta)
	if is_instance_valid(moving_tool):
		var lift := smoothstep(0,.36,time)
		var at := Model.BOWL+Vector3(.065,.20,0)
		moving_tool.position = tool_origin.lerp(at,lift)
		moving_tool.rotation.z = 2.5*lift
		reach = to_local(moving_tool.to_global(Vector3.UP*.075))
		stream.visible = lift > .85
		if stream.visible:
			var spout := moving_tool.position+Vector3.UP.rotated(Vector3.BACK,moving_tool.rotation.z)*.16
			var landing := Vector3(spout.x,jelly.position.y,spout.z)
			stream.position = (spout+landing)*.5
			stream.scale = Vector3(.014,spout.distance_to(landing),.014)
			progress += delta
			if step == Step.ACTIVATE:
				stream.scale = Vector3(.010,.023,.010)
				stream.position = spout.lerp(landing,fmod(progress*5.5,1.0))
			if tool_name == "Foam" and foam_ribbon.size() < 20 and progress*20 >= foam_ribbon.size():
				var a := progress*TAU*1.8
				var cream := Art.oval(self,jelly.position+Vector3(cos(a)*.077,.043+.02*progress,sin(a)*.060),Vector3(.052,.030,.054),"fff8e7")
				cream.layers = bench_layers
				foam_ribbon.append(cream)
			sound("foam" if tool_name == "Foam" else ("glue" if step == Step.GLUE else "drops"))
			if step == Step.GLUE:
				jelly.show()
				jelly.scale = Vector3.ONE*lerpf(.18,1,minf(progress,1))
			if progress >= 1.0:
				if tool_name == "Foam":
					recipe.foam = true
					Model.finish_material(jelly,recipe)
				else: step += 1
				progress = 0
				release()
				time = 0
	elif step == Step.STIR:
		spatula.position = Model.BOWL+Vector3(cos(angle)*.092,.044,sin(angle)*.09)
		spatula.rotation.z = -.38*cos(angle)
		reach = spatula.position+Vector3.UP*.12
		jelly.rotation.y = angle*.4
		jelly.scale = Vector3(1.0+.04*sin(angle),1.0+.13*cos(angle),1.0)
		if progress >= 1.8:
			step = Step.PLAY
			progress = 0
			jelly.scale = Vector3.ONE
			jelly.rotation.y = 0
			spatula.hide()
			time = 0
	elif step == Step.PLAY and sprinkling >= 0:
		var source := Model.shelf_pos(sprinkling)+Vector3.UP*.055
		var land := Model.BOWL+Vector3(.025,.065,.01)
		var t := clampf(time/.70,0,1)
		spatula.position = source.lerp(land,t)+Vector3.UP*sin(t*PI)*.12
		spatula.rotation.z = -.9*t
		reach = spatula.position+Vector3.UP*.10
		if t >= 1:
			for piece in scoop_contents.get_children(): piece.queue_free()
			var count: int = recipe.mix[sprinkling]
			recipe.mix[sprinkling] = count+1
			Model.finish_material(jelly,recipe)
			for j in 2:
				var bit := Model.embed(jelly,recipe,sprinkling,count*2+j)
				light_prop(bit)
				bit.position.y += .10
				bit.create_tween().tween_property(bit,"position",bit.get_meta("rest"),.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			sound("charms")
			sprinkling = -1
			spatula.hide()
			time = 0
	elif step == Step.PLAY:
		if pressed and pull.length() > .22 and not foam_ribbon.is_empty():
			var cream: Node3D = foam_ribbon.pop_back()
			cream.create_tween().tween_property(cream,"scale",Vector3.ONE*.001,.22)
			cream.create_tween().tween_callback(cream.queue_free).set_delay(.24)
		shape = shape.lerp(pull,1-exp(-delta*(11 if recipe.foam else 18)))
		var skin := jelly.get_node("Skin") as MeshInstance3D
		deform_skin()
		for bit in jelly.get_children():
			if not bit.has_meta("rest"): continue
			var rest: Vector3 = bit.get_meta("rest")
			var d := Vector2(rest.x/.30,rest.z/.255).distance_squared_to(contact)
			bit.position = rest + shape*skin.scale*exp(-7.8*d)
		reach = jelly.position+Vector3(contact.x*.3,.055,contact.y*.255)+shape*skin.scale
	elif step == Step.PACK:
		var t := clampf(time/.92,0,1)
		var destination := Model.BUCKET if keep else Model.BIN
		jelly.position = (Model.BOWL+Vector3.UP*.025).lerp(destination+Vector3.UP*.055,t)+Vector3.UP*sin(PI*t)*.22
		jelly.scale = Vector3.ONE.lerp(Vector3(.32,.48,.32),t)
		jelly.scale.y += .55*sin(PI*t)
		reach = jelly.position+Vector3.UP*.04
		if keep and t > .81 and not has_node("Seal"):
			var seal := Art.disc(self,Model.BUCKET+Vector3(.026,.219,-.018),Vector3(.149,.008,.149),"ba9ccc")
			seal.name = "Seal"
			seal.layers = bench_layers
			seal.rotation.z = -.43
			var snap := seal.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			snap.tween_property(seal,"position",Model.BUCKET+Vector3.UP*.11,.18)
			snap.tween_property(seal,"rotation:z",0,.18)
		if t == 1:
			if not has_meta("landed"):
				sound("lid" if keep else "plop")
				set_meta("landed",true)
			if time >= 1.20: step = Step.DONE
	strand.visible = (step == Step.PLAY and shape.y > .33 and sprinkling < 0) or (step == Step.STIR and progress > .45)
	if strand.visible:
		var start := jelly.position+Vector3(contact.x*.18,.026,contact.y*.16)
		var end := reach if step == Step.PLAY else spatula.position+Vector3.UP*.055
		var thread := end-start
		strand.position = (start+end)*.5
		strand.basis = Basis(Quaternion(Vector3.UP,thread.normalized())).scaled_local(Vector3(.025,thread.length(),.024))
	if manual and not paws.is_empty():
		var tip := reach
		var lid_grip := at_home and is_instance_valid(opening_lid)
		if lid_grip:
			tip = jelly.position+Vector3(.025,.025,.005)
		if step in [Step.GLUE,Step.ACTIVATE] and not is_instance_valid(moving_tool): tip = Model.BOWL+Vector3(.155,.04,.08)
		paws[1].position = paws[1].position.lerp(tip+Vector3(.025,.018,.025),1-exp(-delta*16))
		paws[0].position = Model.BOWL+Vector3(-.145,.037,.07)+Vector3.UP*(.022*sin(clock*3) if pressed else 0.0)
		if lid_grip:
			var handle := to_local(opening_lid.global_position)+Vector3(-.018,.014,.025)
			paws[0].position = paws[0].position.lerp(handle,smoothstep(0.0,.17,clock)*(1.0-smoothstep(.63,.85,clock)))
		paws[0].rotation.y = -.5
		paws[1].rotation.y = .45
		for i in paws.size():
			var curl := (.85 if pressed or is_instance_valid(moving_tool) or step == Step.STIR else .12) if i == 1 else (.83 if lid_grip else .38)
			paws[i].rotation.x = lerpf(paws[i].rotation.x,.13*curl,1-exp(-delta*12))
			for part in 2: paw_materials[2*i+part].set_shader_parameter("grip",curl)
			var elbow := paws[i].position+paws[i].basis*Vector3((2*i-1)*.020,.079,.211)
			var shoulder := Model.BOWL+Vector3((2*i-1)*.62,.19,.65)
			var sleeve := shoulder-elbow
			var seam := Basis(Quaternion(Vector3.UP,sleeve.normalized()))
			smock_sleeves[i].position = (shoulder+elbow)*.5
			smock_sleeves[i].basis = seam.scaled_local(Vector3(.116,sleeve.length(),.105))
			smock_cuffs[i].position = elbow
			smock_cuffs[i].basis = seam.scaled_local(Vector3(.121,.027,.112))
	if step != Step.DONE:
		resident.pose_reaching_paw(resident.arms[0],to_global(reach),.93,2.15)
		resident.pose_reaching_paw(resident.arms[1],to_global(Model.BOWL+Vector3(-.116,.02,.04)),.88,1.8)
	activity = hint() if sprinkling < 0 else activity

func automatic(delta: float) -> void:
	if step in [Step.GLUE,Step.ACTIVATE] and not is_instance_valid(moving_tool) and time > .65:
		start_tool(auto_base if step == Step.GLUE else "Activator")
	elif step == Step.STIR:
		pressed = true
		drag(Vector2.from_angle(clock*3.9))
	elif step == Step.PLAY and sprinkling < 0 and not is_instance_valid(moving_tool):
		if auto_foam and not recipe.foam and time > .6: start_tool("Foam")
		elif scoops_left > 0 and time > .8:
			if randf() < .65: add_dye(randi_range(0,Model.DYES.size()-1))
			scoops_left -= 1
			scoop(randi_range(0,9))
		elif scoops_left == 0:
			if time > 5.2: pack(true)
			elif sin(time*4.2) > -.2:
				if not pressed: poke(Vector2(-.22,.14))
				drag(Vector2(sin(time*3)*.7,cos(time*4.2)*1.25))
			elif pressed: release()

func cleanup() -> void:
	release()
	for tool in return_tweens:
		return_tweens[tool].kill()
		var prop := get_parent().get_node_or_null(NodePath(tool)) as Node3D
		if prop != null:
			prop.position = Model.JARS[Model.TOOLS.find(tool)]
			prop.rotation = Vector3.ZERO
	return_tweens.clear()
	hide()
	queue_free()

func deform_skin() -> void:
	var skin := jelly.get_node("Skin") as MeshInstance3D
	skin.material_override.set_shader_parameter("contact",contact)
	skin.material_override.set_shader_parameter("pull",shape)

# The operating peer owns the batch. Spectators replay only bounded visual state.
func performance() -> Dictionary:
	return {"recipe":recipe,"step":step,"tool":tool_name,"time":minf(time,60),"angle":fmod(angle,TAU),
		"progress":clampf(progress,0,2),"scoop":sprinkling,"shape":shape,"contact":contact,
		"keep":keep,"sound":last_sound,"serial":sound_serial}

static func valid_performance(p: Dictionary) -> bool:
	if not Model.valid(p.get("recipe")) or p.get("step") not in Step.values() or p.get("tool") not in Model.TOOLS+[""]: return false
	for key in ["time","angle","progress"]:
		if not p.get(key) is float or not is_finite(p[key]) or absf(p[key]) > 61: return false
	return (p.get("scoop") is int and p.scoop >= -1 and p.scoop < 10 and p.get("shape") is Vector3 and p.shape.is_finite()
		and p.shape.length() < 4 and p.get("contact") is Vector2 and p.contact.is_finite() and p.contact.length() < 1
		and p.get("keep") is bool and p.get("serial") is int and (p.get("sound") == "" or SOUNDS.has(p.get("sound"))))

func replay(p: Dictionary) -> void:
	if recipe != p.recipe:
		jelly.free()
		recipe = p.recipe.duplicate(true)
		jelly = Model.blob(self,Model.BOWL+Vector3.UP*.024,recipe)
		light_prop(jelly)
	step = p.step
	jelly.visible = step > Step.GLUE or p.progress > 0
	if is_instance_valid(moving_tool) and tool_name != p.tool: return_tool()
	if p.tool != "" and not is_instance_valid(moving_tool):
		tool_name = p.tool
		moving_tool = get_parent().get_node(tool_name)
		tool_origin = Model.JARS[Model.TOOLS.find(tool_name)]
	spatula.visible = step <= Step.STIR or p.scoop >= 0
	var lift := smoothstep(0,.36,p.time)
	stream.visible = is_instance_valid(moving_tool) and lift > .85
	if is_instance_valid(moving_tool):
		moving_tool.position = tool_origin.lerp(Model.BOWL+Vector3(.065,.20,0),lift)
		moving_tool.rotation.z = 2.5*lift
		stream.position = Model.BOWL+Vector3(-.025,.064,0)
		stream.scale = Vector3(.014,.08,.014)
	if step == Step.GLUE: jelly.scale = Vector3.ONE*maxf(.1,p.progress)
	else: jelly.scale = Vector3.ONE
	if step == Step.STIR:
		spatula.position = Model.BOWL+Vector3(cos(p.angle)*.092,.044,sin(p.angle)*.09)
	elif p.scoop >= 0:
		var t := clampf(p.time/.70,0,1)
		spatula.position = Model.shelf_pos(p.scoop).lerp(Model.BOWL+Vector3(.025,.065,.01),t)+Vector3.UP*sin(t*PI)*.12
	elif step == Step.PACK:
		var t := clampf(p.time/.92,0,1)
		var end := Model.BUCKET if p.keep else Model.BIN
		jelly.position = (Model.BOWL+Vector3.UP*.025).lerp(end+Vector3.UP*.055,t)+Vector3.UP*sin(t*PI)*.22
		jelly.scale = Vector3.ONE.lerp(Vector3(.32,.48,.32),t)
	shape = p.shape
	contact = p.contact
	deform_skin()
	if p.serial != sound_serial and p.sound != "":
		cooldown = 0
		sound(p.sound)
	sound_serial = p.serial
