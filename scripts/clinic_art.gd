extends RefCounted

const Art = preload("res://scripts/toy_art.gd")
const STICKERS := ["Orange","Star","I was brave!"]
const INK := "3f686d"
const MINT := "91c8b5"
const CREAM := "fff1d4"

static func draw_dispenser(parent: Node3D) -> void:
	Art.box(parent,Vector3(0,.065,0),Vector3(.49,.13,.36),INK)
	Art.box(parent,Vector3(0,.36,0),Vector3(.41,.62,.30),"e6a993")
	Art.box(parent,Vector3(0,.69,0),Vector3(.46,.075,.35),MINT)
	Art.box(parent,Vector3(0,.50,.154),Vector3(.37,.26,.021),CREAM)
	label(parent,"STICKERS",Vector3(0,.575,.172),40,.0014,INK)
	for i in STICKERS.size():
		sticker(parent,Vector3(-.105+i*.105,.475,.175),.085,i+1)
	Art.box(parent,Vector3(0,.25,.155),Vector3(.23,.067,.028),INK)
	Art.box(parent,Vector3(0,.237,.199),Vector3(.17,.013,.093),CREAM)

static func duck(parent: Node3D, at: Vector3, size: float) -> void:
	Art.oval(parent,at,Vector3(.87,.48,.29)*size,"f0bc54")
	Art.oval(parent,at+Vector3(.21,.20,.039)*size,Vector3(.42,.44,.31)*size,"f7ce65")
	Art.oval(parent,at+Vector3(.414,.18,.045)*size,Vector3(.28,.14,.19)*size,"e88b48")
	Art.oval(parent,at+Vector3(.26,.26,.177)*size,Vector3.ONE*size*.083,INK)

static func sticker(parent: Node3D, at: Vector3, size: float, index: int) -> void:
	var paint: String = ["ed9b55","f1ca61","a4cfc0"][index-1]
	Art.oval(parent,at,Vector3(size,size,.026),CREAM)
	if index == 1:
		Art.oval(parent,at+Vector3(0,-size*.035,.014),Vector3(size*.65,size*.65,.02),paint)
		Art.oval(parent,at+Vector3(size*.10,size*.28,.020),Vector3(size*.34,size*.13,.014),"739d6a").rotation.z = .53
	elif index == 2:
		label(parent,"★",at+Vector3.BACK*.019,52,size*.018,paint)
	else:
		label(parent,"I WAS\nBRAVE!",at+Vector3.BACK*.019,40,size*.0045,INK)

static func label(parent: Node3D, content: String, at: Vector3, font_size: int, pixel_size: float, color: String) -> void:
	var text := Label3D.new()
	text.text = content
	text.position = at
	text.font_size = font_size
	text.pixel_size = pixel_size
	text.modulate = Color(color)
	text.outline_size = 0
	parent.add_child(text)
