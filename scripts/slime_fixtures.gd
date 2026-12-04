extends RefCounted

const F = preload("res://scripts/facilities.gd")
const Slime = preload("res://scripts/slime_art.gd")
const Art = Slime.Art
const LESSON_URL := "https://www.youtube.com/watch?v=sj9DTu93MDc"

static func draw(p: Node3D, kind: String) -> void:
	var shelf := kind in [F.SUPPLY_SHELF,F.FINISHED_SHELF]
	var height := 1.08 if shelf else .61
	Art.clay_block(p,Vector3(0,.27,-.07),Vector3(.72,.54,.44),"78aa9f")
	Art.clay_block(p,Vector3(0,.555,-.04),Vector3(.76,.05,.53),"f3d7b3")
	Art.box(p,Vector3(0,.27,.156),Vector3(.65,.43,.012),"9bcbb9")
	for x: float in [-.14,.14]:
		Art.box(p,Vector3(x,.42,.17),Vector3(.084,.018,.018),"e7bb7a")
	if shelf:
		Art.box(p,Vector3(0,.85,-.23),Vector3(.72,.58,.04),"c4d8ba")
		for x: float in [-.35,.35]:
			Art.box(p,Vector3(x,.85,-.04),Vector3(.032,.59,.44),"72a398")
		for y: float in [.80,1.055]:
			Art.clay_block(p,Vector3(0,y,-.04),Vector3(.74,.032,.45),"ecc99a")
		if kind == F.SUPPLY_SHELF:
			for i in 8:
				var at := Vector3((i%4-1.5)*.15,.59+.24*floori(i/4.0),.03)
				Art.disc(p,at+Vector3.UP*.068,Vector3(.108,.068,.108),Slime.COLORS[i])
				Art.disc(p,at+Vector3.UP*.144,Vector3(.116,.012,.116),"f0e1ce")
				Art.box(p,at+Vector3(0,.069,.053),Vector3(.058,.042,.006),"fff2db")
	elif kind == F.GLUE_PUMP:
		for i in 2:
			var x := -.18+i*.36
			Art.disc(p,Vector3(x,.84,-.09),Vector3(.23,.21,.23),["9eddd8","f7edde"][i])
			Art.disc(p,Vector3(x,1.05,-.09),Vector3(.25,.027,.25),"608d8a")
			Art.box(p,Vector3(x,.79,.062),Vector3(.056,.043,.14),"657e82")
			Art.disc(p,Vector3(x,.75,.13),Vector3(.034,.038,.034),"586e76")
			Slime.lettering(p,["CLEAR","PVA"][i],Vector3(x,.93,.032),.00058)
			Art.disc(p,Vector3(x,.595,.13),Vector3(.17,.012,.15),"80a8a1")
	elif kind == F.SLIME_SINK:
		Slime.dish(p,Vector3(0,.61,.02),[Vector2(0,-.025),Vector2(.18,-.02),Vector2(.21,.037),Vector2(.22,.04)],"819f9e")
		Art.disc(p,Vector3(0,.594,.02),Vector3(.058,.004,.058),"4c676c")
		Art.disc(p,Vector3(0,.73,-.18),Vector3(.046,.15,.046),"9aacb0")
		Art.box(p,Vector3(0,.868,-.084),Vector3(.047,.04,.23),"9aacb0")
		Art.disc(p,Vector3(0,.84,.022),Vector3(.042,.035,.042),"83999b")
		Art.oval(p,Vector3(.28,.605,.08),Vector3(.10,.045,.07),"e6b3cd")
	elif kind == F.SLIME_TV:
		Art.box(p,Vector3(0,.71,-.13),Vector3(.09,.27,.07),"474962")
		Art.clay_block(p,Vector3(0,.98,-.11),Vector3(.76,.46,.07),"3d4154")
		var screen := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(.71,.40)
		screen.mesh = quad
		screen.position = Vector3(0,.987,-.069)
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://scripts/slime_tutorial.gdshader")
		mat.set_shader_parameter("lessons",preload("res://assets/plot/slime-tutorial.webp"))
		screen.material_override = mat
		p.add_child(screen)
		var play := Art.box(p,Vector3(.25,.735,-.065),Vector3(.095,.044,.034),"a0d6ae")
		play.name = "TutorialButton"
	var title: String = {F.SUPPLY_SHELF:"SUPPLIES",F.FINISHED_SHELF:"FRESH BATCHES",F.SLIME_SINK:"WASH UP",F.GLUE_PUMP:"GLUE BAR",F.SLIME_TV:"SLIME SCHOOL"}[kind]
	var y := height if shelf else .5
	Art.box(p,Vector3(0,y,.19),Vector3(.67,.083,.025),"f7e5bc")
	Slime.lettering(p,title,Vector3(0,y,.206),.00085)
