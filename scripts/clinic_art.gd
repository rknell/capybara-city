extends RefCounted

const Art = preload("res://scripts/toy_art.gd")
const Facilities = preload("res://scripts/facilities.gd")
const STICKERS := ["Orange","Star","I was brave!","Love heart","Apple",
	"Rainbow","Daisy","Butterfly","Ladybug","Strawberry","Moon",
	"Cloud","Bumblebee","Duckling","Bandage"]
const STICKER_ART = preload("res://assets/plot/clinic-stickers.svg")
const STICKER_CELL := 48
const INK := "3f686d"
const MINT := "91c8b5"
const CREAM := "fff1d4"
static var frosted_glass: StandardMaterial3D

static func draw(parent: Node3D, item: String) -> void:
	match item:
		"Supply trolley":
			for x: float in [-.24,.24]:
				for z: float in [-.18,.18]:
					Art.disc(parent,Vector3(x,.055,z),Vector3(.107,.05,.107),INK).rotation.z = PI/2
					Art.box(parent,Vector3(x,.39,z),Vector3(.032,.64,.032),MINT)
			for y: float in [.22,.70]:
				Art.box(parent,Vector3(0,y,0),Vector3(.59,.055,.44),MINT)
				Art.box(parent,Vector3(0,y+.029,0),Vector3(.53,.016,.38),CREAM)
			for x: float in [-.16,.00]:
				Art.disc(parent,Vector3(x,.79,-.08),Vector3(.12,.10,.12),CREAM).rotation.x = PI/2
				Art.disc(parent,Vector3(x,.79,-.026),Vector3(.044,.012,.044),"cfaf99").rotation.x = PI/2
			Art.box(parent,Vector3(.13,.75,.09),Vector3(.22,.025,.13),"d8e9e5")
			Art.box(parent,Vector3(.14,.78,.07),Vector3(.14,.019,.025),INK)
			Art.oval(parent,Vector3(.078,.783,.07),Vector3(.042,.022,.027),"ee9b7a")
			Art.box(parent,Vector3(-.12,.756,.11),Vector3(.15,.031,.037),"71aab5")
			Art.box(parent,Vector3(-.14,.774,.11),Vector3(.05,.008,.021),CREAM)
			Art.box(parent,Vector3(0,.80,-.20),Vector3(.54,.032,.032),MINT)
			Art.box(parent,Vector3(0,.269,0),Vector3(.33,.059,.24),"a8bfca")
		Facilities.PAW_SCALE:
			Art.box(parent,Vector3(0,-.004,0),Vector3(.65,.066,.62),INK)
			Art.box(parent,Vector3(0,.020,0),Vector3(.62,.035,.59),MINT)
			for x: float in [-.14,.14]:
				paw(parent,Vector3(x,.039,.09),.15,INK,true)
			Art.box(parent,Vector3(0,.057,-.21),Vector3(.24,.052,.16),CREAM)
			var dial := Node3D.new()
			dial.name = "ScaleNeedle"
			dial.position = Vector3(0,.086,-.19)
			dial.rotation.y = -.83
			parent.add_child(dial)
			Art.box(dial,Vector3(0,0,-.026),Vector3(.014,.009,.063),"d56460")
			for i in range(-2,3):
				var angle := i*.43
				Art.box(parent,dial.position+Vector3(0,0,-.067).rotated(Vector3.UP,angle),
					Vector3(.009,.005,.018),INK).rotation.y = angle
		Facilities.TOY_BASKET:
			Art.box(parent,Vector3(0,.105,0),Vector3(.58,.20,.47),"c58d63")
			Art.box(parent,Vector3(0,.21,0),Vector3(.62,.047,.50),"e2b78a")
			Art.box(parent,Vector3(0,.235,0),Vector3(.53,.019,.41),"9e7057")
			for y: float in [.07,.13,.18]:
				Art.box(parent,Vector3(0,y,.239),Vector3(.55,.013,.014),"e2b78a")
			plush(parent,Vector3(-.13,.25,0))
			bead_maze(parent,Vector3(.14,.24,.01))
			var plane := aeroplane(parent,Vector3(0,.29,.15))
			plane.scale = Vector3.ONE*.65
			plane.rotation.y = PI/2
		Facilities.STICKER_DISPENSER:
			Art.box(parent,Vector3(0,.065,0),Vector3(.49,.13,.36),INK)
			Art.box(parent,Vector3(0,.36,0),Vector3(.41,.62,.30),"e6a993")
			Art.box(parent,Vector3(0,.69,0),Vector3(.46,.075,.35),MINT)
			Art.box(parent,Vector3(0,.50,.154),Vector3(.37,.26,.021),CREAM)
			label(parent,"STICKERS",Vector3(0,.575,.172),40,.0014,INK)
			sticker(parent,Vector3(-.105,.475,.175),.085,4)
			sticker(parent,Vector3(0,.475,.175),.085,2)
			sticker(parent,Vector3(.105,.475,.175),.085,5)
			Art.box(parent,Vector3(0,.25,.155),Vector3(.23,.067,.028),INK)
			Art.box(parent,Vector3(0,.237,.199),Vector3(.17,.013,.093),CREAM)
		"Frosted privacy screen":
			for x: float in [-.326,.326]:
				Art.box(parent,Vector3(x,.60,0),Vector3(.042,1.14,.058),INK)
				Art.box(parent,Vector3(x,.039,0),Vector3(.075,.066,.28),MINT)
			for y: float in [.14,1.16]:
				Art.box(parent,Vector3(0,y,0),Vector3(.69,.042,.058),INK)
			if frosted_glass == null:
				var pixels := Image.create_empty(96,152,false,Image.FORMAT_RGBA8)
				pixels.fill(Color("b5dfd5df"))
				var toes := [Vector2(-.55,-.43),Vector2(0,-.66),Vector2(.55,-.43)]
				for y in pixels.get_height():
					for x in pixels.get_width():
						var p := (Vector2(x,y)-Vector2(48,52))/35.0
						if (p/Vector2(.62,.40)).length_squared() < 1.0 or toes.any(func(toe: Vector2): return p.distance_squared_to(toe) < .21**2):
							pixels.set_pixel(x,y,Color.TRANSPARENT)
				frosted_glass = StandardMaterial3D.new()
				frosted_glass.albedo_texture = ImageTexture.create_from_image(pixels)
				frosted_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				frosted_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
			var pane := QuadMesh.new()
			pane.size = Vector2(.62,.98)
			Art.piece(parent,pane,Vector3(0,.65,0),Vector3.ONE,CREAM).material_override = frosted_glass

