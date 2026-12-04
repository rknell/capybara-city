extends SceneTree

const Resident = preload("res://scripts/resident.gd")
const Visit = preload("res://scripts/clothes_visit.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func run() -> void:
	var suits: Array = Resident.Wardrobe.ANIMAL_SUITS.keys().slice(6)
	check(suits.size() == 14,"14 distinct new animals")
	check("Ulysses butterfly onesie" in suits and "Call duck onesie" in suits,"requested replacements")
	check(not suits.any(func(label): return "bat" in label.to_lower() or "moth" in label.to_lower() or "ferret" in label.to_lower() or "goose" in label.to_lower()),"excluded animals are absent")
	check("Frog onesie" in suits and "Quokka onesie" not in suits,"frog replaces quokka in the same slot")
	var last_old := Resident.CLOTHES.find("Sunrise workout set")
	check(Resident.CLOTHES.slice(last_old+1) == suits,"new suits append after all saved clothing indices")
	check(Resident.CLOTHES.find("Teal swimsuit") == Resident.CLOTHES.find("Honey bear onesie")+1,"existing swim indices preserved")
	for i in 80:
		var choices := Visit.outfit_trials("Casual","onesie-customer-%d" % i)
		check(choices.size() == 3 and choices[0] != choices[1] and choices[1] != choices[2] and choices[0] != choices[2],"three distinct fitting choices")
		check(choices.any(func(index): return Resident.CLOTHES[index] in Resident.Wardrobe.ANIMAL_SUITS),"fittings include a sought-after onesie")
	check(Visit.preference_distance("Axolotl onesie",.5) < Visit.palette_distance("Axolotl onesie",.5),"waggly details increase desirability")
	var curve_parent := Node3D.new()
	root.add_child(curve_parent)
	var curve := preload("res://scripts/animal_suit_details.gd")._tapered_curve(curve_parent,PackedVector3Array([Vector3.ZERO,Vector3.UP,Vector3.UP*2]),.10,.02,"ffffff")
	var normals: PackedVector3Array = curve.mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
	check(normals[12].dot(Vector3.LEFT) > .5,"curved plush pieces have outward-facing surfaces")
	curve_parent.queue_free()
	var resident := Resident.new()
	root.add_child(resident)
	resident.assemble("Onesie test","ecc38e","",Vector2i.ZERO,false)
	for label: String in suits:
		check(Resident.default_clothes().count(label) == 1,label+" appears once in picker")
		resident.wear(false,Resident.CLOTHES.find(label))
		await process_frame
		var motion = resident.clothing_mesh.get_node("OnesieMotion")
		check(motion.parts.size() >= 2,label+" has multiple animated details")
		var hood := resident.head_space.get_node("AnimalHood")
		if label == "Frog onesie":
			check(hood.find_children("GooglyEye*","",true,false).size() == 2,"frog has two eye sockets")
			check(hood.find_children("WobblyPupil*","",true,false).size() == 2,"frog pupils move independently")
		if label == "Seal onesie":
			check(hood.find_children("SealWhisker*","",true,false).size() == 6,"seal has six animated whiskers")
		if label == "Highland cow onesie":
			check(hood.find_children("HighlandHorn*","",true,false).size() == 2,"highland cow has two curved horns")
			check(hood.find_children("HighlandFringe*","",true,false).size() == 7,"highland cow has seven independently moving locks")
			check(hood.find_children("HighlandEar*","",true,false).size() == 2,"highland cow has two floppy ears")
			check(resident.clothing_mesh.has_node("HighlandCowbell"),"highland cow has a swinging cowbell")
			check(resident.legs.all(func(leg): return leg.get_child(0).has_node("HighlandHoof")),"hoof slippers follow the walking feet")
		if label == "Call duck onesie":
			check(hood.find_children("DuckEye*","",true,false).size() == 2,"duck has a complete character face")
			check(motion.parts.filter(func(part): return str(part.node.name).begins_with("DuckWing")).size() == 2,"duck has two animated feathered wings")
			check(resident.legs.all(func(leg): return leg.get_child(0).has_node("DuckSlipper")),"duck slippers follow both leg joints")
		if label == "Fennec fox onesie":
			check(hood.find_children("FennecEar*","",true,false).size() == 2,"fennec has two sewn ear hinges")
		check(resident.head_space.has_node("AnimalHood") and not resident.ears[0].visible,label+" hood follows head")
		motion.set_physics_process(false)
		for step in 90:
			resident.position.x += 3.3/60.0
			motion._physics_process(1.0/60.0)
		var moving: Vector3 = motion.parts[0].offset
		check(moving.length() > .03,label+" responds to walking")
		for step in 120:
			motion._physics_process(1.0/60.0)
		check(motion.parts[0].offset.length() < .03,label+" settles after walking")
		resident.visual.rotation.y += .8
		motion._physics_process(1.0/60.0)
		check(motion.parts[0].velocity.length() > .01,label+" responds to turning")
		var old_motion = weakref(motion)
		resident.wear(false,0)
		await process_frame
		await process_frame
		check(resident.legs.all(func(leg): return not leg.get_child(0).has_node("HighlandHoof")),"hoof slippers are removed with outfit")
		check(resident.legs.all(func(leg): return not leg.get_child(0).has_node("DuckSlipper")),"costume slippers are removed with outfit")
		check(old_motion.get_ref() == null and not resident.head_space.has_node("AnimalHood"),label+" removes motion and hood cleanly")
	resident.queue_free()
	await process_frame
	print("Animal onesies: ",failures," failures")
	quit(1 if failures else 0)
