local f=assert(io.open('art/native-production/held-sword.json','rb'));local data=json.decode(f:read('*a'));f:close()
local sprite=Sprite(48,20,ColorMode.RGB)
for index,name in ipairs({'right','left'}) do
 local layer=index==1 and sprite.layers[1] or sprite:newLayer();layer.name='Native '..name..' held view'
 local image=Image(24,20,ColorMode.RGB);image:clear()
 for y,row in ipairs(data[name].rows) do for x=1,#row do
  local key=row:sub(x,x)
  if key~='.' then
   local h=data.palette[key]
   image:drawPixel(x-1,y-1,app.pixelColor.rgba(tonumber(h:sub(1,2),16),tonumber(h:sub(3,4),16),tonumber(h:sub(5,6),16),255))
  end
 end end
 sprite:newCel(layer,1,image,Point((index-1)*24,0))
end
sprite:saveAs('art/native-production/human-walk/held-sword.aseprite')
sprite:saveCopyAs('art/native-production/human-walk/held-sword.png')
print('OK: two native held sword views, independently drawn facet lighting')
