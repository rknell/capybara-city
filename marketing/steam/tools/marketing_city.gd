extends "res://scripts/title_city.gd"
## A decorated, playable example town built with the game's existing catalogue.
## Layout staging only: no additional game features or screenshot overlays.
func _build_city() -> void:
	super._build_city()
	var editor := town.editor
	# Complete the western quarter with staffed entertainment and wellbeing venues.
	for segment in [[Vector2i(-27,8),Vector2i(-27,28)],
			[Vector2i(-27,18),Vector2i(-10,18)],
			[Vector2i(-27,28),Vector2i(4,28)],
			[Vector2i(4,22),Vector2i(4,28)]]:
		editor.tool = "Road"
		editor.start_road(editor.center(segment[0]))
		editor.extend_road(editor.center(segment[1]))
		editor.commit()
	var bunk_count := 0
	for key: Vector4i in editor.pieces.keys():
		if editor.pieces[key][0] in Facilities.BEDS and bunk_count < 8:
			editor.replace_style(key,"Bunk bed")
			bunk_count += 1
	for plan in [[Facilities.SKINCARE,Vector2i(-23,11),"8b727f"],
			[Facilities.SUSHI,Vector2i(-15,11),"9a7762"],
			[Facilities.ARCADE,Vector2i(-23,21),"726582"],
			[Facilities.POTTERY,Vector2i(-15,21),"b47f61"]]:
		var bounds := editor.template_bounds(plan[1],plan[0],0).grow(1)
		var cleared := editor.pieces.duplicate()
		for key: Vector4i in cleared.keys():
			if bounds.has_point(Vector2i(key.y,key.z)) and key.w == 1:
				cleared.erase(key)
		editor.apply(cleared)
		var id := editor.structure_template(plan[1],plan[0])
		if not id.is_empty():
			venues[plan[0]] = id
			var room = town.home.graph.structure_rooms.get(id)
			if room != null:
				_add_roof(room.cells,plan[2],false)
			for i in 2:
				var spawn: Vector2i = plan[1]+Vector2i(2+i,5)
				var member := town._spawn_resident("marketing-%s-%d" % [plan[0],i],
					["Pudding","Cinnamon"][i]+str(town.residents.size()),["ecc38e","fff4d8"][i],
					Vector2i(1+i,0),false,editor.center(spawn))
				town.home.register_resident(member)
				town.hud.add_resident(member,town.residents.size()-1)
				# Each added resident receives a real bed in an existing house.
				var beds := town.home.free_beds()
				if not beds.is_empty():
					town.home.add_resident(member,beds.front())
				var routine = town.home.routines[member]
				routine.chooses_own_activities = true
				if i == 0 and town.home.has_reachable_bed(member):
					town.home.assign_facility(id,member,true)
			print("Added city venue: "+plan[0])
		else:
			print("Skipped city venue %s: %s" % [plan[0],editor.status])
	var landscape := editor.pieces.duplicate()
	for id: String in editor.structures:
		var site: Dictionary = editor.structures[id]
		if site.type not in Facilities.OUTDOOR_VENUES:
			var anchor: Vector2i = site.cell
			var dimensions := editor.template_size(site.type,0)
			var lantern := Vector4i(0,anchor.x+1,anchor.y+dimensions.y,5)
			# A wall-mounted porch light is a normal player-placeable fixture.
			landscape[lantern] = [editor.Cottage.LIGHTS[0],0]
	var added := 0
	for x in range(-27,32):
		for z in range(-15,30):
			var cell := Vector2i(x,z)
			var key := Vector4i(0,x,z,1)
			if landscape.has(key) or landscape.has(Vector4i(0,x,z,0)) or editor.sidewalks.has(cell):
				continue
			var border := x in [-27,31] or z in [-15,29]
			var item := ""
			if border and posmod(x+z,3) == 0:
				item = "Cherry blossom" if posmod(x-z,2) == 0 else "Tree"
			elif posmod(x*3+z,11) == 0:
				item = "Clipped hedge"
			elif posmod(x+z*2,9) == 0:
				item = ["Lavender bed","Daisy border","Wildflower patch","Tulip planter"][posmod(x+z,4)]
			elif posmod(x+z*3,37) == 0:
				item = "Garden lantern"
			if not item.is_empty() and editor.fits(key,[item,0]):
				landscape[key] = [item,0]
				added += 1
	editor.apply(landscape)
	editor.history.clear()
	print("Landscaped example city: %d additional catalogue decorations" % added)
