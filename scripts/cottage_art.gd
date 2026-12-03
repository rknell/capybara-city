extends RefCounted

const Art = preload("res://scripts/toy_art.gd")
const DOORS := ["Door","Sage cottage door","Blue glazed door"]
const WINDOWS := ["Window","Rose planter window","Sage planter window","Buttercup planter window","Lavender planter window"]
const LIGHTS := ["Cottage lantern","Copper wall sconce"]
const RISE := .14

static func door(parent: Node3D, style: String, ghost: bool) -> void:
	var color: String = "41e2ff" if ghost else ["aa684c","759078","677f9a"][DOORS.find(style)]
	var trim := Color(color).darkened(.19).to_html(false)
	for side in [-1,1]:
		Art.box(parent,Vector3(side*.345,.38,0),Vector3(.088,.76,.16),color)
		Art.box(parent,Vector3(side*.345,.38,.082),Vector3(.036,.76,.027),trim)
	var inner_radius := .302
	var outer_radius := .389
	# Make a half ring so the center of the doorway stays open.
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 16:
		var a := PI*i/16.0
		var b := PI*(i+1)/16.0
		var quad: Array[Vector2] = [Vector2.from_angle(a)*inner_radius,Vector2.from_angle(a)*outer_radius,
			Vector2.from_angle(b)*outer_radius,Vector2.from_angle(b)*inner_radius]
		for face in [[0,1,2,0,2,3],[3,2,1,3,1,0]]:
			var depth := -.081 if face[0] == 0 else .081
			for index: int in face:
				mesh.add_vertex(Vector3(quad[index].x,quad[index].y,depth))
		for pair in [[0,3],[2,1]]:
			var p := Vector3(quad[pair[0]].x,quad[pair[0]].y,.081)
			var q := Vector3(quad[pair[1]].x,quad[pair[1]].y,.081)
			for corner: Vector3 in [p,q,q-Vector3.BACK*.162,p,q-Vector3.BACK*.162,p-Vector3.BACK*.162]:
				mesh.add_vertex(corner)
	mesh.generate_normals()
	var arch := Art.piece(parent,mesh.commit(),Vector3(0,.75,0),Vector3.ONE,color)
	arch.set_meta("cosmetic_kind",5.0)
	arch.set_meta("cosmetic_inner_radius",inner_radius/outer_radius)
	var threshold := Art.box(parent,Vector3(0,.024,0),Vector3(.73,.047,.205),"d5a587")
	threshold.name = &"DoorLintel"
	for x in [-.35,.35]:
		Art.oval(parent,Vector3(x,.45,.096),Vector3(.048,.071,.034),"e5b575")
	var leaf := Node3D.new()
	leaf.name = "CottageDoorLeaf"
	leaf.position = Vector3(-.30,0,0)
	parent.add_child(leaf)
	Art.box(leaf,Vector3(.29,.372,0),Vector3(.58,.73,.046),color)
	var crown := SurfaceTool.new()
	crown.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 16:
		var a := Vector2.from_angle(PI*i/16.0)*.29
		var b := Vector2.from_angle(PI*(i+1)/16.0)*.29
		for side in [-1,1]:
			var pivot := Vector3(0,0,.023*side)
			var left := Vector3(a.x,a.y,pivot.z)
			var right := Vector3(b.x,b.y,pivot.z)
			for point: Vector3 in [pivot,right,left] if side > 0 else [pivot,left,right]:
				crown.add_vertex(point)
		var near := Vector3(a.x,a.y,.023)
		var far := Vector3(b.x,b.y,.023)
		for point: Vector3 in [near,far,far-Vector3.BACK*.046,near,far-Vector3.BACK*.046,near-Vector3.BACK*.046]:
			crown.add_vertex(point)
	crown.generate_normals()
	var crown_mesh := Art.piece(leaf,crown.commit(),Vector3(.29,.737,0),Vector3.ONE,color)
	crown_mesh.set_meta("cosmetic_kind",4.0)
	for x in [.115,.235,.355,.475]:
		Art.box(leaf,Vector3(x,.43,.025),Vector3(.011,.80,.008),trim)
	Art.oval(leaf,Vector3(.50,.45,.035),Vector3(.057,.064,.045),"d7a56d")
	if style == DOORS[2]:
		Art.box(leaf,Vector3(.29,.69,.030),Vector3(.33,.28,.027),trim)
		Art.box(leaf,Vector3(.29,.69,.047),Vector3(.27,.22,.017),"b5d4cf")
		Art.box(leaf,Vector3(.29,.69,.059),Vector3(.026,.22,.015),color)

