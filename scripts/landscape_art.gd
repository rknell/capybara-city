extends RefCounted

const Art = preload("res://scripts/toy_art.gd")
const Facilities = preload("res://scripts/facilities.gd")
const ORANGE_TREE := "Orange tree"
const TREES := ["Tree","Cherry blossom","Pine tree",ORANGE_TREE]
const WILDFLOWER_PATCH := "Wildflower patch"
const BEDS := ["Daisy border","Lavender bed","Tulip planter",WILDFLOWER_PATCH]
const JOINED_BEDS := ["Daisy border","Lavender bed","Tulip planter","Raised bed"]
const PATH_EDGING := ["Rock edging","Flower edging","Grass edging"]
const LILY_PADS := "Lily pads"
const FOUNTAINS := ["Tiered fountain","Mosaic fountain","Lily fountain","Bamboo fountain"]
const HEDGE := "Clipped hedge"
const DECORATIONS := [HEDGE,"Birdhouse","Garden lantern","Capybara statue",Facilities.FERN]
const ROCKS := ["Sandstone boulder","Rose granite boulder","Grey river rock","Mossy boulder",
	"Pebble cluster","Twin boulders","Slate outcrop","Limestone stack"]
const SHRUBS := ["Olive shrub","Sage shrub","Juniper mound","Blueberry bush",
	"Pink azalea","Ivory azalea","Coral rose bush","Wild rose thicket"]
const WILDFLOWERS := ["Meadow daisies","Buttercups","Wild violets","Woodland anemones",
	"Pink cosmos","Bluebells","Wild lavender","White clover"]
const GRASSES := ["Meadow grass","Amber tussock","Blue fescue","Broadleaf fern","Maidenhair fern","Cattail clump"]
const MEADOW := WILDFLOWERS + [WILDFLOWER_PATCH]
const NATURAL := ROCKS + SHRUBS + WILDFLOWERS + GRASSES + PATH_EDGING + [LILY_PADS]
const ITEMS := TREES + BEDS + FOUNTAINS + DECORATIONS + NATURAL
const WATER := "78c5ce"
const SPLASH := "c5eef0"
static var meadow_meshes: Dictionary[Vector2i, ArrayMesh] = {}
static var flagstone_meshes: Dictionary[Vector2i, ArrayMesh] = {}
static var small_plant_parts: Array
static var meadow_paint := StandardMaterial3D.new()
static var meadow_preview := StandardMaterial3D.new()
static var turf_paint: StandardMaterial3D
static var foliage: ArrayMesh
static var pine_tier: ArrayMesh
static var blossom: ArrayMesh
static var wood := CylinderMesh.new()
static var round_mesh := CylinderMesh.new()
static var stone_bowl := CylinderMesh.new()
static var stone_rim := TorusMesh.new()
static var lily_pad: ArrayMesh
static var shore_rock: ArrayMesh
static var lantern_glass := StandardMaterial3D.new()
static var pond_water := ShaderMaterial.new()
static var falling_petal := SphereMesh.new()

static func _static_init() -> void:
	foliage = crown_mesh(false)
	pine_tier = crown_mesh(true)
	blossom = blossom_mesh()
	var seed := SphereMesh.new()
	seed.radial_segments = 6
	seed.rings = 2
	small_plant_parts = seed.get_mesh_arrays()
	meadow_paint.vertex_color_use_as_albedo = true
	meadow_preview.vertex_color_use_as_albedo = true
	meadow_preview.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	meadow_preview.albedo_color.a = .65
	turf_paint = Art.clay_material("ffffff").duplicate()
	turf_paint.vertex_color_use_as_albedo = true
	turf_paint.vertex_color_is_srgb = true
	turf_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wood.height = 1.0
	wood.top_radius = .29
	wood.radial_segments = 10
	wood.rings = 0
	round_mesh.height = 1.0
	round_mesh.radial_segments = 24
	round_mesh.rings = 0
	stone_bowl.radial_segments = 14
	stone_bowl.rings = 0
	stone_bowl.height = 1.0
	stone_bowl.bottom_radius = .43
	stone_rim.inner_radius = .308
	stone_rim.outer_radius = .373
	stone_rim.rings = 14
	stone_rim.ring_segments = 6
	pond_water.shader = preload("res://scripts/pond_water.gdshader")
	falling_petal.radius = .050
	falling_petal.height = .028
	falling_petal.radial_segments = 8
	falling_petal.rings = 4
	falling_petal.material = Art.material("e8a19d")
	lily_pad = build_lily_pad()
	shore_rock = build_shore_rock()
	lantern_glass.albedo_color = Color("f8d48c")
	lantern_glass.emission_enabled = true
	lantern_glass.emission = Color("ffcb76")
	lantern_glass.emission_energy_multiplier = .35

static func disc(n: Node3D, at: Vector3, size: Vector3, color: String) -> MeshInstance3D:
	return Art.piece(n,round_mesh,at,size,color)

static func crown_mesh(tapered: bool) -> ArrayMesh:
	var sphere := SphereMesh.new()
	sphere.radial_segments = 12
	sphere.rings = 5
	var arrays := sphere.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	for index: int in arrays[Mesh.ARRAY_INDEX]:
		var point := vertices[index]
		var angle := atan2(point.z,point.x)
		var contour := 1.0+.045*sin(7.0*angle+13.0*point.y)+.026*cos(3.0*angle-17.0*point.y)
		point = point.rotated(Vector3.UP,.12*cos(19.0*point.y))
		point.x *= contour
		point.z *= contour
		point.y += .018*(1.0-2.0*absf(point.y))*sin(5.0*angle+17.0*point.y)
		if tapered:
			var width := .84*(1.0-point.y)
			point = Vector3(point.x*width,point.y,point.z*width)
		mesh.add_vertex(point)
	mesh.generate_normals()
	return mesh.commit()

static func blossom_mesh() -> ArrayMesh:
	var sphere := SphereMesh.new()
	sphere.radial_segments = 10
	sphere.rings = 5
	var petals := SurfaceTool.new()
	petals.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		var angle := i*TAU/5
		var petal := Basis(Vector3.BACK,angle).scaled_local(Vector3(.49,.31,.21))
		var position := Vector3(.28,0,.04).rotated(Vector3.BACK,angle)
		petals.append_from(sphere,0,Transform3D(petal,position))
	petals.set_material(Art.material("ffc0ab"))
	var flower := petals.commit()
	var pollen := SurfaceTool.new()
	pollen.append_from(sphere,0,Transform3D(Basis.from_scale(Vector3(.27,.27,.22)),Vector3.BACK*.11))
	pollen.set_material(Art.material("f5d18b"))
	return pollen.commit(flower)

static func tree_limb(n: Node3D, start: Vector3, end: Vector3, width: float, color: String) -> void:
	var limb := Art.piece(n,wood,(start+end)*.5,Vector3.ONE,color)
	limb.quaternion = Quaternion(Vector3.UP,(end-start).normalized())
	limb.scale = Vector3(width,start.distance_to(end),width)

