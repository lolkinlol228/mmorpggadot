local root='art/native-production/native-hammer/'
local sprite=Sprite(256,32,ColorMode.RGB)
sprite.layers[1].name='Empty base'
for i,name in ipairs({'up','down','right','left','up_right','up_left','down_right','down_left'}) do
 local layer=sprite:newLayer();layer.name=name
 local source=Image{fromFile=root..name..'.png'}
 sprite:newCel(layer,1,source,Point((i-1)*32,0))
end
sprite:saveAs(root..'hammer-views.aseprite')
sprite:saveCopyAs(root..'roundtrip.png')
print('OK: eight editable native hammer view layers')
