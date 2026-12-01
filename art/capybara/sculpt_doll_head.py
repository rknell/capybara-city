"""Build the original clay capybara head. Run with Blender in background mode."""
from pathlib import Path

import bpy
import numpy as np

OUTPUT = Path(__file__).resolve().parents[2] / "assets/characters/capybara-head.glb"
bpy.ops.wm.read_factory_settings(use_empty=True)


def egg(p, center, radii, power=2):
    q = np.abs((p - center) / radii)
    return ((q**power).sum(axis=-1)**(1 / power) - 1) * min(radii)


def join(a, b, softness):
    return np.minimum(a, b) - 0.25 * softness * np.maximum(1 - np.abs(a - b) / softness, 0)**2


def ease(lo, hi, value):
    t = np.clip((value-lo)/(hi-lo), 0, 1)
    return t*t*(3-2*t)


def ink(base, accent, blend):
    return np.array(base) + np.asarray(blend)[:, None] * np.subtract(accent, base)


def head(p):
    x, y, z = p.T
    # The crown leans toward the nose. The full rear cheek sits low against the collar.
    cheek_coords = np.column_stack((x, y - .075*z, z - .20*(y-1.19)))
    cheeks = egg(cheek_coords, (0,1.196,-.029), (.475,.350,.464), 2.20)
    jaw = egg(p, (0,1.085,.200), (.368,.209,.303), 2.36)
    bridge = egg(p, (0,1.230,.289), (.304,.252,.243), 2.14)
    return join(join(cheeks, jaw, .066), bridge, .094)


def muzzle(p):
    # A single smooth bridge divides into two soft, pendant pads below the nostrils.
    x, y, z = p.T
    pad = egg(p, (0,1.203,.454), (.263,.240,.164), 2.44)
    # The lower edge is higher at the centre, and the pad recedes along the crease.
    cleft = .018 * np.exp(-(x/.052)**2) * (1-ease(1.008,1.148,y))
    groove = .014 * np.exp(-(x/.020)**2) * (1-ease(1.098,1.233,y))
    nostril_y = 1.297 + .38*(abs(x)-.132)
    hollow = .006 * np.exp(-((abs(x)-.132)/.031)**2 - ((y-nostril_y)/.016)**2)
    return pad + cleft + (hollow + groove) * ease(.480,.550,z)


def ear_field(q):
    # Each ear is a little rounded dish, open toward both the viewer and the side.
    x,y,z = (q - (.337,1.518,-.174)).T
    rim_x = .945*x - .327*z - .23*y
    depth = .327*x + .945*z
    local = np.column_stack((rim_x, y, depth))
    shape = egg(local, (0,0,0), (.098,.104,.072))
    cup = egg(local, (.002,.012,.066), (.062,.068,.041))
    return np.maximum(shape, -cup)


def ear_color(q):
    x, y, z = (q - (.337,1.518,-.174)).T
    across = .945*x - .327*z - .23*y
    depth = .327*x + .945*z
    cup_radius = np.sqrt(((across-.002)/.067)**2 + ((y-.012)/.074)**2)
    inside = (1-ease(.45,1.12,cup_radius)) * ease(-.012,.014,depth)
    return ink((.752,.540,.364), (.584,.369,.240), inside * (.77+.23*ease(-.035,.045,y)))


def sculpt(name, center, field, pigment, rings=48, sides=72):
    # Sample the skin in radial directions. Each joint is a closed, smooth mesh.
    elevations = np.linspace(-np.pi/2,np.pi/2,rings+1)
    azimuths = np.arange(sides)*2*np.pi/sides
    a, e = np.meshgrid(azimuths,elevations)
    direction = np.column_stack((np.sin(a.ravel())*np.cos(e.ravel()),np.sin(e.ravel()),np.cos(a.ravel())*np.cos(e.ravel())))
    lo, hi = np.zeros(len(direction)), np.full(len(direction),1.15)
    for _ in range(23):
        t = (lo+hi)*.5
        inside = field(center+t[:,None]*direction)<0
        lo = np.where(inside,t,lo)
        hi = np.where(inside,hi,t)
    xyz = center + direction * ((lo+hi)*.5)[:,None]
    return mesh(name,xyz,pigment(xyz),rings,sides)


