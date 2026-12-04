extends RefCounted

const Art = preload("res://scripts/toy_art.gd")
const Facilities = preload("res://scripts/facilities.gd")
const APARTMENTS := "Apartment block"
const FISHING_POND := "Fishing pond"
const CUSTOM_POSTER := "Custom wall poster"
const CUSTOM_GROUND := "Custom ground sign"
const CHALKBOARD := "Café chalkboard"
const A_FRAME := "Chalk A-frame"
const CHALK_BOARDS := [CHALKBOARD,A_FRAME]
const WALL_CUSTOM := [CUSTOM_POSTER,CHALKBOARD]
const GROUND_CUSTOM := [CUSTOM_GROUND,A_FRAME]
const CUSTOM := [CUSTOM_POSTER,CUSTOM_GROUND] + CHALK_BOARDS
const ART_SIZE := Vector2i(384,256)
const CAPTION_LIMIT := 56
const TEXT_LIMIT := 16
const MAX_TEXT_SIZE := 96
const FONT_NAMES := ["Sans","Serif","Typewriter","Script"]
const FONTS := [null,preload("res://assets/plot/sign-editor/DejaVuSerif.ttf"),
	preload("res://assets/plot/sign-editor/DejaVuSansMono.ttf"),
	preload("res://assets/plot/sign-editor/Pacifico-Regular.ttf")]
const PAPER := Color("fff3d8")
const CAPTION_COLOR := Color("49312f")
const SLATE := Color("2c4140")
const CHALK := Color("fff2d5")
const STYLES := ["Carved", "Enamel", "Hanging"]
enum { CARVED, ENAMEL, HANGING }

