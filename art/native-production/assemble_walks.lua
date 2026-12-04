local root='art/native-production/human-walk/'
local names={'far_arm','far_leg','torso','near_leg','near_arm','head'}
local directions={'down','up','right'}
for sex=0,1 do
 local sprite=Sprite(144,48,ColorMode.RGB)
 local bg=sprite.layers[1];bg.name='Preview background (hidden in source)'
 local background=Image(sprite.spec);background:clear(app.pixelColor.rgba(48,71,59,255))
 for f=2,8 do sprite:newEmptyFrame() end
 for direction=0,2 do
  for _,name in ipairs(names) do
   local layer=sprite:newLayer();layer.name=directions[direction+1]..' '..name
   for frame=0,7 do
    local image=Image{fromFile=root..'layers/r'..(sex*3+direction)..'-f'..frame..'-'..name..'.png'}
    sprite:newCel(layer,frame+1,image,Point(direction*48,0))
   end
  end
 end
 for f=1,8 do sprite.frames[f].duration=0.1 end
 local tag=sprite:newTag(1,8);tag.name='walk'
 local id=sex==0 and 'male' or 'female'
 bg.isVisible=false;sprite:saveAs(root..id..'.aseprite')
 for f=1,8 do sprite:newCel(bg,f,background,Point(0,0)) end
 bg.isVisible=true;sprite:saveAs(root..id..'-preview.aseprite')
end
print('OK: two editable walk timelines, three directions, native cels, 100ms frames')