def contour(name, field, bounds, pigment, step):
    """Surface nets preserve the hollows in the ears."""
    xyz = np.stack(np.meshgrid(*(np.arange(lo, hi + step, step) for lo, hi in bounds),
                               indexing='ij'), axis=-1)
    phi = field(xyz.reshape(-1, 3)).reshape(xyz.shape[:3])
    corners = np.array([[i,j,k] for i in range(2) for j in range(2) for k in range(2)])
    cells = np.stack([phi[i:i+phi.shape[0]-1, j:j+phi.shape[1]-1, k:k+phi.shape[2]-1]
                      for i,j,k in corners], axis=-1)
    active = (cells.min(axis=-1) < 0) & (cells.max(axis=-1) >= 0)
    indices = np.argwhere(active)
    samples = cells[active]
    summed = np.zeros((len(indices),3))
    count = np.zeros((len(indices),1))
    for j,a in enumerate(corners):
        for k,b in enumerate(corners[j+1:],j+1):
            if np.abs(a-b).sum() != 1:
                continue
            crossing = (samples[:,j] < 0) != (samples[:,k] < 0)
            t = (samples[crossing,j] / (samples[crossing,j]-samples[crossing,k]))[:,None]
            summed[crossing] += a + t*(b-a)
            count[crossing] += 1
    vertices = xyz[0,0,0] + step*(indices + summed/count)
    vertex_ids = np.full(active.shape, -1)
    vertex_ids[active] = np.arange(len(vertices))
    faces = []
    for axis in range(3):
        crossing = np.argwhere(np.diff(phi<0, axis=axis))
        u,v = np.eye(3,dtype=int)[[(axis+1)%3,(axis+2)%3]]
        quad = np.stack([vertex_ids[tuple((crossing-offset).T)] for offset in (0,u,u+v,v)],axis=1)
        inward = phi[tuple(crossing.T)] > 0
        quad[inward] = quad[inward,::-1]
        faces.extend(quad.tolist())
    write_mesh(name, vertices, pigment(vertices), faces)


def mesh(name, xyz, colors, rings, sides):
    # Weld the poles to close the head mesh.
    ix = np.arange((rings+1)*sides)
    ix[:sides] = 0
    ix[-sides:] = rings*sides
    used, remap = np.unique(ix,return_inverse=True)
    faces = []
    for j in range(rings):
        for i in range(sides):
            a, b = j*sides+i, j*sides+(i+1)%sides
            quad = [remap[k] for k in (a,b,b+sides,a+sides)]
            faces.append(list(dict.fromkeys(quad)))
    return write_mesh(name,xyz[used],colors[used],faces)


def write_mesh(name, xyz, colors, faces):
    vertices = np.stack((xyz[:,0],-xyz[:,2],xyz[:,1]),axis=-1)
    shape = bpy.data.meshes.new(name)
    shape.from_pydata(vertices.tolist(),[],faces)
    shape.update()
    shape.polygons.foreach_set('use_smooth', np.ones(len(faces),bool))
    paint = shape.color_attributes.new(name='Clay', type='FLOAT_COLOR', domain='POINT')
    rgb = colors
    linear = ((rgb+.055)/1.055)**2.4
    paint.data.foreach_set('color',np.column_stack((linear,np.ones(len(rgb)))).astype('f').ravel())
    obj = bpy.data.objects.new(name,shape)
    bpy.context.scene.collection.objects.link(obj)
    shape.materials.append(material)
    return obj


material = bpy.data.materials.new("Painted clay")
material.use_nodes = True
shader = material.node_tree.nodes.get("Principled BSDF")
shader.inputs["Roughness"].default_value = .83
color_node = material.node_tree.nodes.new("ShaderNodeVertexColor")
color_node.layer_name = "Clay"
material.node_tree.links.new(color_node.outputs["Color"],shader.inputs["Base Color"])

skull = sculpt("Head", np.array([0,1.19,.06]), head,
               lambda p: ink((.765,.589,.444), (.740,.560,.420), ease(.25,.50,p[:,2])))
pad = sculpt("Muzzle", np.array([0,1.203,.454]), muzzle,
             lambda p: ink((.611,.417,.294), (.584,.387,.277), 1-ease(1.01,1.36,p[:,1])),
             rings=44, sides=64)
# Export one head surface for the existing facial projections, coat and animation rig.
bpy.context.view_layer.objects.active = skull
skull.select_set(True)
pad.select_set(True)
bpy.ops.object.join()
for side, suffix in [(1,"L"),(-1,"R")]:
    mirror = np.array([side,1,1])
    def symmetric(x_bounds, y_bounds, z_bounds):
        return [sorted(np.array(x_bounds)*side), y_bounds, z_bounds]
    contour("Ear"+suffix,lambda p: ear_field(p*mirror),
            symmetric((.19,.48),(1.35,1.64),(-.31,-.04)),
            lambda p: ear_color(p*mirror),.0065)
bpy.ops.export_scene.gltf(filepath=str(OUTPUT),export_format="GLB",export_yup=True,
                          export_animations=False,export_cameras=False,export_lights=False)