# Each venue has a color and an illustrated mark. Coordinates trace the mark from the front.
const VENUES := {
	Facilities.HOME: ["92533d", "Home", [[0,4,4,0,8,4],[1,4,1,8,3,8,3,5,5,5,5,8,7,8,7,4]]],
	Facilities.SHARED_LOBBY: ["436f75","Shared lobby",[[1,8,1,0,7,0,7,8],[4,1,4,8],[3,4,3,5],[5,4,5,5]]],
	APARTMENTS: ["675c8d", "Apartment\nblock", [[1,8,1,0,7,0,7,8],[3,2,3.8,2],[5,2,5.8,2],[3,4,3.8,4],[5,4,5.8,4],[3,8,3,6,5,6,5,8]]],
	Facilities.LEGACY_MALL: ["925070", "Mall", [[1,3,7,3,8,8,0,8,1,3],[2.5,4,2.5,1,4,0,5.5,1,5.5,4]]],
	Facilities.GROCERY: ["42694b", "Grocery\nstore", [[0,2,1,2,2.5,6,6.5,6,8,3,1.5,3],[3,8,3.5,8],[6,8,6.5,8],[3.5,3,4,6],[6,3,5.5,6]]],
	"Clothes shop": ["885269", "Clothes shop", [[1,1,3,0,4,1.5,5,0,7,1,8,3,6.5,4,6,3,6,8,2,8,2,3,1.5,4,0,3,1,1]]],
	"Café": ["694b40", "Café", [[1,3,6,3,6,5,5,7,2,7,1,5,1,3],[6,3,8,3,8,4.5,6,5.5],[0,8,7,8],[3,1.7,2.5,.9,3,0],[5,1.7,4.5,.9,5,0]]],
	Facilities.RESTAURANT: ["95513e", "Restaurant", [[1,0,1,3,2,4,3,3,3,0],[2,0,2,8],[6.5,8,6.5,0,5,2,5,4,6.5,4]]],
	Facilities.SCHOOL: ["49718a", "School", [[.5,3,4,1,7.5,3,4,5,.5,3],[2,4,2,6,4,7,6,6,6,4],[7.5,3,7.5,6.5]]],
	Facilities.POLICE: ["465981", "Police station", [[4,0,.5,1.5,1,5,4,8,7,5,7.5,1.5,4,0],[4,2.3,4,5.5],[2.5,3.9,5.5,3.9]]],
	"Gym": ["725591", "Gym", [[2,4,6,4],[.5,2.5,.5,5.5],[2,1,2,7],[6,1,6,7],[7.5,2.5,7.5,5.5]]],
	"Doctor": ["4a7876", "Doctor", [[3,0,5,0,5,3,8,3,8,5,5,5,5,8,3,8,3,5,0,5,0,3,3,3,3,0]]],
	Facilities.MAKEUP: ["a84f73", "Makeup shop", [[2,4,5,4,5,8,2,8,2,4],[2.8,4,2.8,1.6,4.4,0,4.4,4],[6.5,1,6.5,3.5],[5.3,2.25,7.7,2.25]]],
	Facilities.SKINCARE: ["4d7f73", "Skincare shop", [[3.5,.5,1.2,3.8,.8,5.3,1.4,7,3.5,7.8,5.6,7,6.2,5.3,5.8,3.8,3.5,.5],[6.8,.5,6.8,2.9],[5.6,1.7,8,1.7]]],
	Facilities.CINEMA: ["68446a", "Cinema", [[.5,4,7.5,4,7.5,8,.5,8,.5,4,7.5,.5,6.7,0,.2,3,.5,4],[2,2.1,3,2.7],[4.5,.9,5.4,1.6]]],
	Facilities.SUSHI: ["a25149", "Sushi train", [[1,3,2,2,6,2,7,3,7,6,6,7,2,7,1,6,1,3],[3,4,4,3.5,5,4,5,5,4,5.5,3,5,3,4],[.5,8,7.5,8]]],
	Facilities.BAKERY: ["9a642f", "Bakery", [[.5,6,1.5,3,4,1,6.5,3,7.5,6,6,7,2,7,.5,6],[2,3,3,6],[6,3,5,6],[3.6,1.5,4.4,1.5]]],
	Facilities.LIBRARY: ["50664e", "Library", [[4,2,1,.5,0,1,0,6,1,6,4,7.5,7,6,8,6,8,1,7,.5,4,2,4,7],[1,2.7,2.5,3.4],[5.5,3.4,7,2.7]]],
	Facilities.GARDEN: ["52703a", "Community\ngarden", [[4,7.5,4,3.5,2,1.5,0,1.5,1,4,4,4,6,1,8,.5,7,3,4,4],[1.5,7.5,6.5,7.5]]],
	Facilities.FARM: ["88583d", "Farm", [[0,4,4,.5,8,4],[1,4,1,8,7,8,7,4],[2.5,8,2.5,4.5,5.5,4.5,5.5,8],[2.5,4.5,5.5,8],[5.5,4.5,2.5,8]]],
	Facilities.ARCADE: ["595093", "Arcade", [[0,5,1,2.5,7,2.5,8,5,7.5,7,5,5.5,3,5.5,.5,7,0,5],[2,3.3,2,5.2],[1.1,4.2,2.9,4.2],[5.5,4.5,5.7,4.5],[6.5,3.6,6.7,3.6]]],
	Facilities.PICNIC: ["9c5752", "Picnic park", [[1.5,3,4,.5,6.5,3],[0,3,8,3,7,7.5,1,7.5,0,3],[2,4.5,2.4,6.3],[4,4.5,4,6.3],[6,4.5,5.6,6.3]]],
	Facilities.SLIME: ["589487","Slime Workshop",[[1,6,2,4,3,4,4,1,5,4,6,4,7,6,6,7,2,7,1,6],[3,5,3,5.5],[5,5,5,5.5]]],
	Facilities.POTTERY: ["985d48", "Pottery studio", [[2,1,6,1,5.5,3,7,5,6.5,7,5.5,8,2.5,8,1.5,7,1,5,2.5,3,2,1],[1.7,5.5,3,6,5,6,6.3,5.5]]],
	Facilities.SPRINGS: ["48777e", "Hot springs", [[0,5.3,1.5,7.5,6.5,7.5,8,5.3],[1.5,4,2.5,3,1.5,2,2.5,.5],[3.5,4,4.5,3,3.5,2,4.5,.5],[5.5,4,6.5,3,5.5,2,6.5,.5]]],
	Facilities.PLAYGROUND: ["3d7480", "Playground", [[0,7.5,2.5,.5,5.5,.5,8,7.5],[2,2,6,2],[3,2,3,5.5],[5,2,5,5.5],[2.5,5.5,5.5,5.5]]],
	Facilities.OFFICE: ["556475", "Office", [[0,3,8,3,8,7.5,0,7.5,0,3],[2.5,3,2.5,1,5.5,1,5.5,3],[0,4.6,8,4.6],[3.4,4.6,3.4,5.5,4.6,5.5,4.6,4.6]]],
	Facilities.RECYCLING: ["397b55","Recycling centre",[[4,.5,7,5.8,3,5.8],[5.3,4.8,7,5.8,7,4],[3,5.8,1,5.8,2.7,2.8],[1,3,2.7,2.8,3.3,4.3]]],
	Facilities.BUS_DEPOT: ["29669c","Bus depot",[[1,6,1,1.4,7,1.4,7,6,1,6],[1,3.7,7,3.7],[2,6,2,7.4],[6,6,6,7.4]]],
	Facilities.BASEBALL: ["9f4a37","Baseball diamond",[[4,.4,7.6,4,4,7.6,.4,4,4,.4],[3.5,6.5,4.5,6.5,4.5,7.1,4,7.6,3.5,7.1,3.5,6.5]]],
	Facilities.SOCCER: ["477241","Soccer pitch",[[.4,1.4,7.6,1.4,7.6,6.6,.4,6.6,.4,1.4],[4,1.4,4,6.6],[3,4,4,3,5,4,4,5,3,4]]],
	Facilities.TENNIS: ["426b3d","Tennis court",[[.6,1,7.4,1,7.4,7,.6,7,.6,1],[.6,4,7.4,4],[2.1,1,2.1,7],[5.9,1,5.9,7]]],
	Facilities.SWIMMING: ["286a9f","Lap pool",[[.4,3,1.7,2,3,3,4.3,2,5.6,3,6.9,2,7.8,2.6],[.4,5.6,1.7,4.6,3,5.6,4.3,4.6,5.6,5.6,6.9,4.6,7.8,5.2]]],
	Facilities.SKATING: ["ad426f","Roller skating rink",[[1,6,1,1,3.3,1,3.3,3.5,6.2,4.3,7.4,6,1,6],[1.7,7.4,2.4,7.4],[3.6,7.4,4.3,7.4],[5.5,7.4,6.2,7.4]]],
	FISHING_POND: ["426b7b", "Fishing pond", [[0,4,2,2,4.7,2,6.2,4,8,2.6,8,5.4,6.2,4,4.7,6,2,6,0,4],[2,3.8,2.2,3.8]]],
}
const OUTDOOR_VENUES := Facilities.OUTDOOR_VENUES + [FISHING_POND]