static func plush(parent: Node3D, at: Vector3) -> Node3D:
	var toy := Node3D.new()
	toy.name = "PlushCapybara"
	toy.position = at
	parent.add_child(toy)
	Art.oval(toy,Vector3(0,.04,-.03),Vector3(.23,.19,.27),"bc845e")
	Art.oval(toy,Vector3(0,.152,.044),Vector3(.20,.16,.16),"d6a074")
	Art.oval(toy,Vector3(0,.132,.105),Vector3(.14,.088,.09),"b78261")
	for x: float in [-.059,.059]:
		Art.oval(toy,Vector3(x,.215,.019),Vector3(.045,.059,.037),"bc845e")
		Art.oval(toy,Vector3(x,.171,.105),Vector3(.018,.022,.013),INK)
	return toy

static func aeroplane(parent: Node3D, at: Vector3) -> Node3D:
	var toy := Node3D.new()
	toy.name = "ToyAeroplane"
	toy.position = at
	parent.add_child(toy)
	Art.oval(toy,Vector3.ZERO,Vector3(.10,.10,.34),"e88569")
	Art.oval(toy,Vector3(0,.048,.032),Vector3(.061,.046,.11),INK)
	Art.oval(toy,Vector3(0,-.009,.015),Vector3(.36,.036,.115),CREAM)
	Art.oval(toy,Vector3(0,.006,-.122),Vector3(.17,.027,.069),CREAM)
	Art.oval(toy,Vector3(0,.035,-.122),Vector3(.026,.099,.068),"e88569")
	Art.oval(toy,Vector3(0,0,.174),Vector3(.038,.15,.019),INK).rotation.z = .55
	Art.oval(toy,Vector3(0,0,.184),Vector3(.048,.048,.035),"edb458")
	return toy

static func bead_maze(parent: Node3D, at: Vector3) -> Node3D:
	var toy := Node3D.new()
	toy.name = "BeadMaze"
	toy.position = at
	parent.add_child(toy)
	Art.box(toy,Vector3(0,.044,0),Vector3(.22,.088,.22),"e7bd80")
	var beads := Node3D.new()
	beads.name = "Beads"
	beads.position.y = .088
	toy.add_child(beads)
	var ring := TorusMesh.new()
	ring.inner_radius = .079
	ring.outer_radius = .090
	ring.rings = 18
	ring.ring_segments = 8
	for i in 2:
		var z := -.068+i*.114
		Art.piece(toy,ring,Vector3(0,.088,z),Vector3.ONE,INK).rotation.x = PI/2
		for bead in 3:
			var angle := .5+bead*1.05+i*.18
			Art.oval(beads,Vector3(cos(angle)*.084,sin(angle)*.084,z),
				Vector3.ONE*.041,["ee9b7a","b3c78a","83b8ca"][bead])
	return toy

