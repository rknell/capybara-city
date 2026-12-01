extends Node2D

enum {
	SOAK, ORBIT, OCARINA, MANDARIN, NOODLES, PUDDLES, SPRINGS, RACE, SNOW, MOCHI,
}

const POSTERS := [
	"The Big Soak poster", "Capybara in Orbit poster", "Ocarina of the Pond poster",
	"The Great Mandarin Caper poster", "Capy Noodle Club poster", "Puddle Patrol poster",
	"Secret of the Hot Springs poster", "Fast and Furriest poster", "Capybara Snow Day poster",
	"Midnight Mochi poster",
]
const SIZE := Vector2i(320,112)
const CREAM := Color("fff0cb")
const INK := Color("40283a")
const FUR := Color("eab469")

var lineup: Array[int] = []
var film := -1
var elapsed := 0.0
var muzzle := StyleBoxFlat.new()

func _ready() -> void:
	muzzle.bg_color = FUR
	muzzle.set_corner_radius_all(11)

func next_short() -> void:
	if lineup.is_empty():
		for index in POSTERS.size():
			lineup.append(index)
		lineup.shuffle()
		if lineup.back() == film:
			lineup.push_front(lineup.pop_back())
	film = lineup.pop_back()
	advance(0.0)

func advance(seconds: float) -> void:
	elapsed = seconds
	queue_redraw()

func background(sky: String, ground: String, horizon := 80.0) -> void:
	draw_rect(Rect2(Vector2.ZERO,Vector2(SIZE)),Color(sky))
	draw_rect(Rect2(0,horizon,SIZE.x,SIZE.y-horizon),Color(ground))

func oval(at: Vector2, size: Vector2, color: Color) -> void:
	draw_set_transform(at,0.0,size)
	draw_circle(Vector2.ZERO,1.0,color)
	draw_set_transform(Vector2.ZERO)

func hill(at: Vector2, width: float, height: float, color: String) -> void:
	draw_colored_polygon(PackedVector2Array([at,at+Vector2(width*.48,-height),at+Vector2(width,0)]),Color(color))

func capybara(at: Vector2, size := 1.0, outfit := Color.TRANSPARENT, tilt := 0.0) -> void:
	draw_set_transform(at,tilt,Vector2.ONE*size)
	draw_circle(Vector2(-11,7),17,FUR)
	draw_circle(Vector2(-4,20),5,Color("986044"))
	draw_circle(Vector2(12,19),5,Color("986044"))
	draw_circle(Vector2(-6,-17),5,Color("a56d49"))
	draw_circle(Vector2(6,-19),5,Color("a56d49"))
	if outfit.a > 0:
		draw_circle(Vector2(-10,8),14,outfit)
	draw_style_box(muzzle,Rect2(-12,-19,40,32))
	draw_circle(Vector2(10,-9),2.3,INK)
	draw_circle(Vector2(23,-6),3.4,Color("956049"))
	draw_arc(Vector2(22,-1),4,0.2,1.8,8,INK,1.1,true)
	draw_set_transform(Vector2.ZERO)

func waterline(y: float, color: Color) -> void:
	for i in 9:
		var x := fposmod(i*43+elapsed*(5+i%3),350)-20
		draw_line(Vector2(x,y+i%3*7),Vector2(x+13+i%4*4,y+i%3*7),color,1.5,true)

func steam(at: Vector2, color: Color) -> void:
	for i in 3:
		var rise := fposmod(elapsed*12+i*11,33)
		var points := PackedVector2Array()
		for j in 10:
			points.append(at+Vector2(i*11+sin(j*.43+elapsed*2)*4,-j*1.6-rise))
		draw_polyline(points,Color(color,1.0-rise/34),2,true)

func mandarin(at: Vector2, radius: float) -> void:
	draw_circle(at,radius,Color("ff9d37"))
	draw_line(at-Vector2(0,radius-2),at-Vector2(-5,radius+3),Color("78a86e"),2.5,true)

