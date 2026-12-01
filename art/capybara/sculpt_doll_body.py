"""Author the original doll body in Blender. Coordinates in the profiles are Godot Y-up."""
from pathlib import Path

import bpy
import numpy as np

OUTPUT = Path(__file__).resolve().parents[2] / "assets/characters/doll_body.glb"

# Height, lateral radius, depth radius. The center of every torso section is z=-.020.
# The belly is widest below the shoulders, like the little figure on the boot splash.
TORSO = [
    (.176,0,0), (.185,.151,.153), (.200,.248,.224), (.243,.357,.318),
    (.299,.426,.374), (.372,.467,.407), (.445,.479,.412), (.519,.471,.404),
    (.598,.444,.377), (.671,.413,.343), (.737,.376,.304), (.779,.351,.278),
    (.818,.322,.251), (.852,.282,.217), (.900,.218,.174), (.951,.160,.132),
    (1.000,.111,.098), (1.035,0,0),
]

# Height, lateral radius, depth radius, lateral center and depth center.
ARM = [
    # The underside of the mitten wraps around the grip used by held props.
    (.318,0,0,.395,.112), (.330,.044,.053,.396,.111), (.350,.077,.085,.397,.109),
    (.375,.100,.110,.398,.113), (.410,.114,.123,.399,.116),
    (.449,.118,.120,.396,.108), (.489,.111,.113,.390,.089),
    (.534,.103,.103,.378,.063), (.586,.104,.105,.365,.040),
    (.646,.106,.109,.343,.018), (.704,.101,.108,.315,.002),
    (.746,.090,.095,.292,-.004), (.780,.056,.061,.275,-.007), (.794,0,0,.265,-.007),
]
LEG = [
    # A low toe, a tucked ankle and a round haunch form the two-lobed silhouette.
    (.000,0,0,.186,.065), (.007,.092,.126,.186,.065), (.023,.127,.162,.186,.065),
    (.046,.143,.174,.186,.062), (.079,.146,.167,.185,.055),
    (.104,.143,.154,.183,.047), (.125,.131,.138,.182,.034),
    (.136,.147,.157,.188,.055), (.155,.178,.182,.194,.060),
    (.206,.204,.212,.199,.069), (.273,.207,.216,.190,.061),
    (.341,.198,.199,.170,.036), (.402,.144,.144,.148,-.029), (.465,0,0,.146,-.034),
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


def soften_hip_join(mesh, kind, x, y, z):
    """Share a rounded belly normal where the rigid haunches enter the torso."""
    leg_squash = (.361-.075)/.361
    height = .361 + (y-.361)*leg_squash if kind == "leg" else y
    weight = np.clip((.375-height)/.075,0,1)
    if kind == "leg":
        weight *= np.clip((y-.120)/.050,0,1)
    weight = (weight*weight*(3-2*weight))[:,None]
    # In Blender, Godot's +Z face points along -Y and +Y height points up.
    vertical = (height-.464)/.374**2
    if kind == "leg":
        vertical *= leg_squash
    belly = np.column_stack((x/.46**2, -(z+.02)/.394**2, vertical))
    belly /= np.maximum(np.linalg.norm(belly,axis=1,keepdims=True),1e-8)
    original = np.empty(len(x)*3,np.float32)
    mesh.vertices.foreach_get("normal",original)
    normals = original.reshape(-1,3)*(1-weight) + belly*weight
    normals /= np.maximum(np.linalg.norm(normals,axis=1,keepdims=True),1e-8)
    mesh.normals_split_custom_set_from_vertices(normals.tolist())


def finish(obj,kind,material):
    mesh=obj.data
    mesh.polygons.foreach_set("use_smooth", np.ones(len(mesh.polygons),dtype=bool))
    pos=np.empty(len(mesh.vertices)*3,np.float32)
    mesh.vertices.foreach_get("co",pos)
    x, inverse_z, y = pos.reshape((-1,3)).T
    z=-inverse_z
    if kind in ("torso","leg"):
        soften_hip_join(mesh,kind,x,y,z)
    # Body tan matches the print's coat. Slight gradients keep fingers and toes legible.
    base=np.array((.741,.569,.431))
    colors=np.broadcast_to(base,(len(y),3)).copy()
    if kind=="arm":
        # A diagonal cap of cocoa clay wraps over the end of each mitten.
        edge = .355 + 1.18*(z-.122) - .45*(np.abs(x)-.399)
        tint = np.clip((edge-y)/.010 + .5,0,1)
        colors -= tint[:,None] * np.array((.190,.207,.175))
    elif kind=="leg":
        tint = np.clip((.128-y)/.010,0,1)
        colors -= tint[:,None] * np.array((.235,.247,.205))
        # A little pigment settles into the two sculpted toe creases.
        crease = np.exp(-((np.abs(np.abs(x)-.186)-.050)/.011)**2 - ((y-.062)/.045)**2)
        colors -= (crease*np.clip((z-.165)/.060,0,1))[:,None]*np.array((.057,.045,.032))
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
    arm=loft("Forepaw"+suffix,ARM,side,paw=(.400,.023,.003))
    finish(arm,"arm",mat)
    leg=loft("Haunch"+suffix,LEG,side,paw=(.060,.037,.015))
    finish(leg,"leg",mat)
bpy.ops.export_scene.gltf(filepath=str(OUTPUT),export_format="GLB",export_yup=True,
                          export_animations=False,export_lights=False,export_cameras=False)
