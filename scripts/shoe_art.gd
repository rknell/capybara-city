extends RefCounted

const Art = preload("res://scripts/toy_art.gd")

# Saves use these positions. Append new styles and charms.
enum {BARE, BOOTS, UGGS, CROCS, SCHOOL, RUBY, FLIP_FLOPS, DANCE, GUMBOOTS,
	SNEAKERS, HIGH_TOPS, BALLET, HIKING, SLIPPERS, COWBOY, JELLY, MARY_JANES, LOAFERS, SKATES}
const STYLES := ["Bare paws","Boots","UGGs","Crocs","School shoes","Ruby slippers",
	"Flip-flops","Dapper dance shoes","Gumboots","Canvas sneakers","High-tops",
	"Ballet flats","Hiking boots","Bunny slippers","Cowboy boots","Jelly sandals",
	"Mary Janes","Penny loafers","Roller skates"]
const CHARMS := ["None","Mandarin","Daisy","Star","Heart","Frog","Mushroom"]
const PALETTE := [
	[], ["684333","352721","ddad72"], ["c28e5e","8e6046","f5dbad"],
	["8ec9a2","69a990","e0f9ce"], ["3e3547","272331","a49aab"],
	["bd183f","8b1232","ff8092"], ["f57c9c","588c8b","ffe2a0"],
	["30283e","211b2d","f6e3c3"], ["efb637","506d59","fff0a4"],
	["638fb4","f3e6d1","fcf6e7"], ["8b67a8","fff0d9","ffd179"],
	["d594ac","ae698c","f8cedb"], ["748051","433a36","ecaa65"],
	["e9b2c6","b8718e","fff1e7"], ["a4613e","58392f","f1bf7c"],
	["80cdd0","479996","d3f5eb"], ["8d4566","4e3048","e9bd85"],
	["97573b","503227","edbd70"], ["e07579","4d4c72","ffc863"],
]
# Each section holds height, half-width, half-depth and fore-aft offset.
const SOLE := [
	Vector4(.005,0,0,.047), Vector4(.005,.133,.177,.047), Vector4(.015,.158,.203,.062),
	Vector4(.040,.170,.213,.062), Vector4(.056,.162,.205,.062), Vector4(.056,0,0,.062),
]
const LOW_UPPER := [
	Vector4(.024,.153,.196,.062), Vector4(.058,.165,.215,.065),
	Vector4(.100,.166,.209,.060), Vector4(.127,.158,.195,.050),
	Vector4(.146,.149,.172,.035), Vector4(.161,.120,.129,.014),
	Vector4(.170,.072,.076,-.002), Vector4(.174,0,0,-.005),
]
const BOOT_UPPER := [
	Vector4(.024,.153,.193,.062), Vector4(.059,.166,.218,.062),
	Vector4(.105,.167,.209,.053), Vector4(.135,.168,.190,.045),
	Vector4(.160,.200,.218,.056), Vector4(.195,.220,.237,.062),
]
const RING_POINTS := 24

static var shells: Dictionary[Array, ArrayMesh] = {}

