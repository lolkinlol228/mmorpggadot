"""Package existing native poses and material masks for the runtime human baker."""
from pathlib import Path
from PIL import Image
import json,shutil
from functools import lru_cache
R=Path(__file__).parent; OUT=R.parents[1]/'assets/custom/native_human'
OUT.mkdir(parents=True,exist_ok=True)
def read(p):return Image.open(R/p).convert('RGBA')
def cell(im,col,row,n=64):return im.crop((col*n,row*n,(col+1)*n,(row+1)*n))
def pad(im):
 out=Image.new('RGBA',(80,80));out.paste(im,((80-im.width)//2,(80-im.height)//2));return out
def paste(dst,src,at=(0,0)):
 # Literal pixels preserve 253-alpha heads/source clusters.
 dst.paste(src,at,src.getchannel('A').point(lambda x:255 if x else 0))
@lru_cache(None)
def spec(n):return json.loads((R/n).read_text())
rear=spec('rear-slash-study/poses.json');skin=spec('human-skin-tones.json');boots=spec('boots.json')
layout=spec('human-motion/animation.json');layout['runtime_installed']=True
layout['grips']={};layout['skin']=skin;layout['boots']=boots['rarities']
views=spec('sword-views.json');skincols=set(skin['arm_skin_colors'])|{'b98b6d'}
bootcols=set(['563d2d','7b573b','a37b53','3e322c','594633','796248'])
parts=['off_arm','far_leg','torso','near_leg','main_arm']
def rgb(c):return '%02x%02x%02x'%c[:3]
def material(col,gear):return spec({'base':'base-tunic.json','jerkin':'gear-jerkin.json','robe':'gear-robe.json'}[gear])['sleeve_ramp'].get(col,col) if gear!='armor' else col
for sexi,sex in enumerate(('male','female')):
 master={p:read(f'human-master/layers/{sex}-{p}.png') for p in parts}
 weapons=Image.new('RGBA',(48*80,240)); fingers=weapons.copy();trail=weapons.copy()
 for armed in (False,True):
  for gear in ('base','armor','jerkin','robe'):
   if gear=='armor':layers=master
   else:
    folder='human-materials' if gear=='base' else 'human-'+gear
    layers={p:read(f'{folder}/layers/{sex}-base-{p}.png') for p in parts}
   skirt=read(f'human-robe/layers/{sex}-skirt.png') if gear=='robe' else None
   atlas=Image.new('RGBA',(48*80,240));masks=atlas.copy()
   for row in range(3):
    for col in range(48):
     f=col; rear_key=None
     if row==1 and (18<=col<=23 or col>=42):rear_key=col-18 if col<24 else col-36
     if armed and col in (0,1):
      if row==1:rear_key=0
      else:f=18
     body=Image.new('RGBA',(80,80)); mask=body.copy(); handmask=body.copy()
     if rear_key is not None:
      # The new whole-pose grids are retained; only garment material changes.
      original=read(f'rear-slash-study/layers/{sex}-f{rear_key}-body.png')
      body=original.copy()
      for y in range(80):
       for x in range(80):
        c=body.getpixel((x,y));h=rgb(c)
        if not c[3]:continue
        if h in skincols:flag=(255,0,0,255)
        elif h in bootcols and y>=45:flag=(0,255,0,255)
        elif h in rear['palette'].values() and h in spec('base-tunic.json')['sleeve_ramp']:flag=(0,0,255,255)
        else:flag=(0,0,0,0)
        mask.putpixel((x,y),flag)
        if flag[0]:handmask.putpixel((x,y),c)
        mapped=material(h,gear)
        if mapped!=h:body.putpixel((x,y),tuple(bytes.fromhex(mapped))+(c[3],))
      if skirt:
       # Registered native rear hem; it does not replace or move the support legs.
       hem=pad(cell(skirt,18 if rear_key<3 or rear_key>8 else 20,1));paste(body,hem)
       for y in range(80):
        for x in range(80):
         if hem.getpixel((x,y))[3]:mask.putpixel((x,y),(0,0,255,255))
      grip=[v+8 for v in rear['frames'][rear_key]['grip']]
     else:
      arm=None
      if armed and 10<=f<18:
       arm=read(f'human-run/layers/r{sexi*3+row}-f{f-10}-armed_main_arm.png')
       for y in range(64):
        for x in range(64):
         c=arm.getpixel((x,y));h=rgb(c);mapped=material(h,gear)
         if mapped!=h:arm.putpixel((x,y),tuple(bytes.fromhex(mapped))+(c[3],))
      for part in parts:
       p=arm if part=='main_arm' and arm else cell(layers[part],f,row)
       paste(body,p,(8,8))
       for y in range(64):
        for x in range(64):
         c=p.getpixel((x,y));h=rgb(c)
         if not c[3]:continue
         flag=(255,0,0,255) if h in skincols else ((0,255,0,255) if part in ('near_leg','far_leg') and h in bootcols else ((0,0,255,255) if part in ('off_arm','main_arm','torso') and h not in ['29272a','25272b','292d30'] and y<32 else (0,0,0,0)))
         mask.putpixel((x+8,y+8),flag)
         if part=='main_arm' and flag[0]:handmask.putpixel((x+8,y+8),c)
       if part=='near_leg' and skirt:
        hem=pad(cell(skirt,f,row));paste(body,hem)
        for y in range(80):
         for x in range(80):
          if hem.getpixel((x,y))[3]:mask.putpixel((x,y),(0,0,255,255))
      points=[(x,y) for y in range(80) for x in range(80) if handmask.getpixel((x,y))[3]]
      grip=[round(sum(p[i] for p in points)/len(points)) for i in (0,1)] if points else [49,40]
      # Use authored grips when available, rather than estimating moving hands.
      action,start,count=next(((a,s,n) for a,s,n in [('run',10,8),('slash',18,6),('chop',24,6),('stab',30,6),('block',40,2)] if s<=f<s+n),('',0,0))
      if action:
       phase=spec(f'{action}-{["down","up","right"][row]}.json')['phases'][f-start]
       grip=[v+16 for v in phase['grip']]
     if armed and gear=='armor':
      if 2<=f<10:
       grip=[v+16 for v in spec('held-sword.json')['walk_grips'][['down','up','right'][row]][f-2]]
       handmask=pad(read(f'human-walk/grips/r{sexi*3+row}-f{f-2}.png'))
      layout['grips'][f'{sex}:{row}:{col}']=grip
      if rear_key is not None:
       w=read(f'rear-slash-study/layers/{sex}-f{rear_key}-weapon.png')
       tr=read(f'rear-slash-study/layers/{sex}-f{rear_key}-trail.png')
      elif 2<=f<10:
       w=pad(read(f'human-walk/grips/r{sexi*3+row}-f{f-2}-sword.png'))
       tr=Image.new('RGBA',(80,80))
      elif action in ['run','slash','block']:
       w=pad(read(f'human-{action}/layers/r{sexi*3+row}-f{f-start}-weapon.png'))
       tr=Image.new('RGBA',(80,80))
      else:
       native=read('human-slash/weapons/down_right.png');v=views['views']['down_right'];w=Image.new('RGBA',(80,80))
       w.paste(native,(grip[0]-v['grip'][0],grip[1]-v['grip'][1]));tr=Image.new('RGBA',(80,80))
      weapons.paste(w,(col*80,row*80));fingers.paste(handmask,(col*80,row*80));trail.paste(tr,(col*80,row*80))
     atlas.paste(body,(col*80,row*80));masks.paste(mask,(col*80,row*80))
   key=f'{sex}-{gear}-'+('armed' if armed else 'bare')
   atlas.save(OUT/(key+'.png'));masks.save(OUT/(key+'-mask.png'))
 for name,im in [('weapon',weapons),('fingers',fingers),('trail',trail)]:im.save(OUT/f'{sex}-{name}.png')
# Native static appearance layers are deliberately shared/linked, not scaled.
for folder,pattern,dest in [('human-skins','face-*.png','face'),('human-face-options/eyes','*.png','eyes'),('human-face-options/marks','*.png','marks'),('human-hairstyles/front','*.png','hair'),('human-hairstyles/back','*.png','back'),('human-beards/layers','*.png','beard')]:
 for path in (R/folder).glob(pattern):
  target=OUT/dest;target.mkdir(exist_ok=True);shutil.copyfile(path,target/path.name)
for sex in ('male','female'):
 for gear in ('helm','hood','dawn_crown'):
  # Use the item-only views, never the composed inspection costume sheet.
  shutil.copyfile(R/f'human-headwear/{gear}-views.png',OUT/f'{sex}-{gear}.png')
(OUT/'layout.json').write_text(json.dumps(layout,separators=(',',':'))+'\n')
print('OK: native human layered runtime pack, 4 outfits, bare/armed poses, skin/boot/material masks and appearance source layers')

# Other completed native melee views share this pack, never the rejected artwork.
from pack_runtime_melee import build as build_melee
build_melee()

from pack_native_hammer import build as build_hammer
build_hammer(("human",))

from pack_native_wand import build as build_wand
build_wand(("human",))
build_wand(("human",), "dawn_scepter")

from pack_native_staff import build as build_staff
build_staff(("human",))
build_staff(("human",), "soul_lantern")
