"""Prepare a local gameplay mesh from the supplied 1 Color print. Run with Blender -b -P."""
from pathlib import Path
import bpy
import bmesh
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "inspiration" / "1 Color - Capibara.stl"
OUTPUT = ROOT / "builds" / "stl-fit" / "capybara-head.glb"
GROUND = 1.2496632
SCALE = 1.57 / (119.38621 - GROUND)
rng = np.random.default_rng(728)

# Identify the native disconnected islands in print coordinates, before scaling.


def identify(q):
    x, y, z = q.mean(axis=0)
    side = "L" if x > 0 else "R"
    if y > 25:  # Turtle pack on the back of the printed figure.
        return None
    if z > 135:
        return "Fruit", "leaf", 130
    if z > 125:
        return "Fruit", "orange", 1350
    if z > 105:
        return "Ear" + side, "ear", 620
    if z > 94:
        return "Eyes" + side, "eye", 220
    if y < -42:
        return "Muzzle", "muzzle", 3800
    if abs(x) < 2 and 45 < z < 65:
        return "Torso", "coat", 8500
    return None


def vertices(mesh):
    points = np.zeros(3 * len(mesh.vertices), dtype=np.float32)
    mesh.vertices.foreach_get("co", points)
    return points.reshape((-1, 3))


def tree(mesh):
    mesh.calc_loop_triangles()
    return BVHTree.FromPolygons([v.co for v in mesh.vertices],
                                [tuple(t.vertices) for t in mesh.loop_triangles], all_triangles=True)


def paint(mesh, kind, points, detailed):
    x, y, z = points.T
    colors = {
        "ear": "886048", "eye": "372923", "coat": "bd916e",
        "muzzle": "a37859", "orange": "e8a04d", "leaf": "718d57",
    }
    srgb = np.broadcast_to(np.array(list(bytes.fromhex(colors[kind]))) / 255., points.shape).copy()
    if kind == "coat":
        # A gentle warm chest under the face.
        mix = (np.clip((-y - 10) / 27, 0, 1) * np.exp(-((z - 45) / 31)**2))[:, None]
        srgb += mix * np.array([.045, .050, .039])
        blush = np.exp(-((abs(x) - 29.5) / 8.5)**2 - ((y + 32) / 9.5)**2 - ((z - 88) / 5.0)**2)
        srgb += blush[:, None] * np.array([.080, -.019, .018])
    if kind == "ear":
        bowl = np.exp(-((abs(x) - 25.1) / 4.3)**4 - ((z - 110.7) / 3.6)**4)
        bowl *= np.clip((3.0 - y) / 3.2, 0, 1)
        srgb += bowl[:, None] * np.array([.12, .07, .08])
    if kind == "muzzle":
        # Shade only depressions already present in the print. Compare the depth
        # to four nearby samples of the intact surface in the frontal projection.
        def front(a, b):
            loc = detailed.ray_cast((a, -65, b), (0, 1, 0))[0]
            return loc.y if loc is not None else None
        for i, (a, depth, b) in enumerate(points):
            if abs(a) > 11 or not 70 < b < 93 or depth > -48:
                continue
            center = front(a, b)
            if center is None or abs(depth - center) > .45:
                continue
            nearby = [front(a + da, b + db) for da, db in ((1.2, 0), (-1.2, 0), (0, 1.2), (0, -1.2))]
            if any(v is None for v in nearby):
                continue
            cavity = np.clip((center - np.mean(nearby)) / .36, 0, 1)
            srgb[i] *= 1 - .61 * cavity
    values = np.column_stack((((srgb + .055) / 1.055)**2.4, np.ones(len(points)))).astype(np.float32)
    attr = mesh.color_attributes.new(name="Clay", type="FLOAT_COLOR", domain="POINT")
    attr.data.foreach_set("color", values.ravel())


def smooth_muzzle_depth(detailed):
    # Fit the underlying round cheek to the front of the print, omitting the
    # center seam and nostrils. Transporting the smile along this surface
    # leaves the depth of the sculpted line intact as its corners move up.
    def terms(x, z):
        x, z = x / 14, (z - 81) / 13
        return np.column_stack((np.ones_like(x), x*x, z, z*z, x*x*z, z**3,
                                x**4, x*x*z*z, z**4))
    points = []
    for z in np.linspace(69, 94, 32):
        for x in np.linspace(1.3, 14, 20):
            hit = detailed.ray_cast((x, -65, z), (0, 1, 0))[0]
            if hit is not None:
                points.append(tuple(hit))
    x, y, z = np.array(points).T
    design = terms(x, z)
    keep = np.ones(len(y), dtype=bool)
    for _ in range(4):
        coefficients = np.linalg.lstsq(design[keep], y[keep], rcond=None)[0]
        error = np.abs(y - design @ coefficients)
        keep = error < max(.12, 2.4 * np.median(error))
    def depth(x, z):
        return terms(np.clip(x, -15, 15), np.clip(z, 68, 95)) @ coefficients
    return depth


