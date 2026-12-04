local gear=app.params.gear or 'jerkin'
assert(gear=='jerkin' or gear=='robe')
local root='art/native-production/human-'..gear..'/'
local parts=gear=='robe' and {'off_arm','far_leg','torso','near_leg','skirt','main_arm','head'} or {'off_arm','far_leg','torso','near_leg','main_arm','head'}
local clips={{'idle',0,{500,500}},{'walk',2,{100,100,100,100,100,100,100,100}},{'run',10,{60,60,60,60,60,60,60,60}},{'slash',18,{50,40,20,30,40,60}},{'chop',24,{80,70,30,50,50,60}},{'stab',30,{30,20,20,20,30,40}},{'use',36,{180,180}},{'hurt',38,{90,110}},{'block',40,{120,120}}}
for _,sex in ipairs({'male','female'}) do
 local sprite=Sprite(192,64,ColorMode.RGB)
 sprite.layers[1].name='Empty base'
 for f=2,42 do sprite:newEmptyFrame() end
 local head=Image{fromFile=root..'layers/'..sex..'-base-head.png'}
 for direction=0,2 do
  for _,part in ipairs(parts) do
   local layer=sprite:newLayer();layer.name=({'down','up','right'})[direction+1]..' '..part
   local source=Image{fromFile=root..'layers/'..sex..(part=='skirt' and '-skirt.png' or '-base-'..part..'.png')}
   for f=0,41 do
    local cell=Image(64,64,ColorMode.RGB)
    cell:drawImage(source,Point(-f*64,-direction*64))
    if part~='head' then
     for y=0,63 do for x=0,63 do
      if app.pixelColor.rgbaA(head:getPixel(f*64+x,direction*64+y))>0 then cell:drawPixel(x,y,app.pixelColor.rgba(0,0,0,0)) end
     end end
    end
    sprite:newCel(layer,f+1,cell,Point(direction*64,0))
   end
  end
 end
 for _,clip in ipairs(clips) do
  local tag=sprite:newTag(clip[2]+1,clip[2]+#clip[3]);tag.name=clip[1]
  for i,ms in ipairs(clip[3]) do sprite.frames[clip[2]+i].duration=ms/1000 end
 end
 sprite:saveAs(root..sex..'.aseprite')
end
print('OK: layered 42-frame master sources, nine named clips, both sexes')
