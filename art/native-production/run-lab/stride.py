"""Blender 5.x -b --factory-startup -P stride.py. One Blender unit per native pixel."""
import bpy, math
from mathutils import Vector as V
from pathlib import Path

out = Path(__file__).resolve().parent
raw = out/'renders'
raw.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
s = bpy.context.scene
s.render.engine = 'BLENDER_WORKBENCH'
s.display.render_aa = 'OFF'
s.display.shading.light = 'FLAT'
s.display.shading.color_type = 'MATERIAL'
s.display.shading.show_specular_highlight = False
s.render.resolution_percentage = 100
s.render.resolution_x = s.render.resolution_y = 80
s.render.film_transparent = True
s.render.image_settings.color_mode = 'RGBA'
s.view_settings.view_transform = 'Standard'
s.frame_start, s.frame_end, s.render.fps = 1,8,24
s.render.filepath = '//renders/'
s.render.use_file_extension = True
palette = dict(
    plate='393640 575763 797985 9b9da3 c8c6bd',
    linen='1f2330 2c3642 3a4855 506478 688096',
    leg='201f25 282830 34333a 45444a 565356',
    belt='271c1c 382723 543728 704a32 946848',
    brass='553525 7b4f30 926239 c59654 f7d08b',
    skin='774337 aa6450 cd8970 e7a77f ffd1a0',
    boot='291e1d 3c2a26 563d2d 7b573b a37b53')
mats={}
for key, colors in palette.items():
    for i, color in enumerate(colors.split()):
        mat=bpy.data.materials.new(key+str(i))
        mat.diffuse_color=tuple(((int(color[j:j+2],16)/255+.055)/1.055)**2.4 for j in (0,2,4))+(1,)
        mats[key,i]=mat

# Local axes are lateral, backwards and height. Guide rings are perpendicular to each joint.
def segment(a,b,rings,material,shade=0):
    a,b=V(a),V(b)
    axis=(b-a).normalized()
    y=axis.cross(V((1,0,0))).normalized()
    x=y.cross(axis)
    n=10
    start=len(verts)
    for z,w,d in rings:
        for i in range(n):
            t=(i+.5)*math.tau/n
            verts.append(a.lerp(b,z)+x*w*math.cos(t)+y*d*math.sin(t))
    faces.append(list(range(start+n-1,start-1,-1)))
    for k in range(len(rings)-1):
        for i in range(n):
            p=start+k*n+i
            q=start+k*n+(i+1)%n
            faces.append([p,q,q+n,p+n])
    faces.append(list(range(len(verts)-n,len(verts))))
    colors.extend([(material,shade)]*(len(faces)-len(colors)))

def round_part(center,w,d,h,material,shade=0):
    a,b=V(center)-V((0,0,h)),V(center)+V((0,0,h))
    segment(a,b,[(0,w*.52,d*.52),(.25,w,d),(.65,w,d),(1,w*.45,d*.4)],material,shade)

