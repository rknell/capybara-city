extends RefCounted

const Art = preload("res://scripts/toy_art.gd")
const STUFFIES := ["Bunny stuffie","Capybara stuffie"]
const SQUISHIES := ["Strawberry squishy","Marshmallow squishy"]
const SLIME := "Starberry slime"
const ITEMS := STUFFIES + SQUISHIES + [SLIME]
const PLAY := "Play with toys"
const SECONDS := 5.4
const MIX_INS := ["Sprinkles","Pearls","Star confetti"]
const MAX_BATCHES := 10

static func prompt(kind: String) -> String:
	if kind == SLIME:
		return "Play with slime"
	if kind in STUFFIES:
		return "Cuddle the " + kind.to_lower()
	return "Squeeze the " + kind.to_lower()

static func draw(parent: Node3D, kind: String, recipe: Array = []) -> void:
	var toy := Node3D.new()
	toy.name = "Toy"
	parent.add_child(toy)
	match kind:
		SLIME:
			Art.disc(parent,Vector3.UP*.041,Vector3(.38,.082,.35),"b99ce5")
			Art.disc(parent,Vector3.UP*.085,Vector3(.41,.038,.38),"dfcafa")
			var jelly := Art.oval(toy,Vector3.UP*.137,Vector3(.36,.125,.33),"8ce5bd")
			var glaze := Art.material("8ce5bd").duplicate() as StandardMaterial3D
			glaze.roughness = .19
			jelly.material_override = glaze
			Art.oval(toy,Vector3(-.089,.185,.032),Vector3(.085,.015,.038),"e9fff4")
			for spot: Vector3 in [Vector3(.076,.188,.058),Vector3(-.024,.198,-.06),Vector3(.022,.187,.109)]:
				star(toy,spot,"fff4a9")
			var mix := Node3D.new()
			mix.name = "MixIns"
			toy.add_child(mix)
			for ingredient: String in recipe:
				add_mix_in(mix,ingredient,false)
		"Bunny stuffie","Capybara stuffie":
			var bunny := kind == STUFFIES[0]
			var fur := "c7aff0" if bunny else "c7956d"
			var accent := "f0d6f4" if bunny else "ecd0a5"
			Art.oval(toy,Vector3(0,.112,0),Vector3(.233,.218,.19),fur)
			Art.oval(toy,Vector3(0,.239,.026),Vector3(.251,.185,.215),fur)
			Art.oval(toy,Vector3(0,.201,.116),Vector3(.13,.077,.062),accent)
			Art.oval(toy,Vector3(0,.223,.148),Vector3(.036,.023,.014),"805a71")
			for side in [-1.0,1.0]:
				Art.oval(toy,Vector3(side*.088,.044,.071),Vector3(.095,.085,.106),accent)
				Art.oval(toy,Vector3(side*.107,.122,.055),Vector3(.075,.10,.082),fur).rotation.z = side*.30
				var ear_size := Vector3(.070,.151,.059) if bunny else Vector3(.065,.067,.051)
				var ear_at := Vector3(side*.082,.354 if bunny else .315,.008)
				Art.oval(toy,ear_at,ear_size,fur).rotation.z = -side*.20
				Art.oval(toy,ear_at+Vector3.BACK*.023,ear_size*.63,accent).rotation.z = -side*.20
			face(toy,.252,.126,.058)
		"Strawberry squishy":
			Art.oval(toy,Vector3(0,.109,0),Vector3(.286,.218,.215),"fa8294")
			Art.oval(toy,Vector3(0,.065,.005),Vector3(.217,.13,.177),"fa8294")
			for i in 5:
				var angle := i*TAU/5
				var leaf := Art.oval(toy,Vector3(cos(angle)*.053,.205,sin(angle)*.053),Vector3(.104,.031,.053),"83b78b")
				leaf.rotation.y = -angle
			for side in [-1.0,1.0]:
				for height in [.062,.158]:
					Art.oval(toy,Vector3(side*.093,height,.071),Vector3(.016,.027,.013),"ffdf9b").rotation.z = side*.30
			face(toy,.115,.105,.049)
		"Marshmallow squishy":
			var marshmallow := Art.oval(toy,Vector3.UP*.108,Vector3(.299,.216,.216),"fff1de")
			marshmallow.material_override = Art.clay_material("fff1de")
			for side in [-1.0,1.0]:
				Art.oval(toy,Vector3(side*.090,.180,0),Vector3(.082,.081,.09),"ffe8d5")
			face(toy,.118,.106,.059)

static func face(toy: Node3D, y: float, z: float, half_width: float) -> void:
	for side in [-1.0,1.0]:
		Art.oval(toy,Vector3(side*half_width,y,z),Vector3(.022,.031,.013),"514051")
		Art.oval(toy,Vector3(side*(half_width+.025),y-.019,z-.010),Vector3(.031,.018,.012),"f49ea6")
	Art.oval(toy,Vector3(0,y-.026,z+.007),Vector3(.028,.018,.012),"8c5264")


static func star(parent: Node3D, at: Vector3, color: String) -> void:
	for angle in [0.0,PI/2]:
		Art.oval(parent,at,Vector3(.052,.015,.017),color).rotation.y = angle

static func valid_recipe(value: Variant) -> bool:
	return value is Array and value.size() <= MAX_BATCHES*MIX_INS.size() and MIX_INS.all(func(k): return value.count(k) <= MAX_BATCHES) and value.all(func(kind): return kind in MIX_INS)

static func add_mix_in(mix: Node3D, kind: String, dropping := true) -> void:
	var batch := Node3D.new()
	mix.add_child(batch)
	for index in 7:
		var angle := randf_range(0.0,TAU)
		var distance := randf_range(.021,.136)
		var at := Vector3(cos(angle)*distance,.200-.034*pow(distance/.136,2.0),sin(angle)*distance)
		var crumb := Node3D.new()
		batch.add_child(crumb)
		match kind:
			"Sprinkles":
				var paint: String = ["ff7391","ffc34b","88a2ff","fca5e5"][index%4]
				Art.oval(crumb,Vector3.ZERO,Vector3(.043,.018,.019),paint).rotation.y = angle
			"Pearls":
				Art.oval(crumb,Vector3.ZERO,Vector3.ONE*.029,"fff5ea" if index%2 == 0 else "ebb6fc")
			"Star confetti":
				star(crumb,Vector3.ZERO,"ffc557" if index%2 == 0 else "fa86b9")
		crumb.position = at
		if dropping:
			crumb.position += Vector3.UP*randf_range(.25,.45)
			crumb.create_tween().tween_property(crumb,"position",at,randf_range(.28,.52)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
