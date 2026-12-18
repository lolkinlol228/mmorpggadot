import {canvas} from '../burnt/arsonist/px.mjs'
import {fileURLToPath} from 'node:url'
const dir=fileURLToPath(new URL('../../../assets/custom/props/',import.meta.url))
const ink={k:'211e25',d:'333039',b:'484650',s:'656672',m:'878995',h:'b2adb0',
 a:'4a302c',o:'744533',w:'955e3d',c:'ba8051',g:'dcab68',y:'ffdb84',i:'fff5be',
 r:'78373a',t:'ab4840',u:'d46948',n:'78665c',e:'ab9076',l:'d4b796',f:'ecd7af',
 j:'345365',v:'54889b',x:'89c7ca',p:'daf5e3'}
const tower=canvas(40,70,null,ink),boat=canvas(42,21,null,ink),mirror=canvas(20,26,null,ink)
{
 const {poly:P,tile,l,p}=tower
 // Octagonal foundation, west face lit, projecting gallery above.
 P('k',6,54,33,54,35,64,28,67,12,67,4,64)
 P('b',6,56,32,56,34,63,27,66,12,66,6,63)
 for(let y=56;y<66;y++){
  let left=y<60?7:6
  l('s',left,y,12,y);l('m',13,y,25,y);l('d',27,y,32,y)
 }
 l('b',6,60,12,62,26,62,33,60);l('h',7,57,12,58,25,58)
 l('b',10,56,10,61);l('d',30,61,30,64);l('s',14,63,14,66)
 P('k',11,24,29,24,33,55,26,58,13,58,6,55)
 for(let y=27;y<=56;y++){
  let left=11-Math.floor((y-27)/7),red=y>=36&&y<43
  l(red?'t':'l',left,y,38-left,y)
  l(red?'u':'f',left,y,14,y)
  l(red?'r':'e',24,y,38-left,y)
  l(red?'a':'n',36-left,y,38-left,y)
 }
 l('e',10,44,13,44);l('n',26,47,29,46);l('l',11,49,14,49)
 l('u',16,36,22,36);l('a',25,42,29,41)
 tile(17,31,['.kkk.','kbbbk','kdjdk','kdvdk','kdddk','kccck','.aaa.'])
 tile(15,45,['...kkkkk...','..kmmsssk..','.kmskkkbsk.','kmkkwwwkkbk','kskocwowkdk','kskocwowkdk','kskaaaaakdk','kskocwowkdk','kskocwogkdk','kskocwowkdk','kskaaaaakdk','kskowwoakdk','kkkkkkkkkkk'])
 tile(13,58,['.kkkkkkkkkkk.','kmhhhhhhhmmsk','ksssssssssbbk','kmmmmmmmmsssk','kbbbbbbbbbdkk','.kkkkkkkkkkk.'])
 P('n',11,27,28,27,28,30,14,30)
 for(let x of [11,15,24,28])tile(x-1,25,['kkkk','kcbk','kbkk','kkk'])
 P('k',5,20,34,20,34,24,27,27,12,27,5,24)
 l('s',6,23,13,25,26,25,33,23);l('m',7,22,13,24,26,24,32,22)
 tile(10,10,[
 'kkkkkkkkkkkkkkkkkkkk','kaaaaaooooooaaaaaaak','kkrwgakggggggkawrrkk','kkrgyakyyyyyykaggrkk',
 'kkgyiakyiiiiykayggkk','kkyiiakiiiiiikayggkk','kkgyiakiiiiiikaygrkk','kkgyyakyiiiiykaygrkk',
 'kkcggakyyyyyykagwrkk','kkaaaakggggggkaaaakk','kkbbbbkkkkkkkbbbbkkk','kddddddddddddddddddk'])
 for(let x of [5,10,16,23,29,34]){
  let y=x==5||x==34?17:x==10||x==29?19:20
  l('k',x,y,x,y+5);p('m',x,y)
 }
 l('k',5,17,13,20,26,20,34,17);l('c',5,16,13,19,26,19,34,16)
 P('k',6,10,18,3,22,3,34,10,32,12,8,12)
 P('s',8,10,18,4,21,4,31,10)
 P('b',20,4,22,5,31,10,24,10)
 l('m',10,9,18,5);l('h',14,8,18,5);l('b',15,10,19,5)
 l('d',9,11,31,11);l('s',20,5,23,10)
 tile(18,0,['..k..','.kgk.','kcyok','.kak.','kkkkk'])
}
{
 const {tile,l,poly:P,p}=boat
 P('k',2,6,8,3,26,3,39,6,35,13,28,17,9,17,4,14)
 P('w',3,6,8,4,27,4,37,6,33,13,27,16,9,16,5,13)
 P('a',4,7,9,5,27,5,36,7,29,11,8,11)
 l('g',3,6,9,4,26,4,37,6);l('o',6,8,28,8,34,7)
 for(let x of [9,22]){
  P('k',x,5,x+4,5,x+6,11,x+2,11)
  P('c',x+1,5,x+3,5,x+5,10,x+3,10)
  l('g',x+1,5,x+3,10)
 }
 l('k',3,8,9,12,27,12,37,8);l('g',3,7,9,11,27,11,38,7)
 l('o',5,12,9,14,28,14,35,11);l('a',7,15,10,16,27,16,33,13)
 tile(34,2,['...kkk','..kgck','..kck.','.kwkk.','kook..','kak...'])
 tile(5,8,['kkk.','kmbk','ksbk','.kbk','.ksk','..kk'])
 // Paddle across both rails.
 l('k',12,18,24,2);l('k',14,18,26,2);l('g',13,18,25,2)
 tile(9,14,['...kkck','..kcckk','.kgcwk.','kgcwk..','kcwkk..','.kkk...'])
 l('v',2,16,5,16);l('x',17,18,24,18);l('v',27,18,30,17);p('p',32,16)
}
mirror.tile(1,2,[
 '......kkkkk.......','....kkggggckk.....','...kgckkkkkock....','..kgkjvxxvvjkkk...',
 '..kckxppxxvvjkk...','.kkkxppxxvvvjjkk..','kcgkppxxvvxxjjkgck',
 'kwwkxxvvvxxvjjkook','.kakxvvvxxvjjjkkk.','.kbkkvvxxvjjjkksk.',
 '.ksbkkvvjjjjkksbk.','..kbokkkkkkkkook..','..kkbwwgggcwbbkk..','...kkdaaaaadkk....',
 '.....kkcgckk......','......kcoak.......','......kcoak.......','.....kkwwakk......',
 '....kmskkksskk....','...kmhhmmmsbbk....','...ksssssbbbdk....','....kkkkkkkkk.....'])
const preview=canvas(640,444,'525e48')
for(const [id,img,x,y] of [['lighthouse',tower,20,10],['boat',boat,320,240],['lake_mirror',mirror,384,38]]){
 preview.blit(img,x,y,6)
 if(process.argv.includes('--install'))img.png(dir+id+'.png')
}
preview.png(process.env.TEMP+'/lake-props.png')
