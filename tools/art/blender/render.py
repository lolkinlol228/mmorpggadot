"""Пиксельный рендер героя из Blender (headless).

blender -b --factory-startup -P render.py -- <glb> <out_dir> [test]

На каждый кадр два прохода Workbench без сглаживания:
  id_*.png    — плоские цвета материалов (кожа, волосы, рубаха, жилет, штаны, сапоги, глаза);
  light_*.png — тот же кадр белым под студийным светом (яркость → тон в палитре).
Палитру, контур и листы собирает compose.py.
"""
import bpy, sys, math, os
from mathutils import Vector

argv = sys.argv[sys.argv.index('--') + 1:]
GLB, OUT = argv[0], argv[1]
TEST = len(argv) > 2 and argv[2] == 'test'
W, H = 32, 56
SS = 4                   # суперсэмплинг: рендер ×4, compose.py сводит блоки 4×4
FEET_ROW = 53.5          # низ ступни, как у рисованного героя
BODY_PX = 46             # рост в пикселях
ELEV = 10                # наклон камеры, градусы
# пропорции «как в 2D-играх»: крупная голова, короткие ноги/руки, крупные кисти и ступни
HEAD_R = 0.2               # радиус «2D-головы», м (манекен ~1.8 м)
SCALES = {'hand_l': 1.35, 'hand_r': 1.35, 'spine_01': (1.2, 1.0, 1.2),
          'thigh_l': (1.15, 0.7, 1.15), 'thigh_r': (1.15, 0.7, 1.15), 'foot_l': 1.3, 'foot_r': 1.3,
          'upperarm_l': (1.1, 0.85, 1.1), 'upperarm_r': (1.1, 0.85, 1.1),
          'lowerarm_l': (1, 0.85, 1), 'lowerarm_r': (1, 0.85, 1)}

# материалы: имя -> цвет id-прохода (линейный, чистые оттенки, чтобы легко различать)
IDS = {
    'skin': (1, 0, 0), 'hair': (0, 1, 0), 'shirt': (0, 0, 1), 'vest': (1, 1, 0),
    'pants': (0, 1, 1), 'boots': (1, 0, 1), 'eyes': (0, 0, 0), 'belt': (1, 1, 1),
    'blade': (1, 0.5, 0),
}
ANIMS = {  # имя действия -> число кадров в листе
    'Idle_Loop': 4, 'Walk_Loop': 8, 'Jog_Fwd_Loop': 8, 'Sword_Attack': 8,
}
DIRS = ['s', 'sw', 'w', 'nw', 'n', 'ne', 'e', 'se']

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=GLB)
scene = bpy.context.scene
for o in list(bpy.data.objects):
    if o.type == 'MESH' and o.name.startswith('Icosphere'):
        bpy.data.objects.remove(o)
arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
arm.rotation_mode = 'XYZ'
BASE_ROT = arm.rotation_euler.copy()
print('BASE_ROT', tuple(BASE_ROT))


def face(deg):
    arm.rotation_euler = (BASE_ROT.x, BASE_ROT.y, BASE_ROT.z + math.radians(deg))
body = next(o for o in bpy.data.objects if o.type == 'MESH')


def mat(name):
    m = bpy.data.materials.get('px_' + name) or bpy.data.materials.new('px_' + name)
    m.diffuse_color = (*IDS[name], 1)
    return m


# ---- раскраска лиц по костям (поза покоя) ----
arm.data.pose_position = 'REST'
bpy.context.view_layer.update()
bones = arm.data.bones
mw = body.matrix_world
gname = {g.index: g.name for g in body.vertex_groups}
me = body.data
dom = []
for v in me.vertices:
    best = max(v.groups, key=lambda g: g.weight, default=None)
    dom.append(gname.get(best.group, '') if best else '')
head_vs = [mw @ v.co for i, v in enumerate(me.vertices) if dom[i] == 'Head']
hz0 = min(p.z for p in head_vs); hz1 = max(p.z for p in head_vs)
hy0 = min(p.y for p in head_vs); hy1 = max(p.y for p in head_vs)
hx0 = min(p.x for p in head_vs); hx1 = max(p.x for p in head_vs)
calf_l = arm.matrix_world @ bones['calf_l'].head_local
foot_l = arm.matrix_world @ bones['foot_l'].head_local
boot_top = foot_l.z + (calf_l.z - foot_l.z) * 0.45
pelvis_z = (arm.matrix_world @ bones['thigh_l'].head_local).z
eye_z = hz0 + (hz1 - hz0) * 0.6
neck_z = (arm.matrix_world @ bones['neck_01'].head_local).z

me.materials.clear()
order = [k for k in IDS if k != 'blade']
for n in order:
    me.materials.append(mat(n))
