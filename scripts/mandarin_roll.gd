extends RefCounted

const BASKETS := [Vector2(135,102),Vector2(280,102),Vector2(425,102)]
const VALUES := [50,25,50]
const LAUNCH := Vector2(280,297)
const BONUS_Y := 60.0
const BONUS_POINTS := 100
const BALLS := 5
const TRAVEL := 1.0
const CREAM := Color("fff2d1")
const TEAL := Color("387c74")
const METER := Rect2(167,321,226,16)

var clock := 0.0
var flight := -1.0
var aim := 280.0
var target := Vector2.ZERO
var balls := BALLS
var points := 0
var result := ""

func steer(x: float) -> void:
	if flight < 0.0:
		aim = clampf(x,91,469)

func power() -> float:
	return 1.0-absf(fposmod(clock*1.35,2.0)-1.0)

func bonus_x() -> float:
	return 280+154*sin(clock*1.9)

func launch() -> bool:
	if flight >= 0.0 or balls == 0:
		return false
	flight = 0.0
	balls -= 1
	target = Vector2(aim,lerpf(193.0,38.0,power()))
	return true

func tick(delta: float) -> bool:
	clock += delta
	if flight < 0.0:
		return false
	flight += delta
	if flight < TRAVEL:
		return false
	var gained := 0
	if absf(target.x-bonus_x()) <= 37 and absf(target.y-BONUS_Y) <= 11:
		gained = BONUS_POINTS
		result = "Moving bonus!"
	else:
		for index in BASKETS.size():
			if (target-BASKETS[index]).length() <= 33:
				gained = VALUES[index]
				break
		result = "Basket!" if gained > 0 else ("Roll a little harder" if target.y > 102 else "Missed the basket")
	points += gained
	if gained > 0:
		result += "  +%d" % gained
	flight = -1.0
	return true

func draw(board: Control) -> void:
	board.draw_rect(Rect2(0,0,560,352),Color("283d3f"))
	board.draw_colored_polygon(PackedVector2Array([Vector2(95,47),Vector2(465,47),Vector2(541,306),Vector2(19,306)]),Color("b67a51"))
	for index in 10:
		var y := 121+index*19
		var inset := lerpf(95.0,19.0,(y-47)/259.0)
		board.draw_line(Vector2(inset,y),Vector2(560-inset,y),Color("d8a773"),1.5,true)
	for side in [-1,1]:
		board.draw_line(Vector2(280+side*188,46),Vector2(280+side*261,306),Color("f0bf84"),7,true)
	board.draw_line(Vector2(114,BONUS_Y),Vector2(446,BONUS_Y),Color("895839"),3,true)
	var font := ThemeDB.fallback_font
	board.draw_string(font,Vector2(24,32),"SCORE  %d" % points,HORIZONTAL_ALIGNMENT_LEFT,-1,22,CREAM)
	board.draw_string(font,Vector2(395,32),"ROLLS LEFT  %d" % balls,HORIZONTAL_ALIGNMENT_LEFT,-1,18,CREAM)
	for index in BASKETS.size():
		basket(board,BASKETS[index],str(VALUES[index]),false)
	basket(board,Vector2(bonus_x(),BONUS_Y),"+100",true)
	if flight >= 0.0:
		var t := clampf(flight/TRAVEL,0,1)
		var rolling := LAUNCH.lerp(target,t)
		board.draw_circle(rolling+Vector2(2,3),lerpf(11,6,t),Color("815333"),true,-1,true)
		fruit(board,rolling-Vector2(0,sin(t*PI)*13),lerpf(13,7,t))
	elif balls > 0:
		board.draw_line(LAUNCH,Vector2(aim,119),Color("fff2d187"),2,true)
		board.draw_circle(Vector2(aim,119),4,CREAM,true,-1,true)
		fruit(board,LAUNCH,13)
	board.draw_rect(METER,Color("163239"))
	board.draw_rect(Rect2(METER.position+Vector2(METER.size.x*.37,0),Vector2(METER.size.x*.42,METER.size.y)),Color("668b66"))
	board.draw_rect(Rect2(METER.position+Vector2(METER.size.x*.79,0),Vector2(METER.size.x*.14,METER.size.y)),Color("c69b55"))
	var needle := METER.position.x+METER.size.x*power()
	board.draw_line(Vector2(needle,METER.position.y-2),Vector2(needle,METER.end.y+2),CREAM,3,true)
	board.draw_rect(METER,CREAM,false,1)
	board.draw_string(font,Vector2(89,334),"POWER",HORIZONTAL_ALIGNMENT_LEFT,-1,15,CREAM)

func basket(board: Control, at: Vector2, label: String, bonus: bool) -> void:
	var rim := Color("ffdb77") if bonus else Color("fbcc89")
	oval(board,at+Vector2(0,10),Vector2(32,16),Color("8d563c"))
	oval(board,at,Vector2(34,19),rim)
	oval(board,at,Vector2(28,13),Color("603f35") if not bonus else TEAL)
	for x in [-20,-10,0,10,20]:
		board.draw_line(at+Vector2(x,13),at+Vector2(x*.84,21),rim,1.5,true)
	var font := ThemeDB.fallback_font
	board.draw_string(font,at+Vector2(-font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x*.5,5),label,HORIZONTAL_ALIGNMENT_LEFT,-1,17,CREAM)

func fruit(board: Control, at: Vector2, radius: float) -> void:
	board.draw_circle(at,radius,Color("e98934"),true,-1,true)
	board.draw_circle(at-Vector2(radius*.25,radius*.25),radius*.65,Color("f8a63c"),true,-1,true)
	board.draw_line(at-Vector2(0,radius*.68),at+Vector2(4,-radius),Color("52824d"),2.5,true)

func oval(board: Control, at: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in 24:
		points.append(at+Vector2.from_angle(index*TAU/24)*radii)
	board.draw_colored_polygon(points,color)