static func build_lily_pad() -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	for i in 11:
		var a := lerpf(.24,TAU-.24,float(i)/11.0)
		var b := lerpf(.24,TAU-.24,float(i+1)/11.0)
		var left := Vector3(.5*cos(a),.018,.42*sin(a))
		var right := Vector3(.5*cos(b),.018,.42*sin(b))
		mesh.add_vertex(Vector3.ZERO)
		mesh.add_vertex(left)
		mesh.add_vertex(right)
	mesh.generate_normals()
	return mesh.commit()

static func build_shore_rock() -> ArrayMesh:
	var outline := PackedVector2Array([
		Vector2(.49,.07), Vector2(.29,.42), Vector2(-.15,.49), Vector2(-.46,.25),
		Vector2(-.50,-.12), Vector2(-.20,-.47), Vector2(.24,-.40),
	])
	var belt_heights := [.03,-.10,.09,-.04,.12,-.08,.05]
	var base := PackedVector3Array()
	var belt := PackedVector3Array()
	var top := PackedVector3Array()
	for i in outline.size():
		var point := outline[i]
		base.append(Vector3(point.x*.86,-.50,point.y*.88))
		belt.append(Vector3(point.x,belt_heights[i],point.y))
		top.append(Vector3(point.x*.62-.07,.43+point.x*.18,point.y*.68+.03))
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	for i in outline.size():
		var next := (i+1)%outline.size()
		for vertex: Vector3 in [base[i],base[next],belt[next],base[i],belt[next],belt[i],
				belt[i],belt[next],top[next],belt[i],top[next],top[i]]:
			mesh.add_vertex(vertex)
	for i in range(1,outline.size()-1):
		for vertex: Vector3 in [top[0],top[i],top[i+1],base[0],base[i+1],base[i]]:
			mesh.add_vertex(vertex)
	mesh.generate_normals()
	return mesh.commit()

static func flagstone_mesh(profile: int, rounded_corner: int) -> ArrayMesh:
	var rim := PackedVector2Array()
	for corner in 4:
		var start := corner*PI/2
		var radius := .48 if corner == rounded_corner else .23+.04*posmod(corner+profile,3)
		var center := Vector2.from_angle(start+PI/4).sign()*(.5-radius)
		for segment in 6:
			var point := center+Vector2.from_angle(start+segment*PI/10)*radius
			rim.append(point.rotated(.026*sin(corner*1.8+segment*.35+profile)))
	var stone := SurfaceTool.new()
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	var heights := [-.5,-.28,.13,.5]
	var widths := [.86,1.0,1.0,.83]
	for tier in 3:
		for i in rim.size():
			var j := (i+1)%rim.size()
			var a: Vector3 = Vector3(rim[i].x,0,rim[i].y)*widths[tier]+Vector3.UP*heights[tier]
			var b: Vector3 = Vector3(rim[j].x,0,rim[j].y)*widths[tier]+Vector3.UP*heights[tier]
			var c: Vector3 = Vector3(rim[j].x,0,rim[j].y)*widths[tier+1]+Vector3.UP*heights[tier+1]
			var d: Vector3 = Vector3(rim[i].x,0,rim[i].y)*widths[tier+1]+Vector3.UP*heights[tier+1]
			for point: Vector3 in [a,b,c,a,c,d]:
				stone.add_vertex(point)
			if tier == 2:
				for point: Vector3 in [Vector3.UP*.5,d,c]:
					stone.add_vertex(point)
	stone.generate_normals()
	return stone.commit()

static func draw_flagstone(n: Node3D, at: Vector3, size: Vector3, color: String, profile: int, turn: float, corner: int) -> void:
	var key := Vector2i(profile,corner)
	if not flagstone_meshes.has(key):
		flagstone_meshes[key] = flagstone_mesh(profile,corner)
	var stone := Art.piece(n,flagstone_meshes[key],at,size,color)
	stone.material_override = Art.clay_material(color)
	stone.rotation.y = turn

static func soft_path_edge(n: Node3D, tile: Vector2i, sides: Dictionary, ghost: bool, rim := PackedVector3Array()) -> void:
	if rim.is_empty():
		for i in 24:
			var point := Vector2.from_angle(i*TAU/24)*.213
			rim.append(Vector3(point.x,0,point.y))
	var normals := PackedVector3Array()
	var grass_sides: Array[Vector2i] = []
	for i in rim.size():
		var next := rim[(i+1)%rim.size()]
		var segment := next-rim[i]
		var tangent := next-rim[posmod(i-1,rim.size())]
		normals.append(Vector3(tangent.z,0,-tangent.x).normalized())
		var side := Vector2i(int(signf(segment.z)),0) if absf(segment.z) > absf(segment.x) else Vector2i(0,-int(signf(segment.x)))
		grass_sides.append(side)
	var random := RandomNumberGenerator.new()
	random.seed = hash(Vector3i(tile.x,tile.y,937))
	var verge := SurfaceTool.new()
	verge.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sites := PackedVector3Array()
	for i in rim.size():
		var side := grass_sides[i]
		if not sides.has(side):
			continue
		var next := (i+1)%rim.size()
		var height: float = sides[side]
		for band in 2:
			for index: int in [0,3,1,0,2,3]:
				var end := i if index%2 == 0 else next
				var stripe := band+index/2
				var point := rim[end]
				var wave := sin(tile.x*2.37+tile.y*1.81+point.x*19.0+point.z*13.0)
				var offset: float = [-.023,.023,.105+wave*.024][stripe]
				point += normals[end]*offset
				point.y = height+[.038,.020,.003][stripe]
				var color := Color("879462").lerp(Color("6e7e52"),.5+wave*.33)
				var neighbor := posmod(i-1,rim.size()) if end == i else next
				color.a = (.57+wave*.12) if stripe == 1 and sides.has(grass_sides[neighbor]) else 0.0
				verge.set_color(color)
				verge.set_normal(Vector3.UP)
				verge.add_vertex(point)
		var site := rim[i].lerp(rim[next],.5)+(normals[i]+normals[next]).normalized()*.070
		site.y = height+.014
		sites.append(site)
	if sites.is_empty():
		return
	var edge := Node3D.new()
	edge.name = "TurfEdge"
	n.add_child(edge)
	var grass := Art.piece(edge,verge.commit(),Vector3.ZERO,Vector3.ONE,"ffffff")
	grass.name = "Grass"
	grass.material_override = turf_paint
	grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if random.randf() > .57:
		return
	var flowers := SurfaceTool.new()
	flowers.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := sites[random.randi_range(0,sites.size()-1)]
	var palette := [Color("efe1bb"),Color("d995a7"),Color("cdaec9")]
	var paint: Color = palette[random.randi_range(0,palette.size()-1)]
	var twist := random.randf_range(0,TAU)
	for i in random.randi_range(2,3):
		var angle := twist+i*TAU/3
		var bloom := at+Vector3(.036,0,0).rotated(Vector3.UP,angle)
		meadow_part(flowers,small_plant_parts,bloom-Vector3.UP*.008,Vector3(.064,.018,.035),angle,Color("788a51"))
		meadow_bloom(flowers,bloom,paint.lightened(i*.045),random.randf_range(.36,.55),angle,5)
	flowers.index()
	var blossoms := Art.piece(edge,flowers.commit(),Vector3.ZERO,Vector3.ONE,"ffffff")
	blossoms.name = "Blossoms"
	blossoms.material_override = meadow_preview if ghost else meadow_paint
	blossoms.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func meadow_steps(parent: Node3D, connections: Array, tile: Vector2i) -> void:
	var colors := ["cfb69b","dcc6a8","bfa98e","e2c7a7"]
	var shift := .043 if posmod(tile.x+tile.y,2) == 0 else -.043
	Art.piece(parent,shore_rock,Vector3(shift,-.019,0),Vector3(.36,.105,.33),colors[posmod(tile.x+tile.y,4)])
	var steps: Array = connections if not connections.is_empty() else [Vector2i.UP,Vector2i.DOWN]
	for step: Vector2i in steps:
		var along := Vector3(step.x,0,step.y)
		var stone := Art.piece(parent,shore_rock,along*.272+Vector3(shift,-.022,0),Vector3(.266,.103,.232),
			colors[posmod(tile.x*3+tile.y+step.x-step.y,colors.size())])
		stone.rotation.y = .58 * (step.x+step.y)
	if connections.size() == 1:
		var toward_grass: Vector2i = -connections[0]
		var tail := Vector3(toward_grass.x,0,toward_grass.y)
		Art.piece(parent,shore_rock,tail*.244+Vector3.UP*-.024,Vector3(.231,.075,.198),"c9b398")
		Art.piece(parent,shore_rock,tail*.35+Vector3(shift,-.039,0),Vector3(.124,.054,.101),"bba58b")

