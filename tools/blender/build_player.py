import bpy, math, bmesh
from mathutils import Vector, Quaternion

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.preferences.addon_enable(module="bl_ext.user_default.mpfb")
from bl_ext.user_default.mpfb.services.humanservice import HumanService
HumanService.create_human()
human = bpy.context.scene.objects["Human"]
HumanService.add_builtin_rig(human, "default")
tgt = bpy.context.scene.objects["Human.rig"]
tgt.name = "MHRig"
me = human.data

def mat(name, color, rough):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (*color, 1.0)
    b.inputs["Roughness"].default_value = rough
    return m

M_SKIN  = mat("Skin",   (0.64, 0.44, 0.34), 0.70)
M_SHIRT = mat("Shirt",  (0.62, 0.05, 0.08), 0.85)
M_SHORT = mat("Shorts", (0.92, 0.92, 0.90), 0.85)
M_SOCK  = mat("Socks",  (0.62, 0.05, 0.08), 0.82)
M_BOOT  = mat("Boots",  (0.03, 0.03, 0.04), 0.45)
M_LIPS  = mat("Lips",   (0.40, 0.16, 0.14), 0.68)
M_BROW  = mat("Brow",   (0.07, 0.045, 0.03), 0.62)
M_LASH  = mat("Lash",   (0.045, 0.03, 0.02), 0.60)
M_HAIR  = mat("Hair",   (0.055, 0.035, 0.025), 0.60)
M_SCL   = mat("Sclera", (0.97, 0.96, 0.95), 0.40)
M_IRIS  = mat("Iris",   (0.10, 0.07, 0.05), 0.32)
M_PUP   = mat("Pupil",  (0.02, 0.02, 0.02), 0.20)
M_CREASE= mat("Crease", (0.47, 0.29, 0.21), 0.60)
ORDER = [M_SKIN, M_SHIRT, M_SHORT, M_SOCK, M_BOOT, M_LIPS, M_BROW, M_LASH, M_HAIR, M_SCL, M_IRIS, M_PUP, M_CREASE]
me.materials.clear()
for m in ORDER: me.materials.append(m)
MI = {m.name: i for i, m in enumerate(ORDER)}

# ---------- measure anatomy from MPFB helper groups ----------
vg_names = [g.name for g in human.vertex_groups]
def group_verts(gname):
    gi = human.vertex_groups[gname].index
    out = []
    for v in me.vertices:
        for g in v.groups:
            if g.group == gi and g.weight > 0.5:
                out.append(v.index); break
    return out
def bbox(idxs):
    xs = [me.vertices[i].co.x for i in idxs]; ys = [me.vertices[i].co.y for i in idxs]; zs = [me.vertices[i].co.z for i in idxs]
    return (min(xs), max(xs)), (min(ys), max(ys)), (min(zs), max(zs))
def centroid(idxs):
    c = Vector((0, 0, 0))
    for i in idxs: c += me.vertices[i].co
    return c / max(len(idxs), 1)

H = max(v.co.z for v in me.vertices)
eyL = group_verts("helper-l-eye"); eyR = group_verts("helper-r-eye")
teeth = group_verts("helper-upper-teeth") + group_verts("helper-lower-teeth")
hairh = group_verts("helper-hair")
lashL = group_verts("helper-l-eyelashes-1") + group_verts("helper-l-eyelashes-2")
lashR = group_verts("helper-r-eyelashes-1") + group_verts("helper-r-eyelashes-2")
print("COUNTS", len(eyL), len(eyR), len(teeth), len(hairh), len(lashL))
cL, cR = centroid(eyL), centroid(eyR)
bx, by, bz = bbox(eyL)
r_eye = (bz[1] - bz[0]) / 2.0
cM = centroid(teeth)
hx, hy, hz = bbox(hairh)
print("EYE_L", [round(v,4) for v in cL], "EYE_R", [round(v,4) for v in cR], "R_EYE", round(r_eye,4))
print("MOUTH", [round(v,4) for v in cM])
print("HAIR_BBOX z", round(hz[0],3), round(hz[1],3), "y", round(hy[0],3), round(hy[1],3), "x", round(hx[0],3), round(hx[1],3))
head_front = min(v.co.y for v in me.vertices if v.co.z > H - 0.10 * H)
print("HEAD_TOP", round(H,3), "FRONT", round(head_front,3))