func _draw() -> void:
	if film < 0:
		return
	var t := elapsed
	var crossing := fposmod(t/6.4,1.0)
	var x := lerpf(54.0,266.0,1.0-absf(2.0*crossing-1.0))
	match film:
		SOAK:
			background("f8995d","538e80",72)
			draw_circle(Vector2(224,34),25,Color("ffdb83"))
			hill(Vector2(-14,73),165,49,"9e6b62")
			hill(Vector2(162,73),170,35,"b47b6c")
			var bather := Vector2(159+sin(t*1.8)*15,72+sin(t*3)*3)
			capybara(bather,1.2)
			mandarin(bather+Vector2(1,-27),8)
			draw_rect(Rect2(0,83,320,29),Color("538e80"))
			waterline(88,Color("abe1bd"))
			steam(Vector2(70,86),CREAM)
			steam(Vector2(230,84),CREAM)
		ORBIT:
			background("231c4e","8f6ba5",94)
			for i in 28:
				var star := Vector2(fposmod(i*61-t*10,320),(i*23)%89)
				draw_circle(star,1.0+(.5+.5*sin(t*4+i)),Color("e7cfea"))
			oval(Vector2(165,126),Vector2(195,49),Color("bc91c7"))
			for i in 6:
				oval(Vector2(27+i*54,94+(i%2)*13),Vector2(12,3),Color("906aa8"))
			var astronaut := Vector2(x,52+sin(t*2.4)*13)
			capybara(astronaut,1.0,CREAM,sin(t*2)*.24)
			draw_arc(astronaut+Vector2(7,-5),26,0,TAU,40,Color("d9f3ff"),2.2,true)
			draw_arc(astronaut+Vector2(7,-5),22,3.8,4.9,12,CREAM,2,true)
		OCARINA:
			background("5e946d","387d69",81)
			for i in 9:
				hill(Vector2(i*42-23,84),80,41+(i*17)%39,"356158")
			draw_rect(Rect2(249,35,35,53),Color("76bbb0"))
			for i in 5:
				var fall := 37+fposmod(t*44+i*12,50)
				draw_line(Vector2(252+i*7,fall),Vector2(252+i*7,fall+8),Color("c0e8cc"),2,true)
			waterline(94,Color("80c6a2"))
			oval(Vector2(122,94),Vector2(70,11),Color("7fae65"))
			capybara(Vector2(112,72+sin(t*5)*2),1.1,Color("4e794e"))
			oval(Vector2(144,80),Vector2(13,6),CREAM)
			for i in 3:
				draw_circle(Vector2(139+i*5,79),1.3,INK)
				var note := Vector2(150+i*14,74-fposmod(t*18+i*15,54))
				draw_string(ThemeDB.fallback_font,note,"♪",HORIZONTAL_ALIGNMENT_LEFT,-1,15,CREAM)
		MANDARIN:
			background("743e79","523052",82)
			draw_circle(Vector2(247,48),30,Color("ec8873"))
			for i in 12:
				var building := Vector2(i*31-14,61-(i*17)%29)
				draw_rect(Rect2(building,Vector2(27,82-building.y)),Color("482953"))
				draw_rect(Rect2(building+Vector2(6,9),Vector2(6,8)),Color("e6a06c"))
			var step := absf(sin(t*11))
			var detective := Vector2(45+x*.64,73-step*8)
			capybara(detective,.94,Color("a97853"),-.13)
			draw_rect(Rect2(detective+Vector2(-19,-20),Vector2(41,5)),Color("775249"))
			draw_rect(Rect2(detective+Vector2(-10,-29),Vector2(23,11)),Color("ae8260"))
			draw_arc(detective+Vector2(32,11),7,0,TAU,24,CREAM,2,true)
			mandarin(detective+Vector2(67,18-absf(sin(t*9))*19),10)
		NOODLES:
			background("d75d43","9a4543",93)
			for i in 5:
				var lamp := Vector2(30+i*65,15)
				oval(lamp,Vector2(11,8),Color("ffbb65"))
			capybara(Vector2(152,62),1.24,CREAM)
			for i in 3:
				draw_circle(Vector2(143+i*10,31-abs(i-1)*4),9,CREAM)
			oval(Vector2(165,91),Vector2(49,18),Color("f2a471"))
			oval(Vector2(165,84),Vector2(45,9),Color("a94e42"))
			var lift := sin(t*3)*13
			for i in 6:
				var noodle := PackedVector2Array()
				for j in 13:
					noodle.append(Vector2(162+i*5+sin(j*.8+t*5)*2,85-j*(2.6+lift*.08)))
				draw_polyline(noodle,Color("ffdc88"),2,true)
			for offset in [0,5]:
				draw_line(Vector2(169,52-lift+offset),Vector2(235,39-lift+offset),CREAM,2.5,true)
			steam(Vector2(82,90),CREAM)
		PUDDLES:
			background("73bfd7","84b867",79)
			for i in 6:
				oval(Vector2(i*63+9,24+(i%2)*9),Vector2(25,8),CREAM)
			oval(Vector2(165,98),Vector2(126,12),Color("469dc9"))
			waterline(93,Color("d0f1ef"))
			for i in 2:
				var jump := absf(sin(t*2.5+i*.9))
				var pup := Vector2(x*.52+45+i*90,77-jump*28)
				capybara(pup,.85,Color("efbd48"),-.19)
				draw_arc(pup+Vector2(1,-4),18,3.25,6.1,24,Color("ffdf71"),6,true)
				for j in 5:
					var drop := Vector2(pup.x+(j-2)*8,93-(1-jump)*float(13+j%2*6))
					draw_circle(drop,2.5,Color("c9f2f2"))
		SPRINGS:
			background("164455","246779",80)
			for i in 10:
				var edge := Vector2(i*36-18,25)
				draw_colored_polygon(PackedVector2Array([edge-Vector2(0,28),edge+Vector2(15,i%2*15),edge+Vector2(35,-28)]),Color("112f43"))
				hill(Vector2(i*36-18,87),60,19+(i*11)%28,"1e5564")
			draw_rect(Rect2(225,37,32,49),Color("50c3b9"))
			waterline(87,Color("82e0cd"))
			var explorer := Vector2(57+x*.49,76)
			var lantern := explorer+Vector2(34,13+sin(t*5)*3)
			oval(lantern,Vector2(31,24),Color(.97,.74,.37,.23))
			capybara(explorer,1.05,Color("9d734f"))
			draw_rect(Rect2(explorer+Vector2(-16,-25),Vector2(42,5)),Color("e7aa64"))
			draw_rect(Rect2(lantern-Vector2(6,8),Vector2(12,15)),CREAM)
			steam(Vector2(234,84),Color("83e0d5"))
		RACE:
			background("c74738","7b4147",80)
			for i in 13:
				var streak := Vector2(fposmod(i*47-t*(150+i*7),380)-30,18+(i*23)%85)
				draw_line(streak,streak+Vector2(30,-5),Color("f3a15f"),3,true)
			var car := Vector2(161+sin(t*3)*28,77+sin(t*19)*2)
			capybara(car-Vector2(12,23),1.0,Color("ad4536"),-.16)
			draw_rect(Rect2(car+Vector2(-47,-8),Vector2(88,23)),Color("ed623e"))
			draw_line(car+Vector2(-43,-5),car+Vector2(38,-5),CREAM,4,true)
			for offset in [-32,29]:
				draw_circle(car+Vector2(offset,16),12,INK)
				mandarin(car+Vector2(offset,16),6)
		SNOW:
			background("8ec7c2","e2eeea",84)
			for i in 5:
				hill(Vector2(i*78-39,86),130,47+i%3*11,"f7e3dc")
				hill(Vector2(i*78-22,95),39,37+i%3*7,"548a87")
			var sled := Vector2(x,70+sin(t*3)*7)
			draw_line(sled-Vector2(21,10),sled-Vector2(55,20+sin(t*6)*4),Color("bc4546"),6,true)
			capybara(sled,1.0,Color("bc4546"),.14)
			draw_line(sled+Vector2(-30,20),sled+Vector2(27,26),Color("b14946"),5,true)
			draw_arc(sled+Vector2(27,20),6,0,PI*.55,12,Color("b14946"),5,true)
			for i in 32:
				draw_circle(Vector2(fposmod(i*61-t*43,320),fposmod(i*19+t*18,112)),1.1+i%2,CREAM)
		MOCHI:
			background("332452","684056",90)
			draw_circle(Vector2(235,37),23,Color("ffe1a2"))
			draw_circle(Vector2(225,29),21,Color("332452"))
			draw_line(Vector2(0,45),Vector2(83,14),Color("895267"),6,true)
			for i in 13:
				var bloom := Vector2(i*7,41-i*2.7+sin(i*3)*8)
				draw_circle(bloom,5,Color("efa3b1"))
				var petal := Vector2(fposmod(i*27+t*(8+i%4),320),fposmod(i*17+t*11,100))
				oval(petal,Vector2(2.7,1.7),Color("efa3b1"))
			capybara(Vector2(119,68),1.15,CREAM)
			draw_rect(Rect2(101,88,141,16),Color("ac6f65"))
			for i in 5:
				oval(Vector2(154+i*17,89),Vector2(7,4),CREAM)
			var toss := absf(sin(t*3))
			oval(Vector2(151+toss*15,84-toss*37),Vector2(8,5),Color("ffe4d3"))

	var title_alpha := clampf(2.4-elapsed,0.0,1.0)
	if title_alpha > 0.0:
		var title: String = POSTERS[film].trim_suffix(" poster")
		draw_rect(Rect2(0,0,320,19),Color(.08,.05,.13,title_alpha*.82))
		draw_string(ThemeDB.fallback_font,Vector2(0,14),title,HORIZONTAL_ALIGNMENT_CENTER,320,13,Color(CREAM,title_alpha))