static func flower_verge(parent: Node3D, connections: Array, tile: Vector2i) -> void:
	var across := Vector3.FORWARD if connections.is_empty() or Vector2i.UP in connections or Vector2i.DOWN in connections else Vector3.RIGHT
	var along := Vector3(across.z,0,-across.x)
	var random := RandomNumberGenerator.new()
	random.seed = hash(tile)
	var flowers := SurfaceTool.new()
	flowers.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var offset := along*((i-2.5)*.119+random.randf_range(-.033,.033))+across*random.randf_range(-.083,.083)
		var leaves := Vector3(random.randf_range(.16,.24),random.randf_range(.10,.15),.16)
		meadow_part(flowers,small_plant_parts,offset-Vector3.UP*.030,leaves,random.randf_range(0,TAU),Color("859859"))
		if random.randf() < .70:
			var palette := ["f2c4a5","e3a8b1","f4e4c6","d8b6d1"]
			var bloom := offset+Vector3.UP*random.randf_range(.020,.052)
			meadow_bloom(flowers,bloom,Color(palette[random.randi_range(0,3)]),random.randf_range(.58,.88),random.randf_range(0,TAU),5)
	flowers.index()
	var bed := Art.piece(parent,flowers.commit(),Vector3.ZERO,Vector3.ONE,"ffffff")
	bed.name = "VergePlanting"
	bed.material_override = meadow_paint

static func draw_shore_rocks(n: Node3D, side: Vector2i, step: float, tile: Vector2i, warm: bool) -> void:
	var normal := Vector3(side.x,0,side.y)
	var along := Vector3(side.y,0,-side.x)
	var colors := ["b9a191","968477","a99180","aa9c8e"] if warm else ["aa9c8e","8d8479","b6a898","969086"]
	var widths := [.48,.30,.22]
	var heights := [.31,.19,.13]
	var depths := [.34,.26,.20]
	var first := posmod(hash(Vector3i(tile.x,tile.y,side.x+2*side.y)),3)
	var distance := -step*.5
	for i in 3:
		var profile := (first+i)%3
		var variation := posmod(hash(Vector4i(tile.x,tile.y,side.x+2*side.y,i)),12)
		var width: float = widths[profile]*step
		var at := normal*(step*.46+(variation-5)*.008)+along*(distance+width*.5)
		at.y = .045 if warm else .030
		var size := Vector3(width+.065,heights[profile]*(.85+variation*.03),depths[profile])
		var rock := Art.piece(n,shore_rock,at,size,colors[variation%colors.size()])
		rock.rotation = Vector3(.06,(PI*.5 if side.x != 0 else 0.0)+(variation-5)*.09,(variation-5)*.025)
		distance += width

static func draw_lilies(n: Node3D, at: Vector3, variety: int) -> void:
	var pad := Art.piece(n,lily_pad,at,Vector3(.34,.35,.34),"709457")
	pad.name = "LilyPad"
	pad.rotation.y = variety*1.23
	if variety != 1:
		Art.piece(n,lily_pad,at+Vector3(-.16,.003,.19),Vector3(.23,.35,.24),"8ba360").rotation.y = 1.25
	if variety == 3:
		Art.piece(n,lily_pad,at+Vector3(.17,.003,.16),Vector3(.26,.35,.25),"81a468").rotation.y = .7
	if variety >= 2:
		var flower := MeshInstance3D.new()
		flower.mesh = blossom
		flower.position = at+Vector3.UP*.028
		flower.rotation.x = -PI/2
		flower.scale = Vector3.ONE*.19
		n.add_child(flower)

static func pond_plants(n: Node3D, tile: Vector2i, shores: Array, height: float, automatic_pads: bool) -> void:
	var variety := posmod(tile.x+tile.y*3,5)
	if automatic_pads and (variety < 3 or shores.size() >= 3):
		draw_lilies(n,Vector3(.07,height+.010,-.05),variety%3)
	for side: Vector2i in shores:
		if posmod(tile.x+tile.y+side.x-side.y,3) != 0:
			continue
		var normal := Vector3(side.x,0,side.y)
		var along := Vector3(side.y,0,-side.x)
		for i in 4:
			var reed := Art.piece(n,foliage,normal*.305+along*(i-1.5)*.033+Vector3.UP*(.18+i%2*.055),
				Vector3(.052,.32+i%2*.13,.038),["7d8150","929553","687746","92915b"][i])
			reed.rotation_degrees = Vector3((i-1)*10, 23*i, (i-1.5)*9)

static func drifting_petals(parent: Node3D) -> void:
	var petals := CPUParticles3D.new()
	petals.name = "DriftingPetals"
	petals.mesh = falling_petal
	petals.amount = 6
	petals.lifetime = 4.8
	petals.preprocess = 3.0
	petals.position = Vector3(0,1.38,.19)
	petals.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	petals.emission_box_extents = Vector3(.49,.12,.29)
	petals.direction = Vector3(.54,-.72,.33)
	petals.spread = 22.0
	petals.gravity = Vector3(0,-.038,0)
	petals.initial_velocity_min = .10
	petals.initial_velocity_max = .24
	petals.angle_min = -100
	petals.angle_max = 100
	petals.angular_velocity_min = -52
	petals.angular_velocity_max = 64
	petals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(petals)

