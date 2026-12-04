extends RefCounted

const Art = preload("res://scripts/toy_art.gd")
const Shoes = preload("res://scripts/shoe_art.gd")
const SlimeShader = preload("res://scripts/slime_skin.gdshader")
const PORTIONS := 10
const NAMES := ["Mandarins","Daisies","Stars","Hearts","Frogs","Mushrooms","Sprinkles","Pearls","Confetti","Glitter"]
const COLORS := ["ffa64d","fff2b3","ffcf5a","f582a5","97cc6d","ec8270","e998ce","f2d5ee","92c3ed","e7bd66"]
const DYES := ["Cherry red","Lemon yellow","Ocean blue","Rose pink","Lagoon teal","Grape violet"]
const SWATCHES := ["e3474f","ffd53d","3d85e0","f380b7","39bfa5","9360be"]
# Relative transmission of each dye from violet through deep red. Overlapping
# transmission bands let yellow and blue leave green light in the mixture.
const TRANSMISSION := [
	[.36,.12,.035,.075,.85,.98], [.035,.055,.91,.98,.99,.99],
	[.95,.93,.53,.095,.055,.22], [.89,.72,.16,.23,.95,.98],
	[.26,.65,.94,.62,.06,.035], [.94,.73,.065,.065,.41,.64]
]
const BOWL := Vector3(0,.72,.13)
const BUCKET := Vector3(.32,.67,.26)
const BIN := Vector3(-.32,.67,.26)
const TOOLS := ["Clear","PVA","Activator","Foam"]
const JARS := [Vector3(-.33,.69,-.07),Vector3(-.24,.69,-.07),Vector3(.24,.69,-.07),Vector3(.34,.69,-.07)]

static func valid(r: Variant) -> bool:
	if not r is Dictionary: return false
	if r.has("dyes"):
		var drops = r.dyes
		if not drops is Array or drops.size() != DYES.size() or not drops.all(func(n): return n is int and n >= 0 and n <= 99): return false
	return r.size() == (5 if r.has("dyes") else 4) and r.get("id") is String and r.id.length() == 24 and r.id.is_valid_hex_number() and r.get("base") in ["Clear","PVA"] and r.get("foam") is bool and r.get("mix") is Array and r.mix.size() == 10 and r.mix.all(func(v): return v is int and v >= 0 and v <= 99)

