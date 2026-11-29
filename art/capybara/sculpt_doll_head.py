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
    write_mesh(name,xyz[used],colors[used],faces)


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


material = bpy.data.materials.new("Painted clay")
material.use_nodes = True
shader = material.node_tree.nodes.get("Principled BSDF")
shader.inputs["Roughness"].default_value = .83
color_node = material.node_tree.nodes.new("ShaderNodeVertexColor")
color_node.layer_name = "Clay"
material.node_tree.links.new(color_node.outputs["Color"],shader.inputs["Base Color"])

sculpt("Head",np.array([0,1.175,.122]),head,head_color)
for side, suffix in [(1,"L"),(-1,"R")]:
    mirror = np.array([side,1,1])
    def symmetric(x_bounds, y_bounds, z_bounds):
        return [sorted(np.array(x_bounds)*side), y_bounds, z_bounds]
    contour("Ear"+suffix,lambda p: ear_field(p*mirror),
            symmetric((.13,.385),(1.34,1.62),(-.115,.085)),
            lambda p: ink((.594,.400,.280),(.425,.263,.198),ease(.010,.044,p[:,2])*.66),.008)
bpy.ops.export_scene.gltf(filepath=str(OUTPUT),export_format="GLB",export_yup=True,
                          export_animations=False,export_cameras=False,export_lights=False)