static func draw(n: Node3D, item: String, animate: bool) -> void:
	if item in NATURAL:
		draw_natural(n,item)
	elif item in TREES:
		draw_tree(n,item)
		if animate and item == "Cherry blossom":
			drifting_petals(n)
	elif item in BEDS:
		draw_bed(n,item)
	elif item in FOUNTAINS:
		draw_fountain(n,item,animate)
	else:
		draw_decoration(n,item,animate)

static func draw_natural(n: Node3D, item: String) -> void:
	if item in ROCKS:
		draw_natural_rocks(n,ROCKS.find(item))
	elif item in SHRUBS:
		draw_natural_shrub(n,SHRUBS.find(item))
	elif item in WILDFLOWERS:
		draw_wildflowers(n,WILDFLOWERS.find(item))
	else:
		draw_wild_grasses(n,GRASSES.find(item))

static func draw_natural_rocks(n: Node3D, style: int) -> void:
	var paint: String = ["b8a38c","b58b82","8e9791","8f9077","ad9f91","a0978c","7e898b","c7baa1"][style]
	var profiles := [
		[Vector3(.59,.41,.46)],[Vector3(.47,.36,.44)],[Vector3(.55,.24,.36)],[Vector3(.57,.37,.46)],
		[Vector3(.27,.15,.22),Vector3(.21,.13,.20),Vector3(.15,.09,.16),Vector3(.11,.07,.12)],
		[Vector3(.40,.30,.37),Vector3(.34,.23,.28)],
		[Vector3(.38,.32,.40),Vector3(.26,.23,.34),Vector3(.19,.13,.22)],
		[Vector3(.53,.16,.40),Vector3(.38,.14,.32),Vector3(.24,.11,.23)],
	]
	var locations := [Vector2(-.13,-.03),Vector2(.16,.06),Vector2(.00,-.19),Vector2(.09,.21)]
	var sizes: Array = profiles[style]
	var rise := 0.0
	for i in sizes.size():
		var size: Vector3 = sizes[i]
		var at: Vector2 = locations[i] if sizes.size() > 1 and style != 7 else Vector2(i*.023,-i*.02)
		var stone := Art.piece(n,shore_rock,Vector3(at.x,rise+size.y*.42,at.y),size,paint)
		stone.rotation.y = .17+style*.52+i*.43
		if style == 7:
			rise += size.y*.67
	if style == 3:
		Art.piece(n,foliage,Vector3(-.05,.286,-.035),Vector3(.32,.09,.29),"798653")
		Art.piece(n,foliage,Vector3(.075,.25,.055),Vector3(.23,.09,.20),"8a9760")

static func draw_natural_shrub(n: Node3D, style: int) -> void:
	var leaves: String = ["788551","8c9c79","557660","657b56","627a50","718257","768457","7b895c"][style]
	var bloom: String = ["","","","7d829e","dd929b","f3dac2","ce8174","e8a4a0"][style]
	var crown_height: float = [.36,.25,.43,.36,.33,.31,.38,.30][style]
	var count: int = [5,4,6,5,5,4,6,6][style]
	for i in count:
		var angle := i*TAU/count
		var offset := Vector3(cos(angle),0,sin(angle))*(.105+i%2*.055)
		var height := crown_height*(.65+i%3*.16)
		var size := Vector3(.30-i%2*.02,height,.28)
		Art.piece(n,foliage,offset+Vector3.UP*height*.49,size,leaves).rotation.y = angle
		if not bloom.is_empty():
			var at := offset*1.35+Vector3.UP*height*.91
			if style == 3:
				for berry in 3:
					Art.piece(n,foliage,at+Vector3(.027*berry,.015*(berry%2),0),Vector3.ONE*.045,bloom)
			else:
				natural_flower(n,at,.118,angle,bloom)

static func natural_flower(n: Node3D, at: Vector3, width: float, angle: float, paint: String) -> void:
	for petal in 5:
		var pose := angle+petal*TAU/5
		var offset := Vector3(cos(pose),.12,sin(pose))*width*.30
		var flower := Art.piece(n,foliage,at+offset,Vector3(width*.49,width*.20,width*.32),paint)
		flower.rotation.y = -pose
	Art.piece(n,foliage,at+Vector3.UP*width*.13,Vector3(width*.26,width*.20,width*.26),"e5bc75")

static func meadow(n: Node3D, tile: Vector2i, style: int, open: Array, ghost: bool) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = hash(tile)
	var transforms: Array[Transform3D] = []
	var colors := PackedColorArray()
	var variant := random.randi_range(0,2) if style >= 0 else 0
	var corners := [Vector2i(1,1),Vector2i(1,-1),Vector2i(-1,1),Vector2i(-1,-1)]
	for x in 5:
		for z in 5:
			var point := Vector2(x-2,z-2)*.16 + Vector2(random.randf_range(-.065,.065),random.randf_range(-.065,.065))
			var edge := .4
			for offset: Vector2i in open:
				var nearest := point.clamp(Vector2(offset)*.8-Vector2.ONE*.4,Vector2(offset)*.8+Vector2.ONE*.4)
				edge = minf(edge,point.distance_to(nearest))
			for side: Vector2i in corners:
				if Vector2i(side.x,0) in open and Vector2i(0,side.y) in open:
					var radius := .69 if -side not in open else .38
					var corner := (point*Vector2(side)-Vector2.ONE*(.4-radius)).max(Vector2.ZERO)
					edge = minf(edge,radius-corner.length())
			var thickness := smoothstep(.025,.275,edge)
			var chance := random.randf()
			var width := random.randf_range(.68,1.31)*lerpf(.51,1.0,thickness)
			var height := width*random.randf_range(.57,1.24)
			var turn := random.randf_range(0,TAU)
			var tilt := random.randf_range(-.26,.26)
			var tint := Color(random.randf_range(.86,1.0),random.randf_range(.85,1.0),random.randf_range(.82,1.0))
			if edge < .0 or chance > lerpf(.16,1.0,thickness):
				continue
			var basis := (Basis(Vector3.UP,turn)*Basis(Vector3.BACK,tilt)).scaled_local(Vector3(width,height,width))
			transforms.append(Transform3D(basis,Vector3(point.x,.018 if style < 0 else 0.0,point.y)))
			colors.append(tint)
	if transforms.is_empty():
		return
	var key := Vector2i(style,variant)
	if not meadow_meshes.has(key):
		meadow_meshes[key] = meadow_plant(style,variant)
	var plants := MultiMesh.new()
	plants.transform_format = MultiMesh.TRANSFORM_3D
	plants.use_colors = true
	plants.mesh = meadow_meshes[key]
	plants.instance_count = transforms.size()
	for index in transforms.size():
		plants.set_instance_transform(index,transforms[index])
		plants.set_instance_color(index,colors[index])
	var group := MultiMeshInstance3D.new()
	group.name = "MeadowPlants"
	group.multimesh = plants
	group.material_override = meadow_preview if ghost else meadow_paint
	group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(group)

