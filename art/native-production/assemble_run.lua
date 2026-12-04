local root='art/native-production/human-run/'
local directions={'down','up','right'}
for sex=0,1 do
 for _,armed in ipairs({false,true}) do
  local id=(sex==0 and 'male' or 'female')..(armed and '-sword' or '')
  local sprite=Sprite(192,64,ColorMode.RGB)
  local bg=sprite.layers[1];bg.name='Preview background (hidden in source)'
  local background=Image(sprite.spec);background:clear(app.pixelColor.rgba(48,71,59,255))
  for f=2,8 do sprite:newEmptyFrame() end
  local parts=armed and {'off_arm','far_leg','torso','near_leg','armed_main_arm','weapon','fingers','head'} or {'off_arm','far_leg','torso','near_leg','main_arm','head'}
  for direction=0,2 do
   for _,name in ipairs(parts) do
    local layer=sprite:newLayer();layer.name=directions[direction+1]..' '..name
    for frame=0,7 do
     local prefix=root..'layers/r'..(sex*3+direction)..'-f'..frame
     local image=Image{fromFile=prefix..'-'..name..'.png'}
     if name~='head' then
      local head=Image{fromFile=prefix..'-head.png'}
      for y=0,63 do for x=0,63 do
       if app.pixelColor.rgbaA(head:getPixel(x,y))>0 then image:drawPixel(x,y,app.pixelColor.rgba(0,0,0,0)) end
      end end
     end
     sprite:newCel(layer,frame+1,image,Point(direction*64,0))
    end
   end
  end
  for f=1,8 do sprite.frames[f].duration=0.06 end
  local tag=sprite:newTag(1,8);tag.name='run'
  bg.isVisible=false;sprite:saveAs(root..id..'.aseprite')
  for f=1,8 do sprite:newCel(bg,f,background,Point(0,0)) end
  bg.isVisible=true;sprite:saveAs(root..id..'-preview.aseprite')
 end
end
print('OK: native run timelines, free and sword-carry arms; 8 x 60ms, no pose interpolation')
