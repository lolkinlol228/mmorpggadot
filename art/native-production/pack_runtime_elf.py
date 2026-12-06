"""Install the existing elf pose layers with material/equipment fitting; no body reshaping."""
from pathlib import Path
from PIL import Image
from functools import lru_cache
import json,shutil
R=Path(__file__).parent;OUT=R.parents[1]/'assets/custom/native_elf';OUT.mkdir(exist_ok=True)
PARTS=['off_arm','far_leg','torso','near_leg','main_arm']
@lru_cache(None)
def spec(n):return json.loads((R/n).read_text())
@lru_cache(None)
def read(n):return Image.open(R/n).convert('RGBA')
def cell(im,f,row,n=64):return im.crop((f*n,row*n,(f+1)*n,(row+1)*n))
def paste(dst,src,at=(0,0)):dst.paste(src,at,src.getchannel('A').point(lambda a:255 if a else 0))
def pad(im):
 out=Image.new('RGBA',(80,80));out.paste(im,((80-im.width)//2,(80-im.height)//2));return out
def rgb(c):return '%02x%02x%02x'%c[:3]
skin=spec('human-skin-tones.json').copy();skin['tones']['pale']={'ramp':spec('elf-heads.json')['pale_ramp']}
boots=spec('boots.json')['rarities'];skincols=set(skin['arm_skin_colors'])
bootcols={'563d2d','7b573b','a37b53','3e322c','594633','796248'}
ramps={key:spec(file)['sleeve_ramp'] for key,file in [('base','base-tunic.json'),('jerkin','gear-jerkin.json'),('robe','gear-robe.json')]}
layout={'cell':80,'frames':42,'pivot':[40,54],'race':'elf','head_origin':[0,-1],'runtime_installed':True,'skin':skin,'boots':boots,'grips':{},'attacks':{f'{action}:{row}':{'columns':list(range(first,first+6)),'frame_ms':spec(f'elf-{action}-right.json')['frame_ms'],'embedded_sweep':True} for row in range(3) for action,first in [('slash',18),('chop',24),('stab',30)]}}
views=spec('sword-views.json')['views'];phase_meta={}
for row,direction in enumerate(('down','up','right')):
 for col in range(42):
  for action,start,n in [('idle',0,2),('walk',2,8),('run',10,8),('slash',18,6),('chop',24,6),('stab',30,6),('use',36,2),('hurt',38,2),('block',40,2)]:
   if start<=col<start+n:phase_meta[(row,col)]=(action,col-start);break
for sexi,sex in enumerate(('male','female')):
 source={part:read(f'elf-master/layers/{sex}-{part}.png') for part in PARTS}
 weapons=Image.new('RGBA',(3360,240));fingers=weapons.copy()
 for armed in (False,True):
  for outfit in ('base','armor','jerkin','robe'):
   atlas=Image.new('RGBA',(3360,240));mask_atlas=atlas.copy()
   for row,direction in enumerate(('down','up','right')):
    for col in range(42):
     f=18 if armed and col<2 else col
     action,key=phase_meta[(row,f)];phase=spec(f'elf-{action}-{direction}.json').get('phases',[{}])[key] if action!='walk' else {}
     body=Image.new('RGBA',(80,80));flags=body.copy();hand=body.copy()
     for part in PARTS:
      pixels=cell(source[part],f,row)
      if armed and action=='run' and part=='main_arm':pixels=read(f'elf-run/layers/r{sexi*3+row}-f{key}-armed_main_arm.png').copy()
      for y in range(64):
       for x in range(64):
        c=pixels.getpixel((x,y));h=rgb(c)
        if not c[3]:continue
        skin_pixel=h in skincols and part in ('torso','main_arm','off_arm')
        boot_pixel=h in bootcols and part in ('near_leg','far_leg')
        material_pixel=part in ('torso','main_arm','off_arm') and h in ramps['base']
        flag=(255,0,0,255) if skin_pixel else ((0,255,0,255) if boot_pixel else ((0,0,255,255) if material_pixel else (0,0,0,0)))
        flags.putpixel((x+8,y+8),flag)
        if part=='main_arm' and skin_pixel:hand.putpixel((x+8,y+8),c)
        if outfit!='armor' and material_pixel:pixels.putpixel((x,y),tuple(bytes.fromhex(ramps[outfit][h]))+(c[3],))
      paste(body,pixels,(8,8))
      if part=='near_leg' and outfit=='robe':
       # Existing native garment hem is registered to the elf's unchanged belt/boot line.
       hem=pad(cell(read(f'human-robe/layers/{sex}-skirt.png'),f,row));paste(body,hem)
       for y in range(80):
        for x in range(80):
         if hem.getpixel((x,y))[3]:flags.putpixel((x,y),(0,0,255,255))
     if armed and outfit=='armor':
      if action=='walk':
       grip=[v+16 for v in spec('held-sword.json')['walk_grips'][direction][key]]
       blade=pad(read(f'human-walk/grips/r{sexi*3+row}-f{key}-sword.png'))
       hand=pad(read(f'human-walk/grips/r{sexi*3+row}-f{key}.png'))
      else:
       if action=='run':phase=spec(f'run-{direction}.json')['phases'][key]
       grip=[v+16 for v in phase['grip']] if 'grip' in phase else [0,0]
       if grip==[0,0]:
        points=[(x,y) for y in range(80) for x in range(80) if hand.getpixel((x,y))[3]]
        grip=[round(sum(p[i] for p in points)/len(points)) for i in (0,1)] if points else [49,40]
       view=phase.get('weapon','down_right');native=read(f'human-slash/weapons/{view}.png');blade=Image.new('RGBA',(80,80));blade.paste(native,tuple(grip[i]-views[view]['grip'][i] for i in (0,1)))
       if action=='run':hand=pad(read(f'elf-run/layers/r{sexi*3+row}-f{key}-fingers.png'))
      layout['grips'][f'{sex}:{row}:{col}']=grip
      weapons.paste(blade,(col*80,row*80));fingers.paste(hand,(col*80,row*80))
     atlas.paste(body,(col*80,row*80));mask_atlas.paste(flags,(col*80,row*80))
   name=f'{sex}-{outfit}-'+('armed' if armed else 'bare')
   atlas.save(OUT/(name+'.png'));mask_atlas.save(OUT/(name+'-mask.png'))
 weapons.save(OUT/f'{sex}-weapon.png');fingers.save(OUT/f'{sex}-fingers.png')
for tone in ('light','pale','mid'):
 for part in ('face','ears'):
  source=R/'elf-heads'/((f'face-{tone}.png') if part=='face' else f'ears/{tone}.png')
  shutil.copyfile(source,OUT/f'{part}-{tone}.png')
(OUT/'layout.json').write_text(json.dumps(layout,separators=(',',':'))+'\n')
print('OK: own elf body/leg geometry, 42 poses, native armed run arm and semantic walking grip; outfit materials, skin and boots masks; original human pack untouched')

from pack_runtime_elf_melee import build as build_melee
build_melee()

from pack_native_hammer import build as build_hammer
build_hammer(("elf",))

from pack_native_wand import build as build_wand
build_wand(("elf",))
build_wand(("elf",), "dawn_scepter")

from pack_native_staff import build as build_staff
build_staff(("elf",))
build_staff(("elf",), "soul_lantern")