static func meadow_plant(style: int, variant: int) -> ArrayMesh:
	var height: float = [.21,.17,.14,.22,.29,.26,.33,.16,.23][style] if style >= 0 else .23
	var arrays := small_plant_parts
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	if style < 0:
		for blade in 5:
			var angle := blade*2.4
			var at := Vector3(.041,height*(.31+blade%3*.09),0).rotated(Vector3.UP,angle)
			meadow_part(surface,arrays,at,Vector3(.029,at.y*2.1,.015),angle,Color(["91a95a","728b4d","a3ae61"][blade%3]),-.44)
		surface.index()
		return surface.commit()
	var paint := Color(["fff1d5","f1ca58","ab9ad5","f4dfd7","e49bac","8ca9dc","b7a2d6","eee9d7","df9caf"][style])
	if style == MEADOW.size()-1:
		paint = Color(["e7a2ad","e9cf91","c9aece"][variant])
	else:
		paint = paint.lerp(Color(["ebbaa8","fff0d7","ceb9d9"][variant]),.16)
	meadow_part(surface,arrays,Vector3.UP*height*.46,Vector3(.024,height,.023),0,Color("668348"))
	for leaf in 4:
		var angle := leaf*2.4+variant*.34
		var blade := Vector3(.043,.025+height*(leaf%3)*.14,0).rotated(Vector3.UP,angle)
		var size := Vector3(.128-leaf*.010,.053,.063)*(1.0+.08*variant)
		meadow_part(surface,arrays,blade,size,angle,Color(["8eaa59","719648","a0ac5f","859953"][leaf]),.30)
	if style in [5,6]:
		for bud in 4:
			var angle := bud*2.4
			meadow_part(surface,arrays,Vector3(.021,height-bud*.031,0).rotated(Vector3.UP,angle),
				Vector3(.073,.069,.064),angle,paint.lightened(bud*.065))
	else:
		var petals := 6 if variant == 1 and style in [0,3,4,7,8] else 5
		meadow_bloom(surface,Vector3.UP*height,paint,1.0+variant*.075,variant*.65,petals)
		if variant == 2 and style in [0,2,4,8]:
			var bud := Vector3(-.058,height*.54,.009)
			meadow_part(surface,arrays,bud*.5,Vector3(.018,bud.length(),.018),PI,Color("75894d"),.30)
			meadow_bloom(surface,bud,paint.lightened(.10),.56,1.5,5)
	surface.index()
	return surface.commit()

static func meadow_bloom(surface: SurfaceTool, at: Vector3, paint: Color, size: float, twist: float, petals: int) -> void:
	for petal in petals:
		var angle := twist+petal*TAU/petals
		var offset := Vector3(.043+sin(angle*3)*.006,.004*cos(angle),0).rotated(Vector3.UP,angle)*size
		meadow_part(surface,small_plant_parts,at+offset,Vector3(.100,.045,.064)*size,angle,paint.lightened(petal*.023),-.15)
	meadow_part(surface,small_plant_parts,at+Vector3.UP*.012*size,Vector3(.057,.042,.060)*size,twist,Color("e5b971"))

static func meadow_part(surface: SurfaceTool, arrays: Array, at: Vector3, size: Vector3, angle: float, paint: Color, lean := 0.0) -> void:
	var pose := Basis(Vector3.UP,angle)*Basis(Vector3.BACK,lean)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for index: int in arrays[Mesh.ARRAY_INDEX]:
		surface.set_color(paint)
		surface.set_normal((pose*(normals[index]/size)).normalized())
		surface.add_vertex(at+pose*(points[index]*size))

static func draw_path_edging(n: Node3D, style: String, cell: Vector2i, sides: Array) -> void:
	var random := RandomNumberGenerator.new()
	for side: Vector2i in sides:
		random.seed = hash(Vector3i(cell.x,cell.y,side.x+2*side.y))
		var along := Vector3(side.y,0,-side.x)
		var normal := Vector3(side.x,0,side.y)
		for i in 6:
			var variation := posmod(hash(Vector4i(cell.x,cell.y,i,side.x+2*side.y)),11)
			var at := normal*(.335+(variation-5)*.006)+along*((i-2.5)*.132)
			match style:
				"Rock edging":
					var stone := Art.piece(n,shore_rock,at+Vector3.UP*.025,Vector3(.139,.075+variation*.005,.114),
						["ada18e","b6aa98","a09585"][variation%3])
					stone.rotation.y = (PI/2 if side.x != 0 else 0.0)+variation*.045
				"Flower edging":
					at += along*random.randf_range(-.036,.036)+normal*random.randf_range(-.026,.035)
					var leaves := Vector3(random.randf_range(.13,.21),random.randf_range(.068,.101),.125)
					Art.piece(n,foliage,at+Vector3.UP*.035,leaves,"809757").rotation.y = random.randf_range(0,TAU)
					if random.randf() < .78 or i == 2:
						var color: String = ["f2c8a4","e4a2ad","f5debc","d9b9d3"][random.randi_range(0,3)]
						natural_flower(n,at+Vector3.UP*random.randf_range(.084,.134),random.randf_range(.089,.149),
							random.randf_range(0,TAU),color)
				"Grass edging":
					for blade in 3:
						var base := at+along*(blade-1)*.027
						var tip := base+Vector3.UP*(.065+variation*.007)+normal*(blade-1)*.030
						var leaf := Art.piece(n,foliage,(base+tip)*.5,Vector3(.029,base.distance_to(tip),.023),
							["809550","91a563","728c4e"][blade])
						leaf.quaternion = Quaternion(Vector3.UP,(tip-base).normalized())

static func draw_wildflowers(n: Node3D, style: int) -> void:
	var paint: String = ["fae7cf","edc660","aaa0c8","f0ddd0","df9aa6","859cc8","a794bc","e8ded0"][style]
	var height: float = [.22,.17,.13,.20,.32,.29,.37,.15][style]
	var leaves := "798a55"
	for i: int in [5,6,5,4,5,5,7,7][style]:
		var angle := i*2.40
		var at := Vector3(cos(angle),0,sin(angle))*(.055+.032*i)
		var top := at+Vector3.UP*height*(.72+i%3*.14)
		tree_limb(n,at,top,.018,leaves)
		var leaf := Art.piece(n,foliage,at+Vector3(.044,.05,0),Vector3(.14,.041,.067),leaves)
		leaf.rotation.y = angle
		if style in [5,6]:
			for bud in 3:
				var offset := Vector3(cos(angle+bud*2.4)*.026,-bud*.036,sin(angle+bud*2.4)*.026)
				Art.piece(n,foliage,top+offset,Vector3(.073,.084,.069),paint)
		else:
			natural_flower(n,top,.109+(i%3)*.018,angle,paint)

