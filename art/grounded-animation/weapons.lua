local f=assert(io.open('art/grounded-animation/weapons.json','rb'));local data=json.decode(f:read('*a'));f:close()
local names={'sword','axe','hammer','dagger','bow','staff','wand','abyss_blade'}
local sprite=Sprite(192,24,ColorMode.RGB)
for index,name in ipairs(names) do
 local part=data.weapons[name]
 local layer=index==1 and sprite.layers[1] or sprite:newLayer();layer.name=name
 local im=Image(24,24,ColorMode.RGB);im:clear()
 for y,row in ipairs(part.rows) do for x=1,#row do
  local key=row:sub(x,x)
  if key~='.' then
   local h=data.palette[key]
   im:drawPixel(part.origin[1]+x-1,part.origin[2]+y-1,app.pixelColor.rgba(tonumber(h:sub(1,2),16),tonumber(h:sub(3,4),16),tonumber(h:sub(5,6),16),255))
  end
 end end
 sprite:newCel(layer,1,im,Point((index-1)*24,0))
end
sprite:saveAs('art/grounded-animation/native/weapons.aseprite')
sprite:saveCopyAs('art/grounded-animation/native/weapons.png')
print('OK: eight native weapons, separate editable layers')
