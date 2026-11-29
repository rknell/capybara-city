extends RefCounted

const Art = preload("res://scripts/toy_art.gd")
const TREE := "Capybara Christmas tree"
const WREATH := "Christmas wreath"
const LIGHTS := "Fairy lights"
const PRESENTS := "Wrapped presents"
const WALL_DECOR := [WREATH,LIGHTS]
const DECOR := [TREE,WREATH,LIGHTS,PRESENTS]
static var pine := CylinderMesh.new()
static var bulb := StandardMaterial3D.new()

static func _static_init() -> void:
	pine.top_radius = .08
	pine.bottom_radius = .5
	pine.height = 1.0
	pine.radial_segments = 14
	pine.rings = 1
	bulb.albedo_color = Color("ffe8a7")
	bulb.emission_enabled = true
	bulb.emission = Color("ffce7d")
	bulb.emission_energy_multiplier = .65

static func parcel(parent: Node3D, at: Vector3, size: Vector3, paper: String, ribbon: String) -> void:
	Art.box(parent,at,size,paper)
	Art.box(parent,at,Vector3(size.x+.006,size.y+.008,size.z*.17),ribbon)
	Art.box(parent,at,Vector3(size.x*.17,size.y+.012,size.z+.006),ribbon)
	for side: float in [-1.0,1.0]:
		var bow := Art.oval(parent,at+Vector3(side*size.x*.14,size.y*.53,0),size*Vector3(.34,.24,.27),ribbon)
		bow.rotation.z = side*.38

static func draw(parent: Node3D, item: String, side: float) -> void:
	match item:
		TREE:
			Art.disc(parent,Vector3.UP*.08,Vector3(.39,.16,.39),"ac4e55")
			Art.disc(parent,Vector3.UP*.22,Vector3(.12,.28,.12),"98644d")
			for tier: int in range(3):
				var width := .76-tier*.17
				var height := .53+tier*.29
				Art.piece(parent,pine,Vector3.UP*height,Vector3(width,.62,width),["326451","3c7c60","519270"][tier])
				for ornament: int in range(8):
					var angle := TAU*ornament/8.0 + tier*.43
					var radial := Vector3(sin(angle),0,cos(angle))
					var at := radial*(width*.38)+Vector3.UP*(height-.16)
					if ornament%2 == 0:
						var orange := Art.disc(parent,at,Vector3(.092,.022,.092),"ed9d50")
						orange.basis = Basis(Vector3.UP,angle)*Basis(Vector3.RIGHT,PI/2)*orange.basis
						Art.oval(parent,at+radial*.013,Vector3.ONE*.049,"ffd89c")
					else:
						Art.oval(parent,at,Vector3.ONE*.044,"ffe8a7").material_override = bulb
			var top := Vector3.UP*1.46
			Art.oval(parent,top,Vector3(.24,.18,.17),"f0bb63")
			for ear: float in [-1.0,1.0]:
				Art.oval(parent,top+Vector3(.087*ear,.077,-.02),Vector3(.064,.074,.06),"f0bb63")
				Art.oval(parent,top+Vector3(.051*ear,.016,.078),Vector3.ONE*.022,"825139")
			Art.oval(parent,top+Vector3(0,-.022,.076),Vector3(.13,.084,.076),"f7d98b")
		WREATH:
			for i: int in range(12):
				var angle := TAU*i/12.0
				var at := Vector3(cos(angle)*.15,.59+sin(angle)*.15,side*.081)
				Art.oval(parent,at,Vector3(.10,.11,.068),["34715a","4c8766"][i%2])
				if i%3 == 0:
					Art.oval(parent,at+Vector3(0,0,side*.043),Vector3.ONE*.041,"c34156")
			for x: float in [-.047,.047]:
				Art.oval(parent,Vector3(x,.44,side*.128),Vector3(.10,.052,.041),"d65361").rotation.z = x*7
		LIGHTS:
			var previous := Vector3(-.4,.89,side*.074)
			for i: int in range(7):
				var x := -.4 + (i+1)*.10
				var at := Vector3(x,.85+.045*pow(x/.4,2),side*.074)
				var cord := Art.box(parent,(previous+at)*.5,Vector3(previous.distance_to(at),.014,.015),"355849")
				cord.rotation.z = atan2(at.y-previous.y,at.x-previous.x)
				Art.oval(parent,at-Vector3.UP*.025,Vector3(.043,.065,.043),"ffe8a7").material_override = bulb
				previous = at
			var end := Vector3(.4,.895,side*.074)
			Art.box(parent,(previous+end)*.5,Vector3(previous.distance_to(end),.014,.015),"355849").rotation.z = atan2(end.y-previous.y,end.x-previous.x)
		PRESENTS:
			parcel(parent,Vector3(-.14,.11,.08),Vector3(.29,.22,.28),"b84055","ffe3a3")
			parcel(parent,Vector3(.16,.15,-.06),Vector3(.26,.30,.25),"4f8f71","f8ce83")
			parcel(parent,Vector3(-.13,.28,.08),Vector3(.18,.12,.19),"e79b74","fff0c5")