static func draw_wild_grasses(n: Node3D, style: int) -> void:
	var paint: String = ["8f9b5f","afa26a","7f9b98","74894e","8b9c60","82925d"][style]
	var tall: float = [.29,.40,.23,.30,.35,.49][style]
	for i: int in [7,8,9,5,6,5][style]:
		var angle := i*2.40
		var out := Vector3(cos(angle),0,sin(angle))
		var height := tall*(.62+i%3*.17)
		var fern := style in [3,4]
		var start := out*.028
		var end := out*(.23 if fern else .13)+Vector3.UP*height
		var blade := Art.piece(n,foliage,start.lerp(end,.54),
			Vector3(.057 if fern else .069,start.distance_to(end),.041),paint)
		blade.quaternion = Quaternion(Vector3.UP,(end-start).normalized())
		if fern:
			var across := Vector3.UP.cross(out)
			for leaflet in 4:
				var width := .105-.014*leaflet
				var stem := start.lerp(end,.30+leaflet*.17)
				for side: int in [-1,1]:
					var leaflet_at := stem+across*side*width*.4
					Art.piece(n,foliage,leaflet_at,Vector3(width,.037,.060),paint).rotation.y = -angle+side*.45
		elif style in [1,5] and i%2 == 0:
			Art.piece(n,foliage,end,Vector3(.046,.116,.049),"a5915d" if style == 1 else "926d50")

static func draw_tree(n: Node3D, item: String) -> void:
	var bark := "9d674b"
	for root: Vector3 in [Vector3(-.22,.014,.13),Vector3(.19,.012,.10),Vector3(.01,.012,-.19)]:
		tree_limb(n,Vector3.UP*.13,root,.14,bark)
	if item == "Pine tree":
		tree_limb(n,Vector3.ZERO,Vector3.UP*.62,.28,bark)
		for tier in 3:
			var width := 1.20-tier*.23
			var bough := Art.piece(n,pine_tier,Vector3(0,.67+tier*.38,0),Vector3(width,.71,width),["4c765a","5e8964","759a69"][tier])
			bough.rotation.y = tier*.25
		return
	var crown: Array[Vector3]
	var sizes: Array[Vector3]
	var colors: Array[String]
	match item:
		"Tree":
			crown = [Vector3(-.32,1.12,.08),Vector3(.29,1.20,.14),Vector3(0,1.47,0),Vector3(.05,1.22,-.29)]
			sizes = [Vector3(.75,.65,.72),Vector3(.70,.67,.69),Vector3(.86,.65,.74),Vector3(.75,.66,.68)]
			colors = ["769259","819e62","9ab374","698955"]
		"Cherry blossom":
			crown = [Vector3(-.44,1.18,.05),Vector3(.40,1.32,-.03),Vector3(-.05,1.60,-.11),
				Vector3(-.19,1.35,.28),Vector3(.32,1.12,.25),Vector3(-.25,1.22,-.35)]
			sizes = [Vector3(.65,.55,.60),Vector3(.76,.62,.76),Vector3(.83,.61,.75),
				Vector3(.74,.53,.63),Vector3(.55,.43,.54),Vector3(.69,.51,.58)]
			colors = ["d98183","e88f91","f2a6a3","ed9999","dc8485","d88489"]
		ORANGE_TREE:
			crown = [Vector3(-.28,1.17,.04),Vector3(.25,1.12,.17),Vector3(.17,1.37,-.12),
				Vector3(-.08,1.22,-.26),Vector3(-.05,1.22,.18)]
			sizes = [Vector3(.65,.58,.71),Vector3(.67,.59,.61),Vector3(.73,.58,.68),
				Vector3(.64,.57,.57),Vector3(.71,.63,.65)]
			colors = ["749355","829d58","91ab68","647f4e","7e9a5b"]
	var trunk_top := crown[2]+Vector3(-.10,0,0)
	tree_limb(n,Vector3.ZERO,trunk_top,.30,bark)
	tree_limb(n,trunk_top*.39,crown[0],.17,bark)
	tree_limb(n,trunk_top*.48,crown[1],.16,bark)
	tree_limb(n,trunk_top*.52,crown[3],.13,bark)
	for i in crown.size():
		var clump := Art.piece(n,foliage,crown[i],sizes[i],colors[i])
		clump.rotation.y = i*.49
	if item == "Cherry blossom":
		var directions := [Vector3(-.65,.35,.68),Vector3(.55,.36,-.75),Vector3(.29,.68,.67),
			Vector3(-.16,.34,.94),Vector3(.41,.25,.88),Vector3(-.40,.40,-.82)]
		for i in crown.size():
			var outward: Vector3 = directions[i].normalized()
			var bloom := MeshInstance3D.new()
			bloom.mesh = blossom
			bloom.basis = Basis.looking_at(-outward).scaled_local(Vector3.ONE*(.24-i%3*.025))
			bloom.position = crown[i]+outward*sizes[i]*.50
			n.add_child(bloom)
	elif item == ORANGE_TREE:
		for fruit: Vector3 in [Vector3(-.44,1.24,.26),Vector3(-.19,1.05,.44),Vector3(.32,1.10,.44),
				Vector3(.50,1.32,-.11),Vector3(.10,1.52,.14),Vector3(-.22,1.28,-.49)]:
			Art.oval(n,fruit,Vector3(.15,.145,.15),"eea052")

static func joined_planter(n: Node3D, connections: Array, height: float, wall: String, trim: String,
		span := .4, origin := Vector3.ZERO) -> void:
	var inset := span-.06
	var north := -span if connections[0] else -inset
	var east := span if connections[1] else inset
	var south := span if connections[2] else inset
	var west := -span if connections[3] else -inset
	var middle := origin+Vector3((west+east)*.5,0,(north+south)*.5)
	var width := east-west
	var depth := south-north
	Art.box(n,middle+Vector3.UP*(height*.5-.018),Vector3(width,height+.036,depth),wall)
	var rim := .066
	var soil_west := rim if not connections[3] else 0.0
	var soil_east := rim if not connections[1] else 0.0
	var soil_north := rim if not connections[0] else 0.0
	var soil_south := rim if not connections[2] else 0.0
	var soil := middle+Vector3((soil_west-soil_east)*.5,height+.007,(soil_north-soil_south)*.5)
	Art.box(n,soil,Vector3(width-soil_west-soil_east,.016,depth-soil_north-soil_south),"725648")
	for side in 4:
		if connections[side]:
			continue
		var at: Vector3 = [Vector3(middle.x,height,origin.z+north+rim*.5),Vector3(origin.x+east-rim*.5,height,middle.z),
			Vector3(middle.x,height,origin.z+south-rim*.5),Vector3(origin.x+west+rim*.5,height,middle.z)][side]
		var size := Vector3(width,.064,rim) if side%2 == 0 else Vector3(rim,.063,depth)
		Art.box(n,at,size,trim)

