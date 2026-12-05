local root='art/native-production/'
local clips={{'slash',{50,40,20,30,40,60}},{'chop',{80,70,30,50,50,60}},{'stab',{30,20,20,20,30,40}},{'idle',{500,500}},{'use',{180,180}},{'hurt',{90,110}},{'block',{120,120}}}
for _,clip in ipairs(clips) do
 for sex=0,1 do
  local folder=root..'elf-'..clip[1]..'/'
  local sprite=Sprite(192,64,ColorMode.RGB)
  local bg=sprite.layers[1];bg.name='Preview background (hidden in source)'
  local count=#clip[2]
  for f=2,count do sprite:newEmptyFrame() end
  local parts={'off_arm','far_leg','torso','near_leg','main_arm'}
  if clip[1]=='slash' or clip[1]=='chop' or clip[1]=='stab' or clip[1]=='block' then
   table.insert(parts,'weapon');table.insert(parts,'fingers')
  end
  table.insert(parts,'head')
  for direction=0,2 do
   for _,part in ipairs(parts) do
    local layer=sprite:newLayer();layer.name=({'down','up','right'})[direction+1]..' '..part
    for f=0,count-1 do
     local prefix=folder..'layers/r'..(sex*3+direction)..'-f'..f..'-'
     local image=Image{fromFile=prefix..part..'.png'}
     if part~='head' then
      local head=Image{fromFile=prefix..'head.png'}
      for y=0,63 do for x=0,63 do
       if app.pixelColor.rgbaA(head:getPixel(x,y))>0 then image:drawPixel(x,y,app.pixelColor.rgba(0,0,0,0)) end
      end end
     end
     sprite:newCel(layer,f+1,image,Point(direction*64,0))
    end
   end
  end
  for f,ms in ipairs(clip[2]) do sprite.frames[f].duration=ms/1000 end
  local tag=sprite:newTag(1,count);tag.name=clip[1]
  local id=sex==0 and 'male' or 'female'
  bg.isVisible=false;sprite:saveAs(folder..id..'.aseprite')
  local image=Image(sprite.spec);image:clear(app.pixelColor.rgba(48,71,59,255))
  for f=1,count do sprite:newCel(bg,f,image,Point(0,0)) end
  bg.isVisible=true
  -- Review pause only; the authored source and runtime timings have no extra hold.
  if clip[1]~='idle' then
   sprite:newFrame(count);sprite.frames[count+1].duration=0.5
  end
  sprite:saveAs(folder..id..'-preview.aseprite')
 end
end
print('OK: fourteen layered elf action/state sources and previews; native clip timing retained')
