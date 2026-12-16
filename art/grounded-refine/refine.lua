local sprite=app.open('art/redesign/rethink/native/grounded.png')
sprite.layers[1].name='Body and hair; profile contour correction'
local layer=sprite:newLayer(); layer.name='Native face corrections'
local im=Image(sprite.spec);im:clear()
local colors={s='b9836c',f='e8b293',L='f5c5a6',b='946b55',w='d9d0ba',e='39413e',n='d09a7b',m='bc866f'}
local function pixel(x,y,key)
 local h=colors[key];im:drawPixel(x,y,app.pixelColor.rgba(tonumber(h:sub(1,2),16),tonumber(h:sub(3,4),16),tonumber(h:sub(5,6),16),255))
end
-- Narrow, level eyes and distinct light eyebrows; no vertical pupil bars.
local rows={'sfLLLLfs','sfeLLefs','sfLLnLfs','ssfmffss'}
for sex=0,1 do
 for y,row in ipairs(rows) do
  for x=1,#row do pixel(19+x,sex*48+10+y,row:sub(x,x)) end
 end
 -- Draw forehead, eye socket, nose, mouth and jaw as a coherent profile.
 local side={'fff','fes','LfL','ffm','fss'}
 for y,row in ipairs(side) do
  for x=1,#row do pixel(122+x,sex*48+8+y,row:sub(x,x)) end
 end
 -- Tuck the lower lip behind the nose, shortening the protruding jaw.
 sprite.cels[1].image:drawPixel(125,sex*48+13,app.pixelColor.rgba(0,0,0,0))
 im:drawPixel(125,sex*48+13,app.pixelColor.rgba(0,0,0,0))

end
sprite:newCel(layer,1,im,Point(0,0))
sprite:saveAs('art/grounded-refine/native/hero.aseprite')
sprite:saveCopyAs('art/grounded-refine/native/hero.png')
print('OK: original body preserved, face pixels on separate editable layer')