idx = {n: i for i, n in enumerate(order)}
for p in me.polygons:
    c = mw @ p.center
    names = [dom[v] for v in p.vertices]
    g = max(set(names), key=names.count)
    if g in ('Head', 'neck_01'):
        depth = (c.y - hy0) / (hy1 - hy0)          # 0 — лицо, 1 — затылок
        hz = (c.z - hz0) / (hz1 - hz0)
        hair = hz > 0.8 - depth * 0.25 or (depth > 0.62 and hz > 0.25)
        k = 'hair' if g == 'Head' and hair else 'skin'
    elif g.startswith(('spine', 'clavicle')):
        k = 'belt' if c.z < pelvis_z + 0.07 else 'vest'
    elif g.startswith('upperarm'):
        k = 'shirt'
    elif g.startswith(('lowerarm', 'hand', 'index', 'middle', 'ring', 'pinky', 'thumb')):
        k = 'skin'
    elif g.startswith(('foot', 'ball')):
        k = 'boots'
    elif g.startswith(('calf',)):
        k = 'boots' if c.z < boot_top else 'pants'
    else:  # pelvis, thigh
        k = 'pants'
    p.material_index = idx[k]

# голова манекена (вытянутая, реалистичная) — долой; вместо неё круглая «2D-голова» на той же кости
import bmesh
bm = bmesh.new(); bm.from_mesh(me)
bm.verts.ensure_lookup_table()
bmesh.ops.delete(bm, geom=[f for f in bm.faces
                           if sum(dom[v.index] == 'Head' for v in f.verts) * 2 > len(f.verts)], context='FACES')
bm.to_mesh(me); bm.free()

hb_head = arm.matrix_world @ bones['Head'].head_local
R = HEAD_R
hc = hb_head + Vector((0, -R * 0.05, R * 1.12))
bpy.ops.mesh.primitive_uv_sphere_add(radius=R, segments=24, ring_count=16, location=hc)
hd = bpy.context.object
hd.name = 'head2d'
hd.scale = (1.0, 0.92, 0.94)
for n in order:
    hd.data.materials.append(mat(n))
for p in hd.data.polygons:
    c = p.center                     # локальные координаты сферы
    depth = (c.y + R) / (2 * R)      # 0 — лицо (−Y), 1 — затылок
    hz = (c.z + R) / (2 * R)
    side = abs(c.x) / R
    hair = hz > 0.8 - depth * 0.3 or (depth > 0.55 and hz > 0.18) or (side > 0.8 and hz > 0.45)
    p.material_index = idx['hair' if hair else 'skin']
bpy.context.view_layer.update()
hwm = hd.matrix_world.copy()
hd.parent = arm; hd.parent_type = 'BONE'; hd.parent_bone = 'Head'
bpy.context.view_layer.update()
hd.matrix_world = hwm
eye_z = hc.z + R * 0.08
hx0, hx1 = hc.x - R, hc.x + R
hy0 = hc.y - R * 0.92

# глаза — точки на лице, прикреплены к кости головы (не рендерятся, их рисует compose.py)
for sx in (-1, 1):
    bpy.ops.mesh.primitive_cube_add(size=1)
    e = bpy.context.object
    e.name = 'eye_%d' % sx
    e.scale = (0.026, 0.02, 0.042)
    e.location = (sx * (hx1 - hx0) * 0.17 + (hx0 + hx1) / 2, hy0, eye_z)
    e.data.materials.append(mat('eyes'))
    bpy.context.view_layer.update()
    wm = e.matrix_world.copy()
    e.parent = arm
    e.parent_type = 'BONE'
    e.parent_bone = 'Head'
    bpy.context.view_layer.update()
    e.matrix_world = wm
    e.hide_render = True

SWORD_AXIS = os.environ.get('SWORD_AXIS', '')
if 'sword' in os.environ.get('PROPS', 'sword'):
    hb = bones['hand_r']
    bpy.ops.mesh.primitive_cube_add(size=1)
    sw = bpy.context.object
    sw.name = 'sword'
    sw.data.materials.append(mat('blade'))
    # ось клинка — по направлению большого пальца (поперёк кисти), рукоять — в середине ладони
    inv = hb.matrix_local.inverted()
    thumb = inv @ bones['thumb_01_r'].head_local
    palm = inv @ bones['middle_01_r'].head_local
    d = Vector((thumb.x, 0, thumb.z)).normalized()
    if SWORD_AXIS == 'flip':
        d = -d
    blade = 0.85
    sw.scale = (0.035, 0.035, 0.035)
    sw.data.transform(__import__('mathutils').Matrix.Diagonal((1, 1, blade / 0.035, 1)))
    sw.rotation_mode = 'QUATERNION'
    sw.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d)
    sw.parent = arm; sw.parent_type = 'BONE'; sw.parent_bone = 'hand_r'
    grip = palm * 0.55 + d * (blade * 0.5 - 0.03)
    sw.location = (grip.x, grip.y - hb.length, grip.z)
    print('SWORD dir', tuple(round(v, 2) for v in d), 'palm', tuple(round(v, 3) for v in palm))
arm.data.pose_position = 'POSE'