static func draw_bed(n: Node3D, item: String, connections := []) -> void:
	var height := .09
	if item == "Raised bed":
		joined_planter(n,connections if not connections.is_empty() else [false,false,false,false],.30,"ac7e61","c69673")
		return
	if connections.has(true):
		var style := BEDS.find(item)
		height = [.095,.18,.20][style]
		var wall: String = ["8c7362","c68568","bd8965"][style]
		var trim: String = ["d4c5b2","de9e7d","dea775"][style]
		joined_planter(n,connections,height,wall,trim)
	else:
		match item:
			"Daisy border":
				Art.box(n,Vector3(0,.025,0),Vector3(.69,.075,.46),"77604f")
				for side in [-1,1]:
					for index in range(-2,3):
						Art.oval(n,Vector3(index*.135,.055,side*.23),Vector3(.15,.12,.13),"d4c5b2")
			"Lavender bed":
				height = .18
				disc(n,Vector3(0,.063,0),Vector3(.68,.18,.65),"c68568")
				disc(n,Vector3(0,.155,0),Vector3(.70,.055,.67),"de9e7d")
				disc(n,Vector3(0,.183,0),Vector3(.62,.012,.59),"725648")
			"Tulip planter":
				height = .20
				Art.box(n,Vector3(0,.085,0),Vector3(.72,.22,.57),"bd8965")
				Art.box(n,Vector3(0,.198,0),Vector3(.63,.012,.48),"725648")
				for side in [-1,1]:
					Art.box(n,Vector3(0,.19,side*.26),Vector3(.74,.048,.06),"dea775")
	var spots := [Vector2(-.23,.10),Vector2(-.14,-.13),Vector2(.02,.13),Vector2(.07,-.16),Vector2(.22,.06)]
	for side in connections.size():
		if connections[side]:
			var angle := side*PI/2
			spots.append(Vector2(0,-.32).rotated(angle))
	for i in spots.size():
		var base := Vector3(spots[i].x,height,spots[i].y)
		var stem := .11+(i%3)*.04
		disc(n,base+Vector3.UP*(stem/2),Vector3(.026,stem,.026),"5a874e")
		var leaf := Art.oval(n,base+Vector3(.035,stem*.38,0),Vector3(.10,.035,.047),"81a961")
		leaf.rotation.z = .55
		var bloom := base+Vector3.UP*stem
		match item:
			"Lavender bed":
				Art.oval(n,bloom+Vector3.UP*.035,Vector3(.068,.16,.073),["a68ac9","8d74b6"][i%2])
			"Tulip planter":
				Art.oval(n,bloom+Vector3.UP*.035,Vector3(.105,.10,.095),["d67580","e9a456","edb0ba"][i%3])
			_:
				var petals: String = "fff5dd" if item == "Daisy border" else ["e692af","d3ade0","f5d47b"][i%3]
				for petal in 4:
					var offset := Vector3(.043,0,0).rotated(Vector3.UP,petal*PI/2)
					Art.oval(n,bloom+offset,Vector3(.064,.025,.064),petals)
				Art.oval(n,bloom+Vector3.UP*.012,Vector3(.047,.031,.047),"e6ac53")

