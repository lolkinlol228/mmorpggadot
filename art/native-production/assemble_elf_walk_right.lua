local root='art/native-production/elf-walk-right/'
local parts={'off_arm','far_leg','torso','near_leg','main_arm','head'}
for _,sex in ipairs({'male','female'}) do
 local sprite=Sprite(64,64,ColorMode.RGB)
 local bg=sprite.layers[1];bg.name='Preview background (hidden in source)'
 for f=2,8 do sprite:newEmptyFrame() end
 for _,part in ipairs(parts) do
  local layer=sprite:newLayer();layer.name=part
  for f=0,7 do
   local image=Image{fromFile=root..'layers/'..sex..'-f'..f..'-'..part..'.png'}
   if part~='head' then
    local head=Image{fromFile=root..'layers/'..sex..'-f'..f..'-head.png'}
    for y=0,63 do for x=0,63 do
     if app.pixelColor.rgbaA(head:getPixel(x,y))>0 then image:drawPixel(x,y,app.pixelColor.rgba(0,0,0,0)) end
    end end
   end
   sprite:newCel(layer,f+1,image,Point(0,0))
  end
 end
 for f=1,8 do sprite.frames[f].duration=0.1 end
 local tag=sprite:newTag(1,8);tag.name='walk'
 bg.isVisible=false;sprite:saveAs(root..sex..'.aseprite')
 local image=Image(sprite.spec);image:clear(app.pixelColor.rgba(48,71,59,255))
 for f=1,8 do sprite:newCel(bg,f,image,Point(0,0)) end
 bg.isVisible=true;sprite:saveAs(root..sex..'-preview.aseprite')
end
print('OK: eight native side-walk keys, both elf source appearances, 800ms loop')