# ---- анимации: убрать ключи масштаба, чтобы голова/кисти держали свой масштаб ----
def fcurves(action):
    if getattr(action, 'layers', None):
        for layer in action.layers:
            for strip in layer.strips:
                for cb in strip.channelbags:
                    yield cb, cb.fcurves
    else:
        yield None, action.fcurves


for a in bpy.data.actions:
    for cb, fcs in fcurves(a):
        for fc in [f for f in fcs if f.data_path.endswith('.scale')]:
            fcs.remove(fc)
ad = arm.animation_data or arm.animation_data_create()
for t in list(ad.nla_tracks):
    ad.nla_tracks.remove(t)
for name, k in SCALES.items():
    arm.pose.bones[name].scale = k if isinstance(k, tuple) else (k, k, k)


def use(action_name):
    a = bpy.data.actions[action_name]
    ad.action = a
    if hasattr(ad, 'action_slot') and a.slots:
        ad.action_slot = a.slots[0]
    return a


# ---- камера и рендер ----
cam_data = bpy.data.cameras.new('cam')
cam_data.type = 'ORTHO'
cam = bpy.data.objects.new('cam', cam_data)
scene.collection.objects.link(cam)
scene.camera = cam
el = math.radians(ELEV)
target = Vector((0, 0, 0.95))
cam.location = target + Vector((0, -10 * math.cos(el), 10 * math.sin(el)))
cam.rotation_euler = (math.pi / 2 - el, 0, 0)
cam_data.ortho_scale = 2.4

r = scene.render
r.engine = 'BLENDER_WORKBENCH'
r.resolution_x, r.resolution_y, r.resolution_percentage = W * SS, H * SS, 100
r.film_transparent = True
r.image_settings.file_format = 'PNG'
r.image_settings.color_mode = 'RGBA'
scene.display.render_aa = 'OFF'
scene.view_settings.view_transform = 'Standard'
sh = scene.display.shading


def screen_ys(w2c_):
    dg = bpy.context.evaluated_depsgraph_get()
    ys = []
    for ob in (body, bpy.data.objects['head2d']):
        ev = ob.evaluated_get(dg)
        m = ev.to_mesh()
        ys += [w2c_(scene, cam, ev.matrix_world @ v.co).y for v in m.vertices]
        ev.to_mesh_clear()
    return ys


def fit():
    """Подогнать масштаб и сдвиг камеры: рост BODY_PX, ступни на FEET_ROW (по кадру покоя спереди)."""
    from bpy_extras.object_utils import world_to_camera_view
    use('Idle_Loop'); scene.frame_set(0); face(0)
    for _ in range(3):
        bpy.context.view_layer.update()
        ys = screen_ys(world_to_camera_view)
        span = max(ys) - min(ys)
        cam_data.ortho_scale *= span / (BODY_PX / H)
        bpy.context.view_layer.update()
    low = min(screen_ys(world_to_camera_view))
    want = 1 - FEET_ROW / H
    up = cam.matrix_world.to_3x3() @ Vector((0, 1, 0))
    cam.location += up * (low - want) * cam_data.ortho_scale


fit()
os.makedirs(OUT, exist_ok=True)


import json
from bpy_extras.object_utils import world_to_camera_view as w2c
eyes = [bpy.data.objects['eye_-1'], bpy.data.objects['eye_1']]
head_pb = arm.pose.bones['Head']
EYES = {}


def eye_points(path):
    """Экранные точки глаз (в пикселях кадра) и видны ли они: глаз виден, если смотрит в камеру."""
    bpy.context.view_layer.update()
    hc = arm.matrix_world @ ((head_pb.head + head_pb.tail) / 2)
    to_cam = (cam.matrix_world.to_3x3() @ Vector((0, 0, 1))).normalized()
    pts = []
    for e in eyes:
        p = e.matrix_world.translation
        v = w2c(scene, cam, p)
        side = (p - hc).normalized().dot(to_cam)
        pts.append([v.x * W, (1 - v.y) * H, round(side, 3)])
    EYES[path] = pts


def shot(path):
    eye_points(path)
    sh.light = 'FLAT'; sh.color_type = 'MATERIAL'
    r.filepath = os.path.join(OUT, 'id_' + path)
    bpy.ops.render.render(write_still=True)
    sh.light = 'STUDIO'; sh.color_type = 'SINGLE'; sh.single_color = (1, 1, 1)
    r.filepath = os.path.join(OUT, 'light_' + path)
    bpy.ops.render.render(write_still=True)


anims = {'Idle_Loop': 1, 'Walk_Loop': 2, 'Sword_Attack': 8} if TEST else ANIMS
for name, n in anims.items():
    a = use(name)
    f0, f1 = a.frame_range
    for d, dname in enumerate(DIRS if not TEST else ['s', 'w', 'n']):
        face(DIRS.index(dname) * 45)
        for i in range(n):
            scene.frame_set(int(round(f0 + (f1 - f0) * i / n)))
            shot('%s_%s_%d.png' % (name, dname, i))
json.dump(EYES, open(os.path.join(OUT, 'eyes.json'), 'w'))
print('DONE', cam_data.ortho_scale)
