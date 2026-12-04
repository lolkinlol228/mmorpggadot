local root='art/native-production/human-face-options/'
local sets={eyes={'brown','blue','green','grey','amber','violet','red','yellow','cyan'},marks={'scar','freckles','warpaint','leafmark','soot','runes','tribal','stitches','bones','whiskers','stripes','earrings'}}
for part,ids in pairs(sets) do
 local sprite=Sprite(192,128,ColorMode.RGB)
 sprite.layers[1].name='Native '..part
 for f=2,#ids do sprite:newEmptyFrame() end
 for f,id in ipairs(ids) do
  local image=Image{fromFile=root..part..'/'..id..'.png'}
  sprite:newCel(sprite.layers[1],f,image,Point(0,0))
  sprite.frames[f].duration=1
  local tag=sprite:newTag(f,f);tag.name=id
 end
 sprite:saveAs(root..part..'.aseprite')
end
print('OK: nine static eye tags and twelve static mark tags; native editable layers')
