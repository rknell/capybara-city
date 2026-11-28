"""Build the original jointed clay capybara. Run with Blender in background mode."""
from pathlib import Path

import bpy
import numpy as np

OUTPUT = Path(__file__).resolve().parents[2] / "assets/characters/resident_sculpt.glb"
bpy.ops.wm.read_factory_settings(use_empty=True)


def egg(p, center, radii, power=2):
    q = np.abs((p - center) / radii)
    return ((q**power).sum(axis=-1)**(1 / power) - 1) * min(radii)


def join(a, b, softness):
    return np.minimum(a, b) - 0.25 * softness * np.maximum(1 - np.abs(a - b) / softness, 0)**2


def pill(p, a, b, r0, r1):
    direction = np.subtract(b, a)
    amt = np.clip(((p - a) * direction).sum(axis=-1) / direction.dot(direction), 0, 1)
    return np.linalg.norm(p - a - amt[:, None] * direction, axis=-1) - (r0 + amt * (r1 - r0))


def ease(lo, hi, value):
    t = np.clip((value-lo)/(hi-lo), 0, 1)
    return t*t*(3-2*t)


def ink(base, accent, blend):
    return np.array(base) + np.asarray(blend)[:, None] * np.subtract(accent, base)


def head(p):
    skull = egg(p, (0,1.187,.028), (.419,.366,.386))
    bridge = egg(p, (0,1.134,.255), (.346,.278,.327), 2.15)
    muzzle = egg(p, (0,1.103,.452), (.258,.205,.190), 2.75)
    shape = join(join(skull, bridge, .085), muzzle, .071)
    # Paired shallow nostril hollows and a gently divided upper lip.
    x, y, z = p.T
    hollow = .023 * np.exp(-((abs(x)-.131)/.032)**2 - ((y-1.159)/.024)**2)
    groove = .005 * np.exp(-(x/.018)**2 - ((y-1.088)/.065)**2)
    return shape + (hollow + groove) * ease(.50,.605,z)


def head_color(p):
    x, y, z = p.T
    dusk = .88 * ease(.36,.635,z) * (1 - .66*ease(1.23,1.36,y))
    return ink((.742,.552,.397), (.554,.380,.286), dusk)


def torso_point(a, h):
    t = (h-.55)/.52
    r = np.maximum(0, 1-t*t)**.48
    return np.stack((np.sin(a)*r*(.43-.098*t), h,
                     np.cos(a)*r*(.378-.100*t)-.09+.095*t), axis=-1)


def torso_color(p):
    x,y,z = p.T
    bib = ease(-.13,.26,z) * (1-.28*ease(.42,.79,y))
    return ink((.711,.504,.355),(.797,.628,.443),bib)


def arm_field(q):
    upper = pill(q,(.31,.67,-.002),(.385,.528,.117),.121,.094)
    wrist = pill(q,(.385,.53,.117),(.339,.427,.256),.093,.071)
    shape = join(upper,wrist,.059)
    for n in range(3):
        offset = (n-1)*.045
        finger = pill(q,(.34+offset,.436,.25),(.327+offset,.349+.017*abs(n-1),.319-.022*(n-1)**2),.040,.022)
        shape = join(shape,finger,.013)
    return shape


def leg_field(q):
    haunch = egg(q,(.282,.274,-.100),(.213,.247,.254))
    shin = pill(q,(.309,.218,-.062),(.289,.137,.123),.144,.096)
    pad = egg(q,(.287,.087,.193),(.129,.075,.165))
    shape = join(join(haunch,shin,.066),pad,.050)
    for n in range(3):
        dx = (n-1)*.064
        digit = egg(q,(.287+dx,.058,.282-.017*(n-1)**2),(.043,.046,.101))
        shape = join(shape,digit,.014)
    return shape


def body_field(p):
    x,y,z = p.T
    t = (y-.55)/.52
    width = .43-.098*t
    depth = .378-.100*t
    torso = (np.sqrt((x/width)**2 + ((z+.09-.095*t)/depth)**2 + t*t)-1)*.40
    q = p.copy()
    q[:,0] = np.abs(x)
    return join(join(torso,leg_field(q),.086),arm_field(q),.062)