# ---------- strip every helper: keep only 'body' verts ----------
bpy.context.view_layer.objects.active = human
human.select_set(True)
if me.shape_keys:
    bpy.ops.object.shape_key_remove(all=True)
gi_body = human.vertex_groups["body"].index
keep = set()
for v in me.vertices:
    for g in v.groups:
        if g.group == gi_body and g.weight > 0.5:
            keep.add(v.index); break
kill = [v.index for v in me.vertices if v.index not in keep]
bm = bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table()
bmesh.ops.delete(bm, geom=[bm.verts[i] for i in sorted(kill)], context='VERTS')
bm.to_mesh(me); bm.free(); me.update()
while any(m.type == 'MASK' for m in human.modifiers):
    for i, m in enumerate(human.modifiers):
        if m.type == 'MASK':
            human.modifiers.remove(human.modifiers[i]); break
for o in list(bpy.data.objects):
    if o.type == 'MESH' and o.name != "Human":
        bpy.data.objects.remove(o, do_unlink=True)
print("STRIPPED_VERTS", len(me.vertices), "KILLED", len(kill))

# ---------- kit by bone region ----------
bones = tgt.data.bones
def seg(name):
    b = bones.get(name)
    return None if b is None else (b.head_local.copy(), b.tail_local.copy())
def dist_seg(p, a, b):
    ab = b - a; d = ab.length; t = 0.0
    if d > 1e-6: t = max(0.0, min(1.0, (p - a).dot(ab) / (d * d)))
    return (p - (a + ab * t)).length, t
REGIONS = []
for s in ("upperleg01.L", "upperleg01.R"): REGIONS.append(("thigh", s))
for s in ("lowerleg01.L", "lowerleg01.R"): REGIONS.append(("shin", s))
for s in ("foot.L", "foot.R", "toe1-1.L", "toe1-1.R"): REGIONS.append(("foot", s))
for s in ("upperarm01.L", "upperarm01.R"): REGIONS.append(("upperarm", s))
for s in ("lowerarm01.L", "lowerarm01.R", "wrist.L", "wrist.R"): REGIONS.append(("lowerarm", s))
for s in ("pelvis.L", "spine02", "spine03", "spine05", "clavicle.L", "clavicle.R"): REGIONS.append(("torso", s))
REGIONS.append(("head", "neck01")); REGIONS.append(("head", "head"))
SEGS = [(k, seg(n)) for k, n in REGIONS if seg(n)]
hip_z = bones["upperleg01.L"].head_local.z
def kit_index(co):
    best, bt, bk = 1e9, 0.0, "torso"
    for kind, (a, b) in SEGS:
        d, t = dist_seg(co, a, b)
        if d < best: best, bt, bk = d, t, kind
    if bk == "foot": return MI["Boots"]
    if bk == "shin": return MI["Socks"]
    if bk == "thigh": return MI["Shorts"] if bt < 0.62 else MI["Skin"]
    if bk == "upperarm": return MI["Shirt"] if (bt < 0.78 or abs(co.x) < 0.085 * H) else MI["Skin"]
    if bk == "lowerarm": return MI["Skin"]
    if bk == "head": return MI["Skin"]
    return MI["Shorts"] if co.z < hip_z + 0.035 * H else MI["Shirt"]
for p in me.polygons:
    c = Vector((0, 0, 0))
    for vi in p.vertices: c += me.vertices[vi].co
    p.material_index = kit_index(c / len(p.vertices))

# ---------- paint face features onto the skin ----------
eye_z = (cL.z + cR.z) / 2.0
eye_x = (abs(cL.x) + abs(cR.x)) / 2.0
mouth_z = cM.z
HD = H - (mouth_z - 0.075)
hairline_front = H - 0.255 * HD
print("FACE_ANCHORS", round(eye_z,4), round(eye_x,4), round(mouth_z,4), round(HD,4), round(hairline_front,4))
# collar / neck cleanup: keep the neck skin clear of the shirt
neck = 0
for p in me.polygons:
    c = Vector((0, 0, 0))
    for vi in p.vertices: c += me.vertices[vi].co
    c /= len(p.vertices)
    if p.material_index in (MI["Shirt"], MI["Shorts"]) and c.z > 1.40 and ((c.x * c.x + (c.y + 0.02) * (c.y + 0.02)) ** 0.5) < 0.062:
        p.material_index = MI["Skin"]; neck += 1
