extends Node3D

const Art = preload("res://scripts/toy_art.gd")

var guest: CharacterBody3D
var artist: CharacterBody3D
var brush: Node3D
var stance := Vector3.ZERO
var artist_side := 1.0
var slices: Array[Node3D] = []
var sparkles: Array[Node3D] = []

func begin(customer: CharacterBody3D, worker: CharacterBody3D, chair: Node3D) -> void:
	guest = customer
	artist = worker
	name = "SkinCare"
	customer.head_space.add_child(self)
	for eye: MeshInstance3D in customer.eyes:
		if eye.get_parent() == customer.faces[2]:
			continue
		var anchor := Node3D.new()
		add_child(anchor)
		anchor.basis = eye.basis.orthonormalized()
		anchor.position = eye.position
		var slice := Node3D.new()
		slice.name = "Cucumber"
		anchor.add_child(slice)
		slices.append(slice)
		Art.oval(slice,Vector3.ZERO,Vector3(.40,.40,.073),"4d794b")
		Art.oval(slice,Vector3(0,0,.027),Vector3(.35,.35,.041),"aaca79")
		Art.oval(slice,Vector3(0,0,.043),Vector3(.23,.23,.016),"e4eab4")
		for index in 5:
			var angle := index * TAU / 5.0
			var seed_at := Vector3(sin(angle)*.066,cos(angle)*.066,.052)
			Art.oval(slice,seed_at,Vector3(.022,.059,.009),"fff7d4").rotation.z = -angle
		var sparkle := Node3D.new()
		sparkle.name = "Sparkle"
		anchor.add_child(sparkle)
		var side := signf(eye.position.x)
		sparkle.position = Vector3(side*.12,.08,.19)
		sparkles.append(sparkle)
		Art.oval(sparkle,Vector3.ZERO,Vector3(.032,.25,.031),"fff3bf")
		Art.oval(sparkle,Vector3.ZERO,Vector3(.18,.032,.031),"fff3bf")
	artist_side = -1.0 if chair.to_local(artist.global_position).x < 0.0 else 1.0
	var spacing: float = .40*(guest.visual.scale.x+artist.visual.scale.x)
	var beside := chair.to_global(Vector3(artist_side*spacing,0,.53))
	beside.y = artist.global_position.y
	stance = artist.to_local(beside)
	brush = Node3D.new()
	brush.name = "BlushBrush"
	add_child(brush)
	Art.disc(brush,Vector3.UP*.194,Vector3(.042,.21,.042),"9676a1")
	Art.disc(brush,Vector3.UP*.079,Vector3(.062,.045,.062),"d3ae71")
	Art.oval(brush,Vector3.UP*.030,Vector3(.098,.084,.089),"e69ab3")
	pose(0.0)

func pose(elapsed: float) -> void:
	for index in slices.size():
		var time := elapsed - index*.19
		var arrive := smoothstep(.1,.85,time)
		var lift := smoothstep(2.38,2.99,time)
		var slice := slices[index]
		slice.visible = arrive > .01 and lift < .99
		slice.position = Vector3(0,lerpf(-.26,0.0,arrive)+.20*lift,.082+.18*(1.0-arrive+lift))
		slice.rotation.x = .7*(1.0-arrive)-.56*lift
		slice.scale = Vector3.ONE * maxf(.01,arrive*(1.0-lift))
		var shine := smoothstep(2.89,3.21,time)*(1.0-smoothstep(3.21,3.71,time))
		var sparkle := sparkles[index]
		sparkle.visible = shine > .01
		sparkle.scale = Vector3.ONE * maxf(.01,shine)
		sparkle.rotation.z = .20 + (time-3.0)*.8

	var active := smoothstep(.0,.48,elapsed)*(1.0-smoothstep(3.75,4.0,elapsed))
	artist.visual.position = stance*active
	var look: Vector3 = guest.head_joint.global_position-artist.visual.global_position
	artist.visual.rotation.y = atan2(look.x,look.z)
	artist.head_joint.rotation.x = .11*active
	for arm: Node3D in artist.arms: arm.basis = Basis.IDENTITY
	for i in slices.size():
		var time := elapsed-i*.19
		var placing := smoothstep(.03,.38,time)*(1.0-smoothstep(.86,1.14,time))
		var removing := smoothstep(2.18,2.50,time)*(1.0-smoothstep(2.90,3.07,time))
		var arm: Node3D = artist.arms[i if artist_side < 0.0 else 1-i]
		artist.pose_reaching_paw(arm,slices[i].global_position+Vector3.UP*.047,maxf(placing,removing),2.85)
	brush.visible = elapsed > 3.03 and elapsed < 3.94
	if brush.visible:
		var across := smoothstep(3.40,3.67,elapsed)
		var cheek: Vector3 = guest.head_point(lerpf(-.29,.29,across),1.19)
		brush.position = cheek+Vector3.BACK*(.021+.12*sin(PI*across))
		var handle_axis := Vector3(artist_side*(.87+.11*sin(elapsed*18)),.35,.23).normalized()
		brush.basis = Basis(Quaternion(Vector3.UP,handle_axis))
		var grip := brush.to_global(Vector3.UP*.255)
		var arm: Node3D = artist.arms[0 if artist.visual.to_local(grip).x < 0 else 1]
		artist.pose_reaching_paw(arm,grip,1.0,2.85)

func stop() -> void:
	if is_instance_valid(artist):
		artist.visual.position = Vector3.ZERO
		artist.head_joint.rotation = Vector3.ZERO
		for arm: Node3D in artist.arms: arm.basis = Basis.IDENTITY
