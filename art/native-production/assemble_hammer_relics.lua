local root='art/native-production/native-hammer/'
for _,key in ipairs({'bell_hammer','mountain_hammer'}) do
 local sprite=Sprite(256,32,ColorMode.RGB);sprite.layers[1].name='Empty base'
 for i,name in ipairs({'up','down','right','left','up_right','up_left','down_right','down_left'}) do
  local layer=sprite:newLayer();layer.name=name
  sprite:newCel(layer,1,Image{fromFile=root..key..'/'..name..'.png'},Point((i-1)*32,0))
 end
 sprite:saveAs(root..key..'/hammer-views.aseprite');sprite:saveCopyAs(root..key..'/roundtrip.png')
end
print('OK: two existing relics, sixteen editable native view layers')
