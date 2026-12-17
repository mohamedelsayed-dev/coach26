import bpy, json, math
from mathutils import Vector
bpy.ops.wm.open_mainfile(filepath="/tmp/mh_final.blend")
h = bpy.data.objects["Human"]; me = h.data
uvl = me.uv_layers.active.data
names = [m.name for m in me.materials]; MI = {n: i for i, n in enumerate(names)}
H = max(v.co.z for v in me.vertices)
# anchors recomputed the same way as build4
gi = {g.name: g.index for g in h.vertex_groups}
def gverts(gname):
    idx = gi[gname]; out = []
    for v in me.vertices:
        for g in v.groups:
            if g.group == idx and g.weight > 0.5:
                out.append(v.index); break
    return out
def cent(idxs):
    c = Vector((0,0,0))
    for i in idxs: c += me.vertices[i].co
    return c / max(len(idxs),1)
cL = cent([i for i in range(len(me.vertices)) if me.vertices[i].co.x > 0 and abs(me.vertices[i].co.z - 1.5462) < 0.02]) if False else None
# use stored constants from build4 print
EYE_Z, EYE_X, MOUTH_Z, HD, HAIRLINE = 1.5462, 0.0308, 1.4833, 0.259, 1.601
R_EYE = 0.0138
regions = {}
for p in me.polygons:
    if me.materials[p.material_index].name != "Skin":
        continue
    c = Vector((0,0,0))
    for vi in p.vertices: c += me.vertices[vi].co
    c /= len(p.vertices)
    n = p.normal
    dxa = abs(c.x)
    reg = None
    if c.z > HAIRLINE or (c.y > 0.015 and c.z > EYE_Z + 0.45 * HD):
        reg = "hair"
    elif n.y < -0.10:
        if EYE_X * 0.30 < dxa < EYE_X * 1.9 and (EYE_Z + 0.090*HD) < c.z < (EYE_Z + 0.130*HD):
            reg = "brow"
        elif EYE_X * 0.30 < dxa < EYE_X * 1.9 and (EYE_Z + 0.060*HD) < c.z < (EYE_Z + 0.080*HD):
            reg = "crease"
        elif EYE_X * 0.30 < dxa < EYE_X * 1.9 and (EYE_Z + 0.038*HD) < c.z < (EYE_Z + 0.055*HD):
            reg = "lash"
        elif abs(c.z - MOUTH_Z) < 0.036*HD and dxa < 0.115*HD:
            reg = "lips"
        elif 0.9*R_EYE < math.hypot(dxa - EYE_X, c.z - EYE_Z) < 2.2*R_EYE:
            reg = "socket"
        elif abs(c.z - MOUTH_Z) < 0.10*HD and dxa < 0.30*HD:
            reg = "moutharea"
    if reg:
        uv = [tuple(round(x, 5) for x in uvl[li].uv) for li in p.loop_indices]
        regions.setdefault(reg, []).append(uv)
json.dump(regions, open("/tmp/uvregions.json", "w"))
print("REGIONS", {k: len(v) for k, v in regions.items()})
