local root='art/native-production/native-wand/'
local sprite=Sprite(256,32,ColorMode.RGB);sprite.layers[1].name='Empty base'
for i,name in ipairs({'up','down','right','left','up_right','up_left','down_right','down_left'}) do
 local layer=sprite:newLayer();layer.name=name
 local image=Image{fromFile=root..name..'.png'}
 sprite:newCel(layer,1,image,Point((i-1)*32+math.floor((32-image.width)/2),math.floor((32-image.height)/2)))
end
sprite:saveAs(root..'wand-views.aseprite');sprite:saveCopyAs(root..'roundtrip.png')
print('OK: eight editable native wand view layers')
