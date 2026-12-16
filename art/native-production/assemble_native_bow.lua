local root='art/native-production/native-bow/'
local sprite=Sprite(360,40,ColorMode.RGB);sprite.layers[1].name='Empty base'
for i,name in ipairs({'right-draw','right-spring','right-rest','up-draw','up-spring','up-rest','down-draw','down-spring','down-rest'}) do
 local layer=sprite:newLayer();layer.name=name
 local image=Image{fromFile=root..name..'.png'}
 sprite:newCel(layer,1,image,Point((i-1)*40+2,2))
end
sprite:saveAs(root..'bow-views.aseprite');sprite:saveCopyAs(root..'roundtrip.png')
for _,race in ipairs({'human','elf'}) do
 for _,sex in ipairs({'male','female'}) do
  local sheet=Image{fromFile=root..race..'-'..sex..'-poses.png'}
  local poses=Sprite(80,240,ColorMode.RGB);poses.layers[1].name='Native key study - accepted heads/support, new two-arm bow'
  local durations={20,20,40,40,40,60}
  for f=0,5 do
   if f>0 then poses:newEmptyFrame() end
   local image=Image(80,240,ColorMode.RGB)
   image:drawImage(sheet,Point(-f*80,0))
   poses:newCel(poses.layers[1],f+1,image,Point(0,0));poses.frames[f+1].duration=durations[f+1]/1000
  end
  poses:saveAs(root..race..'-'..sex..'-keys.aseprite')
 end
end
print('OK: nine weapon view layers and four editable native six-key character studies')
