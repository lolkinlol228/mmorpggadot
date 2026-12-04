local root='art/native-production/'
local config={axe='human-chop',dagger='human-stab'}
local asset=assert(app.params.asset,'asset parameter required')
local target=assert(config[asset],'unsupported melee asset')
local file=assert(io.open(root..asset..'-views.json','rb'));local data=json.decode(file:read('*a'));file:close()
local names={'up_left','up','up_right','right','down_right','down','down_left','left'}
local sprite=Sprite(256,40,ColorMode.RGB)
for index,name in ipairs(names) do
 local part=data.views[name]
 local image=Image(part.canvas[1],part.canvas[2],ColorMode.RGB);image:clear()
 for y,row in ipairs(part.rows) do for x=1,#row do
  local key=row:sub(x,x)
  if key~='.' then
   local h=assert(data.palette[key]);image:drawPixel(x-1,y-1,app.pixelColor.rgba(tonumber(h:sub(1,2),16),tonumber(h:sub(3,4),16),tonumber(h:sub(5,6),16),255))
  end
 end end
 image:saveAs(root..target..'/weapons/'..name..'.png')
 local layer=index==1 and sprite.layers[1] or sprite:newLayer();layer.name=name
 sprite:newCel(layer,1,image,Point((index-1)*32+(32-part.canvas[1])//2,(40-part.canvas[2])//2))
end
sprite:saveAs(root..target..'/'..asset..'-views.aseprite')
sprite:saveCopyAs(root..target..'/'..asset..'-views.png')
print('OK: eight native '..asset..' views, editable planes and grip data')
