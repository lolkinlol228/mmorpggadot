local root='art/native-production/human-headwear/'
local items={'helm','hood','dawn_crown'}
local sprite=Sprite(192,64,ColorMode.RGB)
sprite.layers[1].name='Native headwear'
for i=2,3 do sprite:newEmptyFrame() end
for i,item in ipairs(items) do
 local image=Image{fromFile=root..item..'-views.png'}
 sprite:newCel(sprite.layers[1],i,image,Point(0,0))
 sprite.frames[i].duration=1
 local tag=sprite:newTag(i,i);tag.name=item
end
sprite:saveAs(root..'headwear.aseprite')
print('OK: three independent static headwear drawings, three views each; no animation implied')
