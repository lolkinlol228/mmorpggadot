local root='art/native-production/elf-run/'
local bare_parts={'off_arm','far_leg','torso','near_leg','main_arm','head'}
for mode=0,1 do
for sex=0,1 do
 local parts=mode==1 and {'off_arm','far_leg','torso','near_leg','armed_main_arm','weapon','fingers','head'} or bare_parts
 local sprite=Sprite(192,64,ColorMode.RGB)
 local bg=sprite.layers[1];bg.name='Preview background (hidden in source)'
 for f=2,8 do sprite:newEmptyFrame() end
 for direction=0,2 do
  for _,part in ipairs(parts) do
   local layer=sprite:newLayer();layer.name=({'down','up','right'})[direction+1]..' '..part
   for f=0,7 do
    local prefix=root..'layers/r'..(sex*3+direction)..'-f'..f..'-'
    local image=Image{fromFile=prefix..part..'.png'}
    if part~='head' then
     local head=Image{fromFile=prefix..'head.png'}
     for y=0,63 do for x=0,63 do
      if app.pixelColor.rgbaA(head:getPixel(x,y))>0 then image:drawPixel(x,y,app.pixelColor.rgba(0,0,0,0)) end
     end end
    end
    sprite:newCel(layer,f+1,image,Point(direction*64,0))
   end
  end
 end
 for f=1,8 do sprite.frames[f].duration=0.06 end
 local tag=sprite:newTag(1,8);tag.name='run'
 local id=(sex==0 and 'male' or 'female')..(mode==1 and '-sword' or '')
 bg.isVisible=false;sprite:saveAs(root..id..'.aseprite')
 local image=Image(sprite.spec);image:clear(app.pixelColor.rgba(48,71,59,255))
 for f=1,8 do sprite:newCel(bg,f,image,Point(0,0)) end
 bg.isVisible=true;sprite:saveAs(root..id..'-preview.aseprite')
end
end
print('OK: layered elf run, free/sword, three native views, two appearances, eight keys/480ms')