print("NECK_FIX", neck)

# ---------- eyeballs ----------
def add_sphere(name, m, loc, r, seg_u=24, ring=16):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg_u, ring_count=ring, radius=r, location=loc)
    o = bpy.context.active_object; o.name = name
    o.data.materials.append(m)
    for pp in o.data.polygons: pp.use_smooth = True
    return o
parts = []
for c in (cL, cR):
    fwd = Vector((0, -1, 0))
    parts.append(add_sphere("Sclera", M_SCL, c + Vector((0, r_eye * 0.02, 0.0015)), r_eye * 1.12))
    iris = add_sphere("Iris", M_IRIS, c + Vector((0, r_eye * 0.02, 0.0015)) + fwd * (r_eye * 1.02), r_eye * 0.62, 24, 14)
    iris.scale = (1.0, 0.16, 1.0)
    pup = add_sphere("Pupil", M_PUP, c + Vector((0, r_eye * 0.02, 0.0015)) + fwd * (r_eye * 1.10), r_eye * 0.30, 18, 12)
    pup.scale = (1.0, 0.16, 1.0)
    parts.append(iris); parts.append(pup)
for o in parts:
    bpy.context.view_layer.objects.active = o; o.select_set(True)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    vg = o.vertex_groups.new(name="head"); vg.add(range(len(o.data.vertices)), 1.0, 'REPLACE')
    o.select_set(False)
bpy.ops.object.select_all(action='DESELECT')
for o in parts: o.select_set(True)
human.select_set(True); bpy.context.view_layer.objects.active = human
bpy.ops.object.join()
print("JOINED", len(me.vertices), "SLOTS", len(me.materials))

# ---------- skin texture ----------
skin = me.materials[MI["Skin"]]
nt = skin.node_tree
bsdf = nt.nodes.get("Principled BSDF")
tex = nt.nodes.new("ShaderNodeTexImage")
tex.image = bpy.data.images.load("/downloads/coach3d/assets/textures/face_skin.png")
nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
print("SKIN_TEXTURE_WIRED")

# ---------- retarget ----------
MAP = {
 "root":"root","DEF-hips":"pelvis.L","DEF-spine.001":"spine02","DEF-spine.002":"spine03","DEF-spine.003":"spine05",
 "DEF-neck":"neck01","DEF-head":"head","DEF-shoulder.L":"clavicle.L","DEF-shoulder.R":"clavicle.R",
 "DEF-upper_arm.L":"upperarm01.L","DEF-upper_arm.R":"upperarm01.R","DEF-forearm.L":"lowerarm01.L","DEF-forearm.R":"lowerarm01.R",
 "DEF-hand.L":"wrist.L","DEF-hand.R":"wrist.R","DEF-thigh.L":"upperleg01.L","DEF-thigh.R":"upperleg01.R",
 "DEF-shin.L":"lowerleg01.L","DEF-shin.R":"lowerleg01.R","DEF-foot.L":"foot.L","DEF-foot.R":"foot.R",
 "DEF-toe.L":"toe1-1.L","DEF-toe.R":"toe1-1.R",
}
bpy.ops.import_scene.gltf(filepath="/downloads/coach3d/assets/anims/AnimationLibrary_Godot_Standard.gltf")
src = None
for ob in bpy.data.objects:
    if ob.type == 'ARMATURE' and ob.name != "MHRig":
        src = ob
Rs = {k: src.data.bones[k].matrix_local.to_quaternion() for k in MAP if k in src.data.bones}
Rt = {v: tgt.data.bones[v].matrix_local.to_quaternion() for v in MAP.values() if v in tgt.data.bones}
if src.animation_data is None: src.animation_data_create()
tgt.animation_data_create()
for pb in tgt.pose.bones: pb.rotation_mode = 'QUATERNION'
WANT = ["Idle_Loop", "Walk_Loop", "Jog_Fwd_Loop", "Sprint_Loop", "Jump_Loop", "Jump_Start",
        "Jump_Land", "Roll", "Punch_Cross", "Crouch_Idle_Loop", "Hit_Chest", "Death01"]
