-- Run from the project root with Aseprite -b --script art/native-production/lake/items/icons.lua
local pal={k=0x181825,d=0x282535,b=0x42415b,s=0x616583,m=0x8c9ebb,h=0xc0d5dc,
 a=0x472d32,o=0x865035,r=0xb36b3e,c=0xdf9951,g=0xffcb68,y=0xffefab,
 z=0x113344,v=0x19566a,t=0x238985,u=0x52c99e,l=0x99ebbb,i=0xfffdea,
 f=0xeac69c,w=0xffdfb5,n=0xba8c69}
local sprite,img
local folder='art/native-production/lake/items'
local function layer(name)
 local lay
 if not sprite then
  sprite=Sprite(32,32,ColorMode.RGB)
  lay=sprite.layers[1]
  img=lay:cel(1).image
 else
  lay=sprite:newLayer()
  img=sprite:newCel(lay,1).image
 end
 lay.name=name
end
local function dot(x,y,k)
 local n=pal[k]
 img:drawPixel(x,y,app.pixelColor.rgba(n>>16,(n>>8)&255,n&255,255))
end
local function tile(x,y,rows)
 for j,row in ipairs(rows) do
  for i=1,#row do
   local k=row:sub(i,i)
   if k~='.' then dot(x+i-1,y+j-1,k) end
  end
 end
end
local function save(id)
 sprite:saveAs(folder..'/'..id..'.aseprite')
 sprite:saveCopyAs(folder..'/../../../../assets/custom/redesign/items/'..id..'.png')
 sprite:close()
 sprite=nil
end

layer('Клешня')
tile(4,3,{
 '.................kkkkkk.',
 '..............kkkhmmmbk.',
 '............kkhhmmmbkk..',
 '..........kkhhmssbkk....',
 '.........khimmssbk......',
 '........khhmmssbk.......',
 '.......khhmmsbbk........',
 '......khmmssbbk......kk.',
 '.....khmssbbbdk.....khk.',
 '....khmssbbbdk.....khmk.',
 '....kmssbbbddkk...khmsk.',
 '...khmsbbbdkbsk..khmsbk.',
 '..khmssbbbdkkk..khmsbbk.',
 '.khmsbbbbbddkkkkhmsbbdk.',
 '.kmssbbbsmsbbbbhmssbbdk.',
 'khmsbbsmhhmssssmssbbdk..',
 'khmsssmhmmhmmmmmssbbdk..',
 'kmsssmhmmssmmmmssbbdk...',
 'kssbbmssbbbbssbbbddk....',
 'kbbbsbbbddddddddddk.....',
 '.kbbbbbddddddddkkk......',
 '.kddbbbddddkkk..........',
 '..kkddddkkk.............',
 '...kkkkk................'})
layer('Перламутр и сочленение')
tile(4,14,{'....kggk..','...kyock..','..kcooak..','..kaakk...','...kk.....'})
tile(5,21,{'....kkkkk..','..kkcggcck.','.kyyccooak.','kyccooaakk.','kcoaaakk...','koakkk.....','.kk........'})
tile(11,11,{'..i..','..h..','ihihh','..h..','..h..'})
save('lake_pincer')

local scale={
 '.......kk.......','......kluk......','.....kliutk.....','....kliuuttk....',
 '...kliuuuttvk...','..kliuuttvtvvk..','.kluuuttvttvvzk.','kluutttvtutvvvzk',
 'kuuttvvtuttvvzzk','kttvvtlutvvvzzzk','kvvttlutvvzzztvk','.kvtlutvvzzttvk.',
 '.kttutvvzzttvvk.','..kvtvvzzttvvk..','...kvzzttvvzk...','....kuttvvzk....',
 '.....kltvzk.....','......kuzk......','.......kk.......'}
layer('Кромка')
tile(8,6,scale)
layer('Блики')
tile(9,8,{'.............u...','.............l...','............lil..','.............l...'})
tile(10,17,{'..l..','uliu.','..l..'})
save('reed_scale')

layer('Цепочка')
tile(3,2,{
 '.......kaaccccccaak.......','.....kkcggyyyyyyggckk.....','....kcggookkkkkkooggck....',
 '...kcgokk........kkogck...','..kcgok............kogck..','.kcgok..............kogck.',
 '.kgok................kogk.','kcck..................kcck','kgok..................kogk',
 'kcak..................kack','kgok..................kogk','.kcck................kcck.',
 '.kgok................kogk.','..kcck..............kcck..','...kgck............kcgk...',
 '....kock..........kcok....','.....kkck........kckk.....','.......kk........kk.......'})
layer('Латунная оправа')
tile(6,11,{
 '........kkkk........','......kkgyygkk......','.....kcycoocgck.....',
 '....kcgokkkkogck....','...kcgokttttkogck...','..kggoktuuttvkogck..',
 '.kgyoktuullttvkogck.','kgyoktuuliluuvzkogck','kccokttulluttvzkocck',
 '.kacokttuutvvzkocak.','..kccoktttvvzkocck..','...kycoktvvzkocyk...',
 '...kocgokzzkogcok...','....kaogckkcgoak....','.....kkccggcckk.....',
 '.......koaaok.......','........kggk........','........kcck........','.........kk.........'})
