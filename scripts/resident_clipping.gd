extends Node
## Cosmetic solid-surface masking shared by live residents and film actors.
## Geometry/material resources are never changed on the saved set or preview dolls.

const Resident = preload("res://scripts/resident.gd")
const LIMIT := 32
const REACH := 1.4
const INCLUDE := '#include "res://scripts/resident_clip.gdshaderinc"\n'
static var shaders := {}

class State:
	var resident: WeakRef
	var image := Image.create_empty(5,LIMIT,false,Image.FORMAT_RGBAF)
	var texture: ImageTexture
	var data := PackedByteArray()
	var bound := false
	var pending: Array[WeakRef] = []
	var converted := {}
	var offset := Vector3.ZERO
	var boxes: Array[Dictionary] = []
	func _init(model: Node3D) -> void:
		resident = weakref(model)
		texture = ImageTexture.create_from_image(image)
		for mesh in model.visual.find_children("*","MeshInstance3D",true,false):
			pending.append(weakref(mesh))

var states := {}

func _ready() -> void:
	get_tree().node_added.connect(_node_added)

func _node_added(node: Node) -> void:
	if not node is MeshInstance3D:
		return
	var ancestor := node.get_parent()
	while ancestor != null and not ancestor is Resident:
		ancestor = ancestor.get_parent()
	if ancestor != null and states.has(ancestor.get_instance_id()):
		states[ancestor.get_instance_id()].pending.append(weakref(node))

func update_resident(model: Resident, editor: Node3D, delta: float, contacts: Array = [], waterline := -INF) -> void:
	var id := model.get_instance_id()
	if not states.has(id):
		states[id] = State.new(model)
	var state: State = states[id]
	model.cosmetic_clearance.position = Vector3.ZERO
	state.boxes = nearby_boxes(model,editor,contacts)
	if is_finite(waterline):
		var at := model.visual.global_position
		var bounds := AABB(Vector3(at.x-1.0,waterline-1.8,at.z-1.0),Vector3(2,1.8,2))
		state.boxes.push_front({"inverse":Transform3D.IDENTITY,"bounds":bounds,"wall":true,"kind":6.0,"top":0.0,"distance":0.0})
		if state.boxes.size() > LIMIT: state.boxes.resize(LIMIT)
	var desired := furniture_clearance(model,state.boxes)
	# Seeks use an exact, history-independent correction, including movie export.
	state.offset = desired if delta <= 0.0 else state.offset.lerp(desired,1.0-exp(-delta*14.0))
	model.cosmetic_clearance.position = model.visual_base.global_basis.inverse()*state.offset
	if not state.boxes.is_empty() or state.bound:
		_bind_pending(state)
	_upload(state)
	# Do not retain residents removed by co-op edits or a rebuilt cast.
	for old_id in states.keys():
		if states[old_id].resident.get_ref() == null:
			states.erase(old_id)

func nearby_boxes(model: Resident, editor: Node3D, contacts: Array = []) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var at := model.visual.global_position
	var cell: Vector2i = editor.cell_at(at)
	# Conservative animated silhouette, including hats and ordinary held props.
	# Reject surfaces that cannot touch it before spending fragment shader work.
	var envelope: AABB = (model.visual.global_transform*AABB(Vector3(-.85,-.15,-.85),Vector3(1.7,2.65,1.85))).grow(.10)
	for key: Vector4i in editor.cosmetic_candidates(cell):
		var piece: Node3D = editor.nodes.get(key)
		if piece == null or editor.pieces.get(key,[""])[0] in editor.SCOOTERS:
			continue
		var wall: bool = editor.is_room_wall(key)
		if not piece.is_visible_in_tree() or (piece in contacts and not wall):
			continue
		for surface: Dictionary in editor.cosmetic_surfaces(key):
			var mesh: MeshInstance3D = surface.mesh.get_ref()
			if mesh == null or not piece.is_ancestor_of(mesh) or not mesh.is_visible_in_tree():
				continue
			var transform := mesh.global_transform
			var bounds: AABB = surface.bounds
			var world_bounds: AABB = transform*bounds
			if not world_bounds.grow(REACH).has_point(at):
				continue
			var kind: float = surface.kind
			var top: float = surface.top
			if wall and int(kind) in [1,4,5]:
				# Extend away from the resident in the surface's own frame, so
				# rotated door leaves and arched openings keep their real profile.
				var local := transform.affine_inverse()*model.global_position
				var depth := maxf(transform.basis.z.length(),.0001)
				var end := bounds.end
				if local.z >= bounds.get_center().z:
					bounds.position.z -= REACH/depth
					end.z += .001/depth
				else:
					bounds.position.z -= .001/depth
					end.z += REACH/depth
				bounds.size = end-bounds.position
			else:
				# Keep seat/bed contact and poses authored inside their equipment.
				if bounds.grow(.025).has_point(transform.affine_inverse()*at):
					continue
				bounds = bounds.grow(-.002)
			if not (transform*bounds).intersects(envelope):
				continue
			if kind == 1.0 and axis_aligned(transform.basis):
				# Most town geometry follows the grid. These masks need only two
				# texture reads per fragment and no world-to-local matrix reads.
				bounds = transform*bounds
				transform = Transform3D.IDENTITY
				kind = 6.0
			result.append({"inverse":transform.affine_inverse(),"bounds":bounds,"wall":wall,
				"kind":kind,"top":top,"distance":world_bounds.get_center().distance_squared_to(at)})
	# Nearest surfaces win in dense builds; both renderers use the same bounded work.
	result.sort_custom(func(a,b): return a.wall if a.wall != b.wall else a.distance < b.distance)
	if result.size() > LIMIT:
		result.resize(LIMIT)
	return result