static func build(parent: Node3D, style: int, charms := Vector3i.ZERO) -> void:
	var colors: Array = PALETTE[style]
	var main: String = colors[0]
	var sole: String = colors[1]
	var trim: String = colors[2]
	var upper := LOW_UPPER.duplicate()
	match style:
		BOOTS, UGGS, GUMBOOTS, HIKING, COWBOY, HIGH_TOPS, SKATES:
			var top := .260
			match style:
				UGGS, COWBOY: top = .295
				GUMBOOTS: top = .330
				HIKING, SKATES: top = .222
			upper = BOOT_UPPER.duplicate()
			var center := .036 if style == GUMBOOTS else .055
			upper.append(Vector4(top,.228,.238,center))
			shell(parent,upper,main)
			var cuff := [Vector4(top-.033,.226,.237,center),
				Vector4(top-.022,.239,.249,center),
				Vector4(top+.001,.239,.249,center),
				Vector4(top+.013,.227,.237,center),
				Vector4(top+.007,.215,.225,center),
				Vector4(top-.014,.214,.224,center)]
			shell(parent,cuff,trim if style in [UGGS,GUMBOOTS,COWBOY] else main)
			shell(parent,[Vector4(top+.005,.215,.225,center),Vector4(top-.056,.195,.204,center),
				Vector4(top-.094,.179,.185,center),Vector4(top-.094,0,0,center)],sole)
		FLIP_FLOPS, JELLY:
			var band := [Vector3(-.148,.063,.078),Vector3(-.124,.115,.101),
				Vector3(0,.155,.128),Vector3(.124,.115,.101),Vector3(.148,.063,.078)]
			if style == FLIP_FLOPS:
				band[2] = Vector3(0,.112,.216)
			strap(parent,band,.019 if style == FLIP_FLOPS else .029,main)
			if style == JELLY:
				strap(parent,[Vector3(-.139,.065,.163),Vector3(-.074,.103,.206),
					Vector3(0,.106,.223),Vector3(.074,.103,.206),Vector3(.139,.065,.163)],.022,trim)
				Art.box(parent,Vector3(.143,.090,.079),Vector3(.037,.039,.039),trim)
		_:
			if style == CROCS:
				upper[2] = Vector4(.097,.176,.219,.070)
			elif style in [BALLET, MARY_JANES, RUBY]:
				upper[3] = Vector4(.121,.153,.183,.067)
				upper[7] = Vector4(.165,0,0,.051)
			shell(parent,upper,main)
	shell(parent,SOLE,sole)

	match style:
		BOOTS, SCHOOL, SNEAKERS, HIGH_TOPS, HIKING, SKATES:
			var high := style in [BOOTS,HIGH_TOPS,HIKING,SKATES]
			for row in (3 if high else 2):
				var y := .110 + row * (.033 if high else .023)
				var z := .253 if row == 0 else (.265+row*.010 if high else .240)
				Art.oval(parent,Vector3(0,y,z),Vector3(.123,.018,.026),trim).rotation.z = .13 * (-1 if row % 2 else 1)
				for side in [-1,1]:
					Art.oval(parent,Vector3(side*.057,y,z),Vector3(.027,.027,.023),sole)
		CROCS:
			strap(parent,[Vector3(-.164,.094,.004),Vector3(-.116,.134,-.095),
				Vector3(0,.149,-.153),Vector3(.116,.134,-.095),Vector3(.164,.094,.004)],.027,trim)
			for side in [-1,1]:
				Art.oval(parent,Vector3(side*.168,.096,.014),Vector3(.036,.038,.043),sole)
			for slot in 3:
				var at := Vector3((slot-1)*.084,.129 if slot != 1 else .148,.205 if slot != 1 else .218)
				Art.oval(parent,at,Vector3(.047,.015,.042),"436c58").rotation.x = .48
				if charms[slot] > 0:
					charm(parent,at+Vector3(0,.013,.010),charms[slot])
		DANCE:
			shell(parent,[Vector4(.041,.174,.218,.061),Vector4(.051,.178,.223,.061),
				Vector4(.070,.178,.225,.061),Vector4(.081,.165,.213,.061)],trim)
			bow(parent,Vector3(0,.123,.231),trim)
		RUBY, BALLET:
			bow(parent,Vector3(0,.132,.211),trim)
			if style == RUBY:
				for x in [-.104,-.060,.061,.105]:
					Art.box(parent,Vector3(x,.098,.269-absf(x)*.37),Vector3.ONE*.018,trim).rotation.z = .78
		SLIPPERS:
			for side in [-1,1]:
				var ear := Art.oval(parent,Vector3(side*.062,.157,.247),Vector3(.056,.132,.044),trim)
				ear.rotation.z = -side*.23
				Art.oval(parent,Vector3(side*.064,.159,.270),Vector3(.030,.085,.017),main)
				Art.oval(parent,Vector3(side*.043,.103,.268),Vector3(.019,.023,.018),"514158")
			Art.oval(parent,Vector3(0,.078,.277),Vector3(.027,.019,.019),"b86279")
		COWBOY:
			for side in [-1,1]:
				strap(parent,[Vector3(side*.035,.205,.291),Vector3(side*.079,.248,.283),
					Vector3(side*.131,.229,.258)],.017,trim)
		MARY_JANES, LOAFERS:
			strap(parent,[Vector3(-.132,.091,.185),Vector3(-.077,.123,.224),
				Vector3(0,.139,.235),Vector3(.077,.123,.224),Vector3(.132,.091,.185)],
				.033,sole)
			Art.box(parent,Vector3(.077 if style == MARY_JANES else 0,.139,.239),
				Vector3(.042,.026,.040),trim)
	if style == SKATES:
		for side in [-1,1]:
			for depth in [-.079,.178]:
				var wheel := Art.disc(parent,Vector3(side*.136,.047,depth),Vector3(.088,.061,.088),trim)
				wheel.rotation.z = PI*.5
				Art.oval(parent,Vector3(side*.169,.047,depth),Vector3(.015,.043,.043),sole)