static var options_by_venue := {}
static var designs := {}
static var starter_chalk_paint := PackedByteArray()
static var pennant_point := PrismMesh.new()

static func _static_init() -> void:
	pennant_point.size = Vector3(.48,.102,.022)
	for venue: String in VENUES:
		var options := []
		for index in STYLES.size():
			var entry: String = venue + " · " + STYLES[index]
			options.append(entry)
			designs[entry] = {"venue":venue,"style":index,"outdoors":venue in OUTDOOR_VENUES}
		options_by_venue[venue] = options

static func draw(parent: Node3D, entry: String, turn: int, above_door: bool, caption := "") -> void:
	var design: Dictionary = designs[entry]
	var data: Array = VENUES[design.venue]
	var accent: String = data[0]
	var style: int = design.style
	var has_post: bool = design.outdoors
	var side := -1 if not has_post and turn % 2 == 1 else 1
	var y := 1.37 if above_door else (.74 if has_post else .66)
	var face := Vector3(0,y,side*.066 if not has_post else .010)
	if has_post:
		for x: float in ([-.23,.23] if style == CARVED else [0.0]):
			Art.box(parent,Vector3(x,y*.5,0),Vector3(.045,y,.065),"765440" if style == CARVED else accent)
			Art.box(parent,Vector3(x,.022,0),Vector3(.12,.044,.11),"765440" if style == CARVED else accent)
	var title: String = data[1] if caption.is_empty() else caption
	draw_board(parent,face,side,style,accent,data[2],title)
	if has_post:
		draw_board(parent,face-Vector3(0,0,.020),-side,style,accent,data[2],title)

static func default_design(kind: String) -> Dictionary:
	if kind not in CHALK_BOARDS:
		return {}
	if starter_chalk_paint.is_empty():
		var art := Image.new()
		art.load_svg_from_string("""<svg xmlns="http://www.w3.org/2000/svg" width="384" height="256">
			<rect width="384" height="256" fill="#%s"/>
			<g fill="none" stroke-linecap="round" stroke-linejoin="round" stroke-width="4">
			<path stroke="#f7c8ae" d="M163 44 Q183 46 211 43 Q208 69 193 72 L181 72 Q167 70 163 44Z
				M211 47 Q230 39 224 53 Q221 60 207 61 M155 77 Q186 84 222 75"/>
			<path stroke="#d5e8cb" d="M179 36 C187 26 174 24 181 16 M192 34 C201 24 189 22 196 14"/>
			<path stroke="#d5e8cb" d="M139 53 l-14 -2 M142 43 l-9 -5 M240 53 l16 -3 M238 43 l9 -6"/>
			</g></svg>""" % SLATE.to_html(false))
		starter_chalk_paint = art.save_png_to_buffer()
	return {"paint":starter_chalk_paint,"text_layers":[
		{"text":"Menu" if kind == CHALKBOARD else "Open","font":3,"size":69,"angle":0,"center":Vector2(192,132)},
		{"text":"Coffee & cake" if kind == CHALKBOARD else "Fresh coffee","font":1,"size":27,"angle":0,"center":Vector2(192,216)},
	]}