static func draw_wall(parent: Node3D, item: String, side: int) -> void:
	if side == 1:
		parent.rotate_y(PI)
	if item == Facilities.EYE_CHART:
		Art.box(parent,Vector3(0,.595,.056),Vector3(.55,.64,.025),"a98168")
		Art.box(parent,Vector3(0,.595,.071),Vector3(.51,.60,.010),CREAM)
		label(parent,"CAPY EYE CHART",Vector3(0,.827,.08),28,.0015,INK)
		for row in 3:
			var size := .118-row*.022
			for column in range(-1,2):
				var at := Vector3(column*(.14-row*.02),.71-row*.108,.085)
				match posmod(column+row,3):
					0:
						sticker(parent,at,size,1)
					1:
						Art.oval(parent,at,Vector3(size*.84,size*.35,.02),"739d6a").rotation.z = .57
					2:
						duck(parent,at,size)
	else:
		Art.box(parent,Vector3(0,.595,.057),Vector3(.59,.47,.029),INK)
		var glass := Art.box(parent,Vector3(0,.605,.074),Vector3(.54,.38,.009),"335d77")
		glass.material_override = glass.material_override.duplicate()
		glass.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paw(parent,Vector3(0,.648,.084),.32,"719cb2")
		for digit in range(-1,2):
			var x := digit*.083
			var y := .743-absf(digit)*.021
			Art.oval(parent,Vector3(x,y,.093),Vector3(.028,.042,.010),"d0f0ed")
			Art.oval(parent,Vector3(x*.73,y-.047,.093),Vector3(.024,.050,.010),"d0f0ed").rotation.z = -digit*.44
			Art.oval(parent,Vector3(x*.42,.631,.093),Vector3(.025,.064,.010),"d0f0ed").rotation.z = -digit*.50
		Art.oval(parent,Vector3(0,.580,.094),Vector3(.084,.045,.011),"d0f0ed")
		label(parent,"CAPY PAW",Vector3(0,.458,.084),32,.0014,"d0f0ed")

static func duck(parent: Node3D, at: Vector3, size: float) -> void:
	Art.oval(parent,at,Vector3(.87,.48,.29)*size,"f0bc54")
	Art.oval(parent,at+Vector3(.21,.20,.039)*size,Vector3(.42,.44,.31)*size,"f7ce65")
	Art.oval(parent,at+Vector3(.414,.18,.045)*size,Vector3(.28,.14,.19)*size,"e88b48")
	Art.oval(parent,at+Vector3(.26,.26,.177)*size,Vector3.ONE*size*.083,INK)

static func sticker(parent: Node3D, at: Vector3, size: float, index: int) -> void:
	Art.oval(parent,at,Vector3(size,size,.026),CREAM)
	if index == 1:
		Art.oval(parent,at+Vector3(0,-size*.035,.014),Vector3(size*.65,size*.65,.02),"ed9b55")
		Art.oval(parent,at+Vector3(size*.10,size*.28,.020),Vector3(size*.34,size*.13,.014),"739d6a").rotation.z = .53
	elif index == 2:
		label(parent,"★",at+Vector3.BACK*.019,52,size*.018,"f1ca61")
	elif index == 3:
		label(parent,"I WAS\nBRAVE!",at+Vector3.BACK*.019,40,size*.0045,INK)
	else:
		var cell := index-4
		var icon := Sprite3D.new()
		icon.texture = STICKER_ART
		icon.region_enabled = true
		var column := cell%4
		var row := floori(cell/4.0)
		icon.region_rect = Rect2(column*STICKER_CELL,row*STICKER_CELL,STICKER_CELL,STICKER_CELL)
		icon.pixel_size = size*.88/STICKER_CELL
		icon.position = at+Vector3.BACK*.019
		parent.add_child(icon)

static func paw(parent: Node3D, at: Vector3, size: float, paint: String, flat := false) -> void:
	var rotation := Basis(Vector3.RIGHT,-PI/2 if flat else 0.0)
	var pad := Art.oval(parent,at,Vector3(size*.62,size*.45,.012),paint)
	pad.rotation.x = -PI/2 if flat else 0.0
	for i in range(-1,2):
		var toe := Art.oval(parent,at+rotation*Vector3(i*.32,.35-absf(i)*.08,0)*size,
			Vector3(size*.22,size*.27,.012),paint)
		toe.rotation.x = -PI/2 if flat else 0.0

static func label(parent: Node3D, content: String, at: Vector3, font_size: int, pixel_size: float, color: String) -> void:
	var text := Label3D.new()
	text.text = content
	text.position = at
	text.font_size = font_size
	text.pixel_size = pixel_size
	text.modulate = Color(color)
	text.outline_size = 0
	parent.add_child(text)

static func move_scale_needle(scale_model: Node3D, occupied: bool) -> void:
	var dial := scale_model.get_node("ScaleNeedle") as Node3D
	var previous: Tween = dial.get_meta("needle_tween",null) if dial.has_meta("needle_tween") else null
	if previous != null:
		previous.kill()
	var motion := dial.create_tween()
	dial.set_meta("needle_tween",motion)
	motion.tween_property(dial,"rotation:y",.23 if occupied else -.83,.42).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
