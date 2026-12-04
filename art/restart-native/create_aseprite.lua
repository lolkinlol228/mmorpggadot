-- Draw a new native-size document, one source symbol per pixel. No bitmap import or resizing.
local source = assert(app.params.source, 'source parameter required')
local output = assert(app.params.output, 'output parameter required')
local png = assert(app.params.png, 'png parameter required')
local file = assert(io.open(source, 'rb'))
local data = json.decode(file:read('*a'))
file:close()
local sprite = Sprite(data.canvas[1], data.canvas[2], ColorMode.RGB)
local function rgb(hex)
  return tonumber(hex:sub(1,2),16), tonumber(hex:sub(3,4),16), tonumber(hex:sub(5,6),16)
end
local keys = {}
for key in pairs(data.palette) do
  if key ~= '.' then keys[#keys+1] = key end
end
table.sort(keys)
local palette = Palette(#keys+1)
palette:setColor(0, Color{r=0,g=0,b=0,a=0})
for index,key in ipairs(keys) do
  local r,g,b = rgb(data.palette[key])
  palette:setColor(index, Color{r=r,g=g,b=b,a=255})
end
sprite:setPalette(palette)
app.transaction('Draw native pixel character', function()
  for index,part in ipairs(data.layers) do
    local layer = index == 1 and sprite.layers[1] or sprite:newLayer()
    layer.name = part.name
    local image = Image(sprite.spec)
    image:clear()
    for y,row in ipairs(part.rows) do
      for x=1,#row do
        local key = row:sub(x,x)
        if key ~= '.' then
          local r,g,b = rgb(assert(data.palette[key]))
          image:drawPixel(data.origin[1]+x-1, data.origin[2]+y-1, app.pixelColor.rgba(r,g,b,255))
        end
      end
    end
    sprite:newCel(layer,1,image,Point(0,0))
  end
  local tag = sprite:newTag(1,1)
  tag.name = 'stand_front'
end)
sprite:saveAs(output)
sprite:saveCopyAs(png)
assert(sprite.width == 48 and sprite.height == 48)
assert(#sprite.layers == 2 and #sprite.frames == 1)
print('OK: Aseprite native canvas 48x48, body/head layers, 1 static pose; no resizing')