def limb_color(p, foreleg):
    base = torso_color(p)
    tip = ease(.20,.318,p[:,2]) * (1-ease(.38,.50,p[:,1])) if foreleg else ease(.16,.351,p[:,2])
    return base + tip[:,None] * (np.array([.529,.358,.259])-base)


def ear_field(q):
    # Pinna leans out and opens toward the muzzle.
    x,y,z = q.T
    centered = np.stack((x-.257-.24*(y-1.49),y,z),axis=-1)
    shape = egg(centered,(0,1.482,-.018),(.093,.112,.071))
    cup = egg(centered,(0,1.503,.057),(.066,.077,.045))
    return np.maximum(shape, -cup)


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
    mesh(name,xyz,pigment(xyz),rings,sides)


def contour(name, field, bounds, pigment, step):
    """Surface nets preserve the hollows in the ears and gaps between digits."""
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
    # Weld the poles instead of leaving a seam in the nose or paw tips.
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
    write_mesh(name,xyz[used],colors[used],faces)


def write_mesh(name, xyz, colors, faces):
    vertices = np.stack((xyz[:,0],-xyz[:,2],xyz[:,1]),axis=-1)
    shape = bpy.data.meshes.new(name)
    shape.from_pydata(vertices.tolist(),[],faces)
    shape.update()
    shape.polygons.foreach_set('use_smooth', np.ones(len(faces),bool))
    if name.startswith(("Torso", "Forepaw", "Haunch")):
        # Match shading across articulated joints in their relaxed pose.
        gradient = np.column_stack([body_field(xyz+.0004*d)-body_field(xyz-.0004*d)
                                    for d in np.eye(3)])
        gradient /= np.maximum(np.linalg.norm(gradient,axis=1,keepdims=True),1e-9)
        normals = np.stack((gradient[:,0],-gradient[:,2],gradient[:,1]),axis=-1)
        shape.normals_split_custom_set_from_vertices(normals.tolist())
    paint = shape.color_attributes.new(name='Clay', type='FLOAT_COLOR', domain='POINT')
    rgb = colors
    linear = ((rgb+.055)/1.055)**2.4
    paint.data.foreach_set('color',np.column_stack((linear,np.ones(len(rgb)))).astype('f').ravel())
    obj = bpy.data.objects.new(name,shape)
    bpy.context.scene.collection.objects.link(obj)
    shape.materials.append(material)


material = bpy.data.materials.new("Painted clay")
material.use_nodes = True
shader = material.node_tree.nodes.get("Principled BSDF")
shader.inputs["Roughness"].default_value = .83
color_node = material.node_tree.nodes.new("ShaderNodeVertexColor")
color_node.layer_name = "Clay"
material.node_tree.links.new(color_node.outputs["Color"],shader.inputs["Base Color"])

a,t = np.meshgrid(np.arange(72)*2*np.pi/72,np.linspace(-np.pi/2,np.pi/2,49))
torso = torso_point(a.ravel(),.55+.52*np.sin(t.ravel()))
mesh("Torso",torso,torso_color(torso),48,72)
sculpt("Head",np.array([0,1.175,.122]),head,head_color)
for side, suffix in [(1,"L"),(-1,"R")]:
    mirror = np.array([side,1,1])
    def symmetric(x_bounds, y_bounds, z_bounds):
        return [sorted(np.array(x_bounds)*side), y_bounds, z_bounds]
    contour("Forepaw"+suffix,lambda p: arm_field(p*mirror),
            symmetric((.157,.53),(.30,.82),(-.17,.37)),
            lambda p: limb_color(p,True),.011)
    contour("Haunch"+suffix,lambda p: leg_field(p*mirror),
            symmetric((.035,.53),(-.017,.56),(-.392,.398)),
            lambda p: limb_color(p,False),.013)
    contour("Ear"+suffix,lambda p: ear_field(p*mirror),
            symmetric((.13,.385),(1.34,1.62),(-.115,.085)),
            lambda p: ink((.594,.400,.280),(.425,.263,.198),ease(.010,.044,p[:,2])*.66),.008)
bpy.ops.export_scene.gltf(filepath=str(OUTPUT),export_format="GLB",export_yup=True,
                          export_animations=False,export_cameras=False,export_lights=False)
