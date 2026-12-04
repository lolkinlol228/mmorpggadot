local root='art/native-production/human-boots/'
local parts={'far_leg','near_leg'}
local rarity=tonumber(app.params.rarity or '0')
assert(rarity>=0 and rarity<=5)
local clips={{'idle',0,{500,500}},{'walk',2,{100,100,100,100,100,100,100,100}},{'run',10,{60,60,60,60,60,60,60,60}},{'slash',18,{50,40,20,30,40,60}},{'chop',24,{80,70,30,50,50,60}},{'stab',30,{30,20,20,20,30,40}},{'use',36,{180,180}},{'hurt',38,{90,110}},{'block',40,{120,120}}}
for _,sex in ipairs({'male','female'}) do
 local sprite=Sprite(192,64,ColorMode.RGB)
 sprite.layers[1].name='Empty base'
 for f=2,42 do sprite:newEmptyFrame() end
 for direction=0,2 do
  for _,part in ipairs(parts) do
   local layer=sprite:newLayer();layer.name=({'down','up','right'})[direction+1]..' '..part
   local source=Image{fromFile=root..'layers/'..sex..'-'..part..'-r'..rarity..'.png'}
   for f=0,41 do
    local cell=Image(64,64,ColorMode.RGB)
    cell:drawImage(source,Point(-f*64,-direction*64))
    sprite:newCel(layer,f+1,cell,Point(direction*64,0))
   end
  end
 end
 for _,clip in ipairs(clips) do
  local tag=sprite:newTag(clip[2]+1,clip[2]+#clip[3]);tag.name=clip[1]
  for i,ms in ipairs(clip[3]) do sprite.frames[clip[2]+i].duration=ms/1000 end
 end
 sprite:saveAs(root..sex..'-r'..rarity..'.aseprite')
end
print('OK: layered 42-frame master sources, nine named clips, both sexes')

if rarity==0 then
 local sprite=Sprite(32,32,ColorMode.RGB)
 sprite.layers[1].name='Native inventory icon'
 for f=2,6 do sprite:newEmptyFrame() end
 for f=0,5 do
  local image=Image{fromFile=root..'icon-r'..f..'.png'}
  sprite:newCel(sprite.layers[1],f+1,image,Point(0,0))
  sprite.frames[f+1].duration=1
  local tag=sprite:newTag(f+1,f+1);tag.name='rarity_'..f
 end
 sprite:saveAs(root..'inventory-icons.aseprite')
end
