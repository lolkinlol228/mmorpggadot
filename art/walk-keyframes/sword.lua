local file=assert(io.open('art/walk-keyframes/sword.json','rb'));local data=json.decode(file:read('*a'));file:close()
local sprite=Sprite(24,32,ColorMode.RGB);sprite.layers[1].name='Hand-drawn steel, guard and leather wrap'
local im=Image(sprite.spec);im:clear()
for y,row in ipairs(data.rows) do for x=1,#row do
 local key=row:sub(x,x)
 if key~='.' then
  local h=data.palette[key]
  im:drawPixel(x-1,y-1,app.pixelColor.rgba(tonumber(h:sub(1,2),16),tonumber(h:sub(3,4),16),tonumber(h:sub(5,6),16),255))
 end
end end
sprite:newCel(sprite.layers[1],1,im,Point(0,0))
sprite:saveAs('art/walk-keyframes/native/sword.aseprite')
sprite:saveCopyAs('art/walk-keyframes/native/sword.png')
print('OK: native 24x32 sword; bevel, ridge, shadow plane, curved guard and wrapped grip')
