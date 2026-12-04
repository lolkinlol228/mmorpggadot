local root='art/native-production/human-beards/'
local styles={'full','moustache','stubble','goatee','braided'}
for _,color in ipairs({'brown','black','blond','red','white'}) do
 local sprite=Sprite(192,64,ColorMode.RGB)
 sprite.layers[1].name='Native beard overlay'
 for f=2,5 do sprite:newEmptyFrame() end
 for f,style in ipairs(styles) do
  local image=Image{fromFile=root..'layers/'..style..'-'..color..'.png'}
  sprite:newCel(sprite.layers[1],f,image,Point(0,0))
  sprite.frames[f].duration=1
  local tag=sprite:newTag(f,f);tag.name=style
 end
 sprite:saveAs(root..color..'.aseprite')
end
print('OK: five beard styles/five hair colors, independent static source tags')
