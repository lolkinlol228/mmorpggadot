local root='art/native-production/human-head-layers/'
local sprite=Sprite(192,128,ColorMode.RGB)
sprite.layers[1].name='Empty base'
local hair=Image{fromFile=root..'hair.png'}
local eyes=Image{fromFile=root..'eyes.png'}
for _,part in ipairs({'scalp','face','eyes','hair'}) do
 local layer=sprite:newLayer();layer.name=part
 local image=Image{fromFile=root..part..'.png'}
 if part=='face' then
  for y=0,127 do for x=0,191 do
   if app.pixelColor.rgbaA(hair:getPixel(x,y))>0 or app.pixelColor.rgbaA(eyes:getPixel(x,y))>0 then image:drawPixel(x,y,app.pixelColor.rgba(0,0,0,0)) end
  end end
 end
 sprite:newCel(layer,1,image,Point(0,0))
 if part=='scalp' then layer.isVisible=false;layer.name='Native scalp under hair (hidden)' end
end
sprite:saveAs(root..'accepted-head-layers.aseprite')
print('OK: accepted face, eyes and hair separated; hidden native scalp retained as editable source')
