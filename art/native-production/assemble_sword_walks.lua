local root='art/native-production/human-walk/'
local directions={'down','up','right'}
for sex=0,1 do
 local id=sex==0 and 'male' or 'female'
 local sprite=app.open(root..id..'.aseprite')
 for direction=0,2 do
  for _,part in ipairs({'sword','fingers'}) do
   local layer=sprite:newLayer();layer.name=directions[direction+1]..' '..part
   for frame=0,7 do
    local suffix=part=='sword' and '-sword' or ''
    local image=Image{fromFile=root..'grips/r'..(sex*3+direction)..'-f'..frame..suffix..'.png'}
    sprite:newCel(layer,frame+1,image,Point(direction*48,0))
   end
  end
 end
 sprite:saveAs(root..id..'-sword.aseprite')
 local bg=sprite.layers[1]
 local image=Image(sprite.spec);image:clear(app.pixelColor.rgba(48,71,59,255))
 for frame=1,8 do sprite:newCel(bg,frame,image,Point(0,0)) end
 bg.isVisible=true;sprite:saveAs(root..id..'-sword-preview.aseprite')
end
print('OK: held swords and finger occlusion layers saved in both editable timelines')