def expression_keys(obj, points, detailed):
    # The lower groove is part of the muzzle mesh. Move its two corners in a
    # local falloff and keep the nostrils, bridge and perimeter in bind pose.
    x, y, z = points.T
    front = np.clip((-y - 45) / 5, 0, 1)
    cheek_depth = smooth_muzzle_depth(detailed)
    obj.shape_key_add(name="Basis")
    for name in ("Happy", "Surprised", "Angry", "Annoyed", "Sleepy", "Sad"):
        posed = points.copy()
        if name == "Surprised":
            local = np.exp(-(x / 7.4)**4 - ((z - 76.5) / 5.7)**4) * front
            posed[:, 0] -= .58 * x * local
            posed[:, 2] -= (z - 76.5) * .29 * local
            posed[:, 1] += 2.6 * np.exp(-(x / 2.6)**2 - ((z - 76.5) / 2.8)**2) * front
        else:
            corners = np.exp(-((abs(x) - 5.4) / 3.5)**2 - ((z - 75.5) / 8.5)**2) * front
            lift, spread = {
                "Happy": (6.4, 1.6),
                "Angry": (-3.2, 1.0),
                "Annoyed": (2.3 * np.sign(x) - .8, .5),
                "Sleepy": (.4, -2.2),
                "Sad": (-4.2, -.9),
            }[name]
            posed[:, 2] += lift * corners
            posed[:, 0] += np.sign(x) * spread * corners
            posed[:, 1] += cheek_depth(posed[:, 0], posed[:, 2]) - cheek_depth(x, z)
        obj.shape_key_add(name=name).data.foreach_set("co", normalized(posed).ravel())


def mouth_lining(obj):
    # An inner lip sits behind the native engraved line in the rest pose.
    # When the mouth puckers it follows the new indentation, exposing a small
    # dark opening. Bake it into the muzzle so one expression weight drives it.
    mesh = obj.data
    mesh.calc_loop_triangles()
    tris = [tuple(t.vertices) for t in mesh.loop_triangles]
    nodes = obj.data.shape_keys.key_blocks
    rings, segments = 4, 32
    xz = [(0., 76.55, 0.)]
    faces = []
    for ring in range(1, rings + 1):
        r = ring / rings
        for side in range(segments):
            a = 2 * np.pi * side / segments
            xz.append((r * 2.42 * np.cos(a), 76.55 + r * 2.98 * np.sin(a), r))
            j = 1 + (ring - 1) * segments + side
            n = 1 + (ring - 1) * segments + (side + 1) % segments
            if ring == 1:
                faces.append((0, j, n))
            else:
                faces.append((j - segments, j, n, n - segments))
    coords = []
    for key in nodes:
        open_mouth = key.name == "Surprised"
        bvh = BVHTree.FromPolygons([v.co for v in key.data], tris, all_triangles=True)
        points = []
        for a, z, r in xz:
            loc = bvh.ray_cast((a * SCALE, -1.5, (z - GROUND) * SCALE), (0, 1, 0))[0]
            inset = -.0045 if open_mouth else .006
            points.append((loc.x, loc.y + inset, loc.z))
        if open_mouth:
            # Span the original narrow engraved groove with a smooth opening.
            lip = min(point[1] for point in points)
            points = [(px, lip - .0008 + .0005 * (1 - r * r), pz)
                      for (px, py, pz), (_, _, r) in zip(points, xz)]
        coords.append(points)
    lining = bpy.data.meshes.new("Mouth lining")
    lining.from_pydata(coords[0], [], faces)
    lining.materials.append(material)
    pigment = lining.color_attributes.new(name="Clay", type="FLOAT_COLOR", domain="POINT")
    edge = np.array([r for a, z, r in xz])[:, None]
    rgb = np.array([.205, .121, .097]) + edge**4 * np.array([.18, .135, .085])
    pigment.data.foreach_set("color", np.column_stack(
        (((rgb + .055) / 1.055)**2.4, np.ones(len(rgb)))).astype("f").ravel())
    lining_obj = bpy.data.objects.new("Mouth lining", lining)
    bpy.context.scene.collection.objects.link(lining_obj)
    for key, points in zip(nodes, coords):
        lining_obj.shape_key_add(name=key.name).data.foreach_set("co", np.array(points, dtype="f").ravel())
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    lining_obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.join()


def normalized(positions):
    return ((positions - np.array([0, 0, GROUND])) * SCALE).astype(np.float32)


