extends Node3D

const Art = preload("res://scripts/toy_art.gd")

var slices: Array[Node3D] = []
var sparkles: Array[Node3D] = []

func begin(customer: CharacterBody3D) -> void:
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
