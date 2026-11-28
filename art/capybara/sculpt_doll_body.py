"""Author the original doll body in Blender. Coordinates in the profiles are Godot Y-up."""
from pathlib import Path

import bpy
import numpy as np

OUTPUT = Path(__file__).resolve().parents[2] / "assets/characters/doll_body.glb"

# Height, lateral radius, depth radius. The center of every torso section is z=-.020.
# The flat upper chest and gentle waist give shirts, skirts and collars a stable fit.
TORSO = [
    (.275,0,0), (.285,.125,.075), (.315,.214,.135), (.366,.252,.183),
    (.410,.262,.190), (.480,.260,.192), (.530,.257,.190), (.620,.264,.193),
    (.700,.291,.196), (.755,.310,.186), (.790,.284,.158), (.820,.198,.128),
    (.855,.128,.112), (.925,.116,.102), (1.000,.104,.095), (1.035,0,0),
]

# Height, lateral radius, depth radius, lateral center and depth center.
ARM = [
    (.311,0,0,.364,.089), (.317,.019,.026,.366,.089), (.333,.035,.046,.369,.085),
    (.359,.046,.058,.371,.077), (.386,.051,.060,.372,.066),
    (.413,.053,.057,.374,.054), (.475,.060,.061,.373,.037), (.533,.068,.068,.365,.017),
    (.553,.071,.071,.361,.011), (.592,.077,.075,.352,.005),
    (.662,.086,.086,.333,-.002), (.719,.090,.095,.311,-.008),
    (.751,.079,.084,.292,-.007), (.780,.050,.057,.275,-.007), (.794,0,0,.265,-.007),
]
LEG = [
    (.000,0,0,.171,.043), (.008,.064,.078,.171,.043), (.020,.083,.098,.171,.043),
    (.042,.093,.105,.171,.041), (.064,.093,.098,.170,.033),
    (.087,.090,.087,.169,.021), (.114,.087,.080,.168,.008),
    (.154,.087,.081,.166,.000), (.210,.090,.087,.161,-.003),
    (.267,.096,.095,.157,-.010), (.326,.104,.105,.152,-.020),
    (.367,.108,.109,.149,-.028), (.403,.099,.102,.145,-.033), (.456,0,0,.139,-.034),
]


def interpolated(profile, subdivisions=4):
    """Cubic Hermite sections with centered finite-difference tangents."""
    data = np.array(profile, dtype=float)
    h, q = data[:,0], data[:,1:]
    derivative = np.empty_like(q)
    derivative[1:-1] = (q[2:] - q[:-2]) / (h[2:] - h[:-2])[:,None]
    derivative[0] = (q[1]-q[0]) / (h[1]-h[0])
    derivative[-1] = (q[-1]-q[-2]) / (h[-1]-h[-2])
    rows = []
    for i in range(len(h)-1):
        span = h[i+1]-h[i]
        for t in np.arange(subdivisions)/subdivisions:
            u = t*t
            values = ((2*t*u-3*u+1)*q[i] + (t*u-2*u+t)*span*derivative[i]
                      + (-2*t*u+3*u)*q[i+1] + (t*u-u)*span*derivative[i+1])
            rows.append((h[i]+span*t,*values))
    return rows + [tuple(data[-1])]


def blender_xyz(p):
    x,y,z = p
    return (x,-z,y)


def loft(name, profile, side=1, paw=None):
    count = 48
    vertices, faces, prev = [],[],[]
    for y,rx,rz,cx,cz in interpolated(profile):
        ring=[]
        for i in range(count if rx>1e-9 else 1):
            a = 2*np.pi*i/count
            z = cz + rz*np.cos(a)
            if paw:
                # Shallow channels separate the three toe pads in one continuous mitten.
                height, length, depth = paw
                grooves = np.exp(-((abs(np.sin(a))-.32)/.12)**2)
                z -= depth*grooves*max(0,np.cos(a))**5*np.exp(-((y-height)/length)**2)
            ring.append(len(vertices))
            vertices.append(blender_xyz((cx*side+rx*np.sin(a),y,z)))
        if prev:
            for i in range(count):
                j = (i+1)%count
                quad = [prev[i%len(prev)],prev[j%len(prev)],ring[j%len(ring)],ring[i%len(ring)]]
                faces.append(list(dict.fromkeys(quad)))
        prev=ring
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(vertices,[],faces)
    mesh.update()
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def finish(obj,kind,material):
    mesh=obj.data
    mesh.polygons.foreach_set("use_smooth", np.ones(len(mesh.polygons),dtype=bool))
    pos=np.empty(len(mesh.vertices)*3,np.float32)
    mesh.vertices.foreach_get("co",pos)
    x, inverse_z, y = pos.reshape((-1,3)).T
    z=-inverse_z
    # Body tan matches the print's coat. Slight gradients keep fingers and toes legible.
    base=np.array((.741,.569,.431))
    colors=np.broadcast_to(base,(len(y),3)).copy()
    if kind=="arm":
        tint=np.clip((.44-y)/.14,0,1)
        colors-=tint[:,None]*np.array((.095,.105,.094))
    elif kind=="leg":
        tint=np.clip((.109-y)/.087,0,1)*np.clip((z+.01)/.13,0,1)
        colors-=tint[:,None]*np.array((.087,.102,.090))
    else:
        tint=np.clip(z/.18,0,1)*np.exp(-((y-.64)/.20)**2)
        colors+=tint[:,None]*np.array((.021,.024,.018))
    linear=((colors+.055)/1.055)**2.4
    paint=mesh.color_attributes.new(name="Clay",type="FLOAT_COLOR",domain="POINT")
    paint.data.foreach_set("color", np.column_stack((linear,np.ones(len(y)))).astype(np.float32).ravel())
    mesh.materials.clear()
    mesh.materials.append(material)


bpy.ops.wm.read_factory_settings(use_empty=True)
mat=bpy.data.materials.new("Warm tan clay")
mat.use_nodes=True
shader=mat.node_tree.nodes.get("Principled BSDF")
shader.inputs["Roughness"].default_value=.85
vertex_color=mat.node_tree.nodes.new("ShaderNodeVertexColor")
vertex_color.layer_name="Clay"
mat.node_tree.links.new(vertex_color.outputs["Color"],shader.inputs["Base Color"])

torso=loft("Torso",[(h,x,z,0,-.02) for h,x,z in TORSO])
finish(torso,"torso",mat)
for side,suffix in [(-1,"R"),(1,"L")]:
    arm=loft("Forepaw"+suffix,ARM,side,paw=(.337,.019,.005))
    finish(arm,"arm",mat)
    leg=loft("Haunch"+suffix,LEG,side,paw=(.039,.022,.007))
    finish(leg,"leg",mat)
bpy.ops.export_scene.gltf(filepath=str(OUTPUT),export_format="GLB",export_yup=True,
                          export_animations=False,export_lights=False,export_cameras=False)
