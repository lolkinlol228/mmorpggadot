local root='art/native-production/rear-slash-study/'
local times={50,50,25,25,25,25,25,25,50,50,25,25}
for _,sex in ipairs({'male','female'}) do
 local sprite=Sprite(80,80,ColorMode.RGB)
 local bg=sprite.layers[1];bg.name='Preview background'
 for f=2,12 do sprite:newEmptyFrame() end
 for _,part in ipairs({'body','trail','weapon','fingers','head'}) do
  local layer=sprite:newLayer();layer.name=part
  for f=0,11 do
   local image=Image{fromFile=root..'layers/'..sex..'-f'..f..'-'..part..'.png'}
   if part~='head' then
    local head=Image{fromFile=root..'layers/'..sex..'-f'..f..'-head.png'}
    for y=0,79 do for x=0,79 do
     if app.pixelColor.rgbaA(head:getPixel(x,y))>0 then image:drawPixel(x,y,app.pixelColor.rgba(0,0,0,0)) end
    end end
   end
   sprite:newCel(layer,f+1,image,Point(0,0))
  end
 end
 for f,ms in ipairs(times) do sprite.frames[f].duration=ms/1000 end
 local tag=sprite:newTag(1,12);tag.name='rear-cut-study'
 bg.isVisible=false;sprite:saveAs(root..sex..'.aseprite')
 local image=Image(sprite.spec);image:clear(app.pixelColor.rgba(48,71,59,255))
 for y=50,54 do
  local width=({4,6,7,6,4})[y-49]
  for x=40-width,40+width do image:drawPixel(x,y,app.pixelColor.rgba(36,55,45,255)) end
 end
 for f=1,12 do sprite:newCel(bg,f,image,Point(0,0)) end
 bg.isVisible=true
 sprite:newFrame(12);sprite.frames[13].duration=0.8
 sprite:saveAs(root..sex..'-preview.aseprite')
 for f,ms in ipairs(times) do sprite.frames[f].duration=ms*3/1000 end
 sprite.frames[13].duration=1.0
 sprite:saveAs(root..sex..'-slow-preview.aseprite')
 for f,ms in ipairs(times) do sprite.frames[f].duration=ms/1000 end
 sprite.frames[13].duration=0.8
 for _,layer in ipairs(sprite.layers) do if layer.name=='trail' then layer.isVisible=false end end
 sprite:saveAs(root..sex..'-no-smear-preview.aseprite')
end
print('OK: 12 whole-body keys / 400ms, layered editable sources and normal/3x-slow review sources')