made = []
for act in list(bpy.data.actions):
    if not any(w in act.name for w in WANT): continue
    src.animation_data.action = act
    f0, f1 = int(act.frame_range[0]), int(act.frame_range[1])
    if f1 - f0 < 2: continue
    na = bpy.data.actions.new(name="MH_" + act.name); na.use_fake_user = True
    tgt.animation_data.action = na
    for f in range(f0, f1 + 1):
        bpy.context.scene.frame_set(f)
        for sname, tname in MAP.items():
            if sname not in Rs or tname not in Rt: continue
            ps = src.pose.bones.get(sname); pt = tgt.pose.bones.get(tname)
            if ps is None or pt is None: continue
            qs = ps.matrix_basis.to_quaternion()
            rs, rt = Rs[sname], Rt[tname]
            pt.rotation_quaternion = rt.inverted() @ (rs @ qs @ rs.inverted()) @ rt
            pt.keyframe_insert(data_path="rotation_quaternion", frame=f - f0 + 1)
    made.append(na.name)
print("CLIPS", len(made))
for ob in list(bpy.data.objects):
    if ob == src or (ob.type == 'MESH' and ob.parent == src):
        bpy.data.objects.remove(ob, do_unlink=True)
bpy.ops.wm.save_as_mainfile(filepath="/tmp/mh_final.blend")
bpy.ops.export_scene.gltf(filepath="/downloads/coach3d/assets/players/mh_player.glb", export_format='GLB',
    export_animations=True, export_animation_mode='ACTIONS', export_skins=True, export_apply=False)
print("SAVED_BASE")

# ---------- close-up render (rest pose) ----------
import math as _m
sc = bpy.context.scene
if tgt.animation_data:
    tgt.animation_data.action = None
sc.frame_set(1)
dg = bpy.context.evaluated_depsgraph_get(); ev = human.evaluated_get(dg); m2 = ev.to_mesh()
mw = human.matrix_world
pts = [mw @ v.co for v in m2.vertices]
top = max(p.z for p in pts); low = top - 0.26
head = [p for p in pts if p.z > low]
cx = sum(p.x for p in head)/len(head); cy = sum(p.y for p in head)/len(head); cz = (top+low)/2
cd = bpy.data.cameras.new("C"); cd.lens = 75
cam = bpy.data.objects.new("C", cd); sc.collection.objects.link(cam); sc.camera = cam
hh = top - low
dd = (hh/0.66)/(2*_m.tan(_m.atan(18.0/75.0)))
cam.location = (cx + 0.012, cy - dd, cz + 0.004)
cam.rotation_euler = (_m.radians(90), 0, _m.radians(1.5))
ld = bpy.data.lights.new("L", type='SUN'); lo = bpy.data.objects.new("L", ld); sc.collection.objects.link(lo)
lo.rotation_euler = (_m.radians(52), 0, _m.radians(34)); ld.energy = 2.5
la = bpy.data.lights.new("F", type='AREA'); loa = bpy.data.objects.new("F", la); sc.collection.objects.link(loa)
loa.location = (cx+0.40, cy-0.95, cz+0.05); loa.rotation_euler = (_m.radians(84),0,_m.radians(20)); la.energy = 38; la.size = 0.9
lb = bpy.data.lights.new("R", type='AREA'); lob = bpy.data.objects.new("R", lb); sc.collection.objects.link(lob)
lob.location = (cx-0.45, cy-0.75, cz+0.02); lob.rotation_euler = (_m.radians(88),0,_m.radians(-26)); lb.energy = 16; lb.size = 0.9
sc.render.engine='CYCLES'; sc.cycles.samples=48; sc.cycles.device='CPU'
sc.render.resolution_x=640; sc.render.resolution_y=640
sc.world = bpy.data.worlds.new("W"); sc.world.use_nodes=True
sc.world.node_tree.nodes["Background"].inputs[0].default_value=(0.09,0.11,0.15,1)
sc.render.filepath = "/downloads/face_v20.png"; bpy.ops.render.render(write_still=True)
print("DONE")
