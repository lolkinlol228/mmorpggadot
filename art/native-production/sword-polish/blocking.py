"""Blender study only. Art stays on the game's native grid."""
from pathlib import Path
import bpy
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.frame_start=1
scene.frame_end=10
scene.render.fps=42
folder=Path(__file__).parent / "support-frames"
folder.mkdir(exist_ok=True)
# Local coordinates (lateral, forward, height above pivot)
# pelvis, collar, shoulder, elbow, hand, blade direction, opposite hand
poses=[
 ((0,0,14),(0,0,23),(5,0,21),(7,0,16),(8,3,13),(16,13,-9),(-7,2,15)),
 ((0,-1,14),(1,-1,23),(6,-2,21),(9,-1,17),(11,3,19),(19,10,3),(-6,4,16)),
 ((1,-2,13),(2,-3,22),(6,-5,21),(11,-4,20),(12,0,23),(11,-3,19),(-4,5,18)),
 ((1,-1,14),(2,-2,23),(6,-4,23),(11,-3,22),(13,1,25),(9,-6,19),(-4,4,18)),
 ((0,1,14),(0,2,23),(5,3,22),(10,5,22),(12,10,22),(16,14,8),(-7,0,16)),
 ((-1,2,13),(-1,4,22),(3,7,21),(5,12,19),(5,17,17),(1,20,-10),(-8,-3,16)),
 ((-1,2,13),(-2,4,22),(1,8,20),(-2,12,17),(-6,14,15),(-17,11,-9),(-9,-4,17)),
 ((-1,2,13),(-2,3,22),(2,6,20),(0,10,16),(-4,12,14),(-13,14,-11),(-9,-3,16)),
 ((0,1,14),(-1,1,23),(4,3,21),(5,6,16),(3,9,14),(4,18,-12),(-8,0,15)),
 ((0,0,14),(0,0,23),(5,0,21),(7,0,16),(8,3,13),(16,13,-9),(-7,2,15))]
links=[(0,1),(1,2),(2,3),(3,4),(4,5),(1,6),(0,7),(0,8)]
bones=[]
for j,link in enumerate(links):
 bpy.ops.mesh.primitive_cylinder_add(vertices=8,radius=[3,2,1.8,1.5,.55,1.4,2,2][j], depth=1)
 ob=bpy.context.object
 ob.rotation_mode='QUATERNION'
 bones.append(ob)
for frame,values in enumerate(poses,1):
 v=list(map(Vector,values))
 v[5]=v[4]+v[5].normalized()*22
 v.extend([Vector((-4,3,0)),Vector((4,-3,0))])
 for ob,(a,b) in zip(bones,links):
  ob.location=(v[a]+v[b])/2
  ob.scale.z=(v[b]-v[a]).length
  ob.rotation_quaternion=(v[b]-v[a]).to_track_quat('Z','Y')
  for prop in ('location','scale','rotation_quaternion'):
   ob.keyframe_insert(data_path=prop,frame=frame)
 print('ARC',frame,*[[ (round(40+(p.y if cam==2 else p.x)),round(54-p.z+[.36,-.36,0][cam]*p.y)) for p in v[2:6] ] for cam in range(3)])
for name,loc in [('front',(0,90,32)),('profile',(90,0,32)),('back',(0,-90,32))]:
 bpy.ops.object.camera_add(location=Vector(loc)+Vector((0,0,18)))
 cam=bpy.context.object
 cam.name=name
 cam.data.type='ORTHO'
 cam.data.ortho_scale=80
 cam.rotation_euler=(-Vector(loc)).to_track_quat('-Z','Y').to_euler()
scene.frame_set(4)
bpy.ops.wm.save_as_mainfile(filepath=str(folder/'poses.blend'))