static func axis_aligned(basis: Basis) -> bool:
	for axis in [basis.x,basis.y,basis.z]:
		var direction: Vector3 = axis.normalized().abs()
		if direction[direction.max_axis_index()] < .999999:
			return false
	return true

static func contains_local(point: Vector3, box: Dictionary) -> bool:
	var bounds: AABB = box.bounds
	if not bounds.has_point(point):
		return false
	var p := (point-bounds.get_center())/(bounds.size*.5)
	var kind := int(box.kind)
	if kind == 2:
		return p.length_squared() <= 1.0
	if kind in [4,5]:
		var radius_squared := p.x*p.x + pow((p.y+1.0)*.5,2.0)
		return radius_squared <= 1.0 and (kind == 4 or radius_squared >= box.top*box.top)
	if kind == 3:
		var radius := lerpf((box.kind-3.0)*10.0,box.top,(p.y+1.0)*.5)
		return Vector2(p.x,p.z).length_squared() <= radius*radius
	return true

static func furniture_clearance(model: Resident, boxes: Array[Dictionary]) -> Vector3:
	# A small visual step back avoids slicing the face on tall furniture. Never
	# alter activity anchors, physics position, head animation or occupied seats.
	if model.sitting or absf(model.visual.rotation.x) > .1:
		return Vector3.ZERO
	var muzzle := model.head_space.to_global(Vector3(0,1.20,.64))
	var correction := Vector3.ZERO
	for box in boxes:
		if box.wall:
			continue
		var inverse: Transform3D = box.inverse
		var p := inverse*(muzzle+correction)
		var bounds: AABB = box.bounds
		if not contains_local(p,box):
			continue
		var options := [Vector3(bounds.position.x-p.x-.005,0,0),Vector3(bounds.end.x-p.x+.005,0,0),
			Vector3(0,0,bounds.position.z-p.z-.005),Vector3(0,0,bounds.end.z-p.z+.005)]
		options.sort_custom(func(a,b): return a.length_squared() < b.length_squared())
		correction += inverse.basis.inverse()*options[0]
	return correction.limit_length(.08)

func _upload(state: State) -> void:
	state.image.fill(Color(0,0,0,0))
	for i in state.boxes.size():
		var box: Dictionary = state.boxes[i]
		var t: Transform3D = box.inverse
		for axis in 3:
			state.image.set_pixel(axis,i,Color(t.basis.x[axis],t.basis.y[axis],t.basis.z[axis],t.origin[axis]))
		var bounds: AABB = box.bounds
		state.image.set_pixel(3,i,Color(bounds.position.x,bounds.position.y,bounds.position.z,box.kind))
		state.image.set_pixel(4,i,Color(bounds.end.x,bounds.end.y,bounds.end.z,box.top))
	var bytes := state.image.get_data()
	if bytes != state.data:
		state.texture.update(state.image)
		state.data = bytes

func _bind_pending(state: State) -> void:
	if state.pending.is_empty():
		return
	for id in state.converted.keys():
		if state.converted[id].get_ref() == null:
			state.converted.erase(id)
	for ref in state.pending:
		var mesh: MeshInstance3D = ref.get_ref()
		if mesh == null or mesh.mesh == null:
			continue
		if mesh.material_override != null:
			mesh.material_override = _material(mesh.material_override,state)
		else:
			for surface in mesh.mesh.get_surface_count():
				var material := mesh.get_active_material(surface)
				if material != null:
					mesh.set_surface_override_material(surface,_material(material,state))
		if mesh.material_overlay != null:
			mesh.material_overlay = _material(mesh.material_overlay,state)
		state.bound = true
	state.pending.clear()

