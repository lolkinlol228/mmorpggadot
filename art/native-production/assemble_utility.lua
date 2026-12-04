local action=app.params.action or 'idle'
assert(action=='idle' or action=='use')

local root='art/native-production/human-'..action..'/'
local names={'off_arm','far_leg','torso','near_leg','main_arm','head'}
local directions={'down','up','right'}
local times=action=='idle' and {500,500} or {180,180}
for sex=0,1 do
 local sprite=Sprite(192,64,ColorMode.RGB)
 local bg=sprite.layers[1];bg.name='Preview background (hidden in source)'
 local image=Image(sprite.spec);image:clear(app.pixelColor.rgba(48,71,59,255))
 for f=2,2 do sprite:newEmptyFrame() end
 for direction=0,2 do
  for _,name in ipairs(names) do
   local layer=sprite:newLayer();layer.name=directions[direction+1]..' '..name
   for frame=0,1 do
    local cel=Image{fromFile=root..'layers/r'..(sex*3+direction)..'-f'..frame..'-'..name..'.png'}
    if name~='head' then
     local head=Image{fromFile=root..'layers/r'..(sex*3+direction)..'-f'..frame..'-head.png'}
     for y=0,63 do for x=0,63 do
      if app.pixelColor.rgbaA(head:getPixel(x,y))>0 then cel:drawPixel(x,y,app.pixelColor.rgba(0,0,0,0)) end
     end end
    end
    sprite:newCel(layer,frame+1,cel,Point(direction*64,0))
   end
  end
 end
 for f=1,2 do sprite.frames[f].duration=times[f]/1000 end
 local tag=sprite:newTag(1,2);tag.name=action
 local id=sex==0 and 'male' or 'female'
 bg.isVisible=false;sprite:saveAs(root..id..'.aseprite')
 -- The seventh preview frame is explicitly a pause, not an extra authored attack pose.
 sprite:newFrame(2);sprite.frames[3].duration=0.5
 for f=1,3 do sprite:newCel(bg,f,image,Point(0,0)) end
 bg.isVisible=true;sprite:saveAs(root..id..'-preview.aseprite')
end
print('OK: two native '..action..' keys; separate 500ms preview pause')