layer('Клешни')
tile(5,12,{'..kkk...','.khmk...','khmbk...','khsbk...','kmsbk...','kbsmbk..','.kbhmsk.','..kbsmhk','...kbbbk','....kkk.'})
tile(19,12,{'...kkk..','...kmhk.','...kbmhk','...kbsmk','...kbsbk','..kbsbbk','.khmsbk.','khmsbbk.','kbbbk...','.kkk....'})
save('backwater_charm')

-- Both rollers, the sheet and the seal share the axis x=15.5.
layer('Свиток')
tile(4,3,{
 '.kkkkk............kkkkk.','kwfffnkkkkkkkkkkkknfffnk','kwnnnnffffffffffffnnnfnk',
 'kfnkkknnnnnnnnnnnnkkknnk','kfnkffffffffffffffffknnk','.kkknwwwwwwwwwwwwwnkkkk.',
 '....kwwwwwwwwwwfffnk....','....kwffffffffffffnk....','....kwffffffffffffnk....',
 '....kwffffffffffffnk....','....kwffffffffffffnk....','....kwffffffffffffnk....',
 '....kwffffffffffffnk....','....kwffffffffffffnk....','....kwffffffffffffnk....',
 '....kwffffffffffffnk....','....kwffffffffffffnk....','....kwffffffffffffnk....',
 '.kkkknnnnnnnnnnnnnnkkkk.','kwwfffffffffffffffffffnk','kwnnnnnnnnnnnnnnnnnnnnfk',
 'kfnkaaaaaaaaaaaaaaaaknnk','.kkkrrrrrrrrrrrrrrrrkkk.','....kkkkkkkkkkkkkkkk....'})
layer('Печать')
tile(10,10,{'....kaak....','...kcggck...','..kggzzggk..','.kgazllzagk.',
 'kgazliutzagk','kcozutttzock','.kaozttzoak.','..kaozzoak..','...kaggak...','....kkkk....'})
save('recipe_backwater_charm')
layer('Плавники')
tile(10,7,{'..kkkkk...','.kmhmsk...','khmssbk...','kmbbbbk...','.kkkkkk...'})
tile(23,10,{'......kk','....kkmk','..kkhmsk','.khmmsbk','kmmssbk.','ksbsbk..','kbsbbk..','kbbssbk.','.ksssbk.','..kkbssk','....kkbk','......kk'})
tile(12,20,{'kmmmmkk....kssk','.ksmsbk....kbbk','..kbsbk.....kbk','...kkbk......kk','.....kk........'})
layer('Лунная форель')
tile(1,10,{
 '.........kkkkkkkk.........',
 '......kkkvvtttvvvkkk......',
 '....kkvvtuuututtuvvvkk....',
 '..kkvuttulutuutuuttttvkk..',
 '.kvtuhhutuuutluutuuutuuvk.',
 'kvtuhhhhutulllluullluuuutk',
 'khhhhkshutlhhhhhhhhhhhhutk',
 'kbbhmmshhmmmmmmmmmmmmmsbk.',
 '.kshhmsmhfffffhffhhhhhkk..',
 '..khmmshhiiiiiiiiihhkk....',
 '...kkhhhhhmmmmmmhhkk......',
 '.....kkkkkkkkkkkkk........'})
layer('Пятна и жабры')
tile(5,14,{'kk...v','ik...v','kk...v','....s.','..ss..'})
tile(11,13,{'..z...z...z','....z...z..','z.....z....'})
tile(11,17,{'kkzzzk','khmvk.','.ksk..','..k...'})
save('moon_trout')

layer('Глиняная миска')
tile(2,10,{
 '.......kkkkkkkkkkkkkk.......','....kkkffffffffffffffkkk....',
 '..kkffnnnnnnnnnnnnnnnnffkk..','.kffnnoooooooooooooooonnffk.',
 'kffnoooooooooooooooooooonffk','kfnnoooooooooooooooooooonnfk',
 'kfnnoooooooooooooooooooonnfk','knffnnoooooooooooooooonnffnk',
 'krnnffnnnnnnnnnnnnnnnnffnnok','.krrnnffffffffffffffffnnook.',
 '.kocrrnnnnnnnnnnnnnnnnroaak.','..koccrrrrrrrrrrrrrrooaaak..',
 '..korrcccccccccccrrroooaak..','...krrroooooooooooooaaaak...',
 '....kootttttttttttttoaak....','.....krooooooooooooaaak.....',
 '......kkkaaaaaaaaaakkk......','........krrrrrrrrrrk........',
 '.........kkkkkkkkkk.........'})
layer('Бульон и зелень')
tile(6,13,{'..ccgycccccccyggcc..','.cgccgggrrrggggccgc.','ggrrcggccgccccrrccgg',
 'cggcccgrrcggggccgggc','.ccggggccggggccccgc.','..rrcccccccggrrrcc..'})
tile(7,13,{'...mmhhm....tl..','..hiiiiim..tlt..','.mhffwffmttt...l','..mhhhhm...u..ut','......z.........'})
layer('Пар')
tile(11,3,{'...h......','..h....h..','..m.....h.','...h....m.','....h..h..','....m.h...','...h..m...','......h...'})
save('keeper_soup')
