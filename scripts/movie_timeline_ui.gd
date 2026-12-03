extends Control

# The overview doubles as the precision editor. Moving a cue commits once, on release.
const LABEL_WIDTH := 84
const ROW_HEIGHT := 32
const COLORS := [Color("e4b390"),Color("bdc88c"),Color("91c0d6"),Color("d6a3cc")]
var studio
var held := {}
var cursor_frame := 0
var anchor_x := 0.0

func _ready() -> void:
	custom_minimum_size = Vector2(190,ROW_HEIGHT*4)
	mouse_filter = Control.MOUSE_FILTER_STOP
	accessibility_name = "Movie timeline. Choose a track or drag a cue to retime it."

func lane_keys(index: int) -> Array:
	var shot: Dictionary = studio.shot()
	match index:
		0: return shot.camera
		1: return shot.actors.get(studio.actor_id,[])
		2: return shot.dialogue
		_: return shot.audio

func to_x(frame: int) -> float:
	return LABEL_WIDTH+frame*maxf(1.0,size.x-LABEL_WIDTH-8)/maxf(1,studio.shot().frames-1)

func at_frame(x: float) -> int:
	return clampi(roundi((x-LABEL_WIDTH)*maxf(1,studio.shot().frames-1)/maxf(1,size.x-LABEL_WIDTH-8)),0,studio.shot().frames-1)

func _draw() -> void:
	if studio==null or studio.project.is_empty(): return
	var names := ["Camera",str(studio.actor_name(studio.actor_id)),"Lines","Sound"]
	for lane in 4:
		var y := float(lane*ROW_HEIGHT)
		draw_rect(Rect2(0,y,size.x,ROW_HEIGHT-2),Color("46394a") if lane%2==0 else Color("3d3343"))
		draw_string(get_theme_default_font(),Vector2(5,y+22),names[lane],HORIZONTAL_ALIGNMENT_LEFT,LABEL_WIDTH-9,14,Color("fff2da"))
		for cue in lane_keys(lane):
			var start: int = cue.frame if lane<2 else cue.start
			if not held.is_empty() and held.lane==lane and is_same(held.cue,cue):
				start = cursor_frame
			var x := to_x(start)
			if lane==0 and cue.get("cut",false):
				draw_rect(Rect2(x-3,y+5,6,20),Color("ffd66f"))
			elif lane<2:
				draw_colored_polygon(PackedVector2Array([Vector2(x,y+8),Vector2(x+6,y+15),Vector2(x,y+22),Vector2(x-6,y+15)]),COLORS[lane])
			else:
				var width := maxf(5,to_x(mini(studio.shot().frames-1,start+int(cue.end)-int(cue.start)))-x)
				draw_rect(Rect2(x,y+7,width,18),COLORS[lane])
				if width>26:
					var name: String = cue.get("text",cue.get("name","Audio"))
					draw_string(get_theme_default_font(),Vector2(x+3,y+21),name,HORIZONTAL_ALIGNMENT_LEFT,width-6,13,Color("322734"))
	var head := to_x(studio.frame)
	draw_line(Vector2(head,0),Vector2(head,size.y),Color.WHITE,2)

func _gui_input(event: InputEvent) -> void:
	if studio.busy(): return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			var lane := clampi(floori(event.position.y/ROW_HEIGHT),0,3)
			var frame := at_frame(event.position.x)
			var nearest := {}
			for cue in lane_keys(lane):
				var start: int = cue.frame if lane<2 else cue.start
				if (lane<2 and absf(to_x(start)-event.position.x)<=8) or (lane>=2 and start<=frame and frame<cue.end):
					nearest = cue
					frame = start
					break
			studio.select_tab(["Camera","Cast","Lines","Sound"][lane])
			if not nearest.is_empty():
				if lane==2: studio.inspector.edit_line = studio.shot().dialogue.find(nearest)
				if lane==3: studio.inspector.edit_sound = studio.shot().audio.find(nearest)
			studio.jump_to(frame)
			if not studio.read_only and not nearest.is_empty():
				held = {"lane":lane,"cue":nearest,"start":frame}
				anchor_x = event.position.x
				cursor_frame = frame
		elif not held.is_empty():
			if cursor_frame!=int(held.start): retime()
			held.clear()
			queue_redraw()
		accept_event()
	elif event is InputEventMouseMotion and not held.is_empty():
		var delta_frames := roundi((event.position.x-anchor_x)*maxf(1,studio.shot().frames-1)/maxf(1,size.x-LABEL_WIDTH-8))
		var length := int(held.cue.end-held.cue.start) if int(held.lane)>=2 else 1
		cursor_frame = clampi(held.start+delta_frames,0,studio.shot().frames-length)
		queue_redraw()
		accept_event()

func retime() -> void:
	var lane: int = held.lane
	var keys := lane_keys(lane)
	var cue: Dictionary = held.cue
	if lane<2:
		for key in keys:
			if key.frame==cursor_frame:
				studio.status.text = "There is already a key at that frame."
				return
	studio.push_edit()
	if lane<2:
		keys.erase(cue)
		cue.frame = cursor_frame
		studio.film.put_key(keys,cue)
	else:
		cue.end = int(cue.end)+cursor_frame-int(cue.start)
		cue.start = cursor_frame
	studio.frame = cursor_frame
	studio.changed("Timing updated")
