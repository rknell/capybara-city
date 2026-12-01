extends RefCounted

const Art = preload("res://scripts/toy_art.gd")
const NAMES := ["capybara","dugong","tardigrade"]
const COLORS := ["dba573","8abcc8","a6bd87"]
const SHADOWS := ["99694d","558797","6d8657"]
const SIZES := [Vector2(35,27),Vector2(39,23),Vector2(32,26)]
const BED := Rect2(24,54,512,232)
const TRIES := 3
const CENTERED_GRIP_CHANCE := 1.0-pow(.5,1.0/TRIES)
const PRIZES := [
	[0,Vector2(83,111)],[1,Vector2(175,95)],[2,Vector2(284,122)],[0,Vector2(390,99)],[1,Vector2(483,121)],
	[2,Vector2(113,212)],[0,Vector2(220,226)],[1,Vector2(318,198)],[2,Vector2(420,222)],[0,Vector2(493,206)],
	[2,Vector2(126,84)],[1,Vector2(232,89)],[0,Vector2(333,87)],[2,Vector2(439,91)],
	[1,Vector2(61,164)],[0,Vector2(148,151)],[2,Vector2(205,159)],[1,Vector2(353,151)],
	[0,Vector2(437,157)],[2,Vector2(500,163)],
	[0,Vector2(65,245)],[1,Vector2(164,255)],[2,Vector2(266,259)],[0,Vector2(324,247)],
]

static func grab(at: Vector2, moved := {}) -> int:
	var nearest := -1
	var distance := 1.0
	for index in PRIZES.size():
		var prize: Array = PRIZES[index]
		var offset: Vector2 = (moved.get(index,prize[1])-at)/SIZES[prize[0]]
		var alignment := offset.length_squared()
		if alignment <= distance:
			nearest = index
			distance = alignment
	return nearest

static func grip_chance(at: Vector2, prize: int, moved := {}) -> float:
	if prize < 0:
		return 0.0
	var entry: Array = PRIZES[prize]
	var offset: Vector2 = (at-moved.get(prize,entry[1]))/SIZES[entry[0]]
	return lerpf(CENTERED_GRIP_CHANCE,.10,smoothstep(.4,1.0,offset.length()))

static func build(parent: Node3D, at: Vector3, size: float, kind: int) -> Node3D:
	var toy := Node3D.new()
	toy.position = at
	toy.scale = Vector3.ONE*size
	parent.add_child(toy)
	var color: String = COLORS[kind]
	var shadow: String = SHADOWS[kind]
	var eye := "382d3a"
	match kind:
		0:
			Art.oval(toy,Vector3(0,-.08,-.08),Vector3(.78,.70,.89),color)
			Art.oval(toy,Vector3(0,.12,.24),Vector3(.66,.54,.66),color)
			Art.oval(toy,Vector3(0,.04,.51),Vector3(.46,.29,.26),shadow)
			for side in [-1,1]:
				Art.oval(toy,Vector3(side*.23,.37,.10),Vector3(.17,.20,.13),shadow)
				Art.oval(toy,Vector3(side*.23,.18,.45),Vector3(.064,.074,.044),eye)
				for z in [-.37,.23]:
					Art.oval(toy,Vector3(side*.24,-.37,z),Vector3(.21,.22,.21),shadow)
		1:
			Art.oval(toy,Vector3(0,0,-.05),Vector3(.62,.54,1.16),color)
			Art.oval(toy,Vector3(0,-.12,.44),Vector3(.48,.30,.40),shadow)
			for side in [-1,1]:
				Art.oval(toy,Vector3(side*.22,.07,.44),Vector3(.065,.074,.044),eye)
				Art.oval(toy,Vector3(side*.33,-.11,.14),Vector3(.28,.15,.39),shadow).rotation.z = side*.4
				Art.oval(toy,Vector3(side*.18,0,-.59),Vector3(.48,.14,.24),color).rotation.y = side*.32
		2:
			for row in 4:
				var z := .32-row*.20
				Art.oval(toy,Vector3(0,.02,z),Vector3(.68,.55,.45),color if row%2 == 0 else shadow)
				for side in [-1,1]:
					Art.oval(toy,Vector3(side*.30,-.18,z),Vector3(.23,.24,.19),color)
			Art.oval(toy,Vector3(0,-.06,.53),Vector3(.22,.18,.12),shadow)
			for side in [-1,1]:
				Art.oval(toy,Vector3(side*.17,.12,.49),Vector3(.062,.075,.04),eye)
	return toy