static func paint_image(png: PackedByteArray, background := PAPER) -> Image:
	var image := Image.new()
	if png.is_empty():
		image = Image.create_empty(ART_SIZE.x,ART_SIZE.y,false,Image.FORMAT_RGBA8)
		image.fill(background)
	elif (png.size() <= ART_SIZE.x*ART_SIZE.y*5 and png.slice(16,24) == PackedByteArray(
			[0,0,ART_SIZE.x >> 8,ART_SIZE.x & 255,0,0,ART_SIZE.y >> 8,ART_SIZE.y & 255]) \
			and image.load_png_from_buffer(png) == OK):
		image.convert(Image.FORMAT_RGBA8)
	else:
		return null
	return image

static func valid_custom_design(design: Variant) -> bool:
	if not (design is Dictionary and design.get("paint") is PackedByteArray
			and (design.paint.is_empty() or paint_image(design.paint) != null)):
		return false
	if not design.has("text_layers"):
		return design.get("text") is String and design.text.length() <= CAPTION_LIMIT
	if not design.text_layers is Array or design.text_layers.size() > TEXT_LIMIT:
		return false
	for layer: Variant in design.text_layers:
		if not (layer is Dictionary and layer.get("text") is String and layer.text.length() <= CAPTION_LIMIT
				and layer.get("font") is int and layer.font >= 0 and layer.font < FONT_NAMES.size()
				and layer.get("size") is int and layer.size >= 1 and layer.size <= MAX_TEXT_SIZE
				and layer.get("angle") is int and layer.angle >= -180 and layer.angle < 180
				and layer.get("center") is Vector2 and Rect2(Vector2.ZERO,Vector2(ART_SIZE)).has_point(layer.center)):
			return false
	return true

static func caption_size(caption: String) -> int:
	var width := ThemeDB.fallback_font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,32).x
	return clampi(floori(32*(ART_SIZE.x-24)/maxf(width,1)),1,32)

static func text_layers(design: Dictionary) -> Array:
	if design.has("text_layers"):
		return design.text_layers.duplicate(true)
	var caption: String = design.get("text","")
	if caption.is_empty():
		return []
	return [{"text":caption,"font":0,"size":caption_size(caption),"angle":0,
		"center":Vector2(ART_SIZE.x*.5,ART_SIZE.y*.16)}]

static func text_font(index: int) -> Font:
	return ThemeDB.fallback_font if index == 0 else FONTS[index]