# Heel strike, compression, push, flight, heel recovery, fold, knee drive, extension.
ankle=[(-6,2.1),(0,2),(6,3.3),(9,5.3),(8,8.3),(5,8),(.5,6),(-5,5)]
tilt=[.12,0,-.38,-.84,-1.07,-.95,-.7,-.14]
hip_z=[13,12,13,14,13,12,13,14]
# Elbow leads backwards, hands come close to midline at the front of the swing.
elbow=[(4.6,-3),(2.8,-4.2),(-.6,-5),(-3.6,-3.8),(-4,-3.1),(-2.7,-4),(.3,-5),(3.6,-4)]
forearm=[(-1.2,-4.35),(-3.6,-2.9),(-4.55,.1),(-4,2.2),(-3.5,3.2),(-4.4,1.5),(-4.4,-1),(-2.7,-3.7)]
for key,h in enumerate(hip_z):
    verts,faces,colors=[],[],[]
    sway=math.sin((key+1)*math.pi/4)*.48
    root=V((sway,0,h))
    shoulder=root+V((-sway,-2,8.8))
    segment(root,shoulder,[(-.17,4.3,2.8),(.36,4,2.8),(.8,5.4,3.5),(1.05,4,2.6)],'linen')
    segment(root,shoulder,[(.29,4.3,3.1),(.63,5.45,3.75),(.76,5.4,3.8),(1,4.6,2.65)],'plate')
    segment(root,shoulder,[(.05,4.6,3.25),(.27,4.6,3.3)],'belt')
    round_part(root+V((0,-3.53,.65)),1.18,.45,.9,'brass',1)
    round_part(shoulder+V((0,.65,.0)),3.1,2.16,1.28,'linen')
    round_part(shoulder+V((0,-.4,.7)),2.48,1.98,1.76,'skin')
    for side in (-1,1):
        k=(key+(4 if side<0 else 0))%8
        hip=root+V((side*2.28,-.68*math.cos(k*math.pi/4),0))
        y,z=ankle[k]
        foot=V((side*2.9,y,z))
        direction=(foot-hip).normalized()
        pole=V((side*.09,-1,0))
        bend=(pole-direction*pole.dot(direction)).normalized()
        knee=hip.lerp(foot,.5)+bend*math.sqrt(max(0,6.3**2-(foot-hip).length_squared/4))
        segment(knee,hip,[(-.18,1.65,1.6),(.25,2.12,2.15),(.85,2.4,2.5),(1.26,2,2)],'leg')
        segment(foot,knee,[(-.08,1.6,1.6),(.65,1.96,2.05),(1.2,1.83,1.9)],'linen',-1)
        segment(foot,knee,[(-.12,1.64,1.75),(.57,1.91,2.07),(.69,2.06,2.2)],'boot')
        segment(foot,knee,[(.48,2,2.14),(.62,2,2.17)],'belt',1)
        tip=V((side*.2,-math.cos(tilt[k]),math.sin(tilt[k])))
        down=V((0,-math.sin(tilt[k]),-math.cos(tilt[k])))
        heel=foot-tip*1.52+down*.44
        toes=foot+tip*3.62+down*.82
        segment(heel,toes,[(0,1.6,1.35),(.36,1.96,1.65),(.82,1.94,1.13),(1,1.4,.77)],'boot')
        segment(heel+down*1.16,toes+down*.8,[(0,1.6,.47),(.8,1.96,.44),(1,1.54,.4)],'belt',-2)
        top=shoulder+V((side*5.24,1.5*math.cos(k*math.pi/4),-.5))
        joint=top+V((side*1.5,*elbow[k]))
        hand=joint+V((-side*(2.45 if k in (3,4,5) else .4),*forearm[k]))
        segment(joint,top,[(-.28,1.55,1.7),(.5,2,1.8),(1.2,2,2)],'linen')
        round_part(top,2.72,2.8,2.5,'plate',1)
        segment(hand,joint,[(0,1.45,1.4),(.24,1.92,1.9),(.79,1.86,1.95),(1,1.66,1.6)],'linen')
        segment(hand,joint,[(.16,1.94,1.9),(.36,1.99,2)],'belt')
        round_part(hand,1.83,1.94,1.82,'skin')
    mesh=bpy.data.meshes.new('Runner %02d'%key)
    mesh.from_pydata(verts,[],faces)
    mesh.update()
    for m in mats.values():mesh.materials.append(m)
    sun=V((-.48,-.31,.75)).normalized()
    for f,(color,offset) in zip(mesh.polygons,colors):
        v=f.normal.dot(sun)
        tone=min(4,max(0,round(1.5+v*2.1)+offset))
        f.material_index=list(mats).index((color,tone))
    obj=bpy.data.objects.new(mesh.name,mesh)
    s.collection.objects.link(obj)
    for frame in range(1,25):
        obj.hide_render=obj.hide_viewport=((frame-1)%8!=key)
        obj.keyframe_insert('hide_render',frame=frame)
        obj.keyframe_insert('hide_viewport',frame=frame)
for name,axis in [('down',(0,-1,0)),('up',(0,1,0)),('right',(-1,0,0))]:
    cam=bpy.data.cameras.new(name)
    cam.type='ORTHO'
    cam.ortho_scale=80
    cam.clip_end=500
    camera=bpy.data.objects.new(name,cam)
    s.collection.objects.link(camera)
    aim=V((0,0,14.9))
    camera.location=aim+V(axis)*100+V((0,0,36.4))
    camera.rotation_euler=(aim-camera.location).to_track_quat('-Z','Y').to_euler()
    s.camera=camera
    for frame in range(1,9):
        s.frame_set(frame)
        s.render.filepath=str(raw/(name+str(frame)+'.png'))
        bpy.ops.render.render(write_still=True)
# Preview in Blender with the actual authored face exported by preview.gd --heads.
# Body renders remain independent, so the game can composite all appearance layers.
s.frame_end=24
for row,name in enumerate(['down','up','right']):
    camera=bpy.data.objects[name]
    s.timeline_markers.new(name,frame=1+row*8).camera=camera
    image=bpy.data.images.load(str(out/('head%d.png'%row)))
    values=list(image.pixels)
    vertices,quads,shades=[],[],[]
    for y in range(64):
        for x in range(64):
            i=4*(y*64+x)
            if values[i+3]<.5:continue
            v=len(vertices)
            vertices.extend([(x-32+u,y-32+w,0) for u,w in [(0,0),(1,0),(1,1),(0,1)]])
            quads.append((v,v+1,v+2,v+3))
            shades.append(tuple(values[i:i+3]))
    bpy.data.images.remove(image)
    face=bpy.data.meshes.new('Facial pixels '+name)
    face.from_pydata(vertices,[],quads)
    face.update()
    inks=list(dict.fromkeys(shades))
    for n,c in enumerate(inks):
        mat=bpy.data.materials.new('Face '+name+str(n))
        mat.diffuse_color=tuple(v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4 for v in c)+(1,)
        face.materials.append(mat)
    for f,tone in zip(face.polygons,shades):f.material_index=inks.index(tone)
    ob=bpy.data.objects.new(face.name,face)
    s.collection.objects.link(ob)
    ob.parent=camera
    for f in range(24):
        ob.hide_viewport=ob.hide_render=(f//8!=row)
        ob.location=(2 if row==2 else 0,-[1,0,0][row]-[0,1,0,-1][f%4],-82)
        for prop in ('hide_viewport','hide_render','location'):ob.keyframe_insert(prop,frame=f+1)
s.frame_set(1)
s.camera=bpy.data.objects['down']
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        view=area.spaces.active
        view.region_3d.view_perspective='CAMERA'
        view.shading.light='FLAT'
        view.shading.color_type='MATERIAL'
        view.overlay.show_overlays=False
s.render.filepath='//renders/'
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(out/'stride.blend'),compress=True)