func _material(source: Material, state: State) -> Material:
	var id := source.get_instance_id()
	if state.converted.has(id):
		var cached: Material = state.converted[id].get_ref()
		if cached != null:
			return cached
	var material: ShaderMaterial
	if source is ShaderMaterial:
		# Coat/makeup code retains its live parameters and resident-owned material.
		material = source
		if not material.shader.code.contains("resident_clip.gdshaderinc"):
			material.shader = clipped_shader(material.shader.code)
	elif source is StandardMaterial3D:
		material = standard_material(source)
	else:
		return source
	material.set_shader_parameter("resident_clip_boxes",state.texture)
	state.converted[id] = weakref(material)
	state.converted[material.get_instance_id()] = weakref(material)
	return material

static func clipped_shader(code: String) -> Shader:
	if shaders.has(code):
		return shaders[code]
	var result := code.insert(code.find(";")+1,"\n"+INCLUDE)
	var vertex := result.find("void vertex()")
	if vertex < 0:
		result += "\nvoid vertex() { resident_clip_world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; }\n"
	else:
		var open := result.find("{",vertex)
		var depth := 1
		var end := open+1
		while depth > 0:
			if result[end] == "{": depth += 1
			elif result[end] == "}": depth -= 1
			end += 1
		result = result.insert(end-1,"\nresident_clip_world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;\n")
	var fragment := result.find("void fragment()")
	if fragment >= 0:
		result = result.insert(result.find("{",fragment)+1,"\nif (resident_is_clipped(resident_clip_world)) { discard; }\n")
	var shader := Shader.new()
	shader.code = result
	shaders[code] = shader
	return shader

static func standard_material(source: StandardMaterial3D) -> ShaderMaterial:
	# Preserve the PBR features used by face art, imported clothes and held props.
	var modes := ["blend_mix","depth_draw_opaque","diffuse_burley","specular_schlick_ggx"]
	modes.append(["cull_back","cull_front","cull_disabled"][source.cull_mode])
	if source.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
		modes.append("unshaded")
	if source.no_depth_test:
		modes.append("depth_test_disabled")
	var code := "shader_type spatial;\nrender_mode "+", ".join(modes)+";\n"+'''
uniform vec4 albedo : source_color;
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform float roughness;
uniform float metallic;
uniform float specular;
uniform vec3 uv_scale;
uniform vec3 uv_offset;
uniform vec3 emission : source_color;
uniform sampler2D emission_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_texture : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float normal_scale;
varying vec3 clay_weights;
varying vec3 clay_uv;
void vertex() {
	UV = UV * uv_scale.xy + uv_offset.xy;
	clay_weights = pow(abs(NORMAL), vec3(5.0));
	clay_weights /= max(dot(clay_weights,vec3(1.0)),.0001);
	clay_uv = VERTEX * uv_scale + uv_offset;
}
void fragment() {
	vec4 color = albedo;
'''
	if source.uv1_triplanar:
		if source.uv1_world_triplanar:
			code = code.replace("clay_uv = VERTEX * uv_scale + uv_offset;","clay_uv = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz * uv_scale + uv_offset;")
		if source.albedo_texture != null:
			code += "color *= texture(albedo_texture,clay_uv.xy)*clay_weights.z + texture(albedo_texture,clay_uv.xz)*clay_weights.y + texture(albedo_texture,clay_uv.zy)*clay_weights.x;\n"
	elif source.albedo_texture != null:
		code += "color *= texture(albedo_texture,UV);\n"
	if source.vertex_color_use_as_albedo:
		code += "color *= COLOR;\n"
	code += "ALBEDO = color.rgb; ROUGHNESS = roughness; METALLIC = metallic; SPECULAR = specular;\n"
	if source.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		code += "ALPHA = color.a;\n"
		if source.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
			code += "ALPHA_SCISSOR_THRESHOLD = %s;\n" % source.alpha_scissor_threshold
	if source.normal_enabled and source.normal_texture != null:
		code += "NORMAL_MAP = texture(normal_texture,UV).rgb; NORMAL_MAP_DEPTH = normal_scale;\n"
	if source.emission_enabled:
		code += "EMISSION = emission;\n"
		if source.emission_texture != null:
			code += "EMISSION *= texture(emission_texture,UV).rgb;\n"
	code += "}\n"
	var material := ShaderMaterial.new()
	material.shader = clipped_shader(code)
	material.render_priority = source.render_priority
	for pair in [["albedo",source.albedo_color],["albedo_texture",source.albedo_texture],
		["roughness",source.roughness],["metallic",source.metallic],["specular",source.metallic_specular],
		["uv_scale",source.uv1_scale],["uv_offset",source.uv1_offset],
		["emission",source.emission*source.emission_energy_multiplier],["emission_texture",source.emission_texture],
		["normal_texture",source.normal_texture],["normal_scale",source.normal_scale]]:
		material.set_shader_parameter(pair[0],pair[1])
	return material