static func steps(parent: Node3D, side: int) -> void:
	var stairs := Node3D.new()
	stairs.name = "EntryStairs"
	parent.add_child(stairs)
	for i in 3:
		var depth := .36-i*.10
		var top := -.118+i*.056
		Art.clay_block(stairs,Vector3(0,(top-.19)/2,side*(.04+depth/2)),Vector3(.77-i*.027,top+.19,depth),
			["ba9076","d0a587","e6c3a4"][i])

static func window(parent: Node3D, style: String, ghost: bool) -> void:
	var frame: String = "41e2ff" if ghost else ["aa6950","b87983","73856c","b38a56","867395"][WINDOWS.find(style)]
	Art.box(parent,Vector3(0,.60,0),Vector3(.62,.52,.125),frame)
	for side in [-1,1]:
		for x in [-1,1]:
			for y in [-1,1]:
				var pane := Art.box(parent,Vector3(x*.127,.60+y*.105,side*.065),Vector3(.228,.185,.016),
					"f8cb86" if y > 0 else "efad68")
				pane.material_override = pane.material_override.duplicate()
				pane.material_override.emission_enabled = true
				pane.material_override.emission = Color("ffcb7e")
				pane.material_override.emission_energy_multiplier = .23
	Art.box(parent,Vector3(0,.869,0),Vector3(.68,.058,.184),frame)
	Art.box(parent,Vector3(0,.321,0),Vector3(.67,.05,.177),frame)

static func planter(parent: Node3D, side: int, style: String) -> void:
	var box := Node3D.new()
	box.name = "FlowerPlanter"
	box.position = Vector3(0,.282,side*.161)
	parent.add_child(box)
	Art.clay_block(box,Vector3(0,-.032,0),Vector3(.61,.123,.194),"ad664b")
	Art.clay_block(box,Vector3(0,.026,0),Vector3(.66,.05,.228),"c88662")
	Art.box(box,Vector3(0,.053,0),Vector3(.59,.012,.16),"71513b")
	var petals: Array = {
		"Sage planter window": ["f1ce86","f7e1b4","f0b18f"],
		"Buttercup planter window": ["f7ce68","fae494","eebc54"],
		"Lavender planter window": ["b791c3","cfafd5","a97ab6"],
	}.get(style,["edacaa","efbd9f","e59a9b"])
	for i in 6:
		var x := (i-2.5)*.098
		var z := (.024 if i%2 == 0 else -.02)*side
		Art.oval(box,Vector3(x,.085,z+.027*side),Vector3(.132,.089,.115),["6e8050","87995c"][i%2])
		var height := .144+(i%3)*.016
		for petal in 4:
			var angle := TAU*petal/4.0
			Art.oval(box,Vector3(x+cos(angle)*.034,height+cos(angle)*.016,z+sin(angle)*.033),
				Vector3(.067,.050,.066),petals[i%3])
		Art.oval(box,Vector3(x,height+.015,z),Vector3(.038,.039,.038),"f2cf81")

static func wall_light(parent: Node3D, style: String, side: int, placed: bool) -> void:
	var copper := style == LIGHTS[1]
	var metal := "a26446" if copper else "674631"
	var mount := Vector3(0,.79,side*.062)
	Art.oval(parent,mount,Vector3(.13,.15,.048),metal)
	Art.box(parent,mount+Vector3(0,.015,side*.115),Vector3(.052,.048,.24),metal)
	var glass := mount+Vector3(0,-.13,side*.236)
	var bulb := Art.box(parent,glass,Vector3(.145,.185,.126),"ffd78d")
	bulb.name = "LampGlass"
	bulb.material_override = bulb.material_override.duplicate()
	bulb.material_override.emission_enabled = true
	bulb.material_override.emission = Color("ffc175")
	bulb.material_override.emission_energy_multiplier = .38
	for x in [-1,1]:
		for z in [-1,1]:
			Art.box(parent,glass+Vector3(x*.072,0,z*.066),Vector3(.018,.193,.018),metal)
	Art.box(parent,glass+Vector3.DOWN*.1,Vector3(.16,.035,.15),metal)
	Art.disc(parent,glass+Vector3.UP*.11,Vector3(.25 if copper else .18,.05,.225 if copper else .168),metal)
	if placed:
		var light := OmniLight3D.new()
		light.name = "ExteriorGlow"
		light.position = glass+Vector3.BACK*side*.125
		light.light_color = Color("ffca89")
		light.light_energy = .85
		light.omni_range = 2.25
		parent.add_child(light)

