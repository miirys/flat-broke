# blender -b -P art/blender_stuff.py
import bpy, bmesh, math, os
from mathutils import Vector
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "people")

def wipe(): bpy.ops.wm.read_factory_settings(use_empty=True)

def paint(o, rgb):
    for a in list(o.data.color_attributes): o.data.color_attributes.remove(a)
    a = o.data.color_attributes.new("Col", 'BYTE_COLOR', 'CORNER')
    c = [int(rgb[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    for d in a.data: d.color_srgb = (*c, 1)

def ball(p, s, rgb, seg=20, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=seg // 2, location=p, rotation=rot)
    o = bpy.context.object; o.scale = s
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.shade_smooth(); paint(o, rgb); return o

def box(p, s, rgb, bev=.02, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=p, rotation=rot)
    o = bpy.context.object; o.scale = s
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    m = o.modifiers.new("b", "BEVEL"); m.width = bev; m.segments = 3
    bpy.ops.object.modifier_apply(modifier="b")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.shade_smooth(); paint(o, rgb); return o

def spin(prof, rgb, seg=32):
    bm = bmesh.new(); rings = [[bm.verts.new((r * math.cos(i * math.tau / seg), r * math.sin(i * math.tau / seg), z)) for i in range(seg)] for r, z in prof]
    for a, b in zip(rings, rings[1:]):
        for i in range(seg): bm.faces.new((a[i], a[(i + 1) % seg], b[(i + 1) % seg], b[i]))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new("s"); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("s", me); bpy.context.collection.objects.link(o)
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.object.shade_smooth(); paint(o, rgb); return o

def tube(pts, w, rgb):
    cu = bpy.data.curves.new("t", 'CURVE'); cu.dimensions = '3D'; cu.bevel_depth = w; cu.bevel_resolution = 3
    s = cu.splines.new('POLY'); s.points.add(len(pts) - 1)
    for q, p in zip(s.points, pts): q.co = (*p, 1)
    cu.use_fill_caps = True
    o = bpy.data.objects.new("t", cu); bpy.context.collection.objects.link(o)
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.object.convert(target='MESH'); bpy.ops.object.shade_smooth(); paint(bpy.context.object, rgb); return bpy.context.object

def join(objs, name, at=(0, 0, 0)):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1: bpy.ops.object.join()
    o = bpy.context.object; o.name = name; o.data.name = name
    bpy.context.scene.cursor.location = at; bpy.ops.object.origin_set(type='ORIGIN_CURSOR'); return o

def save(n):
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, n + ".glb"), export_format='GLB', export_vertex_color='ACTIVE', export_all_vertex_colors=True, export_materials='NONE')

# helmet. front is -y here, +z in godot
wipe()
ST, DK, BR, RD = "a9b1ba", "15161c", "c4973d", "b5302c"
shell = spin([(0, .5), (.12, .492), (.26, .435), (.37, .34), (.445, .21), (.475, .06), (.47, -.08), (.445, -.22), (.4, -.34), (.385, -.37), (.36, -.37), (.36, -.33), (0, -.33)], ST)
rim = spin([(.385, -.33), (.425, -.33), (.44, -.36), (.43, -.41), (.39, -.42), (.36, -.4)], BR)
band = spin([(.474, .115), (.492, .105), (.492, .055), (.474, .045)], BR)
slit = []
for k in range(11):
    a = math.radians(-90 - 46 + 92 * k / 10)
    slit.append((math.cos(a) * .44, math.sin(a) * .44, -.02))
vis = tube(slit, .075, DK)
for v in vis.data.vertices: v.co.z = (v.co.z + .02) * 1.25 - .03
ridge = tube([(0, -.06, .515), (0, -.22, .46), (0, -.36, .345), (0, -.452, .19), (0, -.478, .1)], .028, BR)
low = tube([(0, -.478, -.13), (0, -.455, -.24), (0, -.42, -.34)], .028, BR)
holes = [ball((sx * (.12 + .085 * i), -math.sqrt(max(0, .452 ** 2 - (.12 + .085 * i) ** 2)) - .002, -.2 - .0 * i), (.023, .02, .03), DK, 10) for sx in (-1, 1) for i in range(3)]
riv = [ball((math.cos(a) * .488, math.sin(a) * .488, .08), (.024, .024, .024), "e0bd6c", 8) for a in [math.radians(q) for q in range(0, 360, 30)]]
dent = box((.21, -.4, .16), (.13, .02, .022), "7b838c", .006, (.35, .3, .7))
join([shell, rim, band, vis, ridge, low, dent] + holes + riv, "shell")
crest = []
for i in range(7):
    t = i / 6; a = math.radians(38 + 118 * t)
    crest.append(ball((0, -math.cos(a) * .52, math.sin(a) * .52 + .02), (.05 + .02 * math.sin(t * 3.1), .12, .1 + .07 * math.sin(t * 2.6 + .3)), RD, 12, (-(a - math.pi / 2), 0, 0)))
c = join(crest, "crest", (0, 0, .3))
m = c.modifiers.new("r", "REMESH"); m.mode = 'VOXEL'; m.voxel_size = .022; bpy.ops.object.modifier_apply(modifier="r")
m = c.modifiers.new("s", "SMOOTH"); m.iterations = 4; bpy.ops.object.modifier_apply(modifier="s")
m = c.modifiers.new("d", "DECIMATE"); m.ratio = .3; bpy.ops.object.modifier_apply(modifier="d"); bpy.ops.object.shade_smooth(); paint(c, RD)
e = []
for s in (-1, 1):
    a = math.radians(-90 + s * 21); e.append(ball((math.cos(a) * .5, math.sin(a) * .5, -.028), (.046, .03, .062), "fff0b8", 14))
join(e, "eyes", (0, -.4, -.028))
save("helmet")

# slime
wipe()
B, L, I = "62b4f5", "a9dcff", "10233f"
body = spin([(0, .98), (.035, .96), (.09, .87), (.2, .77), (.36, .68), (.5, .54), (.6, .36), (.645, .2), (.63, .09), (.57, .025), (.45, 0), (0, 0)], B, 36)
shine = ball((-.27, -.36, .56), (.1, .05, .06), L, 14, (.6, 0, -.5)); s2 = ball((-.12, -.46, .5), (.035, .03, .03), L, 10)
join([body, shine, s2], "body")
def eyes(kind):
    q = []
    for s in (-1, 1):
        x = s * .2; y = -.565
        if kind == "ok": q += [ball((x, y, .34), (.055, .03, .095), I, 14), ball((x + .018, y - .03, .375), (.018, .012, .026), "ffffff", 8)]
        if kind == "shut": q += [tube([(x - .07, y, .33), (x - .03, y - .01, .365), (x + .03, y - .01, .365), (x + .07, y, .33)], .018, I)]
        if kind == "pinch": q += [tube([(x - s * .07, y, .4), (x + s * .05 * -1 + s * .05, y - .02, .34), (x - s * .07, y, .28)][::1], .02, I)]
        if kind == "flat": q += [box((x, y - .01, .36), (.14, .02, .03), I, .01), ball((x, y, .32), (.04, .02, .04), I, 10)]
        if kind == "big": q += [ball((x, y + .01, .35), (.1, .04, .12), "ffffff", 16), ball((x, y - .03, .35), (.035, .02, .045), I, 10)]
    return q
def mouth(kind):
    y = -.6
    if kind == "smile": return [tube([(-.07, y, .22), (-.03, y - .012, .195), (.03, y - .012, .195), (.07, y, .22)], .016, I)]
    if kind == "open": return [ball((0, y + .01, .2), (.07, .03, .06), "5a1730", 14), ball((0, y - .012, .175), (.04, .015, .022), "e8798c", 10)]
    if kind == "wave": return [tube([(-.1, y, .2), (-.06, y, .225), (-.02, y - .01, .195), (.03, y - .01, .225), (.08, y, .195)], .016, I)]
    if kind == "line": return [box((0, y, .205), (.1, .02, .022), I, .008)]
    if kind == "small": return [ball((0, y, .205), (.028, .02, .034), "5a1730", 10)]
for n, a, b in [("ok", "ok", "smile"), ("talk", "ok", "open"), ("scared", "pinch", "wave"), ("happy", "shut", "open"), ("flat", "flat", "line"), ("shock", "big", "small")]:
    join(eyes(a) + mouth(b), "face_" + n)
save("slime")

# mana crystal and the prize cell
wipe()
bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=.42, radius2=0, depth=1, location=(0, 0, 1.1)); a = bpy.context.object; paint(a, "7de3e8")
bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=.42, radius2=0, depth=.6, location=(0, 0, .3), rotation=(math.pi, 0, 0)); b = bpy.context.object; paint(b, "4bb6cf")
join([a, b], "crystal", (0, 0, .7))
r = [spin([(.3, .5 + s), (.36, .5 + s), (.38, .46 + s), (.38, .4 + s), (.34, .36 + s), (.28, .36 + s)], BR, 20) for s in (-.36, .0, .06)]
g = spin([(0, .46), (.25, .44), (.3, .4), (.3, -.0), (.25, -.04), (0, -.06)], "7de3e8", 20); cap = spin([(0, .6), (.2, .58), (.34, .5), (.34, .44), (0, .44)], "555c66", 20); bot = spin([(0, -.16), (.3, -.14), (.34, -.08), (.34, -.0), (0, 0)], "555c66", 20)
join(r[:2] + [g, cap, bot], "cell", (0, 0, .2))
save("mana")
