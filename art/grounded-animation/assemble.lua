local source=Image{fromFile='art/grounded-animation/native/heroes.png'}
local file=assert(io.open('art/grounded-animation/native/animation.json','rb'))
local meta=json.decode(file:read('*a'));file:close()
local sprite=Sprite(144,96,ColorMode.RGB)
local background=sprite.layers[1];background.name='Preview background (hidden for game export)'
local bg=Image(sprite.spec)
bg:clear(app.pixelColor.rgba(48,71,59,255))
sprite:newCel(background,1,bg,Point(0,0))
background.isVisible=false
for f=2,42 do sprite:newEmptyFrame() end
for sex=0,1 do
 for direction=0,2 do
  local layer=sprite:newLayer();layer.name=(sex==0 and 'Male ' or 'Female ')..meta.directions[direction+1]
  for frame=0,41 do
   local image=Image(48,48,ColorMode.RGB)
   for y=0,47 do for x=0,47 do
    image:drawPixel(x,y,source:getPixel(frame*48+x,(sex*3+direction)*48+y))
   end end
   sprite:newCel(layer,frame+1,image,Point(direction*48,sex*48))
  end
 end
end
local weapon_images={}
for _,name in ipairs({'sword','axe','dagger'}) do
 weapon_images[name]=Image{fromFile='art/grounded-animation/native/'..name..'-poses.png'}
end
for sex=0,1 do
 for direction=0,2 do
  local layer=sprite:newLayer();layer.name=(sex==0 and 'Male ' or 'Female ')..meta.directions[direction+1]..' weapon (preview)'
  for frame=0,41 do
   local weapon=(frame>=24 and frame<30) and 'axe' or ((frame>=30 and frame<36) and 'dagger' or 'sword')
   local im=Image(48,48,ColorMode.RGB);im:clear()
   for y=0,47 do for x=0,47 do
    im:drawPixel(x,y,weapon_images[weapon]:getPixel(frame*48+x,(sex*3+direction)*48+y))
   end end
   sprite:newCel(layer,frame+1,im,Point(direction*48,sex*48))
  end
 end
end
for _,clip in ipairs(meta.clips) do
 local tag=sprite:newTag(clip.from+1,clip.to+1);tag.name=clip.name
 for f=clip.from,clip.to do
  local ms=type(clip.ms)=='number' and clip.ms or clip.ms[f-clip.from+1]
  sprite.frames[f+1].duration=ms/1000
 end
end
sprite:saveAs('art/grounded-animation/native/heroes.aseprite')
background.isVisible=true
for frame=2,42 do sprite:newCel(background,frame,bg,Point(0,0)) end
sprite:saveAs('art/grounded-animation/native/preview.aseprite')
print('OK: editable 42-frame timeline, six body layers, six optional weapon layers, nine animation tags')