static func text_bounds(layer: Dictionary, font_size: int) -> Vector2:
	var font := text_font(layer.font)
	var width := font.get_string_size(layer.text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	return Vector2(width,font.get_height(font_size))+Vector2(16,12)

static func text_extents(bounds: Vector2, angle: float) -> Vector2:
	var diagonal := (bounds*.5).rotated(angle).abs()
	var other := (bounds*Vector2(.5,-.5)).rotated(angle).abs()
	return diagonal.max(other)

static func fit_text(layer: Dictionary) -> Dictionary:
	var angle := deg_to_rad(layer.angle)
	var size: int = layer.size
	var bounds := text_bounds(layer,size)
	var extents := text_extents(bounds,angle)
	var half := Vector2(ART_SIZE)*.5
	if extents.x > half.x or extents.y > half.y:
		size = maxi(1,floori(size*minf((half.x-8)/extents.x,(half.y-8)/extents.y)))
		bounds = text_bounds(layer,size)
		extents = text_extents(bounds,angle)
	return {"size":size,"bounds":bounds,"center":layer.center.clamp(extents,Vector2(ART_SIZE)-extents)}

static func _chalk_faces(parent: Node3D, mounted: bool, side: int, size: Vector2) -> Array[Transform3D]:
	var faces: Array[Transform3D] = []
	if mounted:
		var pose := Transform3D(Basis(Vector3.UP,PI if side < 0 else 0.0),Vector3(0,.62,side*.077))
		Art.box(parent,pose.origin,Vector3(.74,.51,.038),"a36e50")
		Art.box(parent,pose*Vector3(0,0,.019),Vector3(size.x+.016,size.y+.016,.006),"74503a")
		Art.box(parent,pose*Vector3(0,-.249,.034),Vector3(.75,.034,.084),"c89365")
		for x in [-.347,.347]:
			Art.oval(parent,pose*Vector3(x,.230,.020),Vector3(.015,.015,.009),"edc98b")
		for i in 2:
			var chalk := Art.box(parent,pose*Vector3(-.22+i*.082,-.224,.054),Vector3(.063,.014,.014),
				CHALK.to_html(false) if i == 0 else "f0ad9e")
			chalk.rotation.y = (.10 if i == 0 else -.12)*side
		faces.append(pose.translated_local(Vector3(0,0,.023)))
	else:
		for facing in [1,-1]:
			var tilt := Basis(Vector3.UP,PI if facing < 0 else 0.0)*Basis(Vector3.RIGHT,-.24)
			var pose := Transform3D(tilt,Vector3(0,.01,facing*.191))
			var panel := Art.box(parent,Vector3(0,.477,0),Vector3(.62,size.y+.079,.043),"c18c60")
			panel.transform = pose*panel.transform
			for x in [-.31,.31]:
				var leg := Art.box(parent,Vector3(x,.365,0),Vector3(.05,.739,.052),"a57451")
				leg.transform = pose*leg.transform
			faces.append(pose.translated_local(Vector3(0,.477,.0225)))
		for x in [-.308,.308]:
			Art.box(parent,Vector3(x,.25,0),Vector3(.021,.026,.268),"9d7950")
		Art.disc(parent,Vector3(0,.713,0),Vector3(.05,.34,.05),"d5ab71").rotation.z = PI*.5
	return faces

static func draw_custom(parent: Node3D, item: Array) -> void:
	var mounted: bool = item[0] in WALL_CUSTOM
	var chalk: bool = item[0] in CHALK_BOARDS
	var design: Dictionary = item[2] if item.size() > 2 else default_design(item[0])
	var lettering := text_layers(design)
	var side := -1 if mounted and item[1]%2 == 1 else 1
	var size := Vector2(.55,.366667) if mounted else Vector2(.62,.413333)
	var faces: Array[Transform3D] = []
	if chalk:
		size = Vector2(.672,.448) if mounted else Vector2(.576,.384)
		faces = _chalk_faces(parent,mounted,side,size)
	else:
		var y := .59 if mounted else .63
		var z := side*.064 if mounted else 0.0
		if not mounted:
			for x: float in [-.22,.22]:
				Art.box(parent,Vector3(x,.24,0),Vector3(.065,.48,.09),"987157")
				Art.box(parent,Vector3(x,.025,0),Vector3(.13,.05,.17),"795442")
		var board := Art.box(parent,Vector3(0,y,z),Vector3(size.x+.045,size.y+.045,.032),
			"b68669" if mounted else "875338")
		for facing: int in ([side] if mounted else [1,-1]):
			faces.append(Transform3D(Basis(Vector3.UP,PI if facing == -1 else 0.0),
				board.position+Vector3(0,0,facing*.017)))
	var mesh := QuadMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var png: PackedByteArray = design.get("paint",PackedByteArray())
	if png.is_empty():
		material.albedo_color = SLATE if chalk else PAPER
	else:
		var image := paint_image(png)
		if image != null:
			if chalk:
				image.generate_mipmaps()
			material.albedo_texture = ImageTexture.create_from_image(image)
	for pose in faces:
		var print_face := MeshInstance3D.new()
		print_face.mesh = mesh
		print_face.material_override = material
		print_face.transform = pose
		parent.add_child(print_face)
		for index in lettering.size():
			var layer: Dictionary = lettering[index]
			var fitted := fit_text(layer)
			var offset: Vector2 = fitted.center-Vector2(ART_SIZE)*.5
			var pixel_size := size.x/ART_SIZE.x
			var label := Label3D.new()
			label.text = layer.text
			label.font = text_font(layer.font)
			label.font_size = fitted.size
			label.pixel_size = pixel_size
			label.modulate = CHALK if chalk else CAPTION_COLOR
			label.outline_modulate = SLATE if chalk else PAPER
			label.outline_size = 2 if chalk else 5
			label.transform = pose.translated_local(Vector3(offset.x,-offset.y,1.0+index*.05)*pixel_size)
			label.basis = pose.basis*Basis(Vector3.BACK,-deg_to_rad(layer.angle))
			parent.add_child(label)

static func draw_board(parent: Node3D, face: Vector3, side: int, style: int, accent: String, strokes: Array, title: String) -> void:
	var ink := "fff5dd"
	var mark_at := Vector2(0,.092)
	var title_at := Vector2(0,-.082)
	var lettering := Vector2(.59,.096)
	var depth := .052
	match style:
		CARVED:
			Art.box(parent,face,Vector3(.74,.258,.022),"875338")
			Art.box(parent,face+Vector3(0,0,side*.032),Vector3(.71,.228,.018),"f2cf9d")
			for offset in [-.083,.083]:
				Art.box(parent,face+Vector3(.10*side,offset,side*.042),Vector3(.46,.008,.004),"c58d60")
			mark_at = Vector2(-.235,0)
			var medallion := Art.disc(parent,face+Vector3(mark_at.x*side,0,side*.047),Vector3(.189,.008,.189),accent)
			medallion.rotation.x = PI/2
			title_at = Vector2(.095,0)
			lettering = Vector2(.45,.13)
			ink = "503026"
			depth = .057
		ENAMEL:
			Art.box(parent,face,Vector3(.70,.392,.022),accent)
			Art.box(parent,face+Vector3(0,0,side*.031),Vector3(.665,.352,.012),"fff2d6")
			Art.box(parent,face+Vector3(0,0,side*.040),Vector3(.632,.319,.009),accent)
			for x in [-.31,.31]:
				for offset in [-.158,.158]:
					Art.oval(parent,face+Vector3(x,offset,side*.048),Vector3(.023,.023,.012),"e6bf7f")
			Art.box(parent,face+Vector3(0,.016,side*.049),Vector3(.34,.006,.006),"eed5a6")
		HANGING:
			var fabric := Color(accent).darkened(.21).to_html(false)
			Art.box(parent,face+Vector3(0,.173,0),Vector3(.58,.024,.024),"9f764d")
			for x in [-.29,.29]:
				Art.oval(parent,face+Vector3(x,.173,0),Vector3(.038,.038,.031),"e7c182")
			Art.box(parent,face+Vector3(0,.004,0),Vector3(.48,.272,.022),fabric)
			var point := Art.piece(parent,pennant_point,face+Vector3(0,-.182,0),Vector3.ONE,fabric)
			point.rotation.z = PI
			for x in [-.177,.177]:
				Art.box(parent,face+Vector3(x,.149,0),Vector3(.035,.049,.023),fabric)
			for x in [-.22,.22]:
				Art.box(parent,face+Vector3(x,.009,side*.018),Vector3(.008,.226,.004),"e8c48b")
			Art.box(parent,face+Vector3(0,-.167,side*.018),Vector3(.042,.042,.005),"e7c182").rotation.z = PI/4
			mark_at.y = .066
			title_at.y = -.073
			lettering = Vector2(.408,.092)
			depth = .026
	draw_face(parent,face+Vector3(0,0,side*depth),side,strokes,mark_at,title,title_at,lettering,ink)

static func draw_face(parent: Node3D, at: Vector3, side: int, strokes: Array, mark_at: Vector2,
		title: String, title_at: Vector2, size: Vector2, ink: String) -> void:
	for stroke: Array in strokes:
		for i in range(0,stroke.size()-2,2):
			var start := Vector2(stroke[i]-4,4-stroke[i+1])*.014
			var end := Vector2(stroke[i+2]-4,4-stroke[i+3])*.014
			var mid := mark_at+(start+end)*.5
			var line := Art.box(parent,at+Vector3(mid.x*side,mid.y,0),
				Vector3(start.distance_to(end)+.011,.013,.008),"fff5dd")
			line.rotation.z = (end-start).angle()*side
	var label := Label3D.new()
	label.text = title
	label.font = ThemeDB.fallback_font
	label.font_size = 64
	label.outline_size = 0
	label.line_spacing = -8
	label.modulate = Color(ink)
	var lines := title.split("\n")
	var width := 0.0
	for line: String in lines:
		width = maxf(width,label.font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,label.font_size).x)
	label.pixel_size = minf(size.x/width,size.y/(label.font.get_height(label.font_size)*lines.size()))
	label.position = at+Vector3(title_at.x*side,title_at.y,side*.002)
	label.rotation.y = PI if side == -1 else 0.0
	parent.add_child(label)