static func shell(parent: Node3D, profile: Array, color: String) -> void:
	if not shells.has(profile):
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for row in profile.size()-1:
			var low: Vector4 = profile[row]
			var high: Vector4 = profile[row+1]
			for index in RING_POINTS:
				var a := TAU * index / RING_POINTS
				var b := TAU * ((index+1) % RING_POINTS) / RING_POINTS
				var p := Vector3(low.y*sin(a),low.x,low.w+low.z*cos(a))
				var q := Vector3(low.y*sin(b),low.x,low.w+low.z*cos(b))
				var r := Vector3(high.y*sin(a),high.x,high.w+high.z*cos(a))
				var s := Vector3(high.y*sin(b),high.x,high.w+high.z*cos(b))
				for point in [p,r,q,q,r,s]:
					surface.add_vertex(point)
		surface.index()
		surface.generate_normals()
		shells[profile] = surface.commit()
	Art.piece(parent,shells[profile],Vector3.ZERO,Vector3.ONE,color)

static func strap(parent: Node3D, points: Array, width: float, color: String) -> void:
	for index in points.size()-1:
		var start: Vector3 = points[index]
		var end: Vector3 = points[index+1]
		var segment := Art.oval(parent,(start+end)*.5,Vector3(width,width*1.45,start.distance_to(end)+width),color)
		segment.basis = Basis.looking_at(end-start).scaled_local(segment.scale)

static func bow(parent: Node3D, at: Vector3, color: String) -> void:
	for side in [-1,1]:
		Art.oval(parent,at+Vector3(side*.043,0,0),Vector3(.096,.036,.045),color).rotation.z = side*.30
	Art.oval(parent,at+Vector3(0,.003,.015),Vector3(.035,.040,.033),color)

static func charm(parent: Node3D, at: Vector3, selection: int) -> void:
	var pin := Node3D.new()
	pin.name = CHARMS[selection]
	pin.position = at
	pin.rotation.x = .42
	parent.add_child(pin)
	match selection:
		1:
			Art.oval(pin,Vector3.ZERO,Vector3(.062,.029,.058),"ffa238")
			Art.oval(pin,Vector3(.015,.011,-.026),Vector3(.033,.012,.021),"578743").rotation.y = -.55
		2:
			for i in 5:
				var angle := TAU*i/5
				Art.oval(pin,Vector3(sin(angle),0,cos(angle))*.024,Vector3(.028,.018,.028),"fff8da")
			Art.oval(pin,Vector3.UP*.008,Vector3(.031,.018,.031),"ffc24c")
		3:
			for i in 5:
				var angle := TAU*i/5+PI
				var ray := Art.oval(pin,Vector3(sin(angle),0,cos(angle))*.017,Vector3(.026,.018,.047),"ffd258")
				ray.rotation.y = angle
		4:
			for side in [-1,1]:
				Art.oval(pin,Vector3(side*.013,0,0),Vector3(.037,.022,.061),"ff6896").rotation.y = -side*.55
		5:
			Art.oval(pin,Vector3.ZERO,Vector3(.063,.022,.042),"75bc48")
			for side in [-1,1]:
				Art.oval(pin,Vector3(side*.019,.006,-.014),Vector3(.024,.024,.026),"a5d76b")
				Art.oval(pin,Vector3(side*.019,.018,-.012),Vector3(.010,.012,.011),"36493c")
		6:
			Art.oval(pin,Vector3(0,0,.012),Vector3(.031,.018,.047),"fff0cd")
			Art.oval(pin,Vector3(0,.004,-.010),Vector3(.064,.024,.042),"d95260")
			for x in [-.015,.013]:
				Art.oval(pin,Vector3(x,.015,-.009),Vector3(.013,.010,.012),"fff0cd")
