extends RefCounted

const Art = preload("res://scripts/toy_art.gd")
const Facilities = preload("res://scripts/facilities.gd")

static func draw(parent: Node3D, item: String, long_fixture := true) -> void:
	match item:
		"Clothes rack":
			for x in [-.29,.29]:
				Art.box(parent,Vector3(x,.43,0),Vector3(.055,.86,.055),"b27e66")
			Art.box(parent,Vector3(0,.85,0),Vector3(.64,.055,.055),"b27e66")
			for i in 3:
				var x := -.18 + i*.18
				var color: String = ["dd889a","83b8aa","e9bb69"][i]
				Art.box(parent,Vector3(x,.58,0),Vector3(.09,.34,.25),color)
		"Fitting mirror":
			Art.box(parent,Vector3(0,.06,0),Vector3(.55,.12,.40),"bf8c71")
			Art.box(parent,Vector3(0,.59,-.09),Vector3(.51,1.06,.10),"d996a7")
			Art.box(parent,Vector3(0,.59,-.027),Vector3(.42,.96,.04),"a8cbd7")
		"Coffee counter":
			Art.box(parent,Vector3(0,.33,0),Vector3(.68,.66,.57),"ba876b")
			Art.box(parent,Vector3(0,.68,0),Vector3(.72,.09,.64),"ecd0aa")
			Art.box(parent,Vector3(-.13,.83,-.06),Vector3(.33,.23,.28),"779d91")
			Art.disc(parent,Vector3(.19,.76,.11),Vector3(.12,.12,.12),"fff0d5")
		"Range":
			Art.box(parent,Vector3(0,.33,0),Vector3(.68,.66,.59),"d0dcd9")
			Art.box(parent,Vector3(0,.29,.30),Vector3(.48,.29,.04),"617881")
			Art.box(parent,Vector3(0,.49,.32),Vector3(.44,.055,.07),"a4aeb3")
			for x in [-.16,.16]:
				Art.disc(parent,Vector3(x,.68,0),Vector3(.23,.04,.23),"526169")
		"Café table","Dining table":
			var color := "8ab7a0" if item == "Café table" else "ce8f83"
			Art.disc(parent,Vector3(0,.29,0),Vector3(.14,.57,.14),"af8267")
			Art.disc(parent,Vector3(0,.55,0),Vector3(.68,.09,.65),color)
			Art.disc(parent,Vector3(.07,.60,.02),Vector3(.22,.03,.22),"fff2d8")
			Art.disc(parent,Vector3(-.16,.63,-.13),Vector3(.09,.09,.09),"e9be78")
		"Teacher desk","Student desk","Dispatch desk":
			var height := .39 if item == "Student desk" else .60
			var color: String = {"Student desk":"e4b77f","Teacher desk":"8faf86","Dispatch desk":"8397b2"}[item]
			for x in [-.23,.23]:
				Art.box(parent,Vector3(x,height/2,0),Vector3(.10,height,.43),"af8267")
			Art.box(parent,Vector3(0,height,0),Vector3(.69,.085,.48),color)
			Art.box(parent,Vector3(-.10,height+.06,.01),Vector3(.22,.035,.20),"fff1d6")
			if item == "Dispatch desk":
				Art.box(parent,Vector3(.17,height+.14,-.09),Vector3(.21,.19,.09),"566b87")
		"Evidence locker":
			Art.box(parent,Vector3(0,.48,0),Vector3(.63,.96,.51),"8195ac")
			for y in [.25,.70]:
				Art.box(parent,Vector3(0,y,.268),Vector3(.52,.38,.04),"a5b7c6")
				Art.box(parent,Vector3(.13,y,.30),Vector3(.13,.035,.04),"617180")
		"Weights rack":
			for x in [-.24,.24]:
				Art.box(parent,Vector3(x,.28,0),Vector3(.08,.56,.43),"77788f")
			Art.box(parent,Vector3(0,.31,0),Vector3(.66,.08,.38),"9094aa")
			for z in [-.09,.09]:
				Art.box(parent,Vector3(0,.40,z),Vector3(.40,.045,.045),"dac6af")
				for x in [-.20,.20]:
					Art.box(parent,Vector3(x,.40,z),Vector3(.10,.14,.15),"a986b4")
		"Exercise mat":
			Art.box(parent,Vector3(0,.045,0),Vector3(.53,.09,.69),"a591ca")
			for z in [-.25,.25]:
				Art.box(parent,Vector3(0,.092,z),Vector3(.50,.012,.035),"d5c5eb")
		"Waiting chair":
			Art.box(parent,Vector3(0,.18,0),Vector3(.30,.34,.33),"b78b71")
			Art.box(parent,Vector3(0,.35,0),Vector3(.60,.10,.55),"a0c7bc")
			Art.box(parent,Vector3(0,.55,-.23),Vector3(.60,.37,.09),"a0c7bc")
		Facilities.EXAM_TABLE:
			var center := .4 if long_fixture else 0.0
			var length := 1.56 if long_fixture else .77
			for z: float in [center-length*.29,center+length*.29]:
				Art.box(parent,Vector3(0,.21,z),Vector3(.21,.42,.13),"819a9e")
				Art.box(parent,Vector3(0,.07,z),Vector3(.59,.10,.18),"a2b7b7")
			Art.box(parent,Vector3(0,.43,center),Vector3(.72,.10,length),"769e9d")
			Art.box(parent,Vector3(0,.51,center),Vector3(.74,.10,length),"9ac8c3")
			Art.box(parent,Vector3(0,.565,center),Vector3(.60,.018,length-.06),"f4f0df")
			Art.oval(parent,Vector3(0,.58,center-length*.32),Vector3(.55,.10,length*.25),"fff9e7")