static func draw_fountain(n: Node3D, item: String, animate: bool) -> void:
	var stone := "d8c5ae"
	var spout := Vector3(0,.35,0)
	match item:
		"Tiered fountain":
			basin(n,Vector3(0,.09,0),.74,stone)
			disc(n,Vector3(0,.32,0),Vector3(.17,.39,.17),"bdab9d")
			basin(n,Vector3(0,.51,0),.43,stone)
			disc(n,Vector3(0,.65,0),Vector3(.11,.19,.11),stone)
			Art.oval(n,Vector3(0,.75,0),Vector3(.13,.10,.13),stone)
			spout.y = .79
			for side in [-1,1]:
				waterfall(n,Vector3(side*.19,.40,0),.42,animate)
		"Mosaic fountain":
			Art.box(n,Vector3(0,.072,0),Vector3(.72,.19,.72),"91babc")
			Art.box(n,Vector3(0,.171,0),Vector3(.63,.020,.63),WATER)
			for side in [-1,1]:
				Art.box(n,Vector3(0,.179,side*.34),Vector3(.74,.065,.063),"46868f")
				Art.box(n,Vector3(side*.34,.179,0),Vector3(.063,.065,.62),"46868f")
				for x in range(-2,3):
					Art.box(n,Vector3(x*.13,.116,side*.365),Vector3(.088,.063,.02),["f3dbb6","729bba"][posmod(x,2)])
			disc(n,Vector3(0,.22,0),Vector3(.18,.09,.18),"e9d7bd")
			spout.y = .27
		"Lily fountain":
			Art.piece(n,stone_bowl,Vector3.UP*.045,Vector3(.58,.09,.58),"ab9c8c")
			Art.piece(n,stone_bowl,Vector3.UP*.104,Vector3(.72,.15,.72),"c1b6a1")
			disc(n,Vector3.UP*.181,Vector3(.654,.014,.654),"7dbec0")
			Art.piece(n,stone_rim,Vector3.UP*.192,Vector3(1.0,.83,1.0),"d5c9b0")
			for i in 3:
				var at: Vector3 = [Vector3(-.16,.195,.083),Vector3(.18,.195,.075),Vector3(.045,.196,-.166)][i]
				var size: float = [.26,.205,.188][i]
				Art.piece(n,lily_pad,at,Vector3(size,1.0,size),["749763","86a768","648b63"][i]).rotation.y = i*2.4
			var flower := Vector3(-.105,.235,.023)
			for row in 2:
				for petal in 6:
					var angle := (petal+row*.5)*TAU/6
					var offset := Vector3(.086-row*.031,row*.035,0).rotated(Vector3.UP,angle)
					var leaf := Art.piece(n,foliage,flower+offset,Vector3(.172-row*.044,.064,.112-row*.035),["df8fa1","f4b6b4"][row])
					leaf.basis = Basis(Vector3.UP,angle)*Basis(Vector3.BACK,.31+row*.38)*Basis.from_scale(leaf.scale)
			Art.oval(n,flower+Vector3.UP*.056,Vector3(.058,.045,.058),"edbd6a")
			spout = Vector3(.12,.212,-.085)
		"Bamboo fountain":
			basin(n,Vector3(0,.09,.055),.67,"9d9994")
			for side in [-1,1]:
				disc(n,Vector3(side*.19,.31,-.20),Vector3(.092,.58,.092),"83985d")
				disc(n,Vector3(side*.19,.45,-.20),Vector3(.104,.03,.104),"a3b578")
			var beam := disc(n,Vector3(0,.53,-.20),Vector3(.09,.47,.09),"9aad6b")
			beam.rotation.z = PI/2
			var pipe := disc(n,Vector3(0,.52,-.08),Vector3(.10,.33,.10),"a3b578")
			pipe.rotation.x = PI*.57
			waterfall(n,Vector3(0,.32,.08),.30,animate)
			return
	Art.oval(n,spout+Vector3.UP*.07,Vector3(.046,.16,.046),SPLASH)
	var drop := Art.oval(n,spout+Vector3.UP*.18,Vector3(.043,.061,.043),SPLASH)
	if animate:
		var splash := n.create_tween().set_loops()
		splash.tween_property(drop,"position:y",spout.y+.25,.30).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		splash.tween_property(drop,"position:y",spout.y+.13,.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

static func basin(n: Node3D, at: Vector3, width: float, stone: String) -> void:
	disc(n,at,Vector3(width,.19,width),stone)
	disc(n,at+Vector3.UP*.096,Vector3(width*.86,.02,width*.86),WATER)
	Art.oval(n,at+Vector3(.10,.11,.06),Vector3(width*.27,.008,.035),SPLASH)

static func waterfall(n: Node3D, at: Vector3, height: float, animate: bool) -> void:
	Art.oval(n,at,Vector3(.026,height,.026),WATER)
	var drop := Art.oval(n,at+Vector3.UP*.04,Vector3(.034,.065,.034),SPLASH)
	if animate:
		var flow := n.create_tween().set_loops()
		flow.tween_property(drop,"position:y",at.y+height*.34,0)
		flow.tween_property(drop,"position:y",at.y-height*.34,.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

static func draw_hedge(n: Node3D, step: float, connections: Array) -> void:
	if not connections.has(true):
		Art.piece(n,foliage,Vector3(0,.130,0),Vector3(.79,.27,.37),"668b5d")
		for i in 3:
			var clump := Art.piece(n,foliage,Vector3((i-1)*.245,.229+i%2*.031,0),Vector3(.32,.34,.41),["77995f","8aa66b","799d65"][i])
			clump.rotation.y = i*.32
		return
	var half_width := .165
	var reach := step/2-half_width
	Art.piece(n,foliage,Vector3(0,.130,0),Vector3(.39,.27,.39),"668b5d")
	Art.piece(n,foliage,Vector3(0,.239,0),Vector3(.43,.35,.43),"87a36a")
	for side in connections.size():
		if connections[side]:
			var angle := -side*PI/2
			var direction := Vector3.FORWARD.rotated(Vector3.UP,angle)
			var base := Vector3.UP*.128+direction*(half_width+reach/2)
			Art.piece(n,foliage,base,Vector3(.35,.25,reach+.09),"668b5d").rotation.y = angle
			Art.piece(n,foliage,Vector3.UP*(.225+side%2*.02)+direction*(step*.31),Vector3(.40,.33,step*.69),"779963").rotation.y = angle

static func draw_decoration(n: Node3D, item: String, animate: bool) -> void:
	match item:
		Facilities.FERN:
			draw_fern(n)
		"Birdhouse":
			Art.box(n,Vector3(0,.32,0),Vector3(.09,.70,.09),"b18b69")
			Art.box(n,Vector3(0,.69,0),Vector3(.34,.34,.31),"e4b16c")
			for side in [-1,1]:
				var roof := Art.box(n,Vector3(side*.112,.875,0),Vector3(.29,.064,.39),"b86561")
				roof.rotation.z = -side*.49
			Art.oval(n,Vector3(0,.74,.158),Vector3(.111,.118,.022),"644f45")
			Art.box(n,Vector3(0,.63,.19),Vector3(.038,.035,.12),"b18b69")
		"Garden lantern":
			disc(n,Vector3(0,.045,0),Vector3(.30,.18,.30),"62736b")
			disc(n,Vector3(0,.30,0),Vector3(.068,.57,.068),"62736b")
			var glass := Art.box(n,Vector3(0,.66,0),Vector3(.22,.28,.22),"f8d48c")
			glass.name = "LampGlass"
			glass.material_override = lantern_glass.duplicate() if animate else lantern_glass
			for x in [-.11,.11]:
				for z in [-.11,.11]:
					Art.box(n,Vector3(x,.66,z),Vector3(.031,.31,.031),"596962")
			for y in [.51,.82]:
				disc(n,Vector3(0,y,0),Vector3(.34,.071,.34),"596962")
			Art.oval(n,Vector3(0,.87,0),Vector3(.16,.10,.16),"6f8278")
			if animate:
				var light := OmniLight3D.new()
				light.name = "ExteriorGlow"
				light.position = Vector3.UP*.67
				light.light_color = Color("ffcb87")
				light.light_energy = .62
				light.omni_range = 1.75
				n.add_child(light)
		"Capybara statue":
			Art.piece(n,stone_bowl,Vector3.UP*.055,Vector3(.64,.11,.60),"ae9f8c")
			Art.piece(n,stone_bowl,Vector3.UP*.113,Vector3(.61,.070,.57),"c7b7a0")
			for x: float in [-.118,.118]:
				Art.piece(n,foliage,Vector3(x,.207,.147),Vector3(.164,.137,.24),"c6af91")
				Art.piece(n,foliage,Vector3(x,.620,.049),Vector3(.101,.128,.083),"c6aa8c")
				Art.oval(n,Vector3(x,.628,.083),Vector3(.050,.056,.013),"ae9479")
				Art.oval(n,Vector3(x,.511,.244),Vector3(.034,.032,.020),"8c7969")
			Art.piece(n,foliage,Vector3(0,.321,-.051),Vector3(.46,.357,.49),"c4ad90")
			Art.piece(n,foliage,Vector3(0,.490,.105),Vector3(.372,.330,.37),"d0b99b")
			Art.piece(n,foliage,Vector3(0,.431,.247),Vector3(.317,.190,.192),"bba386")
			Art.oval(n,Vector3(0,.460,.338),Vector3(.073,.030,.019),"927b65")
			for petal in 5:
				var angle := petal*TAU/5.0
				var offset := Vector3(.027,0,0).rotated(Vector3.BACK,angle)
				Art.oval(n,Vector3(0,.104,.295)+offset,Vector3(.034,.020,.011),"a28d77").rotation.z = angle
			Art.oval(n,Vector3(0,.104,.301),Vector3(.024,.022,.012),"dfcbb0")

static func draw_fern(n: Node3D) -> void:
	disc(n,Vector3(0,.12,0),Vector3(.34,.25,.34),"ad6f59")
	disc(n,Vector3(0,.24,0),Vector3(.39,.065,.39),"d48f6d")
	disc(n,Vector3(0,.276,0),Vector3(.32,.012,.32),"645041")
	for i in 6:
		var angle := i*TAU/6
		var outward := Vector3.RIGHT.rotated(Vector3.UP,angle)
		var across := outward.cross(Vector3.UP)
		var peak := .22+(i%2)*.065
		var previous := Vector3.UP*.27
		for segment in range(1,6):
			var t := segment/5.0
			var point := outward*(.35*t)+Vector3.UP*(.27+peak*sin(t*2.2))
			var stem := Art.oval(n,previous.lerp(point,.5),Vector3(.022,.018,previous.distance_to(point)+.02),"5c874b")
			stem.rotation = Basis.looking_at(point-previous).get_euler()
			previous = point
			var width := .18-.11*t
			for side in [-1,1]:
				var tip: Vector3 = (across*side+outward*.56).normalized()
				var leaf := Art.oval(n,point+tip*width*.40,Vector3(width,.022,.047),["477d51","6fa660","83b76a"][(i+segment)%3])
				leaf.rotation.y = -atan2(tip.z,tip.x)
				if i == 0 and segment == 4 and side == 1:
					leaf.name = "WateredLeaf"