def isolate_skull(outer_skin, source_vertices):
    # The upper shell is part of the print's torso. Sample it from inside the
    # cranium; only the lower cheeks, occiput and hidden neck need new form.
    center = Vector((0, -10, 91))
    transition = 4.0

    def neck_radius(direction):
        depth = 50.0 if direction.y < 0 else 37.5
        vertical = direction.z - .075 * direction.y
        altitude = 40.0 if vertical > 0 else 32.0
        return 1.0 / ((direction.x / 41.0)**2 + (direction.y / depth)**2 +
                      (vertical / altitude)**2)**.5

    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=96, v_segments=48, radius=1)
    for vert in bm.verts:
        direction = vert.co.normalized()
        hit = outer_skin.ray_cast(center, direction)[0]
        if hit is None:
            raise ValueError("A ray escaped the closed print body")
        native = (hit - center).length
        rounded = neck_radius(direction)
        # Blend the two continuous surfaces only where they meet. Uniform
        # angular sampling prevents a pinch or ridge at the former neck cut.
        overlap = max(0.0, transition - abs(native - rounded)) / transition
        distance = min(native, rounded) - transition * overlap * overlap * .25
        vert.co = center + direction * distance
    mesh = bpy.data.meshes.new("Skull")
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    nearest = tree(mesh)
    intact = []
    for point in source_vertices[::20]:
        offset = Vector(point) - center
        if offset.length + transition < neck_radius(offset.normalized()):
            intact.append(nearest.find_nearest(point)[3] * SCALE)
    print(f"Retained skull exterior, {len(intact)} source samples: "
          f"p99 {np.percentile(intact, 99):.6f}, max {max(intact):.6f} game units.")
    points = vertices(mesh)
    paint(mesh, "coat", points, None)
    mesh.vertices.foreach_set("co", normalized(points).ravel())
    mesh.polygons.foreach_set("use_smooth", np.ones(len(mesh.polygons), dtype=bool))
    mesh.materials.append(material)
    skull = bpy.data.objects.new("Skull", mesh)
    bpy.context.scene.collection.objects.link(skull)
    return skull


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.wm.stl_import(filepath=str(SOURCE))
source = bpy.context.selected_objects[0]
original_faces = len(source.data.polygons)
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.mesh.separate(type="LOOSE")
bpy.ops.object.mode_set(mode="OBJECT")
pieces = list(bpy.context.scene.objects)
if len(pieces) != 24:
    raise ValueError(f"Expected this print's 24 components, found {len(pieces)}")

material = bpy.data.materials.new("Print clay")
material.use_nodes = True
bsdf = material.node_tree.nodes.get("Principled BSDF")
bsdf.inputs["Roughness"].default_value = .84
color = material.node_tree.nodes.new("ShaderNodeVertexColor")
color.layer_name = "Clay"
material.node_tree.links.new(color.outputs["Color"], bsdf.inputs["Base Color"])
groups = {}
errors = []
for obj in pieces:
    bpy.context.view_layer.objects.active = obj
    raw = vertices(obj.data)
    part = identify(raw)
    if part is None:
        continue
    name, kind, target = part
    if name == "Torso":
        skull = isolate_skull(tree(obj.data), raw)
        continue
    detailed = tree(obj.data) if kind == "muzzle" else None
    mod = obj.modifiers.new("Simplify print topology", "DECIMATE")
    mod.ratio = min(1, target / len(obj.data.polygons))
    mod.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier=mod.name)
    mesh = obj.data
    reduced = vertices(mesh)
    nearest = tree(mesh)
    sample = raw[rng.choice(len(raw), min(1500, len(raw)), replace=False)]
    errors.extend(nearest.find_nearest(p)[3] * SCALE for p in sample)
    paint(mesh, kind, reduced, detailed)
    mesh.vertices.foreach_set("co", normalized(reduced).ravel())
    mesh.polygons.foreach_set("use_smooth", np.ones(len(mesh.polygons), dtype=bool))
    mesh.materials.clear()
    mesh.materials.append(material)
    if name == "Muzzle":
        expression_keys(obj, reduced, detailed)
        mouth_lining(obj)
    groups.setdefault(name, []).append(obj)

parts = []
for name, objects in groups.items():
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.select_set(True)
    obj = objects[0]
    bpy.context.view_layer.objects.active = obj
    if len(objects) > 1:
        bpy.ops.object.join()
    obj.name = name
    obj.data.name = name
    parts.append(obj)
    print(f"PART {name} {len(obj.data.polygons)} triangles")
OUTPUT.parent.mkdir(parents=True, exist_ok=True)
head_parts = [skull] + parts
bpy.ops.object.select_all(action="DESELECT")
for obj in head_parts:
    obj.select_set(True)
    obj.data.calc_loop_triangles()
bpy.ops.export_scene.gltf(filepath=str(OUTPUT), use_selection=True,
                          export_format="GLB", export_yup=True, export_animations=False, export_morph=True)
print(f"Source print: {original_faces} triangles. Isolated head: {sum(len(obj.data.loop_triangles) for obj in head_parts)} triangles including fruit.")
print(f"Decimation check on facial parts and fruit: {len(errors)} original vertices sampled; "
      f"median nearest distance {np.median(errors):.6f}, p99 {np.percentile(errors,99):.6f}, max {max(errors):.6f} game units.")
print("Skull min/max Blender coordinates:", vertices(skull.data).min(axis=0), vertices(skull.data).max(axis=0))
