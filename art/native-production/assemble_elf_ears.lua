local root='art/native-production/elf-heads/'
local sprite=Sprite(192,64,ColorMode.RGB)
sprite.layers[1].name='Native elf ears'
for f=2,3 do sprite:newEmptyFrame() end
for f,tone in ipairs({'light','pale','mid'}) do
 local image=Image{fromFile=root..'ears/'..tone..'.png'}
 sprite:newCel(sprite.layers[1],f,image,Point(0,0))
 sprite.frames[f].duration=1
 local tag=sprite:newTag(f,f);tag.name=tone
end
sprite:saveAs(root..'ears.aseprite')
print('OK: three independent native ear views, three tone tags; static source, not animation')