static func group(parent: Node3D, title: String, at: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = title
	root.position = at
	parent.add_child(root)
	return root

static func ring(parent: Node3D, at: Vector3, radius: float, color: String, thickness := .005) -> MeshInstance3D:
	var rim := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius-thickness
	mesh.outer_radius = radius+thickness
	mesh.rings = 24
	mesh.ring_segments = 8
	rim.mesh = mesh
	rim.material_override = Art.material(color)
	rim.position = at
	parent.add_child(rim)
	return rim

static func lettering(parent: Node3D, words: String, at: Vector3, size: float) -> void:
	var label := Label3D.new()
	label.text = words
	label.font_size = 48
	label.pixel_size = size
	label.outline_size = 0
	label.modulate = Color("34334a")
	label.position = at
	parent.add_child(label)

static func shelf_pos(i: int) -> Vector3:
	return Vector3((i%5-2)*.145,.76+(.12 if i<5 else 0.0),-.28 if i<5 else -.14)

static func ingredient(parent: Node3D, at: Vector3, i: int, variant: int) -> Node3D:
	var root := group(parent,"Charm",at)
	if i < 6:
		Shoes.charm(root,Vector3.ZERO,i+1)
		root.scale = Vector3.ONE*.48
	else:
		var paint: String = [COLORS[i],"ffd08f","9ae5cd","ec9ac3"][variant%4]
		match i:
			6: Art.oval(root,Vector3.ZERO,Vector3(.021,.006,.006),paint)
			7: Art.oval(root,Vector3.ZERO,Vector3.ONE*.012,"f4dcf4")
			8: Art.disc(root,Vector3.ZERO,Vector3(.019,.004,.017),paint)
			9:
				var flake := Art.disc(root,Vector3.ZERO,Vector3(.008,.0012,.006),paint)
				var foil := Art.material(paint).duplicate() as StandardMaterial3D
				foil.metallic = .72
				foil.roughness = .13
				flake.material_override = foil
				flake.rotation.z = .22*(variant%3-1)
	return root

static func bucket(parent: Node3D, at: Vector3, recipe: Dictionary, lid := true) -> Node3D:
	var p := group(parent,"Bucket",at)
	var jar := Art.disc(p,Vector3.UP*.052,Vector3(.14,.052,.14),"a4dfd5")
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(.78,.97,.93,.26)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = .21
	jar.material_override = glass
	ring(p,Vector3.UP*.105,.068,"e8fff2")
	var handle := ring(p,Vector3.UP*.097,.071,"efbc80",.004)
	handle.rotation.x = PI/2
	group(handle,"Grip",Vector3.FORWARD*.071)
	handle.name = "Handle"
	if not recipe.is_empty():
		var contents := blob(p,Vector3.UP*.045,recipe)
		contents.scale *= .38
	if lid:
		var cap := Art.disc(p,Vector3.UP*.108,Vector3(.149,.008,.149),"ba9ccc")
		cap.name = "Lid"
	return p

# Revolve the lip and inside wall together so the glue remains visible at the bottom.
static func dish(parent: Node3D, at: Vector3, profile: Array, paint: String) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 48:
		var a := TAU*i/48.0
		var b := TAU*(i+1)/48.0
		for j in profile.size()-1:
			var low: Vector2 = profile[j]
			var high: Vector2 = profile[j+1]
			for point: Vector3 in [Vector3(low.x*cos(a),low.y,low.x*sin(a)),Vector3(high.x*cos(a),high.y,high.x*sin(a)),Vector3(high.x*cos(b),high.y,high.x*sin(b)),Vector3(low.x*cos(a),low.y,low.x*sin(a)),Vector3(high.x*cos(b),high.y,high.x*sin(b)),Vector3(low.x*cos(b),low.y,low.x*sin(b))]:
				surface.add_vertex(point)
	surface.generate_normals()
	var shell := MeshInstance3D.new()
	shell.mesh = surface.commit()
	var finish := Art.material(paint).duplicate() as StandardMaterial3D
	finish.cull_mode = BaseMaterial3D.CULL_DISABLED
	finish.roughness = .31
	shell.material_override = finish
	shell.position = at
	parent.add_child(shell)

static func bench(p: Node3D) -> void:
	for x in [-.32,.32]:
		for z in [-.27,.27]:
			Art.box(p,Vector3(x,.32,z),Vector3(.073,.64,.074),"589287")
	Art.clay_block(p,Vector3(0,.64,0),Vector3(.80,.065,.74),"e3bb8f")
	Art.clay_block(p,Vector3(0,.672,.13),Vector3(.48,.012,.37),"a6dace")
	Art.box(p,Vector3(0,.798,-.30),Vector3(.78,.16,.13),"bad7c9")
	Art.box(p,Vector3(0,.711,-.15),Vector3(.78,.076,.14),"e8dbc4")
	Art.clay_block(p,Vector3(0,.906,-.359),Vector3(.795,.36,.035),"719b91")
	lettering(p,"S L I M E    W O R K S H O P",Vector3(0,.995,-.337),.00063)
	for i in 10:
		var at := shelf_pos(i)
		dish(p,at,[Vector2(.046,-.032),Vector2(.060,.036),Vector2(.055,.038),Vector2(.048,-.020),Vector2(0,-.020)],"ecdbc9")
		Art.disc(p,at+Vector3.UP*.030,Vector3(.106,.002,.103),COLORS[i])
		for j in 3:
			ingredient(p,at+Vector3((j-1)*.029,.038,.013*cos(j)),i,j)
		lettering(p,NAMES[i],at+Vector3(0,.002,.061),.00030)
	for i in 4:
		var bottle := group(p,TOOLS[i],JARS[i])
		Art.oval(bottle,Vector3.UP*.068,Vector3(.072,.128,.072),["adcfcf","fff4e7","a4cde7","f1afd1"][i])
		Art.disc(bottle,Vector3.UP*.126,Vector3(.047,.012,.047),"847990")
		Art.oval(bottle,Vector3.UP*.146,Vector3(.022,.042,.022),"e8e1d7")
		Art.disc(bottle,Vector3.UP*.071,Vector3(.074,.015,.074),"f6ecd9")
		lettering(bottle,TOOLS[i],Vector3(0,.069,.038),.00026)
	dish(p,BOWL,[Vector2(.096,-.043),Vector2(.14,-.027),Vector2(.171,.023),Vector2(.166,.026),Vector2(.133,-.014),Vector2(.082,-.026),Vector2(0,-.026)],"cbaacb")
	ring(p,BOWL+Vector3.UP*.024,.168,"f5d8e4",.004)
	bucket(p,BUCKET,{},false)
	Art.box(p,BIN+Vector3.UP*.043,Vector3(.124,.094,.123),"859999")
	Art.box(p,BIN+Vector3.UP*.092,Vector3(.104,.006,.10),"465659")
	lettering(p,"BIN",BIN+Vector3(0,.05,.064),.00046)

static func blob(parent: Node3D, at: Vector3, recipe: Dictionary) -> Node3D:
	var p := group(parent,"Slime",at)
	var jelly := Art.oval(p,Vector3.ZERO,Vector3(.30,.082,.255),"cceee1")
	jelly.name = "Skin"
	var mat := ShaderMaterial.new()
	mat.shader = SlimeShader
	jelly.material_override = mat
	finish_material(p,recipe)
	for i in 10:
		for j in mini(recipe.mix[i],PORTIONS)*2:
			embed(p,recipe,i,j)
	return p

static func batch_tint(r: Dictionary) -> Color:
	var base := Color("faf2ea") if r.base == "PVA" else Color(.55,.91,.83,.58)
	if r.foam: base = base.lerp(Color("fff8ef"),.65)
	var drops: Array = r.get("dyes",[])
	var count := 0
	var depth := PackedFloat32Array([0,0,0,0,0,0])
	for i in drops.size():
		count += drops[i]
		for band in depth.size():
			depth[band] -= drops[i]*log(TRANSMISSION[i][band])
	if count == 0: return base
	var density := 1.0+.18*log(float(count))
	for band in depth.size():
		depth[band] = exp(-density*depth[band]/count)
	var dye := Color(.65*depth[4]+.35*depth[5],.75*depth[2]+.25*depth[3],.25*depth[0]+.75*depth[1],base.a)
	var scattering := (.18 if r.base == "PVA" else .04)+(.25 if r.foam else 0.0)
	return base.lerp(dye,(1.0-exp(-1.55*count))*(1.0-scattering))

static func finish_material(p: Node3D,r: Dictionary) -> void:
	var fluffy: bool = r.foam
	var color := batch_tint(r)
	var skin := p.get_node("Skin") as MeshInstance3D
	skin.scale.y = .12 if fluffy else .082
	skin.material_override.set_shader_parameter("glitter",minf(r.mix[9],PORTIONS)/PORTIONS)
	skin.material_override.set_shader_parameter("tint",color)
	skin.material_override.set_shader_parameter("fluffy",float(fluffy))

static func embed(p: Node3D, r: Dictionary, i: int, j: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([r.id,i,j])
	var a := rng.randf()*TAU
	var rad := sqrt(rng.randf())*.92
	var at := Vector3(.14*cos(a)*rad,(.063 if r.foam else .044)*sqrt(1-rad*rad),.12*sin(a)*rad)
	var bit := ingredient(p,at,i,j)
	bit.rotation.y = a
	bit.set_meta("rest",at)
	return bit
