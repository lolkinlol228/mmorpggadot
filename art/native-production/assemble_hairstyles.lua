local root='art/native-production/human-hairstyles/'
local styles={'short','long','tail','spiky','braid','bob','bun','bald','mohawk','tufts','topknot','wisps','crop','slick','straight'}
local colors={'brown','black','blond','red','white'}
for _,color in ipairs(colors) do
 local sprite=Sprite(192,128,ColorMode.RGB)
 sprite.layers[1].name='Empty base'
 for f=2,15 do sprite:newEmptyFrame() end
 local layers={}
 for _,part in ipairs({'back','face','eyes','front'}) do layers[part]=sprite:newLayer();layers[part].name=part end
 for f,style in ipairs(styles) do
  local images={}
  for _,part in ipairs({'back','front'}) do
   local view=Image{fromFile=root..part..'/'..style..'-'..color..'.png'}
   images[part]=Image(192,128,ColorMode.RGB)
   images[part]:drawImage(view,Point(0,0));images[part]:drawImage(view,Point(0,64))
  end
  images.face=Image{fromFile=root..'face.png'}
  images.eyes=Image{fromFile=root..'eyes.png'}
  local parts={'back','face','eyes','front'}
  for i,part in ipairs(parts) do
   local image=images[part]
   -- Preserve literal priority compositing despite the accepted face's 253-alpha pixels.
   for y=0,127 do for x=0,191 do
    for j=i+1,#parts do
     if app.pixelColor.rgbaA(images[parts[j]]:getPixel(x,y))>0 then image:drawPixel(x,y,app.pixelColor.rgba(0,0,0,0));break end
    end
   end end
   sprite:newCel(layers[part],f,image,Point(0,0))
  end
  sprite.frames[f].duration=1
  local tag=sprite:newTag(f,f);tag.name=style
 end
 sprite:saveAs(root..color..'.aseprite')
end
print('OK: 15 static hairstyle tags, five color sources, separate hair/face/eye layers')