static func roof(parent: Node3D, size: Vector2, color: String, cottage: bool, side_gable := false) -> float:
	var trim := Color(color).darkened(.21).to_html(false)
	Art.box(parent,Vector3.DOWN*.15,Vector3(size.x,.30,size.y),"d2aa88" if cottage else trim)
	Art.box(parent,Vector3.ZERO,Vector3(size.x+.20,.13,size.y+.22),trim)
	var span := (size.y if side_gable else size.x)+.24
	var length := (size.x if side_gable else size.y)+.25
	var rise := clampf(span*(.27 if cottage else .23),.32,1.15 if cottage else 1.85)
	var gable := PrismMesh.new()
	gable.size = Vector3(span,rise,length)
	var angle := PI/2 if side_gable else 0.0
	var gables := Art.piece(parent,gable,Vector3.UP*(rise/2+.045),Vector3.ONE,"e2b991" if cottage else color)
	gables.material_override = Art.clay_material("e2b991" if cottage else color)
	gables.rotation.y = angle
	var ridge_color := Color(color).lightened(.12).to_html(false)
	var ridge := Art.box(parent,Vector3.UP*(rise+.083),Vector3(.145,.096,length+.065),ridge_color)
	ridge.rotation.y = angle
	draw_roof_tiles(parent,span,length,rise,angle,Color(color))
	if rise >= .64:
		for end in [-1,1]:
			var at := Vector3(0,rise*.40+.065,end*(length/2.0+.012))
			Art.box(parent,at.rotated(Vector3.UP,angle),Vector3(.36,.32,.052),trim).rotation.y = angle
			for x in [-1,1]:
				for y in [-1,1]:
					var pane := at+Vector3(x*.077,y*.062,end*.03)
					Art.box(parent,pane.rotated(Vector3.UP,angle),Vector3(.13,.103,.027),"edb77e").rotation.y = angle
	var peak := rise+.10
	if cottage:
		var chimney := Vector3(span*.22,rise*.72,-length*.21).rotated(Vector3.UP,angle)
		Art.box(parent,chimney,Vector3(.28,.67,.31),"b77e6a")
		Art.box(parent,chimney+Vector3.UP*.35,Vector3(.36,.08,.40),trim)
		peak = maxf(peak,chimney.y+.41)
		chimney_wisp(parent,chimney+Vector3.UP*.40)
	return peak

static func draw_roof_tiles(parent: Node3D, span: float, length: float, rise: float, angle: float, tint: Color) -> void:
	var batches: Array[SurfaceTool] = []
	for i in 3:
		var batch := SurfaceTool.new()
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		batches.append(batch)
	var pitch := atan2(rise,span*.5)
	var slope_length := Vector2(span*.5,rise).length()
	var rows := maxi(2,roundi(slope_length/.46))
	var columns := maxi(1,roundi(length/.68))
	var board := Basis(Vector3.UP,angle)
	var colors := [tint.darkened(.075),tint,tint.lightened(.075)]
	for side in [-1,1]:
		var slope_basis := board * Basis(Vector3.BACK,-side*pitch)
		for row in rows:
			var course := (row+.5)/rows
			var offset := .25 if row%2 else 0.0
			for column in range(columns+int(offset > 0.0)):
				var left := maxf(0.0,(column-offset)/columns)
				var right := minf(1.0,(column+1-offset)/columns)
				var at := Vector3(side*span*.5*course,rise*(1.0-course)+.084,((left+right)*.5-.5)*length)
				var dimensions := Vector3(slope_length/rows-.007,.095,(right-left)*length-.009)
				var shade := posmod(column*7+row*11+floori(column/3.0)+side,colors.size())
				batches[shade].append_from(Art.bevel,0,Transform3D(slope_basis.scaled_local(dimensions),board*at))
	var mesh := ArrayMesh.new()
	for i in batches.size():
		batches[i].set_material(Art.clay_material(colors[i].to_html(false)))
		batches[i].commit(mesh)
	var tiles := MeshInstance3D.new()
	tiles.mesh = mesh
	parent.add_child(tiles)

static func chimney_wisp(parent: Node3D, at: Vector3) -> void:
	var wisps := CPUParticles3D.new()
	wisps.name = "ChimneyWisp"
	wisps.position = at
	wisps.amount = 5
	wisps.lifetime = 2.7
	wisps.preprocess = 1.9
	wisps.direction = Vector3(.32,1.0,.12)
	wisps.spread = 9.0
	wisps.gravity = Vector3(.14,.08,.02)
	wisps.initial_velocity_min = .12
	wisps.initial_velocity_max = .17
	wisps.scale_amount_curve = Curve.new()
	wisps.scale_amount_curve.add_point(Vector2(0.0,.47))
	wisps.scale_amount_curve.add_point(Vector2(1.0,1.0))
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color("e8c7ab74"),Color("d2b0a000")])
	wisps.color_ramp = fade
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var puff := SphereMesh.new()
	puff.radius = .12
	puff.height = .16
	puff.radial_segments = 8
	puff.rings = 4
	puff.material = material
	wisps.mesh = puff
	wisps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(wisps)
	wisps.emitting = parent.is_visible_in_tree()
	parent.visibility_changed.connect(func(): wisps.emitting = parent.is_visible_in_tree())
