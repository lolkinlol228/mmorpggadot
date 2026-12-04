local root='art/walk-keyframes/native/'
local sprite=Sprite(48,48,ColorMode.RGB)
local background=sprite.layers[1];background.name='Preview ground (hidden for export)'
local bg=Image(sprite.spec);bg:clear(app.pixelColor.rgba(48,71,59,255))
for f=2,8 do sprite:newEmptyFrame() end
local names={'far_arm','far_leg','torso','near_leg','near_arm','head'}
for _,name in ipairs(names) do
 local layer=sprite:newLayer();layer.name=name
 for frame=0,7 do
  local image=Image{fromFile=root..'layers/'..string.format('%02d',frame)..'-'..name..'.png'}
  sprite:newCel(layer,frame+1,image,Point(0,0))
 end
end
for f=1,8 do sprite.frames[f].duration=0.1 end
local tag=sprite:newTag(1,8);tag.name='walk_right'
background.isVisible=false
sprite:saveAs(root..'walk.aseprite')
for f=1,8 do sprite:newCel(background,f,bg,Point(0,0)) end
background.isVisible=true
sprite:saveAs(root..'preview.aseprite')
print('OK: eight authored drawings, six editable layers, no cutout transforms')
